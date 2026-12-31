import 'dart:convert';
import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:modavd_fluent/backend.dart';
import 'package:modavd_fluent/brand.dart';
import 'package:modavd_fluent/classic_layout.dart';
import 'package:modavd_fluent/features/classic/panes/classic_pane_apps.dart';
import 'package:modavd_fluent/features/classic/panes/classic_pane_boss.dart';
import 'package:modavd_fluent/features/classic/panes/classic_pane_bridge.dart';
import 'package:modavd_fluent/features/classic/panes/classic_pane_clone.dart';
import 'package:modavd_fluent/features/classic/panes/classic_pane_comp.dart';
import 'package:modavd_fluent/features/classic/panes/classic_pane_disk.dart';
import 'package:modavd_fluent/features/classic/panes/classic_pane_feed.dart';
import 'package:modavd_fluent/features/classic/panes/classic_pane_gles.dart';
import 'package:modavd_fluent/features/classic/panes/classic_pane_import.dart';
import 'package:modavd_fluent/features/classic/panes/classic_pane_info.dart';
import 'package:modavd_fluent/features/classic/panes/classic_pane_keymap.dart';
import 'package:modavd_fluent/features/classic/panes/classic_pane_keymap_macro.dart';
import 'package:modavd_fluent/features/classic/panes/classic_pane_keymap_vendor.dart';
import 'package:modavd_fluent/features/classic/panes/classic_pane_ksu.dart';
import 'package:modavd_fluent/features/classic/panes/classic_pane_lic.dart';
import 'package:modavd_fluent/features/classic/panes/classic_pane_manager.dart';
import 'package:modavd_fluent/features/classic/panes/classic_pane_model.dart';
import 'package:modavd_fluent/features/classic/panes/classic_pane_play.dart';
import 'package:modavd_fluent/features/classic/panes/classic_pane_proxy.dart';
import 'package:modavd_fluent/features/classic/panes/classic_pane_root.dart';
import 'package:modavd_fluent/features/classic/panes/classic_pane_settings.dart';
import 'package:modavd_fluent/main.dart';
import 'package:modavd_fluent/model.dart';

class _MockPanesBackend extends Backend {
  _MockPanesBackend()
    : super.forLoopback(
        Session.parse(r'C:\ClassicPanesTest', {
          'root': r'C:\ClassicPanesTest',
          'pid': 1,
          'port': 1,
          'url': 'http://127.0.0.1:1/',
          'token': 'd' * 64,
        }),
        () async => true,
      );

  final List<(String method, String route, Object? body, Json? query)> calls =
      [];

  Json keymapDoc = {
    'revision': 3,
    'schemaVersion': 1,
    'enabled': true,
    'activeProfileId': 'p1',
    'profiles': [
      {
        'id': 'p1',
        'name': 'Base',
        'viewport': {'width': 1920, 'height': 1080},
        'bindings': [
          {
            'id': 'b1',
            'trigger': {'type': 'button', 'device': 'keyboard', 'code': 'KeyQ'},
            'action': {'type': 'tap', 'point': [0.25, 0.35]},
          },
        ],
      },
      {
        'id': 'p2',
        'name': 'Combat',
        'viewport': {'width': 1920, 'height': 1080},
        'bindings': const <Json>[],
      },
    ],
    'macros': <Json>[],
  };

  Json keymapV2Doc = {
    'revision': 4,
    'schemaVersion': 2,
    'enabled': true,
    'activeProfileId': 'p1',
    'profiles': [
      {
        'id': 'p1',
        'name': 'Base',
        'viewport': {'width': 1920, 'height': 1080},
        'bindings': [
          {
            'id': 'b1',
            'trigger': {'type': 'button', 'device': 'keyboard', 'code': 'KeyQ'},
            'action': {'type': 'tap', 'point': [0.25, 0.35]},
          },
        ],
      },
    ],
    'macros': [
      {
        'id': 'm1',
        'name': 'QuickCombo',
        'viewport': {'width': 1920, 'height': 1080},
        'onPress': [
          {'type': 'tap', 'point': [0.5, 0.5], 'durationMs': 120},
        ],
      },
    ],
  };

  Json proxyData = {
    'enabled': false,
    'server': 'socks5://10.0.2.2:7890',
    'apps': <String>['com.example.game'],
  };

  Json updateResponse = {
    'supported': true,
    'updatable': true,
    'checked': true,
    'current_version': '0.35.0',
    'latest_version': '0.46.0',
    'update_available': true,
    'can_install': true,
    'download_bytes': 338 * 1024 * 1024,
    'source': 'github',
    'channel': 'stable',
  };

  Json checkResponse = {
    'ready': false,
    'items': [
      {
        'id': 'acceleration',
        'ok': false,
        'blocking': true,
        'cause': 'no_virtualization',
        'reason': 'Virtualization disabled',
      },
      {
        'id': 'vulkan',
        'ok': true,
        'reason': 'GPU: Mock Vulkan (Vulkan 1.3)',
      },
      {
        'id': 'disk',
        'ok': true,
        'reason': 'C: 120 GB free',
      },
    ],
    'components': [
      {'id': 'emulator', 'name': 'Emulator', 'installed': true, 'required': true, 'version': '35.2.0'},
      {'id': 'platform-tools', 'name': 'ADB', 'installed': true, 'required': true, 'version': '35.0.2'},
      {'id': 'system-image', 'name': 'System Image', 'installed': false, 'required': true, 'version': '17'},
    ],
  };

