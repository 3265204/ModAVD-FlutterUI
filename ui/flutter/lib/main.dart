import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as viewer_ui;

import 'package:file_selector/file_selector.dart';
import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter/gestures.dart'
    show kPrimaryMouseButton, kDoubleTapTimeout, kDoubleTapTouchSlop;
import 'package:flutter/services.dart'
    show
        MethodChannel,
        Clipboard,
        ClipboardData,
        MissingPluginException,
        PlatformException,
        LogicalKeyboardKey,
        KeyDownEvent;
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:cupertino_ui/cupertino_ui.dart'
    show GlobalCupertinoLocalizations;
import 'package:path/path.dart' as path;

import 'backend.dart';
import 'model.dart';
import 'live_viewer.dart';
import 'features/keymap/keymap_editor.dart';
import 'features/keymap/keymap_transfer.dart';
import 'features/keymap/mapping_capabilities_dialog.dart';
import 'features/keymap/vendor_compatibility_preview.dart';
import 'features/creation/creation_flow.dart';
import 'features/creation/creation_dialogs.dart';
import 'features/components/component_plan.dart';
import 'features/components/component_license_dialog.dart';
import 'presentation/editor_session.dart';
import 'domain/instance_target.dart';
import 'domain/manager_launch.dart';
import 'transport/view_preference.dart';
import 'features/instances/instance_visuals.dart';
import 'features/instances/instance_table.dart';
import 'features/instances/instance_information.dart';
import 'features/instances/instance_logs.dart';
import 'features/instances/proxy_report.dart';
import 'features/tools/diagnostic_change.dart';
import 'features/instances/instance_sort.dart';
import 'features/instances/gallery_controls.dart';
import 'tiles.dart';
import 'features/connection/connection_page.dart';
import 'domain/manager_update.dart';
import 'features/updates/update_flow.dart';
import 'features/updates/update_panel.dart';
import 'features/licenses/manager_licenses.dart';
import 'features/tasks/job_card.dart';
import 'features/tasks/session_messages.dart';
import 'features/tools/target_dialogs.dart';
import 'features/tools/storage_overview.dart';
import 'features/tools/diagnostics.dart';
import 'domain/manager_reports.dart';
import 'features/tools/targeted_actions.dart';
import 'brand.dart';
import 'explorer_motion.dart';
import 'shortcut.dart';
import 'quiet_slider.dart';
import 'performance.dart';
import 'presentation/manager_controls.dart';
import 'presentation/manager_typography.dart';
import 'presentation/editor_frame.dart';
import 'presentation/manager_form.dart';
import 'l10n/generated/app_localizations.dart';
import 'l10n/locale_policy.dart';
import 'presentation/navigation.dart';
import 'presentation/manager_text.dart';
import 'pane_motion.dart';
import 'motion_overlays.dart';
import 'motion_presence.dart';
import 'manager_focus_mode.dart';

part 'common.dart';
part 'instances.dart';
part 'create_instance.dart';
part 'editor_page.dart';
part 'tools.dart';
part 'update_settings.dart';
part 'device.dart';
part 'migration.dart';

const _motionChannel = MethodChannel('modavd/motion');
final _windowsMotionDisabled = ValueNotifier(false);

bool _reducedMotion(BuildContext context) =>
    _windowsMotionDisabled.value ||
    MediaQuery.disableAnimationsOf(context) ||
    MediaQuery.accessibleNavigationOf(context);

Widget _readProgress(BuildContext context, {double? value, bool ring = false}) {
  if (value == null && _reducedMotion(context)) {
    return const WindowsIcon(WindowsIcons.sync, size: 13);
  }
  return ring ? ProgressRing(value: value) : ProgressBar(value: value);
}

Future<void> _listenForWindowsMotion() async {
  if (!Platform.isWindows) return;
  var gotEvent = false;
  _motionChannel.setMethodCallHandler((call) async {
    if (call.method == 'changed' && call.arguments is bool) {
      gotEvent = true;
      _windowsMotionDisabled.value = call.arguments as bool;
    }
  });
  try {
    final setting = await _motionChannel
        .invokeMethod<bool>('getDisabled')
        .timeout(const Duration(milliseconds: 120), onTimeout: () => null);
    if (!gotEvent && setting != null) _windowsMotionDisabled.value = setting;
  } on MissingPluginException {
    // Older runners and tests still use the framework accessibility flags.
  } on PlatformException {
    // The framework flags remain available if the native read fails.
  }
}

Future<void> main(List<String> args) async {
  WidgetsFlutterBinding.ensureInitialized();
  await _listenForWindowsMotion();
  // Limit retained cache entries, not the size of anything being painted.
  final imageCache = PaintingBinding.instance.imageCache;
  imageCache.maximumSize = 20;
  imageCache.maximumSizeBytes = 8 << 20;
  final entry = ManagerLaunch.detect(
    windows: Platform.isWindows,
    executable: Platform.resolvedExecutable,
    arguments: args,
  );
  final manager = Manager.forLaunch(entry);
  final tiles = await ViewPreference.read();
  if (manager.managed) {
    unawaited(
      manager.connectManaged(_takeManagedSession).catchError((Object _) {
        // The window presents Manager.issue; no credentials or automatic fallback.
      }),
    );
  }
  runApp(
    Launcher(
      manager: manager,
      initialTiles: tiles,
      onViewChanged: ViewPreference.save,
    ),
  );
}

