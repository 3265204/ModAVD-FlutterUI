import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../../../backend.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../state/classic_tokens.dart';
import 'classic_outbox.dart';

typedef ClassicTypingSender = ({
  int to,
  Future<Object?> Function(List<Json> ops) send,
  Future<Object?> Function() over,
});

/// Exact 1:1 port of `internal/ui/web/js/typing.js` grapheme-cluster diff
/// and outbox serialization.
class ClassicTypingLogic {
  ClassicTypingLogic({
    required this.value,
    required this.put,
    required this.box,
    required this.sender,
    required this.failed,
    required this.lost,
    this.commit,
    Timer Function(Duration, void Function())? later,
  }) : _later = later ?? Timer.new;

  static const String pad = '\u200b\u200b\u200b\u200b\u200b\u200b\u200b\u200b';
  static const int longLimit = 300;
  static const int keepLimit = 100;
  static const int pieceLimit = 1000;
  static const int stepsLimit = 64;
  static const int timesLimit = 200;
  static const int pauseMs = 60;

  static final RegExp _emoji = RegExp(
    // Dart's valid_regexps lint checks the literal without `unicode: true`.
    // ignore: valid_regexps
    r'\p{Extended_Pictographic}|\p{Regional_Indicator}|\u20e3',
    unicode: true,
  );
  static final RegExp _crlf = RegExp(r'\r\n?');
  static final RegExp _controlChars = RegExp(r'[\x00-\x08\x0b-\x1f\x7f]');

  final String Function() value;
  final void Function(String text) put;
  final ClassicOutbox box;
  final ClassicTypingSender Function() sender;
  final void Function(Object error) failed;
  final void Function() lost;
  final void Function()? commit;
  final Timer Function(Duration, void Function()) _later;

  String _typed = '';
  bool _open = false;
  bool _composing = false;
  bool _enters = false;
  ClassicTypingSender? _used;
  final List<Json> _steps = [];
  Timer? _enterTimer;
  bool _disposed = false;

  bool get isComposing => _composing;
  bool get isOpen => _open;

  static List<String> _split(String text) => text.characters.toList();

  static int _presses(List<String> parts) => parts.fold<int>(
        0,
        (n, s) => n + (_emoji.hasMatch(s) ? 1 : s.runes.length),
      );

  static int _opsRuneLength(List<Json> ops) => ops.fold<int>(
        0,
        (n, o) => n + (o['text'] is String ? (o['text'] as String).runes.length : 0),
      );

  bool _join(ClassicOutboxItem self, ClassicOutboxItem next) {
    final selfOps = self.payload as List<Json>;
    final nextOps = next.payload as List<Json>;
    if (self.to != next.to ||
        selfOps.length + nextOps.length > stepsLimit ||
        _opsRuneLength(selfOps) + _opsRuneLength(nextOps) > 2 * pieceLimit) {
      return false;
    }
    for (final step in nextOps) {
      final last = selfOps.isNotEmpty ? selfOps.last : null;
      if (step['key'] != null &&
          last != null &&
          last['key'] == step['key'] &&
          ((last['times'] as int) + (step['times'] as int)) <= timesLimit) {
        last['times'] = (last['times'] as int) + (step['times'] as int);
      } else if (step['text'] != null && last != null && last['text'] != null) {
        last['text'] = '${last['text']}${step['text']}';
      } else {
        selfOps.add(Map<String, dynamic>.from(step));
      }
    }
    return true;
  }

  void _add(Json step) => _steps.add(step);

  void _hand() {
    if (_steps.isEmpty) return;
    _used ??= sender();
    final activeSender = _used!;
    while (_steps.isNotEmpty) {
      final ops = <Json>[];
      do {
        ops.add(_steps.removeAt(0));
      } while (_steps.isNotEmpty &&
          ops.length < stepsLimit &&
          _opsRuneLength(ops) + _opsRuneLength([_steps.first]) <=
              2 * pieceLimit);
      box.add(
        ClassicOutboxItem(
          kind: 'typing',
          to: activeSender.to,
          pauseMs: pauseMs,
          needs: true,
          payload: ops,
          gone: _gone,
          join: _join,
          run: (self) =>
              activeSender.send(self.payload as List<Json>).catchError(_stop),
        ),
      );
    }
  }

