import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter/services.dart';

import '../../../backend.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../state/classic_apps_store.dart';
import '../state/classic_boot_gate.dart';
import '../state/classic_card_look.dart';
import '../state/classic_engine_caps.dart';
import '../state/classic_format.dart';
import '../state/classic_grid.dart';
import '../state/classic_icons.dart';
import '../state/classic_steps.dart';
import '../state/classic_store.dart';
import '../state/classic_tokens.dart';
import 'classic_arrange_controller.dart';
import 'classic_context_menu.dart';
import 'classic_deck_widget.dart';
import 'classic_landscape_painter.dart';
import 'classic_status_line.dart';

/// Instance card widget matching `internal/ui/web/js/cards.js` and `app.css`
/// across all layout modes (`S`, `M`, `L`, `X`, `R` list row, `F` zoomed, `T` strip).
class ClassicCardWidget extends StatefulWidget {
  const ClassicCardWidget({
    super.key,
    required this.inst,
    required this.tile,
    required this.deskWidth,
    required this.visible,
    required this.isOpen,
    required this.isPicking,
    required this.isPicked,
    required this.canArrange,
    required this.isDragged,
    required this.isSized,
    required this.windowActive,
    required this.inDialog,
    required this.store,
    required this.cardLook,
    required this.appsStore,
    required this.menuController,
    required this.arrangeController,
    required this.gridKey,
    required this.deskKey,
    this.scrollController,
    required this.moreButtonKey,
    this.liveStageBuilder,
    this.liveKeysBuilder,
    this.openingPackage,
    required this.onAction,
    required this.onOpenMore,
    required this.onOpenProxy,
    required this.onCopyAdb,
    required this.onOpenApp,
    required this.onPickApk,
    required this.onTogglePick,
  });

  final Json inst;
  final ClassicTile tile;
  final double deskWidth;
  final bool visible;
  final bool isOpen;
  final bool isPicking;
  final bool isPicked;
  final bool canArrange;
  final bool isDragged;
  final bool isSized;
  final bool windowActive;
  final bool inDialog;
  final ClassicStore store;
  final ClassicCardLook cardLook;
  final ClassicAppsStore appsStore;
  final ClassicMenuController menuController;
  final ClassicArrangeController arrangeController;
  final GlobalKey gridKey;
  final GlobalKey deskKey;
  final ScrollController? scrollController;
  final GlobalKey moreButtonKey;

  final Widget Function(BuildContext context, Json inst, ClassicTile tile)?
      liveStageBuilder;
  final Widget Function(BuildContext context, Json inst, ClassicTile tile)?
      liveKeysBuilder;
  final String? openingPackage;

  final void Function(int index, String act, {ClassicFailureInfo? failure})
      onAction;
  final void Function(int index, GlobalKey moreKey) onOpenMore;
  final void Function(int index) onOpenProxy;
  final void Function(String adbAddress) onCopyAdb;
  final void Function(int index, String pkg) onOpenApp;
  final void Function(int index) onPickApk;
  final void Function(int index) onTogglePick;

  @override
  State<ClassicCardWidget> createState() => _ClassicCardWidgetState();
}

class _ClassicCardWidgetState extends State<ClassicCardWidget> {
  static const int _settleMs = 450;
  static const int _shotEveryMs = 1000;
  static const int _shotEveryUnfocusedMs = 2500;

  // Settle guard timestamps for power & show buttons
  String? _lastPowerAct;
  int _powerSince = -1000000;
  String? _lastShowAct;
  int _showSince = -1000000;

  // Thumbnail polling state
  Uint8List? _shotBytes;
  String? _frameId;
  bool _shotPortrait = false;
  bool _inflight = false;
  bool _held409 = false;
  Json? _heldListSnapshot;
  int _failCount = 0;
  int _lastShotAt = 0;
  int _nextShotAt = 0;
  Timer? _tickTimer;
  Timer? _etaTimer;
  Completer<void>? _shotAbort;
  bool _cardHovered = false;
  bool _screenHovered = false;
  bool _screenFocused = false;

  int get _index => widget.inst['index'] as int;
  bool get _pictured => widget.tile.size != 'S' && widget.tile.size != 'R';
  bool get _isFocusHost => widget.tile.size == 'F';

  bool get _shotAllowed {
    final v = widget.cardLook.viewState(widget.inst, widget.store);
    return widget.inst['status'] == 'online' && v.key != 'stopping';
  }

