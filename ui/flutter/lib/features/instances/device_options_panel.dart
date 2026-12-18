import 'package:fluent_ui/fluent_ui.dart';

import '../../domain/device_options.dart';
import '../../domain/manager_problem.dart';
import '../../domain/values.dart';
import '../../l10n/locale_policy.dart';
import '../../presentation/manager_controls.dart';

/// Load per-instance presets without blocking other settings.
class DeviceOptionsPanel extends StatefulWidget {
  const DeviceOptionsPanel({
    super.key,
    required this.read,
    required this.draft,
    required this.update,
  });

  final Future<Json> Function() read;
  final DeviceDraft draft;
  final StateSetter update;

  @override
  State<DeviceOptionsPanel> createState() => _DeviceOptionsPanelState();
}

class _DeviceOptionsPanelState extends State<DeviceOptionsPanel> {
  late final _options = widget.read().then(DeviceOptions.read);

  @override
  Widget build(BuildContext context) => FutureBuilder<DeviceOptions?>(
    future: _options,
    builder: (context, snapshot) {
      final strings = context.strings;
      final options = snapshot.data;
      if (snapshot.hasError) {
        if (snapshot.error case Problem(status: 404 || 405)) {
          return const SizedBox.shrink();
        }
        return Padding(
          padding: const EdgeInsets.only(top: 12),
          child: Text(strings.deviceOptionsReadError),
        );
      }
      if (options == null) return const SizedBox.shrink();

      final draft = widget.draft;
      final profiles = {
        'default': strings.defaultDeviceModel,
        if (options.profileAvailable) ...options.profiles,
      };
      final caption = FluentTheme.of(context).typography.caption;
      Widget field(
        String id,
        String label,
        Map<String, String> choices,
        String current,
        ValueChanged<String> change,
      ) => InfoLabel(
        key: ValueKey(id),
        label: label,
        child: choice(
          choices,
          current,
          (value) => widget.update(() => change(value)),
          width: double.infinity,
          enabled: choices.length > 1,
        ),
      );
      // A disconnected GPU or unavailable preset is still configured.
      // Don't silently replace it when the user edits an unrelated field.
      if (!profiles.containsKey(draft.profile)) {
        profiles[draft.profile] = strings.unavailableSelection(
          options.profiles[draft.profile] ?? draft.profile,
        );
      }
      return Padding(
        padding: const EdgeInsets.only(top: 12),
        child: surface(
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              field(
                'device_profile',
                strings.deviceModel,
                profiles,
                draft.profile,
                (value) => draft.profile = value,
              ),
              gap8,
              Text(
                options.profileAvailable
                    ? strings.deviceModelHelp
                    : strings.deviceModelUnavailable,
                style: caption,
              ),
            ],
          ),
          pad: 11,
        ),
      );
    },
  );
}
