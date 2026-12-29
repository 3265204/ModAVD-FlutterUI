import 'instance_state.dart';
import 'host_display.dart';
import 'values.dart';

/// An index can be reused. Bind an edit to the session and instance the user saw.
final class InstanceTarget {
  InstanceTarget.capture(this.session, Json row)
    : index = row['index'] as int,
      _identity = _identityOf(row),
      _process = _processOf(row);
  final Object session;
  final int index;
  final Record _identity, _process;

  static Record _identityOf(Json row) => (
    row['index'],
    val(row['name']),
    val(row['title']),
    val(row['path']),
    val(row['engine'], 'classic'),
  );
  static Record _processOf(Json row) =>
      (row['pid'], row['started_at_ms'], row['started_at']);

  bool matches(Object current, Json? row, {bool sameProcess = false}) =>
      identical(current, session) &&
      row != null &&
      _identity == _identityOf(row) &&
      (!sameProcess || _process == _processOf(row));
}

/// Compare only fields being written: a refresh of boot progress or an
/// unrelated setting must not invalidate another in-progress edit.
bool settingsConflict(Json original, Json current, Iterable<String> changed) {
  Object? field(Json row, String name) {
    final config = obj(row['config']);
    return switch (name) {
      'title' || 'boss_key' => row[name],
      'language' || 'time_zone' => obj(row['regional'])[name],
      'dpi' => config['dpi_setting'],
      'smart_memory_optimization' => smartMemorySetting(row),
      'fps' => (config['fps'], config['fps_invalid'] == true),
      'host_frame_generation_backend' => (
        config['host_frame_generation_backend'],
        config['host_frame_generation_available'],
        config['host_frame_generation_backends'] is List
            ? (config['host_frame_generation_backends'] as List).contains('fsr')
            : false,
        config['host_frame_generation_backends'] is List &&
            (config['host_frame_generation_backends'] as List).contains('nvof'),
        config['host_frame_generation_backends'] is List
            ? (config['host_frame_generation_backends'] as List).contains(
                'xess',
              )
            : false,
        config['host_frame_generation_backends'] is List
            ? (config['host_frame_generation_backends'] as List).contains(
                'dlss',
              )
            : false,
      ),
      'host_super_resolution' => hostResolutionConflictValue(config),
      'host_frame_generation_multiplier' => hostMultiplierConflictValue(config),
      'host_frame_generation' => (
        config['host_frame_generation'],
        config['host_frame_generation_available'],
      ),
      'device_profile' => val(config['device_profile'], 'default'),
      'data_partition_gb' || 'data_disk_auto' => (
        config['data_disk_mode'],
        config['data_partition_gb'],
      ),
      _ => config[name],
    };
  }

  return changed.any((key) => field(original, key) != field(current, key));
}
