import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../domain/values.dart';
import 'classic_store.dart';

class _AppListState {
  List<Json> apps = const [];
  Object? boot;
  bool old = true;
  bool fresh = false;
  bool asking = false;
  bool reading = false;
  bool bad = false;
  String at = '';
  int nextRetryMs = 0;
  int sent = 0;
  int read = 0;
  final Set<void Function()> waits = {};
}

/// Exact 1:1 port of `internal/ui/web/js/apps.js` plus authenticated
/// `GET /api/app-icons/{hash}` byte cache.
class ClassicAppsStore extends ChangeNotifier {
  ClassicAppsStore(this.store) {
    _appsSub = store.manager.appsChanges.listen(appsChanged);
  }

  final ClassicStore store;
  late final StreamSubscription<int?> _appsSub;

  static const int _retryMs = 30000;
  static const int _maxCachedIcons = 256;

  final Map<int, _AppListState> _lists = {};
  final Map<String, Future<Uint8List?>> _iconRequests = {};
  final Map<String, Uint8List?> _iconCache = {};
  bool _disposed = false;

  _AppListState _listOf(int i) => _lists.putIfAbsent(i, _AppListState.new);

  List<Json> appsOf(int i) => _lists[i]?.apps ?? const [];

  String appsState(int i) {
    final s = _lists[i];
    if (s == null) return 'ing';
    if (s.bad) return 'bad';
    if (s.at.isNotEmpty) return '';
    if (s.asking || s.reading || s.at.isEmpty && s.read == 0 && s.sent == 0) {
      return 'ing';
    }
    return 'none';
  }

  bool _has(int i, String pkg) =>
      appsOf(i).any((x) => x['package'] == pkg);

  String appName(int i, String pkg) {
    for (final x in appsOf(i)) {
      if (x['package'] == pkg) {
        final name = val(x['name']);
        if (name.isNotEmpty) return name;
      }
    }
    return pkg;
  }

  void needApps(Json inst, {int? nowMs}) {
    final i = inst['index'] as int;
    final boot = (inst['status'] == 'online' && val(inst['busy']).isEmpty)
        ? (inst['started_at_ms'] ?? inst['started_at'] ?? '')
        : null;
    final list = _listOf(i);
    final now = nowMs ?? DateTime.now().millisecondsSinceEpoch;
    if (list.asking ||
        now < list.nextRetryMs ||
        !(list.old || (boot != null && boot != list.boot))) {
      return;
    }
    unawaited(_load(i, list, boot));
  }

  Future<void> _load(int i, _AppListState list, Object? boot) async {
    final b = store.api;
    if (b == null || _disposed) return;
    final fresh = list.fresh;
    list.asking = true;
    list.old = false;
    list.fresh = false;
    final n = ++list.sent;
    try {
      final got = await b.getApps(i, fresh: fresh);
      if (_disposed) return;
      list.apps = rows(got['apps']);
      list.at = val(got['at']);
      list.reading = got['reading'] == true;
      list.bad = false;
      if (!list.reading) list.read = n;
      list.nextRetryMs = 0;
      if (boot != null) list.boot = boot;
    } catch (_) {
      list.old = true;
      list.bad = true;
      list.nextRetryMs = DateTime.now().millisecondsSinceEpoch + _retryMs;
    }
    list.asking = false;
    for (final wait in List<void Function()>.from(list.waits)) {
      wait();
    }
    if (list.waits.isNotEmpty && list.old && list.nextRetryMs == 0) {
      await _load(i, list, boot);
      return;
    }
    if (!_disposed) notifyListeners();
  }

  Future<void> appNamed(
    int i,
    String pkg, {
    Duration timeout = const Duration(milliseconds: 5000),
  }) {
    if (_has(i, pkg)) return Future.value();
    final list = _listOf(i);
    final before = list.sent;
    final done = Completer<void>();
    Timer? timer;
    void Function()? look;
    void end() {
      timer?.cancel();
      if (look != null) list.waits.remove(look);
      if (!done.isCompleted) done.complete();
    }

    look = () {
      if (_has(i, pkg) || list.read > before) end();
    };
    timer = Timer(timeout, end);
    list.waits.add(look);
    list.old = true;
    list.nextRetryMs = 0;
    if (!list.asking) unawaited(_load(i, list, null));
    return done.future;
  }

  void appsChanged([int? i]) {
    for (final entry in _lists.entries) {
      if (i != null && i != entry.key) continue;
      entry.value.old = true;
      entry.value.nextRetryMs = 0;
      if (entry.value.waits.isNotEmpty && !entry.value.asking) {
        unawaited(_load(entry.key, entry.value, null));
      }
    }
    if (!_disposed) notifyListeners();
  }

  void readApps(int i) {
    final list = _listOf(i);
    list.old = true;
    list.nextRetryMs = 0;
    list.fresh = true;
    notifyListeners();
  }

  void keepApps(List<int> numbers) {
    _lists.removeWhere((k, _) => !numbers.contains(k));
  }

  List<Json> cardApps(int i) {
    final apps = appsOf(i);
    final chosen = store.chosenApps(i);
    if (chosen == null) {
      return apps.where((x) => x['system'] != true).toList();
    }
    final byPkg = {for (final x in apps) val(x['package']): x};
    return [
      for (final pkg in chosen) ?byPkg[pkg],
    ];
  }

  bool toggleApp(int i, String pkg) {
    final now = store.chosenApps(i) ??
        [for (final x in cardApps(i)) val(x['package'])];
    final on = !now.contains(pkg);
    final next = on
        ? [...now, pkg]
        : now.where((x) => x != pkg).toList();
    store.chooseApps(i, next);
    notifyListeners();
    return on;
  }

  Future<Uint8List?> getIconBytes(String hash) {
    if (hash.isEmpty) return Future.value(null);
    if (_iconCache.containsKey(hash)) return Future.value(_iconCache[hash]);
    return _iconRequests.putIfAbsent(hash, () async {
      final b = store.api;
      if (b == null) return null;
      try {
        final res = await b.getAppIcon(hash);
        final bytes =
            res.statusCode == 200 && res.bytes.isNotEmpty ? res.bytes : null;
        if (_iconCache.length >= _maxCachedIcons) {
          _iconCache.remove(_iconCache.keys.first);
        }
        _iconCache[hash] = bytes;
        return bytes;
      } catch (_) {
        return null;
      } finally {
        _iconRequests.remove(hash);
      }
    });
  }

  static String letterFor(Json app) {
    final name = val(app['name']);
    final pkg = val(app['package']);
    if (name.isNotEmpty && name != pkg) {
      return String.fromCharCode(name.runes.first);
    }
    final lastPart = pkg.split('.').last;
    if (lastPart.isEmpty) return '?';
    return String.fromCharCode(lastPart.runes.first).toUpperCase();
  }

  @override
  void dispose() {
    _disposed = true;
    unawaited(_appsSub.cancel());
    _lists.clear();
    _iconRequests.clear();
    _iconCache.clear();
    super.dispose();
  }
}
