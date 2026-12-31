import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../../domain/values.dart';
import '../state/classic_card_look.dart';
import '../state/classic_draft.dart';
import '../state/classic_engine_caps.dart';
import '../state/classic_inst_rows.dart';
import '../state/classic_multi_state.dart';
import '../state/classic_pane_controller.dart';
import '../state/classic_store.dart';
import '../state/classic_tokens.dart';
import 'classic_pane_apps.dart';
import 'classic_pane_batch.dart';
import 'classic_pane_boss.dart';
import 'classic_pane_bridge.dart';
import 'classic_pane_clone.dart';
import 'classic_pane_comp.dart';
import 'classic_pane_create.dart';
import 'classic_pane_disk.dart';
import 'classic_pane_feed.dart';
import 'classic_pane_gles.dart';
import 'classic_pane_import.dart';
import 'classic_pane_info.dart';
import 'classic_pane_keymap.dart';
import 'classic_pane_keymap_macro.dart';
import 'classic_pane_keymap_vendor.dart';
import 'classic_pane_ksu.dart';
import 'classic_pane_lic.dart';
import 'classic_pane_manager.dart';
import 'classic_pane_model.dart';
import 'classic_pane_parts.dart';
import 'classic_pane_play.dart';
import 'classic_pane_proxy.dart';
import 'classic_pane_root.dart';
import 'classic_pane_settings.dart';

/// Per-page visibility predicate mirroring `pages.js` (`there` & `has`)
/// for direct binding to [ClassicPaneController.canShowPage].
bool classicCanShowPage(
  ClassicStore store,
  ClassicCardLook cardLook,
  ClassicMultiController multi,
  ClassicPaneLocation where, {
  ClassicDraftController? draft,
}) {
  if (where.kind == 'inst') {
    final inst = store.instanceByIndex(where.id);
    if (inst == null || !cardLook.hasSettings(inst, store)) return false;
    return switch (where.pageKey) {
      'inst' => true,
      'inst.disk' =>
        ClassicEngineCaps.can(inst, 'compact') || ClassicInstRows.canGrow(inst),
      'inst.boss' => ClassicEngineCaps.can(inst, 'change'),
      'inst.model' => ClassicInstRows.hasModels(inst),
      'inst.apps' => true,
      'inst.proxy' => ClassicEngineCaps.can(inst, 'appProxy'),
      'inst.import' => store.list?['game_import_supported'] == true,
      'inst.clone' =>
        inst['engine'] == 'next' && ClassicEngineCaps.can(inst, 'clone'),
      'inst.info' => true,
      'inst.root' => ClassicInstRows.hasRoot(inst),
      'inst.ksu' => ClassicEngineCaps.can(inst, 'kernelsu') &&
          (inst['kernelsu'] == true ||
              inst['kernelsu_partial'] == true ||
              store.ksuOffered),
      'inst.play' => ClassicEngineCaps.can(inst, 'store'),
      'inst.gles' => ClassicEngineCaps.can(inst, 'gles'),
      'inst.bridge' => ClassicInstRows.hasBridge(inst),
      'inst.keymap' ||
      'inst.keymap.vendor' ||
      'inst.keymap.macro' =>
        store.list?['keymap_supported'] == true &&
            ClassicEngineCaps.can(inst, 'keymap'),
      _ => false,
    };
  }
  return switch (where.pageKey) {
    'new' => draft != null ? draft.draft != null : store.list != null,
    'batch' => multi.isPicking,
    'comp' || 'comp.lic' || 'feed' || 'set' => true,
    _ => false,
  };
}

/// Right-side inspector pane host dispatching all 23 Classic routes
/// (`pane.js` + `pages.js`).
class ClassicPaneHost extends StatelessWidget {
  const ClassicPaneHost({
    super.key,
    required this.svc,
    this.location,
    this.isOverlay,
    this.framed,
  });

  final ClassicPaneServices svc;
  final ClassicPaneLocation? location;
  final bool? isOverlay;
  final bool? framed;

