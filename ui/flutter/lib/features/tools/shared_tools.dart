import 'package:fluent_ui/fluent_ui.dart';

import '../../brand.dart';
import '../../model.dart';
import '../classic/panes/classic_pane_host.dart';
import '../classic/panes/classic_pane_keymap_macro.dart';
import '../classic/panes/classic_pane_parts.dart';
import '../classic/shell/classic_toasts.dart';
import '../classic/state/classic_apps_store.dart';
import '../classic/state/classic_batch.dart';
import '../classic/state/classic_card_look.dart';
import '../classic/state/classic_diagnostics_store.dart';
import '../classic/state/classic_draft.dart';
import '../classic/state/classic_edits.dart';
import '../classic/state/classic_keymap_store.dart';
import '../classic/state/classic_multi_state.dart';
import '../classic/state/classic_notices.dart';
import '../classic/state/classic_pane_controller.dart';
import '../classic/state/classic_store.dart';
import '../classic/state/classic_toast_controller.dart';
import '../classic/state/classic_tokens.dart';

/// Mount the same tools in the navigation workspace without changing layouts.
class SharedTools extends StatefulWidget {
  const SharedTools(
    this.manager,
    this.kind, {
    super.key,
    required this.onZoom,
    this.targets = const [],
    this.inlineMacro = false,
    this.index,
    this.page = '',
  });
  final ValueChanged<int> onZoom;
  final bool inlineMacro;
  final List<int> targets;
  final Manager manager;
  final String kind;
  final int? index;
  final String page;

  @override
  State<SharedTools> createState() => _SharedToolsState();
}

class _SharedToolsState extends State<SharedTools> {
  late final ClassicPaneServices svc;

  @override
  void initState() {
    super.initState();
    final store = ClassicStore(widget.manager);
    final edits = ClassicEditsStore(store);
    final look = ClassicCardLook();
    final notices = ClassicNotices(store, look);
    final batch = ClassicBatchController(
      store: store,
      edits: edits,
      cardLook: look,
      notices: notices,
    );
    final multi = ClassicMultiController(
      store: store,
      batch: batch,
      edits: edits,
      cardLook: look,
    );
    final pane = ClassicPaneController(
      store: store,
      edits: edits,
      cardLook: look,
    );
    svc = ClassicPaneServices(
      store: store,
      edits: edits,
      cardLook: look,
      notices: notices,
      batch: batch,
      multi: multi,
      pane: pane,
      draft: ClassicDraftController(store),
      apps: ClassicAppsStore(store),
      diagnostics: ClassicDiagnosticsStore(store),
      keymap: ClassicKeymapStore(store),
      callbacks: ClassicPaneCallbacks(onZoomIn: widget.onZoom),
      toasts: ClassicToastController(notices: notices),
    );
    if (widget.kind == 'batch') {
      multi.start();
      for (final id in widget.targets) {
        batch.setPicked(id, true);
      }
    }
    if (!widget.inlineMacro) pane.onClosed = (_) => Navigator.of(context).pop();
    if (!pane.openPane(
      ClassicPaneLocation(
        kind: widget.kind,
        id: widget.index,
        page: widget.page,
      ),
    )) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !widget.inlineMacro) Navigator.of(context).pop();
      });
    }
    store.addListener(_checkTarget);
  }

  void _checkTarget() {
    final id = widget.index;
    if (id != null && svc.store.instanceByIndex(id) == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && ModalRoute.of(context)?.isCurrent == true) {
          svc.pane.closePane();
        }
      });
    }
  }

  @override
  void dispose() {
    svc.store.removeListener(_checkTarget);
    svc.toasts.dispose();
    svc.pane.dispose();
    svc.keymap.dispose();
    svc.diagnostics.dispose();
    svc.multi.dispose();
    svc.draft.dispose();
    svc.apps.dispose();
    svc.batch.dispose();
    svc.notices.dispose();
    svc.edits.dispose();
    svc.store.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = ClassicTokens.resolve(
      fluent: ModAvdTokens.of(context),
      dark: FluentTheme.of(context).brightness == Brightness.dark,
      colorId: widget.manager.themeColor.value,
      highContrast: MediaQuery.highContrastOf(context),
    );
    if (widget.inlineMacro) {
      return ClassicTokensScope(
        tokens: tokens,
        child: ListenableBuilder(
          listenable: Listenable.merge([svc.store, svc.toasts]),
          builder: (context, _) {
            final inst = svc.store.instanceByIndex(widget.index);
            if (inst == null) return const SizedBox.shrink();
            return Stack(
              children: [
                ClassicPaneKeymapMacro(svc: svc, inst: inst, inline: true),
                if (!svc.toasts.inDialog)
                  ClassicToastOverlay(controller: svc.toasts),
              ],
            );
          },
        ),
      );
    }
    return ClassicTokensScope(
      tokens: tokens,
      child: DefaultTextStyle(
        style: tokens.textStyle(),
        child: Stack(
          children: [
            Center(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Container(
                  width: 520,
                  constraints: const BoxConstraints(maxHeight: 840),
                  decoration: BoxDecoration(
                    color: tokens.panel,
                    borderRadius: BorderRadius.circular(8),
                    boxShadow: tokens.shadow3,
                    border: Border.all(color: tokens.line),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: ListenableBuilder(
                    listenable: Listenable.merge([
                      svc.edits,
                      svc.notices,
                      svc.batch,
                      svc.apps,
                      svc.draft,
                      svc.multi,
                    ]),
                    builder: (_, _) => ClassicPaneHost(svc: svc, framed: false),
                  ),
                ),
              ),
            ),
            ListenableBuilder(
              listenable: svc.toasts,
              builder: (_, _) => svc.toasts.inDialog
                  ? const SizedBox.shrink()
                  : ClassicToastOverlay(controller: svc.toasts),
            ),
          ],
        ),
      ),
    );
  }
}
