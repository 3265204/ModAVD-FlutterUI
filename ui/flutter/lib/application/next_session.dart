import 'dart:convert';
import 'dart:typed_data';

import '../domain/next_games.dart';
import '../domain/next_workspace.dart';
import '../domain/values.dart';
import '../transport/next_cli.dart';

/// Protocol 2 over the Manager bundled with the Flutter runner. Every operation
/// is scoped to one root and one observed instance, independent of selection.
final class NextSession {
  NextSession._(
    this.host,
    this.root,
    this.version,
    this.windows,
    this.newPackage,
  );
  final NextHost host;
  final Workspace root;
  final String version;
  final bool windows, newPackage;

  static Future<NextSession> connect(
    NextHost host,
    String path, {
    String? expectedId,
  }) async {
    final info = await host.request('inspect', {'path': path});
    final id = info['id'];
    if (id is! String ||
        id.isEmpty ||
        (expectedId != null && expectedId != id)) {
      throw NextError.workspace;
    }
    final root = (path: path, id: id);
    final replies = await Future.wait([
      host.run(root, ['version']),
      host.run(root, ['help', 'start']),
      host.run(root, ['help', 'install']),
    ]);
    final version = replies.first['version'];
    if (replies.first['protocol'] != 2 ||
        version is! String ||
        !RegExp(r'^[0-9A-Za-z.+-]{1,40}$').hasMatch(version)) {
      throw NextError.bundle;
    }
    return NextSession._(
      host,
      root,
      version,
      hasFlag(replies[1], 'start', '--window'),
      hasFlag(replies[2], 'install', '--new-package'),
    );
  }

  Future<Json> _inspect() async {
    final info = await host.request('inspect', {'path': root.path});
    if (info['id'] != root.id || info['births'] is! Json) {
      throw NextError.workspace;
    }
    return obj(info['births']);
  }

  Future<NextInventory> list() async {
    final before = await _inspect();
    final data = await host.run(root, ['list']);
    final after = await _inspect();
    final inventory = NextInventory.parse(root, data, after);
    for (final instance in inventory.instances.values) {
      if (before[instance.slot] != after[instance.slot]) throw NextError.stale;
    }
    return inventory;
  }

  Future<NextInstance> _live(
    NextInstance expected, {
    bool allowWindowChange = false,
  }) async =>
      (await list()).match(expected, allowWindowChange: allowWindowChange);

  Future<NextInstance> _confirmed(
    NextInstance before, {
    bool? expectWindow,
    bool stopping = false,
  }) async {
    final status = await host.run(root, ['status', before.slot]);
    final live = (await list()).instances[before.index];
    if (live == null ||
        live.id != before.id ||
        status['index'] != before.index ||
        status['status'] != live.row['status'] ||
        status['running'] != live.running ||
        status['window'] != live.window ||
        (expectWindow != null && live.window != expectWindow) ||
        (stopping
            ? !live.offline
            : !live.online || before.running && live.boot != before.boot)) {
      throw NextError.stale;
    }
    return live;
  }

  Future<({NextInstance instance, NextNotice notice})> _start(
    NextInstance item, {
    required bool window,
    String? target,
  }) async {
    if (window && !windows) throw NextError.window;
    if (!item.editable) throw NextError.busy;
    final result = await host.run(root, [
      if (window && target != null) ...[
        'play',
        item.slot,
        target,
      ] else ...[
        'start',
        item.slot,
        window ? '--window' : '--headless',
        if (target != null) ...['--launch', target],
      ],
    ]);
    final instance = obj(result['instance']);
    if (instance['index'] != item.index ||
        instance['running'] != true ||
        result['launched'] is! bool ||
        instance['window'] is! bool ||
        window && instance['window'] != true) {
      throw NextError.invalid;
    }
    if (target != null) {
      final app = obj(result['app']);
      if (app['ok'] != true || app['package'] != target.split('/').first) {
        throw NextError.game;
      }
    }
    // "play" reports the guest's draw state separately from app launch.
    // A timeout must not cause an installed game to be installed again.
    final notice = window && target != null
        ? switch (obj(result['game'])['window']) {
            'drawn' => NextNotice.drawn,
            'timeout' => NextNotice.drawTimeout,
            'unavailable' => NextNotice.drawUnknown,
            _ => throw NextError.invalid,
          }
        : NextNotice.done;
    return (
      instance: await _confirmed(item, expectWindow: window ? true : null),
      notice: notice,
    );
  }

