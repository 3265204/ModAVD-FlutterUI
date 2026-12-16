import 'package:fluent_ui/fluent_ui.dart';

import '../../l10n/locale_policy.dart';
import '../../motion_overlays.dart';
import 'component_plan.dart';

enum ComponentChoice { download, classic }

Future<ComponentChoice?> reviewComponentLicense(
  BuildContext context,
  ComponentPlan plan, {
  String? intro,
  required bool offerClassic,
}) {
  return showManagerDialog<ComponentChoice>(
    context: context,
    builder: (dialog) => ContentDialog(
      constraints: const BoxConstraints(maxWidth: 620),
      title: Text(
        dialog.strings.licenseTitle(
          plan.engine == 'next' ? 'Next' : dialog.strings.classic,
          plan.play ? ' + Play' : '',
        ),
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (intro != null) ...[Text(intro), const SizedBox(height: 8)],
            SelectableText(
              dialog.strings.licenseMessage(plan.licenseSource, plan.terms),
            ),
          ],
        ),
      ),
      actions: [
        Button(
          autofocus: true,
          onPressed: () => Navigator.pop(dialog),
          child: Text(dialog.strings.cancel),
        ),
        if (offerClassic)
          Button(
            onPressed: () => Navigator.pop(dialog, ComponentChoice.classic),
            child: Text(dialog.strings.useClassic),
          ),
        FilledButton(
          onPressed: () => Navigator.pop(dialog, ComponentChoice.download),
          child: Text(dialog.strings.acceptAndDownload),
        ),
      ],
    ),
  );
}
