import 'package:flutter_test/flutter_test.dart';
import 'package:modavd_fluent/domain/engine_memory.dart';
import 'package:modavd_fluent/l10n/generated/app_localizations_en.dart';
import 'package:modavd_fluent/performance.dart';
import 'package:modavd_fluent/presentation/manager_form.dart';

void main() {
  final strings = AppLocalizationsEn();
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
      final ram = EngineMemory.read({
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
}
