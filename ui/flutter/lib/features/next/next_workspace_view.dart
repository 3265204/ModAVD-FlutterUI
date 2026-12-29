import 'dart:async';

import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter/services.dart'
    show Clipboard, ClipboardData, LogicalKeyboardKey;

import '../../application/next_controller.dart';
import '../../brand.dart';
import '../../domain/instance_state.dart';
import '../../domain/next_workspace.dart';
import '../../domain/values.dart';
import '../../explorer_motion.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../l10n/locale_policy.dart';
import '../../model.dart' show UiPreferences;
import '../../motion_overlays.dart';
import '../../presentation/manager_controls.dart';
import '../../presentation/manager_text.dart';
import '../../transport/next_cli.dart';
import '../instances/gallery_source.dart';
import '../instances/instance_information.dart';
import '../instances/instance_sort.dart';
import '../instances/instance_table.dart';
import '../instances/instance_visuals.dart';
import 'next_dialogs.dart';
import 'next_games.dart';

part 'next_details.dart';
part 'next_environment.dart';
part 'next_snapshot.dart';

class NextWorkspaceView extends StatefulWidget {
  const NextWorkspaceView({
    super.key,
    required this.host,
    required this.preferences,
  });
  final NextHost host;
  final ValueNotifier<UiPreferences> preferences;
  @override
  State<NextWorkspaceView> createState() => _NextWorkspaceViewState();
}

