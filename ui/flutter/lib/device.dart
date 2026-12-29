part of 'main.dart';

extension Device on ShellState {
  Future<void> openLiveViewer(int i) async {
    final row = m.instances.where((x) => x['index'] == i).firstOrNull;
    if (row == null || !m.live || m.expired) return;
    final target = InstanceTarget.capture(m.sessionKey, row);
    await showManagerDialog<void>(
      context: context,
      builder: (_) => LiveViewer(
        m,
        target,
        context.strings.instanceLabel(row),
        () {
          if (!mounted || !m.live || m.expired) return;
          final current = m.instances.where((x) => x['index'] == i).firstOrNull;
          if (current != null &&
              current['status'] == 'offline' &&
              target.matches(m.sessionKey, current)) {
            powerAction(current)?.call();
          }
        },
      ),
    );
  }

  List<Widget> detail() {
    final x = m.instances.where((i) => i['index'] == chosen).firstOrNull;
    if (x == null) {
      return [
        heading(strings.instanceNotFound),
        muted(strings.instanceRemoved),
      ];
    }
    final route = '/instances/$chosen';
    final known = allowed(x, 'known'),
        running = x['running'] == true,
        booted = x['booted'] == true;
    final condition = m.power(x);
    final idle = m.live && val(x['busy']).isEmpty && !condition.phase.changing;
    final pages = [
      DeviceTab.overview,
      if (known) DeviceTab.configuration,
      if (known) DeviceTab.apps,
      if (known) DeviceTab.screen,
      if (known) DeviceTab.system,
      if (m.root['keymap_supported'] == true && allowed(x, 'keymap'))
        DeviceTab.keyMappings,
      DeviceTab.logs,
    ];
    final active = pages.contains(detailTab) ? detailTab : DeviceTab.overview;
    final resume = x['status'] == 'create_failed';
    return [
      heading(
        strings.instanceLabel(x),
        sub: strings.instanceEngine(val(chosen), strings.engineLabel(x)),
        right: commands([
          if (allowed(x, resume ? 'resume' : 'boot'))
            button(
              resume || condition.phase == PowerPhase.failed
                  ? strings.retry
                  : running
                  ? strings.shutDown
                  : strings.start,
              powerAction(x),
              primary: !running,
              symbol: running ? FluentIcons.power_button : FluentIcons.play,
            ),
        ]),
      ),
      Row(
        children: [
          PowerMark(condition),
          if (condition.phase.changing) ...[
            space12,
            SizedBox(
              width: 180,
              child: ManagerProgressBar(
                value: condition.progress == null
                    ? null
                    : condition.progress! * 100,
                reducedMotion: _reducedMotion(context),
              ),
            ),
          ],
        ],
      ),
      gap12,
      tabs(
        pages,
        active,
        (tab) => tab.label(strings),
        (tab) => _showInstanceTab(x, tab),
      ),
      gap20,
      MotionRegion(
        key: const ValueKey('instance-tab-content'),
        route: active.index,
        role: MotionRole.tab,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: switch (active) {
            DeviceTab.configuration => [_instanceConfigPane(x)],
            DeviceTab.apps => apps(x, route, booted),
            DeviceTab.screen => screen(x, booted),
            DeviceTab.system => system(x, route, booted),
            DeviceTab.keyMappings => keymaps(x, route),
            DeviceTab.logs => [
              InstanceLogs(
                onEmulator: () => logs(route, LogKind.emulator),
                onAndroid: () => logs(route, LogKind.logcat),
                onFolder: () => mutate('/open', body: {'what': 'logs'}),
                diagnosticsAvailable: allowed(x, 'diagnostics'),
                diagnosticsEnabled: x['diagnostics'] is bool
                    ? x['diagnostics']
                    : null,
                onReviewDiagnostics:
                    m.live && !m.expired && !busy.contains('action')
                    ? () => diagnose(x)
                    : null,
              ),
            ],
            _ => [
              InstanceOverview(
                instance: x,
                copyAddress: !m.live
                    ? null
                    : (address) => run(() async {
                        await Clipboard.setData(ClipboardData(text: address));
                        if (mounted) notice(strings.addressCopied);
                      }, key: 'copy-adb'),
              ),
              if (Platform.isLinux &&
                  x['engine'] == 'next' &&
                  allowed(x, 'game_rate'))
                _gameRate(x, route, booted && running),
              if (val(x['creation_error']).isNotEmpty)
                strip(safe(x['creation_error']), bad),
              title(strings.instanceActions),
              commands([
                if (val(x['path']).isNotEmpty)
                  button(
                    strings.openInstanceFolder,
                    () => mutate(
                      '/open',
                      body: {'what': 'instance', 'index': x['index']},
                    ),
                    symbol: FluentIcons.folder_open,
                  ),
                if (allowed(x, 'boot'))
                  button(
                    strings.launchAppMenu,
                    idle && !running ? () => launch(route) : null,
                  ),
                if (allowed(x, 'clone'))
                  button(
                    strings.cloneMenu,
                    idle && !running ? () => clone(x, route) : null,
                    symbol: FluentIcons.copy,
                  ),
                if (allowed(x, 'compact'))
                  button(
                    strings.compactDisk,
                    idle && !running
                        ? () => postAsk(
                            '$route/disk-compact',
                            strings.compactDiskTitle(strings.instanceLabel(x)),
                            strings.compactDiskWarning,
                          )
                        : null,
                  ),
                if (x['bridge_recovery'] == true && allowed(x, 'bridge'))
                  button(
                    strings.restoreBridge,
                    idle && !running
                        ? () => postAsk(
                            '$route/bridge-restore',
                            strings.restoreBridgeTitle,
                            strings.restoreBridgeWarning,
                          )
                        : null,
                  ),
                if (running && (idle || x['closing_itself'] == true))
                  button(
                    strings.forceShutdownMenu,
                    () => postAsk(
                      '$route/stop',
                      strings.forceShutdownTitle,
                      strings.forceShutdownWarning,
                      body: {'force': true},
                    ),
                  ),
                if (x['status'] == 'creating')
                  button(
                    strings.cancelCreationMenu,
                    () => postAsk(
                      '$route/stop',
                      strings.cancelCreationTitle,
                      strings.cancelCreationWarning,
                      body: {'cancel_create': true},
                    ),
                  ),
              ]),
              title(strings.removeInstance),
              line(
                FluentIcons.delete,
                strings.deleteInstanceMenu(strings.instanceLabel(x)),
                strings.backupBeforeDelete,
                color: bad,
                action: button(
                  strings.deleteMenu,
                  !running && idle ? () => remove(x, route) : null,
                ),
              ),
            ],
          },
        ),
      ),
    ];
  }

  Future<void> _showInstanceTab(Json row, DeviceTab tab) async {
    if (tab == detailTab) return;
    if (_editorInline && _editorBuilder != null && !await _closeEditor(null)) {
      return;
    }
    if (!mounted || chosen != row['index']) return;
    redraw(() {
      detailTab = tab;
      releasePane();
    });
    if (tab == DeviceTab.configuration) await editInstance(row);
  }

  Widget _instanceConfigPane(Json row) {
    if (_editorBuilder case final builder? when _editorInline) {
      return builder(context, (result) async {
        if (!await _closeEditor(result)) return;
        if (result == null &&
            mounted &&
            chosen == row['index'] &&
            detailTab == DeviceTab.configuration) {
          redraw(() => detailTab = DeviceTab.overview);
        }
      });
    }
    if (busy.contains('detail') || busy.contains('save-instance')) {
      return Align(
        alignment: AlignmentDirectional.centerStart,
        child: _readProgress(context, ring: true),
      );
    }
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: button(
        strings.loadConfiguration,
        m.live ? () => editInstance(row) : null,
      ),
    );
  }

  Future<void> remove(Json x, String route) async {
    final target = InstanceTarget.capture(m.sessionKey, x);
    final backend = m.api;
    bool active() =>
        mounted &&
        m.live &&
        !m.expired &&
        chosen == target.index &&
        identical(m.sessionKey, target.session);
    final key = '#${x['index']}';
    final confirmed = await showManagerDialog<bool>(
      context: context,
      builder: (dialog) => CallbackShortcuts(
        bindings: {
          const SingleActivator(LogicalKeyboardKey.escape): () =>
              Navigator.pop(dialog, false),
        },
        child: ManagerDialog(
          constraints: const BoxConstraints(maxWidth: 480),
          title: Text(
            strings.permanentDeleteTitle(val(key), strings.instanceLabel(x)),
          ),
          content: Text(strings.permanentDeleteWarning),
          actions: [
            Button(
              autofocus: true,
              onPressed: () => Navigator.pop(dialog, false),
              child: Text(strings.cancel),
            ),
            Button(
              onPressed: () => Navigator.pop(dialog, true),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  WindowsIcon(
                    WindowsIcons.delete,
                    size: 14,
                    color: dialog.tokens.criticalInk,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    strings.deletePermanently,
                    style: TextStyle(
                      color: dialog.tokens.criticalInk,
                      fontWeight: FontWeight.w600,
                      fontVariations: ManagerTypography.semibold,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
    if (confirmed != true || !mounted) return;
    // Reject stale dialogs after external renames, replacement or boot.
    if (!await run(() async {
      if (!active()) throw Problem(strings.instanceChanged);
      final now = await backend.get(route);
      if (!active() ||
          !target.matches(m.sessionKey, now) ||
          now['path'] != x['path'] ||
          now['title'] != x['title'] ||
          now['running'] != false ||
          val(now['busy']).isNotEmpty) {
        throw Problem(strings.instanceChanged);
      }
    })) {
      return;
    }
    if (!active()) return;
    await mutate(
      route,
      method: WriteMethod.delete,
      query: {'confirm': '1'},
      onCurrentPage: (_) => go(0),
      done: strings.instanceDeleted(val(key)),
    );
  }

  Future<void> clone(Json x, String route) async {
    final values = await form(
      strings.cloneInstanceTitle(strings.instanceLabel(x)),
      [Field('title', strings.newName, hint: strings.autoNameHint)],
      hint: strings.cloneWarning,
      ok: strings.clone,
    );
    if (values != null) await mutate('$route/clone', body: values);
  }

  Future<void> launch(String route) async {
    final values = await form(strings.launchApp, [
      Field(
        'launch',
        strings.packageActivity,
        hint: 'com.android.settings',
        required: true,
      ),
    ], ok: strings.start);
    if (values != null) await mutate('$route/start', body: values);
  }

  Future<void> logs(String route, LogKind kind) => run(() async {
    final session = m.sessionKey;
    final result = await m.api.request(
      'GET',
      '$route/log',
      query: {'kind': kind.name, 'lines': '300'},
      plain: true,
    );
    if (!mounted || !identical(m.sessionKey, session)) return;
    await showInstanceLog(
      context,
      title: kind == LogKind.emulator
          ? strings.emulatorLog
          : strings.androidLog,
      text: result is String ? result : '',
      kind: kind,
    );
  }, key: 'instance-log:$route:${kind.name}');
  Future<void> diagnose(Json instance) async {
    final page = _paneAbort;
    final session = m.sessionKey;
    bool visible() =>
        mounted &&
        identical(session, m.sessionKey) &&
        identical(page, _paneAbort) &&
        chosen == instance['index'] &&
        detailTab == DeviceTab.logs;

    await run(() async {
      final plan = await DiagnosticChange.prepare(m.actions, instance, visible);
      if (plan == null || !plan.current) return;
      final preview = plan.preview;
      final details = [
        '${strings.instanceLabel(instance)} · #${plan.index}',
        if (preview == null)
          strings.diagnosticsPrivacy
        else ...[
          strings.diagnosticsCleanup(
            preview.files,
            strings.formatSize(preview.bytes),
          ),
          strings.diagnosticsPoolNotice,
        ],
      ];
      final agreed = await confirm(
        plan.enabling
            ? strings.enableDiagnosticsTitle
            : strings.disableDiagnosticsTitle,
        details.join('\n\n'),
      );
      if (!agreed || !plan.current) return;
      final result = await plan.confirm();
      if (result == null || !mounted || !identical(session, m.sessionKey)) {
        return;
      }
      if (visible()) {
        final actual = result.actual;
        final status = !result.confirmed
            ? strings.changeUnconfirmed
            : plan.enabling
            ? strings.diagnosticsEnabled
            : actual == null
            ? strings.diagnosticsOffUncounted
            : strings.diagnosticsCleaned(
                actual.files,
                strings.formatSize(actual.bytes),
              );
        notice(
          [status, if (result.warnings.isNotEmpty) result.warnings].join('\n'),
          failure: !result.confirmed || result.warnings.isNotEmpty,
        );
        redraw(releasePane);
      }
      try {
        await m.refresh();
      } catch (_) {
        if (mounted && identical(session, m.sessionKey)) {
          notice(strings.refreshIncomplete, failure: true);
        }
      }
    });
  }

  List<Widget> apps(Json x, String route, bool online) => [
    line(
      FluentIcons.package,
      strings.installApk,
      apkReady(x) ? strings.chooseApkHint : strings.startToInstall,
      action: button(
        strings.chooseFile,
        apkReady(x) ? () => installApk(x) : null,
        primary: true,
      ),
    ),
    if (m.root['game_import_supported'] == true)
      line(
        FluentIcons.copy,
        strings.importGameFromEmulator,
        strings.gameSourceHint,
        action: button(strings.chooseSource, () => importGame(x, route)),
      ),
    if (allowed(x, 'app_proxy')) ...[
      title(strings.appProxy),
      remote('$route/proxy', () => m.api.get('$route/proxy'), (r) {
        final state = ProxyState.read(
          r,
          online: online,
          event: m.proxy.containsKey('marks') ? m.proxy : null,
        );
        return line(
          FluentIcons.globe,
          strings.proxyStatus(state.status),
          strings.selectedApps(state.count, state.detail),
          color: state.needsAttention ? bad : null,
          action: button(strings.configureMenu, () => proxy(route, r)),
        );
      }),
      commands([
        button(
          strings.readSystemProxy,
          () => _proxyReport(x, ProxyReportKind.suggestion),
        ),
        button(
          strings.testAddress,
          () => _proxyReport(x, ProxyReportKind.probe),
        ),
        button(
          strings.proxyDetails,
          () => _proxyReport(x, ProxyReportKind.details),
        ),
      ]),
    ],
    title(strings.installedApps),
    line(
      FluentIcons.all_apps,
      strings.appList,
      online ? strings.readAppsHint : strings.startAndroidFirst,
      action: button(strings.view, online ? () => packages(route) : null),
    ),
  ];
  Widget _gameRate(Json x, String route, bool online) {
    if (!online || !m.live || m.expired) {
      return line(
        WindowsIcons.speed_high,
        strings.gameRateTitle,
        online ? strings.gameRateUnknown : strings.gameRatePolicy,
      );
    }
    final path = '$route/game-rate';
    final cacheKey = "$path/${x['pid']}";
    return remote(
      cacheKey,
      () async {
        try {
          return await m.api.get(path);
        } on Problem {
          return <String, dynamic>{};
        }
      },
      (value) {
        final valid = value['index'] == x['index'];
        final rate = valid ? value['active_hz'] : null;
        final status = switch (valid ? value['state'] : null) {
          'disabled' => strings.gameRateDisabled,
          'default' => strings.gameRateDefault,
          'unsupported' => strings.gameRateUnsupported,
          _ => strings.gameRateUnknown,
        };
        return line(
          WindowsIcons.speed_high,
          strings.gameRateTitle,
          [
            if (rate is num && rate.isFinite && rate > 0 && rate <= 1001)
              strings.gameRateActive(
                rate.toStringAsFixed(rate % 1 == 0 ? 0 : 3),
              ),
            status,
          ].join(' · '),
          action: button(strings.refresh, () => refreshRemote(cacheKey)),
        );
      },
    );
  }

  Future<void> packages(String route) async {
    await run(() async {
      final packages = rows((await m.api.get('$route/packages'))['packages']);
      await inspect(
        strings.installedAppCount(packages.length),
        packages
            .map(
              (p) =>
                  '${val(p["name"], strings.unnamed)}   ${p["package"]}    UID ${p["uid"]}',
            )
            .join('\n'),
      );
    });
  }

  Future<void> proxy(String route, Json prior) async {
    final row = m.instances
        .where((item) => item['index'] == chosen)
        .firstOrNull;
    if (row == null || prior['index'] != chosen) return;
    final target = InstanceTarget.capture(m.sessionKey, row);
    final values = await form(
      strings.appProxy,
      [
        Field(
          'enabled',
          strings.enable,
          initial: prior['enabled'] == true,
          choices: switches,
        ),
        Field(
          'server',
          strings.proxyServer,
          initial: val(prior['server']),
          hint: strings.proxyServerHint,
        ),
        Field(
          'apps',
          strings.packageList,
          initial: (prior['apps'] as List? ?? []).join('\n'),
          lines: 5,
        ),
      ],
      changes: true,
      hint: strings.proxyWarning,
      validate: (v) =>
          val(v['server']).contains('@') ? strings.noProxyCredentials : null,
    );
    if (values == null || values.isEmpty) return;
    if (values.containsKey('apps')) {
      values['apps'] = val(values['apps'])
          .split('\n')
          .map((a) => a.trim())
          .where((a) => a.isNotEmpty)
          .toSet()
          .toList();
    }
    if (!mounted) return;
    final current = m.instances
        .where((item) => item['index'] == chosen)
        .firstOrNull;
    if (!target.matches(m.sessionKey, current) || prior['index'] != chosen) {
      notice(strings.instanceChanged, failure: true);
      return;
    }
    await mutate(
      '$route/proxy',
      method: WriteMethod.put,
      body: values,
      after: (result) {
        if (result['index'] != prior['index']) {
          notice(strings.changeUnconfirmed, failure: true);
          return;
        }
        final state = ProxyState.read(
          result,
          online: result['applied'] == 'now',
        );
        final text = strings.proxyStatus(state.status);
        notice(
          state.detail.isEmpty ? text : '$text\n${state.detail}',
          failure: state.needsAttention,
        );
      },
    );
  }

  Future<void> _proxyReport(Json instance, ProxyReportKind kind) async {
    if (!m.live || m.expired || chosen != instance['index']) return;
    final target = InstanceTarget.capture(m.sessionKey, instance);
    final actions = m.actions;
    final page = _paneAbort;
    Json? current() {
      if (!mounted ||
          !actions.writable ||
          !identical(page, _paneAbort) ||
          detailTab != DeviceTab.apps ||
          chosen != target.index) {
        return null;
      }
      final row = m.instances
          .where((item) => item['index'] == target.index)
          .firstOrNull;
      return target.matches(m.sessionKey, row) ? row : null;
    }

    await run(() async {
      final Json? result;
      switch (kind) {
        case ProxyReportKind.suggestion:
          result = await actions.preflight('/proxy/suggest');
        case ProxyReportKind.details:
          result = await actions.preflight('/instances/${target.index}/proxy');
          if (result != null && result['index'] != target.index) {
            throw const Problem.local(ManagerFault.instanceTargetChanged);
          }
        case ProxyReportKind.probe:
          final values = await form(
            strings.testProxy,
            [Field('server', strings.managedProxyAddress, required: true)],
            hint: strings.proxyTestHint,
            validate: (v) => val(v['server']).contains('@')
                ? strings.noProxyCredentials
                : null,
            ok: strings.testAction,
          );
          if (values == null || current() == null) return;
          final receipt = await actions.submit('/proxy/probe', body: values);
          result = receipt?.response;
      }
      final fresh = current();
      if (!mounted || fresh == null || result == null) return;
      await showProxyReport(
        context,
        ProxyReport(
          kind,
          result,
          online: fresh['booted'] == true && fresh['running'] == true,
          marks: m.proxy.containsKey('marks') ? m.proxy : null,
        ),
      );
    }, key: 'proxy-report');
  }

  List<Widget> screen(Json x, bool online) => [
    line(
      FluentIcons.screen,
      strings.viewScreen,
      strings.screenControlHint,
      action: button(
        strings.viewScreen,
        m.live ? () => openLiveViewer(x['index'] as int) : null,
        primary: true,
      ),
    ),
    if (online)
      button(
        strings.saveScreenshot,
        m.live ? () => _saveScreenshot(x) : null,
        symbol: WindowsIcons.save,
      ),
  ];

  Future<void> _saveScreenshot(Json row) async {
    final index = row['index'] as int;
    final session = m.sessionKey;
    final target = InstanceTarget.capture(session, row);
    final output = await getSaveLocation(
      suggestedName: 'ModAVD-$index.png',
      acceptedTypeGroups: const [
        XTypeGroup(label: 'PNG', extensions: ['png']),
      ],
    );
    if (output == null ||
        !mounted ||
        !m.live ||
        m.expired ||
        m.sessionKey != session) {
      return;
    }
    bool sameRun() => m.instances.any(
      (item) =>
          target.matches(m.sessionKey, item, sameProcess: true) &&
          item['status'] == 'online',
    );
    await run(() async {
      if (!sameRun()) throw Problem(strings.captureInstanceChanged);
      final done = Completer<void>();
      final bytes = await m.preview(index, done.future);
      if (!sameRun() || !mounted || m.sessionKey != session) return;
      await File(output.path).writeAsBytes(bytes);
      if (mounted) notice(strings.screenshotSaved);
    }, key: 'save-shot');
  }

  Widget _glesSwitch(Json item, String route, bool checked) {
    final index = item['index'];
    final key = 'gles32:$index';
    final job = m.jobs
        .where(
          (job) =>
              job['index'] == index &&
              const {'gles32-on', 'gles32-off'}.contains(job['kind']),
        )
        .firstOrNull;
    final pending = busy.contains(key) || (job != null && _jobActive(job));
    final noBridge = !checked && item['bridge'] == 'off';
    final enabled =
        m.live &&
        !m.expired &&
        !pending &&
        !noBridge &&
        val(item['busy']).isEmpty &&
        !m.power(item).phase.changing;
    final failure = job?['state'] == 'failed' ? obj(job?['error']) : null;
    final hint = pending
        ? strings.applying
        : noBridge
        ? strings.bridgeRequired
        : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(
          label: strings.experimentalGles,
          child: ToggleSwitch(
            checked: checked,
            onChanged: !enabled
                ? null
                : (value) => _setGles(item, route, value, key),
          ),
        ),
        if (hint != null) Tooltip(message: hint, child: Text(hint)),
        if (failure != null && !pending)
          Tooltip(
            message: val(failure['message'], strings.changeUnconfirmed),
            child: Text(strings.applyFailed, style: TextStyle(color: bad)),
          ),
      ],
    );
  }

  Future<void> _setGles(
    Json item,
    String route,
    bool requested,
    String key,
  ) async {
    if (requested == (item['gles32'] == true) ||
        !m.live ||
        m.expired ||
        busy.contains(key)) {
      return;
    }
    final session = m.sessionKey;
    final running = item['running'] == true;
    if (running &&
        !await confirm(
          strings.restartToApply,
          strings.restartWarning,
          ok: strings.restartAndApply,
        )) {
      return;
    }
    if (!mounted || !m.live || m.expired || session != m.sessionKey) return;
    final current = m.instances
        .where((x) => x['index'] == item['index'])
        .firstOrNull;
    if (current == null ||
        current['path'] != item['path'] ||
        val(current['busy']).isNotEmpty ||
        (!running && current['running'] == true)) {
      return;
    }
    await mutate('$route/gles32-${requested ? 'on' : 'off'}', busyKey: key);
  }

  List<Widget> system(Json x, String route, bool booted) {
    final play = x['play_store'] == true || x['play_store_partial'] == true,
        ksu = x['kernelsu'] == true,
        gles = x['gles32'] == true;
    return [
      muted(strings.componentsWarning, 13),
      gap12,
      if (allowed(x, 'play_store')) ...[
        line(
          FluentIcons.package,
          strings.playStore,
          x['play_store_partial'] == true
              ? strings.incompleteInstallStatus
              : play
              ? strings.installed
              : strings.notInstalled,
          action: button(
            play ? strings.removeMenu : strings.installMenu,
            () => postAsk(
              '$route/playstore-${play ? 'uninstall' : 'install'}',
              '${play ? strings.remove : strings.install} Google Play？',
              play ? strings.playRemovalWarning : strings.playInstallWarning,
            ),
          ),
        ),
        if (play)
          button(
            strings.viewGsfId,
            booted
                ? () => view(strings.gsfPrivacy, '$route/playstore-gsfid')
                : null,
          ),
      ],
      if (allowed(x, 'gles32')) ...[
        title(strings.graphicsCompatibility),
        line(
          FluentIcons.screen,
          strings.experimentalGles,
          strings.graphicsHint,
          action: _glesSwitch(x, route, gles),
        ),
      ],
      if (allowed(x, 'kernelsu')) ...[
        title('KernelSU'),
        line(
          FluentIcons.developer_tools,
          'KernelSU',
          ksu ? strings.installed : strings.rootWarning,
          action: button(
            ksu ? strings.uninstallMenu : strings.installMenu,
            () => postAsk(
              '$route/ksu-${ksu ? 'uninstall' : 'install'}',
              ksu ? strings.removeKernelSuTitle : strings.installKernelSuTitle,
              ksu
                  ? strings.kernelSuRemovalHint
                  : strings.kernelSuInstallWarning,
              body: ksu ? {'purge': false} : {},
            ),
          ),
        ),
        if (ksu)
          commands([
            button(
              strings.moduleList,
              booted
                  ? () => view(strings.moduleList, '$route/ksu-modules')
                  : null,
            ),
            button(
              strings.installModuleMenu,
              booted
                  ? () => upload(
                      strings.installTrustedModule,
                      '$route/ksu-modules/install',
                      formats: ['zip'],
                    )
                  : null,
            ),
            button(
              strings.removeModuleMenu,
              booted ? () => removeModule(route) : null,
            ),
          ]),
      ],
      if (!allowed(x, 'play_store') &&
          !allowed(x, 'gles32') &&
          !allowed(x, 'kernelsu'))
        muted(strings.noSystemComponents),
    ];
  }

  Future<void> removeModule(String route) async {
    final field = await form(strings.removeModule, [
      Field('id', strings.moduleId, required: true),
    ], ok: strings.continueAction);
    if (field != null) {
      await postAsk(
        '$route/ksu-modules/remove',
        strings.removeModuleTitle,
        strings.moduleIdValue(val(field['id'])),
        body: field,
      );
    }
  }
}
