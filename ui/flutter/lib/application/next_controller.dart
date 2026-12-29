import 'dart:async';

import 'package:flutter/foundation.dart';

import '../domain/next_games.dart';
import '../domain/next_workspace.dart';
import '../domain/values.dart';
import '../transport/next_cli.dart';
import 'next_session.dart';

/// Single owner of a workspace. In-flight reads can finish after a selection,
/// but cannot replace the result of a newer connection, operation or refresh.
final class NextController extends ChangeNotifier {
  NextController(this.host);
  final NextHost host;
  NextSession? _session;
  String theme = 'auto', language = 'auto';

  Future<void> appearance({String? mode, String? locale}) async {
    theme = mode ?? theme;
    language = locale ?? language;
    _emit();
    if (_session != null && !busy) {
      final active = _session;
      try {
        await _persist(_games);
      } catch (e) {
        if (active != _session) return;
        _fail(e);
        _emit();
      }
    }
  }

  NextInventory? inventory;
  String? get version => _session?.version;
  bool get windows => _session?.windows ?? false;
  bool get newPackage => _session?.newPackage ?? false;
  List<GameShortcut> _games = [];
  List<GameShortcut> games(NextInstance item) =>
      _games.where((g) => g.belongsTo(item)).toList();
  bool get hasStale =>
      inventory != null && _games.any((g) => g.staleIn(inventory!));
  int? selected;
  NextInstance? get current => inventory?.instances[selected];
  int? affected;
  NextOperation? operation;
  NextError? error;
  NextNotice? notice;
  MaaConnection? connection;
  ({BootId boot, Uint8List bytes})? preview;
  Json? report, usage;
  bool _connecting = false, _refreshing = false, _closed = false;
  bool get busy => _connecting || operation != null;
  bool get refreshing => _refreshing;
  int _epoch = 0, _selection = 0;

  @override
  void dispose() {
    _closed = true;
    _epoch++;
    super.dispose();
  }

  void _emit() {
    if (!_closed) notifyListeners();
  }

  void _fail(Object e) {
    error = e is NextError ? e : NextError.failed;
    notice = null;
  }

  void dismiss() {
    error = null;
    notice = null;
    _emit();
  }

  void _clearDetails() {
    _selection++;
    preview = null;
    connection = null;
  }

  void select(int? index) {
    if (index == selected ||
        index != null && inventory?.instances[index] == null) {
      return;
    }
    _clearDetails();
    selected = index;
    _emit();
  }

  void _adopt(NextInventory fresh, {int? focus}) {
    final previous = current?.boot;
    final old = inventory;
    inventory = fresh;
    if (focus != null) selected = focus;
    if (!fresh.instances.containsKey(selected)) {
      selected = fresh.instances.keys.firstOrNull;
    }
    if (previous != current?.boot || current?.online != true) _clearDetails();
    if (old == null ||
        old.plan.entries.any((e) => fresh.plan[e.key] != e.value)) {
      connection = null;
    }
  }

  Future<void> restore() async {
    if (busy) return;
    _connecting = true;
    _emit();
    try {
      final saved = await host.request('preferences');
      if (const ['light', 'dark'].contains(saved['theme'])) {
        theme = saved['theme'] as String;
      }
      if (const ['zh-CN', 'en'].contains(saved['language'])) {
        language = saved['language'] as String;
      }
      _games = rows(
        saved['games'],
      ).map(GameShortcut.parse).whereType<GameShortcut>().toList();
      final path = saved['path'], id = saved['id'];
      if (path is String && id is String) await _connect(path, id);
    } catch (e) {
      _fail(e);
    } finally {
      _connecting = false;
      _emit();
    }
  }

  Future<void> choose() async {
    if (busy) return;
    _connecting = true;
    _emit();
    try {
      final chosen = await host.request('chooseWorkspace');
      if (chosen['path'] case final String path) await _connect(path, null);
    } catch (e) {
      _fail(e);
    } finally {
      _connecting = false;
      _emit();
    }
  }

  Future<void> _connect(String path, String? expected) async {
    final epoch = ++_epoch;
    final session = await NextSession.connect(host, path, expectedId: expected);
    final fresh = await session.list();
    if (_epoch != epoch) return;
    _session = session;
    _clearDetails();
    selected = null;
    report = usage = null;
    error = null;
    notice = null;
    _adopt(fresh);
    if (expected == null) await _persist(_games);
  }

  Future<void> refresh({bool manual = false}) async {
    final session = _session;
    if (session == null || _refreshing || busy) return;
    final epoch = _epoch;
    _refreshing = true;
    if (manual) dismiss();
    try {
      final fresh = await session.list();
      if (epoch == _epoch) _adopt(fresh);
    } catch (e) {
      if (epoch == _epoch) {
        _clearDetails();
        _fail(e);
      }
    } finally {
      _refreshing = false;
      _emit();
    }
  }

