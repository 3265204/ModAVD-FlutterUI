import '../../application/manager_actions.dart';
import '../../backend.dart';
import '../../domain/instance_target.dart';
import '../../domain/manager_update.dart';

/// The Go manager owns installation. A handoff notification may be shown only
/// after this window wins the one-time claim, including after a restart.
final class UpdateResults {
  Backend? _owner;
  final _claimed = <String>{};

  Future<UpdateResult?> take(Backend api, [UpdateStatus? status]) async {
    if (!identical(_owner, api)) {
      _owner = api;
      _claimed.clear();
    }
    String? id;
    try {
      status ??= readUpdateStatus(await api.get('/update'));
      id = status.handoffId;
      if (id == null || !identical(_owner, api) || !_claimed.add(id)) {
        return null;
      }
      final reply = await api.post('/update/handoff/take', {'id': id});
      return identical(_owner, api) ? readClaimedUpdate(id, reply) : null;
    } on Object {
      // This optional notification must not disrupt the live connection.
      if (identical(_owner, api)) _claimed.remove(id);
      return null;
    }
  }
}

/// The Go can_install check is required before an install can be reviewed.
final class UpdateFlow {
  const UpdateFlow(this._actions, this._visible);
  final ManagerActions _actions;
  final bool Function() _visible;
  bool get current => _actions.writable && _visible();

  Future<UpdateStatus?> check() async {
    if (!current) return null;
    final receipt = await _actions.submit('/update/check');
    return receipt == null || !current
        ? null
        : readUpdateStatus(receipt.response);
  }

  Future<UpdateSettingsReply?> select(UpdateChannel channel) async {
    if (!current) return null;
    final receipt = await _actions.submit(
      '/update/settings',
      body: {'source': channel.wire},
    );
    if (receipt == null || !current) return null;
    // A backend may have rejected the change without echoing the active source.
    final response = receipt.response;
    return UpdateSettingsReply(
      readUpdateStatus(response),
      response['source'] == channel.wire,
    );
  }

  Future<UpdateSettingsReply?> save(
    UpdateCredential credential,
    String secret, {
    required bool wasSaved,
  }) async {
    if (!current) return null;
    try {
      final state = await _actions.preflight('/update');
      if (state == null || !current) return null;
      if (readUpdateStatus(state).saved(credential) != wasSaved) {
        throw const UpdateCredentialConflict();
      }
      final receipt = await _actions.submit(
        '/update/settings',
        body: {credential.field: secret},
      );
      if (receipt == null || !current) return null;
      final stateOnly = {
        for (final field in receipt.response.entries)
          if (field.value is! String ||
              secret.isEmpty ||
              !(field.value as String).contains(secret))
            field.key: field.value,
      };
      // Never consume a backend error/message while saving a secret.
      stateOnly.remove('error');
      stateOnly.remove('last_update_failure');
      final status = readUpdateStatus(stateOnly);
      return UpdateSettingsReply(
        status,
        status.saved(credential) == secret.isNotEmpty,
      );
    } on UpdateCredentialConflict {
      rethrow;
    } catch (_) {
      // Don't surface a response that may echo submitted credentials.
      if (!current) return null;
      throw const UpdateCredentialFailed();
    }
  }

  Future<UpdateReview?> review({UpdateStatus? displayed}) async {
    if (!current) return null;
    final status = await _updateGate();
    if (status == null) return null;
    if (displayed != null &&
        (displayed.linuxDesktop || status.linuxDesktop) &&
        !displayed.sameCandidateAs(status)) {
      throw const UpdateReviewExpired();
    }
    final instances = await _running();
    if (instances == null) return null;
    return UpdateReview._(this, status, instances);
  }

  Future<UpdateStatus?> _updateGate() async {
    final raw = await _actions.preflight('/update');
    if (raw == null || !current) return null;
    final status = readUpdateStatus(raw);
    if (!status.canInstall) throw UpdateInstallUnavailable(status.unsupported);
    if (status.checking || !status.hasCandidate) {
      throw const UpdateReviewExpired();
    }
    return status;
  }

  Future<List<RunningForUpdate>?> _running() async {
    final response = await _actions.preflight('/instances');
    if (response == null || !current) return null;
    final raw = response['instances'];
    if (raw is! List ||
        raw.any(
          (row) =>
              row is! Json ||
              row['index'] is! int ||
              (row['index'] as int) < 0 ||
              row['running'] is! bool,
        )) {
      throw const Problem.local(ManagerFault.invalidInstanceList);
    }
    final ids = <int>{};
    final result = <RunningForUpdate>[];
    for (final row in raw.cast<Json>()) {
      final id = row['index'] as int;
      if (!ids.add(id)) {
        throw const Problem.local(ManagerFault.invalidInstanceList);
      }
      if (row['running'] == true) {
        result.add(RunningForUpdate._(_actions.owner, row));
      }
    }
    return List.unmodifiable(
      result..sort((a, b) => a.index.compareTo(b.index)),
    );
  }
}

final class UpdateSettingsReply {
  const UpdateSettingsReply(this.status, this.confirmed);
  final UpdateStatus status;
  final bool confirmed;
}

final class UpdateInstallUnavailable implements Exception {
  const UpdateInstallUnavailable(this.reason);
  final String reason;
}

final class UpdateReviewExpired implements Exception {
  const UpdateReviewExpired();
}

final class UpdateCredentialFailed implements Exception {
  const UpdateCredentialFailed();
}

final class UpdateCredentialConflict implements Exception {
  const UpdateCredentialConflict();
}

final class RunningForUpdate {
  RunningForUpdate._(Object owner, Json row)
    : _target = InstanceTarget.capture(owner, row),
      name = safe(val(row['title'], val(row['name']))),
      _row = Map.unmodifiable(row);
  final InstanceTarget _target;
  final Json _row;
  final String name;
  int get index => _target.index;
}

final class UpdateReview {
  UpdateReview._(this._flow, this._status, this.instances);
  final UpdateFlow _flow;
  final UpdateStatus _status;
  final List<RunningForUpdate> instances;
  bool _attempted = false;
  bool get current => _flow.current;
  Future<ActionReceipt?> confirm() async {
    if (_attempted || !current) return null;
    _attempted = true;
    final refreshed = await _flow._updateGate();
    if (refreshed == null) return null;
    if (!_status.sameCandidateAs(refreshed)) {
      throw const UpdateReviewExpired();
    }
    final latest = await _flow._running();
    if (latest == null || !current) return null;
    if (latest.length != instances.length ||
        instances.indexed.any(
          (entry) => !entry.$2._target.matches(
            _flow._actions.owner,
            latest[entry.$1]._row,
            sameProcess: true,
          ),
        )) {
      throw const UpdateReviewExpired();
    }
    return _flow._actions.submit(
      '/update/apply',
      body: {
        'confirmed': [for (final row in instances) row.index],
        if (_status.linuxDesktop) 'version': _status.latest,
      },
    );
  }
}
