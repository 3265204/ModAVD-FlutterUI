import 'dart:math' as math;
import 'dart:typed_data';

import 'package:fluent_ui/fluent_ui.dart';

import '../../../domain/values.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../state/classic_apps_store.dart';
import '../state/classic_card_look.dart';
import '../state/classic_icons.dart';
import '../state/classic_inst_rows.dart';
import '../state/classic_store.dart';
import '../state/classic_tokens.dart';
import 'classic_context_menu.dart';

/// App icon (`app-ic` in `app.css` / `apps.js`): 28% rounded image cached from
/// `/api/app-icons/{hash}`, or letter glyph fallback on `--well-2`.
class ClassicAppIcon extends StatefulWidget {
  const ClassicAppIcon({
    super.key,
    required this.app,
    required this.appsStore,
    this.size = 28.0,
    this.fontSize = 13.0,
  });

  final Json app;
  final ClassicAppsStore appsStore;
  final double size;
  final double fontSize;

  @override
  State<ClassicAppIcon> createState() => _ClassicAppIconState();
}

class _ClassicAppIconState extends State<ClassicAppIcon> {
  Uint8List? _bytes;
  String _loadedHash = '';

  void _syncIcon() {
    final hash = val(widget.app['icon']);
    if (hash == _loadedHash) return;
    _loadedHash = hash;
    _bytes = null;
    if (hash.isEmpty) return;
    widget.appsStore.getIconBytes(hash).then((bytes) {
      if (!mounted || val(widget.app['icon']) != hash) return;
      if (bytes != null) {
        setState(() => _bytes = bytes);
      }
    });
  }

  @override
  void initState() {
    super.initState();
    _syncIcon();
  }

  @override
  void didUpdateWidget(ClassicAppIcon oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncIcon();
  }

  @override
  Widget build(BuildContext context) {
    final t = ClassicTokensScope.of(context);
    final radius = BorderRadius.circular(widget.size * 0.28);

    if (_bytes != null) {
      return ClipRRect(
        borderRadius: radius,
        child: Image.memory(
          _bytes!,
          width: widget.size,
          height: widget.size,
          fit: BoxFit.cover,
          gaplessPlayback: true,
          errorBuilder: (_, _, _) => _letterBox(t, radius),
        ),
      );
    }
    return _letterBox(t, radius);
  }

  Widget _letterBox(ClassicTokens t, BorderRadius radius) {
    return Container(
      width: widget.size,
      height: widget.size,
      decoration: BoxDecoration(
        color: t.well2,
        borderRadius: radius,
        border: t.highContrast ? Border.all(color: t.line2) : null,
      ),
      alignment: Alignment.center,
      child: Text(
        ClassicAppsStore.letterFor(widget.app),
        style: t.textStyle(
          size: widget.fontSize,
          weight: FontWeight.w600,
          color: t.ink2,
          height: 1.0,
        ),
      ),
    );
  }
}

/// Pinned app deck bar at the bottom of `X` / hero cards (`deck.js`).
class ClassicDeckWidget extends StatefulWidget {
  const ClassicDeckWidget({
    super.key,
    required this.inst,
    required this.viewState,
    required this.appsLook,
    required this.tileWidth,
    required this.deckHeight,
    required this.store,
    required this.appsStore,
    required this.menuController,
    required this.openingPackage,
    required this.onOpenApp,
    required this.onPickApk,
  });

  final Json inst;
  final ClassicViewState viewState;
  final ClassicAppsLook appsLook;
  final double tileWidth;
  final double deckHeight;
  final ClassicStore store;
  final ClassicAppsStore appsStore;
  final ClassicMenuController menuController;
  final String? openingPackage;
  final void Function(int index, String pkg) onOpenApp;
  final void Function(int index) onPickApk;

  @override
  State<ClassicDeckWidget> createState() => _ClassicDeckWidgetState();
}

class _ClassicDeckWidgetState extends State<ClassicDeckWidget> {
  final GlobalKey _addBtnKey = GlobalKey(debugLabel: 'DeckAddBtn');
  static const double _highThreshold = 88.0;
  static const double _placeHigh = 88.0;
  static const double _placeLow = 116.0;

  @override
  void initState() {
    super.initState();
    _scheduleNeedApps();
    widget.appsStore.addListener(_onAppsChanged);
  }

