import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' show Random;
import 'dart:typed_data';
import 'dart:ui' as viewer_ui;

import 'package:file_selector/file_selector.dart';
import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter/gestures.dart'
    show kPrimaryMouseButton, kDoubleTapTimeout, kDoubleTapTouchSlop;
import 'package:flutter/services.dart'
    show
        MethodCall,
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
import 'application/next_actions.dart';
import 'domain/next_games.dart';
import 'features/next/next_games.dart';
import 'presentation/mica_backdrop.dart';
import 'model.dart';
import 'live_viewer.dart';
import 'features/keymap/keymap_editor.dart';
import 'features/keymap/recordings.dart';
import 'features/tools/shared_tools.dart';
import 'features/tools/about_client.dart';
import 'features/keymap/keymap_transfer.dart';
import 'features/keymap/mapping_capabilities_dialog.dart';
import 'features/keymap/vendor_compatibility_preview.dart';
import 'features/creation/creation_flow.dart';
import 'features/creation/creation_dialogs.dart';
import 'features/components/component_plan.dart';
import 'features/components/component_license_dialog.dart';
import 'presentation/editor_session.dart';
import 'domain/instance_target.dart' hide resolutionChoices;
import 'domain/instance_target.dart' as presets show resolutionChoices;
import 'domain/display_size.dart';
import 'domain/device_options.dart';
import 'domain/ccd_affinity.dart';
import 'features/instances/ccd_panel.dart';
import 'features/instances/device_options_panel.dart';
import 'domain/manager_launch.dart';
import 'transport/view_preference.dart';
import 'features/instances/instance_visuals.dart';
import 'features/instances/instance_table.dart';
import 'features/instances/instance_information.dart';
import 'features/instances/instance_logs.dart';
import 'features/instances/layer_readout.dart';
import 'features/instances/log_viewer.dart';
import 'domain/log_buffer.dart';
import 'features/instances/proxy_report.dart';
import 'features/tools/diagnostic_change.dart';
import 'features/instances/instance_sort.dart';
import 'features/instances/gallery_controls.dart';
import 'tiles.dart';
import 'features/connection/connection_page.dart';
import 'domain/manager_update.dart';
import 'features/updates/flutterui_release.dart';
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
import 'classic_layout.dart';

part 'common.dart';
part 'features/next/next_tools.dart';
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
  return ring ? ProgressRing(value: value) : ManagerProgressBar(value: value);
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
    linux: Platform.isLinux,
    macOS: Platform.isMacOS,
    executable: Platform.resolvedExecutable,
    arguments: args,
  );
  final manager = Manager.forLaunch(entry);
  manager.loadWorkspaceLayouts(ViewPreference.local);
  if (Platform.isMacOS) {
    manager.loadWelcome(ViewPreference.local);
  } else {
    manager.setThemeStyle(
      ModAvdThemeStyle.parse(await ViewPreference.readThemeStyle()),
    );
  }
  final tiles = await ViewPreference.read();
  final lastRoot = await ViewPreference.readLastRoot();
  final initialRoot = entry.initialRoot ?? lastRoot;
  if (entry.autoConnect && entry.initialRoot != null) {
    unawaited(
      manager
          .connect(entry.initialRoot!, launch: true)
          .then((_) {
            ViewPreference.saveLastRoot(entry.initialRoot!);
          })
          .catchError((Object _) {
            // The window presents Manager.issue on the connection page.
          }),
    );
  }
  runApp(
    Launcher(
      manager: manager,
      initialTiles: tiles,
      initialRoot: initialRoot,
      onViewChanged: ViewPreference.save,
      onThemeStyleChanged: (style) =>
          ViewPreference.saveThemeStyle(style.storageKey),
    ),
  );
}

class _ModalBarrierObserver extends NavigatorObserver {
  _ModalBarrierObserver(this.onChanged);

  final ValueChanged<bool> onChanged;
  final Set<Route<dynamic>> _active = <Route<dynamic>>{};

  bool _isModalOverlay(Route<dynamic>? route) =>
      route is PopupRoute || (route is ModalRoute && !route.opaque);

