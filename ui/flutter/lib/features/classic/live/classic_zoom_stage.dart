import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:fluent_ui/fluent_ui.dart' show Tooltip;
import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';

import '../../../backend.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../state/classic_card_look.dart';
import '../state/classic_engine_caps.dart';
import '../state/classic_format.dart';
import '../state/classic_icons.dart';
import '../state/classic_notices.dart';
import '../state/classic_receipts.dart';
import '../state/classic_store.dart';
import '../state/classic_tokens.dart';
import '../state/classic_zoom_controller.dart';
import 'classic_fingers.dart';
import 'classic_outbox.dart';
import 'classic_typing.dart';

/// Inverse `BoxFit.contain` coordinate mapping matching `internal/ui/web/js/display.js`.
abstract final class ClassicDisplayMath {
  static ({int x, int y})? displayTap(
    Size viewport,
    int width,
    int height,
    Offset local, {
    bool edge = false,
  }) {
    if (width <= 0 ||
        height <= 0 ||
        viewport.width <= 0 ||
        viewport.height <= 0 ||
        !local.isFinite) {
      return null;
    }
    final scale = math.min(viewport.width / width, viewport.height / height);
    final shownW = width * scale;
    final shownH = height * scale;
    final nx = (local.dx - (viewport.width - shownW) / 2) / shownW;
    final ny = (local.dy - (viewport.height - shownH) / 2) / shownH;
    if (!edge && (nx < 0 || nx > 1 || ny < 0 || ny > 1)) return null;
    int pixel(double v, int size) =>
        (v.clamp(0.0, 1.0) * math.max(0, size - 1)).round();
    return (x: pixel(nx, width), y: pixel(ny, height));
  }
}

class ClassicLiveState {
  const ClassicLiveState({
    this.drawn = false,
    this.fails = 0,
    this.error,
    this.width = 0,
    this.height = 0,
    this.quarterTurns = 0,
    this.image,
    this.layout = '',
  });

  final bool drawn;
  final int fails;
  final Object? error;
  final int width;
  final int height;
  final int quarterTurns;
  final ui.Image? image;
  final String layout;
}

class _PressedPointer {
  _PressedPointer({
    required this.pointerId,
    required this.layout,
    required this.viewport,
    required this.width,
    required this.height,
    required this.from,
    required this.startPos,
    required this.startMs,
  });

  final int pointerId;
  final String layout;
  final Size viewport;
  final int width;
  final int height;
  final ({int x, int y}) from;
  final Offset startPos;
  final int startMs;
  double moved = 0;
}

/// Live RGBA/PNG polling & pointer gesture controller (`internal/ui/web/js/live.js`).
class ClassicLiveController extends ChangeNotifier with WidgetsBindingObserver {
  ClassicLiveController({
    required this.index,
    required this.store,
    this.zoomController,
    this.hasModalBarrier,
  }) {
    WidgetsBinding.instance.addObserver(this);
    _focused =
        WidgetsBinding.instance.lifecycleState == null ||
        WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;
    _fps = store.previewFps;
    store.addListener(_onStoreChanged);
    hasModalBarrier?.addListener(_onModalChanged);
  }

  static const int defaultFps = 15;
  static const int asideFps = 5;
  static const double slopPx = 10.0;
  static const int holdMs = 450;

  final int index;
  final ClassicStore store;
  final ClassicZoomController? zoomController;
  final ValueNotifier<bool>? hasModalBarrier;

  ClassicLiveState _state = const ClassicLiveState();
  ClassicLiveState get state => _state;

  bool _on = false;
  bool _focused = true;
  int _fps = defaultFps;
  Timer? _timer;
  Completer<void>? _pending;
  String _frame = '';
  String _layout = '';
  int _inputEpoch = 0;
  _PressedPointer? _pressed;
  int _dueMs = 0;
  bool _disposed = false;

