import 'dart:ui' as viewer_ui;

import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter/gestures.dart' show kPrimaryMouseButton, kTouchSlop;

import '../../domain/instance_state.dart';
import '../../explorer_motion.dart';
import '../../l10n/locale_policy.dart';
import '../../motion_presence.dart';
import '../../pane_motion.dart';
import '../../presentation/manager_controls.dart';
import '../../presentation/manager_text.dart';

IconData _powerIcon(PowerPhase phase) => switch (phase) {
  PowerPhase.online => WindowsIcons.check_mark,
  PowerPhase.offline => WindowsIcons.power_button,
  PowerPhase.stopping => WindowsIcons.stop,
  PowerPhase.failed || PowerPhase.createFailed => WindowsIcons.warning,
  PowerPhase.createCanceled => WindowsIcons.info,
  PowerPhase.starting || PowerPhase.creating => WindowsIcons.sync,
  _ => WindowsIcons.info,
};

// Interpolate opaque neutral tones instead of lerping through transparent
// black. Press/hover must not obscure the accent or imply a second selection.
Color _choiceFill(bool dark, bool selected, bool hovered) {
  if (selected) return dark ? const Color(0xff2d2d2d) : const Color(0xffeeeeee);
  final hover = dark ? const Color(0xff232323) : const Color(0xfff6f6f6);
  return hovered ? hover : hover.withValues(alpha: 0);
}

class PowerMark extends StatelessWidget {
  final InstancePower value;
  const PowerMark(this.value, {super.key});
  @override
  Widget build(BuildContext context) {
    final phase = value.phase, color = secondaryInk(context);
    return MotionRegion(
      route: phase,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          WindowsIcon(_powerIcon(phase), size: 12, color: color),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              context.strings.powerLabel(phase),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: color, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }
}

class DeviceOutline extends StatelessWidget {
  final bool portrait;
  final Color color;
  final double scale;
  const DeviceOutline({
    super.key,
    required this.portrait,
    required this.color,
    this.scale = 1,
  });

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size(43 * scale, 34 * scale),
    painter: _OutlinePainter(portrait, color),
  );
}

class _OutlinePainter extends CustomPainter {
  final bool portrait;
  final Color color;
  const _OutlinePainter(this.portrait, this.color);
  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / 43;
    canvas.save();
    canvas.scale(scale);
    final p = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;
    final screen = portrait
        ? const Rect.fromLTWH(13, 2, 17, 29)
        : const Rect.fromLTWH(4, 4, 35, 23);
    canvas.drawRRect(
      RRect.fromRectAndRadius(screen, const Radius.circular(3.5)),
      p,
    );
    if (portrait) {
      canvas.drawLine(const Offset(19, 27), const Offset(24, 27), p);
    } else {
      canvas.drawLine(const Offset(21.5, 27), const Offset(21.5, 30), p);
      canvas.drawLine(const Offset(16, 30), const Offset(27, 30), p);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_OutlinePainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.portrait != portrait;
}

/// Local feedback on down, semantic activation only on an accepted tap.
/// Keep Flutter's gesture arena: scrolling or pressing a nested action cancels
/// the row tap, and moving the mouse over rows never rebuilds the Shell.
class InstanceHit extends StatefulWidget {
  const InstanceHit({
    super.key,
    required this.selected,
    required this.onTap,
    required this.child,
    this.gallery = false,
    this.selectionMotion,
    this.selectionId,
    this.onSecondaryTap,
  });

  final bool selected, gallery;
  final ExplorerMotion? selectionMotion;
  final int? selectionId;
  final ValueChanged<TapUpDetails> onTap;
  final ValueChanged<TapUpDetails>? onSecondaryTap;
  final Widget child;

  @override
  State<InstanceHit> createState() => _HitState();
}

class _HitState extends State<InstanceHit> {
  bool _hovered = false;
  int? _pointer;
  Offset _down = Offset.zero;
  bool _dragged = false;
  Color? _lastFill;
  bool _animateFill = false;

  void _release() {
    if (_pointer != null) setState(() => _pointer = null);
  }

  @override
  Widget build(BuildContext context) {
    final dark = FluentTheme.of(context).brightness == Brightness.dark;
    final pressed = _pointer != null;
    final motion = widget.selectionMotion;
    final id = widget.selectionId;
    final shared = motion != null && id != null;
    final reduced = MotionSpec.reduced(context);
    final immediate = pressed || !shared && widget.selected || reduced;
    final fill = pressed
        ? (dark ? const Color(0xff313131) : const Color(0xffebebeb))
        : _choiceFill(dark, !shared && widget.selected, _hovered);
    final previous = _lastFill;
    _lastFill = fill;
    // A new row or tile is usually idle. Keep its ink static until it
    // needs to interpolate, rather than creating an animation per sliver cell.
    _animateFill =
        !reduced &&
        (_animateFill || !immediate && previous != null && previous != fill);
    Widget ink(Color color, Widget? child) => DecoratedBox(
      decoration: BoxDecoration(
        color: color,
        borderRadius: const BorderRadius.all(Radius.circular(4)),
      ),
      child: child,
    );

    final tint = shared && !pressed && motion.paints(id)
        ? AnimatedBuilder(
            animation: motion,
            builder: (_, _) => DecoratedBox(
              key: const ValueKey('explorer-selection-tint'),
              decoration: BoxDecoration(
                color: _choiceFill(
                  dark,
                  true,
                  false,
                ).withValues(alpha: motion.tint(id)),
                borderRadius: const BorderRadius.all(Radius.circular(4)),
              ),
            ),
          )
        : null;
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: Listener(
        onPointerDown: (e) {
          if (e.buttons != kPrimaryMouseButton || _pointer != null) return;
          _down = e.position;
          _dragged = false;
          setState(() => _pointer = e.pointer);
        },
        onPointerMove: (e) {
          if (e.pointer == _pointer &&
              (e.position - _down).distance >
                  (e.kind == viewer_ui.PointerDeviceKind.mouse
                      ? 5
                      : kTouchSlop)) {
            _dragged = true;
            _release();
          }
        },
        onPointerCancel: (e) {
          if (e.pointer == _pointer) _release();
        },
        onPointerUp: (e) {
          if (e.pointer == _pointer) _release();
        },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          excludeFromSemantics: true,
          onTapUp: (tap) {
            if (!_dragged) widget.onTap(tap);
          },
          onTapCancel: _release,
          onSecondaryTapUp: widget.onSecondaryTap,
          child: Stack(
            fit: StackFit.passthrough,
            children: [
              Positioned(
                left: widget.gallery ? 6 : 0,
                right: widget.gallery ? 6 : 0,
                top: widget.gallery ? null : 1,
                bottom: widget.gallery ? 2 : 1,
                height: widget.gallery ? 49 : null,
                child: _animateFill
                    ? TweenAnimationBuilder<Color?>(
                        tween: ColorTween(begin: previous ?? fill, end: fill),
                        duration: immediate
                            ? Duration.zero
                            : const Duration(milliseconds: MotionSpec.quick),
                        curve: MotionSpec.ease,
                        child: tint,
                        builder: (_, color, child) => ink(color!, child),
                      )
                    : ink(fill, tint),
              ),
              // The image itself is a stable reference. Move only a table
              // row's foreground; gallery pressure lives in its footer tint.
              if (widget.gallery)
                widget.child
              else
                PressureMotion(
                  pressed: pressed,
                  row: true,
                  child: widget.child,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
