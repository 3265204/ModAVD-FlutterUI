import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter/foundation.dart' show ValueListenable;

import '../../brand.dart';
import '../../domain/instance_state.dart';
import '../../domain/values.dart';
import '../../instance_activity.dart';
import '../../explorer_motion.dart';
import '../../l10n/locale_policy.dart';
import '../../presentation/manager_controls.dart';
import '../../presentation/manager_text.dart';
import 'gallery_source.dart';
import 'instance_sort.dart';
import 'instance_visuals.dart';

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
    final hair = surfaceBorder(context), minor = secondaryInk(context);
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
                  : BorderSide(color: hair),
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
                    style: TextStyle(color: minor, fontSize: 13),
                  ),
                ),
              ),
              if (col == order.column) ...[
                const SizedBox(width: 5),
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
        border: Border(bottom: BorderSide(color: hair)),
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

class InstanceTableRow extends StatelessWidget {
  const InstanceTableRow({
    super.key,
    required this.layout,
    required this.source,
    required this.item,
    required this.active,
    required this.selectionMotion,
    required this.onSelect,
    required this.onActivate,
    required this.onOpen,
    required this.powerAction,
  });
  final InstanceTableLayout layout;
  final InstanceSource source;
  final Json item;
  final bool active;
  final ExplorerMotion selectionMotion;
  final ValueChanged<int> onSelect, onOpen;
  final void Function(int, TapUpDetails) onActivate;
  final VoidCallback? Function(Json) powerAction;

  @override
  Widget build(BuildContext context) {
    final w = layout.width, x = item;
    final strings = context.strings;
    final minor = secondaryInk(context);
    final accent = ModAvdBrand.ink(
      FluentTheme.of(context).brightness == Brightness.dark,
    );
    final id = x['index'] as int;
    final config = obj(x['config']);
    final condition = source.power(x);
    final activity = source.activityFor(x, condition);

    Widget col(double width, Widget widget) => SizedBox(
      width: width,
      child: Padding(padding: const EdgeInsets.only(left: 12), child: widget),
    );
    return Semantics(
      key: ValueKey('instance-row-$id'),
      selected: active,
      label: strings.instanceAccessibility(val(id), strings.instanceLabel(x)),
      button: true,
      onTap: () => onSelect(id),
      child: InstanceHit(
        selected: active,
        selectionId: id,
        selectionMotion: selectionMotion,
        onTap: (tap) => onActivate(id, tap),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 1),
          child: Row(
            children: [
              if (w >= 505)
                layout.column(
                  505,
                  col(
                    72,
                    Text('#$id', style: TextStyle(fontSize: 13, color: minor)),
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
                        child: ProgressBar(value: condition.progress! * 100),
                      ),
                    ],
                  ],
                ),
              ),
              if (w >= 530)
                layout.column(
                  530,
                  col(
                    94,
                    Text(
                      strings.engineLabel(x),
                      style: const TextStyle(fontSize: 13),
                    ),
                  ),
                ),
              if (w >= 630)
                layout.column(
                  630,
                  col(
                    124,
                    Text(switch ((config['width'], config['height'])) {
                      (int w, int h) when w > 0 && h > 0 => '$w × $h',
                      _ => '—',
                    }, style: const TextStyle(fontSize: 13)),
                  ),
                ),
              if (w >= 850)
                layout.column(
                  850,
                  col(
                    78,
                    Text(switch (config['cpu']) {
                      int cores when cores > 0 => strings.coreCount(cores),
                      _ => '—',
                    }, style: const TextStyle(fontSize: 13)),
                  ),
                ),
              if (w >= 770)
                layout.column(
                  770,
                  col(
                    92,
                    Text(switch (config['memory_mb']) {
                      int mb when mb > 0 => strings.formatSize(mb * (1 << 20)),
                      _ => '—',
                    }, style: const TextStyle(fontSize: 13)),
                  ),
                ),
              if (w >= 910)
                layout.column(
                  910,
                  col(
                    76,
                    Text(switch (config['fps']) {
                      int fps when fps > 0 =>
                        item['engine'] == 'next' ? '$fps Hz' : '$fps FPS',
                      _ => '—',
                    }, style: const TextStyle(fontSize: 13)),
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
                          ? powerAction(x)
                          : () => onOpen(id),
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
    );
  }
}
