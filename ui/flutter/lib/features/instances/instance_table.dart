import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter/foundation.dart' show ValueListenable;

import '../../brand.dart';
import '../../domain/instance_state.dart';
import '../../domain/values.dart';
import '../../instance_activity.dart';
import '../../explorer_motion.dart';
import '../../l10n/locale_policy.dart';
import '../../motion_overlays.dart';
import '../../pane_motion.dart';
import '../../presentation/manager_controls.dart';
import '../../presentation/manager_text.dart';
import 'gallery_source.dart';
import 'instance_sort.dart';
import 'instance_visuals.dart';

/// Allows keyboard shortcuts (e.g. Shift+F10 / ContextMenu) to open the
/// context menu for the selected visible row in [InstanceTableRow].
final class InstanceTableController {
  final _anchors = <int, _InstanceTableRowState>{};

  void _attach(int index, _InstanceTableRowState state) {
    _anchors[index] = state;
  }

  void _detach(int index, _InstanceTableRowState state) {
    if (identical(_anchors[index], state)) {
      _anchors.remove(index);
    }
  }

  void showActions(int index) => _anchors[index]?.showActions();
}

/// Header and visible rows use the same dock geometry. Only columns that
/// cannot fit when docked listen to the motion; their contents stay intact.
final class InstanceTableLayout {
  const InstanceTableLayout(this.width, this.dockWidth, this.reveal);
  final double width, dockWidth;
  final ValueListenable<double> reveal;

  Widget column(double minimum, Widget child) {
    if (width - dockWidth >= minimum) return child;
    return AnimatedBuilder(
      animation: reveal,
      child: child,
      builder: (_, child) {
        final visible = 1 - reveal.value;
        if (visible == 0) return const SizedBox.shrink();
        return ClipRect(
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            widthFactor: visible,
            child: child,
          ),
        );
      },
    );
  }
}

class InstanceTableHeader extends StatelessWidget {
  const InstanceTableHeader({
    super.key,
    required this.layout,
    required this.order,
    required this.onChange,
  });
  final InstanceTableLayout layout;
  final InstanceOrder order;
  final ValueChanged<InstanceOrder> onChange;

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    final tokens = context.tokens;
    final hair = tokens.dividerStroke, minor = secondaryInk(context);
    final w = layout.width;
    Widget cell(String name, InstanceColumn? col, {double? width}) {
      final content = GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: col == null ? null : () => onChange(order.toggle(col)),
        child: Container(
          height: 20,
          padding: const EdgeInsets.only(left: 12),
          width: width,
          decoration: BoxDecoration(
            border: Border(
              left: col == InstanceColumn.id
                  ? BorderSide.none
                  : BorderSide(color: hair, width: tokens.strokeWidth),
            ),
          ),
          child: Row(
            children: [
              Flexible(
                child: Tooltip(
                  message: name,
                  child: Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: minor, fontSize: 12),
                  ),
                ),
              ),
              if (col == order.column) ...[
                const SizedBox(width: 4),
                RotatedBox(
                  quarterTurns: order.descending ? 0 : 2,
                  child: WindowsIcon(
                    WindowsIcons.chevron_down,
                    color: minor,
                    size: 9,
                  ),
                ),
              ],
            ],
          ),
        ),
      );
      final item = MouseRegion(
        cursor: col != null
            ? SystemMouseCursors.click
            : SystemMouseCursors.basic,
        child: content,
      );
      return width == null ? Expanded(child: item) : item;
    }

    return Container(
      height: 35,
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: hair, width: tokens.strokeWidth),
        ),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Row(
        children: [
          if (w >= 505)
            layout.column(
              505,
              cell(strings.instanceId, InstanceColumn.id, width: 72),
            ),
          cell(strings.name, InstanceColumn.name),
          cell(strings.state, InstanceColumn.state, width: 102),
          if (w >= 530)
            layout.column(
              530,
              cell(strings.engine, InstanceColumn.engine, width: 94),
            ),
          if (w >= 630)
            layout.column(630, cell(strings.resolution, null, width: 124)),
          if (w >= 850) layout.column(850, cell(strings.vCpu, null, width: 78)),
          if (w >= 770)
            layout.column(770, cell(strings.memory, null, width: 92)),
          if (w >= 910)
            layout.column(910, cell(strings.frameRate, null, width: 76)),
          const SizedBox(width: 46),
        ],
      ),
    );
  }
}