  Future<NextNotice> power(NextInstance expected, NextOperation action) async {
    final item = await _live(expected);
    if (action.needsWindow && !windows) throw NextError.window;
    switch (action) {
      case NextOperation.start:
      case NextOperation.open:
      case NextOperation.settings:
        try {
          final result = await _start(
            item,
            window: action != NextOperation.start,
            target: action == NextOperation.settings
                ? 'com.android.settings'
                : null,
          );
          return result.notice;
        } on NextError catch (e) {
          if (action == NextOperation.settings && e == NextError.game) {
            throw NextError.settings;
          }
          rethrow;
        }
      case NextOperation.stop:
        if (!item.online) throw NextError.busy;
        final result = await host.run(root, ['stop', item.slot]);
        if (result['index'] != item.index ||
            result['synced'] != true ||
            result['method'] != 'emu_kill') {
          throw NextError.unconfirmedStop;
        }
        await _confirmed(item, expectWindow: false, stopping: true);
      case NextOperation.show:
      case NextOperation.hide:
      case NextOperation.detach:
        if (!item.online || !item.window) throw NextError.stale;
        final result = await host.run(root, ['window', item.slot, action.name]);
        final detach = action == NextOperation.detach;
        if (result['index'] != item.index ||
            result['windows'] != 1 ||
            result['visible'] != (action == NextOperation.show) ||
            (result['detached'] ?? false) != detach) {
          throw NextError.invalid;
        }
        await _confirmed(item, expectWindow: !detach);
      case NextOperation.resume:
        if (!item.resumable) throw NextError.unsupported;
        await _created(['create', '--resume', item.slot], item.index);
      case NextOperation.delete:
        if (!item.offline && !item.failed) throw NextError.busy;
        final result = await host.run(root, ['delete', item.slot, '--yes']);
        if (result['index'] != item.index ||
            result['name'] != item.row['name'] ||
            (await list()).instances.containsKey(item.index)) {
          throw NextError.stale;
        }
      default:
        throw NextError.unsupported;
    }
    return NextNotice.done;
  }

  Future<int> _created(List<String> args, [int? expected]) async {
    final result = await host.run(root, args);
    final index = result['index'];
    if (index is! int ||
        !validSlot(index) ||
        expected != null && index != expected ||
        result['running'] != false ||
        result['window'] != false ||
        result['status'] != 'offline') {
      throw NextError.invalid;
    }
    if ((await list()).instances[index]?.offline != true) throw NextError.stale;
    return index;
  }

  Future<({int index, bool nextBoot})> configure(
    NextInstance? before,
    NextProfile profile,
  ) async {
    if (before == null) {
      if (!(await list()).canCreate) throw NextError.unsupported;
      return (
        index: await _created([
          'create',
          '--engine=next',
          ...profile.options(),
        ]),
        nextBoot: false,
      );
    }
    final item = await _live(before);
    if (!item.editable) throw NextError.busy;
    final args = profile.options(before);
    if (args.isEmpty) return (index: item.index, nextBoot: false);
    final result = await host.run(root, ['set', item.slot, ...args]);
    if (obj(result['instance'])['index'] != item.index ||
        result['applies_next_boot'] is! bool ||
        (await list()).instances[item.index]?.id != item.id) {
      throw NextError.stale;
    }
    return (index: item.index, nextBoot: result['applies_next_boot'] as bool);
  }

