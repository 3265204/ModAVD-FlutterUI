import 'values.dart';
import 'ccd_affinity.dart';

/// One optional snapshot from the active guest, independent of pending slider edits.
final class UnityRefreshReading {
  const UnityRefreshReading._(
    this.phase,
    this.hz,
    this.fps,
    this.baseline,
    this.trial,
    this.held,
    this.cpuVerified,
    this.swapVerified,
    this.onlineCPUs,
    this.ccdOverCapacity,
    this.ccdRequested,
    this.ccd,
  );
  final String phase;
  final double? hz;
  final double? fps;
  final double? baseline;
  final double? trial;
  final bool held;
  final bool? cpuVerified, swapVerified;
  final int? onlineCPUs;
  final bool ccdOverCapacity;
  final bool ccdRequested;
  final CCDStatus? ccd;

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
      json['cpu_extensions_verified'] is bool
          ? json['cpu_extensions_verified'] as bool
          : null,
      json['swap_guard_verified'] is bool
          ? json['swap_guard_verified'] as bool
          : null,
      switch (json['online_cpus']) {
        final int n when n > 0 && n <= 32 => n,
        _ => null,
      },
      obj(json['ccd'])['exceeds_capacity'] == true,
      json['ccd'] is Json,
      verifiedCCD(json['ccd']),
    );
  }
}
