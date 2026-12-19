import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart'
    show GlobalCupertinoLocalizations;
import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter/gestures.dart' show kSecondaryMouseButton;
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:modavd_fluent/backend.dart';
import 'package:modavd_fluent/brand.dart';
import 'package:modavd_fluent/domain/log_buffer.dart';
import 'package:modavd_fluent/explorer_motion.dart';
import 'package:modavd_fluent/features/instances/instance_table.dart';
import 'package:modavd_fluent/features/instances/log_viewer.dart';
import 'package:modavd_fluent/features/tools/diagnostics.dart';
import 'package:modavd_fluent/l10n/generated/app_localizations.dart';
import 'package:modavd_fluent/main.dart';
import 'package:modavd_fluent/model.dart';
import 'package:modavd_fluent/motion_overlays.dart';
import 'package:modavd_fluent/pane_motion.dart';
import 'package:modavd_fluent/presentation/manager_controls.dart';
import 'package:modavd_fluent/presentation/manager_typography.dart';

class _TestTransport extends Backend {
  _TestTransport()
    : super.forLoopback(
        Session.parse(r'D:\winui3-test', {
          'root': r'D:\winui3-test',
          'pid': 1,
          'port': 1,
          'url': 'http://127.0.0.1:1/',
          'token': List.filled(64, '0').join(),
        }),
        () async => true,
      );

  final posts = <(String, Object?)>[];

  @override
  Future<Json> get(String route, [Json? query]) async => switch (route) {
    '/components' => {
      'components': [
        {'id': 'emulator', 'installed': true, 'build': 'ok'},
        {'id': 'system-image', 'installed': true},
      ],
    },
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
    posts.add((route, body));
    return {'id': 'job-1', 'index': 0, 'kind': 'create', 'state': 'running'};
  }
}

class _TestManager extends Manager {
  _TestManager({String theme = 'light'}) {
    live = true;
    info = {
      'root': {
        'engines': [
          {'kind': 'next'},
        ],
      },
    };
    uiPreferences.value = (
      theme: theme,
      language: 'en',
      languageChoice: 'en',
      systemLanguage: 'en',
    );
  }

  @override
  final _TestTransport api = _TestTransport();

  @override
  bool get connected => true;

  @override
  Future<void> refresh() async {}
}

Widget _fluentHost({
  required Widget child,
  bool dark = false,
  bool highContrast = false,
  bool disableAnimations = false,
}) {
  final theme = ModAvdBrand.theme(dark: dark, highContrast: highContrast);
  final tokens = ModAvdTokens.resolve(
    dark: dark,
    highContrast: highContrast,
    resources: theme.resources,
    accentColor: theme.accentColor,
  );
  return MediaQuery(
    data: MediaQueryData(
      highContrast: highContrast,
      disableAnimations: disableAnimations,
    ),
    child: FluentApp(
      debugShowCheckedModeBanner: false,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        FluentLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [Locale('en'), Locale('zh', 'CN')],
      locale: const Locale('en'),
      theme: theme,
      home: ModAvdTokensTheme(
        tokens: tokens,
        child: ScaffoldPage(content: child),
      ),
    ),
  );
}

