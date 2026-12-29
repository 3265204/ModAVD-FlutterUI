import 'dart:async';

import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:modavd_fluent/brand.dart';
import 'package:modavd_fluent/domain/frame_diagnosis.dart';
import 'package:modavd_fluent/domain/ccd_affinity.dart';
import 'package:modavd_fluent/domain/values.dart';
import 'package:modavd_fluent/features/instances/unity_readout.dart';
import 'package:modavd_fluent/l10n/generated/app_localizations.dart';

Json sample(int fps, {int render = 144}) => {
  'panel_mhz': 144000,
  'render_min_mhz': render * 1000,
  'render_max_mhz': render * 1000,
  'thermal': 0,
  'power_save': false,
  'lower_peak': false,
  'host': {'state': 'open', 'min_per_mille': 1000},
  'guest': {'state': 'open', 'min_per_mille': 1000, 'virtual': true},
  'host_thermal': 'unknown',
  'window_ms': 30000,
  'present_mfps': fps * 1000,
  'p95_us': 21000,
  'over_100ms': 0,
  'over_25_to_100ms': 0,
  'over_50ms': 0,
  'kept_intervals': fps * 30 - 1,
  'kept_ns': 30000000000 - (1000000000 / fps).round(),
  'plateau_fps': fps,
};

