import 'dart:async';
import 'dart:collection';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';

import 'backend.dart';
import 'features/instances/gallery_source.dart';
import 'application/manager_actions.dart';
export 'application/manager_actions.dart';

import 'domain/manager_launch.dart';
import 'domain/manager_update.dart';
import 'domain/instance_state.dart';
import 'domain/jobs.dart';
import 'transport/view_preference.dart';
export 'domain/engine_resources.dart';
export 'domain/jobs.dart';
export 'domain/proxy_state.dart';
export 'domain/instance_state.dart';

/// The connected manager owns its per-user settings. The disconnected
/// welcome screen can have its own client-only defaults.
typedef UiPreferences = ({
  String? theme,
  String? languageChoice,
  String? language,
  String? systemLanguage,
});
const UiPreferences emptyUiPreferences = (
  theme: null,
  languageChoice: null,
  language: null,
  systemLanguage: null,
);

class Manager extends ChangeNotifier implements GallerySource {
  Manager({
    ManagerLaunch launch = const ManagerLaunch(),
    Backend Function(Session)? openBackend,
    Future<Session?> Function(String root)? reopenSession,
    Duration? reconnectTimeout,
    Duration? reconnectPollInterval,
  }) : entry = launch,
       _openBackend = openBackend ?? Backend.new,
       _reopenSession = reopenSession ?? Session.findForRoot,
       _reconnectTimeout = reconnectTimeout ?? const Duration(minutes: 3),
       _reconnectPollInterval =
           reconnectPollInterval ?? const Duration(seconds: 2);

  Manager.forLaunch(this.entry)
    : _openBackend = Backend.new,
      _reopenSession = Session.findForRoot,
      _reconnectTimeout = const Duration(minutes: 3),
      _reconnectPollInterval = const Duration(seconds: 2);

  @visibleForTesting
  Manager.withTransport(
    this._openBackend, {
    Future<Session?> Function(String root)? reopenSession,
    Duration? reconnectTimeout,
    Duration? reconnectPollInterval,
  }) : entry = const ManagerLaunch(),
       _reopenSession = reopenSession ?? ((_) async => null),
       _reconnectTimeout = reconnectTimeout ?? const Duration(seconds: 1),
       _reconnectPollInterval =
           reconnectPollInterval ?? const Duration(milliseconds: 50);

  ClientFiles? welcomeFiles;

  void loadWelcome(ClientFiles files) {
    welcomeFiles = files;
    final saved = files.appearance();
    uiPreferences.value = (
      theme: saved.theme,
      languageChoice: saved.language,
      language: saved.language,
      systemLanguage: null,
    );
  }

  final Backend Function(Session) _openBackend;
  final Future<Session?> Function(String root) _reopenSession;
  final Duration _reconnectTimeout;
  final Duration _reconnectPollInterval;
  final ManagerLaunch entry;
  Backend? _api;
  Backend get api =>
      _api ?? (throw const Problem.local(ManagerFault.connectFirst));
  @override
  Object get sessionKey => _api ?? this;

  // On macOS the Manager advertises this only for a configured NextDisplay.
  bool get gameSessions => info['game_sessions'] == true;

  // Older Managers only advertise game_sessions. Respect per-instance
  // restrictions when the Manager also supplies them.
  bool canShowWindow(Json row) =>
      gameSessions && obj(row['engine_caps'])['window_show'] != false;
  bool canDetachWindow(Json row) =>
      gameSessions && obj(row['engine_caps'])['window_detach'] != false;

  ManagerActions get actions {
    final epoch = _epoch;
    final owner = sessionKey;
    return ManagerActions(
      owner: owner,
      backend: api,
      ownsSession: () => epoch == _epoch && identical(owner, sessionKey),
      ready: () => live && !expired,
      reconcile: (job, source) => saveJob(job, source: source),
    );
  }

  Future<Uint8List> preview(int index, Future<void> canceled) =>
      api.thumbnail(index, canceled);
  @override
  Future<PreviewFrame> galleryFrame(
    int index,
    Future<void> canceled, {
    String? after,
  }) => api.galleryFrame(index, canceled, after: after);
  @override
  Future<Uint8List> captureManually(int index) => api.captureManually(index);
  @override
  InstancePower power(Json row) => powerState(row, jobs);