Future<Session> _takeManagedSession() async {
  const frame = MethodChannel('modavd/frame');
  final packet = await frame.invokeListMethod<Object?>('takeManagerBootstrap');
  if (packet == null ||
      packet.length != 2 ||
      packet[0] is! String ||
      packet[1] is! int) {
    throw const Problem.local(ManagerFault.bootstrapMissing);
  }
  return Session.managed(
    executable: Platform.resolvedExecutable,
    parentPid: packet[1]! as int,
    packet: packet[0]! as String,
  );
}

class Launcher extends StatelessWidget {
  final Manager manager;
  final GlobalKey<ShellState>? shell;
  final bool initialTiles;
  final ValueChanged<bool>? onViewChanged;
  const Launcher({
    super.key,
    required this.manager,
    this.shell,
    this.initialTiles = false,
    this.onViewChanged,
  });
  @override
  Widget build(BuildContext context) => ValueListenableBuilder<UiPreferences>(
    valueListenable: manager.uiPreferences,
    child: Shell(
      key: shell,
      manager: manager,
      initialTiles: initialTiles,
      onViewChanged: onViewChanged,
    ),
    builder: (_, appearance, child) => FluentApp(
      title: 'ModAVD',
      debugShowCheckedModeBanner: false,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        FluentLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [Locale('zh', 'CN'), Locale('en')],
      locale: resolveManagerLocale(
        appearance.language,
        WidgetsBinding.instance.platformDispatcher.locale,
      ),
      themeMode: switch (appearance.theme) {
        'dark' => ThemeMode.dark,
        'light' => ThemeMode.light,
        _ => ThemeMode.system,
      },
      theme: ModAvdBrand.theme(dark: false),
      darkTheme: ModAvdBrand.theme(dark: true),
      builder: (context, navigator) => ValueListenableBuilder<bool>(
        valueListenable: _windowsMotionDisabled,
        child: ManagerFocusMode(child: navigator ?? const SizedBox.shrink()),
        builder: (context, _, navigator) {
          final theme = FluentTheme.of(context);
          final reduce = _reducedMotion(context);
          return MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: reduce),
            child: FluentTheme(
              data: reduce
                  ? theme.copyWith(
                      fasterAnimationDuration: Duration.zero,
                      fastAnimationDuration: Duration.zero,
                      mediumAnimationDuration: Duration.zero,
                      slowAnimationDuration: Duration.zero,
                    )
                  : theme.copyWith(
                      fasterAnimationDuration: const Duration(
                        milliseconds: MotionSpec.press,
                      ),
                      fastAnimationDuration: const Duration(
                        milliseconds: MotionSpec.response,
                      ),
                      mediumAnimationDuration: const Duration(
                        milliseconds: MotionSpec.flyoutIn,
                      ),
                      slowAnimationDuration: const Duration(
                        milliseconds: MotionSpec.disclosure,
                      ),
                    ),
              child: navigator ?? const SizedBox.shrink(),
            ),
          );
        },
      ),
      home: child,
    ),
  );
}

class Shell extends StatefulWidget {
  final Manager manager;
  final bool initialTiles;
  final ValueChanged<bool>? onViewChanged;
  const Shell({
    super.key,
    required this.manager,
    required this.initialTiles,
    this.onViewChanged,
  });
  @override
  State<Shell> createState() => ShellState();
}

class ShellState extends State<Shell> with TickerProviderStateMixin {
  late AppLocalizations strings;
  void redraw(VoidCallback change) {
    if (mounted) setState(change);
  }

  Manager get m => widget.manager;
  bool get dark => FluentTheme.of(context).brightness == Brightness.dark;
  Color get minor => dark ? const Color(0xffc8c8c8) : const Color(0xff5d5d5d);
  Color get accent => ModAvdBrand.ink(dark);
  Color get good => dark ? const Color(0xff70deb1) : const Color(0xff087349);
  Color get bad => dark ? const Color(0xffffa89a) : const Color(0xffb22b21);
  Color get hair => surfaceBorder(context);
  final rowFocus = FocusNode(debugLabel: 'Instance view');
  final _searchFlyout = FlyoutController();
  CreationRequirements? createRequirements;
  CreationDraft? createDraft;
  final viewScroll = ScrollController();
  final galleryController = GalleryController();
  late bool tiles = widget.initialTiles;
  bool viewFocused = false;
  int tileRevision = 0;