  Future<void> _install(
    NextInstance item,
    String path, {
    String? package,
  }) async {
    if (package != null && !newPackage) throw NextError.unsupported;
    await checkLocalApk(path);
    final live = await _live(item, allowWindowChange: true);
    if (!live.online) throw NextError.stale;
    final result = await host.run(root, [
      'install',
      live.slot,
      path,
      if (package != null) ...['--new-package', package],
    ]);
    if (result['index'] != live.index ||
        result['package'] is! String ||
        package != null && result['package'] != package ||
        result['output'] != 'Success') {
      throw NextError.invalid;
    }
    await _live(live, allowWindowChange: true);
  }

  /// Available only from the standalone APK confirmation dialog.
  Future<void> replaceApk(NextInstance item, String path) =>
      _install(item, path);

  Future<({GameShortcut shortcut, NextNotice notice})> launch(
    NextInstance expected,
    GameRequest request,
  ) async {
    if (request.window && !windows) throw NextError.window;
    var item = await _live(expected, allowWindowChange: true);
    if (!item.editable) throw NextError.busy;
    if (request.source != null) {
      if (item.offline) {
        item = (await _start(item, window: false)).instance;
      }
      final probe = await host.run(root, [
        'shell',
        item.slot,
        '--timeout',
        '12',
        queryPackage(request.package),
      ]);
      if (!packagePresent(probe)) {
        final path = request.apk;
        if (path == null) throw NextError.needsInstall;
        await _install(item, path, package: request.package);
      }
      item = await _live(item, allowWindowChange: true);
      if (!item.online) throw NextError.stale;
    }
    final result = await _start(
      item,
      window: request.window,
      target: request.target,
    );
    return (
      shortcut: GameShortcut(item.id, request.target, request.label),
      notice: result.notice,
    );
  }

  Future<MaaConnection> exportMaa(
    NextInstance expected,
    String parent, {
    required bool Function() current,
  }) async {
    final inventory = await list();
    final item = inventory.match(expected, allowWindowChange: true);
    if (!item.online || !current()) throw NextError.stale;
    final result = await host.request('exportMaa', {
      'path': root.path,
      'id': root.id,
      'parent': parent,
      'slot': item.index,
      'created': item.id.created,
      'serial': item.serial,
      'address': item.row['adb_address'],
      ...inventory.plan,
    });
    final adb = result['path'];
    final refreshed = await list();
    refreshed.match(item, allowWindowChange: true);
    if (!current() ||
        adb is! String ||
        !adb.startsWith('/') ||
        result['serial'] != item.serial ||
        inventory.plan.entries.any((e) => refreshed.plan[e.key] != e.value)) {
      throw NextError.stale;
    }
    return (path: adb, serial: item.serial, boot: item.boot);
  }

  Future<Uint8List> screen(NextInstance expected) async {
    final item = await _live(expected, allowWindowChange: true);
    if (!item.online) throw NextError.busy;
    final result = await host.run(root, [
      'shell',
      item.slot,
      '--timeout',
      '20',
      'screencap -p | base64',
    ]);
    if (result['exit_code'] != 0 || result['output'] is! String) {
      throw NextError.screen;
    }
    final Uint8List bytes;
    try {
      bytes = base64Decode(
        (result['output'] as String).replaceAll(RegExp(r'[\r\n]'), ''),
      );
    } on FormatException {
      throw NextError.screen;
    }
    if (bytes.length < 32 || bytes.length > 8 << 20) throw NextError.screen;
    final header = ByteData.sublistView(bytes);
    if (header.getUint32(0) != 0x89504e47 ||
        header.getUint32(4) != 0x0d0a1a0a ||
        header.getUint32(8) != 13 ||
        header.getUint32(12) != 0x49484452 ||
        header.getUint32(16) == 0 ||
        header.getUint32(16) > 4096 ||
        header.getUint32(20) == 0 ||
        header.getUint32(20) > 4096 ||
        header.getUint32(bytes.length - 8) != 0x49454e44 ||
        header.getUint32(bytes.length - 4) != 0xae426082) {
      throw NextError.screen;
    }
    await _live(item, allowWindowChange: true);
    return bytes;
  }
}
