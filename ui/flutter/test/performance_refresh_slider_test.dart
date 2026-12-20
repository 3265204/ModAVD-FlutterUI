import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, TargetPlatform;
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
  VoidCallback fpsSelected,
) async {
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
          builder: (context, update) => PerformancePicker(
            mode: PerformanceMode.custom,
            selected: tune,
            limits: testLimits,
            onMode: (_) {},
            onFpsSelected: fpsSelected,
            onTune: (value) => update(() {
              tune = value;
              changed(tune);
            }),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Finder refreshTrack() =>
    find.descendant(of: find.byKey(refresh), matching: find.byType(Slider));

void main() {
  testWidgets(
    'only Linux Next high refresh targets sync at boot',
    (tester) async {
      final hint = find.text('Syncs to Android at startup');
      await pumpPicker(tester, 60, (_) {}, () {});
      expect(hint, findsNothing);
      await pumpPicker(tester, 144, (_) {}, () {});
      expect(
        hint,
        defaultTargetPlatform == TargetPlatform.linux
            ? findsOneWidget
            : findsNothing,
      );
    },
    variant: TargetPlatformVariant(<TargetPlatform>{
      TargetPlatform.linux,
      TargetPlatform.windows,
    }),
  );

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
