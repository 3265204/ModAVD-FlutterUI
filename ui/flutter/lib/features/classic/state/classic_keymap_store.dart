import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../../../backend.dart';
import 'classic_store.dart';

/// Exact 1:1 port of `internal/ui/web/js/keymap.js`.
class ClassicKeymapStore extends ChangeNotifier {
  ClassicKeymapStore(this.store) {
    store.addListener(_pruneGone);
  }

  final ClassicStore store;

  static const int most = 128;
  static const int maxFileBytes = 8 * 1024 * 1024;

  final Map<int, ClassicKeymapInstance> _known = {};
  bool _disposed = false;

  void _notifyChanged() {
    if (!_disposed) notifyListeners();
  }

  void _pruneGone() {
    if (store.list == null) return;
    _known.removeWhere((k, instance) {
      if (store.instanceByIndex(k) != null) return false;
      instance._stopFollowing();
      return true;
    });
  }

  ClassicKeymapInstance keymapOf(int i) =>
      _known.putIfAbsent(i, () => ClassicKeymapInstance(this, i));

  static bool same(Object? a, Object? b) => jsonEncode(a) == jsonEncode(b);

  static Json? byId(List<Json>? list, String? id) {
    if (list == null || id == null || id.isEmpty) return null;
    for (final x in list) {
      if (x['id'] == id) return x;
    }
    return null;
  }

  static Json? inUse(Json? doc) {
    if (doc == null || doc['enabled'] != true) return null;
    return byId(rows(doc['profiles']), val(doc['activeProfileId']));
  }

  static bool usesBack(Json? profile) =>
      rows(profile?['bindings']).any(
        (b) =>
            obj(b['action'])['type'] == 'guestKey' &&
            obj(b['action'])['key'] == 'ESCAPE',
      );

  static bool usesCursorSwipe(Json? profile) =>
      rows(profile?['bindings']).any(
        (b) => obj(b['action'])['type'] == 'swipeToCursor',
      );

  static bool needsLiveSelection(Json? profile) =>
      usesBack(profile) || usesCursorSwipe(profile);

  static bool needsMacroControls(Json? doc) {
    for (final m in rows(doc?['macros'])) {
      if (m['loopIntervalMs'] != null || m['reentry'] == 'restart') return true;
      for (final phase in ['onPress', 'onRelease']) {
        if (rows(m[phase]).any((step) => step['op'] == 'systemKey')) return true;
      }
    }
    return rows(doc?['profiles']).any((p) => rows(p['bindings']).any(
      (b) => obj(b['action'])['type'] == 'macroRef' &&
          obj(b['trigger'])['type'] == 'modifier',
    ));
  }

  static bool usesMacros(Json? profile) =>
      rows(profile?['bindings']).any(
        (b) => obj(b['action'])['type'] == 'macroRef',
      );

  static List<Json> usersOf(Json doc, Json macro) {
    final mid = val(macro['id']);
    return [
      for (final p in rows(doc['profiles']))
        if (rows(p['bindings']).any((b) => obj(b['action'])['macroId'] == mid))
          p,
    ];
  }

  static ({int width, int height, int rotation}) reference(Json? config) {
    final c = config ?? const <String, dynamic>{};
    final w = c['width'] is int ? c['width'] as int : 0;
    final h = c['height'] is int ? c['height'] as int : 0;
    final portrait = c['orientation'] == 'portrait';
    if (portrait == (h > w)) {
      return (width: w, height: h, rotation: 0);
    }
    return (width: h, height: w, rotation: portrait ? 90 : 270);
  }

  static bool misfit(Json? profile, Json? config) {
    final v = profile?['viewport'];
    if (v is! Json) return false;
    final vw = v['width'] is num ? (v['width'] as num).toInt() : 0;
    final vh = v['height'] is num ? (v['height'] as num).toInt() : 0;
    final vRot = v['rotation'] is num ? (v['rotation'] as num).toInt() : 0;
    final screen = reference(config);
    if (screen.width <= 0 || screen.height <= 0) return false;
    if (vRot != screen.rotation) return true;
    final diff = (vw * screen.height - vh * screen.width).abs();
    return diff > (vw > vh ? vw : vh);
  }

  static String freeName(String name, [List<Json> list = const []]) {
    final taken = {for (final x in list) val(x['name']).toLowerCase()};
    if (!taken.contains(name.toLowerCase())) return name;
    for (var n = 2;; n++) {
      final tail = ' $n';
      final runes = name.runes.toList();
      final maxLen = (128 - tail.length).clamp(0, runes.length);
      final next = String.fromCharCodes(runes.take(maxLen)) + tail;
      if (!taken.contains(next.toLowerCase())) return next;
    }
  }