  @override
  Future<Json> get(String route, [Json? query]) async {
    calls.add(('GET', route, null, query));
    if (route == '/page-state') return <String, dynamic>{};
    if (route == '/check') return checkResponse;
    if (route == '/components') {
      return {
        'components': [
          {'id': 'launcher', 'name': 'Light launcher', 'installed': true, 'optional': true, 'version': '0.6.1'},
          {'id': 'ime', 'name': 'PC IME', 'installed': true, 'optional': true, 'version': '1.2.0'},
        ],
        'play_store': {'ready': false, 'archive': 'x86_64-34_r14.zip'},
        'kernelsu': {'install_supported': true, 'ready': true, 'download_available': true, 'lkm_verification': 'official'},
        'frame_generation': [
          {'id': 'fsr', 'name': 'AMD FSR', 'ready': false, 'size_bytes': 28 * 1024 * 1024},
        ],
      };
    }
    if (route == '/components/license') {
      return {
        'license': 'Android SDK License Agreement\nAccept to proceed.',
        'license_sha256': 'deadbeef',
        'license_source': 'Auto',
      };
    }
    if (route == '/components/framegen-license') {
      return {
        'license': 'AMD FidelityFX License Terms',
        'license_sha256': 'fsrsha',
        'size_bytes': 28 * 1024 * 1024,
      };
    }
    if (route == '/components/source') return {'source': 'auto'};
    if (route == '/components/framegen-capabilities') {
      return {
        'capabilities': {
          'fsr': {'available': true},
        },
      };
    }
    if (route == '/host-gpus') {
      return {
        'supported': true,
        'devices': [
          {'key': 'gpu0', 'name': 'Mock RTX 4070'},
        ],
      };
    }
    if (route == '/bosskey' || route == '/boss-keys') return {'supported': true};
    if (route == '/update') return updateResponse;
    if (route == '/boot-count') return {'enabled': true};
    if (route == '/usage') {
      return {
        'total_bytes': 30 * 1024 * 1024 * 1024,
        'free_bytes': 120 * 1024 * 1024 * 1024,
        'instances_bytes': 20 * 1024 * 1024 * 1024,
        'programs_bytes': 5 * 1024 * 1024 * 1024,
        'cache_bytes': 3 * 1024 * 1024 * 1024,
        'logs_bytes': 1 * 1024 * 1024 * 1024,
        'other_bytes': 1 * 1024 * 1024 * 1024,
        'instances': [
          {
            'index': 0,
            'name': 'MainPhone',
            'data_bytes': 15 * 1024 * 1024 * 1024,
            'system_bytes': 4 * 1024 * 1024 * 1024,
            'other_bytes': 1 * 1024 * 1024 * 1024,
          },
        ],
      };
    }
    if (route == '/diag/recent-instances') return {'instances': [0]};
    if (route == '/diag/report-config') {
      return {'text': 'ModAVD 0.35.0\nOS: Windows 11'};
    }
    if (route == '/proxy/suggest') {
      return {'server': 'http://127.0.0.1:7890'};
    }
    if (route == '/game-sources') {
      return {
        'sources': [
          {'kind': 'mumu', 'installation': 'm1', 'index': 0, 'name': 'MuMu 0'},
        ],
      };
    }
    if (route == '/keymap/vendor-sources') {
      if (query?['source_install'] == 'ld1') {
        return {
          'instances': [
            {'index': 0, 'name': 'LD Instance 0'},
          ],
        };
      }
      if (query?['vendor'] == 'ldplayer') {
        return {
          'installations': [
            {'id': 'ld1', 'path': r'C:\LDPlayer'},
          ],
        };
      }
      return {'installations': const <Json>[]};
    }
    if (route == '/instances/0/device-options') {
      return {
        'profile_available': true,
        'opengl_available': true,
        'device_profiles': [
          {
            'id': 'pixel9',
            'name': 'Google Pixel 9 Pro',
            'manufacturer': 'Google',
            'brand': 'google',
            'model': 'Pixel 9 Pro',
          },
          {
            'id': 's24u',
            'name': 'Samsung Galaxy S24 Ultra',
            'manufacturer': 'Samsung',
            'brand': 'samsung',
            'model': 'SM-S9280',
          },
        ],
        'hardware_presets': {
          'pixel9': {
            'soc_manufacturer': 'Google',
            'soc_model': 'Tensor G4',
            'gl_vendor': 'ARM',
            'gl_renderer': 'Mali-G715',
          },
        },
      };
    }
    if (route == '/instances/0/apps') {
      return {
        'apps': [
          {'package': 'com.example.game', 'name': 'Example Game', 'system': false},
          {'package': 'com.android.settings', 'name': 'Settings', 'system': true},
        ],
      };
    }
    if (route == '/instances/0/packages') {
      return {
        'packages': [
          {'package': 'com.example.game', 'name': 'Example Game'},
          {'package': 'com.google.android.gms', 'name': 'Google Play Services'},
        ],
      };
    }
    if (route == '/instances/0/proxy') return proxyData;
    if (route == '/instances/0/diagnostics/preview') {
      return {'index': 0, 'files': 3, 'bytes': 4096};
    }
    if (route == '/instances/0/disk-details' || route == '/instances/0/disk') {
      return {
        'index': 0,
        'logical_bytes': 64 * 1024 * 1024 * 1024,
        'actual_bytes': 12 * 1024 * 1024 * 1024,
        'sparse': true,
        'path': r'C:\ClassicPanesTest\avds\0\userdata.img',
      };
    }
    if (route == '/instances/0/app-root') return {'manager_installed': true};
    if (route == '/instances/0/ksu-modules') {
      return {
        'modules': [
          {'id': 'mod1', 'name': 'ZygiskNext', 'version': '1.2.0', 'enabled': true},
        ],
      };
    }
    if (route == '/instances/0/playstore-gsfid') {
      return {'decimal': '1234567890123456', 'hex': '462d53c8abac0'};
    }
    if (route == '/instances/0/keymap') {
      return keymapDoc['schemaVersion'] == 2 ? keymapV2Doc : keymapDoc;
    }
    if (route == '/instances/1/keymap') {
      return {
        'revision': 1,
        'schemaVersion': 1,
        'profiles': [
          {'id': 'other1', 'name': 'ImportedFrom1', 'viewport': {'width': 1920, 'height': 1080}, 'bindings': const <Json>[]},
        ],
      };
    }
    if (route == '/instances/0/keymap/capabilities') {
      return {
        'protocol': 1,
        'source': 'live',
        'execute': ['keymap.v1', 'keymap.v2', 'macro.once.v2', 'macro.pressRelease.v2'],
        'edit': ['keymap.v1', 'keymap.v2', 'macro.once.v2', 'macro.pressRelease.v2'],
        'runtime': {'state': 'active', 'activeProfileId': 'p1'},
      };
    }
    if (route == '/instances/0/keymap/vendor-sources') {
      return {'files': const <Json>[]};
    }
    return <String, dynamic>{};
  }

