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
    final tokens = context.tokens;
    final shades = [
      tokens.highContrast ? tokens.infoInk : ModAvdBrand.ink(tokens.dark),
      tokens.storageSystemSeries,
      tokens.storageImagesSeries,
      tokens.storageAvdSeries,
      tokens.highContrast ? tokens.storageFreeTrack : secondaryInk(context),
    ];
    final weights = report.distribution;
    final activeCategories = [
      for (final (i, k) in StorageCategory.values.indexed)
        if (weights.containsKey(k)) (i, k, weights[k]!),
    ];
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
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                  fontVariations: ManagerTypography.semibold,
                ),
              ),
              gap8,
              muted(strings.availableSpace(strings.formatSize(report.free))),
              gap20,
              DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(4),
                  border: tokens.highContrast
                      ? Border.all(
                          color: tokens.cardStroke,
                          width: tokens.strokeWidth,
                        )
                      : null,
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: Row(
                    children: [
                      for (final (pos, (i, _, weight))
                          in activeCategories.indexed)
                        Expanded(
                          flex: weight,
                          child: Container(
                            height: 12,
                            decoration: BoxDecoration(
                              color: shades[i],
                              border: tokens.highContrast && pos > 0
                                  ? Border(
                                      left: BorderSide(
                                        color: tokens.cardFill,
                                        width: tokens.strokeWidth,
                                      ),
                                    )
                                  : null,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              gap12,
              Wrap(
                spacing: 20,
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
          pad: 24,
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
