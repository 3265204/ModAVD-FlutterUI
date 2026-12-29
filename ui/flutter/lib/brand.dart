import 'package:fluent_ui/fluent_ui.dart';

import 'l10n/generated/app_localizations.dart';
import 'presentation/manager_typography.dart';

/// Win32 `GetSysColor` values used for Windows High Contrast mode, with
/// built-in WinUI 3 fallback palettes when native telemetry is absent.
@immutable
class ModAvdSystemColors {
  const ModAvdSystemColors({
    required this.window,
    required this.windowText,
    required this.highlight,
    required this.highlightText,
    required this.buttonText,
    required this.grayText,
    required this.hotlight,
  });

  final Color window;
  final Color windowText;
  final Color highlight;
  final Color highlightText;
  final Color buttonText;
  final Color grayText;
  final Color hotlight;

  static const highContrastDark = ModAvdSystemColors(
    window: Color(0xFF000000),
    windowText: Color(0xFFFFFFFF),
    highlight: Color(0xFF1AEBFF),
    highlightText: Color(0xFF000000),
    buttonText: Color(0xFFFFFFFF),
    grayText: Color(0xFF3FF23F),
    hotlight: Color(0xFFFFFF00),
  );

  static const highContrastLight = ModAvdSystemColors(
    window: Color(0xFFFFFFFF),
    windowText: Color(0xFF000000),
    highlight: Color(0xFF37006E),
    highlightText: Color(0xFFFFFFFF),
    buttonText: Color(0xFF000000),
    grayText: Color(0xFF600000),
    hotlight: Color(0xFF00009F),
  );

  static ModAvdSystemColors fallback({required bool dark}) =>
      dark ? highContrastDark : highContrastLight;

