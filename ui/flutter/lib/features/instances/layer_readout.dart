import 'package:fluent_ui/fluent_ui.dart';

import '../../domain/layer_fps.dart';
import '../../domain/manager_problem.dart';
import '../../domain/values.dart';
import '../../l10n/locale_policy.dart';

/// Each request reads one foreground surface. Do not poll in the background.
class LayerReadout extends StatefulWidget {
  const LayerReadout({super.key, required this.read});

  final Future<Json> Function() read;

  @override
  State<LayerReadout> createState() => _LayerReadoutState();
}

class _LayerReadoutState extends State<LayerReadout> {
  LayerSample? _sample;
  bool _busy = false;
  bool _failed = false;
  bool _noSample = false;

  Future<void> _read() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _failed = false;
      _sample = null;
    });
    LayerSample? result;
    var noSample = false;
    try {
      result = LayerSample.parse(await widget.read());
    } on Problem catch (error) {
      noSample = error.code == 'precheck_failed';
    } catch (_) {
      // Show a local message only. Backend errors may contain guest data.
    }
    if (!mounted) return;
    setState(() {
      _busy = false;
      _sample = result;
      _failed = result == null;
      _noSample = noSample;
    });
  }

  static String _hz(double n) => (n - n.round()).abs() < .005
      ? n.toStringAsFixed(0)
      : n.toStringAsFixed(2);

  @override
  Widget build(BuildContext context) {
    final s = context.strings;
    final typography = FluentTheme.of(context).typography;
    final r = _sample;
    return Semantics(
      liveRegion: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Button(
            key: const ValueKey('sample-layer-fps'),
            onPressed: _busy ? null : _read,
            child: Text(_busy ? s.layerSampling : s.layerMeasure),
          ),
          if (_failed) ...[
            const SizedBox(height: 8),
            Text(
              _noSample ? s.layerUnavailable : s.layerReadFailed,
              style: typography.caption,
            ),
          ],
          if (r != null) ...[
            const SizedBox(height: 8),
            Text(
              s.layerRate(r.fps.toStringAsFixed(1)),
              style: typography.bodyStrong,
            ),
            Text(
              s.layerTiming(
                r.count.toString(),
                r.seconds.toStringAsFixed(2),
                r.p95.toStringAsFixed(2),
              ),
              style: typography.caption,
            ),
            Text(
              s.layerDisplay(_hz(r.display), _hz(r.render)),
              style: typography.caption,
            ),
            const SizedBox(height: 4),
            Text(s.layerCaveat, style: typography.caption),
          ],
        ],
      ),
    );
  }
}
