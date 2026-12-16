import 'values.dart';

int? _count(Object? value) => value is int && value >= 0 ? value : null;

enum StorageCategory {
  instances('instances_bytes'),
  components('components_bytes'),
  cache('cache_bytes'),
  logs('logs_bytes'),
  other('other_bytes');

  const StorageCategory(this.key);
  final String key;
}

typedef InstanceUsage = ({int index, int? total, int? data, int? overlay});

/// /usage reports physical allocation. Free space can explicitly be unknown;
/// it is not a category of used space, and must not be inferred from the sum.
final class StorageReport {
  StorageReport.read(Json response)
    : total = _count(response['total_bytes']),
      free = _count(response['free_bytes']),
      unreadable = _count(response['unreadable']) ?? 0,
      skipped = _count(response['skipped_links']) ?? 0,
      categories = Map.unmodifiable({
        for (final group in StorageCategory.values)
          group: _count(response[group.key]),
      }),
      instances = List.unmodifiable([
        for (final row in rows(response['instances']))
          if (_count(row['index']) case final int index)
            (
              index: index,
              total: _count(row['total_bytes']),
              data: _count(row['data_bytes']),
              overlay: _count(row['overlay_bytes']),
            ),
      ]);

  final int? total, free;
  final int unreadable, skipped;
  final Map<StorageCategory, int?> categories;
  final List<InstanceUsage> instances;

  /// A fixed visual scale avoids a flex factor proportional to volume size.
  Map<StorageCategory, int> get distribution {
    final sum = categories.values.whereType<int>().fold<double>(
      0,
      (s, n) => s + n,
    );
    return {
      for (final entry in categories.entries)
        if (entry.value case final int n when n > 0)
          entry.key: (10000.0 * n / sum).ceil(),
    };
  }
}

enum CheckState {
  ready,
  failed,
  unchecked;

  static CheckState read(Object? value) => switch (value) {
    true => ready,
    false => failed,
    _ => unchecked,
  };
}

final class EngineCheck {
  EngineCheck.read(Json raw)
    : kind = raw['kind'] is String ? raw['kind'] : '',
      state = CheckState.read(raw['ready']),
      missing = List.unmodifiable(
        raw['missing'] is List
            ? (raw['missing'] as List).whereType<String>()
            : const <String>[],
      );
  final String kind;
  final CheckState state;
  final List<String> missing;
  bool get canInspect =>
      state == CheckState.failed && (kind == 'next' || kind == 'classic');
}

final class HostCheck {
  HostCheck.read(Json raw)
    : name = safe(val(raw['title'], val(raw['id']))),
      state = CheckState.read(raw['ok']),
      blocking = raw['blocking'] == true,
      detail = [
        for (final key in ['reason', 'advice'])
          if (raw[key] case final String message when message.isNotEmpty)
            safe(message),
      ].join('  ');
  final String name, detail;
  final CheckState state;
  final bool blocking;
}

/// The legacy root gate describes Classic only. Never copy it to Next or
/// reinterpret "could not check" as either success or failure.
final class DiagnosticReport {
  DiagnosticReport.read(Json response)
    : engines = _engines(response),
      checks = List.unmodifiable(rows(response['items']).map(HostCheck.read)),
      componentNames = Map.unmodifiable({
        for (final component in rows(response['components']))
          if (component['id'] case final String id)
            if (component['name'] case final String name when name.isNotEmpty)
              id: safe(name),
      });
  final List<EngineCheck> engines;
  final List<HostCheck> checks;
  final Map<String, String> componentNames;
  static List<EngineCheck> _engines(Json response) {
    final reports = rows(response['engine_checks']);
    if (reports.isNotEmpty) {
      return List.unmodifiable(reports.map(EngineCheck.read));
    }
    return List.unmodifiable([
      EngineCheck.read({'kind': 'classic', 'ready': response['ready']}),
    ]);
  }
}

/// A recent log can outlive its instance. Keep its original index and order;
/// never substitute a currently selected row or mark it for export.
List<int> recentDiagnosticIds(Json response) {
  final value = response['instances'];
  if (value is! List) return const [];
  return List.unmodifiable(value.whereType<int>().where((i) => i >= 0).toSet());
}