  Widget? _buildPage(ClassicPaneLocation loc, Json? inst) {
    return switch (loc.pageKey) {
      'inst' when inst != null => ClassicPaneSettings(svc: svc, inst: inst),
      'inst.disk' when inst != null => ClassicPaneDisk(svc: svc, inst: inst),
      'inst.boss' when inst != null => ClassicPaneBoss(svc: svc, inst: inst),
      'inst.model' when inst != null => ClassicPaneModel(svc: svc, inst: inst),
      'inst.apps' when inst != null => ClassicPaneApps(svc: svc, inst: inst),
      'inst.proxy' when inst != null => ClassicPaneProxy(svc: svc, inst: inst),
      'inst.import' when inst != null => ClassicPaneImport(svc: svc, inst: inst),
      'inst.clone' when inst != null => ClassicPaneClone(svc: svc, inst: inst),
      'inst.info' when inst != null => ClassicPaneInfo(svc: svc, inst: inst),
      'inst.root' when inst != null => ClassicPaneRoot(svc: svc, inst: inst),
      'inst.ksu' when inst != null => ClassicPaneKsu(svc: svc, inst: inst),
      'inst.play' when inst != null => ClassicPanePlay(svc: svc, inst: inst),
      'inst.gles' when inst != null => ClassicPaneGles(svc: svc, inst: inst),
      'inst.bridge' when inst != null => ClassicPaneBridge(svc: svc, inst: inst),
      'inst.keymap' when inst != null => ClassicPaneKeymap(svc: svc, inst: inst),
      'inst.keymap.vendor' when inst != null =>
        ClassicPaneKeymapVendor(svc: svc, inst: inst),
      'inst.keymap.macro' when inst != null =>
        ClassicPaneKeymapMacro(svc: svc, inst: inst),
      'new' => ClassicPaneCreate(svc: svc),
      'batch' => ClassicPaneBatch(svc: svc),
      'comp' => ClassicPaneComp(svc: svc),
      'comp.lic' => ClassicPaneLic(svc: svc),
      'feed' => ClassicPaneFeed(svc: svc),
      'set' => ClassicPaneManager(svc: svc),
      _ => null,
    };
  }

  @override
  Widget build(BuildContext context) {
    final tokens = ClassicTokensScope.of(context);
    final disableAnim = MediaQuery.disableAnimationsOf(context);
    final paneWidth =
        Localizations.localeOf(context).languageCode == 'en' ? 384.0 : 368.0;

    return ListenableBuilder(
      listenable: Listenable.merge([svc.pane, svc.store]),
      builder: (context, _) {
        final loc = location ?? svc.pane.at;
        if (loc == null) return const SizedBox.shrink();
        final inst =
            loc.kind == 'inst' ? svc.store.instanceByIndex(loc.id) : null;
        if (loc.kind == 'inst' && inst == null) {
          return const SizedBox.shrink();
        }
        final page = _buildPage(loc, inst);
        if (page == null) return const SizedBox.shrink();

        final pageKey = ValueKey('${loc.kind}:${loc.id}:${loc.page}');
        final dir = svc.pane.slideDirection;
        final dur = disableAnim ? Duration.zero : ClassicTokens.tPane;

        final animatedBody = AnimatedSwitcher(
          duration: dur,
          reverseDuration: dur,
          switchInCurve: ClassicTokens.ease,
          switchOutCurve: ClassicTokens.ease,
          layoutBuilder: (currentChild, previousChildren) => Stack(
            fit: StackFit.expand,
            children: [
              ...previousChildren,
              ?currentChild,
            ],
          ),
          transitionBuilder: (child, animation) {
            if (disableAnim) return child;
            final isIncoming = child.key == pageKey;
            final dx = dir == 0
                ? (isIncoming ? 0.06 : -0.06)
                : dir > 0
                    ? (isIncoming ? 0.16 : -0.16)
                    : (isIncoming ? -0.16 : 0.16);
            final offset = Tween<Offset>(
              begin: Offset(dx, 0),
              end: Offset.zero,
            ).animate(animation);
            return FadeTransition(
              opacity: animation,
              child: SlideTransition(
                position: offset,
                child: child,
              ),
            );
          },
          child: KeyedSubtree(
            key: pageKey,
            child: page,
          ),
        );

        return LayoutBuilder(
          builder: (context, constraints) {
            final shouldFrame = framed ??
                (isOverlay != null ||
                    (constraints.hasBoundedWidth && constraints.maxWidth > 400));
            if (!shouldFrame) return animatedBody;

            final overlay = isOverlay ??
                (constraints.hasBoundedWidth && constraints.maxWidth <= 780);
            final maxW = constraints.hasBoundedWidth
                ? math.max(0.0, constraints.maxWidth - 28.0)
                : paneWidth;
            final width = overlay ? math.min(paneWidth, maxW) : paneWidth;
            final margin = overlay
                ? const EdgeInsets.fromLTRB(14, 4, 14, 14)
                : const EdgeInsets.fromLTRB(0, 4, 18, 18);
            final shadow = overlay ? tokens.shadow3 : tokens.shadow2;
            final innerBorder =
                overlay ? tokens.darkInnerBorder3 : tokens.darkInnerBorder2;

            final panel = Container(
              width: width,
              margin: margin,
              decoration: BoxDecoration(
                color: tokens.panel,
                borderRadius: BorderRadius.circular(ClassicTokens.rPanel),
                boxShadow: shadow,
                border: tokens.highContrast
                    ? Border.all(color: tokens.line2)
                    : innerBorder != null
                        ? Border.all(color: innerBorder)
                        : null,
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(ClassicTokens.rPanel),
                child: animatedBody,
              ),
            );

            if (overlay) {
              return Align(
                alignment: Alignment.centerRight,
                child: panel,
              );
            }
            return panel;
          },
        );
      },
    );
  }
}
