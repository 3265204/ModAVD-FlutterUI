import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../../domain/values.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../state/classic_apps_store.dart';
import '../state/classic_card_look.dart';
import '../state/classic_desk.dart';
import '../state/classic_draft.dart';
import '../state/classic_grid.dart';
import '../state/classic_multi_state.dart';
import '../state/classic_pane_controller.dart';
import '../state/classic_store.dart';
import '../state/classic_tokens.dart';
import '../state/classic_zoom_controller.dart';
import 'classic_arrange_controller.dart';
import 'classic_blank_view.dart';
import 'classic_card_widget.dart';
import 'classic_context_menu.dart';
import 'classic_draft_card.dart';

/// `.desk` scrollable grid container (`grid.js` + `desk.js` + `cards.js`)
/// hosting animated instance cards, 4 pulsing `.skel` cards on first load,
/// `.cells` resize grid, floating `.sizes` pill, stale >10s dimming,
/// [ClassicDraftCard], and [ClassicBlankView].
class ClassicDeskView extends StatefulWidget {
  const ClassicDeskView({
    super.key,
    required this.store,
    required this.desk,
    required this.cardLook,
    required this.appsStore,
    required this.draftController,
    required this.multiController,
    required this.paneController,
    required this.zoomController,
    required this.arrangeController,
    required this.menuController,
    required this.pageStateReady,
    required this.windowActive,
    required this.inDialog,
    required this.openingPackage,
    required this.moreButtonKeys,
    this.liveStageBuilder,
    this.liveKeysBuilder,
    required this.onCardAction,
    required this.onOpenMore,
    required this.onOpenProxy,
    required this.onCopyAdb,
    required this.onOpenApp,
    required this.onPickApk,
    required this.onCreateInstance,
    required this.onOpenCreateAll,
    required this.onFetchComponents,
    required this.onHelpComponents,
  });

  final ClassicStore store;
  final ClassicDeskState desk;
  final ClassicCardLook cardLook;
  final ClassicAppsStore appsStore;
  final ClassicDraftController draftController;
  final ClassicMultiController multiController;
  final ClassicPaneController paneController;
  final ClassicZoomController zoomController;
  final ClassicArrangeController arrangeController;
  final ClassicMenuController menuController;
  final bool pageStateReady;
  final bool windowActive;
  final bool inDialog;
  final String? openingPackage;
  final Map<int, GlobalKey> moreButtonKeys;

  final Widget Function(BuildContext context, Json inst, ClassicTile tile)?
      liveStageBuilder;
  final Widget Function(BuildContext context, Json inst, ClassicTile tile)?
      liveKeysBuilder;

  final void Function(int index, String act, {ClassicFailureInfo? failure})
      onCardAction;
  final void Function(int index, GlobalKey moreKey) onOpenMore;
  final void Function(int index) onOpenProxy;
  final void Function(String adb) onCopyAdb;
  final void Function(int index, String pkg) onOpenApp;
  final void Function(int index) onPickApk;
  final VoidCallback onCreateInstance;
  final ValueChanged<String> onOpenCreateAll;
  final VoidCallback onFetchComponents;
  final VoidCallback onHelpComponents;

  @override
  State<ClassicDeskView> createState() => ClassicDeskViewState();
}

class ClassicDeskViewState extends State<ClassicDeskView> {
  final ScrollController scrollController = ScrollController();
  final GlobalKey _deskKey = GlobalKey(debugLabel: 'ClassicDesk');
  final GlobalKey _gridKey = GlobalKey(debugLabel: 'ClassicGrid');

  double _lastAppWidth = 0;
  double _lastAppHeight = 0;
  double _scrollTop = 0;
  ClassicLayoutResult? _lastGridLayout;

  @override
  void initState() {
    super.initState();
    scrollController.addListener(() {
      if (mounted) setState(() => _scrollTop = scrollController.offset);
    });
  }

  @override
  void dispose() {
    scrollController.dispose();
    super.dispose();
  }

  void revealTile(Object id, List<ClassicTile> tiles) {
    if (!scrollController.hasClients) return;
    final tile = tiles.where((x) => x.id == id).firstOrNull;
    if (tile == null) return;
    final clientH = scrollController.position.viewportDimension;
    final curTop = scrollController.offset;
    double? target;
    if (tile.y + tile.h > curTop + clientH) {
      target = math.min(
        tile.y,
        tile.y + tile.h - clientH + 2 * ClassicGrid.gap,
      );
    } else if (tile.y < curTop) {
      target = tile.y;
    }
    if (target != null) {
      final clamped = target.clamp(
        0.0,
        scrollController.position.maxScrollExtent,
      );
      if (MediaQuery.disableAnimationsOf(context)) {
        scrollController.jumpTo(clamped);
      } else {
        scrollController.animateTo(
          clamped,
          duration: const Duration(milliseconds: 220),
          curve: ClassicTokens.ease,
        );
      }
    }
  }