  @override
  InstanceActivity? activityFor(Json row, InstancePower value) =>
      activityForInstance(row, value, jobs);

  Json info = {}, proxy = {};
  UpdateStatus? update;
  Json get root => obj(info['root']);
  @override
  String get installationRoot => val(root['root']);
  String? get connectedRoot => _connectedRoot;
  String? _connectedRoot;
  bool get connected => _api != null;
  bool connecting = false, expired = false;
  @override
  bool live = false;
  Object? issue;
  List<Json> instances = [], jobs = [];
  final uiPreferences = ValueNotifier<UiPreferences>(emptyUiPreferences);
  int _themeRevision = 0, _languageRevision = 0;
  final logRevision = ValueNotifier<int>(0);
  final _explorerRevision = ValueNotifier<int>(0);

  /// The explorer consumes lifecycle, instance and creation state, but not
  /// download byte counts, proxy marks or updater metadata. Other listeners
  /// still receive the full feed, including while the explorer is visible.
  Listenable get explorerChanges => _explorerRevision;

  @override
  @protected
  void notifyListeners({bool explorer = true}) {
    if (explorer) _explorerRevision.value++;
    super.notifyListeners();
  }

  @override
  final ValueNotifier<bool> viewSuspended = ValueNotifier<bool>(false);
  final _logs = ListQueue<List<int>>(80);
  int _logBytes = 0;
  Iterable<String> get logs =>
      _logs.map((line) => utf8.decode(line, allowMalformed: true));
  int _epoch = 0, _listSeq = 0, _jobsSeq = 0;
  Completer<void>? _abortFeed;
  bool _viewSuspended = false, _logsChanged = false;
  int get running => instances
      .where(
        (e) =>
            e['running'] == true &&
            e['status'] == 'online' &&
            e['booted'] == true,
      )
      .length;
  int get pending => jobs.where((e) => JobSnapshot(e).active).length;
  String get manualSdkAdvice => val(root['manual_sdk_advice']);
  bool get next => rows(root['engines']).any((x) => x['kind'] == 'next');
  static UiPreferences _appearanceValues(
    UiPreferences old, {
    Json? theme,
    Json? locale,
  }) {
    final t = theme?['preference'], preferred = locale?['preference'];
    final active = locale?['language'], system = locale?['system'];
    return (
      theme: const {'system', 'light', 'dark'}.contains(t)
          ? t as String
          : old.theme,
      languageChoice: preferred is String && preferred.isNotEmpty
          ? preferred
          : old.languageChoice,
      language: active is String && active.isNotEmpty ? active : old.language,
      systemLanguage: system is String && system.isNotEmpty
          ? system
          : old.systemLanguage,
    );
  }

  Future<void> refreshUiPreferences() async {
    final b = _api;
    if (b == null || expired) return;
    final tr = ++_themeRevision, lr = ++_languageRevision;
    Future<Json?> read(String route) async {
      try {
        return await b.get(route);
      } on Object {
        return null;
      }
    }

    final results = await Future.wait([read('/theme'), read('/locale')]);
    if (b != _api || expired) return;
    uiPreferences.value = _appearanceValues(
      uiPreferences.value,
      theme: tr == _themeRevision ? results[0] : null,
      locale: lr == _languageRevision ? results[1] : null,
    );
  }

  Future<void> writeTheme(String value) async {
    if (!const {'system', 'light', 'dark'}.contains(value)) return;
    if (!live || expired) {
      throw const Problem.local(ManagerFault.reconnectToChange);
    }
    final b = api;
    final r = ++_themeRevision;
    final result = obj(
      await b.request('PUT', '/theme', body: {'preference': value}),
    );
    if (b != _api || r != _themeRevision) return;
    uiPreferences.value = _appearanceValues(uiPreferences.value, theme: result);
  }