class InstanceTableRow extends StatefulWidget {
  const InstanceTableRow({
    super.key,
    this.controller,
    required this.layout,
    required this.source,
    required this.item,
    required this.active,
    required this.selectionMotion,
    required this.onSelect,
    required this.onActivate,
    required this.onOpen,
    required this.powerAction,
    this.onRefreshScreen,
    this.onManualScreenshot,
    this.onInstallApk,
    this.onDelete,
  });

  final InstanceTableController? controller;
  final InstanceTableLayout layout;
  final InstanceSource source;
  final Json item;
  final bool active;
  final ExplorerMotion selectionMotion;
  final ValueChanged<int> onSelect, onOpen;
  final void Function(int, TapUpDetails) onActivate;
  final VoidCallback? Function(Json) powerAction;
  final VoidCallback? onRefreshScreen;
  final VoidCallback? onManualScreenshot;
  final VoidCallback? onInstallApk;
  final VoidCallback? onDelete;

  @override
  State<InstanceTableRow> createState() => _InstanceTableRowState();
}

class _InstanceTableRowState extends State<InstanceTableRow> {
  final _menu = FlyoutController();

  int get _id => widget.item['index'] as int;

  @override
  void initState() {
    super.initState();
    widget.controller?._attach(_id, this);
  }

  @override
  void didUpdateWidget(InstanceTableRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    final oldId = oldWidget.item['index'] as int;
    if (oldWidget.controller != widget.controller || oldId != _id) {
      oldWidget.controller?._detach(oldId, this);
      widget.controller?._attach(_id, this);
    }
  }

  @override
  void dispose() {
    widget.controller?._detach(_id, this);
    _menu.dispose();
    super.dispose();
  }

