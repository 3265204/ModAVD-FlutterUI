import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter/services.dart' show LogicalKeyboardKey;

import '../../l10n/locale_policy.dart';
import '../../motion_overlays.dart';
import 'creation_flow.dart';
import '../../presentation/manager_typography.dart';

enum MissingProgramChoice { official, classic }

Future<MissingProgramChoice?> chooseMissingProgram(
  BuildContext context,
  CreationRequirements requirements, {
  required bool offerClassic,
}) => showManagerDialog<MissingProgramChoice>(
  context: context,
  builder: (dialog) => CallbackShortcuts(
    bindings: {
      const SingleActivator(LogicalKeyboardKey.escape): () =>
          Navigator.pop(dialog),
    },
    child: ContentDialog(
      constraints: const BoxConstraints(maxWidth: 480),
      title: Text(
        requirements.engine == 'next'
            ? dialog.strings.nextNotReady
            : dialog.strings.missingClassicProgram,
      ),
      content: Text(
        offerClassic
            ? dialog.strings.nextPackageRequired
            : dialog.strings.programNotDownloadable,
      ),
      actions: [
        Button(
          autofocus: true,
          onPressed: () => Navigator.pop(dialog),
          child: Text(dialog.strings.cancel),
        ),
        if (offerClassic)
          Button(
            onPressed: () =>
                Navigator.pop(dialog, MissingProgramChoice.classic),
            child: Text(dialog.strings.useClassic),
          ),
        FilledButton(
          onPressed: () => Navigator.pop(dialog, MissingProgramChoice.official),
          child: Text(dialog.strings.getFullPackage),
        ),
      ],
    ),
  ),
);

typedef CreationName = ({String title, bool customize});

Future<CreationName?> chooseInstanceName(
  BuildContext context, {
  required int? nextFree,
  required bool canCustomize,
}) async {
  final suggested = nextFree == null ? '' : 'mas_$nextFree';
  final input = TextEditingController(text: suggested);
  if (suggested.isNotEmpty) {
    input.selection = TextSelection(
      baseOffset: 0,
      extentOffset: suggested.length,
    );
  }
  CreationName selection({bool customize = false}) {
    final title = input.text.trim();
    // Let Go assign the real free index and name after its orphan and port checks.
    return (title: title == suggested ? '' : title, customize: customize);
  }

  return showManagerDialog<CreationName>(
    onClosed: input.dispose,
    context: context,
    builder: (dialog) => ContentDialog(
      constraints: const BoxConstraints(maxWidth: 362),
      title: Text(
        dialog.strings.createEmulator,
        style: TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w600,
          fontVariations: ManagerTypography.semibold,
        ),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(dialog.strings.name),
          const SizedBox(height: 6),
          SizedBox(
            height: MediaQuery.textScalerOf(dialog).scale(14) + 20,
            child: TextBox(
              controller: input,
              autofocus: true,
              maxLines: 1,
              minLines: 1,
              placeholder: dialog.strings.automaticName,
              onSubmitted: (_) => Navigator.pop(dialog, selection()),
            ),
          ),
          if (canCustomize) ...[
            const SizedBox(height: 8),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: HyperlinkButton(
                key: const ValueKey('customize-instance'),
                onPressed: () =>
                    Navigator.pop(dialog, selection(customize: true)),
                child: Text(dialog.strings.customizeResources),
              ),
            ),
          ],
        ],
      ),
      actions: [
        Button(
          onPressed: () => Navigator.pop(dialog),
          child: Text(dialog.strings.cancel),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(dialog, selection()),
          child: Text(dialog.strings.create),
        ),
      ],
    ),
  );
}
