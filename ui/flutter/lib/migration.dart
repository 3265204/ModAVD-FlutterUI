part of 'main.dart';

extension Migration on ShellState {
  Future<void> importGame(Json item, String route) async {
    // Own a local browse before making the request so a failed/lost reply
    // can always release this dialog's ticket.
    final backend = m.api;
    final target = item['index'] as int;
    Json? browsing;
    try {
      final sources = rows(
        await backend.request(
          'GET',
          '/game-sources',
          query: {'target': '$target'},
        ),
      );
      final choices = {
        for (final (i, s) in sources.indexed)
          if ((s['index'] ?? -1) >= 0)
            '$i':
                '${s['kind']}   #${s['index']}   ${val(s['name'])}   ${s['running'] == true ? strings.online : strings.notRunning}',
      };
      if (choices.isEmpty) {
        notice(strings.noGameSource, failure: true);
        return;
      }
      final input = await form(
        strings.importFromEmulator,
        [
          Field(
            'source',
            strings.source,
            choices: choices,
            initial: choices.keys.first,
          ),
        ],
        hint: strings.browseSourceWarning,
        ok: strings.readApps,
      );
      if (input == null) return;
      final player = sources[int.parse(input['source'])];
      final origin = <String, dynamic>{
        'player': player['kind'],
        'source': player['index'],
        if (val(player['installation']).isNotEmpty)
          'installation': player['installation'],
      };
      final local = player['kind'] == 'modavd';
      if (local) {
        final random = Random.secure();
        final id = base64Url
            .encode(List<int>.generate(16, (_) => random.nextInt(256)))
            .replaceAll('=', '');
        browsing = {...origin, 'browse_id': id};
      }
      final source = await backend.request(
        'POST',
        '/game-sources/browse',
        body: {...(browsing ?? origin), 'target': target},
      );
      if (source is! List || source.isEmpty) {
        notice(strings.noImportableApps);
        return;
      }
      final list = source
          .map<Json>((v) => v is String ? {'package': v} : obj(v))
          .where((v) => v['package'] != null)
          .toList();
      final selection = await form(
        strings.selectApps,
        [
          for (final (i, v) in list.indexed)
            Field(
              '$i',
              '${val(v['name'])}  ${v['package']}',
              initial: false,
              choices: {'true': strings.importAction, 'false': strings.skip},
            ),
          Field(
            'overwrite',
            strings.overwriteApps,
            initial: false,
            choices: {
              'true': strings.allowReplace,
              'false': strings.keepExisting,
            },
          ),
        ],
        hint: local ? strings.localImportHint : strings.externalImportHint,
        ok: strings.estimateSize,
        validate: (v) =>
            v.entries.any((e) => e.key != 'overwrite' && e.value == true)
            ? null
            : strings.selectAtLeastOne,
      );
      if (selection == null) return;
      final games = <Json>[], estimates = <Json>[];
      for (final (i, v) in list.indexed) {
        if (selection['$i'] != true) continue;
        final package = v['package'];
        List<String> data = [];
        if (!local) {
          final dirs = rows(
            await backend.request(
              'POST',
              '/game-sources/browse',
              body: {...origin, 'package': package, 'path': ''},
            ),
          );
          if (dirs.isNotEmpty) {
            final files = await form(
              strings.publicData(val(package)),
              [
                for (final (j, f) in dirs.indexed)
                  Field(
                    '$j',
                    val(f['name']),
                    initial: false,
                    choices: {'false': strings.skip, 'true': strings.include},
                  ),
              ],
              hint: strings.wholeDirectoryHint,
              ok: strings.continueAction,
            );
            if (files == null) return;
            data = [
              for (final (j, f) in dirs.indexed)
                if (files['$j'] == true) val(f['name']),
            ];
          }
        }
        games.add({
          'package': package,
          'data': data,
          'overwrite': selection['overwrite'] == true,
        });
        estimates.add({
          'package': package,
          if (!local) 'data': data,
          if (local) ...{
            'apk_bytes': v['apk_bytes'],
            'resource_bytes': v['resource_bytes'],
          },
        });
      }
      final estimate = await backend.post('/game-sources/estimate', {
        ...origin,
        'target': target,
        'games': estimates,
      });
      if (!mounted ||
          !await confirm(
            strings.gameImportTitle(target, strings.instanceLabel(item)),
            strings.gameImportEstimate(
              strings.formatSize(estimate['bytes']),
              val(estimate['seconds']),
              selection['overwrite'] == true
                  ? strings.importWillOverwrite
                  : strings.importKeepExisting,
              games.map((x) => x['package']).join('\n'),
            ),
            ok: strings.startImport,
          )) {
        return;
      }
      if (!identical(backend, m.api)) throw Problem(strings.connectionChanged);
      await mutate(
        '$route/import-game',
        body: {...(browsing ?? origin), 'games': games},
      );
    } catch (e) {
      notice(strings.errorText(e), failure: true);
    } finally {
      if (browsing != null) {
        try {
          await backend.post('/game-sources/browse/end', browsing);
        } catch (_) {
          notice(strings.browseCloseFailed, failure: true);
        }
      }
    }
  }

