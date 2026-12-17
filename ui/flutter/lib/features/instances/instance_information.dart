import 'package:fluent_ui/fluent_ui.dart';

import '../../domain/values.dart';
import '../../instance_activity.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../l10n/locale_policy.dart';
import '../../presentation/manager_controls.dart';
import '../../presentation/manager_text.dart';
import 'gallery_source.dart';
import 'instance_visuals.dart';
import '../../presentation/manager_typography.dart';

/// Labels are presentation, never storage keys or the identity of a row.
enum InstanceFact {
  engine,
  processor,
  memory,
  displaySettings,
  dataDisk;

  String label(AppLocalizations strings) => switch (this) {
    engine => strings.engine,
    processor => strings.processor,
    memory => strings.memory,
    displaySettings => strings.displaySettings,
    dataDisk => strings.dataDisk,
  };
}

Map<InstanceFact, String> instanceFacts(
  Json instance,
  AppLocalizations strings,
) {
  final config = obj(instance['config']);
  final disk = obj(instance['data_space']);
  bool has(String key) => config[key] is int && (config[key] as int) > 0;
  final configured = <String>[
    if (has('data_partition_gb'))
      strings.configuredCapacity(val(config['data_partition_gb'])),
    if (disk['host_bytes'] case final int allocated when allocated > -1)
      strings.storageUsed(strings.formatSize(allocated)),
    if (disk['total_bytes'] case final int total when total > 0)
      if (disk['free_bytes'] case final int free
          when free >= 0 && free <= total)
        strings.androidFreeSpace(strings.formatSize(free)),
  ];
  return {
    InstanceFact.engine: switch (instance['engine']) {
      'next' => 'Next · Android 17',
      null || '' || 'classic' => strings.classicAndroid14,
      _ => strings.engineLabel(instance),
    },
    if (has('cpu'))
      InstanceFact.processor: strings.coreCount(
        (config['cpu'] as num?)?.toInt() ?? 0,
      ),
    if (has('memory_mb'))
      InstanceFact.memory: strings.formatSize(
        (config['memory_mb'] as int) * (1 << 20),
      ),
    if (has('width') && has('height'))
      InstanceFact.displaySettings: [
        "${config['width']} × ${config['height']}",
        if (has('fps'))
          instance['engine'] == 'next'
              ? "${config['fps']} Hz"
              : "${config['fps']} FPS",
      ].join(' · '),
    if (configured.isNotEmpty) InstanceFact.dataDisk: configured.join(' · '),
  };
}

class InstanceOverview extends StatelessWidget {
  const InstanceOverview({
    super.key,
    required this.instance,
    required this.copyAddress,
  });
  final Json instance;
  final ValueChanged<String>? copyAddress;

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    final facts = instanceFacts(instance, strings);
    final disk = obj(instance['data_space']);
    final host = val(instance['adb_address']);
    final portMatch = RegExp(r'^127\.0\.0\.1:(\d{1,5})$').firstMatch(host);
    final port = int.tryParse(portMatch?.group(1) ?? '');
    final online = instance['running'] == true && instance['booted'] == true;
    final address = online && port != null && port >= 1 && port <= 65535
        ? host
        : null;
    final components = [
      if (instance['play_store'] == true) strings.playStore,
      if (instance['bridge'] == 'installed') strings.bridge,
      if (instance['kernelsu'] == true) 'KernelSU',
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final fact in facts.entries)
          line(
            fact.key == InstanceFact.dataDisk
                ? FluentIcons.hard_drive
                : FluentIcons.tablet,
            fact.key.label(strings),
            fact.value,
          ),
        if (disk['low'] == true || disk['state'] == 'host_low')
          if (val(disk['message']).isNotEmpty)
            InfoBar(
              title: Text(safe(disk['message'])),
              severity: InfoBarSeverity.warning,
            ),
        if (components.isNotEmpty)
          line(
            FluentIcons.package,
            strings.installedComponents,
            components.join(' · '),
          ),
        line(
          FluentIcons.network_tower,
          strings.adbConnection,
          address ??
              (online ? strings.noConnectionAddress : strings.startToCopy),
          action: button(
            strings.copyAddress,
            address == null || copyAddress == null
                ? null
                : () => copyAddress!(address),
          ),
        ),
      ],
    );
  }
}

class InstanceInspector extends StatelessWidget {
  const InstanceInspector({
    super.key,
    required this.source,
    required this.item,
    required this.action,
    required this.onOpen,
    this.compact = false,
  });
  final InstanceSource source;
  final Json item;
  final VoidCallback? action;
  final ValueChanged<int> onOpen;
  final bool compact;
  @override
  Widget build(BuildContext context) {
    final x = item;
    final strings = context.strings;
    final dark = FluentTheme.of(context).brightness == Brightness.dark;
    final hair = surfaceBorder(context);
    final c = obj(x['config']);
    final index = x['index'] as int;
    final condition = source.power(x);
    final activity = source.activityFor(x, condition);
    final details = <(String, String)>[
      if (!compact) (strings.state, strings.powerLabel(condition.phase)),
      for (final fact in instanceFacts(x, strings).entries)
        (fact.key.label(strings), fact.value),
    ];
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(18, 24, 18, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: dark
                      ? const Color(0xff292929)
                      : const Color(0xffefefef),
                  borderRadius: BorderRadius.circular(6),
                ),
                alignment: Alignment.center,
                child: DeviceOutline(
                  portrait: c['orientation'] == 'portrait',
                  color: dark
                      ? const Color(0xffb8b8b8)
                      : const Color(0xff636363),
                  scale: .74,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      strings.instanceLabel(x),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        fontVariations: ManagerTypography.semibold,
                      ),
                    ),
                    muted(strings.emulatorNumber(val(index))),
                  ],
                ),
              ),
            ],
          ),
          gap12,
          PowerMark(condition),
          if (activity != null) InstanceStep(activity: activity),
          if (condition.phase.changing && condition.progress != null) ...[
            gap8,
            ProgressBar(value: condition.progress! * 100),
          ],
          gap12,
          Row(
            children: [
              Expanded(
                child: button(
                  condition.phase.problem
                      ? strings.retry
                      : condition.phase.active
                      ? strings.shutDown
                      : strings.start,
                  action,
                  primary: true,
                  symbol: x['running'] == true
                      ? WindowsIcons.power_button
                      : WindowsIcons.play,
                ),
              ),
              space8,
              Expanded(child: button(strings.manage, () => onOpen(index))),
            ],
          ),
          gap20,
          Container(height: 1, color: hair),
          gap12,
          for (final (label, value) in details)
            Padding(
              padding: EdgeInsets.symmetric(vertical: compact ? 6 : 7),
              child: Row(
                children: [
                  SizedBox(width: 58, child: muted(label, 13)),
                  Expanded(
                    child: Text(value, style: const TextStyle(fontSize: 13)),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
