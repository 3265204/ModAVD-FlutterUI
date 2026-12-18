import 'values.dart';

final class DeviceOptions {
  DeviceOptions._(this.profileAvailable, this.profiles);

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
    return DeviceOptions._(available, profiles);
  }
}

final class DeviceDraft {
  DeviceDraft.from(Json instance)
    : _profile = val(obj(instance['config'])['device_profile'], 'default');

  final String _profile;
  late String profile = _profile;

  Json get changes => {if (profile != _profile) 'device_profile': profile};
}
