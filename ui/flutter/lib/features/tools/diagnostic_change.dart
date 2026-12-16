import '../../application/manager_actions.dart';
import '../../backend.dart';
import '../../domain/instance_state.dart';
import '../../domain/instance_target.dart';

typedef CleanupSize = ({int files, int bytes});

CleanupSize? _cleanup(Json row) => switch (row) {
  {'files': final int files, 'bytes': final int bytes}
      when files >= 0 && bytes >= 0 =>
    (files: files, bytes: bytes),
  _ => null,
};

/// The preview is an estimate across the installation, not a receipt.
/// Disabling can evict old logs from other instances in the same shared pool.
final class DiagnosticChange {
  DiagnosticChange._(
    this._actions,
    this._visible,
    this._target,
    this._since,
    this.preview,
  );
  final ManagerActions _actions;
  final bool Function() _visible;
  final InstanceTarget _target;
  final Object? _since;
  final CleanupSize? preview;
  bool _confirmed = false;
  int get index => _target.index;
  bool get enabling => preview == null;
  bool get current => _visible() && _actions.writable;

  static Future<DiagnosticChange?> prepare(
    ManagerActions actions,
    Json instance,
    bool Function() visible,
  ) async {
    if (!actions.writable || !visible()) return null;
    if (instance['index'] is! int ||
        instance['diagnostics'] is! bool ||
        !allowed(instance, 'diagnostics')) {
      throw const Problem.local(ManagerFault.instanceTargetChanged);
    }
    final target = InstanceTarget.capture(actions.owner, instance);
    final since = instance['diagnostics_since'];
    CleanupSize? planned;
    if (instance['diagnostics'] == true) {
      final row = await actions.preflight(
        '/instances/${target.index}/diagnostics/preview',
      );
      if (row == null || !visible() || !actions.writable) return null;
      if (row['index'] != target.index || (planned = _cleanup(row)) == null) {
        throw const Problem.local(ManagerFault.invalidJsonResponse);
      }
    }
    return DiagnosticChange._(actions, visible, target, since, planned);
  }

  /// Only one attempt per confirmation. A retry needs a new preview.
  Future<DiagnosticOutcome?> confirm() async {
    if (_confirmed || !current) return null;
    _confirmed = true;
    final route = '/instances/$index';
    final fresh = await _actions.preflight(route);
    if (fresh == null || !current) return null;
    if (!_target.matches(_actions.owner, fresh, sameProcess: true) ||
        !allowed(fresh, 'diagnostics') ||
        fresh['diagnostics'] != !enabling ||
        fresh['diagnostics_since'] != _since) {
      throw const Problem.local(ManagerFault.instanceTargetChanged);
    }
    final receipt = await _actions.submit(
      route,
      method: WriteMethod.patch,
      body: {'diagnostics': enabling},
    );
    if (receipt == null || !_actions.current) return null;
    final updated = obj(receipt.response['instance']);
    final confirmed =
        _target.matches(_actions.owner, updated) &&
        updated['diagnostics'] == enabling;
    return DiagnosticOutcome(
      confirmed: confirmed,
      warnings: receipt.warnings,
      actual: confirmed && !enabling
          ? _cleanup(obj(receipt.response['diagnostics_cleanup']))
          : null,
    );
  }
}

final class DiagnosticOutcome {
  const DiagnosticOutcome({
    required this.confirmed,
    required this.warnings,
    required this.actual,
  });
  final bool confirmed;
  final String warnings;
  final CleanupSize? actual;
}
