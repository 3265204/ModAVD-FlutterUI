import 'dart:async';
import 'dart:ui' as ui;

import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter/gestures.dart' show PointerScrollEvent;
import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:flutter_test/flutter_test.dart';
import 'package:modavd_fluent/backend.dart';
import 'package:modavd_fluent/brand.dart';
import 'package:modavd_fluent/main.dart';
import 'package:modavd_fluent/model.dart';
import 'package:modavd_fluent/pane_motion.dart';
import 'package:modavd_fluent/workspace_paint.dart';

class _MotionApi extends Backend {
  _MotionApi()
    : super.forLoopback(
        Session.parse(r'D:\isolated-motion-fixture', {
          'root': r'D:\isolated-motion-fixture',
          'pid': 1,
          'port': 1,
          'url': 'http://127.0.0.1:1/',
          'token': List.filled(64, '0').join(),
        }),
        () async => true,
      );
  final calls = <String>[];
  final replies = <String, Completer<Json>>{};

  @override
  Future<Json> get(String route, [Json? query]) {
    if (route != '/components') return Future.value({});
    final engine = query!['engine'] as String;
    calls.add(engine);
    return (replies[engine] ??= Completer<Json>()).future;
  }

  void complete(String engine, {bool installed = true}) =>
      replies[engine]!.complete({
        'components': [
          {
            'id': 'motion-probe',
            'name': 'row-$engine',
            'installed': installed,
            'version': 'fixture',
          },
        ],
      });
}

class _MotionFixture extends Manager {
  _MotionFixture() {
    live = true;
    info = {
      'root': {
        'engines': [
          {'kind': 'next'},
        ],
        'keymap_supported': true,
      },
      'version': 'fixture',
    };
    instances = [
      {
        'index': 0,
        'title': 'motion-instance',
        'status': 'offline',
        'running': false,
        'engine_caps': {'known': true, 'boot': true, 'keymap': true},
      },
    ];
    uiPreferences.value = (
      theme: 'light',
      languageChoice: 'zh-CN',
      language: 'zh-CN',
      systemLanguage: 'zh-CN',
    );
  }

  final _MotionApi reads = _MotionApi();
  @override
  bool get connected => true;
  @override
  Backend get api => reads;

  void changed() => notifyListeners();
}

class _Probe extends StatefulWidget {
  const _Probe({
    super.key,
    required this.onMount,
    required this.onDispose,
    required this.onPress,
  });
  final VoidCallback onMount, onDispose, onPress;

  @override
  State<_Probe> createState() => _ProbeState();
}

class _ProbeState extends State<_Probe> {
  @override
  void initState() {
    super.initState();
    widget.onMount();
  }