  Future<Object?> _stop(Object error) {
    box.drop((q) => q.kind == 'typing', next: true);
    reset();
    failed(error);
    return Future<Object?>.value(null);
  }

  void _gone() {
    reset();
    lost();
  }

  void _press(String key, [int times = 1]) {
    for (var n = times; n > 0; n -= timesLimit) {
      _add({'key': key, 'times': math.min(n, timesLimit)});
    }
  }

  void _write(String text) {
    final runes = text.runes.toList();
    for (var i = 0; i < runes.length; i += pieceLimit) {
      _add({
        'text': String.fromCharCodes(
          runes.sublist(i, math.min(i + pieceLimit, runes.length)),
        ),
      });
    }
  }

  void _back(int units) {
    for (var n = units; n > 0; n -= 2 * pieceLimit) {
      _add({'back': math.min(n, 2 * pieceLimit)});
    }
  }

  void reset() {
    _typed = '';
    if (_open && !_composing) put(pad);
  }

  void input() {
    if (!_open) return;
    final raw = value();
    final now = raw.replaceAll('\u200b', '');
    if (_composing && (now == _typed || !_typed.startsWith(now))) return;
    final was = _split(_typed);
    final isNow = _split(now);
    var same = 0;
    while (same < was.length && same < isNow.length && was[same] == isNow[same]) {
      same++;
    }
    final goneCount = _presses(was.sublist(same));
    final text = isNow
        .sublist(same)
        .join()
        .replaceAll(_crlf, '\n')
        .replaceAll(_controlChars, '');
    final pads = raw.length - now.length;

    if (was.length > same && text.isNotEmpty) {
      _back(was.sublist(same).join().length);
    } else if (goneCount > 0) {
      _press('backspace', goneCount);
    } else if (text.isEmpty && pads < pad.length) {
      _press('backspace');
    }

    if (text == '\n') {
      _press('enter');
    } else if (text.isNotEmpty) {
      _write(text);
    }
    _hand();
    _typed = now;
    if (!_composing) {
      if (text.contains('\n')) {
        reset();
      } else if (pads != pad.length || _typed.length > longLimit) {
        if (_typed.length > longLimit) {
          final parts = _split(_typed);
          _typed = parts.sublist(math.max(0, parts.length - keepLimit)).join();
        }
        put('$pad$_typed');
      }
    }
  }

  void key(String name) {
    if (_composing) return;
    input();
    _press(name);
    _hand();
    reset();
  }

  void _enter() {
    _enters = false;
    key('enter');
  }

  void begin() {
    _open = true;
    _composing = false;
    _enters = false;
    reset();
  }

  void done() {
    _enterTimer?.cancel();
    _enterTimer = null;
    _composing = false;
    _enters = false;
    input();
    _open = false;
    _typed = '';
    put('');
    final used = _used;
    _used = null;
    if (used != null) {
      box.add(ClassicOutboxItem(kind: 'over', run: (_) => used.over()));
    }
  }

  void startComposing() {
    _composing = true;
  }

  void endComposing() {
    if (!_composing) return;
    _composing = false;
    input();
    if (_enters) _enter();
  }

  bool mine(KeyEvent event, {bool? isImeComposing}) {
    final composing = isImeComposing ?? _composing;
    return !composing && event.logicalKey != LogicalKeyboardKey.process;
  }

  void submit() {
    if (!_composing) {
      _enter();
      return;
    }
    _enters = true;
    commit?.call();
    _enterTimer?.cancel();
    _enterTimer = _later(const Duration(milliseconds: 250), () {
      if (!_disposed && _enters) {
        _composing = false;
        _enter();
      }
    });
  }

  void dispose() {
    _disposed = true;
    _enterTimer?.cancel();
    _enterTimer = null;
  }
}

