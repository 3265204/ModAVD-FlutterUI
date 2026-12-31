import 'dart:async';

import 'classic_outbox.dart';

/// Multi-touch controller sending normalized 5-finger frames `{id, x, y}`
/// through [ClassicOutbox] (`internal/ui/web/js/fingers.js`).
class ClassicFingers {
  ClassicFingers({
    required this.box,
    required this.send,
    required this.failed,
    Timer Function(Duration, void Function())? later,
  }) : _later = later ?? Timer.new;

  static const int beatMs = 500;
  static const int pauseMs = 8;
  static const int maxFingers = 5;

  final ClassicOutbox box;
  final Future<Object?> Function(
    List<Map<String, dynamic>> fingers,
    String layout,
  ) send;
  final void Function(Object error) failed;
  final Timer Function(Duration, void Function()) _later;

  final Map<int, ({double x, double y})> _on = {};
  String _tag = '';
  Timer? _beat;
  String _lastSentTag = '';
  int _lastSentHeld = 0;
  bool _disposed = false;

  bool has(int id) => _on.containsKey(id);
  int get size => _on.length;

  bool _join(ClassicOutboxItem self, ClassicOutboxItem next) {
    final selfData = self.payload as _TouchPayload?;
    final nextData = next.payload as _TouchPayload?;
    if (selfData == null ||
        nextData == null ||
        !selfData.moved ||
        !nextData.moved ||
        !identical(self.of, next.of) ||
        self.tag != next.tag) {
      return false;
    }
    selfData.fingers = nextData.fingers;
    return true;
  }

  ClassicOutboxItem _makeItem(
    bool moved,
    String at,
    List<Map<String, dynamic>> fingers,
  ) {
    final payload = _TouchPayload(moved: moved, fingers: fingers);
    return ClassicOutboxItem(
      kind: 'touch',
      of: _on,
      tag: at,
      pauseMs: pauseMs,
      payload: payload,
      join: _join,
      run: (self) async {
        final data = self.payload as _TouchPayload;
        _lastSentTag = at;
        _lastSentHeld = data.fingers.length;
        try {
          return await send(data.fingers, at);
        } catch (e) {
          _broken(e, at, data.fingers.length);
          return null;
        }
      },
    );
  }

  void _say(bool moved) {
    if (_disposed) return;
    _beat?.cancel();
    _beat = null;
    if (_on.isNotEmpty) {
      _beat = _later(const Duration(milliseconds: beatMs), () => _say(true));
    }
    final list = [
      for (final e in _on.entries)
        <String, dynamic>{'id': e.key, 'x': e.value.x, 'y': e.value.y},
    ];
    box.add(_makeItem(moved, _tag, list));
  }

  void _broken(Object error, String at, int held) {
    final present = at == _tag && _on.isNotEmpty;
    if (held == 0 && !present) return;
    box.cancel(
      (q) => q.kind == 'touch' && identical(q.of, _on) && q.tag == at,
      now: true,
    );
    if (at == _tag) {
      _beat?.cancel();
      _beat = null;
      _on.clear();
    }
    box.add(_makeItem(false, at, const []), first: true);
    if (at == _tag) failed(error);
  }

  bool down(int id, double x, double y, String pictureLayout) {
    if (_disposed) return false;
    if (_on.length >= maxFingers || (_on.isNotEmpty && pictureLayout != _tag)) {
      return false;
    }
    _tag = pictureLayout;
    _on[id] = (x: x, y: y);
    _say(false);
    return true;
  }

  void move(int id, double x, double y) {
    final prev = _on[id];
    if (prev == null || (prev.x == x && prev.y == y)) return;
    _on[id] = (x: x, y: y);
    _say(true);
  }

  void up(int id) {
    if (_on.remove(id) != null) {
      _say(false);
    }
  }

  void cancel() {
    _beat?.cancel();
    _beat = null;
    _on.clear();
    box.cancel((q) => q.kind == 'touch' && identical(q.of, _on));
    if (_lastSentHeld > 0 && _lastSentTag.isNotEmpty) {
      box.add(_makeItem(false, _lastSentTag, const []), first: true);
      _lastSentHeld = 0;
    }
  }

  void dispose() {
    _disposed = true;
    cancel();
  }
}

class _TouchPayload {
  _TouchPayload({required this.moved, required this.fingers});

  final bool moved;
  List<Map<String, dynamic>> fingers;
}
