import 'dart:ui' as ui;

import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:flutter_test/flutter_test.dart';
import 'package:modavd_fluent/backend.dart';
import 'package:modavd_fluent/domain/instance_state.dart';
import 'package:modavd_fluent/main.dart';
import 'package:modavd_fluent/features/instances/instance_visuals.dart';
import '../tool/motion_preview.dart';

class _CountList extends MotionPreviewManager {
  _CountList() : super(probeFrames: false);
  int rowEvaluations = 0;

  @override
  InstanceActivity? activityFor(Json row, InstancePower value) {
    rowEvaluations++;
    return null;
  }
}

void main() {
  testWidgets('Inspector widths relayout without rebuilding table rows', (
    t,
  ) async {
    final m = _CountList();
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(1144, 702);
    addTearDown(t.view.resetDevicePixelRatio);
    addTearDown(t.view.resetPhysicalSize);
    await t.pumpWidget(Launcher(manager: m));
    await t.pumpAndSettle();
    final first = find.byKey(const ValueKey('instance-row-0'));
    final list = find.byKey(const ValueKey('instance-detail-list'));
    final dock = find.byKey(const ValueKey('instance-inspector'));
    final right = t.getRect(list).right;
    await t.tap(first);
    await t.pump();
    final afterSelection = m.rowEvaluations;
    for (var frame = 0; frame < 12; frame++) {
      await t.pump(const Duration(milliseconds: 16));
      expect(t.getRect(dock).left, closeTo(t.getRect(list).right, .001));
    }
    expect(t.getRect(list).right, closeTo(right - 242, .001));
    final work = m.rowEvaluations - afterSelection;
    debugPrint('Twelve dock ticks: row activity evaluations = $work');
    expect(work, 0);
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox.shrink());
  });

  for (final dark in [false, true]) {
    testWidgets('cold explorer background and first hover, dark=$dark', (
      t,
    ) async {
      final m = MotionPreviewManager(probeFrames: false);
      final seed = m.instances.first;
      m.instances = [
        for (var i = 0; i < 40; ++i)
          {...seed, 'index': i, 'title': 'Fixture $i'},
      ];
      await m.writeTheme(dark ? 'dark' : 'light');
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = const Size(1144, 702);
      addTearDown(t.view.resetDevicePixelRatio);
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(m.dispose);

      final boundary = GlobalKey();
      await t.pumpWidget(
        RepaintBoundary(
          key: boundary,
          child: Launcher(manager: m),
        ),
      );
      await t.pumpAndSettle();

      Finder byView(bool tiles) => find.byKey(
        ValueKey(tiles ? 'instance-tile-grid' : 'instance-detail-list'),
      );
      List<Positioned> inks(bool tiles) => t
          .widgetList<Positioned>(
            find.descendant(
              of: find.descendant(
                of: byView(tiles),
                matching: find.byType(InstanceHit),
              ),
              matching: find.byWidgetPredicate(
                (w) =>
                    w is Positioned &&
                    (tiles
                        ? w.left == 6 && w.right == 6 && w.height == 49
                        : w.left == 0 &&
                              w.right == 0 &&
                              w.top == 1 &&
                              w.bottom == 1),
              ),
            ),
          )
          .toList();
      int controllers(List<Positioned> list) => list
          .where(
            (ink) =>
                ink.child is AnimatedContainer ||
                ink.child is TweenAnimationBuilder<Color?>,
          )
          .length;

      final mouse = await t.createGesture(kind: ui.PointerDeviceKind.mouse);
      const away = Offset(18, 44);
      await mouse.addPointer(location: away);
      addTearDown(mouse.removePointer);

      Future<int> red(Offset point) async => (await t.runAsync(() async {
        final box =
            boundary.currentContext!.findRenderObject()!
                as RenderRepaintBoundary;
        final image = box.toImageSync();
        try {
          final pixels = (await image.toByteData(
            format: ui.ImageByteFormat.rawRgba,
          ))!;
          return pixels.getUint8(
            4 * (point.dy.floor() * image.width + point.dx.floor()),
          );
        } finally {
          image.dispose();
        }
      }))!;

      final cold = <int>[], drawn = <int>[];
      for (final tiles in [false, true]) {
        if (tiles) {
          await t.tap(find.byKey(const ValueKey('view-tiles')));
          await t.pumpAndSettle();
        }
        final fit = inks(tiles);
        expect(fit.length, greaterThan(2));
        drawn.add(fit.length);
        cold.add(controllers(fit));
        const sampleIndex = 1;
        final zone = t.getRect(
          find.byKey(
            ValueKey(
              tiles ? 'tile-footer-$sampleIndex' : 'instance-row-$sampleIndex',
            ),
          ),
        );
        final sample = Offset(zone.left + (tiles ? 30 : 25), zone.bottom - 4);
        final rest = await red(sample);
        await mouse.moveTo(zone.center);
        await t.pump();
        final first = await red(sample);
        await t.pump(const Duration(milliseconds: 16));
        final early = await red(sample);
        await t.pumpAndSettle();
        final end = await red(sample);
        await mouse.moveTo(away);
        await t.pump();
        await t.pumpAndSettle();
        expect(await red(sample), rest);
        debugPrint('dark=$dark tiles=$tiles red 0/16/rest: $first/$early/$end');
        expect(first, rest);
        expect(dark ? early - rest : rest - early, greaterThan(0));
        expect(dark ? end - early : early - end, greaterThan(0));
      }

      final grid = t.widget<GridView>(byView(true));
      grid.controller!.jumpTo(950);
      await t.pumpAndSettle();
      final scrolled = inks(true);
      expect(scrolled.length, greaterThan(2));
      drawn.add(scrolled.length);
      cold.add(controllers(scrolled));
      debugPrint(
        'drawn=$drawn / idle row and tile background controllers=$cold',
      );
      expect(cold, [0, 0, 0]);
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox.shrink());
    });
  }
}
