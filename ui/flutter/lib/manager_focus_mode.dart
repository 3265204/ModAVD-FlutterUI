import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// Windows reports a mouse as "traditional" input by default. This app draws
/// the focus ring for keyboard navigation, but a pointer can take over
/// without moving or clearing the actual focus or the selected item.
class ManagerFocusMode extends StatefulWidget {
  const ManagerFocusMode({super.key, required this.child});

  final Widget child;

  @override
  State<ManagerFocusMode> createState() => _ManagerFocusModeState();
}

class _ManagerFocusModeState extends State<ManagerFocusMode> {
  final _focus = FocusManager.instance;
  late final FocusHighlightStrategy _prior;

  @override
  void initState() {
    super.initState();
    _prior = _focus.highlightStrategy;
    _showForKeyboard(false);
    GestureBinding.instance.pointerRouter.addGlobalRoute(_pointer);
    HardwareKeyboard.instance.addHandler(_key);
  }

  void _showForKeyboard(bool value) {
    final next = value
        ? FocusHighlightStrategy.alwaysTraditional
        : FocusHighlightStrategy.alwaysTouch;
    // Do not invalidate a Fluent control on every mouse movement.
    if (_focus.highlightStrategy != next) _focus.highlightStrategy = next;
  }

  void _pointer(PointerEvent event) {
    if (event is PointerDownEvent ||
        event is PointerSignalEvent ||
        (event is PointerHoverEvent || event is PointerMoveEvent) &&
            event.delta != Offset.zero) {
      _showForKeyboard(false);
    }
  }

  bool _key(KeyEvent event) {
    if (event is KeyDownEvent || event is KeyRepeatEvent) {
      final key = event.logicalKey;
      if (const [
        LogicalKeyboardKey.tab,
        LogicalKeyboardKey.arrowUp,
        LogicalKeyboardKey.arrowDown,
        LogicalKeyboardKey.arrowLeft,
        LogicalKeyboardKey.arrowRight,
        LogicalKeyboardKey.home,
        LogicalKeyboardKey.end,
        LogicalKeyboardKey.pageUp,
        LogicalKeyboardKey.pageDown,
        LogicalKeyboardKey.space,
        LogicalKeyboardKey.enter,
        LogicalKeyboardKey.contextMenu,
        LogicalKeyboardKey.escape,
      ].contains(key)) {
        _showForKeyboard(true);
      }
    }
    return false;
  }

  @override
  void dispose() {
    GestureBinding.instance.pointerRouter.removeGlobalRoute(_pointer);
    HardwareKeyboard.instance.removeHandler(_key);
    _focus.highlightStrategy = _prior;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
