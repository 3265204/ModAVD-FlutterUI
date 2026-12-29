import 'package:fluent_ui/fluent_ui.dart';
import '../../domain/unity_refresh.dart';
import '../../domain/values.dart';
import '../../l10n/locale_policy.dart';

/// Only read on request. Polling the guest from the settings page can alter timing.
class UnityReadout extends StatefulWidget {
  const UnityReadout({super.key, required this.read});
  final Future<Json> Function() read;

  @override
  State<UnityReadout> createState() => _UnityReadoutState();
}

class _UnityReadoutState extends State<UnityReadout> {
  UnityRefreshReading? last;
  bool busy = false;
  bool failed = false;

  Future<void> sample() async {
    if (busy) return;
    setState(() {
      last = null;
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
            onPressed: busy ? null : sample,
            child: Text(busy ? strings.reading : strings.unityRead),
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