class _NextWorkspaceViewState extends State<NextWorkspaceView>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver
    implements InstanceSource {
  late final c = NextController(widget.host);
  late final motion = ExplorerMotion(this);
  final tableController = InstanceTableController();
  InstanceOrder order = const InstanceOrder();
  Timer? _timer;
  bool _active = true;
  DeviceId? _last;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    c.addListener(_changed);
    if (widget.host case final BundledNextHost host) {
      host.menu((key) {
        if (!mounted || ModalRoute.of(context)?.isCurrent != true || c.busy) {
          return;
        }
        switch (key) {
          case 'o':
            c.choose();
          case 'n':
            _configure();
          case 'r':
            c.refresh(manual: true);
        }
      });
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(c.restore());
    });
    _timer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (_active) unawaited(c.refresh());
    });
  }

  void _changed() {
    if (widget.preferences.value.theme != c.theme ||
        widget.preferences.value.language != c.language) {
      widget.preferences.value = (
        theme: c.theme,
        language: c.language,
        languageChoice: c.language,
        systemLanguage: null,
      );
    }
    final next = c.current?.id;
    if (_last != next) {
      final previous = _last;
      _last = next;
      if (previous == null ||
          next == null ||
          previous.root != next.root ||
          MediaQuery.disableAnimationsOf(context) ||
          MediaQuery.accessibleNavigationOf(context)) {
        motion.snap(item: next?.index, open: next != null);
      } else {
        motion.show(item: next.index, open: true);
      }
    }
    setState(() {});
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _active = state == AppLifecycleState.resumed;
    if (_active) unawaited(c.refresh());
  }

  @override
  void dispose() {
    _timer?.cancel();
    if (widget.host case final BundledNextHost host) host.menu(null);
    WidgetsBinding.instance.removeObserver(this);
    c.dispose();
    motion.dispose();
    super.dispose();
  }

  @override
  Object get sessionKey => c.inventory?.root ?? c;
  @override
  bool get live => c.inventory != null && !c.busy;
  @override
  InstancePower power(Json row) {
    if (c.affected == row['index']) {
      if (c.operation?.starts == true) {
        return (phase: PowerPhase.starting, progress: null);
      }
      if (c.operation == NextOperation.stop) {
        return (phase: PowerPhase.stopping, progress: null);
      }
      if (c.operation == NextOperation.resume) {
        return (phase: PowerPhase.creating, progress: null);
      }
    }
    return powerState(row, const []);
  }

  @override
  InstanceActivity? activityFor(Json row, InstancePower value) => null;

  VoidCallback? _power(Json row) {
    final item = c.inventory?.instances[row['index']];
    if (item == null || c.busy) return null;
    final op = item.online
        ? NextOperation.stop
        : item.offline
        ? (c.windows ? NextOperation.open : NextOperation.start)
        : item.resumable
        ? NextOperation.resume
        : null;
    return op == null ? null : () => c.power(item, op);
  }

  Future<void> _configure([NextInstance? item]) async {
    final inventory = c.inventory;
    if (c.busy || inventory == null || item == null && !inventory.canCreate) {
      return;
    }
    final profile = await showManagerDialog<NextProfile>(
      context: context,
      builder: (_) => ProfileEditor(engine: inventory.engine, item: item),
    );
    if (mounted && profile != null && c.inventory?.root == inventory.root) {
      await c.configure(item, profile);
    }
  }

  Future<void> _remove(NextInstance item) async {
    if (await confirmDevice(context, item, remove: true) && mounted) {
      await c.power(item, NextOperation.delete);
    }
  }

  Future<void> _install(NextInstance item) async {
    final path = await c.chooseApk();
    if (mounted &&
        path != null &&
        await confirmDevice(context, item, remove: false) &&
        mounted) {
      await c.install(item, path);
    }
  }

  Future<void> _environment() async {
    if (c.busy) return;
    if (c.inventory != null) unawaited(c.inspect());
    await showManagerDialog<void>(
      context: context,
      builder: (_) => _Environment(controller: c),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = context.strings, inventory = c.inventory, current = c.current;
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.keyO, meta: true): c.choose,
        const SingleActivator(LogicalKeyboardKey.keyR, meta: true): () =>
            c.refresh(manual: true),
        const SingleActivator(LogicalKeyboardKey.keyN, meta: true): () =>
            _configure(),
        const SingleActivator(LogicalKeyboardKey.comma, meta: true):
            _environment,
        if (current != null)
          const SingleActivator(LogicalKeyboardKey.f10, shift: true): () =>
              tableController.showActions(current.index),
      },
      child: Focus(
        autofocus: true,
        child: ColoredBox(
          color: context.tokens.shellBackdrop,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 16, 12),
                child: Row(
                  children: [
                    ModAvdBrand.logo(s),
                    space8,
                    Text(
                      'ModAVD',
                      style: FluentTheme.of(context).typography.bodyStrong,
                    ),
                    space12,
                    if (inventory != null)
                      Expanded(
                        child: Tooltip(
                          message: inventory.root.path,
                          child: Text(
                            inventory.root.path,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              color: secondaryInk(context),
                            ),
                          ),
                        ),
                      )
                    else
                      const Spacer(),
                    space12,
                    if (inventory != null) ...[
                      Button(
                        style: subtleCommand(context),
                        onPressed: c.busy ? null : c.choose,
                        child: Text(s.nextMacChange),
                      ),
                      Tooltip(
                        message: s.refresh,
                        child: IconButton(
                          icon: const WindowsIcon(
                            WindowsIcons.refresh,
                            size: 16,
                          ),
                          onPressed: c.busy || c.refreshing
                              ? null
                              : () => c.refresh(manual: true),
                        ),
                      ),
                      space8,
                    ],
                    Tooltip(
                      message: s.appSettings,
                      child: IconButton(
                        key: const ValueKey('next-settings'),
                        icon: const WindowsIcon(
                          WindowsIcons.settings,
                          size: 16,
                        ),
                        onPressed: c.busy ? null : _environment,
                      ),
                    ),
                  ],
                ),
              ),
              if (c.busy)
                const ManagerProgressBar()
              else
                const SizedBox(height: 3),
              if (c.error != null || c.notice != null || c.busy) _Feedback(c),
              if (c.hasStale)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 6,
                  ),
                  child: Row(
                    children: [
                      Expanded(child: Text(s.nextMacLegacy)),
                      space12,
                      Button(
                        key: const ValueKey('clean-shortcuts'),
                        onPressed: c.busy ? null : () => c.forget(),
                        child: Text(s.nextMacClean),
                      ),
                    ],
                  ),
                ),
              Expanded(
                child: Container(
                  margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                  decoration: BoxDecoration(
                    color: context.tokens.paneCanvasFill,
                    borderRadius: BorderRadius.circular(9),
                    border: Border.all(color: context.tokens.paneCanvasBorder),
                  ),
                  child: inventory == null
                      ? _welcome(context)
                      : Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(child: _list(context, inventory)),
                            if (current != null) ...[
                              Container(
                                width: 1,
                                color: context.tokens.dividerStroke,
                              ),
                              SizedBox(
                                width: MediaQuery.sizeOf(context).width < 910
                                    ? 334
                                    : 390,
                                child: AnimatedBuilder(
                                  animation: motion,
                                  child: _Details(
                                    key: ValueKey(current.boot),
                                    controller: c,
                                    item: current,
                                    power: power(current.row),
                                    configure: () => _configure(current),
                                    remove: () => _remove(current),
                                    install: () => _install(current),
                                  ),
                                  builder: (_, child) => Opacity(
                                    opacity: motion.detailsOpacity,
                                    child: Transform.translate(
                                      offset: motion.detailsOffset,
                                      child: child,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _welcome(BuildContext context) {
    final s = context.strings;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ModAvdBrand.logo(s, large: true),
              gap20,
              Text(
                s.nextMacIntro,
                style: FluentTheme.of(context).typography.title,
              ),
              gap12,
              Text(
                s.nextMacHint,
                style: TextStyle(color: secondaryInk(context)),
                textAlign: TextAlign.center,
              ),
              gap20,
              FilledButton(
                key: const ValueKey('choose-workspace'),
                onPressed: c.busy ? null : c.choose,
                child: Text(s.nextMacChooseWorkspace),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _list(BuildContext context, NextInventory inventory) {
    final s = context.strings;
    final items = [for (final item in inventory.instances.values) item.row];
    order.sort(items, s, this);
    final online = inventory.instances.values.where((i) => i.online).length;
    return LayoutBuilder(
      builder: (context, bounds) {
        final layout = InstanceTableLayout(bounds.maxWidth, 0, motion.extent);
        final current = c.current;
        final showFrame =
            current != null &&
            current.online &&
            c.preview?.boot == current.boot;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 18, 14),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          s.allInstances,
                          style: FluentTheme.of(context).typography.subtitle,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          s.nextMacCount(online, items.length),
                          style: TextStyle(
                            fontSize: 12,
                            color: secondaryInk(context),
                          ),
                        ),
                      ],
                    ),
                  ),
                  FilledButton(
                    key: const ValueKey('create-instance'),
                    onPressed: c.busy || !inventory.canCreate
                        ? null
                        : () => _configure(),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const WindowsIcon(WindowsIcons.add, size: 14),
                        space8,
                        Text(s.createInstance),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            if (items.isEmpty)
              Expanded(child: Center(child: Text(s.emptyInstances)))
            else ...[
              InstanceTableHeader(
                layout: layout,
                order: order,
                onChange: (next) => setState(() => order = next),
              ),
              Expanded(
                flex: showFrame ? items.length.clamp(1, 4) : 1,
                child: ListView.builder(
                  padding: const EdgeInsets.fromLTRB(8, 4, 8, 8),
                  itemExtent: 46,
                  itemCount: items.length,
                  itemBuilder: (context, offset) {
                    final row = items[offset],
                        item = inventory.instances[row['index']]!;
                    void capture() {
                      c.select(item.index);
                      c.capture(item);
                    }

                    return InstanceTableRow(
                      key: ValueKey(item.id),
                      controller: tableController,
                      layout: layout,
                      source: this,
                      item: row,
                      active: item.index == c.selected,
                      selectionMotion: motion,
                      onSelect: c.select,
                      onOpen: c.select,
                      onActivate: (id, _) => c.select(id),
                      powerAction: _power,
                      onRefreshScreen: live && item.online ? capture : null,
                      onManualScreenshot: live && item.online ? capture : null,
                      onInstallApk: live && item.online
                          ? () => _install(item)
                          : null,
                      onDelete: live && (item.offline || item.failed)
                          ? () => _remove(item)
                          : null,
                    );
                  },
                ),
              ),
              if (showFrame)
                Expanded(
                  flex: 5,
                  child: _Snapshot(controller: c, item: current),
                ),
            ],
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      s.nextMacManager(c.version ?? '—'),
                      style: TextStyle(
                        fontSize: 12,
                        color: secondaryInk(context),
                      ),
                    ),
                  ),
                  HyperlinkButton(
                    onPressed: c.busy ? null : _environment,
                    child: Text(s.nextMacEnvironment),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}
