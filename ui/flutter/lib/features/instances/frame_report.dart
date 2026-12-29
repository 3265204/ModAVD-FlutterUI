import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter/services.dart' show TextInputAction;

import '../../domain/frame_diagnosis.dart';
import '../../l10n/locale_policy.dart';

/// Rescores the same sample locally, without changing the device or restarting
/// the application. Actions below only edit a pending settings draft.
class FrameReport extends StatefulWidget {
  const FrameReport({
    super.key,
    required this.data,
    this.follow,
    this.tune,
    this.acceptsRate,
  });
  final FrameDiagnosis data;
  final VoidCallback? follow;
  final ValueChanged<int>? tune;
  final bool Function(int)? acceptsRate;

  @override
  State<FrameReport> createState() => _FrameReportState();
}

class _FrameReportState extends State<FrameReport> {
  int? selected;
  bool staged = false;

  @override
  void didUpdateWidget(FrameReport oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.data != oldWidget.data) {
      selected = null;
      staged = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.strings;
    final r = widget.data;
    final target = selected ?? r.panel;
    final theme = FluentTheme.of(context);
    final caption = theme.typography.caption;
    const section = Padding(
      padding: EdgeInsets.symmetric(vertical: 8),
      child: Divider(),
    );
    final why = switch (r.cause(target)) {
      FrameCause.heat => s.frameCauseHeat,
      FrameCause.waiting => s.frameCauseWait,
      FrameCause.conflict => s.frameCauseConflict,
      FrameCause.power => s.frameCausePower,
      FrameCause.policy => s.frameCausePolicy,
      FrameCause.varying => s.frameCauseVarying,
      FrameCause.preference => s.frameCausePreference,
      FrameCause.android =>
        widget.follow == null
            ? s.frameCauseAlreadyFollowing
            : r.canFollow(target)
            ? s.frameCauseAndroid
            : s.frameCauseNoDraft,
      FrameCause.changing => s.frameCauseChanging,
      FrameCause.unknown => s.frameCauseUnknown,
      FrameCause.stalled => s.frameCauseStalled,
      FrameCause.plateau => s.frameCausePlateau(r.plateau.toString()),
      FrameCause.workload => s.frameCauseWorkload,
      FrameCause.nearTarget => s.frameCauseNear,
    };
    final render = r.minRender == null
        ? s.unknown
        : r.minRender == r.maxRender
        ? r.minRender!.toStringAsFixed(1)
        : '${r.minRender!.toStringAsFixed(1)}–${r.maxRender!.toStringAsFixed(1)}';
    String policy(ClockEvidence e) => switch (e.state) {
      PolicyLimit.unknown => s.unknown,
      PolicyLimit.open => s.framePolicyOpen,
      PolicyLimit.limited => s.framePolicyLimited(
        (e.ratio! / 10).toStringAsFixed(1),
      ),
      PolicyLimit.transient => s.framePolicyBrief(
        (e.ratio! / 10).toStringAsFixed(1),
      ),
    };
    final heat = switch (r.hostThermal) {
      'observed' => s.frameHeatCounted,
      'unchanged' => s.frameHeatQuiet,
      _ => s.frameHeatUnknown,
    };
    final a = r.activity;
    final hostNotes = [
      if (a.wait case final wait?)
        s.frameVcpuWait((wait / 10).toStringAsFixed(1)),
      if (a.faults case final faults?) s.frameFaults('$faults'),
    ].join(' · ');
    final guest = r.guest.virtual
        ? s.frameVirtual(policy(r.guest))
        : policy(r.guest);
    final result = r.below(target);
    final cadence = selected == null ? null : r.cadenceOption(target);
    final offerRate =
        cadence != null &&
        widget.tune != null &&
        widget.acceptsRate?.call(cadence) == true;
    final offerFollow = r.canFollow(target) && widget.follow != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 8),
        Semantics(
          liveRegion: true,
          child: Text(
            why,
            style: FluentTheme.of(context).typography.bodyStrong,
          ),
        ),
        const SizedBox(height: 5),
        Text(
          s.frameHeader('${r.panel}', render, r.present.toStringAsFixed(2)),
          style: caption,
        ),
        Text(
          r.shortGaps == null
              ? s.frameGaps(r.p95.toStringAsFixed(2), '${r.longGaps}')
              : s.frameGapCounts(
                  r.p95.toStringAsFixed(2),
                  '${r.shortGaps}',
                  '${r.longGaps}',
                ),
          style: caption,
        ),
        section,
        Text(s.frameLimits(policy(r.host), guest), style: caption),
        Text(
          a.count == null
              ? s.frameNoClock
              : s.frameHostSpeed(
                  (a.low! / 1000).toStringAsFixed(2),
                  (a.median! / 1000).toStringAsFixed(2),
                  '${a.count}',
                ),
          style: caption,
        ),
        if (hostNotes.isNotEmpty) Text(hostNotes, style: caption),
        if (r.incomplete) Text(s.framePolicyIncomplete, style: caption),
        Text(
          s.frameHeat(r.thermal < 0 ? s.unknown : '${r.thermal}', heat),
          style: caption,
        ),
        section,
        Wrap(
          spacing: 8,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(s.frameTarget, style: caption),
            SizedBox(
              width: 132,
              child: Semantics(
                label: s.frameTarget,
                child: NumberBox<int>(
                  key: const ValueKey('frame-reference-fps'),
                  value: target,
                  min: 15,
                  max: r.panel,
                  smallChange: 1,
                  textInputAction: TextInputAction.done,
                  clearButton: false,
                  mode: SpinButtonPlacementMode.inline,
                  onChanged: staged
                      ? null
                      : (value) {
                          if (value != null &&
                              value >= 15 &&
                              value <= r.panel) {
                            setState(() {
                              selected = value;
                            });
                          }
                        },
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          result == null
              ? s.frameNoEstimate
              : s.frameEstimate(
                  '${r.excluded}',
                  r.filtered!.toStringAsFixed(2),
                  result ? s.frameBelow : s.frameAbove,
                  '${r.boundary(target)}',
                ),
          style: theme.typography.bodyStrong,
        ),
        const SizedBox(height: 3),
        if (!staged) Text(s.frameTargetHint, style: caption),
        Text(s.frameReference, style: caption),
        if (offerFollow || offerRate || staged) const SizedBox(height: 8),
        if (staged)
          Text(s.frameDraft, style: caption)
        else if (offerFollow)
          Button(
            key: const ValueKey('stage-follow-display'),
            onPressed: () {
              widget.follow!();
              if (mounted) {
                setState(() {
                  staged = true;
                });
              }
            },
            child: Text(s.frameStageFollow),
          )
        else if (offerRate) ...[
          Text(s.frameDivisorHint, style: caption),
          const SizedBox(height: 4),
          Button(
            key: const ValueKey('stage-cadence'),
            onPressed: () {
              widget.tune!(cadence);
              if (mounted) {
                setState(() {
                  staged = true;
                });
              }
            },
            child: Text(s.frameStageHz('$cadence')),
          ),
        ],
      ],
    );
  }
}
