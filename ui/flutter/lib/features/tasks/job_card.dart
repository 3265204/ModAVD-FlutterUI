import 'dart:convert';

import 'package:fluent_ui/fluent_ui.dart';

import '../../presentation/manager_typography.dart';
import 'package:intl/intl.dart';

import '../../brand.dart';
import '../../domain/jobs.dart';
import '../../domain/values.dart';
import '../../l10n/locale_policy.dart';
import '../../motion_overlays.dart';
import '../../presentation/manager_controls.dart';
import '../../presentation/manager_text.dart';

String _heading(BuildContext context, JobSnapshot job) {
  final strings = context.strings;
  final suffix = job.instance == null ? '' : '  #${job.instance}';
  return '${strings.taskName(job.kind)}$suffix';
}

class JobCard extends StatelessWidget {
  const JobCard({
    super.key,
    required this.job,
    required this.reducedMotion,
    required this.onCancel,
    required this.onOpenDirectory,
    required this.onDetails,
  });
  final JobSnapshot job;
  final bool reducedMotion;
  final VoidCallback onCancel, onOpenDirectory, onDetails;

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    final tokens = context.tokens;
    final failed = job.state == JobState.failed || job.launchFailed;
    final percent = job.percent;
    final status = job.cancelingUpdate ? strings.clBatchCreateStopping : strings.jobStatus(job.raw);
    final summary = strings.taskSummary(job);
    final details = Row(
      children: [
        Icon(
          failed
              ? FluentIcons.warning
              : job.active
              ? FluentIcons.sync
              : FluentIcons.task_list,
          size: 18,
          color: failed
              ? tokens.criticalInk
              : (tokens.highContrast
                    ? tokens.infoInk
                    : ModAvdBrand.ink(tokens.dark)),
        ),
        space12,
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${_heading(context, job)}   ·   $status',
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontVariations: ManagerTypography.semibold,
                ),
              ),
              if (job.active && summary.isNotEmpty && summary != status) ...[
                const SizedBox(height: 4),
                Text(
                  summary,
                  style: TextStyle(
                    color: secondaryInk(context),
                    fontSize: 12,
                    height: 1.5,
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
    final actions = Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        if (job.cancelable) button(strings.cancel, onCancel),
        if (job.kind == 'collect-info' && job.state == JobState.completed)
          button(strings.openDirectory, onOpenDirectory),
        button(strings.details, onDetails),
      ],
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: surface(
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            LayoutBuilder(
              builder: (context, size) {
                final narrow =
                    size.maxWidth < MediaQuery.textScalerOf(context).scale(430);
                return narrow
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [details, gap12, actions],
                      )
                    : Row(
                        children: [
                          Expanded(child: details),
                          space12,
                          actions,
                        ],
                      );
              },
            ),
            if (job.active) ...[
              gap12,
              Semantics(
                label: strings.taskProgress,
                value: percent == null ? null : '${percent.round()}%',
                child: ManagerProgressBar(
                  value: percent,
                  reducedMotion: reducedMotion,
                  semanticLabel: strings.taskProgress,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

Future<void> showJobDetails(BuildContext context, JobSnapshot job) {
  var technical = false;
  return showManagerDialog<void>(
    context: context,
    builder: (dialog) => StatefulBuilder(
      builder: (context, redraw) {
        final strings = context.strings;
        final format = DateFormat.yMd(strings.localeName).add_Hms();
        final status = job.cancelingUpdate ? strings.clBatchCreateStopping : strings.jobStatus(job.raw);
        final summary = strings.taskSummary(job);
        String time(Object? raw) {
          final instant = DateTime.tryParse(val(raw));
          return instant == null
              ? safe(val(raw))
              : format.format(instant.toLocal());
        }

        Widget field(String label, String value) => Padding(
          padding: const EdgeInsets.only(top: 12),
          child: InfoLabel(label: label, child: SelectableText(value)),
        );
        return ManagerDialog(
          constraints: const BoxConstraints(maxWidth: 600),
          title: Text(strings.taskTitle(job.id)),
          content: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  _heading(context, job),
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontVariations: ManagerTypography.semibold,
                  ),
                ),
                field(strings.state, status),
                if (job.active && summary.isNotEmpty && summary != status)
                  field(strings.details, summary),
                if ((job.active ? job.percent : null) case final double percent)
                  field(strings.taskProgress, '${percent.round()}%'),
                if (val(job.raw['created_at']).isNotEmpty)
                  field(strings.taskCreatedAt, time(job.raw['created_at'])),
                if (val(job.raw['finished_at']).isNotEmpty)
                  field(strings.taskFinishedAt, time(job.raw['finished_at'])),
                for (final warning in job.warnings) ...[
                  gap8,
                  SelectableText(warning),
                ],
                gap12,
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Semantics(
                    expanded: technical,
                    child: Button(
                      onPressed: () => redraw(() => technical = !technical),
                      child: Text(strings.taskTechnicalDetails),
                    ),
                  ),
                ),
                if (technical) ...[
                  gap8,
                  surface(
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 240),
                      child: SingleChildScrollView(
                        child: SelectableText(
                          safe(
                            const JsonEncoder.withIndent('  ').convert(job.raw),
                          ),
                          style: ManagerTypography.technical,
                        ),
                      ),
                    ),
                    pad: 12,
                  ),
                ],
              ],
            ),
          ),
          actions: [
            Button(
              onPressed: () => Navigator.pop(dialog),
              child: Text(strings.close),
            ),
          ],
        );
      },
    ),
  );
}
