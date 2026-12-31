import 'package:file_selector/file_selector.dart';
import 'package:flutter/foundation.dart';

import '../../../backend.dart';
import '../../../domain/jobs.dart';
import '../../../l10n/generated/app_localizations.dart';
import 'classic_store.dart';

class ClassicUploadProgress {
  const ClassicUploadProgress({
    required this.kind,
    required this.count,
    required this.bytes,
  });

  final String kind;
  final int count;
  final int bytes;
}

class ClassicUpdateView {
  const ClassicUpdateView({
    required this.state,
    required this.cur,
    required this.latest,
    required this.ahead,
    required this.repair,
    required this.warning,
    this.job,
    this.error,
    this.can = false,
    this.min = '',
    this.advice = '',
    this.size = 0,
    this.why = '',
    this.checked = false,
  });

  /// run | leave | start | check | bad | fail | min | has | missing | new
  final String state;
  final String cur;
  final String latest;
  final String ahead;
  final String repair;
  final String warning;
  final Json? job;
  final Object? error;
  final bool can;
  final String min;
  final String advice;
  final int size;
  final String why;
  final bool checked;
}

/// Exact 1:1 port of `internal/ui/web/js/diagnostics.js`, `images.js`, and
/// `update.js` (strictly omitting internal `/api/update/handoff/*`).
class ClassicDiagnosticsStore extends ChangeNotifier {
  ClassicDiagnosticsStore(this.store);

  final ClassicStore store;

  static const int maxImportFiles = 8;

  ClassicUploadProgress? _upload;
  final Map<String, Object> _refusals = {};

  // Update state
  ({String kind, String? source, String? channel})? _updatePending;
  ({String kind, Object error})? _updateRefused;

  ClassicUploadProgress? get sending => _upload;
  Object? refusalOf(String kind) => _refusals[kind];

  void forgetRefusal(String kind) {
    if (_refusals.remove(kind) != null) notifyListeners();
  }

  Future<void> loadDiagnostics() => store.reloadComponents();

  Json? latestJob(String kind) {
    for (final j in store.jobsSorted()) {
      if (j['kind'] == kind) return j;
    }
    return null;
  }

  Json? activeJob(String kind) {
    for (final j in store.jobsSorted()) {
      if (j['kind'] == kind && j['state'] == 'running') return j;
    }
    return null;
  }

  Future<Json> startJob(Future<Json> request) async {
    final job = await request;
    final id = val(job['id']);
    final seen = store.jobsById[id];
    if (seen != null && seen['state'] != 'running') {
      store.onWatchedJobComplete?.call(seen);
    } else if (id.isNotEmpty) {
      store.watch.add(id);
      store.manager.saveJob(job, source: JobSource.acceptance);
    }
    return job;
  }

  Json? get storeStatus =>
      store.components?['play_store'] is Json ? obj(store.components!['play_store']) : null;
  Json? get ksuStatus =>
      store.components?['kernelsu'] is Json ? obj(store.components!['kernelsu']) : null;

  List<Json> get frameRuntimes {
    if (!store.hostCan('frame_generation')) return const [];
    final fg = obj(store.components?['frame_generation']);
    if (fg['supported'] != true) return const [];
    return rows(fg['runtimes']);
  }

  static List<Json> requiredComponents(Json? check) => rows(check?['components'])
      .where((x) => x['optional'] != true)
      .toList();

  static String partName(AppLocalizations l10n, Json comp) =>
      switch (comp['id']) {
        'platform-tools' => l10n.clCompPartTools,
        'emulator' => l10n.clCompPartEmulator,
        'system-image' => l10n.clCompPartImage,
        'classic-system-image' => l10n.clCompPartClassicImage,
        _ => val(comp['name'], val(comp['id'])),
      };

  Future<Json?> _sendFiles(
    AppLocalizations l10n,
    String kind,
    Future<Json> Function(Backend b) call,
    List<XFile> files,
  ) async {
    if (files.isEmpty) return null;
    _refusals.remove(kind);
    try {
      if (_upload != null ||
          const [
            'components',
            'playstore-import',
            'ksu-import',
            'framegen-fetch',
          ].any((k) => activeJob(k) != null)) {
        throw Problem(l10n.clCompWait);
      }
      if (files.length > maxImportFiles) {
        throw Problem(l10n.clCompTooMany(maxImportFiles));
      }
      var totalBytes = 0;
      for (final f in files) {
        final len = await f.length();
        if (len <= 0) {
          throw Problem(l10n.clCompEmpty(f.name));
        }
        totalBytes += len;
      }
      _upload = ClassicUploadProgress(
        kind: kind,
        count: files.length,
        bytes: totalBytes,
      );
      notifyListeners();
      try {
        return await startJob(call(store.api!));
      } finally {
        _upload = null;
      }
    } catch (e) {
      _refusals[kind] = e;
      rethrow;
    } finally {
      notifyListeners();
    }
  }

