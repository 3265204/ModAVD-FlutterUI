import 'package:fluent_ui/fluent_ui.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../state/classic_card_look.dart';
import '../state/classic_icons.dart';
import '../state/classic_notices.dart';
import '../state/classic_store.dart';
import '../state/classic_tokens.dart';
import 'classic_status_line.dart';

/// `.head` (46px) instance row header matching `index.html`, `app.css`, and `app.js`.
class ClassicHeadBar extends StatelessWidget {
  const ClassicHeadBar({
    super.key,
    required this.appWidth,
    required this.store,
    required this.cardLook,
    required this.notices,
    required this.noticeHandlers,
    required this.statusController,
    required this.isPicking,
    required this.layoutMenuOpen,
    required this.arrangingWindows,
    required this.layoutBtnKey,
    required this.onOpenLayoutMenu,
    required this.onArrangeWindows,
    required this.onTogglePicking,
    required this.onImportInstance,
    required this.onCancelImport,
    required this.onCreateInstance,
  });

  final double appWidth;
  final ClassicStore store;
  final ClassicCardLook cardLook;
  final ClassicNotices notices;
  final ClassicNoticeHandlers noticeHandlers;
  final ClassicStatusLineController statusController;
  final bool isPicking;
  final bool layoutMenuOpen;
  final bool arrangingWindows;
  final GlobalKey layoutBtnKey;

  final VoidCallback onOpenLayoutMenu;
  final VoidCallback onArrangeWindows;
  final VoidCallback onTogglePicking;
  final VoidCallback onImportInstance;
  final ValueChanged<String> onCancelImport;
  final VoidCallback onCreateInstance;