  Future<void> writeLanguage(String value) async {
    if (!const {'auto', 'zh-CN', 'en'}.contains(value)) return;
    if (!live || expired) {
      throw const Problem.local(ManagerFault.reconnectToChange);
    }
    final b = api;
    final r = ++_languageRevision;
    final result = obj(
      await b.request('PUT', '/locale', body: {'preference': value}),
    );
    if (b != _api || r != _languageRevision) return;
    uiPreferences.value = _appearanceValues(
      uiPreferences.value,
      locale: result,
    );
  }

  // API v1 uses the SSE subscription to keep a headless manager alive.
  // Suspend rendering only, then publish the accumulated state once.
  void setViewSuspended(bool paused) {
    if (_viewSuspended == paused) return;
    _viewSuspended = paused;
    viewSuspended.value = paused;
    if (!paused) {
      if (_logsChanged) {
        _logsChanged = false;
        logRevision.value++;
      }
      notifyListeners();
    }
  }

  void _stopFeed() {
    _abortFeed?.complete();
    _abortFeed = null;
  }

  void _addLog(Json event) {
    final text = safe(
      "${val(event['time'])}   ${val(event['job_id'])}   ${val(event['msg'])}",
    );
    // Keep the useful tail of the session without retaining arbitrary backend
    // JSON graphs or a constantly rebuilt visible text block off the task page.
    final runes = text.runes.take(2048);
    final bytes = utf8.encode(String.fromCharCodes(runes));
    while (_logs.isNotEmpty &&
        (_logs.length >= 80 || _logBytes + bytes.length > 65536)) {
      _logBytes -= _logs.removeLast().length;
    }
    _logs.addFirst(bytes);
    _logBytes += bytes.length;
    if (_viewSuspended) {
      _logsChanged = true;
    } else {
      logRevision.value++;
    }
  }

  static bool _sameJson(Object? a, Object? b) {
    if (identical(a, b) || a == b) return true;
    if (a is List && b is List && a.length == b.length) {
      for (var i = 0; i < a.length; i++) {
        if (!_sameJson(a[i], b[i])) return false;
      }
      return true;
    }
    if (a is Map && b is Map && a.length == b.length) {
      for (final key in a.keys) {
        if (!b.containsKey(key) || !_sameJson(a[key], b[key])) return false;
      }
      return true;
    }
    return false;
  }

  void disconnect() {
    _epoch++;
    _stopFeed();
    _api?.close();
    _api = null;
    _connectedRoot = null;
    if (welcomeFiles case final files?) loadWelcome(files);
    live = expired = connecting = false;
    issue = null;
    info = {};
    update = null;
    proxy = {};
    instances = [];
    jobs = [];
    _logs.clear();
    _logsChanged = false;
    _logBytes = 0;
    logRevision.value++;
    notifyListeners();
  }

  @override
  void dispose() {
    _epoch++;
    _stopFeed();
    uiPreferences.dispose();
    logRevision.dispose();
    _explorerRevision.dispose();
    viewSuspended.dispose();
    _api?.close();
    _api = null;
    super.dispose();
  }

  // An invalid transport payload is not an empty list. Retain the last good
  // rows and wait for the authenticated stream to resynchronize.
  static List<Json> _snapshot(Json response, String key) {
    final value = response[key];
    if (response.containsKey(key) && value == null) return [];
    if (value is! List ||
        value.any(
          (row) =>
              row is! Json ||
              (key == 'instances'
                  ? row['index'] is! int
                  : row['id'] is! String || row['state'] is! String),
        )) {
      throw Problem.local(
        key == 'instances'
            ? ManagerFault.invalidInstanceList
            : ManagerFault.invalidJsonResponse,
      );
    }
    return rows(value);
  }

  Future<void> connect(String path, {bool launch = true}) =>
      _connect(() => Session.open(path, launch: launch));

  Future<void> connectSession(Future<Session> Function() open) =>
      _connect(open);

  /// Relaunches and reconnects to the last connected installation root after
  /// a session timeout or manual manager exit.
  Future<void> reconnectCurrent({bool launch = true}) async {
    final target = _connectedRoot;
    if (target == null || target.isEmpty) {
      throw const Problem.local(ManagerFault.connectFirst);
    }
    await connect(target, launch: launch);
  }

