import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../backend.dart';
import '../../../model.dart';
import 'classic_desk.dart';
import 'classic_engine_caps.dart';

/// Batch creation tracking matching `store.js` (`S.createBatches`) & `actions.js`.
class ClassicCreateBatch {
  ClassicCreateBatch(this.id);

  final String id;
  final Map<String, Json> jobs = {};
  bool loaded = false;
  bool readAttempted = false;
  bool reading = false;
  bool readFailed = false;
  bool cancelRequested = false;
  bool cancelPending = false;
  bool live = false;
  bool reported = false;
  bool hushed = false;
}

/// Classic UI coordinator wrapping [Manager] & [Backend] with 1:1 parity for
/// `store.js`, `pagestate.js`, `actions.js` batch/pending/watch state, and
/// `app.js` connection/stale tracking.
class ClassicStore extends ChangeNotifier {
  ClassicStore(this.manager) {
    desk.onForgetOthers = forgetOthers;
    desk.onSaveLayout = saveLayout;
    _openedAt = DateTime.now().millisecondsSinceEpoch;
    _syncFromManager(initial: true);
    manager.addListener(_onManagerChanged);
    manager.appsRevision.addListener(_onAppsRevision);
    manager.logRevision.addListener(_onLogRevision);
    manager.uiPreferences.addListener(_onUiPreferences);
    manager.themeColor.addListener(_onThemeColor);
  }

  final Manager manager;
  final ClassicDeskState desk = ClassicDeskState();

  static const int seenMax = 200;
  static const int keyMax = 300;
  static const int appsMax = 200;
  static const Duration saveDelay = Duration(milliseconds: 300);
  static const List<int> previewFpsChoices = [15, 30, 60];

  final Map<String, ClassicCreateBatch> createBatches = {};
  final Set<String> watch = {};
  final Map<int, String> pending = {};
  final Map<int, Json> proxyMarks = {};

  Object? loadError;
  Json? check;
  bool checking = false;
  Object? checkError;
  bool _checkRefreshAgain = false;

  Json? updateRaw;
  Json? components;
  Object? componentsError;

  String conn = 'connecting';
  int lostAt = 0;
  late int _openedAt;
  Timer? _staleTimer;

  // PageState fields
  bool _pageStateAsked = false;
  bool _pageStateKnown = true;
  Map<String, dynamic>? _pendingLayout;
  bool _layoutTouched = false;
  int _previewFps = 15;
  int? _fpsChange;
  bool _fpsTouched = false;
  Set<String> _seen = <String>{};
  Set<String> _added = <String>{};
  Set<String> _dropped = <String>{};
  bool _pageStateAnswered = false;
  Map<int, List<String>> _chosenApps = {};
  bool _chosenChanged = false;
  Timer? _saveTimer;
  Timer? _pageStateTimer;
  Future<void> _lastSave = Future<void>.value();
  Object? _lastSessionKey;
  bool _disposed = false;

  /// Callback invoked when a batch finishes (wired by M2/M3/notices).
  void Function(List<Json> batchJobs)? onBatchComplete;

  /// Callback invoked when a watched job finishes (wired by M2/M3/notices).
  void Function(Json job)? onWatchedJobComplete;

  Backend? get api => manager.connected ? manager.api : null;
  Json? get info => manager.connected ? manager.info : null;

  Json? get list {
    if (!manager.connected) return null;
    if (manager.listSnapshot.containsKey('instances')) {
      return manager.listSnapshot;
    }
    if (manager.instances.isNotEmpty) {
      return {'instances': manager.instances};
    }
    return null;
  }

  List<Json> get instances => manager.instances;

  Map<String, Json> get jobsById => {
        for (final j in manager.jobs)
          if (j['id'] is String) j['id'] as String: j,
      };

  List<Json> jobsSorted() {
    final copy = List<Json>.from(manager.jobs);
    copy.sort(JobLedger.newestFirst);
    return copy;
  }

  Json? instanceByIndex(int? i) {
    if (i == null) return null;
    for (final inst in manager.instances) {
      if (inst['index'] == i) return inst;
    }
    return null;
  }

