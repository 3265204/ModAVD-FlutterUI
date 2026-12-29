import 'dart:async';
import 'dart:io' show Platform;
import 'dart:ui' show AppExitResponse;

import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:modavd_fluent/backend.dart';
import 'package:modavd_fluent/main.dart';
import 'package:modavd_fluent/live_viewer.dart';
import 'package:modavd_fluent/domain/instance_target.dart';
import 'package:modavd_fluent/domain/device_options.dart';
import 'package:modavd_fluent/presentation/manager_combo_box.dart';
import 'package:modavd_fluent/presentation/editor_session.dart';
import 'package:modavd_fluent/presentation/navigation.dart';
import 'package:modavd_fluent/model.dart';
import 'package:modavd_fluent/quiet_slider.dart';

Json task(int id, String state, {String kind = 'start', int index = 2}) => {
  'id': 'j$id',
  'state': state,
  'kind': kind,
  'index': index,
  'created_at': '2026-12-16T10:00:00+08:00',
};

class _Session extends Manager {
  _Session() {
    live = true;
    instances = [
      {'name': 'Demo', 'index': 2, 'status': 'offline', 'running': false},
    ];
    uiPreferences.value = (
      theme: 'light',
      language: 'en',
      languageChoice: 'en',
      systemLanguage: 'en',
    );
  }
  @override
  bool get connected => true;
  void replaceRow(Json row) {
    instances = [row];
    notifyListeners();
  }

  @override
  final _Loopback api = _Loopback();
  @override
  Future<void> refresh() async {}
}

class _Loopback extends Backend {
  _Loopback()
    : super.forLoopback(
        Session.parse(r'D:\offline-state-test', {
          'root': r'D:\offline-state-test',
          'pid': 1,
          'port': 1,
          'url': 'http://127.0.0.1:1/',
          'token': List.filled(64, '0').join(),
        }),
        () async => true,
      );
  Json current = {
    'name': 'Demo',
    'index': 2,
    'status': 'offline',
    'running': false,
  };
  Json? deviceOptions;
  int deviceReads = 0;
  int unityReads = 0;
  int diagnoses = 0;
  int renderRate = 48;
  final writes = <(String, Object?, Json?)>[];
  Completer<Json> response = Completer<Json>();
  @override
  Future<dynamic> request(
    String method,
    String route, {
    Object? body,
    Map<String, dynamic>? query,
    List<String>? files,
    String field = 'file',
    dynamic raw,
    bool binary = false,
    bool plain = false,
  }) {
    if (method == 'GET' && route == '/components') {
      return Future.value(<String, dynamic>{'components': []});
    }
    if (method == 'POST' && route == '/instances') {
      writes.add((method, body, query));
      return Future.value(task(8, 'done', kind: 'create', index: 0));
    }
    if (method == 'GET' && route == '/instances/2/frame-diagnosis') {
      diagnoses++;
      final fps = renderRate == 48 ? 48 : 60;
      return Future.value(<String, dynamic>{
        'panel_mhz': 144000,
        'render_min_mhz': renderRate * 1000,
        'render_max_mhz': renderRate * 1000,
        'thermal': 0,
        'power_save': false,
        'lower_peak': false,
        'host': {'state': 'open', 'min_per_mille': 1000},
        'guest': {'state': 'open', 'min_per_mille': 1000, 'virtual': true},
        'host_thermal': 'unknown',
        'window_ms': 30000,
        'present_mfps': fps * 1000,
        'p95_us': 21000,
        'over_100ms': 0,
        'over_50ms': 0,
        'kept_intervals': fps * 30 - 1,
        'kept_ns': 30000000000 - (1000000000 / fps).round(),
        'plateau_fps': fps,
      });
    }
    if (method == 'GET' && route == '/instances/2/unity-refresh') {
      unityReads++;
      if (unityReads >= 3) {
        final kept = unityReads == 3;
        return Future.value({
          'phase': kept ? 'KEEP' : 'FALLBACK',
          'mode': 2,
          'held': kept,
          'panel_mhz': 144000,
          'baseline_mfps': kept ? 48000 : 59970,
          'trial_mfps': kept ? 72000 : 60020,
          if (kept) 'task_mfps': 70120,
        });
      }
      return Future.value({
        'phase': 'FIXED',
        'mode': 1,
        'held': true,
        'panel_mhz': 144000,
        if (unityReads == 1) 'task_mfps': 59945,
      });
    }
    if (method == 'GET' && route == '/instances/2/device-options') {
      deviceReads++;
      return deviceOptions == null
          ? Future.error(const Problem('not found', 404))
          : Future.value(deviceOptions);
    }
    if (method == 'GET' && route == '/instances/2') {
      return Future.value(current);
    }
    if (method == 'PUT' && route == '/instances/2/keymap') {
      writes.add((method, body, query));
      return Future.error(const Problem('conflict', 409));
    }
    if (method == 'PATCH' && route == '/instances/2') {
      writes.add((method, body, query));
      return Future.value(<String, dynamic>{});
    }
    if (method != 'POST' ||
        !{'/instances/2/start', '/jobs/j7/cancel'}.contains(route)) {
      throw StateError(route);
    }
    return response.future;
  }
}

class _Events extends _Loopback {
  int starts = 0, stops = 0, listReads = 0;
  final snapshot = <Json>[];
  @override
  Future<Json> get(String route, [Json? q]) async {
    switch (route) {
      case '/info':
        return {
          'protocol': 2,
          'root': {'root': session.root},
        };
      case '/instances':
        listReads++;
        return {
          'instances': [current],
        };
      case '/jobs':
        return {'jobs': snapshot};
      case '/theme':
        return {'preference': 'light'};
      case '/locale':
        return {'preference': 'en', 'language': 'en', 'system': 'en'};
      default:
        throw StateError(route);
    }
  }

  @override
  Stream<Event> events({Future<void>? abort}) async* {
    starts++;
    yield (name: 'connected', data: <String, dynamic>{});
    await abort!;
    stops++;
  }
}

Future<void> toggleAdvanced(WidgetTester t, ShellState shell) async {
  final header = find.text(shell.strings.advanced);
  await t.ensureVisible(header);
  await t.pumpAndSettle();
  await t.tap(header);
  await t.pumpAndSettle();
}

