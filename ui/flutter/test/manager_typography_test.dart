import 'dart:convert';
import 'dart:ui' as ui;

import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:modavd_fluent/brand.dart';
import 'package:modavd_fluent/main.dart';
import 'package:modavd_fluent/pane_motion.dart';
import 'package:modavd_fluent/presentation/manager_typography.dart';

import '../tool/motion_preview.dart';

const _faces = {
  ManagerTypography.latin: ('GoogleSans.ttf', 'googlesans-OFL.txt'),
  ManagerTypography.mono: ('JetBrainsMono.ttf', 'jetbrainsmono-OFL.txt'),
};

TextPainter _line(String text, TextStyle style) => TextPainter(
  text: TextSpan(text: text, style: style),
  textDirection: TextDirection.ltr,
  locale: const Locale('zh', 'CN'),
)..layout();

double _width(String text, TextStyle style) {
  final painter = _line(text, style);
  try {
    return painter.width;
  } finally {
    painter.dispose();
  }
}

Future<({int width, int height, List<int> mask})> _shape(
  String text,
  TextStyle style, {
  double scale = 1,
}) async {
  final painter = _line(text, style);
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder)..scale(scale);
  painter.paint(canvas, const Offset(15, 10));
  painter.dispose();
  final picture = recorder.endRecording();
  final width = (320 * scale).round(), height = (100 * scale).round();
  final image = picture.toImageSync(width, height);
  picture.dispose();
  try {
    final bytes = (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!;
    int left = width, right = -1, top = height, bottom = -1;
    bool ink(int x, int y) => bytes.getUint8((y * width + x) * 4 + 3) >= 128;
    for (var y = 0; y < height; y++) {
      for (var x = 0; x < width; x++) {
        if (!ink(x, y)) continue;
        if (x < left) left = x;
        if (x > right) right = x;
        if (y < top) top = y;
        if (y > bottom) bottom = y;
      }
    }
    return (
      width: right - left + 1,
      height: bottom - top + 1,
      mask: [
        for (var y = top; y <= bottom; y++)
          for (var x = left; x <= right; x++) ink(x, y) ? 1 : 0,
      ],
    );
  } finally {
    image.dispose();
  }
}