Future<void> pumpProbe(
  WidgetTester tester,
  UnityReadout child, {
  String lang = 'en',
  double width = 330,
}) async {
  await tester.pumpWidget(
    FluentApp(
      localizationsDelegates: [
        ...AppLocalizations.localizationsDelegates,
        FluentLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      locale: Locale(lang),
      theme: ModAvdBrand.theme(dark: true),
      home: SingleChildScrollView(
        child: Align(
          alignment: Alignment.topLeft,
          child: SizedBox(width: width, child: child),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  const diagnostic = ValueKey('diagnose-frames');
  const follow = ValueKey('stage-follow-display');
  const adjust = ValueKey('stage-cadence');

  test(
    'separates target, Android, stable application cadence and timeouts',
    () {
      final d = FrameDiagnosis.read(sample(60));
      expect(d.cause(144), FrameCause.plateau);
      expect(d.cause(60), FrameCause.nearTarget);
      expect(d.canFollow(144), isFalse);
      expect(d.below(144), isTrue);
      expect(d.below(60), isFalse);
      expect(d.cadenceOption(144), isNull);
      expect(d.cadenceOption(60), 120);
      final low = FrameDiagnosis.read(sample(48, render: 48));
      expect(low.cause(144), FrameCause.android);
      expect(low.canFollow(144), isTrue);
      expect(low.cadenceOption(48), isNull);
      final variable = FrameDiagnosis.read(
        sample(60)..['render_min_mhz'] = 48000,
      );
      expect(variable.cause(144), FrameCause.changing);
      expect(variable.canFollow(144), isFalse);
      final slow = FrameDiagnosis.read(sample(60, render: 120));
      expect(slow.canFollow(144), isFalse);
      expect(slow.cause(144), FrameCause.plateau);
    },
  );

  test('strict reference boundary is evaluated before rounding', () {
    for (final entry in {60: 48, 80: 64, 90: 72, 120: 96, 144: 116}.entries) {
      final n = entry.value;
      final row = sample(n)
        ..['kept_intervals'] = n * 30
        ..['present_mfps'] = n * 1000 + 33
        ..['kept_ns'] = 30000000000;
      final result = FrameDiagnosis.read(row);
      expect(result.boundary(entry.key), n);
      expect(result.below(entry.key), isFalse);
      row['kept_ns'] = 30000000001;
      expect(FrameDiagnosis.read(row).below(entry.key), isTrue);
    }
  });

  test('100 MHz lower instantaneous clocks never enter the limit decision', () {
    final d = FrameDiagnosis.read(sample(60)..['instant_mhz'] = 100);
    expect(d.guest.state, PolicyLimit.open);
    expect(d.cause(144), FrameCause.plateau);
    expect(d.hostThermal, 'unknown');
  });

  test('thermal, manual, incomplete and power states suppress adjustment', () {
    for (final row in [
      (sample(48, render: 48)..['thermal'] = 2, FrameCause.heat),
      (sample(48, render: 48)..['host_thermal'] = 'observed', FrameCause.heat),
      (sample(48, render: 48)..['lower_peak'] = true, FrameCause.preference),
      (sample(48, render: 48)..['power_save'] = true, FrameCause.power),
      (
        sample(48, render: 48)
          ..['guest'] = {'state': 'limited', 'min_per_mille': 800},
        FrameCause.policy,
      ),
      (
        sample(48, render: 48)
          ..['host'] = {'state': 'transient', 'min_per_mille': 600},
        FrameCause.varying,
      ),
      (sample(60)..remove('guest'), FrameCause.unknown),
      (
        sample(60)
          ..remove('render_min_mhz')
          ..remove('render_max_mhz'),
        FrameCause.unknown,
      ),
    ]) {
      final d = FrameDiagnosis.read(row.$1);
      expect(d.cause(144), row.$2);
      expect(d.canFollow(144), isFalse);
      expect(d.cadenceOption(144), isNull);
    }
    final mild = FrameDiagnosis.read(sample(48, render: 48)..['thermal'] = 1);
    expect(mild.canFollow(144), isFalse);
  });

  test('clock samples and ready wait stay independent of policy limits', () {
    final activity = <String, dynamic>{
      'busy_samples': 64,
      'busy_p10_mhz': 3100,
      'busy_median_mhz': 5350,
      'wait_per_mille': 140,
      'major_faults': 24,
    };
    final row = sample(60)..['host_activity'] = activity;
    final r = FrameDiagnosis.read(row);
    expect(r.cause(144), FrameCause.waiting);
    expect(r.guest.virtual, isTrue);
    expect(r.activity.low, 3100);
    expect(r.activity.faults, 24);
    expect(r.cadenceOption(60), isNull);
    activity['wait_per_mille'] = 5;
    expect(FrameDiagnosis.read(row).cause(144), FrameCause.plateau);
    activity.remove('busy_p10_mhz');
    expect(() => FrameDiagnosis.read(row), throwsFormatException);
  });

  test(
    'partial policy evidence and conflicting render rates suppress drafts',
    () {
      final partial = FrameDiagnosis.read(
        sample(48, render: 48)..['policy_incomplete'] = true,
      );
      expect(partial.cause(144), FrameCause.unknown);
      expect(partial.canFollow(144), isFalse);
      final capped = FrameDiagnosis.read(
        sample(60)..['policy_incomplete'] = true,
      );
      expect(capped.cadenceOption(60), isNull);
      final conflict = FrameDiagnosis.read(sample(97, render: 48));
      expect(conflict.cause(144), FrameCause.conflict);
      expect(conflict.canFollow(144), isFalse);
    },
  );

  test('retains pauses even when reference passes', () {
    final d = FrameDiagnosis.read(
      sample(120)
        ..['over_100ms'] = 2
        ..['over_50ms'] = 2
        ..['kept_intervals'] = 3597
        ..['kept_ns'] = 25000000000,
    );
    expect(d.below(144), isFalse);
    expect(d.cause(144), FrameCause.stalled);
    final empty = FrameDiagnosis.read(
      sample(10)
        ..remove('plateau_fps')
        ..['over_50ms'] = 299
        ..['kept_ns'] = 0
        ..['kept_intervals'] = 0,
    );
    expect(empty.below(144), isNull);
    expect(empty.cause(144), FrameCause.unknown);
  });

  test('rejects inconsistent and truncated results', () {
    for (final row in [
      sample(60)..remove('panel_mhz'),
      sample(60)..['window_ms'] = 29999,
      sample(60)..['render_min_mhz'] = 158000,
      sample(60)..['kept_intervals'] = 0,
      sample(60)..['kept_ns'] = 0,
      sample(60)..['present_mfps'] = 144000,
      sample(60)..['over_100ms'] = 4,
      sample(60)..['over_25_to_100ms'] = 5000,
    ]) {
      expect(() => FrameDiagnosis.read(row), throwsFormatException);
    }
    expect(() => FrameDiagnosis.read(sample(60)).below(145), throwsRangeError);
  });

  testWidgets('expanded CPU displays the running count and CCD overflow', (
    t,
  ) async {
    await pumpProbe(
      t,
      UnityReadout(
        read: () async => {
          'phase': 'FIXED',
          'held': false,
          'panel_mhz': 165000,
          'online_cpus': 32,
          'ccd': {'mode': 'auto', 'exceeds_capacity': true},
        },
      ),
      lang: 'zh',
      width: 255,
    );
    await t.tap(find.byKey(const ValueKey('read-unity-fps')));
    await t.pumpAndSettle();
    expect(find.textContaining('Android 当前在线 32 核'), findsOneWidget);
    expect(find.textContaining('运行核数超过单组容量'), findsOneWidget);
    expect(find.textContaining('已绑定 CCD'), findsNothing);
    expect(t.takeException(), isNull);
  });

  test('CCD status and topology reject missing or inconsistent data', () {
    const g = {'id': 1, 'cores': 8, 'cpus': '8-15,24-31'};
    expect(CCDSetting.read({}), isNull);
    expect(
      CCDSetting.read({
        'ccd_affinity': 'off',
        'ccd_groups': [g, g],
      }),
      isNull,
    );
    expect(CCDSetting.read({'ccd_affinity': '1'})!.groups, isEmpty);
    expect(verifiedCCD({'mode': 'auto', 'active': 0, 'workers': 4}), (
      group: 0,
      workers: 4,
    ));
    expect(verifiedCCD({'mode': '0', 'active': 1, 'workers': 4}), isNull);
    expect(verifiedCCD({'mode': 'auto', 'workers': 4}), isNull);
    expect(verifiedCCD({'mode': 'auto', 'active': 1, 'workers': 0}), isNull);
  });

  for (final active in [true, false]) {
    testWidgets('CCD readback uses the active thread mask $active', (t) async {
      await pumpProbe(
        t,
        UnityReadout(
          read: () async => {
            'phase': 'FIXED',
            'panel_mhz': 144000,
            'task_mfps': 61000,
            'held': true,
            'ccd': {
              'mode': 'auto',
              if (active) 'active': 0,
              if (active) 'workers': 4,
            },
          },
        ),
        lang: 'zh',
        width: 255,
      );
      await t.tap(find.byKey(const ValueKey('read-unity-fps')));
      await t.pumpAndSettle();
      expect(
        find.textContaining(active ? '已绑定 CCD 0 · 4 个虚拟核线程' : '单 CCD 绑定未确认'),
        findsOneWidget,
      );
      expect(t.takeException(), isNull);
    });
  }

  testWidgets(
    'runtime readback distinguishes instructions from the private cap',
    (t) async {
      await pumpProbe(
        t,
        UnityReadout(
          read: () async => {
            'phase': 'FIXED',
            'panel_mhz': 144000,
            'task_mfps': 61000,
            'held': true,
            'cpu_extensions_verified': true,
            'swap_guard_verified': false,
          },
        ),
        lang: 'zh',
        width: 255,
      );
      await t.tap(find.byKey(const ValueKey('read-unity-fps')));
      await t.pumpAndSettle();
      expect(find.textContaining('CPU 扩展已确认'), findsOneWidget);
      expect(find.textContaining('1 GiB 交换上限未确认'), findsOneWidget);
      expect(t.takeException(), isNull);
    },
  );

  testWidgets(
    'only offers system action on positive evidence and waits for click',
    (t) async {
      int reads = 0, writes = 0;
      final widget = UnityReadout(
        read: () async => {},
        diagnose: (_) async {
          reads++;
          return sample(48, render: 48);
        },
        follow: () => writes++,
      );
      await pumpProbe(t, widget, lang: 'zh', width: 250);
      expect(reads, 0);
      await t.tap(find.byKey(diagnostic));
      await t.pumpAndSettle();
      expect(reads, 1);
      expect(writes, 0);
      expect(find.textContaining('48.00 FPS'), findsWidgets);
      expect(find.byKey(follow), findsOneWidget);
      expect(find.byKey(adjust), findsNothing);
      await t.ensureVisible(find.byKey(follow));
      await t.pumpAndSettle();
      await t.tap(find.byKey(follow));
      await t.pumpAndSettle();
      expect(writes, 1);
      expect(find.textContaining('已填入本页'), findsOneWidget);
      expect(t.takeException(), isNull);
    },
  );

  testWidgets(
    'only explicit source target enables divisor option without another capture',
    (t) async {
      int reads = 0;
      final changes = <int>[];
      await pumpProbe(
        t,
        UnityReadout(
          read: () async => {},
          diagnose: (_) async {
            reads++;
            return sample(60);
          },
          follow: () => fail('wrong branch'),
          tune: changes.add,
          acceptsRate: (n) => n == 120,
        ),
        width: 300,
      );
      await t.tap(find.byKey(diagnostic));
      await t.pumpAndSettle();
      expect(find.byKey(follow), findsNothing);
      expect(find.byKey(adjust), findsNothing);
      expect(find.textContaining('116 FPS'), findsOneWidget);
      final edit = find.byKey(const ValueKey('frame-reference-fps'));
      await t.ensureVisible(edit);
      await t.pumpAndSettle();
      final input = find.descendant(
        of: edit,
        matching: find.byType(EditableText),
      );
      await t.enterText(input, '60');
      await t.testTextInput.receiveAction(TextInputAction.done);
      await t.pumpAndSettle();
      expect(reads, 1);
      expect(changes, isEmpty);
      expect(find.textContaining('48 FPS'), findsOneWidget);
      await t.ensureVisible(find.byKey(adjust));
      await t.pumpAndSettle();
      await t.tap(find.byKey(adjust));
      await t.pumpAndSettle();
      expect(changes, [120]);
      expect(t.widget<NumberBox<int>>(edit).onChanged, isNull);
      expect(t.takeException(), isNull);
    },
  );

  testWidgets(
    'cancel and dispose ignore stale results and notify the backend',
    (t) async {
      final jobs = <Completer<Json>>[];
      int canceled = 0;
      await pumpProbe(
        t,
        UnityReadout(
          read: () async => {},
          diagnose: (abort) {
            unawaited(
              abort.then((_) {
                canceled++;
              }),
            );
            jobs.add(Completer<Json>());
            return jobs.last.future;
          },
        ),
      );
      await t.tap(find.byKey(diagnostic));
      await t.pumpAndSettle();
      expect(jobs, hasLength(1));
      await t.tap(find.byKey(diagnostic));
      await t.pumpAndSettle();
      expect(canceled, 1);
      await t.tap(find.byKey(diagnostic));
      await t.pumpAndSettle();
      jobs.first.complete(sample(60));
      await t.pumpAndSettle();
      expect(find.textContaining('60.00 FPS'), findsNothing);
      await t.pumpWidget(const SizedBox.shrink());
      await t.pump();
      expect(canceled, 2);
      jobs.last.complete(sample(144));
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
    },
  );
}
