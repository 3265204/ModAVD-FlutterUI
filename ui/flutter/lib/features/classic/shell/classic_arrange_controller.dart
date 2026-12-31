import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../state/classic_desk.dart';
import '../state/classic_format.dart';
import '../state/classic_grid.dart';
import '../state/classic_notices.dart';
import '../state/classic_receipts.dart';
import '../state/classic_store.dart';
import '../state/classic_zoom_controller.dart';
import 'classic_context_menu.dart';

/// Drag-to-reorder, drag-to-resize, keyboard `+`/`-`, and `布局` menu controller
/// matching `internal/ui/web/js/arrange.js`.
class ClassicArrangeController extends ChangeNotifier {
  ClassicArrangeController({
    required this.store,
    required this.desk,
    required this.notices,
    required this.zoom,
    required TickerProvider vsync,
  }) : _vsync = vsync;

  final ClassicStore store;
  final ClassicDeskState desk;
  final ClassicNotices notices;
  final ClassicZoomController zoom;
  final TickerProvider _vsync;

  static const double startThreshold = 5.0;
  static const double nearerHysteresis = 12.0;
  static const double edgeZone = 48.0;
  static const double edgeScrollSpeed = 0.85; // px per ms

  bool _dragging = false;
  bool _dragStarted = false;
  bool _corner = false;
  int? _dragIndex;
  int? _pointerId;
  Offset _startGlobal = Offset.zero;
  Offset _curGlobal = Offset.zero;
  ClassicTile? _fromTile;
  String _was = '';
  VoidCallback? _snapshotBack;
  double _grabLeft = 0;
  double _grabBelow = 0;
  double _startScrollTop = 0;
  double _spareRight = double.infinity;

  Offset? _floatingPos;
  ScrollController? _scrollController;
  double _deskTopGlobal = 0;
  double _deskBottomGlobal = 0;
  double _takenNearEdge = 0;
  bool _edgeScrollFree = false;
  Ticker? _scrollTicker;
  Duration _lastTick = Duration.zero;
  double _scrollFrac = 0;

  bool get isDragging => _dragStarted;
  bool get isMoving => _dragStarted && !_corner;
  bool get isSizing => _dragStarted && _corner;
  int? get draggedId => (_dragStarted && !_corner) ? _dragIndex : null;
  int? get sizedId => (_dragStarted && _corner) ? _dragIndex : null;
  Offset? get floatingPos => _floatingPos;
  String? get activeSize => (_dragStarted && _corner && _dragIndex != null)
      ? desk.sizeOf(_dragIndex!)
      : null;

  String _nameOf(int i) =>
      ClassicFormat.label(store.instanceByIndex(i) ?? {'index': i});

  String _sizeLabel(AppLocalizations l10n, String s) => switch (s) {
        'S' => l10n.clSizeS,
        'M' => l10n.clSizeM,
        'L' => l10n.clSizeL,
        'X' => l10n.clSizeX,
        _ => s,
      };

  void _done(AppLocalizations l10n, String title, VoidCallback back) {
    desk.keep();
    store.manager.notifyChanged();
    notices.tell(
      l10n,
      tone: 'ok',
      icon: 'layout',
      slot: 'layout',
      title: title,
      acts: [
        ClassicReceiptAction(
          text: l10n.clActUndo,
          run: () {
            back();
            desk.keep();
            notifyListeners();
            store.manager.notifyChanged();
          },
        ),
      ],
    );
    notifyListeners();
  }

  void resizeCard(
    AppLocalizations l10n,
    int i,
    String size, {
    VoidCallback? onReveal,
  }) {
    zoom.zoomOut(quiet: false);
    final back = desk.snapshot();
    desk.setSize(i, size);
    _done(l10n, l10n.clLayoutSized(_nameOf(i), _sizeLabel(l10n, size)), back);
    onReveal?.call();
  }