/// Hidden text input + floating `.typing.is-composing` IME preedit box
/// (`zoom.js` `typingAt` + `app.css` `.typing`).
class ClassicTypingSurface extends StatefulWidget {
  const ClassicTypingSurface({
    super.key,
    required this.instanceIndex,
    required this.outbox,
    required this.canInput,
    required this.onSendTyping,
    required this.onSendTypingEnd,
    required this.onNotice,
    this.controller,
  });

  final int instanceIndex;
  final ClassicOutbox outbox;
  final bool Function() canInput;
  final Future<Object?> Function(List<Json> ops) onSendTyping;
  final Future<Object?> Function() onSendTypingEnd;
  final void Function(String title) onNotice;
  final ClassicTypingHandle? controller;

  @override
  State<ClassicTypingSurface> createState() => _ClassicTypingSurfaceState();
}

class ClassicTypingHandle {
  _ClassicTypingSurfaceState? _state;

  bool get isActive => _state?._focusNode.hasFocus ?? false;
  void open() => _state?.open();
  void reset() => _state?.reset();
}

class _ClassicTypingSurfaceState extends State<ClassicTypingSurface> {
  static const int _sayMs = 5000;
  static final Map<LogicalKeyboardKey, String> _specialKeys = {
    LogicalKeyboardKey.arrowLeft: 'left',
    LogicalKeyboardKey.arrowRight: 'right',
    LogicalKeyboardKey.arrowUp: 'up',
    LogicalKeyboardKey.arrowDown: 'down',
    LogicalKeyboardKey.home: 'line_start',
    LogicalKeyboardKey.end: 'line_end',
    LogicalKeyboardKey.delete: 'delete',
  };

  final FocusNode _focusNode = FocusNode(debugLabel: 'ClassicTyping');
  final TextEditingController _textController = TextEditingController();
  late ClassicTypingLogic _logic;

  bool _begun = false;
  bool _composing = false;
  bool _programmatic = false;
  Timer? _leaveTimer;
  String _lastSaid = '';
  int _lastSaidAt = 0;

  @override
  void initState() {
    super.initState();
    widget.controller?._state = this;
    _logic = _buildLogic();
    _focusNode.addListener(_onFocusChanged);
    _textController.addListener(_onTextChanged);
  }

  ClassicTypingLogic _buildLogic() => ClassicTypingLogic(
        value: () => _textController.text,
        put: (text) {
          if (_textController.text == text) return;
          _programmatic = true;
          _textController.value = TextEditingValue(
            text: text,
            selection: TextSelection.collapsed(offset: text.length),
          );
          _programmatic = false;
        },
        commit: () {
          _textController.clearComposing();
        },
        box: widget.outbox,
        sender: () => (
          to: widget.instanceIndex,
          send: widget.onSendTyping,
          over: widget.onSendTypingEnd,
        ),
        failed: _onFailed,
        lost: () => _onFailed(StateError('canceled')),
      );

