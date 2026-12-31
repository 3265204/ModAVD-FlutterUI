import 'dart:math' as math;

/// Exact 1:1 port of `internal/ui/web/js/grid.js` pure layout arithmetic.
abstract final class ClassicGrid {
  static const double gap = 14;
  static const double bar = 58;
  static const double footHeight = 98;
  static const double barMin = 50;
  static const double footMinHeight = 94;
  static const double wide = 400;
  static const List<String> sizes = ['S', 'M', 'L', 'X'];
  static const double pic = 9 / 16;
  static const Map<String, int> _cols = {'S': 1, 'M': 1, 'L': 2, 'X': 3};
  static const Map<String, int> _rows = {'S': 1, 'M': 2, 'L': 3, 'X': 4};
  static const double deckMax = 112;
  static const double deckMin = 44;
  static const double columnMax = 336;
  static const int defaultBase = 285;

  static const double stripGap = 10;
  static const double stripName = 26;
  static const double stripMin = 96;
  static const double stripMax = 260;
  static const double share = 0.24;
  static const double room = 620;

  static double _foot(double w) => w >= wide ? bar : footHeight;
  static double _footMin(double w) => w >= wide ? barMin : footMinHeight;
  static double colWidth(double width, int c) => (width - (c - 1) * gap) / c;
  static double _rowUnit(double w) => (w * pic + _foot(w) - gap) / 2;

  static int colsFor(double width, [num base = defaultBase]) {
    var c = math.max(1, ((width + gap) / (base + gap)).round());
    while (colWidth(width, c) > columnMax) {
      c++;
    }
    return c;
  }

  static ({int cols, int rows}) span(String size, int c, {bool deck = false}) {
    final cols = math.min(_cols[size] ?? 1, c);
    if (size == 'S') return (cols: cols, rows: 1);
    final rows = cols < (_cols[size] ?? 1)
        ? cols + 1
        : (_rows[size] ?? 2) + (size == 'X' && deck ? 1 : 0);
    return (cols: cols, rows: rows);
  }

  static ({List<_PackedItem> out, int totalRows}) _pack(
    List<Object> ids,
    Map<Object, String> sizeMap,
    int c,
    bool deck,
  ) {
    final taken = <List<bool>>[];
    final out = <_PackedItem>[];
    bool free(int r, int col, ({int cols, int rows}) s) {
      for (var y = r; y < r + s.rows; y++) {
        for (var x = col; x < col + s.cols; x++) {
          if (y < taken.length && x < taken[y].length && taken[y][x]) {
            return false;
          }
        }
      }
      return true;
    }

    var totalRows = 0;
    for (final id in ids) {
      final size = sizeMap[id] ?? 'M';
      final s = span(size, c, deck: deck);
      var r = 0;
      var col = 0;
      for (;; r++) {
        for (col = 0; col + s.cols <= c; col++) {
          if (free(r, col, s)) break;
        }
        if (col + s.cols <= c) break;
      }
      for (var y = r; y < r + s.rows; y++) {
        while (taken.length <= y) {
          taken.add(List<bool>.filled(c, false));
        }
        for (var x = col; x < col + s.cols; x++) {
          taken[y][x] = true;
        }
      }
      totalRows = math.max(totalRows, r + s.rows);
      out.add(_PackedItem(id: id, size: size, r: r, c: col, cols: s.cols, rows: s.rows));
    }
    return (out: out, totalRows: totalRows);
  }