  static String _contentSignature(Json profile, List<Json> macros) =>
      jsonEncode([
        profile['viewport'],
        [
          for (final b in rows(profile['bindings']))
            [
              b['trigger'],
              if (obj(b['action'])['type'] == 'macroRef' &&
                  byId(macros, val(obj(b['action'])['macroId'])) != null)
                {
                  ...byId(macros, val(obj(b['action'])['macroId']))!,
                  'id': '',
                  'name': '',
                }
              else
                b['action'],
            ],
        ],
      ]);

  static bool isThere(Json doc, Json profile, List<Json> macros) {
    if (rows(profile['bindings']).isEmpty) return false;
    final sig = _contentSignature(profile, macros);
    final docMacros = rows(doc['macros']);
    return rows(doc['profiles'])
        .any((p) => _contentSignature(p, docMacros) == sig);
  }

  static Json? Function(Json) useScheme(String? id, {bool next = false}) =>
      (doc) {
        final profiles = rows(doc['profiles']);
        if (id != null && id.isNotEmpty && byId(profiles, id) == null) {
          return null;
        }
        final active = byId(profiles, val(doc['activeProfileId']));
        final keep = (next && needsLiveSelection(active))
            ? ''
            : val(doc['activeProfileId']);
        return {
          ...doc,
          'enabled': id != null && id.isNotEmpty,
          'activeProfileId': (id != null && id.isNotEmpty) ? id : keep,
        };
      };

  static Json? Function(Json) useAgain(Json before, Json after) => (doc) {
        if (doc['enabled'] != after['enabled'] ||
            doc['activeProfileId'] != after['activeProfileId']) {
          return null;
        }
        return {
          ...doc,
          'enabled': before['enabled'],
          'activeProfileId': before['activeProfileId'],
        };
      };

  static ({List<Json> profiles, List<Json> macros}) addedTo(
    Json before,
    Json after,
  ) {
    final beforeProfiles = rows(before['profiles']);
    final beforeMacros = rows(before['macros']);
    return (
      profiles: [
        for (final p in rows(after['profiles']))
          if (byId(beforeProfiles, val(p['id'])) == null) p,
      ],
      macros: [
        for (final m in rows(after['macros']))
          if (byId(beforeMacros, val(m['id'])) == null) m,
      ],
    );
  }

  static Json? Function(Json) without(
    List<Json> profiles,
    List<Json> macros,
  ) =>
      (doc) {
        final docProfiles = rows(doc['profiles']);
        final docMacros = rows(doc['macros']);
        if (!profiles.every((p) => same(byId(docProfiles, val(p['id'])), p)) ||
            !macros.every((m) => same(byId(docMacros, val(m['id'])), m))) {
          return null;
        }
        if (byId(profiles, val(doc['activeProfileId'])) != null) return null;
        return {
          ...doc,
          'profiles': [
            for (final p in docProfiles)
              if (byId(profiles, val(p['id'])) == null) p,
          ],
          if (doc.containsKey('macros'))
            'macros': [
              for (final m in docMacros)
                if (byId(macros, val(m['id'])) == null) m,
            ],
        };
      };

  static Json? Function(Json) swap(String kind, Json from, Json to) => (doc) {
        final list = rows(doc[kind]);
        final at = list.indexWhere((x) => x['id'] == from['id']);
        if (at < 0 || !same(list[at], from)) return null;
        final next = List<Json>.from(list)..[at] = to;
        return {...doc, kind: next};
      };

  static Future<Future<({Json before, Json after})> Function()> trade(
    ClassicKeymapInstance k,
    String kind,
    Json from,
    Json to,
  ) async {
    final res = await k.write(swap(kind, from, to));
    return () {
      final afterList = rows(res.after[kind]);
      final current = byId(afterList, val(from['id']));
      return k.write(swap(kind, current ?? from, from));
    };
  }

  static String fileName(String name, String kind) {
    final cleaned = name
        .replaceAll(RegExp(r'[<>:"/\\|?*\x00-\x1f]'), '_')
        .runes
        .take(80);
    return '${String.fromCharCodes(cleaned)}.modavd-$kind.json';
  }

  @override
  void dispose() {
    _disposed = true;
    store.removeListener(_pruneGone);
    for (final instance in _known.values) {
      instance._stopFollowing();
    }
    _known.clear();
    super.dispose();
  }
}

