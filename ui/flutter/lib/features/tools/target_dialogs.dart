import 'package:file_selector/file_selector.dart';
import 'package:fluent_ui/fluent_ui.dart';

import '../../domain/instance_target.dart';
import '../../domain/values.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../l10n/locale_policy.dart';
import '../../motion_overlays.dart';
import '../../presentation/manager_controls.dart';
import '../../presentation/manager_text.dart';
import 'targeted_actions.dart';
import '../../presentation/manager_typography.dart';

Future<String?> pickApk(
  AppLocalizations strings,
  String name,
  int index,
) async {
  final file = await openFile(
    acceptedTypeGroups: [
      XTypeGroup(label: strings.installApk, extensions: const ['apk']),
    ],
    confirmButtonText: strings.installOn('$name · #$index'),
  );
  return file?.path;
}

Future<DiagnosticSelection?> chooseDiagnosticTargets(
  BuildContext context,
  Object session,
  List<Json> instances,
) {
  final choices = [
    for (final row in instances)
      if (row['index'] is int)
        (
          target: InstanceTarget.capture(session, row),
          label: context.strings.instanceLabel(row),
        ),
  ];
  final marked = <int>{};
  return showManagerDialog<DiagnosticSelection>(
    context: context,
    builder: (dialog) => StatefulBuilder(
      builder: (context, change) {
        final strings = context.strings;
        final all = choices.isNotEmpty && marked.length == choices.length;
        return ContentDialog(
          constraints: const BoxConstraints(maxWidth: 480),
          title: Text(
            strings.exportDiagnostics,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w600,
              fontVariations: ManagerTypography.semibold,
            ),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(strings.diagnosticsPrivacyHint),
              if (choices.isNotEmpty) ...[
                gap12,
                Checkbox(
                  checked: all,
                  onChanged: (yes) => change(() {
                    marked.clear();
                    if (yes == true) {
                      marked.addAll(choices.map((x) => x.target.index));
                    }
                  }),
                  content: Text(strings.selectAllInstances),
                ),
                const SizedBox(height: 6),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 250),
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (final item in choices)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            child: Checkbox(
                              checked: marked.contains(item.target.index),
                              onChanged: (yes) => change(() {
                                final index = item.target.index;
                                if (yes == true) {
                                  marked.add(index);
                                } else {
                                  marked.remove(index);
                                }
                              }),
                              content: Text(
                                '${item.label}  #${item.target.index}',
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
          actions: [
            Button(
              autofocus: true,
              onPressed: () => Navigator.pop(dialog),
              child: Text(strings.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(
                dialog,
                DiagnosticSelection(session, [
                  for (final choice in choices)
                    if (marked.contains(choice.target.index)) choice.target,
                ]),
              ),
              child: Text(strings.selectDirectory),
            ),
          ],
        );
      },
    ),
  );
}
