import 'package:fluent_ui/fluent_ui.dart';

import '../motion_presence.dart';
import '../motion_overlays.dart';
import 'manager_combo_box.dart';
import 'manager_typography.dart';

const gap8 = SizedBox(height: 8),
    gap12 = SizedBox(height: 12),
    gap20 = SizedBox(height: 20);
const space8 = SizedBox(width: 8), space12 = SizedBox(width: 12);

Color secondaryInk(BuildContext context) =>
    FluentTheme.of(context).brightness == Brightness.dark
    ? const Color(0xffc6c6c6)
    : const Color(0xff575757);

/// SubtleFill-style actions. Selection and hover are neutral at either theme.
ButtonStyle subtleCommand(BuildContext context, {bool selected = false}) {
  final dark = FluentTheme.of(context).brightness == Brightness.dark;
  return ButtonStyle(
    padding: const WidgetStatePropertyAll(
      EdgeInsets.symmetric(horizontal: 8, vertical: 6),
    ),
    backgroundColor: WidgetStateProperty.resolveWith((states) {
      if (states.contains(WidgetState.disabled)) return Colors.transparent;
      if (states.contains(WidgetState.pressed)) {
        return dark ? const Color(0x11ffffff) : const Color(0x0b000000);
      }
      if (states.contains(WidgetState.hovered) || selected) {
        return dark ? const Color(0x14ffffff) : const Color(0x0e000000);
      }
      return Colors.transparent;
    }),
    shape: const WidgetStatePropertyAll(
      RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(4)),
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

Color surfaceBorder(BuildContext context) =>
    FluentTheme.of(context).brightness == Brightness.dark
    ? const Color(0x25ffffff)
    : const Color(0x1b19283f);

Widget surface(Widget child, {double pad = 16}) => Builder(
  builder: (context) => Container(
    padding: EdgeInsets.all(pad),
    decoration: BoxDecoration(
      color: FluentTheme.of(context).brightness == Brightness.dark
          ? const Color(0xff303030)
          : Colors.white,
      border: Border.all(color: surfaceBorder(context)),
      borderRadius: BorderRadius.circular(6),
    ),
    child: child,
  ),
);

Widget button(
  String label,
  VoidCallback? fn, {
  bool primary = false,
  IconData? symbol,
}) {
  final w = symbol == null
      ? Text(label)
      : Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(symbol, size: 14),
            space8,
            Flexible(
              child: Text(label, maxLines: 2, overflow: TextOverflow.ellipsis),
            ),
          ],
        );
  return CommandPressure(
    enabled: fn != null,
    child: primary
        ? FilledButton(onPressed: fn, child: w)
        : Button(onPressed: fn, child: w),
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
      color: FluentTheme.of(context).brightness == Brightness.dark
          ? const Color(0xffc8c8c8)
          : const Color(0xff5d5d5d),
      fontSize: size,
      height: 1.5,
    ),
  ),
);

Widget title(String s) => Padding(
  padding: const EdgeInsets.only(top: 19, bottom: 9),
  child: Text(
    s,
    style: const TextStyle(
      fontSize: 14,
      fontWeight: FontWeight.w600,
      fontVariations: ManagerTypography.semibold,
    ),
  ),
);
Widget line(
  IconData symbol,
  String title,
  String desc, {
  Widget? action,
  Color? color,
  bool reserveDescription = false,
}) => Padding(
  padding: const EdgeInsets.only(bottom: 4),
  child: surface(
    Row(
      children: [
        SizedBox(width: 24, child: Icon(symbol, size: 18, color: color)),
        space12,
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontWeight: FontWeight.w400,
                  fontVariations: ManagerTypography.regular,
                ),
              ),
              if (desc.isNotEmpty || reserveDescription) ...[
                const SizedBox(height: 3),
                if (desc.isNotEmpty)
                  muted(desc, 13)
                else
                  ExcludeSemantics(child: muted(' ', 13)),
              ],
            ],
          ),
        ),
        if (action != null) ...[space12, action],
      ],
    ),
    pad: 14,
  ),
);
Widget commands(List<Widget> actions) => Wrap(
  spacing: 8,
  runSpacing: 8,
  crossAxisAlignment: WrapCrossAlignment.center,
  children: actions,
);

Widget dot(Color color) => Container(
  width: 7,
  height: 7,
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
