import 'package:fluent_ui/fluent_ui.dart';

import '../../domain/values.dart';
import '../../l10n/locale_policy.dart';
import '../../motion_overlays.dart';
import '../../presentation/manager_controls.dart';
import 'keymap_transfer.dart';

Future<void> showMappingCapabilities(
  BuildContext context,
  MappingCapabilities caps,
) {
  return showManagerDialog<void>(
    context: context,
    builder: (dialog) {
      final strings = dialog.strings;
      final origin = switch (caps.source) {
        MappingSupportSource.live => strings.mappingFromRunningEmulator,
        MappingSupportSource.offline => strings.mappingFromSavedCapabilities,
        MappingSupportSource.unknown => strings.unknown,
      };
      Widget entries(String label, Set<String> keys) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          title(label),
          if (keys.isEmpty) muted(strings.noReportedMappingActions),
          for (final key in keys) SelectableText(safe(key)),
        ],
      );
      return ContentDialog(
        constraints: const BoxConstraints(maxWidth: 510),
        title: Text(strings.keySupport),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(origin),
              if (caps.protocol != 1) ...[
                gap12,
                muted(strings.mappingCapabilitiesUnsupportedProtocol),
              ],
              entries(strings.mappingExecuteActions, caps.execute),
              entries(strings.mappingEditActions, caps.edit),
              entries(strings.mappingGuestKeys, caps.guestKeys),
              if (caps.guestKeys.contains('ESCAPE') && !caps.guestEscape) ...[
                gap8,
                muted(strings.mappingEscapeRequiresSupport),
              ],
            ],
          ),
        ),
        actions: [
          button(strings.close, () => Navigator.pop(dialog), primary: true),
        ],
      );
    },
  );
}
