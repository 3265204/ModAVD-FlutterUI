import 'package:fluent_ui/fluent_ui.dart';

import '../../../brand.dart';
import '../../../domain/values.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../state/classic_icons.dart';
import '../state/classic_store.dart';
import '../state/classic_tokens.dart';

/// `.top` (46px) header bar matching `index.html`, `app.css`, `app.js`,
/// `panels.js`, `update.js`, and `window-ui.js`.
///
/// Strictly omits `phoneChip` per API v1 third-party boundary (`SPEC.md` §1.3).
class ClassicTopBar extends StatelessWidget {
  const ClassicTopBar({
    super.key,
    required this.appWidth,
    required this.connected,
    required this.store,
    required this.themePreference,
    required this.activePaneKind,
    required this.customFrame,
    required this.zoomed,
    required this.maxHover,
    required this.maxPressed,
    this.titleBarKey,
    this.leftHeaderKey,
    this.endHeaderKey,
    this.minCaptionKey,
    this.maxCaptionKey,
    this.closeCaptionKey,
    this.compChipKey,
    this.feedbackChipKey,
    this.settingsChipKey,
    this.onOpenHomepage,
    this.onOpenUpdate,
    this.onTogglePane,
    this.onSelectTheme,
    this.onWindowCommand,
  });

  final double appWidth;
  final bool connected;
  final ClassicStore store;
  final String themePreference; // 'system' | 'light' | 'dark'
  final String? activePaneKind; // 'comp' | 'feed' | 'set' | ...
  final bool customFrame;
  final bool zoomed;
  final bool maxHover;
  final bool maxPressed;

  final GlobalKey? titleBarKey;
  final GlobalKey? leftHeaderKey;
  final GlobalKey? endHeaderKey;
  final GlobalKey? minCaptionKey;
  final GlobalKey? maxCaptionKey;
  final GlobalKey? closeCaptionKey;

  final GlobalKey? compChipKey;
  final GlobalKey? feedbackChipKey;
  final GlobalKey? settingsChipKey;

  final VoidCallback? onOpenHomepage;
  final VoidCallback? onOpenUpdate;
  final ValueChanged<String>? onTogglePane;
  final ValueChanged<String>? onSelectTheme;
  final ValueChanged<String>? onWindowCommand;