  bool get rawMode => store.info?['live_screenshots'] != false;
  bool get isRunning => _on;
  String get currentLayout => _layout;

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final nextFocused = state == AppLifecycleState.resumed;
    if (nextFocused == _focused) return;
    _focused = nextFocused;
    if (_on) {
      if (_focused) {
        _dueMs = 0;
        _schedule(0);
      } else {
        _stopPoll();
      }
    }
  }

  void _onStoreChanged() {
    if (_disposed) return;
    if (store.previewFps != _fps) {
      setFps(store.previewFps);
    }
  }

  void _onModalChanged() {
    if (_disposed || !_on) return;
    if (hasModalBarrier?.value == false && _timer == null && _pending == null) {
      _schedule(0);
    }
  }

  void setRunning(bool want) {
    if (want == _on || _disposed) return;
    _on = want;
    _frame = '';
    if (!want) {
      _stopPoll();
      _setState(
        ClassicLiveState(
          drawn: false,
          fails: 0,
          error: null,
          width: _state.width,
          height: _state.height,
          quarterTurns: _state.quarterTurns,
          image: _state.image,
          layout: '',
        ),
        disposeOldImage: false,
      );
    } else {
      _setState(
        ClassicLiveState(
          drawn: false,
          fails: 0,
          error: null,
          width: _state.width,
          height: _state.height,
          quarterTurns: _state.quarterTurns,
          image: _state.image,
          layout: '',
        ),
        disposeOldImage: false,
      );
      _schedule(0);
    }
  }

  void setFps(int next) {
    if (!rawMode || _fps == next) return;
    _fps = next;
    if (_on && _focused) {
      _dueMs = 0;
      _schedule(0);
    }
  }

  void retry() {
    if (!_on || _disposed) return;
    _stopPoll();
    _setState(
      ClassicLiveState(
        drawn: false,
        fails: 0,
        error: null,
        width: _state.width,
        height: _state.height,
        quarterTurns: _state.quarterTurns,
        image: _state.image,
        layout: '',
      ),
      disposeOldImage: false,
    );
    _schedule(0);
  }

  void _schedule(int delayMs) {
    _timer?.cancel();
    _timer = null;
    if (_disposed || !_on || _pending != null || !_focused) return;
    _timer = Timer(Duration(milliseconds: math.max(0, delayMs)), () {
      _timer = null;
      unawaited(_poll());
    });
  }

  void _stopPoll() {
    _inputEpoch++;
    _frame = '';
    _layout = '';
    _pressed = null;
    _timer?.cancel();
    _timer = null;
    final pending = _pending;
    _pending = null;
    if (pending != null && !pending.isCompleted) {
      pending.complete();
    }
    _dueMs = 0;
  }

  void _setState(ClassicLiveState next, {bool disposeOldImage = true}) {
    final old = _state.image;
    _state = next;
    if (disposeOldImage && old != null && !identical(old, next.image)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        old.dispose();
      });
    }
    if (!_disposed) notifyListeners();
  }

  Future<({ui.Image image, int width, int height, int turns})> _decodeRaw(
    ClassicLiveCapture shot,
  ) async {
    final data = shot.data!;
    // Ensure opaque alpha channel matching display.js.
    for (var a = 3; a < data.length; a += 4) {
      data[a] = 255;
    }
    final buffer = await ui.ImmutableBuffer.fromUint8List(data);
    try {
      final descriptor = ui.ImageDescriptor.raw(
        buffer,
        width: shot.width,
        height: shot.height,
        rowBytes: shot.stride,
        pixelFormat: ui.PixelFormat.rgba8888,
      );
      try {
        final codec = await descriptor.instantiateCodec();
        try {
          final frameInfo = await codec.getNextFrame();
          final sideways = shot.turns.isOdd;
          return (
            image: frameInfo.image,
            width: sideways ? shot.height : shot.width,
            height: sideways ? shot.width : shot.height,
            turns: shot.turns,
          );
        } finally {
          codec.dispose();
        }
      } finally {
        descriptor.dispose();
      }
    } finally {
      buffer.dispose();
    }
  }

  Future<({ui.Image image, int width, int height, int turns})> _decodePng(
    Uint8List png,
  ) async {
    final buffer = await ui.ImmutableBuffer.fromUint8List(png);
    try {
      final descriptor = await ui.ImageDescriptor.encoded(buffer);
      try {
        final codec = await descriptor.instantiateCodec();
        try {
          final frameInfo = await codec.getNextFrame();
          return (
            image: frameInfo.image,
            width: descriptor.width,
            height: descriptor.height,
            turns: 0,
          );
        } finally {
          codec.dispose();
        }
      } finally {
        descriptor.dispose();
      }
    } finally {
      buffer.dispose();
    }
  }

  Future<void> _poll() async {
    final api = store.api;
    if (_disposed || !_on || !_focused || api == null) return;
    if (hasModalBarrier?.value == true) {
      _dueMs = 0;
      _schedule(250);
      return;
    }
    final t0 = DateTime.now().millisecondsSinceEpoch;
    final token = _pending = Completer<void>();
    bool valid() =>
        !_disposed && _on && _focused && identical(token, _pending);
    var waitMs = 0;
    try {
      final raw = rawMode;
      String? newFrame = _frame;
      String newLayout = _layout;
      ({ui.Image image, int width, int height, int turns})? decoded;
      var offline = false;

      if (raw) {
        final shot = await api.captureClassicLive(
          index,
          token.future,
          _frame.isEmpty ? null : _frame,
        );
        if (!valid()) return;
        if (shot.data != null) {
          decoded = await _decodeRaw(shot);
          newFrame = shot.id ?? '';
          newLayout = shot.layout ?? '';
        }
      } else {
        final png = await api.classicThumbnailFrame(
          index,
          token.future,
          after: _frame.isEmpty ? null : _frame,
        );
        if (!valid()) return;
        if (png.offline) {
          offline = true;
        } else if (png.png != null) {
          decoded = await _decodePng(png.png!);
          newFrame = png.frame ?? '';
          newLayout = '';
        }
      }

      if (!valid()) {
        decoded?.image.dispose();
        return;
      }

      if (offline) {
        _frame = '';
        _layout = '';
        _inputEpoch++;
        _pressed = null;
        _dueMs = 0;
        waitMs = 500;
        _setState(
          ClassicLiveState(
            drawn: false,
            fails: 0,
            error: null,
            width: _state.width,
            height: _state.height,
            quarterTurns: _state.quarterTurns,
            image: _state.image,
            layout: '',
          ),
          disposeOldImage: false,
        );
      } else {
        var nextW = _state.width;
        var nextH = _state.height;
        var nextTurns = _state.quarterTurns;
        var nextImage = _state.image;
        if (decoded != null) {
          nextW = decoded.width;
          nextH = decoded.height;
          nextTurns = decoded.turns;
          nextImage = decoded.image;
          _frame = newFrame;
          if (_layout != newLayout ||
              nextW != _state.width ||
              nextH != _state.height) {
            _inputEpoch++;
          }
          _layout = newLayout;
          if (nextW > 0 && nextH > 0) {
            zoomController?.setRatio(
              index,
              nextW.toDouble(),
              nextH.toDouble(),
            );
          }
        }
        final now = DateTime.now().millisecondsSinceEpoch;
        final activeFps = _focused ? _fps : asideFps;
        _dueMs = math.max(
          (_dueMs > 0 ? _dueMs : t0) + (1000 / activeFps).round(),
          now,
        );
        waitMs = raw
            ? _dueMs - now
            : (_focused ? 500 : 2000) - (now - t0);
        _setState(
          ClassicLiveState(
            drawn: true,
            fails: 0,
            error: null,
            width: nextW,
            height: nextH,
            quarterTurns: nextTurns,
            image: nextImage,
            layout: _layout,
          ),
        );
      }
    } catch (e) {
      if (!valid()) return;
      _frame = '';
      _layout = '';
      _inputEpoch++;
      _pressed = null;
      _dueMs = 0;
      if (e is Problem && e.status == 409) {
        waitMs = 500;
        _setState(
          ClassicLiveState(
            drawn: false,
            fails: 0,
            error: null,
            width: _state.width,
            height: _state.height,
            quarterTurns: _state.quarterTurns,
            image: _state.image,
            layout: '',
          ),
          disposeOldImage: false,
        );
      } else {
        final fails = _state.fails + 1;
        final elapsed = DateTime.now().millisecondsSinceEpoch - t0;
        waitMs = math.min(10000, 500 * (1 << math.min(fails, 5))) - elapsed;
        _setState(
          ClassicLiveState(
            drawn: _state.drawn && fails < 2,
            fails: fails,
            error: e,
            width: _state.width,
            height: _state.height,
            quarterTurns: _state.quarterTurns,
            image: _state.image,
            layout: _state.layout,
          ),
          disposeOldImage: false,
        );
      }
    } finally {
      if (identical(token, _pending)) {
        _pending = null;
        _schedule(waitMs);
      }
    }
  }

  ({double x, double y, String layout})? spot(
    Size viewport,
    Offset local, {
    bool edge = false,
  }) {
    if (!_state.drawn || _layout.isEmpty) return null;
    final p = ClassicDisplayMath.displayTap(
      viewport,
      _state.width,
      _state.height,
      local,
      edge: edge,
    );
    if (p == null) return null;
    return (
      x: _state.width > 1 ? p.x / (_state.width - 1) : 0.0,
      y: _state.height > 1 ? p.y / (_state.height - 1) : 0.0,
      layout: _layout,
    );
  }

  bool Function() inputGuard() {
    final epoch = _inputEpoch;
    return () => !_disposed && epoch == _inputEpoch && _on && _state.drawn && _focused;
  }

  bool press(PointerDownEvent e, Size viewport) {
    if (e.buttons != kPrimaryMouseButton && e.kind == PointerDeviceKind.mouse) {
      return false;
    }
    _pressed = null;
    if (!_state.drawn) return false;
    final from = ClassicDisplayMath.displayTap(
      viewport,
      _state.width,
      _state.height,
      e.localPosition,
    );
    if (from == null) return false;
    _pressed = _PressedPointer(
      pointerId: e.pointer,
      layout: _layout,
      viewport: viewport,
      width: _state.width,
      height: _state.height,
      from: from,
      startPos: e.localPosition,
      startMs: e.timeStamp.inMilliseconds,
    );
    return true;
  }

  void move(PointerMoveEvent e) {
    final down = _pressed;
    if (down != null && down.pointerId == e.pointer) {
      down.moved = math.max(
        down.moved,
        (e.localPosition - down.startPos).distance,
      );
    }
  }

  Json? release(
    PointerUpEvent e,
    Size viewport, {
    void Function()? onWaitingRotation,
  }) {
    final down = _pressed;
    if (down == null || down.pointerId != e.pointer) return null;
    _pressed = null;
    if (!_state.drawn ||
        (rawMode && down.layout != _layout) ||
        _state.width != down.width ||
        _state.height != down.height ||
        viewport != down.viewport) {
      return null;
    }
    final swipe =
        math.max(down.moved, (e.localPosition - down.startPos).distance) >=
            slopPx;
    final to = ClassicDisplayMath.displayTap(
      viewport,
      down.width,
      down.height,
      e.localPosition,
      edge: swipe,
    );
    if (to == null) return null;
    if (rawMode && _layout.isEmpty) {
      onWaitingRotation?.call();
      return null;
    }
    final ms = math.max(0, e.timeStamp.inMilliseconds - down.startMs);
    final Json point;
    if (swipe) {
      point = {
        'type': 'swipe',
        'x': down.from.x,
        'y': down.from.y,
        'to_x': to.x,
        'to_y': to.y,
        'ms': ms.clamp(60, 3000),
      };
    } else if (ms >= holdMs) {
      point = {
        'type': 'swipe',
        'x': down.from.x,
        'y': down.from.y,
        'to_x': down.from.x,
        'to_y': down.from.y,
        'ms': ms.clamp(600, 3000),
      };
    } else {
      point = {'type': 'tap', 'x': down.from.x, 'y': down.from.y};
    }
    if (rawMode) point['layout'] = _layout;
    return point;
  }

  void cancelPointer(int pointerId) {
    if (_pressed?.pointerId == pointerId) _pressed = null;
  }

  @override
  void dispose() {
    _disposed = true;
    _stopPoll();
    WidgetsBinding.instance.removeObserver(this);
    store.removeListener(_onStoreChanged);
    hasModalBarrier?.removeListener(_onModalChanged);
    _state.image?.dispose();
    super.dispose();
  }
}

