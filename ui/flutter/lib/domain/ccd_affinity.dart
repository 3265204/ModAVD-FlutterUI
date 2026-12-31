import 'values.dart';

/// The manager exposes host-local L3 groups. Only an ID, never a CPU
/// range copied from the UI, is sent to the backend.
typedef CCDGroup = ({
  int id,
  int cores,
  int logical,
  int cacheMiB,
  String cpus,
});

final class CCDSetting {
  const CCDSetting._(this.mode, this.groups);
  final String mode;
  final List<CCDGroup> groups;

  static CCDSetting? read(Json config) {
    final mode = config['ccd_affinity'];
    if (mode is! String ||
        !RegExp(r'^(auto|off|balanced|0|[1-9][0-9]?)$').hasMatch(mode) ||
        (int.tryParse(mode) ?? 0) > 63) {
      return null;
    }
    final seen = <int>{};
    final groups = <CCDGroup>[];
    final raw = config['ccd_groups'];
    final entries = rows(raw);
    if (raw is List && entries.length != raw.length) entries.clear();
    for (final entry in entries) {
      final id = entry['id'], cpus = entry['cpus'], cores = entry['cores'];
      final cache = entry['cache_mib'] ?? 0;
      final logical = entry['logical'] ?? cores;
      if (id is! int ||
          id < 0 ||
          id > 63 ||
          cache is! int ||
          cache < 0 ||
          cores is! int ||
          cores < 1 ||
          cores > 1024 ||
          logical is! int ||
          logical < cores ||
          logical > 1024 ||
          cpus is! String ||
          cpus.isEmpty ||
          !RegExp(r'^[0-9]+(?:[-,][0-9]+)*$').hasMatch(cpus) ||
          !seen.add(id)) {
        groups.clear();
        break;
      }
      groups.add((
        id: id,
        cores: cores,
        logical: logical,
        cacheMiB: cache,
        cpus: cpus,
      ));
    }
    if (groups.length < 2 && mode == 'auto') return null;
    return CCDSetting._(mode, List.unmodifiable(groups));
  }
}

typedef CCDStatus = ({int group, int workers});

CCDStatus? verifiedCCD(Object? value) {
  final record = obj(value);
  final id = record['active'],
      workers = record['workers'],
      mode = record['mode'];
  if (record['exceeds_capacity'] == true ||
      id is! int ||
      id < 0 ||
      id > 63 ||
      workers is! int ||
      workers <= 0 ||
      workers > 64 ||
      mode != 'balanced' && mode != '$id') {
    return null;
  }
  return (group: id, workers: workers);
}
