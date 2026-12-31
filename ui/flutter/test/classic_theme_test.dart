import 'dart:io';

import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:modavd_fluent/backend.dart';
import 'package:modavd_fluent/brand.dart';
import 'package:modavd_fluent/classic_layout.dart';
import 'package:modavd_fluent/features/classic/shell/classic_blank_view.dart';
import 'package:modavd_fluent/features/classic/shell/classic_desk_view.dart';
import 'package:modavd_fluent/features/classic/shell/classic_head_bar.dart';
import 'package:modavd_fluent/features/classic/shell/classic_top_bar.dart';
import 'package:modavd_fluent/features/classic/state/classic_tokens.dart';
import 'package:modavd_fluent/main.dart';
import 'package:modavd_fluent/model.dart';
import 'package:modavd_fluent/presentation/manager_controls.dart';
import 'package:modavd_fluent/transport/view_preference.dart';

class _ClassicThemeTransport extends Backend {
  _ClassicThemeTransport()
    : super.forLoopback(
        Session.parse(r'D:\classic-theme-test', {
          'root': r'D:\classic-theme-test',
          'pid': 1,
          'port': 1,
          'url': 'http://127.0.0.1:1/',
          'token': List.filled(64, '0').join(),
        }),
        () async => true,
      );

  final requests = <(String, String, Object?)>[];

  @override
  Future<Json> get(String route, [Json? query]) async => switch (route) {
    '/update' => {'supported': false, 'checked': true, 'current_version': '1.0.0'},
    '/boot-count' => {'enabled': false},
    '/bosskey' => {'shortcut': '', 'supported': true},
    '/components' => {'components': const <Json>[]},
    '/page-state' => <String, dynamic>{},
    '/check' => {'ready': true, 'items': const <Json>[], 'components': const <Json>[]},
    _ => {},
  };

  @override
  Future<dynamic> request(
    String method,
    String route, {
    Object? body,
    Json? query,
    List<String>? files,
    String field = 'file',
    dynamic raw,
    bool binary = false,
    bool plain = false,
  }) async {
    requests.add((method, route, body));
    return {};
  }
}

class _ClassicThemeManager extends Manager {
  _ClassicThemeManager({
    String theme = 'light',
    ModAvdThemeStyle style = ModAvdThemeStyle.fluent,
    List<Json>? rows,
  }) {
    live = true;
    info = {
      'version': '1.0.0',
      'api_version': 1,
      'root': {
        'root': r'D:\classic-theme-test',
        'version': '1.0.0',
        'engines': [
          {'kind': 'classic'},
        ],
      },
    };
    final effectiveRows =
        rows ??
        [
          {
            'index': 0,
            'name': 'ModAVD-0',
            'running': false,
            'status': 'offline',
            'booted': false,
            'engine': 'classic',
          },
        ];
    instances = effectiveRows;
    listSnapshot = {
      'root': r'D:\classic-theme-test',
      'version': '1.0.0',
      'instances': effectiveRows,
      'engines': [
        {'kind': 'classic'},
      ],
    };
    uiPreferences.value = (
      theme: theme,
      language: 'en',
      languageChoice: 'en',
      systemLanguage: 'en',
    );
    setThemeStyle(style);
  }

  @override
  final _ClassicThemeTransport api = _ClassicThemeTransport();

  @override
  bool get connected => true;

  @override
  Future<void> refresh() async {}

  @override
  Future<void> refreshUiPreferences() async {}
}

