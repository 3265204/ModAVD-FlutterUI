import 'dart:math' as math;

import '../../../domain/jobs.dart';
import '../../../l10n/generated/app_localizations.dart';

class ClassicStepSpec {
  const ClassicStepSpec({
    required this.text,
    required this.at,
    this.grow,
  });

  final String text;
  final double at;
  final int? grow;
}

class ClassicPlanSpec {
  const ClassicPlanSpec({
    required this.steps,
    this.names,
    this.other = 0,
    this.texts,
  });

  final List<ClassicStepSpec> steps;
  final Map<String, int>? names;
  final int other;
  final Map<String, String>? texts;
}

class ClassicProgress {
  const ClassicProgress({
    required this.at,
    required this.share,
    required this.text,
    required this.percent,
    required this.left,
    required this.steps,
    required this.fills,
    required this.grows,
    required this.roam,
    this.drain = false,
  });

  final int at;
  final double? share;
  final String text;
  final String percent;
  final String left;
  final List<String> steps;
  final List<double> fills;
  final List<int> grows;
  final bool roam;
  final bool drain;

  ClassicProgress copyWith({
    int? at,
    double? share,
    String? text,
    String? percent,
    String? left,
    List<String>? steps,
    List<double>? fills,
    List<int>? grows,
    bool? roam,
    bool? drain,
  }) =>
      ClassicProgress(
        at: at ?? this.at,
        share: share ?? this.share,
        text: text ?? this.text,
        percent: percent ?? this.percent,
        left: left ?? this.left,
        steps: steps ?? this.steps,
        fills: fills ?? this.fills,
        grows: grows ?? this.grows,
        roam: roam ?? this.roam,
        drain: drain ?? this.drain,
      );
}

/// Exact 1:1 port of `internal/ui/web/js/steps.js`.
abstract final class ClassicSteps {
  static double _clamp01(double x) => x.clamp(0.0, 1.0);

  static String needText(AppLocalizations l10n, num seconds) => seconds > 90
      ? l10n.clTimeNeedMin((seconds / 60).ceil())
      : l10n.clTimeNeedSec(math.max(1, seconds.ceil()));

  static String leftText(AppLocalizations l10n, num seconds) => seconds > 90
      ? l10n.clTimeMin((seconds / 60).ceil())
      : l10n.clTimeSec(math.max(1, seconds.ceil()));

  static ClassicPlanSpec _planFor(AppLocalizations l10n, String kind) =>
      switch (kind) {
        'start' => ClassicPlanSpec(
            steps: [
              ClassicStepSpec(text: l10n.clStepBoot1, at: 0.1),
              ClassicStepSpec(text: l10n.clStepBoot2, at: 0.61),
              ClassicStepSpec(text: l10n.clStepBoot3, at: 1.0),
            ],
          ),
        'create' => ClassicPlanSpec(
            steps: [
              ClassicStepSpec(text: l10n.clStepNew1, at: 0.04, grow: 12),
              ClassicStepSpec(text: l10n.clStepNew2, at: 0.76, grow: 50),
              ClassicStepSpec(text: l10n.clStepNew3, at: 0.88, grow: 22),
              ClassicStepSpec(text: l10n.clStepNew4, at: 1.0, grow: 16),
            ],
            names: const {
              'queued': 0,
              'create': 0,
              'launch': 1,
              'boot': 1,
              'create_stop': 3,
              'done': 3,
            },
            other: 2,
            texts: {'queued': l10n.clStepWait},
          ),
        'install' => ClassicPlanSpec(
            steps: [
              ClassicStepSpec(text: l10n.clStepSend, at: 0.5),
              ClassicStepSpec(text: l10n.clStepSetup, at: 1.0),
            ],
            names: const {'install': 1, 'done': 1},
            other: 1,
          ),
        'import-game' => ClassicPlanSpec(
            steps: const [ClassicStepSpec(text: '', at: 1.0)],
            texts: {
              'precheck': l10n.clStepPrep,
              'start': l10n.clStepPrep,
              'estimate': l10n.clStepPrep,
              'copy': l10n.clStepCopy,
              'install': l10n.clStepInstall,
            },
          ),
        'import-instance' => ClassicPlanSpec(
            steps: const [ClassicStepSpec(text: '', at: 1.0)],
            texts: {
              'archive': l10n.clStepData,
              'archive_rebuild': l10n.clStepRebuild,
            },
          ),
        'components' => ClassicPlanSpec(
            steps: [
              ClassicStepSpec(text: l10n.clStepGet, at: 0.9),
              ClassicStepSpec(text: l10n.clStepVerify, at: 0.97),
              ClassicStepSpec(text: l10n.clStepUnzip, at: 1.0),
            ],
            names: const {
              'downloading': 0,
              'verifying': 1,
              'extracting': 2,
              'done': 2,
            },
            other: 0,
          ),
        'update' => ClassicPlanSpec(
            steps: [
              ClassicStepSpec(text: l10n.clStepGet, at: 0.8),
              ClassicStepSpec(text: l10n.clStepUnzip, at: 0.92),
              ClassicStepSpec(text: l10n.clStepReplace, at: 1.0),
            ],
            names: const {
              'downloading': 0,
              'extracting': 1,
              'installing': 2,
              'stopping': 2,
              'handoff': 2,
              'done': 2,
            },
            other: 0,
          ),
        'disk-reclaim' => ClassicPlanSpec(
            steps: [
              ClassicStepSpec(text: l10n.clStepTrim, at: 0.35),
              ClassicStepSpec(text: l10n.clStepPack, at: 0.9),
              ClassicStepSpec(text: l10n.clStepLast, at: 1.0),
            ],
            names: const {
              'reclaim': 0,
              'reclaim_boot': 0,
              'reclaim_trim': 0,
              'reclaim_wait': 0,
              'reclaim_stop': 1,
              'reclaim_compact': 1,
              'reclaim_restart': 2,
              'done': 2,
            },
            other: 0,
          ),
        'clone' => ClassicPlanSpec(
            steps: [
              ClassicStepSpec(text: l10n.clStepData, at: 0.99, grow: 92),
              ClassicStepSpec(text: l10n.clStepLast, at: 1.0, grow: 8),
            ],
          ),
        _ => const ClassicPlanSpec(
            steps: [ClassicStepSpec(text: '', at: 1.0)],
          ),
      };

