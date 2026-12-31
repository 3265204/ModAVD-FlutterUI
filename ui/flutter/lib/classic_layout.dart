import 'dart:async';

import 'package:flutter/widgets.dart';

import 'brand.dart';
import 'features/classic/live/classic_outbox.dart';
import 'features/classic/live/classic_typing.dart';
import 'features/classic/live/classic_zoom_stage.dart';
import 'features/classic/panes/classic_archive_dialog.dart';
import 'features/classic/panes/classic_delete_dialogs.dart';
import 'features/classic/panes/classic_pane_host.dart';
import 'features/classic/panes/classic_pane_parts.dart';
import 'features/classic/shell/classic_landscape_painter.dart';
import 'features/classic/shell/classic_shell_widget.dart';
import 'features/classic/state/classic_diagnostics_store.dart';
import 'features/classic/state/classic_keymap_store.dart';
import 'l10n/generated/app_localizations.dart';
import 'model.dart';

export 'features/classic/shell/classic_shell_widget.dart'
    show ClassicShellHost, ClassicShellWidget;

/// Builds [ClassicPaneServices] from a [ClassicShellHost] together with
/// shell-owned [ClassicDiagnosticsStore], [ClassicKeymapStore], and callbacks.
ClassicPaneServices classicPaneServices({
  required AppLocalizations l10n,
  required ClassicShellHost host,
  required ClassicDiagnosticsStore diagnostics,
  required ClassicKeymapStore keymap,
  ClassicPaneCallbacks? callbacks,
}) =>
    ClassicPaneServices(
      store: host.store,
      edits: host.edits,
      draft: host.draft,
      batch: host.batch,
      multi: host.multi,
      apps: host.appsStore,
      diagnostics: diagnostics,
      keymap: keymap,
      cardLook: host.cardLook,
      notices: host.notices,
      toasts: host.toasts,
      pane: host.pane,
      callbacks: callbacks ??
          ClassicPaneCallbacks(
            onResizeCard: (i, s) => host.arrange.resizeCard(l10n, i, s),
            onResizeCards: (ids, s, all) =>
                host.arrange.resizeCards(l10n, ids, s, all),
            onThemeStyleChanged: host.setThemeStyle,
            onOpenExternalUrl: host.openExternalUrl,
            onZoomIn: (i) => host.zoom.zoomIn(i),
            onArrangeWindows: host.arrangeWindows,
          ),
    );

class _ClassicHostOwned {
  _ClassicHostOwned(this.host)
      : diagnostics = ClassicDiagnosticsStore(host.store),
        keymap = ClassicKeymapStore(host.store),
        outboxes = ClassicOutboxRegistry();

  final ClassicShellHost host;
  final ClassicDiagnosticsStore diagnostics;
  final ClassicKeymapStore keymap;
  final ClassicOutboxRegistry outboxes;

  void dispose() {
    outboxes.dispose();
    keymap.dispose();
    diagnostics.dispose();
  }
}

/// Top-level M4 Classic shell entry bridging M2 [ClassicShellWidget],
/// M3 [ClassicPaneHost] / [ClassicZoomStage] / dialogs, and M1 stores.
class ClassicShell extends StatefulWidget {
  const ClassicShell({
    super.key,
    required this.manager,
    this.customFrame = false,
    this.zoomed = false,
    this.maxHover = false,
    this.maxPressed = false,
    this.windowActive = true,
    this.hasModalBarrier,
    this.titleBarKey,
    this.leftHeaderKey,
    this.endHeaderKey,
    this.minCaptionKey,
    this.maxCaptionKey,
    this.closeCaptionKey,
    this.onWindowCommand,
    this.onThemeStyleChanged,
    this.connectBuilder,
    this.activeEditor,
  });

  final Manager manager;
  final bool customFrame;
  final bool zoomed;
  final bool maxHover;
  final bool maxPressed;
  final bool windowActive;
  final ValueNotifier<bool>? hasModalBarrier;

  final GlobalKey? titleBarKey;
  final GlobalKey? leftHeaderKey;
  final GlobalKey? endHeaderKey;
  final GlobalKey? minCaptionKey;
  final GlobalKey? maxCaptionKey;
  final GlobalKey? closeCaptionKey;

  final Future<void> Function(String command)? onWindowCommand;
  final ValueChanged<ModAvdThemeStyle>? onThemeStyleChanged;
  final ClassicConnectBuilder? connectBuilder;
  final Widget? activeEditor;

