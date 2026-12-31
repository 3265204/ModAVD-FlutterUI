import 'dart:async';
import 'dart:ui' show ImageFilter;

import 'package:fluent_ui/fluent_ui.dart';

import 'brand.dart';
import 'pane_motion.dart';
import 'presentation/manager_typography.dart';

const BoxConstraints managerDialogConstraints = BoxConstraints(
  maxWidth: 448,
  maxHeight: 756,
);

/// Results are available on pop. Editable controls must outlive the exit
/// frames, so their owner can dispose them separately in [onClosed].
Future<T?> showManagerDialog<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  VoidCallback? onClosed,
}) {
  final navigator = Navigator.of(context, rootNavigator: true);
  final route = _ManagerDialogRoute<T>(
    context: context,
    builder: builder,
    themes: InheritedTheme.capture(from: context, to: navigator.context),
    barrierColor: context.tokens.dialogBarrier,
    transitionDuration: MotionSpec.time(context, MotionSpec.overlay),
    exit: MotionSpec.time(context, MotionSpec.dismiss),
  );
  if (onClosed != null) {
    unawaited(route.completed.then<void>((_) => onClosed()));
  }
  return navigator.push<T>(route);
}

// Retain Fluent's barrier, SafeArea, keyboard dismissal, and focus scope.
class _ManagerDialogRoute<T> extends FluentDialogRoute<T> {
  _ManagerDialogRoute({
    required super.context,
    required super.builder,
    required super.themes,
    required super.barrierColor,
    required super.transitionDuration,
    required this.exit,
  }) : super(barrierDismissible: false, transitionBuilder: _dialogTransition);

  final Duration exit;

  @override
  Duration get reverseTransitionDuration => exit;
}

class ManagerDialog extends StatelessWidget {
  const ManagerDialog({
    super.key,
    this.title,
    this.content,
    this.actions,
    this.style,
    this.constraints = managerDialogConstraints,
  });

  final Widget? title;
  final Widget? content;
  final List<Widget>? actions;
  final ContentDialogThemeData? style;
  final BoxConstraints constraints;

  @override
  Widget build(BuildContext context) {
    final theme = FluentTheme.of(context);
    final tokens = context.tokens;
    final winUiDefaults = ContentDialogThemeData(
      decoration: BoxDecoration(
        color: tokens.highContrast ? tokens.flyoutFill : theme.menuColor,
        borderRadius: BorderRadius.circular(tokens.dialogRadius),
        border: Border.all(
          color: tokens.flyoutStroke,
          width: tokens.strokeWidth,
        ),
        boxShadow: tokens.highContrast
            ? null
            : tokens.isClassic
            ? tokens.flyoutShadows
            : kElevationToShadow[6],
      ),
      actionsDecoration: BoxDecoration(
        color: tokens.highContrast
            ? tokens.cardFill
            : tokens.isClassic
            ? tokens.cardSecondaryFill
            : theme.micaBackgroundColor,
        border: Border(
          top: BorderSide(
            color: tokens.dividerStroke,
            width: tokens.strokeWidth,
          ),
        ),
        borderRadius: BorderRadius.vertical(
          bottom: Radius.circular(tokens.dialogRadius),
        ),
      ),
      padding: const EdgeInsets.all(24),
      titlePadding: const EdgeInsetsDirectional.only(bottom: 12),
      actionsPadding: const EdgeInsets.all(24),
      actionsSpacing: 8,
      titleStyle: TextStyle(
        fontFamily: ManagerTypography.latin,
        fontFamilyFallback: ManagerTypography.fallback,
        fontVariations: ManagerTypography.semibold,
        fontSize: 20,
        height: 1.4,
        fontWeight: FontWeight.w600,
        color: tokens.titleBarActiveInk,
      ),
      bodyStyle: TextStyle(
        fontFamily: ManagerTypography.latin,
        fontFamilyFallback: ManagerTypography.fallback,
        fontVariations: ManagerTypography.regular,
        fontSize: 14,
        height: 1.45,
        fontWeight: FontWeight.w400,
        color: tokens.titleBarActiveInk,
      ),
    );
    final resolvedStyle = winUiDefaults.merge(theme.dialogTheme).merge(style);
    final effectiveActions = switch (actions) {
      final list? when list.length == 1 => <Widget>[
        Row(
          children: [
            const Expanded(child: SizedBox()),
            const SizedBox(width: 8),
            Expanded(child: list.first),
          ],
        ),
      ],
      _ => actions,
    };
    return ContentDialog(
      constraints: constraints,
      title: title,
      content: content,
      actions: effectiveActions,
      style: resolvedStyle,
    );
  }
}