  @override
  void didUpdateWidget(ClassicDeckWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.appsStore != widget.appsStore) {
      oldWidget.appsStore.removeListener(_onAppsChanged);
      widget.appsStore.addListener(_onAppsChanged);
    }
    _scheduleNeedApps();
  }

  @override
  void dispose() {
    widget.appsStore.removeListener(_onAppsChanged);
    super.dispose();
  }

  void _scheduleNeedApps() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      widget.appsStore.needApps(widget.inst);
    });
  }

  void _onAppsChanged() {
    if (!mounted) return;
    if (widget.menuController.isOpenFor(_addBtnKey)) {
      widget.menuController.refresh(_addBtnKey, _buildMenuItems());
    }
  }

  int get _places {
    final isHigh = widget.deckHeight >= _highThreshold;
    final placeW = isHigh ? _placeHigh : _placeLow;
    return math.max(1, ((widget.tileWidth - 18.0) / placeW).floor() - 1);
  }

  List<ClassicMenuEntry> _buildMenuItems() {
    final l10n = AppLocalizations.of(context);
    final i = widget.inst['index'] as int;
    final places = _places;
    final pinned = widget.appsStore.cardApps(i);
    final allApps = widget.appsStore.appsOf(i);
    final leftOut = pinned.length > places ? pinned.sublist(places) : const <Json>[];

    ClassicMenuCheckItem toItem(Json app, {bool apart = false}) {
      final pkg = val(app['package']);
      final name = val(app['name'], pkg);
      final out = leftOut.any((x) => x['package'] == pkg);
      return ClassicMenuCheckItem(
        key: pkg,
        label: name,
        tooltip: out ? '$name\n${l10n.clCardAppFull}' : name,
        hint: out ? l10n.clCardAppOut : '',
        apart: apart,
        checked: pinned.any((x) => x['package'] == pkg),
        lead: ClassicAppIcon(
          app: app,
          appsStore: widget.appsStore,
          size: 26,
          fontSize: 12,
        ),
        onToggle: () => widget.appsStore.toggleApp(i, pkg),
      );
    }

    final own = [
      for (final x in allApps)
        if (x['system'] != true) toItem(x),
    ];
    final sysRaw = [
      for (final x in allApps)
        if (x['system'] == true) x,
    ];
    final sys = [
      for (var k = 0; k < sysRaw.length; k++)
        toItem(sysRaw[k], apart: k == 0 && own.isNotEmpty),
    ];

    final noApk = ClassicInstRows.noApk(l10n, widget.inst, widget.viewState);

    return [
      if (allApps.isNotEmpty)
        ClassicMenuCheckList(
          label: l10n.clCardApps,
          note: leftOut.isNotEmpty ? l10n.clCardAppMax(places) : '',
          items: [...own, ...sys],
        ),
      if (allApps.isNotEmpty) const ClassicMenuSeparator(),
      ClassicMenuAction(
        icon: 'apk',
        label: l10n.clMenuApk,
        disabled: noApk.isNotEmpty,
        tooltip: noApk,
        onTap: () => widget.onPickApk(i),
      ),
    ];
  }

  void _openAddMenu() {
    final i = widget.inst['index'] as int;
    widget.menuController.open(
      anchorKey: _addBtnKey,
      entries: _buildMenuItems(),
    );
    if (widget.menuController.isOpenFor(_addBtnKey)) {
      widget.appsStore.readApps(i);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = ClassicTokensScope.of(context);
    final l10n = AppLocalizations.of(context);
    final i = widget.inst['index'] as int;
    final isHigh = widget.deckHeight >= _highThreshold;
    final places = _places;

    return ListenableBuilder(
      listenable: Listenable.merge([widget.appsStore, widget.menuController]),
      builder: (context, _) {
        final shown = widget.appsStore.cardApps(i).take(places).toList();
        final menuOpen = widget.menuController.isOpenFor(_addBtnKey);
        final canRun = widget.appsLook.act.isNotEmpty;

        return Container(
          height: widget.deckHeight,
          padding: EdgeInsets.fromLTRB(
            isHigh ? 0 : 10,
            0,
            isHigh ? 12 : 9,
            2,
          ),
          decoration: BoxDecoration(
            border: Border(top: BorderSide(color: t.line)),
          ),
          child: Row(
            children: [
              for (var idx = 0; idx < shown.length; idx++) ...[
                if (idx > 0) const SizedBox(width: 4),
                _DeckAppButton(
                  app: shown[idx],
                  appsStore: widget.appsStore,
                  isHigh: isHigh,
                  disabled: !canRun,
                  busy: widget.openingPackage == val(shown[idx]['package']),
                  tooltip: [
                    val(shown[idx]['name'], val(shown[idx]['package'])),
                    if (widget.appsLook.why.isNotEmpty) widget.appsLook.why,
                  ].join('\n'),
                  onTap: () {
                    if (canRun) {
                      widget.onOpenApp(i, val(shown[idx]['package']));
                    }
                  },
                ),
              ],
              if (shown.isNotEmpty) const SizedBox(width: 4),
              _DeckAddButton(
                key: _addBtnKey,
                label: l10n.clActAdd,
                isHigh: isHigh,
                expanded: menuOpen,
                onTap: _openAddMenu,
              ),
            ],
          ),
        );
      },
    );
  }
}