void main() {
  test('running HTTP 202 cannot replace progress or terminal SSE state', () {
    final manager = Manager();
    for (final end in ['done', 'failed', 'canceled']) {
      manager.jobs = [];
      final pending = task(9, 'running');
      manager.saveJob({
        ...pending,
        'progress': {'step': 'boot', 'done': 6, 'total': 10},
      }, source: JobSource.event);
      manager.saveJob(pending);
      expect(manager.jobs.single['progress']['done'], 6);
      final terminal = task(9, end);
      manager.saveJob(terminal, source: JobSource.event);
      expect(manager.saveJob(pending).raw, terminal);
      expect(manager.pending, 0);
      expect(
        JobLedger.merge(manager.jobs, [pending], JobSource.snapshot).single,
        terminal,
      );
    }
    manager.disconnect();
    manager.saveJob(task(9, 'running'));
    expect(manager.pending, 1);
    manager.dispose();
  });

  test(
    'history retention never evicts running tasks; same-second order is numerical',
    () {
      final many = [
        for (int i = 1; i <= 120; i++) task(i, i < 54 ? 'running' : 'done'),
      ];
      final list = JobLedger.merge([], many, JobSource.snapshot);
      expect(list.length, 53);
      expect(list.every((j) => JobSnapshot(j).active), isTrue);
      final mix = JobLedger.merge([], [
        task(1, 'running'),
        for (int i = 2; i < 75; i++) task(i, 'done'),
      ], JobSource.snapshot);
      expect(mix.length, 50);
      expect(mix.last['id'], 'j1');
      final both = [task(9, 'failed'), task(10, 'running')];
      final row = <String, dynamic>{'index': 2, 'status': 'offline'};
      final power = powerState(row, both);
      expect(power.phase, PowerPhase.starting);
      expect(activityForInstance(row, power, both)?.taskId, 'j10');
    },
  );

  test(
    'cancellation acknowledgement is neither new work nor a shutdown guarantee',
    () {
      expect(
        feedbackFor(JobSnapshot(task(1, 'running')), JobSource.cancellation),
        JobFeedback.cancelRequested,
      );
      final canceled = task(1, 'canceled');
      expect(
        feedbackFor(JobSnapshot(canceled), JobSource.cancellation),
        JobFeedback.canceled,
      );
      final stopped = {
        ...canceled,
        'error': {
          'details': {'reason': 'stopped'},
        },
      };
      expect(
        feedbackFor(JobSnapshot(stopped), JobSource.cancellation),
        JobFeedback.interrupted,
      );
      final queued = {
        ...task(3, 'running', kind: 'create'),
        'progress': {'step': 'queued'},
      };
      expect(
        feedbackFor(JobSnapshot(queued), JobSource.acceptance),
        JobFeedback.queued,
      );
      final launch = {
        ...task(4, 'done'),
        'result': {
          'app': {'ok': false},
        },
      };
      expect(
        feedbackFor(JobSnapshot(launch), JobSource.acceptance),
        JobFeedback.launchFailed,
      );
    },
  );

  test(
    'proxy configured, saved, currently effective and degraded are different',
    () {
      final view = <String, dynamic>{
        'index': 2,
        'enabled': true,
        'apps': ['app.example'],
        'applied': '',
      };
      expect(
        ProxyState.read(view, online: true).status,
        ProxyStatus.configured,
      );
      expect(ProxyState.read(view, online: false).status, ProxyStatus.nextBoot);
      for (final entry in {
        'failed': ProxyStatus.failed,
        'off': ProxyStatus.disabled,
        'booting': ProxyStatus.booting,
        'now': ProxyStatus.verified,
        'next_boot': ProxyStatus.nextBoot,
      }.entries) {
        expect(
          ProxyState.read({...view, 'applied': entry.key}, online: true).status,
          entry.value,
        );
      }
      const marks = {
        'marks': [
          {'index': 1, 'tone': 'ok'},
          {'index': 2, 'tone': 'err', 'text': 'unreachable'},
        ],
      };
      final status = ProxyState.read(view, online: true, event: marks);
      expect(status.enabled, true);
      expect(status.status, ProxyStatus.failed);
      expect(status.detail, 'unreachable');
      expect(
        ProxyState.read({
          ...view,
          'mark': {'tone': 'warn'},
        }, online: true).status,
        ProxyStatus.warning,
      );
      expect(
        ProxyState.read(
          {
            ...view,
            'mark': {'tone': 'ok'},
          },
          online: true,
          event: {'marks': []},
        ).status,
        ProxyStatus.configured,
      );
    },
  );

  test(
    'Go embeds engine choices, including a single choice and a nonstandard default',
    () {
      final info = <String, dynamic>{
        'root': {
          'engines': [
            {
              'kind': 'next',
              'memory_choices': [7168, 2048, 2048, 4096],
              'default_memory_mb': 4096,
            },
          ],
        },
      };
      final memory = EngineResources.read(info, 'next').memory;
      expect(memory.choices, [2048, 4096, 7168]);
      expect(memory.preferred, 4096);
      expect(
        EngineResources.read(
          info,
          'next',
          instance: {
            'engine_caps': {
              'memory_choices': [2048],
            },
          },
        ).memory.choices,
        [2048],
      );
      final problem = Problem.remote(
        'not ready',
        422,
        code: 'not_ready',
        details: {'missing_components': 'system-image, emulator'},
      );
      expect(problem.missingComponents, {'system-image', 'emulator'});
    },
  );

  testWidgets(
    'Launcher presents the reconciled outcome and never queues a cancel response',
    (t) async {
      final manager = _Session();
      addTearDown(manager.api.close);
      await t.pumpWidget(Launcher(manager: manager));
      await t.pumpAndSettle();
      final shell = t.state<ShellState>(find.byType(Shell));
      final first = shell.mutate('/instances/2/start');
      manager.saveJob(task(7, 'failed'), source: JobSource.event);
      manager.api.response.complete(task(7, 'running'));
      await first;
      await t.pumpAndSettle();
      expect(manager.pending, 0);
      expect(shell.error, contains('Failed'));
      manager.api.response = Completer<Json>();
      final second = shell.mutate(
        '/jobs/j7/cancel',
        source: JobSource.cancellation,
      );
      manager.api.response.complete(task(7, 'running'));
      await second;
      await t.pumpAndSettle();
      expect(shell.error, isNot(contains('queued')));
      expect(manager.jobs.single['state'], 'failed');
      await t.pumpWidget(const SizedBox.shrink());
      expect(t.takeException(), isNull);
    },
  );

  test(
    'instance identity includes the session, reused index and boot for live actions',
    () {
      final session = Object();
      final row = <String, dynamic>{
        'index': 2,
        'pid': 17,
        'started_at_ms': 130,
        'path': 'a',
        'title': 'item',
        'engine': 'next',
      };
      final target = InstanceTarget.capture(session, row);
      expect(target.matches(session, {...row}), isTrue);
      expect(target.matches(Object(), row), isFalse);
      expect(target.matches(session, null), isFalse);
      for (final key in ['index', 'path', 'engine', 'title', 'name']) {
        expect(target.matches(session, {...row, key: 'other'}), isFalse);
      }
      for (final key in ['pid', 'started_at_ms']) {
        final next = {...row, key: 99};
        expect(target.matches(session, next), isTrue);
        expect(target.matches(session, next, sameProcess: true), isFalse);
      }
    },
  );

  test(
    'an external repair to the same displayed FPS conflicts with an FPS edit',
    () {
      final invalid = <String, dynamic>{
        'config': {'fps': 60, 'fps_invalid': true},
      };
      final fixed = <String, dynamic>{
        'config': {'fps': 60},
      };
      final oldBackend = <String, dynamic>{
        'config': {'fps': 60, 'fps_invalid': false},
      };
      expect(settingsConflict(invalid, fixed, ['fps']), isTrue);
      expect(settingsConflict(invalid, fixed, ['cpu']), isFalse);
      expect(settingsConflict(oldBackend, fixed, ['fps']), isFalse);
    },
  );

  test(
    'settings compare only touched Go fields, including asymmetric PATCH names',
    () {
      final a = <String, dynamic>{
        'config': {'cpu': 4, 'dpi_setting': 0, 'data_disk_mode': 'auto'},
        'regional': {'language': 'en'},
      };
      final b = <String, dynamic>{
        'config': {'cpu': 4, 'dpi_setting': 240, 'data_disk_mode': 'manual'},
        'regional': {'language': 'zh-CN'},
      };
      expect(settingsConflict(a, b, ['cpu']), isFalse);
      for (final name in [
        'dpi',
        'data_partition_gb',
        'data_disk_auto',
        'language',
      ]) {
        expect(settingsConflict(a, b, [name]), isTrue);
      }
    },
  );

  test(
    'discard is single-flight, cannot interrupt a write and completes once',
    () async {
      final ask = Completer<bool>();
      var writing = false;
      final session = EditorSession(
        build: (_, _) => const SizedBox(),
        inline: true,
        dirty: () => true,
        isWriting: () => writing,
      );
      final first = session.canDismiss(() => ask.future);
      expect(
        await session.canDismiss(() => throw StateError('two dialogs')),
        isFalse,
      );
      writing = true;
      ask.complete(true);
      expect(await first, isFalse);
      expect(
        await session.canDismiss(() => throw StateError('writing')),
        isFalse,
      );
      writing = false;
      expect(await session.canDismiss(() async => true), isTrue);
      session.finish(null);
      session.finish({'late': true});
      expect(await session.result, isNull);
    },
  );

  testWidgets(
    'Launcher retains the edited document after 409 and refuses a canceled window exit',
    (t) async {
      final manager = _Session();
      addTearDown(manager.api.close);
      await t.pumpWidget(Launcher(manager: manager));
      await t.pumpAndSettle();
      final shell = t.state<ShellState>(find.byType(Shell));
      shell.openInstance(2);
      await t.pumpAndSettle();
      final operation = shell.editMap(
        manager.instances.single,
        '/instances/2/keymap',
        {'revision': 1, 'profiles': []},
        false,
      );
      await t.pumpAndSettle();
      final editor = find.byKey(const ValueKey('keymap-document'));
      const draft = '{"revision":1,"profiles":[],"draft":"keep"}';
      await t.enterText(editor, draft);
      await t.pump();
      final en = shell.strings;
      await t.tap(find.text(en.save));
      await t.pumpAndSettle();
      expect(await shell.requestEditorExit(), AppExitResponse.cancel);
      await t.tap(find.text(en.confirm));
      await t.pumpAndSettle();
      expect(manager.api.writes.single.$3, {'revision': '1'});
      expect(obj(manager.api.writes.single.$2)['draft'], 'keep');
      expect(find.text(en.mappingConflict), findsOneWidget);
      expect(find.text(en.saveAs), findsOneWidget);
      expect(find.text(en.save), findsNothing);
      final exit = shell.requestEditorExit();
      await t.pumpAndSettle();
      await t.tap(
        find.descendant(
          of: find.byType(ContentDialog),
          matching: find.text(en.cancel),
        ),
      );
      await t.pumpAndSettle();
      expect(await exit, AppExitResponse.cancel);
      expect(t.widget<TextBox>(editor).controller!.text, draft);
      await t.tap(find.text(en.cancel));
      await t.pumpAndSettle();
      await t.tap(find.text(en.discard));
      await t.pumpAndSettle();
      await operation;
      expect(editor, findsNothing);
      expect(await shell.requestEditorExit(), AppExitResponse.exit);
      await t.pumpWidget(const SizedBox.shrink());
      expect(t.takeException(), isNull);
    },
  );

  const limits = <String, dynamic>{
    'min_cpu': 1,
    'max_cpu': 6,
    'cpu_choices': [1, 2, 4, 6],
    'min_memory_mb': 1024,
    'max_memory_mb': 6144,
    'memory_choices': [1024, 1536, 2048, 3072, 4096, 6144],
    'min_fps': 15,
    'max_fps': 500,
    'fps_choices': [
      15,
      30,
      60,
      75,
      90,
      100,
      120,
      144,
      165,
      180,
      200,
      240,
      280,
      300,
      360,
      480,
      500,
    ],
  };

  Future<void> typeResource(WidgetTester t, String id, String value) async {
    final field = find.descendant(
      of: find.byKey(ValueKey('performance-$id-input')),
      matching: find.byType(TextBox),
    );
    await t.ensureVisible(field);
    await t.enterText(field, value);
    await t.pumpAndSettle();
  }

  final refreshPicker = find.byKey(const ValueKey('performance-fps-preset'));

  final refreshTrack = find.descendant(
    of: refreshPicker,
    matching: find.byType(Slider),
  );

  Future<void> dragCpu(WidgetTester t, int maximum, int desired) async {
    final control = find.byKey(const ValueKey('performance-cpu'));
    final slider = find.descendant(of: control, matching: find.byType(Slider));
    await t.ensureVisible(slider);
    await t.pumpAndSettle();
    final before = t.widget<QuietSlider>(control);
    expect(before.divisions, maximum - 1);
    final rect = t.getRect(slider);
    Offset thumb(double position) => Offset(
      rect.left + 10 + (rect.width - 20) * position / (maximum - 1),
      rect.center.dy,
    );
    final gesture = await t.startGesture(thumb(before.value));
    await gesture.moveTo(thumb(desired - 1.0));
    await t.pump();
    await gesture.up();
    await t.pumpAndSettle();
    expect(t.widget<QuietSlider>(control).value, desired - 1.0);
  }

  Future<void> selectFps(WidgetTester t, int hz) async {
    final values = (limits['fps_choices']! as List).cast<int>();
    final step = values.indexOf(hz);
    assert(step >= 0);
    await t.ensureVisible(refreshTrack);
    final rect = t.getRect(refreshTrack);
    final point = Offset(
      rect.left + 10 + (rect.width - 20) * step / (values.length - 1),
      rect.center.dy,
    );
    await t.tapAt(point);
    await t.pumpAndSettle();
    expect(t.widget<Slider>(refreshTrack).value, step.toDouble());
    expect(t.widget<Slider>(refreshTrack).label, '$hz Hz');
  }

  testWidgets(
    'custom single creation validates resources and sends a target frame rate preset',
    (t) async {
      final manager = _Session()
        ..instances = []
        ..info = {
          'root': {
            'engines': [
              {'kind': 'next', ...limits},
            ],
          },
        };
      addTearDown(manager.api.close);
      await t.pumpWidget(Launcher(manager: manager));
      await t.pumpAndSettle();
      final shell = t.state<ShellState>(find.byType(Shell));
      final operation = shell.createInstance();
      await t.pumpAndSettle();
      await t.enterText(
        find.descendant(
          of: find.byType(ContentDialog),
          matching: find.byType(TextBox),
        ),
        'Custom VM',
      );
      await t.tap(find.byKey(const ValueKey('customize-instance')));
      await t.pumpAndSettle();
      expect(find.text(shell.strings.createCount), findsNothing);
      await typeResource(t, 'cpu', '1');
      await typeResource(t, 'ram', '1023');
      final submit = find.byKey(const ValueKey('create-batch-submit'));
      expect(t.widget<FilledButton>(submit).onPressed, isNull);
      final preset = find.text('1.5 GB');
      expect(preset, findsOneWidget);
      await t.ensureVisible(preset);
      await t.tap(preset);
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('performance-fps-input')), findsNothing);
      expect(
        t.widget<Slider>(refreshTrack).divisions,
        (limits['fps_choices']! as List).length - 1,
      );
      await selectFps(t, 500);
      await t.ensureVisible(submit);
      await t.tap(submit);
      await t.pumpAndSettle();
      expect(manager.api.writes.single.$1, 'POST');
      expect(manager.api.writes.single.$2, {
        'title': 'Custom VM',
        'engine': 'next',
        'cpu': 1,
        'memory_mb': 1536,
        'fps': 500,
      });
      await operation;
      await t.pumpWidget(const SizedBox.shrink());
      expect(t.takeException(), isNull);
    },
  );

  testWidgets(
    'switching a batch from Next to Classic discards incompatible settings',
    (t) async {
      final manager = _Session()
        ..instances = []
        ..info = {
          'root': {
            'engines': [
              {'kind': 'next', ...limits},
            ],
          },
        };
      addTearDown(manager.api.close);
      await t.pumpWidget(Launcher(manager: manager));
      await t.pumpAndSettle();
      final shell = t.state<ShellState>(find.byType(Shell));
      final operation = shell.createBatch();
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('performance-custom')));
      await t.pumpAndSettle();
      await selectFps(t, 500);
      final classic = find.text(shell.strings.classicAndroid14);
      await t.ensureVisible(classic);
      await t.tap(classic);
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('performance-custom')));
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('performance-ram-input')), findsNothing);
      expect(find.byKey(const ValueKey('performance-fps-input')), findsNothing);
      expect(find.text('60 FPS'), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('create-batch-submit')));
      await t.pumpAndSettle();
      expect(manager.api.writes.single.$2, {
        'count': 2,
        'engine': 'classic',
        'cpu': 6,
        'memory_mb': 6144,
        'fps': 60,
      });
      await operation;
      await t.pumpWidget(const SizedBox.shrink());
      expect(t.takeException(), isNull);
    },
  );

  const options = <String, dynamic>{
    'profile_available': true,
    'device_profiles': [
      {'id': 'pixel-11-pro', 'manufacturer': 'Google', 'model': 'Pixel 11 Pro'},
      {
        'id': 'xiaomi-18',
        'manufacturer': 'Xiaomi',
        'name': 'Xiaomi 18',
        'model': 'M261DB',
      },
    ],
  };

  test('device preset is saved separately from unrelated resources', () {
    final base = <String, dynamic>{
      'config': {'cpu': 3},
    };
    final draft = DeviceDraft.from(base);
    expect(draft.changes, isEmpty);
    draft.profile = 'pixel-11-pro';
    expect(draft.changes, {'device_profile': 'pixel-11-pro'});
    expect(DeviceOptions.read({}), isNull);
    expect(
      DeviceOptions.read(options)?.profiles['xiaomi-18'],
      'Xiaomi 18 (M261DB)',
    );
    final updated = {
      'config': {'cpu': 3, 'device_profile': 'pixel-11-pro'},
    };
    expect(settingsConflict(base, updated, ['cpu']), isFalse);
    expect(settingsConflict(base, updated, ['device_profile']), isTrue);
  });

  Future<void> pick(WidgetTester t, String field, String label) async {
    final box = find.descendant(
      of: find.byKey(ValueKey(field)),
      matching: find.byType(ManagerComboBox<String>),
    );
    await t.ensureVisible(box);
    await t.pumpAndSettle();
    await t.tap(box);
    await t.pumpAndSettle();
    await t.tap(find.text(label).last);
    await t.pumpAndSettle();
  }

  testWidgets(
    'hardware names follow an explicit preset fill, allow edits and reset separately',
    (t) async {
      const preset = {
        'soc_manufacturer': 'Google',
        'soc_model': 'Tensor G6',
        'gl_vendor': 'Imagination Technologies',
        'gl_renderer': 'PowerVR C-Series CXTP-48-1536',
      };
      final manager = _Session();
      manager.api.deviceOptions = {
        ...options,
        'hardware_presets': {'pixel-11-pro': preset},
      };
      manager.api.current = {
        ...manager.api.current,
        'engine': 'next',
        'engine_caps': {...limits, 'known': true},
        'config': {'soc_model': 'Original CPU'},
      };
      manager.instances = [manager.api.current];
      addTearDown(manager.api.close);
      await t.pumpWidget(Launcher(manager: manager));
      await t.pumpAndSettle();
      final shell = t.state<ShellState>(find.byType(Shell));
      shell.openInstance(2);
      await t.pumpAndSettle();
      shell.redraw(() => shell.detailTab = DeviceTab.configuration);
      final operation = shell.editInstance(manager.instances.single);
      await t.pumpAndSettle();
      await pick(t, 'device_profile', 'Pixel 11 Pro');
      expect(find.text('Original CPU'), findsOneWidget);
      Future<void> tapKey(String key) async {
        final control = find.byKey(ValueKey(key));
        await t.ensureVisible(control);
        await t.pumpAndSettle();
        await t.tap(control);
        await t.pumpAndSettle();
      }

      await tapKey('useModelNames');
      expect(find.text('Tensor G6'), findsOneWidget);
      await tapKey('resetModelNames');
      expect(find.text('Tensor G6'), findsNothing);
      await tapKey('useModelNames');
      final gpu = find.byKey(const ValueKey('gl_renderer'));
      await t.ensureVisible(gpu);
      await t.pumpAndSettle();
      await t.enterText(gpu, 'Custom GPU (TM) 9');
      await t.pumpAndSettle();
      final save = find.text(shell.strings.save);
      await t.ensureVisible(save);
      await t.pumpAndSettle();
      await t.tap(save);
      await t.pumpAndSettle();
      expect(manager.api.writes.single.$2, {
        'device_profile': 'pixel-11-pro',
        ...preset,
        'gl_renderer': 'Custom GPU (TM) 9',
      });
      shell.go(0);
      await t.pumpAndSettle();
      await operation;
      await t.pumpWidget(const SizedBox.shrink());
      expect(t.takeException(), isNull);
    },
  );

  test(
    'hardware draft clears only the edited field and ignores legacy capabilities',
    () {
      final draft = DeviceDraft.from({
        'config': {'gl_vendor': 'ARM', 'gl_renderer': 'Mali-G715'},
      });
      expect(draft.changes, isEmpty);
      draft.names['gl_renderer'] = '';
      expect(draft.changes, {'gl_renderer': ''});
      expect(DeviceOptions.read(options)?.hardware, isNull);
    },
  );

  for (final initial in [false, true]) {
    testWidgets('fixed CPU switch saves only its new value from $initial', (
      t,
    ) async {
      final manager = _Session();
      manager.api.current = {
        ...manager.api.current,
        'engine': 'next',
        'engine_caps': {...limits, 'known': true, 'kernelsu': false},
        'config': {
          'cpu': 4,
          'memory_mb': 6144,
          'fps': 144,
          'unity_refresh': 1,
          'device_profile': 'oneplus-15',
          'fixed_cpu_performance': initial,
        },
      };
      manager.instances = [manager.api.current];
      addTearDown(manager.api.close);
      await t.pumpWidget(Launcher(manager: manager));
      await t.pumpAndSettle();
      final shell = t.state<ShellState>(find.byType(Shell));
      shell.openInstance(2);
      await t.pumpAndSettle();
      shell.redraw(() => shell.detailTab = DeviceTab.configuration);
      final operation = shell.editInstance(manager.instances.single);
      await t.pumpAndSettle();
      final toggle = find.byKey(const ValueKey('fixed-cpu-performance'));
      expect(toggle, findsNothing);
      await toggleAdvanced(t, shell);
      await t.ensureVisible(toggle);
      await t.pumpAndSettle();
      expect(find.text(shell.strings.fixedCpuPerformanceHint), findsOneWidget);
      expect(t.widget<ToggleSwitch>(toggle).checked, initial);
      expect(manager.api.writes, isEmpty);
      await t.tap(toggle);
      await t.pumpAndSettle();
      expect(t.widget<ToggleSwitch>(toggle).checked, !initial);
      final save = find.text(shell.strings.save);
      await t.ensureVisible(save);
      await t.pumpAndSettle();
      await t.tap(save);
      await t.pumpAndSettle();
      expect(manager.api.writes.single.$1, 'PATCH');
      expect(manager.api.writes.single.$2, {'fixed_cpu_performance': !initial});
      shell.go(0);
      await t.pumpAndSettle();
      await operation;
      await t.pumpWidget(const SizedBox.shrink());
      expect(t.takeException(), isNull);
    });
  }

  for (final initial in ['opengl', 'vulkan']) {
    final target = initial == 'vulkan' ? 'opengl' : 'vulkan';
    const labels = {'vulkan': 'Vulkan', 'opengl': 'OpenGL'};
    testWidgets('graphics backend saves only its new value from $initial', (
      t,
    ) async {
      final manager = _Session();
      manager.api.current = {
        ...manager.api.current,
        'engine': 'next',
        'engine_caps': {...limits, 'known': true, 'kernelsu': false},
        'config': {
          'cpu': 4,
          'memory_mb': 6144,
          'fps': 144,
          'unity_refresh': 1,
          'device_profile': 'oneplus-15',
          'graphics_backend': initial,
          'fixed_cpu_performance': true,
        },
      };
      manager.instances = [manager.api.current];
      addTearDown(manager.api.close);
      await t.pumpWidget(Launcher(manager: manager));
      await t.pumpAndSettle();
      final shell = t.state<ShellState>(find.byType(Shell));
      shell.openInstance(2);
      await t.pumpAndSettle();
      shell.redraw(() => shell.detailTab = DeviceTab.configuration);
      final operation = shell.editInstance(manager.instances.single);
      await t.pumpAndSettle();
      final toggle = find.byKey(const ValueKey('graphics-backend'));
      expect(toggle, findsNothing);
      await toggleAdvanced(t, shell);
      await t.ensureVisible(toggle);
      await t.pumpAndSettle();
      expect(find.text(shell.strings.graphicsBackendHint), findsOneWidget);
      expect(find.text(labels[initial]!), findsWidgets);
      expect(manager.api.writes, isEmpty);
      final fixed = find.byKey(const ValueKey('fixed-cpu-performance'));
      expect(t.widget<ToggleSwitch>(fixed).checked, isTrue);
      await t.tap(toggle);
      await t.pumpAndSettle();
      expect(find.text(labels[target]!), findsWidgets);
      expect(find.text('Vulkan (ANGLE)'), findsNothing);
      await t.tap(find.text(labels[target]!).last);
      await t.pumpAndSettle();
      expect(find.text(labels[target]!), findsWidgets);
      expect(t.widget<ToggleSwitch>(fixed).checked, isTrue);
      final save = find.text(shell.strings.save);
      await t.ensureVisible(save);
      await t.pumpAndSettle();
      await t.tap(save);
      await t.pumpAndSettle();
      expect(manager.api.writes.single.$1, 'PATCH');
      expect(manager.api.writes.single.$2, {'graphics_backend': target});
      shell.go(0);
      await t.pumpAndSettle();
      await operation;
      await t.pumpWidget(const SizedBox.shrink());
      expect(t.takeException(), isNull);
    });
  }

  for (final initial in [false, true]) {
    testWidgets(
      'runtime optimization switch saves only its new value from $initial',
      (t) async {
        final manager = _Session();
        manager.api.current = {
          ...manager.api.current,
          'engine': 'next',
          'engine_caps': {...limits, 'known': true, 'kernelsu': false},
          'config': {
            'cpu': 4,
            'memory_mb': 6144,
            'fps': 144,
            'unity_refresh': 1,
            'device_profile': 'oneplus-15',
            'runtime_performance': initial,
            'fixed_cpu_performance': true,
          },
        };
        manager.instances = [manager.api.current];
        addTearDown(manager.api.close);
        await t.pumpWidget(Launcher(manager: manager));
        await t.pumpAndSettle();
        final shell = t.state<ShellState>(find.byType(Shell));
        shell.openInstance(2);
        await t.pumpAndSettle();
        shell.redraw(() => shell.detailTab = DeviceTab.configuration);
        final operation = shell.editInstance(manager.instances.single);
        await t.pumpAndSettle();
        final toggle = find.byKey(const ValueKey('runtime-performance'));
        expect(toggle, findsNothing);
        await toggleAdvanced(t, shell);
        await t.ensureVisible(toggle);
        await t.pumpAndSettle();
        expect(find.text(shell.strings.runtimePerformanceHint), findsOneWidget);
        expect(t.widget<ToggleSwitch>(toggle).checked, initial);
        expect(manager.api.writes, isEmpty);
        final fixed = find.byKey(const ValueKey('fixed-cpu-performance'));
        expect(t.widget<ToggleSwitch>(fixed).checked, isTrue);
        await t.tap(toggle);
        await t.pumpAndSettle();
        expect(t.widget<ToggleSwitch>(toggle).checked, !initial);
        expect(t.widget<ToggleSwitch>(fixed).checked, isTrue);
        final save = find.text(shell.strings.save);
        await t.ensureVisible(save);
        await t.pumpAndSettle();
        await t.tap(save);
        await t.pumpAndSettle();
        expect(manager.api.writes.single.$1, 'PATCH');
        expect(manager.api.writes.single.$2, {'runtime_performance': !initial});
        shell.go(0);
        await t.pumpAndSettle();
        await operation;
        await t.pumpWidget(const SizedBox.shrink());
        expect(t.takeException(), isNull);
      },
    );
  }

  testWidgets(
    'advanced CPU needs an explicit opt-in when creating a Next instance',
    (t) async {
      final manager = _Session()
        ..instances = []
        ..info = {
          'root': {
            'engines': [
              {
                'kind': 'next',
                ...limits,
                'max_cpu': 32,
                'default_cpu': 6,
                'cpu_choices': [1, 2, 4, 6, 8, 16, 32],
              },
            ],
          },
        };
      addTearDown(manager.api.close);
      await t.pumpWidget(Launcher(manager: manager));
      await t.pumpAndSettle();
      final shell = t.state<ShellState>(find.byType(Shell));
      final operation = shell.createInstance();
      await t.pumpAndSettle();
      await t.enterText(
        find.descendant(
          of: find.byType(ContentDialog),
          matching: find.byType(TextBox),
        ),
        'VM',
      );
      await t.tap(find.byKey(const ValueKey('customize-instance')));
      await t.pumpAndSettle();
      final gate = find.byKey(const ValueKey('extended-cpu'));
      final standard = find.byKey(const ValueKey('performance-cpu'));
      expect(
        t.widget<QuietSlider>(standard).highLabel,
        shell.strings.coreCount(6),
      );
      expect(gate, findsNothing);
      await dragCpu(t, 6, 3);
      await toggleAdvanced(t, shell);
      expect(t.widget<ToggleSwitch>(gate).checked, isFalse);

      await t.ensureVisible(gate);
      await t.pumpAndSettle();
      await t.tap(gate);
      await t.pumpAndSettle();
      expect(t.widget<QuietSlider>(standard).divisions, 31);
      expect(find.byKey(const ValueKey('fixed-cpu-performance')), findsNothing);
      final submit = find.byKey(const ValueKey('create-batch-submit'));
      await dragCpu(t, 32, 32);
      await dragCpu(t, 32, 9);
      await typeResource(t, 'cpu', '33');
      expect(t.widget<FilledButton>(submit).onPressed, isNull);
      await typeResource(t, 'cpu', '7');
      await toggleAdvanced(t, shell);

      expect(manager.api.writes, isEmpty);
      await t.ensureVisible(submit);
      await t.pumpAndSettle();
      await t.tap(submit);
      await t.pumpAndSettle();
      expect(manager.api.writes.single.$1, 'POST');
      expect((manager.api.writes.single.$2 as Json)['cpu'], 7);
      await operation;
      await t.pumpWidget(const SizedBox.shrink());
      expect(t.takeException(), isNull);
    },
  );

  for (final turnOff in [false, true]) {
    testWidgets(
      'advanced CPU preserves eight cores unless explicitly disabled ($turnOff)',
      (t) async {
        final manager = _Session();
        manager.api.current = {
          ...manager.api.current,
          'engine': 'next',
          'engine_caps': {
            ...limits,
            'known': true,
            'max_cpu': 32,
            'default_cpu': 6,
            'cpu_choices': [1, 2, 4, 6, 8, 12, 16, 24, 32],
          },
          'config': {
            'cpu': 8,
            'memory_mb': 6144,
            'fps': 165,
            'unity_refresh': 1,
            'show_window_fps': false,
            'runtime_performance': true,
            'fixed_cpu_performance': true,
            'ccd_affinity': '1',
            'ccd_groups': [
              {'id': 0, 'cpus': '0-7,16-23', 'cores': 8, 'logical': 16},
              {'id': 1, 'cpus': '8-15,24-31', 'cores': 8, 'logical': 16},
            ],
          },
        };
        manager.instances = [manager.api.current];
        addTearDown(manager.api.close);
        await t.pumpWidget(Launcher(manager: manager));
        await t.pumpAndSettle();
        final shell = t.state<ShellState>(find.byType(Shell));
        shell.openInstance(2);
        await t.pumpAndSettle();
        shell.redraw(() => shell.detailTab = DeviceTab.configuration);
        final operation = shell.editInstance(manager.instances.single);
        await t.pumpAndSettle();
        final gate = find.byKey(const ValueKey('extended-cpu'));
        final standard = find.byKey(const ValueKey('performance-cpu'));
        final simple = find.byKey(const ValueKey('show-window-fps'));
        expect(simple, findsOneWidget);
        expect(standard, findsOneWidget);

        expect(gate, findsNothing);
        await toggleAdvanced(t, shell);
        expect(t.widget<ToggleSwitch>(gate).checked, isTrue);
        expect(t.widget<QuietSlider>(standard).value, 7);
        expect(find.text(shell.strings.cpuReturnToStandard(6)), findsOneWidget);
        expect(find.text(shell.strings.ccdChoice(1, 8)), findsOneWidget);
        expect(find.text(shell.strings.unityFollow), findsOneWidget);
        for (final key in ['fixed-cpu-performance', 'runtime-performance']) {
          expect(
            t.widget<ToggleSwitch>(find.byKey(ValueKey(key))).checked,
            isTrue,
          );
        }
        if (turnOff) {
          await t.ensureVisible(gate);
          await t.pumpAndSettle();
          await t.tap(gate);
          await t.pumpAndSettle();

          expect(t.widget<QuietSlider>(standard).value, 5);
          expect(t.widget<ToggleSwitch>(gate).checked, isFalse);
        }
        await toggleAdvanced(t, shell);

        expect(gate, findsNothing);
        if (!turnOff) {
          await t.ensureVisible(simple);
          await t.pumpAndSettle();
          await t.tap(simple);
          await t.pumpAndSettle();
        }
        expect(manager.api.writes, isEmpty);
        final save = find.text(shell.strings.save);
        await t.ensureVisible(save);
        await t.pumpAndSettle();
        await t.tap(save);
        await t.pumpAndSettle();
        expect(manager.api.writes.single.$1, 'PATCH');
        expect(
          manager.api.writes.single.$2,
          turnOff ? {'cpu': 6} : {'show_window_fps': true},
        );
        shell.go(0);
        await t.pumpAndSettle();
        await operation;
        await t.pumpWidget(const SizedBox.shrink());
        expect(t.takeException(), isNull);
      },
    );
  }

  for (final count in [8, 16, 32]) {
    testWidgets('expanded CPU saves $count without changing CCD or display', (
      t,
    ) async {
      final manager = _Session();
      manager.api.current = {
        ...manager.api.current,
        'engine': 'next',
        'engine_caps': {
          ...limits,
          'known': true,
          'kernelsu': false,
          'max_cpu': 32,
          'default_cpu': 6,
          'cpu_choices': [1, 2, 4, 6, 8, 12, 16, 24, 32],
        },
        'config': {
          'cpu': 6,
          'memory_mb': 6144,
          'fps': 165,
          'unity_refresh': 1,
          'device_profile': 'oneplus-15',
          'runtime_performance': true,
          'fixed_cpu_performance': true,
          'ccd_affinity': 'auto',
          'ccd_groups': [
            {'id': 0, 'cpus': '0-7,16-23', 'cores': 8, 'logical': 16},
            {'id': 1, 'cpus': '8-15,24-31', 'cores': 8, 'logical': 16},
          ],
        },
      };
      manager.instances = [manager.api.current];
      addTearDown(manager.api.close);
      await t.pumpWidget(Launcher(manager: manager));
      await t.pumpAndSettle();
      final shell = t.state<ShellState>(find.byType(Shell));
      shell.openInstance(2);
      await t.pumpAndSettle();
      shell.redraw(() => shell.detailTab = DeviceTab.configuration);
      final operation = shell.editInstance(manager.instances.single);
      await t.pumpAndSettle();
      final standard = find.byKey(const ValueKey('performance-cpu'));
      expect(t.widget<QuietSlider>(standard).divisions, 5);
      expect(
        t.widget<QuietSlider>(standard).highLabel,
        shell.strings.coreCount(6),
      );
      expect(t.widget<QuietSlider>(standard).editor, isNull);
      final gate = find.byKey(const ValueKey('extended-cpu'));
      for (final key in [
        'fixed-cpu-performance',
        'runtime-performance',
        'ccd-affinity',
        'unity-refresh-mode',
        'extended-cpu',
      ]) {
        expect(find.byKey(ValueKey(key)), findsNothing);
      }
      final preset = find.widgetWithText(
        Button,
        shell.strings.coreCount(count),
      );
      expect(preset, findsNothing);
      await toggleAdvanced(t, shell);
      expect(t.widget<ToggleSwitch>(gate).checked, isFalse);

      expect(preset, findsNothing);
      await t.ensureVisible(gate);
      await t.pumpAndSettle();
      await t.tap(gate);
      await t.pumpAndSettle();
      expect(t.widget<ToggleSwitch>(gate).checked, isTrue);
      expect(t.widget<QuietSlider>(standard).divisions, 31);
      expect(standard, findsOneWidget);
      expect(preset, findsOneWidget);
      await t.ensureVisible(preset);
      await t.pumpAndSettle();
      await t.tap(preset);
      await t.pumpAndSettle();
      expect(manager.api.writes, isEmpty);
      expect(
        find.textContaining(shell.strings.ccdOverLimit(16)),
        count > 16 ? findsOneWidget : findsNothing,
      );
      expect(
        find.textContaining(shell.strings.ccdUsingSMT(8)),
        count == 16 ? findsOneWidget : findsNothing,
      );
      await toggleAdvanced(t, shell);

      expect(standard, findsOneWidget);
      expect(t.widget<QuietSlider>(standard).value, count - 1);
      expect(manager.api.writes, isEmpty);
      final save = find.text(shell.strings.save);
      await t.ensureVisible(save);
      await t.pumpAndSettle();
      await t.tap(save);
      await t.pumpAndSettle();
      expect(manager.api.writes.single.$1, 'PATCH');
      expect(manager.api.writes.single.$2, {'cpu': count});
      shell.go(0);
      await t.pumpAndSettle();
      await operation;
      await t.pumpWidget(const SizedBox.shrink());
      expect(t.takeException(), isNull);
    });
  }

  for (final (initial, desired) in [
    ('off', 'auto'),
    ('auto', '1'),
    ('1', 'off'),
  ]) {
    testWidgets(
      'single CCD saves only the chosen policy from $initial to $desired',
      (t) async {
        final manager = _Session();
        manager.api.current = {
          ...manager.api.current,
          'engine': 'next',
          'engine_caps': {...limits, 'known': true, 'kernelsu': false},
          'config': {
            'cpu': 4,
            'memory_mb': 6144,
            'fps': 144,
            'unity_refresh': 1,
            'device_profile': 'oneplus-15',
            'runtime_performance': true,
            'ccd_affinity': initial,
            'ccd_groups': [
              {'id': 0, 'cpus': '0-7,16-23', 'cores': 8},
              {'id': 1, 'cpus': '8-15,24-31', 'cores': 8},
            ],
            'fixed_cpu_performance': true,
          },
        };
        manager.instances = [manager.api.current];
        addTearDown(manager.api.close);
        await t.pumpWidget(Launcher(manager: manager));
        await t.pumpAndSettle();
        final shell = t.state<ShellState>(find.byType(Shell));
        shell.openInstance(2);
        await t.pumpAndSettle();
        shell.redraw(() => shell.detailTab = DeviceTab.configuration);
        final operation = shell.editInstance(manager.instances.single);
        await t.pumpAndSettle();
        final ccd = find.byKey(const ValueKey('ccd-affinity'));
        expect(ccd, findsNothing);
        await toggleAdvanced(t, shell);
        await t.ensureVisible(ccd);
        await t.pumpAndSettle();
        expect(manager.api.writes, isEmpty);
        await t.tap(ccd);
        await t.pumpAndSettle();
        final label = switch (desired) {
          'auto' => shell.strings.ccdAuto,
          '1' => shell.strings.ccdChoice(1, 8),
          _ => shell.strings.ccdOff,
        };
        await t.tap(find.text(label).last);
        await t.pumpAndSettle();
        if (desired == '1') {
          expect(find.textContaining('8-15,24-31'), findsOneWidget);
        }
        expect(
          t
              .widget<ToggleSwitch>(
                find.byKey(const ValueKey('fixed-cpu-performance')),
              )
              .checked,
          isTrue,
        );
        expect(
          t
              .widget<ToggleSwitch>(
                find.byKey(const ValueKey('runtime-performance')),
              )
              .checked,
          isTrue,
        );
        expect(manager.api.writes, isEmpty);
        final save = find.text(shell.strings.save);
        await t.ensureVisible(save);
        await t.pumpAndSettle();
        await t.tap(save);
        await t.pumpAndSettle();
        expect(manager.api.writes.single.$1, 'PATCH');
        expect(manager.api.writes.single.$2, {'ccd_affinity': desired});
        shell.go(0);
        await t.pumpAndSettle();
        await operation;
        await t.pumpWidget(const SizedBox.shrink());
        expect(t.takeException(), isNull);
      },
    );
  }

  testWidgets('image profile reports the current model and saves only its ID', (
    t,
  ) async {
    final manager = _Session();
    manager.api.deviceOptions = {
      'profile_available': true,
      'device_profiles': [
        {
          'id': 'iqoo-13',
          'manufacturer': 'vivo',
          'name': 'iQOO 13',
          'model': 'V2408A',
        },
        {
          'id': 'oneplus-15',
          'manufacturer': 'OnePlus',
          'name': 'OnePlus 15',
          'model': 'CPH2747',
        },
      ],
    };
    manager.api.current = {
      ...manager.api.current,
      'engine': 'next',
      'engine_caps': {...limits, 'known': true, 'kernelsu': false},
      'config': {'device_profile': 'iqoo-13', 'fps': 144},
    };
    manager.instances = [manager.api.current];
    addTearDown(manager.api.close);
    await t.pumpWidget(Launcher(manager: manager));
    await t.pumpAndSettle();
    final shell = t.state<ShellState>(find.byType(Shell));
    shell.openInstance(2);
    await t.pumpAndSettle();
    shell.redraw(() => shell.detailTab = DeviceTab.configuration);
    final operation = shell.editInstance(manager.instances.single);
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('fixed-cpu-performance')), findsNothing);
    expect(find.byKey(const ValueKey('runtime-performance')), findsNothing);
    expect(find.byKey(const ValueKey('ccd-affinity')), findsNothing);
    expect(find.text('iQOO 13 (V2408A)'), findsOneWidget);
    expect(find.byKey(const ValueKey('useModelNames')), findsNothing);
    expect(manager.api.writes, isEmpty);
    await pick(t, 'device_profile', 'OnePlus 15 (CPH2747)');
    final save = find.text(shell.strings.save);
    await t.ensureVisible(save);
    await t.pumpAndSettle();
    await t.tap(save);
    await t.pumpAndSettle();
    expect(manager.api.writes.single.$1, 'PATCH');
    expect(manager.api.writes.single.$2, {'device_profile': 'oneplus-15'});
    shell.go(0);
    await t.pumpAndSettle();
    await operation;
    await t.pumpWidget(const SizedBox.shrink());
    expect(t.takeException(), isNull);
  });

  for (final reset in [false, true]) {
    testWidgets(
      reset
          ? 'unavailable model can reset to the system default'
          : 'Next selects a model without changing resource values',
      (t) async {
        final manager = _Session();
        manager.api.deviceOptions = {...options, 'profile_available': !reset};
        manager.api.current = {
          ...manager.api.current,
          'engine': 'next',
          'engine_caps': {...limits, 'known': true},
          'config': {if (reset) 'device_profile': 'pixel-11-pro'},
        };
        manager.instances = [manager.api.current];
        addTearDown(manager.api.close);
        await t.pumpWidget(Launcher(manager: manager));
        await t.pumpAndSettle();
        final shell = t.state<ShellState>(find.byType(Shell));
        shell.openInstance(2);
        await t.pumpAndSettle();
        shell.redraw(() => shell.detailTab = DeviceTab.configuration);
        final operation = shell.editInstance(manager.instances.single);
        await t.pumpAndSettle();
        expect(manager.api.writes, isEmpty);
        final group = find.byKey(const ValueKey('performance-resource-panel'));
        final profile = find.byKey(const ValueKey('device_profile'));
        expect(find.descendant(of: group, matching: profile), findsOneWidget);
        if (!reset) {
          final custom = find.byKey(const ValueKey('performance-custom'));
          await t.ensureVisible(custom);
          await t.tap(custom);
          await t.pumpAndSettle();
          final refresh = find.byKey(const ValueKey('performance-fps-preset'));
          expect(find.descendant(of: group, matching: refresh), findsOneWidget);
          expect(
            t.getTopLeft(profile).dy,
            greaterThan(t.getBottomLeft(refresh).dy),
          );
          expect(manager.api.deviceReads, 1);
        }
        if (reset) {
          expect(
            find.text(shell.strings.unavailableSelection('Pixel 11 Pro')),
            findsOneWidget,
          );
          await pick(t, 'device_profile', shell.strings.defaultDeviceModel);
        } else {
          await pick(t, 'device_profile', 'Pixel 11 Pro');
        }
        expect(manager.api.deviceReads, 1);
        final save = find.text(shell.strings.save);
        await t.ensureVisible(save);
        await t.pumpAndSettle();
        await t.tap(save);
        await t.pumpAndSettle();
        expect(manager.api.writes.single.$1, 'PATCH');
        expect(manager.api.writes.single.$2, {
          'device_profile': reset ? 'default' : 'pixel-11-pro',
        });
        shell.go(0);
        await t.pumpAndSettle();
        await operation;
        await t.pumpWidget(const SizedBox.shrink());
        expect(t.takeException(), isNull);
      },
    );
  }

  testWidgets(
    'editing Next preserves custom values and only patches changed resources',
    (t) async {
      final manager = _Session();
      manager.api.current = {
        ...manager.api.current,
        'engine': 'next',
        'engine_caps': {...limits, 'known': true},
        'config': {'cpu': 3, 'memory_mb': 1536, 'fps': 237},
      };
      manager.instances = [manager.api.current];
      addTearDown(manager.api.close);
      await t.pumpWidget(Launcher(manager: manager));
      await t.pumpAndSettle();
      final shell = t.state<ShellState>(find.byType(Shell));
      shell.openInstance(2);
      await t.pumpAndSettle();
      shell.redraw(() => shell.detailTab = DeviceTab.configuration);
      final operation = shell.editInstance(manager.instances.single);
      await t.pumpAndSettle();
      expect(find.text('1536'), findsOneWidget);
      expect(manager.api.deviceReads, 1);
      expect(find.byKey(const ValueKey('device_profile')), findsNothing);
      expect(find.text(shell.strings.deviceOptionsReadError), findsNothing);
      await typeResource(t, 'cpu', '7');
      final save = find.text(shell.strings.save);
      await t.ensureVisible(save);
      await t.tap(save);
      await t.pumpAndSettle();
      expect(manager.api.writes, isEmpty);
      await typeResource(t, 'cpu', '1');
      final slider = t.widget<Slider>(refreshTrack);
      expect(slider.label, '237 Hz');
      expect(
        slider.value,
        (limits['fps_choices']! as List).indexOf(240).toDouble(),
      );
      await t.ensureVisible(save);
      await t.tap(save);
      await t.pumpAndSettle();
      expect(manager.api.writes.single.$1, 'PATCH');
      expect(manager.api.writes.single.$2, {'cpu': 1});
      shell.go(0);
      await t.pumpAndSettle();
      await operation;
      await t.pumpWidget(const SizedBox.shrink());
      expect(t.takeException(), isNull);
    },
  );

  for (final align in [false, true]) {
    testWidgets(
      'frame diagnosis stages only the confirmed change (cadence $align)',
      (t) async {
        final manager = _Session();
        manager.api.current = {
          ...manager.api.current,
          'engine': 'next',
          'status': 'online',
          'running': true,
          'booted': true,
          'engine_caps': {...limits, 'known': true},
          'config': {
            'cpu': 3,
            'memory_mb': 1536,
            'fps': 144,
            'show_window_fps': false,
            'unity_refresh': 0,
            'fixed_cpu_performance': true,
          },
        };
        manager.instances = [manager.api.current];
        addTearDown(manager.api.close);
        await t.pumpWidget(Launcher(manager: manager));
        await t.pumpAndSettle();
        final shell = t.state<ShellState>(find.byType(Shell));
        shell.openInstance(2);
        await t.pumpAndSettle();
        shell.redraw(() => shell.detailTab = DeviceTab.configuration);
        final operation = shell.editInstance(manager.instances.single);
        await t.pumpAndSettle();

        manager.api.renderRate = align ? 144 : 48;
        expect(manager.api.diagnoses, 0);
        final measure = find.byKey(const ValueKey('diagnose-frames'));
        expect(measure, findsNothing);
        await toggleAdvanced(t, shell);
        await t.ensureVisible(measure);
        await t.pumpAndSettle();
        await t.tap(measure);
        await t.pumpAndSettle();
        expect(manager.api.diagnoses, 1);
        if (align) {
          final edit = find.byKey(const ValueKey('frame-reference-fps'));
          await t.ensureVisible(edit);
          await t.pumpAndSettle();
          final input = find.descendant(
            of: edit,
            matching: find.byType(EditableText),
          );
          await t.enterText(input, '60');
          await t.testTextInput.receiveAction(TextInputAction.done);
          await t.pumpAndSettle();
        }
        final action = find.byKey(
          ValueKey(align ? 'stage-cadence' : 'stage-follow-display'),
        );
        await t.ensureVisible(action);
        await t.pumpAndSettle();
        await t.tap(action);
        await t.pumpAndSettle();
        expect(manager.api.writes, isEmpty);
        expect(manager.api.diagnoses, 1);
        final save = find.text(shell.strings.save);
        await t.ensureVisible(save);
        await t.tap(save);
        await t.pumpAndSettle();
        expect(manager.api.writes.single.$1, 'PATCH');
        expect(
          manager.api.writes.single.$2,
          align ? {'fps': 120} : {'unity_refresh': 1},
        );

        shell.go(0);
        await t.pumpAndSettle();
        await operation;
        await t.pumpWidget(const SizedBox.shrink());
        expect(t.takeException(), isNull);
      },
    );
  }

  testWidgets('AOSP mode changes only the Unity refresh preference', (t) async {
    final manager = _Session();
    manager.api.current = {
      ...manager.api.current,
      'engine': 'next',
      'status': 'online',
      'running': true,
      'booted': true,
      'engine_caps': {...limits, 'known': true},
      'config': {
        'cpu': 3,
        'memory_mb': 1536,
        'fps': 240,
        'show_window_fps': false,
        'unity_refresh': 1,
      },
    };
    manager.instances = [manager.api.current];
    addTearDown(manager.api.close);
    await t.pumpWidget(Launcher(manager: manager));
    await t.pumpAndSettle();
    final shell = t.state<ShellState>(find.byType(Shell));
    shell.openInstance(2);
    await t.pumpAndSettle();
    shell.redraw(() => shell.detailTab = DeviceTab.configuration);
    final operation = shell.editInstance(manager.instances.single);
    await t.pumpAndSettle();

    final read = find.byKey(const ValueKey('read-unity-fps'));
    expect(read, findsNothing);
    await toggleAdvanced(t, shell);
    expect(manager.api.unityReads, 0);
    await t.ensureVisible(read);
    await t.pumpAndSettle();
    await t.tap(read);
    await t.pumpAndSettle();
    expect(manager.api.unityReads, 1);
    expect(find.textContaining('59.9 FPS'), findsOneWidget);
    await t.tap(read);
    await t.pumpAndSettle();
    expect(manager.api.unityReads, 2);
    expect(find.text(shell.strings.unityCollecting), findsOneWidget);
    expect(find.textContaining('59.9 FPS'), findsNothing);
    await t.tap(read);
    await t.pumpAndSettle();
    expect(
      find.textContaining(shell.strings.unityComparedKept('48.0', '72.0')),
      findsOneWidget,
    );
    expect(find.textContaining('70.1 FPS'), findsOneWidget);
    await t.ensureVisible(read);
    await t.pumpAndSettle();
    await t.tap(read);
    await t.pumpAndSettle();
    expect(
      find.textContaining(shell.strings.unityComparedBack('60.0', '60.0')),
      findsOneWidget,
    );
    expect(find.textContaining('70.1 FPS'), findsNothing);
    expect(manager.api.writes, isEmpty);
    final mode = find.byKey(const ValueKey('unity-refresh-mode'));
    await t.ensureVisible(mode);
    await t.pumpAndSettle();
    expect(find.text(shell.strings.unityFollow), findsOneWidget);
    await t.tap(mode);
    await t.pumpAndSettle();
    await t.tap(find.text(shell.strings.unityCompare).last);
    await t.pumpAndSettle();
    final save = find.text(shell.strings.save);
    await t.ensureVisible(save);
    await t.tap(save);
    await t.pumpAndSettle();
    expect(manager.api.writes.single.$1, 'PATCH');
    expect(manager.api.writes.single.$2, {'unity_refresh': 2});

    shell.go(0);
    await t.pumpAndSettle();
    await operation;
    await t.pumpWidget(const SizedBox.shrink());
    expect(t.takeException(), isNull);
  });

  testWidgets('Next live FPS switch changes only the overlay preference', (
    t,
  ) async {
    final manager = _Session();
    manager.api.current = {
      ...manager.api.current,
      'engine': 'next',
      'engine_caps': {...limits, 'known': true},
      'config': {
        'cpu': 3,
        'memory_mb': 1536,
        'fps': 240,
        'show_window_fps': false,
      },
    };
    manager.instances = [manager.api.current];
    addTearDown(manager.api.close);
    await t.pumpWidget(Launcher(manager: manager));
    await t.pumpAndSettle();
    final shell = t.state<ShellState>(find.byType(Shell));
    shell.openInstance(2);
    await t.pumpAndSettle();
    shell.redraw(() => shell.detailTab = DeviceTab.configuration);
    final operation = shell.editInstance(manager.instances.single);
    await t.pumpAndSettle();

    final toggle = find.byKey(const ValueKey('show-window-fps'));
    await t.ensureVisible(toggle);
    final hint = Platform.isLinux
        ? shell.strings.showWindowFpsLinuxHint
        : shell.strings.showWindowFpsHint;
    expect(find.text(hint), findsOneWidget);
    expect(t.widget<ToggleSwitch>(toggle).checked, false);
    await t.tap(toggle);
    await t.pumpAndSettle();
    expect(t.widget<ToggleSwitch>(toggle).checked, true);
    final save = find.text(shell.strings.save);
    await t.ensureVisible(save);
    await t.tap(save);
    await t.pumpAndSettle();
    expect(manager.api.writes.single.$1, 'PATCH');
    expect(manager.api.writes.single.$2, {'show_window_fps': true});

    shell.go(0);
    await t.pumpAndSettle();
    await operation;
    await t.pumpWidget(const SizedBox.shrink());
    expect(t.takeException(), isNull);
  });

  testWidgets(
    'choosing the displayed default repairs an invalid saved Next frame rate',
    (t) async {
      final manager = _Session();
      manager.api.current = {
        ...manager.api.current,
        'engine': 'next',
        'engine_caps': {...limits, 'known': true},
        'config': {'cpu': 6, 'memory_mb': 6144, 'fps': 60, 'fps_invalid': true},
      };
      manager.instances = [manager.api.current];
      addTearDown(manager.api.close);
      await t.pumpWidget(Launcher(manager: manager));
      await t.pumpAndSettle();
      final shell = t.state<ShellState>(find.byType(Shell));
      shell.openInstance(2);
      await t.pumpAndSettle();
      shell.redraw(() => shell.detailTab = DeviceTab.configuration);
      final operation = shell.editInstance(manager.instances.single);
      await t.pumpAndSettle();
      expect(find.text(shell.strings.invalidSavedFps), findsOneWidget);

      final save = find.text(shell.strings.save);
      await t.ensureVisible(save);
      await t.tap(save);
      await t.pumpAndSettle();
      expect(manager.api.writes, isEmpty);

      await selectFps(t, 60);
      await t.ensureVisible(save);
      await t.tap(save);
      await t.pumpAndSettle();
      expect(manager.api.writes.single.$1, 'PATCH');
      expect(manager.api.writes.single.$2, {'fps': 60});

      // The mocked backend doesn't persist PATCH. Reopening an unresolved form
      // must still be clean until another explicit rate selection.
      shell.go(0);
      await t.pumpAndSettle();
      await operation;
      await t.pumpWidget(const SizedBox.shrink());
      expect(t.takeException(), isNull);
    },
  );

  testWidgets(
    'inline settings refuse conflicting PATCH and retain the typed value',
    (t) async {
      final manager = _Session();
      addTearDown(manager.api.close);
      await t.pumpWidget(Launcher(manager: manager));
      await t.pumpAndSettle();
      final shell = t.state<ShellState>(find.byType(Shell));
      shell.openInstance(2);
      await t.pumpAndSettle();
      shell.redraw(() => shell.detailTab = DeviceTab.configuration);
      final operation = shell.editInstance(manager.instances.single);
      await t.pumpAndSettle();
      final title = find.byWidgetPredicate(
        (w) => w is TextBox && w.placeholder == shell.strings.instanceName,
      );
      await t.ensureVisible(title);
      expect(manager.api.deviceReads, 0);
      await t.enterText(title, 'Retained');
      await t.pump();
      manager.api.current = {
        ...manager.api.current,
        'title': 'Edited elsewhere',
      };
      final save = find.text(shell.strings.save);
      await t.ensureVisible(save);
      await t.pumpAndSettle();
      await t.tap(save);
      await t.pumpAndSettle();
      expect(manager.api.writes, isEmpty);
      expect(t.widget<TextBox>(title).controller!.text, 'Retained');
      expect(shell.error, shell.strings.instanceChanged);
      shell.go(0);
      await t.pumpAndSettle();
      await t.tap(find.text(shell.strings.discard));
      await t.pumpAndSettle();
      await operation;
      expect(shell.chosen, isNull);
      await t.pumpWidget(const SizedBox.shrink());
      expect(t.takeException(), isNull);
    },
  );

  testWidgets(
    'inline region editor rejects a concurrent language update but accepts unrelated config changes',
    (t) async {
      final manager = _Session();
      manager.info = {
        'root': {'regional_supported': true},
      };
      manager.api.current = {
        ...manager.api.current,
        'regional': {'language': 'en'},
      };
      addTearDown(manager.api.close);
      await t.pumpWidget(Launcher(manager: manager));
      await t.pumpAndSettle();
      final shell = t.state<ShellState>(find.byType(Shell));
      shell.openInstance(2);
      await t.pumpAndSettle();
      shell.redraw(() => shell.detailTab = DeviceTab.configuration);
      final operation = shell.editInstance(manager.instances.single);
      await t.pumpAndSettle();
      final advanced = find.text(shell.strings.advanced);
      await t.ensureVisible(advanced);
      await t.tap(advanced);
      await t.pumpAndSettle();
      final input = find.byWidgetPredicate(
        (w) =>
            w is TextBox && w.placeholder == shell.strings.androidLanguageHint,
      );
      await t.ensureVisible(input);
      await t.enterText(input, 'zh-CN');
      await t.pump();
      expect(t.widget<TextBox>(input).controller!.text, 'zh-CN');
      final original = manager.api.current;
      manager.api.current = {
        ...original,
        'regional': {'language': 'ja'},
      };
      final save = find.text(shell.strings.save);
      await t.ensureVisible(save);
      await t.pumpAndSettle();
      await t.tap(save);
      await t.pumpAndSettle();
      expect(manager.api.writes, isEmpty);
      expect(shell.error, shell.strings.settingsConflict);
      expect(t.widget<TextBox>(input).controller!.text, 'zh-CN');
      manager.api.current = {
        ...original,
        'config': {'fps': 30},
      };
      await t.ensureVisible(save);
      await t.pumpAndSettle();
      await t.tap(save);
      await t.pumpAndSettle();
      expect(manager.api.writes.single.$1, 'PATCH');
      expect(manager.api.writes.single.$2, {'language': 'zh-CN'});
      shell.go(0);
      await t.pumpAndSettle();
      await operation;
      await t.pumpWidget(const SizedBox.shrink());
      expect(t.takeException(), isNull);
    },
  );

  testWidgets(
    'a late command keeps its receipt but never navigates or cancels a different visit',
    (t) async {
      final manager = _Session();
      addTearDown(manager.api.close);
      await t.pumpWidget(Launcher(manager: manager));
      await t.pumpAndSettle();
      final shell = t.state<ShellState>(find.byType(Shell));
      shell.openInstance(2);
      await t.pumpAndSettle();
      bool receipt = false, navigated = false;
      final pending = shell.mutate(
        '/instances/2/start',
        after: (_) => receipt = true,
        onCurrentPage: (_) => navigated = true,
      );
      shell.go(0);
      shell.openInstance(2);
      final read = Future.value(<String, dynamic>{});
      shell.cache['same-page-new-visit'] = read;
      manager.api.response.complete(task(1, 'running'));
      await pending;
      // The live progress ring deliberately never settles until the SSE.
      await t.pump();
      await t.pump(const Duration(milliseconds: 400));
      expect(receipt, isTrue);
      expect(navigated, isFalse);
      expect(manager.pending, 1);
      expect(shell.cache['same-page-new-visit'], same(read));
      manager.saveJob(task(1, 'done'), source: JobSource.event);
      await t.pumpAndSettle();
      expect(manager.pending, 0);
      await t.pumpWidget(const SizedBox.shrink());
      expect(t.takeException(), isNull);
    },
  );

  testWidgets(
    'viewer target invalidates on replacement, even without a change in power phase',
    (t) async {
      final manager = _Session();
      addTearDown(manager.api.close);
      await t.pumpWidget(Launcher(manager: manager));
      await t.pumpAndSettle();
      final shell = t.state<ShellState>(find.byType(Shell));
      final view = shell.openLiveViewer(2);
      await t.pumpAndSettle();
      final dialog = find.byType(LiveViewer);
      expect(
        find.descendant(of: dialog, matching: find.text(shell.strings.start)),
        findsOneWidget,
      );
      manager.replaceRow({...manager.instances.single, 'path': 'different'});
      await t.pumpAndSettle();
      expect(
        find.descendant(
          of: dialog,
          matching: find.text(shell.strings.instanceChanged),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(of: dialog, matching: find.text(shell.strings.start)),
        findsNothing,
      );
      await t.tap(
        find.descendant(of: dialog, matching: find.text(shell.strings.close)),
      );
      await t.pumpAndSettle();
      await view;
      await t.pumpWidget(const SizedBox.shrink());
      expect(t.takeException(), isNull);
    },
  );

  testWidgets(
    'hidden pauses an idle feed, pending work drains, and restore resynchronizes once',
    (t) async {
      final events = _Events();
      final manager = Manager.withTransport((_) => events);
      addTearDown(manager.dispose);
      void state(AppLifecycleState state) =>
          t.binding.handleAppLifecycleStateChanged(state);
      state(AppLifecycleState.resumed);
      addTearDown(() => state(AppLifecycleState.resumed));
      await manager.connectManaged(() async => events.session);
      await t.pumpWidget(Launcher(manager: manager));
      await t.pumpAndSettle();
      expect(manager.live, isTrue);
      expect(events.starts, 1);
      state(AppLifecycleState.inactive);
      await t.pump();
      expect(manager.viewSuspended.value, isFalse);
      expect(events.stops, 0);
      state(AppLifecycleState.hidden);
      await t.pump();
      expect(manager.viewSuspended.value, isTrue);
      expect(events.stops, 1);
      expect(manager.live, isFalse);
      final reads = events.listReads;
      state(AppLifecycleState.inactive);
      state(AppLifecycleState.resumed);
      await t.pumpAndSettle();
      expect(events.starts, 2);
      expect(events.listReads, reads + 1);
      expect(manager.live, isTrue);
      manager.saveJob(task(12, 'running'));
      state(AppLifecycleState.inactive);
      state(AppLifecycleState.hidden);
      await t.pump();
      expect(events.stops, 1);
      manager.saveJob(task(12, 'done'), source: JobSource.event);
      await t.pump();
      expect(events.stops, 2);
      expect(manager.live, isFalse);
      events.snapshot.add(task(12, 'done'));
      state(AppLifecycleState.inactive);
      state(AppLifecycleState.resumed);
      await t.pumpAndSettle();
      expect(events.starts, 3);
      expect(manager.live, isTrue);
      expect(manager.pending, 0);
      expect(manager.jobs.single['state'], 'done');
      state(AppLifecycleState.inactive);
      state(AppLifecycleState.hidden);
      await t.pump();
      expect(events.stops, 3);
      events.snapshot.add(task(13, 'running'));
      manager.saveJob(task(13, 'running'));
      await t.pump();
      expect(events.starts, 4);
      expect(manager.pending, 1);
      manager.saveJob(task(13, 'done'), source: JobSource.event);
      await t.pump();
      expect(events.stops, 4);
      expect(manager.pending, 0);
      await t.pumpWidget(const SizedBox.shrink());
      expect(t.takeException(), isNull);
    },
  );

  test(
    'late errors and successes after session replacement are both ignored',
    () async {
      for (final fails in [false, true]) {
        final manager = _Session();
        final lease = manager.actions;
        final pending = lease.submit('/instances/2/start');
        manager.disconnect();
        if (fails) {
          manager.api.response.completeError(const Problem('old session'));
        } else {
          manager.api.response.complete(task(1, 'running'));
        }
        expect(await pending, isNull);
        expect(lease.current, isFalse);
        expect(manager.jobs, isEmpty);
        manager.api.close();
        manager.dispose();
      }
    },
  );
}