  @override
  Widget build(BuildContext context) {
    final t = ClassicTokensScope.of(context);
    final l10n = AppLocalizations.of(context);
    final root = obj(store.info?['root']);
    final fallbackRoot = store.list;
    final ver = val(root['version'], val(fallbackRoot?['version']));
    final canOpenHome = connected && root['homepage_supported'] == true;
    final updateInfo = store.manager.update;
    final updateAvailable = connected && (updateInfo?.available == true);
    final latestVer = (updateInfo?.latest ?? '').replaceFirst(RegExp(r'^v'), '');
    final compactTop = appWidth <= 1040;
    final hideVer = appWidth <= 760 || !connected || ver.isEmpty;

    final rootBlocked = connected && store.rootBlocked;
    final compTooltip = _componentsTooltip(l10n, store.check, rootBlocked);

    return Container(
      key: titleBarKey,
      height: 46,
      padding: EdgeInsets.only(left: 18, right: customFrame ? 0 : 18),
      color: t.desk,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          KeyedSubtree(
            key: leftHeaderKey,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _BrandLink(
                  enabled: canOpenHome,
                  tooltip: canOpenHome ? l10n.clTopHome : '',
                  onTap: onOpenHomepage,
                ),
                if (!hideVer) ...[
                  const SizedBox(width: 9),
                  Text(
                    ver,
                    style: t.textStyle(
                      size: 12,
                      color: t.ink2,
                      tabular: true,
                    ),
                  ),
                ],
                if (updateAvailable) ...[
                  const SizedBox(width: 9),
                  _UpdatePill(
                    label: l10n.clTopUpdate,
                    tooltip: latestVer.isNotEmpty
                        ? l10n.clTopNewer(latestVer)
                        : l10n.clTopUpdate,
                    onTap: onOpenUpdate,
                  ),
                ],
              ],
            ),
          ),
          Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.translucent,
              onPanStart:
                  customFrame ? (_) => onWindowCommand?.call('drag') : null,
              onDoubleTap: () => onWindowCommand?.call('maximize'),
              child: const SizedBox.expand(),
            ),
          ),
          KeyedSubtree(
            key: endHeaderKey,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (connected) ...[
                  _TopChip(
                    key: compChipKey,
                    icon: 'puzzle',
                    label: l10n.clPageComp,
                    tooltip: compTooltip,
                    compact: compactTop,
                    expanded: activePaneKind == 'comp',
                    alarm: rootBlocked,
                    onTap: () => onTogglePane?.call('comp'),
                  ),
                  const SizedBox(width: 2),
                  _TopChip(
                    key: feedbackChipKey,
                    icon: 'feedback',
                    label: l10n.clPageFeed,
                    tooltip: l10n.clPageFeed,
                    compact: compactTop,
                    expanded: activePaneKind == 'feed',
                    onTap: () => onTogglePane?.call('feed'),
                  ),
                  const SizedBox(width: 2),
                  _TopChip(
                    key: settingsChipKey,
                    icon: 'gear',
                    label: l10n.clPageSet,
                    tooltip: l10n.clPageSet,
                    compact: compactTop,
                    expanded: activePaneKind == 'set',
                    onTap: () => onTogglePane?.call('set'),
                  ),
                  const SizedBox(width: 4),
                ],
                _ThemeSegmented(
                  value: themePreference,
                  onSelect: onSelectTheme,
                ),
              ],
            ),
          ),
          if (customFrame) ...[
            const SizedBox(width: 8),
            _WindowControls(
              minKey: minCaptionKey,
              maxKey: maxCaptionKey,
              closeKey: closeCaptionKey,
              zoomed: zoomed,
              maxHover: maxHover,
              maxPressed: maxPressed,
              onCommand: onWindowCommand,
            ),
          ],
        ],
      ),
    );
  }

  static String _componentsTooltip(
    AppLocalizations l10n,
    Json? check,
    bool blocked,
  ) {
    if (!blocked || check == null) return l10n.clPageComp;
    final missing = <String>[];
    final reqs = rows(check['components']);
    for (final c in reqs) {
      if (c['optional'] != true && c['installed'] != true) {
        missing.add(_partName(l10n, val(c['id']), val(c['title'])));
      }
    }
    final failed = <String>[];
    for (final x in rows(check['items'])) {
      if (x['blocking'] == true &&
          x['ok'] == false &&
          !(x['id'] == 'components' && missing.isNotEmpty)) {
        final name = _itemName(l10n, val(x['id']), val(x['title']));
        failed.add(l10n.clCompFailed(name));
      }
    }
    final sep = l10n.localeName.startsWith('en') ? ', ' : '、';
    final endSep = l10n.localeName.startsWith('en') ? '. ' : '。';
    final parts = <String>[
      l10n.clCompCant,
      if (missing.isNotEmpty) l10n.clCompMissing(missing.join(sep)),
      ...failed,
    ];
    return '${l10n.clPageComp} · ${parts.join(endSep)}';
  }

  static String _partName(AppLocalizations l10n, String id, String fallback) =>
      switch (id) {
        'platform-tools' => l10n.clCompPartTools,
        'emulator' => l10n.clCompPartEmulator,
        'system-image' => l10n.clCompPartImage,
        'system-image-classic' => l10n.clCompPartClassicImage,
        _ => fallback.isNotEmpty ? fallback : id,
      };

  static String _itemName(AppLocalizations l10n, String id, String fallback) =>
      switch (id) {
        'path' => l10n.clCompItemPath,
        'components' => l10n.clCompItemComponents,
        'emulator' || 'emulator-next' => l10n.clCompItemEmulator,
        'acceleration' || 'acceleration-next' => l10n.clCompItemAcceleration,
        'vulkan' => l10n.clCompItemVulkan,
        'disk' => l10n.clCompItemDisk,
        'clock' => l10n.clCompItemClock,
        _ => fallback.isNotEmpty ? fallback : id,
      };
}

class _BrandLink extends StatefulWidget {
  const _BrandLink({
    required this.enabled,
    required this.tooltip,
    this.onTap,
  });

  final bool enabled;
  final String tooltip;
  final VoidCallback? onTap;

  @override
  State<_BrandLink> createState() => _BrandLinkState();
}

class _BrandLinkState extends State<_BrandLink> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final t = ClassicTokensScope.of(context);
    final child = MouseRegion(
      cursor: widget.enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.enabled ? widget.onTap : null,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(ClassicTokens.rSm),
              child: Image.asset(
                'assets/modavd-icon-32.png',
                width: 26,
                height: 26,
                filterQuality: FilterQuality.high,
              ),
            ),
            const SizedBox(width: 9),
            Text(
              ModAvdBrand.appName,
              style: t.textStyle(
                size: 14,
                weight: FontWeight.w600,
              ).copyWith(
                letterSpacing: 0.14,
                decoration: widget.enabled && _hovered
                    ? TextDecoration.underline
                    : TextDecoration.none,
              ),
            ),
          ],
        ),
      ),
    );
    if (widget.tooltip.isNotEmpty) {
      return Tooltip(message: widget.tooltip, child: child);
    }
    return child;
  }
}

