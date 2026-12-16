import '../l10n/generated/app_localizations.dart';

/// View state is language-independent. Changing locale must never discard a
/// selection or navigate away from a dirty inline editor.
enum InstanceFilter {
  all,
  online,
  offline,
  problem;

  String label(AppLocalizations text) => switch (this) {
    all => text.filter,
    online => text.online,
    offline => text.offline,
    problem => text.errors,
  };
}

enum DeviceTab {
  overview,
  configuration,
  apps,
  screen,
  system,
  keyMappings,
  logs;

  String label(AppLocalizations text) => switch (this) {
    overview => text.overview,
    configuration => text.configuration,
    apps => text.apps,
    screen => text.screen,
    system => text.system,
    keyMappings => text.keyMappings,
    logs => text.logs,
  };
}
