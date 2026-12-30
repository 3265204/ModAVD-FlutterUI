import 'instance_state.dart';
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
    row['created_at'],
    val(row['engine'], 'classic'),
  );
  static Record _processOf(Json row) =>
      (row['pid'], row['started_at_ms'], row['started_at'], row['serial']);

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
      'resolution' ||
      'width' ||
      'height' => (config['resolution'], config['width'], config['height']),
      'dpi' => config['dpi_setting'],
      'smart_memory_optimization' => smartMemorySetting(row),
      'fps' => (config['fps'], config['fps_invalid'] == true),
      'device_profile' => val(config['device_profile'], 'default'),
      'host_gpu' => val(config['host_gpu'], 'auto'),
      'next_translator' => val(config['next_translator'], 'auto'),
      'frame_generation' => val(config['frame_generation'], 'off'),
      'super_resolution' => val(config['super_resolution'], 'off'),
      'data_partition_gb' || 'data_disk_auto' => (
        config['data_disk_mode'],
        config['data_partition_gb'],
      ),
      _ => config[name],
    };
  }

  return changed.any((key) => field(original, key) != field(current, key));
}

/// Preserve a CLI-provided resolution in the common editor. The form
/// compares the original value and submits only fields the user changed.
Map<String, String> resolutionChoices(Object? current) => {
  '720': '1280 × 720',
  '1080': '1920 × 1080',
  if (current is int && current > 0 && current != 720 && current != 1080)
    '$current': '${current}p',
};