class _DeckAppButton extends StatefulWidget {
  const _DeckAppButton({
    required this.app,
    required this.appsStore,
    required this.isHigh,
    required this.disabled,
    required this.busy,
    required this.tooltip,
    required this.onTap,
  });

  final Json app;
  final ClassicAppsStore appsStore;
  final bool isHigh;
  final bool disabled;
  final bool busy;
  final String tooltip;
  final VoidCallback onTap;

  @override
  State<_DeckAppButton> createState() => _DeckAppButtonState();
}

class _DeckAppButtonState extends State<_DeckAppButton>
    with SingleTickerProviderStateMixin {
  bool _hovered = false;
  late final AnimationController _pulse;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );
    if (widget.busy) _pulse.repeat(reverse: true);
  }

  @override
  void didUpdateWidget(_DeckAppButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.busy != oldWidget.busy) {
      if (widget.busy) {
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
    final name = val(widget.app['name'], val(widget.app['package']));
    final fg = (_hovered && !widget.disabled) ? t.ink : t.ink2;

    final iconWidget = AnimatedBuilder(
      animation: _pulse,
      builder: (context, child) => Opacity(
        opacity: widget.busy ? (1.0 - 0.7 * _pulse.value) : 1.0,
        child: child,
      ),
      child: ClassicAppIcon(
        app: widget.app,
        appsStore: widget.appsStore,
        size: widget.isHigh ? 46 : 26,
        fontSize: widget.isHigh ? 18 : 12,
      ),
    );

    final Widget inner = widget.isHigh
        ? Container(
            width: 84,
            height: 88,
            padding: const EdgeInsets.symmetric(horizontal: 5),
            decoration: BoxDecoration(
              color: (_hovered && !widget.disabled) ? t.hover : null,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                iconWidget,
                const SizedBox(height: 6),
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t.textStyle(size: 12, color: fg, height: 1.33),
                ),
              ],
            ),
          )
        : Container(
            constraints: const BoxConstraints(maxWidth: 112),
            height: 36,
            padding: const EdgeInsets.fromLTRB(5, 0, 11, 0),
            decoration: BoxDecoration(
              color: (_hovered && !widget.disabled) ? t.hover : null,
              borderRadius: BorderRadius.circular(ClassicTokens.rCtl),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                iconWidget,
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: t.textStyle(size: 12, color: fg, height: 1.33),
                  ),
                ),
              ],
            ),
          );

    return Tooltip(
      message: widget.tooltip,
      child: MouseRegion(
        cursor: widget.disabled ? SystemMouseCursors.basic : SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: GestureDetector(
          onTap: widget.disabled ? null : widget.onTap,
          child: Opacity(
            opacity: widget.disabled ? 0.5 : 1.0,
            child: inner,
          ),
        ),
      ),
    );
  }
}

class _DeckAddButton extends StatefulWidget {
  const _DeckAddButton({
    super.key,
    required this.label,
    required this.isHigh,
    required this.expanded,
    required this.onTap,
  });

  final String label;
  final bool isHigh;
  final bool expanded;
  final VoidCallback onTap;

  @override
  State<_DeckAddButton> createState() => _DeckAddButtonState();
}

class _DeckAddButtonState extends State<_DeckAddButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final t = ClassicTokensScope.of(context);
    final active = _hovered || widget.expanded;
    final fg = active ? t.ink : t.ink2;
    final boxSize = widget.isHigh ? 46.0 : 26.0;

    final box = Container(
      width: boxSize,
      height: boxSize,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(boxSize * 0.28),
        border: Border.all(
          color: active ? t.ink3 : t.line2,
          width: 1.5,
        ),
      ),
      child: Center(
        child: ClassicIcon(
          'plus',
          size: widget.isHigh ? 21 : 17,
          color: active ? t.ink : t.ink3,
        ),
      ),
    );

    final Widget inner = widget.isHigh
        ? Container(
            width: 84,
            height: 88,
            padding: const EdgeInsets.symmetric(horizontal: 5),
            decoration: BoxDecoration(
              color: active ? t.hover : null,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                box,
                const SizedBox(height: 6),
                Text(
                  widget.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t.textStyle(size: 12, color: fg, height: 1.33),
                ),
              ],
            ),
          )
        : Container(
            height: 36,
            padding: const EdgeInsets.fromLTRB(5, 0, 11, 0),
            decoration: BoxDecoration(
              color: active ? t.hover : null,
              borderRadius: BorderRadius.circular(ClassicTokens.rCtl),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                box,
                const SizedBox(width: 8),
                Text(
                  widget.label,
                  style: t.textStyle(size: 12, color: fg, height: 1.33),
                ),
              ],
            ),
          );

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: inner,
      ),
    );
  }
}