  Future<Json?> importPlayStore(AppLocalizations l10n, List<XFile> files) =>
      _sendFiles(
        l10n,
        'playstore-import',
        (b) => b.importPlayStoreFiles(files),
        files,
      );

  Future<Json?> importKernelSU(AppLocalizations l10n, List<XFile> files) =>
      _sendFiles(
        l10n,
        'ksu-import',
        (b) => b.importKsuFiles(files),
        files,
      );

  Future<Json> fetchKernelSU() {
    _refusals.remove('ksu-import');
    return startJob(store.api!.fetchKsu());
  }

  Future<Json> fetchFrames(String id, String sha256) => startJob(
        store.api!.fetchFrameGen(
          id,
          acceptLicense: true,
          licenseSha256: sha256,
        ),
      );

  Future<Json> removeFrames(String id) async {
    try {
      return await store.api!.removeFrameGen(id);
    } finally {
      try {
        await loadDiagnostics();
      } catch (_) {}
    }
  }

  // ---- Update (update.js)
  static String _ver(Object? v) {
    final s = val(v);
    return s.startsWith('v') ? s.substring(1) : s;
  }

  bool get _taken =>
      _updatePending != null ||
      store.updateRaw?['checking'] == true ||
      activeJob('update') != null;

  bool get updateBusy => store.updateRaw == null || _taken;

  bool get updateByHand {
    final v = store.updateRaw;
    return !store.hostCan('update') ||
        (v?['linux_package'] == true && v?['can_install'] != true);
  }

  static bool _installable(Json? v) =>
      v != null &&
      v['can_install'] == true &&
      v['updatable'] == true &&
      v['updater_upgrade_required'] != true &&
      (v['update_available'] == true || v['prepared_update'] == true);

  void _onUpdate(Json v) {
    store.updateRaw = v;
    store.notifyListeners();
    notifyListeners();
  }

  Future<bool> _runUpdate(
    ({String kind, String? source, String? channel}) request,
    Future<void> Function() action,
  ) async {
    if (_taken) return false;
    _updatePending = request;
    _updateRefused = null;
    notifyListeners();
    try {
      await action();
      return true;
    } catch (e) {
      _updateRefused = (kind: request.kind, error: e);
      return false;
    } finally {
      _updatePending = null;
      notifyListeners();
    }
  }

  Future<bool> checkUpdate() => _runUpdate(
        (kind: 'check', source: null, channel: null),
        () async => _onUpdate(await store.api!.checkUpdate()),
      );

  Future<bool> installUpdate(List<int> confirmed) {
    final v = store.updateRaw;
    if (!_installable(v)) return Future.value(false);
    return _runUpdate(
      (kind: 'install', source: null, channel: null),
      () async {
        await startJob(
          store.api!.applyUpdate({
            'confirmed': confirmed,
            if (v!['linux_package'] == true) 'package_id': v['package_id'],
          }),
        );
      },
    );
  }

  Future<bool> _saveUpdateSetting(
    Json body, {
    String kind = 'settings',
  }) async {
    final done = await _runUpdate(
      (
        kind: kind,
        source: body['source'] as String?,
        channel: body['channel'] as String?,
      ),
      () async => _onUpdate(await store.api!.updateSettings(body)),
    );
    if (done && kind != 'github_mirror') {
      // A version check never contacts the GitHub download mirror.
      checkUpdate();
    }
    return done;
  }

  Future<bool> setUpdateSource(String source) =>
      _saveUpdateSetting({'source': source});
  Future<bool> setUpdateChannel(String channel) =>
      _saveUpdateSetting({'channel': channel}, kind: 'channel');
  Future<bool> setUpdateKey(String value) => _saveUpdateSetting({
        sourceNow().mirror ? 'cdk' : 'github_token': value,
      });
  Future<bool> setUpdateAddress(String field, String value) =>
      _saveUpdateSetting({field: value}, kind: field);

  Object? addressError(String field) =>
      _updateRefused?.kind == field ? _updateRefused!.error : null;