  static ClassicLayoutResult layout(
    List<Object> ids,
    Map<Object, String> sizeMap,
    double width,
    double height, [
    num base = defaultBase,
    bool deck = false,
  ]) {
    final c = colsFor(width, base);
    final w = colWidth(width, c);
    final packed = _pack(ids, sizeMap, c, deck);
    final out = packed.out;
    final rCount = packed.totalRows;
    final u0 = _rowUnit(w);
    double tileWidth(_PackedItem o) => o.cols * w + (o.cols - 1) * gap;
    double tileHeight(_PackedItem o, double u) => o.rows * u + (o.rows - 1) * gap;
    bool isWide(_PackedItem o) => o.size != 'S' && tileWidth(o) >= wide;

    final exact = rCount > 0 ? (height - (rCount - 1) * gap) / rCount : u0;
    bool whole(_PackedItem o) {
      if (o.size == 'S') return exact >= u0 * 0.95;
      final p = tileWidth(o) * pic;
      return tileHeight(o, exact) - p >= _footMin(tileWidth(o)) ||
          (!deck && o.cols == 3 && tileHeight(o, exact) - bar >= p * 0.92);
    }

    final u = rCount > 0 && exact < u0 && out.every(whole) ? exact : u0;
    final tiles = <ClassicTile>[];
    for (final o in out) {
      final tw = tileWidth(o);
      final th = tileHeight(o, u);
      final rest = th - tw * pic;
      final barFlag = isWide(o);
      final apps = deck && barFlag && rest - bar >= deckMin ? rest - bar : 0.0;
      var footVal = o.size == 'S' ? th : rest - apps;
      if (footVal < _footMin(tw)) footVal = bar;
      tiles.add(
        ClassicTile(
          id: o.id,
          size: o.size,
          x: o.c * (w + gap),
          y: o.r * (u + gap),
          w: tw,
          h: th,
          bar: barFlag,
          deck: apps,
          foot: footVal,
        ),
      );
    }
    final total = rCount > 0 ? rCount * u + (rCount - 1) * gap : 0.0;
    return ClassicLayoutResult(
      tiles: tiles,
      total: total,
      scroll: total > height + 1,
      cols: c,
      rows: rCount,
      colW: w,
      rowU: u,
    );
  }

  static double _pictureArea(ClassicTile t) {
    final w = math.min(t.w, (t.h - t.foot - t.deck) / pic);
    return math.max(0.0, w) * math.max(0.0, w) * pic;
  }

  static double _area(List<ClassicTile> tiles) {
    var sum = 0.0;
    for (final t in tiles) {
      if (t.size != 'S') sum += _pictureArea(t);
    }
    return sum;
  }

  static ClassicAutoLayoutResult autoLayout(
    List<Object> ids,
    double width,
    double height, {
    bool deck = false,
  }) {
    final n = ids.length;
    ClassicLayoutResult? best;
    double bestScore = -1;

    if (n == 1) {
      final h = math.min(height, width * pic + bar);
      final w = math.max(math.min(420.0, width), math.min(width, (h - bar) / pic));
      final totalH = math.max(h, 190.0);
      best = ClassicLayoutResult(
        tiles: [
          ClassicTile(
            id: ids[0],
            size: 'M',
            x: (width - w) / 2,
            y: 0,
            w: w,
            h: totalH,
            bar: w >= wide,
            deck: 0,
            foot: _foot(w),
          ),
        ],
        total: totalH,
        scroll: totalH > height + 1,
        cols: 1,
        rows: 1,
        colW: w,
        rowU: _rowUnit(w),
      );
    } else {
      for (var c = 1; c <= 7; c++) {
        if (c > 1 && colWidth(width, c) < 190) break;
        final heads = <_AutoHead>[const _AutoHead.none()];
        for (final m in const [1, 2]) {
          if (m < c && m <= n) heads.add(_AutoHead.row(m));
        }
        for (var s = 2; s < c; s++) {
          for (var r = 1; r <= 3; r++) {
            if (1 + (c - s) * r <= n) heads.add(_AutoHead.hero(s, r));
          }
        }
        for (final head in heads) {
          final built = _buildAuto(ids, head, c, width, height, deck);
          if (built != null && (best == null || built.score > bestScore)) {
            best = built.result;
            bestScore = built.score;
          }
        }
      }
      final usual = layout(ids, const {}, width, height, defaultBase, deck);
      final usualFactor = usual.total > 0 ? math.min(1.0, height / usual.total) : 1.0;
      if (best == null ||
          _area(best.tiles) <= _area(usual.tiles) * usualFactor * 0.6) {
        best = usual;
      }
    }

    final base = best.colW.clamp(250.0, 320.0).round();
    final column = colWidth(width, colsFor(width, base)) + gap;
    final sizeMap = <Object, String>{};
    final outTiles = <ClassicTile>[];
    for (final t in best.tiles) {
      final cols = (t.w + gap) / column;
      final s = cols > 2.5
          ? 'X'
          : cols > 1.5
              ? 'L'
              : 'M';
      sizeMap[t.id] = s;
      outTiles.add(t.copyWith(size: s));
    }
    return ClassicAutoLayoutResult(
      tiles: outTiles,
      total: best.total,
      scroll: best.scroll,
      cols: best.cols,
      rows: best.rows,
      colW: best.colW,
      rowU: best.rowU,
      sizes: sizeMap,
      base: base,
    );
  }

