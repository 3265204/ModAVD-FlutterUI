import 'values.dart';

enum PolicyLimit { open, limited, transient, unknown }

enum FrameCause {
  heat,
  waiting,
  conflict,
  power,
  policy,
  varying,
  preference,
  android,
  changing,
  unknown,
  stalled,
  plateau,
  workload,
  nearTarget,
}

final class ClockEvidence {
  const ClockEvidence(this.state, this.ratio, {this.virtual = false});
  final bool virtual;
  final PolicyLimit state;
  final int? ratio;

  factory ClockEvidence.read(Json row) {
    final state = PolicyLimit.values.firstWhere(
      (s) => s.name == row['state'],
      orElse: () => PolicyLimit.unknown,
    );
    final ratio = row['min_per_mille'];
    if (ratio is! int ||
        ratio < 1 ||
        ratio > 1000 ||
        state == PolicyLimit.unknown ||
        (state == PolicyLimit.open) != (ratio == 1000)) {
      return const ClockEvidence(PolicyLimit.unknown, null);
    }
    return ClockEvidence(state, ratio, virtual: row['virtual'] == true);
  }
}

final class HostActivity {
  const HostActivity._(
    this.faults,
    this.wait,
    this.low,
    this.median,
    this.count,
  );

  final int? faults, wait, low, median, count;

  factory HostActivity.read(Json row) {
    int? optional(String key, int min, int max) {
      final value = row[key];
      if (value == null) return null;
      if (value is! int || value < min || value > max) {
        throw FormatException(key);
      }
      return value;
    }

    final low = optional('busy_p10_mhz', 1, 100000);
    final median = optional('busy_median_mhz', 1, 100000);
    final count = optional('busy_samples', 10, 100000);
    if ((low == null) != (median == null) ||
        (low == null) != (count == null) ||
        (low != null && median != null && low > median)) {
      throw const FormatException('host clocks');
    }
    return HostActivity._(
      optional('major_faults', 0, 1 << 48),
      optional('wait_per_mille', 0, 1000),
      low,
      median,
      count,
    );
  }
}

/// Evidence from one continuous presentation window. A stored slider value
/// cannot replace the current panel or prove a game's internal target.
final class FrameDiagnosis {
  FrameDiagnosis._(
    this.panel,
    this.minRender,
    this.maxRender,
    this.guest,
    this.host,
    this.hostThermal,
    this.thermal,
    this.powerSaving,
    this.lowerPeak,
    this.present,
    this.p95,
    this.longGaps,
    this.shortGaps,
    this.excluded,
    this.kept,
    this.keptNs,
    this.plateau,
    this.activity,
    this.incomplete,
  );

  final int panel;
  final double? minRender, maxRender;
  final ClockEvidence guest, host;
  final String hostThermal;
  final int thermal;
  final bool powerSaving, lowerPeak;
  final double present, p95;
  final int longGaps, excluded, kept, keptNs;
  final int? plateau, shortGaps;
  final HostActivity activity;
  final bool incomplete;

  factory FrameDiagnosis.read(Json row) {
    int value(String key, int min, int max) {
      final v = row[key];
      if (v is! int || v < min || v > max) throw FormatException(key);
      return v;
    }

    final panel = (value('panel_mhz', 14900, 500100) / 1000).round();
    final duration = value('window_ms', 30000, 35000);
    final kept = value('kept_intervals', 0, 20000);
    final ns = value('kept_ns', 0, (duration + 250) * 1000000);
    final excluded = value('over_50ms', 0, 800);
    final long = value('over_100ms', 0, excluded);
    final present = value('present_mfps', 1, panel * 1100 + 600) / 1000;
    if ((ns == 0) != (kept == 0) ||
        ns > kept * 50000000 ||
        (present * duration / 1000 - kept - excluded - 1).abs() > 0.1) {
      throw const FormatException('timing totals');
    }
    double? render(String key) =>
        row[key] == null ? null : value(key, 1000, panel * 1000 + 600) / 1000;
    final lo = render('render_min_mhz'), hi = render('render_max_mhz');
    if ((lo == null) != (hi == null) || (lo != null && hi != null && lo > hi)) {
      throw const FormatException('render rate');
    }
    if (row['power_save'] is! bool ||
        row['lower_peak'] is! bool ||
        (row.containsKey('policy_incomplete') &&
            row['policy_incomplete'] is! bool)) {
      throw const FormatException('display policy');
    }
    final status = row['host_thermal'];
    return FrameDiagnosis._(
      panel,
      lo,
      hi,
      ClockEvidence.read(obj(row['guest'])),
      ClockEvidence.read(obj(row['host'])),
      status == 'observed' || status == 'unchanged'
          ? status as String
          : 'unknown',
      value('thermal', -1, 6),
      row['power_save'] as bool,
      row['lower_peak'] as bool,
      present,
      value('p95_us', 0, 36000000) / 1000,
      long,
      row['over_25_to_100ms'] == null
          ? null
          : value('over_25_to_100ms', 0, kept + excluded - long),
      excluded,
      kept,
      ns,
      row['plateau_fps'] == null
          ? null
          : value('plateau_fps', 15, (panel * 1.1).ceil()),
      HostActivity.read(obj(row['host_activity'])),
      row['policy_incomplete'] == true,
    );
  }