  void _scheduleNotify() {
    final open = _active.isNotEmpty;
    scheduleMicrotask(() => onChanged(open));
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (_isModalOverlay(route)) {
      _active.add(route);
      _scheduleNotify();
    }
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (_active.remove(route)) {
      _scheduleNotify();
    }
  }

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (_active.remove(route)) {
      _scheduleNotify();
    }
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    var changed = false;
    if (oldRoute != null && _active.remove(oldRoute)) {
      changed = true;
    }
    if (newRoute != null && _isModalOverlay(newRoute)) {
      _active.add(newRoute);
      changed = true;
    }
    if (changed) _scheduleNotify();
  }
}

class _FrameShellScope extends InheritedWidget {
  const _FrameShellScope({
    required this.zoomed,
    required this.maxHover,
    required this.maxPressed,
    required this.windowActive,
    required this.hasModalBarrier,
    required super.child,
  });

  final bool zoomed;
  final bool maxHover;
  final bool maxPressed;
  final bool windowActive;
  final ValueNotifier<bool> hasModalBarrier;

  static _FrameShellScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_FrameShellScope>();

  @override
  bool updateShouldNotify(_FrameShellScope oldWidget) =>
      zoomed != oldWidget.zoomed ||
      maxHover != oldWidget.maxHover ||
      maxPressed != oldWidget.maxPressed ||
      windowActive != oldWidget.windowActive ||
      hasModalBarrier != oldWidget.hasModalBarrier;
}

class Launcher extends StatefulWidget {
  final Manager manager;
  final GlobalKey<ShellState>? shell;
  final bool initialTiles;
  final String? initialRoot;
  final ValueChanged<bool>? onViewChanged;
  final ValueChanged<ModAvdThemeStyle>? onThemeStyleChanged;
  final bool? customFrame;
  const Launcher({
    super.key,
    required this.manager,
    this.shell,
    this.customFrame,
    this.initialTiles = false,
    this.initialRoot,
    this.onViewChanged,
    this.onThemeStyleChanged,
  });

  @override
  State<Launcher> createState() => _LauncherState();
}

class _LauncherState extends State<Launcher> {
  static const _frameChannel = MethodChannel('modavd/frame');
  static Future<dynamic> Function(MethodCall)? _activeHandler;

  bool _zoomed = false;
  bool _maxHover = false;
  bool _maxPressed = false;
  bool _windowActive = true;
  bool _osHighContrast = false;
  bool _backdropActive = false;
  String? _wallpaperPath;
  final ValueNotifier<MicaGeometry?> _micaGeometry = ValueNotifier(null);
  Map<Object?, Object?>? _rawSystemColors;
  bool? _lastAppearanceDark;
  bool? _lastAppearanceHc;
  final ValueNotifier<bool> _hasModalBarrier = ValueNotifier(false);
  late final _ModalBarrierObserver _modalObserver = _ModalBarrierObserver((
    open,
  ) {
    if (mounted && _hasModalBarrier.value != open) {
      _hasModalBarrier.value = open;
    }
  });

  @override
  void initState() {
    super.initState();
    _activeHandler = _handleFrameCall;
    _frameChannel.setMethodCallHandler(_handleFrameCall);
    if (Platform.isWindows || Platform.isLinux) {
      unawaited(_requestInitialState());
    }
  }

  Future<void> _requestInitialState() async {
    try {
      await _frameChannel.invokeMethod<void>('state');
      await _loadWallpaper();
      await _frameChannel.invokeMethod<void>('geometry');
    } on MissingPluginException {
      // Widget tests without native runner.
    } on PlatformException {
      // Keep default state on channel failure.
    }
  }

  Future<void> _loadWallpaper() async {
    try {
      final path = await _frameChannel.invokeMethod<String>('wallpaper');
      final usable = path != null && path.isNotEmpty && File(path).existsSync();
      if (mounted && _wallpaperPath != (usable ? path : null)) {
        setState(() => _wallpaperPath = usable ? path : null);
      }
    } on MissingPluginException {
      // Widget tests without native runner.
    } on PlatformException {
      // Mica falls back to a solid color.
    }
  }