void main() {
  testWidgets(
    'Light, Dark, and High Contrast resolve ModAvdBrand and ModAvdTokensTheme',
    (t) async {
      expect(ModAvdBrand.coral, const Color(0xFFF07060));
      expect(ManagerTypography.latin, 'Google Sans');
      expect(ManagerTypography.mono, 'JetBrains Mono');

      for (final mode in [
        (theme: 'light', dark: false, hc: false),
        (theme: 'dark', dark: true, hc: false),
        (theme: 'light', dark: false, hc: true),
        (theme: 'dark', dark: true, hc: true),
      ]) {
        final manager = _TestManager(theme: mode.theme);
        addTearDown(manager.api.close);
        await t.pumpWidget(
          MediaQuery(
            data: MediaQueryData(highContrast: mode.hc),
            child: Launcher(manager: manager),
          ),
        );
        await t.pumpAndSettle();

        final shellCtx = t.element(find.byType(Shell));
        final tokens = ModAvdTokens.of(shellCtx);
        final theme = FluentTheme.of(shellCtx);
        expect(tokens.dark, mode.dark);
        expect(tokens.highContrast, mode.hc);
        expect(tokens.strokeWidth, mode.hc ? 2.0 : 1.0);
        if (mode.hc) {
          final sys = ModAvdSystemColors.fallback(dark: mode.dark);
          expect(tokens.shellBackdrop, sys.window);
          expect(tokens.flyoutShadows, isNull);
          expect(theme.shadowColor, Colors.transparent);
        } else {
          expect(tokens.flyoutShadows, isNotEmpty);
          expect(tokens.captionCloseHoverFill, const Color(0xFFC42B1C));
          expect(tokens.captionCloseHoverInk, const Color(0xFFFFFFFF));
        }

        await t.pumpWidget(const SizedBox.shrink());
      }
    },
  );

  testWidgets('Checkbox uses 4px corner radius across Light, Dark, and HC', (
    t,
  ) async {
    for (final (dark, hc) in [(false, false), (true, false), (true, true)]) {
      late BuildContext captured;
      await t.pumpWidget(
        _fluentHost(
          dark: dark,
          highContrast: hc,
          child: Builder(
            builder: (ctx) {
              captured = ctx;
              return Checkbox(checked: true, onChanged: (_) {});
            },
          ),
        ),
      );
      await t.pumpAndSettle();

      final cbTheme = CheckboxTheme.of(captured);
      final checked =
          cbTheme.checkedDecoration!.resolve({WidgetState.selected})!
              as BoxDecoration;
      final unchecked =
          cbTheme.uncheckedDecoration!.resolve(<WidgetState>{})!
              as BoxDecoration;
      expect(checked.borderRadius, BorderRadius.circular(4));
      expect(unchecked.borderRadius, BorderRadius.circular(4));
      expect(checked.border!.top.width, hc ? 2.0 : 1.0);
    }
  });

  testWidgets(
    'ManagerSettingCard and ManagerExpander enforce 8px radius, chevron rotation, and reduced motion',
    (t) async {
      await t.pumpWidget(
        _fluentHost(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ManagerSettingCard(
                key: const ValueKey('card'),
                icon: WindowsIcons.settings,
                title: const Text('Card Title'),
                description: const Text('Card Description'),
                trailing: const ToggleSwitch(checked: true, onChanged: null),
                onPressed: () {},
              ),
              const SizedBox(height: 12),
              const ManagerExpander(
                key: ValueKey('expander'),
                header: Text('Expander Header'),
                content: Text('Expander Body'),
              ),
            ],
          ),
        ),
      );
      await t.pumpAndSettle();

      final cardContainer = t.widget<Container>(
        find
            .descendant(
              of: find.byKey(const ValueKey('card')),
              matching: find.byType(Container),
            )
            .first,
      );
      final cardDec = cardContainer.decoration! as BoxDecoration;
      expect(cardDec.borderRadius, BorderRadius.circular(8));
      expect(cardContainer.constraints!.minHeight, 68);

      final expanderDecorated = t.widget<DecoratedBox>(
        find
            .descendant(
              of: find.byKey(const ValueKey('expander')),
              matching: find.byType(DecoratedBox),
            )
            .first,
      );
      final expanderDec = expanderDecorated.decoration as BoxDecoration;
      expect(expanderDec.borderRadius, BorderRadius.circular(8));

      RotationTransition chevron() => t.widget<RotationTransition>(
        find.descendant(
          of: find.byKey(const ValueKey('expander')),
          matching: find.byType(RotationTransition),
        ),
      );
      expect(chevron().turns.value, 0.0);

      await t.tap(find.text('Expander Header'));
      await t.pump();
      await t.pump(const Duration(milliseconds: MotionSpec.disclosure));
      expect(chevron().turns.value, closeTo(0.5, 0.01));
      expect(find.text('Expander Body'), findsOneWidget);

      final dispatcher = t.binding.platformDispatcher;
      addTearDown(dispatcher.clearAccessibilityFeaturesTestValue);
      dispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      await t.pumpWidget(
        _fluentHost(
          disableAnimations: true,
          child: const ManagerExpander(
            key: ValueKey('expander-reduced'),
            header: Text('Reduced Header'),
            content: Text('Reduced Body'),
          ),
        ),
      );
      await t.pump();
      RotationTransition reducedChevron() => t.widget<RotationTransition>(
        find.descendant(
          of: find.byKey(const ValueKey('expander-reduced')),
          matching: find.byType(RotationTransition),
        ),
      );
      expect(reducedChevron().turns.value, 0.0);
      await t.tap(find.text('Reduced Header'));
      await t.pump();
      expect(reducedChevron().turns.value, 0.5);
      await t.pumpAndSettle();
    },
  );

  testWidgets(
    'ManagerDialog renders ContentDialog, inherits tokens, and right-aligns a single action',
    (t) async {
      late BuildContext hostContext;
      ModAvdTokens? dialogTokens;
      await t.pumpWidget(
        _fluentHost(
          highContrast: true,
          child: Builder(
            builder: (ctx) {
              hostContext = ctx;
              return const SizedBox.shrink();
            },
          ),
        ),
      );
      await t.pumpAndSettle();

      unawaited(
        showManagerDialog<void>(
          context: hostContext,
          builder: (ctx) {
            dialogTokens = ModAvdTokens.of(ctx);
            return ManagerDialog(
              title: const Text('Single Action'),
              content: const Text('Dialog body'),
              actions: [
                FilledButton(
                  key: const ValueKey('single-ok'),
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: const Text('OK'),
                ),
              ],
            );
          },
        ),
      );
      await t.pumpAndSettle();

      expect(find.byType(ContentDialog), findsOneWidget);
      expect(dialogTokens?.highContrast, isTrue);
      expect(dialogTokens?.strokeWidth, 2.0);
      expect(dialogTokens?.flyoutShadows, isNull);

      final dialogRect = t.getRect(find.byType(ContentDialog));
      final btnRect = t.getRect(find.byKey(const ValueKey('single-ok')));
      expect(btnRect.left, greaterThanOrEqualTo(dialogRect.center.dx));
      expect(btnRect.right, lessThanOrEqualTo(dialogRect.right));
    },
  );

  testWidgets(
    'create_instance uses inline NumberBox<int> and commits unblurred text edits on Create',
    (t) async {
      final manager = _TestManager();
      addTearDown(manager.api.close);
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = const Size(1280, 800);
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);

      await t.pumpWidget(Launcher(manager: manager));
      await t.pumpAndSettle();
      final shell = t.state<ShellState>(find.byType(Shell));
      unawaited(shell.createBatch());
      await t.pumpAndSettle();

      final numberBoxFinder = find.byType(NumberBox<int>);
      expect(numberBoxFinder, findsOneWidget);
      final numberBox = t.widget<NumberBox<int>>(numberBoxFinder);
      expect(numberBox.mode, SpinButtonPlacementMode.inline);
      expect(numberBox.min, 1);
      expect(numberBox.clearButton, isFalse);

      await t.enterText(
        find.descendant(of: numberBoxFinder, matching: find.byType(TextBox)),
        '3',
      );
      await t.pump();
      await t.tap(find.byKey(const ValueKey('create-batch-submit')));
      await t.pumpAndSettle();

      final createReq = manager.api.posts
          .where((p) => p.$1 == '/instances')
          .single;
      expect((createReq.$2 as Map)['count'], 3);
      await t.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'DiagnosticCommands uses wrapping CommandBar with primary FilledButton and busy spinner',
    (t) async {
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = const Size(480, 700);
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);

      await t.pumpWidget(
        _fluentHost(
          child: SizedBox(
            width: 440,
            child: DiagnosticCommands(
              onCopy: () {},
              onExport: () {},
              onOpenLogs: () {},
              onCheck: () {},
              onRecent: () {},
              copying: true,
              exportJob: JobSnapshot({
                'id': 'diag-1',
                'kind': 'diagnostics',
                'state': 'running',
                'progress': {'percent': 45},
              }),
            ),
          ),
        ),
      );
      await t.pump();

      final bar = t.widget<CommandBar>(find.byType(CommandBar));
      expect(bar.overflowBehavior, CommandBarOverflowBehavior.wrap);
      expect(find.byType(FilledButton), findsOneWidget);
      expect(find.byType(ProgressRing), findsWidgets);
      expect(t.takeException(), isNull);
    },
  );

  testWidgets(
    'DiagnosticCommands overflow MenuFlyout anchors horizontally near the more button and dispatches actions',
    (t) async {
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = const Size(900, 700);
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);

      var checkCount = 0;
      var recentCount = 0;
      await t.pumpWidget(
        _fluentHost(
          child: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: 800,
              child: DiagnosticCommands(
                onCopy: () {},
                onExport: () {},
                onOpenLogs: () {},
                onCheck: () => checkCount++,
                onRecent: () => recentCount++,
              ),
            ),
          ),
        ),
      );
      await t.pumpAndSettle();

      final ctx = t.element(find.byType(DiagnosticCommands));
      final strings = AppLocalizations.of(ctx);
      final moreIcon = find.byWidgetPredicate(
        (w) => w is WindowsIcon && w.icon == WindowsIcons.more,
      );
      final moreButton = find.ancestor(
        of: moreIcon,
        matching: find.byType(Button),
      );
      expect(moreButton, findsOneWidget);
      final moreRect = t.getRect(moreButton);

      await t.tap(moreButton);
      await t.pumpAndSettle();

      final flyoutFinder = find.byType(MenuFlyout);
      expect(flyoutFinder, findsOneWidget);
      expect(find.text(strings.checkAgain), findsOneWidget);
      expect(find.text(strings.recentLogs), findsOneWidget);

      final menuRect = t.getRect(flyoutFinder);
      expect((menuRect.left - moreRect.left).abs(), lessThanOrEqualTo(16));
      expect(menuRect.right, lessThan(650));
      expect(menuRect.top, greaterThanOrEqualTo(moreRect.bottom - 2));

      await t.tap(find.text(strings.checkAgain));
      await t.pumpAndSettle();
      expect(checkCount, 1);
      expect(find.byType(MenuFlyout), findsNothing);

      await t.tap(moreButton);
      await t.pumpAndSettle();
      expect(flyoutFinder, findsOneWidget);
      await t.tap(find.text(strings.recentLogs));
      await t.pumpAndSettle();
      expect(recentCount, 1);
      expect(find.byType(MenuFlyout), findsNothing);
      expect(t.takeException(), isNull);
    },
  );

  testWidgets(
    'InstanceTableRow opens right-click MenuFlyout with manage, shutdown, refresh, and screenshot',
    (t) async {
      final manager = _TestManager();
      addTearDown(manager.api.close);
      final motion = ExplorerMotion(t);
      addTearDown(motion.dispose);
      final item = <String, dynamic>{
        'index': 0,
        'title': 'Row Zero',
        'status': 'online',
        'running': true,
        'booted': true,
        'engine': 'next',
        'engine_caps': {'known': true, 'boot': true},
      };
      int? openedId;
      await t.pumpWidget(
        _fluentHost(
          child: SizedBox(
            width: 960,
            height: 60,
            child: InstanceTableRow(
              layout: InstanceTableLayout(960, 0, ValueNotifier<double>(0)),
              source: manager,
              item: item,
              active: true,
              selectionMotion: motion,
              onSelect: (_) {},
              onActivate: (_, _) {},
              onOpen: (id) => openedId = id,
              powerAction: (_) => () {},
              onRefreshScreen: () {},
              onManualScreenshot: () {},
            ),
          ),
        ),
      );
      await t.pumpAndSettle();

      final rowCenter = t.getCenter(find.byKey(const ValueKey('instance-row-0')));
      await t.tapAt(rowCenter, buttons: kSecondaryMouseButton);
      await t.pump();
      await t.pumpAndSettle();

      expect(find.byType(MenuFlyout), findsOneWidget);
      final ctx = t.element(find.byType(InstanceTableRow));
      final strings = AppLocalizations.of(ctx);
      expect(find.text(strings.manage), findsOneWidget);
      expect(find.text(strings.shutdownInstance), findsOneWidget);
      expect(find.text(strings.refreshScreen), findsOneWidget);
      expect(find.text(strings.manualScreenshot), findsOneWidget);

      await t.tap(find.text(strings.manage));
      await t.pumpAndSettle();
      expect(openedId, 0);
    },
  );

  testWidgets('LogViewer renders all 6 LogLevel token colors across Light/Dark', (
    t,
  ) async {
    const raw =
        '10-28 11:00:00.001  100  100 V Tag: v\n'
        '10-28 11:00:00.002  100  100 D Tag: d\n'
        '10-28 11:00:00.003  100  100 I Tag: i\n'
        '10-28 11:00:00.004  100  100 W Tag: w\n'
        '10-28 11:00:00.005  100  100 E Tag: e\n'
        '10-28 11:00:00.006  100  100 A Tag: f\n';

    for (final dark in [false, true]) {
      final tokens = ModAvdTokens.resolve(dark: dark);
      await t.pumpWidget(
        _fluentHost(
          dark: dark,
          child: SizedBox(
            width: 640,
            height: 460,
            child: const InstanceLogView(
              text: raw,
              kind: LogKind.logcat,
            ),
          ),
        ),
      );
      await t.pumpAndSettle();

      final rich = t.widget<SelectableText>(find.byType(SelectableText));
      final spans = rich.textSpan!.children!.cast<TextSpan>();
      expect(spans.map((s) => s.style?.color).toList(), [
        tokens.logVerboseInk,
        tokens.logDebugInk,
        tokens.logInfoInk,
        tokens.logWarningInk,
        tokens.logErrorInk,
        tokens.logFatalInk,
      ]);
      expect(
        tokens.logInfoInk,
        dark ? const Color(0xFF88D4CE) : const Color(0xFF125D64),
      );
    }
  });
}
