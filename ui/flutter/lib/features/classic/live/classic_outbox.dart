import 'dart:async';

/// Sentinel returned by an outbox item when it did not actually execute
/// (for instance because the screen rotated or closed right before running).
class ClassicOutboxCanceled {
  const ClassicOutboxCanceled._();
}

const classicOutboxCanceled = ClassicOutboxCanceled._();

/// A single queued operation in [ClassicOutbox] (`outbox.js`).
class ClassicOutboxItem {
  ClassicOutboxItem({
    required this.kind,
    required this.run,
    this.pauseMs = 0,
    this.leads = false,
    this.needs = false,
    this.gone,
    this.join,
    this.of,
    this.to,
    this.tag,
    this.payload,
  });

  final String kind;
  final Future<Object?> Function(ClassicOutboxItem self) run;
  final int pauseMs;
  final bool leads;
  final bool needs;
  final void Function()? gone;
  final bool Function(ClassicOutboxItem self, ClassicOutboxItem next)? join;
  final Object? of;
  final Object? to;
  final Object? tag;
  Object? payload;

  final Completer<Object?> _completer = Completer<Object?>();
  Future<Object?> get done => _completer.future;

  void _complete(Object? value) {
    if (!_completer.isCompleted) _completer.complete(value);
  }

  void _completeError(Object error, StackTrace stackTrace) {
    if (!_completer.isCompleted) _completer.completeError(error, stackTrace);
  }
}

/// Strict FIFO serializer with `join` coalescing, `pauseMs` pacing, and
/// `leads`/`needs` dependency cancellation (`internal/ui/web/js/outbox.js`).
class ClassicOutbox {
  ClassicOutbox({
    int Function()? nowMs,
    Timer Function(Duration, void Function())? later,
  }) : _nowMs = nowMs ?? (() => DateTime.now().millisecondsSinceEpoch),
       _later = later ?? Timer.new;

  final int Function() _nowMs;
  final Timer Function(Duration, void Function()) _later;

  final List<ClassicOutboxItem> _queue = [];
  bool _busy = false;
  Timer? _paceTimer;
  bool _disposed = false;

  Future<Object?> add(ClassicOutboxItem item, {bool first = false}) {
    if (_disposed) {
      return Future<Object?>.value(classicOutboxCanceled);
    }
    final last = first || _queue.isEmpty ? null : _queue.last;
    if (last != null &&
        last.kind == item.kind &&
        last.join != null &&
        last.join!(last, item)) {
      return last.done;
    }
    // Attach an empty error listener so fire-and-forget callers don't trigger
    // unhandled async errors if a step fails and is handled via callbacks.
    item.done.catchError((Object _) => null);
    if (first) {
      _queue.insert(0, item);
    } else {
      _queue.add(item);
    }
    _pump();
    return item.done;
  }

  void drop(bool Function(ClassicOutboxItem item) match, {bool next = false}) {
    final end = next ? _queue.indexWhere((q) => !match(q)) : -1;
    final kept = <ClassicOutboxItem>[];
    for (var i = 0; i < _queue.length; i++) {
      final q = _queue[i];
      if (!match(q) || (end >= 0 && i >= end)) {
        kept.add(q);
      }
    }
    _queue
      ..clear()
      ..addAll(kept);
  }

  void cancel(
    bool Function(ClassicOutboxItem item) match, {
    bool now = false,
  }) {
    var behind = now;
    ClassicOutboxItem? firstNeeds;
    final kept = <ClassicOutboxItem>[];
    for (final q in _queue) {
      if (match(q)) {
        behind = true;
        continue;
      }
      if (behind && q.needs) {
        firstNeeds ??= q;
        continue;
      }
      behind = false;
      kept.add(q);
    }
    _queue
      ..clear()
      ..addAll(kept);
    firstNeeds?.gone?.call();
  }

  int count(String kind) => _queue.where((q) => q.kind == kind).length;

  void _pump() {
    if (_disposed || _busy || _queue.isEmpty) return;
    final item = _queue.removeAt(0);
    final began = _nowMs();
    _busy = true;

    void rest() {
      _busy = false;
      _pump();
    }

    void scheduleNext() {
      if (_disposed) return;
      final remaining = item.pauseMs - (_nowMs() - began);
      if (remaining > 0) {
        _paceTimer?.cancel();
        _paceTimer = _later(Duration(milliseconds: remaining), rest);
      } else {
        rest();
      }
    }

    void lost() {
      if (item.leads) cancel((_) => false, now: true);
    }

    Future<Object?>.sync(() => item.run(item)).then(
      (value) {
        if (identical(value, classicOutboxCanceled)) lost();
        item._complete(value);
        scheduleNext();
      },
      onError: (Object error, StackTrace st) {
        lost();
        item._completeError(error, st);
        scheduleNext();
      },
    );
  }

  void dispose() {
    _disposed = true;
    _paceTimer?.cancel();
    _paceTimer = null;
    _queue.clear();
  }
}

/// Persistent per-instance outbox cache matching `boxes` in `zoom.js`.
class ClassicOutboxRegistry {
  final Map<int, ClassicOutbox> _boxes = {};

  ClassicOutbox boxOf(int index) =>
      _boxes.putIfAbsent(index, ClassicOutbox.new);

  void keepOnly(Iterable<int> validIndexes) {
    final valid = validIndexes.toSet();
    final gone = _boxes.keys.where((k) => !valid.contains(k)).toList();
    for (final k in gone) {
      _boxes.remove(k)?.dispose();
    }
  }

  void dispose() {
    for (final box in _boxes.values) {
      box.dispose();
    }
    _boxes.clear();
  }
}
