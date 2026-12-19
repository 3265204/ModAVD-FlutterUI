import 'dart:math' as math;

import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter/rendering.dart' show RenderProxyBox;
import 'package:flutter/services.dart' show LogicalKeyboardKey;

import 'brand.dart';
import 'explorer_motion.dart';
import 'settings_motion.dart';
import 'workspace_paint.dart';
import 'motion_trajectory.dart';

/// Durations in ms, shared by Flutter transitions and Fluent's theme.
/// Input is committed by the caller, never by an animation completion.
abstract final class MotionSpec {
  static const press = 68,
      release = 162,
      quick = 92,
      response = 125,
      state = 115;
  static const layout = 190;
  static const peer = 218;
  static const selection = 302, segment = 204;
  static const explorerSelect = ExplorerMotion.selectionTime;
  static const flyoutIn = 128, flyoutOut = 88;
  static const modalIn = Cubic(.20, .23, .20, 1);
  static const popover = Cubic(.17, .43, .27, 1);
  static const revealEffect = Cubic(.12, .55, .16, 1);
  static const drawerIn = 218, drawerOut = 166, rail = 216;
  static const disclosure = 208, overlay = 178, dismiss = 116, notice = 182;

  static const ease = Cubic(.18, .78, .22, 1);
  static const glide = Cubic(.19, .38, .22, 1);
  // Emphasized in-place movements; overlay entrance/exit use different timing.
  static const unfold = Curves.easeInOutCubicEmphasized;
  static const retreat = Cubic(.30, 0, 1, 1);

  static bool reduced(BuildContext context) =>
      MediaQuery.maybeDisableAnimationsOf(context) == true ||
      MediaQuery.maybeAccessibleNavigationOf(context) == true;

  static Duration time(BuildContext context, int millis) =>
      reduced(context) ? Duration.zero : Duration(milliseconds: millis);
}

typedef WorkspaceLocation = ({int section, int depth, Object identity});

enum MotionRole { workspace, tab, composition, state }

typedef _Entrance = ({
  Offset from,
  int ms,
  double floor,
  double damping,
  double response,
});

/// One physical split for the navigation column, the Inspector, and overlays.
void slidePanel(
  AnimationController driver, {
  required bool open,
  required Duration duration,
  double? response,
}) {
  retargetMotion(
    driver,
    target: open ? 1 : 0,
    duration: duration,
    damping: 1,
    response: response ?? (open ? 7.40 : 6.65),
  );
}

/// A single clock spans both native phases and stops exactly at 450ms.
class _SettingsClock extends Simulation {
  _SettingsClock(double elapsedUs, {this.reversing = false})
    : _start = elapsedUs / Duration.microsecondsPerSecond;

  static const _end =
      SettingsSceneMotion.endUs / Duration.microsecondsPerSecond;
  final double _start;
  final bool reversing;

  @override
  double x(double time) =>
      ((_start + (reversing ? -time : time)) / _end).clamp(0.0, 1.0);

  @override
  double dx(double time) => isDone(time) ? 0.0 : (reversing ? -1 : 1) / _end;

  @override
  bool isDone(double time) =>
      reversing ? time >= _start : time + _start >= _end;
}

/// One route clock survives the switch of pages. Only the surface marked by
/// WorkspaceBody consumes its frames. Headers, tabs, title bar, hit targets
/// outside that surface and live manager subscriptions stay in place.
/// Ordered tab bodies share the native horizontal timeline, with a viewport
/// inside the page. Non-page changes keep their own, shorter trajectories.
class MotionRegion extends StatefulWidget {
  const MotionRegion({
    super.key,
    required this.route,
    required this.child,
    this.role = MotionRole.state,
    this.enterOnMount = false,
    this.stageChanges = true,
  }) : assert(role != MotionRole.workspace || route is WorkspaceLocation),
       assert(role != MotionRole.tab || route is int);

