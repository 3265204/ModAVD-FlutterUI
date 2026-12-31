import 'package:flutter/widgets.dart';

import '../../../brand.dart' show ModAvdTokens;
import 'classic_palette.dart';

/// Complete Classic (`766df7c`) visual token set from `tokens.css`, `app.css`,
/// and `palette.js`, including Light, Dark, High Contrast, and derived swatches.
@immutable
class ClassicTokens {
  const ClassicTokens({
    required this.dark,
    required this.highContrast,
    required this.colorId,
    required this.desk,
    required this.tile,
    required this.panel,
    required this.well,
    required this.well2,
    required this.segOn,
    required this.hover,
    required this.press,
    required this.line,
    required this.line2,
    required this.fieldLine,
    required this.ink,
    required this.ink2,
    required this.ink3,
    required this.cocoa,
    required this.dock,
    required this.dockOn,
    required this.dockBad,
    required this.dockAlarm,
    required this.onDockAlarm,
    required this.scrim,
    required this.coral,
    required this.coralHover,
    required this.onCoral,
    required this.coralTint,
    required this.coralTint2,
    required this.coralInk,
    required this.glow,
    required this.alarm,
    required this.alarmTint,
    required this.onAlarm,
    required this.ok,
    required this.okDot,
    required this.okTint,
    required this.warn,
    required this.warnDot,
    required this.warnTint,
    required this.sky1,
    required this.sky2,
    required this.ridge1,
    required this.ridge2,
    required this.peak,
    required this.peak2,
    required this.sun,
    required this.sunInk,
    required this.lit1,
    required this.lit2,
    required this.litSky,
    required this.screen,
    required this.shadow1,
    required this.shadow2,
    required this.shadow3,
    this.darkInnerBorder1,
    this.darkInnerBorder2,
    this.darkInnerBorder3,
    this.hcHighlight,
    this.hcButtonText,
  });

  static const double rTile = 16.0;
  static const double rPanel = 20.0;
  static const double rCtl = 10.0;
  static const double rSm = 7.0;

  static const Curve ease = Cubic(0.22, 0.8, 0.24, 1.0);
  static const Duration tMicro = Duration(milliseconds: 160);
  static const Duration tLayout = Duration(milliseconds: 250);
  static const Duration tStatusLine = Duration(milliseconds: 280);
  static const Duration tPane = Duration(milliseconds: 240);
  static const Duration tToast = Duration(milliseconds: 180);

  static const String fontFamily = 'Google Sans';
  static const List<String> fontFallback = [
    'Microsoft YaHei UI',
    'Microsoft YaHei',
    'Noto Sans CJK SC',
    'PingFang SC',
    'sans-serif',
  ];
  static const String monoFamily = 'JetBrains Mono';

  final bool dark;
  final bool highContrast;
  final String colorId;

  final Color desk;
  final Color tile;
  final Color panel;
  final Color well;
  final Color well2;
  final Color segOn;
  final Color hover;
  final Color press;
  final Color line;
  final Color line2;
  final Color fieldLine;
  final Color ink;
  final Color ink2;
  final Color ink3;
  final Color cocoa;
  final Color dock;
  final Color dockOn;
  final Color dockBad;
  final Color dockAlarm;
  final Color onDockAlarm;
  final Color scrim;

  final Color coral;
  final Color coralHover;
  final Color onCoral;
  final Color coralTint;
  final Color coralTint2;
  final Color coralInk;
  final Color glow;

  final Color alarm;
  final Color alarmTint;
  final Color onAlarm;
  final Color ok;
  final Color okDot;
  final Color okTint;
  final Color warn;
  final Color warnDot;
  final Color warnTint;

  final Color sky1;
  final Color sky2;
  final Color ridge1;
  final Color ridge2;
  final Color peak;
  final Color peak2;
  final Color sun;
  final Color sunInk;
  final Color lit1;
  final Color lit2;
  final Color litSky;
  final Color screen;

