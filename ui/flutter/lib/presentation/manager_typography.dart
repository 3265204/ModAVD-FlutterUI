import 'package:fluent_ui/fluent_ui.dart';

/// The app keeps Fluent's type ramp, with packaged fonts for each script.
abstract final class ManagerTypography {
  static const latin = 'Google Sans';
  static const han = 'Microsoft YaHei UI';
  static const mono = 'JetBrains Mono';
  // Windows chooses a system face for Chinese instead of loading a bundled
  // CJK font. Linux/macOS fall back to common system CJK faces after YaHei.
  static const fallback = [
    han,
    'Microsoft YaHei',
    'Noto Sans CJK SC',
    'Source Han Sans SC',
    'WenQuanYi Micro Hei',
  ];

  // Tune the actual outlines, not just Flutter's 100-step weight labels.
  // Small labels retain a readable regular floor; headings stay semibold.
  static const regular = [
    FontVariation('wght', 450),
    FontVariation('opsz', 17),
    FontVariation('GRAD', 20),
  ];
  static const _caption = [
    FontVariation('wght', 400),
    FontVariation('opsz', 17),
    FontVariation('GRAD', 20),
  ];
  static const semibold = [
    FontVariation('wght', 600),
    FontVariation('opsz', 17),
    FontVariation('GRAD', 12),
  ];
  static const _display = [
    FontVariation('wght', 600),
    FontVariation('opsz', 18),
  ];

  static Typography apply(Typography ramp) {
    TextStyle? mixed(TextStyle? native, List<FontVariation> variations) =>
        native?.copyWith(
          fontFamily: latin,
          fontFamilyFallback: fallback,
          fontVariations: variations,
        );

    return Typography.raw(
      display: mixed(ramp.display, _display),
      titleLarge: mixed(ramp.titleLarge, _display),
      title: mixed(ramp.title, _display),
      subtitle: mixed(ramp.subtitle, semibold),
      bodyLarge: mixed(ramp.bodyLarge, regular),
      bodyStrong: mixed(ramp.bodyStrong, semibold),
      body: mixed(ramp.body, regular),
      caption: mixed(
        ramp.caption?.copyWith(fontWeight: FontWeight.w400),
        _caption,
      ),
    );
  }

  static const technical = TextStyle(
    fontFamily: mono,
    fontFamilyFallback: fallback,
    fontVariations: [FontVariation('wght', 450)],
    fontSize: 13,
    height: 1.55,
  );
}
