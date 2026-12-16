import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter/gestures.dart' show kPrimaryMouseButton, kTouchSlop;

import 'motion_trajectory.dart';
import 'pane_motion.dart';

/// Transient inline content participates in layout; a floating notification
/// has no effect on layout. Neither keeps a second actionable child alive.
enum PresenceKind { inline, notice }

class MotionPresence extends StatefulWidget {
  const MotionPresence({
    super.key,
    required this.child,
    this.kind = PresenceKind.inline,
    this.enterOnMount = false,
  });

  final Widget? child;
  final PresenceKind kind;
  final bool enterOnMount;

  @override
  State<MotionPresence> createState() => _MotionPresenceState();
}

class _MotionPresenceState extends State<MotionPresence>
    with SingleTickerProviderStateMixin {
  late final _clock = AnimationController(
    vsync: this,
    value: widget.enterOnMount || widget.child == null ? 0 : 1,
  );
  late final _visibility = CurvedAnimation(
    parent: _clock,
    curve: widget.kind == PresenceKind.inline
        ? MotionSpec.unfold
        : MotionSpec.glide,
    reverseCurve: MotionSpec.retreat.flipped,
  );

  Widget? _retiring;
  bool _reduced = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduced = MotionSpec.reduced(context);
    if (_reduced) {
      _retiring = null;
      _clock.value = widget.child == null ? 0 : 1;
    } else if (!_clock.isAnimating &&
        _clock.isDismissed &&
        widget.child != null) {
      _play();
    }
  }

  @override
  void didUpdateWidget(MotionPresence oldWidget) {
    super.didUpdateWidget(oldWidget);
    if ((widget.child == null) == (oldWidget.child == null)) return;
    _retiring = widget.child == null && !_reduced ? oldWidget.child : null;
    _play();
  }

  void _play() {
    if (_reduced) {
      _clock.value = widget.child == null ? 0 : 1;
      return;
    }
    final inline = widget.kind == PresenceKind.inline;
    _clock
      ..duration = Duration(
        milliseconds: inline ? MotionSpec.disclosure : MotionSpec.notice,
      )
      ..reverseDuration = Duration(
        milliseconds: inline ? MotionSpec.drawerOut : MotionSpec.dismiss,
      );
    if (widget.child != null) {
      _clock.forward();
    } else {
      _clock.reverse().whenCompleteOrCancel(() {
        if (mounted && _clock.isDismissed && _retiring != null) {
          setState(() => _retiring = null);
        }
      });
    }
  }

  @override
  void dispose() {
    _retiring = null;
    _visibility.dispose();
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final content = widget.child ?? _retiring;
    if (content == null) return const SizedBox.shrink();
    final closing = widget.child == null;
    return IgnorePointer(
      ignoring: closing,
      child: ExcludeFocus(
        excluding: closing,
        child: ExcludeSemantics(
          excluding: closing,
          child: AnimatedBuilder(
            animation: _visibility,
            child: content,
            builder: (context, child) {
              final t = _visibility.value;
              if (widget.kind == PresenceKind.notice) {
                return Transform.translate(
                  offset: Offset(0, (1 - t) * 12),
                  child: Opacity(opacity: t, child: child),
                );
              }
              return ClipRect(
                child: Align(
                  alignment: AlignmentDirectional.topStart,
                  heightFactor: t,
                  child: Opacity(
                    opacity: (.28 + t * 1.2).clamp(0.0, 1.0),
                    child: child,
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

/// Add a pressure response without a gesture recognizer, extra focus target,
/// activation delay, or disabled-state animation. Native Fluent controls
/// continue to own hover, keyboard, semantics, and the actual command.
class CommandPressure extends StatefulWidget {
  const CommandPressure({
    super.key,
    required this.enabled,
    required this.child,
  });
  final bool enabled;
  final Widget child;

  @override
  State<CommandPressure> createState() => _CommandPressureState();
}

class _CommandPressureState extends State<CommandPressure> {
  int? _pointer;
  Offset _origin = Offset.zero;

  @override
  void didUpdateWidget(CommandPressure oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.enabled) _pointer = null;
  }

  void _release(PointerEvent e) {
    if (_pointer == e.pointer) setState(() => _pointer = null);
  }

  @override
  Widget build(BuildContext context) => Listener(
    onPointerDown: (e) {
      if (!widget.enabled ||
          _pointer != null ||
          e.buttons != kPrimaryMouseButton) {
        return;
      }
      _origin = e.position;
      setState(() => _pointer = e.pointer);
    },
    onPointerMove: (e) {
      if ((e.position - _origin).distance > kTouchSlop) _release(e);
    },
    onPointerCancel: _release,
    onPointerUp: _release,
    child: PressureMotion(pressed: _pointer != null, child: widget.child),
  );
}

class PressureMotion extends StatefulWidget {
  const PressureMotion({
    super.key,
    required this.pressed,
    this.row = false,
    required this.child,
  });

  final bool pressed;
  final bool row;
  final Widget child;

  @override
  State<PressureMotion> createState() => _PressureMotionState();
}

class _PressureMotionState extends State<PressureMotion>
    with SingleTickerProviderStateMixin {
  late final _depth = AnimationController.unbounded(vsync: this, value: 0);
  bool _reduced = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduced = MotionSpec.reduced(context);
    if (_reduced != reduced || (widget.pressed && !_depth.isAnimating)) {
      _reduced = reduced;
      _retarget();
    }
  }

  @override
  void didUpdateWidget(PressureMotion oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.pressed != oldWidget.pressed) _retarget();
  }

  void _retarget() {
    if (_reduced) {
      _depth.value = 0;
      return;
    }
    final press = widget.pressed;
    retargetMotion(
      _depth,
      target: press ? 1 : 0,
      duration: Duration(
        milliseconds: press ? MotionSpec.press : MotionSpec.release,
      ),
      damping: press ? .99 : .82,
      response: press ? 5.75 : 6.75,
    );
  }

  @override
  void dispose() {
    _depth.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _depth,
    child: widget.child,
    builder: (_, content) {
      final amount = _depth.value.clamp(-.08, 1.08);
      return widget.row
          ? Transform.translate(
              offset: Offset(0, amount * 1.25),
              transformHitTests: false,
              child: content,
            )
          : Transform.scale(
              scale: 1 - .027 * amount,
              transformHitTests: false,
              child: content,
            );
    },
  );
}
