import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter/services.dart' show LogicalKeyboardKey;

import '../../brand.dart';
import '../../l10n/locale_policy.dart';
import '../../pane_motion.dart';
import '../../presentation/manager_controls.dart';
import '../../presentation/navigation.dart';
import 'instance_sort.dart';

class InstanceViewSwitch extends StatefulWidget {
  const InstanceViewSwitch({
    super.key,
    required this.compact,
    required this.tiles,
    required this.onChanged,
  });
  final bool compact, tiles;
  final ValueChanged<bool> onChanged;

  @override
  State<InstanceViewSwitch> createState() => _SwitchState();
}

class _SwitchState extends State<InstanceViewSwitch> {
  final _listModeFocus = FocusNode(debugLabel: 'List mode');
  final _tileModeFocus = FocusNode(debugLabel: 'Tile mode');
  @override
  void dispose() {
    _listModeFocus.dispose();
    _tileModeFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    final theme = FluentTheme.of(context);
    final tokens = context.tokens;
    final compact = widget.compact, tiles = widget.tiles;
    final accent = tokens.highContrast
        ? theme.accentColor.defaultBrushFor(theme.brightness)
        : ModAvdBrand.ink(theme.brightness == Brightness.dark);
    final segmentWidth = compact
        ? 34.0
        : strings.localeName == 'en'
        ? 88.0
        : 68.0;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    void focusView(bool value) {
      widget.onChanged(value);
      (value ? _tileModeFocus : _listModeFocus).requestFocus();
    }

    Widget option(bool value, String name, IconData glyph) {
      final selected = tiles == value;
      return Tooltip(
        message: value ? strings.tileView : strings.listView,
        child: Semantics(
          checked: selected,
          inMutuallyExclusiveGroup: true,
          label: compact ? name : null,
          child: SizedBox(
            width: segmentWidth,
            height: 30,
            child: Button(
              key: ValueKey(value ? 'view-tiles' : 'view-list'),
              focusNode: value ? _tileModeFocus : _listModeFocus,
              style: subtleCommand(context, selected: selected),
              onPressed: () => focusView(value),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  WindowsIcon(glyph, size: 15),
                  if (!compact) ...[
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      );
    }

    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.arrowLeft): () =>
            focusView(rtl),
        const SingleActivator(LogicalKeyboardKey.arrowRight): () =>
            focusView(!rtl),
      },
      child: DecoratedBox(
        key: const ValueKey('instance-view-switch'),
        decoration: BoxDecoration(
          color: tokens.cardFill,
          border: Border.all(
            color: tokens.cardStroke,
            width: tokens.strokeWidth,
          ),
          borderRadius: BorderRadius.circular(4),
        ),
        child: Padding(
          padding: const EdgeInsets.all(2),
          child: Stack(
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  option(false, strings.listLabel, WindowsIcons.list),
                  option(true, strings.tileLabel, WindowsIcons.tiles),
                ],
              ),
              FluentSelectionTrack(
                key: const ValueKey('view-selection-track'),
                slot: tiles ? 1 : 0,
                axis: Axis.horizontal,
                start: (tiles ? segmentWidth : 0) + (segmentWidth - 14) / 2,
                top: 26,
                length: 14,
                thickness: 2,
                accent: accent,
                duration: MotionSpec.time(context, MotionSpec.segment),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class InstanceSortMenu extends StatelessWidget {
  const InstanceSortMenu({
    super.key,
    required this.order,
    required this.onChanged,
    required this.compact,
  });
  final InstanceOrder order;
  final ValueChanged<InstanceOrder> onChanged;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    return managerCommandMenu(context, strings.sort, WindowsIcons.sort, [
      for (final column in InstanceColumn.values)
        MenuFlyoutItem(
          text: Text(switch (column) {
            InstanceColumn.id => strings.instanceId,
            InstanceColumn.name => strings.name,
            InstanceColumn.state => strings.state,
            InstanceColumn.engine => strings.engine,
          }),
          trailing: column == order.column
              ? WindowsIcon(
                  order.descending
                      ? WindowsIcons.chevron_down
                      : WindowsIcons.chevron_up,
                  size: 12,
                )
              : null,
          onPressed: () => onChanged(order.toggle(column)),
        ),
    ], compact: compact);
  }
}

class InstanceFilterMenu extends StatelessWidget {
  const InstanceFilterMenu({
    super.key,
    required this.group,
    required this.onChanged,
    required this.compact,
  });
  final InstanceFilter group;
  final ValueChanged<InstanceFilter> onChanged;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    return managerCommandMenu(
      context,
      group.label(strings),
      WindowsIcons.filter,
      [
        for (final (value, title) in [
          (InstanceFilter.all, strings.allInstances),
          (InstanceFilter.online, strings.online),
          (InstanceFilter.offline, strings.offline),
          (InstanceFilter.problem, strings.startupOrSetupFailed),
        ])
          MenuFlyoutItem(
            text: Text(title),
            trailing: value == group
                ? const WindowsIcon(WindowsIcons.check_mark, size: 12)
                : null,
            onPressed: () => onChanged(value),
          ),
      ],
      compact: compact,
    );
  }
}
