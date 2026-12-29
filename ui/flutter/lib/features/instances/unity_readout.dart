import 'dart:async';

import 'package:fluent_ui/fluent_ui.dart';
import '../../domain/frame_diagnosis.dart';
import '../../domain/unity_refresh.dart';
import 'frame_report.dart';
import '../../domain/values.dart';
import '../../l10n/locale_policy.dart';

/// Only read on request. Polling the guest from the settings page can alter timing.
class UnityReadout extends StatefulWidget {
  const UnityReadout({
    super.key,
    required this.read,
    this.diagnose,
    this.follow,
    this.tune,
    this.acceptsRate,
  });
  final Future<Json> Function(Future<void> canceled)? diagnose;
  final VoidCallback? follow;
  final ValueChanged<int>? tune;
  final bool Function(int)? acceptsRate;
  final Future<Json> Function() read;

  @override
  State<UnityReadout> createState() => _UnityReadoutState();
}

class _UnityReadoutState extends State<UnityReadout> {
  UnityRefreshReading? last;
  bool busy = false;
  bool failed = false;

  FrameDiagnosis? report;
  bool incomplete = false;
  Completer<void>? pending;

  void cancel() {
    pending?.complete();
    pending = null;
  }

  @override
  void dispose() {
    cancel();
    super.dispose();
  }

  Future<void> diagnose() async {
    if (busy || pending != null || widget.diagnose == null) return;
    final job = Completer<void>();
    setState(() {
      pending = job;
      last = null;
      failed = incomplete = false;
      report = null;
    });
    try {
      final data = FrameDiagnosis.read(await widget.diagnose!(job.future));
      if (mounted && pending == job) setState(() => report = data);
    } catch (_) {
      if (mounted && pending == job) setState(() => incomplete = true);
    } finally {
      if (mounted && pending == job) setState(cancel);
    }
  }

  Future<void> sample() async {
    if (busy || pending != null) return;
    setState(() {
      last = null;
      report = null;
      incomplete = false;
      failed = false;
      busy = true;
    });
    try {
      final result = UnityRefreshReading.read(await widget.read());
      if (mounted) setState(() => last = result);
    } catch (_) {
      if (mounted) setState(() => failed = true);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    final reading = last;
    String? note;
    if (failed) {
      note = strings.unityReadFailed;
    } else if (reading != null) {
      final hz = reading.hz;
      final fps = reading.fps;
      final before = reading.baseline?.toStringAsFixed(1);
      final after = reading.trial?.toStringAsFixed(1);
      final decision = switch (reading.phase) {
        'KEEP' when reading.held && before != null && after != null =>
          strings.unityComparedKept(before, after),
        'FALLBACK' when !reading.held && before != null && after != null =>
          strings.unityComparedBack(before, after),
        'FALLBACK' when before != null && after == null =>
          strings.unityNearPanel,
        'BASELINE' => strings.unityBasePhase,
        'TRIAL' => strings.unityTrialPhase,
        'UNKNOWN' =>
          before == null ? strings.unityNoBaseline : strings.unityNoTrial,
        _ => null,
      };
      final metrics = switch (reading.phase) {
        'OFF' => strings.unityInactive,
        'STANDBY' || 'IDLE' || 'SUSPENDED' => strings.unityStandby,
        _ when hz != null && fps != null => strings.unityMetrics(
          hz.toStringAsFixed(0),
          fps.toStringAsFixed(1),
        ),
        _ => null,
      };
      note = [metrics, decision].nonNulls.join('\n');
      if (note.isEmpty) note = strings.unityCollecting;
      if (reading.cpuVerified != null || reading.swapVerified != null) {
        String confirmed(bool? v) =>
            v == true ? strings.runtimeConfirmed : strings.runtimeUnconfirmed;
        final active = strings.runtimeActive(
          confirmed(reading.cpuVerified),
          confirmed(reading.swapVerified),
        );
        note = '$note\n$active';
      }
      if (reading.onlineCPUs case final n?) {
        final message = strings.guestCoresOnline(n);
        note = '$note\n$message';
      }
      if (reading.ccdRequested) {
        final ccd = reading.ccd;
        final text = reading.ccdOverCapacity
            ? strings.ccdNotEnough
            : ccd == null
            ? strings.ccdUnconfirmed
            : strings.ccdActive(ccd.group, ccd.workers);
        note = '$note\n$text';
      }
    }
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 10,
        runSpacing: 6,
        children: [
          Button(
            key: const ValueKey('read-unity-fps'),
            onPressed: busy || pending != null ? null : sample,
            child: Text(busy ? strings.reading : strings.unityRead),
          ),
          if (widget.diagnose != null)
            Button(
              key: const ValueKey('diagnose-frames'),
              onPressed: busy
                  ? null
                  : pending == null
                  ? diagnose
                  : () => setState(cancel),
              child: Text(
                pending == null ? strings.frameDiagnose : strings.cancel,
              ),
            ),
          if (pending != null || incomplete)
            Semantics(
              liveRegion: true,
              child: Text(
                incomplete ? strings.frameFailed : strings.frameWait,
                style: FluentTheme.of(context).typography.caption,
              ),
            ),
          if (report case final data?)
            FrameReport(
              data: data,
              follow: widget.follow,
              tune: widget.tune,
              acceptsRate: widget.acceptsRate,
            ),
          if (note != null)
            Semantics(
              liveRegion: true,
              child: Text(
                note,
                style: FluentTheme.of(context).typography.caption,
              ),
            ),
        ],
      ),
    );
  }
}
