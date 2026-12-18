import 'package:fluent_ui/fluent_ui.dart';

import '../../domain/device_options.dart';
import '../../domain/manager_problem.dart';
import '../../domain/values.dart';
import '../../l10n/locale_policy.dart';
import '../../performance.dart';
import '../../presentation/manager_controls.dart';

/// Load per-instance presets without blocking other settings.
class DeviceOptionsPanel extends StatefulWidget {
  const DeviceOptionsPanel({
    super.key,
    required this.read,
    required this.draft,
    required this.update,
    required this.row,
    this.divider,
  });

  final Future<Json> Function() read;
  final DeviceDraft draft;
  final StateSetter update;
  final PerformanceRowBuilder row;
  final Widget? divider;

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
        return _render(
          widget.row(strings.deviceModel, Text(strings.deviceOptionsReadError)),
        );
      }
      if (options == null) return const SizedBox.shrink();

      final draft = widget.draft;
      final profiles = {
        'default': strings.defaultDeviceModel,
        if (options.profileAvailable) ...options.profiles,
      };
      // An unavailable preset stays selected until the user resets it.
      if (!profiles.containsKey(draft.profile)) {
        profiles[draft.profile] = strings.unavailableSelection(
          options.profiles[draft.profile] ?? draft.profile,
        );
      }
      return _render(
        KeyedSubtree(
          key: const ValueKey('device_profile'),
          child: widget.row(
            strings.deviceModel,
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 288),
                child: Semantics(
                  label: strings.deviceModel,
                  child: choice(
                    profiles,
                    draft.profile,
                    (value) => widget.update(() => draft.profile = value),
                    width: double.infinity,
                    enabled: profiles.length > 1,
                  ),
                ),
              ),
            ),
            hint: options.profileAvailable
                ? strings.deviceModelHelp
                : strings.deviceModelUnavailable,
          ),
        ),
      );
    },
  );

  Widget _render(Widget row) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [?widget.divider, row],
  );
}