  Json? lastJob(int index, {bool runningOnly = false}) {
    Json? best;
    for (final j in manager.jobs) {
      if (j['index'] != index) continue;
      if (runningOnly && j['state'] != 'running') continue;
      if (best == null || JobLedger.newestFirst(j, best) < 0) best = j;
    }
    return best;
  }

  List<ManagerLogEntry> get logs => manager.structuredLogs;

  bool get rootBlocked => ClassicEngineCaps.rootBlocked(check);
  bool get ksuOffered => ClassicEngineCaps.ksuOffered(components);
  bool hostCan(String name, [bool old = true]) =>
      ClassicEngineCaps.hostCan(info, list, name, old);
  bool get canFetchComponents =>
      ClassicEngineCaps.canFetchComponents(info, list);
  bool get instanceArchiveOffered =>
      ClassicEngineCaps.instanceArchiveOffered(info, list);
  bool get previewEngines => ClassicEngineCaps.previewEngines(list);

  int get previewFps => _previewFps;

  void choosePreviewFps(int value) {
    if (!previewFpsChoices.contains(value)) return;
    _previewFps = value;
    _fpsTouched = true;
    _fpsChange = value;
    if (_pageStateAsked) _schedulePageStateSave();
    notifyListeners();
  }

  String _cutKey(String key) {
    if (key.length <= keyMax) return key;
    return String.fromCharCodes(key.runes.take(keyMax));
  }

  bool isSeen(String key) => !_pageStateKnown || _seen.contains(_cutKey(key));

  void see(Iterable<String> keys) {
    for (final raw in keys) {
      final k = _cutKey(raw);
      _seen.remove(k);
      _added.remove(k);
      _dropped.remove(k);
      _seen.add(k);
      _added.add(k);
    }
    if (_seen.length > seenMax) {
      _seen = _seen.skip(_seen.length - seenMax).toSet();
    }
    if (_pageStateAsked) _schedulePageStateSave();
    notifyListeners();
  }

  void unsee(Iterable<String> keys) {
    var changed = false;
    for (final raw in keys) {
      final k = _cutKey(raw);
      if (_seen.remove(k)) {
        _added.remove(k);
        _dropped.add(k);
        changed = true;
      }
    }
    if (changed && _pageStateAsked) {
      _schedulePageStateSave();
      notifyListeners();
    }
  }

  void forgetOthers(List<int> numbers) {
    _chosenApps = {
      for (final entry in _chosenApps.entries)
        if (numbers.contains(entry.key)) entry.key: entry.value,
    };
    final toUnsee = _seen.where((key) {
      final m = RegExp(r'^(\d+):').firstMatch(key);
      if (m == null) return false;
      final idx = int.tryParse(m.group(1)!);
      return idx != null && !numbers.contains(idx);
    }).toList();
    if (toUnsee.isNotEmpty) unsee(toUnsee);
  }

  List<String>? chosenApps(int i) => _chosenApps[i];

  void chooseApps(int i, List<String> packages) {
    final trimmed = packages.length > appsMax
        ? packages.sublist(packages.length - appsMax)
        : List<String>.from(packages);
    _chosenApps = {..._chosenApps, i: trimmed};
    _chosenChanged = true;
    if (_pageStateAsked) _schedulePageStateSave();
    notifyListeners();
  }

  void saveLayout(Map<String, dynamic> layout) {
    if (!_pageStateAsked) return;
    _pendingLayout = layout;
    _layoutTouched = true;
    _schedulePageStateSave();
  }

