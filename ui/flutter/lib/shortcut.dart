import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter/services.dart';
import 'backend.dart' show Json;
import 'brand.dart';
import 'l10n/locale_policy.dart';
import 'presentation/manager_text.dart';

class ShortcutRecorder extends StatefulWidget {
  final String value;
  final ValueChanged<String> onChanged;
  final bool clearable;
  const ShortcutRecorder({
    super.key,
    required this.value,
    required this.onChanged,
    this.clearable = false,
  });
  @override
  State<ShortcutRecorder> createState() => _ShortcutRecorderState();
}

class _ShortcutRecorderState extends State<ShortcutRecorder> {
  final focus = FocusNode(debugLabel: 'Shortcut recording');
  bool armed = false;
  String hint = '';

  void _leave() {
    if (!mounted) return;
    setState(() {
      armed = false;
      hint = '';
    });
  }

  String? _keyName(LogicalKeyboardKey key) {
    final named = {
      LogicalKeyboardKey.space: 'Space',
      LogicalKeyboardKey.pageUp: 'PageUp',
      LogicalKeyboardKey.pageDown: 'PageDown',
      LogicalKeyboardKey.end: 'End',
      LogicalKeyboardKey.home: 'Home',
      LogicalKeyboardKey.arrowLeft: 'Left',
      LogicalKeyboardKey.arrowUp: 'Up',
      LogicalKeyboardKey.arrowRight: 'Right',
      LogicalKeyboardKey.arrowDown: 'Down',
      LogicalKeyboardKey.insert: 'Insert',
      LogicalKeyboardKey.delete: 'Delete',
    };
    if (named.containsKey(key)) return named[key];
    final label = key.keyLabel.toUpperCase();
    final keypad = RegExp(r'^NUMPAD ?([0-9])$').firstMatch(label);
    if (keypad != null) return 'Num${keypad.group(1)!}';
    return RegExp(r'^([A-Z0-9]|F(?:[1-9]|1[0-9]|2[0-4]))$').hasMatch(label)
        ? label
        : null;
  }

  KeyEventResult _record(FocusNode node, KeyEvent event) {
    if (!armed) return KeyEventResult.ignored;
    if (event is! KeyDownEvent) return KeyEventResult.handled;
    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.escape) {
      _leave();
      return KeyEventResult.handled;
    }
    if ({
      LogicalKeyboardKey.controlLeft,
      LogicalKeyboardKey.controlRight,
      LogicalKeyboardKey.altLeft,
      LogicalKeyboardKey.altRight,
      LogicalKeyboardKey.shiftLeft,
      LogicalKeyboardKey.shiftRight,
      LogicalKeyboardKey.metaLeft,
      LogicalKeyboardKey.metaRight,
    }.contains(key)) {
      return KeyEventResult.handled;
    }
    final keyboard = HardwareKeyboard.instance;
    final base = _keyName(key);
    final modifiers = <String>[
      if (keyboard.isControlPressed) 'Ctrl',
      if (keyboard.isAltPressed) 'Alt',
      if (keyboard.isShiftPressed) 'Shift',
    ];
    if (keyboard.isMetaPressed ||
        base == null ||
        (base == 'F4' && keyboard.isAltPressed)) {
      setState(() => hint = context.strings.shortcutUnavailable);
    } else if (modifiers.isEmpty) {
      setState(() => hint = context.strings.shortcutModifierHint);
    } else {
      final combo = [...modifiers, base].join('+');
      _leave();
      widget.onChanged(combo);
    }
    return KeyEventResult.handled;
  }

  @override
  void dispose() {
    focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = FluentTheme.of(context);
    final tokens = context.tokens;
    final captured = widget.value.isNotEmpty && widget.value != 'none';
    return Focus(
      focusNode: focus,
      onKeyEvent: _record,
      onFocusChange: (focused) {
        if (!focused && armed) _leave();
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (captured)
                Semantics(
                  label: context.strings.recordedShortcut(widget.value),
                  child: ExcludeSemantics(
                    child: Wrap(
                      spacing: 4,
                      children: [
                        for (final cap in widget.value.split('+'))
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: tokens.highContrast
                                  ? tokens.cardFill
                                  : theme.resources.subtleFillColorSecondary,
                              border: Border.all(
                                color: tokens.highContrast
                                    ? tokens.cardStroke
                                    : theme.resources.controlStrokeColorDefault,
                                width: tokens.strokeWidth,
                              ),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(cap),
                          ),
                      ],
                    ),
                  ),
                ),
              Button(
                onPressed: () {
                  setState(() {
                    armed = true;
                    hint = '';
                  });
                  focus.requestFocus();
                },
                child: Text(
                  armed
                      ? context.strings.recording
                      : captured
                      ? context.strings.recordAgain
                      : context.strings.recordShortcut,
                ),
              ),
              if (armed)
                HyperlinkButton(
                  onPressed: _leave,
                  child: Text(context.strings.cancel),
                ),
              if (widget.clearable && captured && !armed)
                HyperlinkButton(
                  onPressed: () => widget.onChanged(''),
                  child: Text(context.strings.clearShortcut),
                ),
            ],
          ),
          if (armed) ...[
            const SizedBox(height: 8),
            Semantics(
              liveRegion: true,
              child: Text(
                hint.isEmpty ? context.strings.recordHint : hint,
                style: theme.typography.caption,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class ShortcutCheck extends StatefulWidget {
  final Future<Json> Function(String key) check;
  const ShortcutCheck({super.key, required this.check});
  @override
  State<ShortcutCheck> createState() => _ShortcutCheckState();
}

class _ShortcutCheckState extends State<ShortcutCheck> {
  String value = '', feedback = '';
  int revision = 0;
  bool busy = false, warning = false;

  Future<void> captured(String key) async {
    final id = ++revision;
    setState(() {
      value = key;
      busy = true;
      warning = false;
      feedback = '';
    });
    try {
      final details = await widget.check(key);
      if (!mounted || id != revision) return;
      setState(() {
        busy = false;
        warning = details['taken'] == true;
        feedback = warning
            ? context.strings.shortcutTaken
            : context.strings.shortcutAvailable;
      });
    } on Object catch (e) {
      if (!mounted || id != revision) return;
      setState(() {
        busy = false;
        warning = true;
        feedback = context.strings.errorText(e);
      });
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      ShortcutRecorder(value: value, onChanged: captured),
      if (busy || feedback.isNotEmpty) ...[
        const SizedBox(height: 8),
        Semantics(
          liveRegion: true,
          child: Row(
            children: [
              if (!busy)
                WindowsIcon(
                  warning ? WindowsIcons.warning : WindowsIcons.check_mark,
                  size: 14,
                ),
              if (!busy) const SizedBox(width: 8),
              Flexible(child: Text(busy ? context.strings.checking : feedback)),
            ],
          ),
        ),
      ],
    ],
  );
}