void main() {
  test('Classic Light tokens match 766df7c tokens.css 1:1 in brand.dart & ClassicTokens', () {
    final theme = ModAvdBrand.theme(
      dark: false,
      style: ModAvdThemeStyle.classic,
    );
    final tokens = ModAvdTokens.resolve(
      dark: false,
      style: ModAvdThemeStyle.classic,
      resources: theme.resources,
      accentColor: theme.accentColor,
    );
    final ct = ClassicTokens.resolve(dark: false);

    expect(tokens.style, ModAvdThemeStyle.classic);
    expect(tokens.isClassic, isTrue);
    expect(tokens.cardRadius, 16.0);
    expect(tokens.controlRadius, 10.0);
    expect(tokens.dialogRadius, 20.0);
    expect(tokens.cardShadows, isNotEmpty);
    expect(tokens.flyoutShadows, isNotEmpty);

    // Core 766df7c light palette from internal/ui/web/tokens.css :root
    expect(tokens.shellBackdrop, const Color(0xFFEAE4DF));
    expect(tokens.paneCanvasFill, const Color(0xFFEAE4DF));
    expect(tokens.paneCanvasBorder, const Color(0x1C3E2218));
    expect(tokens.cardFill, const Color(0xFFFFFFFF));
    expect(tokens.cardSecondaryFill, const Color(0xFFF3EEEA));
    expect(tokens.cardStroke, const Color(0x1C3E2218));
    expect(tokens.flyoutFill, const Color(0xFFFCFAF8));
    expect(tokens.flyoutStroke, const Color(0x333E2218));
    expect(tokens.dividerStroke, const Color(0x1C3E2218));
    expect(tokens.dialogBarrier, const Color(0x57281813));

    expect(ct.desk, const Color(0xFFEAE4DF));
    expect(ct.tile, const Color(0xFFFFFFFF));
    expect(ct.panel, const Color(0xFFFCFAF8));
    expect(ct.well, const Color(0xFFF3EEEA));
    expect(ct.well2, const Color(0xFFE9E1DB));
    expect(ct.coral, const Color(0xFFD6412D));
    expect(ct.coralHover, const Color(0xFFC03622));
    expect(ct.onCoral, const Color(0xFFFFFFFF));
    expect(ct.coralInk, const Color(0xFFAE321F));

    // Typography & semantic tones
    expect(theme.resources.textFillColorPrimary, const Color(0xFF2A1B16));
    expect(theme.resources.textFillColorSecondary, const Color(0xFF66524A));
    expect(theme.resources.textFillColorTertiary, const Color(0xFF76625A));
    expect(tokens.infoInk, const Color(0xFFAE321F));
    expect(tokens.successInk, const Color(0xFF23764A));
    expect(tokens.cautionInk, const Color(0xFF875509));
    expect(tokens.criticalInk, const Color(0xFFB5102E));
    expect(tokens.neutralBadgeInk, const Color(0xFF76625A));

    // Progress, viewport, placeholder, terminal
    expect(tokens.progressFill, const Color(0xFFD6412D));
    expect(tokens.progressTrack, const Color(0xFFE9E1DB));
    expect(tokens.thumbnailViewportFill, const Color(0xFFE8DDD5));
    expect(tokens.placeholderDot, const Color(0x0F3E2218));
    expect(tokens.placeholderTileFill, const Color(0xFF40261E));
    expect(tokens.placeholderTileInk, const Color(0xFFFFF6F0));
    expect(tokens.terminalBackground, const Color(0xFFFCFAF8));
    expect(tokens.terminalForeground, const Color(0xFF2A1B16));
    expect(theme.scaffoldBackgroundColor, const Color(0xFFEAE4DF));
    expect(theme.menuColor, const Color(0xFFFCFAF8));
  });

  test('Classic Dark tokens match 766df7c tokens.css 1:1 in brand.dart & ClassicTokens', () {
    final theme = ModAvdBrand.theme(
      dark: true,
      style: ModAvdThemeStyle.classic,
    );
    final tokens = ModAvdTokens.resolve(
      dark: true,
      style: ModAvdThemeStyle.classic,
      resources: theme.resources,
      accentColor: theme.accentColor,
    );
    final ct = ClassicTokens.resolve(dark: true);

    expect(tokens.style, ModAvdThemeStyle.classic);
    expect(tokens.isClassic, isTrue);
    expect(tokens.cardRadius, 16.0);
    expect(tokens.controlRadius, 10.0);
    expect(tokens.dialogRadius, 20.0);
    expect(tokens.cardShadows, isNotEmpty);

    // Core 766df7c dark palette from [data-theme="dark"]
    expect(tokens.shellBackdrop, const Color(0xFF15110F));
    expect(tokens.paneCanvasFill, const Color(0xFF15110F));
    expect(tokens.paneCanvasBorder, const Color(0x1AFFE9DB));
    expect(tokens.cardFill, const Color(0xFF231C19));
    expect(tokens.cardSecondaryFill, const Color(0xFF2C2420));
    expect(tokens.cardStroke, const Color(0x1AFFE9DB));
    expect(tokens.flyoutFill, const Color(0xFF1D1715));
    expect(tokens.flyoutStroke, const Color(0x33FFE9DB));
    expect(tokens.dialogBarrier, const Color(0x8C000000));

    expect(ct.desk, const Color(0xFF15110F));
    expect(ct.tile, const Color(0xFF231C19));
    expect(ct.panel, const Color(0xFF1D1715));
    expect(ct.well, const Color(0xFF2C2420));
    expect(ct.well2, const Color(0xFF372D28));
    expect(ct.coral, const Color(0xFFFF7C69));
    expect(ct.coralHover, const Color(0xFFFF9282));
    expect(ct.onCoral, const Color(0xFF2B0F09));
    expect(ct.coralInk, const Color(0xFFFF9D8E));

    // Typography & semantic tones
    expect(theme.resources.textFillColorPrimary, const Color(0xFFF7EEE8));
    expect(theme.resources.textFillColorSecondary, const Color(0xFFCDBCB1));
    expect(theme.resources.textFillColorTertiary, const Color(0xFFA39187));
    expect(tokens.infoInk, const Color(0xFFFF9D8E));
    expect(tokens.successInk, const Color(0xFF7FD3A4));
    expect(tokens.cautionInk, const Color(0xFFEDBB68));
    expect(tokens.criticalInk, const Color(0xFFFF6C86));
    expect(tokens.neutralBadgeInk, const Color(0xFFA39187));

    // Progress, placeholder, video, terminal
    expect(tokens.progressFill, const Color(0xFFFF7C69));
    expect(tokens.progressTrack, const Color(0xFF372D28));
    expect(tokens.thumbnailViewportFill, const Color(0xFF1F1816));
    expect(tokens.placeholderDot, const Color(0x12FFE9DB));
    expect(tokens.placeholderTileFill, const Color(0xFF3B302B));
    expect(tokens.placeholderTileInk, const Color(0xFFE9DAD0));
    expect(tokens.placeholderTileRing, const Color(0x1AFFE9DB));
    expect(tokens.videoViewportFill, const Color(0xFF0B0807));
    expect(tokens.terminalBackground, const Color(0xFF1D1715));
    expect(tokens.terminalForeground, const Color(0xFFF7EEE8));
    expect(theme.scaffoldBackgroundColor, const Color(0xFF15110F));
    expect(theme.menuColor, const Color(0xFF1D1715));
  });

  test('Classic component themes match 766df7c radii and colors', () {
    for (final dark in [false, true]) {
      final theme = ModAvdBrand.theme(
        dark: dark,
        style: ModAvdThemeStyle.classic,
      );

      // Checkbox: 7px (--r-sm) radius, --coral checked fill, --on-coral check
      final checkedBox =
          theme.checkboxTheme.checkedDecoration!.resolve(const {})!
              as BoxDecoration;
      expect(checkedBox.borderRadius, BorderRadius.circular(7));
      expect(
        checkedBox.color,
        dark ? const Color(0xFFFF7C69) : const Color(0xFFD6412D),
      );
      expect(
        theme.checkboxTheme.checkedIconColor!.resolve(const {}),
        dark ? const Color(0xFF2B0F09) : Colors.white,
      );

      // Buttons: 10px (--r-ctl) radius, secondary uses --tile, primary uses --coral
      final secondaryShape =
          theme.buttonTheme.defaultButtonStyle!.shape!.resolve(const {})!
              as RoundedRectangleBorder;
      expect(secondaryShape.borderRadius, BorderRadius.circular(10));
      expect(
        theme.buttonTheme.defaultButtonStyle!.backgroundColor!.resolve(
          const {},
        ),
        dark ? const Color(0xFF231C19) : const Color(0xFFFFFFFF),
      );
      final primaryShape =
          theme.buttonTheme.filledButtonStyle!.shape!.resolve(const {})!
              as RoundedRectangleBorder;
      expect(primaryShape.borderRadius, BorderRadius.circular(10));
      expect(
        theme.buttonTheme.filledButtonStyle!.backgroundColor!.resolve(const {}),
        dark ? const Color(0xFFFF7C69) : const Color(0xFFD6412D),
      );
      expect(
        theme.buttonTheme.filledButtonStyle!.foregroundColor!.resolve(const {}),
        dark ? const Color(0xFF2B0F09) : const Color(0xFFFFFFFF),
      );

      // Dialog: 20px (--r-panel) radius, --panel body, --well actions footer
      final dialogBox = theme.dialogTheme.decoration! as BoxDecoration;
      expect(dialogBox.borderRadius, BorderRadius.circular(20));
      expect(
        dialogBox.color,
        dark ? const Color(0xFF1D1715) : const Color(0xFFFCFAF8),
      );
      final footerBox = theme.dialogTheme.actionsDecoration! as BoxDecoration;
      expect(
        footerBox.color,
        dark ? const Color(0xFF2C2420) : const Color(0xFFF3EEEA),
      );

      // Tooltip & InfoBar & Focus: 10px (--r-ctl) radius
      final tooltipBox = theme.tooltipTheme.decoration! as BoxDecoration;
      expect(tooltipBox.borderRadius, BorderRadius.circular(10));
      final infoBox =
          theme.infoBarTheme.decoration!(InfoBarSeverity.info) as BoxDecoration;
      expect(infoBox.borderRadius, BorderRadius.circular(10));
      expect(theme.focusTheme.borderRadius, BorderRadius.circular(10));
      expect(
        theme.focusTheme.primaryBorder!.color,
        dark ? const Color(0xFFFF9D8E) : const Color(0xFFD6412D),
      );
    }
  });

  test('High Contrast overrides Classic theme colors, shadows, and keeps 766df7c Classic radii', () {
    for (final dark in [false, true]) {
      final sys = ModAvdSystemColors.fallback(dark: dark);
      final theme = ModAvdBrand.theme(
        dark: dark,
        style: ModAvdThemeStyle.classic,
        highContrast: true,
      );
      final tokens = ModAvdTokens.resolve(
        dark: dark,
        style: ModAvdThemeStyle.classic,
        highContrast: true,
        resources: theme.resources,
        accentColor: theme.accentColor,
      );
      final ct = ClassicTokens.resolve(dark: dark, highContrast: true);

      expect(tokens.highContrast, isTrue);
      expect(tokens.isClassic, isFalse);
      expect(tokens.strokeWidth, 2.0);
      expect(tokens.cardRadius, 16.0);
      expect(tokens.controlRadius, 10.0);
      expect(tokens.dialogRadius, 20.0);
      expect(tokens.shellBackdrop, sys.window);
      expect(tokens.cardShadows, isNull);
      expect(tokens.flyoutShadows, isNull);
      expect(theme.shadowColor, Colors.transparent);

      expect(ct.highContrast, isTrue);
      expect(ct.desk, sys.window);
      expect(ct.coral, sys.highlight);
      expect(ct.onCoral, sys.highlightText);
      expect(ct.shadow1, isNull);
      expect(ct.shadow2, isNull);
      expect(ct.shadow3, isNull);
    }
  });

  testWidgets('ManagerProgressBar uses 766df7c Classic progress tokens', (t) async {
    for (final dark in [false, true]) {
      final theme = ModAvdBrand.theme(
        dark: dark,
        style: ModAvdThemeStyle.classic,
      );
      final tokens = ModAvdTokens.resolve(
        dark: dark,
        style: ModAvdThemeStyle.classic,
        resources: theme.resources,
        accentColor: theme.accentColor,
      );
      await t.pumpWidget(
        FluentApp(
          theme: theme,
          home: ModAvdTokensTheme(
            tokens: tokens,
            child: const ScaffoldPage(content: ManagerProgressBar(value: 50)),
          ),
        ),
      );
      await t.pumpAndSettle();

      final bar = t.widget<ProgressBar>(find.byType(ProgressBar));
      expect(
        bar.activeColor,
        dark ? const Color(0xFFFF7C69) : const Color(0xFFD6412D),
      );
      expect(
        bar.backgroundColor,
        dark ? const Color(0xFF372D28) : const Color(0xFFE9E1DB),
      );
    }
  });

  testWidgets(
    'Zero Fluent regression: Launcher defaults to Fluent and ModAvdTokens.of resolves Fluent',
    (t) async {
      final manager = _ClassicThemeManager(theme: 'light');
      addTearDown(manager.api.close);

      await t.pumpWidget(Launcher(manager: manager));
      await t.pumpAndSettle();

      expect(manager.themeStyle.value, ModAvdThemeStyle.fluent);
      expect(find.byType(ClassicShell), findsNothing);
      expect(find.byType(NavigationView), findsOneWidget);

      final tokens = ModAvdTokens.of(t.element(find.byType(Shell)));
      expect(tokens.style, ModAvdThemeStyle.fluent);
      expect(tokens.isClassic, isFalse);
      expect(tokens.cardRadius, 8.0);
      expect(tokens.controlRadius, 4.0);
      expect(tokens.dialogRadius, 8.0);
    },
  );

  testWidgets('Both themes expose both workspaces without changing the session', (t) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(1280, 800);
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    final manager = _ClassicThemeManager();
    addTearDown(manager.api.close);
    final session = manager.sessionKey;
    final shell = GlobalKey<ShellState>();
    await t.pumpWidget(Launcher(manager: manager, shell: shell));
    await t.pumpAndSettle();
    shell.currentState!.go(5);
    await t.pumpAndSettle();
    final layout = find.byKey(const ValueKey('workspace-layout-choice'));
    await t.ensureVisible(layout);
    await t.tap(layout);
    await t.pumpAndSettle();
    await t.tap(find.text('Cards and panels').last);
    await t.pumpAndSettle();
    expect(manager.themeStyle.value, ModAvdThemeStyle.fluent);
    expect(find.byType(ClassicDeskView), findsOneWidget);
    await t.tap(find.text('Settings').first);
    await t.pumpAndSettle();
    await t.ensureVisible(layout);
    await t.tap(find.descendant(of: layout, matching: find.text('Navigation')));
    await t.pumpAndSettle();
    expect(find.byType(NavigationView), findsOneWidget);
    manager.setThemeStyle(ModAvdThemeStyle.classic);
    await t.pumpAndSettle();
    expect(find.byType(ClassicDeskView), findsOneWidget);
    manager.setCardWorkspace(false);
    await t.pumpAndSettle();
    expect(find.byType(NavigationView), findsOneWidget);
    expect(ModAvdTokens.of(t.element(find.byType(Shell))).style, ModAvdThemeStyle.classic);
    expect(manager.sessionKey, same(session));
  });

  test('Layout selections persist separately per theme', () {
    final temp = Directory.systemTemp.createTempSync('modavd-layout-');
    addTearDown(() => temp.deleteSync(recursive: true));
    final files = ClientFiles(temp);
    final manager = _ClassicThemeManager();
    addTearDown(manager.api.close);
    manager.loadWorkspaceLayouts(files);
    manager.setCardWorkspace(true);
    manager.setThemeStyle(ModAvdThemeStyle.classic);
    manager.setCardWorkspace(false);
    expect(files.workspaceLayouts(), {'classic': false, 'fluent': true});
  });

  testWidgets(
    'Live switching Fluent -> Classic -> Fluent via theme-style-choice works without /api/theme',
    (t) async {
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = const Size(1280, 800);
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);

      final manager = _ClassicThemeManager(theme: 'light');
      addTearDown(manager.api.close);
      final savedStyles = <ModAvdThemeStyle>[];
      final shellKey = GlobalKey<ShellState>();

      await t.pumpWidget(
        Launcher(
          manager: manager,
          shell: shellKey,
          onThemeStyleChanged: savedStyles.add,
        ),
      );
      await t.pumpAndSettle();

      // Starts in Fluent mode.
      expect(
        ModAvdTokens.of(t.element(find.byType(Shell))).style,
        ModAvdThemeStyle.fluent,
      );

      // Navigate to Fluent App Settings (page 5) and switch Fluent -> Classic.
      shellKey.currentState!.go(5);
      await t.pumpAndSettle();

      final fluentStyleChoice = find.byKey(const ValueKey('theme-style-choice'));
      expect(fluentStyleChoice, findsOneWidget);
      await t.tap(fluentStyleChoice);
      await t.pumpAndSettle();
      await t.tap(find.text('ModAVDManager Classic').last);
      await t.pumpAndSettle();

      expect(manager.themeStyle.value, ModAvdThemeStyle.classic);
      expect(savedStyles, [ModAvdThemeStyle.classic]);
      expect(manager.api.requests.where((r) => r.$2 == '/theme'), isEmpty);
      expect(find.byType(ClassicShell), findsOneWidget);
      expect(find.byType(ClassicTopBar), findsOneWidget);

      final lightTokens = ModAvdTokens.of(t.element(find.byType(Shell)));
      expect(lightTokens.style, ModAvdThemeStyle.classic);
      expect(lightTokens.shellBackdrop, const Color(0xFFEAE4DF));
      expect(lightTokens.cardRadius, 16.0);

      // Switching color mode to dark in Classic mode resolves Classic Dark tokens.
      manager.uiPreferences.value = (
        theme: 'dark',
        language: 'en',
        languageChoice: 'en',
        systemLanguage: 'en',
      );
      await t.pumpAndSettle();

      final darkTokens = ModAvdTokens.of(t.element(find.byType(Shell)));
      expect(darkTokens.dark, isTrue);
      expect(darkTokens.style, ModAvdThemeStyle.classic);
      expect(darkTokens.shellBackdrop, const Color(0xFF15110F));
      expect(darkTokens.cardFill, const Color(0xFF231C19));

      final classicScope = ClassicTokensScope.of(
        t.element(find.byType(ClassicDeskView)),
      );
      expect(classicScope.dark, isTrue);
      expect(classicScope.desk, const Color(0xFF15110F));
      expect(classicScope.coral, const Color(0xFFFF7C69));

      // Open Classic Manager Settings pane (pane-manager) and switch Classic -> Fluent.
      await t.tap(find.text('Settings').first);
      await t.pumpAndSettle();

      final classicStyleChoice = find.byKey(const ValueKey('theme-style-choice'));
      expect(classicStyleChoice, findsOneWidget);
      await t.tap(
        find.descendant(
          of: classicStyleChoice,
          matching: find.text('Fluent (Default)'),
        ),
      );
      await t.pumpAndSettle();

      expect(manager.themeStyle.value, ModAvdThemeStyle.fluent);
      expect(
        savedStyles,
        [ModAvdThemeStyle.classic, ModAvdThemeStyle.fluent],
      );
      expect(find.byType(ClassicShell), findsNothing);
      expect(find.byType(NavigationView), findsOneWidget);
      expect(
        ModAvdTokens.of(t.element(find.byType(Shell))).style,
        ModAvdThemeStyle.fluent,
      );
    },
  );

  testWidgets(
    'ClassicShell renders ClassicTopBar, ClassicHeadBar, ClassicDeskView, list view, and card marks/cfgText',
    (t) async {
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = const Size(1280, 800);
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);

      final manager = _ClassicThemeManager(
        theme: 'light',
        style: ModAvdThemeStyle.classic,
        rows: [
          {
            'index': 0,
            'name': 'mas_0',
            'running': false,
            'status': 'offline',
            'booted': false,
            'engine': 'next',
            'kernelsu': true,
            'adb_address': '127.0.0.1:5555',
            'config': {
              'cpu': 6,
              'memory_mb': 6144,
              'fps': 60,
              'data_disk_mode': 'manual',
              'data_partition_gb': 64,
            },
            'data_space': {'host_bytes': 13207024435},
          },
        ],
      );
      addTearDown(manager.api.close);

      await t.pumpWidget(Launcher(manager: manager, initialTiles: true));
      await t.pumpAndSettle();

      expect(find.byType(ClassicShell), findsOneWidget);
      expect(find.byType(ClassicTopBar), findsOneWidget);
      expect(find.byType(ClassicHeadBar), findsOneWidget);
      expect(find.byType(ClassicDeskView), findsOneWidget);
      expect(find.byKey(const ValueKey('navigation-toggle')), findsNothing);

      // Name falls back to emu-0 (never mas_0 file name).
      expect(find.text('emu-0'), findsOneWidget);
      expect(find.text('mas_0'), findsNothing);

      // Exact 766df7c cfgText string.
      expect(
        find.text('6 cores · 6 GB · 60 FPS · Used 12.3 GB'),
        findsOneWidget,
      );

      // Title line marks: KernelSU K, ADB A (engine 17 is only shown for null engine '14' or unknown engine '?').
      expect(find.text('K'), findsOneWidget);
      expect(find.text('A'), findsOneWidget);

      // Switch to List view via Layout menu.
      await t.tap(find.text('Layout'));
      await t.pumpAndSettle();
      await t.tap(find.text('List'));
      await t.pumpAndSettle();

      expect(find.text('127.0.0.1:5555'), findsOneWidget);
    },
  );

  testWidgets('ClassicShell renders BlankDesk mountain view when no instances exist', (
    t,
  ) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(1280, 800);
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);

    final manager = _ClassicThemeManager(
      theme: 'dark',
      style: ModAvdThemeStyle.classic,
      rows: const [],
    );
    addTearDown(manager.api.close);

    await t.pumpWidget(Launcher(manager: manager, initialTiles: true));
    await t.pumpAndSettle();

    expect(find.byType(ClassicBlankView), findsOneWidget);
    expect(find.text('Create first instance'), findsOneWidget);
  });

  test('ClientFiles persists themeStyle and falls back safely', () {
    final temp = Directory.systemTemp.createTempSync('modavd-classic-theme-');
    addTearDown(() => temp.deleteSync(recursive: true));
    final files = ClientFiles(temp);

    expect(files.themeStyle(), 'fluent');
    files.saveThemeStyle('classic');
    expect(files.themeStyle(), 'classic');

    final manager = Manager();
    manager.loadWelcome(files);
    expect(manager.themeStyle.value, ModAvdThemeStyle.classic);

    files.saveThemeStyle('unknown-value');
    expect(files.themeStyle(), 'fluent');
  });
}
