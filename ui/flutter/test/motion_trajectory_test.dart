import 'package:flutter/animation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:modavd_fluent/motion_trajectory.dart';
import 'package:modavd_fluent/pane_motion.dart';

void main() {
  test('both axes retain position and velocity through repeated redirects', () {
    SurfaceFlight flight(Offset origin, Offset velocity, Offset turn) =>
        SurfaceFlight(
          duration: const Duration(milliseconds: MotionSpec.peer),
          origin: origin,
          velocity: velocity,
          turn: turn,
          damping: .91,
          response: 5.65,
        );
    var current = flight(const Offset(0, 22), Offset.zero, Offset.zero);
    for (final (millis, turn) in [
      (16, const Offset(40, 0)),
      (32, const Offset(-30, 0)),
      (64, const Offset(0, -22)),
      (160, const Offset(0, 22)),
      (224, const Offset(0, -22)),
    ]) {
      final sample = current.at(millis / MotionSpec.peer);
      final redirected = flight(sample.point, sample.velocity, turn);
      expect((redirected.at(0).point - sample.point).distance, lessThan(.0001));
      expect(
        (redirected.at(0).velocity - sample.velocity).distance,
        lessThan(.0001),
      );
      current = redirected;
    }
    expect(current.at(1).point, Offset.zero);
    expect(current.at(1).velocity, Offset.zero);
  });

  test(
    'a brief reversal retains the analytic derivative and has no tail jump',
    () {
      final spring = MomentumSpring(
        from: (value: .37, velocity: 5.7),
        target: 0,
        duration: const Duration(milliseconds: 190),
      );
      for (final t in [.0005, .016, .032, .08, .15, .16, .175, .188]) {
        final measured =
            (spring.x(t + .000001) - spring.x(t - .000001)) / .000002;
        expect(spring.dx(t), closeTo(measured, .0001));
      }
      expect(spring.x(0), closeTo(.37, .0001));
      expect(spring.dx(0), closeTo(5.7, .0001));
      expect(spring.x(.18999), closeTo(0, .00001));
      expect(spring.dx(.19), 0);
      expect(spring.isDone(.19), isTrue);
    },
  );

  testWidgets(
    'panel receives physical speed on reversal rather than easing from rest',
    (t) async {
      final driver = AnimationController(vsync: t);
      addTearDown(driver.dispose);
      slidePanel(
        driver,
        open: true,
        duration: const Duration(milliseconds: 265),
      );
      await t.pump();
      await t.pump(const Duration(milliseconds: 16));
      final early = driver.value;
      await t.pump(const Duration(milliseconds: 16));
      expect(driver.value - early, greaterThan(early));
      final position = driver.value, speed = driver.velocity;
      expect(speed, greaterThan(0));
      slidePanel(
        driver,
        open: false,
        duration: const Duration(milliseconds: 185),
      );
      expect(driver.value, closeTo(position, .00001));
      expect(driver.velocity, closeTo(speed, .0001));
      await t.pump();
      await t.pump(const Duration(milliseconds: 40));
      expect(driver.velocity, lessThan(0));
      await t.pumpAndSettle();
      expect(driver.value, 0);
      expect(driver.isAnimating, isFalse);
      slidePanel(driver, open: true, duration: Duration.zero);
      expect(driver.value, 1);
      expect(driver.isAnimating, isFalse);
    },
  );
}
