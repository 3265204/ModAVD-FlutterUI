import 'package:flutter/animation.dart';

// Settings explicitly chooses FromLeft on its reverse Navigate, not the
// generic platform Back trigger. Both horizontal signs are symmetrical.
enum SettingsSceneRoute { forward, back, peer }

/// Windows Settings uses the in-box XAML Entrance/Slide storyboards.
/// Timings and splines are from WinUI ThemeTransitions and the version on
/// the reference machine. Distances are DIPs, like Flutter logical pixels.
abstract final class SettingsSceneMotion {
  static const handoffUs = 150000;
  static const endUs = 450000;
  static const _leave = Cubic(.7, 0, 1, .5);
  static const _enter = Cubic(.1, .9, .2, 1);

  static bool outgoingVisible(double micros) => micros < handoffUs;

  static double _departure(double micros) =>
      _leave.transform((micros / handoffUs).clamp(0.0, 1.0));

  static double arrivalRemaining(double micros) =>
      1 -
      _enter.transform(
        ((micros - handoffUs) / (endUs - handoffUs)).clamp(0.0, 1.0),
      );

  static Offset outgoing(SettingsSceneRoute route, double micros) =>
      switch (route) {
        SettingsSceneRoute.forward => Offset(-150 * _departure(micros), 0),
        SettingsSceneRoute.back => Offset(150 * _departure(micros), 0),
        SettingsSceneRoute.peer => Offset.zero,
      };

  static double outgoingOpacity(SettingsSceneRoute route, double micros) {
    if (!outgoingVisible(micros)) return 0;
    return route == SettingsSceneRoute.peer ? 1 - _departure(micros) : 1;
  }

  static Offset arriving(SettingsSceneRoute route) => switch (route) {
    SettingsSceneRoute.forward => const Offset(200, 0),
    SettingsSceneRoute.back => const Offset(-200, 0),
    SettingsSceneRoute.peer => const Offset(0, 140),
  };
}