  @override
  Future<dynamic> request(
    String method,
    String route, {
    Object? body,
    Json? query,
    List<String>? files,
    String field = 'file',
    dynamic raw,
    bool binary = false,
    bool plain = false,
  }) async {
    calls.add((method, route, body, query));
    if (route == '/boss-keys/check') return {'taken': false};
    if (route == '/proxy/probe') return {'ok': true, 'udp': true};
    if (route == '/instances/0/proxy' && method == 'PUT' && body is Map) {
      proxyData = Map<String, dynamic>.from(body);
      return {'ok': true, 'applied_immediately': true};
    }
    if (route == '/game-sources/adb') {
      return {
        'source': {'kind': 'adb', 'installation': 'adb:6555', 'index': 6555, 'name': '127.0.0.1:6555'},
      };
    }
    if (route == '/game-sources/browse') {
      final path = body is Map ? body['path'] : null;
      if (path != null) {
        return {
          'entries': [
            {'name': 'obb', 'path': 'files/obb', 'directory': true},
          ],
        };
      }
      return {
        'games': [
          {
            'package': 'com.example.rpg',
            'name': 'Mock RPG',
            'size_bytes': 1024 * 1024,
            'has_apk': true,
            'data_dirs': ['files', 'cache'],
          },
        ],
      };
    }
    if (route == '/game-sources/estimate') {
      return {'bytes': 1024 * 1024, 'estimated_seconds': 5};
    }
    if (route == '/keymap/native-preview') {
      return {
        'schemaVersion': 1,
        'profiles': [
          {'id': 'imp1', 'name': 'NativeImported', 'viewport': {'width': 720, 'height': 1280}, 'bindings': const <Json>[]},
        ],
        'macros': const <Json>[],
      };
    }
    if (route == '/instances/0/keymap/vendor-preview') {
      return {
        'vendor': 'ldplayer',
        'rotation': 0,
        'candidate': {
          'id': 'v1',
          'name': 'LDConverted',
          'viewport': {'width': 1920, 'height': 1080},
          'bindings': [
            {
              'id': 'vb1',
              'trigger': {'type': 'button', 'device': 'keyboard', 'code': 'KeyE'},
              'action': {'type': 'tap', 'point': [0.5, 0.5]},
            },
          ],
        },
        'rows': [
          {
            'supported': true,
            'kind': 'tap',
            'trigger': {'type': 'button', 'device': 'keyboard', 'code': 'KeyE'},
          },
        ],
        'macros': const <Json>[],
        'skipped': const <Json>[],
        'report': const <Json>[],
      };
    }
    if (route == '/instances/0/keymap' && method == 'PUT' && body is Map) {
      final doc = Map<String, dynamic>.from(body);
      doc['revision'] = ((keymapDoc['revision'] as int?) ?? 1) + 1;
      if (doc['schemaVersion'] == 2) {
        keymapV2Doc = doc;
      }
      keymapDoc = doc;
      return keymapDoc;
    }
    if (route == '/diag/collect') {
      return {
        'id': 'j-collect',
        'kind': 'collect-info',
        'index': -1,
        'state': 'running',
      };
    }
    if (route == '/update/check') return updateResponse;
    if (route == '/theme' && method == 'PUT' && body is Map) return body;
    return <String, dynamic>{};
  }

  @override
  Future<({int statusCode, Uint8List bytes, Map<String, String> headers})>
  getBinary(
    String route, {
    Map<String, dynamic>? query,
    Future<void>? abort,
    Duration timeout = const Duration(seconds: 90),
    int maxBytes = 32 << 20,
    String? accept,
  }) async {
    calls.add(('GET', route, null, query));
    return (
      statusCode: 204,
      bytes: Uint8List(0),
      headers: <String, String>{},
    );
  }

  @override
  Future<dynamic> postBytes(
    String route,
    Uint8List bytes, {
    required String contentType,
    Map<String, dynamic>? query,
    bool binary = false,
  }) async {
    return request('POST', route, body: bytes, query: query, binary: binary);
  }

