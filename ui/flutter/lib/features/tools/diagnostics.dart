import 'package:fluent_ui/fluent_ui.dart';

import '../../brand.dart';
import '../../domain/jobs.dart';
import '../../domain/manager_reports.dart';
import '../../domain/values.dart';
import '../../l10n/locale_policy.dart';
import '../../motion_overlays.dart';
import '../../motion_presence.dart';
import '../../pane_motion.dart';
import '../../presentation/manager_controls.dart';
import '../../presentation/manager_text.dart';

class DiagnosticCommands extends StatelessWidget {
  const DiagnosticCommands({
    super.key,
    required this.onCopy,
    required this.onExport,
    required this.onOpenLogs,
    required this.onCheck,
    required this.onRecent,
    this.copying = false,
    this.exporting = false,
    this.exportJob,
  });
  final VoidCallback? onCopy, onExport, onOpenLogs;
  final VoidCallback onCheck, onRecent;
  final bool copying, exporting;
  final JobSnapshot? exportJob;

  Widget _busyButton(
    BuildContext context,
    String label,
    VoidCallback? onPressed, {
    required bool busy,
    required IconData symbol,
    bool primary = false,
  }) {
    final child = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        AnimatedSwitcher(
          duration: MotionSpec.time(context, MotionSpec.response),
          child: busy
              ? KeyedSubtree(
                  key: const ValueKey('busy'),
                  child: Builder(builder: busyIndicator),
                )
              : Icon(symbol, key: const ValueKey('idle'), size: 14),
        ),
        space8,
        Flexible(
          child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
        ),
      ],
    );
    return CommandPressure(
      enabled: onPressed != null && !busy,
      child: primary
          ? FilledButton(onPressed: busy ? null : onPressed, child: child)
          : Button(onPressed: busy ? null : onPressed, child: child),
    );
  }

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    final activeExport = exporting || exportJob != null;
    final percent = exportJob?.percent;
    final reduced =
        MediaQuery.disableAnimationsOf(context) ||
        MediaQuery.accessibleNavigationOf(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CommandBarTheme(
          data: const CommandBarThemeData(
            padding: EdgeInsets.zero,
            decoration: BoxDecoration(),
            openDecoration: BoxDecoration(),
          ),
          child: CommandBar(
            overflowBehavior: CommandBarOverflowBehavior.wrap,
            primaryItems: [
              CommandBarBuilderItem(
                builder: (context, _, _) => Padding(
                  padding: const EdgeInsetsDirectional.only(
                    end: 8,
                    top: 4,
                    bottom: 4,
                  ),
                  child: _busyButton(
                    context,
                    strings.copyFeedback,
                    onCopy,
                    busy: copying,
                    symbol: WindowsIcons.copy,
                    primary: true,
                  ),
                ),
                wrappedItem: CommandBarButton(
                  icon: const WindowsIcon(WindowsIcons.copy),
                  label: Text(strings.copyFeedback),
                  onPressed: copying ? null : onCopy,
                ),
              ),
              CommandBarBuilderItem(
                builder: (context, _, _) => Padding(
                  padding: const EdgeInsetsDirectional.only(
                    end: 8,
                    top: 4,
                    bottom: 4,
                  ),
                  child: _busyButton(
                    context,
                    strings.exportDiagnostics,
                    activeExport ? null : onExport,
                    busy: activeExport,
                    symbol: WindowsIcons.save,
                  ),
                ),
                wrappedItem: CommandBarButton(
                  icon: const WindowsIcon(WindowsIcons.save),
                  label: Text(strings.exportDiagnostics),
                  onPressed: activeExport ? null : onExport,
                ),
              ),
              CommandBarBuilderItem(
                builder: (context, _, _) => Padding(
                  padding: const EdgeInsetsDirectional.only(
                    end: 8,
                    top: 4,
                    bottom: 4,
                  ),
                  child: button(
                    strings.openLogs,
                    onOpenLogs,
                    symbol: WindowsIcons.folder_open,
                  ),
                ),
                wrappedItem: CommandBarButton(
                  icon: const WindowsIcon(WindowsIcons.folder_open),
                  label: Text(strings.openLogs),
                  onPressed: onOpenLogs,
                ),
              ),
              CommandBarBuilderItem(
                builder: (context, _, _) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: _DiagnosticOverflowButton(
                    onCheck: onCheck,
                    onRecent: onRecent,
                  ),
                ),
                wrappedItem: CommandBarButton(
                  icon: const WindowsIcon(WindowsIcons.more),
                  label: Text(strings.moreOptions),
                  onPressed: null,
                ),
              ),
            ],
            secondaryItems: const [],
          ),
        ),
        MotionPresence(
          child: exportJob == null
              ? null
              : Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: surface(
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            busyIndicator(context),
                            space8,
                            Expanded(
                              child: Text(
                                strings.taskSummary(exportJob!),
                                style: const TextStyle(fontSize: 12),
                              ),
                            ),
                          ],
                        ),
                        if (percent != null || !reduced) ...[
                          gap8,
                          ManagerProgressBar(
                            value: percent,
                            reducedMotion: reduced,
                          ),
                        ],
                      ],
                    ),
                    pad: 12,
                  ),
                ),
        ),
      ],
    );
  }
}

