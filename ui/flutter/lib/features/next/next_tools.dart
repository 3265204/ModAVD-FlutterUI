part of '../../main.dart';

extension NextTools on ShellState {
  Future<void> _nextShortcut(MethodCall call) async {
    if (call.method != 'shortcut' ||
        !mounted ||
        _editor != null ||
        m.connecting ||
        busy.isNotEmpty ||
        ModalRoute.of(context)?.isCurrent != true) {
      return;
    }
    switch (call.arguments) {
      case 'n':
        if (m.live && canCreate) await createNextInstance();
      case 'r':
        if (m.live) {
          refreshAll();
        } else if (!m.connected) {
          await _refreshDiscoveredRoots();
        }
      case 'o':
        final session = m.sessionKey;
        final folder = await getDirectoryPath(
          confirmButtonText: strings.nextMacChooseWorkspace,
        );
        if (folder == null ||
            !mounted ||
            m.connecting ||
            m.sessionKey != session ||
            busy.isNotEmpty) {
          return;
        }
        // Selecting a folder never authorizes starting an executable there.
        if (m.connected) {
          if (!await confirm(strings.disconnectService, folder) ||
              !mounted ||
              m.sessionKey != session ||
              busy.isNotEmpty) {
            return;
          }
          disconnect();
        }
        if (!m.connected) this.folder.text = folder;
    }
  }

  String _nextKey(Json row) => "next:${row['index']}";

  List<Widget> _nextControls(Json x, bool idle) {
    final online = idle && apkReady(x);
    final offline =
        idle &&
        x['status'] == 'offline' &&
        x['running'] == false &&
        allowed(x, 'boot');
    final key = _nextKey(x);
    final ready = online && !busy.contains(key);
    void invoke(Future<void> Function(NextActions) action) {
      unawaited(
        run(() => action(NextActions(m, x, strings, _paneAbort)), key: key),
      );
    }

    return [
      commands([
        if (offline && m.canShowWindow(x))
          button(
            strings.nextMacNewWindow,
            () => invoke((a) async {
              await a.start();
              await a.window();
            }),
          ),
        if (!offline && m.gameSessions) ...[
          if (m.canShowWindow(x))
            button(
              strings.nextMacShow,
              ready ? () => invoke((a) => a.window()) : null,
            ),
          if (allowed(x, 'window_hide'))
            button(
              strings.nextMacHide,
              ready && x['window'] == true
                  ? () => invoke((a) => a.window(hide: true))
                  : null,
            ),
          if (m.canDetachWindow(x))
            button(
              strings.nextMacDetach,
              ready && x['window'] == true
                  ? () => invoke((a) => a.window(detach: true))
                  : null,
            ),
        ],
        if (!offline)
          button(
            strings.nextMacAndroid,
            ready ? () => invoke((a) => a.openSettings()) : null,
          ),
        button(strings.nextMacGames, () => _showInstanceTab(x, DeviceTab.apps)),
      ]),
      line(
        FluentIcons.plug,
        strings.nextMacMaa,
        strings.nextMacMaaTip,
        action: button(
          strings.nextMacExport,
          ready && val(x['created_at']).isNotEmpty
              ? () => invoke(_exportMaa)
              : null,
        ),
      ),
    ];
  }

  Future<String> _rootId() async {
    final id = await nextBridge.invokeMethod<String>(
      'identity',
      m.installationRoot,
    );
    if (id == null || id.isEmpty) throw Problem(strings.nextMacUnavailable);
    return id;
  }

