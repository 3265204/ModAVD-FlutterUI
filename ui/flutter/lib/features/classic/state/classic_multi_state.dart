import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../domain/values.dart';
import 'classic_batch.dart';
import 'classic_card_look.dart';
import 'classic_edits.dart';
import 'classic_store.dart';

/// Shared multi-select / batch-action state controller (`internal/ui/web/js/multi.js`).
class ClassicMultiController extends ChangeNotifier {
  ClassicMultiController({
    required this.store,
    required this.batch,
    required this.edits,
    required this.cardLook,
    Duration askHold = const Duration(milliseconds: askMs),
  }) : _askHold = askHold;

  /// Two-step destructive delete settle hold (`ASK_MS = 700`).
  static const int askMs = 700;

  final ClassicStore store;
  final ClassicBatchController batch;
  final ClassicEditsStore edits;
  final ClassicCardLook cardLook;
  final Duration _askHold;

  bool _ask = false;
  DateTime? _askedAt;
  Timer? _askReadyTimer;
  int? _unsavedThen;
  bool _deleting = false;

  bool get isPicking => batch.pickingOn;
  Set<int> get pickedNumbers => batch.pickedNumbers;
  int get pickedCount => batch.pickedNumbers.length;
  bool get ask => _ask;
  DateTime? get askedAt => _askedAt;
  int? get unsavedThen => _unsavedThen;
  bool get deleting => _deleting;

  bool isAskReady([DateTime? now]) {
    if (!_ask || _askedAt == null) return false;
    return (now ?? DateTime.now()).difference(_askedAt!) >= _askHold;
  }

  int askRemainingMs([DateTime? now]) {
    if (!_ask || _askedAt == null) return 0;
    final elapsed = (now ?? DateTime.now()).difference(_askedAt!);
    final rem = _askHold - elapsed;
    return rem.isNegative ? 0 : rem.inMilliseconds;
  }

  void start([int? firstPick]) {
    if (!batch.pickingOn) {
      batch.setPickingOn(true);
    }
    _ask = false;
    _askedAt = null;
    _askReadyTimer?.cancel();
    _unsavedThen = null;
    if (firstPick != null && store.instanceByIndex(firstPick) != null) {
      batch.setPicked(firstPick, true);
    }
    notifyListeners();
  }

  void stopPicking() {
    if (!batch.pickingOn &&
        batch.pickedNumbers.isEmpty &&
        !_ask &&
        _unsavedThen == null) {
      return;
    }
    _ask = false;
    _askedAt = null;
    _askReadyTimer?.cancel();
    _unsavedThen = null;
    batch.clearSelection();
    batch.setPickingOn(false);
    notifyListeners();
  }

  /// Toggles an instance selection. Returns `false` if batch edits are dirty
  /// and confirmation via [settle] / [leavePicking] / [takeBack] is needed.
  bool togglePick(int index, {bool checkUnsaved = true}) {
    if (store.instanceByIndex(index) == null) return false;
    if (checkUnsaved && _hasUnsavedBatchEdits()) {
      _unsavedThen = index;
      _ask = false;
      _askedAt = null;
      _askReadyTimer?.cancel();
      notifyListeners();
      return false;
    }
    if (!batch.pickingOn) {
      batch.setPickingOn(true);
    }
    batch.togglePick(index);
    _ask = false;
    _askedAt = null;
    _askReadyTimer?.cancel();
    _unsavedThen = null;
    notifyListeners();
    return true;
  }

  bool selectAllToggle({bool checkUnsaved = true}) {
    final all = [
      for (final x in store.instances)
        if (x['index'] is int) x['index'] as int,
    ];
    if (all.isEmpty) return true;
    final allPicked = all.every(batch.pickedNumbers.contains);
    if (checkUnsaved && allPicked && _hasUnsavedBatchEdits()) {
      _unsavedThen = -1; // Marker for deselect-all guard
      notifyListeners();
      return false;
    }
    if (!batch.pickingOn) batch.setPickingOn(true);
    if (allPicked) {
      for (final id in all) {
        batch.setPicked(id, false);
      }
    } else {
      for (final id in all) {
        batch.setPicked(id, true);
      }
    }
    _ask = false;
    _askedAt = null;
    _askReadyTimer?.cancel();
    _unsavedThen = null;
    notifyListeners();
    return true;
  }

