part of 'main.dart';

extension Tools on ShellState {
  Map<String, String> get sources => {
    'auto': strings.autoSelect,
    'google': 'Google',
    'googledownloads_cn': strings.googleChinaMirror,
    'tencent': strings.tencentMirror,
    'custom': strings.customMirror,
  };
  String _componentName(String engine, Json item) => switch (item['id']) {
    'emulator' => strings.componentEmulator,
    'next-emulator' => strings.componentNextEmulator,
    'system-image' =>
      engine == 'next' ? strings.android17Image : strings.componentAndroidImage,
    'platform-tools' => strings.componentPlatformTools,
    _ => val(item['name'], val(item['id'])),
  };

  bool apkReady(Json x) => m.live && !m.expired && canInstallApk(x);

  TargetedActions _toolsForPage() {
    final page = _paneAbort;
    return TargetedActions(
      m.actions,
      () => mounted && identical(page, _paneAbort),
    );
  }

  void _toolReceipt(ActionReceipt? receipt) {
    if (!mounted || receipt == null) return;
    if (receipt.tasks.length == 1) {
      _notifyTask(receipt.tasks.single, receipt.source);
    } else {
      notice(strings.taskNotAcknowledged, failure: true);
    }
  }

  Future<void> installApk(Json row) async {
    if (!apkReady(row)) return;
    final target = InstanceTarget.capture(m.sessionKey, row);
    final tools = _toolsForPage();
    await run(() async {
      final file = await pickApk(
        strings,
        strings.instanceLabel(row),
        target.index,
      );
      if (file == null || !tools.current) return;
      ApkSelection? reviewed;
      if (Platform.isMacOS) {
        reviewed = await inspectApk(file);
        if (reviewed == null) throw Problem(strings.nextMacApkError);
        if (!tools.current ||
            !await confirm(
              strings.installOn(strings.instanceLabel(row)),
              '${path.basename(file)}\n\n${strings.nextMacInstallWarning}',
              ok: strings.installApk,
            )) {
          return;
        }
      }
      _toolReceipt(await tools.install(target, file, reviewed: reviewed));
    }, key: 'install-picker:${target.index}');
  }

  Future<void> upload(
    String title,
    String route, {
    List<String> formats = const [],
  }) async {
    if (!m.live || m.expired) return;
    final lease = m.actions;
    final page = _paneAbort;
    bool current() => mounted && lease.writable && identical(page, _paneAbort);
    final files = await openFiles(
      acceptedTypeGroups: formats.isEmpty
          ? const []
          : [XTypeGroup(label: title, extensions: formats)],
    );
    if (files.isEmpty || !current()) return;
    if (!await confirm(
      title,
      strings.trustedFilesWarning(files.map((f) => f.name).join('\n')),
      ok: strings.continueAction,
    )) {
      return;
    }
    if (!current()) return;
    await mutate(route, files: files.map((f) => f.path).toList());
  }

  Widget _requiredComponent(String engine, Json item) => line(
    item['installed'] == true ? WindowsIcons.check_mark : WindowsIcons.package,
    _componentName(engine, item),
    val(item['version']),
    color: item['installed'] == true ? good : minor,
    action: muted(item['installed'] == true ? strings.ready : strings.missing),
  );