  final List<BoxShadow>? shadow1;
  final List<BoxShadow>? shadow2;
  final List<BoxShadow>? shadow3;
  final Color? darkInnerBorder1;
  final Color? darkInnerBorder2;
  final Color? darkInnerBorder3;
  final Color? hcHighlight;
  final Color? hcButtonText;

  /// Raw `tokens.css` base map used by `ClassicPalette.derive`.
  static Map<String, Color> baseMap({required bool dark}) => dark ? _darkBase : _lightBase;

  static const Map<String, Color> _lightBase = {
    '--desk': Color(0xFFEAE4DF),
    '--tile': Color(0xFFFFFFFF),
    '--panel': Color(0xFFFCFAF8),
    '--well': Color(0xFFF3EEEA),
    '--well-2': Color(0xFFE9E1DB),
    '--seg-on': Color(0xFFFFFFFF),
    '--hover': Color(0x0F3E2218), // rgba(62, 34, 24, .06)
    '--press': Color(0x1C3E2218), // rgba(62, 34, 24, .11)
    '--line': Color(0x1C3E2218), // rgba(62, 34, 24, .11)
    '--line-2': Color(0x333E2218), // rgba(62, 34, 24, .20)
    '--field-line': Color(0xFFA28D7F),
    '--ink': Color(0xFF2A1B16),
    '--ink-2': Color(0xFF66524A),
    '--ink-3': Color(0xFF76625A),
    '--cocoa': Color(0xFF40261E),
    '--dock': Color(0xFF40261E),
    '--dock-on': Color(0xFFFFF6F0),
    '--dock-bad': Color(0xFFFF9FAF),
    '--dock-alarm': Color(0xFFFF7A91),
    '--on-dock-alarm': Color(0xFF2D0710),
    '--scrim': Color(0x57281813), // rgba(40, 24, 19, .34)
    '--coral': Color(0xFFD6412D),
    '--coral-hover': Color(0xFFC03622),
    '--on-coral': Color(0xFFFFFFFF),
    '--coral-tint': Color(0xFFFCE9E4),
    '--coral-tint-2': Color(0xFFF9D9D1),
    '--coral-ink': Color(0xFFAE321F),
    '--glow': Color(0xFFFF6B55),
    '--alarm': Color(0xFFB5102E),
    '--alarm-tint': Color(0xFFFBE4E8),
    '--on-alarm': Color(0xFFFFFFFF),
    '--ok': Color(0xFF23764A),
    '--ok-dot': Color(0xFF35A169),
    '--ok-tint': Color(0xFFE1F2E8),
    '--warn': Color(0xFF875509),
    '--warn-dot': Color(0xFFD9962A),
    '--warn-tint': Color(0xFFFBF0DA),
    '--sky-1': Color(0xFFF6F1ED),
    '--sky-2': Color(0xFFE8DDD5),
    '--ridge-1': Color(0xFFDDD0C7),
    '--ridge-2': Color(0xFFCFBFB4),
    '--peak': Color(0xFFBCAA9E),
    '--peak-2': Color(0xFFAD998C),
    '--sun': Color(0xFFFFFFFF),
    '--sun-ink': Color(0xFF66524A),
    '--lit-1': Color(0xFFF2644F),
    '--lit-2': Color(0xFFD94A37),
    '--lit-sky': Color(0xFFFFE3D6),
    '--screen': Color(0xFF120D0B),
  };