class ClassicKeymapInstance {
  ClassicKeymapInstance(this._owner, this.index);

  final ClassicKeymapStore _owner;
  final int index;

  Json? doc;
  Json? caps;
  Object? error;
  int busy = 0;

  int _asked = 0;
  Future<void> _line = Future<void>.value();

  bool get _next =>
      _owner.store.instanceByIndex(index)?['engine'] == 'next';

  bool _has(List<String> features) {
    final c = caps;
    if (c == null || c['protocol'] != 1) return false;
    if (_next && c['source'] != 'live') return false;
    final exec = c['execute'] is List ? c['execute'] as List : const [];
    final edit = c['edit'] is List ? c['edit'] as List : const [];
    return features.every((f) => exec.contains(f) && edit.contains(f));
  }

  bool canBack() {
    if (!_has(const ['guestKey.v1'])) return false;
    final guestKeys = caps?['guestKeys'];
    return guestKeys is List && guestKeys.contains('ESCAPE');
  }

  bool canCursorSwipe() =>
      _next &&
      caps?['runtime'] != null &&
      _has(const ['keymap.v1', 'swipeToCursor.v1']);

  bool canControls() => _next && caps?['runtime'] != null &&
      _has(const ['keymap.v2', 'macro.once.v2', 'macro.controls.v2']);

  bool canWheelAim() => _next && caps?['runtime'] != null &&
      _has(const ['keymap.v1', 'wheelAim.v1']);

  bool canExtendedKeys() => _next && caps?['runtime'] != null &&
      _has(const ['keymap.v1', 'extendedKeys.v1']);

  bool canMacro([bool? release, bool? controls]) {
    if ((controls ?? ClassicKeymapStore.needsMacroControls(doc)) &&
        !canControls()) {
      return false;
    }
    final hasRelease = release ??
        rows(doc?['macros']).any((m) => m['onRelease'] != null);
    return _next &&
        caps?['runtime'] != null &&
        _has([
          'keymap.v2',
          'macro.once.v2',
          if (hasRelease) 'macro.pressRelease.v2',
        ]);
  }

  bool locked(Json profile) =>
      (ClassicKeymapStore.usesBack(profile) && !canBack()) ||
      (ClassicKeymapStore.usesCursorSwipe(profile) && !canCursorSwipe()) ||
      (ClassicKeymapStore.usesMacros(profile) && !canMacro());

  bool get applied {
    final c = caps;
    final d = doc;
    if (c == null || d == null || c['source'] != 'live') return false;
    final run = c['runtime'];
    if (run is! Json) return false;
    if (d['enabled'] != true) return run['state'] != 'active';
    return run['state'] == 'active' &&
        run['appliedRevision'] == d['revision'] &&
        run['activeProfileId'] == d['activeProfileId'];
  }

  void _notify() {
    _owner._notifyChanged();
  }

  Future<void> look({Future<void>? abort}) async {
    final b = _owner.store.api;
    if (b == null) return;
    try {
      caps = await b.getKeymapCapabilities(index);
    } catch (_) {
      caps = null;
    }
    _notify();
  }

  Future<void> read() async {
    final b = _owner.store.api;
    if (b == null) return;
    final mine = ++_asked;
    Json? nextDoc;
    Object? docErr;
    Json? nextCaps;
    await Future.wait([
      b.getKeymap(index).then((v) {
        nextDoc = v;
      }).catchError((Object e) {
        docErr = e;
      }),
      b.getKeymapCapabilities(index).then((v) {
        nextCaps = v;
      }).catchError((_) {}),
    ]);
    if (mine != _asked) return;
    error = docErr;
    if (nextDoc?['profiles'] != null) doc = nextDoc;
    caps = nextCaps;
    _notify();
  }

  Timer? _followTimer;

  void _stopFollowing() {
    _asked++;
    _followTimer?.cancel();
    _followTimer = null;
  }

  Future<void> _follow(int mine, [int attempt = 0]) async {
    const delays = [700, 1500, 3000];
    if (mine != _asked || _owner._disposed) return;
    await look();
    if (mine != _asked || _owner._disposed || caps?['runtime'] == null ||
        applied || attempt >= delays.length) {
      return;
    }
    _followTimer = Timer(Duration(milliseconds: delays[attempt]),
        () => unawaited(_follow(mine, attempt + 1)));
  }

  void adopt(Json nextDoc) {
    doc = nextDoc;
    _stopFollowing();
    unawaited(_follow(_asked));
    _notify();
  }