  @override
  State<ClassicShell> createState() => _ClassicShellState();
}

class _ClassicShellState extends State<ClassicShell> {
  _ClassicHostOwned? _owned;
  final ClassicTypingHandle _typingHandle = ClassicTypingHandle();

  _ClassicHostOwned _ensureOwned(ClassicShellHost host) {
    final existing = _owned;
    if (existing != null && identical(existing.host, host)) {
      return existing;
    }
    existing?.dispose();
    final created = _ClassicHostOwned(host);
    _owned = created;
    return created;
  }

  ClassicPaneServices _servicesFor(BuildContext ctx, ClassicShellHost host) {
    final owned = _ensureOwned(host);
    return classicPaneServices(
      l10n: AppLocalizations.of(ctx),
      host: host,
      diagnostics: owned.diagnostics,
      keymap: owned.keymap,
      callbacks: ClassicPaneCallbacks(
        onResizeCard: (i, s) {
          if (!mounted) return;
          host.arrange.resizeCard(AppLocalizations.of(context), i, s);
        },
        onResizeCards: (ids, s, all) {
          if (!mounted) return;
          host.arrange.resizeCards(AppLocalizations.of(context), ids, s, all);
        },
        onThemeStyleChanged: host.setThemeStyle,
        onOpenExternalUrl: host.openExternalUrl,
        onZoomIn: (i) => host.zoom.zoomIn(i),
        onArrangeWindows: host.arrangeWindows,
      ),
    );
  }

  @override
  void dispose() {
    _owned?.dispose();
    _owned = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ClassicShellWidget(
      manager: widget.manager,
      customFrame: widget.customFrame,
      zoomed: widget.zoomed,
      maxHover: widget.maxHover,
      maxPressed: widget.maxPressed,
      windowActive: widget.windowActive,
      titleBarKey: widget.titleBarKey,
      leftHeaderKey: widget.leftHeaderKey,
      endHeaderKey: widget.endHeaderKey,
      minCaptionKey: widget.minCaptionKey,
      maxCaptionKey: widget.maxCaptionKey,
      closeCaptionKey: widget.closeCaptionKey,
      onWindowCommand: widget.onWindowCommand,
      onThemeStyleChanged: widget.onThemeStyleChanged,
      connectBuilder: widget.connectBuilder,
      activeEditor: widget.activeEditor,
      canShowPage: (where, host) => classicCanShowPage(
        host.store,
        host.cardLook,
        host.multi,
        where,
        draft: host.draft,
      ),
      paneBuilder: (ctx, loc, host) => ClassicPaneHost(
        svc: _servicesFor(ctx, host),
        location: loc,
        isOverlay: MediaQuery.sizeOf(ctx).width <= 780,
        framed: false,
      ),
      liveStageBuilder: (ctx, inst, tile, host) {
        final owned = _ensureOwned(host);
        return ClassicZoomStage(
          inst: inst,
          store: host.store,
          cardLook: host.cardLook,
          notices: host.notices,
          outboxes: owned.outboxes,
          zoomController: host.zoom,
          hasModalBarrier: widget.hasModalBarrier,
          typingHandle: _typingHandle,
          quietUntilMs: host.zoom.quietUntil?.millisecondsSinceEpoch ?? 0,
          onSaveShot: host.saveShot,
          onShowWindow: host.showWindow,
          placeholder: ClassicLandscape(
            seed: inst['index'] is int ? inst['index'] as int : 0,
          ),
        );
      },
      liveKeysBuilder: (ctx, inst, tile, host) {
        if (inst['status'] != 'online') return const SizedBox.shrink();
        final owned = _ensureOwned(host);
        return ClassicZoomKeysBar(
          inst: inst,
          store: host.store,
          notices: host.notices,
          outboxes: owned.outboxes,
          typingHandle: _typingHandle,
          showKeyboardButton: true,
          onOpenFolder: (what) => unawaited(host.openFolder(what)),
        );
      },
      onDeleteInstance: (ctx, index, host) =>
          showClassicDeleteDialog(ctx, _servicesFor(ctx, host), index),
      onStorageAction: (ctx, index, act, host) =>
          showClassicStorageActionDialog(ctx, _servicesFor(ctx, host), index, act),
      onImportArchive: (ctx, host) =>
          showClassicInstanceArchiveDialog(ctx, _servicesFor(ctx, host)),
    );
  }
}
