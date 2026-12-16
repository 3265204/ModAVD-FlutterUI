import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import 'motion_trajectory.dart';

/// One clock for the visible consequences of selecting an explorer item.
/// The divider has its own listenable so an already-open Inspector does not
/// relayout or rebuild the table while its contents change.
final class ExplorerMotion extends ChangeNotifier {
  ExplorerMotion(TickerProvider vsync)
    : _clock = AnimationController(vsync: vsync, value: 1) {
    _clock.addListener(_paint);
  }

  static const selectionTime = 178, closeTime = 148, standaloneCue = 92;
  static const _dockResponse = 6.5;

  final AnimationController _clock;
  final extent = ValueNotifier<double>(0);
  int? _selected, _departing;
  double _selectedFrom = 1, _departingFrom = 0, _detailFromOpacity = 1;
  double _targetDock = 0;
  MotionSample Function(double)? _dockTrack;
  SurfaceFlight? _detailTrack;
  Duration _duration = Duration.zero;
  int revision = 0;

  double get phase => _clock.value;
  bool get moving => _clock.isAnimating;
  bool get dockMoving => moving && _dockTrack != null;
  bool get firstCue => moving && _departing == null && _selected != null;
  Offset get detailsOffset => _detailTrack?.at(phase).point ?? Offset.zero;
  double get detailsOpacity =>
      _detailFromOpacity + (1 - _detailFromOpacity) * _finish(phase);

  double get firstCueProgress {
    final sampled = _dockTrack?.call(phase).value;
    return sampled != null && _targetDock == 1
        ? sampled.clamp(0.0, 1.0)
        : _finish(phase);
  }

  // A small linear residual keeps the visible tint/reveal connected to the
  // final frame instead of flattening into a long, invisible ease-out tail.
  static double _finish(double t) {
    if (t == 1) return 1;
    return t * (.26 + t * (2.22 - 1.48 * t));
  }

  bool paints(int row) => row == _selected || row == _departing;

  double tint(int row) {
    final t = _finish(phase);
    if (row == _selected) return _selectedFrom + (1 - _selectedFrom) * t;
    if (row == _departing) return _departingFrom * (1 - t);
    return 0;
  }

  void _paint() {
    final tick = phase;
    extent.value = tick == 1
        ? _targetDock
        : (_dockTrack?.call(tick).value ?? _targetDock).clamp(0.0, 1.0);
    notifyListeners();
  }

  void snap({required int? item, required bool open}) {
    final target = open ? 1.0 : 0.0;
    if (!moving && item == _selected && target == _targetDock) return;
    _selected = item;
    _departing = null;
    _selectedFrom = _detailFromOpacity = 1;
    _departingFrom = 0;
    _targetDock = target;
    _dockTrack = null;
    _detailTrack = null;
    revision++;
    _clock.value = 1;
  }

  void show({required int? item, required bool open}) {
    final target = open ? 1.0 : 0.0;
    final pick = item != _selected;
    if (!pick && target == _targetDock) return;

    final t = phase;
    final dock = _dockTrack;
    final priorDock = dockMoving
        ? dock!(t)
        : (value: extent.value, velocity: 0.0);
    final keepDock = dockMoving && target == _targetDock;
    final priorItem = _selected;
    final oldTint = priorItem != null ? tint(priorItem) : 0.0;
    final nextTint = item != null ? tint(item) : 0.0;
    final oldSide = _departing;
    final oldSideTint = oldSide != null ? tint(oldSide) : 0.0;
    final oldDetails = moving ? _detailTrack?.at(t) : null;
    final oldOpacity = detailsOpacity;
    final remaining = (_duration.inMicroseconds * (1 - t)).round();
    final duration = keepDock
        ? Duration(microseconds: math.max(1, remaining))
        : Duration(
            milliseconds: target != _targetDock
                ? (open ? selectionTime : closeTime)
                : (priorItem == null && !open ? standaloneCue : selectionTime),
          );

    _clock.stop();
    _targetDock = target;
    _selected = item;
    _departing = pick ? priorItem : oldSide;
    _departingFrom = pick ? math.min(.35, oldTint) : oldSideTint;
    _selectedFrom = pick && item != null
        ? math.max(.72, nextTint)
        : (item == null ? 0 : nextTint);

    if (keepDock) {
      // Retarget the marker and content but keep the original reveal deadline
      // and its remaining position/velocity, not a fresh opening.
      _dockTrack = (q) => dock!(t + (1 - t) * q);
    } else if ((priorDock.value - target).abs() > .00001 ||
        priorDock.velocity.abs() > .001) {
      final spring = MomentumSpring(
        from: priorDock,
        target: target,
        duration: duration,
        damping: 1,
        response: _dockResponse,
      );
      _dockTrack = (q) => spring.sample(q * spring.seconds);
    } else {
      _dockTrack = null;
    }

    if (open &&
        _dockTrack == null &&
        pick &&
        priorItem != null &&
        item != null) {
      _detailFromOpacity = oldDetails == null ? .87 : oldOpacity;
      _detailTrack = SurfaceFlight(
        duration: duration,
        origin: oldDetails?.point ?? const Offset(0, 11),
        velocity: oldDetails?.velocity ?? Offset.zero,
        turn: oldDetails == null ? Offset.zero : const Offset(0, 4),
        damping: .98,
        response: 4.65,
      );
    } else {
      // There is already a horizontal movement during a reveal. Show only
      // the latest body; no second vertical entrance or retiring live child.
      _detailFromOpacity = 1;
      _detailTrack = null;
    }

    _duration = duration;
    revision++;
    _clock
      ..duration = duration
      ..forward(from: 0);
  }

  @override
  void dispose() {
    _clock.dispose();
    extent.dispose();
    super.dispose();
  }
}
