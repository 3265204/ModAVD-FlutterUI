import 'package:fluent_ui/fluent_ui.dart';

import '../../brand.dart';
import '../../domain/manager_reports.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../l10n/locale_policy.dart';
import '../../presentation/manager_controls.dart';
import '../../presentation/manager_text.dart';
import '../../presentation/manager_typography.dart';

extension on StorageCategory {
  String label(AppLocalizations strings) => switch (this) {
    StorageCategory.instances => strings.instance,
    StorageCategory.components => strings.components,
    StorageCategory.cache => strings.cache,
    StorageCategory.logs => strings.logs,
    StorageCategory.other => strings.other,
  };
}

class StorageOverview extends StatelessWidget {
  const StorageOverview({
    super.key,
    required this.report,
    required this.canManage,
    required this.onManage,
  });
  final StorageReport report;
  final Set<int> canManage;
  final ValueChanged<int> onManage;

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    final dark = FluentTheme.of(context).brightness == Brightness.dark;
    final shades = [
      ModAvdBrand.ink(dark),
      dark ? const Color(0xff70deb1) : const Color(0xff087349),
      const Color(0xff9d76de),
      const Color(0xffe39a45),
      secondaryInk(context),
    ];
    final weights = report.distribution;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        surface(
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                strings.usedSpace(strings.formatSize(report.total)),
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w600,
                  fontVariations: ManagerTypography.semibold,
                ),
              ),
              gap8,
              muted(strings.availableSpace(strings.formatSize(report.free))),
              gap20,
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: Row(
                  children: [
                    for (final (i, k) in StorageCategory.values.indexed)
                      if (weights.containsKey(k))
                        Expanded(
                          flex: weights[k]!,
                          child: Container(height: 10, color: shades[i]),
                        ),
                  ],
                ),
              ),
              gap12,
              Wrap(
                spacing: 22,
                runSpacing: 8,
                children: [
                  for (final (i, k) in StorageCategory.values.indexed)
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        dot(shades[i]),
                        space8,
                        Text(
                          '${k.label(strings)}  ${strings.formatSize(report.categories[k])}',
                        ),
                      ],
                    ),
                ],
              ),
            ],
          ),
          pad: 22,
        ),
        title(strings.usageByInstance),
        for (final x in report.instances)
          line(
            FluentIcons.hard_drive,
            '#${x.index}    ${strings.formatSize(x.total)}',
            strings.diskUsage(
              strings.formatSize(x.data),
              strings.formatSize(x.overlay),
            ),
            action: button(
              strings.manage,
              canManage.contains(x.index) ? () => onManage(x.index) : null,
            ),
          ),
        if (report.unreadable > 0 || report.skipped > 0)
          muted(strings.scanSkipped(report.unreadable, report.skipped)),
      ],
    );
  }
}