class _RippleItem {
  _RippleItem({required this.id, required this.pos});
  final int id;
  final Offset pos;
}

/// Interactive zoomed live stage matching `zoom.js` (`dress` + `refresh` +
/// `ripple` + error/retry overlay).
class ClassicZoomStage extends StatefulWidget {
  const ClassicZoomStage({
    super.key,
    required this.inst,
    required this.store,
    required this.cardLook,
    required this.notices,
    required this.outboxes,
    this.zoomController,
    this.hasModalBarrier,
    this.typingHandle,
    this.quietUntilMs = 0,
    this.onSaveShot,
    this.onShowWindow,
    this.placeholder,
  });

  final Json inst;
  final ClassicStore store;
  final ClassicCardLook cardLook;
  final ClassicNotices notices;
  final ClassicOutboxRegistry outboxes;
  final ClassicZoomController? zoomController;
  final ValueNotifier<bool>? hasModalBarrier;
  final ClassicTypingHandle? typingHandle;
  final int quietUntilMs;
  final Future<void> Function(int index)? onSaveShot;
  final Future<void> Function(int index)? onShowWindow;
  final Widget? placeholder;

  @override
  State<ClassicZoomStage> createState() => _ClassicZoomStageState();
}

class _ClassicZoomStageState extends State<ClassicZoomStage> {
  late ClassicLiveController _live;
  late ClassicFingers _fingers;
  late ClassicTypingHandle _typingHandle;
  final List<_RippleItem> _ripples = [];
  int _rippleSeq = 0;
  Size _viewportSize = Size.zero;