class _UpdatePill extends StatefulWidget {
  const _UpdatePill({
    required this.label,
    required this.tooltip,
    this.onTap,
  });

  final String label;
  final String tooltip;
  final VoidCallback? onTap;

  @override
  State<_UpdatePill> createState() => _UpdatePillState();
}

class _UpdatePillState extends State<_UpdatePill> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final t = ClassicTokensScope.of(context);
    return Tooltip(
      message: widget.tooltip,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: GestureDetector(
          onTap: widget.onTap,
          child: Container(
            height: 22,
            padding: const EdgeInsets.symmetric(horizontal: 9),
            decoration: BoxDecoration(
              color: _hovered ? t.coralTint2 : t.coralTint,
              borderRadius: BorderRadius.circular(11),
            ),
            alignment: Alignment.center,
            child: Text(
              widget.label,
              style: t.textStyle(size: 12, color: t.coralInk),
            ),
          ),
        ),
      ),
    );
  }
}

class _TopChip extends StatefulWidget {
  const _TopChip({
    super.key,
    required this.icon,
    required this.label,
    required this.tooltip,
    required this.compact,
    required this.expanded,
    this.alarm = false,
    this.onTap,
  });

  final String icon;
  final String label;
  final String tooltip;
  final bool compact;
  final bool expanded;
  final bool alarm;
  final VoidCallback? onTap;

  @override
  State<_TopChip> createState() => _TopChipState();
}

class _TopChipState extends State<_TopChip>
    with SingleTickerProviderStateMixin {
  bool _hovered = false;
  late final AnimationController _pulse;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    );
    if (widget.alarm) _pulse.repeat(reverse: true);
  }

  @override
  void didUpdateWidget(_TopChip oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.alarm != oldWidget.alarm) {
      if (widget.alarm) {
        _pulse.repeat(reverse: true);
      } else {
        _pulse.stop();
        _pulse.value = 0;
      }
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = ClassicTokensScope.of(context);
    final disableAnim = MediaQuery.disableAnimationsOf(context);
    final bg = widget.alarm
        ? t.alarmTint
        : widget.expanded
            ? t.segOn
            : _hovered
                ? t.hover
                : null;
    final fg = widget.alarm
        ? t.alarm
        : (widget.expanded || _hovered)
            ? t.ink
            : t.ink2;

    Widget chip = MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedBuilder(
          animation: _pulse,
          builder: (context, child) {
            final ringAlpha = widget.alarm
                ? (disableAnim ? 0.34 : 0.34 * _pulse.value)
                : 0.0;
            return Container(
              height: 32,
              padding: EdgeInsets.symmetric(
                horizontal: widget.compact ? 8 : 11,
              ),
              decoration: BoxDecoration(
                color: bg,
                borderRadius: BorderRadius.circular(ClassicTokens.rCtl),
                border: widget.alarm
                    ? Border.all(color: t.alarm)
                    : (t.highContrast && widget.expanded
                        ? Border.all(color: t.hcHighlight ?? t.coral, width: 2)
                        : null),
                boxShadow: widget.alarm && ringAlpha > 0
                    ? [
                        BoxShadow(
                          color: t.alarm.withValues(alpha: ringAlpha),
                          spreadRadius: disableAnim ? 3 : 5 * _pulse.value,
                        ),
                      ]
                    : widget.expanded
                        ? t.shadow1
                        : null,
              ),
              child: child,
            );
          },
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              ClassicIcon(widget.icon, size: 18, color: fg),
              if (!widget.compact) ...[
                const SizedBox(width: 7),
                Text(
                  widget.label,
                  style: t.textStyle(
                    size: 13,
                    weight: widget.alarm ? FontWeight.w600 : FontWeight.w400,
                    color: fg,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );

    if (widget.tooltip.isNotEmpty) {
      chip = Tooltip(message: widget.tooltip, child: chip);
    }
    return chip;
  }
}

class _ThemeSegmented extends StatelessWidget {
  const _ThemeSegmented({
    required this.value,
    this.onSelect,
  });

  final String value;
  final ValueChanged<String>? onSelect;

  @override
  Widget build(BuildContext context) {
    final t = ClassicTokensScope.of(context);
    final l10n = AppLocalizations.of(context);
    final items = [
      ('system', 'auto', l10n.clTopSys),
      ('light', 'sun', l10n.clTopLight),
      ('dark', 'moon', l10n.clTopDark),
    ];

    return Container(
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: t.hover,
        borderRadius: BorderRadius.circular(ClassicTokens.rCtl),
        border: t.highContrast ? Border.all(color: t.line) : null,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < items.length; i++) ...[
            if (i > 0) const SizedBox(width: 1),
            _ThemeSegButton(
              icon: items[i].$2,
              tooltip: items[i].$3,
              selected: value == items[i].$1,
              onTap: () => onSelect?.call(items[i].$1),
            ),
          ],
        ],
      ),
    );
  }
}

