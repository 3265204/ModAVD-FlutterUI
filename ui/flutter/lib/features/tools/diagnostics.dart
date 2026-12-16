import 'package:fluent_ui/fluent_ui.dart';

import '../../domain/manager_reports.dart';
import '../../domain/values.dart';
import '../../l10n/locale_policy.dart';
import '../../motion_overlays.dart';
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
  });
  final VoidCallback? onCopy;
  final VoidCallback onExport, onOpenLogs, onCheck, onRecent;

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    return commands([
      button(
        strings.copyFeedback,
        onCopy,
        primary: true,
        symbol: WindowsIcons.copy,
      ),
      button(
        strings.exportDiagnosticsMenu,
        onExport,
        symbol: WindowsIcons.download,
      ),
      button(strings.openLogs, onOpenLogs, symbol: WindowsIcons.folder_open),
      managerCommandMenu(context, strings.more, WindowsIcons.more, [
        MenuFlyoutItem(text: Text(strings.checkAgain), onPressed: onCheck),
        MenuFlyoutItem(text: Text(strings.recentLogs), onPressed: onRecent),
      ], compact: true),
    ]);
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
    final dark = FluentTheme.of(context).brightness == Brightness.dark;
    final good = dark ? const Color(0xff70deb1) : const Color(0xff087349);
    final bad = dark ? const Color(0xffffa89a) : const Color(0xffb22b21);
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
      return ContentDialog(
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