  final Object route;
  final Widget child;
  final MotionRole role;
  final bool enterOnMount;

  /// A destination can opt out of the scene swap on both sides without
  /// disabling its own selector, dock, disclosure or loading motions.
  final bool stageChanges;

  @override
  State<MotionRegion> createState() => _MotionRegionState();
}

class _MotionRegionState extends State<MotionRegion>
    with SingleTickerProviderStateMixin {
  late final _clock = AnimationController(vsync: this, value: 1);
  bool _started = false;
  bool _reduce = false;
  SurfaceFlight? _flight;
  late final _viewportKey = GlobalKey(debugLabel: 'Scene viewport');
  GlobalKey? _parentViewport;
  GlobalKey get _viewport => _parentViewport ?? _viewportKey;
  GlobalKey? _workspacePaintKey;
  WorkspacePaintFrame? _outgoing;
  int? _paintedTab;
  SettingsSceneRoute _departure = SettingsSceneRoute.peer;
  Offset _incomingFrom = Offset.zero;
  Object? _workspaceRun;
  double _floor = 1;

  bool get _staged =>
      widget.role == MotionRole.workspace || widget.role == MotionRole.tab;

  _Entrance _entrance() {
    switch (widget.role) {
      case MotionRole.workspace:
      case MotionRole.tab:
        throw StateError('Page bodies use the staged Settings transition.');
      case MotionRole.composition:
        return (
          from: const Offset(0, 10),
          ms: MotionSpec.layout,
          damping: .92,
          response: 6.75,
          floor: .92,
        );
      case MotionRole.state:
        return (
          from: const Offset(0, 4),
          ms: MotionSpec.state,
          damping: .99,
          response: 6.7,
          floor: .93,
        );
    }
  }

  double get _elapsed =>
      (_clock.value * SettingsSceneMotion.endUs).roundToDouble();
  bool get _isExit =>
      _outgoing != null && SettingsSceneMotion.outgoingVisible(_elapsed);

  Offset get _position => _staged
      ? _incomingFrom * SettingsSceneMotion.arrivalRemaining(_elapsed)
      : _flight?.at(_clock.value).point ?? Offset.zero;

  void _discardOutgoing() {
    final old = _outgoing;
    _outgoing = null;
    _paintedTab = null;
    if (old != null) {
      // Let the last composited scene finish drawing it before disposal.
      WidgetsBinding.instance.addPostFrameCallback((_) => old.image.dispose());
    }
  }

  SettingsSceneRoute _direction(Object? previous) {
    if (widget.role == MotionRole.tab) {
      final old = _paintedTab ?? previous as int?;
      return old == null || (widget.route as int) > old
          ? SettingsSceneRoute.forward
          : SettingsSceneRoute.back;
    }
    final to = widget.route as WorkspaceLocation;
    final old = previous is WorkspaceLocation ? previous : null;
    if (old == null || old.section != to.section || old.depth == to.depth) {
      return SettingsSceneRoute.peer;
    }
    return to.depth > old.depth
        ? SettingsSceneRoute.forward
        : SettingsSceneRoute.back;
  }

  void _startScene(Object? previous) {
    final mode = _direction(previous);
    final continuingExit = _isExit;
    if (continuingExit && _paintedTab == widget.route) {
      // The original tab is still on screen. Retract that departure instead
      // of drawing a second exit/entry cycle for the same content.
      final token = _workspaceRun = Object();
      _incomingFrom = Offset.zero;
      _clock
          .animateBackWith(_SettingsClock(_elapsed, reversing: true))
          .whenCompleteOrCancel(() {
            if (!identical(token, _workspaceRun)) return;
            _discardOutgoing();
            _clock.value = 1;
          });
      return;
    }
    final redirected = _clock.isAnimating && !continuingExit;
    final current = _position;
    double begin = SettingsSceneMotion.handoffUs.toDouble();

    if (continuingExit) {
      // Use the same retiring pixels and elapsed time for the latest route.
      begin = _elapsed;
    } else {
      _discardOutgoing();
      if (!redirected && previous != null) {
        _outgoing = WorkspacePaintFrame.read(_viewport, _workspacePaintKey);
        if (_outgoing != null) {
          _paintedTab = widget.role == MotionRole.tab ? previous as int : null;
          _departure = mode;
          begin = 0;
        }
      }
    }
    _incomingFrom = redirected ? current : SettingsSceneMotion.arriving(mode);
    _flight = null;
    final token = _workspaceRun = Object();
    _clock.animateWith(_SettingsClock(begin)).whenCompleteOrCancel(() {
      if (identical(token, _workspaceRun)) _discardOutgoing();
    });
  }

  double get _opacity {
    // Let contrast arrive ahead of position, without flashing to a blank body.
    final t = (_clock.value / .51).clamp(0.0, 1.0);
    return _floor + (1 - _floor) * t * t * (3 - 2 * t);
  }

  void _snap() {
    _workspaceRun = null;
    _discardOutgoing();
    if (!_clock.isCompleted) _clock.value = 1;
  }

  void _start(Object? old) {
    if (_reduce || !widget.stageChanges) return;
    if (_staged) {
      _startScene(old);
      return;
    }
    final action = _entrance();
    final pose = _clock.isAnimating ? _flight?.at(_clock.value) : null;
    _floor = pose == null ? action.floor : _opacity;
    final duration = Duration(milliseconds: action.ms);
    _flight = SurfaceFlight(
      origin: pose?.point ?? action.from,
      velocity: pose?.velocity ?? Offset.zero,
      turn: pose == null ? Offset.zero : action.from * .62,
      duration: duration,
      damping: action.damping,
      response: action.response,
    );
    _clock
      ..duration = duration
      ..forward(from: 0);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _parentViewport = widget.role == MotionRole.tab
        ? context
              .dependOnInheritedWidgetOfExactType<_WorkspaceClock>()
              ?.driver
              ._viewport
        : null;
    _reduce = MotionSpec.reduced(context);
    if (_reduce) _snap();
    if (!_started && widget.enterOnMount) _start(null);
    _started = true;
  }

  @override
  void didUpdateWidget(MotionRegion oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.stageChanges ||
        widget.role == MotionRole.workspace && !oldWidget.stageChanges) {
      _snap();
    } else if (oldWidget.route != widget.route) {
      _start(oldWidget.route);
    }
  }

  @override
  void dispose() {
    _workspaceRun = null;
    _discardOutgoing();
    _clock.dispose();
    super.dispose();
  }

  Widget _surface(BuildContext context, Widget child, {GlobalKey? paintKey}) {
    final direction = Directionality.of(context) == TextDirection.rtl ? -1 : 1;
    final surface = AnimatedBuilder(
      animation: _clock,
      child: child,
      builder: (_, content) {
        final point = _position;
        if (paintKey == null) {
          return Transform.translate(
            offset: Offset(point.dx * direction, point.dy),
            child: Opacity(opacity: _opacity, child: content),
          );
        }

        final leaving = _isExit;
        final old = _outgoing;
        final elapsed = _elapsed;
        if (!leaving && old != null) _discardOutgoing();
        return CustomPaint(
          painter: leaving && old != null
              ? WorkspaceExitPainter(
                  frame: old,
                  viewport: _viewport,
                  anchor: paintKey,
                  dx:
                      SettingsSceneMotion.outgoing(_departure, elapsed).dx *
                      direction,
                  opacity: SettingsSceneMotion.outgoingOpacity(
                    _departure,
                    elapsed,
                  ),
                )
              : null,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: leaving && widget.role == MotionRole.tab
                  ? old!.layoutHeight
                  : 0,
            ),
            child: Transform.translate(
              offset: leaving
                  ? Offset.zero
                  : Offset(point.dx * direction, point.dy),
              child: IgnorePointer(
                ignoring: leaving,
                child: ExcludeFocus(
                  excluding: leaving,
                  child: ExcludeSemantics(
                    excluding: leaving,
                    child: Opacity(opacity: leaving ? 0 : 1, child: content),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
    return paintKey == null ? ClipRect(child: surface) : surface;
  }

  @override
  Widget build(BuildContext context) {
    if (!_staged) return _surface(context, widget.child);
    final tab = widget.role == MotionRole.tab;
    return ClipRect(
      key: _viewportKey,
      clipBehavior: _parentViewport == null ? Clip.hardEdge : Clip.none,
      child: _WorkspaceClock(
        driver: this,
        child: tab ? WorkspaceBody(child: widget.child) : widget.child,
      ),
    );
  }
}

class _WorkspaceClock extends InheritedWidget {
  const _WorkspaceClock({required this.driver, required super.child});
  final _MotionRegionState driver;

  @override
  bool updateShouldNotify(_WorkspaceClock oldWidget) =>
      oldWidget.driver != driver;
}

class WorkspaceBody extends StatelessWidget {
  const WorkspaceBody({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final clock = context.dependOnInheritedWidgetOfExactType<_WorkspaceClock>();
    return clock == null
        ? child
        : _WorkspacePaintSlot(driver: clock.driver, child: child);
  }
}

class _WorkspacePaintSlot extends StatefulWidget {
  const _WorkspacePaintSlot({required this.driver, required this.child});

  final _MotionRegionState driver;
  final Widget child;

  @override
  State<_WorkspacePaintSlot> createState() => _WorkspacePaintSlotState();
}

class _WorkspacePaintSlotState extends State<_WorkspacePaintSlot> {
  final _paint = GlobalKey(debugLabel: 'Workspace body paint');

  void _detach(_MotionRegionState previous) {
    if (identical(previous._workspacePaintKey, _paint)) {
      previous._workspacePaintKey = null;
    }
  }

  @override
  void didUpdateWidget(_WorkspacePaintSlot oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.driver, widget.driver)) _detach(oldWidget.driver);
  }

  @override
  void dispose() {
    _detach(widget.driver);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    widget.driver._workspacePaintKey = _paint;
    return widget.driver._surface(
      context,
      WorkspacePaintBoundary(key: _paint, child: widget.child),
      paintKey: _paint,
    );
  }
}

/// One accent in front of the controls. Selection tint belongs to each item,
/// not to a moving rectangle that would highlight intermediate rows.
/// The timing is patterned on Prism's sidebar. Unlike an index tween, both
/// endpoints are sampled on interruption, even when already stretched.
class FluentSelectionTrack extends StatefulWidget {
  const FluentSelectionTrack({
    super.key,
    required this.slot,
    required this.start,
    required this.top,
    required this.length,
    required this.accent,
    required this.duration,
    this.axis = Axis.vertical,
    this.thickness = 3,
    this.explorer,
  });

  final int slot;
  final double start, top, length, thickness;
  final Color accent;
  final Duration duration;
  final Axis axis;
  final ExplorerMotion? explorer;

  double get origin => axis == Axis.vertical ? top : start;
  double get lane => axis == Axis.vertical ? start : top;

  @override
  State<FluentSelectionTrack> createState() => _FluentSelectionTrackState();
}

class _FluentSelectionTrackState extends State<FluentSelectionTrack>
    with SingleTickerProviderStateMixin {
  // Short horizontal controls hand off sooner than a rail or row.
  static const _segmentHead = Interval(0, .72, curve: Cubic(.22, .19, .24, 1));
  static const _segmentTail = Interval(.19, 1, curve: Cubic(.30, .13, .24, 1));
  // The leading tip accelerates out of the old item. The trailing tip
  // waits, then catches it without a hard breakpoint at the new item.
  static const _extend = Interval(0, .6, curve: Cubic(.23, .18, .14, 1));
  static const _gather = Interval(.35, 1, curve: Curves.easeInOutCubic);
  late final _travel = AnimationController(vsync: this, value: 1);
  late double _from = widget.origin;
  late double _until = _from + widget.length;
  bool _firstCue = false;
  int _explorerRevision = -1;
  (double, double)? _painted;

  @override
  void initState() {
    super.initState();
    final explorer = widget.explorer;
    if (explorer == null) return;
    _explorerRevision = explorer.revision;
    if (explorer.firstCue) {
      _firstCue = true;
      _from = widget.origin + widget.length * .22;
      _until = widget.origin + widget.length * .78;
    }
  }

  (double, double) _span(FluentSelectionTrack target) {
    final near = target.origin, far = near + target.length;
    final phase = target.explorer?.phase ?? _travel.value;
    if (phase == 1) return (near, far);
    if (_firstCue) {
      final t = target.explorer?.firstCueProgress ?? phase;
      return (_from + (near - _from) * t, _until + (far - _until) * t);
    }

    // When reversing onto a destination almost covered by the existing
    // ribbon, retract both ends together. The shared final residual can
    // otherwise make the far tip grow for one frame before it contracts.
    if (target.explorer != null &&
        _until - _from > target.length * 1.8 &&
        near >= _from - 3 &&
        far <= _until + 3) {
      final shrink = Curves.easeOut.transform(phase);
      final t = .88 * shrink + .12 * phase;
      return (_from + (near - _from) * t, _until + (far - _until) * t);
    }

    // On a rapid return the destination can already lie inside the ribbon.
    // In that case retract immediately, without a second trailing delay.
    final short = target.axis == Axis.horizontal && target.length <= 20;
    // Reserve a small residual for the shared final frame of an explorer
    // handoff. Rail and other standalone selectors keep their own timing.
    final end = target.explorer == null ? 0.0 : .12;
    final head =
        (1 - end) * (short ? _segmentHead : _extend).transform(phase) +
        phase * end;
    final tail =
        (1 - end) * (short ? _segmentTail : _gather).transform(phase) +
        phase * end;
    var a = _from + (near - _from) * (far > _until ? tail : head);
    var b = _until + (far - _until) * (near < _from ? tail : head);
    // A distant settings item or Home/End must not draw a window-tall line.
    final limit = target.length + (target.axis == Axis.vertical ? 70 : 96);
    if (b - a > limit) {
      if (far > _until) {
        a = b - limit;
      } else {
        b = a + limit;
      }
    }
    return (a, b);
  }

  @override
  void didUpdateWidget(FluentSelectionTrack oldWidget) {
    super.didUpdateWidget(oldWidget);
    final explorer = widget.explorer;
    if (explorer != null) {
      if (_explorerRevision != explorer.revision ||
          oldWidget.slot != widget.slot) {
        _explorerRevision = explorer.revision;
        _firstCue = false;
        final crossingLanes =
            oldWidget.slot != widget.slot &&
            widget.axis == Axis.horizontal &&
            oldWidget.lane != widget.lane;
        final middle = widget.origin + widget.length / 2;
        final (a, b) =
            _painted ?? (widget.origin, widget.origin + widget.length);
        _from = crossingLanes ? middle : a;
        _until = crossingLanes ? middle : b;
      } else if (oldWidget.origin != widget.origin) {
        final layoutShift = widget.origin - oldWidget.origin;
        _from += layoutShift;
        _until += layoutShift;
      }
      return;
    }
    // Stay on the footer during a gallery reflow. Never fly across previews.
    if (widget.axis == Axis.horizontal &&
        oldWidget.axis == widget.axis &&
        oldWidget.slot != widget.slot &&
        oldWidget.lane != widget.lane &&
        widget.duration != Duration.zero) {
      _firstCue = false;
      // Crossing rows: grow from the centre of the new footer. A travelling
      // horizontal bar would otherwise sweep over unrelated live previews.
      _from = _until = widget.origin + widget.length / 2;
      _travel
        ..duration = const Duration(milliseconds: MotionSpec.state)
        ..forward(from: 0);
    } else if (widget.duration == Duration.zero ||
        oldWidget.axis != widget.axis ||
        oldWidget.lane != widget.lane ||
        oldWidget.length != widget.length ||
        (oldWidget.slot == widget.slot && oldWidget.origin != widget.origin)) {
      _firstCue = false;
      if (!_travel.isCompleted) _travel.value = 1;
    } else if (oldWidget.slot != widget.slot) {
      final (a, b) = _span(oldWidget);
      _firstCue = false;
      _from = a;
      _until = b;
      _travel
        ..duration = widget.duration
        ..forward(from: 0);
    }
  }

  @override
  void dispose() {
    _travel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: widget.explorer ?? _travel,
    child: IgnorePointer(
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: widget.accent,
          borderRadius: BorderRadius.circular(widget.thickness / 2),
        ),
      ),
    ),
    builder: (_, child) {
      final (a, b) = _painted = _span(widget);
      final vertical = widget.axis == Axis.vertical;
      return PositionedDirectional(
        start: vertical ? widget.start : a,
        top: vertical ? a : widget.top,
        width: vertical ? widget.thickness : b - a,
        height: vertical ? b - a : widget.thickness,
        child: child!,
      );
    },
  );
}

/// An edge panel has one controller for its position, hit area and scrim.
/// Opposite commands use the current controller value, never a second drawer.
class EdgeMotionDrawer extends StatefulWidget {
  const EdgeMotionDrawer({
    super.key,
    required this.open,
    required this.enabled,
    required this.openTime,
    required this.closeTime,
    required this.dismissLabel,
    required this.onDismiss,
    required this.child,
  });
  final bool open, enabled;
  final Duration openTime, closeTime;
  final String dismissLabel;
  final VoidCallback onDismiss;
  final Widget child;

  @override
  State<EdgeMotionDrawer> createState() => _EdgeMotionDrawerState();
}

class _EdgeMotionDrawerState extends State<EdgeMotionDrawer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _progress;

  @override
  void initState() {
    super.initState();
    _progress = AnimationController(
      vsync: this,
      value: widget.open && widget.enabled ? 1 : 0,
    );
  }

  @override
  void didUpdateWidget(covariant EdgeMotionDrawer oldWidget) {
    super.didUpdateWidget(oldWidget);
    final opening = widget.enabled && widget.open;
    final time = opening ? widget.openTime : widget.closeTime;
    final target = opening ? 1.0 : 0.0;
    if (!widget.enabled || time == Duration.zero) {
      _progress.value = target;
    } else if (oldWidget.enabled != widget.enabled ||
        oldWidget.open != widget.open) {
      slidePanel(_progress, open: opening, duration: time);
    }
  }

  @override
  void dispose() {
    _progress.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _progress,
    child: widget.child,
    builder: (_, child) {
      final value = _progress.value;
      if (!widget.enabled || (!widget.open && value == 0)) {
        return const SizedBox.shrink();
      }
      return ClipRect(
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (widget.open)
              ModalBarrier(
                color: Color.fromARGB((36 * value).round(), 0, 0, 0),
                dismissible: true,
                semanticsLabel: widget.dismissLabel,
                onDismiss: widget.onDismiss,
              )
            else
              IgnorePointer(
                child: ColoredBox(
                  color: Color.fromARGB((36 * value).round(), 0, 0, 0),
                ),
              ),
            PositionedDirectional(
              start: 0,
              top: 0,
              bottom: 0,
              width: 204,
              child: FractionalTranslation(
                translation: Offset(
                  (value - 1) *
                      (Directionality.of(context) == TextDirection.ltr
                          ? 1
                          : -1),
                  0,
                ),
                child: AbsorbPointer(
                  absorbing: !widget.open,
                  child: ExcludeSemantics(
                    excluding: !widget.open,
                    child: ExcludeFocus(excluding: !widget.open, child: child!),
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    },
  );
}

/// Fixed navigation choices, not closable document tabs. The library owns
/// focus appearance and narrow overflow; the indicator uses painted text bounds.
class FluentSectionTabs extends StatefulWidget {
  const FluentSectionTabs({
    super.key,
    required this.labels,
    this.ids,
    required this.selected,
    required this.onChanged,
    required this.duration,
  });
  final List<String> labels;
  final List<String>? ids;
  final int selected;
  final ValueChanged<int> onChanged;
  final Duration duration;

  @override
  State<FluentSectionTabs> createState() => _FluentSectionTabsState();
}

class _FluentSectionTabsState extends State<FluentSectionTabs> {
  final _focus = <String, FocusNode>{};
  final _paneKey = GlobalKey(debugLabel: 'Fluent section tabs');
  final _stripKey = GlobalKey(debugLabel: 'Section tab underline');
  ({int slot, double start})? _mark, _painted;
  bool _measurePending = false;

  void _labelPainted(String id, RenderBox label) {
    if (widget.selected >= widget.labels.length ||
        id != _identity(widget.selected)) {
      return;
    }
    final strip = _stripKey.currentContext?.findRenderObject();
    if (strip is! RenderBox || !strip.hasSize || !label.hasSize) return;
    // Fluent may paint the same title widget in an overflow flyout. Only the
    // actual label painted inside this strip can drive its underline.
    RenderObject? ancestor = label.parent;
    while (ancestor != null && !identical(ancestor, strip)) {
      ancestor = ancestor.parent;
    }
    if (ancestor == null) return;
    final center = label
        .localToGlobal(Offset(label.size.width / 2, 0), ancestor: strip)
        .dx;
    if (!center.isFinite || center < 0 || center > strip.size.width) return;
    final start = Directionality.of(context) == TextDirection.rtl
        ? strip.size.width - center
        : center;
    _painted = (slot: widget.selected, start: start - 10);
    if (_measurePending || _painted == _mark) return;
    _measurePending = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _measurePending = false;
      if (!mounted || _painted?.slot != widget.selected || _mark == _painted) {
        return;
      }
      setState(() => _mark = _painted);
    });
  }

  FocusNode _focusFor(String label) =>
      _focus.putIfAbsent(label, () => FocusNode(debugLabel: label));

  int? _requestedFocus;
  String _identity(int i) => widget.ids?[i] ?? widget.labels[i];

  @override
  void didUpdateWidget(covariant FluentSectionTabs oldWidget) {
    super.didUpdateWidget(oldWidget);
    final next = _requestedFocus;
    if (next == null ||
        next != widget.selected ||
        next >= widget.labels.length) {
      return;
    }
    _requestedFocus = null;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && widget.selected == next) {
        final focus = _focusFor(_identity(next));
        if (focus.context != null) focus.requestFocus();
      }
    });
  }

  void _step(int offset) {
    final next = (widget.selected + offset)
        .clamp(0, widget.labels.length - 1)
        .toInt();
    if (next == widget.selected) return;
    _requestedFocus = next;
    widget.onChanged(next);
  }

  @override
  void dispose() {
    for (final node in _focus.values) {
      node.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.labels.isEmpty) return const SizedBox.shrink();
    final height = math.max(
      42.0,
      MediaQuery.textScalerOf(context).scale(14) + 24,
    );
    final ltr = Directionality.of(context) == TextDirection.ltr;
    return LayoutBuilder(
      builder: (context, _) {
        return SizedBox(
          key: _stripKey,
          height: height,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Stack(
              fit: StackFit.expand,
              children: [
                CallbackShortcuts(
                  bindings: {
                    const SingleActivator(LogicalKeyboardKey.arrowLeft): () =>
                        _step(ltr ? -1 : 1),
                    const SingleActivator(LogicalKeyboardKey.arrowRight): () =>
                        _step(ltr ? 1 : -1),
                  },
                  child: NavigationPaneTheme.merge(
                    data: const NavigationPaneThemeData(
                      backgroundColor: Colors.transparent,
                    ),
                    child: NavigationView(
                      contentShape: const RoundedRectangleBorder(),
                      paneBodyBuilder: (_, _) => const SizedBox.shrink(),
                      pane: _FixedTopPane(
                        stableKey: _paneKey,
                        height: height,
                        selected: widget.selected,
                        onChanged: widget.onChanged,
                        items: [
                          for (final (i, label) in widget.labels.indexed)
                            PaneItem(
                              key: ValueKey(_identity(i)),
                              title: _PaintedLabel(
                                onPaint: (box) =>
                                    _labelPainted(_identity(i), box),
                                child: Text(label),
                              ),
                              semanticLabel: label,
                              focusNode: _focusFor(_identity(i)),
                              body: const SizedBox.shrink(),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
                if (_mark case final mark?)
                  FluentSelectionTrack(
                    key: const ValueKey('section-selection-track'),
                    slot: mark.slot,
                    axis: Axis.horizontal,
                    start: mark.start,
                    top: height - 5,
                    length: 20,
                    duration: widget.duration,
                    accent: context.tokens.highContrast
                        ? FluentTheme.of(context).accentColor
                        : FluentTheme.of(context).accentColor.defaultBrushFor(
                            FluentTheme.of(context).brightness,
                          ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _FixedTopPane extends NavigationPane {
  _FixedTopPane({
    required this.stableKey,
    required double height,
    required super.selected,
    required super.onChanged,
    required super.items,
  }) : super(
         displayMode: PaneDisplayMode.top,
         toggleable: false,
         size: NavigationPaneSize(topHeight: height),
         buildTopOverflowButton: (openFlyout) => KeyedSubtree(
           key: const ValueKey('section-tab-overflow'),
           child: NavigationPane.defaultBuildTopOverflowButton(openFlyout),
         ),
         indicator: const _BlankPaneIndicator(),
       );

  final GlobalKey stableKey;

  // fluent_ui uses the pane key for the whole top bar. Keep it across selection
  // changes so the native sticky indicator and keyboard focus can continue.
  @override
  GlobalKey get paneKey => stableKey;
}

/// The library still owns item selection, focus, semantics and overflow.
/// It normally shrinks the old and grows the new underline with a gap.
class _BlankPaneIndicator extends NavigationIndicator {
  const _BlankPaneIndicator();

  @override
  NavigationIndicatorState<_BlankPaneIndicator> createState() =>
      _BlankPaneIndicatorState();
}

class _BlankPaneIndicatorState
    extends NavigationIndicatorState<_BlankPaneIndicator> {
  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}

/// Reports actual painted text bounds without a GlobalKey. Each native
/// overflow copy gets a distinct RenderBox; the strip filters its ancestry.
class _PaintedLabel extends SingleChildRenderObjectWidget {
  const _PaintedLabel({required this.onPaint, required super.child});
  final ValueChanged<RenderBox> onPaint;

  @override
  RenderProxyBox createRenderObject(BuildContext context) =>
      _PaintedLabelBox(onPaint);

  @override
  void updateRenderObject(
    BuildContext context,
    covariant _PaintedLabelBox renderObject,
  ) {
    renderObject.onPaint = onPaint;
  }
}

class _PaintedLabelBox extends RenderProxyBox {
  _PaintedLabelBox(this.onPaint);
  ValueChanged<RenderBox> onPaint;

  @override
  void paint(PaintingContext context, Offset offset) {
    super.paint(context, offset);
    onPaint(this);
  }
}
