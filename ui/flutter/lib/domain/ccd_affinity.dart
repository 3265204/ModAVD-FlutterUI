import 'values.dart';

/// Linux exposes cache IDs and display labels. Only an ID, never a CPU
/// range copied from the UI, is sent to the backend.
typedef CCDGroup = ({int id, int cores, int logical, String cpus});

final class CCDSetting {
  const CCDSetting._(this.mode, this.groups);
  final String mode;
  final List<CCDGroup> groups;

  static CCDSetting? read(Json config) {
    final mode = config['ccd_affinity'];
    if (mode is! String || mode.isEmpty) return null;
    final seen = <int>{};
    final groups = <CCDGroup>[];
    for (final entry in rows(config['ccd_groups'])) {
      final id = entry['id'], cpus = entry['cpus'], cores = entry['cores'];
      final logical = entry['logical'] ?? cores;
      if (id is! int ||
          id < 0 ||
          id > 65535 ||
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
      groups.add((id: id, cores: cores, logical: logical, cpus: cpus));
    }
    if (groups.length < 2 && mode == 'off') return null;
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
      id > 65535 ||
      workers is! int ||
      workers <= 0 ||
      workers > 1024 ||
      mode != 'auto' && mode != '$id') {
    return null;
  }
  return (group: id, workers: workers);
}