  static const Map<String, Color> _darkBase = {
    '--desk': Color(0xFF15110F),
    '--tile': Color(0xFF231C19),
    '--panel': Color(0xFF1D1715),
    '--well': Color(0xFF2C2420),
    '--well-2': Color(0xFF372D28),
    '--seg-on': Color(0xFF4A3D36),
    '--hover': Color(0x12FFE9DB), // rgba(255, 233, 219, .07)
    '--press': Color(0x1FFFE9DB), // rgba(255, 233, 219, .12)
    '--line': Color(0x1AFFE9DB), // rgba(255, 233, 219, .10)
    '--line-2': Color(0x33FFE9DB), // rgba(255, 233, 219, .20)
    '--field-line': Color(0xFF7A685C),
    '--ink': Color(0xFFF7EEE8),
    '--ink-2': Color(0xFFCDBCB1),
    '--ink-3': Color(0xFFA39187),
    '--cocoa': Color(0xFFF0E2D8),
    '--dock': Color(0xFF3A2E29),
    '--dock-on': Color(0xFFF7EEE8),
    '--dock-bad': Color(0xFFFF9FAF),
    '--dock-alarm': Color(0xFFFF7A91),
    '--on-dock-alarm': Color(0xFF2D0710),
    '--scrim': Color(0x8C000000), // rgba(0, 0, 0, .55)
    '--coral': Color(0xFFFF7C69),
    '--coral-hover': Color(0xFFFF9282),
    '--on-coral': Color(0xFF2B0F09),
    '--coral-tint': Color(0x26FF7C69), // rgba(255, 124, 105, .15)
    '--coral-tint-2': Color(0x40FF7C69), // rgba(255, 124, 105, .25)
    '--coral-ink': Color(0xFFFF9D8E),
    '--glow': Color(0xFFFF7C69),
    '--alarm': Color(0xFFFF6C86),
    '--alarm-tint': Color(0x29FF6C86), // rgba(255, 108, 134, .16)
    '--on-alarm': Color(0xFF2D0710),
    '--ok': Color(0xFF7FD3A4),
    '--ok-dot': Color(0xFF4FB883),
    '--ok-tint': Color(0x294FB883), // rgba(79, 184, 131, .16)
    '--warn': Color(0xFFEDBB68),
    '--warn-dot': Color(0xFFE0A33F),
    '--warn-tint': Color(0x29E0A33F), // rgba(224, 163, 63, .16)
    '--sky-1': Color(0xFF2B2220),
    '--sky-2': Color(0xFF1F1816),
    '--ridge-1': Color(0xFF352A26),
    '--ridge-2': Color(0xFF40332E),
    '--peak': Color(0xFF524239),
    '--peak-2': Color(0xFF46382F),
    '--sun': Color(0xFF3B302B),
    '--sun-ink': Color(0xFFE9DAD0),
    '--lit-1': Color(0xFFFF7461),
    '--lit-2': Color(0xFFD14A38),
    '--lit-sky': Color(0xFF4A2A22),
    '--screen': Color(0xFF0B0807),
  };

