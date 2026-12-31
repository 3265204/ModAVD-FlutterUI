import 'dart:math' as math;

import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter/services.dart';

import '../state/classic_icons.dart';
import '../state/classic_tokens.dart';

/// Menu item entries matching `ui.js` (`openMenu` / `fillMenu`).
sealed class ClassicMenuEntry {
  const ClassicMenuEntry();
}

class ClassicMenuSeparator extends ClassicMenuEntry {
  const ClassicMenuSeparator();
}

class ClassicMenuAction extends ClassicMenuEntry {
  const ClassicMenuAction({
    required this.label,
    required this.onTap,
    this.icon = '',
    this.hint = '',
    this.tooltip = '',
    this.checked,
    this.disabled = false,
    this.danger = false,
  });

  final String label;
  final VoidCallback onTap;
  final String icon;
  final String hint;
  final String tooltip;
  final bool? checked;
  final bool disabled;
  final bool danger;
}

class ClassicMenuChoice {
  const ClassicMenuChoice({
    required this.label,
    required this.checked,
    required this.onTap,
  });

  final String label;
  final bool checked;
  final VoidCallback onTap;
}

class ClassicMenuChoicesRow extends ClassicMenuEntry {
  const ClassicMenuChoicesRow({
    required this.label,
    required this.choices,
  });

  final String label;
  final List<ClassicMenuChoice> choices;
}

class ClassicMenuCheckItem {
  const ClassicMenuCheckItem({
    required this.key,
    required this.label,
    required this.checked,
    required this.onToggle,
    this.lead,
    this.hint = '',
    this.tooltip = '',
    this.apart = false,
  });

  final String key;
  final String label;
  final bool checked;
  final bool Function() onToggle;
  final Widget? lead;
  final String hint;
  final String tooltip;
  final bool apart;
}

class ClassicMenuCheckList extends ClassicMenuEntry {
  const ClassicMenuCheckList({
    required this.label,
    this.note = '',
    required this.items,
  });

  final String label;
  final String note;
  final List<ClassicMenuCheckItem> items;
}

/// Controller for Classic floating context menus (`.menu` in `app.css` / `ui.js`).
class ClassicMenuController extends ChangeNotifier {
  GlobalKey? _anchorKey;
  Rect? _anchorRect;
  List<ClassicMenuEntry> _entries = const [];
  bool _startAligned = false;
  VoidCallback? _onRestoreFocus;
  int _revision = 0;

  bool get isOpen => _entries.isNotEmpty && (_anchorKey != null || _anchorRect != null);
  GlobalKey? get anchorKey => _anchorKey;
  List<ClassicMenuEntry> get entries => _entries;
  bool get startAligned => _startAligned;
  int get revision => _revision;

  bool isOpenFor(GlobalKey key) => isOpen && identical(_anchorKey, key);

  Rect? resolveAnchorRect(BuildContext overlayContext) {
    final keyCtx = _anchorKey?.currentContext;
    final overlayBox = overlayContext.findRenderObject();
    if (keyCtx != null && overlayBox is RenderBox) {
      final box = keyCtx.findRenderObject();
      if (box is RenderBox && box.attached && box.hasSize) {
        final topLeft = box.localToGlobal(Offset.zero, ancestor: overlayBox);
        return topLeft & box.size;
      }
    }
    return _anchorRect;
  }

  void open({
    GlobalKey? anchorKey,
    Rect? anchorRect,
    required List<ClassicMenuEntry> entries,
    bool startAligned = false,
    VoidCallback? onRestoreFocus,
  }) {
    if (anchorKey != null && isOpenFor(anchorKey)) {
      close(restoreFocus: true);
      return;
    }
    _anchorKey = anchorKey;
    _anchorRect = anchorRect;
    _entries = entries;
    _startAligned = startAligned;
    _onRestoreFocus = onRestoreFocus;
    _revision++;
    notifyListeners();
  }

  void refresh(GlobalKey anchorKey, List<ClassicMenuEntry> entries) {
    if (!isOpenFor(anchorKey)) return;
    _entries = entries;
    _revision++;
    notifyListeners();
  }

  void close({bool restoreFocus = false}) {
    if (!isOpen) return;
    final cb = restoreFocus ? _onRestoreFocus : null;
    _anchorKey = null;
    _anchorRect = null;
    _entries = const [];
    _onRestoreFocus = null;
    _revision++;
    notifyListeners();
    cb?.call();
  }
}