  bool _hasUnsavedBatchEdits() {
    if (batch.changedKeys().isNotEmpty) return true;
    for (final inst in batch.pickedNow()) {
      final idx = inst['index'];
      if (idx is int && edits.has(idx)) return true;
    }
    return false;
  }

  /// Resolves a blocked unsaved-edit navigation by saving or discarding via [action].
  Future<bool> settle(Future<bool> Function() action) async {
    final ok = await action();
    if (!ok) return false;
    final pending = _unsavedThen;
    _unsavedThen = null;
    if (pending == -1) {
      for (final x in store.instances) {
        final idx = x['index'];
        if (idx is int) batch.setPicked(idx, false);
      }
    } else if (pending != null) {
      batch.togglePick(pending);
    }
    notifyListeners();
    return true;
  }

  void leavePicking() {
    _unsavedThen = null;
    batch.forgetAll();
    stopPicking();
  }

  void takeBack() {
    if (_unsavedThen == null && !_ask) return;
    _unsavedThen = null;
    _ask = false;
    _askedAt = null;
    _askReadyTimer?.cancel();
    notifyListeners();
  }

  void unask() {
    if (!_ask) return;
    _ask = false;
    _askedAt = null;
    _askReadyTimer?.cancel();
    notifyListeners();
  }

  List<Json> deletable() => [
        for (final x in batch.pickedNow())
          if (_canDelete(x)) x,
      ];

  bool _canDelete(Json inst) {
    final idx = inst['index'];
    if (idx is int && store.pending[idx] != null) return false;
    final v = cardLook.viewState(inst, store).key;
    return v == 'offline' || v == 'createfail' || v == 'error';
  }

  ({
    int total,
    int settable,
    int deletable,
    int running,
    int offline,
    int creating,
    int failed,
  }) kinds() {
    final picked = batch.pickedNow();
    var running = 0;
    var offline = 0;
    var creating = 0;
    var failed = 0;
    for (final x in picked) {
      final v = cardLook.viewState(x, store).key;
      switch (v) {
        case 'online':
        case 'starting':
        case 'stopping':
          running++;
          break;
        case 'creating':
          creating++;
          break;
        case 'createfail':
        case 'error':
          failed++;
          break;
        default:
          offline++;
      }
    }
    return (
      total: picked.length,
      settable: batch.settable().length,
      deletable: deletable().length,
      running: running,
      offline: offline,
      creating: creating,
      failed: failed,
    );
  }

  void askDelete() {
    if (_deleting || deletable().isEmpty) return;
    _ask = true;
    _askedAt = DateTime.now();
    _unsavedThen = null;
    _askReadyTimer?.cancel();
    if (_askHold > Duration.zero) {
      _askReadyTimer = Timer(_askHold, notifyListeners);
    }
    notifyListeners();
  }

  Future<bool> executeDelete(
    Future<void> Function(List<int> indices) run,
  ) async {
    if (!_ask || _deleting || !isAskReady()) return false;
    final targets = [
      for (final x in deletable())
        if (x['index'] is int) x['index'] as int,
    ];
    if (targets.isEmpty) {
      unask();
      return false;
    }
    _deleting = true;
    notifyListeners();
    try {
      await run(targets);
      _ask = false;
      _askedAt = null;
      _askReadyTimer?.cancel();
      for (final id in targets) {
        batch.setPicked(id, false);
      }
      return true;
    } finally {
      _deleting = false;
      notifyListeners();
    }
  }

  void syncWithStore() {
    final valid = {
      for (final x in store.instances)
        if (x['index'] is int) x['index'] as int,
    };
    final stale =
        batch.pickedNumbers.where((id) => !valid.contains(id)).toList();
    if (stale.isEmpty && _unsavedThen == null) return;
    for (final id in stale) {
      batch.setPicked(id, false);
    }
    if (_unsavedThen != null &&
        _unsavedThen != -1 &&
        !valid.contains(_unsavedThen)) {
      _unsavedThen = null;
    }
    if (deletable().isEmpty && _ask) {
      _ask = false;
      _askedAt = null;
      _askReadyTimer?.cancel();
    }
    notifyListeners();
  }

  bool handleEscape() {
    if (_unsavedThen != null) {
      takeBack();
      return true;
    }
    if (_ask) {
      unask();
      return true;
    }
    if (batch.pickingOn) {
      stopPicking();
      return true;
    }
    return false;
  }

  @override
  void dispose() {
    _askReadyTimer?.cancel();
    super.dispose();
  }
}
