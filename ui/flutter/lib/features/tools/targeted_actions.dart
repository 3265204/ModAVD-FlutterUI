import 'dart:io';

import '../../application/manager_actions.dart';
import '../../backend.dart';
import '../../domain/instance_state.dart';
import '../../domain/instance_target.dart';
import '../../domain/next_games.dart';

/// Validate before the confirmation and again after the device preflight.
/// Reject a changed selection, including a file replaced with a symlink.
typedef ApkSelection = ({int size, DateTime changed, DateTime modified});

Future<ApkSelection?> inspectApk(String path) async {
  if (!path.toLowerCase().endsWith('.apk') ||
      await FileSystemEntity.type(path, followLinks: false) !=
          FileSystemEntityType.file) {
    return null;
  }
  final stat = await File(path).stat();
  if (stat.type != FileSystemEntityType.file ||
      stat.size <= 0 ||
      stat.size > (4 << 30)) {
    return null;
  }
  return (size: stat.size, changed: stat.changed, modified: stat.modified);
}

/// Android boot readiness is stronger than the presence of a host process.
bool canInstallApk(Json row) =>
    row['index'] is int &&
    allowed(row, 'known') &&
    row['status'] == 'online' &&
    row['running'] == true &&
    row['booted'] == true &&
    val(row['busy']).isEmpty;

/// A file/directory picker can outlive the selected page, the process and even
/// the authenticated manager. A newly selected row must not receive the file.
final class TargetedActions {
  const TargetedActions(this._actions, this._visible);
  final ManagerActions _actions;
  final bool Function() _visible;
  bool get current => _actions.writable && _visible();

  Future<ActionReceipt?> install(
    InstanceTarget target,
    String path, {
    PlayCoverGame? firstInstall,
    ApkSelection? reviewed,
  }) async {
    if (!current || !identical(target.session, _actions.owner)) return null;
    if (!path.toLowerCase().endsWith('.apk')) {
      throw const Problem.local(ManagerFault.invalidApkFile);
    }
    final route = '/instances/${target.index}';
    final fresh = await _actions.preflight(route);
    if (!current || fresh == null) return null;
    if (!canInstallApk(fresh) ||
        !target.matches(_actions.owner, fresh, sameProcess: true)) {
      throw const Problem.local(ManagerFault.instanceTargetChanged);
    }
    if ((firstInstall != null && reviewed == null) ||
        (reviewed != null && await inspectApk(path) != reviewed)) {
      throw const Problem.local(ManagerFault.invalidApkFile);
    }
    if (!current) return null;
    final endpoint = firstInstall == null
        ? 'install'
        : 'install-new/${firstInstall.package}';
    return _actions.submit('$route/$endpoint', files: [path], field: 'apk');
  }

  Future<ActionReceipt?> export(
    DiagnosticSelection selection,
    String directory,
  ) async {
    if (!current || !identical(selection.session, _actions.owner)) return null;
    if (selection.targets.isNotEmpty) {
      final fresh = await _actions.preflight('/instances');
      if (!current || fresh == null) return null;
      if (!selection.matches(_actions.owner, rows(fresh['instances']))) {
        throw const Problem.local(ManagerFault.instanceTargetChanged);
      }
    }
    // Omitting "instances" means ALL. The empty list deliberately means
    // host-only, and "select all" is frozen to the rows the user reviewed.
    return _actions.submit(
      '/diag/collect',
      body: {
        'instances': [for (final target in selection.targets) target.index],
        'out_dir': directory,
      },
    );
  }
}

final class DiagnosticSelection {
  DiagnosticSelection(this.session, Iterable<InstanceTarget> selected)
    : targets = List.unmodifiable(
        selected.toList()..sort((a, b) => a.index.compareTo(b.index)),
      );
  final Object session;
  final List<InstanceTarget> targets;

  bool matches(Object current, List<Json> rows) =>
      identical(session, current) &&
      targets.every((target) {
        final matches = rows.where((row) => row['index'] == target.index);
        return matches.length == 1 && target.matches(current, matches.single);
      });
}