  List<Widget> components() {
    if (m.manualSdkAdvice.isNotEmpty) {
      final engine = m.next ? 'next' : 'classic';
      final key = 'components:manual:$engine';
      return [
        heading(
          strings.engineComponents,
          right: commands([
            button(strings.componentManager, () => openTools('comp')),
            icon(strings.refreshComponents, WindowsIcons.refresh,
                () => refreshRemote(key)),
          ]),
        ),
        SelectableText(val(m.root['sdk'])),
        gap12,
        remote(key, () => m.api.get('/components', {'engine': engine}), (
          result,
        ) {
          final requirements = CreationRequirements.read(
            engine,
            result,
            manualSdk: true,
          );
          if (requirements == null) {
            return muted(strings.requirementsUnavailable);
          }
          final items = rows(result['components']);
          final window = items
              .where(
                (item) => item['id'] == 'window' && item['optional'] == true,
              )
              .firstOrNull;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (requirements.missing.isNotEmpty) Text(m.manualSdkAdvice),
              for (final item in items)
                if (item['optional'] != true) _requiredComponent(engine, item),
              if (engine == 'next' && window != null) ...[
                title(strings.optionalComponents),
                line(
                  WindowsIcons.package,
                  strings.componentNextWindow,
                  val(window['version']),
                  action: muted(
                    window['installed'] == true
                        ? strings.installed
                        : strings.notInstalled,
                  ),
                ),
              ],
            ],
          );
        }),
      ];
    }
    final history = m.jobs
        .where(
          (j) =>
              const {
                'components',
                'playstore-import',
                'ksu-import',
                'framegen-fetch',
              }.contains(j['kind']) &&
              !_jobActive(j),
        )
        .take(4)
        .map((j) => j['id'].toString())
        .join(',');
    final cacheKey = 'components:$platform:$history';
    cache.removeWhere(
      (key, _) => key.startsWith('components:$platform:') && key != cacheKey,
    );
    return [
      heading(
        strings.engineComponents,
        right: commands([
            button(strings.componentManager, () => openTools('comp')),
            button(
              strings.downloadSource,
              openComponentSource,
              busy: busy.contains('component-source'),
              symbol: WindowsIcons.globe,
            ),
            space8,
            icon(
              strings.refreshComponents,
              WindowsIcons.refresh,
              () => refreshRemote(cacheKey),
            ),
          ]),
      ),
      if (m.next) ...[
        tabs(
          ['classic', 'next'],
          platform,
          (id) => id == 'next' ? 'Next' : strings.classic,
          (next) {
            if (next != platform) redraw(() => platform = next);
          },
        ),
        gap12,
      ],
      MotionRegion(
        key: const ValueKey('engine-tab-content'),
        route: platform == 'next' ? 1 : 0,
        role: MotionRole.tab,
        child: remote(
          cacheKey,
          () => m.api.get('/components', {'engine': platform}),
          (result) {
            final all = rows(result['components']);
            final required = all.where((c) => c['optional'] != true);
            final bundled = all.where(
              (c) => const {'launcher', 'ime', 'installer'}.contains(c['id']),
            );
            bool launcher(Json c) =>
                CreationRequirements.bundled.contains(c['id']);
            final requirements = CreationRequirements.read(platform, result);
            if (requirements == null) {
              return muted(strings.requirementsUnavailable);
            }
            final missingApp = requirements.requiresPackage;
            final classicDownloadRetired = platform == 'classic' && m.next;
            final need = requirements.missing.any((c) => !launcher(c));
            final requiredJob = _componentJob('$platform:required');
            final playJob = _componentJob('$platform:play');
            final play = obj(result['play_store']),
                ksu = obj(result['kernelsu']);
            final playSummary = all
                .where(
                  (c) =>
                      c['optional'] == true &&
                      val(c['id']).contains('play-store'),
                )
                .firstOrNull;
            final playReady =
                play['ready'] == true || playSummary?['installed'] == true;
            final requiredBusy =
                _jobActive(requiredJob) ||
                busy.contains('$platform:required') ||
                busy.contains('license:$platform:required');
            final action = missingApp
                ? button(
                    strings.getFullPackage,
                    _openOfficialInstall,
                    primary: true,
                  )
                : !classicDownloadRetired && (need || requiredBusy)
                ? button(
                    requiredBusy
                        ? strings.downloading
                        : _jobFailed(requiredJob)
                        ? strings.retryDownload
                        : platform == 'next' &&
                              required
                                  .where((r) => r['installed'] != true)
                                  .every((r) => r['id'] == 'system-image')
                        ? strings.downloadAndroid17
                        : strings.downloadMissing,
                    m.live && !requiredBusy && !_jobActive(playJob)
                        ? () => download(false)
                        : null,
                    primary: true,
                    busy: requiredBusy,
                    symbol: WindowsIcons.download,
                  )
                : platform == 'next' && m.next && activeCreateDraft == null
                ? button(
                    strings.createNext,
                    canCreate ? createNextInstance : null,
                    primary: true,
                    symbol: WindowsIcons.add,
                  )
                : null;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                heading(strings.requiredComponents, right: action),
                if (activeCreateDraft case final draft?
                    when draft.engine == platform)
                  _createDraftLine(draft),
                if (missingApp) ...[
                  line(
                    WindowsIcons.package,
                    platform == 'next'
                        ? strings.missingNextProgram
                        : strings.missingClassicProgram,
                    strings.programNotDownloadable,
                  ),
                  gap8,
                ],
                _componentProgress(requiredJob),
                for (final item in required) _requiredComponent(platform, item),
                if (bundled.isNotEmpty) ...[
                  gap12,
                  ManagerExpander(
                    animationDuration: motion(MotionSpec.disclosure),
                    animationCurve: MotionSpec.unfold,
                    header: Text(strings.bundledComponents),
                    content: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (final item in bundled)
                          line(
                            WindowsIcons.package,
                            _componentName(platform, item),
                            val(item['version']),
                            reserveDescription: true,
                            action: muted(
                              item['installed'] == true
                                  ? strings.ready
                                  : strings.notBundled,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
                title(strings.optionalComponents),
                _optionalComponent(
                  name: strings.playStore,
                  glyph: WindowsIcons.shopping_cart,
                  installed: playReady,
                  slot: '$platform:play',
                  summary: playReady
                      ? strings.installInInstance
                      : missingApp
                      ? strings.installProgramFirst
                      : classicDownloadRetired
                      ? strings.missing
                      : need
                      ? strings.downloadRequiredHint
                      : strings.optionalInstallHint,
                  details: play,
                  download: classicDownloadRetired
                      ? null
                      : () => download(true),
                  sharedBusy: requiredBusy || missingApp,
                  localImport: platform == 'classic'
                      ? () => upload(
                          strings.importPlayFiles,
                          '/components/import-playstore',
                        )
                      : null,
                ),
                if (platform == 'classic' && result['kernelsu'] != null)
                  _optionalComponent(
                    name: 'KernelSU',
                    glyph: WindowsIcons.developer_tools,
                    installed: ksu['ready'] == true,
                    slot: 'classic:ksu',
                    summary: ksu['ready'] == true
                        ? strings.availableOnSupported
                        : strings.verifyOnlyHint,
                    details: ksu,
                    download: classicDownloadRetired
                        ? null
                        : () => mutate(
                            '/components/fetch-ksu',
                            busyKey: 'classic:ksu',
                            after: (job) => _trackComponent('classic:ksu', job),
                          ),
                    localImport: () => upload(
                      strings.importKernelSuFiles,
                      '/components/import-ksu',
                    ),
                  ),
                if (platform == 'next' &&
                    obj(result['frame_generation'])['supported'] == true &&
                    rows(obj(result['frame_generation'])['runtimes']).isNotEmpty) ...[
                  title(strings.frameGenerationComponents),
                  for (final runtime
                      in rows(obj(result['frame_generation'])['runtimes']))
                    _frameGenRuntimeRow(runtime),
                ],
              ],
            );
          },
          pendingHeight: 212,
          pendingLabel: strings.reading,
        ),
      ),
    ];
  }

  Future<void> openComponentSource() async {
    if (!m.live || m.expired) return;
    final tools = _toolsForPage();
    Json state = {};
    if (await run(() async {
          state = await m.api.get('/components/source');
        }, key: 'component-source') &&
        tools.current) {
      await source(state);
    }
  }

  Json _componentJob(String slot) {
    final id = _componentJobIds[slot];
    return id == null
        ? {}
        : m.jobs.where((j) => j['id'] == id).firstOrNull ?? {};
  }

  bool _jobActive(Json j) => JobSnapshot(j).active;
  bool _jobFailed(Json j) =>
      const {'failed', 'canceled', 'error'}.contains(j['state']);
  void _trackComponent(String slot, Json result) {
    final id = val(result['id']);
    if (id.isNotEmpty) redraw(() => _componentJobIds[slot] = id);
  }

  Widget _componentProgress(Json j) {
    final data = obj(j['progress']);
    final total = (data['total'] as num?) ?? 0;
    final done = (data['done'] as num?) ?? 0;
    final text = _jobFailed(j)
        ? val(
            obj(j['error'])['message'],
            j['state'] == 'canceled'
                ? strings.downloadCanceled
                : strings.downloadFailed,
          )
        : val(data['message'], strings.preparingDownload);
    return MotionPresence(
      child: !_jobActive(j) && !_jobFailed(j)
          ? null
          : MotionRegion(
              route: (j['id'], j['state']),
              child: Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(16, 4, 16, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      safe(text),
                      style: TextStyle(
                        color: _jobFailed(j) ? bad : minor,
                        fontSize: 12,
                      ),
                    ),
                    if (_jobActive(j)) ...[
                      gap8,
                      ManagerProgressBar(
                        value: total > 0
                            ? (100 * done / total).clamp(0.0, 100.0).toDouble()
                            : null,
                        reducedMotion: _reducedMotion(context),
                      ),
                    ],
                  ],
                ),
              ),
            ),
    );
  }

  Widget _frameGenRuntimeRow(Json runtime) {
    final id = val(runtime['id']);
    final name = val(runtime['name'], id.toUpperCase());
    final version = val(runtime['version']);
    final ready = runtime['ready'] == true;
    final bytes = runtime['download_bytes'];
    final slot = 'framegen:$id';
    final job = _componentJob(slot);
    final active = _jobActive(job) || busy.contains(slot);
    final details = [
      if (version.isNotEmpty) version,
      if (!ready && bytes is num && bytes > 0) strings.formatSize(bytes),
      ready ? strings.installed : strings.notInstalled,
    ].join('  ·  ');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        line(
          ready ? WindowsIcons.check_mark : WindowsIcons.video,
          name,
          details,
          action: ready
              ? button(
                  strings.uninstall,
                  m.live && !active ? () => _removeFrameGen(id, name) : null,
                  busy: active,
                )
              : button(
                  active ? strings.downloading : strings.download,
                  m.live && !active ? () => _installFrameGen(id, name) : null,
                  primary: true,
                  busy: active,
                  symbol: WindowsIcons.download,
                ),
        ),
        _componentProgress(job),
      ],
    );
  }

  Future<void> _installFrameGen(String id, String name) async {
    final slot = 'framegen:$id';
    await run(() async {
      final lic = await m.api.get('/components/framegen-license', {'id': id});
      final text = val(lic['license']);
      final sha = val(lic['license_sha256']);
      if (text.isEmpty || sha.isEmpty) {
        throw const Problem.local(ManagerFault.invalidJsonResponse);
      }
      if (!mounted) return;
      final accepted = await showManagerDialog<bool>(
        context: context,
        builder: (dialog) => ManagerDialog(
          title: Text(strings.frameGenLicenseTitle(name)),
          constraints: const BoxConstraints(maxWidth: 560, maxHeight: 520),
          content: SingleChildScrollView(
            child: SelectableText(text, style: const TextStyle(fontSize: 12)),
          ),
          actions: [
            Button(
              onPressed: () => Navigator.pop(dialog, false),
              child: Text(strings.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialog, true),
              child: Text(strings.acceptAndDownload),
            ),
          ],
        ),
      );
      if (accepted != true || !mounted) return;
      await mutate(
        '/components/fetch-framegen',
        body: {'id': id, 'accept_license': true, 'license_sha256': sha},
        busyKey: slot,
        after: (job) => _trackComponent(slot, job),
      );
    }, key: 'license:$slot');
  }

  Future<void> _removeFrameGen(String id, String name) async {
    if (!await confirm(
      strings.removeFrameGenTitle(name),
      strings.removeFrameGenWarning(name),
      ok: strings.uninstall,
    )) {
      return;
    }
    if (!mounted) return;
    await mutate(
      '/components/remove-framegen',
      body: {'id': id},
      busyKey: 'framegen:$id',
      done: strings.removed,
    );
  }

  Widget _optionalComponent({
    required String name,
    required IconData glyph,
    required bool installed,
    required String slot,
    required String summary,
    required Json details,
    required VoidCallback? download,
    VoidCallback? localImport,
    bool sharedBusy = false,
  }) {
    final job = _componentJob(slot);
    final active =
        _jobActive(job) ||
        busy.contains('license:$slot') ||
        busy.contains(slot);
    final failed = _jobFailed(job);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        line(
          installed ? WindowsIcons.check_mark : glyph,
          name,
          summary,
          color: installed ? good : minor,
          action: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (download != null && (!installed || active || failed))
                button(
                  active
                      ? strings.downloading
                      : failed
                      ? strings.retry
                      : strings.download,
                  !m.live || active || sharedBusy ? null : download,
                  busy: active,
                  symbol: WindowsIcons.download,
                ),
              if (installed && !active && !failed) muted(strings.ready),
              if (download == null && !installed && !active && !failed)
                muted(strings.missing),
              space8,
              managerCommandMenu(
                context,
                strings.moreOptions,
                WindowsIcons.more,
                [
                  MenuFlyoutItem(
                    text: Text(strings.viewFiles),
                    onPressed: () => inspect(name, details),
                  ),
                  if (localImport != null)
                    MenuFlyoutItem(
                      text: Text(strings.importLocal),
                      onPressed: active || sharedBusy ? null : localImport,
                    ),
                ],
                compact: true,
              ),
            ],
          ),
        ),
        _componentProgress(job),
      ],
    );
  }

  Future<void> source(Json data) async {
    if (!m.live || m.expired) return;
    final lease = m.actions;
    final page = _paneAbort;
    final values = await form(
      strings.componentSource,
      [
        Field(
          'source',
          strings.mirror,
          initial: val(data['source'], 'auto'),
          choices: sources,
        ),
        Field(
          'mirror_urls',
          strings.customUrls,
          visibleWhen: (v) => v['source'] == 'custom',
          lines: 3,
          initial: ((data['mirror_urls'] ?? []) as List).join('\n'),
        ),
      ],
      validate: (v) {
        if (v['source'] == 'custom' && val(v['mirror_urls']).isEmpty) {
          return strings.enterMirror;
        }
        return null;
      },
    );
    if (values == null ||
        !mounted ||
        !lease.writable ||
        !identical(page, _paneAbort)) {
      return;
    }
    final urls = val(
      values['mirror_urls'],
    ).split('\n').map((s) => s.trim()).where((s) => s.isNotEmpty).toList();
    await mutate(
      '/components/source',
      method: WriteMethod.put,
      body: {
        'source': values['source'],
        'mirror_urls': values['source'] == 'custom' ? urls : <String>[],
      },
    );
  }

  Future<void> download(
    bool play, {
    String? forEngine,
    bool visitComponents = false,
    String? intro,
    Future<void> Function()? useClassic,
    void Function(Json)? afterAccepted,
  }) async {
    if (!m.live || m.expired) return;
    final lease = m.actions;
    final originalPage = _paneAbort;
    final backend = m.api;
    final engine = forEngine ?? platform;
    if (engine == 'classic' && m.next) return;
    final slot = play ? '$engine:play' : '$engine:required';
    bool current() =>
        mounted && lease.writable && identical(originalPage, _paneAbort);
    ComponentPlan? review;
    if (!await run(() async {
      try {
        review = await ComponentPlan.review(
          backend,
          engine: engine,
          play: play,
          current: current,
        );
      } catch (_) {
        if (current()) rethrow;
        return;
      }
      if (current() && review == null) throw Problem(strings.licenseMissing);
    }, key: 'license:$slot')) {
      return;
    }
    final plan = review;
    if (!mounted || !current() || plan == null) return;
    final choice = await reviewComponentLicense(
      context,
      plan,
      intro: intro,
      offerClassic: useClassic != null,
    );
    if (!current()) return;
    if (choice == ComponentChoice.classic && useClassic != null) {
      await useClassic();
      return;
    }
    if (choice != ComponentChoice.download) return;
    if (visitComponents) {
      platform = engine;
      go(1);
    }
    await mutate(
      '/components/fetch',
      busyKey: slot,
      after: (job) {
        _trackComponent(slot, job);
        afterAccepted?.call(job);
      },
      body: plan.acceptedBody(),
    );
  }

  List<Widget> storage() => [
    heading(
      strings.storage,
      sub: strings.storageUsageHint,
      right: button(strings.scanAgain, refreshAll, symbol: FluentIcons.refresh),
    ),
    remote(
      'storage',
      () => m.api.get('/usage'),
      (usage) => StorageOverview(
        report: StorageReport.read(usage),
        canManage: {
          for (final item in m.instances)
            if (item['index'] case final int id) id,
        },
        onManage: openInstance,
      ),
    ),
  ];

  List<Widget> tasks() => [
    heading(
      strings.tasks,
      sub: strings.runningTasks(m.pending),
      right: icon(strings.refreshTasks, FluentIcons.refresh, refreshAll),
    ),
    if (m.jobs.isEmpty)
      empty(FluentIcons.task_list, strings.noTasks, strings.taskHint),
    for (final job in m.jobs)
      MotionRegion(
        key: job['id'] == null ? null : ValueKey(job['id']),
        route: (job['id'], job['state']),
        child: jobRow(job),
      ),
    title(strings.sessionMessages),
    SessionMessages(manager: m),
  ];
  Widget jobRow(Json row) {
    final job = JobSnapshot(row);
    return JobCard(
      job: job,
      reducedMotion: _reducedMotion(context),
      onCancel: job.kind == 'update'
          ? () => cancelUpdateDownload(job)
          : () => postAsk(
        '/jobs/${job.id}/cancel',
        strings.cancelTaskTitle(job.id),
        job.kind == 'start' ? strings.cancelWaitHint : strings.cancelTaskHint,
        source: JobSource.cancellation,
      ),
      onOpenDirectory: () =>
          mutate('/open', body: {'what': 'collect-info', 'job': job.id}),
      onDetails: () => _jobDetails(job),
    );
  }

  Future<void> _jobDetails(JobSnapshot job) => run(() async {
    final lease = m.actions;
    final page = _paneAbort;
    final latest = await lease.preflight('/jobs/${job.id}');
    if (!mounted || !lease.current || !identical(page, _paneAbort)) return;
    if (latest != null &&
        (latest['id'] != job.id || latest['kind'] != job.kind)) {
      throw const Problem.local(ManagerFault.invalidJsonResponse);
    }
    final cached =
        m.jobs.where((row) => row['id'] == job.id).firstOrNull ?? job.raw;
    // A late detail response cannot undo a terminal SSE event in the dialog.
    final effective = JobSnapshot(cached);
    await showJobDetails(
      context,
      effective.terminal || latest == null ? effective : JobSnapshot(latest),
    );
  }, key: 'details:${job.id}');

  List<Widget> diagnostics() {
    final exportJob = m.jobs
        .map(JobSnapshot.new)
        .where((j) => j.kind == 'collect-info' && j.active)
        .firstOrNull;
    final exporting = busy.contains('export-diagnostics');
    final copying = busy.contains('copy-feedback');
    return [
      heading(strings.diagnosticsAndLogs,
          right: button(strings.clPageFeed, () => openTools('feed'))),
      DiagnosticCommands(
        onCopy: m.live && !copying ? _copyFeedback : null,
        onExport: m.live && !exporting && exportJob == null ? collect : null,
        onOpenLogs: m.live
            ? () => mutate('/open', body: {'what': 'logs'})
            : null,
        onCheck: () => redraw(() {
          cache.remove('check');
          recheck = true;
        }),
        onRecent: recentDiagnostics,
        copying: copying,
        exporting: exporting,
        exportJob: exportJob,
      ),
      gap12,
      remote(
        'check',
        () async {
          final q = recheck ? {'refresh': '1'} : null;
          recheck = false;
          return m.api.get('/check', q);
        },
        (result) => DiagnosticsOverview(
          report: DiagnosticReport.read(result),
          onComponents: (kind) {
            platform = kind;
            go(1);
          },
        ),
      ),
    ];
  }

  Future<void> recentDiagnostics() async {
    final page = _paneAbort;
    await run(() async {
      final actions = m.actions;
      final result = await actions.preflight('/diag/recent-instances');
      if (!mounted ||
          result == null ||
          !actions.current ||
          !identical(page, _paneAbort)) {
        return;
      }
      final ids = recentDiagnosticIds(result);
      final id = await showRecentDiagnostics(context, ids, m.instances);
      if (id != null &&
          ids.contains(id) &&
          mounted &&
          actions.current &&
          identical(page, _paneAbort)) {
        await logs('/instances/$id', LogKind.emulator);
      }
    }, key: 'recent-logs');
  }

  Future<void> _copyFeedback() async {
    final session = m.sessionKey;
    await run(() async {
      final data = await m.api.get('/diag/report-config');
      final text = val(data['text']).trim();
      if (text.isEmpty) throw Problem(strings.feedbackFailed);
      if (!mounted || !m.live || m.expired || m.sessionKey != session) return;
      await Clipboard.setData(ClipboardData(text: safe(text)));
      if (mounted) notice(strings.feedbackCopied);
    }, key: 'copy-feedback');
  }

  Future<void> collect() async {
    if (!m.live || m.expired) return;
    final tools = _toolsForPage();
    await run(() async {
      final selection = await chooseDiagnosticTargets(
        context,
        m.sessionKey,
        m.instances,
      );
      if (selection == null || !tools.current) return;
      final dir = await getDirectoryPath(confirmButtonText: strings.exportHere);
      if (dir == null || !tools.current) return;
      _toolReceipt(await tools.export(selection, dir));
    }, key: 'export-diagnostics');
  }

  void _welcomeAppearance() {
    final files = m.welcomeFiles;
    if (files == null || m.connecting || m.connected) return;
    var failed = false;
    showManagerDialog<void>(
      context: context,
      builder: (dialog) => StatefulBuilder(
        builder: (c, redraw) => ManagerDialog(
          constraints: const BoxConstraints(maxWidth: 560),
          title: Text(c.strings.appearanceLanguage),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _appearanceControls(
                  save: (theme, language) {
                    if (m.connected || m.connecting) return;
                    try {
                      files.saveAppearance(theme, language);
                      m.loadWelcome(files);
                      redraw(() => failed = false);
                    } on FileSystemException {
                      redraw(() => failed = true);
                    }
                  },
                ),
                if (failed) Text(c.strings.nextMacPreferences),
              ],
            ),
          ),
          actions: [
            Button(
              onPressed: () => Navigator.pop(c),
              child: Text(c.strings.close),
            ),
          ],
        ),
      ),
    );
  }

  void _selectThemeStyle(ModAvdThemeStyle style) {
    m.setThemeStyle(style);
    widget.onThemeStyleChanged?.call(style);
    final files = m.welcomeFiles;
    if (files != null) {
      try {
        files.saveThemeStyle(style.storageKey);
      } on FileSystemException {
        // Keep the in-memory selection on a read-only profile.
      }
    }
  }

  Widget _appearanceControls({
    void Function(String, String)? save,
  }) => ValueListenableBuilder<ModAvdThemeStyle>(
    valueListenable: m.themeStyle,
    builder: (context, activeStyle, _) => ValueListenableBuilder<UiPreferences>(
      valueListenable: m.uiPreferences,
      builder: (context, preferences, _) {
        final strings = context.strings;
        final themeChoices = {
          'system': strings.followSystem,
          'light': strings.light,
          'dark': strings.dark,
        };
        final styleChoices = {
          ModAvdThemeStyle.fluent.storageKey: strings.themeStyleFluent,
          ModAvdThemeStyle.classic.storageKey: strings.themeStyleClassic,
        };
        final languages = {
          'auto': strings.followSystem,
          'zh-CN': strings.simplifiedChinese,
          'en': 'English',
        };
        final setting = preferences.languageChoice;
        final unsupported = setting != null && !languages.containsKey(setting);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            line(
              FluentIcons.color,
              strings.theme,
              save == null
                  ? strings.themeHint
                  : strings.nextMacWelcomeAppearance,
              action: choice(
                themeChoices,
                preferences.theme ?? '',
                (value) {
                  if (value == preferences.theme) return;
                  if (save != null) {
                    save(value, preferences.languageChoice ?? 'auto');
                    return;
                  }
                  unawaited(run(() => m.writeTheme(value), key: 'shared-theme'));
                },
                width: 164,
                enabled:
                    save != null || (m.live && !busy.contains('shared-theme')),
              ),
            ),
            line(
              FluentIcons.brush,
              strings.themeStyle,
              strings.themeStyleHint,
              action: KeyedSubtree(
                key: const ValueKey('theme-style-choice'),
                child: choice(
                  styleChoices,
                  activeStyle.storageKey,
                  (value) {
                    final next = ModAvdThemeStyle.parse(value);
                    if (next == activeStyle) return;
                    _selectThemeStyle(next);
                  },
                  width: 184,
                ),
              ),
            ),
            if (save == null)
              line(
                FluentIcons.view_dashboard,
                strings.workspaceLayout,
                strings.workspaceLayoutHint,
                action: KeyedSubtree(
                  key: const ValueKey('workspace-layout-choice'),
                  child: choice(
                    {
                      'navigation': strings.navigationLayout,
                      'cards': strings.cardPanelLayout,
                    },
                    'navigation',
                    (value) => m.setCardWorkspace(value == 'cards'),
                    width: 184,
                  ),
                ),
              ),
            line(
              FluentIcons.globe,
              strings.language,
              strings.activeLanguage +
                  (resolveManagerLocale(
                                preferences.language,
                                WidgetsBinding
                                    .instance
                                    .platformDispatcher
                                    .locale,
                              ).languageCode ==
                              'zh' &&
                          preferences.language != null
                      ? strings.simplifiedChinese
                      : preferences.language == null
                      ? strings.reading
                      : 'English') +
                  (unsupported ? strings.languageFallback : ''),
              action: choice(
                {...languages, if (unsupported) setting: strings.otherLanguage},
                setting ?? '',
                (value) {
                  if (value == setting || !languages.containsKey(value)) return;
                  if (save != null) {
                    save(preferences.theme ?? 'system', value);
                    return;
                  }
                  unawaited(
                    run(() => m.writeLanguage(value), key: 'shared-language'),
                  );
                },
                width: 164,
                enabled:
                    save != null ||
                    (m.live && !busy.contains('shared-language')),
              ),
            ),
          ],
        );
      },
    ),
  );

  List<Widget> settings() => [
    heading(
      strings.appSettings,
      sub: '${ModAvdBrand.appName}    ·    v${ModAvdBrand.version}',
      right: commands([
        button(strings.moreManagerSettings, () => openTools('set')),
        button(strings.disconnectService, busy.isEmpty ? disconnect : null),
      ]),
    ),
    line(
      FluentIcons.devices3,
      strings.managerVersion(val(m.info['version'])),
      strings.managerProtocol(
        val(m.root['root']),
        val(m.info['api_version'], val(m.info['protocol'])),
      ),
      action: button(
        strings.openDirectory,
        () => mutate('/open', body: {'what': 'root'}),
      ),
    ),
    _flutterUiUpdateSection(),
    title(strings.appearanceLanguage),
    _appearanceControls(),
    if (m.welcomeFiles != null) _orphanGames(),
    title(strings.managerUpdate),
    remote('update', () => m.api.get('/update'), _updateSection),
    title(strings.usageStatistics),
    remote(
      'boot-count',
      () => m.api.get('/boot-count'),
      (data) {
        final enabled = data['enabled'] != false;
        return line(
          FluentIcons.bar_chart4,
          strings.usageStatistics,
          strings.usageStatisticsHint,
          action: ToggleSwitch(
            checked: enabled,
            onChanged: m.live && !busy.contains('boot-count')
                ? (value) => mutate(
                    '/boot-count',
                    method: WriteMethod.put,
                    body: {'enabled': value},
                    busyKey: 'boot-count',
                    done: strings.saved,
                  )
                : null,
          ),
        );
      },
    ),
    title(strings.shortcuts),
    surface(
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            strings.checkShortcut,
            style: TextStyle(
              fontWeight: FontWeight.w600,
              fontVariations: ManagerTypography.semibold,
            ),
          ),
          gap8,
          ShortcutCheck(
            check: (key) => m.api.post('/boss-keys/check', {'key': key}),
          ),
        ],
      ),
    ),
    HyperlinkButton(
      onPressed: () => view(strings.shortcutSupport, '/boss-keys'),
      child: Text(strings.showReservedKeys),
    ),
    gap20,
    ManagerSettingCard(
      icon: FluentIcons.info,
      title: Text(strings.aboutTitle),
      description: Text(strings.aboutSummary),
      trailing: const Icon(FluentIcons.chevron_right, size: 12),
      onPressed: () => redraw(() => _aboutOpen = true),
    ),
  ];

  List<Widget> aboutPage() => [
    heading(strings.aboutTitle),
    FutureBuilder<Json>(
      future: cache['update'],
      builder: (_, snapshot) => AboutClient(
        managerVersion: val(m.info['version']),
        apiVersion: val(m.info['api_version']),
        packageVersion: m.update?.installed ?? val(snapshot.data?['current_version']),
      ),
    ),
  ];
}