  Future<void> openTools(String kind, {int? index, String page = ''}) async {
    final targets = <int>[];
    if (kind == 'batch') {
      final selection = await chooseInstanceTargets(
        context,
        m.sessionKey,
        m.instances,
      );
      if (!mounted || selection == null) return;
      if (!selection.matches(m.sessionKey, m.instances)) {
        notice(strings.instanceChanged, failure: true);
        return;
      }
      targets.addAll(selection.targets.map((target) => target.index));
    }
    if (!mounted) return;
    await showManagerDialog<void>(
      context: context,
      builder: (_) => SharedTools(
        m,
        kind,
        index: index,
        page: page,
        onZoom: openLiveViewer,
        targets: targets,
      ),
    );
    if (mounted && index != null) {
      redraw(() {
        cache.remove('/instances/$index/keymap');
      });
    }
  }

  List<Widget> keymaps(Json item, String route) {
    final base = '$route/keymap';
    Widget section(String label) => Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(label, style: FluentTheme.of(context).typography.bodyStrong),
    );
    return [
      if (item['engine'] == 'next') ...[
        section(strings.keymapAutomation),
        ManagerExpander(
          key: ValueKey('macro-${item['index']}'),
          leading: const SizedBox(
            width: 24,
            child: Icon(FluentIcons.lightning_bolt, size: 20),
          ),
          header: Padding(
            padding: const EdgeInsets.symmetric(vertical: 5),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(strings.clPageMacro),
                const SizedBox(height: 3),
                muted(strings.clMacroTip, 12),
              ],
            ),
          ),
          content: SharedTools(
            m,
            'inst',
            index: item['index'] as int,
            page: 'keymap.macro',
            inlineMacro: true,
            onZoom: openLiveViewer,
          ),
        ),
        const SizedBox(height: 4),
        ManagerSettingCard(
          icon: FluentIcons.video,
          title: Text(strings.clRecTitle),
          description: Text(strings.recordingsDescription),
          onPressed: () => run(
            () => openRecordings(context, m, item['index'] as int, [
              for (final other in m.instances)
                if (other['index'] != item['index'] &&
                    other['engine'] == 'next' &&
                    other['status'] != 'creating' &&
                    obj(other['engine_caps'])['known'] != false)
                  other,
            ]),
            key: 'keymap-recordings',
          ),
        ),
        gap20,
      ],
      section(strings.keymapProfiles),
      remote(base, () => m.api.get(base), (doc) {
        final revision = doc['revision'];
        final profiles = rows(doc['profiles']);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            line(
              FluentIcons.keyboard_classic,
              strings.mappingRevision(profiles.length, val(revision)),
              doc['enabled'] == true
                  ? strings.mappingEnabled
                  : strings.mappingDisabled,
              action: commands([
                button(
                  strings.keymapManageProfiles,
                  () => openTools(
                    'inst',
                    index: item['index'] as int,
                    page: 'keymap',
                  ),
                ),
                icon(
                  strings.refresh,
                  WindowsIcons.refresh,
                  () => refreshRemote(base),
                ),
              ]),
            ),
            for (final profile in profiles)
              line(
                FluentIcons.bulleted_list,
                val(profile['name'], val(profile['id'])),
                val(profile['package']),
                action: button(
                  strings.exportMenu,
                  () => exportKeymap(base, profile: profile['id']),
                ),
              ),
            const SizedBox(height: 4),
            ManagerExpander(
              leading: const SizedBox(
                width: 24,
                child: Icon(FluentIcons.document, size: 20),
              ),
              header: Text(strings.profileFiles),
              content: commands([
                button(
                  strings.editDocument,
                  () => editMap(item, base, doc, false),
                ),
                button(
                  strings.importCopyMenu,
                  revision is int ? () => nativeMap(item, revision) : null,
                ),
                button(strings.exportAll, () => exportKeymap(base)),
                button(
                  strings.exportDraft,
                  () => editMap(item, base, doc, true),
                ),
                button(
                  strings.supportedActions,
                  () => keymapCapabilities(item),
                ),
              ]),
            ),
            const SizedBox(height: 4),
            ManagerSettingCard(
              icon: FluentIcons.import,
              title: Text(strings.clPageVendor),
              description: Text(strings.keymapCompatibility),
              onPressed: () => openTools(
                'inst',
                index: item['index'] as int,
                page: 'keymap.vendor',
              ),
            ),
            const SizedBox(height: 4),
            ManagerExpander(
              leading: const SizedBox(
                width: 24,
                child: Icon(FluentIcons.open_folder_horizontal, size: 20),
              ),
              header: Text(strings.profileConversion),
              content: commands([
                button(
                  strings.previewAndImport,
                  () => vendor(base, item, revision),
                ),
                button(
                  strings.genericPreviewMenu,
                  () => vendor(base, item, revision, generic: true),
                ),
                button(
                  strings.rewriteSaveAs,
                  () => vendor(base, item, revision, draft: true),
                ),
                button(strings.findLocalSources, vendorSources),
              ]),
            ),
          ],
        );
      }),
    ];
  }

  Future<void> vendorSources() async {
    final v = await form(strings.localProfileSources, [
      Field(
        'vendor',
        strings.source,
        initial: 'ldplayer',
        choices: {'ldplayer': strings.ldPlayer, 'mumu': 'MuMu'},
      ),
      Field(
        'sourceInstall',
        strings.installationId,
        hint: strings.listInstallationsHint,
      ),
      Field(
        'sourceIndex',
        strings.sourceIndex,
        hint: strings.listInstancesHint,
      ),
    ], ok: strings.listAction);
    if (v != null) {
      await view(
        strings.localProfileSources,
        '/keymap/vendor-sources',
        query: v,
      );
    }
  }

  Future<bool> saveMap(Json doc) async {
    final f = await getSaveLocation(
      suggestedName: 'ModAVD-keymap.json',
      acceptedTypeGroups: [
        const XTypeGroup(label: 'JSON', extensions: ['json']),
      ],
    );
    if (f == null) return false;
    await File(f.path).writeAsString(pretty.convert(doc));
    notice(strings.profileExported(path.basename(f.path)));
    return true;
  }

  Future<void> exportKeymap(String base, {String? profile}) => run(() async {
    await saveMap(
      await m.api.get(
        '$base/export',
        profile == null ? null : {'profile': profile},
      ),
    );
  });
  Future<void> editMap(
    Json row,
    String base,
    Json original,
    bool export,
  ) async {
    final target = InstanceTarget.capture(m.sessionKey, row);
    final backend = m.api;
    final draft = KeymapDraft(original);
    void checkTarget() {
      final current = m.instances
          .where((item) => item['index'] == target.index)
          .firstOrNull;
      if (!mounted ||
          !m.live ||
          m.expired ||
          chosen != target.index ||
          !target.matches(m.sessionKey, current)) {
        throw Problem(strings.instanceChanged);
      }
    }

    final result = await _openEditor(
      (context, finish) => KeymapEditor(
        draft: draft,
        exportOnly: export,
        finish: finish,
        onSave: (doc) async {
          if (!await confirm(
            strings.saveKeymapTitle,
            strings.saveKeymapWarning,
          )) {
            return false;
          }
          checkTarget();
          final instance = await backend.get('/instances/${target.index}');
          checkTarget();
          if (!target.matches(m.sessionKey, instance)) {
            throw Problem(strings.instanceChanged);
          }
          await backend.request(
            'PUT',
            base,
            body: doc,
            query: {'revision': '${draft.revision}'},
          );
          return true;
        },
        onExport: (doc) async {
          if (!identical(target.session, m.sessionKey)) {
            throw Problem(strings.differentSession);
          }
          final file = await backend.post('/keymap/draft-export', doc);
          if (!mounted) return false;
          return saveMap(file);
        },
      ),
      dirty: () => draft.dirty,
      isWriting: () => draft.writing,
    );
    if (mounted &&
        result?['exported'] == false &&
        identical(m.sessionKey, target.session)) {
      redraw(releasePane);
      notice(strings.saved);
    }
  }

  MappingTransfer _mappingTransfer(Json row, int? revision) {
    final pane = _paneAbort;
    final target = InstanceTarget.capture(m.sessionKey, row);
    return MappingTransfer(m.actions, row, revision, () {
      if (!mounted ||
          !identical(pane, _paneAbort) ||
          chosen != target.index ||
          detailTab != DeviceTab.keyMappings) {
        return false;
      }
      final latest = m.instances
          .where((value) => value['index'] == target.index)
          .firstOrNull;
      return target.matches(m.sessionKey, latest);
    });
  }

  Future<void> keymapCapabilities(Json row) async {
    await run(() async {
      final plan = _mappingTransfer(row, null);
      final caps = await plan.capabilities();
      if (!mounted || !plan.current || caps == null) return;
      await showMappingCapabilities(context, caps);
    }, key: 'keymap-capabilities');
  }

  Future<void> nativeMap(Json row, int revision) async {
    await run(() async {
      final plan = _mappingTransfer(row, revision);
      if (!plan.current) return;
      final file = await openFile(
        acceptedTypeGroups: [
          XTypeGroup(label: strings.keyMappings, extensions: ['json']),
        ],
      );
      if (file == null || !plan.current) return;
      try {
        final selected = await NativeMappingSource.load(
          file.name,
          file.openRead(),
        );
        if (!mounted || !plan.current) return;
        final confirmed = await confirm(
          strings.importProfileTitle,
          '${strings.instanceLabel(row)} · #${row["index"]}\n\n${selected.name}',
          ok: strings.importCopy,
        );
        if (!confirmed || !plan.current) return;
        final receipt = await plan.importCopy(selected);
        if (receipt == null || !plan.current) return;
        if (!mounted) return;
        if (receipt.warnings.isNotEmpty) {
          notice(receipt.warnings, failure: true);
        } else {
          notice(strings.saved);
        }
        redraw(releasePane);
      } on InvalidMappingFile catch (e) {
        throw Problem(
          e.tooLarge ? strings.profileTooLarge : strings.nativeFormatRequired,
        );
      } on MappingReviewExpired {
        throw Problem(strings.mappingReviewExpired);
      }
    }, key: 'native-keymap-import');
  }

  Future<void> vendor(
    String base,
    Json item,
    int revision, {
    bool generic = false,
    bool draft = false,
  }) async {
    final page = _paneAbort;
    final owner = m.sessionKey;
    bool previewCurrent() =>
        mounted &&
        m.live &&
        !m.expired &&
        identical(owner, m.sessionKey) &&
        identical(page, _paneAbort);
    final config = obj(item['config']);
    final q = await form(
      strings.vendorPreview,
      [
        Field(
          'vendor',
          strings.fileFormat,
          initial: 'ldplayer',
          choices: {'ldplayer': strings.ldPlayer, if (!draft) 'mumu': 'MuMu'},
        ),
        Field(
          'rotation',
          strings.sourceRotation,
          initial: '0',
          choices: {'0': '0°', '90': '90°', '180': '180°', '270': '270°'},
        ),
        Field('width', strings.sourceWidth, initial: val(config['width'])),
        Field('height', strings.sourceHeight, initial: val(config['height'])),
      ],
      ok: strings.chooseFile,
      hint: strings.ldPlayerHint,
    );
    if (q == null || generic && !previewCurrent()) return;
    if (q['vendor'] == 'ldplayer') q['keyboardLayout'] = 'us-qwerty';
    final f = await openFile();
    if (f == null || generic && !previewCurrent()) return;
    try {
      if (await f.length() > 8 * 1024 * 1024) {
        throw Problem(strings.profileTooLarge);
      }
      final bytes = await f.readAsBytes();
      if (generic && !previewCurrent()) return;
      final preview = obj(
        await m.api.request(
          'POST',
          generic ? '/keymap/vendor-preview' : '$base/vendor-preview',
          query: q,
          raw: bytes,
        ),
      );
      if (generic) {
        if (!mounted || !previewCurrent()) return;
        await showVendorCompatibilityPreview(
          context,
          VendorCompatibilityPreview.read(preview),
        );
        return;
      }
      final decisions = rows(preview['rows']);
      final skipped = decisions.where((d) => d['supported'] != true).toList();
      final diff = decisions
          .map(
            (d) =>
                "${d['row']}. ${val(d['key'], val(d['kind']))}    ${d['supported'] == true ? strings.importable : val(d['reason'], strings.unsupported)}",
          )
          .join('\n');
      if (draft) {
        final candidates = skipped.where((e) => e['rewrite'] != null).toList();
        if (candidates.isEmpty || preview['draftHash'] == null) {
          throw Problem(strings.noRewrites);
        }
        final decision = await form(
          strings.chooseRewrites,
          [
            for (final e in candidates)
              Field(
                '${e['row']}',
                '${e['row']}. ${e['reason']} → ${jsonEncode(e['rewrite'])}',
                initial: false,
                choices: {'false': strings.skip, 'true': strings.rewrite},
              ),
          ],
          hint: strings.rewriteHint,
          ok: strings.nextStep,
        );
        if (decision == null) return;
        final rewrite = decision.keys
            .where((k) => decision[k] == true)
            .toList();
        if (rewrite.isEmpty) throw Problem(strings.noRewriteSelected);
        final partial = skipped.length > rewrite.length;
        if (partial &&
            (!mounted || !await confirm(strings.omitRemainingTitle, diff))) {
          return;
        }
        final result = await m.api.request(
          'POST',
          '$base/vendor-draft',
          query: {
            ...q,
            'draftHash': preview['draftHash'],
            'rewrite': rewrite,
            if (partial) 'allowPartial': '1',
          },
          raw: bytes,
        );
        await saveMap(obj(result));
        return;
      }
      if (preview['candidate'] == null || preview['candidateHash'] == null) {
        await inspect(strings.noCandidate, diff);
        return;
      }
      final partial = preview['partial'] == true || skipped.isNotEmpty;
      if (mounted &&
          await confirm(
            partial
                ? strings.skipActionsTitle(skipped.length)
                : strings.importMappingTitle,
            diff,
            ok: partial ? strings.allowPartialImport : strings.importCopy,
          )) {
        await mutate(
          '$base/import',
          raw: bytes,
          query: {
            ...q,
            'revision': '$revision',
            'candidateHash': preview['candidateHash'],
            if (partial) 'allowPartial': '1',
          },
        );
      }
    } catch (e) {
      if (!generic || previewCurrent()) {
        notice(strings.errorText(e), failure: true);
      }
    }
  }
}
