import 'package:fluent_ui/fluent_ui.dart';

import 'l10n/generated/app_localizations.dart';
import 'presentation/manager_typography.dart';

// Pinned ModAVDManager accent tokens: internal/ui/web/app.css at 15edab08.
// Bring across only accents; the WinUI-style canvas deliberately stays neutral.
abstract final class ModAvdBrand {
  static const version = '0.1.29';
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
  static FluentThemeData theme({required bool dark}) {
    final base = FluentThemeData(
      brightness: dark ? Brightness.dark : Brightness.light,
      accentColor: accent,
      buttonTheme: buttons(dark),
      micaBackgroundColor: dark
          ? const Color(0xff202020)
          : const Color(0xfff3f3f3),
      scaffoldBackgroundColor: dark
          ? const Color(0xff282828)
          : const Color(0xfffafafa),
    );
    return base.copyWith(typography: ManagerTypography.apply(base.typography));
  }

  static ButtonThemeData buttons(bool dark) => ButtonThemeData(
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

  static Widget logo(AppLocalizations strings, {bool large = false}) =>
      Image.asset(
        large ? 'assets/modavd-icon-256.png' : 'assets/modavd-icon-32.png',
        width: large ? 54 : 22,
        height: large ? 54 : 22,
        filterQuality: FilterQuality.high,
        semanticLabel: strings.projectLogo,
      );
}