  static bool _isConflict(Object e) =>
      e is Problem &&
      (e.status == 409 || e.details['reason'] == 'revision_conflict');

  Future<({Json before, Json after})> _turn(
    Future<Json> Function() send, {
    bool again = true,
  }) {
    final mine = _line.then((_) async {
      busy++;
      _notify();
      try {
        var before = doc ?? <String, dynamic>{};
        Json after;
        try {
          after = await send();
        } catch (e) {
          if (!again || !_isConflict(e)) rethrow;
          await read();
          before = doc ?? <String, dynamic>{};
          after = await send();
        }
        adopt(after);
        return (before: before, after: after);
      } finally {
        busy--;
        _notify();
      }
    });
    _line = mine.then((_) {}, onError: (_) {});
    return mine;
  }

  Future<Json> _putDoc(Json nextDoc, {bool upgrade = false}) {
    final b = _owner.store.api!;
    final rev = nextDoc['revision'] as int;
    return b.putKeymap(index, nextDoc, revision: rev, upgrade: upgrade);
  }

  Future<({Json before, Json after})> write(
    Json? Function(Json doc) change, {
    bool upgrade = false,
  }) =>
      _turn(() async {
        final cur = doc;
        if (cur == null) {
          throw Problem.remote('moved', 409, code: 'moved', details: {});
        }
        final next = change(cur);
        if (next == null) {
          throw Problem.remote('moved', 409, code: 'moved', details: {});
        }
        return _putDoc(
          {...next, 'revision': cur['revision']},
          upgrade: upgrade,
        );
      });

  Future<({Json before, Json after})> save(
    Json nextDoc, {
    bool upgrade = false,
  }) =>
      _turn(() => _putDoc(nextDoc, upgrade: upgrade), again: false);

  Future<({Json before, Json after})> importFile({
    required Uint8List bytes,
    bool upgrade = false,
    String? vendor,
    int? rotation,
    String? keyboardLayout,
    int? width,
    int? height,
    String? sourceInstall,
    String? sourceIndex,
    String? sourceFile,
    String? candidateHash,
    String? sourceHash,
    bool allowPartial = false,
    bool Function(Json doc)? still,
  }) =>
      _turn(() {
        final cur = doc!;
        if (still != null && !still(cur)) {
          throw Problem.remote('moved', 409, code: 'moved', details: {});
        }
        return _owner.store.api!.importKeymap(
          index,
          revision: cur['revision'] as int,
          upgrade: upgrade,
          vendor: vendor,
          rotation: rotation,
          keyboardLayout: keyboardLayout,
          width: width,
          height: height,
          sourceInstall: sourceInstall,
          sourceIndex: sourceIndex,
          sourceFile: sourceFile,
          candidateHash: candidateHash,
          sourceHash: sourceHash,
          allowPartial: allowPartial,
          bytes: bytes,
        );
      });

  Future<({Json before, Json after})> replaceProfile({
    required String profileId,
    required Uint8List bytes,
    bool upgrade = false,
    bool Function(Json doc)? still,
  }) =>
      _turn(() {
        final cur = doc!;
        if (still != null && !still(cur)) {
          throw Problem.remote('moved', 409, code: 'moved', details: {});
        }
        return _owner.store.api!.replaceKeymap(
          index,
          profileId: profileId,
          revision: cur['revision'] as int,
          upgrade: upgrade,
          bytes: bytes,
        );
      });

  Future<({Json before, Json after})> undoReplace({
    bool Function(Json doc)? still,
  }) =>
      _turn(() {
        final cur = doc!;
        if (still != null && !still(cur)) {
          throw Problem.remote('moved', 409, code: 'moved', details: {});
        }
        return _owner.store.api!.undoReplaceKeymap(
          index,
          revision: cur['revision'] as int,
        );
      });

  Future<({Json before, Json after})> restoreV1({
    bool disabled = false,
  }) =>
      _turn(() {
        final cur = doc!;
        return _owner.store.api!.restoreKeymapV1(
          index,
          revision: cur['revision'] as int,
          disabled: disabled,
        );
      });

  Future<Uint8List> exported({String? profile, String? macro}) async {
    final b = _owner.store.api!;
    Future<Uint8List> getBytes() => b.exportKeymap(
          index,
          profile: profile,
          macro: macro,
          revision: doc?['revision'] as int?,
        );
    try {
      return await getBytes();
    } on Problem catch (e) {
      if (e.status != 409) rethrow;
      await read();
      return getBytes();
    }
  }
}