  void resizeCards(
    AppLocalizations l10n,
    List<int> list,
    String size,
    bool all,
  ) {
    if (list.isEmpty) return;
    zoom.zoomOut(quiet: false);
    final back = desk.snapshot();
    for (final i in list) {
      desk.setSize(i, size);
    }
    final title = list.length == 1
        ? l10n.clLayoutSized(_nameOf(list.first), _sizeLabel(l10n, size))
        : all
            ? l10n.clLayoutAllSized(_sizeLabel(l10n, size))
            : l10n.clBatchSized(list.length, _sizeLabel(l10n, size));
    _done(l10n, title, back);
  }

  bool handleKeyResize(
    AppLocalizations l10n,
    int index,
    LogicalKeyboardKey key, {
    bool isOff = false,
  }) {
    if (isOff || _dragging || desk.mode == 'list') return false;
    final step = (key == LogicalKeyboardKey.equal ||
            key == LogicalKeyboardKey.add ||
            key == LogicalKeyboardKey.numpadAdd)
        ? 1
        : (key == LogicalKeyboardKey.minus ||
                key == LogicalKeyboardKey.numpadSubtract)
            ? -1
            : 0;
    if (step == 0) return false;
    final cur = desk.sizeOf(index);
    final at = ClassicGrid.sizes.indexOf(cur);
    if (at < 0) return false;
    final nextIdx = at + step;
    if (nextIdx < 0 || nextIdx >= ClassicGrid.sizes.length) return false;
    resizeCard(l10n, index, ClassicGrid.sizes[nextIdx]);
    return true;
  }

  void openLayoutMenu(
    BuildContext context,
    GlobalKey anchorKey,
    ClassicMenuController menuController,
  ) {
    final l10n = AppLocalizations.of(context);
    void pickMode(String mode) {
      final wasZoomed = zoom.isZoomed;
      zoom.zoomOut(quiet: false);
      desk.setMode(mode);
      desk.keep();
      if (!wasZoomed) {
        notifyListeners();
      }
      store.manager.notifyChanged();
    }

    ClassicMenuAction modeItem(
      String id,
      String icon,
      String label,
      String hint,
    ) =>
        ClassicMenuAction(
          label: label,
          icon: icon,
          hint: hint,
          checked: desk.mode == id,
          onTap: () => pickMode(id),
        );

    final common = desk.commonSize();
    menuController.open(
      anchorKey: anchorKey,
      entries: [
        modeItem('auto', 'layout', l10n.clLayoutAuto, l10n.clLayoutAutoNote),
        modeItem('free', 'expand', l10n.clLayoutFree, l10n.clLayoutFreeNote),
        modeItem('list', 'rows', l10n.clLayoutList, l10n.clLayoutListNote),
        const ClassicMenuSeparator(),
        ClassicMenuChoicesRow(
          label: l10n.clLayoutAll,
          choices: [
            for (final s in ClassicGrid.sizes)
              ClassicMenuChoice(
                label: _sizeLabel(l10n, s),
                checked: common == s,
                onTap: () {
                  final undo = desk.snapshot();
                  desk.setAll(s);
                  zoom.zoomOut(quiet: false);
                  _done(
                    l10n,
                    l10n.clLayoutAllSized(_sizeLabel(l10n, s)),
                    undo,
                  );
                },
              ),
          ],
        ),
      ],
    );
  }

  void beginPointer({
    required int index,
    required bool corner,
    required int pointerId,
    required Offset globalPos,
    required ClassicTile tile,
    required double spareRight,
    ScrollController? scrollController,
    double deskTopGlobal = 0,
    double deskBottomGlobal = 0,
  }) {
    if (_dragging) return;
    if (corner && desk.mode == 'list') return;
    _dragging = true;
    _dragStarted = false;
    _corner = corner;
    _dragIndex = index;
    _pointerId = pointerId;
    _startGlobal = globalPos;
    _curGlobal = globalPos;
    _fromTile = tile;
    _spareRight = spareRight;
    _scrollController = scrollController;
    _deskTopGlobal = deskTopGlobal;
    _deskBottomGlobal = deskBottomGlobal;
  }