  Future<dynamic> _handleFrameCall(MethodCall call) async {
    if (call.method == 'geometry' && mounted) {
      final next = MicaGeometry.parse(call.arguments);
      if (next != null && next != _micaGeometry.value) {
        _micaGeometry.value = next;
      }
      return null;
    }
    if (call.method == 'wallpaperChanged' && mounted) {
      unawaited(_loadWallpaper());
      return null;
    }
    if (call.method == 'state' && call.arguments is List && mounted) {
      final a = call.arguments as List;
      final zoomed = a.isNotEmpty && a[0] == true;
      final hover = a.length > 1 && a[1] == true;
      final pressed = a.length > 2 && a[2] == true;
      final active = a.length > 3 ? a[3] == true : true;
      final osHc = a.length > 4 ? a[4] == true : false;
      final backdrop = a.length > 5 ? a[5] == true : _backdropActive;
      final rawColors = a.length > 6 && a[6] is Map
          ? a[6] as Map<Object?, Object?>
          : null;
      setState(() {
        _zoomed = zoomed;
        _maxHover = hover;
        _maxPressed = pressed;
        _windowActive = active;
        _osHighContrast = osHc;
        _backdropActive = backdrop;
        _rawSystemColors = rawColors;
      });
    }
    return null;
  }

  Future<void> _syncAppearance({
    required bool dark,
    required bool highContrast,
  }) async {
    try {
      final active = await _frameChannel.invokeMethod<bool>('setAppearance', {
        'dark': dark,
        'highContrast': highContrast,
        'backdrop': 'mica',
      });
      if (!mounted) return;
      if (_lastAppearanceDark == dark &&
          _lastAppearanceHc == highContrast &&
          active != null &&
          active != _backdropActive) {
        setState(() => _backdropActive = active);
      }
    } on MissingPluginException {
      // Widget tests without native runner.
    } on PlatformException {
      // Fall back to opaque WinUI 3 canvas.
    }
  }

  @override
  void dispose() {
    if (identical(_activeHandler, _handleFrameCall)) {
      _activeHandler = null;
      _frameChannel.setMethodCallHandler(null);
    }
    _hasModalBarrier.dispose();
    _micaGeometry.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<ModAvdThemeStyle>(
    valueListenable: widget.manager.themeStyle,
    child: Shell(
      key: widget.shell,
      customFrame:
          widget.customFrame ?? (Platform.isWindows || Platform.isLinux),
      manager: widget.manager,
      initialTiles: widget.initialTiles,
      initialRoot: widget.initialRoot,
      onViewChanged: widget.onViewChanged,
      onThemeStyleChanged: widget.onThemeStyleChanged,
    ),
    builder: (_, style, child) => ValueListenableBuilder<UiPreferences>(
      valueListenable: widget.manager.uiPreferences,
      child: child,
      builder: (_, appearance, shellChild) => FluentApp(
        title: ModAvdBrand.appName,
        debugShowCheckedModeBanner: false,
        navigatorObservers: [_modalObserver],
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
        theme: ModAvdBrand.theme(dark: false, style: style),
        darkTheme: ModAvdBrand.theme(dark: true, style: style),
        builder: (context, navigator) => ValueListenableBuilder<bool>(
          valueListenable: _windowsMotionDisabled,
          child: ManagerFocusMode(child: navigator ?? const SizedBox.shrink()),
          builder: (context, _, focusManagedNavigator) {
            final dark = FluentTheme.of(context).brightness == Brightness.dark;
            final highContrast =
                MediaQuery.highContrastOf(context) || _osHighContrast;
            final systemColors = ModAvdSystemColors.tryParse(
              _rawSystemColors,
              dark: dark,
            );
            if ((Platform.isWindows || Platform.isMacOS) &&
                (_lastAppearanceDark != dark ||
                    _lastAppearanceHc != highContrast)) {
              _lastAppearanceDark = dark;
              _lastAppearanceHc = highContrast;
              scheduleMicrotask(
                () => _syncAppearance(dark: dark, highContrast: highContrast),
              );
            }
            final effectiveBackdrop =
                !highContrast &&
                style != ModAvdThemeStyle.classic &&
                (_backdropActive || _wallpaperPath != null);
            final resolvedBase = ModAvdBrand.theme(
              dark: dark,
              style: style,
              backdropActive: effectiveBackdrop,
              highContrast: highContrast,
              systemColors: systemColors,
            );
            final tokens = ModAvdTokens.resolve(
              dark: dark,
              style: style,
              backdropActive: effectiveBackdrop,
              highContrast: highContrast,
              systemColors: systemColors,
              resources: resolvedBase.resources,
              accentColor: resolvedBase.accentColor,
            );
            final reduce = _reducedMotion(context);
            final resolvedTheme = reduce
                ? resolvedBase.copyWith(
                    fasterAnimationDuration: Duration.zero,
                    fastAnimationDuration: Duration.zero,
                    mediumAnimationDuration: Duration.zero,
                    slowAnimationDuration: Duration.zero,
                  )
                : resolvedBase.copyWith(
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
                  );
            final shell = effectiveBackdrop
                ? MicaBackdrop(
                    path: _wallpaperPath,
                    geometry: _micaGeometry,
                    base: resolvedBase.micaBackgroundColor,
                    dark: dark,
                    active: _windowActive,
                    child: focusManagedNavigator!,
                  )
                : focusManagedNavigator!;
            final framed = Platform.isLinux && !_zoomed
                ? ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: DecoratedBox(
                      position: DecorationPosition.foreground,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: tokens.highContrast
                              ? tokens.titleBarActiveInk
                              : dark
                              ? const Color(0x2effffff)
                              : const Color(0x1f000000),
                        ),
                      ),
                      child: shell,
                    ),
                  )
                : shell;
            return MediaQuery(
              data: MediaQuery.of(context).copyWith(disableAnimations: reduce),
              child: FluentTheme(
                data: resolvedTheme,
                child: ModAvdTokensTheme(
                  tokens: tokens,
                  child: _FrameShellScope(
                    zoomed: _zoomed,
                    maxHover: _maxHover,
                    maxPressed: _maxPressed,
                    windowActive: _windowActive,
                    hasModalBarrier: _hasModalBarrier,
                    child: framed,
                  ),
                ),
              ),
            );
          },
        ),
        home: shellChild,
      ),
    ),
  );
}

