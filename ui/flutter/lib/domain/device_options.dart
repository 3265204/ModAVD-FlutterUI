import 'values.dart';

final class DeviceOptions {
  DeviceOptions._(this.profileAvailable, this.profiles, this.hardware);

  // Older managers omit this capability. Do not infer it from a model ID.
  final Map<String, Map<String, String>>? hardware;

  final bool profileAvailable;
  final Map<String, String> profiles;

  static DeviceOptions? read(Json row) {
    final available = row['profile_available'];
    final devices = row['device_profiles'];
    if (available is! bool || devices is! List) return null;
    final profiles = <String, String>{};
    for (final item in rows(devices)) {
      final id = item['id'];
      final model = item['model'];
      final maker = item['manufacturer'];
      if (id is! String ||
          id.isEmpty ||
          id == 'default' ||
          model is! String ||
          model.trim().isEmpty ||
          maker is! String ||
          maker.trim().isEmpty) {
        continue;
      }
      final name = val(item['name']).trim();
      profiles[id] = name.isEmpty
          ? (model.startsWith('Pixel ') ? model : '$maker $model')
          : (name == model ? name : '$name ($model)');
    }
    final presets = row['hardware_presets'];
    final hardware = presets is Json
        ? <String, Map<String, String>>{
            for (final model in profiles.keys)
              if (presets[model] case final Json preset
                  when DeviceDraft.fields.every(
                    (key) =>
                        preset[key] is String && val(preset[key]).isNotEmpty,
                  ))
                model: {
                  for (final key in DeviceDraft.fields) key: val(preset[key]),
                },
          }
        : null;
    return DeviceOptions._(available, profiles, hardware);
  }
}

final class DeviceDraft {
  DeviceDraft.from(Json instance)
    : _profile = val(obj(instance['config'])['device_profile'], 'default'),
      _original = {
        for (final key in fields) key: val(obj(instance['config'])[key]),
      };

  static const fields = [
    'soc_manufacturer',
    'soc_model',
    'gl_vendor',
    'gl_renderer',
  ];
  final Map<String, String> _original;
  late final names = Map.of(_original);

  final String _profile;
  late String profile = _profile;

  Json get changes => {
    if (profile != _profile) 'device_profile': profile,
    for (final key in fields)
      if (names[key]!.trim() != _original[key]) key: names[key]!.trim(),
  };
}
