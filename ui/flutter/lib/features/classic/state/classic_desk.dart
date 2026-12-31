import 'dart:convert';
import 'dart:math' as math;

import 'classic_grid.dart';

/// Exact 1:1 port of `internal/ui/web/js/desk.js`.
class ClassicDeskState {
  static const String draftId = 'draft';
  static const int defaultBase = ClassicGrid.defaultBase;

  String mode = 'auto';
  int base = defaultBase;
  Map<int, String> sizes = {};
  List<int> order = [];

  List<int> _ids = [];
  double _roomW = 1144;
  double _roomH = 646;
  bool _deck = false;
  List<Object> _extra = const [];
  ClassicAutoLayoutResult? _auto;

  String _askedKey = '';
  List<ClassicTile> _askedPlaces = const [];

  void Function(List<int> numbers)? onForgetOthers;
  void Function(Map<String, dynamic> layout)? onSaveLayout;

  void adopt(Map<String, dynamic> saved) {
    final m = saved['mode'];
    mode = (m == 'free' || m == 'list') ? m as String : 'auto';
    final b = saved['base'];
    base = (b is num && b >= 250 && b <= 320) ? b.round() : defaultBase;
    final rawSizes = saved['sizes'];
    final nextSizes = <int, String>{};
    if (rawSizes is Map) {
      rawSizes.forEach((k, v) {
        final idx = k is int ? k : int.tryParse(k.toString());
        if (idx != null && v is String && ClassicGrid.sizes.contains(v)) {
          nextSizes[idx] = v;
        }
      });
    }
    sizes = nextSizes;
    final rawOrder = saved['order'];
    order = rawOrder is List ? rawOrder.whereType<int>().toList() : <int>[];
    _ids = [];
    _auto = null;
  }

  List<int> sorted(List<int> numbers) {
    final placed = order.where((i) => numbers.contains(i)).toList();
    final rest = numbers.where((i) => !placed.contains(i)).toList()..sort();
    return [...placed, ...rest];
  }

  ClassicLayoutResult arrange(
    List<int> numbers,
    double width,
    double height, {
    bool apps = false,
    bool draft = false,
  }) {
    if (numbers.isNotEmpty &&
        (_ids.isEmpty || _ids.any((i) => !numbers.contains(i)))) {
      sizes = {
        for (final entry in sizes.entries)
          if (numbers.contains(entry.key)) entry.key: entry.value,
      };
      order = order.where((i) => numbers.contains(i)).toList();
      onForgetOthers?.call(numbers);
    }
    _ids = sorted(numbers);
    _roomW = width;
    _roomH = height;
    _deck = apps;
    _extra = draft ? const [draftId] : const [];
    _auto = null;
    if (draft && _ids.isEmpty) return _alone();
    return mode == 'auto' ? _automatic() : _lay(_ids);
  }

  ClassicLayoutResult _lay(List<int> curOrder) {
    if (mode == 'list') {
      return _below(ClassicGrid.listLayout(curOrder, _roomW), _roomW);
    }
    final allIds = <Object>[...curOrder, ..._extra];
    if (mode == 'free') {
      return ClassicGrid.layout(
        allIds,
        {for (final e in sizes.entries) e.key: e.value},
        _roomW,
        _roomH,
        base,
        _deck,
      );
    }
    return ClassicGrid.autoLayout(allIds, _roomW, _roomH, deck: _deck);
  }

  ClassicTile _draftForm(double x, double y, double w) => ClassicTile(
        id: draftId,
        size: 'M',
        x: x,
        y: y,
        w: w,
        h: 232,
        bar: false,
        deck: 0,
        foot: 98,
      );

  ClassicLayoutResult _alone() {
    final w = math.min(_roomW, 380.0);
    final tile = _draftForm(
      (_roomW - w) / 2,
      math.max(0.0, (_roomH - 232.0) * 0.42),
      w,
    );
    final total = tile.y + tile.h;
    return ClassicLayoutResult(
      tiles: [tile],
      total: total,
      scroll: total > _roomH + 1,
      cols: 1,
      rows: 1,
      colW: w,
      rowU: tile.h,
    );
  }