  @override
  Future<dynamic> postMultipartFiles(
    String route,
    String fieldName,
    List<XFile> files, {
    Map<String, dynamic>? query,
  }) async {
    return request(
      'POST',
      route,
      files: [for (final f in files) f.path],
      field: fieldName,
      query: query,
    );
  }
}

class _MockPanesManager extends Manager {
  _MockPanesManager({_MockPanesBackend? backend})
    : _backend = backend ?? _MockPanesBackend() {
    live = true;
    info = {
      'api_version': 1,
      'version': '0.35.0',
      'platform': 'windows',
      'arch': 'amd64',
      'live_screenshots': true,
      'game_sessions': true,
      'host_gpu_supported': true,
      'bug_report_supported': true,
      'root': {
        'root': r'C:\ClassicPanesTest',
        'version': '0.35.0',
        'arrange_windows_supported': false,
        'instance_archive_supported': false,
        'homepage_supported': true,
        'engines': [
          {'kind': 'classic'},
          {'kind': 'next'},
        ],
        'capabilities': {
          'components_fetch': true,
          'reports': true,
          'open_folders': true,
          'update': true,
          'update_credentials': true,
          'host_gpu': true,
          'windows_features': true,
        },
      },
      'capabilities': {
        'components_fetch': true,
        'reports': true,
        'open_folders': true,
        'update': true,
        'update_credentials': true,
        'host_gpu': true,
        'windows_features': true,
      },
      'host_capabilities': {
        'components_fetch': true,
        'reports': true,
        'open_folders': true,
        'update': true,
        'update_credentials': true,
        'host_gpu': true,
        'windows_features': true,
      },
    };
    listSnapshot = {
      'root': r'C:\ClassicPanesTest',
      'version': '0.35.0',
      'arrange_windows_supported': false,
      'instance_archive_supported': false,
      'keymap_supported': true,
      'game_import_supported': true,
      'host_memory': {'total_bytes': 32 * 1024 * 1024 * 1024, 'available_bytes': 16 * 1024 * 1024 * 1024},
      'capabilities': {
        'engine_switch': true,
        'components_fetch': true,
        'preview_engines': true,
      },
      'instances': const <Json>[],
    };
    uiPreferences.value = (
      theme: 'light',
      language: 'en',
      languageChoice: 'en',
      systemLanguage: 'en',
    );
    live = true;
    setThemeStyle(ModAvdThemeStyle.classic);
  }

  final _MockPanesBackend _backend;
  List<ManagerLogEntry> _mockLogs = const [];

  @override
  _MockPanesBackend get api => _backend;

  @override
  List<ManagerLogEntry> get structuredLogs => _mockLogs;

  @override
  bool get connected => true;

  @override
  Future<void> refresh() async {}

  @override
  Future<void> refreshUiPreferences() async {}

  void seed({
    List<Json>? insts,
    List<Json>? jobList,
    List<ManagerLogEntry>? logEntries,
  }) {
    if (insts != null) {
      instances = insts;
      listSnapshot = {...listSnapshot, 'instances': insts};
    }
    if (jobList != null) {
      jobs = jobList;
    }
    if (logEntries != null) {
      _mockLogs = logEntries;
      logRevision.value++;
    }
    notifyChanged();
  }
}

Json _fullInst(
  int index, {
  String title = 'MainPhone',
  bool running = true,
  String status = 'online',
  String engine = 'next',
  bool kernelsu = true,
  bool playStore = true,
  bool gles32 = false,
  bool bridgeRecovery = false,
}) => {
  'index': index,
  'name': 'mas_$index',
  'title': title,
  'running': running,
  'status': status,
  'engine': engine,
  'adb_address': '127.0.0.1:${5555 + index * 2}',
  'diagnostics': true,
  'kernelsu': kernelsu,
  'play_store': playStore,
  'gles32': gles32,
  'bridge': 'houdini',
  'bridge_recovery': bridgeRecovery,
  'next_app_root': {'enabled': true},
  'started_at': '2026-12-30T09:00:00Z',
  'config': {
    'title': title,
    'memory_mb': 6144,
    'cpu': 6,
    'fps': 60,
    'host_gpu': 'auto',
    'resolution': 1080,
    'width': 1920,
    'height': 1080,
    'dpi': 280,
    'orientation': 'landscape',
    'sound': 'window',
    'app_keepalive': false,
    'smart_memory_optimization': false,
    'show_window_fps': false,
    'frame_generation': 'off',
    'frame_multiplier': 2,
    'super_resolution': 'off',
    'next_translator': 'auto',
    'graphics_backend': 'vulkan',
    'next_installer': 'installerx',
    'data_disk_mode': 'auto',
    'data_partition_gb': 64,
    'boss_key': 'Ctrl+Alt+H',
    'device_profile': 'pixel9',
  },
  'engine_caps': const {
    'known': true,
    'boot': true,
    'resume': true,
    'change': true,
    'compact': true,
    'disk': {'compact': true, 'info': true},
    'app_proxy': true,
    'clone': true,
    'root': true,
    'kernelsu': true,
    'play_store': true,
    'gles32': true,
    'bridge': true,
    'keymap': true,
    'keymap_manage': true,
    'app_keepalive': true,
    'diagnostics': true,
    'force_stop': true,
    'window_show': true,
    'window_detach': true,
    'smart_memory_optimization': true,
    'graphics_backends': ['vulkan', 'opengl'],
  },
  'data_space': {
    'host_bytes': 12 * 1024 * 1024 * 1024,
    'host_free_bytes': 80 * 1024 * 1024 * 1024,
  },
};

