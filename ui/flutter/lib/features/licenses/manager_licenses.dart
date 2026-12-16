import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Font notices are shipped byte-for-byte as assets. Flutter already
/// registers dependency notices; do not replace or duplicate its collector.
abstract final class ManagerLicenses {
  static const fontNotices = {
    'Google Sans': 'assets/fonts/googlesans-OFL.txt',
    'JetBrains Mono': 'assets/fonts/jetbrainsmono-OFL.txt',
  };
  static bool _registered = false;

  static void ensureRegistered() {
    if (_registered) return;
    _registered = true;
    LicenseRegistry.addLicense(_collectFonts);
  }

  static Stream<LicenseEntry> _collectFonts() async* {
    for (final notice in fontNotices.entries) {
      yield _OriginalNotice(
        notice.key,
        await rootBundle.loadString(notice.value),
      );
    }
  }
}

final class _OriginalNotice extends LicenseEntry {
  const _OriginalNotice(this.name, this.text);
  final String name, text;
  @override
  Iterable<String> get packages => [name];
  @override
  Iterable<LicenseParagraph> get paragraphs => [LicenseParagraph(text, 0)];
}