  void updatePointer({
    required int pointerId,
    required Offset globalPos,
    required Offset gridOriginGlobal,
    required ClassicLayoutResult currentLayout,
  }) {
    if (!_dragging || pointerId != _pointerId) return;
    _curGlobal = globalPos;
    if (!_dragStarted) {
      if ((_curGlobal - _startGlobal).distance < startThreshold) return;
      _activateDrag(gridOriginGlobal);
    }
    if (_corner) {
      _followSize(currentLayout);
    } else {
      _followPlace(gridOriginGlobal);
    }
  }

  void _activateDrag(Offset gridOriginGlobal) {
    final i = _dragIndex!;
    final from = _fromTile!;
    _dragStarted = true;
    _snapshotBack = desk.snapshot();
    _was = _corner ? desk.sizeOf(i) : '${desk.placeOf(i)}';

    if (_corner) {
      desk.goFree();
      notifyListeners();
      return;
    }

    _grabLeft = _startGlobal.dx - gridOriginGlobal.dx - from.x;
    _grabBelow = from.y + from.h - (_startGlobal.dy - gridOriginGlobal.dy);
    _startScrollTop =
        (_scrollController != null && _scrollController!.hasClients)
            ? _scrollController!.offset
            : 0.0;
    _floatingPos = Offset(from.x, from.y);
    _takenNearEdge = _nearEdge(_startGlobal.dy);
    _edgeScrollFree = _takenNearEdge == 0;
    _startEdgeScrollTicker();
    notifyListeners();
  }

  double _nearEdge(double y) {
    if (_deskBottomGlobal <= _deskTopGlobal) return 0;
    if (y < _deskTopGlobal + edgeZone) return y - _deskTopGlobal - edgeZone;
    if (y > _deskBottomGlobal - edgeZone) {
      return y - _deskBottomGlobal + edgeZone;
    }
    return 0;
  }

  void _startEdgeScrollTicker() {
    _scrollTicker?.dispose();
    _lastTick = Duration.zero;
    _scrollFrac = 0;
    _scrollTicker = _vsync.createTicker((elapsed) {
      if (!_dragStarted || _corner) return;
      final sc = _scrollController;
      if (sc == null || !sc.hasClients) return;
      final ms = _lastTick == Duration.zero
          ? 0.0
          : math.min(50.0, (elapsed - _lastTick).inMicroseconds / 1000.0);
      _lastTick = elapsed;
      final near = _nearEdge(_curGlobal.dy);
      if (near == 0) _edgeScrollFree = true;
      if (near != 0 &&
          (_edgeScrollFree ||
              near * _takenNearEdge <= 0 ||
              near.abs() > _takenNearEdge.abs() + startThreshold)) {
        _scrollFrac +=
            (near.clamp(-edgeZone, edgeZone) / edgeZone) * edgeScrollSpeed * ms;
        final px = _scrollFrac.truncateToDouble();
        _scrollFrac -= px;
        if (px != 0) {
          final next = (sc.offset + px).clamp(0.0, sc.position.maxScrollExtent);
          if (next != sc.offset) sc.jumpTo(next);
        }
      }
    });
    unawaited(_scrollTicker!.start());
  }

  void _followSize(ClassicLayoutResult layout) {
    final i = _dragIndex!;
    final from = _fromTile!;
    final w = layout.colW;
    final u = layout.rowU;
    final need = 2.6 * (w + ClassicGrid.gap) - ClassicGrid.gap - from.w;
    final dx = _curGlobal.dx - _startGlobal.dx;
    final right = dx * (dx > 0 && _spareRight < need ? need / _spareRight : 1.0);
    final cols = (from.w + right + ClassicGrid.gap) / (w + ClassicGrid.gap);
    final rows =
        (from.h + (_curGlobal.dy - _startGlobal.dy) + ClassicGrid.gap) /
            (u + ClassicGrid.gap);
    final next = cols > 2.5
        ? 'X'
        : cols > 1.5
            ? 'L'
            : rows < 1.5
                ? 'S'
                : 'M';
    if (next != desk.sizeOf(i)) {
      desk.sizes[i] = next;
      notifyListeners();
    }
  }

