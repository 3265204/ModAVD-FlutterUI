import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../../../domain/values.dart';
import 'classic_engine_caps.dart';
import 'classic_store.dart';

/// Exact 1:1 port of `internal/ui/web/js/edits.js`.
class ClassicEditsStore extends ChangeNotifier {
  ClassicEditsStore(this.store);

  final ClassicStore store;

  static const Map<int, int> dpiOf = {1080: 280, 720: 240};
  static const List<String> sounds = ['always', 'window', 'off'];
  static const Map<String, int> _defaults = {
    'memory_mb': 6144,
    'cpu': 6,
    'fps': 60,
  };
  static const int maxLimitGb = 512;

  final Map<int, Map<String, Object?>> _all = {};
  final Set<int> _saving = {};
  final Map<int, Map<String, Map<String, Object?>>> _drafts = {};

  static bool validDimensions(String width, String height) {
    bool edge(String s) {
      if (!RegExp(r'^\d+$').hasMatch(s)) return false;
      final n = int.tryParse(s);
      return n != null && n >= 160 && n <= 4096 && n.isEven;
    }

    return edge(width) &&
        edge(height) &&
        int.parse(width) >= int.parse(height);
  }

  static int customDpi(Object? height) {
    final h = height is num
        ? height.toInt()
        : (int.tryParse(height?.toString() ?? '') ?? 900);
    return h <= 720 ? 240 : 280;
  }

  static int? defaultOf(Json? inst, String key) {
    final caps = ClassicEngineCaps.engineCapsOf(inst);
    final v = caps?['default_$key'];
    if (v is int && v > 0) return v;
    return _defaults[key];
  }

  static Object? saved(Json inst, String key) {
    final cfg = obj(inst['config']);
    switch (key) {
      case 'memory_mb':
      case 'cpu':
        final v = cfg[key];
        return (v is num && v > 0) ? v.toInt() : defaultOf(inst, key);
      case 'fps':
        if (cfg['fps_invalid'] == true) return null;
        final v = cfg['fps'];
        return (v is num && v > 0) ? v.toInt() : defaultOf(inst, key);
      case 'resolution':
        final r = cfg['resolution'];
        return r is int ? r : 1080;
      case 'width':
        final w = cfg['width'] is num ? (cfg['width'] as num).toInt() : 0;
        final h = cfg['height'] is num ? (cfg['height'] as num).toInt() : 0;
        final mx = math.max(w, h);
        return (mx > 0 ? mx : 1600).toString();
      case 'height':
        final w = cfg['width'] is num ? (cfg['width'] as num).toInt() : 0;
        final h = cfg['height'] is num ? (cfg['height'] as num).toInt() : 0;
        final mn = math.min(w, h);
        return (mn > 0 ? mn : 900).toString();
      case 'dpi':
        final ds = cfg['dpi_setting'];
        if (ds is int && ds > 0) return ds;
        final d = cfg['dpi'];
        if (d is int && d > 0) return d;
        final res = cfg['resolution'] is int ? cfg['resolution'] as int : 1080;
        return dpiOf[res];
      case 'orientation':
        final o = val(cfg['orientation']);
        return o.isNotEmpty ? o : 'landscape';
      case 'sound':
        final s = val(cfg['sound']);
        return sounds.contains(s) ? s : 'off';
      case 'ccd_affinity':
      case 'next_translator':
      case 'graphics_backend':
        return cfg[key];
      case 'next_installer':
        final installer = obj(inst['installer']);
        return cfg['next_installer'] == 'installerx' &&
                installer['failed'] != true &&
                installer['reason'] != 'module_disabled'
            ? 'installerx'
            : 'stock';
      case 'host_gpu':
        final g = val(cfg['host_gpu']);
        return g.isNotEmpty ? g : 'auto';
      case 'frame_generation':
      case 'super_resolution':
        final s = val(cfg[key]);
        return s.isNotEmpty ? s : 'off';
      case 'frame_multiplier':
        final fm = cfg['frame_multiplier'];
        return (fm is int && fm > 0) ? fm : 2;
      case 'device_profile':
        final dp = val(cfg['device_profile']);
        return dp.isNotEmpty ? dp : 'default';
      case 'soc_manufacturer':
      case 'soc_model':
      case 'gl_vendor':
      case 'gl_renderer':
        return val(cfg[key]);
      case 'data_limit':
        if (cfg['data_disk_mode'] == 'manual') {
          final gb = cfg['data_partition_gb'];
          return (gb is int && gb > 0) ? gb : 16;
        }
        return 'auto';
      default:
        return cfg[key] == true;
    }
  }

