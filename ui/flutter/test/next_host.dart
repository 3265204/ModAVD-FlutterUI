import 'dart:async';

import 'package:modavd_fluent/domain/next_workspace.dart';
import 'package:modavd_fluent/domain/values.dart';
import 'package:modavd_fluent/transport/next_cli.dart';

const root = (path: '/workspace', id: '7:11');

Json device(int slot, {bool online = true, String started = 'boot-1'}) => {
  'name': 'mas_$slot',
  'title': 'Next $slot',
  'index': slot,
  'engine': 'next',
  'running': online,
  'booted': online,
  'window': false,
  'status': online ? 'online' : 'offline',
  'busy': '',
  'started_at': online ? started : '',
  'started_at_ms': online ? 27 : 0,
  'pid': online ? 800 + slot : 0,
  'serial': 'emulator-${32100 + slot * 10}',
  'adb_address': '127.0.0.1:${32101 + slot * 10}',
  'engine_caps': {'known': true, 'boot': true, 'resume': true},
  'config': {
    'cpu': 2,
    'memory_mb': 2048,
    'fps': 60,
    'resolution': 720,
    'orientation': 'landscape',
    'width': 1280,
    'height': 720,
    'dpi_setting': 0,
  },
};

class TestHost implements NextHost {
  final devices = <int, Json>{0: device(0), 1: device(1)};
  final births = <String, dynamic>{'0': 'birth-0', '1': 'birth-1'};
  final commands = <List<String>>[];
  final exports = <Json>[];
  Json prefs = {
    'path': root.path,
    'id': root.id,
    'games': <Json>[],
    'language': 'zh-CN',
  };
  List<String> bundles = [
    'com.hypergryph.arknights',
    'com.bluepoch.m.reverse1999',
  ];
  static const frame =
      'iVBORw0KGgoAAAANSUhEUgAAAAIAAAABCAIAAAB7QOjdAAAAD0lEQVR4nGNgiN/BEL8DAAY4Ai/VBmROAAAAAElFTkSuQmCC';
  String probe = 'modavd-path:1';
  bool supportsInstall = true,
      supportsWindow = true,
      failLaunch = false,
      synced = true;
  int scriptPort = 32149;
  String rootId = root.id;
  Completer<Json>? picker, export, listing;
  void Function()? onInstall;
  Json? launchReply;
  String? selectedApk;

  @override
  Future<Json> request(String method, [Json? arguments]) async {
    switch (method) {
      case 'preferences':
        return prefs;
      case 'inspect':
        return {
          'id': rootId,
          'births': {...births},
        };
      case 'save':
        prefs = arguments!;
        return {};
      case 'chooseWorkspace':
        return {'path': root.path};
      case 'playCover':
        return {'bundles': bundles};
      case 'chooseApk':
        return {'path': selectedApk};
      case 'chooseExport':
        return picker?.future ?? Future.value({'path': '/export'});
      case 'exportMaa':
        exports.add(arguments!);
        if (export != null) return export!.future;
        return {'path': '/export/adb', 'serial': arguments['serial']};
      default:
        throw StateError(method);
    }
  }

  Json get inventory => {
    'root': root.path,
    'instances': [
      for (final d in devices.values) {...d},
    ],
    'engines': [
      {
        'kind': 'next',
        'known': true,
        'boot': true,
        'resume': true,
        'cpu_choices': [1, 2, 4],
        'memory_choices': [2048, 4096],
        'fps_choices': [30, 60],
        'default_cpu': 2,
        'default_memory_mb': 2048,
        'default_fps': 60,
      },
    ],
    'port_base': 32100,
    'adb_server_port': 32150,
    'script_adb_server_port': scriptPort,
    'adb_exe': '/workspace/sdk/platform-tools/adb',
  };

  @override
  Future<Json> run(Workspace workspace, List<String> args) async {
    if (workspace != root) throw NextError.workspace;
    commands.add(args);
    switch (args[0]) {
      case 'version':
        return {'protocol': 2, 'version': '1.8.0'};
      case 'help':
        return {
          'commands': [
            {
              'name': args[1],
              'options': [
                if (args[1] == 'start' && supportsWindow) {'flag': '--window'},
                if (args[1] == 'install' && supportsInstall)
                  {'flag': '--new-package package'},
              ],
            },
          ],
        };
      case 'list':
        final pending = listing;
        if (pending != null) {
          listing = null;
          return pending.future;
        }
        return inventory;
      case 'shell':
        return {'exit_code': 0, 'output': probe};
      case 'install':
        onInstall?.call();
        return {
          'index': int.parse(args[1]),
          'package': args.last,
          'output': 'Success',
        };
      case 'play':
      case 'start':
        if (failLaunch) throw NextError.game;
        final id = int.parse(args[1]);
        if (devices[id]?['running'] != true) devices[id] = device(id);
        if (args[0] == 'play' || args.contains('--window')) {
          devices[id]!['window'] = true;
        }
        return launchReply ??
            {
              'launched': true,
              'instance': devices[id],
              'app': {'ok': true, 'package': args.last.split('/').first},
              'game': {'window': 'drawn'},
            };
      case 'status':
        return devices[int.parse(args[1])]!;
      case 'stop':
        final id = int.parse(args[1]);
        devices[id] = device(id, online: false);
        return {'index': id, 'synced': synced, 'method': 'emu_kill'};
      case 'window':
        final id = int.parse(args[1]);
        if (args.last == 'detach') devices[id]!['window'] = false;
        return {
          'index': id,
          'windows': 1,
          'visible': args.last == 'show',
          'detached': args.last == 'detach',
        };
      case 'check':
        return {'ready': true, 'items': <Json>[]};
      case 'usage':
        return {'instances_bytes': 1024};
      default:
        throw StateError(args[0]);
    }
  }
}
