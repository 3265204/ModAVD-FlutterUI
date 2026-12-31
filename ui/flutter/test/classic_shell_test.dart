import 'dart:convert';

import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:modavd_fluent/backend.dart';
import 'package:modavd_fluent/brand.dart';
import 'package:modavd_fluent/classic_layout.dart';
import 'package:modavd_fluent/features/classic/live/classic_zoom_stage.dart';
import 'package:modavd_fluent/features/classic/panes/classic_pane_batch.dart';
import 'package:modavd_fluent/features/classic/panes/classic_pane_create.dart';
import 'package:modavd_fluent/features/classic/shell/classic_context_menu.dart';
import 'package:modavd_fluent/features/classic/shell/classic_deck_widget.dart';
import 'package:modavd_fluent/features/classic/shell/classic_draft_card.dart';
import 'package:modavd_fluent/features/classic/shell/classic_landscape_painter.dart';
import 'package:modavd_fluent/features/classic/shell/classic_multi_dock.dart';
import 'package:modavd_fluent/features/classic/shell/classic_status_line.dart';
import 'package:modavd_fluent/features/classic/state/classic_steps.dart';
import 'package:modavd_fluent/features/classic/state/classic_tokens.dart';
import 'package:modavd_fluent/main.dart';
import 'package:modavd_fluent/model.dart';

// 1x1 transparent/opaque PNG bytes valid for ui.instantiateImageCodec.
final Uint8List _valid1x1Png = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==',
);

class _MockShellBackend extends Backend {
  _MockShellBackend()
    : super.forLoopback(
        Session.parse(r'C:\ClassicShellTest', {
          'root': r'C:\ClassicShellTest',
          'pid': 1,
          'port': 1,
          'url': 'http://127.0.0.1:1/',
          'token': 'b' * 64,
        }),
        () async => true,
      );

  final List<(String method, String route, Object? body, Json? query)> calls =
      [];

  Json pageState = <String, dynamic>{};
  Map<int, List<Json>> appsByInstance = {};
  Map<String, dynamic> checkResponse = {
    'ready': true,
    'items': const <Json>[],
    'components': const <Json>[],
  };
  Map<String, dynamic> componentsResponse = {
    'components': [
      {'id': 'system-image', 'installed': true, 'required': true},
      {'id': 'platform-tools', 'installed': true, 'required': true},
      {'id': 'emulator', 'installed': true, 'required': true},
    ],
  };
  Uint8List? thumbnailPng = _valid1x1Png;
  String thumbnailFrame = 'thumb-1';
  int arrangeWindowsCount = 2;

