import 'values.dart';

const nextRefreshPresets = [
  15,
  30,
  60,
  75,
  90,
  100,
  120,
  144,
  165,
  180,
  200,
  240,
  280,
  300,
  360,
  480,
  500,
];

/// A range is opt-in. Older managers accept only the explicit choices, even
/// when the same field has intermediate values on newer engines.
final class ResourceLimit {
  ResourceLimit._(
    this.min,
    this.max,
    this.choices,
    this.ranged,
    this.preferred,
  );

  final int min, max, preferred;
  final List<int> choices;
  final bool ranged;

  bool accepts(int value) =>
      ranged ? value >= min && value <= max : choices.contains(value);
  int get divisions => ranged ? max - min : choices.length - 1;
  int indexOf(int value) => ranged ? value - min : choices.indexOf(value);
  int valueAt(int index) => ranged ? min + index : choices[index];

  factory ResourceLimit.read(
    Json cap,
    String field,
    List<int> legacy,
    int fallback, {
    bool discrete = false,
  }) {
    final lower = cap['min_$field'];
    final upper = cap['max_$field'];
    final preferred = cap['default_$field'];
    final offered = field == 'memory_mb'
        ? cap['memory_choices'] ?? cap['memory_choices_mb']
        : cap['${field}_choices'];
    final choices =
        (offered is List ? offered.whereType<int>() : legacy)
            .where((v) => v > 0)
            .toSet()
            .toList()
          ..sort();
    if (lower is int && upper is int && lower > 0 && upper >= lower) {
      choices.removeWhere((v) => v < lower || v > upper);
      if (discrete) {
        // An old server can advertise only a range. Keep the common presets
        // it can accept, without exposing arbitrary input.
        if (choices.isEmpty) {
          choices.add(
            preferred is int && preferred >= lower && preferred <= upper
                ? preferred
                : fallback.clamp(lower, upper),
          );
        }
      } else {
        return ResourceLimit._(
          lower,
          upper,
          List.unmodifiable(choices),
          true,
          preferred is int && preferred >= lower && preferred <= upper
              ? preferred
              : fallback.clamp(lower, upper),
        );
      }
    }
    if (field == 'memory_mb') {
      choices.removeWhere((v) => v < 1024 || v > 65536);
    }
    if (choices.isEmpty) choices.addAll(legacy);
    return ResourceLimit._(
      choices.first,
      choices.last,
      List.unmodifiable(choices),
      false,
      preferred is int && choices.contains(preferred)
          ? preferred
          : choices.contains(fallback)
          ? fallback
          : choices.last,
    );
  }
}

final class EngineResources {
  EngineResources._(this.cpu, this.memory, this.fps, {required this.next});
  final ResourceLimit cpu, memory, fps;
  final bool next;

  static const standardMax = 6;
  bool get hasExtendedCpu => next && cpu.max > standardMax;

  /// Presentation only. Keep the full capabilities for validation and saving.
  /// A discrete slider also keeps the exact-value editor in Advanced.
  ResourceLimit? get standardCpu {
    if (!hasExtendedCpu) return cpu;
    final options = [
      for (var n = 1; n <= standardMax; n++)
        if (cpu.accepts(n)) n,
    ];
    if (options.isEmpty) return null;
    return ResourceLimit.read({}, 'cpu', options, cpu.preferred);
  }

  bool get customizable => cpu.ranged || memory.ranged || fps.ranged;

  /// Classic is implicit on Windows. Other engines advertise their limits
  /// inline; the selected instance may supply a more specific set.
  factory EngineResources.read(Json info, String engine, {Json? instance}) {
    final root = obj(info['root']);
    final caps = [
      if (instance != null) obj(instance['engine_caps']),
      for (final row in [...rows(root['engines']), ...rows(info['engines'])])
        if (row['kind'] == engine || row['engine'] == engine)
          {...obj(row['engine_caps']), ...row},
    ];
    ResourceLimit limit(String field, List<int> legacy, int fallback) {
      final key = field == 'memory_mb' ? 'memory' : field;
      var cap = caps.firstWhere(
        (row) =>
            row['min_$field'] != null ||
            row['max_$field'] != null ||
            row['${key}_choices'] != null ||
            row['${key}_choices_mb'] != null,
        orElse: () => {},
      );
      if (engine != 'next') {
        // Keep Classic on its original discrete settings even if a mixed
        // server sends a newer range meant for a different engine.
        return ResourceLimit.read(
          field == 'memory_mb'
              ? {
                  'memory_choices':
                      cap['memory_choices'] ?? cap['memory_choices_mb'],
                  'default_memory_mb': cap['default_memory_mb'],
                }
              : {},
          field,
          legacy,
          fallback,
        );
      }
      if (field == 'fps') {
        cap = caps.firstWhere(
          (row) =>
              row['fps_choices'] is List &&
              (row['fps_choices'] as List).whereType<int>().any((v) => v > 0),
          orElse: () => cap,
        );
        // No capabilities at all: a legacy manager may know only 15/30/60.
        final hasRange = cap['min_fps'] is int && cap['max_fps'] is int;
        return ResourceLimit.read(
          cap,
          field,
          hasRange ? nextRefreshPresets : legacy,
          fallback,
          discrete: true,
        );
      }
      return ResourceLimit.read(cap, field, legacy, fallback);
    }

    return EngineResources._(
      limit('cpu', const [2, 4, 6], 6),
      limit(
        'memory_mb',
        engine == 'next'
            ? const [3072, 4096, 6144]
            : const [3072, 4096, 5120, 6144, 8192],
        6144,
      ),
      limit('fps', const [15, 30, 60], 60),
      next: engine == 'next',
    );
  }
}
