import 'package:flutter/foundation.dart';

import '../../../domain/values.dart';
import '../../../l10n/generated/app_localizations.dart';
import 'classic_boot_gate.dart';
import 'classic_card_look.dart';
import 'classic_edits.dart';
import 'classic_engine_caps.dart';
import 'classic_format.dart';
import 'classic_levels.dart';
import 'classic_notices.dart';
import 'classic_store.dart';

class ClassicBatchPlan {
  const ClassicBatchPlan({
    required this.text,
    required this.later,
  });

  final String text;
  final String later;
}

class ClassicBatchResult {
  const ClassicBatchResult({
    required this.ok,
    required this.tone,
    required this.title,
    required this.text,
    required this.restartCandidates,
    this.ms = 0,
  });

  final bool ok;
  final String tone; // ok | err
  final String title;
  final String text;
  final List<int> restartCandidates;
  final int ms;
}

/// Exact 1:1 port of `internal/ui/web/js/batch.js`.
class ClassicBatchController extends ChangeNotifier {
  ClassicBatchController({
    required this.store,
    required this.edits,
    required this.cardLook,
    required this.notices,
  });

  final ClassicStore store;
  final ClassicEditsStore edits;
  final ClassicCardLook cardLook;
  final ClassicNotices notices;

  static const List<String> keys = [
    'memory_mb',
    'cpu',
    'fps',
    'resolution',
    'dpi',
    'orientation',
    'sound',
    'app_keepalive',
    'smart_memory_optimization',
  ];

  bool pickingOn = false;
  final Set<int> pickedNumbers = {};

  Map<String, Object?> _values = {};
  bool _saving = false;

  bool get isSavingAll => _saving;

  void setPickingOn(bool on) {
    if (pickingOn == on) return;
    pickingOn = on;
    notifyListeners();
  }

  void setPicked(int index, bool on) {
    final changed = on
        ? pickedNumbers.add(index)
        : pickedNumbers.remove(index);
    if (changed) notifyListeners();
  }

  void togglePick(int index) {
    if (pickedNumbers.contains(index)) {
      pickedNumbers.remove(index);
    } else {
      pickedNumbers.add(index);
    }
    notifyListeners();
  }

  void clearSelection() {
    if (pickedNumbers.isEmpty) return;
    pickedNumbers.clear();
    notifyListeners();
  }

  List<Json> pickedNow() => [
        for (final x in store.instances)
          if (pickedNumbers.contains(x['index'])) x,
      ];

  List<Json> settable() => [
        for (final x in pickedNow())
          if (cardLook.hasSettings(x, store) &&
              ClassicEngineCaps.can(x, 'change'))
            x,
      ];

  static bool fits(Json inst, String key) {
    if (key == 'app_keepalive') {
      return ClassicEngineCaps.can(inst, 'appKeepalive');
    }
    if (key != 'smart_memory_optimization') return true;
    return inst['engine'] == 'next' &&
        ClassicEngineCaps.engineCapsOf(inst)?['smart_memory_optimization'] ==
            true;
  }

  Object? _wanted(Json inst, String key) {
    if (_values.containsKey(key)) return _values[key];
    if (key == 'dpi' &&
        _values.containsKey('resolution') &&
        _values['resolution'] != ClassicEditsStore.saved(inst, 'resolution')) {
      return ClassicEditsStore.dpiOf[_values['resolution']];
    }
    return ClassicEditsStore.saved(inst, key);
  }

  bool _differs(Json inst, String key) {
    if (!fits(inst, key)) return false;
    if (key == 'dpi' && _values.containsKey('dpi')) {
      return ClassicEditsStore.changesDpi(inst, _values['dpi']);
    }
    return _wanted(inst, key) != ClassicEditsStore.saved(inst, key);
  }

  Object? common(List<Json> list, String key) {
    final all = [
      for (final x in list)
        if (fits(x, key)) _wanted(x, key),
    ];
    if (all.isEmpty) return null;
    final first = all.first;
    return all.every((v) => v == first) ? first : null;
  }

