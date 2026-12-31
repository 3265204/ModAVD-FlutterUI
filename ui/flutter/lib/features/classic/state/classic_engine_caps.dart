import '../../../domain/values.dart';

/// Exact 1:1 port of `internal/ui/web/js/enginecaps.js` and host capability
/// helpers from `internal/ui/web/js/store.js`.
abstract final class ClassicEngineCaps {
  static Json? engineCapsOf(Json? inst) {
    final caps = inst?['engine_caps'];
    return caps is Json ? caps : null;
  }

  static bool can(Json? inst, String action) {
    final caps = engineCapsOf(inst);
    if (caps == null) return true;
    return switch (action) {
      'boot' => caps['boot'] == true,
      'resume' => caps['resume'] == true,
      'bridge' => caps['bridge'] == true,
      'store' => caps['play_store'] == true,
      'kernelsu' => caps['kernelsu'] == true,
      'gles' => caps['gles32'] == true,
      'appProxy' => caps['app_proxy'] == true,
      'appKeepalive' => caps['app_keepalive'] == true,
      'diagnostics' => caps['diagnostics'] == true,
      'compact' => obj(caps['disk'])['compact'] == true,
      'diskInfo' => obj(caps['disk'])['info'] == true,
      'keymap' =>
        caps['known'] != false &&
            (caps['keymap_manage'] ?? caps['keymap']) == true,
      'clone' => caps['clone'] == true,
      'change' => caps['known'] == true,
      _ => false,
    };
  }

  static bool declares(Json? inst, String field, [bool old = true]) {
    final caps = engineCapsOf(inst);
    if (caps != null && caps['known'] == true && caps.containsKey(field)) {
      final v = caps[field];
      if (v is bool) return v;
    }
    return old;
  }

  static bool canShowWindow(Json inst, {Json? info, Json? list}) {
    final arrangeSupported = list?['arrange_windows_supported'] == true;
    return declares(inst, 'window_show', arrangeSupported) &&
        (inst['window'] != false || info?['window_start'] != false);
  }

  static bool canCloseWindow(Json inst, {Json? list}) {
    final arrangeSupported = list?['arrange_windows_supported'] == true;
    return declares(inst, 'window_detach', arrangeSupported);
  }

  static bool hostCan(Json? info, Json? list, String name, [bool old = true]) {
    final rootCaps = obj(obj(info?['root'])['capabilities']);
    final listCaps = obj(list?['capabilities']);
    final caps = rootCaps.isNotEmpty ? rootCaps : listCaps;
    final val = caps[name];
    return val is bool ? val : old;
  }

  static bool canFetchComponents(Json? info, Json? list) {
    final manual = val(list?['manual_sdk_advice']).isNotEmpty ||
        val(obj(info?['root'])['manual_sdk_advice']).isNotEmpty;
    return !manual && hostCan(info, list, 'components_fetch');
  }

  static bool instanceArchiveOffered(Json? info, Json? list) {
    final root = obj(info?['root']);
    return (root['instance_archive_supported'] ??
            list?['instance_archive_supported']) ==
        true;
  }

  static bool previewEngines(Json? list) {
    if (list == null) return false;
    if (list['preview_engines'] == true) return true;
    final engines = list['engines'];
    return engines is List && engines.isNotEmpty;
  }

  static bool hasNextEngine(Json? list) {
    final engines = list?['engines'];
    return engines is List &&
        engines.any((e) => e is Map && e['kind'] == 'next');
  }

  static bool ksuOffered(Json? components) {
    final k = obj(components?['kernelsu']);
    return k['install_supported'] == true &&
        (k['ready'] == true || k['download_available'] == true);
  }

  static bool rootBlocked(Json? check) => check != null && check['ready'] == false;
}
