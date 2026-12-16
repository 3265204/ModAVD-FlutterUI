import 'dart:ui' as ui;

import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:flutter_test/flutter_test.dart';
import 'package:modavd_fluent/settings_motion.dart';
import 'package:modavd_fluent/workspace_paint.dart';

import 'fixtures/windows_settings_samples.dart';
import 'package:modavd_fluent/pane_motion.dart';

void main() {
  test('native phases keep a discrete handoff and a 450ms runway', () {
    expect(SettingsSceneMotion.handoffUs, 150000);
    expect(SettingsSceneMotion.endUs, 450000);
    for (final route in SettingsSceneRoute.values) {
      expect(
        SettingsSceneMotion.outgoingOpacity(route, 149999),
        greaterThan(0),
      );
      expect(SettingsSceneMotion.outgoingOpacity(route, 150000), 0);
    }
    expect(
      SettingsSceneMotion.arriving(SettingsSceneRoute.forward),
      const Offset(200, 0),
    );
    expect(
      SettingsSceneMotion.arriving(SettingsSceneRoute.back),
      const Offset(-200, 0),
    );
    expect(
      SettingsSceneMotion.arriving(SettingsSceneRoute.peer),
      const Offset(0, 140),
    );
    expect(SettingsSceneMotion.arrivalRemaining(150000), 1);
    expect(SettingsSceneMotion.arrivalRemaining(450000), 0);
  });

  test(
    'recording keeps original sampled evidence for the native comparison',
    () {
      const paths = [
        SettingsMotionRecording.enter,
        SettingsMotionRecording.back,
        SettingsMotionRecording.sectionLater,
        SettingsMotionRecording.sectionEarlier,
      ];
      expect(paths.map((p) => p.duration.inMicroseconds), [
        218750,
        235740,
        235000,
        236330,
      ]);
      expect(paths.map((p) => p.frames.first.$2), [147, 147, 139, 140]);
      expect(paths.map((p) => p.frames[1].$2), [83, 82, 139, 76]);
      for (final p in paths) {
        final end = p.duration.inMicroseconds;
        expect(p.remaining(-.1), 1);
        expect(p.remaining(1.1), 0);
        for (var i = 1; i < p.frames.length; i++) {
          final (a, x) = p.frames[i - 1];
          final (b, y) = p.frames[i];
          expect(b, greaterThan(a));
          expect(
            p.remaining((a + b) / 2 / end),
            closeTo((x + y) / 2 / p.frames.first.$2, .000001),
          );
        }
      }
    },
  );

  testWidgets(
    'the staged swap really paints old pixels, not inactive controls',
    (t) async {
      final scene = ValueNotifier(0);
      addTearDown(scene.dispose);
      final probe = GlobalKey();
      var presses = 0;
      await t.pumpWidget(
        RepaintBoundary(
          key: probe,
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: MediaQuery(
              data: const MediaQueryData(size: Size(800, 600)),
              child: ValueListenableBuilder<int>(
                valueListenable: scene,
                builder: (_, stage, _) {
                  final newScene = stage > 0;
                  return MotionRegion(
                    role: MotionRole.workspace,
                    route: (
                      section: stage == 2 ? 1 : 0,
                      depth: stage == 1 ? 1 : 0,
                      identity: stage,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          key: ValueKey(newScene ? 'title-new' : 'title-old'),
                          height: 35,
                          width: 360,
                        ),
                        WorkspaceBody(
                          child: GestureDetector(
                            key: ValueKey(newScene ? 'body-new' : 'body-old'),
                            behavior: HitTestBehavior.opaque,
                            onTap: () => presses++,
                            child: ColoredBox(
                              color: Color(
                                stage == 2
                                    ? 0xff0000ff
                                    : newScene
                                    ? 0xffff0000
                                    : 0xff00ff00,
                              ),
                              child: const SizedBox(width: 360, height: 210),
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      );
      Future<({int r, int g, int b, int a})> sample(
        int x, [
        int y = 100,
      ]) async => (await t.runAsync(() async {
        final render =
            probe.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final image = render.toImageSync();
        try {
          final bytes = (await image.toByteData(
            format: ui.ImageByteFormat.rawRgba,
          ))!;
          final i = (y * image.width + x) * 4;
          return (
            r: bytes.getUint8(i),
            g: bytes.getUint8(i + 1),
            b: bytes.getUint8(i + 2),
            a: bytes.getUint8(i + 3),
          );
        } finally {
          image.dispose();
        }
      }))!;

      expect(await sample(32), (r: 0, g: 255, b: 0, a: 255));
      scene.value = 1;
      await t.pump();
      expect(find.byKey(const ValueKey('title-new')), findsOneWidget);
      expect(find.byKey(const ValueKey('body-old')), findsNothing);
      await t.pump(const Duration(milliseconds: 149));
      expect(await sample(32), (r: 0, g: 255, b: 0, a: 255));
      expect((await sample(245)).a, 0);
      await t.tapAt(const Offset(32, 100));
      expect(presses, 0);
      await t.pump(const Duration(milliseconds: 1));
      expect((await sample(32)).a, 0);
      expect(await sample(245), (r: 255, g: 0, b: 0, a: 255));
      await t.tapAt(const Offset(245, 100));
      expect(presses, 1);
      await t.pumpAndSettle();
      scene.value = 2;
      await t.pump();
      await t.pump(const Duration(milliseconds: 100));
      expect(
        (await sample(32)).a,
        closeTo(
          255 *
              SettingsSceneMotion.outgoingOpacity(
                SettingsSceneRoute.peer,
                100000,
              ),
          1,
        ),
      );
      await t.pump(const Duration(milliseconds: 49));
      final lastOld = await sample(32);
      expect(lastOld.a, inExclusiveRange(0, 255));
      expect(lastOld.b, 0);
      await t.pump(const Duration(milliseconds: 1));
      expect((await sample(32)).a, 0);
      expect(await sample(32, 190), (r: 0, g: 0, b: 255, a: 255));
      await t.pumpAndSettle();
    },
  );

  for (final direction in TextDirection.values) {
    testWidgets(
      'tab pixels hold then enter with the ordered sign ($direction)',
      (t) async {
        final rank = ValueNotifier(0);
        addTearDown(rank.dispose);
        final probe = GlobalKey();
        final sign = direction == TextDirection.ltr ? 1.0 : -1.0;
        await t.pumpWidget(
          RepaintBoundary(
            key: probe,
            child: Directionality(
              textDirection: direction,
              child: Center(
                child: SizedBox(
                  width: 640,
                  height: 100,
                  child: ValueListenableBuilder<int>(
                    valueListenable: rank,
                    builder: (_, current, _) => MotionRegion(
                      route: current,
                      role: MotionRole.tab,
                      child: Align(
                        child: ColoredBox(
                          key: ValueKey('body-$current'),
                          color: current == 0
                              ? const Color(0xffff0000)
                              : const Color(0xff0000ff),
                          child: const SizedBox(width: 220, height: 74),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        final baseline = t.getCenter(find.byKey(const ValueKey('body-0')));
        Future<int> colorAt(Offset p) async => (await t.runAsync(() async {
          final box =
              probe.currentContext!.findRenderObject()!
                  as RenderRepaintBoundary;
          final image = box.toImageSync();
          try {
            final rgba = (await image.toByteData(
              format: ui.ImageByteFormat.rawRgba,
            ))!;
            return rgba.getUint32(
              (p.dy.round() * image.width + p.dx.round()) * 4,
            );
          } finally {
            image.dispose();
          }
        }))!;

        final exit = find.byWidgetPredicate(
          (w) => w is CustomPaint && w.painter is WorkspaceExitPainter,
        );
        expect(await colorAt(baseline), 0xff0000ff);
        rank.value = 1;
        await t.pump();
        expect(await colorAt(baseline), 0xff0000ff);
        expect(exit, findsOneWidget);
        await t.pump(const Duration(milliseconds: 100));
        final leaving =
            (t.widget<CustomPaint>(exit).painter! as WorkspaceExitPainter);
        expect(leaving.dx * sign, lessThan(-25));
        expect(await colorAt(baseline.translate(-44 * sign, 0)), 0xff0000ff);
        await t.pump(const Duration(milliseconds: 50));
        final target = find.byKey(const ValueKey('body-1'));
        expect(exit, findsNothing);
        expect(t.getCenter(target), baseline.translate(200 * sign, 0));
        expect(await colorAt(baseline.translate(200 * sign, 0)), 0x0000ffff);
        await t.pump(const Duration(milliseconds: 16));
        expect(
          (t.getCenter(target).dx - baseline.dx) * sign,
          inExclusiveRange(95, 155),
        );
        await t.pumpAndSettle();
        expect(t.getCenter(target), baseline);

        rank.value = 0;
        await t.pump();
        await t.pump(const Duration(milliseconds: 150));
        expect(
          t.getCenter(find.byKey(const ValueKey('body-0'))),
          baseline.translate(-200 * sign, 0),
        );
        await t.pumpAndSettle();

        rank.value = 1;
        await t.pump();
        await t.pump(const Duration(milliseconds: 65));
        rank.value = 0;
        await t.pump();
        expect(exit, findsOneWidget);
        await t.pump(const Duration(milliseconds: 66));
        expect(exit, findsNothing);
        expect(await colorAt(baseline), 0xff0000ff);
      },
    );
  }

  testWidgets('actual Fluent section tabs work at minimum window width', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(480, 700));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final selected = ValueNotifier<int>(0);
    addTearDown(selected.dispose);
    await tester.pumpWidget(
      FluentApp(
        home: ScaffoldPage(
          content: ValueListenableBuilder<int>(
            valueListenable: selected,
            builder: (_, current, _) => Column(
              children: [
                FluentSectionTabs(
                  labels: const ['经典', 'Next'],
                  selected: current,
                  duration: const Duration(milliseconds: 175),
                  onChanged: (value) => selected.value = value,
                ),
                Text('body-$current'),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.text('body-1'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await tester.pumpAndSettle();
    expect(find.text('body-0'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets(
    'workspace moves one live body, reverses and obeys RTL and reduced motion',
    (t) async {
      const home = (section: 0, depth: 0, identity: 'home');
      const detail = (section: 0, depth: 1, identity: 'detail');
      const page = (section: 2, depth: 0, identity: 'storage');
      Color routeColor(WorkspaceLocation x) => switch (x.identity) {
        'detail' => Colors.red,
        'storage' => Colors.green,
        _ => Colors.blue,
      };
      Future<void> show(
        WorkspaceLocation destination, {
        bool rtl = false,
        bool reduce = false,
      }) => t.pumpWidget(
        MediaQuery(
          data: MediaQueryData(
            size: const Size(800, 600),
            disableAnimations: reduce,
          ),
          child: Directionality(
            textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
            child: MotionRegion(
              role: MotionRole.workspace,
              route: destination,
              child: Column(
                key: ValueKey(destination.identity),
                children: [
                  const SizedBox(key: ValueKey('title'), height: 30),
                  WorkspaceBody(
                    child: ColoredBox(
                      color: routeColor(destination),
                      child: const SizedBox(
                        key: ValueKey('live'),
                        width: 160,
                        height: 140,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      final title = find.byKey(const ValueKey('title'));
      final content = find.byKey(const ValueKey('live'));
      await show(home);
      final atRest = t.getTopLeft(content), fixedTitle = t.getTopLeft(title);
      final departing = find.byWidgetPredicate(
        (w) => w is CustomPaint && w.painter is WorkspaceExitPainter,
      );
      WorkspaceExitPainter exit() =>
          t.widget<CustomPaint>(departing).painter! as WorkspaceExitPainter;

      Future<void> expectTimeline(
        WorkspaceLocation route,
        SettingsSceneRoute mode,
      ) async {
        await show(route);
        expect(t.getTopLeft(title), fixedTitle);
        expect(find.byType(WorkspaceBody), findsOneWidget);
        expect(departing, findsOneWidget);
        expect(exit().dx, 0);
        expect(exit().opacity, 1);
        final fixedFrame = exit().frame;
        await t.pump(const Duration(milliseconds: 100));
        final reference = SettingsSceneMotion.outgoing(mode, 100000);
        expect(exit().dx, closeTo(reference.dx, .1));
        expect(
          exit().opacity,
          closeTo(SettingsSceneMotion.outgoingOpacity(mode, 100000), .001),
        );
        expect(exit().frame, same(fixedFrame));
        expect(
          t.getTopLeft(content),
          atRest,
          reason: 'Only the previous pixels move before handoff.',
        );
        await t.pump(const Duration(milliseconds: 49));
        expect(departing, findsOneWidget);
        await t.pump(const Duration(milliseconds: 1));
        expect(departing, findsNothing);
        expect(
          t.getTopLeft(content) - atRest,
          SettingsSceneMotion.arriving(mode),
        );
        for (final (t1, step) in [
          (166000, 16),
          (182000, 16),
          (300000, 118),
          (450000, 150),
        ]) {
          await t.pump(Duration(milliseconds: step));
          final actual = t.getTopLeft(content) - atRest;
          final expected =
              SettingsSceneMotion.arriving(mode) *
              SettingsSceneMotion.arrivalRemaining(t1.toDouble());
          expect((actual - expected).distance, lessThan(.13));
          expect(t.getTopLeft(title), fixedTitle);
        }
        expect(t.getTopLeft(content), atRest);
        expect(t.binding.transientCallbackCount, 0);
      }

      await expectTimeline(detail, SettingsSceneRoute.forward);
      await expectTimeline(home, SettingsSceneRoute.back);
      await expectTimeline(page, SettingsSceneRoute.peer);
      await expectTimeline(home, SettingsSceneRoute.peer);

      await show(detail);
      await t.pump(const Duration(milliseconds: 80));
      final retiring = exit().frame;
      final oldPaintOffset = exit().dx;
      await show(page);
      expect(exit().frame, same(retiring));
      expect(exit().dx, oldPaintOffset);
      await t.pump(const Duration(milliseconds: 70));
      expect(departing, findsNothing);
      expect(t.getTopLeft(content) - atRest, const Offset(0, 140));
      await t.pump(const Duration(milliseconds: 32));
      final before = t.getTopLeft(content);
      await show(home);
      expect(departing, findsNothing);
      expect(t.getTopLeft(content), before);
      await t.pumpAndSettle();

      await show(detail, rtl: true);
      await t.pump(const Duration(milliseconds: 150));
      expect(t.getTopLeft(content).dx, lessThan(atRest.dx));
      await t.pump(const Duration(milliseconds: 40));
      await show(detail, rtl: true, reduce: true);
      expect(t.getTopLeft(content), atRest);
      await show(home, rtl: true, reduce: true);
      expect(t.getTopLeft(content), atRest);
      expect(t.takeException(), isNull);
    },
  );
}