  @override
  void initState() {
    super.initState();
    _syncButtonSettle(initial: true);
    _tickTimer = Timer.periodic(const Duration(milliseconds: 250), (_) => _tick());
    _syncEtaTimer();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _tick();
    });
  }

  @override
  void didUpdateWidget(ClassicCardWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncButtonSettle(initial: false);
    _syncEtaTimer();
    if (!_pictured || !_shotAllowed) {
      _dropShot();
      _failCount = 0;
      _nextShotAt = 0;
      _held409 = false;
      _heldListSnapshot = null;
    } else if (_shotAllowed && _shotBytes == null && !_isFocusHost) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _tick();
      });
    }
    if (oldWidget.inst['status'] != widget.inst['status'] && _shotAllowed) {
      _held409 = false;
    }
  }

  @override
  void dispose() {
    _tickTimer?.cancel();
    _etaTimer?.cancel();
    _completeShotAbort();
    super.dispose();
  }

  void _completeShotAbort() {
    final abort = _shotAbort;
    _shotAbort = null;
    if (abort != null && !abort.isCompleted) {
      abort.complete();
    }
  }

  void _syncEtaTimer() {
    final v = widget.cardLook.viewState(widget.inst, widget.store);
    final creating = v.key == 'creating';
    if (creating && _etaTimer == null) {
      _etaTimer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) setState(() {});
      });
    } else if (!creating && _etaTimer != null) {
      _etaTimer?.cancel();
      _etaTimer = null;
    }
  }

  void _syncButtonSettle({required bool initial}) {
    final v = widget.cardLook.viewState(widget.inst, widget.store);
    final gate = ClassicBootGate.bootGate(
      widget.inst,
      check: widget.store.check,
      list: widget.store.list,
    );
    if (initial) {
      _lastPowerAct = null;
      _lastShowAct = null;
    }
    if (v.key == 'offline' && _held409) {
      _held409 = false;
    }
    if (gate == null && _held409 && !identical(_heldListSnapshot, widget.store.list)) {
      _held409 = false;
    }
  }

  void _trackActionAct(String powerAct, String showAct) {
    final now = DateTime.now().millisecondsSinceEpoch;
    if (_lastPowerAct == null) {
      _lastPowerAct = powerAct;
    } else if (_lastPowerAct != powerAct) {
      _lastPowerAct = powerAct;
      _powerSince = now;
    }
    if (_lastShowAct == null) {
      _lastShowAct = showAct;
    } else if (_lastShowAct != showAct) {
      _lastShowAct = showAct;
      _showSince = now;
    }
  }

  void _dropShot() {
    _completeShotAbort();
    _frameId = null;
    if (_shotBytes != null || _shotPortrait) {
      _shotBytes = null;
      _shotPortrait = false;
    }
  }

  void _tick() {
    if (!mounted) return;
    if (_isFocusHost || !_pictured || !_shotAllowed || _inflight || !widget.visible) {
      return;
    }
    if (widget.inDialog) return;
    final live = widget.store.info?['live_screenshots'] != false;
    if (!live && !widget.windowActive) return;
    if (_held409 && identical(_heldListSnapshot, widget.store.list)) return;

    final now = DateTime.now().millisecondsSinceEpoch;
    var due = _nextShotAt;
    if (!widget.windowActive && _failCount == 0) {
      due = math.max(_nextShotAt, _lastShotAt + _shotEveryUnfocusedMs);
    }
    if (now >= due) {
      unawaited(_shoot());
    }
  }

  Future<void> _shoot() async {
    final b = widget.store.api;
    if (b == null || _inflight) return;
    _inflight = true;
    _held409 = false;
    _completeShotAbort();
    final abort = _shotAbort = Completer<void>();
    var ok = false;

    try {
      final dpr = MediaQuery.maybeDevicePixelRatioOf(context) ?? 1.0;
      final cssEdge = _shotPortrait
          ? math.max(120.0, widget.tile.h - widget.tile.foot - widget.tile.deck)
          : math.max(120.0, widget.tile.w);
      final edge = math.min(1024, (cssEdge * dpr).ceil());
      final live = widget.store.info?['live_screenshots'] != false;

      final res = await b.classicThumbnailFrame(
        _index,
        abort.future,
        edge: live ? edge : null,
        after: live ? _frameId : null,
      );
      if (!mounted || abort.isCompleted) return;

      if (res.offline) {
        _held409 = true;
        _heldListSnapshot = widget.store.list;
        setState(_dropShot);
        ok = true;
        return;
      }
      if (res.png == null) {
        // 204 Not Modified
        ok = true;
        return;
      }
      if (!_shotAllowed) return;

      // Decode off-screen to validate image dimensions & portrait orientation
      final codec = await ui.instantiateImageCodec(res.png!);
      final frame = await codec.getNextFrame();
      final portrait = frame.image.height > frame.image.width;
      frame.image.dispose();
      codec.dispose();

      if (!mounted || !_shotAllowed || abort.isCompleted) return;
      ok = true;
      setState(() {
        _shotBytes = res.png;
        _shotPortrait = portrait;
        _frameId = res.frame;
      });
    } catch (_) {
      // Back off below
    } finally {
      if (identical(_shotAbort, abort)) {
        _inflight = false;
        final now = DateTime.now().millisecondsSinceEpoch;
        if (ok) {
          _failCount = 0;
          _lastShotAt = now;
          final live = widget.store.info?['live_screenshots'] != false;
          _nextShotAt = now + (live ? _shotEveryMs : 5000);
        } else {
          if (mounted) {
            setState(() {
              _dropShot();
              _failCount++;
            });
          } else {
            _dropShot();
            _failCount++;
          }
          _nextShotAt =
              now + math.min(30000, 2000 * (1 << math.min(_failCount, 4)));
        }
      }
    }
  }

  void _retryShot() {
    setState(() {
      _failCount = 0;
      _nextShotAt = 0;
      _held409 = false;
    });
    _tick();
  }

  @override
  Widget build(BuildContext context) {
    final t = ClassicTokensScope.of(context);
    final l10n = AppLocalizations.of(context);
    final inst = widget.inst;
    final tile = widget.tile;
    final store = widget.store;

    final v = widget.cardLook.viewState(inst, store);
    final gate = ClassicBootGate.bootGate(
      inst,
      check: store.check,
      list: store.list,
    );
    final hasPic = _shotBytes != null;
    final isLive = v.key == 'online' && _pictured && !hasPic && !_isFocusHost;
    final s = widget.cardLook.look(
      l10n,
      inst,
      v,
      gate: gate != null
          ? ClassicBootGateInfo(
              kind: gate.kind,
              ready: gate.ready,
              missing: gate.missing,
            )
          : null,
      info: store.info,
      list: store.list,
      shot: isLive ? (_failCount > 1 ? 'bad' : 'ing') : '',
    );

    final failure = s.st == 'bad'
        ? widget.cardLook.failureOf(l10n, inst, v, store)
        : null;

    final effectiveShow = _isFocusHost
        ? ClassicButtonSpec(
            act: 'fold',
            text: l10n.clActFold,
            icon: 'shrink',
          )
        : s.show;

    _trackActionAct(
      s.power.off ? '' : s.power.act,
      effectiveShow.off ? '' : effectiveShow.act,
    );

    final size = tile.size;
    final isList = size == 'R';
    final isSmall = size == 'S';
    final isStrip = size == 'T';
    final isNarrow = tile.w < 236;
    final isTight =
        tile.w < (l10n.localeName.startsWith('en') ? 264.0 : 236.0);
    final isShort = _isFocusHost && tile.w < 580;

    final dotColor = switch (s.st) {
      'on' => t.okDot,
      'busy' || 'stop' || 'warn' => t.warnDot,
      'bad' => t.alarm,
      _ => t.peak,
    };

    final borderRadius = isStrip
        ? 11.0
        : isList
            ? 13.0
            : ClassicTokens.rTile;

    Color? ringColor;
    double ringWidth = 0;
    if (widget.isPicked) {
      ringColor = t.coral;
      ringWidth = 3.0;
    } else if (widget.isSized) {
      ringColor = t.coral;
      ringWidth = 2.5;
    } else if (widget.isOpen) {
      ringColor = widget.isPicking ? t.line2 : t.coral;
      ringWidth = 2.5;
    }

    final shadows = widget.isDragged || widget.isSized
        ? t.shadow3
        : (widget.isOpen || widget.isPicked || _cardHovered || _isFocusHost)
            ? t.shadow2
            : t.shadow1;

    final showShot = inst['status'] == 'online' && v.key != 'stopping';

    void runAction(String act, {bool checkPowerSettle = false, bool checkShowSettle = false}) {
      if (act.isEmpty) return;
      final now = DateTime.now().millisecondsSinceEpoch;
      if (checkPowerSettle && now - _powerSince < _settleMs) return;
      if (checkShowSettle && now - _showSince < _settleMs) return;
      if (act == 'retry' && !_isFocusHost) {
        _retryShot();
        return;
      }
      widget.onAction(_index, act, failure: failure);
    }

    Widget cardBody;
    if (isList) {
      cardBody = _buildListRow(
        t: t,
        l10n: l10n,
        inst: inst,
        v: v,
        s: s,
        failure: failure,
        dotColor: dotColor,
        runAction: runAction,
      );
    } else if (isSmall) {
      cardBody = _buildSmallCard(
        t: t,
        l10n: l10n,
        inst: inst,
        v: v,
        s: s,
        failure: failure,
        dotColor: dotColor,
        runAction: runAction,
      );
    } else if (isStrip) {
      cardBody = _buildStripCard(
        t: t,
        l10n: l10n,
        inst: inst,
        v: v,
        s: s,
        showShot: showShot,
        runAction: runAction,
      );
    } else {
      cardBody = _buildPicturedCard(
        t: t,
        l10n: l10n,
        inst: inst,
        tile: tile,
        v: v,
        s: s,
        effectiveShow: effectiveShow,
        failure: failure,
        showShot: showShot,
        isNarrow: isNarrow,
        isTight: isTight,
        isShort: isShort,
        runAction: runAction,
      );
    }

    Widget card = Focus(
      onKeyEvent: (_, event) {
        if (event is KeyDownEvent) {
          if (widget.isPicking &&
              (event.logicalKey == LogicalKeyboardKey.enter ||
                  event.logicalKey == LogicalKeyboardKey.space)) {
            widget.onTogglePick(_index);
            return KeyEventResult.handled;
          }
          if (!widget.isPicking &&
              !_isFocusHost &&
              !isStrip &&
              widget.arrangeController.handleKeyResize(
                l10n,
                _index,
                event.logicalKey,
                isOff: widget.isPicking,
              )) {
            return KeyEventResult.handled;
          }
        }
        return KeyEventResult.ignored;
      },
      child: MouseRegion(
        cursor: widget.isPicking ? SystemMouseCursors.click : SystemMouseCursors.basic,
        onEnter: (_) => setState(() => _cardHovered = true),
        onExit: (_) => setState(() => _cardHovered = false),
        child: GestureDetector(
          behavior: widget.isPicking ? HitTestBehavior.opaque : HitTestBehavior.deferToChild,
          onTap: widget.isPicking ? () => widget.onTogglePick(_index) : null,
          child: Container(
            width: tile.w,
            height: tile.h,
            decoration: BoxDecoration(
              color: t.tile,
              borderRadius: BorderRadius.circular(borderRadius),
              boxShadow: shadows,
              border: ringWidth > 0
                  ? Border.all(color: ringColor!, width: ringWidth)
                  : t.highContrast
                      ? Border.all(color: t.line2)
                      : t.darkInnerBorder1 != null
                          ? Border.all(color: t.darkInnerBorder1!)
                          : null,
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(
                math.max(0.0, borderRadius - (ringWidth > 0 ? ringWidth : 0)),
              ),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  IgnorePointer(
                    ignoring: widget.isPicking,
                    child: cardBody,
                  ),
                  if (widget.isPicking)
                    Positioned(
                      left: isSmall
                          ? null
                          : isList
                              ? 14
                              : 10,
                      right: isSmall ? 10 : null,
                      top: isList ? 18 : 10,
                      child: _CardPickCircle(picked: widget.isPicked),
                    ),
                  if (widget.canArrange &&
                      !isList &&
                      !_isFocusHost &&
                      !isStrip &&
                      (_cardHovered || widget.isSized))
                    Positioned(
                      right: 0,
                      bottom: 0,
                      child: _CardResizeGrip(
                        tooltip: l10n.clLayoutGrip,
                        onPointerDown: (e) {
                          final screenW = MediaQuery.sizeOf(context).width;
                          widget.arrangeController.beginPointer(
                            index: _index,
                            corner: true,
                            pointerId: e.pointer,
                            globalPos: e.position,
                            tile: tile,
                            spareRight: math.max(1.0, screenW - e.position.dx),
                            scrollController: widget.scrollController,
                          );
                        },
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    return card;
  }

  Widget _buildScreen({
    required ClassicTokens t,
    required AppLocalizations l10n,
    required Json inst,
    required ClassicTile tile,
    required ClassicViewState v,
    required ClassicCardLookData s,
    required ClassicFailureInfo? failure,
    required bool showShot,
    required bool isNarrow,
    required bool isStrip,
    required void Function(String act, {bool checkPowerSettle, bool checkShowSettle}) runAction,
  }) {
    if (_isFocusHost && widget.liveStageBuilder != null) {
      return widget.liveStageBuilder!(context, inst, tile);
    }

    final hasShot = showShot && _shotBytes != null;
    final screenAct = isStrip
        ? 'swap'
        : s.screen.isNotEmpty
            ? s.screen
            : '';
    final canClick = screenAct.isNotEmpty && screenAct != 'tap';
    final sunSize = isStrip
        ? 32.0
        : isNarrow
            ? 44.0
            : 54.0;
    final sunTopFactor = isStrip
        ? 0.50
        : isNarrow
            ? 0.35
            : 0.41;

    final prog = s.progress;
    final note = s.note;
    final showProg = prog != null || note != null;
    final screenTip = failure != null
        ? [failure.text, failure.advice].where((x) => x.isNotEmpty).join('\n')
        : s.screenWhy;

    Widget screen = LayoutBuilder(
      builder: (context, constraints) {
        final sh = constraints.maxHeight;
        final sunTop = sh * sunTopFactor - sunSize / 2;
        final light = s.st == 'busy'
            ? math.max(0.03, prog?.share ?? 0.0)
            : 0.0;

        return Container(
          color: hasShot ? t.screen : t.sky2,
          child: Stack(
            fit: StackFit.expand,
            children: [
              // Landscape behind screenshot
              AnimatedOpacity(
                duration: const Duration(milliseconds: 100),
                opacity: hasShot ? 0.0 : 1.0,
                child: ClassicLandscape(
                  seed: _index,
                  light: light,
                ),
              ),
              if (hasShot)
                Container(
                  color: _shotPortrait ? const Color(0xFF000000) : t.screen,
                  child: Image.memory(
                    _shotBytes!,
                    fit: BoxFit.contain,
                    gaplessPlayback: true,
                    filterQuality: FilterQuality.medium,
                  ),
                ),
              // Sun / power / alert orb
              if (!hasShot && s.st != 'on')
                Positioned(
                  left: 0,
                  right: 0,
                  top: sunTop,
                  child: Center(
                    child: _CardSunOrb(
                      st: s.st,
                      iconName: s.sun,
                      size: sunSize,
                      hovered: _screenHovered && canClick,
                      isStrip: isStrip,
                    ),
                  ),
                ),
              // Peek badge on live hover
              if (s.st == 'on' && !isStrip && (_screenHovered || _screenFocused))
                Positioned(
                  right: 9,
                  top: 9,
                  child: Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      color: const Color(0x8F120B08),
                      borderRadius: BorderRadius.circular(ClassicTokens.rCtl),
                    ),
                    child: const Center(
                      child: ClassicIcon(
                        'expand',
                        size: 17,
                        color: Color(0xFFFFF3EA),
                      ),
                    ),
                  ),
                ),
              // Progress / note overlay
              if (showProg)
                _buildProgOverlay(
                  t: t,
                  st: s.st,
                  prog: prog,
                  note: note,
                  wide: tile.bar,
                  isNarrow: isNarrow,
                  isStrip: isStrip,
                ),
            ],
          ),
        );
      },
    );

    if (screenTip.isNotEmpty) {
      screen = Tooltip(message: screenTip, child: screen);
    }

    return Focus(
      onFocusChange: (f) => setState(() => _screenFocused = f),
      onKeyEvent: (_, event) {
        if (canClick &&
            event is KeyDownEvent &&
            (event.logicalKey == LogicalKeyboardKey.enter ||
                event.logicalKey == LogicalKeyboardKey.space)) {
          runAction(screenAct);
          return KeyEventResult.handled;
        }
        return KeyEventResult.ignored;
      },
      child: MouseRegion(
        cursor: canClick ? SystemMouseCursors.click : SystemMouseCursors.basic,
        onEnter: (_) => setState(() => _screenHovered = true),
        onExit: (_) => setState(() => _screenHovered = false),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: canClick ? () => runAction(screenAct) : null,
          child: screen,
        ),
      ),
    );
  }

  Widget _buildProgOverlay({
    required ClassicTokens t,
    required String st,
    required ClassicProgress? prog,
    required ClassicCardNote? note,
    required bool wide,
    required bool isNarrow,
    required bool isStrip,
  }) {
    if (isStrip) {
      if (prog != null) {
        return Positioned(
          left: 8,
          right: 8,
          bottom: 6,
          child: ClassicStepsBar(progress: prog, height: 4.0),
        );
      }
      if (st == 'on' && note != null) {
        return Positioned(
          left: 8,
          right: 8,
          bottom: 6,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
            decoration: BoxDecoration(
              color: t.tile.withValues(alpha: 0.92),
              borderRadius: BorderRadius.circular(ClassicTokens.rSm),
            ),
            child: Text(
              note.text,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: t.textStyle(size: 12),
            ),
          ),
        );
      }
      return const SizedBox.shrink();
    }

    final Color bg;
    final Color? highlightColor;
    if (st == 'bad') {
      bg = Color.alphaBlend(t.alarmTint, t.tile);
      highlightColor = t.alarm;
    } else if (st == 'warn') {
      bg = Color.alphaBlend(t.warnTint, t.tile);
      highlightColor = t.warn;
    } else {
      bg = t.tile.withValues(alpha: 0.92);
      highlightColor = null;
    }

    final title = prog?.text ?? note?.text ?? '';
    final left = prog?.left ?? '';
    final pct = prog?.percent ?? '';
    final more = (prog == null && note != null) ? note.more : '';

    final box = Container(
      padding: EdgeInsets.fromLTRB(
        isNarrow ? 10 : 12,
        isNarrow ? 6 : 8,
        isNarrow ? 10 : 12,
        prog != null ? (isNarrow ? 9 : 11) : (isNarrow ? 6 : 8),
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Flexible(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t.textStyle(
                    size: 12.5,
                    weight: FontWeight.w600,
                    color: highlightColor ?? t.ink,
                    height: 1.44,
                  ),
                ),
              ),
              if (left.isNotEmpty && !isNarrow) ...[
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    left,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: t.textStyle(
                      size: 12.5,
                      color: t.ink2,
                      tabular: true,
                      height: 1.44,
                    ),
                  ),
                ),
              ] else
                const Spacer(),
              if (pct.isNotEmpty) ...[
                const SizedBox(width: 8),
                Text(
                  pct,
                  style: t.textStyle(
                    size: 12.5,
                    weight: FontWeight.w600,
                    color: highlightColor ?? t.coralInk,
                    tabular: true,
                    height: 1.44,
                  ),
                ),
              ],
              if (more.isNotEmpty) ...[
                const SizedBox(width: 8),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      more,
                      style: t.textStyle(
                        size: 12.5,
                        weight: FontWeight.w600,
                        color: highlightColor ?? t.coralInk,
                        height: 1.44,
                      ),
                    ),
                    const SizedBox(width: 1),
                    ClassicIcon(
                      'right',
                      size: 15,
                      color: highlightColor ?? t.coralInk,
                    ),
                  ],
                ),
              ],
            ],
          ),
          if (prog != null) ...[
            const SizedBox(height: 6),
            ClassicStepsBar(
              progress: prog,
              drainKey: 'card$_index',
              drainSinceMs: prog.drain ? widget.cardLook.viewState(widget.inst, widget.store).since : null,
            ),
          ],
        ],
      ),
    );

    if (wide) {
      return Positioned(
        left: 14,
        right: 14,
        bottom: 12,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: box,
          ),
        ),
      );
    }

    return Positioned(
      left: isNarrow ? 7 : 10,
      right: isNarrow ? 7 : 10,
      bottom: isNarrow ? 7 : 10,
      child: box,
    );
  }

  Widget _buildPicturedCard({
    required ClassicTokens t,
    required AppLocalizations l10n,
    required Json inst,
    required ClassicTile tile,
    required ClassicViewState v,
    required ClassicCardLookData s,
    required ClassicButtonSpec effectiveShow,
    required ClassicFailureInfo? failure,
    required bool showShot,
    required bool isNarrow,
    required bool isTight,
    required bool isShort,
    required void Function(String act, {bool checkPowerSettle, bool checkShowSettle}) runAction,
  }) {
    final apps = ClassicCardLook.appsLook(l10n, inst, v, s);
    final showDeck = tile.deck > 0 && apps != null;

    return LayoutBuilder(
      builder: (context, constraints) {
        final availH = constraints.maxHeight.isFinite
            ? constraints.maxHeight
            : tile.h;
        final availW = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : tile.w;
        final canDeck = showDeck && availH >= tile.foot + tile.deck + 48;
        final footH = math.min(tile.foot, availH);
        final showScreen = availH >= tile.foot + 16;

        final footContent = tile.bar
            ? _buildWideFoot(
                t: t,
                l10n: l10n,
                inst: inst,
                tile: tile,
                v: v,
                s: s,
                effectiveShow: effectiveShow,
                isShort: isShort,
                runAction: runAction,
              )
            : Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildMeta(
                    t: t,
                    l10n: l10n,
                    inst: inst,
                    v: v,
                    brief: false,
                    padding: EdgeInsets.fromLTRB(
                      isNarrow ? 12 : 13,
                      9,
                      isNarrow ? 11 : 13,
                      0,
                    ),
                  ),
                  _buildActsRow(
                    t: t,
                    l10n: l10n,
                    inst: inst,
                    power: s.power,
                    show: effectiveShow,
                    compactIcons: isTight,
                    wide: false,
                    short: false,
                    runAction: runAction,
                  ),
                ],
              );

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (showScreen)
              Expanded(
                child: _buildScreen(
                  t: t,
                  l10n: l10n,
                  inst: inst,
                  tile: tile,
                  v: v,
                  s: s,
                  failure: failure,
                  showShot: showShot,
                  isNarrow: isNarrow,
                  isStrip: false,
                  runAction: runAction,
                ),
              )
            else
              const Spacer(),
            SizedBox(
              height: footH,
              child: footH < tile.foot
                  ? FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.bottomCenter,
                      child: SizedBox(
                        width: availW,
                        height: tile.foot,
                        child: footContent,
                      ),
                    )
                  : footContent,
            ),
            if (canDeck)
              Opacity(
                opacity: widget.isSized ? 0.16 : 1.0,
                child: ClassicDeckWidget(
                  inst: inst,
                  viewState: v,
                  appsLook: apps,
                  tileWidth: availW,
                  deckHeight: tile.deck,
                  store: widget.store,
                  appsStore: widget.appsStore,
                  menuController: widget.menuController,
                  openingPackage: widget.openingPackage,
                  onOpenApp: widget.onOpenApp,
                  onPickApk: widget.onPickApk,
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _buildWideFoot({
    required ClassicTokens t,
    required AppLocalizations l10n,
    required Json inst,
    required ClassicTile tile,
    required ClassicViewState v,
    required ClassicCardLookData s,
    required ClassicButtonSpec effectiveShow,
    required bool isShort,
    required void Function(String act, {bool checkPowerSettle, bool checkShowSettle}) runAction,
  }) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final actualW = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : tile.w;
        final brief = actualW < (_isFocusHost ? 800 : 540);
        final hasKeys = _isFocusHost && widget.liveKeysBuilder != null;
        final effectiveShort = isShort || actualW < (hasKeys ? 640 : 395);
        final showMeta = actualW >= 180;
        final showKeys = hasKeys && actualW >= 260;
        return Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            if (showMeta)
              Expanded(
                flex: 1,
                child: _buildMeta(
                  t: t,
                  l10n: l10n,
                  inst: inst,
                  v: v,
                  brief: brief,
                  padding: const EdgeInsets.fromLTRB(15, 0, 12, 0),
                  centerVertically: true,
                ),
              )
            else
              const Spacer(),
            if (showKeys)
              Flexible(
                fit: FlexFit.loose,
                flex: 2,
                child: Padding(
                  padding: const EdgeInsets.only(right: 10),
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: widget.liveKeysBuilder!(context, inst, tile),
                  ),
                ),
              ),
            _buildActsRow(
              t: t,
              l10n: l10n,
              inst: inst,
              power: s.power,
              show: effectiveShow,
              compactIcons: false,
              wide: true,
              short: effectiveShort,
              runAction: runAction,
            ),
          ],
        );
      },
    );
  }

  Widget _buildSmallCard({
    required ClassicTokens t,
    required AppLocalizations l10n,
    required Json inst,
    required ClassicViewState v,
    required ClassicCardLookData s,
    required ClassicFailureInfo? failure,
    required Color dotColor,
    required void Function(String act, {bool checkPowerSettle, bool checkShowSettle}) runAction,
  }) {
    final cfg = obj(inst['config']);
    final cpu = cfg['cpu'] != null ? '${cfg['cpu']}' : '—';
    final mem = ClassicFormat.fmtMem(cfg['memory_mb'] as num?, '');
    final stateText = l10n.clCardLine(
      s.sub.isNotEmpty
          ? [s.sub, s.progress?.percent ?? ''].where((x) => x.isNotEmpty).join(' ')
          : s.word,
      cpu,
      mem,
    );
    final linked = failure != null;

    return Stack(
      children: [
        Positioned.fill(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              _buildActsRow(
                t: t,
                l10n: l10n,
                inst: inst,
                power: s.power,
                show: s.show,
                compactIcons: widget.tile.w < 236,
                wide: false,
                short: false,
                runAction: runAction,
              ),
            ],
          ),
        ),
        Positioned(
          left: 0,
          right: widget.isPicking ? 34 : 0,
          top: math.max(8.0, widget.tile.h / 2 - 45),
          child: _buildMeta(
            t: t,
            l10n: l10n,
            inst: inst,
            v: v,
            hideCfg: true,
            padding: const EdgeInsets.fromLTRB(15, 0, 13, 0),
          ),
        ),
        Positioned(
          left: 15,
          right: 13,
          top: math.max(30.0, widget.tile.h / 2 - 23),
          height: 20,
          child: _CardStateLabel(
            text: stateText,
            dotColor: dotColor,
            isBad: s.st == 'bad',
            linked: linked,
            tooltip: linked ? '${failure.text}\n${failure.advice}'.trim() : '',
            onTap: linked ? () => runAction('failure') : null,
          ),
        ),
        if (s.progress != null && (s.st != 'on' || s.sub.isNotEmpty))
          Positioned(
            left: 31,
            right: 15,
            top: math.max(52.0, widget.tile.h / 2 + 1),
            child: Opacity(
              opacity: widget.isSized ? 0.16 : 1.0,
              child: ClassicStepsBar(
                progress: s.progress!,
                height: 4.0,
                drainKey: 'sbar$_index',
                drainSinceMs: s.progress!.drain ? v.since : null,
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildStripCard({
    required ClassicTokens t,
    required AppLocalizations l10n,
    required Json inst,
    required ClassicViewState v,
    required ClassicCardLookData s,
    required bool showShot,
    required void Function(String act, {bool checkPowerSettle, bool checkShowSettle}) runAction,
  }) {
    final name = ClassicFormat.label(inst);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: _buildScreen(
            t: t,
            l10n: l10n,
            inst: inst,
            tile: widget.tile,
            v: v,
            s: s,
            failure: null,
            showShot: showShot,
            isNarrow: true,
            isStrip: true,
            runAction: runAction,
          ),
        ),
        MouseRegion(
          cursor: SystemMouseCursors.click,
          child: GestureDetector(
            onTap: () => runAction('swap'),
            child: Container(
              height: 26,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              alignment: Alignment.center,
              child: Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: t.textStyle(size: 12),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildListRow({
    required ClassicTokens t,
    required AppLocalizations l10n,
    required Json inst,
    required ClassicViewState v,
    required ClassicCardLookData s,
    required ClassicFailureInfo? failure,
    required Color dotColor,
    required void Function(String act, {bool checkPowerSettle, bool checkShowSettle}) runAction,
  }) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final actualW = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : widget.deskWidth;
        final hideAddr = actualW <= 864;
        final hideCfg = actualW <= 704;
        final narrowRow = actualW <= 524;
        final isEn = l10n.localeName.startsWith('en');
        final btnW = narrowRow ? (isEn ? 80.0 : 68.0) : hideCfg ? 80.0 : 104.0;
        final stateW = narrowRow ? 92.0 : 128.0;

        final isBusy = s.progress != null && (s.st != 'on' || s.sub.isNotEmpty);
        final linked = failure != null;
        final sub = s.sub.isNotEmpty
            ? s.sub
            : [
                if (inst['diagnostics'] == true) l10n.clCardDiag,
                ClassicFormat.cfgText(
                  l10n,
                  inst['config'] as Map<String, dynamic>?,
                  inst['data_space'] as Map<String, dynamic>?,
                ),
              ].join(' · ');
        final addr = val(inst['adb_address']);

        final row = Padding(
          padding: EdgeInsets.only(left: widget.isPicking ? 52 : 18, right: 12),
          child: Row(
            children: [
              SizedBox(
                width: stateW,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Transform.translate(
                        offset: Offset(0, isBusy ? -6 : 0),
                        child: _CardStateLabel(
                          text: s.word,
                          dotColor: dotColor,
                          isBad: s.st == 'bad',
                          linked: linked,
                          fontSize: narrowRow ? 12.0 : 13.0,
                          gap: narrowRow ? 6.0 : 8.0,
                          tooltip: linked
                              ? '${failure.text}\n${failure.advice}'.trim()
                              : '',
                          onTap: linked ? () => runAction('failure') : null,
                        ),
                      ),
                    ),
                    if (isBusy)
                      Positioned(
                        left: 16,
                        right: 4,
                        bottom: 9,
                        child: ClassicStepsBar(
                          progress: s.progress!,
                          height: 4.0,
                          drainKey: 'rbar$_index',
                          drainSinceMs: s.progress!.drain ? v.since : null,
                        ),
                      ),
                  ],
                ),
              ),
              SizedBox(width: narrowRow ? 10 : 20),
              Expanded(
                child: Row(
                  children: [
                    Flexible(
                      flex: 29,
                      child: _buildWhoRow(t, l10n, inst, v),
                    ),
                    if (!hideCfg) ...[
                      const SizedBox(width: 20),
                      Flexible(
                        flex: 26,
                        child: Text(
                          sub,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: t.textStyle(
                            size: 12,
                            color: t.ink3,
                            tabular: true,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (!hideAddr) ...[
                const SizedBox(width: 12),
                SizedBox(
                  width: 128,
                  child: SelectableText(
                    addr,
                    maxLines: 1,
                    style: t.textStyle(
                      size: 12,
                      color: t.ink3,
                      mono: true,
                    ),
                  ),
                ),
              ],
              SizedBox(width: narrowRow ? 10 : 16),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _CardActButton(
                    spec: s.power,
                    width: btnW,
                    height: 36,
                    hideIcon: hideCfg,
                    onTap: s.power.off
                        ? null
                        : () => runAction(s.power.act, checkPowerSettle: true),
                  ),
                  SizedBox(width: narrowRow ? 6 : 8),
                  _CardActButton(
                    spec: s.show,
                    width: btnW,
                    height: 36,
                    hideIcon: hideCfg,
                    onTap: s.show.off
                        ? null
                        : () => runAction(s.show.act, checkShowSettle: true),
                  ),
                  SizedBox(width: narrowRow ? 6 : 8),
                  _CardMoreButton(
                    key: widget.moreButtonKey,
                    size: 36,
                    open: widget.isOpen,
                    disabled: !widget.cardLook.hasSettings(inst, widget.store),
                    tooltip: widget.cardLook.hasSettings(inst, widget.store)
                        ? l10n.clActMore
                        : l10n.clCardMoreOff,
                    onTap: () => widget.onOpenMore(_index, widget.moreButtonKey),
                  ),
                ],
              ),
            ],
          ),
        );

        if (actualW < 360) {
          return FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: SizedBox(width: 360, child: row),
          );
        }
        return row;
      },
    );
  }

  Widget _buildMeta({
    required ClassicTokens t,
    required AppLocalizations l10n,
    required Json inst,
    required ClassicViewState v,
    bool brief = false,
    bool hideCfg = false,
    required EdgeInsets padding,
    bool centerVertically = false,
  }) {
    final cfg = ClassicFormat.cfgText(
      l10n,
      inst['config'] as Map<String, dynamic>?,
      brief ? null : inst['data_space'] as Map<String, dynamic>?,
    );
    final cfgTip = ClassicFormat.cfgText(
      l10n,
      inst['config'] as Map<String, dynamic>?,
      inst['data_space'] as Map<String, dynamic>?,
      full: true,
    );

    Widget meta = Container(
      padding: padding,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: centerVertically
            ? MainAxisAlignment.center
            : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildWhoRow(t, l10n, inst, v),
          if (!hideCfg)
            Tooltip(
              message: cfgTip,
              child: Text(
                cfg,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: t.textStyle(
                  size: 12,
                  color: t.ink3,
                  tabular: true,
                  height: 1.66,
                ),
              ),
            ),
        ],
      ),
    );

    if (widget.canArrange && !_isFocusHost) {
      meta = Listener(
        onPointerDown: (e) {
          if (e.buttons != 1) return;
          final deskBox =
              widget.deskKey.currentContext?.findRenderObject() as RenderBox?;
          final deskTopLeft = deskBox?.localToGlobal(Offset.zero) ?? Offset.zero;
          final deskH = deskBox?.size.height ?? 600.0;
          widget.arrangeController.beginPointer(
            index: _index,
            corner: false,
            pointerId: e.pointer,
            globalPos: e.position,
            tile: widget.tile,
            spareRight: double.infinity,
            scrollController: widget.scrollController,
            deskTopGlobal: deskTopLeft.dy,
            deskBottomGlobal: deskTopLeft.dy + deskH,
          );
        },
        child: MouseRegion(
          cursor: SystemMouseCursors.grab,
          child: meta,
        ),
      );
    }

    return meta;
  }

  Widget _buildWhoRow(
    ClassicTokens t,
    AppLocalizations l10n,
    Json inst,
    ClassicViewState v,
  ) {
    final name = ClassicFormat.label(inst);
    final space = ClassicCardLook.spaceNote(l10n, inst, list: widget.store.list);
    final growth = obj(inst['data_growth']);
    final stale = inst['engine'] == 'next' && inst['renderer_stale'] == true;

    String? msgOf(Map<String, dynamic> m) {
      final head = val(m['title'], val(m['message']));
      final body = val(m['text'], val(m['advice']));
      return head.isNotEmpty
          ? [head, if (body.isNotEmpty) body].join('\n')
          : null;
    }

    final tipLines = [
      if (ClassicFormat.ownTitle(inst).isNotEmpty) name,
      if (inst['diagnostics'] == true) l10n.clCardDiag,
      if (inst['software_renderer'] == true && !stale)
        ClassicFormat.softwareSetting(inst)
            ? l10n.clCardSoftSet
            : l10n.clCardSoft,
      if (space != null) '${space.title}\n${space.text}',
      ?msgOf(growth),
    ];

    final engines = widget.store.previewEngines;
    final proxy =
        ClassicEngineCaps.can(inst, 'appProxy') ? widget.store.proxyMarks[_index] : null;
    final addr = val(inst['adb_address']);

    final marks = <Widget>[
      if (proxy != null)
        _MarkChip(
          icon: 'cat',
          tone: val(proxy['tone']),
          tooltip: proxy['tone'] == 'ok'
              ? l10n.clCardProxy
              : l10n.clCardProxyOf(val(proxy['text'])),
          onTap: () => widget.onOpenProxy(_index),
        ),
      if (engines && inst['engine'] == null)
        _MarkChip(
          text: '14',
          tooltip: l10n.clCardA14,
        ),
      if (engines && inst['engine'] != null && inst['engine'] != 'next')
        _MarkChip(
          icon: 'unknown',
          tooltip: l10n.clCardEngine,
        ),
      if (inst['kernelsu'] == true)
        _MarkChip(
          text: 'K',
          tooltip: l10n.clCardKsu,
        ),
      if (inst['running'] == true &&
          inst['window'] == false &&
          v.key != 'creating')
        _MarkChip(
          icon: 'monitorOff',
          tooltip: v.key == 'starting' ? l10n.clCardBareBoot : l10n.clCardBare,
        ),
      if (addr.isNotEmpty)
        _MarkChip(
          text: 'A',
          tooltip: l10n.clCardAdb(addr),
          onTap: () => widget.onCopyAdb(addr),
        ),
    ];

    Widget titleWidget = Text(
      name,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: t.textStyle(size: 15, weight: FontWeight.w600, height: 1.4),
    );
    if (tipLines.isNotEmpty) {
      titleWidget = Tooltip(message: tipLines.join('\n'), child: titleWidget);
    }

    return SizedBox(
      height: 21,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Flexible(child: titleWidget),
          if (marks.isNotEmpty) ...[
            const SizedBox(width: 8),
            Expanded(
              child: Opacity(
                opacity: widget.isSized ? 0.16 : 1.0,
                child: SizedBox(
                  height: 18,
                  child: ClipRect(
                    child: Wrap(
                      spacing: 5,
                      runSpacing: 4,
                      children: marks,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildActsRow({
    required ClassicTokens t,
    required AppLocalizations l10n,
    required Json inst,
    required ClassicButtonSpec power,
    required ClassicButtonSpec show,
    required bool compactIcons,
    required bool wide,
    required bool short,
    required void Function(String act, {bool checkPowerSettle, bool checkShowSettle}) runAction,
  }) {
    final canSettings = widget.cardLook.hasSettings(inst, widget.store);
    return Opacity(
      opacity: widget.isSized ? 0.16 : 1.0,
      child: Container(
        height: wide ? 40 : 44,
        padding: wide
            ? const EdgeInsets.only(right: 10)
            : const EdgeInsets.fromLTRB(10, 0, 10, 10),
        child: Row(
          children: [
            if (wide) ...[
              _CardActButton(
                spec: power,
                minWidth: short ? 38 : 92,
                height: 38,
                hideIcon: compactIcons,
                hideText: short,
                paddingH: short ? 0 : 12,
                onTap: power.off
                    ? null
                    : () => runAction(power.act, checkPowerSettle: true),
              ),
              const SizedBox(width: 8),
              _CardActButton(
                spec: show,
                minWidth: short ? 38 : 92,
                maxWidth: short ? 38 : 132,
                height: 38,
                hideIcon: compactIcons,
                hideText: short,
                paddingH: short ? 0 : 10,
                onTap: show.off
                    ? null
                    : () => runAction(show.act, checkShowSettle: true),
              ),
              const SizedBox(width: 8),
              _CardMoreButton(
                key: widget.moreButtonKey,
                size: 38,
                open: widget.isOpen,
                disabled: !canSettings,
                tooltip: canSettings ? l10n.clActMore : l10n.clCardMoreOff,
                onTap: () => widget.onOpenMore(_index, widget.moreButtonKey),
              ),
            ] else ...[
              Expanded(
                child: _CardActButton(
                  spec: power,
                  height: 34,
                  hideIcon: compactIcons,
                  paddingH: compactIcons ? 3 : 5,
                  onTap: power.off
                      ? null
                      : () => runAction(power.act, checkPowerSettle: true),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: _CardActButton(
                  spec: show,
                  height: 34,
                  hideIcon: compactIcons,
                  paddingH: compactIcons ? 3 : 5,
                  onTap: show.off
                      ? null
                      : () => runAction(show.act, checkShowSettle: true),
                ),
              ),
              const SizedBox(width: 6),
              _CardMoreButton(
                key: widget.moreButtonKey,
                size: 34,
                open: widget.isOpen,
                disabled: !canSettings,
                tooltip: canSettings ? l10n.clActMore : l10n.clCardMoreOff,
                onTap: () => widget.onOpenMore(_index, widget.moreButtonKey),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Object? get widgetInstStatus => widget.inst['status'];
}

class _CardSunOrb extends StatelessWidget {
  const _CardSunOrb({
    required this.st,
    required this.iconName,
    required this.size,
    required this.hovered,
    required this.isStrip,
  });

  final String st;
  final String iconName;
  final double size;
  final bool hovered;
  final bool isStrip;

  @override
  Widget build(BuildContext context) {
    final t = ClassicTokensScope.of(context);
    final disableAnim = MediaQuery.disableAnimationsOf(context);
    final isBusy = st == 'busy';
    final isBad = st == 'bad';
    final isWarn = st == 'warn';
    final isStop = st == 'stop';

    final bg = isBusy
        ? t.lit1
        : isBad
            ? t.alarm
            : t.sun;
    final fg = isBad
        ? t.onAlarm
        : isWarn
            ? t.warn
            : hovered && st == 'off'
                ? t.coralInk
                : t.sunInk;

    final scale = isBusy
        ? 0.6
        : (hovered && st == 'off')
            ? 1.06
            : 1.0;
    final dy = (isBusy && !isStrip) ? -14.0 : 0.0;

    final shadows = isBusy
        ? [
            BoxShadow(
              color: t.glow.withValues(alpha: 0.16),
              spreadRadius: 16,
            ),
            BoxShadow(
              color: t.glow.withValues(alpha: 0.34),
              blurRadius: 70,
              spreadRadius: 26,
            ),
          ]
        : t.shadow2;

    return AnimatedOpacity(
      duration: disableAnim ? Duration.zero : const Duration(milliseconds: 300),
      opacity: isStop ? 0.5 : 1.0,
      child: AnimatedContainer(
        duration:
            disableAnim ? Duration.zero : const Duration(milliseconds: 500),
        curve: ClassicTokens.ease,
        transform: Matrix4.translationValues(0, dy, 0)
          ..multiply(Matrix4.diagonal3Values(scale, scale, 1.0)),
        transformAlignment: Alignment.center,
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: bg,
          shape: BoxShape.circle,
          boxShadow: shadows,
        ),
        child: isBusy
            ? null
            : Center(
                child: ClassicIcon(
                  iconName,
                  size: isStrip ? 17 : 24,
                  strokeWidth: 1.9,
                  color: fg,
                ),
              ),
      ),
    );
  }
}

class _MarkChip extends StatefulWidget {
  const _MarkChip({
    this.text = '',
    this.icon = '',
    this.tone = '',
    required this.tooltip,
    this.onTap,
  });

  final String text;
  final String icon;
  final String tone;
  final String tooltip;
  final VoidCallback? onTap;

  @override
  State<_MarkChip> createState() => _MarkChipState();
}

class _MarkChipState extends State<_MarkChip> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final t = ClassicTokensScope.of(context);
    final isWarn = widget.tone == 'warn';
    final isErr = widget.tone == 'err';
    final isBtn = widget.onTap != null;

    final bg = isErr
        ? t.alarm
        : isWarn
            ? t.warnTint
            : null;
    final borderColor = isErr
        ? null
        : isWarn
            ? t.warnDot
            : (_hovered && isBtn)
                ? t.ink3
                : t.line2;
    final fg = isErr
        ? t.onAlarm
        : isWarn
            ? t.warn
            : (_hovered && isBtn)
                ? t.ink
                : t.ink2;

    Widget chip = Container(
      constraints: const BoxConstraints(minWidth: 18),
      height: 18,
      padding: const EdgeInsets.symmetric(horizontal: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(5),
        border: borderColor != null ? Border.all(color: borderColor) : null,
      ),
      child: Center(
        widthFactor: 1,
        child: widget.icon.isNotEmpty
            ? ClassicIcon(
                widget.icon,
                size: 13,
                strokeWidth: 2.0,
                color: fg,
              )
            : Text(
                widget.text,
                style: t.textStyle(
                  size: 11.5,
                  weight: FontWeight.w600,
                  color: fg,
                  tabular: true,
                  height: 1.0,
                ),
              ),
      ),
    );

    if (isBtn) {
      chip = MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: GestureDetector(
          onTap: widget.onTap,
          child: chip,
        ),
      );
    }

    return Tooltip(message: widget.tooltip, child: chip);
  }
}

class _CardStateLabel extends StatelessWidget {
  const _CardStateLabel({
    required this.text,
    required this.dotColor,
    required this.isBad,
    required this.linked,
    this.fontSize = 12.5,
    this.gap = 8.0,
    this.tooltip = '',
    this.onTap,
  });

  final String text;
  final Color dotColor;
  final bool isBad;
  final bool linked;
  final double fontSize;
  final double gap;
  final String tooltip;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final t = ClassicTokensScope.of(context);
    Widget w = Row(
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle),
        ),
        SizedBox(width: gap),
        Expanded(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: t.textStyle(
              size: fontSize,
              color: isBad ? t.alarm : t.ink2,
              tabular: true,
            ),
          ),
        ),
      ],
    );
    if (linked && onTap != null) {
      w = MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(onTap: onTap, child: w),
      );
    }
    if (tooltip.isNotEmpty) {
      w = Tooltip(message: tooltip, child: w);
    }
    return w;
  }
}

class _CardActButton extends StatefulWidget {
  const _CardActButton({
    required this.spec,
    this.width,
    this.minWidth,
    this.maxWidth,
    required this.height,
    this.hideIcon = false,
    this.hideText = false,
    this.paddingH = 5,
    this.onTap,
  });

  final ClassicButtonSpec spec;
  final double? width;
  final double? minWidth;
  final double? maxWidth;
  final double height;
  final bool hideIcon;
  final bool hideText;
  final double paddingH;
  final VoidCallback? onTap;

  @override
  State<_CardActButton> createState() => _CardActButtonState();
}

class _CardActButtonState extends State<_CardActButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final t = ClassicTokensScope.of(context);
    final b = widget.spec;
    final off = b.off;
    final go = b.go && !off;

    final bg = off
        ? t.well
        : go
            ? (_hovered ? t.coralTint2 : t.coralTint)
            : (_hovered ? t.well2 : t.well);
    final fg = off
        ? t.ink3
        : go
            ? t.coralInk
            : t.ink;

    Widget btn = MouseRegion(
      cursor: off ? SystemMouseCursors.basic : SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: off ? null : widget.onTap,
        child: Opacity(
          opacity: off ? 0.55 : 1.0,
          child: Container(
            width: widget.width,
            constraints: BoxConstraints(
              minWidth: widget.minWidth ?? 0,
              maxWidth: widget.maxWidth ?? double.infinity,
            ),
            height: widget.height,
            padding: EdgeInsets.symmetric(horizontal: widget.paddingH),
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(ClassicTokens.rCtl),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (b.icon.isNotEmpty && !widget.hideIcon) ...[
                  ClassicIcon(
                    b.icon,
                    size: 16,
                    strokeWidth: 1.9,
                    color: fg,
                  ),
                  if (!widget.hideText) const SizedBox(width: 6),
                ],
                if (!widget.hideText)
                  Flexible(
                    child: Text(
                      b.text,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: t.textStyle(
                        size: 13,
                        weight: go ? FontWeight.w600 : FontWeight.w400,
                        color: fg,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );

    if (b.why.isNotEmpty) {
      btn = Tooltip(message: b.why, child: btn);
    }
    return btn;
  }
}

class _CardMoreButton extends StatefulWidget {
  const _CardMoreButton({
    super.key,
    required this.size,
    required this.open,
    required this.disabled,
    required this.tooltip,
    required this.onTap,
  });

  final double size;
  final bool open;
  final bool disabled;
  final String tooltip;
  final VoidCallback onTap;

  @override
  State<_CardMoreButton> createState() => _CardMoreButtonState();
}

class _CardMoreButtonState extends State<_CardMoreButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final t = ClassicTokensScope.of(context);
    final active = widget.open || (_hovered && !widget.disabled);

    return Tooltip(
      message: widget.tooltip,
      child: MouseRegion(
        cursor: widget.disabled ? SystemMouseCursors.basic : SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: GestureDetector(
          onTap: widget.disabled ? null : widget.onTap,
          child: Opacity(
            opacity: widget.disabled ? 0.55 : 1.0,
            child: Container(
              width: widget.size,
              height: widget.size,
              decoration: BoxDecoration(
                color: active ? t.well2 : t.well,
                borderRadius: BorderRadius.circular(ClassicTokens.rCtl),
              ),
              child: Center(
                child: ClassicIcon(
                  'more',
                  size: 18,
                  color: active ? t.ink : t.ink2,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CardPickCircle extends StatelessWidget {
  const _CardPickCircle({required this.picked});

  final bool picked;

  @override
  Widget build(BuildContext context) {
    final t = ClassicTokensScope.of(context);
    return Container(
      width: 26,
      height: 26,
      decoration: BoxDecoration(
        color: picked ? t.coral : t.tile,
        shape: BoxShape.circle,
        border: picked ? null : Border.all(color: t.fieldLine, width: 2),
        boxShadow: t.shadow1,
      ),
      child: picked
          ? Center(
              child: ClassicIcon(
                'check',
                size: 15,
                strokeWidth: 2.8,
                color: t.onCoral,
              ),
            )
          : null,
    );
  }
}

class _CardResizeGrip extends StatelessWidget {
  const _CardResizeGrip({
    required this.tooltip,
    required this.onPointerDown,
  });

  final String tooltip;
  final void Function(PointerDownEvent event) onPointerDown;

  @override
  Widget build(BuildContext context) {
    final t = ClassicTokensScope.of(context);
    return ClipPath(
      clipper: const _GripClipper(),
      child: Tooltip(
        message: tooltip,
        child: Listener(
          onPointerDown: onPointerDown,
          child: MouseRegion(
            cursor: SystemMouseCursors.resizeUpLeftDownRight,
            child: CustomPaint(
              size: const Size.square(34),
              painter: _GripPainter(color: t.coral),
            ),
          ),
        ),
      ),
    );
  }
}

// Match .card-grip's L-shaped hit area without covering the action button.
class _GripClipper extends CustomClipper<Path> {
  const _GripClipper();

  @override
  Path getClip(Size size) => Path()
    ..moveTo(size.width - 10, 0)
    ..lineTo(size.width, 0)
    ..lineTo(size.width, size.height)
    ..lineTo(0, size.height)
    ..lineTo(0, size.height - 10)
    ..lineTo(size.width - 10, size.height - 10)
    ..close();

  @override
  bool shouldReclip(_GripClipper oldClipper) => false;
}

class _GripPainter extends CustomPainter {
  const _GripPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.0
      ..strokeCap = StrokeCap.round;

    final rect = Rect.fromLTWH(
      size.width - 20,
      size.height - 20,
      17,
      17,
    );
    final path = Path()
      ..moveTo(rect.right, rect.top)
      ..lineTo(rect.right, rect.bottom - 13)
      ..arcToPoint(
        Offset(rect.right - 13, rect.bottom),
        radius: const Radius.circular(13),
        clockwise: true,
      )
      ..lineTo(rect.left, rect.bottom);
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_GripPainter oldDelegate) => oldDelegate.color != color;
}