  @override
  Future<Json> get(String route, [Json? query]) async {
    calls.add(('GET', route, null, query));
    if (route == '/page-state') return pageState;
    if (route == '/check') return checkResponse;
    if (route == '/components') return componentsResponse;
    if (route == '/update') {
      return {'supported': false, 'checked': true, 'current_version': '0.35.0'};
    }
    if (route == '/boot-count') return {'enabled': false};
    if (route == '/bosskey') return {'supported': true};
    final appsMatch = RegExp(r'^/instances/(\d+)/apps$').firstMatch(route);
    if (appsMatch != null) {
      final idx = int.parse(appsMatch.group(1)!);
      return {'apps': appsByInstance[idx] ?? const <Json>[]};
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
    if (method == 'PUT' && route == '/page-state' && body is Map) {
      pageState = {...pageState, ...Map<String, dynamic>.from(body)};
      return pageState;
    }
    if (route == '/windows/arrange') {
      return {'count': arrangeWindowsCount};
    }
    if (route == '/instances' && method == 'POST') {
      return {
        'id': 'job-create-new',
        'kind': 'create',
        'index': 5,
        'state': 'running',
        'progress': {'step': 'create', 'percent': 10},
      };
    }
    final stopMatch = RegExp(r'^/instances/(\d+)/stop$').firstMatch(route);
    if (stopMatch != null) {
      final idx = int.parse(stopMatch.group(1)!);
      return {
        'id': 'job-stop-$idx',
        'kind': 'stop',
        'index': idx,
        'state': 'running',
      };
    }
    final patchMatch = RegExp(r'^/instances/(\d+)$').firstMatch(route);
    if (method == 'PATCH' && patchMatch != null) {
      return {'applies_next_boot': true, 'applied_immediately': false};
    }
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
    if (route.endsWith('/screenshot') && query?['format'] == 'thumbnail') {
      final after = query?['after'];
      if (thumbnailPng == null || after == thumbnailFrame) {
        return (
          statusCode: 204,
          bytes: Uint8List(0),
          headers: <String, String>{},
        );
      }
      return (
        statusCode: 200,
        bytes: thumbnailPng!,
        headers: <String, String>{
          'content-type': 'image/png',
          'x-shot-frame': thumbnailFrame,
        },
      );
    }
    if (route.endsWith('/screenshot') && query?['format'] == 'rgba') {
      final after = query?['after'];
      if (after == 'live-frame-1') {
        return (
          statusCode: 204,
          bytes: Uint8List(0),
          headers: <String, String>{},
        );
      }
      final rgba = Uint8List.fromList(List<int>.filled(4 * 4 * 4, 255));
      return (
        statusCode: 200,
        bytes: rgba,
        headers: const <String, String>{
          'content-type': 'application/octet-stream',
          'x-shot-frame': 'live-frame-1',
          'x-shot-width': '4',
          'x-shot-height': '4',
          'x-shot-stride': '16',
          'x-shot-rotation': '0',
          'x-shot-layout': 'landscape',
        },
      );
    }
    return (
      statusCode: 200,
      bytes: Uint8List(0),
      headers: <String, String>{},
    );
  }
}

class _MockShellManager extends Manager {
  _MockShellManager({_MockShellBackend? backend})
    : _backend = backend ?? _MockShellBackend() {
    live = true;
    info = {
      'api_version': 1,
      'version': '0.35.0',
      'platform': 'windows',
      'arch': 'amd64',
      'live_screenshots': true,
      'live_touch': true,
      'game_sessions': true,
      'root': {
        'root': r'C:\ClassicShellTest',
        'version': '0.35.0',
        'arrange_windows_supported': true,
        'instance_archive_supported': true,
        'homepage_supported': true,
        'engines': [
          {'kind': 'classic'},
          {'kind': 'next'},
        ],
      },
      'capabilities': {
        'instance_archive': true,
        'components_fetch': true,
        'reports': true,
        'open_folders': true,
      },
      'host_capabilities': {
        'instance_archive': true,
        'components_fetch': true,
        'reports': true,
        'open_folders': true,
        'engine_switch': true,
      },
    };
    listSnapshot = {
      'root': r'C:\ClassicShellTest',
      'version': '0.35.0',
      'arrange_windows_supported': true,
      'instance_archive_supported': true,
      'keymap_supported': true,
      'game_import_supported': true,
      'host_memory': {'total_bytes': 32 * 1024 * 1024 * 1024, 'available_bytes': 16 * 1024 * 1024 * 1024},
      'capabilities': {
        'engine_switch': true,
        'instance_archive': true,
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
    setThemeStyle(ModAvdThemeStyle.classic);
  }

  final _MockShellBackend _backend;

  @override
  _MockShellBackend get api => _backend;

  @override
  bool get connected => true;

  @override
  Future<void> refresh() async {}

  @override
  Future<void> refreshUiPreferences() async {}

  void seed({
    List<Json>? insts,
    List<Json>? jobList,
    Json? snapshotExtra,
  }) {
    if (insts != null) {
      instances = insts;
      listSnapshot = {
        ...listSnapshot,
        ...?snapshotExtra,
        'instances': insts,
      };
    }
    if (jobList != null) {
      jobs = jobList;
    }
    notifyChanged();
  }
}

Json _inst(
  int index, {
  String name = '',
  bool running = false,
  String status = 'offline',
  String engine = 'next',
  String? busy,
  String? adbAddress,
  bool? window,
  Json? config,
  Json? dataSpace,
}) => {
  'index': index,
  'name': 'mas_$index',
  'title': name,
  'running': running,
  'status': status,
  'engine': engine,
  'busy': ?busy,
  'adb_address': adbAddress ?? '127.0.0.1:${5555 + index * 2}',
  'window': ?window,
  'config': {
    'title': name,
    'memory_mb': 6144,
    'cpu': 6,
    'fps': 60,
    'resolution': 1080,
    'width': 1920,
    'height': 1080,
    'dpi': 280,
    'orientation': 'landscape',
    'sound': 'window',
    'data_disk_mode': 'auto',
    'data_partition_gb': 64,
    ...?config,
  },
  'engine_caps': const {
    'known': true,
    'boot': true,
    'resume': true,
    'change': true,
    'compact': true,
    'app_proxy': true,
    'clone': true,
    'root': true,
    'kernelsu': true,
    'play_store': true,
    'gles32': true,
    'bridge': true,
    'keymap': true,
    'app_keepalive': true,
    'diagnostics': true,
    'force_stop': true,
    'window_show': true,
    'window_detach': true,
    'smart_memory_optimization': true,
  },
  'data_space': dataSpace ?? const {'host_bytes': 24696061952},
};

Future<void> _pumpShell(
  WidgetTester t,
  _MockShellManager manager, {
  Size size = const Size(1280, 800),
}) async {
  t.view.devicePixelRatio = 1;
  t.view.physicalSize = size;
  addTearDown(t.view.resetPhysicalSize);
  addTearDown(t.view.resetDevicePixelRatio);

  await t.pumpWidget(Launcher(manager: manager, initialTiles: true));
  await t.pump();
  await t.pump(const Duration(milliseconds: 50));
  await t.pump(const Duration(milliseconds: 100));
}

void main() {
  testWidgets('Classic progress resumes and stops after shutdown grace', (t) async {
    const progress = ClassicProgress(
      at: 0,
      share: 0.5,
      text: '',
      percent: '',
      left: '',
      steps: [''],
      fills: [0.5],
      grows: [1],
      roam: true,
    );
    for (final state in [
      progress,
      progress.copyWith(roam: false),
      progress,
      progress.copyWith(roam: false, drain: true),
    ]) {
      await t.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(),
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: ClassicTokensScope(
              tokens: ClassicTokens.resolve(dark: false),
              child: Center(child: ClassicStepsBar(progress: state)),
            ),
          ),
        ),
      );
      await t.pump(const Duration(milliseconds: 100));
      expect(t.takeException(), isNull);
    }
    await t.pump(const Duration(seconds: 3));
    expect(t.hasRunningAnimations, isFalse);
  });