  @override
  void dispose() {
    widget.onDispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Center(
    child: Button(onPressed: widget.onPress, child: const Text('target')),
  );
}

void main() {
  testWidgets(
    'real Shell uses warmed engine contents on the very first frame',
    (t) async {
      final m = _MotionFixture();
      addTearDown(m.reads.close);
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = const Size(1144, 702);
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      await t.pumpWidget(Launcher(manager: m));
      await t.pumpAndSettle();
      await t.tap(find.text('引擎组件').first);
      await t.pump();
      expect(m.reads.calls, ['classic']);
      // Leaving the emulator list does not block the new tab strip.
      expect(find.text('Next').hitTestable(), findsOneWidget);
      await t.tap(find.text('Next'));
      await t.pump();
      expect(m.reads.calls, ['classic', 'next']);
      m.reads.complete('classic');
      await t.pump();
      expect(find.text('row-classic'), findsNothing);
      expect(find.text('读取中…'), findsOneWidget);
      m.reads.complete('next');
      await t.pumpAndSettle();

      final title = find.text('引擎组件').last;
      final top = t.getTopLeft(title);
      final tabPosition = t.getTopLeft(find.text('Next'));
      final track = find.byKey(const ValueKey('section-selection-track'));
      expect(track, findsOneWidget);
      expect(
        t.getCenter(track).dx,
        closeTo(t.getCenter(find.text('Next')).dx, 1),
      );
      for (final (tab, engine) in [
        ('经典', 'classic'),
        ('Next', 'next'),
        ('经典', 'classic'),
        ('Next', 'next'),
      ]) {
        await t.tap(find.text(tab));
        await t.pump();
        expect(find.text('row-$engine'), findsOneWidget);
        expect(find.text('必需组件'), findsOneWidget);
        expect(find.text('可选组件'), findsOneWidget);
        expect(find.byType(ProgressRing), findsNothing);
        expect(t.getTopLeft(title), top);
        expect(t.getTopLeft(find.text('Next')), tabPosition);
        final enginePane = find.byKey(const ValueKey('engine-tab-content'));
        final flight = find.descendant(
          of: enginePane,
          matching: find.byWidgetPredicate(
            (widget) =>
                widget is CustomPaint && widget.painter is WorkspaceExitPainter,
          ),
        );
        expect(flight, findsOneWidget);
        await t.pump(const Duration(milliseconds: 150));
        expect(flight, findsNothing);
        final startBody = t.getTopLeft(find.text('row-$engine'));
        expect(track, findsOneWidget);
        await t.pumpAndSettle();
        final restedBody = t.getTopLeft(find.text('row-$engine'));
        expect(
          startBody.dx - restedBody.dx,
          closeTo(engine == 'next' ? 200 : -200, 1),
        );
        expect(restedBody.dy, startBody.dy);
      }
      m.changed();
      await t.pump();
      await t.tap(find.text('引擎组件').first);
      await t.pump();
      expect(find.text('row-next'), findsOneWidget);
      expect(m.reads.calls, ['classic', 'next']);
      expect(t.takeException(), isNull);
      await t.pumpAndSettle();
    },
  );

  testWidgets(
    'instance workspace key mappings, config and logs slide under fixed tabs',
    (t) async {
      final manager = _MotionFixture();
      addTearDown(manager.reads.close);
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = const Size(1144, 702);
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      await t.pumpWidget(Launcher(manager: manager));
      await t.pumpAndSettle();
      final row = find.byKey(const ValueKey('instance-row-0'));
      await t.tapAt(t.getCenter(row), kind: ui.PointerDeviceKind.mouse);
      await t.pump(const Duration(milliseconds: 65));
      await t.tapAt(t.getCenter(row), kind: ui.PointerDeviceKind.mouse);
      await t.pumpAndSettle();

      final heading = find.text('motion-instance');
      final tabs = find.byType(FluentSectionTabs);
      final host = find.byKey(const ValueKey('instance-tab-content'));
      final paint = find.descendant(
        of: host,
        matching: find.byType(WorkspacePaintBoundary),
      );
      final exit = find.descendant(
        of: host,
        matching: find.byWidgetPredicate(
          (w) => w is CustomPaint && w.painter is WorkspaceExitPainter,
        ),
      );
      final titleLocation = t.getTopLeft(heading);
      final tabLocation = t.getRect(tabs);
      final bodyLocation = t.getTopLeft(paint);
      for (final (label, rank, sign) in [
        ('按键映射', 5, 1.0),
        ('配置', 1, -1.0),
        ('日志', 6, 1.0),
        ('画面', 3, -1.0),
        ('应用', 2, -1.0),
        ('系统', 4, 1.0),
        ('概览', 0, -1.0),
      ]) {
        await t.tap(find.text(label), kind: ui.PointerDeviceKind.mouse);
        await t.pump();
        expect(t.widget<FluentSectionTabs>(tabs).selected, rank);
        expect(t.getTopLeft(heading), titleLocation);
        expect(t.getRect(tabs), tabLocation);
        expect(exit, findsOneWidget);
        await t.pump(const Duration(milliseconds: 100));
        final old =
            t.widget<CustomPaint>(exit).painter! as WorkspaceExitPainter;
        expect(old.opacity, 1);
        expect(sign * old.dx, inExclusiveRange(-39, -30));
        await t.pump(const Duration(milliseconds: 50));
        expect(exit, findsNothing);
        expect(t.getTopLeft(paint), bodyLocation.translate(200 * sign, 0));
        await t.pump(const Duration(milliseconds: 16));
        final mid = (t.getTopLeft(paint).dx - bodyLocation.dx) * sign;
        expect(mid, inExclusiveRange(95, 155));
        await t.pumpAndSettle();
        expect(t.getTopLeft(paint), bodyLocation);
        expect(t.getRect(tabs), tabLocation);
      }
      await t.tap(find.text('概览'));
      await t.pump();
      expect(exit, findsNothing);
      expect(t.getTopLeft(paint), bodyLocation);

      final dispatcher = t.binding.platformDispatcher;
      addTearDown(dispatcher.clearAccessibilityFeaturesTestValue);
      dispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      await t.pumpAndSettle();
      await t.tap(find.text('日志'));
      await t.pump();
      expect(t.widget<FluentSectionTabs>(tabs).selected, 6);
      expect(exit, findsNothing);
      expect(t.getTopLeft(paint), bodyLocation);
      await t.pump(const Duration(milliseconds: 110));
      expect(t.takeException(), isNull);
    },
  );

  testWidgets(
    'emulator list opens without a workspace snapshot or blocked rows',
    (t) async {
      final m = _MotionFixture();
      addTearDown(m.reads.close);
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = const Size(1144, 702);
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      await t.pumpWidget(Launcher(manager: m));
      final workspace = find.byKey(const ValueKey('workspace-motion'));
      final row = find.byKey(const ValueKey('instance-row-0'));
      final staged = find.descendant(
        of: workspace,
        matching: find.byWidgetPredicate(
          (w) => w is CustomPaint && w.painter is WorkspaceExitPainter,
        ),
      );
      await t.pumpAndSettle();
      final listRow = t.getCenter(row);
      final rail = find.byKey(const ValueKey('navigation-expanded'));
      Finder goto(String name) =>
          find.descendant(of: rail, matching: find.text(name));
      await t.tap(goto('引擎组件'));
      await t.pump();
      expect(staged, findsNothing);
      expect(find.text('Next').hitTestable(), findsOneWidget);
      m.reads.complete('classic');
      await t.pumpAndSettle();

      await t.tap(goto('应用设置'));
      await t.pump();
      expect(staged, findsOneWidget);
      await t.pump(const Duration(milliseconds: 55));
      await t.tap(goto('模拟器'));
      await t.pump();
      expect(staged, findsNothing);
      expect(row.hitTestable(), findsOneWidget);
      expect(t.getCenter(row), listRow);
      await t.pumpAndSettle();
    },
  );

  testWidgets(
    'new clipped body can be clicked, with no old pixels or remount',
    (t) async {
      final m = ValueNotifier(0);
      final mounts = <int>[], unmounts = <int>[], actions = <int>[];
      addTearDown(m.dispose);
      await t.pumpWidget(
        FluentApp(
          home: Center(
            child: ValueListenableBuilder<int>(
              valueListenable: m,
              builder: (_, id, _) => SizedBox(
                width: 320,
                height: 200,
                child: MotionRegion(
                  route: id,
                  role: MotionRole.composition,
                  child: _Probe(
                    key: ValueKey(id),
                    onMount: () => mounts.add(id),
                    onDispose: () => unmounts.add(id),
                    onPress: () => actions.add(id),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      m.value = 1;
      await t.pump();
      expect(
        find.byWidgetPredicate(
          (w) => w is RawImage && (w.image?.width ?? 0) > 100,
        ),
        findsNothing,
      );
      await t.tap(find.text('target'));
      expect(actions, [1]);
      await t.pumpAndSettle();
      expect(mounts, [0, 1]);
      expect(unmounts, [0]);
      expect(t.takeException(), isNull);
    },
  );

  testWidgets(
    'real Shell uses one reversible drawer and keeps Escape effective',
    (t) async {
      final m = _MotionFixture();
      addTearDown(m.reads.close);
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = const Size(520, 702);
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      await t.pumpWidget(Launcher(manager: m));
      await t.pumpAndSettle();
      final toggle = find.byKey(const ValueKey('navigation-toggle'));
      final drawer = find.byKey(const ValueKey('navigation-flyout'));
      final edge = find.byType(EdgeMotionDrawer);
      expect(t.widget<EdgeMotionDrawer>(edge).enabled, isTrue);
      await t.tap(toggle);
      await t.pump();
      expect(
        t.widget<EdgeMotionDrawer>(edge).open,
        isTrue,
        reason: 'navigation toggle opens before ticking',
      );
      await t.pump(const Duration(milliseconds: 40));
      expect(drawer, findsOneWidget);
      await t.sendKeyEvent(LogicalKeyboardKey.escape);
      await t.pump();
      await t.pump(const Duration(milliseconds: 10));
      // Retarget before the old motion ends. A single drawer remains.
      await t.tap(toggle);
      await t.pump(const Duration(milliseconds: 22));
      expect(drawer, findsOneWidget);
      t.view.physicalSize = const Size(940, 702);
      await t.pump();
      expect(drawer, findsNothing);
      t.view.physicalSize = const Size(520, 702);
      await t.pumpAndSettle();
      expect(drawer, findsNothing);
      await t.tap(toggle);
      await t.pumpAndSettle();
      await t.sendKeyEvent(LogicalKeyboardKey.escape);
      await t.pumpAndSettle();
      expect(drawer, findsNothing);
      // Reverse at exactly zero motion, before the first tick.
      await t.tap(toggle);
      await t.pump();
      await t.sendKeyEvent(LogicalKeyboardKey.escape);
      await t.pump();
      await t.pump(const Duration(milliseconds: 230));
      expect(drawer, findsNothing);
      expect(t.takeException(), isNull);
    },
  );

  testWidgets('batch rejects stale requirements and native discard returns', (
    t,
  ) async {
    final m = _MotionFixture();
    addTearDown(m.reads.close);
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(1144, 760);
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    await t.pumpWidget(Launcher(manager: m));
    await t.pumpAndSettle();
    final shell = t.state<ShellState>(find.byType(Shell));
    unawaited(shell.createBatch());
    await t.pump(const Duration(milliseconds: 220));
    m.reads.complete('next', installed: false);
    await t.pumpAndSettle();
    expect(find.text('下载缺失组件'), findsOneWidget);
    final submit = find.byKey(const ValueKey('create-batch-submit'));
    expect(t.widget<FilledButton>(submit).onPressed, isNull);
    // The editor no longer offers an engine picker. Reopen it, then retry
    // a failed requirements check while the new response is still pending.
    await t.tap(find.text('取消').last);
    await t.pumpAndSettle();
    m.reads.replies.remove('next');
    unawaited(shell.createBatch());
    await t.pump(const Duration(milliseconds: 220));
    expect(find.text('下载缺失组件'), findsNothing);
    expect(find.text('读取中…'), findsOneWidget);
    m.reads.replies.remove('next')!.completeError(const Problem('offline'));
    await t.pumpAndSettle();
    final retry = find.text(shell.strings.retry);
    expect(t.widget<FilledButton>(submit).onPressed, isNull);
    await t.ensureVisible(retry);
    await t.tap(retry);
    await t.pump();
    expect(retry, findsNothing);
    expect(find.text('读取中…'), findsOneWidget);
    expect(t.widget<FilledButton>(submit).onPressed, isNull);
    m.reads.complete('next');
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('editor-page')), findsOneWidget);
    expect(find.text('下载缺失组件'), findsNothing);
    expect(m.reads.calls, ['next', 'next', 'next']);
    expect(t.widget<FilledButton>(submit).onPressed, isNotNull);
    await t.tap(find.byKey(const ValueKey('performance-custom')));
    await t.pumpAndSettle();
    // A real footer button, using the same native modal as Escape.
    await t.tap(find.text('取消').last);
    await t.pumpAndSettle();
    expect(find.text('放弃更改？'), findsOneWidget);
    await t.tap(find.text('放弃'));
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('editor-page')), findsNothing);
    expect(t.takeException(), isNull);
  });

  testWidgets(
    'real narrow details can open native overflow and select a hidden page',
    (t) async {
      final m = _MotionFixture();
      addTearDown(m.reads.close);
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = const Size(480, 700);
      t.binding.platformDispatcher.textScaleFactorTestValue = 1.4;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      addTearDown(t.binding.platformDispatcher.clearTextScaleFactorTestValue);
      await t.pumpWidget(Launcher(manager: m));
      await t.pumpAndSettle();
      final shell = t.state<ShellState>(find.byType(Shell));
      shell.openInstance(0);
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('section-tab-overflow')));
      await t.pumpAndSettle();
      expect(find.byType(MenuFlyout), findsOneWidget);
      final logItem = find.descendant(
        of: find.byType(MenuFlyout),
        matching: find.text('日志'),
      );
      expect(logItem, findsOneWidget);
      await t.tap(logItem);
      await t.pumpAndSettle();
      expect(find.byType(MenuFlyout), findsNothing);
      expect(find.text('模拟器日志'), findsOneWidget);
      expect(t.takeException(), isNull);
    },
  );

  testWidgets(
    'real list double click reaches management and only Inspector exits',
    (t) async {
      final m = _MotionFixture();
      addTearDown(m.reads.close);
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = const Size(1144, 702);
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      await t.pumpWidget(Launcher(manager: m));
      await t.pumpAndSettle();
      final row = find.byKey(const ValueKey('instance-row-0'));
      final shell = t.state<ShellState>(find.byType(Shell));
      final dock = find.byKey(const ValueKey('instance-inspector'));
      final emptyInitial = t.getRect(row);
      // First tap on the right of a row must keep the second hit there.
      await t.tapAt(Offset(emptyInitial.right - 74, emptyInitial.center.dy));
      await t.pump();
      await t.pump(const Duration(milliseconds: 95));
      expect(t.getRect(dock).left, lessThan(emptyInitial.right - 74));
      await t.tapAt(Offset(emptyInitial.right - 74, emptyInitial.center.dy));
      await t.pumpAndSettle();
      expect(shell.chosen, 0);
      expect(find.text('概览'), findsOneWidget);
      expect(find.byKey(const ValueKey('instance-inspector')), findsNothing);

      shell.go(0);
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('instance-inspector')), findsOneWidget);
      final hit = t.getRect(row).center;
      await t.tapAt(hit);
      await t.pump(const Duration(milliseconds: 65));
      await t.tapAt(hit);
      await t.pump();
      expect(shell.chosen, 0);
      expect(dock, findsOneWidget);
      expect(t.widget<AbsorbPointer>(dock).absorbing, isTrue);
      expect(
        find.byWidgetPredicate(
          (w) => w is RawImage && (w.image?.width ?? 0) > 100,
        ),
        findsNothing,
      );
      await t.pumpAndSettle();
      expect(dock, findsNothing);
      shell.go(0);
      await t.pumpAndSettle();
      final again = t.getRect(row).center;
      await t.tapAt(again);
      await t.pump(const Duration(milliseconds: 65));
      await t.tapAt(again);
      await t.pump();
      expect(dock, findsOneWidget);
      final dispatcher = t.binding.platformDispatcher;
      addTearDown(dispatcher.clearAccessibilityFeaturesTestValue);
      dispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      await t.pumpAndSettle();
      expect(dock, findsNothing);
      dispatcher.clearAccessibilityFeaturesTestValue();
      await t.pumpAndSettle();
      expect(dock, findsNothing);
      expect(find.text('概览'), findsOneWidget);
      expect(t.takeException(), isNull);
    },
  );