  Future<void> loadPageState({
    Duration wait = const Duration(seconds: 1),
  }) async {
    final b = api;
    if (b == null) return;
    _pageStateKnown = false;
    _pageStateAsked = true;
    final reading = b.getPageState().then((state) {
      if (_disposed) return;
      final rawSeen = state['seen'];
      if (rawSeen is List) {
        _seen = {...rawSeen.whereType<String>(), ..._seen};
        if (_seen.length > seenMax) {
          _seen = _seen.skip(_seen.length - seenMax).toSet();
        }
      }
      final rawApps = state['apps'];
      if (rawApps is Map) {
        final merged = <int, List<String>>{};
        rawApps.forEach((k, v) {
          final idx = int.tryParse(k.toString());
          if (idx != null && v is List) {
            merged[idx] = v.whereType<String>().toList();
          }
        });
        merged.addAll(_chosenApps);
        _chosenApps = merged;
      }
      _pageStateAnswered = true;
      if (_chosenChanged) _schedulePageStateSave();
      final fps = state['preview_fps'];
      if (!_fpsTouched &&
          fps is int &&
          previewFpsChoices.contains(fps) &&
          _previewFps != fps) {
        _previewFps = fps;
      }
      final rawLayout = state['layout'];
      if (rawLayout is Json && !_layoutTouched) {
        desk.adopt(rawLayout);
      }
      notifyListeners();
    }).catchError((_) {});

    _pageStateTimer?.cancel();
    final waitDone = Completer<void>();
    _pageStateTimer = Timer(wait, () {
      if (!waitDone.isCompleted) waitDone.complete();
    });
    unawaited(
      reading.whenComplete(() {
        _pageStateTimer?.cancel();
        _pageStateTimer = null;
        if (!waitDone.isCompleted) waitDone.complete();
      }),
    );
    await waitDone.future;
    _pageStateKnown = true;
    if (!_disposed) notifyListeners();
  }

  void _schedulePageStateSave() {
    _saveTimer?.cancel();
    _saveTimer = Timer(saveDelay, () => unawaited(flushPageState()));
  }

  Future<void> flushPageState() {
    _saveTimer?.cancel();
    Future<void> put() async {
      final b = api;
      if (b == null || _disposed) return;
      final body = <String, dynamic>{};
      final layoutSnap = _pendingLayout;
      final fpsSnap = _fpsChange;
      final seeSnap = _added.take(seenMax).toList();
      final unseeSnap = _dropped.take(seenMax).toList();
      final includeApps = _chosenChanged && _pageStateAnswered;
      if (layoutSnap != null) body['layout'] = layoutSnap;
      if (seeSnap.isNotEmpty) body['see'] = seeSnap;
      if (unseeSnap.isNotEmpty) body['unsee'] = unseeSnap;
      if (fpsSnap != null) body['preview_fps'] = fpsSnap;
      if (includeApps) {
        body['apps'] = {
          for (final e in _chosenApps.entries) e.key.toString(): e.value,
        };
      }
      if (body.isEmpty) return;

      if (includeApps) _chosenChanged = false;
      _pendingLayout = null;
      _fpsChange = null;
      _added.clear();
      _dropped.clear();

      try {
        await b.putPageState(body);
      } catch (_) {
        _pendingLayout ??= layoutSnap;
        _fpsChange ??= fpsSnap;
        if (includeApps) _chosenChanged = true;
        _added = {...seeSnap.where((k) => !_dropped.contains(k)), ..._added};
        _dropped = {...unseeSnap.where((k) => !_added.contains(k)), ..._dropped};
      }
    }

    return _lastSave = _lastSave.then((_) => put());
  }

  // ---- Check & Components & Update
  Future<void> runCheck({bool refresh = false}) async {
    final b = api;
    if (b == null) return;
    if (checking) {
      if (refresh) _checkRefreshAgain = true;
      return;
    }
    checking = true;
    checkError = null;
    notifyListeners();
    try {
      check = await b.get('/check', refresh ? {'refresh': '1'} : null);
    } catch (e) {
      checkError = e;
    } finally {
      checking = false;
      if (!_disposed) notifyListeners();
    }
    if (_checkRefreshAgain && !_disposed) {
      _checkRefreshAgain = false;
      await runCheck(refresh: true);
    }
  }

  Future<void> reloadComponents() async {
    final b = api;
    if (b == null) return;
    try {
      components = await b.getComponents();
      componentsError = null;
    } catch (e) {
      componentsError = e;
    }
    if (!_disposed) notifyListeners();
  }

  Future<void> loadUpdate() async {
    final b = api;
    if (b == null) return;
    try {
      updateRaw = await b.getUpdate();
      if (!_disposed) notifyListeners();
    } catch (_) {}
  }

