import '../../../domain/values.dart';
import '../../../l10n/generated/app_localizations.dart';
import 'classic_engine_caps.dart';

class ClassicBootGateInfo {
  const ClassicBootGateInfo({
    required this.kind,
    required this.ready,
    required this.missing,
  });

  final String kind;
  final bool ready;
  final List<String> missing;
}

/// Exact 1:1 port of `internal/ui/web/js/bootgate.js`.
abstract final class ClassicBootGate {
  static bool _checkTargetDisk(Json inst, Json check, ClassicBootGateInfo gate) {
    if (gate.kind != 'next' ||
        gate.missing.isNotEmpty ||
        obj(inst['engine_caps'])['storage_dir'] != true ||
        inst['storage_unavailable'] == true) {
      return false;
    }
    String? drive(Object? path) {
      if (path is! String) return null;
      final m = RegExp(r'^([a-z]):[\\/]', caseSensitive: false).firstMatch(path);
      return m?.group(1)!.toUpperCase();
    }

    final root = drive(check['root']);
    final target = drive(inst['path']);
    if (root == null || target == null || root == target) return false;
    final failures = rows(check['items']).where(
      (x) =>
          x['ok'] == false &&
          (x['blocking'] == true ||
              x['id'] == 'emulator-next' ||
              x['id'] == 'acceleration-next'),
    ).toList();
    return failures.length == 1 && failures.first['id'] == 'disk';
  }

  static ClassicBootGateInfo? bootGate(
    Json inst, {
    required Json? check,
    required Json? list,
  }) {
    final k = ClassicEngineCaps.previewEngines(list) && inst['engine'] == 'next'
        ? 'next'
        : 'classic';
    final gates = check?['engine_checks'];
    if (gates is List) {
      for (final raw in gates) {
        if (raw is Json && raw['kind'] == k) {
          final info = ClassicBootGateInfo(
            kind: k,
            ready: raw['ready'] == true,
            missing: (raw['missing'] is List)
                ? (raw['missing'] as List).whereType<String>().toList()
                : const <String>[],
          );
          return (info.ready || _checkTargetDisk(inst, check!, info))
              ? null
              : info;
        }
      }
    }
    if (ClassicEngineCaps.rootBlocked(check)) {
      return const ClassicBootGateInfo(
        kind: 'classic',
        ready: false,
        missing: <String>[],
      );
    }
    return null;
  }

  static bool classicImageGone(ClassicBootGateInfo gate, Json? list) =>
      ClassicEngineCaps.previewEngines(list) &&
      gate.kind == 'classic' &&
      gate.missing.contains('system-image') &&
      !gate.missing.contains('emulator');

  static bool bootGateFetch(
    ClassicBootGateInfo gate, {
    required Json? info,
    required Json? list,
  }) =>
      gate.missing.isNotEmpty &&
      ClassicEngineCaps.canFetchComponents(info, list) &&
      !classicImageGone(gate, list) &&
      !gate.missing.contains('emulator');

  static String bootGateHint(
    AppLocalizations l10n,
    ClassicBootGateInfo? gate, {
    required Json? info,
    required Json? list,
  }) {
    if (gate == null) return '';
    final manual = val(list?['manual_sdk_advice'], val(obj(info?['root'])['manual_sdk_advice']));
    if (gate.missing.isNotEmpty && manual.isNotEmpty) return manual;
    if (classicImageGone(gate, list)) return l10n.clGateImage;
    if (gate.kind == 'next' && gate.missing.contains('emulator')) {
      return l10n.clGateEngine;
    }
    return bootGateFetch(gate, info: info, list: list)
        ? l10n.clGateGet
        : l10n.clGateAny;
  }
}