  factory ClassicTokens.resolve({
    required bool dark,
    String colorId = '',
    bool highContrast = false,
    ModAvdTokens? fluent,
  }) {
    final swatch = ClassicPalette.byId(colorId);
    final base = baseMap(dark: dark);
    final derived = ClassicPalette.derive(base, swatch, dark: dark);
    final surfaces = <String, Color>{};
    if (fluent != null) {
      // A floating inspector must be opaque even over an acrylic backdrop.
      final desk = Color.alphaBlend(
        fluent.shellBackdrop,
        dark ? const Color(0xff202020) : const Color(0xfff3f3f3),
      );
      surfaces.addAll({
        '--desk': desk,
        '--tile': Color.alphaBlend(fluent.cardFill, desk),
        '--panel': Color.alphaBlend(fluent.flyoutFill, desk),
        '--well': Color.alphaBlend(fluent.cardSecondaryFill, desk),
        '--well-2': Color.alphaBlend(fluent.captionNeutralHoverFill, desk),
        '--ink': fluent.titleBarActiveInk,
        '--ink-2': fluent.neutralBadgeInk,
        '--ink-3': fluent.neutralBadgeInk,
        '--line': fluent.dividerStroke,
        '--line-2': fluent.cardStroke,
        '--hover': fluent.captionNeutralHoverFill,
        '--press': fluent.captionNeutralPressedFill,
        '--scrim': fluent.dialogBarrier,
      });
    }
    Color c(String key) => surfaces[key] ?? derived[key] ?? base[key]!;

    if (highContrast) {
      final window = dark ? const Color(0xFF000000) : const Color(0xFFFFFFFF);
      final windowText = dark ? const Color(0xFFFFFFFF) : const Color(0xFF000000);
      final highlight = dark ? const Color(0xFF1AEBFF) : const Color(0xFF37006E);
      final highlightText =
          dark ? const Color(0xFF000000) : const Color(0xFFFFFFFF);
      final buttonText = windowText;
      final grayText = dark ? const Color(0xFF3FF23F) : const Color(0xFF600000);
      return ClassicTokens(
        dark: dark,
        highContrast: true,
        colorId: swatch.id,
        desk: window,
        tile: window,
        panel: window,
        well: window,
        well2: window,
        segOn: highlight,
        hover: window,
        press: highlight,
        line: buttonText,
        line2: buttonText,
        fieldLine: buttonText,
        ink: windowText,
        ink2: windowText,
        ink3: grayText,
        cocoa: windowText,
        dock: window,
        dockOn: windowText,
        dockBad: highlight,
        dockAlarm: highlight,
        onDockAlarm: highlightText,
        scrim: const Color(0xCC000000),
        coral: highlight,
        coralHover: highlight,
        onCoral: highlightText,
        coralTint: window,
        coralTint2: window,
        coralInk: highlight,
        glow: highlight,
        alarm: highlight,
        alarmTint: window,
        onAlarm: highlightText,
        ok: c('--ok'),
        okDot: c('--ok-dot'),
        okTint: window,
        warn: c('--warn'),
        warnDot: c('--warn-dot'),
        warnTint: window,
        sky1: window,
        sky2: window,
        ridge1: window,
        ridge2: window,
        peak: buttonText,
        peak2: grayText,
        sun: window,
        sunInk: windowText,
        lit1: highlight,
        lit2: highlight,
        litSky: window,
        screen: window,
        shadow1: null,
        shadow2: null,
        shadow3: null,
        hcHighlight: highlight,
        hcButtonText: buttonText,
      );
    }

    Color shiftShadow(Color baseShadow) =>
        ClassicPalette.deriveNeutralColor(baseShadow, swatch);

    final shadow1 = dark
        ? [
            BoxShadow(
              color: const Color(0x66000000),
              blurRadius: 2,
              offset: const Offset(0, 1),
            ),
          ]
        : [
            BoxShadow(
              color: shiftShadow(const Color(0x123C2016)),
              blurRadius: 2,
              offset: const Offset(0, 1),
            ),
            BoxShadow(
              color: shiftShadow(const Color(0x383C2016)),
              blurRadius: 18,
              spreadRadius: -10,
              offset: const Offset(0, 6),
            ),
          ];

    final shadow2 = dark
        ? [
            const BoxShadow(
              color: Color(0x66000000),
              blurRadius: 8,
              offset: Offset(0, 2),
            ),
            const BoxShadow(
              color: Color(0xB3000000),
              blurRadius: 44,
              spreadRadius: -14,
              offset: Offset(0, 20),
            ),
          ]
        : [
            BoxShadow(
              color: shiftShadow(const Color(0x143C2016)),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
            BoxShadow(
              color: shiftShadow(const Color(0x573C2016)),
              blurRadius: 40,
              spreadRadius: -16,
              offset: const Offset(0, 18),
            ),
          ];

    final shadow3 = dark
        ? [
            const BoxShadow(
              color: Color(0x80000000),
              blurRadius: 26,
              offset: Offset(0, 8),
            ),
            const BoxShadow(
              color: Color(0xCC000000),
              blurRadius: 80,
              spreadRadius: -18,
              offset: Offset(0, 34),
            ),
          ]
        : [
            BoxShadow(
              color: shiftShadow(const Color(0x243C2016)),
              blurRadius: 20,
              offset: const Offset(0, 6),
            ),
            BoxShadow(
              color: shiftShadow(const Color(0x6B3C2016)),
              blurRadius: 70,
              spreadRadius: -20,
              offset: const Offset(0, 30),
            ),
          ];

    return ClassicTokens(
      dark: dark,
      highContrast: false,
      colorId: fluent == null ? swatch.id : 'fluent-${swatch.id}',
      desk: c('--desk'),
      tile: c('--tile'),
      panel: c('--panel'),
      well: c('--well'),
      well2: c('--well-2'),
      segOn: c('--seg-on'),
      hover: c('--hover'),
      press: c('--press'),
      line: c('--line'),
      line2: c('--line-2'),
      fieldLine: c('--field-line'),
      ink: c('--ink'),
      ink2: c('--ink-2'),
      ink3: c('--ink-3'),
      cocoa: c('--cocoa'),
      dock: c('--dock'),
      dockOn: c('--dock-on'),
      dockBad: c('--dock-bad'),
      dockAlarm: c('--dock-alarm'),
      onDockAlarm: c('--on-dock-alarm'),
      scrim: c('--scrim'),
      coral: c('--coral'),
      coralHover: c('--coral-hover'),
      onCoral: c('--on-coral'),
      coralTint: c('--coral-tint'),
      coralTint2: c('--coral-tint-2'),
      coralInk: c('--coral-ink'),
      glow: c('--glow'),
      alarm: c('--alarm'),
      alarmTint: c('--alarm-tint'),
      onAlarm: c('--on-alarm'),
      ok: c('--ok'),
      okDot: c('--ok-dot'),
      okTint: c('--ok-tint'),
      warn: c('--warn'),
      warnDot: c('--warn-dot'),
      warnTint: c('--warn-tint'),
      sky1: c('--sky-1'),
      sky2: c('--sky-2'),
      ridge1: c('--ridge-1'),
      ridge2: c('--ridge-2'),
      peak: c('--peak'),
      peak2: c('--peak-2'),
      sun: c('--sun'),
      sunInk: c('--sun-ink'),
      lit1: c('--lit-1'),
      lit2: c('--lit-2'),
      litSky: c('--lit-sky'),
      screen: c('--screen'),
      shadow1: shadow1,
      shadow2: shadow2,
      shadow3: fluent == null ? shadow3 : fluent.flyoutShadows,
      darkInnerBorder1:
          dark ? shiftShadow(const Color(0x0DFFE9DB)) : null,
      darkInnerBorder2:
          dark ? shiftShadow(const Color(0x14FFE9DB)) : null,
      darkInnerBorder3:
          dark ? shiftShadow(const Color(0x17FFE9DB)) : null,
    );
  }

  bool get isFluent => colorId.startsWith('fluent-');

  TextStyle textStyle({
    double size = 13,
    FontWeight weight = FontWeight.w400,
    Color? color,
    bool tabular = false,
    bool mono = false,
    double? height,
  }) =>
      TextStyle(
        fontFamily: mono ? monoFamily : isFluent ? 'Segoe UI' : fontFamily,
        fontFamilyFallback: fontFallback,
        fontSize: size,
        fontWeight: weight,
        color: color ?? ink,
        height: height,
        fontFeatures: tabular ? const [FontFeature.tabularFigures()] : null,
      );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ClassicTokens &&
          dark == other.dark &&
          highContrast == other.highContrast &&
          colorId == other.colorId;

  @override
  int get hashCode => Object.hash(dark, highContrast, colorId);
}

class ClassicTokensScope extends InheritedWidget {
  const ClassicTokensScope({
    super.key,
    required this.tokens,
    required super.child,
  });

  final ClassicTokens tokens;

  static ClassicTokens of(BuildContext context) {
    final scope =
        context.dependOnInheritedWidgetOfExactType<ClassicTokensScope>();
    assert(scope != null, 'ClassicTokensScope not found in context');
    return scope!.tokens;
  }

  static ClassicTokens? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ClassicTokensScope>()?.tokens;

  @override
  bool updateShouldNotify(ClassicTokensScope oldWidget) =>
      tokens != oldWidget.tokens;
}