Future<void> _pumpApp(WidgetTester t, _MockPanesManager manager) async {
  t.view.devicePixelRatio = 1;
  t.view.physicalSize = const Size(1280, 800);
  addTearDown(t.view.resetPhysicalSize);
  addTearDown(t.view.resetDevicePixelRatio);

  await t.pumpWidget(Launcher(manager: manager, initialTiles: true));
  await t.pump();
  await t.pump(const Duration(milliseconds: 80));
  await t.pump(const Duration(milliseconds: 120));
}

Future<void> _openInstanceSettings(WidgetTester t, int index) async {
  await t.tap(find.byTooltip('More').at(index));
  await t.pump();
  await t.pump(const Duration(milliseconds: 300));
}

Future<void> _backPane(WidgetTester t) async {
  await t.tap(find.byTooltip('Back'));
  await t.pump();
  await t.pump(const Duration(milliseconds: 300));
  await t.pump(const Duration(milliseconds: 50));
}

Future<void> _pumpIo(WidgetTester t) async {
  for (var i = 0; i < 4; i++) {
    await t.pump();
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
  }
  await t.pump(const Duration(milliseconds: 200));
}

Future<void> _pumpPaneTransition(WidgetTester t) async {
  await t.pump();
  await t.pump(const Duration(milliseconds: 300));
}

void _mockFileSelector({
  List<String> openFilesPaths = const [],
  String? savePath,
}) {
  const channel = MethodChannel('plugins.flutter.io/file_selector');
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(channel, (call) async {
        if (call.method == 'openFile') return openFilesPaths;
        if (call.method == 'getSavePath') return savePath;
        return null;
      });
  addTearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });
}

