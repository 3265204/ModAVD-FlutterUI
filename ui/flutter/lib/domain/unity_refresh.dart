import 'values.dart';

/// One optional snapshot from the active guest, independent of pending slider edits.
final class UnityRefreshReading {
  const UnityRefreshReading._(
    this.phase,
    this.hz,
    this.fps,
    this.baseline,
    this.trial,
    this.held,
  );
  final String phase;
  final double? hz;
  final double? fps;
  final double? baseline;
  final double? trial;
  final bool held;

  factory UnityRefreshReading.read(Json json) {
    final phase = json['phase'];
    if (phase is! String) throw const FormatException('phase');
    double? rate(String key) {
      final value = json[key];
      return value is int && value > 0 && value <= 550110 ? value / 1000 : null;
    }

    final hz = rate('panel_mhz');
    double? observation(String key) {
      final observed = rate(key);
      return observed != null && hz != null && observed <= hz * 1.1
          ? observed
          : null;
    }

    return UnityRefreshReading._(
      phase,
      hz,
      observation('task_mfps'),
      observation('baseline_mfps'),
      observation('trial_mfps'),
      json['held'] == true,
    );
  }
}
