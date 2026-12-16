import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:modavd_fluent/motion_overlays.dart';
import 'package:modavd_fluent/motion_presence.dart';

const probe = ValueKey('motion-probe');
const surface = SizedBox(key: probe, width: 104, height: 70);
const step = Duration(milliseconds: 16);

void main() {
  for (final reduced in [false, true]) {
    testWidgets(
      'dialog: separate result and teardown, Escape, reduced=$reduced',
      (t) async {
        late BuildContext opener;
        var closes = 0;
        await t.pumpWidget(
          FluentApp(
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(disableAnimations: reduced),
              child: child!,
            ),
            home: Builder(
              builder: (context) {
                opener = context;
                return const SizedBox.expand();
              },
            ),
          ),
        );
        Future<int?> open() => showManagerDialog<int>(
          context: opener,
          onClosed: () => closes++,
          builder: (context) => Center(
            child: GestureDetector(
              onTap: () => Navigator.of(context).pop(1),
              child: const ColoredBox(color: Colors.white, child: surface),
            ),
          ),
        );
        final first = open();
        await t.pump();
        final target = find.byKey(probe);
        double y() => t.getCenter(target).dy;
        final samples = [y()];
        for (final ms in [16, 16, 65, 130]) {
          await t.pump(Duration(milliseconds: ms));
          samples.add(y());
        }
        expect(samples.last, closeTo(300, .01));
        if (reduced) {
          expect(samples.toSet(), hasLength(1));
        } else {
          expect(samples[0], greaterThan(samples[1]));
          expect(samples[1], greaterThan(samples[2]));
          expect(samples[2], greaterThan(samples[3]));
          expect(samples[3], greaterThan(samples.last));
        }
        debugPrint('Dialog y 0/16/32/97/227 reduced=$reduced: $samples');
        await t.tapAt(t.getCenter(target));
        await t.pump();
        expect(await first, 1);
        if (!reduced) {
          await t.pump(step);
          expect(closes, 0);
          expect(y(), greaterThan(samples.last));
        }
        await t.pumpAndSettle();
        expect(target, findsNothing);
        expect(closes, 1);

        final second = open();
        await t.pump();
        await t.pump(step);
        await t.pump(step);
        final before = y();
        await t.sendKeyEvent(LogicalKeyboardKey.escape);
        await t.pump();
        if (!reduced) expect(y(), closeTo(before, .01));
        await t.pumpAndSettle();
        expect(await second, isNull);
        expect(closes, 2);
        expect(target, findsNothing);
        expect(t.takeException(), isNull);
      },
    );
  }

  testWidgets('inline reversal retains layout, blocks input, then disposes', (
    t,
  ) async {
    final shown = ValueNotifier(false);
    addTearDown(shown.dispose);
    var actions = 0;
    await t.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Align(
          alignment: Alignment.topLeft,
          child: ValueListenableBuilder<bool>(
            valueListenable: shown,
            builder: (_, show, _) => MotionPresence(
              child: !show
                  ? null
                  : GestureDetector(
                      onTap: () => actions++,
                      behavior: HitTestBehavior.opaque,
                      child: surface,
                    ),
            ),
          ),
        ),
      ),
    );
    double height() => t.getSize(find.byType(MotionPresence)).height;
    expect(height(), 0);
    shown.value = true;
    await t.pump();
    await t.pump(const Duration(milliseconds: 80));
    final h = height();
    expect(h, inExclusiveRange(0, 70));
    shown.value = false;
    await t.pump();
    expect(height(), closeTo(h, .01));
    await t.tapAt(const Offset(3, 4));
    expect(actions, 0);
    await t.pump(step);
    final returning = height();
    expect(returning, lessThan(h));
    shown.value = true;
    await t.pump();
    expect(height(), closeTo(returning, .01));
    await t.pumpAndSettle();
    await t.tapAt(const Offset(3, 4));
    expect(actions, 1);
    shown.value = false;
    await t.pumpAndSettle();
    expect(find.byKey(probe), findsNothing);
    expect(height(), 0);
  });

  testWidgets(
    'command pressure settles without delaying activation or moving hit bounds',
    (t) async {
      var clicks = 0;
      await t.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: Center(
            child: CommandPressure(
              enabled: true,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => clicks++,
                child: surface,
              ),
            ),
          ),
        ),
      );
      final target = find.byKey(probe);
      double width() => t.getTopRight(target).dx - t.getTopLeft(target).dx;
      final origin = width();
      final down = await t.startGesture(
        t.getTopLeft(target) + const Offset(.5, .5),
      );
      await t.pump();
      await t.pump(step);
      final a = width();
      await t.pump(step);
      final b = width();
      await t.pumpAndSettle();
      final held = width();
      expect(held, lessThan(b));
      expect(b, lessThan(a));
      expect(a, lessThan(origin));
      expect(clicks, 0);
      await down.up();
      expect(clicks, 1);
      await t.pump();
      await t.pump(step);
      final releasing = width();
      await t.pump(step);
      final lifting = width();
      await t.pumpAndSettle();
      expect(releasing, greaterThan(held));
      expect(lifting, greaterThan(releasing));
      expect(width(), closeTo(origin, .01));
      debugPrint(
        'Pressure width 0/16/32/held/+16/+32/settled: $origin $a $b $held $releasing $lifting ${width()}',
      );
    },
  );
}
