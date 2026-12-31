import 'dart:math' as math;
import 'dart:ui' show Color;

/// OKLCH swatch definition matching `internal/ui/web/js/palette.js`.
class ClassicSwatch {
  const ClassicSwatch({
    required this.id,
    this.h,
    this.c,
    this.l,
  });

  final String id;
  final double? h;
  final double? c;
  final double? l;

  bool get isDefault => h == null;
}

/// RGBA color representation in `[0.0, 1.0]` sRGB channels for OKLCH math.
class RgbColor {
  const RgbColor(this.r, this.g, this.b, [this.a = 1.0]);

  factory RgbColor.fromColor(Color color) => RgbColor(
        color.r,
        color.g,
        color.b,
        color.a,
      );

  final double r;
  final double g;
  final double b;
  final double a;

  Color toColor() => Color.fromARGB(
        (a.clamp(0.0, 1.0) * 255).round(),
        (r.clamp(0.0, 1.0) * 255).round(),
        (g.clamp(0.0, 1.0) * 255).round(),
        (b.clamp(0.0, 1.0) * 255).round(),
      );

  List<double> get rgb => [r, g, b];
}

/// Exact 1:1 port of `internal/ui/web/js/palette.js` OKLCH palette derivation.
abstract final class ClassicPalette {
  static const String defaultId = 'coral';

  static const List<ClassicSwatch> presets = [
    ClassicSwatch(id: defaultId),
    ClassicSwatch(id: 'amber', h: 64, c: 0.135),
    ClassicSwatch(id: 'pine', h: 158, c: 0.115),
    ClassicSwatch(id: 'lake', h: 208, c: 0.105),
    ClassicSwatch(id: 'sea', h: 257, c: 0.17),
    ClassicSwatch(id: 'wist', h: 298, c: 0.165),
    ClassicSwatch(id: 'sakura', h: 357, c: 0.16),
    ClassicSwatch(id: 'graphite', h: 50, c: 0.012, l: 0.36),
  ];

  static final List<ClassicSwatch> grid = [
    for (final c in const [0.18, 0.1, 0.05])
      for (var i = 0; i < 12; i++)
        ClassicSwatch(
          id: '${(i * 30 + 28) % 360}-${(c * 1000).round()}',
          h: ((i * 30 + 28) % 360).toDouble(),
          c: c,
        ),
  ];