  GlobalKey _moreKeyFor(int index) => widget.moreButtonKeys.putIfAbsent(
        index,
        () => GlobalKey(debugLabel: 'CardMore_$index'),
      );

  @override
  Widget build(BuildContext context) {
    final t = ClassicTokensScope.of(context);
    final l10n = AppLocalizations.of(context);
    final appSize = MediaQuery.sizeOf(context);
    final disableAnim = MediaQuery.disableAnimationsOf(context);

    final windowResized = (_lastAppWidth > 0 &&
        (_lastAppWidth != appSize.width || _lastAppHeight != appSize.height));
    _lastAppWidth = appSize.width;
    _lastAppHeight = appSize.height;

    final list = widget.store.list;
    final instances = widget.store.instances;
    final draft = widget.draftController.draft;
    final isPicking = widget.multiController.isPicking;
    final isZoomed = widget.zoomController.isZoomed;

    final none = list != null && instances.isEmpty;
    final failed = list == null && widget.store.loadError != null;
    final blank = failed || (none && draft == null);

    return Listener(
      onPointerMove: (e) {
        if (!widget.arrangeController.isDragging &&
            _lastGridLayout == null) {
          return;
        }
        final gridBox =
            _gridKey.currentContext?.findRenderObject() as RenderBox?;
        final origin = gridBox?.localToGlobal(Offset.zero) ?? Offset.zero;
        if (_lastGridLayout != null) {
          widget.arrangeController.updatePointer(
            pointerId: e.pointer,
            globalPos: e.position,
            gridOriginGlobal: origin,
            currentLayout: _lastGridLayout!,
          );
        }
      },
      onPointerUp: (e) => widget.arrangeController.finishPointer(
        e.pointer,
        commit: true,
        l10n: l10n,
      ),
      onPointerCancel: (e) => widget.arrangeController.finishPointer(
        e.pointer,
        commit: false,
        l10n: l10n,
      ),
      child: LayoutBuilder(
        key: _deskKey,
        builder: (context, constraints) {
          final padBottom = isPicking ? 94.0 : 18.0;
          final roomW = math.max(120.0, constraints.maxWidth - 36.0);
          final roomH = math.max(
            120.0,
            constraints.maxHeight + (isPicking ? 76.0 : 0.0) - 22.0,
          );

          if (list == null && !failed || !widget.pageStateReady) {
            final skelLayout = ClassicGrid.autoLayout(
              const [0, 1, 2, 3],
              roomW,
              roomH,
              deck: true,
            );
            return SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(18, 4, 18, padBottom),
              child: SizedBox(
                width: roomW,
                height: math.max(roomH, skelLayout.total),
                child: Stack(
                  children: [
                    for (final tile in skelLayout.tiles)
                      Positioned(
                        left: tile.x,
                        top: tile.y,
                        width: tile.w,
                        height: tile.h,
                        child: _SkeletonCard(
                          tokens: t,
                          disableAnim: disableAnim,
                        ),
                      ),
                  ],
                ),
              ),
            );
          }

          if (blank) {
            return Padding(
              padding: const EdgeInsets.fromLTRB(18, 4, 18, 18),
              child: ClassicBlankView(
                failed: failed,
                error: widget.store.loadError,
                onCreate: widget.onCreateInstance,
                onRetry: widget.store.loadInstances,
              ),
            );
          }

          final rowsById = {
            for (final x in instances)
              if (x['index'] is int) x['index'] as int: x,
          };
          final orderedIds = widget.desk.sorted(rowsById.keys.toList());

          late final List<ClassicTile> tiles;
          late final double totalH;
          late final bool shouldScroll;

          if (isZoomed) {
            final fl = widget.zoomController.focusLayout(
                  orderedIds,
                  roomW,
                  roomH,
                ) ??
                ClassicGrid.focusLayout(
                  orderedIds.cast<Object>(),
                  orderedIds.first,
                  roomW,
                  roomH,
                );
            tiles = fl.tiles;
            totalH = fl.total;
            shouldScroll = fl.scroll;
            _lastGridLayout = null;
          } else {
            final arranged = widget.arrangeController.isSizing
                ? ClassicGrid.layout(
                    [
                      ...orderedIds,
                      if (draft != null) ClassicDeskState.draftId,
                    ],
                    {
                      for (final e in widget.desk.sizes.entries) e.key: e.value,
                    },
                    roomW,
                    roomH,
                    widget.desk.base,
                    true,
                  )
                : widget.desk.arrange(
                    rowsById.keys.toList(),
                    roomW,
                    roomH,
                    apps: true,
                    draft: draft != null,
                  );
            _lastGridLayout = arranged;
            tiles = arranged.tiles;
            totalH = arranged.total;
            shouldScroll = arranged.scroll;
          }

          final stale = widget.store.isStale();
          final moveDur = (windowResized || disableAnim)
              ? Duration.zero
              : ClassicTokens.tLayout;
          final canArrange = widget.desk.mode != 'list' && !isPicking && !isZoomed;

          final visibleTop = _scrollTop - 120.0;
          final visibleBottom = _scrollTop + constraints.maxHeight + 120.0;

          final draggedId = widget.arrangeController.draggedId;
          final sizedId = widget.arrangeController.sizedId;
          final sortedTiles = List<ClassicTile>.from(tiles)
            ..sort((a, b) {
              int z(ClassicTile tile) {
                if (tile.id == draggedId || tile.id == sizedId) return 3;
                if (tile.isDraft) return 2;
                if (tile.size == 'F') return 1;
                return 0;
              }
              return z(a).compareTo(z(b));
            });

          Widget gridContent = SizedBox(
            key: _gridKey,
            width: roomW,
            height: math.max(roomH, totalH),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                if (widget.arrangeController.isSizing && _lastGridLayout != null)
                  _CellsGridOverlay(
                    layout: _lastGridLayout!,
                    viewportH: constraints.maxHeight,
                    tokens: t,
                  ),
                for (final tile in sortedTiles)
                  if (tile.isDraft && draft != null)
                    AnimatedPositioned(
                      key: const ValueKey('classic-draft-card'),
                      duration: moveDur,
                      curve: ClassicTokens.ease,
                      left: tile.x,
                      top: tile.y,
                      width: tile.w,
                      height: tile.h,
                      child: ClassicDraftCard(
                        draft: widget.draftController,
                        inPane: widget.paneController.at?.kind == 'new',
                        menuController: widget.menuController,
                        onOpenAll: widget.onOpenCreateAll,
                        onFetchComponents: widget.onFetchComponents,
                        onHelpComponents: widget.onHelpComponents,
                      ),
                    )
                  else if (tile.instanceIndex != null &&
                      rowsById[tile.instanceIndex!] != null)
                    _buildPositionedCard(
                      tile: tile,
                      inst: rowsById[tile.instanceIndex!]!,
                      roomW: roomW,
                      moveDur: moveDur,
                      canArrange: canArrange,
                      isDragged: draggedId == tile.instanceIndex,
                      isSized: sizedId == tile.instanceIndex,
                      visible: tile.y + tile.h >= visibleTop &&
                          tile.y <= visibleBottom,
                    ),
                if (widget.arrangeController.isSizing &&
                    sizedId != null &&
                    widget.arrangeController.activeSize != null)
                  _buildSizesIndicator(
                    t: t,
                    l10n: l10n,
                    tiles: tiles,
                    sizedId: sizedId,
                    activeSize: widget.arrangeController.activeSize!,
                    viewportH: constraints.maxHeight,
                  ),
              ],
            ),
          );

          if (stale) {
            gridContent = Opacity(
              opacity: 0.5,
              child: ColorFiltered(
                colorFilter: const ColorFilter.matrix(<double>[
                  0.6063, 0.3576, 0.0361, 0, 0,
                  0.1063, 0.8576, 0.0361, 0, 0,
                  0.1063, 0.3576, 0.5361, 0, 0,
                  0,      0,      0,      1, 0,
                ]),
                child: gridContent,
              ),
            );
          }

          return SingleChildScrollView(
            controller: scrollController,
            physics: (isZoomed && !shouldScroll)
                ? const NeverScrollableScrollPhysics()
                : null,
            padding: EdgeInsets.fromLTRB(18, 4, 18, padBottom),
            child: gridContent,
          );
        },
      ),
    );
  }

  Widget _buildPositionedCard({
    required ClassicTile tile,
    required Json inst,
    required double roomW,
    required Duration moveDur,
    required bool canArrange,
    required bool isDragged,
    required bool isSized,
    required bool visible,
  }) {
    final idx = tile.instanceIndex!;
    final floatingPos = isDragged ? widget.arrangeController.floatingPos : null;
    final left = floatingPos?.dx ?? tile.x;
    final top = floatingPos?.dy ?? tile.y;

    final card = ClassicCardWidget(
      inst: inst,
      tile: tile,
      deskWidth: roomW,
      visible: visible,
      isOpen: widget.paneController.at?.kind == 'inst' &&
          widget.paneController.at?.id == idx,
      isPicking: widget.multiController.isPicking,
      isPicked: widget.multiController.pickedNumbers.contains(idx),
      canArrange: canArrange,
      isDragged: isDragged,
      isSized: isSized,
      windowActive: widget.windowActive,
      inDialog: widget.inDialog,
      store: widget.store,
      cardLook: widget.cardLook,
      appsStore: widget.appsStore,
      menuController: widget.menuController,
      arrangeController: widget.arrangeController,
      gridKey: _gridKey,
      deskKey: _deskKey,
      scrollController: scrollController,
      moreButtonKey: _moreKeyFor(idx),
      liveStageBuilder: widget.liveStageBuilder,
      liveKeysBuilder: widget.liveKeysBuilder,
      openingPackage: widget.openingPackage,
      onAction: widget.onCardAction,
      onOpenMore: widget.onOpenMore,
      onOpenProxy: widget.onOpenProxy,
      onCopyAdb: widget.onCopyAdb,
      onOpenApp: widget.onOpenApp,
      onPickApk: widget.onPickApk,
      onTogglePick: (i) => widget.multiController.togglePick(i),
    );

    return AnimatedPositioned(
      key: ValueKey('classic-card-$idx'),
      duration: isDragged ? Duration.zero : moveDur,
      curve: ClassicTokens.ease,
      left: left,
      top: top,
      width: tile.w,
      height: tile.h,
      child: card,
    );
  }

  Widget _buildSizesIndicator({
    required ClassicTokens t,
    required AppLocalizations l10n,
    required List<ClassicTile> tiles,
    required int sizedId,
    required String activeSize,
    required double viewportH,
  }) {
    final tile = tiles.where((x) => x.instanceIndex == sizedId).firstOrNull;
    if (tile == null) return const SizedBox.shrink();
    final labels = {
      'S': l10n.clSizeS,
      'M': l10n.clSizeM,
      'L': l10n.clSizeL,
      'X': l10n.clSizeX,
    };
    final top = math.min(
      tile.y + tile.h - 56.0,
      _scrollTop + viewportH - 60.0,
    );

    return Positioned(
      left: math.max(0.0, tile.x + tile.w - 224.0),
      top: math.max(tile.y + 8.0, top),
      child: IgnorePointer(
        child: Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: t.panel,
            borderRadius: BorderRadius.circular(11),
            boxShadow: t.shadow3,
            border: t.highContrast ? Border.all(color: t.line2) : null,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final s in ClassicGrid.sizes)
                Container(
                  height: 26,
                  padding: const EdgeInsets.symmetric(horizontal: 11),
                  decoration: BoxDecoration(
                    color: s == activeSize ? t.coral : null,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    labels[s] ?? s,
                    style: t.textStyle(
                      size: 12.5,
                      weight:
                          s == activeSize ? FontWeight.w600 : FontWeight.w400,
                      color: s == activeSize ? t.onCoral : t.ink2,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CellsGridOverlay extends StatelessWidget {
  const _CellsGridOverlay({
    required this.layout,
    required this.viewportH,
    required this.tokens,
  });

  final ClassicLayoutResult layout;
  final double viewportH;
  final ClassicTokens tokens;

  @override
  Widget build(BuildContext context) {
    final c = layout.cols;
    final w = layout.colW;
    final u = layout.rowU;
    if (c <= 0 || w <= 0 || u <= 0) return const SizedBox.shrink();
    final rows = math.max(
      layout.rows,
      ((viewportH + ClassicGrid.gap) / (u + ClassicGrid.gap)).floor(),
    );
    return IgnorePointer(
      child: Stack(
        children: [
          for (var k = 0; k < rows * c; k++)
            Positioned(
              left: (k % c) * (w + ClassicGrid.gap),
              top: (k ~/ c) * (u + ClassicGrid.gap),
              width: w,
              height: u,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: tokens.tile.withValues(alpha: 0.34),
                  borderRadius: BorderRadius.circular(13),
                  border: Border.all(color: tokens.line, width: 1.5),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _SkeletonCard extends StatefulWidget {
  const _SkeletonCard({
    required this.tokens,
    required this.disableAnim,
  });

  final ClassicTokens tokens;
  final bool disableAnim;

  @override
  State<_SkeletonCard> createState() => _SkeletonCardState();
}

class _SkeletonCardState extends State<_SkeletonCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _anim;

  @override
  void initState() {
    super.initState();
    _anim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );
    if (!widget.disableAnim) _anim.repeat(reverse: true);
  }

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _anim,
      builder: (context, _) {
        final opacity =
            widget.disableAnim ? 0.6 : (0.6 - 0.3 * _anim.value);
        return Opacity(
          opacity: opacity,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: widget.tokens.tile,
              borderRadius: BorderRadius.circular(ClassicTokens.rTile),
            ),
          ),
        );
      },
    );
  }
}