  Future<void> loadInstances() async {
    try {
      await manager.refresh();
      loadError = null;
    } catch (e) {
      if (list == null) loadError = e;
    }
    if (!_disposed) notifyListeners();
  }

  // ---- Connection & Stale state (notices.js)
  int lostSince([int? nowMs]) {
    final now = nowMs ?? DateTime.now().millisecondsSinceEpoch;
    if (conn == 'lost') return lostAt > 0 ? lostAt : now;
    if (conn == 'connecting' && now - _openedAt > 4000) {
      return lostAt > 0 ? lostAt : _openedAt;
    }
    return 0;
  }

  bool isStale([int? nowMs]) {
    final now = nowMs ?? DateTime.now().millisecondsSinceEpoch;
    if (conn == 'auth') return true;
    final since = lostSince(now);
    return since > 0 && now - since > 10000;
  }

  String? _cancelingUpdate;

  bool updateCanceling(Json job) =>
      JobSnapshot(job).cancelingUpdate ||
      (_cancelingUpdate != null && job['id'] == _cancelingUpdate);

  bool canCancelRootJob(Json job) =>
      JobSnapshot(job).cancelable && !updateCanceling(job);

  Future<void> cancelJob(String id) async {
    final client = api;
    if (client == null || id.isEmpty) return;
    final current = manager.jobs.where((j) => j['id'] == id).firstOrNull;
    if (current != null && current['kind'] == 'update') {
      if (!canCancelRootJob(current)) return;
      _cancelingUpdate = id;
      notifyListeners();
    }
    try {
      final job = await client.post('/jobs/${Uri.encodeComponent(id)}/cancel');
      if (!_disposed && client == api && job['id'] == id) {
        manager.saveJob(job, source: JobSource.cancellation);
      }
    } finally {
      if (_cancelingUpdate == id) {
        _cancelingUpdate = null;
        if (!_disposed) notifyListeners();
      }
    }
  }

  // ---- Batch tracking (actions.js)
  ClassicCreateBatch _ensureBatch(String id) =>
      createBatches.putIfAbsent(id, () => ClassicCreateBatch(id));

  void onCreateBatch(Json v, {Map<String, Json>? before}) {
    final id = val(v['batch_id']);
    final jobsList = v['jobs'];
    if (id.isEmpty || jobsList is! List) return;
    final b = _ensureBatch(id);
    b.readFailed = false;
    b.cancelRequested = b.cancelRequested || v['cancel_requested'] == true;
    for (final raw in jobsList) {
      if (raw is Json) {
        final jid = val(raw['id']);
        if (before == null || before[jid] == b.jobs[jid]) {
          b.jobs[jid] = raw;
          manager.saveJob(raw, source: JobSource.acceptance);
        }
      }
    }
    b.loaded = true;
    _reportBatch(b);
    notifyListeners();
  }

  void _reportBatch(ClassicCreateBatch b) {
    if (b.reported || !b.loaded || !b.live) return;
    final list = b.jobs.values.toList();
    if (list.any((j) => j['state'] == 'running')) return;
    b.reported = true;
    onBatchComplete?.call(list);
  }

  Future<void> loadCreateBatch(String id, {bool retry = false}) async {
    final b = createBatches[id];
    final client = api;
    if (b == null ||
        client == null ||
        b.reading ||
        (b.readAttempted && !retry)) {
      return;
    }
    b.readAttempted = true;
    b.reading = true;
    if (retry) notifyListeners();
    final before = Map<String, Json>.from(b.jobs);
    try {
      onCreateBatch(await client.getCreateBatch(id), before: before);
    } on Problem catch (e) {
      if (e.status == 404) {
        createBatches.remove(id);
      } else {
        b.readFailed = true;
      }
    } catch (_) {
      b.readFailed = true;
    } finally {
      b.reading = false;
      if (!_disposed) notifyListeners();
    }
  }

  Future<void> cancelCreateBatch(String id) async {
    final b = createBatches[id];
    final client = api;
    if (b == null ||
        client == null ||
        b.cancelRequested ||
        b.cancelPending ||
        !b.jobs.values.any((j) => j['state'] == 'running')) {
      return;
    }
    b.cancelPending = true;
    notifyListeners();
    try {
      onCreateBatch(await client.cancelCreateBatch(id));
    } finally {
      b.cancelPending = false;
      if (!_disposed) notifyListeners();
    }
  }