void main() {
  testWidgets(
    'ClassicPaneSettings: inline rename, quick buttons, perf/disp/snd/run/diag cleanup, disk, boss, model, apps, proxy, import, clone, info',
    (t) async {
      final manager = _MockPanesManager();
      addTearDown(manager.api.close);

      manager.seed(
        insts: [
          _fullInst(0, title: 'MainPhone', running: true, status: 'online'),
          _fullInst(1, title: 'SparePhone', running: false, status: 'offline'),
        ],
      );

      await _pumpApp(t, manager);
      await _openInstanceSettings(t, 0);

      expect(find.byType(ClassicPaneSettings), findsOneWidget);
      expect(find.text('Apps'), findsOneWidget);
      expect(find.text('Import games'), findsOneWidget);
      expect(find.text('Open folder'), findsOneWidget);

      // Inline rename -> PATCH /instances/0 {title: RenamedPhone}
      await t.tap(find.byTooltip('Rename'));
      await t.pump(const Duration(milliseconds: 100));
      await t.enterText(find.byType(EditableText).first, 'RenamedPhone');
      await t.tap(find.byTooltip('Save'));
      await t.pump(const Duration(milliseconds: 150));
      expect(
        manager.api.calls.any(
          (c) =>
              c.$1 == 'PATCH' &&
              c.$2 == '/instances/0' &&
              c.$3 is Map &&
              (c.$3 as Map)['title'] == 'RenamedPhone',
        ),
        isTrue,
      );

      // Diagnostics off triggers preview cleanup prompt.
      final diagLabel = find.text('Diagnostics mode');
      await t.ensureVisible(diagLabel);
      await t.pump(const Duration(milliseconds: 50));
      final diagLine = find.ancestor(of: diagLabel, matching: find.byType(Row)).at(1);
      await t.tap(find.descendant(of: diagLine, matching: find.byType(GestureDetector)));
      await t.pump(const Duration(milliseconds: 150));
      expect(
        manager.api.calls.any(
          (c) => c.$2 == '/instances/0/diagnostics/preview',
        ),
        isTrue,
      );
      expect(find.text('Turn off and clean'), findsOneWidget);
      await t.tap(find.text('Cancel'));
      await t.pump(const Duration(milliseconds: 100));

      // Navigate -> Storage (disk)
      await t.ensureVisible(find.text('Storage'));
      await t.tap(find.text('Storage'));
      await _pumpPaneTransition(t);
      expect(find.byType(ClassicPaneDisk), findsOneWidget);
      expect(find.text('80 GB free on C:'), findsOneWidget);
      await _backPane(t);

      // Navigate -> Boss key (boss) -> record Ctrl+Alt+B
      await t.ensureVisible(find.text('Boss key'));
      await t.tap(find.text('Boss key'));
      await _pumpPaneTransition(t);
      expect(find.byType(ClassicPaneBoss), findsOneWidget);
      expect(
        manager.api.calls.any((c) => c.$2 == '/boss-keys/check'),
        isTrue,
      );
      await _backPane(t);

      // Navigate -> Device model (model) -> search Pixel
      await t.ensureVisible(find.text('Device model'));
      await t.tap(find.text('Device model'));
      await _pumpPaneTransition(t);
      expect(find.byType(ClassicPaneModel), findsOneWidget);
      expect(find.text('Google Pixel 9 Pro'), findsWidgets);
      expect(find.text('Samsung Galaxy S24 Ultra'), findsOneWidget);
      await t.enterText(find.byType(EditableText).first, 'Pixel');
      await t.pump(const Duration(milliseconds: 100));
      expect(find.text('Google Pixel 9 Pro'), findsWidgets);
      expect(find.text('Samsung Galaxy S24 Ultra'), findsNothing);
      await _backPane(t);

      // Navigate -> Apps (pin toggle)
      await t.ensureVisible(find.text('Apps').first);
      await t.tap(find.text('Apps').first);
      await _pumpPaneTransition(t);
      expect(find.byType(ClassicPaneApps), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(ClassicPaneApps),
          matching: find.text('Example Game'),
        ),
        findsOneWidget,
      );
      await t.tap(find.byTooltip('Remove from card').first);
      await t.pump(const Duration(milliseconds: 100));
      expect(find.byTooltip('Show on card'), findsOneWidget);
      await t.tap(find.byTooltip('Show on card').first);
      await t.pump(const Duration(milliseconds: 100));
      expect(find.byTooltip('Remove from card'), findsOneWidget);
      await _backPane(t);

      // Navigate -> App proxy (probe + packages)
      await t.ensureVisible(find.text('App proxy'));
      await t.tap(find.text('App proxy'));
      await _pumpPaneTransition(t);
      await t.pump(const Duration(milliseconds: 50));
      expect(find.byType(ClassicPaneProxy), findsOneWidget);
      expect(find.text('Test connection'), findsOneWidget);
      await t.tap(find.text('Test connection'));
      await t.pump(const Duration(milliseconds: 150));
      expect(find.text('Proxy works with UDP support'), findsOneWidget);
      await _backPane(t);

      // Navigate -> Import games (ADB port validation rejecting 5037 + source browse)
      await t.ensureVisible(find.text('Import games').first);
      await t.tap(find.text('Import games').first);
      await t.pump(const Duration(milliseconds: 300));
      expect(find.byType(ClassicPaneImport), findsOneWidget);
      await t.ensureVisible(find.text('Connect via ADB'));
      await t.tap(find.text('Connect via ADB'));
      await t.pump(const Duration(milliseconds: 100));
      await t.enterText(find.byType(EditableText).first, '5037');
      await t.tap(find.text('Connect device'));
      await t.pump(const Duration(milliseconds: 100));
      expect(
        find.text('Enter a port from 1 to 65535 (excluding 5037)'),
        findsOneWidget,
      );
      await _backPane(t);

      // Navigate -> Clone instance
      await t.ensureVisible(find.text('Clone instance'));
      await t.tap(find.text('Clone instance'));
      await t.pump(const Duration(milliseconds: 300));
      expect(find.byType(ClassicPaneClone), findsOneWidget);
      await _backPane(t);

      // Navigate -> Instance info
      await t.ensureVisible(find.text('Instance info'));
      await t.tap(find.text('Instance info'));
      await t.pump(const Duration(milliseconds: 300));
      expect(find.byType(ClassicPaneInfo), findsOneWidget);
      expect(find.text('127.0.0.1:5555'), findsOneWidget);
    },
  );

  testWidgets(
    'System panes: root, ksu (+ file_selector mock), play GSF ID, gles, bridge',
    (t) async {
      final tmpDir = Directory.systemTemp.createTempSync('classic-ksu-mod-');
      final zipFile = File('${tmpDir.path}${Platform.pathSeparator}mod.zip')
        ..writeAsBytesSync([1, 2, 3, 4]);
      addTearDown(() {
        try {
          if (tmpDir.existsSync()) tmpDir.deleteSync(recursive: true);
        } catch (_) {}
      });
      _mockFileSelector(openFilesPaths: [zipFile.path]);

      final manager = _MockPanesManager();
      addTearDown(manager.api.close);

      manager.seed(
        insts: [
          _fullInst(
            0,
            title: 'SysBox',
            running: true,
            status: 'online',
            bridgeRecovery: true,
          ),
        ],
      );

      await _pumpApp(t, manager);
      await _openInstanceSettings(t, 0);

      // App root access
      await t.ensureVisible(find.text('App root access'));
      await t.tap(find.text('App root access'));
      await t.pump(const Duration(milliseconds: 300));
      expect(find.byType(ClassicPaneRoot), findsOneWidget);
      expect(find.text('Apps can request root access'), findsOneWidget);
      await _backPane(t);

      // KernelSU + module list + file_selector mock zip install
      await t.ensureVisible(find.text('KernelSU'));
      await t.tap(find.text('KernelSU'));
      await _pumpPaneTransition(t);
      await t.pump(const Duration(milliseconds: 50));
      expect(find.byType(ClassicPaneKsu), findsOneWidget);
      expect(find.text('ZygiskNext'), findsOneWidget);
      await t.tap(find.text('Install modules…'));
      await t.pump(const Duration(milliseconds: 200));
      expect(find.text('Install and restart'), findsOneWidget);
      await t.tap(find.text('Cancel'));
      await t.pump(const Duration(milliseconds: 100));
      await _backPane(t);

      // Play Store GSF ID read/copy/register
      await t.ensureVisible(find.text('Play Store'));
      await t.tap(find.text('Play Store'));
      await _pumpPaneTransition(t);
      expect(find.byType(ClassicPanePlay), findsOneWidget);
      await t.ensureVisible(find.text('Copy').first);
      await t.tap(find.text('Copy').first);
      await t.pump(const Duration(milliseconds: 150));
      expect(
        manager.api.calls.any((c) => c.$2 == '/instances/0/playstore-gsfid'),
        isTrue,
      );
      await _backPane(t);

      // OpenGL ES version
      await t.ensureVisible(find.text('OpenGL ES version'));
      await t.tap(find.text('OpenGL ES version'));
      await t.pump(const Duration(milliseconds: 300));
      expect(find.byType(ClassicPaneGles), findsOneWidget);
      await _backPane(t);

      // Execution bridge recovery
      await t.ensureVisible(find.text('Execution bridge'));
      await t.tap(find.text('Execution bridge'));
      await t.pump(const Duration(milliseconds: 300));
      expect(find.byType(ClassicPaneBridge), findsOneWidget);
    },
  );

  testWidgets(
    'Keymap panes: keymap, keymap.vendor, keymap.macro + file_selector mock + inspectBindings/macro dialogs',
    (t) async {
      final tmpDir = Directory.systemTemp.createTempSync('classic-km-');
      final jsonFile = File('${tmpDir.path}${Platform.pathSeparator}km.json')
        ..writeAsStringSync(
          jsonEncode({
            'schemaVersion': 1,
            'profiles': [
              {'id': 'imp1', 'name': 'NativeImported', 'viewport': {'width': 1920, 'height': 1080}, 'bindings': []},
            ],
          }),
        );
      final cfgFile = File('${tmpDir.path}${Platform.pathSeparator}ld.cfg')
        ..writeAsStringSync('{}');
      addTearDown(() {
        try {
          if (tmpDir.existsSync()) tmpDir.deleteSync(recursive: true);
        } catch (_) {}
      });

      final manager = _MockPanesManager();
      addTearDown(manager.api.close);

      manager.seed(
        insts: [
          _fullInst(0, title: 'KeymapBox', running: true, status: 'online'),
          _fullInst(1, title: 'OtherBox', running: false, status: 'offline'),
        ],
      );

      await _pumpApp(t, manager);
      await _openInstanceSettings(t, 0);

      // Open Key mapping
      await t.ensureVisible(find.text('Key mapping'));
      await t.tap(find.text('Key mapping'));
      await _pumpPaneTransition(t);
      expect(find.byType(ClassicPaneKeymap), findsOneWidget);
      expect(find.text('Base'), findsOneWidget);

      // Inspect bindings coordinate canvas dialog
      await t.tap(find.byTooltip('More').last);
      await t.pump(const Duration(milliseconds: 150));

      // Native JSON import via file_selector mock
      _mockFileSelector(openFilesPaths: [jsonFile.path]);
      await t.ensureVisible(find.text('Import from file…'));
      await t.pump(const Duration(milliseconds: 100));
      await t.tap(find.text('Import from file…'));
      await _pumpIo(t);
      expect(
        manager.api.calls.any((c) => c.$2 == '/keymap/native-preview'),
        isTrue,
      );
      expect(find.text('NativeImported'), findsOneWidget);
      await t.ensureVisible(find.text('Cancel'));
      await t.tap(find.text('Cancel'));
      await t.pump(const Duration(milliseconds: 100));

      // Import from emulator (keymap.vendor) + .cfg file_selector mock
      await t.ensureVisible(find.text('Import from emulator'));
      await t.tap(find.text('Import from emulator'));
      await _pumpPaneTransition(t);
      expect(find.byType(ClassicPaneKeymapVendor), findsOneWidget);

      _mockFileSelector(openFilesPaths: [cfgFile.path]);
      await t.tap(find.text('Choose profile file…'));
      await _pumpIo(t);
      expect(
        manager.api.calls.any((c) => c.$2 == '/instances/0/keymap/vendor-preview'),
        isTrue,
      );
      expect(find.text('1 key ready to import'), findsOneWidget);
      await _backPane(t);

      // Macros (keymap.macro) -> v1->v2 upgrade confirm -> macro list
      await t.ensureVisible(find.text('Macros'));
      await t.tap(find.text('Macros'));
      await _pumpPaneTransition(t);
      await t.pump(const Duration(milliseconds: 50));
      expect(find.byType(ClassicPaneKeymapMacro), findsOneWidget);
      await t.ensureVisible(find.text('Blank macro'));
      await t.tap(find.text('Blank macro'));
      await t.pump(const Duration(milliseconds: 150));
      expect(find.text('Back up and upgrade'), findsOneWidget);
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 750)));
      await t.pump(const Duration(milliseconds: 750));
      await t.tap(find.text('Back up and upgrade'));
      await t.pump(const Duration(milliseconds: 200));
      expect(find.text('Macro 1'), findsOneWidget);
      await t.pumpWidget(const SizedBox.shrink());
      await t.pump(const Duration(milliseconds: 800));
    },
  );

  testWidgets(
    'Components (comp, comp.lic): zero calls to /api/components/legacy or /api/phone*',
    (t) async {
      final tmpDir = Directory.systemTemp.createTempSync('classic-comp-');
      final zipFile = File('${tmpDir.path}${Platform.pathSeparator}ps.zip')
        ..writeAsBytesSync([5, 6, 7, 8]);
      addTearDown(() {
        try {
          if (tmpDir.existsSync()) tmpDir.deleteSync(recursive: true);
        } catch (_) {}
      });
      _mockFileSelector(openFilesPaths: [zipFile.path]);

      final manager = _MockPanesManager();
      addTearDown(manager.api.close);
      manager.seed(insts: [_fullInst(0)]);

      await _pumpApp(t, manager);
      await t.tap(find.text('Components').first);
      await t.pump(const Duration(milliseconds: 200));

      expect(find.byType(ClassicPaneComp), findsOneWidget);
      expect(find.text('Cannot start right now'), findsOneWidget);
      expect(find.text('How to fix'), findsOneWidget);
      expect(find.text('Light launcher'), findsOneWidget);

      // Open License pane (comp.lic)
      await t.tap(find.text('Download components'));
      await t.pump(const Duration(milliseconds: 200));
      expect(find.byType(ClassicPaneLic), findsOneWidget);
      expect(find.text('Agree and download'), findsOneWidget);

      // Strictly ZERO internal /api/components/legacy or /api/phone* calls!
      final forbidden = manager.api.calls.where(
        (c) =>
            c.$2.contains('/components/legacy') ||
            c.$2.contains('prune-legacy') ||
            c.$2.startsWith('/phone'),
      );
      expect(forbidden, isEmpty);
    },
  );

  testWidgets(
    'Feedback (feed): log collect, report-config copy, job history details & filtered logs',
    (t) async {
      final manager = _MockPanesManager();
      addTearDown(manager.api.close);
      manager.seed(
        insts: [_fullInst(0, title: 'FeedBox', running: true, status: 'online')],
        jobList: [
          {
            'id': 'j-start-0',
            'index': 0,
            'kind': 'start',
            'state': 'failed',
            'created_at': '2026-12-30T09:30:00Z',
            'error': {'message': 'Boot timeout', 'advice': 'Retry boot'},
          },
        ],
        logEntries: const [
          (
            time: '09:30:01',
            level: 'error',
            msg: 'Boot timeout reached',
            jobId: 'j-start-0',
          ),
          (
            time: '09:30:02',
            level: 'info',
            msg: 'Unrelated message',
            jobId: 'j-other',
          ),
        ],
      );

      await _pumpApp(t, manager);
      await t.tap(find.text('Feedback').first);
      await t.pump(const Duration(milliseconds: 300));
      await t.pump(const Duration(milliseconds: 100));

      expect(find.byType(ClassicPaneFeed), findsOneWidget);
      await t.tap(find.text('Export logs'));
      await t.pump(const Duration(milliseconds: 200));
      expect(
        manager.api.calls.any((c) => c.$1 == 'POST' && c.$2 == '/diag/collect'),
        isTrue,
      );

      await t.tap(find.text('Copy config info'));
      await t.pump(const Duration(milliseconds: 150));
      expect(
        manager.api.calls.any((c) => c.$2 == '/diag/report-config'),
        isTrue,
      );

      // Expand job history record and verify filtered log for jobId.
      await t.ensureVisible(find.text('FeedBox: Start'));
      await t.tap(find.byTooltip('Details').first);
      await t.pump(const Duration(milliseconds: 150));
      expect(find.textContaining('Boot timeout reached'), findsWidgets);
    },
  );

  testWidgets(
    'Manager Settings (set): update flow, 8 presets + 36 grid swatches + custom #2F6FDE, theme-style-choice to Fluent, usage bar',
    (t) async {
      final manager = _MockPanesManager();
      addTearDown(manager.api.close);
      manager.seed(insts: [_fullInst(0, running: true, status: 'online')]);

      await _pumpApp(t, manager);
      await t.tap(find.text('Settings').first);
      await t.pump(const Duration(milliseconds: 300));
      await t.pump(const Duration(milliseconds: 100));

      expect(find.byType(ClassicPaneManager), findsOneWidget);
      expect(find.text('Update available: 0.46.0'), findsOneWidget);

      // Update with running instance shows confirmation.
      await t.tap(find.text('Updates').last);
      await t.pump(const Duration(milliseconds: 100));
      expect(find.text('Shut down and update'), findsOneWidget);
      await t.tap(find.text('Cancel'));
      await t.pump(const Duration(milliseconds: 100));

      // 8 presets + More colors -> 36 grid swatches + custom #2F6FDE hex input.
      await t.ensureVisible(find.byTooltip('Amber'));
      await t.tap(find.byTooltip('Amber'));
      await t.pump(const Duration(milliseconds: 150));
      expect(
        manager.api.calls.any(
          (c) =>
              c.$1 == 'PUT' &&
              c.$2 == '/theme' &&
              c.$3 is Map &&
              (c.$3 as Map)['color'] == 'amber',
        ),
        isTrue,
      );

      await t.tap(find.text('More colors'));
      await t.pump(const Duration(milliseconds: 150));
      expect(find.byTooltip('Vivid #1'), findsOneWidget);
      expect(find.byTooltip('Muted #12'), findsOneWidget);

      final hexField = find.byType(EditableText).last;
      await t.ensureVisible(hexField);
      await t.enterText(hexField, '#2F6FDE');
      await t.pump(const Duration(milliseconds: 150));
      expect(
        manager.api.calls.any(
          (c) =>
              c.$1 == 'PUT' &&
              c.$2 == '/theme' &&
              c.$3 is Map &&
              (c.$3 as Map)['color'] == '#2F6FDE',
        ),
        isTrue,
      );

      // Usage segmented bar
      await t.ensureVisible(find.text('Check usage'));
      await t.tap(find.text('Check usage'));
      await t.pump(const Duration(milliseconds: 200));
      await t.ensureVisible(find.text('120 GB free on C:'));
      expect(find.text('120 GB free on C:'), findsOneWidget);
      expect(find.text('Programs & components'), findsOneWidget);

      // Switch Interface style back to Fluent cleanly
      final styleChoice = find.byKey(const ValueKey('theme-style-choice'));
      await t.ensureVisible(styleChoice);
      await t.tap(
        find.descendant(
          of: styleChoice,
          matching: find.text('Fluent (Default)'),
        ),
      );
      await t.pump(const Duration(milliseconds: 200));

      expect(manager.themeStyle.value, ModAvdThemeStyle.fluent);
      expect(find.byType(ClassicShell), findsNothing);
      expect(find.byType(NavigationView), findsOneWidget);
    },
  );
}