  int get _index => widget.inst['index'] as int;
  ClassicOutbox get _outbox => widget.outboxes.boxOf(_index);
  bool get _lively =>
      widget.store.info?['live_touch'] == true &&
      widget.inst['engine'] == 'next';

  bool get _canTap {
    final v = widget.cardLook.viewState(widget.inst, widget.store);
    return v.key == 'online' ||
        (v.key == 'starting' && widget.inst['status'] == 'online');
  }

  @override
  void initState() {
    super.initState();
    _typingHandle = widget.typingHandle ?? ClassicTypingHandle();
    _live = _createLive();
    _fingers = _createFingers();
    _live.setRunning(_canTap);
  }

  ClassicLiveController _createLive() => ClassicLiveController(
        index: _index,
        store: widget.store,
        zoomController: widget.zoomController,
        hasModalBarrier: widget.hasModalBarrier,
      )..addListener(_onLiveChanged);

  ClassicFingers _createFingers() => ClassicFingers(
        box: _outbox,
        send: (fingers, layout) async {
          final api = widget.store.api;
          if (api == null) return classicOutboxCanceled;
          return api.sendClassicTouch(_index, layout, fingers);
        },
        failed: (e) {
          if (!mounted) return;
          final l10n = AppLocalizations.of(context);
          final title = e is Problem &&
                  e.status >= 400 &&
                  e.message.isNotEmpty
              ? e.message
              : l10n.clStageUnsent;
          widget.notices.tell(l10n, tone: 'info', title: title);
        },
      );

  void _onLiveChanged() {
    if (mounted) setState(() {});
  }