  testWidgets(
    'first mouse selection docks through painted intermediate widths and reverses',
    (t) async {
      final m = _MotionFixture();
      addTearDown(m.reads.close);
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = const Size(1144, 702);
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      final canvas = GlobalKey();
      await t.pumpWidget(
        RepaintBoundary(
          key: canvas,
          child: Launcher(manager: m),
        ),
      );
      await t.pumpAndSettle();
      final dock = find.byKey(const ValueKey('instance-inspector'));
      final list = find.byKey(const ValueKey('instance-detail-list'));
      final toolbar = find.byKey(const ValueKey('instance-view-switch'));
      final marker = find.byKey(
        const ValueKey('instance-list-selection-track'),
      );
      final start = t.getRect(list);
      double statusX() => t.getTopLeft(find.text('状态').first).dx;
      final initialX = statusX();
      final toolbarStart = t.getRect(toolbar);
      expect(dock, findsNothing);

      await t.tapAt(
        t.getRect(find.byKey(const ValueKey('instance-row-0'))).center,
        kind: ui.PointerDeviceKind.mouse,
      );
      // The first accepted tap must start opening without waiting 300 ms.
      await t.pump();
      expect(dock, findsOneWidget);
      expect(t.getRect(list).right, closeTo(start.right, 1));
      expect(statusX(), closeTo(initialX, .1));
      final shownAccent = t.getSize(marker).height;
      expect(shownAccent, closeTo(18 * .56, .1));
      // At this width, CPU, memory and FPS disappear together. Their
      // combined width exceeds the dock by 4 px, so Status moves right.
      const collapsed = 78 + 92 + 76;
      void matchingAccents(double x) {
        final panelProgress = (start.right - x) / 242;
        expect(
          statusX(),
          closeTo(initialX + (collapsed - 242) * panelProgress, .1),
        );
        final markerProgress =
            (t.getSize(marker).height - shownAccent) / (18 - shownAccent);
        expect(markerProgress, closeTo(panelProgress, .015));
      }

      await t.pump(const Duration(milliseconds: 16));
      final at16 = t.getRect(list).right;
      final x16 = statusX();
      expect(x16, greaterThan(initialX));
      expect(t.getRect(dock).left, closeTo(at16, 1));
      matchingAccents(at16);
      await t.pump(const Duration(milliseconds: 16));
      final first = t.getRect(list).right;
      expect(statusX(), greaterThan(x16));
      expect(first, lessThan(at16));
      // Neither a dead first frame (.28) nor the .27 jump. Check the actual
      // rendered 242px dock, not just the unit spring's timing.
      expect(start.right - at16, inInclusiveRange(23, 35));
      expect(start.right - first, inInclusiveRange(65, 95));
      expect(at16 - first, greaterThan(start.right - at16));
      expect(t.getRect(dock).left, closeTo(first, 1));
      matchingAccents(first);
      expect(t.getRect(toolbar), toolbarStart);

      final edge = await t.runAsync(() async {
        final surface =
            canvas.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final image = surface.toImageSync();
        try {
          final bytes = (await image.toByteData(
            format: ui.ImageByteFormat.rawRgba,
          ))!;
          int redAt(int x) => bytes.getUint8((390 * image.width + x) * 4);
          return (
            [
              for (var x = first.floor() - 1; x <= first.ceil() + 1; x++)
                redAt(x),
            ].reduce((a, b) => a < b ? a : b),
            redAt(first.ceil() + 4),
          );
        } finally {
          image.dispose();
        }
      });
      expect(
        edge!.$1,
        lessThan(edge.$2),
        reason: 'the moving opaque pane paints its actual border',
      );

      await t.pump(const Duration(milliseconds: 32));
      final at64 = t.getRect(list).right;
      expect(at64, lessThan(first));
      expect(t.getRect(dock).left, closeTo(at64, 1));
      matchingAccents(at64);
      await t.pump(const Duration(milliseconds: 32));
      final at96 = t.getRect(list).right;
      expect(at96, lessThan(at64));
      expect(t.getRect(dock).left, closeTo(at96, 1));
      await t.pump(const Duration(milliseconds: 64));
      final at160 = t.getRect(list).right;
      expect(at160 - (start.right - 242), inInclusiveRange(0, 9));
      matchingAccents(at160);
      await t.pump(const Duration(milliseconds: 18));
      expect(t.getRect(dock).left, closeTo(start.right - 242, .001));
      expect(t.getSize(marker).height, 18);
      await t.pumpAndSettle();
      final end = t.getRect(list).right;
      expect(end, closeTo(start.right - 242, 1));
      expect(statusX(), closeTo(initialX - 242 + collapsed, .1));
      // QA evidence from a real rendered Launcher with an inert test backend.
      final edgeSamples = [
        start.right,
        at16,
        first,
        at64,
        at96,
        at160,
        end,
      ].map((x) => x.toStringAsFixed(1)).join(' / ');
      final border = [edge.$1, edge.$2].join('/');
      // ignore: avoid_print
      print(
        'Inspector/list edge at 0/16/32/64/96/160/end: $edgeSamples; pixel red border/interior: $border',
      );
      final manage = find.descendant(of: dock, matching: find.text('管理'));
      await t.tap(manage, kind: ui.PointerDeviceKind.mouse);
      await t.pump();
      expect(find.text('概览'), findsOneWidget);
      expect(t.widget<AbsorbPointer>(dock).absorbing, isTrue);
      await t.pump(const Duration(milliseconds: 31));
      final turningPoint = t.getRect(dock).left;
      expect(turningPoint, greaterThan(start.right - 242));
      expect(turningPoint, lessThan(start.right));
      await t.tap(
        find.byType(PaneBackButton),
        kind: ui.PointerDeviceKind.mouse,
      );
      await t.pump();
      expect(
        t.getRect(dock).left,
        closeTo(turningPoint, 1),
        reason: 'reopening begins at the painted position, not at the edge',
      );
      expect(t.widget<AbsorbPointer>(dock).absorbing, isFalse);
      expect(find.text('概览'), findsNothing);
      await t.pumpAndSettle();
      expect(t.getRect(list).right, closeTo(start.right - 242, 1));
      expect(
        find.byWidgetPredicate(
          (w) => w is RawImage && (w.image?.width ?? 0) > 100,
        ),
        findsNothing,
      );
      expect(t.takeException(), isNull);
    },
  );