  Future<void> _connect(Future<Session> Function() open) async {
    disconnect();
    final epoch = _epoch;
    connecting = true;
    notifyListeners();
    Backend? b;
    try {
      final session = await open();
      b = _openBackend(session);
      final header = await b.handshake();
      final list = await b.get('/instances');
      final task = await b.get('/jobs');
      if (epoch != _epoch) {
        b.close();
        return;
      }
      final initialInstances = _snapshot(list, 'instances');
      final initialJobs = _snapshot(task, 'jobs');
      _api = b;
      _connectedRoot = session.root;
      await refreshUiPreferences();
      if (epoch != _epoch || _api != b) return;
      info = header;
      instances = initialInstances;
      jobs = JobLedger.merge([], initialJobs, JobSource.snapshot);
      final abort = _abortFeed = Completer<void>();
      unawaited(_stream(b, epoch, abort.future));
    } catch (e) {
      b?.close();
      if (epoch == _epoch) issue = e;
      rethrow;
    } finally {
      if (epoch == _epoch) {
        connecting = false;
        notifyListeners();
      }
    }
  }

  Future<void> refresh() => _refresh();

  Future<void> _refresh({bool publish = true}) async {
    final b = api;
    final ls = ++_listSeq, js = ++_jobsSeq;
    final result = await Future.wait([b.get('/instances'), b.get('/jobs')]);
    if (b != _api) return;
    final incoming = ls == _listSeq ? _snapshot(result[0], 'instances') : null;
    final history = js == _jobsSeq ? _snapshot(result[1], 'jobs') : null;
    var changed = false;
    if (incoming != null && !_sameJson(instances, incoming)) {
      instances = incoming;
      changed = true;
    }
    if (history != null) {
      final merged = JobLedger.merge(jobs, history, JobSource.snapshot);
      if (!_sameJson(jobs, merged)) {
        jobs = merged;
        changed = true;
      }
    }
    if (changed && publish && !_viewSuspended) notifyListeners();
  }

  /// Observe an accepted job on this session. Leaving the page abandons only
  /// the wait, never the server's job. A terminal event may precede HTTP 202.
  Future<JobSnapshot> waitForJob(
    JobSnapshot task, {
    required Future<void> cancel,
    Duration timeout = const Duration(minutes: 15),
  }) async {
    final epoch = _epoch;
    final owner = sessionKey;
    final done = Completer<JobSnapshot>();
    void stop() {
      if (!done.isCompleted) {
        done.completeError(
          const Problem.local(ManagerFault.instanceTargetChanged),
        );
      }
    }

    void update() {
      if (done.isCompleted) return;
      if (epoch != _epoch ||
          !identical(owner, sessionKey) ||
          !live ||
          expired) {
        return stop();
      }
      final row = jobs.where((j) => j['id'] == task.id).firstOrNull;
      final latest = row == null ? task : JobSnapshot(row);
      if (latest.kind != task.kind || latest.instance != task.instance) {
        return stop();
      }
      if (!latest.active) done.complete(latest);
    }

    final cancellation = cancel.asStream().listen((_) => stop());
    addListener(update);
    try {
      update();
      return await done.future.timeout(timeout);
    } finally {
      removeListener(update);
      await cancellation.cancel();
    }
  }

  JobSnapshot saveJob(Json job, {JobSource source = JobSource.acceptance}) {
    if (source == JobSource.event) {
      final slot = JobLedger.progressSlot(jobs, job);
      if (slot >= 0) {
        if (_sameJson(jobs[slot], job)) return JobSnapshot(jobs[slot]);
        _jobsSeq++;
        jobs = List<Json>.of(jobs)..[slot] = job;
        if (!_viewSuspended) {
          notifyListeners(
            explorer: !const {
              'components',
              'update',
              'playstore-import',
              'ksu-import',
              'framegen-fetch',
            }.contains(job['kind']),
          );
        }
        return JobSnapshot(job);
      }
    }
    final next = JobLedger.merge(jobs, [job], source);
    final effective = JobSnapshot(
      next.where((row) => row['id'] == job['id']).firstOrNull ?? job,
    );
    if (_sameJson(next, jobs)) return effective;
    _jobsSeq++;
    jobs = next;
    if (!_viewSuspended) notifyListeners();
    return effective;
  }