  Map<String, Object?> _own(int i) => _all[i] ?? const {};

  Object? valueOf(Json inst, String key) {
    final idx = inst['index'] as int;
    final mine = _own(idx);
    if (key == 'dpi' && valueOf(inst, 'resolution') == 0) {
      final mineDpi = mine['dpi'];
      if (mineDpi is int && mineDpi > 0) return mineDpi;
      final cfgDpi = obj(inst['config'])['dpi_setting'];
      if (cfgDpi is int && cfgDpi > 0) return cfgDpi;
      return customDpi(valueOf(inst, 'height'));
    }
    return mine.containsKey(key) ? mine[key] : saved(inst, key);
  }

  bool displayBad(Json inst) =>
      valueOf(inst, 'resolution') == 0 &&
      !validDimensions(
        val(valueOf(inst, 'width')),
        val(valueOf(inst, 'height')),
      );

  static bool changesDpi(
    Json inst,
    Object? dpi, [
    Object? resolution,
  ]) {
    final res = resolution ?? saved(inst, 'resolution');
    final baseline = res == 0
        ? (obj(inst['config'])['dpi_setting'] ?? 0)
        : saved(inst, 'dpi');
    return dpi != baseline;
  }

  bool _differs(Json inst, String key) {
    final idx = inst['index'] as int;
    final mine = _own(idx);
    if (!mine.containsKey(key)) return false;
    final value = mine[key];
    return key == 'dpi'
        ? changesDpi(inst, value, valueOf(inst, 'resolution'))
        : value != saved(inst, key);
  }

  List<String> changed(Json inst) {
    final idx = inst['index'] as int;
    return [
      for (final key in _own(idx).keys)
        if (_differs(inst, key)) key,
    ];
  }

  bool has(int i) => _all.containsKey(i);

  bool isSaving(int i) => _saving.contains(i);

  static int leastLimit(Json inst) {
    final actual = obj(inst['data_growth'])['actual_bytes'];
    if (actual is num && actual > 0) {
      return math.max(16, (actual / (1 << 30)).ceil());
    }
    final gb = obj(inst['config'])['data_partition_gb'];
    return math.max(16, gb is int && gb > 0 ? gb : 16);
  }

  static bool limitWaits(Json inst) =>
      inst['engine'] == 'next' &&
      (inst['running'] == true ||
          inst['status'] == 'starting' ||
          inst['busy'] == 'starting');

  bool limitBad(Json inst) {
    if (limitWaits(inst)) return false;
    final n = valueOf(inst, 'data_limit');
    if (n == 'auto' || n == saved(inst, 'data_limit')) return false;
    return !(n is int && n >= leastLimit(inst) && n <= maxLimitGb);
  }

  void change(Json inst, String key, Object? value) {
    final idx = inst['index'] as int;
    final mine = Map<String, Object?>.from(_own(idx))..[key] = value;
    if (key == 'resolution') {
      final prevRes = valueOf(inst, 'resolution');
      final usual = prevRes is int ? dpiOf[prevRes] : null;
      if (value != 0) {
        mine.remove('width');
        mine.remove('height');
      }
      if (value != 0 && value != saved(inst, 'resolution')) {
        mine['dpi'] = dpiOf[value];
      } else if (mine['dpi'] == usual || mine['dpi'] == 0) {
        mine.remove('dpi');
      }
      final fixed = obj(inst['config'])['dpi_setting'];
      final savedRes = saved(inst, 'resolution');
      if (value == 0 &&
          !mine.containsKey('dpi') &&
          fixed is int &&
          fixed > 0 &&
          savedRes is int &&
          fixed == dpiOf[savedRes]) {
        mine['dpi'] = 0;
      }
    }
    _all[idx] = mine;
    _prune(inst);
    notifyListeners();
  }

