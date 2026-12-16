import 'dart:math' as math;

import 'package:flutter/animation.dart';
import 'package:flutter/physics.dart';

/// A physical position and speed, in screen units and seconds. Keep both
/// when the user changes their mind; a fresh tween keeps only the position.
typedef MotionSample = ({double value, double velocity});

/// Finite, damped travel. Flutter supplies the analytic spring, including its
/// derivative. Blend the residual to zero only in the final fifth of the
/// budget, with zero slope at both joins. No last-frame snap or idle ticker.
final class MomentumSpring extends Simulation {
  MomentumSpring({
    required MotionSample from,
    required this.target,
    required Duration duration,
    double damping = .94,
    double response = 6.2,
  }) : assert(duration > Duration.zero),
       seconds = duration.inMicroseconds / Duration.microsecondsPerSecond {
    final omega = response / seconds;
    _spring = SpringSimulation(
      SpringDescription.withDampingRatio(
        mass: 1,
        stiffness: omega * omega,
        ratio: damping,
      ),
      from.value,
      target,
      from.velocity,
    );
  }

  final double seconds, target;
  late final SpringSimulation _spring;

  MotionSample sample(double time) {
    if (isDone(time)) return (value: target, velocity: 0.0);
    final t = math.max(time, 0.0);
    final x = _spring.x(t), v = _spring.dx(t);
    final tail = t / seconds * 5 - 4;
    if (tail <= 0) return (value: x, velocity: v);
    final weight = tail * tail * (3 - 2 * tail);
    final slope = 30 * tail * (1 - tail) / seconds;
    return (
      value: x + (target - x) * weight,
      velocity: v * (1 - weight) + (target - x) * slope,
    );
  }

  @override
  double x(double time) => sample(time).value;

  @override
  double dx(double time) => sample(time).velocity;

  @override
  bool isDone(double time) => time >= seconds;
}

/// The easing and time budget belong to an interaction, not a frame rate.
/// A short reversal has a shorter trip, not a discontinuous velocity.
void retargetMotion(
  AnimationController driver, {
  required double target,
  required Duration duration,
  double damping = .94,
  double response = 6.2,
}) {
  final distance = (driver.value - target).abs();
  if (duration == Duration.zero ||
      (distance < .00001 && driver.velocity.abs() < .001)) {
    driver.value = target;
    return;
  }
  final scale = .62 + .38 * math.sqrt(distance.clamp(0.0, 1.0));
  // Read velocity before animateWith disposes its current simulation.
  final from = (value: driver.value, velocity: driver.velocity);
  driver.animateWith(
    MomentumSpring(
      from: from,
      target: target,
      duration: duration * scale,
      damping: damping,
      response: response,
    ),
  );
}

/// Two independent axes share a clock. On a redirect we add a short, smooth
/// impulse in the new direction. It cannot change the initial position or
/// speed, and vanishes before the new surface rests.
final class SurfaceFlight {
  SurfaceFlight({
    required this.duration,
    required Offset origin,
    required Offset velocity,
    required this.turn,
    required double damping,
    required double response,
  }) {
    MomentumSpring axis(double x, double dx, double to) => MomentumSpring(
      from: (value: x, velocity: dx),
      target: to,
      duration: duration,
      damping: damping,
      response: response,
    );
    _x = axis(origin.dx, velocity.dx, 0);
    _y = axis(origin.dy, velocity.dy, 0);
    if (turn != Offset.zero) _lift = axis(0, 0, 1);
  }

  final Duration duration;
  final Offset turn;
  late final MomentumSpring _x, _y;
  MomentumSpring? _lift;

  ({Offset point, Offset velocity}) at(double fraction) {
    final seconds = fraction * _x.seconds;
    final x = _x.sample(seconds);
    final y = _y.sample(seconds);
    final change = _lift?.sample(seconds);
    final t = change?.value ?? 0;
    final v = change?.velocity ?? 0;
    return (
      point: Offset(x.value, y.value) + turn * (2.4 * t * (1 - t)),
      velocity: Offset(x.velocity, y.velocity) + turn * (2.4 * (1 - 2 * t) * v),
    );
  }
}