class Shell extends StatefulWidget {
  final Manager manager;
  final bool initialTiles;
  final String? initialRoot;
  final ValueChanged<bool>? onViewChanged;
  final ValueChanged<ModAvdThemeStyle>? onThemeStyleChanged;
  final bool customFrame;
  const Shell({
    required this.customFrame,
    super.key,
    required this.manager,
    required this.initialTiles,
    this.initialRoot,
    this.onViewChanged,
    this.onThemeStyleChanged,
  });
  @override
  State<Shell> createState() => ShellState();
}

class ShellState extends State<Shell>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  late AppLocalizations strings;
  void redraw(VoidCallback change) {
    if (mounted) setState(change);
  }

  Manager get m => widget.manager;
  bool get dark => FluentTheme.of(context).brightness == Brightness.dark;
  Color get minor => FluentTheme.of(context).resources.textFillColorSecondary;
  Color get accent => context.tokens.highContrast
      ? FluentTheme.of(
          context,
        ).accentColor.defaultBrushFor(FluentTheme.of(context).brightness)
      : ModAvdBrand.ink(dark);
  Color get good => context.tokens.successInk;
  Color get bad => context.tokens.criticalInk;
  Color get hair => surfaceBorder(context);
  final rowFocus = FocusNode(debugLabel: 'Instance view');
  final _searchFlyout = FlyoutController();
  CreationRequirements? createRequirements;
  CreationDraft? createDraft;
  final viewScroll = ScrollController();
  final galleryController = GalleryController();
  final tableController = InstanceTableController();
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
  bool _aboutOpen = false;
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
                color: context.tokens.paneCanvasFill,
                border: BorderDirectional(
                  start: BorderSide(
                    color: hair,
                    width: context.tokens.strokeWidth,
                  ),
                ),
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
  FlutterUiRelease? _flutterUiLatest;
  String _flutterUiCheckError = '';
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

  bool zoomed = false,
      maxHover = false,
      maxPressed = false,
      _windowActive = true;
  final _titleBarKey = GlobalKey(debugLabel: 'Shell title bar');
  final _leftHeaderKey = GlobalKey(debugLabel: 'Title bar left header');
  final _endHeaderKey = GlobalKey(debugLabel: 'Title bar end header');
  final _minCaptionKey = GlobalKey(debugLabel: 'Title bar minimize');
  final _maxCaptionKey = GlobalKey(debugLabel: 'Title bar maximize');
  final _closeCaptionKey = GlobalKey(debugLabel: 'Title bar close');
  ValueNotifier<bool>? _modalBarrierSource;
  bool _metricsScheduled = false;
  String? _lastMetricsSignature;

  @override
  void initState() {
    super.initState();
    if (widget.initialRoot != null && widget.initialRoot!.isNotEmpty) {
      folder.text = widget.initialRoot!;
    }
    WidgetsBinding.instance.addObserver(this);
    _searchFlyout.addListener(_scheduleTitleBarMetrics);
    if (Platform.isMacOS) nextBridge.setMethodCallHandler(_nextShortcut);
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
    if (!m.connected) {
      unawaited(_refreshDiscoveredRoots());
    }
  }

  @override
  void didChangeMetrics() {
    _scheduleTitleBarMetrics();
  }

  void _scheduleTitleBarMetrics() {
    if (!Platform.isWindows || _metricsScheduled || !mounted) return;
    _metricsScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _metricsScheduled = false;
      if (!mounted) return;
      _measureAndSendTitleBarMetrics();
    });
  }

  List<double>? _rectInTitleBar(GlobalKey key, RenderBox titleBarBox) {
    final obj = key.currentContext?.findRenderObject();
    if (obj is! RenderBox || !obj.attached || !obj.hasSize) return null;
    final topLeft = obj.localToGlobal(Offset.zero, ancestor: titleBarBox);
    if (!topLeft.isFinite) return null;
    final size = obj.size;
    if (size.width <= 0 || size.height <= 0) return null;
    return [
      topLeft.dx,
      topLeft.dy,
      topLeft.dx + size.width,
      topLeft.dy + size.height,
    ];
  }

  void _measureAndSendTitleBarMetrics() {
    final titleBarObj = _titleBarKey.currentContext?.findRenderObject();
    if (titleBarObj is! RenderBox ||
        !titleBarObj.attached ||
        !titleBarObj.hasSize) {
      return;
    }
    final width = titleBarObj.size.width;
    final height = titleBarObj.size.height;
    if (!width.isFinite || !height.isFinite || width <= 0 || height <= 0) {
      return;
    }
    final minRect = _rectInTitleBar(_minCaptionKey, titleBarObj);
    final maxRect = _rectInTitleBar(_maxCaptionKey, titleBarObj);
    final closeRect = _rectInTitleBar(_closeCaptionKey, titleBarObj);
    final leftRect = _rectInTitleBar(_leftHeaderKey, titleBarObj);
    final endRect = _rectInTitleBar(_endHeaderKey, titleBarObj);

    final excluded = <(double, double)>[
      for (final r in [leftRect, endRect, minRect, maxRect, closeRect])
        if (r != null) (r[0].clamp(0.0, width), r[2].clamp(0.0, width)),
    ]..sort((a, b) => a.$1.compareTo(b.$1));

    final dragRects = <List<double>>[];
    var cursor = 0.0;
    for (final (start, end) in excluded) {
      if (start - cursor >= 4.0) {
        dragRects.add([cursor, 0.0, start, height]);
      }
      if (end > cursor) cursor = end;
    }
    if (width - cursor >= 4.0) {
      dragRects.add([cursor, 0.0, width, height]);
    }

    final modalBarrier =
        (_modalBarrierSource?.value ?? false) || _searchFlyout.isOpen;
    String fmt(List<double>? r) =>
        r == null ? '-' : r.map((v) => v.toStringAsFixed(1)).join(',');
    final signature =
        '${height.toStringAsFixed(1)}|$modalBarrier|'
        '${dragRects.map(fmt).join(';')}|'
        '${fmt(minRect)}|${fmt(maxRect)}|${fmt(closeRect)}';
    if (signature == _lastMetricsSignature) return;
    _lastMetricsSignature = signature;

    unawaited(
      frame
          .invokeMethod<void>('setTitleBarMetrics', {
            'titleBarHeight': height,
            'hasModalBarrier': modalBarrier,
            'dragRects': dragRects,
            'minRect': minRect,
            'maxRect': maxRect,
            'closeRect': closeRect,
          })
          .catchError(
            (Object _) {},
            test: (e) => e is MissingPluginException || e is PlatformException,
          ),
    );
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
    WidgetsBinding.instance.removeObserver(this);
    _modalBarrierSource?.removeListener(_scheduleTitleBarMetrics);
    _searchFlyout.removeListener(_scheduleTitleBarMetrics);
    if (Platform.isMacOS) nextBridge.setMethodCallHandler(null);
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
    if (!mounted || (_editor == null && page == index && chosen == null && !_aboutOpen)) {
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
      _aboutOpen = false;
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
      _aboutOpen = false;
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
      _aboutOpen = false;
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
    unawaited(_refreshDiscoveredRoots());
  }

  void refreshAll() async {
    setState(() {
      releasePane();
      tileRevision++;
    });
    await run(() => m.refresh(), key: 'refresh');
  }

  List<String> _discoveredRoots = const [];

  Future<void> _refreshDiscoveredRoots() async {
    try {
      final sessions = await Session.discoverRunning();
      if (!mounted) return;
      final roots = [for (final s in sessions) s.root];
      setState(() => _discoveredRoots = roots);
    } catch (_) {
      // Discovery is best-effort.
    }
  }

  Future<void> connect(bool launch, {String? rootOverride}) async {
    if (m.connecting) return;
    final selected = (rootOverride ?? folder.text).trim();
    if (selected.isEmpty) return;
    if (rootOverride != null) {
      folder.text = selected;
    }
    try {
      await m.connect(selected, launch: launch);
      ViewPreference.saveLastRoot(selected);
      if (!mounted) return;
      go(0);
    } catch (_) {
      /* connection page presents the scoped error */
    }
  }

  Widget connectPage() => ConnectionPage(
    connecting: m.connecting,
    issue: m.issue,
    folder: folder,
    progress: _readProgress(context),
    discoveredRoots: _discoveredRoots,
    onConnect: (launch) => connect(launch),
    onConnectRoot: (root) => connect(false, rootOverride: root),
    onRefreshDiscovery: () => unawaited(_refreshDiscoveredRoots()),
    onAppearance: m.welcomeFiles == null ? null : _welcomeAppearance,
  );

  Widget caption(String cmd, String name, IconData glyph) {
    final max = cmd == 'maximize';
    final isClose = cmd == 'close';
    final tokens = context.tokens;
    final baseInk = _windowActive
        ? tokens.titleBarActiveInk
        : tokens.titleBarInactiveInk;
    final captionKey = switch (cmd) {
      'minimize' => _minCaptionKey,
      'maximize' => _maxCaptionKey,
      _ => _closeCaptionKey,
    };
    return Tooltip(
      message: name,
      child: _ShellHover(
        nativeHover: max && maxHover,
        builder: (active) => HoverButton(
          onPressed: () => window(cmd),
          builder: (context, states) {
            final down = states.isPressed || max && maxPressed;
            final hoveredOrDown = active || down;
            final fill = isClose
                ? (down
                      ? tokens.captionClosePressedFill
                      : active
                      ? tokens.captionCloseHoverFill
                      : Colors.transparent)
                : (down
                      ? tokens.captionNeutralPressedFill
                      : active
                      ? tokens.captionNeutralHoverFill
                      : Colors.transparent);
            final glyphColor = isClose
                ? (hoveredOrDown ? tokens.captionCloseHoverInk : baseInk)
                : (hoveredOrDown && tokens.highContrast
                      ? tokens.captionNeutralHoverInk
                      : baseInk);
            // Fill the full 46x48 WinUI 3 caption rectangle while keeping the glyph centered.
            return SizedBox(
              key: captionKey,
              width: 46,
              height: 48,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  DecoratedBox(
                    key: const ValueKey('caption-plate'),
                    decoration: BoxDecoration(
                      color: fill,
                      borderRadius: BorderRadius.zero,
                    ),
                  ),
                  Center(
                    child: WindowsIcon(glyph, size: 10, color: glyphColor),
                  ),
                ],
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
    final back = editing || m.connected && (chosen != null || _aboutOpen);
    final tokens = context.tokens;
    final titleInk = _windowActive
        ? tokens.titleBarActiveInk
        : tokens.titleBarInactiveInk;
    return TitleBar(
      key: _titleBarKey,
      height: 48,
      isBackButtonVisible: false,
      leftHeader: m.connected
          ? KeyedSubtree(
              key: _leftHeaderKey,
              child: IconTheme.merge(
                data: IconThemeData(color: titleInk),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const SizedBox(width: 4),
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
                          } else if (_aboutOpen) {
                            setState(() => _aboutOpen = false);
                          } else {
                            go(0);
                          }
                        },
                      ),
                  ],
                ),
              ),
            )
          : null,
      icon: Padding(
        padding: EdgeInsets.only(left: m.connected ? 4 : 16),
        child: ModAvdBrand.logo(strings),
      ),
      title: GestureDetector(
        onDoubleTap: () => window('maximize'),
        child: Text(
          ModAvdBrand.appName,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w400,
            fontVariations: ManagerTypography.regular,
            color: titleInk,
          ),
        ),
      ),
      endHeader: list
          ? KeyedSubtree(
              key: _endHeaderKey,
              child: width >= 730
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
                    ),
            )
          : null,
      onDragStarted: widget.customFrame ? () => window('drag') : null,
      captionControls: widget.customFrame
          ? Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                caption(
                  'minimize',
                  strings.minimize,
                  WindowsIcons.chrome_minimize,
                ),
                caption(
                  'maximize',
                  zoomed ? strings.restore : strings.maximize,
                  zoomed
                      ? WindowsIcons.chrome_restore
                      : WindowsIcons.chrome_maximize,
                ),
                caption('close', strings.close, WindowsIcons.chrome_close),
              ],
            )
          : null,
    );
  }

  Widget _classicShell(
    BuildContext context, {
    required Widget scene,
    bool editing = false,
  }) => ClassicShell(
    manager: m,
    customFrame: widget.customFrame,
    zoomed: zoomed,
    maxHover: maxHover,
    maxPressed: maxPressed,
    windowActive: _windowActive,
    hasModalBarrier: _modalBarrierSource,
    titleBarKey: _titleBarKey,
    leftHeaderKey: _leftHeaderKey,
    endHeaderKey: _endHeaderKey,
    minCaptionKey: _minCaptionKey,
    maxCaptionKey: _maxCaptionKey,
    closeCaptionKey: _closeCaptionKey,
    onWindowCommand: window,
    onThemeStyleChanged: widget.onThemeStyleChanged,
    connectBuilder: (_) => WorkspaceBody(child: connectPage()),
    activeEditor: editing ? scene : null,
  );

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: page == 0 && chosen == null && _editor == null
        ? m.explorerChanges
        : m,
    builder: (context, _) => _currentPage(context),
  );

  Widget _searchBox({bool autofocus = false}) => FocusAccentFrame(
    child: TextBox(
      controller: filter,
      autofocus: autofocus,
      placeholder: strings.searchEmulator,
      highlightColor: Colors.transparent,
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
    ),
  );

  Widget _currentPage(BuildContext context) {
    _scheduleTitleBarMetrics();
    final width = MediaQuery.sizeOf(context).width;
    final tokens = context.tokens;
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
    final showRoundedCanvas = hasRail && railWidth > 0;
    final canvasRadius = showRoundedCanvas
        ? const BorderRadiusDirectional.only(topStart: Radius.circular(8))
        : BorderRadiusDirectional.zero;
    final canvasBorderSide = BorderSide(
      color: tokens.paneCanvasBorder,
      width: tokens.strokeWidth,
    );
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
        ? ('page', page, chosen, _aboutOpen)
        : ('connect', m.connecting, m.issue != null);
    final WorkspaceLocation location = (
      section: m.connected ? page : -1,
      depth: editing
          ? 2
          : chosen != null || _aboutOpen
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

    if (m.cardWorkspace) {
      return _classicShell(context, scene: scene, editing: editing);
    }

    // One shell, even for an editor or the connection screen. The content
    // outlet never hosts two live pages; the title bar never enters the scene.
    return CallbackShortcuts(
      bindings: {
        if (editing || overlay || _aboutOpen)
          const SingleActivator(LogicalKeyboardKey.escape): () {
            if (editing) {
              _closeEditor(null);
            } else if (overlay) {
              closeOverlayRail(restoreFocus: true);
            } else if (_aboutOpen) {
              setState(() => _aboutOpen = false);
            }
          },
      },
      child: FocusScope(
        node: _shellShortcutsFocus,
        autofocus: true,
        child: NavigationPaneTheme.merge(
          data: NavigationPaneThemeData(backgroundColor: tokens.shellBackdrop),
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
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: tokens.paneCanvasFill,
                              borderRadius: canvasRadius,
                            ),
                            child: DecoratedBox(
                              position: DecorationPosition.foreground,
                              decoration: BoxDecoration(
                                borderRadius: canvasRadius,
                                border: showRoundedCanvas
                                    ? BorderDirectional(
                                        top: canvasBorderSide,
                                        start: canvasBorderSide,
                                      )
                                    : Border(top: canvasBorderSide),
                              ),
                              child: ClipRRect(
                                borderRadius: canvasRadius.resolve(
                                  Directionality.of(context),
                                ),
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
                                          m.connected || editing
                                              ? route
                                              : 'connect',
                                        ),
                                        child: scene,
                                      ),
                                    ),
                                    _inspectorDock(),
                                    if (m.connected &&
                                        !editing &&
                                        !_editorInline)
                                      _feedbackOverlay(),
                                    ?_secondClickTarget(),
                                  ],
                                ),
                              ),
                            ),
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
                  child: DecoratedBox(
                    key: const ValueKey('navigation-flyout'),
                    decoration: BoxDecoration(
                      color: tokens.flyoutFill,
                      border: BorderDirectional(
                        end: BorderSide(
                          color: tokens.flyoutStroke,
                          width: tokens.strokeWidth,
                        ),
                      ),
                      boxShadow: tokens.flyoutShadows,
                    ),
                    child: FocusScope(autofocus: _navKeyboard, child: _rail(1)),
                  ),
                ),
              ],
            ),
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
    final frameScope = _FrameShellScope.maybeOf(context);
    if (frameScope != null) {
      zoomed = frameScope.zoomed;
      maxHover = frameScope.maxHover;
      maxPressed = frameScope.maxPressed;
      _windowActive = frameScope.windowActive;
      if (!identical(_modalBarrierSource, frameScope.hasModalBarrier)) {
        _modalBarrierSource?.removeListener(_scheduleTitleBarMetrics);
        _modalBarrierSource = frameScope.hasModalBarrier;
        _modalBarrierSource!.addListener(_scheduleTitleBarMetrics);
      }
    }
    if (MediaQuery.sizeOf(context).width >= _railDockWidth) {
      _overlayRail = false;
    }
    _scheduleTitleBarMetrics();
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

  Widget _rail(double expansion) => LayoutBuilder(
    builder: (context, size) {
      const rowHeight = 36.0, rowGap = 4.0, rowStep = rowHeight + rowGap;
      final selectedTop = page == navigation.length - 1
          ? size.maxHeight - rowStep
          : page * rowStep;
      final theme = FluentTheme.of(context);
      final tokens = context.tokens;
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
            accent: tokens.highContrast
                ? theme.accentColor.defaultBrushFor(theme.brightness)
                : ModAvdBrand.accent,
            duration: motion(MotionSpec.selection),
          ),
        ],
      );
    },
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
        height: 36,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: _ShellHover(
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
      padding: const EdgeInsets.only(bottom: 4),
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
                    color: context.tokens.flyoutFill,
                    border: Border.all(
                      color: context.tokens.flyoutStroke,
                      width: context.tokens.strokeWidth,
                    ),
                    borderRadius: BorderRadius.circular(
                      context.tokens.cardRadius,
                    ),
                    boxShadow: context.tokens.flyoutShadows,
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
          action: Wrap(
            spacing: 8,
            children: [
              if (m.expired && m.connectedRoot != null)
                button(
                  strings.launchAndConnect,
                  () => unawaited(
                    m.reconnectCurrent(launch: true).catchError((Object _) {}),
                  ),
                ),
              button(strings.disconnect, disconnect),
            ],
          ),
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
                5 => _aboutOpen ? aboutPage() : settings(),
                _ => detail(),
              };
              final content = SingleChildScrollView(
                key: _aboutOpen ? const ValueKey('about-page') : ValueKey((page, chosen)),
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
  const _ShellHover({required this.builder, this.nativeHover = false});

  final Widget Function(bool hovered) builder;
  final bool nativeHover;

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
      child: widget.builder(hovered),
    );
  }
}