  // API v1 step 4: only discover the existing root. A user may have
  // deliberately stopped the manager, so launching it always needs a click.
  Future<Backend?> _rediscoverBackend(
    int epoch,
    Future<void> abort,
    DateTime deadline,
    Duration delay,
  ) async {
    final target = _connectedRoot;
    if (target == null || target.isEmpty) return null;
    while (epoch == _epoch) {
      final remaining = deadline.difference(DateTime.now());
      if (remaining <= Duration.zero) break;
      final wait = remaining < delay ? remaining : delay;
      await abort.timeout(wait, onTimeout: () {});
      if (epoch != _epoch || !DateTime.now().isBefore(deadline)) break;
      delay = _reconnectPollInterval;
      try {
        final session = await _reopenSession(target);
        if (epoch != _epoch) return null;
        if (session == null || !Session.sameRoot(target, session.root)) {
          continue;
        }
        final candidate = _openBackend(session);
        try {
          final header = await candidate.handshake();
          if (epoch != _epoch) {
            candidate.close();
            return null;
          }
          _api?.close();
          _api = candidate;
          info = header;
          return candidate;
        } catch (_) {
          candidate.close();
        }
      } catch (_) {
        // The state file may not be ready during an update handoff.
      }
    }
    return null;
  }

  void _connectionLost() {
    if (issue != null) return;
    live = false;
    issue = const Problem.local(ManagerFault.reconnecting);
    if (!_viewSuspended) notifyListeners();
  }

  Future<void> _stream(Backend active, int epoch, Future<void> abort) async {
    DateTime? deadline;
    var delay = _reconnectPollInterval;
    while (epoch == _epoch) {
      final backend = active;
      // A rejected ordinary request must also interrupt a healthy SSE stream.
      // Only this loop rediscovers the session, even for concurrent failures.
      final invalidated = backend.invalidated.then((_) {
        if (epoch == _epoch && backend == _api) _connectionLost();
      });
      try {
        events:
        await for (final e in backend.events(
          abort: Future.any([abort, invalidated]),
        )) {
          if (epoch != _epoch) return;
          if (backend.sessionLost) break;
          switch (e.name) {
            case 'connected':
              // Re-enable writes only after the new feed and snapshots agree.
              await Future.wait([
                _refresh(publish: false),
                refreshUiPreferences(),
              ]);
              if (epoch != _epoch) return;
              if (backend.sessionLost) break events;
              deadline = null;
              delay = _reconnectPollInterval;
              live = true;
              expired = false;
              issue = null;
            case 'instances':
              _listSeq++;
              final incoming = _snapshot(e.data, 'instances');
              if (_sameJson(instances, incoming)) continue;
              instances = incoming;
            case 'job':
              saveJob(e.data, source: JobSource.event);
              continue;
            case 'log':
              _addLog(e.data);
              continue;
            case 'proxy':
              if (_sameJson(proxy, e.data)) continue;
              proxy = e.data;
              if (!_viewSuspended) notifyListeners(explorer: false);
              continue;
            case 'update':
              final next = readUpdateStatus(e.data);
              if (update == next) continue;
              update = next;
              if (!_viewSuspended) notifyListeners(explorer: false);
              continue;
            case 'ping':
              continue;
            default:
              continue;
          }
          if (!_viewSuspended) notifyListeners();
        }
      } catch (_) {
        // An error and a clean EOF both require a fresh state-file lookup.
      }
      if (epoch != _epoch) return;
      _connectionLost();
      // A successful /info alone is not a recovery. Repeated /events
      // rejections share the deadline and back off up to 20 seconds.
      deadline ??= DateTime.now().add(_reconnectTimeout);
      final next = await _rediscoverBackend(epoch, abort, deadline, delay);
      if (epoch != _epoch) return;
      if (next == null) {
        _abortFeed = null;
        expired = true;
        issue = const Problem.local(ManagerFault.sessionExpired);
        if (!_viewSuspended) notifyListeners();
        return;
      }
      active = next;
      delay = Duration(milliseconds: min(delay.inMilliseconds * 2, 20000));
    }
  }
}
