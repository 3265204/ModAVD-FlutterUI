import 'package:fluent_ui/fluent_ui.dart';

import '../brand.dart';
import '../motion_overlays.dart';
import '../motion_presence.dart';
import '../pane_motion.dart';
import 'manager_combo_box.dart';
import 'manager_typography.dart';

const gap8 = SizedBox(height: 8),
    gap12 = SizedBox(height: 12),
    gap20 = SizedBox(height: 20);
const space8 = SizedBox(width: 8), space12 = SizedBox(width: 12);

Color secondaryInk(BuildContext context) =>
    FluentTheme.of(context).resources.textFillColorSecondary;

/// SubtleFill-style actions. Selection and hover are neutral at either theme,
/// and resolve to high-contrast highlight/text pairs when High Contrast is on.
ButtonStyle subtleCommand(BuildContext context, {bool selected = false}) {
  final res = FluentTheme.of(context).resources;
  final tokens = context.tokens;
  return ButtonStyle(
    padding: const WidgetStatePropertyAll(
      EdgeInsets.symmetric(horizontal: 8, vertical: 6),
    ),
    foregroundColor: WidgetStateProperty.resolveWith((states) {
      if (states.contains(WidgetState.disabled)) {
        return res.textFillColorDisabled;
      }
      if (tokens.highContrast &&
          (states.contains(WidgetState.hovered) ||
              states.contains(WidgetState.pressed) ||
              selected)) {
        return tokens.captionNeutralHoverInk;
      }
      return res.textFillColorPrimary;
    }),
    backgroundColor: WidgetStateProperty.resolveWith((states) {
      if (states.contains(WidgetState.disabled)) return Colors.transparent;
      if (tokens.highContrast) {
        if (states.contains(WidgetState.hovered) ||
            states.contains(WidgetState.pressed) ||
            selected) {
          return tokens.captionNeutralHoverFill;
        }
        return Colors.transparent;
      }
      if (states.contains(WidgetState.pressed)) {
        return res.subtleFillColorTertiary;
      }
      if (states.contains(WidgetState.hovered) || selected) {
        return res.subtleFillColorSecondary;
      }
      return Colors.transparent;
    }),
    shape: WidgetStatePropertyAll(
      RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(tokens.controlRadius)),
        side: tokens.highContrast && selected
            ? BorderSide(color: tokens.cardStroke, width: tokens.strokeWidth)
            : BorderSide.none,
      ),
    ),
  );
}

Widget choice(
  Map<String, String> options,
  String current,
  ValueChanged<String> change, {
  double? width,
  bool enabled = true,
}) => SizedBox(
  width: width,
  child: ManagerComboBox<String>(
    isExpanded: width != null,
    value: options.containsKey(current) ? current : null,
    items: [
      for (final e in options.entries)
        ManagerComboBoxItem(
          value: e.key,
          child: Text(e.value, overflow: TextOverflow.ellipsis),
        ),
    ],
    onChanged: enabled
        ? (v) {
            if (v != null) change(v);
          }
        : null,
  ),
);

Color surfaceBorder(BuildContext context) => context.tokens.cardStroke;

Widget surface(Widget child, {double pad = 16}) => Builder(
  builder: (context) {
    final tokens = context.tokens;
    return Container(
      padding: EdgeInsets.all(pad),
      decoration: BoxDecoration(
        color: tokens.cardFill,
        border: Border.all(color: tokens.cardStroke, width: tokens.strokeWidth),
        borderRadius: BorderRadius.circular(tokens.cardRadius),
        boxShadow: tokens.cardShadows,
      ),
      child: child,
    );
  },
);

Widget busyIndicator(BuildContext context, {double size = 14}) =>
    MotionSpec.reduced(context)
    ? Icon(WindowsIcons.sync, size: size)
    : SizedBox(
        width: size,
        height: size,
        child: const ProgressRing(strokeWidth: 2),
      );

class ManagerProgressBar extends StatelessWidget {
  const ManagerProgressBar({
    super.key,
    this.value,
    this.strokeWidth = 3.0,
    this.semanticLabel,
    this.reducedMotion,
  });