  List<String> changedKeys([List<Json>? list]) {
    final target = list ?? settable();
    return [
      for (final key in keys)
        if (target.any((x) => _differs(x, key))) key,
    ];
  }

  bool isTouched(String key) => _values.containsKey(key);

  bool _suits(Json inst, String key) =>
      ClassicLevels.allows(inst, key, _wanted(inst, key));

  List<String> lostKeys([List<Json>? list]) {
    final target = list ?? settable();
    return [
      for (final key in keys)
        if (_values.containsKey(key) &&
            target.any((x) => _differs(x, key) && !_suits(x, key)))
          key,
    ];
  }

  void _prune(String key) {
    if (_values.containsKey(key) &&
        !settable().any((x) => _differs(x, key))) {
      _values = Map<String, Object?>.from(_values)..remove(key);
    }
  }

  void setAll(String key, Object? value) {
    if (_saving) return;
    final hadRes = _values.containsKey('resolution');
    _values = Map<String, Object?>.from(_values)..[key] = value;
    if (key == 'resolution') _values.remove('dpi');
    if (!(key == 'dpi' && hadRes)) _prune(key);
    notifyListeners();
  }

  void undo(String key) {
    if (_saving) return;
    _values = Map<String, Object?>.from(_values)..remove(key);
    if (key == 'resolution') _prune('dpi');
    notifyListeners();
  }

  void forgetAll() {
    if (_saving) return;
    if (_values.isEmpty) return;
    _values = {};
    notifyListeners();
  }

  Json _patchOf(Json inst) {
    final body = <String, dynamic>{};
    for (final key in keys) {
      if (_differs(inst, key) && _suits(inst, key)) {
        body[key] = _wanted(inst, key);
      }
    }
    if (body.containsKey('resolution')) {
      body['dpi'] = _wanted(inst, 'dpi');
    }
    return body;
  }

  List<(Json, Json)> _affected(List<Json> list) => [
        for (final inst in list)
          if (_patchOf(inst) case final body when body.isNotEmpty) (inst, body),
      ];

  String _sayChange(AppLocalizations l10n, String key, Object? v) {
    final onOff = (v == true) ? l10n.clValOn : l10n.clValOff;
    return switch (key) {
      'memory_mb' => l10n.clBatchMem(ClassicFormat.fmtMem(v as num?, '')),
      'cpu' => l10n.clBatchCpu(v as int),
      'fps' => l10n.clBatchFps(v as int),
      'resolution' => l10n.clBatchRes(v as int),
      'dpi' => l10n.clBatchDpi(v as int),
      'orientation' => v == 'portrait' ? l10n.clSetPort : l10n.clSetLand,
      'sound' =>
        '${l10n.clSetSnd}${ClassicFormat.colon(l10n)}${v == 'always' ? l10n.clSetSndOn : v == 'window' ? l10n.clSetSndWin : l10n.clSetSndOff}',
      'app_keepalive' =>
        '${l10n.clSetKeep}${ClassicFormat.colon(l10n)}$onOff',
      'smart_memory_optimization' =>
        '${l10n.clSetSmart}${ClassicFormat.colon(l10n)}$onOff',
      _ => '',
    };
  }

  ClassicBatchPlan plan(AppLocalizations l10n, [List<Json>? list]) {
    final target = list ?? settable();
    final todo = _affected(target);
    final said = <String>[];
    for (final key in changedKeys(target)) {
      final values = <Object?>{
        for (final (_, body) in todo)
          if (body.containsKey(key)) body[key],
      };
      if (values.length == 1) {
        final s = _sayChange(l10n, key, values.first);
        if (s.isNotEmpty) said.add(s);
      }
    }
    final onCount = todo
        .where(
          (pair) =>
              pair.$1['running'] == true &&
              pair.$2.keys.any((k) => k != 'smart_memory_optimization'),
        )
        .length;
    return ClassicBatchPlan(
      text: todo.isNotEmpty
          ? l10n.clBatchSum(todo.length, said.join(ClassicFormat.comma(l10n)))
          : '',
      later: onCount > 0 ? l10n.clBatchLater(onCount) : '',
    );
  }