  void showActions([Offset? position]) {
    if (_menu.isOpen || !mounted) return;
    final id = _id;
    widget.onSelect(id);
    final item = widget.item;
    final condition = widget.source.power(item);
    final phase = condition.phase;
    final isIdle =
        widget.source.live &&
        item['running'] == true &&
        allowed(item, 'known') &&
        phase == PowerPhase.online &&
        item['status'] == 'online';
    final canCapture =
        phase.active && item['booted'] == true && widget.source.live;
    final powerCallback = widget.powerAction(item);

    Future<void>.delayed(Duration.zero, () {
      if (!mounted || _menu.isOpen) return;
      _menu.showFlyout<void>(
        transitionDuration: MotionSpec.time(context, MotionSpec.flyoutIn),
        reverseTransitionDuration: MotionSpec.time(
          context,
          MotionSpec.flyoutOut,
        ),
        transitionCurve: Curves.linear,
        transitionBuilder: managerFlyoutTransition,
        position: position,
        placementMode: FlyoutPlacementMode.bottomRight,
        builder: (context) {
          MenuFlyoutItem command(
            String label,
            IconData icon,
            VoidCallback? action,
          ) => MenuFlyoutItem(
            leading: WindowsIcon(icon, size: 16),
            text: Text(label),
            onPressed: action,
          );
          final strings = context.strings;
          return MenuFlyout(
            shape: managerMenuShape(context),
            constraints: const BoxConstraints(minWidth: 164),
            items: [
              command(
                strings.manage,
                WindowsIcons.view,
                () => widget.onOpen(id),
              ),
              const MenuFlyoutSeparator(),
              command(
                phase.creatingOutcome
                    ? strings.retryInitialization
                    : phase.active
                    ? strings.shutdownInstance
                    : strings.startInstance,
                phase.active ? WindowsIcons.power_button : WindowsIcons.play,
                powerCallback,
              ),
              if (isIdle)
                command(
                  strings.refreshScreen,
                  WindowsIcons.refresh,
                  widget.onRefreshScreen,
                ),
              if (canCapture)
                command(
                  strings.manualScreenshot,
                  WindowsIcons.tablet,
                  widget.onManualScreenshot,
                ),
              command(
                strings.installApk,
                WindowsIcons.package,
                widget.onInstallApk,
              ),
              const MenuFlyoutSeparator(),
              command(
                strings.deleteMenu,
                WindowsIcons.delete,
                widget.onDelete,
              ),
            ],
          );
        },
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final w = widget.layout.width, x = widget.item;
    final strings = context.strings;
    final theme = FluentTheme.of(context);
    final tokens = context.tokens;
    final minor = secondaryInk(context);
    final accent = tokens.highContrast
        ? theme.accentColor.defaultBrushFor(theme.brightness)
        : ModAvdBrand.ink(theme.brightness == Brightness.dark);
    final id = _id;
    final config = obj(x['config']);
    final condition = widget.source.power(x);
    final activity = widget.source.activityFor(x, condition);
    final powerCallback = widget.powerAction(x);

    Widget col(double width, Widget cell) => SizedBox(
      width: width,
      child: Padding(padding: const EdgeInsets.only(left: 12), child: cell),
    );
    return Semantics(
      key: ValueKey('instance-row-$id'),
      selected: widget.active,
      label: strings.instanceAccessibility(val(id), strings.instanceLabel(x)),
      button: true,
      onTap: () => widget.onSelect(id),
      child: FlyoutTarget(
        controller: _menu,
        child: InstanceHit(
          selected: widget.active,
          selectionId: id,
          selectionMotion: widget.selectionMotion,
          onTap: (tap) => widget.onActivate(id, tap),
          onSecondaryTap: (details) => showActions(details.globalPosition),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 1),
            child: Row(
              children: [
                if (w >= 505)
                  widget.layout.column(
                    505,
                    col(
                      72,
                      Text(
                        '#$id',
                        style: TextStyle(fontSize: 12, color: minor),
                      ),
                    ),
                  ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(left: 12, right: 6),
                    child: Row(
                      children: [
                        WindowsIcon(
                          config['orientation'] == 'portrait'
                              ? WindowsIcons.cell_phone
                              : WindowsIcons.tablet,
                          size: 17,
                          color: accent,
                        ),
                        space8,
                        Expanded(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                strings.instanceLabel(x),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              if (activity != null)
                                InstanceStep(activity: activity),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                col(
                  102,
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      PowerMark(condition),
                      if (condition.phase.changing &&
                          condition.progress != null) ...[
                        const SizedBox(height: 4),
                        SizedBox(
                          width: 65,
                          child: ManagerProgressBar(
                            value: condition.progress! * 100,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (w >= 530)
                  widget.layout.column(
                    530,
                    col(
                      94,
                      Text(
                        strings.engineLabel(x),
                        style: const TextStyle(fontSize: 12),
                      ),
                    ),
                  ),
                if (w >= 630)
                  widget.layout.column(
                    630,
                    col(
                      124,
                      Text(switch ((config['width'], config['height'])) {
                        (int w, int h) when w > 0 && h > 0 => '$w × $h',
                        _ => '—',
                      }, style: const TextStyle(fontSize: 12)),
                    ),
                  ),
                if (w >= 850)
                  widget.layout.column(
                    850,
                    col(
                      78,
                      Text(switch (config['cpu']) {
                        int cores when cores > 0 => strings.coreCount(cores),
                        _ => '—',
                      }, style: const TextStyle(fontSize: 12)),
                    ),
                  ),
                if (w >= 770)
                  widget.layout.column(
                    770,
                    col(
                      92,
                      Text(switch (config['memory_mb']) {
                        int mb when mb > 0 => strings.formatSize(
                          mb * (1 << 20),
                        ),
                        _ => '—',
                      }, style: const TextStyle(fontSize: 12)),
                    ),
                  ),
                if (w >= 910)
                  widget.layout.column(
                    910,
                    col(
                      76,
                      Text(switch (config['fps']) {
                        int fps when fps > 0 =>
                          x['engine'] == 'next' ? '$fps Hz' : '$fps FPS',
                        _ => '—',
                      }, style: const TextStyle(fontSize: 12)),
                    ),
                  ),
                SizedBox(
                  width: 46,
                  child: Align(
                    child: Tooltip(
                      message: condition.phase == PowerPhase.offline
                          ? strings.start
                          : strings.manageInstance,
                      child: IconButton(
                        onPressed: condition.phase == PowerPhase.offline
                            ? powerCallback
                            : () => widget.onOpen(id),
                        icon: WindowsIcon(
                          condition.phase == PowerPhase.offline
                              ? WindowsIcons.play
                              : WindowsIcons.chevron_right,
                          size: 13,
                          color: minor,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