  final double? value;
  final double strokeWidth;
  final String? semanticLabel;
  final bool? reducedMotion;

  @override
  Widget build(BuildContext context) {
    final theme = FluentTheme.of(context);
    final tokens = context.tokens;
    final reduced = reducedMotion ?? MotionSpec.reduced(context);
    final activeColor = tokens.highContrast
        ? theme.accentColor.defaultBrushFor(theme.brightness)
        : tokens.progressFill;
    final trackColor = tokens.highContrast
        ? tokens.cardFill
        : tokens.progressTrack;

    Widget bar;
    if (value == null && reduced) {
      bar = Semantics(
        label: semanticLabel,
        child: Container(
          height: strokeWidth,
          constraints: const BoxConstraints(minWidth: 130),
          decoration: BoxDecoration(
            color: trackColor,
            borderRadius: BorderRadius.circular(strokeWidth / 2),
          ),
          alignment: AlignmentDirectional.center,
          child: FractionallySizedBox(
            widthFactor: 0.35,
            child: Container(
              height: strokeWidth,
              decoration: BoxDecoration(
                color: activeColor,
                borderRadius: BorderRadius.circular(strokeWidth / 2),
              ),
            ),
          ),
        ),
      );
    } else {
      bar = ProgressBar(
        value: value,
        strokeWidth: strokeWidth,
        semanticLabel: semanticLabel,
        activeColor: activeColor,
        backgroundColor: trackColor,
      );
    }

    if (!tokens.highContrast) return bar;
    return Container(
      padding: const EdgeInsets.all(1),
      decoration: BoxDecoration(
        color: tokens.cardFill,
        borderRadius: BorderRadius.circular(strokeWidth),
        border: Border.all(color: tokens.cardStroke, width: tokens.strokeWidth),
      ),
      child: bar,
    );
  }
}

Widget managerProgressBar({
  Key? key,
  double? value,
  double strokeWidth = 3.0,
  String? semanticLabel,
  bool? reducedMotion,
}) => ManagerProgressBar(
  key: key,
  value: value,
  strokeWidth: strokeWidth,
  semanticLabel: semanticLabel,
  reducedMotion: reducedMotion,
);

Widget button(
  String label,
  VoidCallback? fn, {
  bool primary = false,
  bool busy = false,
  IconData? symbol,
}) {
  final effective = busy ? null : fn;
  final w = !busy && symbol == null
      ? Text(label)
      : Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (busy)
              Builder(builder: busyIndicator)
            else
              Icon(symbol, size: 14),
            space8,
            Flexible(
              child: Text(label, maxLines: 2, overflow: TextOverflow.ellipsis),
            ),
          ],
        );
  return CommandPressure(
    enabled: effective != null,
    child: primary
        ? FilledButton(onPressed: effective, child: w)
        : Button(onPressed: effective, child: w),
  );
}

DropDownButton managerCommandMenu(
  BuildContext context,
  String name,
  IconData symbol,
  List<MenuFlyoutItemBase> items, {
  Key? key,
  bool compact = false,
}) => DropDownButton(
  transitionBuilder: managerFlyoutTransition,
  menuShape: managerMenuShape(context),
  key: key,
  title: compact ? null : Text(name),
  leading: Tooltip(message: name, child: WindowsIcon(symbol, size: 15)),
  style: subtleCommand(context),
  items: items,
);

Widget muted(String text, [double size = 12]) => Builder(
  builder: (context) => Text(
    text,
    style: TextStyle(
      color: FluentTheme.of(context).resources.textFillColorSecondary,
      fontSize: size,
      height: 1.5,
    ),
  ),
);

Widget title(String s) => Padding(
  padding: const EdgeInsets.only(top: 20, bottom: 8),
  child: Text(
    s,
    style: const TextStyle(
      fontSize: 14,
      fontWeight: FontWeight.w600,
      fontVariations: ManagerTypography.semibold,
    ),
  ),
);