  static ClassicProgress rootProgress(
    AppLocalizations l10n,
    JobSnapshot job, {
    required bool canceling,
  }) {
    if (canceling) {
      return progressOf(l10n, '').copyWith(text: l10n.clBatchCreateStopping);
    }
    final done = job.progress['done'];
    final total = job.progress['total'];
    return progressOf(
      l10n,
      job.kind,
      share: done is num && done > 0 && total is num && total > 0
          ? done / total
          : null,
      name: job.progress['step']?.toString() ?? '',
      left: job.remaining,
    );
  }

  static ClassicProgress progressOf(
    AppLocalizations l10n,
    String kind, {
    double? share,
    String name = '',
    num? left,
    int from = 0,
  }) {
    final plan = _planFor(l10n, kind);
    final steps = plan.steps;
    final names = plan.names;
    var at = share == null ? 0 : steps.indexWhere((s) => share < s.at);
    if (at < 0) at = steps.length - 1;
    final download = kind == 'update' && name == 'downloading';
    var effectiveShare = share;
    if (names != null && name.isNotEmpty) {
      final namedIndex = names[name] ?? plan.other;
      at = math.max(from, namedIndex);
      if (effectiveShare != null && !download) {
        effectiveShare = math.min(effectiveShare, steps[at].at);
      }
    }
    final start = at > 0 ? steps[at - 1].at : 0.0;
    final inside = effectiveShare == null
        ? 0.0
        : download
        ? _clamp01(effectiveShare)
        : _clamp01((effectiveShare - start) / (steps[at].at - start));
    return ClassicProgress(
      at: at,
      share: effectiveShare,
      text: plan.texts?[name] ?? steps[at].text,
      percent: effectiveShare == null
          ? ''
          : download && effectiveShare > 0 && effectiveShare < 0.01
          ? '<1%'
          : '${(_clamp01(effectiveShare) * 100 + 1e-9).floor()}%',
      left: (left != null && left > 0) ? leftText(l10n, left) : '',
      steps: [for (final s in steps) s.text],
      fills: [
        for (var i = 0; i < steps.length; i++)
          i < at ? 1.0 : i > at ? 0.0 : inside,
      ],
      grows: [
        for (var i = 0; i < steps.length; i++)
          steps[i].grow ??
              ((steps[i].at - (i > 0 ? steps[i - 1].at : 0.0)) * 100).round(),
      ],
      roam: effectiveShare == null,
    );
  }
}
