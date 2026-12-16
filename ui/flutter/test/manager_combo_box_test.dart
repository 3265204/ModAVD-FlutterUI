import 'dart:io';
import 'dart:ui' as ui;

import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:modavd_fluent/backend.dart';
import 'package:modavd_fluent/main.dart';
import 'package:modavd_fluent/model.dart';
import 'package:modavd_fluent/presentation/manager_combo_box.dart';
import 'package:modavd_fluent/presentation/manager_controls.dart';

const surfaceKey = ValueKey('manager-choice-surface');
const fadeKey = ValueKey('manager-choice-fade');
const shotKey = ValueKey('choice-screen');
const selection = {'a': 'Follow system', 'b': 'Light', 'c': 'Dark'};

Widget harness(
  Widget child, {
  bool dark = false,
  bool contrast = false,
  bool reduced = false,
  double textScale = 1,
  String? evidenceFont,
}) => RepaintBoundary(
  key: shotKey,
  child: FluentApp(
    debugShowCheckedModeBanner: false,
    theme: FluentThemeData(
      brightness: dark ? Brightness.dark : Brightness.light,
      typography: evidenceFont == null
          ? null
          : Typography.raw(
              body: TextStyle(
                fontFamily: evidenceFont,
                fontSize: 14,
                color: dark ? Colors.white : Colors.black,
              ),
            ),
    ),
    builder: (context, route) => MediaQuery(
      data: MediaQuery.of(context).copyWith(
        highContrast: contrast,
        disableAnimations: reduced,
        textScaler: TextScaler.linear(textScale),
      ),
      child: route!,
    ),
    home: ColoredBox(color: const Color(0xff8c929e), child: child),
  ),
);

class _FixtureBackend extends Backend {
  _FixtureBackend()
    : super.forLoopback(
        Session.parse(r'D:\isolated-dropdown', {
          'root': r'D:\isolated-dropdown',
          'pid': 1,
          'port': 1,
          'url': 'http://127.0.0.1:1/',
          'token': 'a' * 64,
        }),
        () async => true,
      );

  @override
  Future<Json> get(String route, [Json? query]) async => {};
}

class _Fixture extends Manager {
  @override
  final Backend api = _FixtureBackend();

  @override
  bool get connected => true;
}

String? _evidenceFont;
Future<String?> _optionalRenderFont() async {
  if (Platform.environment['MODAVD_COMPARE_CHOICES'] == null) return null;
  if (_evidenceFont != null) return _evidenceFont;
  final file = File('assets/fonts/GoogleSans.ttf');
  if (!await file.exists()) return null;
  final loader = FontLoader('ChoiceEvidence')
    ..addFont(file.readAsBytes().then(ByteData.sublistView));
  await loader.load();
  return _evidenceFont = loader.family;
}