Widget _dialogTransition(
  BuildContext context,
  Animation<double> animation,
  Animation<double> secondary,
  Widget child,
) {
  final height = MediaQuery.sizeOf(context).height;
  final maxHeight = (height - 72).clamp(240.0, 640.0);
  final reduced = MotionSpec.reduced(context);
  final highContrast = context.tokens.highContrast;
  final dialog = _OverlaySurface(
    animation: animation,
    child: Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: maxHeight),
          child: child,
        ),
      ),
    ),
  );
  if (highContrast) return dialog;
  return AnimatedBuilder(
    animation: animation,
    child: dialog,
    builder: (_, content) {
      final t = reduced ? 1.0 : Curves.easeOutCubic.transform(animation.value);
      final sigma = 10.0 * t;
      if (sigma <= 0.01) return content!;
      return BackdropFilter(
        filter: ImageFilter.blur(
          sigmaX: sigma,
          sigmaY: sigma,
          tileMode: TileMode.clamp,
        ),
        child: content,
      );
    },
  );
}

ShapeBorder managerMenuShape(BuildContext context) {
  final tokens = context.tokens;
  return RoundedRectangleBorder(
    borderRadius: BorderRadius.all(Radius.circular(tokens.cardRadius)),
    side: BorderSide(color: tokens.flyoutStroke, width: tokens.strokeWidth),
  );
}

/// Placement is resolved by Fluent, including flips near a screen edge.
/// Fluent fades the flyout itself; this builder only moves its contents.
Widget managerFlyoutTransition(
  BuildContext context,
  Animation<double> animation,
  FlyoutPlacementMode placement,
  Widget child,
) => _OverlaySurface(animation: animation, placement: placement, child: child);

class _OverlaySurface extends StatefulWidget {
  const _OverlaySurface({
    required this.animation,
    this.placement,
    required this.child,
  });

  final Animation<double> animation;
  final FlyoutPlacementMode? placement;
  final Widget child;

  @override
  State<_OverlaySurface> createState() => _OverlaySurfaceState();
}

class _OverlaySurfaceState extends State<_OverlaySurface> {
  // Keep the curve object for the lifetime of the route. Closing before
  // entry completes then reverses from exactly the last painted sample.
  late CurvedAnimation _travel = _curve();
  // For a modal the contrast lands first; its position still glides.
  late CurvedAnimation _effect = _effectCurve();

  CurvedAnimation _effectCurve() => CurvedAnimation(
    parent: widget.animation,
    curve: MotionSpec.revealEffect,
    reverseCurve: Curves.easeOutQuad.flipped,
  );

  CurvedAnimation _curve() => CurvedAnimation(
    parent: widget.animation,
    curve: widget.placement == null ? MotionSpec.modalIn : MotionSpec.popover,
    reverseCurve: MotionSpec.retreat.flipped,
  );

  @override
  void didUpdateWidget(_OverlaySurface oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.animation != widget.animation) {
      _travel.dispose();
      _effect.dispose();
      _travel = _curve();
      _effect = _effectCurve();
    }
  }

  @override
  void dispose() {
    _travel.dispose();
    _effect.dispose();
    super.dispose();
  }

  Offset get _origin => switch (widget.placement) {
    null => const Offset(0, 9),
    FlyoutPlacementMode.rightTop ||
    FlyoutPlacementMode.rightCenter ||
    FlyoutPlacementMode.rightBottom => const Offset(-6, 0),
    FlyoutPlacementMode.leftTop ||
    FlyoutPlacementMode.leftCenter ||
    FlyoutPlacementMode.leftBottom => const Offset(6, 0),
    FlyoutPlacementMode.topLeft ||
    FlyoutPlacementMode.topCenter ||
    FlyoutPlacementMode.topRight => const Offset(0, 6),
    _ => const Offset(0, -6),
  };

  @override
  Widget build(BuildContext context) {
    final reduced = MotionSpec.reduced(context);
    final modal = widget.placement == null;
    return AnimatedBuilder(
      animation: _travel,
      child: widget.child,
      builder: (context, child) {
        final leaving =
            _travel.status == AnimationStatus.reverse ||
            _travel.status == AnimationStatus.dismissed;
        final t = reduced ? 1.0 : _travel.value;
        return IgnorePointer(
          ignoring: leaving,
          child: ExcludeFocus(
            excluding: leaving,
            child: ExcludeSemantics(
              excluding: leaving,
              child: Transform.translate(
                offset: _origin * (1 - t),
                child: modal
                    ? Opacity(
                        opacity: reduced ? 1.0 : _effect.value,
                        child: Transform.scale(
                          scale: .977 + .023 * t,
                          child: child,
                        ),
                      )
                    : child,
              ),
            ),
          ),
        );
      },
    );
  }
}
