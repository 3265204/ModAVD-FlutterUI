import 'dart:ui' show Locale;

import 'package:flutter/widgets.dart' show BuildContext;

import 'generated/app_localizations.dart';

extension LocalizedContext on BuildContext {
  AppLocalizations get strings => AppLocalizations.of(this);
}

/// The Go manager owns the language preference. Unknown preferences must remain
/// untouched, even if this client cannot render that language yet.
Locale resolveManagerLocale(String? active, Locale platform) {
  if (active == null || active.isEmpty || active == 'auto') {
    return platform.languageCode == 'zh'
        ? const Locale('zh', 'CN')
        : const Locale('en');
  }
  return switch (active) {
    'zh-CN' => const Locale('zh', 'CN'),
    _ => const Locale('en'),
  };
}
