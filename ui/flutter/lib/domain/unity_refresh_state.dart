// Adapted from wess09's ModAVD/ModAVD#793 Flutter UI
// (47f3736, a1f9280, e7a88f5 on feat/unity-refresh-ui).
import 'instance_state.dart';
import 'values.dart';

bool supportsUnityRefresh(Json row) =>
    row['engine'] == 'next' && allowed(row, 'unity_refresh');

enum UnityRefreshStatus {
  unavailable,
  ready,
  skipped,
  testing,
  observed,
  unsupported,
  error,
  unknown,
}

final class UnityRefreshState {
  UnityRefreshState.read(Json value, int index, {String? package})
    : valid =
          value['index'] == index &&
          (package == null ||
              value['package'] == null ||
              value['package'] == package),
      available = value['available'] == true,
      installable = value['installable'] == true,
      // Only an explicit opt-in from the manager can turn this on.
      enabled = value['enabled'] == true,
      forceSupported = value['force_supported'] == true,
      forceEnabled = value['force_enabled'] == true,
      forceProfiles =
          value['force_profiles'] is int && value['force_profiles'] > 0
          ? value['force_profiles'] as int
          : 0,
      target =
          value['target'] is int &&
              value['target'] > 0 &&
              value['target'] <= 500
          ? value['target'] as int
          : null,
      highRefresh = value['target'] is num && value['target'] > 60,
      status = UnityRefreshStatus.values.firstWhere(
        (state) => state.name == value['state'],
        orElse: () => UnityRefreshStatus.unknown,
      ),
      message = safe(val(value['message']));

  final bool valid, available, installable, enabled, highRefresh;
  final bool forceSupported, forceEnabled;
  final int forceProfiles;
  final int? target;
  bool get canForce =>
      valid &&
      forceSupported &&
      (forceEnabled || (available && target != null && target! > 60));
  final UnityRefreshStatus status;
  final String message;

  bool get canConfigure => valid && (available || installable);
  bool get canPrepare => canConfigure;
  bool get canCheckApp => valid && available && enabled && highRefresh;

  // Linux requires a fresh per-app preflight. An earlier observation cannot
  // authorize a test of the current foreground app.
  bool canTest({required bool linux}) =>
      canCheckApp &&
      (status == UnityRefreshStatus.ready ||
          !linux && status == UnityRefreshStatus.observed);
}