  static ({ClassicLayoutResult result, double score})? _buildAuto(
    List<Object> ids,
    _AutoHead head,
    int c,
    double width,
    double height,
    bool deck,
  ) {
    final n = ids.length;
    final w = colWidth(width, c);
    final barM = w >= wide;
    final p = w * pic;
    final usual = p + _foot(w);
    final lowest = p + _footMin(w);
    final used = head.kind == 'row'
        ? head.m
        : head.kind == 'hero'
            ? 1 + (c - head.s) * head.r
            : 0;
    final left = n - used;
    final rows = (left / c).ceil();
    final gaps = math.max(0, rows - 1) * gap + (rows > 0 && used > 0 ? gap : 0.0);
    final bw = head.kind == 'row'
        ? colWidth(width, head.m)
        : head.kind == 'hero'
            ? head.s * w + (head.s - 1) * gap
            : 0.0;
    final bigPic = bw * pic;
    double side(double h) => (h - (head.r - 1) * gap) / head.r;

    var top = 0.0;
    var apps = 0.0;
    if (used > 0) {
      top = bigPic + _foot(bw);
      if (head.kind == 'hero' && deck) {
        final spare = head.r * usual + (head.r - 1) * gap - top;
        if (bw >= wide && spare >= 30) {
          apps = math.min(deckMax, math.max(deckMin, spare));
          top += apps;
        }
      }
    }

    final m = rows > 0
        ? math.min(usual, math.max(lowest, (height - top - gaps) / rows))
        : 0.0;
    var over = top + gaps + rows * m - height;
    void give(double d) {
      top -= d;
      over -= d;
    }

    if (over > 0 && apps > 0) {
      final d = apps - over >= deckMin ? over : apps;
      apps -= d;
      give(d);
    }
    if (over > 0 && used > 0) {
      give(math.min(over, _foot(bw) - _footMin(bw)));
    }
    if (over > 1) return null;
    if (head.kind == 'hero') {
      final rest = side(top) - p;
      if (rest < _footMin(w) || rest > _foot(w) + 20) return null;
    }
    final spare = height - top - gaps - rows * m;
    if (deck &&
        spare >= deckMin + 8 &&
        ((head.kind == 'none' && rows == 1 && barM) ||
            (head.kind == 'row' && bw >= wide))) {
      apps = math.min(deckMax, spare);
      if (head.kind == 'none') {
        // Recompute with m += apps
        final mWithApps = m + apps;
        return _finalizeAutoBuild(
          ids,
          head,
          c,
          w,
          bw,
          top,
          mWithApps,
          apps,
          used,
          rows,
          gaps,
          left,
          usual,
          height,
          side,
        );
      } else {
        top += apps;
      }
    }
    return _finalizeAutoBuild(
      ids,
      head,
      c,
      w,
      bw,
      top,
      m,
      apps,
      used,
      rows,
      gaps,
      left,
      usual,
      height,
      side,
    );
  }

  static ({ClassicLayoutResult result, double score}) _finalizeAutoBuild(
    List<Object> ids,
    _AutoHead head,
    int c,
    double w,
    double bw,
    double top,
    double m,
    double apps,
    int used,
    int rows,
    double gaps,
    int left,
    double usual,
    double height,
    double Function(double) side,
  ) {
    final bigCount = head.kind == 'row' ? head.m : head.kind == 'hero' ? 1 : 0;
    final tiles = <ClassicTile>[];
    for (var i = 0; i < ids.length; i++) {
      final id = ids[i];
      ClassicTile makeTile(double x, double y, double tw, double th, double d) {
        return ClassicTile(
          id: id,
          size: 'M',
          x: x,
          y: y,
          w: tw,
          h: th,
          bar: tw >= wide,
          deck: d,
          foot: th - tw * pic - d,
        );
      }

      if (i < bigCount) {
        tiles.add(makeTile(i * (bw + gap), 0, bw, top, apps));
      } else if (i < used) {
        final j = i - 1;
        final across = c - head.s;
        final sh = side(top);
        tiles.add(
          makeTile(
            (head.s + (j % across)) * (w + gap),
            (j ~/ across) * (sh + gap),
            w,
            sh,
            0,
          ),
        );
      } else {
        final j = i - used;
        tiles.add(
          makeTile(
            (j % c) * (w + gap),
            (used > 0 ? top + gap : 0.0) + (j ~/ c) * (m + gap),
            w,
            m,
            head.kind == 'none' ? apps : 0,
          ),
        );
      }
    }
    final total = top + gaps + rows * m;
    final hole = rows * c - left;
    final score = _area(tiles) *
        (0.55 + 0.45 * math.min(1.0, height > 0 ? total / height : 1.0)) *
        (apps > 0 ? 1.08 : 1.0) *
        (1.0 - (0.03 * hole) / c);
    return (
      result: ClassicLayoutResult(
        tiles: tiles,
        total: total,
        scroll: false,
        cols: c,
        rows: rows,
        colW: w,
        rowU: (usual - gap) / 2,
      ),
      score: score,
    );
  }