void main() {
  testWidgets('popup releases its text measurements and reuses the sizes', (
    t,
  ) async {
    const measureStyle = TextStyle(fontSize: 14, fontFamily: 'MeasureProbe');
    var created = 0;
    var disposed = 0;
    final probes = Expando<bool>();
    void track(ObjectEvent event) {
      final painter = event.object;
      if (painter is! TextPainter) return;
      // Exclude Flutter's own painters for the visible controls.
      if (event is ObjectCreated &&
          identical(painter.text?.style, measureStyle)) {
        probes[painter] = true;
        created++;
      } else if (event is ObjectDisposed && probes[painter] == true) {
        disposed++;
      }
    }

    FlutterMemoryAllocations.instance.addListener(track);
    addTearDown(() => FlutterMemoryAllocations.instance.removeListener(track));
    List<ManagerComboBoxItem<int>> choices(String last) => [
      for (var i = 0; i < 30; i++)
        ManagerComboBoxItem(value: i, child: Text(i == 29 ? last : 'Item $i')),
    ];
    Widget menu(List<ManagerComboBoxItem<int>> items, {double scale = 1}) =>
        harness(
          Center(
            child: ManagerComboBox<int>(
              value: 0,
              style: measureStyle,
              onChanged: (_) {},
              items: items,
            ),
          ),
          textScale: scale,
        );

    await t.pumpWidget(menu(choices('End')));
    await t.tap(find.byType(ManagerComboBox<int>));
    await t.pumpAndSettle();
    final surface = find.byKey(surfaceKey);
    final initial = t.getSize(surface).width;
    final opened = created;
    for (var i = 0; i < 12; i++) {
      await t.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await t.pumpAndSettle();
    }
    expect(opened, 1, reason: 'one short-lived painter per measurement pass');
    expect(
      created,
      opened,
      reason: 'highlighting must not remeasure every label',
    );
    expect(disposed, created, reason: 'only dimensions may survive layout');

    final longer = choices('Widest label outside the viewport');
    await t.pumpWidget(menu(longer));
    await t.pumpAndSettle();
    final wider = t.getSize(surface).width;
    expect(wider, greaterThan(initial));
    await t.pumpWidget(menu(longer, scale: 1.25));
    await t.pumpAndSettle();
    expect(t.getSize(surface).width, greaterThan(wider));
    await t.sendKeyEvent(LogicalKeyboardKey.escape);
    await t.pumpAndSettle();
    expect(surface, findsNothing);
    expect(disposed, created);
    expect(t.takeException(), isNull);
  });

  for (final dark in [false, true]) {
    testWidgets('rounded paint retains the shadow outside the clip ($dark)', (
      t,
    ) async {
      final font = await t.runAsync(_optionalRenderFont);
      final oldShadows = debugDisableShadows;
      debugDisableShadows = false;
      await t.pumpWidget(
        harness(
          Center(
            child: SizedBox(
              height: 34,
              child: choice(selection, 'a', (_) {}, width: 164),
            ),
          ),
          dark: dark,
          evidenceFont: font,
        ),
      );
      await t.tap(find.byType(ManagerComboBox<String>));
      await t.pumpAndSettle();
      final surface = find.byKey(surfaceKey);
      final decoration =
          t.widget<DecoratedBox>(surface).decoration as BoxDecoration;
      expect(decoration.borderRadius, BorderRadius.circular(8));
      expect(decoration.boxShadow, isNotEmpty);
      final bounds = t.getRect(surface);
      final boundary = t.renderObject<RenderRepaintBoundary>(
        find.byKey(shotKey),
      );
      await t.runAsync(() async {
        final image = await boundary.toImage();
        try {
          final data = (await image.toByteData())!;
          int sample(double x, double y) =>
              data.getUint32((y.floor() * image.width + x.floor()) * 4);
          final untouched = sample(bounds.left - 24, bounds.center.dy);
          final shadow = sample(bounds.left - 3, bounds.center.dy);
          final corner = sample(bounds.left + 1, bounds.top + 1);
          final fill = sample(bounds.left + 10, bounds.top + 1);
          expect(
            untouched,
            isNot(shadow),
            reason: 'shadow paints out of bounds',
          );
          expect(corner, isNot(fill), reason: 'the corner is not square');
          if (Platform.environment['MODAVD_COMPARE_CHOICES']
              case final folder?) {
            final png = await image.toByteData(format: ui.ImageByteFormat.png);
            await File(
              '$folder/choice-after-${dark ? 'dark' : 'light'}.png',
            ).writeAsBytes(png!.buffer.asUint8List());
          }
        } finally {
          image.dispose();
        }
      });
      debugDisableShadows = oldShadows;
      expect(t.takeException(), isNull);
    });
  }

  if (Platform.environment['MODAVD_COMPARE_CHOICES'] case final folder?) {
    testWidgets('render the original Fluent popup for comparison', (t) async {
      final font = await t.runAsync(_optionalRenderFont);
      final oldShadows = debugDisableShadows;
      debugDisableShadows = false;
      try {
        for (final dark in [false, true]) {
          await t.pumpWidget(
            harness(
              Center(
                child: SizedBox(
                  width: 164,
                  height: 34,
                  child: ComboBox<String>(
                    isExpanded: true,
                    value: 'a',
                    items: [
                      for (final entry in selection.entries)
                        ComboBoxItem(
                          value: entry.key,
                          child: Text(entry.value),
                        ),
                    ],
                    onChanged: (_) {},
                  ),
                ),
              ),
              dark: dark,
              evidenceFont: font,
            ),
          );
          await t.tap(find.byType(ComboBox<String>));
          await t.pumpAndSettle();
          final boundary = t.renderObject<RenderRepaintBoundary>(
            find.byKey(shotKey),
          );
          await t.runAsync(() async {
            final image = await boundary.toImage();
            final png = await image.toByteData(format: ui.ImageByteFormat.png);
            final variant = dark ? 'dark' : 'light';
            await File(
              '$folder/choice-before-$variant.png',
            ).writeAsBytes(png!.buffer.asUint8List());
            image.dispose();
          });
          await t.sendKeyEvent(LogicalKeyboardKey.escape);
          await t.pumpAndSettle();
        }
      } finally {
        debugDisableShadows = oldShadows;
      }
    });
  }

  testWidgets(
    'anchor, fast exit, Escape and keyboard selection remain intact',
    (t) async {
      final before = FocusNode();
      final combo = FocusNode();
      final after = FocusNode();
      addTearDown(before.dispose);
      addTearDown(combo.dispose);
      addTearDown(after.dispose);
      final changes = <String?>[];
      await t.pumpWidget(
        harness(
          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Button(
                  focusNode: before,
                  onPressed: () {},
                  child: const Text('Before'),
                ),
                ManagerComboBox<String>(
                  value: 'a',
                  focusNode: combo,
                  items: const [
                    ManagerComboBoxItem(value: 'a', child: Text('First')),
                    ManagerComboBoxItem(value: 'b', child: Text('Second')),
                    ManagerComboBoxItem(
                      value: 'c',
                      enabled: false,
                      child: Text('Third'),
                    ),
                  ],
                  onChanged: changes.add,
                ),
                Button(
                  focusNode: after,
                  onPressed: () {},
                  child: const Text('After'),
                ),
              ],
            ),
          ),
        ),
      );
      combo.requestFocus();
      await t.pump();
      await t.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await t.pump();
      final popup = find.byKey(surfaceKey);
      final start = t.getCenter(popup);
      expect(t.widget<FadeTransition>(find.byKey(fadeKey)).opacity.value, 0);
      await t.pump();
      await t.pump(const Duration(milliseconds: 44));
      final reveal = t.getCenter(popup);
      expect(start.dy, isNot(closeTo(reveal.dy, .1)));
      await t.pump(const Duration(milliseconds: 101));
      expect(t.widget<FadeTransition>(find.byKey(fadeKey)).opacity.value, 1);
      await t.sendKeyEvent(LogicalKeyboardKey.escape);
      await t.pump();
      await t.pump(const Duration(milliseconds: 60));
      expect(popup, findsOneWidget);
      await t.pump(const Duration(milliseconds: 34));
      expect(popup, findsNothing);
      expect(combo.hasPrimaryFocus, isTrue);
      expect(changes, isEmpty);
      await t.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await t.pumpAndSettle();
      await t.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await t.sendKeyEvent(LogicalKeyboardKey.enter);
      await t.pumpAndSettle();
      expect(changes, ['b']);
      expect(combo.hasPrimaryFocus, isTrue);
      await t.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await t.pumpAndSettle();
      await t.sendKeyEvent(LogicalKeyboardKey.tab);
      await t.pumpAndSettle();
      expect(after.hasPrimaryFocus, isTrue);
      combo.requestFocus();
      await t.pump();
      await t.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await t.pumpAndSettle();
      await t.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
      await t.sendKeyEvent(LogicalKeyboardKey.tab);
      await t.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
      await t.pumpAndSettle();
      expect(before.hasPrimaryFocus, isTrue);
      expect(t.takeException(), isNull);
    },
  );

  testWidgets('narrow large text and reduced-motion high-contrast popup', (
    t,
  ) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(320, 220);
    addTearDown(t.view.resetDevicePixelRatio);
    addTearDown(t.view.resetPhysicalSize);
    final choices = {
      for (var i = 0; i < 18; i++)
        '$i': 'Long descriptive language option ${i + 1}',
    };
    await t.pumpWidget(
      harness(
        Align(
          alignment: Alignment.bottomRight,
          child: choice(choices, '15', (_) {}, width: 164),
        ),
        textScale: 1.6,
        reduced: true,
        contrast: true,
      ),
    );
    await t.tap(find.byType(ManagerComboBox<String>));
    await t.pump();
    await t.pump();
    final surface = find.byKey(surfaceKey);
    final bounds = t.getRect(surface);
    expect(bounds.top, greaterThanOrEqualTo(12));
    expect(bounds.bottom, lessThanOrEqualTo(208));
    expect(bounds.right, lessThanOrEqualTo(308));
    final decor = t.widget<DecoratedBox>(surface).decoration as BoxDecoration;
    expect(decor.boxShadow, isNull);
    expect(t.widget<FadeTransition>(find.byKey(fadeKey)).opacity.value, 1);
    await t.sendKeyEvent(LogicalKeyboardKey.home);
    await t.pumpAndSettle();
    final selected = find.descendant(
      of: surface,
      matching: find.text(choices['0']!),
    );
    expect(selected, findsOneWidget);
    await t.sendKeyEvent(LogicalKeyboardKey.escape);
    await t.pump();
    expect(surface, findsNothing);
    expect(t.takeException(), isNull);
  });

  testWidgets('Settings appearance and language use the same anchored popup', (
    t,
  ) async {
    final m = _Fixture();
    m.live = true;
    m.uiPreferences.value = (
      theme: 'light',
      languageChoice: 'en',
      language: 'en',
      systemLanguage: 'en',
    );
    addTearDown(m.dispose);
    addTearDown(m.api.close);
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(1100, 810);
    addTearDown(t.view.resetDevicePixelRatio);
    addTearDown(t.view.resetPhysicalSize);
    await t.pumpWidget(Launcher(manager: m));
    await t.pumpAndSettle();
    final shell = t.state<ShellState>(find.byType(Shell));
    final nav = find.text(shell.strings.appSettings);
    expect(nav, findsOneWidget);
    await t.tap(nav);
    await t.pumpAndSettle();
    final appearance = find.byType(ManagerComboBox<String>);
    expect(appearance, findsAtLeastNWidgets(2));
    for (final pick in [appearance.at(0), appearance.at(1)]) {
      await t.ensureVisible(pick);
      await t.tap(pick);
      await t.pumpAndSettle();
      expect(find.byKey(surfaceKey), findsOneWidget);
      await t.sendKeyEvent(LogicalKeyboardKey.escape);
      await t.pumpAndSettle();
      expect(find.byKey(surfaceKey), findsNothing);
    }
    expect(t.takeException(), isNull);
  });
}
