import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:modavd_fluent/domain/engine_resources.dart';
import 'package:modavd_fluent/domain/instance_state.dart';
import 'package:modavd_fluent/domain/instance_target.dart';
import 'package:modavd_fluent/l10n/generated/app_localizations.dart';
import 'package:modavd_fluent/l10n/generated/app_localizations_en.dart';
import 'package:modavd_fluent/performance.dart';
import 'package:modavd_fluent/presentation/manager_form.dart';

void main() {
  final strings = AppLocalizationsEn();

  testWidgets('memory switch shows only when supported and can turn off', (
    tester,
  ) async {
    final limits = EngineResources.read({}, 'next');
    var saved = true;
    Widget form(bool supported) => FluentApp(
      localizationsDelegates: [
        ...AppLocalizations.localizationsDelegates,
        FluentLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      locale: const Locale('en'),
      home: StatefulBuilder(
        builder: (context, setState) => PerformancePicker(
          mode: PerformanceMode.recommended,
          selected: performancePreset(limits, false),
          limits: limits,
          onMode: (_) {},
          onTune: (_) {},
          smartMemory: supported ? saved : null,
          onSmartMemory: (value) => setState(() => saved = value),
        ),
      ),
    );
    final toggle = find.byKey(const ValueKey('smart-memory-optimization'));
    await tester.pumpWidget(form(false));
    expect(toggle, findsNothing);
    await tester.pumpWidget(form(true));
    expect(tester.widget<ToggleSwitch>(toggle).checked, isTrue);
    expect(find.text(strings.smartMemoryOptimizationHint), findsOneWidget);
    await tester.tap(toggle);
    await tester.pumpAndSettle();
    expect(tester.widget<ToggleSwitch>(toggle).checked, isFalse);
  });

  test(
    'smart memory requires the Next instance capability and defaults off',
    () {
      const next = {
        'engine': 'next',
        'engine_caps': {'smart_memory_optimization': true},
      };
      const enabled = {
        ...next,
        'config': {'smart_memory_optimization': true},
      };
      expect(smartMemorySetting({'engine': 'next'}), isNull);
      expect(smartMemorySetting({...enabled, 'engine': 'classic'}), isNull);
      expect(smartMemorySetting(next), isFalse);
      expect(smartMemorySetting(enabled), isTrue);
      expect(
        settingsConflict(next, enabled, ['smart_memory_optimization']),
        isTrue,
      );
      expect(
        settingsConflict(
          enabled,
          {'engine': 'next'},
          ['smart_memory_optimization'],
        ),
        isTrue,
      );
      expect(settingsConflict(next, enabled, ['title']), isFalse);
    },
  );
  test(
    'conditional upload fields are checked again at submission, not from a previous frame',
    () {
      final draft = ManagerForm('Source', [
        const Field('source', 'Source', initial: 'auto'),
        Field(
          'mirror_urls',
          'URLs',
          required: true,
          visibleWhen: (selection) => selection['source'] == 'custom',
        ),
      ], disclosureDuration: () => Duration.zero);
      addTearDown(draft.dispose);
      expect(draft.dirty, isFalse);
      draft.editors['source']!.text = 'custom';
      expect(draft.collect(strings).error, strings.fieldRequired('URLs'));
      draft.editors['mirror_urls']!.text = '  https://example.invalid/  ';
      expect(draft.collect(strings).values, {
        'source': 'custom',
        'mirror_urls': 'https://example.invalid/',
      });
      draft.editors['source']!.text = 'auto';
      expect(draft.collect(strings).values, {'source': 'auto'});
    },
  );

  test(
    'partial save preserves typed false and explicit clears; unchanged settings are omitted',
    () {
      final draft = ManagerForm(
        'Config',
        const [
          Field('enabled', 'Enabled', initial: true),
          Field('title', 'Title', initial: 'Test'),
          Field('dpi', 'DPI', initial: 320, number: true),
          Field('cpu', 'CPU', initial: 6, number: true),
        ],
        changes: true,
        disclosureDuration: () => Duration.zero,
      );
      addTearDown(draft.dispose);
      expect(draft.collect(strings).values, isEmpty);
      draft.editors['enabled']!.text = 'false';
      draft.editors['title']!.text = '';
      draft.editors['dpi']!.text = 'invalid';
      expect(draft.collect(strings).error, strings.fieldInteger('DPI'));
      draft.editors['dpi']!.text = '240';
      expect(draft.dirty, isTrue);
      expect(draft.collect(strings).values, {
        'title': '',
        'enabled': false,
        'dpi': 240,
      });
    },
  );

  test(
    'performance presets obey the active engine, including nonstandard available RAM',
    () {
      final ram = EngineResources.read({
        'root': {
          'engines': [
            {
              'kind': 'next',
              'memory_choices': [8192, 4096],
              'default_memory_mb': 8192,
            },
          ],
        },
      }, 'next');
      expect(performancePreset(ram, true), (cpu: 2, ram: 4096, fps: 30));
      expect(performancePreset(ram, false), (cpu: 6, ram: 8192, fps: 60));
    },
  );
  test('advanced CPU range follows the selected engine and host limit', () {
    EngineResources limits(String engine, int max) => EngineResources.read(
      {},
      engine,
      instance: {
        'engine_caps': {
          'min_cpu': 1,
          'max_cpu': max,
          'default_cpu': 6,
          'cpu_choices': [1, 2, 4, 6, 8, 16, 24, 32],
        },
      },
    );
    expect(EngineResources.read({}, 'next').hasExtendedCpu, isFalse);
    expect(limits('classic', 32).hasExtendedCpu, isFalse);
    expect(limits('next', 6).hasExtendedCpu, isFalse);
    for (final max in [7, 11, 16, 32]) {
      final next = limits('next', max);
      expect(next.hasExtendedCpu, isTrue);
      expect(next.standardCpu!.choices, [1, 2, 3, 4, 5, 6]);
      expect(next.standardCpu!.accepts(7), isFalse);
      expect(next.cpu.choices.every((n) => n <= max), isTrue);
      expect(next.cpu.accepts(max), isTrue);
      expect(next.cpu.accepts(max + 1), isFalse);
      expect(performancePreset(next, false).cpu, 6);
      expect(performancePreset(next, true).cpu, 2);
    }
  });

  test(
    'custom resource ranges are opt-in, engine-specific and independent of presets',
    () {
      final legacy = EngineResources.read({}, 'classic');
      expect(legacy.cpu.accepts(1), isFalse);
      expect(legacy.memory.accepts(4097), isFalse);
      expect(legacy.fps.accepts(200), isFalse);
      expect(EngineResources.read({}, 'next').customizable, isFalse);
      expect(EngineResources.read({}, 'next').fps.choices, [15, 30, 60]);
      final authoritative = EngineResources.read(
        {
          'engines': [
            {
              'kind': 'next',
              'fps_choices': [500, 60, 120, 60],
            },
          ],
        },
        'next',
        instance: {
          'engine_caps': {'min_fps': 1, 'max_fps': 1000},
        },
      );
      expect(authoritative.fps.ranged, isFalse);
      expect(authoritative.fps.choices, [60, 120, 500]);
      expect(authoritative.fps.accepts(90), isFalse);
      expect(
        EngineResources.read(
          {},
          'classic',
          instance: {
            'engine_caps': {
              'min_fps': 1,
              'max_fps': 240,
              'min_cpu': 1,
              'max_cpu': 6,
            },
          },
        ).customizable,
        isFalse,
      );
      final next = EngineResources.read({
        'root': {
          'engines': [
            {
              'kind': 'next',
              'min_cpu': 1,
              'max_cpu': 6,
              'default_cpu': 3,
              'min_memory_mb': 1024,
              'max_memory_mb': 6144,
              'default_memory_mb': 1536,
              'memory_choices': [2048, 4096, 8192],
              'min_fps': 1,
              'max_fps': 240,
              'default_fps': 90,
            },
          ],
        },
      }, 'next');
      expect(next.fps.ranged, isFalse);
      expect(next.fps.choices, [
        15,
        30,
        60,
        75,
        90,
        100,
        120,
        144,
        165,
        180,
        200,
        240,
      ]);
      expect(next.fps.accepts(237), isFalse);
      expect(
        performanceError(
          strings,
          next,
          (cpu: 1, ram: 1024, fps: 237),
          original: (cpu: 2, ram: 1024, fps: 237),
        ),
        isNull,
      );
      expect(next.memory.choices, [2048, 4096]);
      expect(next.memory.valueAt(next.memory.indexOf(1537)), 1537);
      expect(performancePreset(next, false), (cpu: 3, ram: 1536, fps: 90));
      expect(
        performanceError(strings, next, (cpu: 1, ram: 1024, fps: 200)),
        isNull,
      );
      expect(
        performanceError(strings, next, (cpu: 1, ram: 1024, fps: 241)),
        isNotNull,
      );
      expect(
        performanceError(strings, next, (cpu: 7, ram: 1024, fps: 240)),
        isNotNull,
      );
    },
  );
}
