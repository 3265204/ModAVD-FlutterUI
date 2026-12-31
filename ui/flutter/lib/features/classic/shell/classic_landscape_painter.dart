import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../state/classic_tokens.dart';

/// 1:1 Flutter `CustomPainter` port of `internal/ui/web/js/land.js`.
///
/// Renders the layered sky, rising dawn glow, far ridge, 5-position shifted
/// central peak with lit overlay clip & snow cap, and near ridge using
/// `preserveAspectRatio="xMidYMax slice"` over the `320×180` coordinate box.
class ClassicLandscape extends StatelessWidget {
  const ClassicLandscape({
    super.key,
    this.seed = 0,
    this.light = 0.0,
    this.tokens,
  });

  final int seed;
  final double light;
  final ClassicTokens? tokens;

  @override
  Widget build(BuildContext context) {
    final resolved = tokens ?? ClassicTokensScope.of(context);
    return RepaintBoundary(
      child: CustomPaint(
        painter: ClassicLandscapePainter(
          seed: seed,
          light: light.clamp(0.0, 1.0),
          tokens: resolved,
        ),
        child: const SizedBox.expand(),
      ),
    );
  }
}

class ClassicLandscapePainter extends CustomPainter {
  ClassicLandscapePainter({
    required this.seed,
    required this.light,
    required this.tokens,
  });

  final int seed;
  final double light;
  final ClassicTokens tokens;

  static const double _vbW = 320.0;
  static const double _vbH = 180.0;
  static const List<double> _shifts = [0, -46, 18, -20, 34];

  static final List<({Path far, Path near})> _ridges = [
    (
      far: _poly(const [
        (0, 124),
        (26, 112),
        (44, 118),
        (74, 92),
        (96, 104),
        (118, 96),
        (150, 122),
        (320, 150),
        (320, 180),
        (0, 180),
      ]),
      near: _poly(const [
        (0, 146),
        (34, 132),
        (58, 138),
        (92, 116),
        (120, 134),
        (158, 128),
        (196, 152),
        (320, 140),
        (320, 180),
        (0, 180),
      ]),
    ),
    (
      far: _poly(const [
        (0, 138),
        (40, 120),
        (70, 128),
        (112, 104),
        (150, 130),
        (210, 112),
        (252, 92),
        (284, 108),
        (320, 98),
        (320, 180),
        (0, 180),
      ]),
      near: _poly(const [
        (0, 156),
        (52, 142),
        (98, 150),
        (150, 138),
        (214, 140),
        (262, 122),
        (296, 132),
        (320, 126),
        (320, 180),
        (0, 180),
      ]),
    ),
    (
      far: _poly(const [
        (0, 108),
        (22, 100),
        (48, 116),
        (86, 108),
        (128, 130),
        (190, 122),
        (236, 134),
        (282, 118),
        (320, 126),
        (320, 180),
        (0, 180),
      ]),
      near: _poly(const [
        (0, 132),
        (30, 124),
        (64, 140),
        (110, 132),
        (160, 150),
        (230, 142),
        (276, 148),
        (320, 140),
        (320, 180),
        (0, 180),
      ]),
    ),
  ];

  static final Path _peak = _poly(const [
    (88, 180),
    (136, 136),
    (152, 130),
    (182, 92),
    (194, 82),
    (204, 80),
    (214, 88),
    (224, 106),
    (242, 120),
    (254, 140),
    (292, 160),
    (316, 180),
  ]);

  static final Path _shade = _poly(const [
    (204, 80),
    (214, 88),
    (224, 106),
    (242, 120),
    (254, 140),
    (292, 160),
    (316, 180),
    (232, 180),
    (220, 152),
    (206, 134),
    (212, 112),
  ]);

  static final Path _snow = _poly(const [
    (182, 92),
    (194, 82),
    (204, 80),
    (214, 88),
    (219, 97),
    (209, 103),
    (203, 97),
    (195, 106),
    (188, 99),
    (176, 104),
  ]);

  static Path _poly(List<(double, double)> pts) {
    final path = Path()..moveTo(pts.first.$1, pts.first.$2);
    for (var i = 1; i < pts.length; i++) {
      path.lineTo(pts[i].$1, pts[i].$2);
    }
    return path..close();
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final full = Offset.zero & size;
    canvas.save();
    canvas.clipRect(full);

    // Sky gradient across the entire area
    final skyPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [tokens.sky1, tokens.sky2],
      ).createShader(full);
    canvas.drawRect(full, skyPaint);

    // Rising dawn gradient
    if (light > 0) {
      final dawnOpacity = (0.35 + light * 0.65).clamp(0.0, 1.0);
      final dawnPaint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.bottomCenter,
          end: Alignment.topCenter,
          colors: [
            tokens.litSky.withValues(alpha: dawnOpacity),
            tokens.litSky.withValues(alpha: 0.0),
          ],
        ).createShader(full);
      canvas.drawRect(full, dawnPaint);
    }

    // preserveAspectRatio="xMidYMax slice" on 320x180
    final scale = math.max(size.width / _vbW, size.height / _vbH);
    final dx = (size.width - _vbW * scale) / 2.0;
    final dy = size.height - _vbH * scale;
    canvas.translate(dx, dy);
    canvas.scale(scale, scale);

    final safeSeed = seed < 0 ? 0 : seed;
    final ridge = _ridges[safeSeed % _ridges.length];
    final shift = _shifts[safeSeed % _shifts.length];

    // Far ridge
    canvas.drawPath(ridge.far, Paint()..color = tokens.ridge1);

    // Central peak clipped to 318.5 x 180
    canvas.save();
    canvas.clipRect(const Rect.fromLTWH(0, 0, 318.5, 180));
    canvas.translate(shift, 0);

    canvas.drawPath(_peak, Paint()..color = tokens.peak);
    canvas.drawPath(_shade, Paint()..color = tokens.peak2);

    if (light > 0) {
      final litH = 102.0 * light;
      canvas.save();
      canvas.clipRect(Rect.fromLTWH(-shift, 180.0 - litH, 320.0, litH));
      canvas.drawPath(_peak, Paint()..color = tokens.lit1);
      canvas.drawPath(_shade, Paint()..color = tokens.lit2);
      canvas.restore();
    }

    canvas.drawPath(
      _snow,
      Paint()..color = tokens.sky1.withValues(alpha: 0.5),
    );
    canvas.restore();

    // Near ridge
    canvas.drawPath(ridge.near, Paint()..color = tokens.ridge2);

    canvas.restore();
  }

  @override
  bool shouldRepaint(ClassicLandscapePainter oldDelegate) =>
      oldDelegate.seed != seed ||
      (oldDelegate.light - light).abs() > 0.001 ||
      oldDelegate.tokens != tokens;
}