  ({String channel, Object? error, String back}) channelNow() {
    final v = store.updateRaw;
    final channel =
        _updatePending?.channel ?? val(v?['channel'], 'stable');
    final cur = _ver(v?['current_version']);
    return (
      channel: channel,
      error: addressError('channel'),
      back: channel == 'stable' && cur.contains('-beta.') ? cur : '',
    );
  }

  ({String source, bool mirror, bool set, String tail, Object? error})
      sourceNow() {
    final v = store.updateRaw ?? const <String, dynamic>{};
    final source =
        _updatePending?.source ?? val(v['source'], 'github');
    final mirror = source == 'mirrorchyan';
    return (
      source: source,
      mirror: mirror,
      set: (mirror ? v['cdk_set'] : v['github_token_set']) == true,
      tail: val(mirror ? v['cdk_tail'] : v['github_token_tail']),
      error: _updateRefused?.kind == 'settings' ? _updateRefused!.error : null,
    );
  }

  ClassicUpdateView updateNow(AppLocalizations l10n) {
    final v = store.updateRaw ?? const <String, dynamic>{};
    final job = activeJob('update');
    final last = latestJob('update');
    final prepared =
        v['prepared_update'] == true && v['update_available'] != true;
    final cur = _ver(v['current_version']);
    final latest = _ver(prepared ? v['prepared_version'] : v['latest_version']);
    final ahead = _ver(v['github_newer']);
    final repair =
        v['engine_damaged'] == true ? val(v['message']) : '';
    final warnList = (job ?? last)?['warnings'];
    final warning = (warnList is List && warnList.isNotEmpty)
        ? val(warnList.last)
        : '';

    if (job != null) {
      final step = val(obj(job['progress'])['step']);
      return ClassicUpdateView(
        state: step == 'handoff' ? 'leave' : 'run',
        cur: cur,
        latest: latest,
        ahead: ahead,
        repair: repair,
        warning: warning,
        job: job,
      );
    }
    if (_updatePending?.kind == 'install') {
      return ClassicUpdateView(
        state: 'start',
        cur: cur,
        latest: latest,
        ahead: ahead,
        repair: repair,
        warning: warning,
      );
    }
    if (store.updateRaw == null ||
        v['checking'] == true ||
        _updatePending?.kind == 'check') {
      return ClassicUpdateView(
        state: 'check',
        cur: cur,
        latest: latest,
        ahead: ahead,
        repair: repair,
        warning: warning,
      );
    }
    final checkError =
        _updateRefused?.kind == 'check' ? _updateRefused!.error : v['error'];
    if (checkError != null && _updateRefused?.kind != 'install') {
      return ClassicUpdateView(
        state: 'bad',
        cur: cur,
        latest: latest,
        ahead: ahead,
        repair: repair,
        warning: warning,
        error: checkError,
        can: _installable(v),
      );
    }
    final failed = _updateRefused?.kind == 'install'
        ? _updateRefused!.error
        : (last?['error'] ?? v['last_update_failure']);
    if (failed != null) {
      return ClassicUpdateView(
        state: 'fail',
        cur: cur,
        latest: latest,
        ahead: ahead,
        repair: repair,
        warning: warning,
        error: failed,
        can: _installable(v),
      );
    }
    if (v['updater_upgrade_required'] == true) {
      return ClassicUpdateView(
        state: 'min',
        cur: cur,
        latest: latest,
        ahead: ahead,
        repair: repair,
        warning: warning,
        min: _ver(v['required_updater']),
        advice: val(v['advice']),
      );
    }
    final why = v['can_install'] != true
        ? l10n.clUpdCannot
        : val(v['not_updatable_reason']).isNotEmpty
            ? [val(v['not_updatable_reason']), val(v['advice'])]
                .where((s) => s.isNotEmpty)
                .join('\n')
            : '';
    if (latest.isNotEmpty &&
        (v['update_available'] == true || v['prepared_update'] == true)) {
      return ClassicUpdateView(
        state: 'has',
        cur: cur,
        latest: latest,
        ahead: ahead,
        repair: repair,
        warning: warning,
        size: prepared ? 0 : (v['latest_size'] as num?)?.toInt() ?? 0,
        can: _installable(v),
        why: why,
      );
    }
    if (v['checked'] == true && v['engine_damaged'] == true) {
      return ClassicUpdateView(
        state: 'missing',
        cur: cur,
        latest: latest,
        ahead: ahead,
        repair: repair,
        warning: warning,
        why: why,
      );
    }
    return ClassicUpdateView(
      state: 'new',
      cur: cur,
      latest: latest,
      ahead: ahead,
      repair: repair,
      warning: warning,
      checked: v['checked'] == true,
      why: why,
    );
  }
}
