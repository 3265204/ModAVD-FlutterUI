import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../domain/display_size.dart';
import '../../../domain/values.dart';
import 'classic_card_look.dart';
import 'classic_grid.dart';
import 'classic_store.dart';

/// Shared focus/zoom controller (`internal/ui/web/js/zoom.js` + `display.js`).
class ClassicZoomController extends ChangeNotifier {
  ClassicZoomController({
    required this.store,
    required this.cardLook,
    Duration quietDuration = const Duration(milliseconds: 1000),
  }) : _quietDuration = quietDuration;

  final ClassicStore store;
  final ClassicCardLook cardLook;
  final Duration _quietDuration;

  static const double defaultRatio = 1 / ClassicGrid.pic; // 0.625 (5:8)

  int? _zoomed;
  int? _firstZoomed;
  double _savedScrollTop = 0;
  DateTime? _quietUntil;
  Timer? _quietTimer;
  final Map<int, double> _ratios = {};

  int? get zoomed => _zoomed;
  int? get firstZoomed => _firstZoomed;
  bool get isZoomed => _zoomed != null;
  double get savedScrollTop => _savedScrollTop;
  DateTime? get quietUntil => _quietUntil;

  bool isQuiet([DateTime? now]) {
    final q = _quietUntil;
    if (q == null) return false;
    return (now ?? DateTime.now()).isBefore(q);
  }

  /// Parses display aspect ratio from instance config (`display.js` `ratioOf`),
  /// with cached override from live frame/screenshot dimensions.
  double ratioOf(Json inst) {
    final idx = inst['index'];
    if (idx is int && _ratios.containsKey(idx)) {
      return _ratios[idx]!;
    }
    final cfg = obj(inst['config']);
    int? w;
    int? h;
    final res = cfg['resolution']?.toString() ?? '';
    final m = RegExp(r'^(\d+)x(\d+)$').firstMatch(res);
    if (m != null) {
      w = int.tryParse(m.group(1)!);
      h = int.tryParse(m.group(2)!);
    } else if (cfg['width'] != null || cfg['height'] != null) {
      final parsed = DisplaySize.fromConfig(cfg);
      w = parsed.width;
      h = parsed.height;
    }
    if (w != null && h != null && w > 0 && h > 0) {
      final orientation = cfg['orientation']?.toString() ?? 'portrait';
      final wide = w >= h ? w : h;
      final tall = w >= h ? h : w;
      final outW = orientation == 'landscape' ? wide : tall;
      final outH = orientation == 'landscape' ? tall : wide;
      return (outW / outH).clamp(0.3, 3.0);
    }
    return defaultRatio;
  }

  void setRatio(int index, double width, double height) {
    if (width <= 0 || height <= 0) return;
    final next = (width / height).clamp(0.3, 3.0);
    final prev = _ratios[index];
    if (prev != null && (prev - next).abs() < 0.001) return;
    _ratios[index] = next;
    notifyListeners();
  }

  void clearRatio(int index) {
    if (_ratios.remove(index) != null) {
      notifyListeners();
    }
  }

  bool canFocus(Json inst) {
    final v = cardLook.viewState(inst, store).key;
    return v != 'creating' && v != 'createfail' && v != 'error';
  }

  void zoomIn(
    int index, {
    double scrollTop = 0,
    bool recordFirst = true,
  }) {
    final inst = store.instanceByIndex(index);
    if (inst == null || !canFocus(inst)) return;
    if (_zoomed == null) {
      _savedScrollTop = scrollTop;
      if (recordFirst) _firstZoomed = index;
    } else if (_firstZoomed == null && recordFirst) {
      _firstZoomed = index;
    }
    if (_zoomed == index) return;
    _zoomed = index;
    notifyListeners();
  }

  void switchFocus(int index) {
    if (_zoomed == null) {
      zoomIn(index);
      return;
    }
    final inst = store.instanceByIndex(index);
    if (inst == null || !canFocus(inst)) return;
    if (_zoomed == index) return;
    _zoomed = index;
    notifyListeners();
  }

  double? zoomOut({bool quiet = true}) {
    if (_zoomed == null && _firstZoomed == null) return null;
    final restoreScroll = _savedScrollTop;
    _zoomed = null;
    _firstZoomed = null;
    if (quiet && _quietDuration > Duration.zero) {
      _quietUntil = DateTime.now().add(_quietDuration);
      _quietTimer?.cancel();
      _quietTimer = Timer(_quietDuration, () {
        _quietUntil = null;
        notifyListeners();
      });
    } else {
      _quietUntil = null;
      _quietTimer?.cancel();
      _quietTimer = null;
    }
    notifyListeners();
    return restoreScroll;
  }

  void syncWithStore() {
    final z = _zoomed;
    if (z == null) return;
    final inst = store.instanceByIndex(z);
    if (inst == null || !canFocus(inst)) {
      zoomOut(quiet: false);
    }
  }

  ClassicFocusLayout? focusLayout(
    List<int> orderedIds,
    double width,
    double height,
  ) {
    final z = _zoomed;
    if (z == null || !orderedIds.contains(z)) return null;
    final inst = store.instanceByIndex(z);
    final ratio = inst != null ? ratioOf(inst) : defaultRatio;
    return ClassicGrid.focusLayout(
      orderedIds.cast<Object>(),
      z,
      width,
      height,
      ratio,
    );
  }

  bool handleEscape() {
    if (_zoomed == null) return false;
    zoomOut(quiet: true);
    return true;
  }

  @override
  void dispose() {
    _quietTimer?.cancel();
    super.dispose();
  }
}
