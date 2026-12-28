import 'dart:async';

import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:modavd_fluent/brand.dart';
import 'package:modavd_fluent/domain/layer_fps.dart';
import 'package:modavd_fluent/domain/manager_problem.dart';
import 'package:modavd_fluent/domain/values.dart';
import 'package:modavd_fluent/features/instances/layer_readout.dart';
import 'package:modavd_fluent/l10n/generated/app_localizations.dart';

const valid = <String, dynamic>{
  'display_hz': 144,
  'render_hz': 144,
  'sf_period_hz': 144.000009,
  'presented': 179,
  'seconds': 3,
  'present_fps': 179 / 3,
  'fps_low': 59.3,
  'fps_high': 60.1,
  'intervals': 178,
  'p95_ms': 21.101,
};
const button = ValueKey('sample-layer-fps');

Future<void> showReadout(
  WidgetTester tester,
  Future<Json> Function() read, {
  String locale = 'zh',
  bool dark = false,
  double width = 360,
  double scale = 1,
  Key key = const ValueKey('first'),
}) async {
  await tester.pumpWidget(
    FluentApp(
      locale: Locale(locale),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: [
        ...AppLocalizations.localizationsDelegates,
        FluentLocalizations.delegate,
      ],
      theme: ModAvdBrand.theme(dark: dark),
      home: Builder(
        builder: (context) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(scale)),
          child: SingleChildScrollView(
            child: Align(
              alignment: Alignment.topLeft,
              child: SizedBox(
                width: width,
                child: LayerReadout(key: key, read: read),
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  test('rates, clock and count must agree', () {
    final r = LayerSample.parse(valid);
    expect(r.fps, closeTo(59.667, 0.001));
    expect(r.display, 144);
    expect(r.render, 144);
    expect(r.p95, 21.101);
    for (final key in valid.keys) {
      expect(
        () => LayerSample.parse({...valid}..remove(key)),
        throwsFormatException,
      );
      for (final bad in [
        null,
        0,
        -1,
        '144',
        true,
        double.nan,
        double.infinity,
      ]) {
        expect(
          () => LayerSample.parse({...valid, key: bad}),
          throwsFormatException,
        );
      }
    }
    for (final changed in [
      {'presented': 181},
      {'seconds': 2},
      {'seconds': 7},
      {'present_fps': 144},
      {'fps_low': 61},
      {'fps_high': 58},
      {'intervals': 177},
      {'intervals': 178.0},
      {'display_hz': 30},
      {'sf_period_hz': 610},
      {'render_hz': 1000},
      {'p95_ms': 999999},
    ]) {
      expect(
        () => LayerSample.parse({...valid, ...changed}),
        throwsFormatException,
      );
    }
  });

  testWidgets(
    'explicit one-shot read separates layer FPS from virtual screen',
    (tester) async {
      final pending = Completer<Json>();
      var calls = 0;
      await showReadout(tester, () {
        calls++;
        return pending.future;
      });
      expect(calls, 0);
      await tester.tap(find.byKey(button));
      await tester.pump();
      expect(find.text('正在测量…'), findsOneWidget);
      expect(tester.widget<Button>(find.byKey(button)).onPressed, isNull);
      expect(calls, 1);
      pending.complete(valid);
      await tester.pumpAndSettle();
      expect(find.text('本次呈现 59.7 FPS'), findsOneWidget);
      expect(find.text('虚拟屏幕 144 Hz · 系统渲染 144 Hz'), findsOneWidget);
      expect(find.text('179 帧 · 3.00 秒 · 帧间隔 P95 21.10 ms'), findsOneWidget);
      await tester.pump(const Duration(seconds: 20));
      expect(calls, 1);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'retry immediately removes the old observation, errors remain private',
    (tester) async {
      final pending = Completer<Json>();
      var calls = 0;
      await showReadout(
        tester,
        () async => ++calls == 1 ? valid : pending.future,
        locale: 'en',
        dark: true,
        width: 180,
        scale: 1.5,
      );
      await tester.tap(find.byKey(button));
      await tester.pumpAndSettle();
      expect(find.text('Presented at 59.7 FPS'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.tap(find.byKey(button));
      await tester.pump();
      expect(find.textContaining('59.7'), findsNothing);
      pending.completeError(StateError('private-guest-data'));
      await tester.pumpAndSettle();
      expect(find.textContaining('private-guest-data'), findsNothing);
      expect(
        find.textContaining('Could not read layer timing data'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('only a missing sample suggests full screen', (tester) async {
    await showReadout(
      tester,
      () async => throw Problem.remote(
        'private-guest-data',
        422,
        code: 'precheck_failed',
        details: {},
      ),
    );
    await tester.tap(find.byKey(button));
    await tester.pumpAndSettle();
    expect(find.textContaining('未取得连续'), findsOneWidget);
    expect(find.textContaining('private-guest-data'), findsNothing);
  });

  testWidgets('an old response cannot update a different instance', (
    tester,
  ) async {
    final pending = Completer<Json>();
    await showReadout(tester, () => pending.future);
    await tester.tap(find.byKey(button));
    await tester.pump();
    await showReadout(tester, () async => {}, key: const ValueKey('new'));
    pending.complete(valid);
    await tester.pumpAndSettle();
    expect(find.textContaining('59.7'), findsNothing);
    await tester.tap(find.byKey(button));
    await tester.pumpAndSettle();
    expect(find.textContaining('无法读取图层帧率数据'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