class _DiagnosticOverflowButton extends StatefulWidget {
  const _DiagnosticOverflowButton({
    required this.onCheck,
    required this.onRecent,
  });

  final VoidCallback onCheck;
  final VoidCallback onRecent;

  @override
  State<_DiagnosticOverflowButton> createState() =>
      _DiagnosticOverflowButtonState();
}

class _DiagnosticOverflowButtonState extends State<_DiagnosticOverflowButton> {
  final _controller = FlyoutController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _openMenu() {
    if (_controller.isOpen || !mounted) return;
    final direction = Directionality.of(context);
    final shape = managerMenuShape(context);
    _controller.showFlyout<void>(
      barrierColor: Colors.transparent,
      barrierDismissible: true,
      dismissWithEsc: true,
      additionalOffset: 4,
      navigatorKey: Navigator.of(context, rootNavigator: true),
      placementMode: FlyoutPlacementMode.bottomLeft.resolve(direction),
      transitionDuration: MotionSpec.time(context, MotionSpec.flyoutIn),
      reverseTransitionDuration: MotionSpec.time(context, MotionSpec.flyoutOut),
      transitionCurve: Curves.linear,
      transitionBuilder: managerFlyoutTransition,
      builder: (menuContext) {
        final strings = menuContext.strings;
        return MenuFlyout(
          shape: shape,
          items: [
            MenuFlyoutItem(
              leading: const WindowsIcon(WindowsIcons.refresh, size: 16),
              text: Text(strings.checkAgain),
              onPressed: widget.onCheck,
            ),
            MenuFlyoutItem(
              leading: const WindowsIcon(WindowsIcons.history, size: 16),
              text: Text(strings.recentLogs),
              onPressed: widget.onRecent,
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    return FlyoutTarget(
      controller: _controller,
      child: Tooltip(
        message: strings.moreOptions,
        child: SizedBox(
          height: 32,
          child: CommandPressure(
            enabled: true,
            child: ListenableBuilder(
              listenable: _controller,
              builder: (context, _) => Button(
                style: subtleCommand(context, selected: _controller.isOpen),
                onPressed: _openMenu,
                child: const WindowsIcon(WindowsIcons.more, size: 16),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class DiagnosticsOverview extends StatelessWidget {
  const DiagnosticsOverview({
    super.key,
    required this.report,
    required this.onComponents,
  });

  final DiagnosticReport report;
  final ValueChanged<String> onComponents;

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    final tokens = context.tokens;
    final good = tokens.successInk;
    final bad = tokens.criticalInk;
    final minor = secondaryInk(context);
    String component(String id, String kind) {
      if (kind == 'next' && id == 'system-image') return strings.android17Image;
      return report.componentNames[id] ?? safe(id);
    }

    Widget engineLine(EngineCheck engine) {
      final label = switch (engine.kind) {
        'classic' => strings.classic,
        'next' => 'Next',
        '' => strings.unknown,
        _ => safe(engine.kind),
      };
      final (icon, status, color) = switch (engine.state) {
        CheckState.ready => (FluentIcons.completed, strings.engineReady, good),
        CheckState.failed => (FluentIcons.warning, strings.engineNotReady, bad),
        CheckState.unchecked => (FluentIcons.info, strings.notChecked, minor),
      };
      return line(
        icon,
        strings.engineStatus(label, status),
        [
          for (final id in engine.missing) component(id, engine.kind),
        ].join(' · '),
        color: color,
        action: !engine.canInspect
            ? null
            : button(strings.viewComponents, () => onComponents(engine.kind)),
      );
    }

    Widget itemLine(HostCheck item) {
      final (icon, status, color) = switch (item.state) {
        CheckState.ready => (FluentIcons.completed, strings.passed, good),
        CheckState.failed => (
          FluentIcons.warning,
          strings.notPassed,
          item.blocking ? bad : minor,
        ),
        CheckState.unchecked => (FluentIcons.info, strings.notChecked, minor),
      };
      return line(
        icon,
        val(item.name, strings.unknown),
        item.detail,
        color: color,
        action: muted(status),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final engine in report.engines) engineLine(engine),
        title(strings.environmentCheck),
        for (final item in report.checks) itemLine(item),
      ],
    );
  }
}

Future<int?> showRecentDiagnostics(
  BuildContext context,
  List<int> ids,
  List<Json> instances,
) {
  final labels = {
    for (final row in instances)
      if (row['index'] case final int index)
        index: context.strings.instanceLabel(row),
  };
  return showManagerDialog<int>(
    context: context,
    builder: (dialog) {
      final strings = dialog.strings;
      return ManagerDialog(
        constraints: const BoxConstraints(maxWidth: 480),
        title: Text(strings.recentLogs),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                ids.isEmpty
                    ? strings.noRecentDiagnostics
                    : strings.lastSevenDays,
              ),
              for (final id in ids)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: line(
                    FluentIcons.command_prompt,
                    '#$id   ${labels[id] ?? strings.instanceNotFound}',
                    '',
                    action: button(
                      strings.view,
                      () => Navigator.of(dialog).pop(id),
                    ),
                  ),
                ),
            ],
          ),
        ),
        actions: [
          button(
            strings.close,
            () => Navigator.of(dialog).pop(),
            primary: true,
          ),
        ],
      );
    },
  );
}