  @override
  Widget build(BuildContext context) {
    final t = ClassicTokensScope.of(context);
    final l10n = AppLocalizations.of(context);
    final list = store.list;
    final instances = store.instances;
    final none = list != null && instances.isEmpty;
    final failed = list == null && store.loadError != null;
    final hasCards = list != null && !none;
    final full = instances.length >= 9;

    final rootJob = store.lastJob(-1, runningOnly: true);
    final canImport = list != null && store.instanceArchiveOffered;
    final importing = canImport && rootJob?['kind'] == 'import-instance';
    final rootBusy = store.pending.containsKey(-1) || rootJob != null;

    final root = store.info?['root'] as Map<String, dynamic>? ?? list;
    final canArrangeWindows =
        hasCards && root?['arrange_windows_supported'] == true;

    final isEn = l10n.localeName.startsWith('en');
    final compactOps = appWidth <= (isEn ? 1100.0 : 980.0);

    return Container(
      height: 46,
      padding: const EdgeInsets.fromLTRB(20, 0, 18, 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Text(
            l10n.clTopInst,
            style: t.textStyle(size: 18, weight: FontWeight.w600),
          ),
          if (list != null) ...[
            const SizedBox(width: 8),
            Text(
              l10n.clUnitSets(instances.length),
              style: t.textStyle(
                size: 13,
                color: t.ink2,
                tabular: true,
              ),
            ),
          ],
          const SizedBox(width: 14),
          Expanded(
            child: Align(
              alignment: Alignment.centerLeft,
              child: ClassicStatusLinePill(
                appWidth: appWidth,
                store: store,
                cardLook: cardLook,
                notices: notices,
                handlers: noticeHandlers,
                controller: statusController,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (hasCards) ...[
                _HeadOpButton(
                  key: layoutBtnKey,
                  icon: 'layout',
                  label: l10n.clTopLayout,
                  tooltip: l10n.clTopLayout,
                  compact: compactOps,
                  expanded: layoutMenuOpen,
                  onTap: onOpenLayoutMenu,
                ),
                if (canArrangeWindows) ...[
                  const SizedBox(width: 2),
                  _HeadOpButton(
                    icon: 'windows',
                    label: l10n.clTopArrange,
                    tooltip: l10n.clTopArrange,
                    compact: compactOps,
                    disabled: arrangingWindows,
                    onTap: onArrangeWindows,
                  ),
                ],
                const SizedBox(width: 2),
                _HeadOpButton(
                  icon: 'select',
                  label: l10n.clTopPick,
                  tooltip: l10n.clTopPick,
                  compact: compactOps,
                  pressed: isPicking,
                  onTap: onTogglePicking,
                ),
              ],
              if (canImport && !importing) ...[
                const SizedBox(width: 2),
                _HeadOpButton(
                  icon: 'import',
                  label: l10n.clJobImportInstance,
                  tooltip: l10n.clJobImportInstance,
                  compact: compactOps,
                  disabled: rootBusy,
                  onTap: onImportInstance,
                ),
              ],
              if (importing && rootJob != null) ...[
                const SizedBox(width: 2),
                _HeadOpButton(
                  icon: 'x',
                  label: l10n.clArchiveCancel,
                  tooltip: l10n.clArchiveCancel,
                  compact: false,
                  onTap: () => onCancelImport(rootJob['id'] as String),
                ),
              ],
              if (!none && !failed) ...[
                const SizedBox(width: 10),
                _CreateMainButton(
                  label: l10n.clPageCreate,
                  disabled: full,
                  tooltip: full ? l10n.clTopFull : '',
                  onTap: onCreateInstance,
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _HeadOpButton extends StatefulWidget {
  const _HeadOpButton({
    super.key,
    required this.icon,
    required this.label,
    required this.tooltip,
    required this.compact,
    this.pressed = false,
    this.expanded = false,
    this.disabled = false,
    required this.onTap,
  });

  final String icon;
  final String label;
  final String tooltip;
  final bool compact;
  final bool pressed;
  final bool expanded;
  final bool disabled;
  final VoidCallback onTap;

  @override
  State<_HeadOpButton> createState() => _HeadOpButtonState();
}

class _HeadOpButtonState extends State<_HeadOpButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final t = ClassicTokensScope.of(context);
    final active = widget.pressed || widget.expanded;
    final bg = widget.disabled
        ? null
        : active
            ? t.segOn
            : _hovered
                ? t.hover
                : null;
    final fg = widget.disabled
        ? t.ink2
        : (active || _hovered)
            ? t.ink
            : t.ink2;

    return Tooltip(
      message: widget.tooltip,
      child: MouseRegion(
        cursor: widget.disabled ? SystemMouseCursors.basic : SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: GestureDetector(
          onTap: widget.disabled ? null : widget.onTap,
          child: Opacity(
            opacity: widget.disabled ? 0.4 : 1.0,
            child: Container(
              height: 32,
              padding: EdgeInsets.symmetric(
                horizontal: widget.compact ? 8 : 11,
              ),
              decoration: BoxDecoration(
                color: bg,
                borderRadius: BorderRadius.circular(ClassicTokens.rCtl),
                boxShadow: active ? t.shadow1 : null,
                border: t.highContrast && active
                    ? Border.all(color: t.hcHighlight ?? t.coral, width: 2)
                    : null,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ClassicIcon(widget.icon, size: 18, color: fg),
                  if (!widget.compact) ...[
                    const SizedBox(width: 7),
                    Text(
                      widget.label,
                      style: t.textStyle(size: 13, color: fg),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CreateMainButton extends StatefulWidget {
  const _CreateMainButton({
    required this.label,
    required this.disabled,
    required this.tooltip,
    required this.onTap,
  });

  final String label;
  final bool disabled;
  final String tooltip;
  final VoidCallback onTap;

  @override
  State<_CreateMainButton> createState() => _CreateMainButtonState();
}

class _CreateMainButtonState extends State<_CreateMainButton> {
  bool _hovered = false;
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final t = ClassicTokensScope.of(context);
    final bg = widget.disabled
        ? t.press
        : _hovered
            ? t.coralHover
            : t.coral;
    final fg = widget.disabled ? t.ink2 : t.onCoral;

    Widget btn = MouseRegion(
      cursor: widget.disabled ? SystemMouseCursors.basic : SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() {
        _hovered = false;
        _pressed = false;
      }),
      child: GestureDetector(
        onTapDown: widget.disabled ? null : (_) => setState(() => _pressed = true),
        onTapCancel: () => setState(() => _pressed = false),
        onTapUp: (_) => setState(() => _pressed = false),
        onTap: widget.disabled ? null : widget.onTap,
        child: Transform.scale(
          scale: _pressed && !widget.disabled ? 0.97 : 1.0,
          child: Container(
            height: 36,
            padding: const EdgeInsets.fromLTRB(13, 0, 17, 0),
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                ClassicIcon(
                  'plus',
                  size: 18,
                  strokeWidth: 2.3,
                  color: fg,
                ),
                const SizedBox(width: 7),
                Text(
                  widget.label,
                  style: t.textStyle(
                    size: 13,
                    weight: FontWeight.w600,
                    color: fg,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    if (widget.tooltip.isNotEmpty) {
      btn = Tooltip(message: widget.tooltip, child: btn);
    }
    return btn;
  }
}
