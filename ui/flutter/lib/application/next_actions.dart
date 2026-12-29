import 'dart:async';

import '../backend.dart';
import '../domain/instance_target.dart';
import '../domain/next_games.dart';
import '../features/tools/targeted_actions.dart';
import '../l10n/generated/app_localizations.dart';
import '../model.dart';

/// An operation stays bound to the original page, manager and occupant of
/// the selected slot. The Manager's job ledger is fed by the existing SSE
/// connection. No write is replayed on reconnect or after a timeout.
final class NextActions {
  NextActions(this.manager, Json row, this.strings, this.page)
    : actions = manager.actions,
      target = InstanceTarget.capture(manager.sessionKey, row);

  final Manager manager;
  final ManagerActions actions;
  final AppLocalizations strings;
  final Completer<void> page;
  InstanceTarget target;
  String get route => '/instances/${target.index}';
  bool get current => actions.writable && !page.isCompleted;

  void _check() {
    if (!current) throw const Problem.local(ManagerFault.instanceTargetChanged);
  }

  Future<Json> verify({bool afterStart = false, bool running = true}) async {
    _check();
    final fresh = await actions.preflight(route);
    _check();
    if (fresh == null ||
        !target.matches(actions.owner, fresh, sameProcess: !afterStart) ||
        fresh['engine'] != 'next' ||
        val(fresh['busy']).isNotEmpty ||
        (running && !canInstallApk(fresh))) {
      throw const Problem.local(ManagerFault.instanceTargetChanged);
    }
    if (afterStart) target = InstanceTarget.capture(actions.owner, fresh);
    return fresh;
  }

  Future<void> _finish(ActionReceipt? receipt, String kind) async {
    _check();
    if (receipt == null || receipt.tasks.length != 1) {
      throw Problem(strings.taskNotAcknowledged);
    }
    final task = receipt.tasks.single;
    if (task.kind != kind || task.instance != target.index) {
      throw Problem(strings.taskNotAcknowledged);
    }
    final done = Completer<JobSnapshot>();
    var listening = true;
    void update() {
      if (!listening || done.isCompleted) return;
      if (!current) {
        done.completeError(
          const Problem.local(ManagerFault.instanceTargetChanged),
        );
        return;
      }
      final row = manager.jobs.where((j) => j['id'] == task.id).firstOrNull;
      final latest = row == null ? task : JobSnapshot(row);
      if (!latest.active) done.complete(latest);
    }

    manager.addListener(update);
    unawaited(page.future.then((_) => update()));
    try {
      update();
      final job = await done.future.timeout(
        const Duration(minutes: 15),
        onTimeout: () => throw Problem(strings.nextMacTimeout),
      );
      _check();
      if (job.state != JobState.completed || job.launchFailed) {
        final error = obj(job.raw['error']);
        throw Problem(switch (obj(error['details'])['reason']) {
          'package_mismatch' => strings.nextMacWrongPackage,
          'package_already_installed' => strings.nextMacExistsPackage,
          _ =>
            error['message'] is String
                ? fault(error)
                : strings.nextMacGameError,
        });
      }
    } finally {
      listening = false;
      manager.removeListener(update);
    }
  }

  Future<void> start() async {
    final fresh = await verify(running: false);
    if (fresh['running'] != false ||
        fresh['status'] != 'offline' ||
        !allowed(fresh, 'boot')) {
      throw const Problem.local(ManagerFault.instanceTargetChanged);
    }
    await _finish(
      await actions.submit('$route/start', body: {'headless': true}),
      'start',
    );
    await verify(afterStart: true);
  }

  Future<void> window({bool hide = false, bool detach = false}) async {
    final fresh = await verify();
    if (hide && obj(fresh['engine_caps'])['window_hide'] != true) {
      throw Problem(strings.nextMacUnsupported);
    }
    await actions.submit(
      hide ? '$route/window/hide' : '$route/window',
      method: detach ? WriteMethod.delete : WriteMethod.post,
    );
    _check();
    await manager.refresh();
  }

  Future<void> openSettings() =>
      _launch('com.android.settings/.Settings', strings.nextMacSettingsError);

  Future<void> _launch(String app, String failure) async {
    await verify();
    final response = await actions.submit('$route/launch', body: {'app': app});
    _check();
    if (obj(response?.response['app'])['ok'] != true) {
      throw Problem(failure);
    }
  }

  Future<bool> _installed(String package) async {
    await verify();
    final result = await actions.preflight('$route/packages');
    _check();
    final packages = result?['packages'];
    if (result?['cached'] == true ||
        packages is! List ||
        packages.any((e) => e is! Json || val(e['package']).isEmpty)) {
      throw Problem(strings.nextMacQuery);
    }
    return packages.any((e) => e['package'] == package);
  }

  Future<bool> play(
    GameRequest request, {
    required Future<bool> Function(String file) confirmInstall,
  }) async {
    final row = await verify(running: false);
    if (row['running'] == false && row['status'] == 'offline') {
      await start();
    }
    if (!await _installed(request.package)) {
      final path = request.apk, game = request.source;
      if (path == null || game == null) {
        throw Problem(strings.nextMacNeedsInstall);
      }
      if (manager.info['install_new_package'] != true ||
          val(row['created_at']).isEmpty) {
        throw Problem(strings.nextMacUnsupported);
      }
      final reviewed = await inspectApk(path);
      if (reviewed == null) throw Problem(strings.nextMacApkError);
      _check();
      if (!await confirmInstall(path)) return false;
      _check();
      final tools = TargetedActions(actions, () => current);
      await _finish(
        await tools.install(
          target,
          path,
          firstInstall: game,
          reviewed: reviewed,
        ),
        'install',
      );
      if (!await _installed(request.package)) {
        throw Problem(strings.nextMacQuery);
      }
    }
    if (request.window) await window();
    await _launch(request.target, strings.nextMacGameError);
    return true;
  }
}
