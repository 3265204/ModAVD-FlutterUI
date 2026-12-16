import 'values.dart';

/// RootInfo.engines embeds capabilities directly, while an InstanceInfo can
/// carry them in engine_caps. Never offer a value the selected engine omitted.
final class EngineMemory {
  EngineMemory._(this.choices, this.defaultMb);
  final List<int> choices;
  final int defaultMb;

  factory EngineMemory.read(Json info, String engine, {Json? instance}) {
    final rowsForEngine = [
      if (instance != null) obj(instance['engine_caps']),
      ...[
        ...rows(obj(info['root'])['engines']),
        ...rows(info['engines']),
      ].where((row) => row['kind'] == engine || row['engine'] == engine),
    ];
    for (final row in rowsForEngine) {
      final nested = obj(row['engine_caps']);
      final values =
          row['memory_choices'] ??
          nested['memory_choices'] ??
          nested['memory_choices_mb'];
      if (values is! List) continue;
      final choices =
          values
              .whereType<int>()
              .where((v) => v >= 1024 && v <= 65536)
              .toSet()
              .toList()
            ..sort();
      if (choices.isEmpty) continue;
      final preferred = row['default_memory_mb'] ?? nested['default_memory_mb'];
      return EngineMemory._(
        List.unmodifiable(choices),
        preferred is int && choices.contains(preferred)
            ? preferred
            : choices.contains(6144)
            ? 6144
            : choices.last,
      );
    }
    return EngineMemory._(
      engine == 'next'
          ? const [3072, 4096, 6144]
          : const [3072, 4096, 5120, 6144, 8192],
      6144,
    );
  }
}