/// WinUI 3 `SettingsCard` anatomy: 68px (or 52px compact) min-height,
/// 20px leading icon, title + optional description, trailing widget, 8px radius.
class ManagerSettingCard extends StatelessWidget {
  const ManagerSettingCard({
    super.key,
    this.leading,
    this.icon,
    required this.title,
    this.description,
    this.trailing,
    this.iconColor,
    this.onPressed,
    this.compact = false,
    this.reserveDescription = false,
    this.enabled = true,
  });

  final Widget? leading;
  final IconData? icon;
  final Widget title;
  final Widget? description;
  final Widget? trailing;
  final Color? iconColor;
  final VoidCallback? onPressed;
  final bool compact;
  final bool reserveDescription;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final res = FluentTheme.of(context).resources;
    final tokens = context.tokens;
    final interactive = onPressed != null;

    Widget buildBody(Set<WidgetState> states) {
      final isHighlighted =
          tokens.highContrast &&
          interactive &&
          enabled &&
          (states.isHovered || states.isPressed);
      final fill = !enabled
          ? res.controlFillColorDisabled
          : isHighlighted
          ? tokens.captionNeutralHoverFill
          : states.isPressed && interactive
          ? res.cardBackgroundFillColorTertiary
          : states.isHovered && interactive
          ? res.cardBackgroundFillColorSecondary
          : tokens.cardFill;
      final primaryColor = !enabled
          ? res.textFillColorDisabled
          : isHighlighted
          ? tokens.captionNeutralHoverInk
          : res.textFillColorPrimary;
      final secondaryColor = !enabled
          ? res.textFillColorDisabled
          : isHighlighted
          ? tokens.captionNeutralHoverInk
          : res.textFillColorSecondary;
      final resolvedIconColor = !enabled
          ? res.textFillColorDisabled
          : isHighlighted
          ? tokens.captionNeutralHoverInk
          : iconColor ?? primaryColor;

      final leadingWidget =
          leading ??
          (icon == null
              ? null
              : SizedBox(
                  width: 24,
                  child: Icon(icon, size: 20, color: resolvedIconColor),
                ));

      final card = Container(
        constraints: BoxConstraints(minHeight: compact ? 52 : 68),
        padding: EdgeInsets.symmetric(
          horizontal: 16,
          vertical: compact ? 10 : 12,
        ),
        decoration: BoxDecoration(
          color: fill,
          border: Border.all(
            color: tokens.highContrast && !enabled
                ? res.textFillColorDisabled
                : isHighlighted
                ? tokens.captionNeutralHoverFill
                : tokens.cardStroke,
            width: tokens.strokeWidth,
          ),
          borderRadius: BorderRadius.circular(tokens.cardRadius),
          boxShadow: tokens.cardShadows,
        ),
        child: Row(
          children: [
            if (leadingWidget != null) ...[
              IconTheme.merge(
                data: IconThemeData(color: resolvedIconColor, size: 20),
                child: leadingWidget,
              ),
              space12,
            ],
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  DefaultTextStyle.merge(
                    style: TextStyle(
                      color: primaryColor,
                      fontWeight: FontWeight.w400,
                      fontVariations: ManagerTypography.regular,
                    ),
                    child: title,
                  ),
                  if (description != null || reserveDescription) ...[
                    const SizedBox(height: 4),
                    if (description != null)
                      DefaultTextStyle.merge(
                        style: TextStyle(
                          color: secondaryColor,
                          fontSize: 12,
                          height: 1.5,
                        ),
                        child: description!,
                      )
                    else
                      ExcludeSemantics(
                        child: Text(
                          ' ',
                          style: TextStyle(
                            color: secondaryColor,
                            fontSize: 12,
                            height: 1.5,
                          ),
                        ),
                      ),
                  ],
                ],
              ),
            ),
            if (trailing != null) ...[space12, trailing!],
          ],
        ),
      );
      return interactive
          ? FocusBorder(focused: states.isFocused, child: card)
          : card;
    }

    if (!interactive) return buildBody(const <WidgetState>{});
    return HoverButton(
      onPressed: enabled ? onPressed : null,
      hitTestBehavior: HitTestBehavior.deferToChild,
      builder: (_, states) => buildBody(states),
    );
  }
}