  static ModAvdSystemColors? tryParse(
    Map<Object?, Object?>? raw, {
    required bool dark,
  }) {
    if (raw == null || raw.isEmpty) return null;
    final base = fallback(dark: dark);
    Color read(List<String> keys, Color fallbackColor) {
      for (final key in keys) {
        final value = raw[key];
        if (value is int) {
          return value <= 0x00FFFFFF ? Color(0xFF000000 | value) : Color(value);
        }
      }
      return fallbackColor;
    }

    return ModAvdSystemColors(
      window: read(const ['window', 'COLOR_WINDOW'], base.window),
      windowText: read(const [
        'windowText',
        'window_text',
        'COLOR_WINDOWTEXT',
      ], base.windowText),
      highlight: read(const ['highlight', 'COLOR_HIGHLIGHT'], base.highlight),
      highlightText: read(const [
        'highlightText',
        'highlight_text',
        'COLOR_HIGHLIGHTTEXT',
      ], base.highlightText),
      buttonText: read(const [
        'buttonText',
        'button_text',
        'btnText',
        'COLOR_BTNTEXT',
      ], base.buttonText),
      grayText: read(const [
        'grayText',
        'gray_text',
        'COLOR_GRAYTEXT',
      ], base.grayText),
      hotlight: read(const ['hotlight', 'COLOR_HOTLIGHT'], base.hotlight),
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ModAvdSystemColors &&
          window == other.window &&
          windowText == other.windowText &&
          highlight == other.highlight &&
          highlightText == other.highlightText &&
          buttonText == other.buttonText &&
          grayText == other.grayText &&
          hotlight == other.hotlight;

  @override
  int get hashCode => Object.hash(
    window,
    windowText,
    highlight,
    highlightText,
    buttonText,
    grayText,
    hotlight,
  );
}

/// Semantic WinUI 3 tokens resolved for Light, Dark, and High Contrast modes.
@immutable
class ModAvdTokens {
  const ModAvdTokens({
    required this.dark,
    required this.highContrast,
    required this.backdropActive,
    required this.strokeWidth,
    required this.shellBackdrop,
    required this.paneCanvasFill,
    required this.paneCanvasBorder,
    required this.titleBarActiveInk,
    required this.titleBarInactiveInk,
    required this.captionCloseHoverFill,
    required this.captionClosePressedFill,
    required this.captionCloseHoverInk,
    required this.captionNeutralHoverFill,
    required this.captionNeutralPressedFill,
    required this.captionNeutralHoverInk,
    required this.cardFill,
    required this.cardSecondaryFill,
    required this.cardStroke,
    required this.flyoutFill,
    required this.flyoutStroke,
    required this.flyoutShadows,
    required this.dividerStroke,
    required this.dialogBarrier,
    required this.infoFill,
    required this.infoStroke,
    required this.infoInk,
    required this.successFill,
    required this.successInk,
    required this.cautionFill,
    required this.cautionInk,
    required this.criticalFill,
    required this.criticalInk,
    required this.neutralBadgeFill,
    required this.neutralBadgeInk,
    required this.brandGradientStart,
    required this.brandGradientEnd,
    required this.storageSystemSeries,
    required this.storageImagesSeries,
    required this.storageAvdSeries,
    required this.storageFreeTrack,
    required this.thumbnailViewportFill,
    required this.thumbnailViewportBorder,
    required this.videoViewportFill,
    required this.terminalBackground,
    required this.terminalForeground,
    required this.terminalSelection,
    required this.logVerboseInk,
    required this.logDebugInk,
    required this.logInfoInk,
    required this.logWarningInk,
    required this.logErrorInk,
    required this.logFatalInk,
  });

  factory ModAvdTokens.resolve({
    required bool dark,
    bool backdropActive = false,
    bool highContrast = false,
    ModAvdSystemColors? systemColors,
    ResourceDictionary? resources,
    AccentColor? accentColor,
  }) {
    final sys = systemColors ?? ModAvdSystemColors.fallback(dark: dark);
    final res =
        resources ??
        (highContrast
            ? ModAvdBrand.highContrastResources(sys)
            : dark
            ? const ResourceDictionary.dark()
            : const ResourceDictionary.light());
    final accent = accentColor ?? ModAvdBrand.accent;
    final brightness = dark ? Brightness.dark : Brightness.light;

    if (highContrast) {
      return ModAvdTokens(
        dark: dark,
        highContrast: true,
        backdropActive: false,
        strokeWidth: 2.0,
        shellBackdrop: sys.window,
        paneCanvasFill: sys.window,
        paneCanvasBorder: sys.buttonText,
        titleBarActiveInk: sys.windowText,
        titleBarInactiveInk: sys.grayText,
        captionCloseHoverFill: sys.highlight,
        captionClosePressedFill: sys.highlight,
        captionCloseHoverInk: sys.highlightText,
        captionNeutralHoverFill: sys.highlight,
        captionNeutralPressedFill: sys.highlight,
        captionNeutralHoverInk: sys.highlightText,
        cardFill: sys.window,
        cardSecondaryFill: sys.window,
        cardStroke: sys.buttonText,
        flyoutFill: sys.window,
        flyoutStroke: sys.buttonText,
        flyoutShadows: null,
        dividerStroke: sys.buttonText,
        dialogBarrier: const Color(0xCC000000),
        infoFill: sys.window,
        infoStroke: sys.highlight,
        infoInk: sys.hotlight,
        successFill: sys.window,
        successInk: sys.windowText,
        cautionFill: sys.window,
        cautionInk: sys.hotlight,
        criticalFill: sys.window,
        criticalInk: sys.highlight,
        neutralBadgeFill: sys.window,
        neutralBadgeInk: sys.buttonText,
        brandGradientStart: sys.highlight,
        brandGradientEnd: sys.highlight,
        storageSystemSeries: sys.highlight,
        storageImagesSeries: sys.hotlight,
        storageAvdSeries: sys.windowText,
        storageFreeTrack: sys.grayText,
        thumbnailViewportFill: sys.window,
        thumbnailViewportBorder: sys.buttonText,
        videoViewportFill: sys.window,
        terminalBackground: sys.window,
        terminalForeground: sys.windowText,
        terminalSelection: sys.highlight,
        logVerboseInk: sys.grayText,
        logDebugInk: sys.windowText,
        logInfoInk: sys.hotlight,
        logWarningInk: sys.hotlight,
        logErrorInk: sys.highlight,
        logFatalInk: sys.highlight,
      );
    }

    return ModAvdTokens(
      dark: dark,
      highContrast: false,
      backdropActive: backdropActive,
      strokeWidth: 1.0,
      shellBackdrop: backdropActive
          ? Colors.transparent
          : res.solidBackgroundFillColorBase,
      paneCanvasFill: res.layerOnMicaBaseAltFillColorDefault,
      paneCanvasBorder: res.cardStrokeColorDefault,
      titleBarActiveInk: res.textFillColorPrimary,
      titleBarInactiveInk: res.textFillColorDisabled,
      captionCloseHoverFill: const Color(0xFFC42B1C),
      captionClosePressedFill: const Color(0xFFB3261E),
      captionCloseHoverInk: const Color(0xFFFFFFFF),
      captionNeutralHoverFill: res.subtleFillColorSecondary,
      captionNeutralPressedFill: res.subtleFillColorTertiary,
      captionNeutralHoverInk: res.textFillColorPrimary,
      cardFill: res.cardBackgroundFillColorDefault,
      cardSecondaryFill: res.cardBackgroundFillColorSecondary,
      cardStroke: res.cardStrokeColorDefault,
      flyoutFill: res.solidBackgroundFillColorQuarternary,
      flyoutStroke: res.surfaceStrokeColorFlyout,
      flyoutShadows: [
        BoxShadow(
          color: dark ? const Color(0x66000000) : const Color(0x26000000),
          blurRadius: 16,
          offset: const Offset(0, 5),
        ),
        BoxShadow(
          color: dark ? const Color(0x33000000) : const Color(0x1A000000),
          blurRadius: 4,
          offset: const Offset(0, 1),
        ),
      ],
      dividerStroke: res.dividerStrokeColorDefault,
      dialogBarrier: res.smokeFillColorDefault,
      infoFill: res.systemFillColorAttentionBackground,
      infoStroke: res.cardStrokeColorDefault,
      infoInk: accent.defaultBrushFor(brightness),
      successFill: res.systemFillColorSuccessBackground,
      successInk: res.systemFillColorSuccess,
      cautionFill: res.systemFillColorCautionBackground,
      cautionInk: res.systemFillColorCaution,
      criticalFill: res.systemFillColorCriticalBackground,
      criticalInk: res.systemFillColorCritical,
      neutralBadgeFill: res.systemFillColorNeutralBackground,
      neutralBadgeInk: res.textFillColorSecondary,
      brandGradientStart: const Color(0xFF2795ED),
      brandGradientEnd: const Color(0xFF245AC5),
      storageSystemSeries: dark
          ? const Color(0xFF70DEB1)
          : const Color(0xFF087349),
      storageImagesSeries: const Color(0xFF9D76DE),
      storageAvdSeries: const Color(0xFFE39A45),
      storageFreeTrack: res.controlStrongFillColorDisabled,
      thumbnailViewportFill: res.solidBackgroundFillColorQuarternary,
      thumbnailViewportBorder: res.cardStrokeColorDefault,
      videoViewportFill: const Color(0xFF161616),
      terminalBackground: dark
          ? const Color(0xFF1D1D1D)
          : const Color(0xFFF6F7F9),
      terminalForeground: res.textFillColorPrimary,
      terminalSelection: accent.normal.withValues(alpha: 0.32),
      logVerboseInk: dark ? const Color(0xFFB0B4BF) : const Color(0xFF5D616B),
      logDebugInk: dark ? const Color(0xFFACBDEB) : const Color(0xFF385486),
      logInfoInk: dark ? const Color(0xFF88D4CE) : const Color(0xFF125D64),
      logWarningInk: dark ? const Color(0xFFEFC16F) : const Color(0xFF855000),
      logErrorInk: dark ? const Color(0xFFFFAAA4) : const Color(0xFFA02D29),
      logFatalInk: dark ? const Color(0xFFFFA1C0) : const Color(0xFF8C2448),
    );
  }

  factory ModAvdTokens.fromTheme(
    FluentThemeData theme, {
    bool backdropActive = false,
    bool highContrast = false,
    ModAvdSystemColors? systemColors,
  }) => ModAvdTokens.resolve(
    dark: theme.brightness == Brightness.dark,
    backdropActive: backdropActive,
    highContrast: highContrast,
    systemColors: systemColors,
    resources: theme.resources,
    accentColor: theme.accentColor,
  );

  final bool dark;
  final bool highContrast;
  final bool backdropActive;
  final double strokeWidth;

  final Color shellBackdrop;
  final Color paneCanvasFill;
  final Color paneCanvasBorder;
  final Color titleBarActiveInk;
  final Color titleBarInactiveInk;
  final Color captionCloseHoverFill;
  final Color captionClosePressedFill;
  final Color captionCloseHoverInk;
  final Color captionNeutralHoverFill;
  final Color captionNeutralPressedFill;
  final Color captionNeutralHoverInk;

  final Color cardFill;
  final Color cardSecondaryFill;
  final Color cardStroke;
  final Color flyoutFill;
  final Color flyoutStroke;
  final List<BoxShadow>? flyoutShadows;
  final Color dividerStroke;
  final Color dialogBarrier;

  final Color infoFill;
  final Color infoStroke;
  final Color infoInk;
  final Color successFill;
  final Color successInk;
  final Color cautionFill;
  final Color cautionInk;
  final Color criticalFill;
  final Color criticalInk;
  final Color neutralBadgeFill;
  final Color neutralBadgeInk;
  final Color brandGradientStart;
  final Color brandGradientEnd;

  final Color storageSystemSeries;
  final Color storageImagesSeries;
  final Color storageAvdSeries;
  final Color storageFreeTrack;
  final Color thumbnailViewportFill;
  final Color thumbnailViewportBorder;
  final Color videoViewportFill;

  final Color terminalBackground;
  final Color terminalForeground;
  final Color terminalSelection;
  final Color logVerboseInk;
  final Color logDebugInk;
  final Color logInfoInk;
  final Color logWarningInk;
  final Color logErrorInk;
  final Color logFatalInk;

  static ModAvdTokens? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ModAvdTokensTheme>()?.tokens;

  static ModAvdTokens of(BuildContext context) {
    final inherited = maybeOf(context);
    if (inherited != null) return inherited;
    final theme = FluentTheme.maybeOf(context);
    final highContrast = MediaQuery.maybeHighContrastOf(context) ?? false;
    return ModAvdTokens.fromTheme(
      theme ?? FluentThemeData.light(),
      highContrast: highContrast,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ModAvdTokens &&
          dark == other.dark &&
          highContrast == other.highContrast &&
          backdropActive == other.backdropActive &&
          strokeWidth == other.strokeWidth &&
          shellBackdrop == other.shellBackdrop &&
          paneCanvasFill == other.paneCanvasFill &&
          paneCanvasBorder == other.paneCanvasBorder &&
          titleBarActiveInk == other.titleBarActiveInk &&
          titleBarInactiveInk == other.titleBarInactiveInk &&
          captionCloseHoverFill == other.captionCloseHoverFill &&
          captionClosePressedFill == other.captionClosePressedFill &&
          captionCloseHoverInk == other.captionCloseHoverInk &&
          captionNeutralHoverFill == other.captionNeutralHoverFill &&
          captionNeutralPressedFill == other.captionNeutralPressedFill &&
          captionNeutralHoverInk == other.captionNeutralHoverInk &&
          cardFill == other.cardFill &&
          cardSecondaryFill == other.cardSecondaryFill &&
          cardStroke == other.cardStroke &&
          flyoutFill == other.flyoutFill &&
          flyoutStroke == other.flyoutStroke &&
          dividerStroke == other.dividerStroke &&
          dialogBarrier == other.dialogBarrier &&
          infoFill == other.infoFill &&
          infoStroke == other.infoStroke &&
          infoInk == other.infoInk &&
          successFill == other.successFill &&
          successInk == other.successInk &&
          cautionFill == other.cautionFill &&
          cautionInk == other.cautionInk &&
          criticalFill == other.criticalFill &&
          criticalInk == other.criticalInk &&
          neutralBadgeFill == other.neutralBadgeFill &&
          neutralBadgeInk == other.neutralBadgeInk &&
          brandGradientStart == other.brandGradientStart &&
          brandGradientEnd == other.brandGradientEnd &&
          storageSystemSeries == other.storageSystemSeries &&
          storageImagesSeries == other.storageImagesSeries &&
          storageAvdSeries == other.storageAvdSeries &&
          storageFreeTrack == other.storageFreeTrack &&
          thumbnailViewportFill == other.thumbnailViewportFill &&
          thumbnailViewportBorder == other.thumbnailViewportBorder &&
          videoViewportFill == other.videoViewportFill &&
          terminalBackground == other.terminalBackground &&
          terminalForeground == other.terminalForeground &&
          terminalSelection == other.terminalSelection &&
          logVerboseInk == other.logVerboseInk &&
          logDebugInk == other.logDebugInk &&
          logInfoInk == other.logInfoInk &&
          logWarningInk == other.logWarningInk &&
          logErrorInk == other.logErrorInk &&
          logFatalInk == other.logFatalInk;

  @override
  int get hashCode => Object.hashAll([
    dark,
    highContrast,
    backdropActive,
    strokeWidth,
    shellBackdrop,
    paneCanvasFill,
    paneCanvasBorder,
    titleBarActiveInk,
    titleBarInactiveInk,
    captionCloseHoverFill,
    captionClosePressedFill,
    captionCloseHoverInk,
    captionNeutralHoverFill,
    captionNeutralPressedFill,
    captionNeutralHoverInk,
    cardFill,
    cardSecondaryFill,
    cardStroke,
    flyoutFill,
    flyoutStroke,
    dividerStroke,
    dialogBarrier,
    infoFill,
    infoStroke,
    infoInk,
    successFill,
    successInk,
    cautionFill,
    cautionInk,
    criticalFill,
    criticalInk,
    neutralBadgeFill,
    neutralBadgeInk,
    brandGradientStart,
    brandGradientEnd,
    storageSystemSeries,
    storageImagesSeries,
    storageAvdSeries,
    storageFreeTrack,
    thumbnailViewportFill,
    thumbnailViewportBorder,
    videoViewportFill,
    terminalBackground,
    terminalForeground,
    terminalSelection,
    logVerboseInk,
    logDebugInk,
    logInfoInk,
    logWarningInk,
    logErrorInk,
    logFatalInk,
  ]);
}

class ModAvdTokensTheme extends InheritedTheme {
  const ModAvdTokensTheme({
    super.key,
    required this.tokens,
    required super.child,
  });

  final ModAvdTokens tokens;

  @override
  bool updateShouldNotify(ModAvdTokensTheme oldWidget) =>
      tokens != oldWidget.tokens;

  @override
  Widget wrap(BuildContext context, Widget child) =>
      ModAvdTokensTheme(tokens: tokens, child: child);
}

extension ModAvdTokensContext on BuildContext {
  ModAvdTokens get tokens => ModAvdTokens.of(this);
}

// Pinned ModAVDManager accent tokens: internal/ui/web/app.css at 15edab08.
// Bring across only accents; the WinUI-style canvas deliberately stays neutral.
abstract final class ModAvdBrand {
  static const version = String.fromEnvironment(
    'MODAVD_FRONTEND_VERSION',
    defaultValue: '0.1.29',
  );
  static const coral = Color(0xfff07060);
  static const lightInk = Color(0xffb2402e);
  static const darkInk = Color(0xfff58a7b);
  static const lightHover = Color(0xffea6452);
  static const darkHover = Color(0xfff48272);
  static const onLight = Color(0xff2b1712), onDark = Color(0xff22130f);

  static final accent = AccentColor.swatch(const {
    'darkest': Color(0xff4a2c25),
    'darker': Color(0xffa53726),
    'dark': lightInk,
    'normal': coral,
    'light': darkHover,
    'lighter': darkInk,
    'lightest': Color(0xffff9c8e),
  });

  static Color ink(bool dark) => dark ? darkInk : lightInk;

  static ResourceDictionary highContrastResources(ModAvdSystemColors sys) =>
      ResourceDictionary.raw(
        textFillColorPrimary: sys.windowText,
        textFillColorSecondary: sys.windowText,
        textFillColorTertiary: sys.windowText,
        textFillColorDisabled: sys.grayText,
        textFillColorInverse: sys.window,
        accentTextFillColorDisabled: sys.grayText,
        textOnAccentFillColorSelectedText: sys.highlightText,
        textOnAccentFillColorPrimary: sys.highlightText,
        textOnAccentFillColorSecondary: sys.highlightText,
        textOnAccentFillColorDisabled: sys.grayText,
        controlFillColorDefault: sys.window,
        controlFillColorSecondary: sys.highlight,
        controlFillColorTertiary: sys.highlight,
        controlFillColorQuarternary: sys.window,
        controlFillColorDisabled: sys.window,
        controlFillColorTransparent: Colors.transparent,
        controlFillColorInputActive: sys.window,
        controlStrongFillColorDefault: sys.buttonText,
        controlStrongFillColorDisabled: sys.grayText,
        controlSolidFillColorDefault: sys.window,
        subtleFillColorTransparent: Colors.transparent,
        subtleFillColorSecondary: sys.highlight,
        subtleFillColorTertiary: sys.highlight,
        subtleFillColorDisabled: Colors.transparent,
        controlAltFillColorTransparent: Colors.transparent,
        controlAltFillColorSecondary: sys.window,
        controlAltFillColorTertiary: sys.highlight,
        controlAltFillColorQuarternary: sys.highlight,
        controlAltFillColorDisabled: sys.window,
        controlOnImageFillColorDefault: sys.window,
        controlOnImageFillColorSecondary: sys.highlight,
        controlOnImageFillColorTertiary: sys.highlight,
        controlOnImageFillColorDisabled: sys.window,
        accentFillColorDisabled: sys.grayText,
        controlStrokeColorDefault: sys.buttonText,
        controlStrokeColorSecondary: sys.buttonText,
        controlStrokeColorOnAccentDefault: sys.highlightText,
        controlStrokeColorOnAccentSecondary: sys.highlightText,
        controlStrokeColorOnAccentTertiary: sys.highlightText,
        controlStrokeColorOnAccentDisabled: sys.grayText,
        controlStrokeColorForStrongFillWhenOnImage: sys.buttonText,
        cardStrokeColorDefault: sys.buttonText,
        cardStrokeColorDefaultSolid: sys.buttonText,
        controlStrongStrokeColorDefault: sys.buttonText,
        controlStrongStrokeColorDisabled: sys.grayText,
        surfaceStrokeColorDefault: sys.buttonText,
        surfaceStrokeColorFlyout: sys.buttonText,
        surfaceStrokeColorInverse: sys.buttonText,
        dividerStrokeColorDefault: sys.buttonText,
        focusStrokeColorOuter: sys.windowText,
        focusStrokeColorInner: sys.window,
        cardBackgroundFillColorDefault: sys.window,
        cardBackgroundFillColorSecondary: sys.window,
        cardBackgroundFillColorTertiary: sys.window,
        smokeFillColorDefault: const Color(0xCC000000),
        layerFillColorDefault: sys.window,
        layerFillColorAlt: sys.window,
        layerOnAcrylicFillColorDefault: sys.window,
        layerOnAccentAcrylicFillColorDefault: sys.window,
        layerOnMicaBaseAltFillColorDefault: sys.window,
        layerOnMicaBaseAltFillColorSecondary: sys.window,
        layerOnMicaBaseAltFillColorTertiary: sys.window,
        layerOnMicaBaseAltFillColorTransparent: sys.window,
        solidBackgroundFillColorBase: sys.window,
        solidBackgroundFillColorSecondary: sys.window,
        solidBackgroundFillColorTertiary: sys.window,
        solidBackgroundFillColorQuarternary: sys.window,
        solidBackgroundFillColorQuinary: sys.window,
        solidBackgroundFillColorSenary: sys.window,
        solidBackgroundFillColorTransparent: Colors.transparent,
        solidBackgroundFillColorBaseAlt: sys.window,
        systemFillColorSuccess: sys.windowText,
        systemFillColorCaution: sys.hotlight,
        systemFillColorCritical: sys.highlight,
        systemFillColorNeutral: sys.buttonText,
        systemFillColorSolidNeutral: sys.buttonText,
        systemFillColorAttentionBackground: sys.window,
        systemFillColorSuccessBackground: sys.window,
        systemFillColorCautionBackground: sys.window,
        systemFillColorCriticalBackground: sys.window,
        systemFillColorNeutralBackground: sys.window,
        systemFillColorSolidAttentionBackground: sys.window,
        systemFillColorSolidNeutralBackground: sys.window,
      );

  static AccentColor _highContrastAccent(ModAvdSystemColors sys) =>
      AccentColor.swatch({
        'darkest': sys.highlight,
        'darker': sys.highlight,
        'dark': sys.highlight,
        'normal': sys.highlight,
        'light': sys.highlight,
        'lighter': sys.highlight,
        'lightest': sys.highlight,
      });

  static FluentThemeData theme({
    required bool dark,
    bool backdropActive = false,
    bool highContrast = false,
    ModAvdSystemColors? systemColors,
  }) {
    final sys = highContrast
        ? (systemColors ?? ModAvdSystemColors.fallback(dark: dark))
        : null;
    final res = highContrast
        ? highContrastResources(sys!)
        : dark
        ? const ResourceDictionary.dark()
        : const ResourceDictionary.light();
    final effectiveAccent = highContrast ? _highContrastAccent(sys!) : accent;
    final brightness = dark ? Brightness.dark : Brightness.light;
    final base = FluentThemeData(
      brightness: brightness,
      fontFamily: ManagerTypography.latin,
      resources: res,
      accentColor: effectiveAccent,
      inactiveBackgroundColor: highContrast
          ? sys!.grayText
          : res.controlStrongFillColorDisabled,
      buttonTheme: buttons(dark, highContrast: highContrast, sys: sys),
      checkboxTheme: checkboxes(
        res,
        dark,
        highContrast: highContrast,
        sys: sys,
      ),
      toggleSwitchTheme: toggleSwitches(
        dark,
        resources: res,
        highContrast: highContrast,
        sys: sys,
      ),
      sliderTheme: sliders(res, dark, highContrast: highContrast, sys: sys),
      tooltipTheme: tooltips(res, dark, highContrast: highContrast, sys: sys),
      infoBarTheme: infoBars(
        res,
        effectiveAccent,
        brightness,
        highContrast: highContrast,
        sys: sys,
      ),
      scrollbarTheme: scrollbars(res, highContrast: highContrast, sys: sys),
      dividerTheme: dividers(res, highContrast: highContrast, sys: sys),
      commandBarTheme: const CommandBarThemeData(
        padding: EdgeInsetsDirectional.zero,
        decoration: BoxDecoration(),
        openDecoration: BoxDecoration(),
      ),
      focusTheme: focus(
        dark,
        resources: res,
        highContrast: highContrast,
        sys: sys,
      ),
      shadowColor: highContrast
          ? Colors.transparent
          : dark
          ? Colors.grey[130]
          : Colors.black,
      micaBackgroundColor: highContrast
          ? sys!.window
          : res.solidBackgroundFillColorBase,
      scaffoldBackgroundColor: highContrast
          ? sys!.window
          : dark
          ? const Color(0xff282828)
          : const Color(0xfffafafa),
      menuColor: highContrast
          ? sys!.window
          : dark
          ? const Color(0xff2c2c2c)
          : const Color(0xfff9f9f9),
      cardColor: highContrast
          ? sys!.window
          : res.cardBackgroundFillColorDefault,
    );
    return base.copyWith(
      dialogTheme: dialogs(base, dark, highContrast: highContrast, sys: sys),
      typography: ManagerTypography.apply(base.typography),
    );
  }

  static CheckboxThemeData checkboxes(
    ResourceDictionary res,
    bool dark, {
    bool highContrast = false,
    ModAvdSystemColors? sys,
  }) {
    final radius = BorderRadius.circular(4);
    final hcSys = sys ?? ModAvdSystemColors.fallback(dark: dark);
    Color checkedFill(Set<WidgetState> states) {
      if (highContrast) {
        return states.isDisabled ? hcSys.window : hcSys.highlight;
      }
      if (states.isDisabled) return res.accentFillColorDisabled;
      if (states.isHovered || states.isPressed) {
        return dark ? darkHover : lightHover;
      }
      return coral;
    }

    Color checkedBorder(Set<WidgetState> states) {
      if (highContrast) {
        return states.isDisabled ? hcSys.grayText : hcSys.highlight;
      }
      if (states.isDisabled) return res.controlStrongStrokeColorDisabled;
      return checkedFill(states);
    }

    return CheckboxThemeData(
      icon: WindowsIcons.check_mark,
      foregroundColor: WidgetStateProperty.resolveWith(
        (states) => states.isDisabled
            ? res.textFillColorDisabled
            : res.textFillColorPrimary,
      ),
      checkedDecoration: WidgetStateProperty.resolveWith(
        (states) => BoxDecoration(
          borderRadius: radius,
          border: Border.all(
            color: checkedBorder(states),
            width: highContrast ? 2 : 1,
          ),
          color: checkedFill(states),
        ),
      ),
      thirdstateDecoration: WidgetStateProperty.resolveWith(
        (states) => BoxDecoration(
          borderRadius: radius,
          border: Border.all(
            color: checkedBorder(states),
            width: highContrast ? 2 : 1,
          ),
          color: checkedFill(states),
        ),
      ),
      uncheckedDecoration: WidgetStateProperty.resolveWith(
        (states) => BoxDecoration(
          borderRadius: radius,
          border: Border.all(
            color: highContrast
                ? (states.isDisabled
                      ? hcSys.grayText
                      : (states.isHovered || states.isPressed)
                      ? hcSys.highlight
                      : hcSys.buttonText)
                : (states.isDisabled || states.isPressed
                      ? res.controlStrongStrokeColorDisabled
                      : res.controlStrongStrokeColorDefault),
            width: highContrast ? 2 : 1,
          ),
          color: highContrast
              ? hcSys.window
              : WidgetStateExtension.forStates<Color>(
                  states,
                  disabled: res.controlAltFillColorDisabled,
                  pressed: res.controlAltFillColorQuarternary,
                  hovering: res.controlAltFillColorTertiary,
                  none: res.controlAltFillColorSecondary,
                ),
        ),
      ),
      checkedIconColor: WidgetStateProperty.resolveWith(
        (states) => highContrast
            ? (states.isDisabled ? hcSys.grayText : hcSys.highlightText)
            : (states.isDisabled
                  ? res.textOnAccentFillColorDisabled
                  : (dark ? onDark : Colors.white)),
      ),
      thirdstateIconColor: WidgetStateProperty.resolveWith(
        (states) => highContrast
            ? (states.isDisabled ? hcSys.grayText : hcSys.highlightText)
            : (states.isDisabled
                  ? res.textOnAccentFillColorDisabled
                  : (dark ? onDark : Colors.white)),
      ),
      uncheckedIconColor: const WidgetStatePropertyAll(Colors.transparent),
    );
  }

  static ToggleSwitchThemeData toggleSwitches(
    bool dark, {
    ResourceDictionary? resources,
    bool highContrast = false,
    ModAvdSystemColors? sys,
  }) {
    final res =
        resources ??
        (dark
            ? const ResourceDictionary.dark()
            : const ResourceDictionary.light());
    final hcSys = sys ?? ModAvdSystemColors.fallback(dark: dark);
    final pillRadius = BorderRadius.circular(10);
    return ToggleSwitchThemeData(
      animationDuration: const Duration(milliseconds: 83),
      animationCurve: Curves.easeOutCubic,
      foregroundColor: WidgetStateProperty.resolveWith(
        (states) => states.isDisabled
            ? res.textFillColorDisabled
            : res.textFillColorPrimary,
      ),
      checkedDecoration: WidgetStateProperty.resolveWith((states) {
        if (highContrast) {
          final fill = states.isDisabled ? hcSys.window : hcSys.highlight;
          final stroke = states.isDisabled ? hcSys.grayText : hcSys.highlight;
          return BoxDecoration(
            color: fill,
            border: Border.all(color: stroke, width: 2),
            borderRadius: pillRadius,
          );
        }
        final color = states.isDisabled
            ? res.accentFillColorDisabled
            : states.isHovered || states.isPressed
            ? (dark ? darkHover : lightHover)
            : coral;
        return BoxDecoration(color: color, borderRadius: pillRadius);
      }),
      uncheckedDecoration: WidgetStateProperty.resolveWith((states) {
        if (highContrast) {
          final stroke = states.isDisabled
              ? hcSys.grayText
              : (states.isHovered || states.isPressed)
              ? hcSys.highlight
              : hcSys.buttonText;
          return BoxDecoration(
            color: hcSys.window,
            border: Border.all(color: stroke, width: 2),
            borderRadius: pillRadius,
          );
        }
        final fill = states.isDisabled
            ? res.controlAltFillColorDisabled
            : states.isHovered
            ? res.controlAltFillColorTertiary
            : states.isPressed
            ? res.controlAltFillColorQuarternary
            : res.controlAltFillColorSecondary;
        final stroke = states.isDisabled
            ? res.controlStrongFillColorDisabled
            : res.controlStrongFillColorDefault;
        return BoxDecoration(
          color: fill,
          border: Border.all(color: stroke),
          borderRadius: pillRadius,
        );
      }),
      checkedKnobDecoration: WidgetStateProperty.resolveWith(
        (states) => BoxDecoration(
          color: highContrast
              ? (states.isDisabled ? hcSys.grayText : hcSys.highlightText)
              : (states.isDisabled
                    ? res.textOnAccentFillColorDisabled
                    : (dark ? onDark : Colors.white)),
          shape: BoxShape.circle,
        ),
      ),
      uncheckedKnobDecoration: WidgetStateProperty.resolveWith(
        (states) => BoxDecoration(
          color: highContrast
              ? (states.isDisabled
                    ? hcSys.grayText
                    : (states.isHovered || states.isPressed)
                    ? hcSys.highlight
                    : hcSys.buttonText)
              : (states.isDisabled
                    ? res.textFillColorDisabled
                    : res.textFillColorSecondary),
          shape: BoxShape.circle,
        ),
      ),
    );
  }

  static SliderThemeData sliders(
    ResourceDictionary res,
    bool dark, {
    bool highContrast = false,
    ModAvdSystemColors? sys,
  }) {
    final hcSys = sys ?? ModAvdSystemColors.fallback(dark: dark);
    Color activeBrush(Set<WidgetState> states) {
      if (highContrast) {
        return states.isDisabled ? hcSys.grayText : hcSys.highlight;
      }
      if (states.isDisabled) return res.accentFillColorDisabled;
      if (states.isHovered || states.isPressed) {
        return dark ? darkHover : lightHover;
      }
      return coral;
    }

    return SliderThemeData(
      margin: EdgeInsetsDirectional.zero,
      trackHeight: const WidgetStatePropertyAll(4.0),
      useThumbBall: true,
      thumbRadius: const WidgetStatePropertyAll(10.0),
      thumbBallInnerFactor: WidgetStateProperty.resolveWith(
        (states) => states.isPressed
            ? 0.50
            : states.isHovered
            ? 0.70
            : 0.60,
      ),
      activeColor: WidgetStateProperty.resolveWith(activeBrush),
      thumbColor: WidgetStateProperty.resolveWith(activeBrush),
      inactiveColor: WidgetStateProperty.resolveWith(
        (states) => highContrast
            ? (states.isDisabled ? hcSys.grayText : hcSys.buttonText)
            : (states.isDisabled
                  ? res.controlStrongFillColorDisabled
                  : res.controlStrongFillColorDefault),
      ),
      labelBackgroundColor: highContrast
          ? hcSys.window
          : res.controlSolidFillColorDefault,
      labelForegroundColor: highContrast
          ? hcSys.windowText
          : res.textFillColorPrimary,
    );
  }

  static TooltipThemeData tooltips(
    ResourceDictionary res,
    bool dark, {
    bool highContrast = false,
    ModAvdSystemColors? sys,
  }) {
    final hcSys = sys ?? ModAvdSystemColors.fallback(dark: dark);
    return TooltipThemeData(
      waitDuration: const Duration(milliseconds: 500),
      showDuration: const Duration(milliseconds: 1500),
      verticalOffset: 24,
      preferBelow: false,
      margin: EdgeInsetsDirectional.zero,
      padding: const EdgeInsetsDirectional.fromSTEB(8, 5, 8, 7),
      textStyle: TextStyle(
        fontFamily: ManagerTypography.latin,
        fontFamilyFallback: ManagerTypography.fallback,
        fontVariations: ManagerTypography.regular,
        fontSize: 12,
        color: highContrast ? hcSys.windowText : res.textFillColorPrimary,
      ),
      decoration: BoxDecoration(
        color: highContrast
            ? hcSys.window
            : res.solidBackgroundFillColorQuarternary,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(
          color: highContrast ? hcSys.buttonText : res.surfaceStrokeColorFlyout,
          width: highContrast ? 2 : 1,
        ),
        boxShadow: highContrast
            ? null
            : [
                BoxShadow(
                  color: dark
                      ? const Color(0x42000000)
                      : const Color(0x24000000),
                  blurRadius: 8,
                  offset: const Offset(0, 4),
                ),
              ],
      ),
    );
  }

  static InfoBarThemeData infoBars(
    ResourceDictionary res,
    AccentColor accentColor,
    Brightness brightness, {
    bool highContrast = false,
    ModAvdSystemColors? sys,
  }) {
    final hcSys =
        sys ?? ModAvdSystemColors.fallback(dark: brightness == Brightness.dark);
    return InfoBarThemeData(
      padding: const EdgeInsetsDirectional.only(
        top: 14,
        bottom: 14,
        start: 14,
        end: 8,
      ),
      decoration: (severity) {
        final fill = highContrast
            ? hcSys.window
            : switch (severity) {
                InfoBarSeverity.info => res.systemFillColorAttentionBackground,
                InfoBarSeverity.warning => res.systemFillColorCautionBackground,
                InfoBarSeverity.success => res.systemFillColorSuccessBackground,
                InfoBarSeverity.error => res.systemFillColorCriticalBackground,
              };
        return BoxDecoration(
          color: fill,
          borderRadius: BorderRadius.circular(4),
          border: Border.all(
            color: highContrast ? hcSys.buttonText : res.cardStrokeColorDefault,
            width: highContrast ? 2 : 1,
          ),
        );
      },
      closeIcon: WindowsIcons.chrome_close,
      icon: (severity) => switch (severity) {
        InfoBarSeverity.info => WindowsIcons.info_solid,
        InfoBarSeverity.warning => WindowsIcons.warning,
        InfoBarSeverity.success => WindowsIcons.completed_solid,
        InfoBarSeverity.error => WindowsIcons.status_error_full,
      },
      iconColor: (severity) => highContrast
          ? switch (severity) {
              InfoBarSeverity.info => hcSys.hotlight,
              InfoBarSeverity.warning => hcSys.hotlight,
              InfoBarSeverity.success => hcSys.windowText,
              InfoBarSeverity.error => hcSys.highlight,
            }
          : switch (severity) {
              InfoBarSeverity.info => accentColor.defaultBrushFor(brightness),
              InfoBarSeverity.warning => res.systemFillColorCaution,
              InfoBarSeverity.success => res.systemFillColorSuccess,
              InfoBarSeverity.error => res.systemFillColorCritical,
            },
      actionStyle: const ButtonStyle(
        padding: WidgetStatePropertyAll(
          EdgeInsetsDirectional.symmetric(horizontal: 10, vertical: 6),
        ),
      ),
      closeButtonStyle: const ButtonStyle(iconSize: WidgetStatePropertyAll(14)),
    );
  }

  static ScrollbarThemeData scrollbars(
    ResourceDictionary res, {
    bool highContrast = false,
    ModAvdSystemColors? sys,
  }) {
    final hcSys = sys ?? ModAvdSystemColors.highContrastDark;
    return ScrollbarThemeData(
      scrollbarColor: highContrast
          ? hcSys.buttonText
          : res.controlStrongFillColorDefault,
      scrollbarPressingColor: highContrast
          ? hcSys.highlight
          : res.textFillColorPrimary,
      backgroundColor: highContrast
          ? hcSys.window
          : res.solidBackgroundFillColorQuarternary,
      thickness: 2.0,
      hoveringThickness: 6.0,
      radius: const Radius.circular(100),
      hoveringRadius: const Radius.circular(100),
      hoveringMainAxisMargin: 2.0,
      trackBorderColor: Colors.transparent,
      hoveringTrackBorderColor: highContrast
          ? hcSys.buttonText
          : res.dividerStrokeColorDefault,
    );
  }

  static DividerThemeData dividers(
    ResourceDictionary res, {
    bool highContrast = false,
    ModAvdSystemColors? sys,
  }) {
    final hcSys = sys ?? ModAvdSystemColors.highContrastDark;
    return DividerThemeData(
      thickness: highContrast ? 2 : 1,
      decoration: BoxDecoration(
        color: highContrast ? hcSys.buttonText : res.dividerStrokeColorDefault,
      ),
    );
  }

  static FocusThemeData focus(
    bool dark, {
    ResourceDictionary? resources,
    bool highContrast = false,
    ModAvdSystemColors? sys,
  }) {
    final res =
        resources ??
        (dark
            ? const ResourceDictionary.dark()
            : const ResourceDictionary.light());
    final hcSys = sys ?? ModAvdSystemColors.fallback(dark: dark);
    return FocusThemeData(
      glowFactor: 0,
      borderRadius: BorderRadius.circular(6),
      primaryBorder: BorderSide(
        width: 2,
        color: highContrast ? hcSys.windowText : res.focusStrokeColorOuter,
      ),
      secondaryBorder: BorderSide(
        width: 1,
        color: highContrast ? hcSys.window : res.focusStrokeColorInner,
      ),
    );
  }

  static ContentDialogThemeData dialogs(
    FluentThemeData theme,
    bool dark, {
    bool highContrast = false,
    ModAvdSystemColors? sys,
  }) {
    const actionPadding = WidgetStatePropertyAll(
      EdgeInsets.symmetric(horizontal: 24, vertical: 6),
    );
    final hcSys = sys ?? ModAvdSystemColors.fallback(dark: dark);
    return ContentDialogThemeData(
      decoration: BoxDecoration(
        color: highContrast ? hcSys.window : theme.menuColor,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: highContrast
              ? hcSys.buttonText
              : theme.resources.surfaceStrokeColorFlyout,
          width: highContrast ? 2 : 1,
        ),
        boxShadow: highContrast ? null : kElevationToShadow[6],
      ),
      actionsDecoration: BoxDecoration(
        color: highContrast ? hcSys.window : theme.micaBackgroundColor,
        border: Border(
          top: BorderSide(
            color: highContrast
                ? hcSys.buttonText
                : theme.resources.dividerStrokeColorDefault,
            width: highContrast ? 2 : 1,
          ),
        ),
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(8)),
      ),
      barrierColor: highContrast
          ? const Color(0xCC000000)
          : theme.resources.smokeFillColorDefault,
      padding: const EdgeInsets.all(24),
      titlePadding: const EdgeInsetsDirectional.only(bottom: 12),
      actionsPadding: const EdgeInsets.all(24),
      actionsSpacing: 8,
      actionThemeData: ButtonThemeData(
        defaultButtonStyle:
            buttons(
              dark,
              highContrast: highContrast,
              sys: hcSys,
            ).defaultButtonStyle?.copyWith(padding: actionPadding) ??
            const ButtonStyle(padding: actionPadding),
        filledButtonStyle: buttons(
          dark,
          highContrast: highContrast,
          sys: hcSys,
        ).filledButtonStyle?.copyWith(padding: actionPadding),
      ),
      titleStyle: TextStyle(
        fontFamily: ManagerTypography.latin,
        fontFamilyFallback: ManagerTypography.fallback,
        fontVariations: ManagerTypography.semibold,
        fontSize: 20,
        height: 1.4,
        fontWeight: FontWeight.w600,
        color: highContrast
            ? hcSys.windowText
            : theme.resources.textFillColorPrimary,
      ),
      bodyStyle: TextStyle(
        fontFamily: ManagerTypography.latin,
        fontFamilyFallback: ManagerTypography.fallback,
        fontVariations: ManagerTypography.regular,
        fontSize: 14,
        height: 1.45,
        fontWeight: FontWeight.w400,
        color: highContrast
            ? hcSys.windowText
            : theme.resources.textFillColorPrimary,
      ),
    );
  }

  static ButtonThemeData buttons(
    bool dark, {
    bool highContrast = false,
    ModAvdSystemColors? sys,
  }) {
    if (highContrast) {
      final hcSys = sys ?? ModAvdSystemColors.fallback(dark: dark);
      return ButtonThemeData(
        defaultButtonStyle: ButtonStyle(
          backgroundColor: WidgetStateProperty.resolveWith(
            (states) => states.isDisabled
                ? hcSys.window
                : (states.isHovered || states.isPressed)
                ? hcSys.highlight
                : hcSys.window,
          ),
          foregroundColor: WidgetStateProperty.resolveWith(
            (states) => states.isDisabled
                ? hcSys.grayText
                : (states.isHovered || states.isPressed)
                ? hcSys.highlightText
                : hcSys.buttonText,
          ),
          shape: WidgetStateProperty.resolveWith(
            (states) => RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(4),
              side: BorderSide(
                color: states.isDisabled
                    ? hcSys.grayText
                    : (states.isHovered || states.isPressed)
                    ? hcSys.highlight
                    : hcSys.buttonText,
                width: 2,
              ),
            ),
          ),
        ),
        filledButtonStyle: ButtonStyle(
          backgroundColor: WidgetStateProperty.resolveWith(
            (states) => states.isDisabled ? hcSys.window : hcSys.highlight,
          ),
          foregroundColor: WidgetStateProperty.resolveWith(
            (states) =>
                states.isDisabled ? hcSys.grayText : hcSys.highlightText,
          ),
          shape: WidgetStateProperty.resolveWith(
            (states) => RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(4),
              side: BorderSide(
                color: states.isDisabled ? hcSys.grayText : hcSys.highlight,
                width: 2,
              ),
            ),
          ),
        ),
      );
    }

    return ButtonThemeData(
      filledButtonStyle: ButtonStyle(
        foregroundColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.disabled)
              ? null
              : dark
              ? onDark
              : onLight,
        ),
        backgroundColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.disabled)
              ? null
              : states.contains(WidgetState.hovered) ||
                    states.contains(WidgetState.pressed)
              ? dark
                    ? darkHover
                    : lightHover
              : coral,
        ),
      ),
    );
  }

  static Widget logo(AppLocalizations strings, {bool large = false}) =>
      Image.asset(
        large ? 'assets/modavd-icon-256.png' : 'assets/modavd-icon-32.png',
        width: large ? 54 : 22,
        height: large ? 54 : 22,
        filterQuality: FilterQuality.high,
        semanticLabel: strings.projectLogo,
      );
}