  static ClassicLayoutResult listLayout(List<Object> ids, double width) {
    const h = 62.0;
    const itemGap = 8.0;
    return ClassicLayoutResult(
      tiles: [
        for (var i = 0; i < ids.length; i++)
          ClassicTile(
            id: ids[i],
            size: 'R',
            x: 0,
            y: i * (h + itemGap),
            w: width,
            h: h,
            bar: false,
            deck: 0,
            foot: h,
          ),
      ],
      total: math.max(0.0, ids.length * (h + itemGap) - itemGap),
      scroll: false,
      cols: 1,
      rows: ids.length,
      colW: width,
      rowU: h,
    );
  }

  static ClassicFocusLayout focusLayout(
    List<Object> ids,
    Object id,
    double width,
    double height, [
    double ratio = 1 / pic,
  ]) {
    final rest = ids.where((x) => x != id).toList();
    final n = rest.length;

    ({double w, double h, double area}) mainBox(double w, double h) {
      final p = math.max(0.0, math.min(h - bar, w / ratio));
      return (
        w: math.max(p * ratio, math.min(w, room)),
        h: p + bar,
        area: p * p * ratio,
      );
    }

    ClassicFocusLayout answer(
      ({double w, double h, double area}) m,
      double x,
      double y,
      double sw,
      int cols,
      double left,
    ) {
      final sh = sw * pic + stripName;
      final tiles = <ClassicTile>[
        ClassicTile(
          id: id,
          size: 'F',
          x: left,
          y: 0,
          w: m.w,
          h: m.h,
          bar: true,
          deck: 0,
          foot: bar,
        ),
        for (var i = 0; i < rest.length; i++)
          ClassicTile(
            id: rest[i],
            size: 'T',
            x: x + (i % cols) * (sw + stripGap),
            y: y + (i ~/ cols) * (sh + stripGap),
            w: sw,
            h: sh,
            bar: false,
            deck: 0,
            foot: stripName,
          ),
      ];
      var total = height;
      for (final t in tiles) {
        total = math.max(total, t.y + t.h);
      }
      return ClassicFocusLayout(
        tiles: tiles,
        total: total,
        scroll: total > height + 1,
      );
    }

    if (n == 0) {
      final m = mainBox(width, height);
      return answer(m, 0, 0, stripMin, 1, (width - m.w) / 2);
    }

    ({
      ({double w, double h, double area}) m,
      double sw,
      int cols,
      double gaps,
      double score,
    })? best;

    for (var cols = 1; cols <= math.min(3, n); cols++) {
      final rows = (n / cols).ceil();
      final gaps = (cols - 1) * stripGap + gap;
      final most = math.min(200.0, (width * share) / cols);
      var sw = most;
      late ({double w, double h, double area}) m;
      for (var k = 0; k < 24; k++) {
        m = mainBox(width - cols * sw - gaps, height);
        sw = math.max(
          stripMin,
          math.min(most, ((m.h - (rows - 1) * stripGap) / rows - stripName) / pic),
        );
      }
      m = mainBox(width - cols * sw - gaps, height);
      if (m.w <= 0 || rows * (sw * pic + stripName) + (rows - 1) * stripGap > m.h + 0.5) {
        continue;
      }
      sw = math.max(
        sw,
        math.min(
          stripMax,
          math.min(
            (width - m.w - gaps) / cols,
            ((m.h - (rows - 1) * stripGap) / rows - stripName) / pic,
          ),
        ),
      );
      final score = m.area + 0.25 * n * sw * sw * pic;
      if (best == null || score > best.score) {
        best = (m: m, sw: sw, cols: cols, gaps: gaps, score: score);
      }
    }

    ({
      ({double w, double h, double area}) m,
      double sw,
      int cols,
    })? below;
    for (var rows = 1; rows <= n; rows++) {
      final cols = (n / rows).ceil();
      final sw = math.min(172.0, (width - (cols - 1) * stripGap) / cols);
      if (sw < math.min(stripMin, width)) continue;
      final high = rows * (sw * pic + stripName) + (rows - 1) * stripGap;
      final m = mainBox(width, height - high - gap);
      if (below == null || m.area > below.m.area) {
        below = (m: m, sw: sw, cols: cols);
      }
    }

    if (best == null || (below != null && below.m.area > best.m.area * 1.15)) {
      final b = below!;
      var m = b.m;
      if (m.h < bar + 120) {
        m = mainBox(width, math.max(height, bar + 120));
      }
      return answer(
        m,
        (width - b.cols * b.sw - (b.cols - 1) * stripGap) / 2,
        m.h + gap,
        b.sw,
        b.cols,
        (width - m.w) / 2,
      );
    }

    var m = best.m;
    final sw = best.sw;
    final cols = best.cols;
    final gaps = best.gaps;
    final spare = math.max(0.0, width - m.w - gaps - cols * sw);
    if (spare < m.w * 0.1) {
      m = (w: m.w + spare, h: m.h, area: m.area);
    }
    final left = math.max(0.0, width - m.w - gaps - cols * sw) / 2;
    return answer(m, left + m.w + gap, 0, sw, cols, left);
  }
}