  bool canRestart(int i) {
    final inst = store.instanceByIndex(i);
    if (inst == null || inst['running'] != true) return false;
    if (!ClassicEngineCaps.can(inst, 'boot')) return false;
    if (ClassicBootGate.bootGate(inst, check: store.check, list: store.list) !=
        null) {
      return false;
    }
    return !(inst['bridge_recovery'] == true && inst['bridge_retry'] != true);
  }

  Future<ClassicBatchResult> saveAll(AppLocalizations l10n) async {
    final todo = _affected(settable());
    if (_saving || lostKeys().isNotEmpty) {
      return const ClassicBatchResult(
        ok: false,
        tone: 'err',
        title: '',
        text: '',
        restartCandidates: [],
      );
    }
    if (todo.isEmpty) {
      return const ClassicBatchResult(
        ok: true,
        tone: 'ok',
        title: '',
        text: '',
        restartCandidates: [],
      );
    }
    _saving = true;
    notifyListeners();
    final results = await Future.wait([
      for (final (inst, body) in todo)
        edits
            .patch(inst['index'] as int, body)
            .then<({Json inst, Json? r, Object? error})>(
              (r) => (inst: inst, r: r, error: null),
            )
            .catchError(
              (Object e) => (inst: inst, r: null, error: e),
            ),
    ]);
    _saving = false;

    final bad = results.where((x) => x.error != null).toList();
    final good = results.where((x) => x.r != null).toList();
    final later = good
        .where((x) => x.r!['applies_next_boot'] == true)
        .map((x) => x.inst['index'] as int)
        .toList();
    final names = [for (final x in bad) ClassicFormat.label(x.inst)];
    if (bad.isEmpty) _values = {};
    notifyListeners();

    final done = good.isEmpty
        ? ''
        : (later.isNotEmpty
            ? l10n.clBatchDoneOn(good.length, later.length)
            : l10n.clBatchDone(good.length));
    final again = later.where(canRestart).toList();
    final lines = <String>[
      for (var k = 0; k < bad.length; k++)
        '${names[k]}${ClassicFormat.colon(l10n)}${bad[k].error}',
      for (final x in good)
        if (x.r!['warnings'] is List)
          for (final w in (x.r!['warnings'] as List).whereType<String>())
            '${ClassicFormat.label(x.inst)}${ClassicFormat.colon(l10n)}$w',
    ];

    if (bad.isNotEmpty) {
      return ClassicBatchResult(
        ok: false,
        tone: 'err',
        title: names.length > 1
            ? l10n.clBatchFailedMany(names.length)
            : l10n.clBatchFailedOne(names.first),
        text: [...lines, if (done.isNotEmpty) done].join('\n'),
        restartCandidates: again,
      );
    }
    return ClassicBatchResult(
      ok: true,
      tone: 'ok',
      title: done,
      text: lines.join('\n'),
      restartCandidates: again,
      ms: again.isNotEmpty ? 9000 : 0,
    );
  }

  void askRestart(
    AppLocalizations l10n,
    List<int> list, {
    required void Function(int index) onRestart,
  }) {
    List<int> left() => list.where(canRestart).toList();
    final current = left();
    if (current.isEmpty) return;
    notices.askOnLine(
      ClassicQuestionOnLine(
        title: l10n.clBatchAsk(current.length),
        word: l10n.clBatchAskSave,
        text: l10n.clBatchAskTime,
        yes: l10n.clBatchYes,
        valid: () => left().isNotEmpty,
        run: () {
          for (final i in left()) {
            onRestart(i);
          }
        },
      ),
    );
  }
}