  ClassicLayoutResult _below(ClassicLayoutResult rows, double width) {
    if (_extra.isEmpty) return rows;
    final tile = _draftForm(
      0,
      rows.total + ClassicGrid.gap,
      math.min(width, 380.0),
    );
    return ClassicLayoutResult(
      tiles: [...rows.tiles, tile],
      total: tile.y + tile.h,
      scroll: tile.y + tile.h > _roomH + 1,
      cols: rows.cols,
      rows: rows.rows + 1,
      colW: rows.colW,
      rowU: rows.rowU,
    );
  }

  List<ClassicTile> placesFor(int i) {
    final rest = _ids.where((x) => x != i).toList();
    final key = jsonEncode([
      i,
      rest,
      [_roomW, _roomH],
      mode,
      base,
      {for (final e in sizes.entries) e.key.toString(): e.value},
      _deck,
      _extra,
    ]);
    if (key != _askedKey) {
      _askedKey = key;
      _askedPlaces = [
        for (var k = 0; k < _ids.length; k++)
          _lay([...rest]..insert(k, i))
              .tiles
              .firstWhere((x) => x.id == i),
      ];
    }
    return _askedPlaces;
  }

  void forget(int i) {
    sizes.remove(i);
    order = order.where((x) => x != i).toList();
    _ids = _ids.where((x) => x != i).toList();
    onForgetOthers?.call(List<int>.from(_ids));
  }

  ClassicAutoLayoutResult _automatic() =>
      _auto ??= ClassicGrid.autoLayout([..._ids, ..._extra], _roomW, _roomH, deck: _deck);

  String sizeOf(int i) {
    if (mode == 'list') return '';
    if (mode == 'free') return sizes[i] ?? 'M';
    return _automatic().sizes[i] ?? 'M';
  }

  String commonSize() {
    if (mode != 'free' || _ids.isEmpty) return '';
    final first = sizeOf(_ids.first);
    return _ids.every((i) => sizeOf(i) == first) ? first : '';
  }

  int placeOf(int i) => _ids.indexOf(i) + 1;

  Map<String, dynamic> toSavedJson() => {
        'mode': mode,
        'base': base,
        'sizes': {for (final e in sizes.entries) e.key.toString(): e.value},
        'order': List<int>.from(order),
      };

  void keep() {
    onSaveLayout?.call(toSavedJson());
  }

  void goFree() {
    if (mode == 'auto') {
      final a = _automatic();
      sizes = {
        for (final e in a.sizes.entries)
          if (e.key is int) e.key as int: e.value,
      };
      base = a.base;
    }
    mode = 'free';
  }

  void setMode(String nextMode) {
    if (nextMode == 'free' && sizes.isEmpty) {
      mode = 'auto';
      goFree();
    } else {
      mode = nextMode;
    }
  }

  void setSize(int i, String size) {
    goFree();
    sizes[i] = size;
  }

  void setAll(String size) {
    mode = 'free';
    base = defaultBase;
    sizes = {for (final i in _ids) i: size};
  }

  void moveTo(int i, int at) {
    final next = _ids.where((x) => x != i).toList();
    next.insert(at.clamp(0, next.length), i);
    order = _ids = next;
  }

  void Function() snapshot() {
    final wasMode = mode;
    final wasBase = base;
    final wasSizes = Map<int, String>.from(sizes);
    final wasOrder = List<int>.from(order);
    final shown = List<int>.from(_ids);
    return () {
      final late = _ids.any((i) => !shown.contains(i));
      mode = wasMode;
      base = wasBase;
      sizes = Map<int, String>.from(wasSizes);
      order = late ? List<int>.from(shown) : List<int>.from(wasOrder);
      _auto = null;
    };
  }
}