/// WinUI 3 `Expander`: 8px radius, 12px `WindowsIcons.chevron_down` rotated
/// `0 -> 0.5` turns via `MotionSpec.unfold`, `dividerStroke` seam, and
/// `cardFill` header + `cardSecondaryFill` body.
class ManagerExpander extends StatefulWidget {
  const ManagerExpander({
    super.key,
    this.leading,
    required this.header,
    required this.content,
    this.trailing,
    this.initiallyExpanded = false,
    this.expanded,
    this.onStateChanged,
    this.enabled = true,
    this.animationDuration,
    this.animationCurve,
    this.contentPadding = const EdgeInsetsDirectional.all(16),
  });

  final Widget? leading;
  final Widget header;
  final Widget content;
  final Widget? trailing;
  final bool initiallyExpanded;
  final bool? expanded;
  final ValueChanged<bool>? onStateChanged;
  final bool enabled;
  final Duration? animationDuration;
  final Curve? animationCurve;
  final EdgeInsetsGeometry contentPadding;

  @override
  State<ManagerExpander> createState() => ManagerExpanderState();
}

class ManagerExpanderState extends State<ManagerExpander>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(vsync: this);
  late bool _isExpanded;
  bool _reduced = false;

  bool get isExpanded => _isExpanded;

  set isExpanded(bool value) {
    if (_isExpanded != value) _setExpanded(value, notify: true);
  }

  @override
  void initState() {
    super.initState();
    _isExpanded =
        widget.expanded ??
        (PageStorage.maybeOf(context)?.readState(context) as bool?) ??
        widget.initiallyExpanded;
    if (_isExpanded) _controller.value = 1;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduced = MotionSpec.reduced(context);
    if (_reduced) {
      _controller.value = _isExpanded ? 1 : 0;
    }
  }

  @override
  void didUpdateWidget(ManagerExpander oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.expanded != null && widget.expanded != _isExpanded) {
      _setExpanded(widget.expanded!, notify: false);
    }
  }

  Duration _duration() {
    if (_reduced) return Duration.zero;
    return widget.animationDuration ??
        const Duration(milliseconds: MotionSpec.disclosure);
  }

  void _setExpanded(bool next, {required bool notify}) {
    _isExpanded = next;
    final duration = _duration();
    if (duration == Duration.zero) {
      _controller.value = next ? 1 : 0;
    } else {
      _controller.animateTo(
        next ? 1 : 0,
        duration: duration,
        curve: widget.animationCurve ?? MotionSpec.unfold,
      );
    }
    PageStorage.maybeOf(context)?.writeState(context, _isExpanded);
    if (notify) widget.onStateChanged?.call(_isExpanded);
    if (mounted) setState(() {});
  }

  void _handlePressed() => _setExpanded(!_isExpanded, notify: true);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final res = FluentTheme.of(context).resources;
    final tokens = context.tokens;
    final curve = widget.animationCurve ?? MotionSpec.unfold;
    final curved = CurvedAnimation(parent: _controller, curve: curve);

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(tokens.cardRadius),
        border: Border.all(color: tokens.cardStroke, width: tokens.strokeWidth),
        boxShadow: tokens.cardShadows,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(tokens.cardRadius),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            HoverButton(
              onPressed: widget.enabled ? _handlePressed : null,
              hitTestBehavior: HitTestBehavior.deferToChild,
              builder: (context, states) {
                final plateFill = tokens.highContrast
                    ? ((states.isHovered || states.isPressed)
                          ? tokens.captionNeutralHoverFill
                          : Colors.transparent)
                    : (states.isPressed
                          ? res.subtleFillColorTertiary
                          : states.isHovered
                          ? res.subtleFillColorSecondary
                          : Colors.transparent);
                final chevronColor = !widget.enabled
                    ? res.textFillColorDisabled
                    : tokens.highContrast &&
                          (states.isHovered || states.isPressed)
                    ? tokens.captionNeutralHoverInk
                    : res.textFillColorPrimary;

                return FocusBorder(
                  focused: states.isFocused,
                  renderOutside: false,
                  style: FocusTheme.of(context).merge(
                    FocusThemeData(borderRadius: BorderRadius.circular(8)),
                  ),
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 48),
                    color: tokens.cardFill,
                    padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 8, 8),
                    child: Row(
                      children: [
                        if (widget.leading != null) ...[
                          widget.leading!,
                          space12,
                        ],
                        Expanded(child: widget.header),
                        if (widget.trailing != null) ...[
                          space12,
                          widget.trailing!,
                        ],
                        space8,
                        Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            color: plateFill,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          alignment: Alignment.center,
                          child: RotationTransition(
                            turns: Tween<double>(
                              begin: 0,
                              end: 0.5,
                            ).animate(curved),
                            child: WindowsIcon(
                              WindowsIcons.chevron_down,
                              size: 12,
                              color: chevronColor,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
            SizeTransition(
              sizeFactor: curved,
              alignment: Alignment.topCenter,
              child: SizedBox(
                width: double.infinity,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: tokens.cardSecondaryFill,
                    border: Border(
                      top: BorderSide(
                        color: tokens.dividerStroke,
                        width: tokens.strokeWidth,
                      ),
                    ),
                  ),
                  child: Padding(
                    padding: widget.contentPadding,
                    child: ExcludeFocus(
                      excluding: !_isExpanded,
                      child: ExcludeSemantics(
                        excluding: !_isExpanded,
                        child: widget.content,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

Widget line(
  IconData symbol,
  String title,
  String desc, {
  Widget? action,
  Color? color,
  bool reserveDescription = false,
}) => Padding(
  padding: const EdgeInsets.only(bottom: 4),
  child: ManagerSettingCard(
    icon: symbol,
    iconColor: color,
    title: Text(title),
    description: desc.isNotEmpty ? Text(desc) : null,
    trailing: action,
    compact: desc.isEmpty && !reserveDescription,
    reserveDescription: reserveDescription,
  ),
);

Widget commands(List<Widget> actions) => Wrap(
  spacing: 8,
  runSpacing: 8,
  crossAxisAlignment: WrapCrossAlignment.center,
  children: actions,
);

Widget dot(Color color) => Container(
  width: 8,
  height: 8,
  decoration: BoxDecoration(shape: BoxShape.circle, color: color),
);

/// Keep settings grids readable on wide Windows editor panes.
Widget boundedSettingsContent(Widget child) => Align(
  alignment: Alignment.topCenter,
  child: ConstrainedBox(
    constraints: const BoxConstraints(maxWidth: 700),
    child: SizedBox(width: double.infinity, child: child),
  ),
);

/// Adds a WinUI 3-style animated 2px accent bottom underline on focus.
class FocusAccentFrame extends StatefulWidget {
  const FocusAccentFrame({super.key, required this.child, this.expand = false});
  final Widget child;
  final bool expand;

  @override
  State<FocusAccentFrame> createState() => _FocusAccentFrameState();
}

class _FocusAccentFrameState extends State<FocusAccentFrame> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final theme = FluentTheme.of(context);
    final tokens = context.tokens;
    final accent = tokens.highContrast
        ? theme.accentColor.defaultBrushFor(theme.brightness)
        : ModAvdBrand.coral;
    final reduced = MotionSpec.reduced(context);
    return Focus(
      canRequestFocus: false,
      skipTraversal: true,
      onFocusChange: (value) {
        if (_focused != value) setState(() => _focused = value);
      },
      child: ClipRRect(
        borderRadius: BorderRadius.circular(tokens.controlRadius),
        child: Stack(
          fit: widget.expand ? StackFit.expand : StackFit.loose,
          alignment: Alignment.bottomCenter,
          children: [
            widget.child,
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: IgnorePointer(
                child: TweenAnimationBuilder<double>(
                  tween: Tween<double>(end: _focused ? 1 : 0),
                  duration: reduced
                      ? Duration.zero
                      : const Duration(milliseconds: 160),
                  curve: Curves.easeOutCubic,
                  builder: (context, t, _) => t == 0
                      ? const SizedBox.shrink()
                      : Opacity(
                          opacity: t,
                          child: Transform.scale(
                            scaleX: 0.25 + 0.75 * t,
                            scaleY: 1,
                            alignment: Alignment.center,
                            child: Container(height: 2, color: accent),
                          ),
                        ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
