import 'values.dart';

/// One completed SurfaceFlinger sample. Logical updates are not observable here.
final class LayerSample {
  const LayerSample._(
    this.display,
    this.render,
    this.fps,
    this.count,
    this.seconds,
    this.p95,
  );

  final double display, render, fps, seconds, p95;
  final int count;

  factory LayerSample.parse(Json json) {
    const invalid = FormatException('Invalid layer timing sample');
    double number(String key, double limit) {
      final n = json[key];
      if (n is! num || !n.isFinite || n <= 0 || n > limit) throw invalid;
      return n.toDouble();
    }

    final display = number('display_hz', 500.1);
    final render = number('render_hz', 500.1);
    final periodRate = number('sf_period_hz', 500.3);
    final seconds = number('seconds', 8.1);
    final fps = number('present_fps', 550);
    final low = number('fps_low', 550);
    final high = number('fps_high', 550);
    final p95 = number('p95_ms', 8100);
    final count = json['presented'];
    final intervals = json['intervals'];
    if (display < 1 ||
        render < 1 ||
        periodRate < 1 ||
        count is! int ||
        count < 2 ||
        count > 4200 ||
        intervals is! int ||
        intervals != count - 1 ||
        seconds < 2.9 ||
        fps < low ||
        high < fps ||
        (fps * seconds - count).abs() > 0.00001 ||
        count > (display * (seconds + .125)).ceil() + 1) {
      throw invalid;
    }
    return LayerSample._(display, render, fps, count, seconds, p95);
  }
}