  void setPending(int index, String? kind) {
    if (kind == null || kind.isEmpty) {
      pending.remove(index);
    } else {
      pending[index] = kind;
    }
    notifyListeners();
  }

  void _syncFromManager({bool initial = false}) {
    final sessionChanged = !identical(_lastSessionKey, manager.sessionKey);
    if (sessionChanged) {
      _lastSessionKey = manager.sessionKey;
      if (!initial) {
        createBatches.clear();
        watch.clear();
        pending.clear();
        proxyMarks.clear();
        check = null;
        checkError = null;
        components = null;
        componentsError = null;
        updateRaw = null;
        loadError = null;
        _pageStateAsked = false;
        _pageStateAnswered = false;
        _pageStateKnown = true;
        _pendingLayout = null;
        _layoutTouched = false;
        _seen.clear();
        _added.clear();
        _dropped.clear();
        _chosenApps.clear();
        _chosenChanged = false;
        _openedAt = DateTime.now().millisecondsSinceEpoch;
      }
      if (manager.connected) {
        unawaited(loadPageState());
        unawaited(runCheck());
        unawaited(reloadComponents());
        unawaited(loadUpdate());
      }
    }

    // Update connection state
    if (!manager.connected) {
      conn = manager.connecting ? 'connecting' : 'lost';
      _staleTimer?.cancel();
      lostAt = 0;
    } else if (manager.expired) {
      conn = 'auth';
      _staleTimer?.cancel();
    } else if (manager.live) {
      conn = 'open';
      lostAt = 0;
      _staleTimer?.cancel();
    } else if (manager.issue != null) {
      conn = 'lost';
      if (lostAt == 0) {
        lostAt = DateTime.now().millisecondsSinceEpoch;
        _staleTimer?.cancel();
        _staleTimer = Timer(
          const Duration(milliseconds: 10100),
          () {
            if (!_disposed) notifyListeners();
          },
        );
      }
    } else {
      conn = 'connecting';
    }

    // Sync proxy marks
    final marks = rows(manager.proxy['marks']);
    proxyMarks
      ..clear()
      ..addEntries(
        marks
            .where((m) => m['index'] is int)
            .map((m) => MapEntry(m['index'] as int, m)),
      );

    // Sync create batches & watch
    for (final j in manager.jobs) {
      final id = val(j['id']);
      if (id.isEmpty) continue;
      if (j['kind'] == 'create' && val(j['batch_id']).isNotEmpty) {
        final bid = val(j['batch_id']);
        final b = _ensureBatch(bid);
        if (j['state'] == 'running') b.live = true;
        if (j['batch_cancel_requested'] == true) b.cancelRequested = true;
        b.jobs[id] = j;
        _reportBatch(b);
      }
      if (j['state'] != 'running' && watch.remove(id)) {
        onWatchedJobComplete?.call(j);
      }
    }
    for (final b in createBatches.values) {
      if (b.live && !b.loaded && !b.readAttempted && !b.reading) {
        unawaited(loadCreateBatch(b.id));
      }
    }
  }

  void _onManagerChanged() {
    if (_disposed) return;
    _syncFromManager();
    notifyListeners();
  }

  void _onAppsRevision() {
    if (!_disposed) notifyListeners();
  }

  void _onLogRevision() {
    if (!_disposed) notifyListeners();
  }

  void _onUiPreferences() {
    if (!_disposed) notifyListeners();
  }

  void _onThemeColor() {
    if (!_disposed) notifyListeners();
  }

  void notifyUi() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _saveTimer?.cancel();
    _pageStateTimer?.cancel();
    _staleTimer?.cancel();
    manager.removeListener(_onManagerChanged);
    manager.appsRevision.removeListener(_onAppsRevision);
    manager.logRevision.removeListener(_onLogRevision);
    manager.uiPreferences.removeListener(_onUiPreferences);
    manager.themeColor.removeListener(_onThemeColor);
    super.dispose();
  }
}
