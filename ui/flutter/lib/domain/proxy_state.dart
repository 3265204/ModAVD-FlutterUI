import 'values.dart';

enum ProxyStatus {
  disabled,
  configured,
  verified,
  failed,
  warning,
  booting,
  nextBoot,
  noApps,
}

/// The setting is persisted on the host. Android's effective state is
/// independent: PUT can return 200 + failed, and GET leaves applied empty.
final class ProxyState {
  const ProxyState._(this.enabled, this.count, this.status, this.detail);
  final bool enabled;
  final int count;
  final ProxyStatus status;
  final String detail;
  bool get needsAttention =>
      status == ProxyStatus.failed || status == ProxyStatus.warning;

  factory ProxyState.read(Json result, {required bool online, Json? event}) {
    final enabled = result['enabled'] == true;
    final count = result['apps'] is List ? (result['apps'] as List).length : 0;
    final applied = result['applied'];
    final mark = event == null
        ? obj(result['mark'])
        : rows(
                event['marks'],
              ).where((e) => e['index'] == result['index']).firstOrNull ??
              const <String, dynamic>{};
    final markText = val(mark['text']);
    final guestError = val(result['guest_error']);
    final failure = result['error'];
    final reason = failure is String ? failure : val(obj(failure)['message']);
    final status = switch (applied) {
      'failed' => ProxyStatus.failed,
      'off' => ProxyStatus.disabled,
      'booting' => ProxyStatus.booting,
      'next_boot' => ProxyStatus.nextBoot,
      _ when !enabled => ProxyStatus.disabled,
      _ when count == 0 => ProxyStatus.noApps,
      _ when !online && applied != 'now' => ProxyStatus.nextBoot,
      _ when mark['tone'] == 'err' => ProxyStatus.failed,
      _ when mark['tone'] == 'warn' || guestError.isNotEmpty =>
        ProxyStatus.warning,
      _ when mark['tone'] == 'ok' || applied == 'now' => ProxyStatus.verified,
      _ => ProxyStatus.configured,
    };
    final detail = [
      if (applied == 'failed') reason,
      markText,
      guestError,
    ].where((s) => s.isNotEmpty).toSet().join('\n');
    return ProxyState._(enabled, count, status, safe(detail));
  }
}