  void setTiles(bool enable) {
    if (tiles == enable) return;
    setState(() {
      _clearRepeat();
      tiles = enable;
    });
    widget.onViewChanged?.call(enable);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !viewScroll.hasClients) return;
      layoutReveal?.call();
    });
  }

  VoidCallback? layoutReveal;
  final folder = TextEditingController(), filter = TextEditingController();
  int page = 0;
  static const _inspectorWidth = 242.0, _inspectorMin = 800.0;
  static const _defaultToolbarHeight = 48.0;
  final _shellContentKey = GlobalKey(), _explorerToolbarKey = GlobalKey();
  late final _explorerMotion = ExplorerMotion(this);
  ValueNotifier<double> get _inspectorExtent => _explorerMotion.extent;
  double _inspectorTop = _defaultToolbarHeight;
  bool _inspectorTarget = false;
  bool _inspectorCompact = false;
  Json? _inspectorRow;
  Object? _inspectorSession;

  void _resizeInspector(
    Json? row, {
    required int? selected,
    required bool animate,
  }) {
    final sameSession = m.connected && _inspectorSession == m.sessionKey;
    if (!sameSession) {
      _inspectorSession = m.connected ? m.sessionKey : null;
      _inspectorRow = null;
    }
    final wants = row != null;
    if (wants) {
      _inspectorRow = row;
      _inspectorCompact = tiles;
    }
    if (!sameSession || !animate || _reducedMotion(context)) {
      _explorerMotion.snap(item: selected, open: wants);
      if (!wants) _inspectorRow = null;
    } else {
      _explorerMotion.show(item: selected, open: wants);
    }
    _inspectorTarget = wants;
  }

  // Match the actual toolbar height, including enlarged text or an InfoBar.
  // This is not measured during animation frames.
  void _alignInspector() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || page != 0 || chosen != null) return;
      final toolbar = _explorerToolbarKey.currentContext?.findRenderObject();
      final shell = _shellContentKey.currentContext?.findRenderObject();
      if (toolbar is! RenderBox || shell is! RenderBox || !toolbar.hasSize) {
        return;
      }
      final y = toolbar
          .localToGlobal(Offset(0, toolbar.size.height), ancestor: shell)
          .dy;
      if (y.isFinite && _inspectorTop != y) redraw(() => _inspectorTop = y);
    });
  }

  // Only an accepted tap changes selection. A pending second click never
  // holds up the first click, and is scoped to this session and instance.
  ({
    int index,
    Object session,
    Offset position,
    viewer_ui.PointerDeviceKind? kind,
  })?
  _lastTap;
  Timer? _repeatExpiry;
  Rect? _repeatAnchor;

  void _clearRepeat() {
    _repeatExpiry?.cancel();
    _lastTap = null;
    _repeatAnchor = null;
  }

  void _selectInstance(int index) {
    rowFocus.requestFocus();
    redraw(() {
      _clearRepeat();
      selection = index;
    });
  }

  void _activateInstance(int index, TapUpDetails tap) {
    final previous = _lastTap;
    final position = tap.globalPosition;
    final mouse = tap.kind == viewer_ui.PointerDeviceKind.mouse;
    final slop = mouse ? 6.0 : kDoubleTapTouchSlop;
    if (previous != null &&
        previous.index == index &&
        selection == index &&
        previous.session == m.sessionKey &&
        previous.kind == tap.kind &&
        (position - previous.position).distance <= slop) {
      openInstance(index);
      return;
    }
    _selectInstance(index);
    _lastTap = (
      index: index,
      session: m.sessionKey,
      position: position,
      kind: tap.kind,
    );
    // The opening dock can slide a power button or a different gallery cell
    // under the pointer. Preserve just that click point during the reflow.
    final shell = _shellContentKey.currentContext?.findRenderObject();
    if (shell is RenderBox &&
        shell.size.width >= _inspectorMin &&
        (tiles ? galleryInspector : inspector) &&
        _inspectorExtent.value != 1) {
      final hit = shell.globalToLocal(position);
      final end = Directionality.of(context) == TextDirection.ltr
          ? shell.size.width - hit.dx
          : hit.dx;
      if (tiles || end < _inspectorWidth + 60) {
        final area = Rect.fromCircle(center: hit, radius: slop);
        _repeatAnchor = tiles
            ? area
            : area.intersect(
                Rect.fromLTWH(
                  0,
                  hit.dy - tap.localPosition.dy,
                  shell.size.width,
                  46,
                ),
              );
      }
    }
    _repeatExpiry = Timer(kDoubleTapTimeout, () {
      if (_repeatAnchor == null) {
        _lastTap = null;
      } else {
        redraw(_clearRepeat);
      }
    });
  }

  Widget? _secondClickTarget() {
    final anchor = _repeatAnchor;
    final previous = _lastTap;
    if (anchor == null ||
        previous == null ||
        !_inspectorTarget ||
        previous.session != m.sessionKey ||
        previous.index != selection) {
      return null;
    }
    return Positioned.fromRect(
      rect: anchor,
      child: Listener(
        onPointerDown: (event) {
          if (event.buttons == kPrimaryMouseButton &&
              event.kind == previous.kind) {
            _repeatExpiry?.cancel();
          } else {
            redraw(_clearRepeat);
          }
        },
        onPointerCancel: (_) => redraw(_clearRepeat),
        onPointerSignal: (_) => redraw(_clearRepeat),
        child: GestureDetector(
          behavior: HitTestBehavior.translucent,
          onTapCancel: () {
            if (_lastTap == previous) redraw(_clearRepeat);
          },
          excludeFromSemantics: true,
          onTapUp: (tap) {
            if (_lastTap == previous && previous.kind == tap.kind) {
              openInstance(previous.index);
            }
          },
        ),
      ),
    );
  }

  Widget _inspectorDock() {
    final row = _inspectorRow;
    if (row == null || (!_inspectorTarget && _inspectorExtent.value == 0)) {
      return const SizedBox.shrink();
    }
    return AnimatedBuilder(
      animation: _inspectorExtent,
      child: AbsorbPointer(
        key: const ValueKey('instance-inspector'),
        absorbing: !_inspectorTarget,
        child: ExcludeFocus(
          excluding: !_inspectorTarget,
          child: ExcludeSemantics(
            excluding: !_inspectorTarget,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: dark ? const Color(0xff191919) : Colors.white,
                border: BorderDirectional(start: BorderSide(color: hair)),
              ),
              child: AnimatedBuilder(
                key: const ValueKey('inspector-content-motion'),
                animation: _explorerMotion,
                builder: (_, content) => Transform.translate(
                  offset: _explorerMotion.detailsOffset,
                  child: Opacity(
                    opacity: _explorerMotion.detailsOpacity,
                    child: content,
                  ),
                ),
                child: KeyedSubtree(
                  key: ValueKey(('inspector-instance', row['index'])),
                  child: InstanceInspector(
                    item: row,
                    source: m,
                    onOpen: openInstance,
                    action: _inspectorTarget ? powerAction(row) : null,
                    compact: _inspectorCompact,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
      builder: (_, child) => !_inspectorTarget && _inspectorExtent.value == 0
          ? const SizedBox.shrink()
          : PositionedDirectional(
              width: _inspectorWidth,
              end: -_inspectorWidth * (1 - _inspectorExtent.value),
              top: _inspectorTop,
              bottom: 0,
              child: child!,
            ),
    );
  }

  int? chosen;
  String search = '', platform = 'classic';
  InstanceFilter group = InstanceFilter.all;
  DeviceTab detailTab = DeviceTab.overview;
  String message = '', error = '';
  bool recheck = false;
  Timer? notifier;
  final cache = <String, Future<Json>>{};
  final _settledReads = Expando<Json>();
  var _paneAbort = Completer<void>();

  void releasePane() {
    _paneAbort.complete();
    _paneAbort = Completer<void>();
    cache.clear();
  }

  final busy = <String>{};
  EditorSession? _editor;
  EditorBuilder? get _editorBuilder => _editor?.build;
  bool get _editorInline => _editor?.inline ?? false;
  late final AppLifecycleListener _exitListener;
  final _componentJobIds = <String, String>{};

  int? selection;
  bool inspector = true, galleryInspector = false;
  InstanceOrder order = const InstanceOrder();
  List<(String, IconData)> get navigation => [
    (strings.emulators, WindowsIcons.devices3),
    (strings.engineComponents, WindowsIcons.package),
    (strings.storageSpace, WindowsIcons.hard_drive),
    (strings.taskCenter, WindowsIcons.history),
    (strings.diagnosticsAndLogs, WindowsIcons.diagnostic),
    (strings.appSettings, WindowsIcons.settings),
  ];
  static const frame = MethodChannel('modavd/frame');
  Future<void> _openOfficialInstall() async {
    try {
      if (await frame.invokeMethod<bool>('openOfficialInstall') == true) return;
    } catch (_) {
      // The fixed site remains available in the explanatory fallback.
    }
    if (mounted) {
      await inspect(
        strings.officialPackages,
        'https://github.com/ModAVD/ModAVD/releases',
        raw: true,
      );
    }
  }

  bool zoomed = false, maxHover = false, maxPressed = false;
  @override
  void initState() {
    super.initState();
    ManagerLicenses.ensureRegistered();
    _exitListener = AppLifecycleListener(
      onExitRequested: requestEditorExit,
      onStateChange: _visibilityChanged,
    );
    final initial = WidgetsBinding.instance.lifecycleState;
    if (initial == AppLifecycleState.hidden ||
        initial == AppLifecycleState.paused) {
      _visibilityChanged(initial!);
    }
    frame.setMethodCallHandler((call) async {
      if (call.method == 'state') {
        final a = call.arguments as List;
        redraw(() {
          zoomed = a[0];
          maxHover = a[1];
          maxPressed = a[2];
        });
      }
    });
    if (Platform.isWindows) unawaited(window('state'));
  }

  // A native picker or an adjacent window only makes us inactive. Stop
  // the idle event feed for hidden/minimized windows, never on focus loss.
  void _visibilityChanged(AppLifecycleState state) {
    if (!mounted) return;
    switch (state) {
      case AppLifecycleState.hidden || AppLifecycleState.paused:
        m.setViewSuspended(true);
      case AppLifecycleState.resumed || AppLifecycleState.inactive:
        m.setViewSuspended(false);
      case AppLifecycleState.detached:
        break;
    }
  }

  Future<void> window(String command) async {
    if (command == 'close' &&
        await requestEditorExit() == viewer_ui.AppExitResponse.cancel) {
      return;
    }
    if (!mounted) return;
    try {
      await frame.invokeMethod<void>(command);
    } on MissingPluginException {
      /* Widget smoke test */
    }
  }

  @override
  void dispose() {
    frame.setMethodCallHandler(null);
    _paneAbort.complete();
    cache.clear();
    layoutReveal = null;
    _clearRepeat();
    viewScroll.dispose();
    rowFocus.dispose();
    _railExtent.dispose();
    _explorerMotion.dispose();
    _searchFlyout.dispose();
    _navToggleFocus.dispose();
    _shellShortcutsFocus.dispose();
    _editorShortcutsFocus.dispose();
    folder.dispose();
    filter.dispose();
    notifier?.cancel();
    _exitListener.dispose();
    _editor?.finish(null);
    super.dispose();
  }

  void go(int index) {
    if (!mounted || (_editor == null && page == index && chosen == null)) {
      return;
    }
    if (_editor != null) {
      unawaited(
        _closeEditor(null).then((closed) {
          if (closed) go(index);
        }),
      );
      return;
    }
    setState(() {
      _clearRepeat();
      page = index;
      chosen = null;
      releasePane();
      detailTab = DeviceTab.overview;
    });
    if (index == 5) unawaited(m.refreshUiPreferences());
  }

  void openInstance(int index) {
    if (!mounted || (page == 0 && chosen == index)) return;
    if (_editor != null) {
      unawaited(
        _closeEditor(null).then((closed) {
          if (closed && mounted) openInstance(index);
        }),
      );
      return;
    }
    setState(() {
      page = 0;
      _clearRepeat();
      selection = index;
      chosen = index;
      detailTab = DeviceTab.overview;
      releasePane();
    });
  }

  void disconnect() {
    if (busy.isNotEmpty) return;
    if (_editor != null) {
      unawaited(
        _closeEditor(null).then((closed) {
          if (closed && mounted) disconnect();
        }),
      );
      return;
    }
    m.disconnect();
    setState(() {
      createDraft = null;
      createRequirements = null;
      page = 0;
      chosen = null;
      platform = 'classic';
      _clearRepeat();
      selection = null;
      releasePane();
      search = '';
      filter.clear();
      group = InstanceFilter.all;
      message = error = '';
    });
  }

  void refreshAll() async {
    setState(() {
      releasePane();
      tileRevision++;
    });
    await run(() => m.refresh(), key: 'refresh');
  }

  Future<void> connect(bool launch) async {
    if (m.connecting || m.entry != ManagerLaunch.diagnostics) return;
    final selected = folder.text;
    if (launch &&
        !await confirm(
          strings.launchServiceTitle,
          strings.launchServiceWarning(selected),
          ok: strings.launchAndConnect,
        )) {
      return;
    }
    if (!mounted) return;
    try {
      await m.connect(selected, launch: launch);
      if (!mounted) return;
      go(0);
    } catch (_) {
      /* connection page presents the scoped error */
    }
  }

  bool advancedConnection = false;

  Widget connectPage() => ConnectionPage(
    entry: m.entry,
    connecting: m.connecting,
    issue: m.issue,
    advanced: advancedConnection,
    folder: folder,
    progress: _readProgress(context),
    onClose: () => window('close'),
    onAdvanced: (value) => setState(() => advancedConnection = value),
    onConnect: connect,
  );

  Widget caption(String cmd, String name, IconData glyph) {
    final max = cmd == 'maximize';
    return Tooltip(
      message: name,
      child: _ShellHover(
        nativeHover: max && maxHover,
        builder: (active) => HoverButton(
          onPressed: () => window(cmd),
          builder: (context, states) {
            final down = states.isPressed || max && maxPressed;
            final close = cmd == 'close' && (active || down);
            final closeInk = dark
                ? const Color(0xffff9188)
                : const Color(0xffa62e22);
            final fill = close
                ? closeInk.withValues(alpha: down ? .23 : .13)
                : down
                ? (dark ? const Color(0x20ffffff) : const Color(0x22000000))
                : active
                ? (dark ? const Color(0x18ffffff) : const Color(0x0e000000))
                : Colors.transparent;
            // The painted plate hugs the top edge without changing the native hit zones.
            return SizedBox(
              width: 46,
              height: 48,
              child: Align(
                alignment: Alignment.topCenter,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: fill,
                    borderRadius: const BorderRadius.vertical(
                      bottom: Radius.circular(4),
                    ),
                    boxShadow: active ? _ShellHover.shadow : null,
                  ),
                  child: SizedBox(
                    width: 46,
                    height: 34,
                    child: Center(
                      child: WindowsIcon(
                        glyph,
                        size: 10,
                        color: close ? closeInk : null,
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  TitleBar chrome(double width, {bool navExpanded = false}) {
    final editing = _editorBuilder != null && !_editorInline;
    final list = !editing && page == 0 && chosen == null && m.connected;
    final back = editing || m.connected && chosen != null;
    return TitleBar(
      height: 48,
      isBackButtonVisible: false,
      leftHeader: m.connected
          ? Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(width: 5),
                if (!editing)
                  Semantics(
                    expanded: navExpanded,
                    child: Tooltip(
                      message: navExpanded
                          ? strings.collapseSidebar
                          : strings.expandSidebar,
                      child: SizedBox(
                        width: 38,
                        height: 32,
                        child: Listener(
                          onPointerDown: (_) => _navPointer = true,
                          onPointerCancel: (_) => _navPointer = false,
                          onPointerUp: (_) =>
                              scheduleMicrotask(() => _navPointer = false),
                          child: Button(
                            key: const ValueKey('navigation-toggle'),
                            focusNode: _navToggleFocus,
                            style: subtleCommand(context),
                            onPressed: () {
                              final byKeyboard = !_navPointer;
                              if (!byKeyboard) _navToggleFocus.unfocus();
                              toggleRail(width, byKeyboard: byKeyboard);
                            },
                            child: const WindowsIcon(
                              WindowsIcons.global_nav_button,
                              size: 16,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                if (back)
                  PaneBackButton(
                    onPressed: () {
                      if (editing) {
                        _closeEditor(null);
                      } else {
                        go(0);
                      }
                    },
                  ),
              ],
            )
          : null,
      icon: Padding(
        padding: EdgeInsets.only(left: m.connected ? 4 : 16),
        child: ModAvdBrand.logo(strings),
      ),
      title: GestureDetector(
        onDoubleTap: () => window('maximize'),
        child: const Text(
          'ModAVD',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w400,
            fontVariations: ManagerTypography.regular,
          ),
        ),
      ),
      endHeader: list
          ? width >= 730
                ? SizedBox(
                    width: width > 950 ? 268 : 162,
                    height: 32,
                    child: _searchBox(),
                  )
                : FlyoutTarget(
                    controller: _searchFlyout,
                    child: icon(
                      strings.searchEmulator,
                      WindowsIcons.search,
                      () {
                        _searchFlyout.showFlyout(
                          transitionDuration: motion(MotionSpec.flyoutIn),
                          reverseTransitionDuration: motion(
                            MotionSpec.flyoutOut,
                          ),
                          transitionCurve: Curves.linear,
                          transitionBuilder: managerFlyoutTransition,
                          builder: (_) => FlyoutContent(
                            child: SizedBox(
                              width: 244,
                              child: _searchBox(autofocus: true),
                            ),
                          ),
                        );
                      },
                    ),
                  )
          : null,
      onDragStarted: () => window('drag'),
      captionControls: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          caption('minimize', strings.minimize, WindowsIcons.chrome_minimize),
          caption(
            'maximize',
            zoomed ? strings.restore : strings.maximize,
            zoomed ? WindowsIcons.chrome_restore : WindowsIcons.chrome_maximize,
          ),
          caption('close', strings.close, WindowsIcons.chrome_close),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: page == 0 && chosen == null && _editor == null
        ? m.explorerChanges
        : m,
    builder: (context, _) => _currentPage(context),
  );

  Widget _searchBox({bool autofocus = false}) => TextBox(
    controller: filter,
    autofocus: autofocus,
    placeholder: strings.searchEmulator,
    onChanged: (value) => redraw(() => search = value),
    suffix: search.isEmpty
        ? const Padding(
            padding: EdgeInsets.symmetric(horizontal: 10),
            child: WindowsIcon(WindowsIcons.search, size: 15),
          )
        : icon(strings.clearText, WindowsIcons.chrome_close, () {
            filter.clear();
            redraw(() => search = '');
          }),
  );

  Widget _currentPage(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final editor = _editorInline ? null : _editorBuilder;
    final editing = editor != null;
    final hasRail = !editing && m.connected;
    final docked = width >= _railDockWidth;
    final overlay = hasRail && !docked && _overlayRail;
    final expanded = hasRail && docked && _dockRail;
    _syncRail(hasRail && docked, expanded);

    final railWidth = !hasRail
        ? 0.0
        : (expanded ? 204.0 : (width < 590 ? 0.0 : 48.0));
    final exploring = !editing && m.connected && page == 0 && chosen == null;
    final canDock = width - railWidth >= _inspectorMin;
    final explorerItem = exploring
        ? m.instances
              .where((row) => row['index'] == selection && matchesInstance(row))
              .firstOrNull
        : null;
    _resizeInspector(
      canDock && (tiles ? galleryInspector : inspector) ? explorerItem : null,
      selected: explorerItem?['index'] as int?,
      animate: !editing && page == 0 && m.connected,
    );
    if (exploring) _alignInspector();
    final Object route = editing
        ? ('editor', _editor)
        : m.connected
        ? ('page', page, chosen)
        : ('connect', advancedConnection, m.connecting, m.issue != null);
    final WorkspaceLocation location = (
      section: m.connected ? page : -1,
      depth: editing
          ? 2
          : chosen != null || !m.connected && advancedConnection
          ? 1
          : 0,
      identity: route,
    );
    final scene = editing
        ? FocusScope(
            node: _editorShortcutsFocus,
            autofocus: true,
            onKeyEvent: (_, event) {
              if (event is KeyDownEvent &&
                  event.logicalKey == LogicalKeyboardKey.escape) {
                _closeEditor(null);
                return KeyEventResult.handled;
              }
              return KeyEventResult.ignored;
            },
            child: editor(context, (result) {
              _closeEditor(result);
            }),
          )
        : m.connected
        ? _pageBody()
        : WorkspaceBody(child: connectPage());

    // One shell, even for an editor or the connection screen. The content
    // outlet never hosts two live pages; the title bar never enters the scene.
    return CallbackShortcuts(
      bindings: {
        if (editing || overlay)
          const SingleActivator(LogicalKeyboardKey.escape): () {
            if (editing) {
              _closeEditor(null);
            } else if (overlay) {
              closeOverlayRail(restoreFocus: true);
            }
          },
      },
      child: FocusScope(
        node: _shellShortcutsFocus,
        autofocus: true,
        child: NavigationView(
          titleBar: chrome(width, navExpanded: expanded || overlay),
          content: Stack(
            fit: StackFit.expand,
            children: [
              ExcludeFocus(
                excluding: overlay,
                child: ExcludeSemantics(
                  excluding: overlay,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      AnimatedBuilder(
                        animation: _railExtent,
                        builder: (_, _) => SizedBox(
                          width: railWidth == 0
                              ? 0
                              : 48 + 156 * _railExtent.value,
                          child: railWidth == 0
                              ? const SizedBox.shrink()
                              : _rail(_railExtent.value),
                        ),
                      ),
                      Expanded(
                        child: Stack(
                          key: _shellContentKey,
                          fit: StackFit.expand,
                          clipBehavior: Clip.hardEdge,
                          children: [
                            MotionRegion(
                              key: const ValueKey('workspace-motion'),
                              role: MotionRole.workspace,
                              route: location,
                              enterOnMount: true,
                              stageChanges: !exploring,
                              child: KeyedSubtree(
                                key: ValueKey(
                                  m.connected || editing ? route : 'connect',
                                ),
                                child: scene,
                              ),
                            ),
                            _inspectorDock(),
                            if (m.connected && !editing && !_editorInline)
                              _feedbackOverlay(),
                            ?_secondClickTarget(),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              EdgeMotionDrawer(
                enabled: hasRail && !docked,
                open: overlay,
                openTime: motion(MotionSpec.drawerIn),
                closeTime: motion(MotionSpec.drawerOut),
                dismissLabel: strings.collapseSidebar,
                onDismiss: closeOverlayRail,
                child: ColoredBox(
                  key: const ValueKey('navigation-flyout'),
                  color: _railColor,
                  child: FocusScope(autofocus: _navKeyboard, child: _rail(1)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static const _railDockWidth = 920.0;
  bool _dockRail = true;
  bool _overlayRail = false;
  bool _navPointer = false, _navKeyboard = false;
  final _navToggleFocus = FocusNode(debugLabel: 'Navigation toggle');
  final _shellShortcutsFocus = FocusScopeNode(debugLabel: 'Manager shortcuts');
  final _editorShortcutsFocus = FocusScopeNode(debugLabel: 'Editor shortcuts');

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    strings = context.strings;
    if (MediaQuery.sizeOf(context).width >= _railDockWidth) {
      _overlayRail = false;
    }
  }

  void toggleRail(double width, {required bool byKeyboard}) {
    if (width >= _railDockWidth) {
      redraw(() => _dockRail = !_dockRail);
    } else if (_overlayRail) {
      closeOverlayRail(restoreFocus: byKeyboard);
    } else {
      redraw(() {
        _overlayRail = true;
        _navKeyboard = byKeyboard;
      });
      if (!byKeyboard) _shellShortcutsFocus.requestFocus();
    }
  }

  void closeOverlayRail({bool restoreFocus = false}) {
    if (!_overlayRail) return;
    redraw(() => _overlayRail = false);
    if (restoreFocus) _navToggleFocus.requestFocus();
  }

  Color get _railColor =>
      dark ? const Color(0xff202020) : const Color(0xfff1f1f1);

  late final _railExtent = AnimationController(vsync: this, value: 1);
  bool _railDocked = false, _railTarget = true;

  void _syncRail(bool docked, bool expand) {
    final goal = expand ? 1.0 : 0.0;
    if (!docked || !_railDocked || _reducedMotion(context)) {
      if (_railExtent.isAnimating || _railExtent.value != goal) {
        _railExtent.value = goal;
      }
    } else if (_railTarget != expand) {
      slidePanel(_railExtent, open: expand, duration: motion(MotionSpec.rail));
    }
    _railDocked = docked;
    _railTarget = expand;
  }

  Widget _rail(double expansion) => ColoredBox(
    color: _railColor,
    child: LayoutBuilder(
      builder: (context, size) {
        const rowStep = 36.0, rowHeight = 33.0;
        final selectedTop = page == navigation.length - 1
            ? size.maxHeight - rowStep - 4
            : page * rowStep;
        return Stack(
          children: [
            Column(
              key: ValueKey(
                expansion == 0 ? 'navigation-compact' : 'navigation-expanded',
              ),
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < 5; i++) _railItem(i, expansion),
                const Spacer(),
                _railItem(5, expansion),
                const SizedBox(height: 4),
              ],
            ),
            FluentSelectionTrack(
              key: const ValueKey('navigation-selection-track'),
              slot: page,
              start: 6,
              top: selectedTop + (rowHeight - 16) / 2,
              length: 16,
              accent: ModAvdBrand.ink(dark),
              duration: motion(MotionSpec.selection),
            ),
          ],
        );
      },
    ),
  );

  Widget _railItem(int i, double expansion) {
    final labels = expansion > 0;
    final selected = page == i;
    final entry = navigation[i];
    final text = Text(
      entry.$1,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: const TextStyle(fontSize: 14),
    );
    final control = Semantics(
      selected: selected,
      label: entry.$1,
      child: SizedBox(
        height: 33,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: _ShellHover(
                radius: const BorderRadius.all(Radius.circular(4)),
                builder: (hovered) => Button(
                  style: subtleCommand(context, selected: selected || hovered),
                  autofocus: _overlayRail && _navKeyboard && selected,
                  onPressed: () {
                    closeOverlayRail();
                    go(i);
                  },
                  child: Row(
                    children: [
                      SizedBox(
                        width: 20,
                        child: Center(child: WindowsIcon(entry.$2, size: 16)),
                      ),
                      if (labels)
                        Expanded(
                          child: ClipRect(
                            child: OverflowBox(
                              alignment: AlignmentDirectional.centerStart,
                              minWidth: 156,
                              maxWidth: 156,
                              child: Opacity(
                                opacity: const Interval(
                                  .1,
                                  .82,
                                  curve: Curves.easeOut,
                                ).transform(expansion),
                                child: Padding(
                                  padding: const EdgeInsetsDirectional.only(
                                    start: 11,
                                  ),
                                  child: Align(
                                    alignment: AlignmentDirectional.centerStart,
                                    child: text,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 3),
      child: labels ? control : Tooltip(message: entry.$1, child: control),
    );
  }

  Duration motion([int millis = MotionSpec.peer]) =>
      _reducedMotion(context) ? Duration.zero : Duration(milliseconds: millis);

  Widget _feedbackOverlay() => AnimatedBuilder(
    animation: _inspectorExtent,
    builder: (_, child) => PositionedDirectional(
      start: 16,
      end: 16 + _inspectorWidth * _inspectorExtent.value,
      bottom: 16,
      child: Align(alignment: AlignmentDirectional.bottomEnd, child: child),
    ),
    child: _feedbackNotice(),
  );

  Widget _feedbackNotice() => MotionPresence(
    kind: PresenceKind.notice,
    enterOnMount: true,
    child: error.isEmpty && message.isEmpty
        ? null
        : MotionRegion(
            route: (error, message),
            child: Semantics(
              liveRegion: true,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 428),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: dark ? const Color(0xff292929) : Colors.white,
                    border: Border.all(color: hair),
                    borderRadius: BorderRadius.circular(6),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x1f000000),
                        blurRadius: 8,
                        offset: Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Padding(
                    padding: const EdgeInsetsDirectional.fromSTEB(12, 5, 4, 5),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        WindowsIcon(
                          error.isEmpty
                              ? WindowsIcons.check_mark
                              : WindowsIcons.warning,
                          size: 15,
                          color: error.isEmpty ? good : bad,
                        ),
                        space8,
                        Flexible(
                          child: Text(
                            error.isEmpty ? message : error,
                            maxLines: _editorInline ? null : 2,
                            overflow: _editorInline
                                ? null
                                : TextOverflow.ellipsis,
                          ),
                        ),
                        if (error.isNotEmpty)
                          icon(
                            strings.errorDetails,
                            WindowsIcons.info,
                            () => inspect(
                              strings.requestIncomplete,
                              error,
                              raw: true,
                            ),
                          ),
                        icon(
                          strings.dismissNotice,
                          WindowsIcons.chrome_close,
                          () => redraw(() {
                            error = message = '';
                          }),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
  );

  Widget _pageBody() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (m.issue != null)
        InfoBar(
          title: Text(strings.errorText(m.issue!)),
          severity: InfoBarSeverity.warning,
          action: button(strings.disconnect, disconnect),
        ),

      if (page == 0 && chosen == null)
        Expanded(child: explorer())
      else
        Expanded(
          child: LayoutBuilder(
            builder: (_, c) {
              final parts = switch (page) {
                1 => components(),
                2 => storage(),
                3 => tasks(),
                4 => diagnostics(),
                5 => settings(),
                _ => detail(),
              };
              final content = SingleChildScrollView(
                key: ValueKey((page, chosen)),
                padding: EdgeInsets.fromLTRB(
                  c.maxWidth < 680 ? 16 : 28,
                  20,
                  c.maxWidth < 680 ? 16 : 28,
                  28,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (parts.isNotEmpty) parts.first,
                    if (parts.length > 1)
                      WorkspaceBody(
                        key: const ValueKey('primary-content-motion'),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: parts.skip(1).toList(growable: false),
                        ),
                      ),
                  ],
                ),
              );
              return content;
            },
          ),
        ),
    ],
  );
}

/// FocusableActionDetector suppresses both hover and focus highlights in
/// ManagerFocusMode's pointer mode. Track mouse entry independently so
/// hovering never has to enable a keyboard focus ring.
class _ShellHover extends StatefulWidget {
  const _ShellHover({
    required this.builder,
    this.nativeHover = false,
    this.radius,
  });

  final Widget Function(bool hovered) builder;
  final bool nativeHover;
  final BorderRadius? radius;
  static const shadow = [
    BoxShadow(
      color: Color(0x30000000),
      offset: Offset(0, 1),
      blurRadius: 3,
      blurStyle: BlurStyle.outer,
    ),
  ];

  @override
  State<_ShellHover> createState() => _ShellHoverState();
}

class _ShellHoverState extends State<_ShellHover> {
  bool _inside = false;

  @override
  Widget build(BuildContext context) {
    final hovered = _inside || widget.nativeHover;
    return MouseRegion(
      onEnter: (_) => setState(() => _inside = true),
      onExit: (_) => setState(() => _inside = false),
      child: widget.radius == null
          ? widget.builder(hovered)
          : DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: widget.radius,
                boxShadow: hovered ? _ShellHover.shadow : null,
              ),
              child: widget.builder(hovered),
            ),
    );
  }
}