/// Overlay layer rendering the currently open [ClassicMenuController] menu.
class ClassicMenuOverlay extends StatefulWidget {
  const ClassicMenuOverlay({
    super.key,
    required this.controller,
  });

  final ClassicMenuController controller;

  @override
  State<ClassicMenuOverlay> createState() => _ClassicMenuOverlayState();
}

class _ClassicMenuOverlayState extends State<ClassicMenuOverlay> {
  final ScrollController _listScroll = ScrollController();
  final FocusScopeNode _menuFocus = FocusScopeNode(debugLabel: 'ClassicMenu');
  int _lastRev = -1;

  @override
  void dispose() {
    _listScroll.dispose();
    _menuFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = ClassicTokensScope.of(context);
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        if (!widget.controller.isOpen) {
          return const SizedBox.shrink();
        }
        final rect = widget.controller.resolveAnchorRect(context);
        if (rect == null) return const SizedBox.shrink();

        if (_lastRev != widget.controller.revision) {
          _lastRev = widget.controller.revision;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted && widget.controller.isOpen && !_menuFocus.hasFocus) {
              _menuFocus.requestFocus();
            }
          });
        }

        final screenSize = MediaQuery.sizeOf(context);
        final hasList = widget.controller.entries.any(
          (e) => e is ClassicMenuCheckList,
        );
        final hasHints = widget.controller.entries.any(
          (e) => e is ClassicMenuAction && e.hint.isNotEmpty,
        );
        final availBelow = math.max(100.0, screenSize.height - rect.bottom - 14);
        final availAbove = math.max(100.0, rect.top - 14);
        final openUp = availBelow < 220 && availAbove > availBelow;
        final maxH = (openUp ? availAbove : availBelow).clamp(120.0, 520.0);

        const minW = 220.0;
        final maxW = math.max(minW, screenSize.width - 16.0);
        final estWidth = hasList ? 276.0 : (hasHints ? 300.0 : 256.0);
        final menuW = estWidth.clamp(minW, maxW).toDouble();

        final rawLeft = widget.controller.startAligned
            ? rect.left
            : rect.right - menuW;
        final left = rawLeft.clamp(8.0, math.max(8.0, screenSize.width - menuW - 8.0)).toDouble();

        return Positioned.fill(
          child: Stack(
            children: [
              // Click outside barrier
              Listener(
                behavior: HitTestBehavior.translucent,
                onPointerDown: (_) => widget.controller.close(restoreFocus: false),
                child: const SizedBox.expand(),
              ),
              Positioned(
                left: left,
                top: openUp ? null : rect.bottom + 6,
                bottom: openUp ? screenSize.height - rect.top + 6 : null,
                child: FocusScope(
                  node: _menuFocus,
                  onKeyEvent: (_, event) {
                    if (event is KeyDownEvent &&
                        event.logicalKey == LogicalKeyboardKey.escape) {
                      widget.controller.close(restoreFocus: true);
                      return KeyEventResult.handled;
                    }
                    if (event is KeyDownEvent &&
                        event.logicalKey == LogicalKeyboardKey.tab) {
                      widget.controller.close(restoreFocus: false);
                      return KeyEventResult.ignored;
                    }
                    return KeyEventResult.ignored;
                  },
                  child: _ClassicMenuSurface(
                    tokens: t,
                    minWidth: minW,
                    maxWidth: maxW,
                    maxHeight: maxH,
                    entries: widget.controller.entries,
                    listScroll: _listScroll,
                    onCloseAfterRun: () =>
                        widget.controller.close(restoreFocus: true),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _ClassicMenuSurface extends StatelessWidget {
  const _ClassicMenuSurface({
    required this.tokens,
    required this.minWidth,
    required this.maxWidth,
    required this.maxHeight,
    required this.entries,
    required this.listScroll,
    required this.onCloseAfterRun,
  });

  final ClassicTokens tokens;
  final double minWidth;
  final double maxWidth;
  final double maxHeight;
  final List<ClassicMenuEntry> entries;
  final ScrollController listScroll;
  final VoidCallback onCloseAfterRun;

  @override
  Widget build(BuildContext context) {
    final cleaned = <ClassicMenuEntry>[];
    for (final entry in entries) {
      if (entry is ClassicMenuSeparator) {
        if (cleaned.isEmpty || cleaned.last is ClassicMenuSeparator) continue;
      }
      cleaned.add(entry);
    }
    if (cleaned.isNotEmpty && cleaned.last is ClassicMenuSeparator) {
      cleaned.removeLast();
    }

    return ConstrainedBox(
      constraints: BoxConstraints(
        minWidth: minWidth,
        maxWidth: math.min(340.0, maxWidth),
        maxHeight: maxHeight,
      ),
      child: Container(
        padding: const EdgeInsets.all(7),
        decoration: BoxDecoration(
          color: tokens.panel,
          borderRadius: BorderRadius.circular(ClassicTokens.rTile),
          boxShadow: tokens.shadow3,
          border: tokens.highContrast
              ? Border.all(color: tokens.line2)
              : tokens.darkInnerBorder3 != null
                  ? Border.all(color: tokens.darkInnerBorder3!)
                  : null,
        ),
        child: IntrinsicWidth(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final entry in cleaned) _buildEntry(context, entry),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEntry(BuildContext context, ClassicMenuEntry entry) {
    switch (entry) {
      case ClassicMenuSeparator():
        return Container(
          height: 1,
          margin: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
          color: tokens.highContrast ? tokens.ink : tokens.line,
        );
      case ClassicMenuAction():
        return _MenuActionRow(
          entry: entry,
          tokens: tokens,
          onActivate: () {
            onCloseAfterRun();
            entry.onTap();
          },
        );
      case ClassicMenuChoicesRow():
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(11, 7, 11, 4),
              child: Text(
                entry.label,
                style: tokens.textStyle(
                  size: 12,
                  color: tokens.ink3,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 2, 4, 4),
              child: Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  color: tokens.well,
                  borderRadius: BorderRadius.circular(ClassicTokens.rCtl),
                  border: tokens.highContrast
                      ? Border.all(color: tokens.line)
                      : null,
                ),
                child: Row(
                  children: [
                    for (final c in entry.choices)
                      Expanded(
                        child: _MenuChoiceButton(
                          choice: c,
                          tokens: tokens,
                          onActivate: () {
                            onCloseAfterRun();
                            c.onTap();
                          },
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        );
      case ClassicMenuCheckList():
        return Flexible(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(11, 7, 11, 4),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        entry.label,
                        style: tokens.textStyle(
                          size: 12,
                          color: tokens.ink3,
                        ),
                      ),
                    ),
                    if (entry.note.isNotEmpty)
                      Text(
                        entry.note,
                        style: tokens.textStyle(
                          size: 12,
                          color: tokens.ink3,
                          tabular: true,
                        ),
                      ),
                  ],
                ),
              ),
              Flexible(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 280),
                  child: SingleChildScrollView(
                    controller: listScroll,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (var i = 0; i < entry.items.length; i++) ...[
                          if (i > 0 && entry.items[i].apart)
                            Container(
                              height: 1,
                              margin: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 5,
                              ),
                              color: tokens.highContrast
                                  ? tokens.ink
                                  : tokens.line,
                            ),
                          _MenuCheckRow(
                            item: entry.items[i],
                            tokens: tokens,
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
    }
  }
}

class _MenuActionRow extends StatefulWidget {
  const _MenuActionRow({
    required this.entry,
    required this.tokens,
    required this.onActivate,
  });

  final ClassicMenuAction entry;
  final ClassicTokens tokens;
  final VoidCallback onActivate;

  @override
  State<_MenuActionRow> createState() => _MenuActionRowState();
}

class _MenuActionRowState extends State<_MenuActionRow> {
  bool _hovered = false;
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final t = widget.tokens;
    final e = widget.entry;
    final isChecked = e.checked == true;
    final bg = e.disabled
        ? null
        : isChecked
            ? t.coralTint
            : (_hovered || _focused)
                ? (e.danger ? t.alarmTint : t.hover)
                : null;
    final fg = e.disabled
        ? t.ink3
        : e.danger
            ? t.alarm
            : isChecked
                ? t.coralInk
                : t.ink;
    final iconColor = e.disabled
        ? t.ink3
        : e.danger
            ? t.alarm
            : isChecked
                ? t.coralInk
                : t.ink2;

    Widget child = Focus(
      onFocusChange: (f) => setState(() => _focused = f),
      onKeyEvent: (_, event) {
        if (!e.disabled &&
            event is KeyDownEvent &&
            (event.logicalKey == LogicalKeyboardKey.enter ||
                event.logicalKey == LogicalKeyboardKey.space)) {
          widget.onActivate();
          return KeyEventResult.handled;
        }
        return KeyEventResult.ignored;
      },
      child: MouseRegion(
        cursor: e.disabled ? SystemMouseCursors.basic : SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: GestureDetector(
          onTap: e.disabled ? null : widget.onActivate,
          child: Opacity(
            opacity: e.disabled ? 0.45 : 1.0,
            child: Container(
              constraints: const BoxConstraints(minHeight: 34),
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
              decoration: BoxDecoration(
                color: bg,
                borderRadius: BorderRadius.circular(ClassicTokens.rCtl),
                border: t.highContrast && isChecked
                    ? Border.all(color: t.hcHighlight ?? t.coral, width: 2)
                    : null,
              ),
              child: Row(
                children: [
                  if (e.icon.isNotEmpty) ...[
                    ClassicIcon(e.icon, size: 17, color: iconColor),
                    const SizedBox(width: 11),
                  ],
                  Flexible(
                    fit: e.hint.isEmpty ? FlexFit.tight : FlexFit.loose,
                    flex: 1,
                    child: Text(
                      e.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: t.textStyle(
                        size: 13,
                        weight: FontWeight.w400,
                        color: fg,
                      ),
                    ),
                  ),
                  if (e.hint.isNotEmpty) ...[
                    const SizedBox(width: 14),
                    Expanded(
                      flex: 2,
                      child: Text(
                        e.hint,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.end,
                        style: t.textStyle(
                          size: 12,
                          color: isChecked ? t.coralInk : t.ink3,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );

    if (e.tooltip.isNotEmpty) {
      child = Tooltip(message: e.tooltip, child: child);
    }
    return child;
  }
}

class _MenuChoiceButton extends StatefulWidget {
  const _MenuChoiceButton({
    required this.choice,
    required this.tokens,
    required this.onActivate,
  });

  final ClassicMenuChoice choice;
  final ClassicTokens tokens;
  final VoidCallback onActivate;

  @override
  State<_MenuChoiceButton> createState() => _MenuChoiceButtonState();
}

class _MenuChoiceButtonState extends State<_MenuChoiceButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final t = widget.tokens;
    final c = widget.choice;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onActivate,
        child: Container(
          height: 29,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          decoration: BoxDecoration(
            color: c.checked
                ? t.segOn
                : _hovered
                    ? t.hover
                    : null,
            borderRadius: BorderRadius.circular(8),
            boxShadow: c.checked ? t.shadow1 : null,
            border: t.highContrast && c.checked
                ? Border.all(color: t.hcHighlight ?? t.coral, width: 2)
                : null,
          ),
          alignment: Alignment.center,
          child: Text(
            c.label,
            style: t.textStyle(
              size: 12.5,
              color: c.checked
                  ? t.ink
                  : _hovered
                      ? t.ink
                      : t.ink2,
            ),
          ),
        ),
      ),
    );
  }
}

class _MenuCheckRow extends StatefulWidget {
  const _MenuCheckRow({
    required this.item,
    required this.tokens,
  });

  final ClassicMenuCheckItem item;
  final ClassicTokens tokens;

  @override
  State<_MenuCheckRow> createState() => _MenuCheckRowState();
}

class _MenuCheckRowState extends State<_MenuCheckRow> {
  bool _hovered = false;
  late bool _checked = widget.item.checked;

  @override
  void didUpdateWidget(_MenuCheckRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.item.checked != widget.item.checked) {
      _checked = widget.item.checked;
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.tokens;
    final it = widget.item;
    Widget row = MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: () {
          setState(() => _checked = it.onToggle());
        },
        child: Container(
          constraints: const BoxConstraints(minHeight: 34),
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
          decoration: BoxDecoration(
            color: _hovered ? t.hover : null,
            borderRadius: BorderRadius.circular(ClassicTokens.rCtl),
          ),
          child: Row(
            children: [
              if (it.lead != null) ...[
                it.lead!,
                const SizedBox(width: 11),
              ],
              Expanded(
                child: Text(
                  it.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t.textStyle(size: 13, color: t.ink),
                ),
              ),
              if (it.hint.isNotEmpty) ...[
                const SizedBox(width: 8),
                Text(
                  it.hint,
                  style: t.textStyle(size: 12, color: t.ink3),
                ),
              ],
              const SizedBox(width: 8),
              Container(
                width: 18,
                height: 18,
                decoration: BoxDecoration(
                  color: _checked ? t.coral : null,
                  borderRadius: BorderRadius.circular(6),
                  border: _checked
                      ? null
                      : Border.all(color: t.fieldLine, width: 1.5),
                ),
                child: _checked
                    ? Center(
                        child: ClassicIcon(
                          'check',
                          size: 13,
                          strokeWidth: 2.4,
                          color: t.onCoral,
                        ),
                      )
                    : null,
              ),
            ],
          ),
        ),
      ),
    );
    if (it.tooltip.isNotEmpty) {
      row = Tooltip(message: it.tooltip, child: row);
    }
    return row;
  }
}

/// Inline `.ask` confirmation panel used inside panes/cards (`app.css`).
class ClassicInlineAsk extends StatelessWidget {
  const ClassicInlineAsk({
    super.key,
    required this.message,
    required this.cancelLabel,
    required this.confirmLabel,
    required this.onCancel,
    required this.onConfirm,
    this.isDanger = false,
    this.isBadSurface = false,
    this.alignLeft = false,
    this.disabled = false,
    this.extra,
  });

  final String message;
  final String cancelLabel;
  final String confirmLabel;
  final VoidCallback onCancel;
  final VoidCallback onConfirm;
  final bool isDanger;
  final bool isBadSurface;
  final bool alignLeft;
  final bool disabled;
  final Widget? extra;

  @override
  Widget build(BuildContext context) {
    final t = ClassicTokensScope.of(context);
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8),
      padding: const EdgeInsets.fromLTRB(14, 13, 14, 14),
      decoration: BoxDecoration(
        color: isBadSurface ? t.alarmTint : t.well,
        borderRadius: BorderRadius.circular(14),
        border: t.highContrast ? Border.all(color: t.line2) : null,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (extra != null) ...[
            extra!,
            const SizedBox(height: 10),
          ],
          Text(
            message,
            style: t.textStyle(size: 13, height: 1.45),
          ),
          const SizedBox(height: 11),
          Row(
            mainAxisAlignment:
                alignLeft ? MainAxisAlignment.start : MainAxisAlignment.end,
            children: [
              _AskButton(
                label: cancelLabel,
                background: t.tile,
                hoverBackground: t.well2,
                foreground: t.ink,
                disabled: disabled,
                onTap: onCancel,
              ),
              const SizedBox(width: 8),
              _AskButton(
                label: confirmLabel,
                background: isDanger ? t.alarm : t.coral,
                hoverBackground: isDanger
                    ? t.alarm.withValues(alpha: 0.88)
                    : t.coralHover,
                foreground: isDanger ? t.onAlarm : t.onCoral,
                bold: true,
                disabled: disabled,
                onTap: onConfirm,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _AskButton extends StatefulWidget {
  const _AskButton({
    required this.label,
    required this.background,
    required this.hoverBackground,
    required this.foreground,
    required this.onTap,
    this.bold = false,
    this.disabled = false,
  });

  final String label;
  final Color background;
  final Color hoverBackground;
  final Color foreground;
  final VoidCallback onTap;
  final bool bold;
  final bool disabled;

  @override
  State<_AskButton> createState() => _AskButtonState();
}

class _AskButtonState extends State<_AskButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: widget.disabled ? SystemMouseCursors.basic : SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.disabled ? null : widget.onTap,
        child: Opacity(
          opacity: widget.disabled ? 0.45 : 1.0,
          child: Container(
            height: 32,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              color: _hovered && !widget.disabled
                  ? widget.hoverBackground
                  : widget.background,
              borderRadius: BorderRadius.circular(ClassicTokens.rCtl),
            ),
            alignment: Alignment.center,
            child: Text(
              widget.label,
              style: ClassicTokensScope.of(context).textStyle(
                size: 13,
                weight: widget.bold ? FontWeight.w600 : FontWeight.w400,
                color: widget.foreground,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
