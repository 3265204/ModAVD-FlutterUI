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
  late final _inputs = {
    for (final key in DeviceDraft.fields)
      key: TextEditingController(text: widget.draft.names[key]),
  };

  @override
  void dispose() {
    for (final input in _inputs.values) {
      input.dispose();
    }
    super.dispose();
  }

  void _fill(Map<String, String> values) => widget.update(() {
    for (final key in DeviceDraft.fields) {
      final value = values[key] ?? '';
      widget.draft.names[key] = value;
      _inputs[key]!.text = value;
    }
  });

  Widget _names(DeviceOptions options) {
    final strings = context.strings;
    final draft = widget.draft;
    final preset = options.hardware?[draft.profile];
    final labels = {
      'soc_manufacturer': strings.socMaker,
      'soc_model': strings.cpuSocName,
      'gl_vendor': strings.glMaker,
      'gl_renderer': strings.glName,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        widget.row(
          strings.hardwareNames,
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              Button(
                key: const ValueKey('useModelNames'),
                onPressed: options.profileAvailable && preset != null
                    ? () => _fill(preset)
                    : null,
                child: Text(strings.fillModelNames),
              ),
              Button(
                key: const ValueKey('resetModelNames'),
                onPressed: draft.names.values.any((v) => v.isNotEmpty)
                    ? () => _fill({})
                    : null,
                child: Text(strings.resetModelNames),
              ),
            ],
          ),
          hint: strings.hardwareNamesHint,
        ),
        for (final key in DeviceDraft.fields)
          widget.row(
            labels[key]!,
            Semantics(
              label: labels[key],
              child: TextBox(
                key: ValueKey(key),
                controller: _inputs[key],
                maxLength: 63,
                readOnly: !options.profileAvailable,
                placeholder: strings.defaultHardwareName,
                onChanged: (value) =>
                    widget.update(() => draft.names[key] = value),
              ),
            ),
          ),
      ],
    );
  }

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
          ),
        ),
        extra:
            options.hardware != null &&
                (options.profileAvailable ||
                    draft.names.values.any((v) => v.isNotEmpty))
            ? _names(options)
            : null,
      );
    },
  );

  Widget _render(Widget row, {Widget? extra}) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [?widget.divider, row, ?extra],
  );
}