  Future<void> _exportMaa(NextActions action) async {
    final parent = await getDirectoryPath(
      confirmButtonText: strings.nextMacExport,
    );
    if (parent == null || !action.current) return;
    final Map<String, String>? pair;
    try {
      final id = await _rootId();
      final row = await action.verify();
      pair = await nextBridge.invokeMapMethod<String, String>('exportMaa', {
        'path': m.installationRoot,
        'id': id,
        'parent': parent,
        'slot': row['index'],
        'created': row['created_at'],
        'serial': row['serial'],
        'address': row['adb_address'],
        for (final field in [
          'port_base',
          'adb_server_port',
          'script_adb_server_port',
          'adb_exe',
        ])
          field: m.root[field],
      });
    } on PlatformException catch (e) {
      throw Problem(switch (e.code) {
        'exists' => strings.nextMacExists,
        'ports' => strings.nextMacPorts,
        'stale' => strings.instanceChanged,
        _ => strings.nextMacExportError,
      });
    }
    if (!action.current) return;
    final adb = pair?['path'], serial = pair?['serial'];
    if (adb == null || serial == null) {
      throw Problem(strings.nextMacExportError);
    }
    await action.verify();
    if (!mounted || !action.current) return;
    await showManagerDialog<void>(
      context: context,
      builder: (c) => ManagerDialog(
        constraints: const BoxConstraints(maxWidth: 560),
        title: Text(strings.nextMacMaa),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(strings.nextMacMaaHelp),
              gap12,
              SelectableText(adb),
              gap8,
              SelectableText(serial),
              gap12,
              commands([
                button(
                  strings.nextMacCopyAdb,
                  () => Clipboard.setData(ClipboardData(text: adb)),
                ),
                button(
                  strings.nextMacCopySerial,
                  () => Clipboard.setData(ClipboardData(text: serial)),
                ),
              ]),
            ],
          ),
        ),
        actions: [button(strings.close, () => Navigator.pop(c))],
      ),
    );
  }

  ClientFiles get _gameFiles => m.welcomeFiles ?? ViewPreference.local;

  Widget _withGames(
    Widget Function(String root, Iterable<GameShortcut> entries) draw,
  ) => remote(
    'games',
    () async {
      try {
        return {'root': await _rootId(), 'list': _gameFiles.games()};
      } on PlatformException {
        throw Problem(strings.nextMacUnavailable);
      } on Object {
        throw Problem(strings.nextMacPreferences);
      }
    },
    (result) {
      final root = result['root'] as String;
      final entries = result['list'] as List<GameShortcut>;
      return draw(root, entries.where((s) => s.device.root == root));
    },
  );

  void _saveGame(GameShortcut entry, {bool remove = false}) {
    try {
      _gameFiles.changeGame(entry, remove: remove);
      refreshRemote('games');
    } on Object {
      throw Problem(strings.nextMacPreferences);
    }
  }

  // Settings remains reachable even when the last instance was removed.
  Widget _orphanGames() => _withGames((_, entries) {
    final stale = entries.where((s) => s.orphaned(m.instances));
    if (!m.live || m.expired || stale.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        title(strings.nextMacGames),
        muted(strings.nextMacLegacy),
        for (final s in stale)
          line(
            FluentIcons.game,
            s.label,
            '#${s.device.index} · ${s.target}',
            action: button(
              strings.nextMacRemoveGame,
              () => run(() async => _saveGame(s, remove: true), key: 'games'),
            ),
          ),
      ],
    );
  });

  Widget _nextGames(Json x) {
    final index = x['index'] as int, created = val(x['created_at']);
    final key = _nextKey(x);
    final available =
        m.live &&
        !m.expired &&
        !busy.contains(key) &&
        val(x['busy']).isEmpty &&
        (apkReady(x) ||
            (x['status'] == 'offline' &&
                x['running'] == false &&
                allowed(x, 'boot')));
    return _withGames((root, entries) {
      final device = (root: root, index: index, created: created);
      final games = entries.where((s) => s.device.index == index);

      void play([GameShortcut? shortcut]) {
        unawaited(
          run(() async {
            final action = NextActions(m, x, strings, _paneAbort);
            final request = shortcut == null
                ? await showManagerDialog<GameRequest>(
                    context: context,
                    builder: (_) => GamePicker(
                      item: x,
                      windows: m.canShowWindow(x),
                      newPackage:
                          m.info['install_new_package'] == true &&
                          created.isNotEmpty,
                    ),
                  )
                : GameRequest.existing(
                    shortcut.target,
                    shortcut.label,
                    window: shortcut.window && m.canShowWindow(x),
                  );
            if (request == null || !action.current) return;
            if (await _rootId() != device.root) {
              throw Problem(strings.nextMacUnavailable);
            }
            final launched = await action.play(
              request,
              confirmInstall: (file) => confirm(
                strings.installOn(strings.instanceLabel(x)),
                '${path.basename(file)}\n${request.package}\n\n${strings.nextMacCheckGame}',
                ok: strings.installApk,
              ),
            );
            if (launched &&
                action.current &&
                created.isNotEmpty &&
                shortcut == null) {
              _saveGame(
                GameShortcut(
                  device,
                  request.target,
                  request.label,
                  window: request.window,
                ),
              );
            }
          }, key: key),
        );
      }

      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          line(
            FluentIcons.game,
            strings.nextMacGames,
            busy.contains(key)
                ? strings.nextMacStartingGame
                : strings.nextMacSessionHint,
            action: button(
              strings.nextMacAddGame,
              available ? () => play() : null,
              primary: true,
            ),
          ),
          for (final shortcut in games)
            line(
              FluentIcons.play,
              shortcut.label,
              shortcut.belongsTo(device)
                  ? shortcut.target
                  : strings.nextMacLegacy,
              action: commands([
                if (shortcut.belongsTo(device))
                  button(
                    strings.start,
                    available ? () => play(shortcut) : null,
                  ),
                button(
                  strings.nextMacRemoveGame,
                  busy.contains(key)
                      ? null
                      : () => run(
                          () async => _saveGame(shortcut, remove: true),
                          key: key,
                        ),
                ),
              ]),
            ),
        ],
      );
    });
  }
}
