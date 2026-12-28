import 'package:fluent_ui/fluent_ui.dart';

import '../../l10n/locale_policy.dart';
import '../../presentation/manager_controls.dart';

class InstanceLogs extends StatelessWidget {
  const InstanceLogs({
    super.key,
    required this.onEmulator,
    required this.onAndroid,
    this.onCrash,
    required this.onFolder,
    required this.diagnosticsAvailable,
    required this.diagnosticsEnabled,
    required this.onReviewDiagnostics,
  });
  final VoidCallback onEmulator, onAndroid, onFolder;
  final bool diagnosticsAvailable;
  final bool? diagnosticsEnabled;
  final VoidCallback? onCrash, onReviewDiagnostics;

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    final review = onReviewDiagnostics;
    final enabled = diagnosticsEnabled;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        line(
          FluentIcons.command_prompt,
          strings.emulatorLog,
          strings.lastLogLines,
          action: button(strings.view, onEmulator),
        ),
        line(
          FluentIcons.bulleted_list,
          strings.androidLog,
          onCrash == null ? strings.recentLogcat : strings.liveLogcatHint,
          action: button(strings.view, onAndroid),
        ),
        if (onCrash != null)
          line(
            FluentIcons.warning,
            strings.androidCrashLog,
            strings.androidCrashLogHint,
            action: button(strings.view, onCrash),
          ),
        line(
          FluentIcons.folder_open,
          strings.logsDirectory,
          strings.openInExplorer,
          action: button(strings.open, onFolder),
        ),
        if (diagnosticsAvailable)
          line(
            FluentIcons.diagnostic,
            strings.instanceDiagnostics,
            enabled == false
                ? strings.diagnosticsPrivacy
                : strings.diagnosticsCleanupHint,
            // A controlled switch: review does not change its value. The next
            // authenticated instance snapshot is the source of truth.
            action: enabled == null
                ? muted(strings.notRead)
                : Semantics(
                    label: enabled
                        ? strings.disableDiagnostics
                        : strings.enableDiagnostics,
                    child: ToggleSwitch(
                      checked: enabled,
                      onChanged: review == null ? null : (_) => review(),
                    ),
                  ),
          ),
      ],
    );
  }
}