  void _prune(Json inst) {
    final idx = inst['index'] as int;
    if (_saving.contains(idx)) return;
    final mine = _all[idx];
    if (mine == null) return;
    mine.removeWhere((key, _) => !_differs(inst, key));
    if (mine.isEmpty) _all.remove(idx);
  }

  void discard(int i) {
    if (_all.remove(i) != null) notifyListeners();
  }

  void keepOnly(List<int> indexes) {
    _all.removeWhere((k, _) => !indexes.contains(k));
    _drafts.removeWhere((k, _) => !indexes.contains(k));
    for (final inst in store.instances) {
      if (_all.containsKey(inst['index'])) _prune(inst);
    }
  }

  Map<String, Object?> draftOf(int i, String page) =>
      _drafts[i]?[page] ?? const {};

  void keepDraft(int i, String page, Map<String, Object?> changes) {
    final perInst = _drafts.putIfAbsent(i, () => {});
    if (changes.isEmpty) {
      perInst.remove(page);
    } else {
      perInst[page] = Map<String, Object?>.from(changes);
    }
    notifyListeners();
  }

  Future<Json> patch(int i, Json body) async {
    final b = store.api!;
    final r = await b.patch('/instances/$i', body);
    final updated = r['instance'];
    if (updated is Json) {
      final list = store.manager.instances;
      final k = list.indexWhere((x) => x['index'] == i);
      if (k >= 0) {
        final nextList = List<Json>.from(list)..[k] = updated;
        store.manager.instances = nextList;
        store.manager.notifyChanged();
      }
    }
    notifyListeners();
    return r;
  }

  Json patchOf(Json inst) {
    final idx = inst['index'] as int;
    final body = <String, dynamic>{};
    for (final key in changed(inst)) {
      if (key == 'data_limit' && limitWaits(inst)) continue;
      body[key] = valueOf(inst, key);
    }
    if (valueOf(inst, 'resolution') == 0 &&
        (body.containsKey('resolution') ||
            body.containsKey('width') ||
            body.containsKey('height'))) {
      body.remove('resolution');
      body['width'] = int.parse(val(valueOf(inst, 'width')));
      body['height'] = int.parse(val(valueOf(inst, 'height')));
      if (body.containsKey('dpi')) {
        body['dpi'] = _own(idx)['dpi'];
      }
    } else if (body.containsKey('resolution')) {
      body['dpi'] = valueOf(inst, 'dpi');
    }
    if (body.containsKey('data_limit')) {
      final limit = body.remove('data_limit');
      if (limit == 'auto') {
        body['data_disk_auto'] = true;
      } else {
        body['data_partition_gb'] = limit;
      }
    }
    return body;
  }

  Future<Json?> save(Json inst) async {
    final idx = inst['index'] as int;
    if (displayBad(inst)) return null;
    final submitted = Map<String, Object?>.from(_own(idx));
    final sent = patchOf(inst);
    if (_saving.contains(idx) || sent.isEmpty) return null;
    _saving.add(idx);
    notifyListeners();
    try {
      final r = await patch(idx, sent);
      bool applied(String key) =>
          sent.containsKey(key) ||
          (key == 'resolution' && sent.containsKey('width'));
      final remaining = <String, Object?>{};
      _own(idx).forEach((key, value) {
        if (!applied(key) || submitted[key] != value) {
          remaining[key] = value;
        }
      });
      if (remaining.isEmpty) {
        _all.remove(idx);
      } else {
        _all[idx] = remaining;
      }
      return r;
    } finally {
      _saving.remove(idx);
      notifyListeners();
    }
  }
}