  Future<void> _save(List<GameShortcut> next) async {
    await _persist(next);
    _games = next;
  }

  Future<void> _persist(List<GameShortcut> next) async {
    final root = _session!.root;
    await host.request('save', {
      'path': root.path,
      'id': root.id,
      'theme': theme,
      'language': language,
      'games': [for (final game in next) game.toJson()],
    });
  }

  Future<void> forget({GameShortcut? game}) async {
    if (busy || inventory == null) return;
    _epoch++;
    _connecting = true;
    _emit();
    try {
      final fresh = await _session!.list();
      _adopt(fresh);
      await _save(
        _games
            .where((g) => game == null ? !g.staleIn(fresh) : !g.sameAs(game))
            .toList(),
      );
      error = null;
      notice = NextNotice.cleaned;
    } catch (e) {
      _fail(e);
    } finally {
      _connecting = false;
      _emit();
    }
  }

  Future<void> _perform(
    NextOperation op,
    NextInstance? item,
    Future<void> Function(NextSession session) work,
  ) async {
    final session = _session;
    if (session == null || busy || _closed) return;
    operation = op;
    affected = item?.index;
    if (op == NextOperation.stop && item?.index == selected) _clearDetails();
    final epoch = ++_epoch;
    dismiss();
    try {
      await work(session);
      if (_epoch == epoch) notice ??= NextNotice.done;
    } catch (e) {
      _fail(e);
    } finally {
      if (_epoch == epoch) {
        try {
          _adopt(await session.list());
        } catch (e) {
          _clearDetails();
          if (error == null) _fail(e);
        }
      }
      operation = null;
      affected = null;
      _emit();
    }
  }

  Future<void> power(NextInstance item, NextOperation op) =>
      _perform(op, item, (s) async {
        notice = await s.power(item, op);
      });

  Future<void> configure(NextInstance? item, NextProfile profile) => _perform(
    item == null ? NextOperation.create : NextOperation.edit,
    item,
    (s) async {
      final result = await s.configure(item, profile);
      if (result.nextBoot) notice = NextNotice.nextBoot;
      _adopt(await s.list(), focus: result.index);
    },
  );

  Future<void> play(NextInstance item, GameRequest request) =>
      _perform(NextOperation.game, item, (s) async {
        final result = await s.launch(item, request);
        final shortcut = result.shortcut;
        notice = result.notice;
        await _save([shortcut, ..._games.where((g) => !g.sameAs(shortcut))]);
      });

  Future<void> install(NextInstance item, String path) =>
      _perform(NextOperation.install, item, (s) => s.replaceApk(item, path));

  Future<void> inspect() => _perform(NextOperation.check, null, (s) async {
    report = usage = null;
    report = await host.run(s.root, ['check']);
    usage = await host.run(s.root, ['usage']);
    if (report!['ready'] != true) throw NextError.notReady;
    notice = NextNotice.ready;
  });

  void closePreview() {
    preview = null;
    _emit();
  }

  Future<void> capture(NextInstance item) {
    final selection = _selection;
    return _perform(NextOperation.screen, item, (s) async {
      final bytes = await s.screen(item);
      if (selection == _selection && current?.boot == item.boot) {
        preview = (boot: item.boot, bytes: bytes);
      }
    });
  }

  Future<void> exportMaa(NextInstance item) async {
    if (busy || item.boot != current?.boot || !item.online) return;
    final selection = _selection;
    final epoch = _epoch;
    bool currentTarget() =>
        !_closed && selection == _selection && item.boot == current?.boot;
    connection = null;
    _emit();
    try {
      final chosen = await host.request('chooseExport');
      if (!currentTarget() ||
          busy ||
          _epoch != epoch ||
          chosen['path'] is! String) {
        return;
      }
      await _perform(NextOperation.export, item, (s) async {
        final result = await s.exportMaa(
          item,
          chosen['path'] as String,
          current: currentTarget,
        );
        if (currentTarget()) connection = result;
      });
    } catch (e) {
      if (currentTarget()) {
        _fail(e);
        _emit();
      }
    }
  }

  Future<List<PlayCoverGame>> discover() async {
    final result = await host.request('playCover');
    return PlayCoverGame.detected(
      (result['bundles'] as List? ?? []).whereType<String>(),
    );
  }

  Future<String?> chooseApk() async {
    try {
      return (await host.request('chooseApk'))['path'] as String?;
    } catch (e) {
      _fail(e);
      _emit();
      return null;
    }
  }

  Future<void> website(PlayCoverGame game) async {
    try {
      await host.request('website', {'url': game.website});
    } catch (e) {
      _fail(e);
      _emit();
    }
  }
}