class ClassicTile {
  const ClassicTile({
    required this.id,
    required this.size,
    required this.x,
    required this.y,
    required this.w,
    required this.h,
    required this.bar,
    required this.deck,
    required this.foot,
  });

  final Object id;
  final String size;
  final double x;
  final double y;
  final double w;
  final double h;
  final bool bar;
  final double deck;
  final double foot;

  bool get isDraft => id == 'draft';
  int? get instanceIndex => id is int ? id as int : null;

  ClassicTile copyWith({
    Object? id,
    String? size,
    double? x,
    double? y,
    double? w,
    double? h,
    bool? bar,
    double? deck,
    double? foot,
  }) =>
      ClassicTile(
        id: id ?? this.id,
        size: size ?? this.size,
        x: x ?? this.x,
        y: y ?? this.y,
        w: w ?? this.w,
        h: h ?? this.h,
        bar: bar ?? this.bar,
        deck: deck ?? this.deck,
        foot: foot ?? this.foot,
      );
}

class ClassicLayoutResult {
  const ClassicLayoutResult({
    required this.tiles,
    required this.total,
    required this.scroll,
    required this.cols,
    required this.rows,
    required this.colW,
    required this.rowU,
  });

  final List<ClassicTile> tiles;
  final double total;
  final bool scroll;
  final int cols;
  final int rows;
  final double colW;
  final double rowU;
}

class ClassicAutoLayoutResult extends ClassicLayoutResult {
  const ClassicAutoLayoutResult({
    required super.tiles,
    required super.total,
    required super.scroll,
    required super.cols,
    required super.rows,
    required super.colW,
    required super.rowU,
    required this.sizes,
    required this.base,
  });

  final Map<Object, String> sizes;
  final int base;
}

class ClassicFocusLayout {
  const ClassicFocusLayout({
    required this.tiles,
    required this.total,
    required this.scroll,
  });

  final List<ClassicTile> tiles;
  final double total;
  final bool scroll;
}

class _PackedItem {
  const _PackedItem({
    required this.id,
    required this.size,
    required this.r,
    required this.c,
    required this.cols,
    required this.rows,
  });

  final Object id;
  final String size;
  final int r;
  final int c;
  final int cols;
  final int rows;
}

class _AutoHead {
  const _AutoHead.none()
      : kind = 'none',
        m = 0,
        s = 0,
        r = 0;
  const _AutoHead.row(this.m)
      : kind = 'row',
        s = 0,
        r = 0;
  const _AutoHead.hero(this.s, this.r)
      : kind = 'hero',
        m = 0;

  final String kind;
  final int m;
  final int s;
  final int r;
}