  testWidgets('fast A B C selection keeps one opening dock and divider', (
    t,
  ) async {
    final m = _MotionFixture();
    m.instances = [
      m.instances.first,
      {...m.instances.first, 'index': 1, 'title': 'motion-B'},
      {...m.instances.first, 'index': 2, 'title': 'motion-C'},
    ];
    addTearDown(m.reads.close);
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(1144, 702);
    addTearDown(t.view.resetDevicePixelRatio);
    addTearDown(t.view.resetPhysicalSize);
    await t.pumpWidget(Launcher(manager: m));
    await t.pumpAndSettle();
    final shell = t.state<ShellState>(find.byType(Shell));
    final dock = find.byKey(const ValueKey('instance-inspector'));
    final list = find.byKey(const ValueKey('instance-detail-list'));
    final marker = find.byKey(const ValueKey('instance-list-selection-track'));
    final fullRight = t.getRect(list).right;
    Future<void> pick(int index) async {
      final row = find.byKey(ValueKey('instance-row-$index'));
      await t.tapAt(t.getCenter(row), kind: ui.PointerDeviceKind.mouse);
      await t.pump();
      expect(shell.selection, index);
    }

    await pick(0);
    await t.pump(const Duration(milliseconds: 27));
    final oldDock = t.getRect(dock).left;
    final oldMarker = t.getRect(marker);
    await pick(1);
    expect(t.getRect(dock).left, oldDock);
    expect(t.getRect(marker), oldMarker);
    expect(
      find.descendant(of: dock, matching: find.text('motion-instance')),
      findsNothing,
    );
    await t.pump(const Duration(milliseconds: 28));
    final middle = t.getRect(dock).left;
    expect(middle, lessThan(oldDock));
    await pick(2);
    expect(t.getRect(dock).left, middle);
    expect(
      find.descendant(of: dock, matching: find.text('motion-B')),
      findsNothing,
    );
    expect(
      find.descendant(of: dock, matching: find.text('motion-C')),
      findsOneWidget,
    );
    await t.pump(const Duration(milliseconds: 123));
    expect(t.getRect(dock).left, closeTo(fullRight - 242, .001));
    expect(t.getRect(list).right, t.getRect(dock).left);
    expect(shell.chosen, isNull);
    await t.pumpAndSettle();
    expect(
      t.getCenter(marker).dy,
      closeTo(t.getCenter(find.byKey(const ValueKey('instance-row-2'))).dy, 1),
    );

    shell.redraw(() {
      shell.inspector = false;
      shell.selection = null;
    });
    await t.pumpAndSettle();
    expect(dock, findsNothing);
    expect(marker, findsNothing);
    await pick(1);
    expect(dock, findsNothing);
    expect(t.getSize(marker).height, lessThan(18));
    await t.pump(const Duration(milliseconds: MotionSpec.quick));
    expect(t.getSize(marker).height, 18);
    expect(t.getRect(list).right, fullRight);
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
  });

  testWidgets(
    'marker, both tints and details finish on the same open-dock frame',
    (t) async {
      final m = _MotionFixture();
      m.instances = [
        m.instances.first,
        {...m.instances.first, 'index': 1, 'title': 'motion-B'},
      ];
      addTearDown(m.reads.close);
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = const Size(1144, 702);
      addTearDown(t.view.resetDevicePixelRatio);
      addTearDown(t.view.resetPhysicalSize);
      await t.pumpWidget(Launcher(manager: m));
      await t.pumpAndSettle();

      Finder row(int id) => find.byKey(ValueKey('instance-row-$id'));
      final marker = find.byKey(
        const ValueKey('instance-list-selection-track'),
      );
      final dock = find.byKey(const ValueKey('instance-inspector'));
      final details = find.byKey(const ValueKey('inspector-content-motion'));
      final tint = find.byKey(const ValueKey('explorer-selection-tint'));
      double alpha(int id) =>
          (t
                      .widget<DecoratedBox>(
                        find.descendant(of: row(id), matching: tint),
                      )
                      .decoration
                  as BoxDecoration)
              .color!
              .a;
      double opacity() => t
          .widget<Opacity>(
            find.descendant(of: details, matching: find.byType(Opacity)).first,
          )
          .opacity;
      Offset bodily() => t.getTopLeft(
        find.descendant(of: dock, matching: find.text('motion-B')),
      );
      final shell = t.state<ShellState>(find.byType(Shell));
      await t.tapAt(t.getCenter(row(0)), kind: ui.PointerDeviceKind.mouse);
      await t.pumpAndSettle();
      final fixed = t.getRect(dock);
      await t.tapAt(t.getCenter(row(1)), kind: ui.PointerDeviceKind.mouse);
      await t.pump();
      expect(shell.selection, 1);
      expect(alpha(1), greaterThan(alpha(0)));
      expect(opacity(), lessThan(1));
      await t.pump(const Duration(milliseconds: 177));
      final before = bodily();
      final lineBefore = t.getCenter(marker);
      expect(alpha(0), greaterThan(0));
      expect(alpha(1), lessThan(1));
      expect(opacity(), lessThan(1));
      expect(t.getRect(dock), fixed);
      await t.pump(const Duration(milliseconds: 1));
      expect(alpha(0), 0);
      expect(alpha(1), 1);
      expect(opacity(), 1);
      expect(t.getRect(dock), fixed);
      expect(t.getCenter(marker).dy, closeTo(t.getCenter(row(1)).dy, .001));
      expect(lineBefore.dy, lessThan(t.getCenter(marker).dy));
      expect(before.dy, greaterThanOrEqualTo(bodily().dy));

      shell.redraw(() => shell.inspector = false);
      await t.pump();
      await t.pump(const Duration(milliseconds: 61));
      final closing = t.getRect(dock).left;
      shell.redraw(() => shell.inspector = true);
      await t.pump();
      expect(t.getRect(dock).left, closing);
      await t.pump(const Duration(milliseconds: 178));
      expect(t.getRect(dock), fixed);
      expect(alpha(1), 1);
      expect(opacity(), 1);
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
    },
  );