double _variableWeight(TextStyle style) =>
    style.fontVariations!.singleWhere((axis) => axis.axis == 'wght').value;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    for (final MapEntry(key: family, value: (file, _)) in _faces.entries) {
      // Flutter's test engine defaults to Ahem instead of populating platform
      // fonts; register the same bytes the packaged application uses.
      final loader = FontLoader(family);
      loader.addFont(rootBundle.load('assets/fonts/$file'));
      await loader.load();
    }
  });

  test('every registered font and OFL notice is bundled offline', () async {
    final manifest =
        jsonDecode(await rootBundle.loadString('FontManifest.json')) as List;
    final assets = await AssetManifest.loadFromAssetBundle(rootBundle);
    expect(
      manifest.any((font) => (font as Map)['family'] == 'Noto Sans SC'),
      isFalse,
    );
    expect(
      assets.listAssets(),
      isNot(contains('assets/fonts/notosanssc-OFL.txt')),
    );
    for (final MapEntry(key: name, value: (file, notice)) in _faces.entries) {
      final path = 'assets/fonts/$file';
      final raw = await rootBundle.load(path);
      expect(raw.getUint32(0), 0x00010000);
      final font = manifest.cast<Map<String, dynamic>>().singleWhere(
        (entry) => entry['family'] == name,
      );
      expect((font['fonts'] as List).single['asset'], path);
      expect(assets.listAssets(), contains('assets/fonts/$notice'));
      expect(
        await rootBundle.loadString('assets/fonts/$notice'),
        contains('SIL OPEN FONT LICENSE'),
      );
    }
  });

  test('Fluent colors and roles are preserved in light and dark', () {
    for (final dark in [false, true]) {
      final expected = FluentThemeData(
        brightness: dark ? Brightness.dark : Brightness.light,
      );
      final current = ModAvdBrand.theme(dark: dark);
      final ramp = current.typography, stock = expected.typography;
      for (final (old, next, weight) in [
        (stock.display, ramp.display, 600.0),
        (stock.titleLarge, ramp.titleLarge, 600.0),
        (stock.title, ramp.title, 600.0),
        (stock.subtitle, ramp.subtitle, 600.0),
        (stock.bodyLarge, ramp.bodyLarge, 450.0),
        (stock.bodyStrong, ramp.bodyStrong, 600.0),
        (stock.body, ramp.body, 450.0),
        (stock.caption, ramp.caption, 400.0),
      ]) {
        expect(next!.fontFamily, ManagerTypography.latin);
        expect(next.fontFamilyFallback, ManagerTypography.fallback);
        expect(next.fontSize, old!.fontSize);
        expect(next.color, old.color);
        expect(next.height, old.height);
        expect(_variableWeight(next), weight);
      }
    }
  });

  testWidgets('Latin and code retain ordered Chinese fallbacks', (t) async {
    const paragraph = TextStyle(
      fontFamily: ManagerTypography.latin,
      fontFamilyFallback: ManagerTypography.fallback,
      color: Colors.black,
      fontSize: 30,
      height: 1.4,
    );
    final mono = ManagerTypography.technical.copyWith(
      color: Colors.black,
      fontSize: 30,
      height: 1.4,
    );
    expect(ManagerTypography.fallback, [
      'Microsoft YaHei UI',
      'Microsoft YaHei',
      'Noto Sans CJK SC',
      'Source Han Sans SC',
      'WenQuanYi Micro Hei',
    ]);
    expect(_width('IIII', paragraph), lessThan(_width('WWWW', paragraph)));
    expect(_width('IIII', mono), closeTo(_width('WWWW', mono), .01));
    final span = _line('AV中文42', paragraph);
    expect(
      span.getBoxesForSelection(
        const TextSelection(baseOffset: 2, extentOffset: 4),
      ),
      isNotEmpty,
    );
    span.dispose();

    final shapes = (await t.runAsync(
      () async => [
        await _shape('AV READY', paragraph),
        await _shape(
          'AV READY',
          paragraph.copyWith(fontWeight: FontWeight.w700),
        ),
      ],
    ))!;
    expect(
      shapes[0].mask,
      isNot(equals(shapes[1].mask)),
      reason: 'A stronger weight must render differently',
    );
  });

  testWidgets('axes retain distinct weights at 100%, 125%, and 150% DPI', (
    t,
  ) async {
    for (final dark in [false, true]) {
      final ramp = ModAvdBrand.theme(dark: dark).typography;
      for (final scale in [1.0, 1.25, 1.5]) {
        final coverage = (await t.runAsync(() async {
          final regular = ramp.body!;
          final strength = ramp.bodyStrong!;
          final old = TextStyle(
            color: regular.color,
            fontSize: regular.fontSize,
            fontFamily: ManagerTypography.latin,
            fontFamilyFallback: ManagerTypography.fallback,
            fontWeight: FontWeight.w400,
          );
          Future<int> ink(String text, TextStyle style) async => (await _shape(
            text,
            style,
            scale: scale,
          )).mask.where((pixel) => pixel == 1).length;
          return (
            emphasis: await ink('Settings 01', strength),
            latin: await ink('Settings 01', regular),
            latinOld: await ink('Settings 01', old),
            log: await ink('连接成功 01', ManagerTypography.technical),
          );
        }))!;
        expect(coverage.emphasis, greaterThan(coverage.latin));
        expect(coverage.latin, greaterThan(coverage.latinOld));
        expect(coverage.log, greaterThan(0));
        debugPrint('Font stroke pixels dark=$dark scale=$scale: $coverage');
      }
    }
  });

  testWidgets('fixture log wraps mixed technical text at 480px and 140%', (
    t,
  ) async {
    final m = MotionPreviewManager(probeFrames: false);
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(480, 712);
    addTearDown(t.view.resetDevicePixelRatio);
    addTearDown(t.view.resetPhysicalSize);
    final dispatcher = t.binding.platformDispatcher;
    dispatcher.textScaleFactorTestValue = 1.4;
    addTearDown(dispatcher.clearTextScaleFactorTestValue);
    await t.pumpWidget(Launcher(manager: m));
    await t.pumpAndSettle();
    final shell = t.state<ShellState>(find.byType(Shell));
    shell.openInstance(0);
    await t.pumpAndSettle();
    final bar = find.byType(FluentSectionTabs);
    expect(
      FluentTheme.of(t.element(bar)).typography.body!.fontFamily,
      ManagerTypography.latin,
    );
    await t.tap(find.byKey(const ValueKey('section-tab-overflow')));
    await t.pumpAndSettle();
    await t.tap(
      find.descendant(of: find.byType(MenuFlyout), matching: find.text('日志')),
    );
    await t.pumpAndSettle();
    final log = find.text('模拟器日志');
    expect(log, findsOneWidget);
    final action = find.text('查看').first;
    await t.ensureVisible(action);
    await t.tap(action);
    await t.pumpAndSettle();
    final content = find.byWidgetPredicate(
      (w) =>
          w is SelectableText &&
          (w.textSpan?.toPlainText().contains('DEV_FIXTURE_') ?? false),
    );
    expect(content, findsOneWidget);
    final widget = t.widget<SelectableText>(content);
    expect(widget.textSpan!.toPlainText(), contains('模拟器就绪'));
    expect(widget.style!.fontFamily, ManagerTypography.mono);
    expect(widget.style!.fontFamilyFallback, ManagerTypography.fallback);
    expect(_variableWeight(widget.style!), 450);
    expect(t.getRect(content).left, greaterThanOrEqualTo(0));
    expect(t.getRect(content).right, lessThanOrEqualTo(480));
    expect(t.getSize(content).height, greaterThan(4 * 13));
    expect(t.takeException(), isNull);
  });
}
