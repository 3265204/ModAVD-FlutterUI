import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../../../backend.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../state/classic_format.dart';
import '../state/classic_receipts.dart';
import '../state/classic_tokens.dart';
import 'classic_pane_parts.dart';

/// Interactive boss-key shortcut recorder & conflict checker (`pane-boss.js`).
class ClassicPaneBoss extends StatefulWidget {
  const ClassicPaneBoss({super.key, required this.svc, required this.inst});

  final ClassicPaneServices svc;
  final Json inst;

  @override
  State<ClassicPaneBoss> createState() => _ClassicPaneBossState();
}

class _ClassicPaneBossState extends State<ClassicPaneBoss> {
  final FocusNode _captureFocus = FocusNode();
  bool _listening = false;
  bool _busy = false;
  String _held = '';
  String _error = '';
  String _takenKey = '';

  int get _index => widget.inst['index'] as int;

  @override
  void initState() {
    super.initState();
    _captureFocus.addListener(() {
      if (!_captureFocus.hasFocus && _listening && mounted) {
        setState(() {
          _listening = false;
          _held = '';
        });
      }
    });
    _checkCurrent();
  }

  @override
  void didUpdateWidget(covariant ClassicPaneBoss oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.inst['index'] != widget.inst['index']) {
      _listening = false;
      _held = '';
      _error = '';
      _takenKey = '';
      _checkCurrent();
    }
  }

  @override
  void dispose() {
    _captureFocus.dispose();
    super.dispose();
  }

  String _savedKey() =>
      val(widget.inst['boss_key'], val(obj(widget.inst['config'])['boss_key']));

  Future<void> _checkCurrent() async {
    final has = _savedKey();
    final api = widget.svc.store.api;
    if (has.isEmpty || api == null) return;
    try {
      final r = await api.checkBossKey(has);
      if (mounted && r['taken'] == true) {
        setState(() => _takenKey = has);
      }
    } catch (_) {
      // Only a hint.
    }
  }

  bool _isModifierOnly(LogicalKeyboardKey k) =>
      k == LogicalKeyboardKey.controlLeft ||
      k == LogicalKeyboardKey.controlRight ||
      k == LogicalKeyboardKey.shiftLeft ||
      k == LogicalKeyboardKey.shiftRight ||
      k == LogicalKeyboardKey.altLeft ||
      k == LogicalKeyboardKey.altRight ||
      k == LogicalKeyboardKey.metaLeft ||
      k == LogicalKeyboardKey.metaRight;

  String? _keyToken(LogicalKeyboardKey k) {
    final id = k.keyId;
    if (id >= LogicalKeyboardKey.keyA.keyId &&
        id <= LogicalKeyboardKey.keyZ.keyId) {
      return String.fromCharCode(65 + (id - LogicalKeyboardKey.keyA.keyId));
    }
    if (id >= LogicalKeyboardKey.digit0.keyId &&
        id <= LogicalKeyboardKey.digit9.keyId) {
      return String.fromCharCode(48 + (id - LogicalKeyboardKey.digit0.keyId));
    }
    final fKeys = <LogicalKeyboardKey, String>{
      LogicalKeyboardKey.f1: 'F1',
      LogicalKeyboardKey.f2: 'F2',
      LogicalKeyboardKey.f3: 'F3',
      LogicalKeyboardKey.f4: 'F4',
      LogicalKeyboardKey.f5: 'F5',
      LogicalKeyboardKey.f6: 'F6',
      LogicalKeyboardKey.f7: 'F7',
      LogicalKeyboardKey.f8: 'F8',
      LogicalKeyboardKey.f9: 'F9',
      LogicalKeyboardKey.f10: 'F10',
      LogicalKeyboardKey.f11: 'F11',
      LogicalKeyboardKey.f12: 'F12',
      LogicalKeyboardKey.f13: 'F13',
      LogicalKeyboardKey.f14: 'F14',
      LogicalKeyboardKey.f15: 'F15',
      LogicalKeyboardKey.f16: 'F16',
      LogicalKeyboardKey.f17: 'F17',
      LogicalKeyboardKey.f18: 'F18',
      LogicalKeyboardKey.f19: 'F19',
      LogicalKeyboardKey.f20: 'F20',
      LogicalKeyboardKey.f21: 'F21',
      LogicalKeyboardKey.f22: 'F22',
      LogicalKeyboardKey.f23: 'F23',
      LogicalKeyboardKey.f24: 'F24',
      LogicalKeyboardKey.numpad0: 'Num0',
      LogicalKeyboardKey.numpad1: 'Num1',
      LogicalKeyboardKey.numpad2: 'Num2',
      LogicalKeyboardKey.numpad3: 'Num3',
      LogicalKeyboardKey.numpad4: 'Num4',
      LogicalKeyboardKey.numpad5: 'Num5',
      LogicalKeyboardKey.numpad6: 'Num6',
      LogicalKeyboardKey.numpad7: 'Num7',
      LogicalKeyboardKey.numpad8: 'Num8',
      LogicalKeyboardKey.numpad9: 'Num9',
      LogicalKeyboardKey.space: 'Space',
      LogicalKeyboardKey.pageUp: 'PageUp',
      LogicalKeyboardKey.pageDown: 'PageDown',
      LogicalKeyboardKey.end: 'End',
      LogicalKeyboardKey.home: 'Home',
      LogicalKeyboardKey.insert: 'Insert',
      LogicalKeyboardKey.delete: 'Delete',
      LogicalKeyboardKey.arrowLeft: 'Left',
      LogicalKeyboardKey.arrowUp: 'Up',
      LogicalKeyboardKey.arrowRight: 'Right',
      LogicalKeyboardKey.arrowDown: 'Down',
    };
    return fKeys[k];
  }

  KeyEventResult _handleCaptureKey(FocusNode node, KeyEvent event) {
    if (!_listening) return KeyEventResult.ignored;
    final ctrl = HardwareKeyboard.instance.isControlPressed;
    final alt = HardwareKeyboard.instance.isAltPressed;
    final shift = HardwareKeyboard.instance.isShiftPressed;
    final mods = [
      if (ctrl) 'Ctrl',
      if (alt) 'Alt',
      if (shift) 'Shift',
    ];

    if (event is KeyUpEvent) {
      if (!ctrl && !alt && !shift && _held.isNotEmpty) {
        setState(() => _held = '');
      }
      return KeyEventResult.handled;
    }
    if (event is! KeyDownEvent) return KeyEventResult.ignored;

    final l10n = AppLocalizations.of(context);
    final key = event.logicalKey;

    if (key == LogicalKeyboardKey.metaLeft ||
        key == LogicalKeyboardKey.metaRight ||
        HardwareKeyboard.instance.isMetaPressed) {
      setState(() {
        _held = mods.join('+');
        _error = l10n.clBossWin;
      });
      return KeyEventResult.handled;
    }
    if (_isModifierOnly(key)) {
      setState(() => _held = mods.join('+'));
      return KeyEventResult.handled;
    }
    if (mods.isEmpty &&
        (key == LogicalKeyboardKey.escape ||
            key == LogicalKeyboardKey.enter ||
            key == LogicalKeyboardKey.tab)) {
      if (key == LogicalKeyboardKey.escape) {
        setState(() {
          _listening = false;
          _held = '';
          _error = '';
        });
        return KeyEventResult.handled;
      }
      return KeyEventResult.ignored;
    }
    final token = _keyToken(key);
    if (token == null) {
      setState(() {
        _held = mods.join('+');
        _error = l10n.clBossKey;
      });
      return KeyEventResult.handled;
    }
    if (mods.isEmpty) {
      setState(() {
        _held = '';
        _error = l10n.clBossBad;
      });
      return KeyEventResult.handled;
    }
    final combo = [...mods, token].join('+');
    setState(() {
      _listening = false;
      _held = '';
      _error = '';
    });
    unawaited(_applyKey(combo));
    return KeyEventResult.handled;
  }

  Future<void> _applyKey(String nextKey, {bool undo = false}) async {
    final l10n = AppLocalizations.of(context);
    final was = _savedKey();
    if (_busy || nextKey == was) return;
    setState(() => _busy = true);
    try {
      final res = await widget.svc.edits.patch(_index, {'boss_key': nextKey});
      if (!mounted) return;
      _takenKey = res['boss_key_taken'] == true ? nextKey : '';
      if (undo) {
        widget.svc.notices.tell(
          l10n,
          tone: 'ok',
          title: l10n.clBossCleared,
          acts: [
            ClassicReceiptAction(
              text: l10n.clActUndo,
              run: () => unawaited(
                widget.svc.edits
                    .patch(_index, {'boss_key': was})
                    .catchError((Object e) {
                  if (mounted) widget.svc.toasts.toastError(l10n, e);
                  return <String, dynamic>{};
                }),
              ),
            ),
          ],
        );
      } else {
        widget.svc.toasts.show(l10n, k: 'ok', title: l10n.clSaveOk);
      }
    } catch (e) {
      if (mounted) {
        final msg = e is Problem ? e.message : e.toString();
        final advice = e is Problem ? val(e.details['advice']) : '';
        _error = [msg, advice].where((s) => s.isNotEmpty).join('\n');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  List<Json> _siblingsUsing(String key) {
    if (key.isEmpty) return const [];
    return [
      for (final other in widget.svc.store.instances)
        if (other['index'] != _index &&
            val(other['boss_key'], val(obj(other['config'])['boss_key'])) ==
                key)
          other,
    ];
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = ClassicTokensScope.of(context);
    final saved = _savedKey();
    final shown = _listening ? _held : saved;
    final siblings = _siblingsUsing(saved);
    final isBare =
        widget.inst['status'] == 'online' && widget.inst['window'] == false;
    final badText = _error.isNotEmpty
        ? _error
        : (_takenKey.isNotEmpty && _takenKey == saved ? l10n.clBossUsed : '');
    final tipText = badText.isNotEmpty
        ? badText
        : siblings.isNotEmpty
        ? (siblings.length == 1
              ? l10n.clBossSameOne(ClassicFormat.label(siblings.first))
              : l10n.clBossSameMany(
                  ClassicFormat.label(siblings.first),
                  siblings.length,
                ))
        : isBare
        ? l10n.clBossBare
        : l10n.clBossNote;

    return ClassicPaneScaffold(
      svc: widget.svc,
      title: l10n.clPageBoss,
      onEscape: _listening
          ? () {
              setState(() {
                _listening = false;
                _held = '';
                _error = '';
              });
              return true;
            }
          : null,
      body: ClassicSection(
        first: true,
        children: [
          Focus(
            focusNode: _captureFocus,
            onKeyEvent: _handleCaptureKey,
            child: MouseRegion(
              cursor: _busy
                  ? SystemMouseCursors.wait
                  : SystemMouseCursors.click,
              child: GestureDetector(
                onTap: _busy
                    ? null
                    : () {
                        setState(() {
                          _listening = !_listening;
                          _held = '';
                          _error = '';
                        });
                        if (_listening) {
                          _captureFocus.requestFocus();
                        }
                      },
                child: Container(
                  constraints: const BoxConstraints(minHeight: 72),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 14,
                  ),
                  decoration: BoxDecoration(
                    color: _listening ? tokens.coralTint : tokens.well,
                    borderRadius: BorderRadius.circular(ClassicTokens.rCtl),
                    border: Border.all(
                      color: badText.isNotEmpty
                          ? tokens.alarm
                          : _listening
                          ? tokens.coral
                          : tokens.line,
                      width: _listening ? 1.5 : 1,
                    ),
                  ),
                  alignment: Alignment.center,
                  child: shown.isNotEmpty
                      ? Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          alignment: WrapAlignment.center,
                          children: [
                            for (final part in shown.split('+'))
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: tokens.panel,
                                  borderRadius: BorderRadius.circular(7),
                                  border: Border.all(color: tokens.line2),
                                  boxShadow: tokens.shadow1,
                                ),
                                child: Text(
                                  part,
                                  style: tokens.textStyle(
                                    size: 13.5,
                                    weight: FontWeight.w600,
                                    color: _listening
                                        ? tokens.coralInk
                                        : tokens.ink,
                                    tabular: true,
                                  ),
                                ),
                              ),
                          ],
                        )
                      : Text(
                          _listening ? l10n.clBossNow : l10n.clBossPress,
                          textAlign: TextAlign.center,
                          style: tokens.textStyle(
                            size: 13.5,
                            color: _listening ? tokens.coralInk : tokens.ink3,
                          ),
                        ),
                ),
              ),
            ),
          ),
          ClassicTip(
            tipText,
            tone: badText.isNotEmpty ? 'bad' : '',
          ),
          if (saved.isNotEmpty && !_listening) ...[
            const SizedBox(height: 12),
            ClassicButton(
              label: l10n.clActClear,
              wide: true,
              busy: _busy,
              onTap: () => unawaited(_applyKey('', undo: true)),
            ),
          ],
        ],
      ),
    );
  }
}