  void _followPlace(Offset gridOriginGlobal) {
    final i = _dragIndex!;
    final from = _fromTile!;
    final x = _curGlobal.dx - gridOriginGlobal.dx;
    final y = _curGlobal.dy - gridOriginGlobal.dy;

    final places = desk.placesFor(i);
    if (places.isEmpty) return;

    double distTo(ClassicTile q) {
      final dx = math.max(q.x - x, math.max(0.0, x - q.x - q.w));
      final dy = math.max(q.y - y, math.max(0.0, y - q.y - q.h));
      return math.sqrt(dx * dx + dy * dy);
    }

    final dists = [for (final q in places) distTo(q)];
    final wasIdx = (int.tryParse(_was) ?? 1) - 1;
    final nowIdx = desk.placeOf(i) - 1;

    var minIdx = 0;
    for (var k = 1; k < dists.length; k++) {
      if (dists[k] < dists[minIdx]) minIdx = k;
    }

    int nextIdx;
    if (wasIdx >= 0 && wasIdx < dists.length && dists[wasIdx] == 0) {
      nextIdx = wasIdx;
    } else if (nowIdx >= 0 && nowIdx < dists.length && dists[nowIdx] == 0) {
      nextIdx = nowIdx;
    } else {
      nextIdx = minIdx;
    }

    if (nextIdx != nowIdx &&
        nowIdx >= 0 &&
        (nextIdx == wasIdx ||
            dists[nextIdx] < dists[nowIdx] - nearerHysteresis)) {
      desk.moveTo(i, nextIdx);
    }

    _floatingPos = Offset(
      x - math.min(_grabLeft, from.w - 20.0),
      y - from.h + _grabBelow,
    );
    notifyListeners();
  }

  void finishPointer(
    int pointerId, {
    required bool commit,
    required AppLocalizations l10n,
  }) {
    if (!_dragging || pointerId != _pointerId) return;
    _endDrag(commit: commit, l10n: l10n);
  }

  void cancelDrag() {
    if (!_dragging) return;
    _endDrag(commit: false);
  }

  void _endDrag({required bool commit, AppLocalizations? l10n}) {
    final wasStarted = _dragStarted;
    final corner = _corner;
    final i = _dragIndex;
    final was = _was;
    final back = _snapshotBack;
    final scrollTop = _startScrollTop;

    _scrollTicker?.stop();
    _scrollTicker?.dispose();
    _scrollTicker = null;
    _dragging = false;
    _dragStarted = false;
    _dragIndex = null;
    _pointerId = null;
    _floatingPos = null;
    _snapshotBack = null;

    if (!wasStarted || i == null) return;

    final nowVal = corner ? desk.sizeOf(i) : '${desk.placeOf(i)}';
    final changed = nowVal != was;
    if (commit && changed && l10n != null && back != null) {
      final msg = corner
          ? l10n.clLayoutSized(_nameOf(i), _sizeLabel(l10n, desk.sizeOf(i)))
          : l10n.clLayoutMoved(_nameOf(i), desk.placeOf(i));
      _done(l10n, msg, back);
      return;
    }
    back?.call();
    if (!corner &&
        _scrollController != null &&
        _scrollController!.hasClients) {
      _scrollController!.jumpTo(
        scrollTop.clamp(0.0, _scrollController!.position.maxScrollExtent),
      );
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _scrollTicker?.dispose();
    super.dispose();
  }
}