  double? get filtered => keptNs == 0 ? null : kept * 1000000000 / keptNs;

  // Only an illustrative battle score. Apply the strict inequality before
  // rounding. Never count a >50ms pause as a fast presentation.
  int boundary(int target) {
    if (target < 15 || target > panel) {
      throw RangeError.range(target, 15, panel);
    }
    final loss = target ~/ 5;
    return target - (loss > 10 ? loss : 10);
  }

  bool? below(int target) {
    final limit = boundary(target);
    return keptNs == 0 ? null : kept * 1000000000 < limit * keptNs;
  }

  FrameCause cause(int target) {
    boundary(target);
    if (hostThermal == 'observed' || thermal >= 2) return FrameCause.heat;
    if (powerSaving) return FrameCause.power;
    if (guest.state == PolicyLimit.limited ||
        host.state == PolicyLimit.limited) {
      return FrameCause.policy;
    }
    if (guest.state == PolicyLimit.transient ||
        host.state == PolicyLimit.transient) {
      return FrameCause.varying;
    }
    // Three display snapshots cannot explain delivery consistently above
    // their highest reading. Never stage a display change from a conflict.
    if (maxRender != null && present > maxRender! * 1.05 + 1) {
      return FrameCause.conflict;
    }
    if (present >= target * .95 && longGaps == 0) return FrameCause.nearTarget;
    if (maxRender == null || minRender == null || incomplete) {
      return FrameCause.unknown;
    }
    if (maxRender! + 1 < target) {
      if (lowerPeak) return FrameCause.preference;
      if (maxRender! - minRender! > 1) return FrameCause.changing;
      // If delivery is well below even the observed Android rate, a
      // display change alone cannot explain the shortfall.
      if (present >= maxRender! * .95) return FrameCause.android;
    }
    if (minRender! + 1 < target && maxRender! + 1 >= target) {
      return FrameCause.changing;
    }
    if (guest.state == PolicyLimit.unknown ||
        host.state == PolicyLimit.unknown ||
        thermal < 0 ||
        filtered == null) {
      return FrameCause.unknown;
    }
    // This is a troubleshooting threshold, not a clock limit.
    if ((activity.wait ?? 0) >= 100) return FrameCause.waiting;
    if (longGaps > 0 && filtered! >= target * .95) return FrameCause.stalled;
    if (plateau != null && plateau! < target * .95) return FrameCause.plateau;
    return FrameCause.workload;
  }

  // An explicitly chosen source cadence can suggest a divisor-compatible
  // *draft*. Never propose reducing refresh to hide a missed higher target.
  int? cadenceOption(int target) {
    if (cause(target) != FrameCause.nearTarget ||
        incomplete ||
        (activity.wait ?? 0) >= 100 ||
        plateau == null ||
        (plateau! - target).abs() > 2 ||
        (present - target).abs() > 2 ||
        panel % target == 0 ||
        panel ~/ target < 2 ||
        lowerPeak ||
        minRender == null ||
        minRender! + 1 < panel ||
        thermal != 0 ||
        guest.state != PolicyLimit.open ||
        host.state != PolicyLimit.open) {
      return null;
    }
    final hz = (panel ~/ target) * target;
    return hz >= 120 ? hz : null;
  }

  bool canFollow(int target) =>
      cause(target) == FrameCause.android &&
      filtered != null &&
      thermal == 0 &&
      (activity.wait ?? 0) < 100 &&
      !lowerPeak &&
      guest.state == PolicyLimit.open &&
      host.state == PolicyLimit.open;
}