  @override
  void didUpdateWidget(ClassicTypingSurface oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller?._state = null;
      widget.controller?._state = this;
    }
    if (oldWidget.instanceIndex != widget.instanceIndex ||
        oldWidget.outbox != widget.outbox) {
      _leaveTimer?.cancel();
      _rested();
      _logic.dispose();
      _logic = _buildLogic();
    }
  }

  void _onFailed(Object error) {
    if (!mounted) return;
    final l10n = AppLocalizations.of(context);
    String title;
    if (error is Problem) {
      final reason = error.details['reason'];
      if (reason == 'no_field') {
        title = l10n.clStageNoField;
      } else if (error.status >= 400 && error.message.isNotEmpty) {
        title = error.message;
      } else {
        title = l10n.clStageUnsent;
      }
    } else {
      title = l10n.clStageUnsent;
    }
    final now = DateTime.now().millisecondsSinceEpoch;
    if (title == _lastSaid && now - _lastSaidAt < _sayMs) return;
    _lastSaid = title;
    _lastSaidAt = now;
    widget.onNotice(title);
  }

  void _onFocusChanged() {
    if (_focusNode.hasFocus) {
      _leaveTimer?.cancel();
      if (!_begun) {
        _begun = true;
        _logic.begin();
      }
    } else {
      _leaveTimer?.cancel();
      _leaveTimer = Timer(const Duration(milliseconds: 60), _rested);
    }
  }

  void _rested() {
    if (!_begun) return;
    _begun = false;
    _logic.done();
    if (_composing && mounted) {
      setState(() => _composing = false);
    }
  }

  void _onTextChanged() {
    if (_programmatic) return;
    final composing = _textController.value.composing;
    final nowComposing = composing.isValid && !composing.isCollapsed;
    if (nowComposing != _composing) {
      if (nowComposing) {
        _logic.startComposing();
      } else {
        _logic.endComposing();
      }
      if (mounted) {
        setState(() => _composing = nowComposing);
      }
    }
    _logic.input();
  }

  KeyEventResult _onKeyEvent(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    final mine = _logic.mine(event);
    if (mine &&
        (event.logicalKey == LogicalKeyboardKey.escape ||
            event.logicalKey == LogicalKeyboardKey.tab)) {
      return KeyEventResult.ignored;
    }
    final ctrl = HardwareKeyboard.instance.isControlPressed;
    final alt = HardwareKeyboard.instance.isAltPressed;
    final meta = HardwareKeyboard.instance.isMetaPressed;
    if (!mine || ctrl || alt || meta) return KeyEventResult.ignored;

    if (event.logicalKey == LogicalKeyboardKey.enter ||
        event.logicalKey == LogicalKeyboardKey.numpadEnter) {
      _logic.submit();
      return KeyEventResult.handled;
    }
    final mapped = _specialKeys[event.logicalKey];
    if (mapped != null) {
      _logic.key(mapped);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  void open() {
    if (!widget.canInput()) return;
    if (_focusNode.hasFocus) {
      reset();
      return;
    }
    _focusNode.requestFocus();
  }

  void reset() {
    if (_begun) _logic.reset();
  }

  @override
  void dispose() {
    _leaveTimer?.cancel();
    _rested();
    _logic.dispose();
    _focusNode
      ..removeListener(_onFocusChanged)
      ..dispose();
    _textController
      ..removeListener(_onTextChanged)
      ..dispose();
    if (widget.controller?._state == this) {
      widget.controller?._state = null;
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = ClassicTokensScope.of(context);
    final l10n = AppLocalizations.of(context);
    final preview = _composing
        ? _textController.text.replaceAll('\u200b', '')
        : '';

    return Positioned(
      left: 12,
      bottom: 12,
      child: IgnorePointer(
        ignoring: true,
        child: Focus(
          onKeyEvent: _onKeyEvent,
          child: Semantics(
            label: l10n.clStageTyping,
            child: AnimatedOpacity(
              opacity: _composing ? 1.0 : 0.0,
              duration: MediaQuery.disableAnimationsOf(context)
                  ? Duration.zero
                  : ClassicTokens.tMicro,
              child: Container(
                width: 280,
                height: 34,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: tokens.panel,
                  borderRadius: BorderRadius.circular(ClassicTokens.rCtl),
                  boxShadow: _composing ? tokens.shadow2 : null,
                ),
                child: Stack(
                  alignment: Alignment.centerLeft,
                  children: [
                    if (_composing)
                      Text(
                        preview,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: tokens.textStyle(size: 13, height: 22 / 13),
                      ),
                    SizedBox(
                      width: 1,
                      height: 1,
                      child: Opacity(
                        opacity: 0.001,
                        child: EditableText(
                          controller: _textController,
                          focusNode: _focusNode,
                          style: tokens.textStyle(size: 13),
                          cursorColor: tokens.coral,
                          backgroundCursorColor: tokens.well,
                          maxLines: 1,
                          autocorrect: false,
                          enableSuggestions: false,
                          onSubmitted: (_) => _logic.submit(),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
