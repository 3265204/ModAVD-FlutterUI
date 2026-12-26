import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:modavd_fluent/brand.dart';
import 'package:modavd_fluent/domain/engine_resources.dart';
import 'package:modavd_fluent/l10n/generated/app_localizations.dart';
import 'package:modavd_fluent/performance.dart';

const refresh = ValueKey('performance-fps-preset');
const choices = [15, 30, 60, 120, 144, 240, 360, 480, 500];
final testLimits = EngineResources.read({
  'root': {
    'engines': [
      {
        'kind': 'next',
        'min_cpu': 1,
        'max_cpu': 6,
        'min_memory_mb': 1024,
        'max_memory_mb': 6144,
        'memory_choices': [1024, 1536, 2048, 3072, 4096, 6144],
        'fps_choices': choices,
      },
    ],
  },
}, 'next');

Future<void> pumpPicker(
  WidgetTester tester,
  int saved,
  ValueChanged<PerformancePlan> changed,
  VoidCallback fpsSelected, {
  int? unity,
  ValueChanged<int>? onUnity,
}) async {
  PerformancePlan tune = (cpu: 2, ram: 3072, fps: saved);
  await tester.pumpWidget(
    FluentApp(
      localizationsDelegates: [
        ...AppLocalizations.localizationsDelegates,
        FluentLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      locale: const Locale('en'),
      theme: ModAvdBrand.theme(dark: true),
      home: SingleChildScrollView(
        child: StatefulBuilder(
          builder: (context, update) {
            final picker = PerformancePicker(
              mode: PerformanceMode.custom,
              selected: tune,
              limits: testLimits,
              onMode: (_) {},
              onFpsSelected: fpsSelected,
              unityRefresh: unity,
              onUnityRefresh: (value) => update(() {
                unity = value;
                onUnity?.call(value);
              }),
              onTune: (value) => update(() {
                tune = value;
                changed(tune);
              }),
            );
            return Column(
              children: [
                picker,
                if (picker.hasAdvancedSettings) picker.advancedSettings,
              ],
            );
          },
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Finder refreshTrack() =>
    find.descendant(of: find.byKey(refresh), matching: find.byType(Slider));

void main() {
  testWidgets('Unity mode is only available when the image supports it', (
    tester,
  ) async {
    const key = ValueKey('unity-refresh-mode');
    final modes = <int>[];
    final rates = <int>[];
    await pumpPicker(tester, 144, (plan) => rates.add(plan.fps), () {});
    expect(find.byKey(key), findsNothing);
    await pumpPicker(
      tester,
      144,
      (plan) => rates.add(plan.fps),
      () {},
      unity: 1,
      onUnity: modes.add,
    );
    expect(find.byKey(key), findsOneWidget);
    await tester.ensureVisible(find.byKey(key));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(key));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Compare automatically').last);
    await tester.pumpAndSettle();
    expect(modes, [2]);
    expect(find.textContaining('Restore the original policy'), findsOneWidget);
    await tester.tap(find.byKey(key));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Off').last);
    await tester.pumpAndSettle();
    expect(modes, [2, 0]);
    expect(rates, isEmpty);
    expect(find.text('144 Hz'), findsOneWidget);
  });

  testWidgets(
    'refresh wheel keeps saved non-preset until a detent is changed',
    (tester) async {
      final changes = <int>[];
      var commits = 0;
      await pumpPicker(
        tester,
        237,
        (plan) => changes.add(plan.fps),
        () => commits++,
      );
      expect(find.text('237 Hz'), findsOneWidget);
      expect(changes, isEmpty);
      final track = refreshTrack();
      final rect = tester.getRect(track);
      final thumb = Offset(
        rect.left + 10 + (rect.width - 20) * (5 / 8),
        rect.center.dy,
      );
      await tester.tapAt(thumb);
      await tester.pumpAndSettle();
      expect(find.text('237 Hz'), findsOneWidget);
      expect(commits, 0);
      final drag = await tester.startGesture(thumb);
      await drag.moveTo(Offset(rect.right - 2, rect.center.dy));
      await tester.pump();
      expect(find.text('500 Hz'), findsWidgets);
      expect(changes, isEmpty);
      await drag.up();
      await tester.pumpAndSettle();
      expect(changes, [500]);
      expect(commits, 1);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('keyboard moves through exactly one advertised Hz detent', (
    tester,
  ) async {
    final changes = <int>[];
    await pumpPicker(tester, 15, (plan) => changes.add(plan.fps), () {});
    final slider = tester.widget<Slider>(refreshTrack());
    expect(slider.divisions, choices.length - 1);
    final rect = tester.getRect(refreshTrack());
    await tester.tapAt(Offset(rect.left + 4, rect.center.dy));
    await tester.pumpAndSettle();
    expect(changes, isEmpty);
    for (final next in <int>[30, 60, 120, 144, 240, 360, 480, 500]) {
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pumpAndSettle();
      expect(changes.last, next);
    }
    expect(changes, choices.skip(1));
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await tester.pumpAndSettle();
    expect(changes.last, 480);
  });
}