  testWidgets(
    'gallery lanes and scroll stay stable through both docks and rapid picks',
    (t) async {
      final m = _MotionFixture();
      final base = m.instances.first;
      m.instances = [
        for (var n = 0; n < 8; n++)
          {...base, 'index': n, 'title': 'gallery-$n'},
      ];
      addTearDown(m.reads.close);
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = const Size(1344, 704);
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      await t.pumpWidget(Launcher(manager: m));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('view-tiles')));
      await t.pumpAndSettle();
      final shell = t.state<ShellState>(find.byType(Shell));
      shell.redraw(() => shell.galleryInspector = true);
      await t.pumpAndSettle();
      final grid = find.byKey(const ValueKey('instance-tile-grid'));
      final dock = find.byKey(const ValueKey('instance-inspector'));
      Finder tile(int n) => find.byKey(ValueKey('tile-footer-$n'));
      Offset pick(int n) => t.getTopLeft(tile(n)) + const Offset(25, -24);
      final row = t.getCenter(tile(2)).dy;
      final scroll = shell.viewScroll.offset;
      final edges = <double>[];
      for (final n in [2, 1, 0, 2]) {
        final gesture = await t.startGesture(
          pick(n),
          kind: ui.PointerDeviceKind.mouse,
        );
        await t.pump(const Duration(milliseconds: 16));
        expect(t.getCenter(tile(n)).dy, closeTo(row, .1));
        await gesture.up();
        await t.pump();
        expect(shell.selection, n);
        expect(shell.viewScroll.offset, scroll);
        final stableChild = t.widget(grid);
        for (final step in [16, 16]) {
          await t.pump(Duration(milliseconds: step));
          expect(identical(t.widget(grid), stableChild), isTrue);
          expect(t.getCenter(tile(2)).dy, closeTo(row, .1));
          expect(shell.viewScroll.offset, scroll);
          edges.add(t.getRect(dock).left);
        }
      }
      await t.pumpAndSettle();
      final toggle = find.byKey(const ValueKey('navigation-toggle'));
      await t.tap(toggle);
      await t.pump();
      for (final step in [16, 16, 48, 160]) {
        await t.pump(Duration(milliseconds: step));
        expect(t.getCenter(tile(2)).dy, closeTo(row, .1));
        expect(t.getCenter(tile(2)).dy, closeTo(t.getCenter(tile(0)).dy, .1));
      }
      expect(t.takeException(), isNull);
      debugPrint(
        'Rapid gallery picks [2,1,0,2]: footer y=$row, scroll=$scroll, Inspector x=$edges',
      );
      await t.pumpAndSettle();
    },
  );

  testWidgets('open inspector changes just one body without moving its frame', (
    t,
  ) async {
    final m = _MotionFixture();
    final base = m.instances.first;
    m.instances = [
      for (var n = 0; n < 3; n++) {...base, 'index': n, 'title': 'detail-$n'},
    ];
    addTearDown(m.reads.close);
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(1144, 702);
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    await t.pumpWidget(Launcher(manager: m));
    await t.pumpAndSettle();
    final dock = find.byKey(const ValueKey('instance-inspector'));
    Finder name(int n) =>
        find.descendant(of: dock, matching: find.text('detail-$n'));
    Future<void> pick(int n) async {
      await t.tapAt(
        t.getRect(find.byKey(ValueKey('instance-row-$n'))).center,
        kind: ui.PointerDeviceKind.mouse,
      );
      await t.pump();
    }

    await pick(0);
    await t.pumpAndSettle();
    final settled = t.getTopLeft(name(0)).dy;
    final fixed = t.getRect(dock);
    await pick(1);
    expect(name(0), findsNothing);
    expect(t.getTopLeft(name(1)).dy - settled, closeTo(11, .1));
    expect(t.getRect(dock), fixed);
    final y = [t.getTopLeft(name(1)).dy];
    for (final ms in [16, 16, 48]) {
      await t.pump(Duration(milliseconds: ms));
      expect(t.getRect(dock), fixed);
      y.add(t.getTopLeft(name(1)).dy);
      expect(y.last, lessThan(y[y.length - 2]));
    }
    await pick(2);
    expect(name(1), findsNothing);
    expect(t.getTopLeft(name(2)).dy, closeTo(y.last, .1));
    await t.pump(const Duration(milliseconds: 16));
    final middle = t.getTopLeft(name(2)).dy;
    await pick(0);
    expect(t.getTopLeft(name(0)).dy, closeTo(middle, .1));
    expect(name(2), findsNothing);
    await t.pumpAndSettle();
    expect(t.getTopLeft(name(0)).dy, settled);
    final refreshed = {
      ...base,
      'index': 0,
      'title': 'renamed without changing id',
    };
    m.instances = [refreshed, ...m.instances.skip(1)];
    m.changed();
    await t.pump();
    expect(t.getRect(dock), fixed);
    expect(
      t
          .getTopLeft(
            find.descendant(
              of: dock,
              matching: find.text(refreshed['title'] as String),
            ),
          )
          .dy,
      settled,
    );
    debugPrint(
      'Open Inspector content delta 0/16/32/80: ${y.map((p) => (p - settled).toStringAsFixed(2)).join("/")} ; fixed bounds $fixed',
    );
  });

  testWidgets('caption and rail hover without enabling keyboard rings', (
    t,
  ) async {
    final manager = _MotionFixture();
    addTearDown(manager.reads.close);
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(1144, 702);
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    await t.pumpWidget(Launcher(manager: manager, customFrame: true));
    await t.pumpAndSettle();

    final mouse = await t.createGesture(kind: ui.PointerDeviceKind.mouse);
    await mouse.addPointer(location: const Offset(400, 400));
    final shadow = find.byWidgetPredicate(
      (widget) =>
          widget is DecoratedBox &&
          widget.decoration is BoxDecoration &&
          ((widget.decoration as BoxDecoration).boxShadow?.isNotEmpty ?? false),
    );
    Finder caption(String name) =>
        find.byWidgetPredicate((w) => w is Tooltip && w.message == name);
    final rail = find.byKey(const ValueKey('navigation-expanded'));
    final targets = [
      for (final name in ['最小化', '最大化', '关闭']) caption(name),
      for (final name in ['模拟器', '引擎组件', '应用设置'])
        find.descendant(of: rail, matching: find.text(name)),
    ];
    for (final target in targets) {
      await mouse.moveTo(t.getCenter(target));
      await t.pump();
      final point = t.getCenter(target);
      expect(
        shadow.evaluate().where(
          (e) => t.getRect(find.byWidget(e.widget)).contains(point),
        ),
        isEmpty,
      );
      if (targets.indexOf(target) < 3) {
        final hit = t.getRect(target);
        final plate = t.getRect(
          find.descendant(
            of: target,
            matching: find.byKey(const ValueKey('caption-plate')),
          ),
        );
        expect(hit.size, const Size(46, 48));
        expect(plate.size, const Size(46, 48));
        expect(plate.topLeft, hit.topLeft);
        expect(plate.bottomRight, hit.bottomRight);
        final glyph = find.descendant(
          of: target,
          matching: find.byType(WindowsIcon),
        );
        expect(t.getCenter(glyph), hit.center);
      }
      expect(FocusManager.instance.highlightMode, FocusHighlightMode.touch);
      await mouse.moveTo(const Offset(400, 400));
      await t.pump();
      expect(
        shadow.evaluate().where(
          (e) => t.getRect(find.byWidget(e.widget)).contains(point),
        ),
        isEmpty,
      );
    }
    await mouse.removePointer();
    expect(t.takeException(), isNull);
  });

  for (final theme in ['light', 'dark']) {
    testWidgets('all captions share the $theme hover and press tint', (
      t,
    ) async {
      final manager = _MotionFixture();
      addTearDown(manager.reads.close);
      manager.uiPreferences.value = (
        theme: theme,
        languageChoice: 'zh-CN',
        language: 'zh-CN',
        systemLanguage: 'zh-CN',
      );
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = const Size(1144, 702);
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      await t.pumpWidget(Launcher(manager: manager, customFrame: true));
      await t.pumpAndSettle();

      final tokens = ModAvdTokens.resolve(dark: theme == 'dark');
      final mouse = await t.createGesture(kind: ui.PointerDeviceKind.mouse);
      const away = Offset(400, 400);
      await mouse.addPointer(location: away);
      for (final label in ['最小化', '最大化', '关闭']) {
        final isClose = label == '关闭';
        final hover = isClose
            ? tokens.captionCloseHoverFill
            : tokens.captionNeutralHoverFill;
        final press = isClose
            ? tokens.captionClosePressedFill
            : tokens.captionNeutralPressedFill;
        final restInk = tokens.titleBarActiveInk;
        final activeInk = isClose ? tokens.captionCloseHoverInk : restInk;
        final caption = find.byWidgetPredicate(
          (w) => w is Tooltip && w.message == label,
        );
        final icon = find.descendant(
          of: caption,
          matching: find.byType(WindowsIcon),
        );
        BoxDecoration plate() {
          final paint = t.widget<DecoratedBox>(
            find.descendant(
              of: caption,
              matching: find.byKey(const ValueKey('caption-plate')),
            ),
          );
          return paint.decoration as BoxDecoration;
        }

        final center = t.getCenter(icon);
        expect(t.widget<WindowsIcon>(icon).size, 10);
        expect(t.widget<WindowsIcon>(icon).color, restInk);
        expect(plate().color, Colors.transparent);
        expect(plate().borderRadius, BorderRadius.zero);
        expect(plate().boxShadow, isNull);

        await mouse.moveTo(center);
        await t.pump();
        expect(plate().color, hover);
        expect(t.widget<WindowsIcon>(icon).color, activeInk);
        await mouse.down(center);
        await t.pump(const Duration(milliseconds: 120));
        expect(plate().color, press);
        expect(t.widget<WindowsIcon>(icon).color, activeInk);
        await mouse.cancel();
        await mouse.moveTo(away);
        await t.pump();
        expect(plate().color, Colors.transparent);
        expect(t.widget<WindowsIcon>(icon).color, restInk);
      }
      await mouse.removePointer();
    });
  }

  testWidgets(
    'rail focus follows real keyboard, then hover and wheel without losing selection',
    (t) async {
      final m = _MotionFixture();
      addTearDown(m.reads.close);
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = const Size(1144, 702);
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      await t.pumpWidget(Launcher(manager: m));
      await t.pumpAndSettle();
      final focus = FocusManager.instance;
      final rail = find.byKey(const ValueKey('navigation-expanded'));
      final label = find.descendant(of: rail, matching: find.text('应用设置'));
      final button = find.ancestor(of: label, matching: find.byType(Button));
      final ring = find.descendant(
        of: button,
        matching: find.byType(FocusBorder),
      );
      bool visible() => t.widget<FocusBorder>(ring).focused;
      final mouse = await t.createGesture(kind: ui.PointerDeviceKind.mouse);
      await mouse.addPointer(location: t.getCenter(button));
      await mouse.down(t.getCenter(button));
      await mouse.up();
      await t.pumpAndSettle();
      expect(visible(), isFalse);
      expect(focus.highlightMode, FocusHighlightMode.touch);
      final selection = find.byKey(
        const ValueKey('navigation-selection-track'),
      );
      expect(t.widget<FluentSelectionTrack>(selection).slot, 5);

      for (var i = 0; i < 42 && !visible(); i++) {
        await t.sendKeyEvent(LogicalKeyboardKey.tab);
        await t.pump();
      }
      expect(visible(), isTrue);
      expect(focus.highlightMode, FocusHighlightMode.traditional);
      final keyboardTarget = focus.primaryFocus;
      await mouse.moveBy(const Offset(2, 1));
      await t.pump();
      expect(visible(), isFalse);
      expect(focus.primaryFocus, keyboardTarget);

      await t.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
      await t.sendKeyEvent(LogicalKeyboardKey.tab);
      await t.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
      await t.pump();
      expect(focus.highlightMode, FocusHighlightMode.traditional);
      expect(focus.primaryFocus, isNot(keyboardTarget));
      final otherKeyboardTarget = focus.primaryFocus;
      t.binding.handlePointerEvent(
        PointerScrollEvent(
          position: t.getCenter(button),
          scrollDelta: const Offset(0, 25),
          kind: ui.PointerDeviceKind.mouse,
        ),
      );
      await t.pumpAndSettle();
      expect(focus.highlightMode, FocusHighlightMode.touch);
      expect(focus.primaryFocus, otherKeyboardTarget);
      expect(t.widget<FluentSelectionTrack>(selection).slot, 5);
      await mouse.removePointer();
      expect(t.takeException(), isNull);
    },
  );

  testWidgets('view mode hides the focus ring on a mouse click', (t) async {
    final m = _MotionFixture();
    addTearDown(m.reads.close);
    await t.pumpWidget(Launcher(manager: m));
    await t.pumpAndSettle();
    final list = find.byKey(const ValueKey('view-list'));
    final tile = find.byKey(const ValueKey('view-tiles'));
    final group = find.byKey(const ValueKey('instance-view-switch'));
    int highlighted() => t
        .elementList(
          find.descendant(of: group, matching: find.byType(FocusBorder)),
        )
        .where(
          (element) =>
              (element.widget as FocusBorder).focused &&
              FocusTheme.of(element).primaryBorder?.style != BorderStyle.none,
        )
        .length;
    Future<void> mouse(Finder f) async {
      await t.tapAt(t.getCenter(f), kind: ui.PointerDeviceKind.mouse);
      await t.pumpAndSettle();
    }

    Future<void> enterByTab() async {
      for (var attempt = 0; attempt < 30 && highlighted() == 0; attempt++) {
        await t.sendKeyEvent(LogicalKeyboardKey.tab);
        await t.pump();
      }
      expect(highlighted(), 1);
    }

    await mouse(tile);
    expect(highlighted(), 0);
    final tMode = t.widget<Button>(tile);
    expect(tMode.focusNode!.hasFocus, isTrue);
    await t.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await t.pumpAndSettle();
    expect(highlighted(), 1);
    expect(t.state<ShellState>(find.byType(Shell)).tiles, isFalse);
    await mouse(list);
    expect(highlighted(), 0, reason: 'mouse after keyboard releases the ring');
    await enterByTab();
    for (var attempt = 0; attempt < 3 && highlighted() != 0; attempt++) {
      await t.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
      await t.sendKeyEvent(LogicalKeyboardKey.tab);
      await t.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
      await t.pump();
    }
    expect(highlighted(), 0);
    expect(t.takeException(), isNull);
  });

  testWidgets(
    'row and tile retarget the same selection mechanism as the side rail',
    (t) async {
      final m = _MotionFixture();
      m.instances = [
        m.instances.first,
        {...m.instances.first, 'index': 1, 'title': 'motion-2'},
      ];
      addTearDown(m.reads.close);
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = const Size(1144, 702);
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      await t.pumpWidget(Launcher(manager: m));
      await t.pumpAndSettle();
      final byList = find.byKey(
        const ValueKey('instance-list-selection-track'),
      );
      final byTile = find.byKey(
        const ValueKey('instance-gallery-selection-track'),
      );
      final dock = find.byKey(const ValueKey('instance-inspector'));
      final a = find.byKey(const ValueKey('instance-row-0'));
      final b = find.byKey(const ValueKey('instance-row-1'));
      Future<void> click(Finder f) =>
          t.tapAt(t.getRect(f).center, kind: ui.PointerDeviceKind.mouse);

      await click(a);
      await t.pump();
      await t.pumpAndSettle();
      expect(
        t.widget<FluentSelectionTrack>(byList).duration,
        const Duration(milliseconds: MotionSpec.explorerSelect),
      );
      final left = t.getRect(dock).left;
      final y0 = t.getCenter(byList).dy;
      await click(b);
      await t.pump();
      expect(t.getCenter(byList).dy, closeTo(y0, 1));
      expect(t.getRect(dock).left, left);
      expect(
        find.descendant(of: dock, matching: find.text('motion-2')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: dock, matching: find.text('motion-instance')),
        findsNothing,
      );
      await t.pump(const Duration(milliseconds: 35));
      final mid = t.getCenter(byList).dy;
      expect(t.getSize(byList).height, greaterThan(28));
      expect(mid, inExclusiveRange(y0, t.getCenter(b).dy));
      await click(a);
      await t.pump();
      expect(t.getCenter(byList).dy, closeTo(mid, 1));
      await t.pumpAndSettle();
      expect(t.getCenter(byList).dy, closeTo(y0, 1));

      await click(find.byKey(const ValueKey('view-tiles')));
      await t.pumpAndSettle();
      expect(dock, findsNothing);
      final tileA = find.byKey(const ValueKey('tile-footer-0'));
      final tileB = find.byKey(const ValueKey('tile-footer-1'));
      final x0 = t.getCenter(byTile).dx;
      await click(tileB);
      await t.pump();
      expect(t.getCenter(byTile).dx, closeTo(x0, 1));
      await t.pump(const Duration(milliseconds: 35));
      final intermediate = t.getCenter(byTile).dx;
      expect(t.getSize(byTile).width, greaterThan(48));
      expect(intermediate, inExclusiveRange(x0, t.getCenter(tileB).dx));
      await click(tileA);
      await t.pump();
      expect(t.getCenter(byTile).dx, closeTo(intermediate, 1));
      await t.pumpAndSettle();
      expect(t.getCenter(byTile).dx, closeTo(x0, 1));
      expect(
        t.widget<FluentSelectionTrack>(byTile).duration,
        const Duration(milliseconds: MotionSpec.explorerSelect),
      );
      expect(t.takeException(), isNull);
    },
  );

  testWidgets('primary rail A to B to A retains a single painted marker', (
    t,
  ) async {
    final m = _MotionFixture();
    addTearDown(m.reads.close);
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(1144, 702);
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    final boundary = GlobalKey();
    await t.pumpWidget(
      RepaintBoundary(
        key: boundary,
        child: Launcher(manager: m),
      ),
    );
    await t.pumpAndSettle();
    final rail = find.byKey(const ValueKey('navigation-selection-track'));
    final original = t.element(rail), start = t.getCenter(rail).dy;
    Future<double> paintedMarker() async {
      final x = t.getRect(rail).left.round() + 1;
      final result = await t.runAsync(() async {
        final render =
            boundary.currentContext!.findRenderObject()!
                as RenderRepaintBoundary;
        final img = render.toImageSync();
        try {
          final rgba = (await img.toByteData(
            format: ui.ImageByteFormat.rawRgba,
          ))!;
          final hits = <int>[];
          for (var y = 42; y < 180; y++) {
            final i = 4 * (y * img.width + x);
            if (rgba.getUint8(i) > rgba.getUint8(i + 1) + 20 &&
                rgba.getUint8(i) > rgba.getUint8(i + 2) + 16) {
              hits.add(y);
            }
          }
          return hits;
        } finally {
          img.dispose();
        }
      });
      expect(result, isNotNull);
      expect(result!.length, inInclusiveRange(15, 54));
      expect(result.length, closeTo(t.getSize(rail).height, 2));
      expect(
        result.last - result.first,
        result.length - 1,
        reason: 'one continuous marker',
      );
      return (result.first + result.last) / 2 + .5;
    }

    expect(await paintedMarker(), closeTo(start, 1));
    await t.tap(find.text('引擎组件').first, kind: ui.PointerDeviceKind.mouse);
    await t.pump();
    await t.pump(const Duration(milliseconds: 16));
    final early = await paintedMarker();
    expect(early, inExclusiveRange(start, start + 36));
    await t.pump(const Duration(milliseconds: 48));
    final at64 = await paintedMarker();
    expect(
      t.getSize(rail).height,
      greaterThan(40),
      reason: 'front reaches the next item before the trailing edge moves',
    );
    expect(at64, inExclusiveRange(early, start + 36));
    await t.tap(find.text('模拟器').first, kind: ui.PointerDeviceKind.mouse);
    await t.pump();
    expect(identical(t.element(rail), original), isTrue);
    expect(await paintedMarker(), closeTo(at64, 1));
    await t.pump(const Duration(milliseconds: 32));
    final back = await paintedMarker();
    expect(back, inExclusiveRange(start, at64));
    await t.pumpAndSettle();
    expect(await paintedMarker(), closeTo(start, 1));
    expect(t.takeException(), isNull);
    final marker = [start, early, at64, back, start].join(' / ');
    // ignore: avoid_print
    print('Primary selection marker Y 0/16/64/reverse+32/end: $marker');
  });

  testWidgets('list and tile hover never flash darker than selected paint', (
    t,
  ) async {
    final m = _MotionFixture();
    m.instances = [
      m.instances.first,
      {...m.instances.first, 'index': 1, 'title': 'motion-2'},
    ];
    addTearDown(m.reads.close);
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(1144, 702);
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    final boundary = GlobalKey();
    await t.pumpWidget(
      RepaintBoundary(
        key: boundary,
        child: Launcher(manager: m),
      ),
    );
    await t.pumpAndSettle();
    final shell = t.state<ShellState>(find.byType(Shell));
    shell.redraw(() => shell.selection = 0);
    await t.pumpAndSettle();
    final mouse = await t.createGesture(kind: ui.PointerDeviceKind.mouse);
    await mouse.addPointer(location: const Offset(18, 44));
    addTearDown(mouse.removePointer);

    Future<int> sample(Offset where) async {
      final value = await t.runAsync(() async {
        final box =
            boundary.currentContext!.findRenderObject()
                as RenderRepaintBoundary;
        final image = box.toImageSync();
        try {
          final bytes = (await image.toByteData(
            format: ui.ImageByteFormat.rawRgba,
          ))!;
          return bytes.getUint8(
            (where.dy.floor() * image.width + where.dx.floor()) * 4,
          );
        } finally {
          image.dispose();
        }
      });
      return value!;
    }

    for (final tile in [false, true]) {
      if (tile) {
        final toolbar = find.byKey(const ValueKey('instance-view-switch'));
        final stableToolbar = t.getRect(toolbar);
        await t.tap(find.byKey(const ValueKey('view-tiles')));
        await t.pump();
        final footer = find.byKey(const ValueKey('tile-footer-1'));
        final entering = t.getRect(footer);
        await t.pump(const Duration(milliseconds: 16));
        final early = t.getRect(footer);
        await t.pump(const Duration(milliseconds: 32));
        final mid = t.getRect(footer);
        await t.pumpAndSettle();
        final end = t.getRect(footer);
        expect(t.getRect(toolbar), stableToolbar);
        expect(early.width, inExclusiveRange(entering.width, end.width));
        expect(mid.width, inExclusiveRange(early.width, end.width));
      }
      final zone = t.getRect(
        find.byKey(ValueKey(tile ? 'tile-footer-1' : 'instance-row-1')),
      );
      final point = Offset(zone.left + (tile ? 30 : 25), zone.bottom - 4);
      await mouse.moveTo(zone.center);
      await t.pump();
      for (final d in [18, 18, 25]) {
        await t.pump(Duration(milliseconds: d));
        expect(await sample(point), greaterThanOrEqualTo(238));
      }
      await mouse.moveTo(const Offset(18, 44));
      await t.pump();
      for (final d in [18, 18, 25]) {
        await t.pump(Duration(milliseconds: d));
        expect(await sample(point), greaterThanOrEqualTo(238));
      }
    }
    final stableToolbar = t.getRect(
      find.byKey(const ValueKey('instance-view-switch')),
    );
    await t.tap(find.byKey(const ValueKey('view-list')));
    await t.pump();
    final row = find.byKey(const ValueKey('instance-row-1'));
    final startTop = t.getTopLeft(row);
    await t.pumpAndSettle();
    expect(t.getTopLeft(row).dy, lessThan(startTop.dy));
    expect(
      t.getRect(find.byKey(const ValueKey('instance-view-switch'))),
      stableToolbar,
    );
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
  });
  for (final mode in ['dark', 'light']) {
    testWidgets('$mode: accent crosses the row gap and hover never covers it', (
      t,
    ) async {
      final m = _MotionFixture();
      m.instances = [
        {...m.instances.first, 'title': 'mas_0'},
        {...m.instances.first, 'index': 1, 'title': 'mas_1QA-216-2150'},
      ];
      m.uiPreferences.value = (
        theme: mode,
        languageChoice: 'zh-CN',
        language: 'zh-CN',
        systemLanguage: 'zh-CN',
      );
      addTearDown(m.reads.close);
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = const Size(1344, 770);
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      final boundary = GlobalKey();
      await t.pumpWidget(
        RepaintBoundary(
          key: boundary,
          child: Launcher(manager: m),
        ),
      );
      await t.pumpAndSettle();
      final shell = t.state<ShellState>(find.byType(Shell));
      final listA = find.byKey(const ValueKey('instance-row-0'));
      final listB = find.byKey(const ValueKey('instance-row-1'));
      final track = find.byKey(const ValueKey('instance-list-selection-track'));
      final mouse = await t.createGesture(kind: ui.PointerDeviceKind.mouse);
      await mouse.addPointer(location: const Offset(4, 4));
      addTearDown(mouse.removePointer);
      Offset spot(Finder row) => t.getCenter(row).translate(-175, 0);
      Future<void> click(Finder row) async {
        await mouse.moveTo(spot(row));
        await mouse.down(spot(row));
        await mouse.up();
        await t.pump();
      }

      await click(listA);
      await t.pumpAndSettle();
      final a = t.getRect(listA), b = t.getRect(listB);
      expect(b.center.dy - a.center.dy, 46);
      final res = mode == 'dark'
          ? const ResourceDictionary.dark()
          : const ResourceDictionary.light();
      final canvasOpaque = Color.alphaBlend(
        res.layerOnMicaBaseAltFillColorDefault,
        res.solidBackgroundFillColorBase,
      );
      final selectedShade =
          (Color.alphaBlend(res.subtleFillColorSecondary, canvasOpaque).r * 255)
              .round();
      final pressedShade =
          (Color.alphaBlend(res.subtleFillColorTertiary, canvasOpaque).r * 255)
              .round();
      final counts = <int>[];
      Future<void> sample(int ms) async {
        final marker = t.getRect(track);
        final sample = await t.runAsync(() async {
          final surface =
              boundary.currentContext!.findRenderObject()!
                  as RenderRepaintBoundary;
          final frame = surface.toImageSync();
          try {
            final data = (await frame.toByteData(
              format: ui.ImageByteFormat.rawRgba,
            ))!;
            final hits = <int>[];
            for (var y = a.top.floor(); y < b.bottom.ceil(); y++) {
              final i = 4 * (frame.width * y + marker.center.dx.floor());
              if (data.getUint8(i) > data.getUint8(i + 1) + 24 &&
                  data.getUint8(i) > data.getUint8(i + 2) + 24) {
                hits.add(y);
              }
            }
            int shade(Rect row) => data.getUint8(
              4 * (row.bottom.floor() - 6) * frame.width +
                  4 * (row.left.floor() + 58),
            );
            return (hits, shade(a), shade(b));
          } finally {
            frame.dispose();
          }
        });
        final (hits, shadeA, shadeB) = sample!;
        expect(hits.length, closeTo(marker.height, 2));
        expect(
          hits.last - hits.first + 1,
          hits.length,
          reason: 'never occluded by hover at $ms ms',
        );
        expect(hits.first, closeTo(marker.top, 1.5));
        if (ms == 0) {
          expect(
            shadeB,
            mode == 'dark'
                ? inInclusiveRange(pressedShade, selectedShade)
                : inInclusiveRange(selectedShade, pressedShade),
            reason: 'the new fill belongs to B on the first frame',
          );
        }
        if (ms >= MotionSpec.explorerSelect) {
          expect(shadeB, closeTo(selectedShade, 1));
        }
        if (ms >= 112) {
          expect(
            shadeA,
            mode == 'dark'
                ? lessThanOrEqualTo(selectedShade)
                : greaterThanOrEqualTo(selectedShade),
          );
        }
        counts.add(hits.length);
      }

      await mouse.moveTo(spot(listB));
      await t.pumpAndSettle();
      expect(shell.selection, 0);
      await click(listB);
      expect(shell.selection, 1);
      await sample(0);
      var elapsed = 0;
      for (final ms in [16, 38, 66, 96, 134, 162, 180]) {
        if (ms == 38) await mouse.moveTo(spot(listA));
        await t.pump(Duration(milliseconds: ms - elapsed));
        elapsed = ms;
        await sample(ms);
      }
      expect(counts[0], closeTo(18, 1));
      expect(counts[3], greaterThan(54));
      expect(counts.last, closeTo(18, 1));
      expect(t.getCenter(track).dy, closeTo(b.center.dy, 1));
      debugPrint(
        '$mode painted accent height at 0/16/38/66/96/134/162/180 ms: $counts',
      );
      await click(listA);
      await t.pump(const Duration(milliseconds: 48));
      final interrupted = t.getRect(track);
      await click(listB);
      expect(t.getRect(track), interrupted);
      await t.pump(const Duration(milliseconds: 16));
      expect(t.getSize(track).height, lessThan(interrupted.height));
      expect(shell.chosen, isNull);
      await t.pumpAndSettle();
      expect(shell.selection, 1);
      expect(t.takeException(), isNull);
    });
  }

  testWidgets('row and tile drags cancel, keyboard selects and Enter manages', (
    t,
  ) async {
    final m = _MotionFixture();
    m.instances = [
      m.instances.first,
      {...m.instances.first, 'index': 1, 'title': 'other'},
    ];
    addTearDown(m.reads.close);
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(1144, 702);
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    await t.pumpWidget(Launcher(manager: m));
    await t.pumpAndSettle();
    final shell = t.state<ShellState>(find.byType(Shell));
    final dock = find.byKey(const ValueKey('instance-inspector'));
    for (final tile in [false, true]) {
      if (tile) {
        await t.tap(find.byKey(const ValueKey('view-tiles')));
        await t.pumpAndSettle();
      }
      final item = find.byKey(
        ValueKey(tile ? 'tile-footer-1' : 'instance-row-1'),
      );
      final pos = t.getCenter(item).translate(0, tile ? -75 : 0);
      final existing = shell.selection;
      final mouse = await t.startGesture(pos, kind: ui.PointerDeviceKind.mouse);
      await t.pump(const Duration(milliseconds: 120));
      expect(shell.selection, existing);
      await mouse.moveBy(const Offset(24, 0));
      await mouse.up();
      await t.pumpAndSettle();
      expect(shell.selection, existing);
      final touch = await t.startGesture(pos);
      await t.pump(const Duration(milliseconds: 120));
      await touch.cancel();
      await t.pumpAndSettle();
      expect(shell.selection, existing);
      expect(dock, findsNothing);
      await t.tapAt(pos, kind: ui.PointerDeviceKind.mouse);
      await t.pump();
      expect(shell.selection, 1);
      await t.pumpAndSettle();
      await t.sendKeyEvent(
        tile ? LogicalKeyboardKey.arrowLeft : LogicalKeyboardKey.arrowUp,
      );
      await t.pump();
      expect(shell.selection, 0);
      await t.pumpAndSettle();
    }
    await t.sendKeyEvent(LogicalKeyboardKey.enter);
    await t.pumpAndSettle();
    expect(shell.chosen, 0);
    expect(t.takeException(), isNull);
  });
  testWidgets(
    'compact rail reverses from its measured width, view line hands off',
    (t) async {
      final m = _MotionFixture();
      addTearDown(m.reads.close);
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = const Size(1144, 702);
      addTearDown(t.view.resetDevicePixelRatio);
      addTearDown(t.view.resetPhysicalSize);
      await t.pumpWidget(Launcher(manager: m));
      await t.pumpAndSettle();
      final toggle = find.byKey(const ValueKey('navigation-toggle'));
      final track = find.byKey(const ValueKey('navigation-selection-track'));
      final wide = find.byKey(const ValueKey('navigation-expanded'));
      final mark = t.element(track);
      await t.tap(toggle);
      await t.pump();
      final widths = [t.getSize(wide).width];
      for (final step in [16, 16, 48]) {
        await t.pump(Duration(milliseconds: step));
        widths.add(t.getSize(wide).width);
        expect(widths.last, inExclusiveRange(48, widths[widths.length - 2]));
        expect(identical(t.element(track), mark), isTrue);
      }
      await t.tap(toggle);
      await t.pump();
      expect(t.getSize(wide).width, closeTo(widths.last, .1));
      expect(widths[1] - widths[2], greaterThan(widths[0] - widths[1]));
      await t.pump(const Duration(milliseconds: 32));
      expect(t.getSize(wide).width, greaterThan(widths.last));
      await t.pumpAndSettle();
      expect(t.getSize(wide).width, 204);
      final slider = find.byKey(const ValueKey('view-selection-track'));
      final resting = t.getRect(slider);
      await t.tap(find.byKey(const ValueKey('view-tiles')));
      await t.pump();
      final travel = [t.getRect(slider).width];
      for (final step in [16, 16, 48, 165]) {
        await t.pump(Duration(milliseconds: step));
        travel.add(t.getRect(slider).width);
      }
      await t.pumpAndSettle();
      expect(travel[2], greaterThan(resting.width + 12));
      expect(travel.last, closeTo(resting.width, .01));
      expect(t.getCenter(slider).dx, greaterThan(resting.center.dx));
      debugPrint(
        'rail widths 0/16/32/80 $widths, switch widths 0/16/32/80/245 $travel',
      );
      final shell = t.state<ShellState>(find.byType(Shell));
      shell.openInstance(0);
      await t.pumpAndSettle();
      final underline = find.byKey(const ValueKey('section-selection-track'));
      final before = t.getRect(underline);
      await t.tap(find.text('日志'));
      await t.pump();
      await t.pump();
      await t.pump(const Duration(milliseconds: 48));
      expect(t.getSize(underline).width, greaterThan(28));
      await t.pumpAndSettle();
      expect(
        t.getCenter(underline).dx,
        closeTo(t.getCenter(find.text('日志')).dx, 1),
      );
      expect(t.getCenter(underline).dx, greaterThan(before.center.dx));
      expect(t.takeException(), isNull);
    },
  );
}
