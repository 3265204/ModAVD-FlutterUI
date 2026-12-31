import 'package:fluent_ui/fluent_ui.dart';

import '../../domain/ccd_affinity.dart';
import '../../domain/values.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../l10n/locale_policy.dart';
import '../../performance.dart';
import '../../presentation/manager_controls.dart';

Map<String, String> ccdChoices(
  AppLocalizations strings,
  CCDSetting setting,
  String mode,
) {
  final ccdGroups = setting.groups;
  final options = {
    'auto': strings.ccdDefault,
    if (ccdGroups.length >= 2) ...{
      'off': strings.ccdOff,
      'balanced': strings.ccdAuto,
      for (final group in ccdGroups)
        '${group.id}': group.cacheMiB > 0
            ? strings.ccdCacheChoice(group.id, group.cores, group.cacheMiB)
            : strings.ccdChoice(group.id, group.cores),
    },
  };
  if (!options.containsKey(mode)) {
    options[mode] = strings.unavailableSelection(mode);
  }
  return options;
}

/// Edits stay in the form until Save. Live masks come from a separate
/// per-instance readback, never from the selected group or last CPU.
class CCDPanel extends StatefulWidget {
  const CCDPanel({
    super.key,
    required this.setting,
    required this.mode,
    required this.cpu,
    required this.initial,
    required this.read,
    required this.onChanged,
    required this.row,
  });

  final CCDSetting setting;
  final String mode;
  final int cpu;
  final Object? initial;
  final Future<Object?> Function()? read;
  final ValueChanged<String> onChanged;
  final PerformanceRowBuilder row;

  @override
  State<CCDPanel> createState() => _CCDPanelState();
}

class _CCDPanelState extends State<CCDPanel> {
  late Object? _status = widget.initial;
  bool _busy = false;

  Future<void> _read() async {
    final read = widget.read;
    if (_busy || read == null) return;
    setState(() => _busy = true);
    Object? next;
    try {
      next = await read();
    } catch (_) {
      // A failed read must not retain a previous success.
    }
    if (!mounted) return;
    setState(() {
      _status = next;
      _busy = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    final style = FluentTheme.of(context).typography.caption;
    final ccdGroups = widget.setting.groups;
    final mode = widget.mode;
    String ccdHint(String mode) {
      if (ccdGroups.length < 2) return strings.ccdUnavailable;
      if (mode == 'auto') return strings.ccdDefaultHint;
      if (mode == 'off') return strings.ccdOffHint;
      final candidates = ccdGroups.where(
        (group) => mode == 'balanced' || mode == '${group.id}',
      );
      if (candidates.isEmpty) return strings.ccdUnavailable;
      final widest = candidates.reduce(
        (a, b) => a.logical >= b.logical ? a : b,
      );
      if (widget.cpu > widest.logical) {
        return strings.ccdOverLimit(widest.logical);
      }
      final summary = mode == 'balanced'
          ? strings.ccdAutoHint
          : strings.ccdCpus(widest.cpus);
      if (widget.cpu <= widest.cores) return summary;
      final smt = strings.ccdUsingSMT(widest.cores);
      return '$summary\n$smt';
    }

    final options = ccdChoices(strings, widget.setting, mode);
    final current = obj(_status);
    final active = current['mode'] == mode ? verifiedCCD(current) : null;
    final status =
        current['mode'] == mode && current['exceeds_capacity'] == true
        ? strings.ccdNotEnough
        : active == null ||
              !ccdGroups.any(
                (g) => g.id == active.group && active.workers <= g.logical,
              )
        ? strings.ccdUnconfirmed
        : strings.ccdActive(active.group, active.workers);
    return widget.row(
      strings.ccdAffinity,
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            key: const ValueKey('ccd-affinity'),
            label: strings.ccdAffinity,
            child: choice(
              options,
              mode,
              widget.onChanged,
              width: double.infinity,
            ),
          ),
          const SizedBox(height: 6),
          Text(ccdHint(mode), style: style),
          if (widget.read != null &&
              ccdGroups.length >= 2 &&
              (mode == 'balanced' || ccdGroups.any((g) => mode == '${g.id}')) &&
              mode == widget.setting.mode)
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              children: [
                Text(status, style: style),
                HyperlinkButton(
                  key: const ValueKey('ccd-refresh'),
                  onPressed: _busy ? null : _read,
                  child: Text(strings.refresh),
                ),
              ],
            ),
        ],
      ),
      hint: strings.ccdHint,
    );
  }
}