  @override
  void didUpdateWidget(ClassicZoomStage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.typingHandle != null && widget.typingHandle != _typingHandle) {
      _typingHandle = widget.typingHandle!;
    }
    if ((oldWidget.inst['index'] as int) != _index) {
      _fingers.dispose();
      _live
        ..removeListener(_onLiveChanged)
        ..dispose();
      _live = _createLive();
      _fingers = _createFingers();
    }
    final wantRunning = _canTap;
    if (!wantRunning) _fingers.cancel();
    _live.setRunning(wantRunning);
  }

  @override
  void dispose() {
    _fingers.dispose();
    final oldLive = _live;
    _outbox.cancel((q) => identical(q.of, oldLive));
    oldLive
      ..removeListener(_onLiveChanged)
      ..dispose();
    super.dispose();
  }

  void _sendInput(Json body) {
    final current = _live.inputGuard();
    final activeLive = _live;
    _outbox.add(
      ClassicOutboxItem(
        kind: 'do',
        of: activeLive,
        leads: true,
        run: (_) async {
          final api = widget.store.api;
          if (api == null ||
              !mounted ||
              !identical(_live, activeLive) ||
              !_canTap ||
              !current()) {
            return classicOutboxCanceled;
          }
          try {
            await api.sendClassicInput(_index, body);
            return true;
          } catch (e) {
            if (mounted) {
              final l10n = AppLocalizations.of(context);
              widget.notices.tell(
                l10n,
                tone: 'err',
                title: l10n.clStripBad,
                text: e is Problem ? e.message : e.toString(),
              );
            }
            return classicOutboxCanceled;
          }
        },
      ),
    );
  }

  void _addRipple(Offset pos) {
    if (!mounted) return;
    final id = ++_rippleSeq;
    setState(() {
      _ripples.add(_RippleItem(id: id, pos: pos));
    });
    Timer(const Duration(milliseconds: 600), () {
      if (!mounted) return;
      setState(() {
        _ripples.removeWhere((r) => r.id == id);
      });
    });
  }

  void _onPointerDown(PointerDownEvent e) {
    if (!_canTap ||
        DateTime.now().millisecondsSinceEpoch < widget.quietUntilMs) {
      return;
    }
    final l10n = AppLocalizations.of(context);
    if (_lively) {
      if (e.kind == PointerDeviceKind.mouse &&
          e.buttons != kPrimaryMouseButton) {
        return;
      }
      if (!_live.state.drawn) return;
      final at = _live.spot(_viewportSize, e.localPosition);
      if (at == null) {
        if (_live.spot(_viewportSize, e.localPosition, edge: true) == null) {
          widget.notices.tell(
            l10n,
            tone: 'info',
            title: l10n.clStageWaitingRotation,
          );
        }
        return;
      }
      if (!_fingers.down(e.pointer, at.x, at.y, at.layout)) return;
      _addRipple(e.localPosition);
      return;
    }
    _live.press(e, _viewportSize);
  }

  void _onPointerMove(PointerMoveEvent e) {
    if (!_fingers.has(e.pointer)) {
      _live.move(e);
      return;
    }
    final at = _canTap
        ? _live.spot(_viewportSize, e.localPosition, edge: true)
        : null;
    if (at != null) {
      _fingers.move(e.pointer, at.x, at.y);
    } else {
      _fingers.cancel();
    }
  }

  void _onPointerUp(PointerUpEvent e) {
    if (_fingers.has(e.pointer)) {
      _fingers.up(e.pointer);
      if (_fingers.size == 0) _typingHandle.open();
      return;
    }
    final l10n = AppLocalizations.of(context);
    final point = _live.release(
      e,
      _viewportSize,
      onWaitingRotation: () => widget.notices.tell(
        l10n,
        tone: 'info',
        title: l10n.clStageWaitingRotation,
      ),
    );
    if (point == null || !_canTap) return;
    if (point['type'] == 'tap') _addRipple(e.localPosition);
    _sendInput(point);
    _typingHandle.open();
  }

  void _onPointerCancel(PointerCancelEvent e) {
    _fingers.up(e.pointer);
    _live.cancelPointer(e.pointer);
  }

  @override
  Widget build(BuildContext context) {
    final tokens = ClassicTokensScope.of(context);
    final l10n = AppLocalizations.of(context);
    final st = _live.state;
    final showFailure = _canTap && !st.drawn && st.error != null && st.fails >= 2;

    return MouseRegion(
      cursor: _canTap && st.drawn ? SystemMouseCursors.precise : MouseCursor.defer,
      child: LayoutBuilder(
        builder: (context, constraints) {
          _viewportSize = constraints.biggest;
          return Listener(
            behavior: HitTestBehavior.opaque,
            onPointerDown: _onPointerDown,
            onPointerMove: _onPointerMove,
            onPointerUp: _onPointerUp,
            onPointerCancel: _onPointerCancel,
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (st.drawn && st.image != null)
                  ColoredBox(
                    color: tokens.screen,
                    child: FittedBox(
                      fit: BoxFit.contain,
                      child: RotatedBox(
                        quarterTurns: st.quarterTurns,
                        child: RawImage(
                          image: st.image,
                          fit: BoxFit.fill,
                        ),
                      ),
                    ),
                  )
                else if (widget.placeholder != null)
                  widget.placeholder!
                else
                  ColoredBox(color: tokens.sky2),
                for (final r in _ripples)
                  _ClassicTapRipple(key: ValueKey(r.id), pos: r.pos),
                ClassicTypingSurface(
                  instanceIndex: _index,
                  outbox: _outbox,
                  canInput: () => _canTap && _live.state.drawn,
                  onSendTyping: (ops) async {
                    final api = widget.store.api;
                    if (api == null) return classicOutboxCanceled;
                    return api.sendClassicTyping(_index, ops);
                  },
                  onSendTypingEnd: () async {
                    final api = widget.store.api;
                    if (api == null) return null;
                    return api.sendClassicTypingEnd(_index);
                  },
                  onNotice: (title) =>
                      widget.notices.tell(l10n, tone: 'info', title: title),
                  controller: _typingHandle,
                ),
                if (showFailure)
                  Positioned(
                    left: 16,
                    right: 16,
                    bottom: 14,
                    child: Center(
                      child: _ClassicStageRetryBanner(
                        label: l10n.clStLoadBad,
                        retryText: l10n.clActRetry,
                        onRetry: _live.retry,
                      ),
                    ),
                  )
                else if (_canTap && !st.drawn && st.error == null)
                  Positioned(
                    left: 16,
                    right: 16,
                    bottom: 14,
                    child: Center(
                      child: _ClassicStageStatusPill(text: l10n.clStLoading),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _ClassicStageRetryBanner extends StatefulWidget {
  const _ClassicStageRetryBanner({
    required this.label,
    required this.retryText,
    required this.onRetry,
  });

  final String label;
  final String retryText;
  final VoidCallback onRetry;

  @override
  State<_ClassicStageRetryBanner> createState() =>
      _ClassicStageRetryBannerState();
}

class _ClassicStageRetryBannerState extends State<_ClassicStageRetryBanner> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final tokens = ClassicTokensScope.of(context);
    return Container(
      constraints: const BoxConstraints(maxWidth: 420),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
      decoration: BoxDecoration(
        color: tokens.panel,
        borderRadius: BorderRadius.circular(14),
        border: tokens.highContrast
            ? Border.all(color: tokens.line2)
            : tokens.darkInnerBorder2 != null
            ? Border.all(color: tokens.darkInnerBorder2!)
            : null,
        boxShadow: tokens.shadow2,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: Text(
              widget.label,
              style: tokens.textStyle(size: 13, weight: FontWeight.w400),
            ),
          ),
          const SizedBox(width: 24),
          MouseRegion(
            cursor: SystemMouseCursors.click,
            onEnter: (_) => setState(() => _hovered = true),
            onExit: (_) => setState(() => _hovered = false),
            child: GestureDetector(
              onTap: widget.onRetry,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                decoration: BoxDecoration(
                  color: _hovered ? tokens.hover : const Color(0x00000000),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      widget.retryText,
                      style: tokens.textStyle(
                        size: 13,
                        weight: FontWeight.w600,
                        color: tokens.coralInk,
                      ),
                    ),
                    const SizedBox(width: 2),
                    ClassicIcon('right', size: 14, color: tokens.coralInk),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ClassicStageStatusPill extends StatelessWidget {
  const _ClassicStageStatusPill({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final tokens = ClassicTokensScope.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: tokens.panel,
        borderRadius: BorderRadius.circular(12),
        boxShadow: tokens.shadow2,
      ),
      child: Text(
        text,
        style: tokens.textStyle(size: 12.5, color: tokens.ink2),
      ),
    );
  }
}

class _ClassicTapRipple extends StatefulWidget {
  const _ClassicTapRipple({super.key, required this.pos});
  final Offset pos;

  @override
  State<_ClassicTapRipple> createState() => _ClassicTapRippleState();
}

class _ClassicTapRippleState extends State<_ClassicTapRipple>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 550),
  )..forward();

  @override
  void dispose() {
    _ctl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = ClassicTokensScope.of(context);
    if (MediaQuery.disableAnimationsOf(context)) {
      return const SizedBox.shrink();
    }
    return Positioned(
      left: widget.pos.dx - 20,
      top: widget.pos.dy - 20,
      child: IgnorePointer(
        child: AnimatedBuilder(
          animation: _ctl,
          builder: (context, _) {
            final t = ClassicTokens.ease.transform(_ctl.value);
            final scale = 0.4 + 1.1 * t;
            final opacity = (1.0 - t).clamp(0.0, 1.0);
            return Opacity(
              opacity: opacity,
              child: Transform.scale(
                scale: scale,
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: tokens.glow.withValues(alpha: 0.35),
                    border: Border.all(
                      color: const Color(0xF2FDEFDC),
                      width: 2,
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Zoomed `F` card bottom toolbar (`.card-keys` in `zoom.js` / `app.css`):
/// `返回` / `主页` / `最近任务` / `键盘` / `截图` / `打开窗口` / FPS `15|30|60`.
class ClassicZoomKeysBar extends StatefulWidget {
  const ClassicZoomKeysBar({
    super.key,
    required this.inst,
    required this.store,
    required this.notices,
    required this.outboxes,
    this.typingHandle,
    this.showKeyboardButton = false,
    this.onOpenFolder,
    this.onShotSaved,
  });

  final Json inst;
  final ClassicStore store;
  final ClassicNotices notices;
  final ClassicOutboxRegistry outboxes;
  final ClassicTypingHandle? typingHandle;
  final bool showKeyboardButton;
  final void Function(String what)? onOpenFolder;
  final VoidCallback? onShotSaved;

  @override
  State<ClassicZoomKeysBar> createState() => _ClassicZoomKeysBarState();
}

class _ClassicZoomKeysBarState extends State<ClassicZoomKeysBar> {
  bool _savingShot = false;
  bool _openingWin = false;

  int get _index => widget.inst['index'] as int;

  void _sendKey(String key) {
    widget.typingHandle?.reset();
    final api = widget.store.api;
    if (api == null) return;
    widget.outboxes.boxOf(_index).add(
      ClassicOutboxItem(
        kind: 'do',
        leads: true,
        run: (_) async {
          try {
            await api.sendClassicInput(_index, {'type': 'key', 'key': key});
            return true;
          } catch (e) {
            if (mounted) {
              final l10n = AppLocalizations.of(context);
              widget.notices.tell(
                l10n,
                tone: 'err',
                title: l10n.clStripBad,
                text: e is Problem ? e.message : e.toString(),
              );
            }
            return classicOutboxCanceled;
          }
        },
      ),
    );
  }

  Future<void> _saveShot() async {
    final api = widget.store.api;
    if (api == null || _savingShot) return;
    setState(() => _savingShot = true);
    try {
      await api.post('/instances/$_index/screenshot');
      if (!mounted) return;
      final l10n = AppLocalizations.of(context);
      widget.notices.tell(
        l10n,
        icon: 'camera',
        title: l10n.clStageShotOk,
        acts: widget.store.hostCan('open_folders')
            ? [
                ClassicReceiptAction(
                  text: l10n.clActFolder,
                  run: () {
                    if (widget.onOpenFolder != null) {
                      widget.onOpenFolder!('pictures');
                    } else {
                      unawaited(
                        widget.store.api?.openTarget('pictures') ??
                            Future.value(),
                      );
                    }
                  },
                ),
              ]
            : const [],
      );
      widget.onShotSaved?.call();
    } catch (e) {
      if (mounted) {
        final l10n = AppLocalizations.of(context);
        widget.notices.tell(
          l10n,
          tone: 'err',
          title: l10n.clStripBad,
          text: e is Problem ? e.message : e.toString(),
        );
      }
    } finally {
      if (mounted) setState(() => _savingShot = false);
    }
  }

  Future<void> _showWindow() async {
    final api = widget.store.api;
    if (api == null || _openingWin) return;
    setState(() => _openingWin = true);
    try {
      await api.showWindow(_index);
      if (!mounted) return;
      final l10n = AppLocalizations.of(context);
      final name = ClassicFormat.label(widget.inst);
      final openMsg = (widget.inst['window'] == false ||
              widget.store.list?['arrange_windows_supported'] != true)
          ? l10n.clStageWinOpen(name)
          : l10n.clStageWinTo(name);
      widget.notices.tell(l10n, icon: 'window', title: openMsg);
    } catch (e) {
      if (mounted) {
        final l10n = AppLocalizations.of(context);
        widget.notices.tell(
          l10n,
          tone: 'err',
          title: l10n.clStripBad,
          text: e is Problem ? e.message : e.toString(),
        );
      }
    } finally {
      if (mounted) setState(() => _openingWin = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = ClassicTokensScope.of(context);
    final l10n = AppLocalizations.of(context);
    final online = widget.inst['status'] == 'online';
    final canWin = ClassicEngineCaps.canShowWindow(
          widget.inst,
          info: widget.store.info,
          list: widget.store.list,
        ) &&
        !(widget.inst['window'] == false && widget.inst['engine'] != 'next');
    final raw = widget.store.info?['live_screenshots'] != false;

    if (!online) return const SizedBox.shrink();

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _KeyButton(
          icon: 'back',
          tooltip: l10n.clActBack,
          onTap: () => _sendKey('back'),
        ),
        _KeyButton(
          icon: 'home',
          tooltip: l10n.clStageHome,
          onTap: () => _sendKey('home'),
        ),
        _KeyButton(
          icon: 'recents',
          tooltip: l10n.clStageRecents,
          onTap: () => _sendKey('recents'),
        ),
        if (widget.showKeyboardButton && widget.typingHandle != null)
          _KeyButton(
            icon: 'keyboard',
            tooltip: l10n.clStageKeyboard,
            onTap: () => widget.typingHandle!.open(),
          ),
        _KeyButton(
          icon: 'camera',
          tooltip: l10n.clStageShot,
          disabled: _savingShot,
          onTap: _saveShot,
        ),
        if (canWin)
          _KeyButton(
            icon: 'window',
            tooltip: l10n.clActWin,
            disabled: _openingWin,
            onTap: _showWindow,
          ),
        if (raw) ...[
          const SizedBox(width: 4),
          _FpsDropdown(
            value: widget.store.previewFps,
            tooltip: l10n.clStagePreviewFpsNote,
            labelBuilder: (n) => l10n.clStageFpsCap(n),
            tokens: tokens,
            onChanged: widget.store.choosePreviewFps,
          ),
        ],
        const SizedBox(width: 10),
      ],
    );
  }
}

class _KeyButton extends StatefulWidget {
  const _KeyButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.disabled = false,
  });

  final String icon;
  final String tooltip;
  final VoidCallback onTap;
  final bool disabled;

  @override
  State<_KeyButton> createState() => _KeyButtonState();
}

class _KeyButtonState extends State<_KeyButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final tokens = ClassicTokensScope.of(context);
    return Tooltip(
      message: widget.tooltip,
      child: Semantics(
        button: true,
        enabled: !widget.disabled,
        label: widget.tooltip,
        child: MouseRegion(
          cursor: widget.disabled
              ? SystemMouseCursors.basic
              : SystemMouseCursors.click,
          onEnter: (_) => setState(() => _hovered = true),
          onExit: (_) => setState(() => _hovered = false),
          child: GestureDetector(
            onTap: widget.disabled ? null : widget.onTap,
            child: Opacity(
              opacity: widget.disabled ? 0.4 : 1.0,
              child: Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: _hovered && !widget.disabled
                      ? tokens.hover
                      : const Color(0x00000000),
                  borderRadius: BorderRadius.circular(ClassicTokens.rCtl),
                ),
                alignment: Alignment.center,
                child: ClassicIcon(
                  widget.icon,
                  size: 19,
                  color: _hovered && !widget.disabled ? tokens.ink : tokens.ink2,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FpsDropdown extends StatefulWidget {
  const _FpsDropdown({
    required this.value,
    required this.tooltip,
    required this.labelBuilder,
    required this.tokens,
    required this.onChanged,
  });

  final int value;
  final String tooltip;
  final String Function(int fps) labelBuilder;
  final ClassicTokens tokens;
  final ValueChanged<int> onChanged;

  @override
  State<_FpsDropdown> createState() => _FpsDropdownState();
}

class _FpsDropdownState extends State<_FpsDropdown> {
  bool _hovered = false;
  final GlobalKey _anchorKey = GlobalKey();

  void _openMenu() {
    final box = _anchorKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null) return;
    final offset = box.localToGlobal(Offset.zero);
    final overlay =
        Overlay.of(context).context.findRenderObject() as RenderBox;
    late OverlayEntry entry;
    entry = OverlayEntry(
      builder: (ctx) {
        final tokens = widget.tokens;
        return Stack(
          children: [
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onTap: () => entry.remove(),
              ),
            ),
            Positioned(
              left: (offset.dx).clamp(8.0, overlay.size.width - 140.0),
              top: (offset.dy - 120).clamp(8.0, overlay.size.height - 140.0),
              child: ClassicTokensScope(
                tokens: tokens,
                child: Container(
                  width: 128,
                  padding: const EdgeInsets.all(5),
                  decoration: BoxDecoration(
                    color: tokens.panel,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: tokens.line),
                    boxShadow: tokens.shadow3,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (final fps in ClassicStore.previewFpsChoices)
                        _FpsOptionRow(
                          label: widget.labelBuilder(fps),
                          selected: fps == widget.value,
                          tokens: tokens,
                          onTap: () {
                            entry.remove();
                            widget.onChanged(fps);
                          },
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
    Overlay.of(context).insert(entry);
  }

  @override
  Widget build(BuildContext context) {
    final tokens = widget.tokens;
    return Tooltip(
      message: widget.tooltip,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: GestureDetector(
          key: _anchorKey,
          onTap: _openMenu,
          child: Container(
            height: 30,
            padding: const EdgeInsets.only(left: 10, right: 8),
            decoration: BoxDecoration(
              color: _hovered ? tokens.well2 : tokens.well,
              borderRadius: BorderRadius.circular(ClassicTokens.rCtl),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  widget.labelBuilder(widget.value),
                  style: tokens.textStyle(size: 13, tabular: true),
                ),
                const SizedBox(width: 6),
                ClassicIcon('chevron', size: 14, color: tokens.ink3),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _FpsOptionRow extends StatefulWidget {
  const _FpsOptionRow({
    required this.label,
    required this.selected,
    required this.tokens,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final ClassicTokens tokens;
  final VoidCallback onTap;

  @override
  State<_FpsOptionRow> createState() => _FpsOptionRowState();
}

class _FpsOptionRowState extends State<_FpsOptionRow> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final tokens = widget.tokens;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: Container(
          height: 32,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            color: widget.selected
                ? tokens.coralTint
                : _hovered
                ? tokens.hover
                : const Color(0x00000000),
            borderRadius: BorderRadius.circular(9),
          ),
          alignment: Alignment.centerLeft,
          child: Text(
            widget.label,
            style: tokens.textStyle(
              size: 13,
              weight: widget.selected ? FontWeight.w600 : FontWeight.w400,
              color: widget.selected ? tokens.coralInk : tokens.ink,
              tabular: true,
            ),
          ),
        ),
      ),
    );
  }
}