  testWidgets(
    'Card states: on (thumbnail), off (landscape), starting (steps+ETA), stopping (grace), error, createfail',
    (t) async {
      final manager = _MockShellManager();
      addTearDown(manager.api.close);

      manager.api.pageState = {
        'layout': {
          'mode': 'free',
          'sizes': {
            '0': 'M',
            '1': 'M',
            '2': 'M',
            '3': 'M',
            '4': 'M',
            '5': 'M',
            '6': 'M',
          },
        },
      };
      final nowMs = DateTime.now().millisecondsSinceEpoch;
      manager.seed(
        insts: [
          _inst(0, name: 'OnlineBox', running: true, status: 'online'),
          _inst(1, name: 'OfflineBox', running: false, status: 'offline'),
          _inst(2, name: 'StartingBox', running: false, status: 'offline')
            ..['boot_progress'] = 350,
          _inst(3, name: 'StoppingBox', running: true, status: 'online'),
          _inst(4, name: 'ErrorBox', running: false, status: 'offline'),
          _inst(5, name: 'BrokenBox', running: false, status: 'create_failed')
            ..['creation_error'] = 'Disk image corrupt',
          _inst(6, name: 'CreatingBox', running: false, status: 'creating')
            ..['creation_progress'] = 40
            ..['create_eta'] = {'total_ms': 60000, 'end_ms': nowMs + 20000},
        ],
        jobList: [
          {
            'id': 'j-start-2',
            'index': 2,
            'kind': 'start',
            'state': 'running',
            'progress': {
              'step': 'boot',
              'done': 35,
              'total': 100,
            },
          },
          {
            'id': 'j-create-6',
            'index': 6,
            'kind': 'create',
            'state': 'running',
            'progress': {
              'step': 'boot',
              'done': 40,
              'total': 100,
              'create_eta': {'total_ms': 60000, 'end_ms': nowMs + 20000},
            },
          },
          {
            'id': 'j-stop-3',
            'index': 3,
            'kind': 'stop',
            'state': 'running',
            'progress': {'step': 'grace'},
          },
          {
            'id': 'j-fail-4',
            'index': 4,
            'kind': 'start',
            'state': 'failed',
            'created_at': '2026-12-30T10:00:00Z',
            'error': {
              'message': 'Emulator exited unexpectedly',
              'advice': 'Check graphics driver',
            },
          },
        ],
      );

      await _pumpShell(t, manager);
      await t.pump(const Duration(milliseconds: 300));
      for (var k = 0; k < 4; k++) {
        await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
        await t.pump(const Duration(milliseconds: 50));
      }

      expect(find.byType(ClassicShell), findsOneWidget);
      expect(find.text('OnlineBox'), findsOneWidget);
      expect(find.text('OfflineBox'), findsOneWidget);
      expect(find.text('StartingBox'), findsOneWidget);
      expect(find.text('ErrorBox'), findsOneWidget);
      expect(find.text('BrokenBox'), findsOneWidget);

      // Online card fetched thumbnail and rendered Image.memory.
      expect(
        manager.api.calls.any(
          (c) => c.$2 == '/instances/0/screenshot' && c.$4?['format'] == 'thumbnail',
        ),
        isTrue,
      );
      final onlineCard = find.byKey(const ValueKey('classic-card-0'));
      expect(
        find.descendant(of: onlineCard, matching: find.byType(Image)),
        findsOneWidget,
      );

      // Off card shows ClassicLandscape and Start button.
      final offlineCard = find.byKey(const ValueKey('classic-card-1'));
      expect(
        find.descendant(of: offlineCard, matching: find.byType(ClassicLandscape)),
        findsOneWidget,
      );
      expect(
        find.descendant(of: offlineCard, matching: find.text('Start')),
        findsOneWidget,
      );

      // Starting card shows lit sun, ClassicStepsBar, step text, percent & ETA.
      final startingCard = find.byKey(const ValueKey('classic-card-2'));
      expect(
        find.descendant(of: startingCard, matching: find.byType(ClassicStepsBar)),
        findsOneWidget,
      );
      expect(
        find.descendant(of: startingCard, matching: find.text('Boot Android')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: startingCard, matching: find.text('35%')),
        findsOneWidget,
      );

      // Creating card shows ClassicStepsBar, step text, percent & ETA.
      final creatingCard = find.byKey(const ValueKey('classic-card-6'));
      expect(
        find.descendant(of: creatingCard, matching: find.byType(ClassicStepsBar)),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: creatingCard,
          matching: find.textContaining(RegExp(r'About (19|20)s left')),
        ),
        findsOneWidget,
      );

      // Stopping card shows grace countdown overlay & Cancel action.
      final stoppingCard = find.byKey(const ValueKey('classic-card-3'));
      expect(
        find.descendant(of: stoppingCard, matching: find.text('StoppingBox')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: stoppingCard,
          matching: find.text('Shutting down in 3s'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(of: stoppingCard, matching: find.text('Cancel')),
        findsOneWidget,
      );

      // Error card shows failure overlay ("Start failed" + "View reason").
      final errorCard = find.byKey(const ValueKey('classic-card-4'));
      expect(
        find.descendant(of: errorCard, matching: find.text('Start failed')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: errorCard, matching: find.text('View reason')),
        findsOneWidget,
      );

      // Createfail card shows "Create incomplete" overlay and Delete/Continue.
      final brokenCard = find.byKey(const ValueKey('classic-card-5'));
      expect(
        find.descendant(
          of: brokenCard,
          matching: find.text('Create incomplete'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(of: brokenCard, matching: find.text('Delete')),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'Card sizes S/M/L/X (with pinned app deck), R list view responsive hide, and Layout menu',
    (t) async {
      final manager = _MockShellManager();
      addTearDown(manager.api.close);

      manager.api.appsByInstance[0] = [
        {'package': 'com.game.alpha', 'name': 'Alpha Game', 'system': false},
        {'package': 'com.game.beta', 'name': 'Beta App', 'system': false},
      ];
      manager.api.pageState = {
        'apps': {
          '0': ['com.game.alpha'],
        },
        'layout': {
          'mode': 'free',
          'sizes': {'0': 'X', '1': 'S'},
        },
      };
      manager.seed(
        insts: [
          _inst(0, name: 'DeckHost', running: true, status: 'online'),
          _inst(1, name: 'CompactOne', running: false, status: 'offline'),
        ],
      );

      await _pumpShell(t, manager);
      await t.pump(const Duration(milliseconds: 300));

      // X card displays pinned app deck and Add button.
      final deckCard = find.byKey(const ValueKey('classic-card-0'));
      expect(
        find.descendant(of: deckCard, matching: find.byType(ClassicDeckWidget)),
        findsOneWidget,
      );
      expect(
        find.descendant(of: deckCard, matching: find.text('Alpha Game')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: deckCard, matching: find.text('Add')),
        findsOneWidget,
      );

      // S card displays inline config line without screen.
      final smallCard = find.byKey(const ValueKey('classic-card-1'));
      expect(
        find.descendant(of: smallCard, matching: find.byType(ClassicLandscape)),
        findsNothing,
      );
      expect(find.textContaining('Stopped · 6 cores 6 GB'), findsOneWidget);

      // Open Layout menu -> test M / L / X / S presets + Auto + List + Arrange windows.
      await t.tap(find.text('Layout'));
      await t.pump(const Duration(milliseconds: 100));

      expect(find.text('Auto layout'), findsOneWidget);
      expect(find.text('Custom layout'), findsOneWidget);
      expect(find.text('List'), findsOneWidget);
      expect(find.text('Small'), findsOneWidget);
      expect(find.text('Medium'), findsOneWidget);
      expect(find.text('Large'), findsOneWidget);
      expect(find.text('Extra large'), findsOneWidget);

      // Set all card sizes to Large.
      await t.tap(find.text('Large'));
      await t.pump(const Duration(milliseconds: 300));
      expect(find.text('All card sizes changed to “Large”'), findsOneWidget);

      // Undo layout resize via status line receipt (may be inside popover if head bar is narrow).
      final openedPopover = find.text('Undo').evaluate().isEmpty;
      if (openedPopover) {
        await t.tap(find.text('All card sizes changed to “Large”'));
        await t.pump(const Duration(milliseconds: 300));
      }
      await t.tap(find.text('Undo'));
      await t.pump(const Duration(milliseconds: 300));
      if (openedPopover) {
        await t.sendKeyEvent(LogicalKeyboardKey.escape);
        await t.pump(const Duration(milliseconds: 300));
      }
      expect(
        find.descendant(of: deckCard, matching: find.byType(ClassicDeckWidget)),
        findsOneWidget,
      );

      // Switch to List view (R) -> shows ADB address at 1280px.
      await t.tap(find.text('Layout'));
      await t.pump(const Duration(milliseconds: 200));
      await t.tap(find.text('List'));
      await t.pump();
      await t.pump(const Duration(milliseconds: 350));

      expect(find.text('127.0.0.1:5555'), findsOneWidget);
      expect(find.text('127.0.0.1:5557'), findsOneWidget);

      // Arrange windows button in HeadBar calls POST /windows/arrange.
      await t.tap(find.text('Arrange windows'));
      await t.pump(const Duration(milliseconds: 200));
      expect(
        manager.api.calls.any((c) => c.$2 == '/windows/arrange'),
        isTrue,
      );
      expect(find.text('Arranged 2 windows'), findsOneWidget);

      // Responsive hide in List view at narrow width (<= 864 hides ADB address).
      t.view.physicalSize = const Size(820, 700);
      await t.pump(const Duration(milliseconds: 350));
      expect(find.text('127.0.0.1:5555'), findsNothing);
    },
  );

  testWidgets(
    'Status line: idle summary + RAM, expand/pin popover table, 3s shutdown grace countdown + Cancel',
    (t) async {
      final manager = _MockShellManager();
      addTearDown(manager.api.close);

      // Disable optional head buttons so the status line has room for host RAM summary.
      manager.seed(
        insts: [
          _inst(0, name: 'InstZero', running: false, status: 'offline'),
          _inst(1, name: 'InstOne', running: true, status: 'online'),
        ],
        snapshotExtra: const {
          'arrange_windows_supported': false,
          'instance_archive_supported': false,
        },
      );
      (manager.info['root'] as Map<String, dynamic>)['arrange_windows_supported'] = false;
      (manager.info['root'] as Map<String, dynamic>)['instance_archive_supported'] = false;

      await _pumpShell(t, manager);
      await t.pump(const Duration(milliseconds: 250));

      // Idle summary & host RAM readout.
      expect(find.text('1 running'), findsOneWidget);
      expect(find.text('Memory 16 / 32 GB'), findsOneWidget);

      // Tap status line pill to open & pin popover table.
      await t.tap(find.text('1 running'));
      await t.pump(const Duration(milliseconds: 150));
      expect(find.byType(ClassicStatusLinePopover), findsOneWidget);
      expect(find.text('InstZero'), findsWidgets);
      expect(find.text('InstOne'), findsWidgets);

      // The outside click must reach the control underneath the popover.
      await t.tap(find.text('Settings').first);
      await t.pump();
      await t.pump(const Duration(milliseconds: 300));
      expect(find.byKey(const ValueKey('theme-style-choice')), findsOneWidget);
      await t.sendKeyEvent(LogicalKeyboardKey.escape);
      await t.pump(const Duration(milliseconds: 100));

      // Seed active 3s shutdown grace job and verify status line drain + Cancel button.
      manager.seed(
        jobList: [
          {
            'id': 'j-grace-1',
            'index': 1,
            'kind': 'stop',
            'state': 'running',
            'progress': {'step': 'grace'},
          },
        ],
      );
      await t.pump(const Duration(milliseconds: 100));

      expect(find.text('Shutting down in 3s'), findsWidgets);
      final pill = find.byType(ClassicStatusLinePill);
      final cancelInPill = find.descendant(of: pill, matching: find.text('Cancel'));
      expect(cancelInPill, findsOneWidget);

      await t.tap(cancelInPill);
      await t.pump(const Duration(milliseconds: 100));
      expect(
        manager.api.calls.any(
          (c) => c.$1 == 'POST' && c.$2 == '/jobs/j-grace-1/cancel',
        ),
        isTrue,
      );
    },
  );

  testWidgets(
    'Multi-select dock: Select, pick cards, Select all/Deselect all, Batch settings with Multiple values + undo + save + Restart now, delete confirmation',
    (t) async {
      final manager = _MockShellManager();
      addTearDown(manager.api.close);

      manager.api.pageState = {
        'layout': {
          'mode': 'free',
          'sizes': {
            '0': 'M',
            '1': 'M',
            '2': 'M',
            '3': 'M',
            '4': 'M',
            '5': 'M',
          },
        },
      };
      manager.seed(
        insts: [
          _inst(
            0,
            name: 'NodeA',
            running: true,
            status: 'online',
            config: {'cpu': 4, 'memory_mb': 4096, 'fps': 60, 'resolution': 1080, 'dpi': 280},
          ),
          _inst(
            1,
            name: 'NodeB',
            running: false,
            status: 'offline',
            config: {'cpu': 6, 'memory_mb': 6144, 'fps': 60, 'resolution': 1080, 'dpi': 280},
          ),
        ],
      );

      await _pumpShell(t, manager);
      await t.pump(const Duration(milliseconds: 250));

      // Enter multi-select mode.
      await t.tap(find.text('Select'));
      await t.pump(const Duration(milliseconds: 150));

      expect(find.byType(ClassicMultiDock), findsOneWidget);
      expect(find.text('0 selected'), findsOneWidget);

      // Select NodeA card, then Select all -> Deselect all -> Select all.
      await t.tap(find.byKey(const ValueKey('classic-card-0')));
      await t.pump(const Duration(milliseconds: 100));
      expect(find.text('1 selected'), findsOneWidget);

      await t.tap(find.text('Select all'));
      await t.pump(const Duration(milliseconds: 100));
      expect(find.text('2 selected'), findsOneWidget);
      expect(find.text('Deselect all'), findsOneWidget);

      await t.tap(find.text('Deselect all'));
      await t.pump(const Duration(milliseconds: 100));
      expect(find.text('0 selected'), findsOneWidget);

      await t.tap(find.text('Select all'));
      await t.pump(const Duration(milliseconds: 100));
      expect(find.text('2 selected'), findsOneWidget);

      // Open Batch settings pane -> shows Multiple values for mixed Memory/CPU.
      await t.tap(find.text('Batch settings'));
      await t.pump(const Duration(milliseconds: 200));
      expect(find.byType(ClassicPaneBatch), findsOneWidget);
      expect(find.text('Multiple values'), findsWidgets);

      // Change Sound to "Always on" -> undo icon appears, change Memory to 8 GB, save -> Restart now prompt.
      await t.ensureVisible(find.text('Always on'));
      await t.tap(find.text('Always on'));
      await t.pump(const Duration(milliseconds: 100));
      final undoSound = find.byTooltip('Undo changes to “Sound”');
      expect(undoSound, findsOneWidget);
      await t.ensureVisible(undoSound);
      await t.tap(undoSound);
      await t.pump(const Duration(milliseconds: 100));
      expect(undoSound, findsNothing);

      // Change Sound again and save.
      await t.ensureVisible(find.text('Always on'));
      await t.tap(find.text('Always on'));
      await t.pump(const Duration(milliseconds: 100));
      await t.tap(find.text('Save'));
      await t.pump(const Duration(milliseconds: 200));

      expect(
        manager.api.calls.where((c) => c.$1 == 'PATCH').length,
        2,
      );
      expect(find.text('Restart 1 instance'), findsOneWidget);
      if (find.text('Restart').evaluate().isEmpty) {
        await t.tap(find.text('Restart 1 instance'));
        await t.pump(const Duration(milliseconds: 100));
      }
      expect(find.text('Restart'), findsOneWidget);

      // Open Delete confirmation in dock (only offline NodeB is deletable, NodeA skipped).
      await t.tap(find.descendant(of: find.byType(ClassicMultiDock), matching: find.byTooltip('Delete')));
      await t.pump(const Duration(milliseconds: 100));
      expect(find.text('Delete “NodeB”?'), findsOneWidget);
      expect(
        find.text(
          'All data will be deleted and cannot be recovered. 1 running will be skipped.',
        ),
        findsOneWidget,
      );

      // Wait past ASK_MS (700ms wall clock + timer) and confirm delete.
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 750)));
      await t.pump(const Duration(milliseconds: 750));
      await t.tap(
        find.descendant(of: find.byType(ClassicMultiDock), matching: find.text('Delete')),
      );
      await t.pump(const Duration(milliseconds: 150));
      expect(
        manager.api.calls.any((c) => c.$1 == 'DELETE' && c.$2 == '/instances/1'),
        isTrue,
      );
    },
  );

  testWidgets(
    'Draft card -> new pane flow: inline quick create, All options -> ClassicPaneCreate with count stepper, custom WxH, disk auto/manual',
    (t) async {
      final manager = _MockShellManager();
      addTearDown(manager.api.close);
      manager.seed(insts: [_inst(0, name: 'Existing')]);

      await _pumpShell(t, manager);
      await t.pump(const Duration(milliseconds: 200));

      // Click "New instance" -> opens ClassicDraftCard.
      await t.tap(find.text('New instance'));
      await t.pump(const Duration(milliseconds: 200));

      expect(find.byType(ClassicDraftCard), findsOneWidget);
      expect(find.text('All options'), findsOneWidget);

      // Open "All options" -> ClassicPaneCreate slides open; draft card switches to preview mode.
      await t.tap(find.text('All options'));
      await t.pump(const Duration(milliseconds: 200));

      expect(find.byType(ClassicPaneCreate), findsOneWidget);
      expect(find.text('Default name: emu-1'), findsOneWidget);

      // Count stepper: increase to 2, then decrease back to 1.
      await t.tap(find.byTooltip('Increase by 1'));
      await t.pump(const Duration(milliseconds: 100));
      expect(find.text('Create 2'), findsOneWidget);
      await t.tap(find.byTooltip('Decrease by 1'));
      await t.pump(const Duration(milliseconds: 100));
      expect(find.text('Create'), findsOneWidget);

      // Custom resolution reveals Width x Height inputs.
      await t.tap(find.text('Custom'));
      await t.pump(const Duration(milliseconds: 100));
      expect(find.text('Width × Height'), findsOneWidget);

      // Disk Auto -> Set limit toggle reveals GB input.
      await t.tap(find.text('Set limit'));
      await t.pump(const Duration(milliseconds: 100));
      expect(find.text('Limit'), findsOneWidget);

      // Submit create -> POST /instances.
      await t.tap(find.text('Create'));
      await t.pump(const Duration(milliseconds: 150));
      expect(
        manager.api.calls.any((c) => c.$1 == 'POST' && c.$2 == '/instances'),
        isTrue,
      );
    },
  );

  testWidgets(
    'Inline zoomed live viewer: F + T strip, back/home/recents/shot/showWindow, FPS dropdown 15|30|60',
    (t) async {
      final manager = _MockShellManager();
      addTearDown(manager.api.close);

      manager.api.pageState = {
        'layout': {
          'mode': 'free',
          'sizes': {
            '0': 'M',
            '1': 'M',
            '2': 'M',
            '3': 'M',
            '4': 'M',
            '5': 'M',
          },
        },
      };
      manager.seed(
        insts: [
          _inst(0, name: 'LiveOne', running: true, status: 'online'),
          _inst(1, name: 'AsideTwo', running: false, status: 'offline'),
        ],
      );

      await _pumpShell(t, manager);
      await t.pump(const Duration(milliseconds: 250));

      // Click "View screen" on LiveOne.
      final card0 = find.byKey(const ValueKey('classic-card-0'));
      await t.tap(find.descendant(of: card0, matching: find.text('View screen')));
      await t.pump(const Duration(milliseconds: 300));
      await t.pump(const Duration(milliseconds: 100));

      expect(find.byType(ClassicZoomStage), findsOneWidget);
      expect(find.byType(ClassicZoomKeysBar), findsOneWidget);
      expect(find.text('Collapse'), findsOneWidget);

      // Verify aside T strip shows AsideTwo.
      final card1 = find.byKey(const ValueKey('classic-card-1'));
      expect(
        find.descendant(of: card1, matching: find.text('AsideTwo')),
        findsOneWidget,
      );

      // Click Back, Home, Recents, Screenshot, Open window.
      await t.tap(find.byTooltip('Back'));
      await t.tap(find.byTooltip('Home'));
      await t.tap(find.byTooltip('Recents'));
      await t.tap(find.byTooltip('Screenshot'));
      await t.tap(find.byTooltip('Open window'));
      await t.pump(const Duration(milliseconds: 200));

      expect(
        manager.api.calls.any(
          (c) =>
              c.$1 == 'POST' &&
              c.$2 == '/instances/0/input' &&
              c.$3 is Map &&
              (c.$3 as Map)['key'] == 'back',
        ),
        isTrue,
      );
      expect(
        manager.api.calls.any(
          (c) =>
              c.$1 == 'POST' &&
              c.$2 == '/instances/0/input' &&
              c.$3 is Map &&
              (c.$3 as Map)['key'] == 'home',
        ),
        isTrue,
      );
      expect(
        manager.api.calls.any(
          (c) =>
              c.$1 == 'POST' &&
              c.$2 == '/instances/0/input' &&
              c.$3 is Map &&
              (c.$3 as Map)['key'] == 'recents',
        ),
        isTrue,
      );
      expect(
        manager.api.calls.any(
          (c) => c.$1 == 'POST' && c.$2 == '/instances/0/screenshot',
        ),
        isTrue,
      );
      expect(
        manager.api.calls.any(
          (c) => c.$1 == 'POST' && c.$2 == '/instances/0/window',
        ),
        isTrue,
      );

      // Open FPS dropdown and switch 15 -> 60 FPS -> persists PUT /page-state.
      await t.tap(find.text('Cap 15 FPS'));
      await t.pump(const Duration(milliseconds: 100));
      expect(find.text('Cap 30 FPS'), findsOneWidget);
      expect(find.text('Cap 60 FPS'), findsOneWidget);
      await t.tap(find.text('Cap 60 FPS'));
      await t.pump(const Duration(milliseconds: 400));

      expect(
        manager.api.calls.any(
          (c) =>
              c.$1 == 'PUT' &&
              c.$2 == '/page-state' &&
              c.$3 is Map &&
              (c.$3 as Map)['preview_fps'] == 60,
        ),
        isTrue,
      );
    },
  );

  testWidgets(
    'Escape precedence chain: dialog -> menu -> statusLine -> pane -> multi -> zoom',
    (t) async {
      final manager = _MockShellManager();
      addTearDown(manager.api.close);

      manager.seed(
        insts: [
          _inst(0, name: 'FocusInst', running: true, status: 'online'),
          _inst(1, name: 'SecondInst', running: false, status: 'offline'),
        ],
        snapshotExtra: const {'arrange_windows_supported': false},
      );
      (manager.info['root'] as Map<String, dynamic>)['arrange_windows_supported'] = false;

      await _pumpShell(t, manager);
      await t.pump(const Duration(milliseconds: 250));

      // 1) Zoom in on FocusInst.
      await t.tap(
        find.descendant(
          of: find.byKey(const ValueKey('classic-card-0')),
          matching: find.text('View screen'),
        ),
      );
      await t.pump(const Duration(milliseconds: 150));
      expect(find.byType(ClassicZoomStage), findsOneWidget);

      // 2) Open pane (Settings).
      await t.tap(find.text('Settings').first);
      await t.pump(const Duration(milliseconds: 150));
      expect(find.text('General'), findsOneWidget);

      // 3) Open Layout menu -> Escape #1 closes menu only.
      await t.tap(find.text('Layout'));
      await t.pump(const Duration(milliseconds: 150));
      expect(find.byType(ClassicMenuOverlay), findsOneWidget);
      expect(find.text('Auto layout'), findsOneWidget);

      await t.sendKeyEvent(LogicalKeyboardKey.escape);
      await t.pump(const Duration(milliseconds: 150));
      expect(find.text('Auto layout'), findsNothing);
      expect(find.text('General'), findsOneWidget);
      expect(find.byType(ClassicZoomStage), findsOneWidget);

      // 4) Open status line popover -> Escape #2 closes statusLine popover only.
      await t.tap(find.text('1 running'));
      await t.pump(const Duration(milliseconds: 150));
      expect(find.text('SecondInst'), findsWidgets);

      await t.sendKeyEvent(LogicalKeyboardKey.escape);
      await t.pump(const Duration(milliseconds: 150));
      // Popover closed -> SecondInst no longer duplicated in popover table.
      expect(find.text('SecondInst'), findsOneWidget);
      expect(find.text('General'), findsOneWidget);
      expect(find.byType(ClassicZoomStage), findsOneWidget);

      // Escape #3 -> closes pane only.
      await t.sendKeyEvent(LogicalKeyboardKey.escape);
      await t.pump(const Duration(milliseconds: 150));
      expect(find.text('General'), findsNothing);
      expect(find.byType(ClassicZoomStage), findsOneWidget);

      // Escape #4 -> closes zoom.
      await t.sendKeyEvent(LogicalKeyboardKey.escape);
      await t.pump(const Duration(milliseconds: 350));
      expect(find.byType(ClassicZoomStage), findsNothing);

      // Verify multi-select Escape priority (above zoom if somehow open, and below pane).
      await t.tap(find.text('Select'));
      await t.pump(const Duration(milliseconds: 150));
      expect(find.byType(ClassicMultiDock), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('classic-card-0')));
      await t.pump(const Duration(milliseconds: 100));
      await t.tap(find.text('Batch settings'));
      await t.pump(const Duration(milliseconds: 300));
      expect(find.byType(ClassicPaneBatch), findsOneWidget);

      // Escape closes batch pane first, keeping multi-select dock open.
      await t.sendKeyEvent(LogicalKeyboardKey.escape);
      await t.pump(const Duration(milliseconds: 150));
      await t.pump();
      expect(find.byType(ClassicPaneBatch), findsNothing);
      expect(find.text('1 selected'), findsOneWidget);

      // Next Escape exits multi-select mode.
      await t.sendKeyEvent(LogicalKeyboardKey.escape);
      await t.pump(const Duration(milliseconds: 150));
      expect(find.text('1 selected'), findsNothing);
      expect(find.text('Batch settings'), findsNothing);

      // Verify modal dialog barrier blocks shell Escape from closing underlying pane.
      await t.tap(find.text('Settings').first);
      await t.pump(const Duration(milliseconds: 150));
      expect(find.text('General'), findsOneWidget);

      // Open archive import dialog (modal).
      await t.tap(find.text('Import instance'));
      await t.pump(const Duration(milliseconds: 150));
      expect(find.text('Import instance'), findsWidgets);

      await t.sendKeyEvent(LogicalKeyboardKey.escape);
      await t.pump(const Duration(milliseconds: 150));
      // Dialog closes, underlying Settings pane remains open.
      expect(find.text('General'), findsOneWidget);
    },
  );
}