  static double _lin(double v) =>
      v <= 0.04045 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4).toDouble();

  static double _gam(double v) => v <= 0.0031308
      ? v * 12.92
      : 1.055 * math.pow(v, 1.0 / 2.4).toDouble() - 0.055;

  static double _cbrt(double v) =>
      v < 0 ? -math.pow(-v, 1.0 / 3.0).toDouble() : math.pow(v, 1.0 / 3.0).toDouble();

  static List<double> toLch(List<double> rgb) {
    final r = _lin(rgb[0]);
    final g = _lin(rgb[1]);
    final b = _lin(rgb[2]);
    final l = _cbrt(0.4122214708 * r + 0.5363325363 * g + 0.0514459929 * b);
    final m = _cbrt(0.2119034982 * r + 0.6806995451 * g + 0.1073969566 * b);
    final s = _cbrt(0.0883024619 * r + 0.2817188376 * g + 0.6299787005 * b);
    final x = 1.9779984951 * l - 2.428592205 * m + 0.4505937099 * s;
    final y = 0.0259040371 * l + 0.7827717662 * m - 0.808675766 * s;
    final light = 0.2104542553 * l + 0.793617785 * m - 0.0040720468 * s;
    final chroma = math.sqrt(x * x + y * y);
    final hue = ((math.atan2(y, x) * 180.0) / math.pi + 360.0) % 360.0;
    return [light, chroma, hue];
  }

  static List<double> _rawLch(double l, double c, double h) {
    final rad = (h * math.pi) / 180.0;
    final a = c * math.cos(rad);
    final b = c * math.sin(rad);
    final lCube = math.pow(l + 0.3963377774 * a + 0.2158037573 * b, 3).toDouble();
    final mCube = math.pow(l - 0.1055613458 * a - 0.0638541728 * b, 3).toDouble();
    final sCube = math.pow(l - 0.0894841775 * a - 1.291485548 * b, 3).toDouble();
    return [
      4.0767416621 * lCube - 3.3077115913 * mCube + 0.2309699292 * sCube,
      -1.2684380046 * lCube + 2.6097574011 * mCube - 0.3413193965 * sCube,
      -0.0041960863 * lCube - 0.7034186147 * mCube + 1.707614701 * sCube,
    ];
  }

  static List<double> fromLch(double l, double c, double h) {
    var curC = c;
    var v = _rawLch(l, curC, h);
    for (var i = 0; i < 40 && v.any((x) => x < -0.0005 || x > 1.0005); i++) {
      curC *= 0.95;
      v = _rawLch(l, curC, h);
    }
    return [
      for (final x in v)
        _gam(x.clamp(0.0, 1.0)).clamp(0.0, 1.0),
    ];
  }

  static RgbColor? parse(String? text) {
    final s = (text ?? '').trim();
    final hexMatch = RegExp(r'^#([0-9a-f]{3}|[0-9a-f]{6})$', caseSensitive: false)
        .firstMatch(s);
    if (hexMatch != null) {
      final raw = hexMatch.group(1)!;
      final full = raw.length == 3
          ? '${raw[0]}${raw[0]}${raw[1]}${raw[1]}${raw[2]}${raw[2]}'
          : raw;
      return RgbColor(
        int.parse(full.substring(0, 2), radix: 16) / 255.0,
        int.parse(full.substring(2, 4), radix: 16) / 255.0,
        int.parse(full.substring(4, 6), radix: 16) / 255.0,
        1.0,
      );
    }
    final rgbMatch =
        RegExp(r'^rgba?\(([^)]+)\)$', caseSensitive: false).firstMatch(s);
    if (rgbMatch != null) {
      final parts = rgbMatch
          .group(1)!
          .split(RegExp(r'[\s,/]+'))
          .where((p) => p.isNotEmpty)
          .map(double.tryParse)
          .toList();
      if (parts.length >= 3 && parts.every((v) => v != null && v.isFinite)) {
        return RgbColor(
          parts[0]! / 255.0,
          parts[1]! / 255.0,
          parts[2]! / 255.0,
          parts.length > 3 ? parts[3]! : 1.0,
        );
      }
    }
    return null;
  }

  static String hex(List<double> rgb) =>
      '#${rgb.map((x) => (x * 255).round().clamp(0, 255).toRadixString(16).padLeft(2, '0')).join().toUpperCase()}';

  static double _lum(List<double> rgb) {
    final r = _lin(rgb[0]);
    final g = _lin(rgb[1]);
    final b = _lin(rgb[2]);
    return 0.2126 * r + 0.7152 * g + 0.0722 * b;
  }

  static double contrast(List<double> a, List<double> b) {
    final x = _lum(a);
    final y = _lum(b);
    return (math.max(x, y) + 0.05) / (math.min(x, y) + 0.05);
  }

  static List<double> over(List<double> top, double alpha, List<double> under) =>
      [
        top[0] * alpha + under[0] * (1.0 - alpha),
        top[1] * alpha + under[1] * (1.0 - alpha),
        top[2] * alpha + under[2] * (1.0 - alpha),
      ];

  static ClassicSwatch? ofHex(String? text) {
    final m = RegExp(r'^#?([0-9a-f]{6})$', caseSensitive: false)
        .firstMatch((text ?? '').trim());
    if (m == null) return null;
    final id = '#${m.group(1)!.toUpperCase()}';
    final lch = toLch(parse(id)!.rgb);
    final l = lch[0];
    final c = lch[1];
    final h = lch[2];
    if (c < 0.025) {
      return ClassicSwatch(
        id: id,
        h: 50,
        c: 0.012,
        l: math.min(0.45, l),
      );
    }
    return ClassicSwatch(
      id: id,
      h: h.round().toDouble(),
      c: c.clamp(0.04, 0.2),
    );
  }

  static ClassicSwatch byId(String? id) {
    for (final p in presets) {
      if (p.id == id) return p;
    }
    final m = RegExp(r'^(\d{1,3})-(\d{1,3})$').firstMatch(id ?? '');
    if (m != null) {
      final h = int.parse(m.group(1)!);
      final cMilli = int.parse(m.group(2)!);
      if (h < 360 && cMilli <= 200) {
        return ClassicSwatch(
          id: m.group(0)!,
          h: h.toDouble(),
          c: cMilli / 1000.0,
        );
      }
    }
    return ofHex(id) ?? presets.first;
  }

  static const List<String> neutralKeys = [
    '--desk',
    '--tile',
    '--panel',
    '--well',
    '--well-2',
    '--hover',
    '--press',
    '--line',
    '--line-2',
    '--field-line',
    '--ink',
    '--ink-2',
    '--ink-3',
    '--cocoa',
    '--dock',
    '--dock-on',
    '--seg-on',
    '--sky-1',
    '--sky-2',
    '--ridge-1',
    '--ridge-2',
    '--peak',
    '--peak-2',
    '--sun',
    '--sun-ink',
    '--screen',
    '--scrim',
  ];

  static const List<String> accentKeys = [
    '--coral',
    '--coral-hover',
    '--on-coral',
    '--coral-tint',
    '--coral-tint-2',
    '--coral-ink',
    '--glow',
    '--lit-1',
    '--lit-2',
    '--lit-sky',
  ];

  /// Derives overridden `Color` entries from [base] (`tokens.css` map) for [p].
  /// Returns an empty map for `coral` (default).
  static Map<String, Color> derive(
    Map<String, Color> base,
    ClassicSwatch? p, {
    required bool dark,
  }) {
    if (p == null || p.h == null || p.c == null) return const {};
    final out = <String, Color>{};
    final cPick = p.c!;
    final hPick = p.h!;
    final grey = cPick < 0.03;
    final coralBase = RgbColor.fromColor(base['--coral']!);
    final coralBaseLch = toLch(coralBase.rgb);
    final l0Base = coralBaseLch[0];
    final c0 = coralBaseLch[1];
    final k = cPick / c0;
    final tone = grey ? 0.45 : 1.0;

    List<double> neutral(List<double> rgb) {
      final lch = toLch(rgb);
      return fromLch(lch[0], math.min(lch[1], 0.03) * tone, hPick);
    }

    for (final key in neutralKeys) {
      final v = RgbColor.fromColor(base[key]!);
      final n = neutral(v.rgb);
      out[key] = RgbColor(n[0], n[1], n[2], v.a).toColor();
    }

    final tile = RgbColor.fromColor(out['--tile']!).rgb;
    final desk = RgbColor.fromColor(out['--desk']!).rgb;

    double until(
      double startL,
      double c,
      bool Function(List<double>) ok,
      double dir,
    ) {
      var x = startL;
      for (var i = 0; i < 60 && !ok(fromLch(x, c, hPick)); i++) {
        x += dir * 0.008;
      }
      return x.clamp(0.12, 0.97);
    }

    final dir = dark ? 1.0 : -1.0;
    final on = dark
        ? fromLch(0.2, math.min(0.05, cPick * 0.35), hPick)
        : [1.0, 1.0, 1.0];
    final l1 = until(
      p.l != null ? (dark ? 0.88 : p.l!) : l0Base,
      cPick,
      (v) =>
          contrast(v, on) >= (dark ? 6.0 : 4.55) && contrast(v, tile) >= 3.2,
      dir,
    );
    final solid = fromLch(l1, cPick, hPick);
    out['--coral'] = RgbColor(solid[0], solid[1], solid[2], 1.0).toColor();
    out['--on-coral'] = RgbColor(on[0], on[1], on[2], 1.0).toColor();
    final hoverRgb = fromLch(l1 + (dark ? 0.05 : -0.055), cPick, hPick);
    out['--coral-hover'] =
        RgbColor(hoverRgb[0], hoverRgb[1], hoverRgb[2], 1.0).toColor();

    for (final key in const ['--coral-tint', '--coral-tint-2']) {
      final v = RgbColor.fromColor(base[key]!);
      if (v.a < 1.0) {
        out[key] = RgbColor(solid[0], solid[1], solid[2], v.a).toColor();
      } else {
        final lch = toLch(v.rgb);
        final rgb = fromLch(lch[0], lch[1] * k.clamp(0.35, 1.1), hPick);
        out[key] = RgbColor(rgb[0], rgb[1], rgb[2], 1.0).toColor();
      }
    }

    final t2 = RgbColor.fromColor(out['--coral-tint-2']!);
    final tint = over(t2.rgb, t2.a, tile);
    final inkBaseLch = toLch(RgbColor.fromColor(base['--coral-ink']!).rgb);
    final lInk = until(
      p.l != null ? l1 : inkBaseLch[0],
      inkBaseLch[1] * k,
      (v) => contrast(v, tint) >= 4.6 && contrast(v, desk) >= 4.6,
      dir,
    );
    final inkRgb = fromLch(lInk, inkBaseLch[1] * k, hPick);
    out['--coral-ink'] =
        RgbColor(inkRgb[0], inkRgb[1], inkRgb[2], 1.0).toColor();

    for (final key in const ['--glow', '--lit-1', '--lit-2', '--lit-sky']) {
      final lch = toLch(RgbColor.fromColor(base[key]!).rgb);
      final rgb = fromLch(
        grey ? lch[0] * (dark ? 1.0 : 0.86) : lch[0],
        lch[1] * math.min(1.1, k),
        hPick,
      );
      out[key] = RgbColor(rgb[0], rgb[1], rgb[2], 1.0).toColor();
    }
    return out;
  }

  /// Shifts a shadow tint color's RGB channels in the exact same way `derive`
  /// shifts `SHADOW` in `palette.js`.
  static Color deriveNeutralColor(Color baseColor, ClassicSwatch? p) {
    if (p == null || p.h == null || p.c == null) return baseColor;
    final grey = p.c! < 0.03;
    final tone = grey ? 0.45 : 1.0;
    final v = RgbColor.fromColor(baseColor);
    final lch = toLch(v.rgb);
    final n = fromLch(lch[0], math.min(lch[1], 0.03) * tone, p.h!);
    return RgbColor(n[0], n[1], n[2], v.a).toColor();
  }

  static ({Color fill, Color tick}) chipOf(
    Map<String, Color> base,
    ClassicSwatch p, {
    required bool dark,
  }) {
    final derived = derive(base, p, dark: dark);
    return (
      fill: derived['--coral'] ?? base['--coral']!,
      tick: derived['--on-coral'] ?? base['--on-coral']!,
    );
  }
}