class _ThemeSegButton extends StatefulWidget {
  const _ThemeSegButton({
    required this.icon,
    required this.tooltip,
    required this.selected,
    required this.onTap,
  });

  final String icon;
  final String tooltip;
  final bool selected;
  final VoidCallback onTap;

  @override
  State<_ThemeSegButton> createState() => _ThemeSegButtonState();
}

class _ThemeSegButtonState extends State<_ThemeSegButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final t = ClassicTokensScope.of(context);
    final fg = widget.selected
        ? t.ink
        : _hovered
            ? t.ink
            : t.ink2;

    return Tooltip(
      message: widget.tooltip,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: GestureDetector(
          onTap: widget.onTap,
          child: Container(
            width: 28,
            height: 26,
            decoration: BoxDecoration(
              color: widget.selected ? t.segOn : null,
              borderRadius: BorderRadius.circular(8),
              boxShadow: widget.selected ? t.shadow1 : null,
              border: t.highContrast && widget.selected
                  ? Border.all(color: t.hcHighlight ?? t.coral, width: 2)
                  : null,
            ),
            child: Center(
              child: ClassicIcon(widget.icon, size: 15, color: fg),
            ),
          ),
        ),
      ),
    );
  }
}

class _WindowControls extends StatelessWidget {
  const _WindowControls({
    this.minKey,
    this.maxKey,
    this.closeKey,
    required this.zoomed,
    required this.maxHover,
    required this.maxPressed,
    this.onCommand,
  });

  final GlobalKey? minKey;
  final GlobalKey? maxKey;
  final GlobalKey? closeKey;
  final bool zoomed;
  final bool maxHover;
  final bool maxPressed;
  final ValueChanged<String>? onCommand;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return SizedBox(
      height: 46,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _CaptionButton(
            key: minKey,
            icon: 'windowMin',
            tooltip: l10n.clTopMin,
            width: 30,
            onTap: () => onCommand?.call('minimize'),
          ),
          _CaptionButton(
            key: maxKey,
            icon: zoomed ? 'windowRestore' : 'windowMax',
            tooltip: zoomed ? l10n.clTopRestore : l10n.clTopMax,
            width: 30,
            nativeHover: maxHover,
            nativePressed: maxPressed,
            onTap: () => onCommand?.call('maximize'),
          ),
          _CaptionButton(
            key: closeKey,
            icon: 'windowClose',
            tooltip: l10n.clTopClose,
            width: 44,
            paddingRight: 14,
            isClose: true,
            onTap: () => onCommand?.call('close'),
          ),
        ],
      ),
    );
  }
}

class _CaptionButton extends StatefulWidget {
  const _CaptionButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.width,
    this.paddingRight = 0,
    this.isClose = false,
    this.nativeHover = false,
    this.nativePressed = false,
    required this.onTap,
  });

  final String icon;
  final String tooltip;
  final double width;
  final double paddingRight;
  final bool isClose;
  final bool nativeHover;
  final bool nativePressed;
  final VoidCallback onTap;

  @override
  State<_CaptionButton> createState() => _CaptionButtonState();
}

class _CaptionButtonState extends State<_CaptionButton> {
  bool _hovered = false;
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final t = ClassicTokensScope.of(context);
    final active = _hovered || widget.nativeHover || _pressed || widget.nativePressed;
    final circleColor = widget.isClose
        ? (active ? t.alarm : t.press)
        : (active ? t.line2 : t.press);
    final glyphColor = widget.isClose
        ? (active ? t.onAlarm : t.ink2)
        : (active ? t.ink : t.ink2);

    return Tooltip(
      message: widget.tooltip,
      child: MouseRegion(
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() {
          _hovered = false;
          _pressed = false;
        }),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (_) => setState(() => _pressed = true),
          onTapCancel: () => setState(() => _pressed = false),
          onTapUp: (_) => setState(() => _pressed = false),
          onTap: widget.onTap,
          child: SizedBox(
            width: widget.width,
            height: 46,
            child: Padding(
              padding: EdgeInsets.only(right: widget.paddingRight),
              child: Center(
                child: Container(
                  width: 22,
                  height: 22,
                  decoration: BoxDecoration(
                    color: circleColor,
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: ClassicIcon(
                      widget.icon,
                      size: 12,
                      color: glyphColor,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
