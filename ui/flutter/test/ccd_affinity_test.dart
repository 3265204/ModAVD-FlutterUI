import 'package:flutter_test/flutter_test.dart';
import 'package:modavd_fluent/domain/ccd_affinity.dart';
import 'package:modavd_fluent/domain/instance_target.dart';
import 'package:modavd_fluent/features/instances/ccd_panel.dart';
import 'package:modavd_fluent/l10n/generated/app_localizations_en.dart';

void main() {
  const group = {'id': 0, 'cores': 4, 'logical': 8, 'cpus': '0-7'};
  test(
    'single CCD ignores old servers, malformed choices and broken groups',
    () {
      expect(CCDSetting.read({}), isNull);
      for (final mode in [null, 0, '00', '64', 'off ', '-1', '0-7', 'other']) {
        expect(CCDSetting.read({'ccd_affinity': mode}), isNull);
      }
      for (final groups in [
        [group],
        [group, group],
        [
          group,
          {...group, 'id': 1, 'logical': 3},
        ],
        [
          group,
          {...group, 'id': 1},
          null,
        ],
      ]) {
        expect(
          CCDSetting.read({'ccd_affinity': 'auto', 'ccd_groups': groups}),
          isNull,
        );
      }
    },
  );

  test('single CCD keeps a stale value visible for reset', () {
    final stale = CCDSetting.read({'ccd_affinity': '12', 'ccd_groups': []})!;
    final strings = AppLocalizationsEn();
    expect(ccdChoices(strings, stale, stale.mode), {
      'auto': strings.ccdDefault,
      '12': strings.unavailableSelection('12'),
    });
  });

  test('single CCD needs a verified worker count and a matching group', () {
    const status = {'mode': '0', 'active': 0, 'workers': 6};
    expect(verifiedCCD(status), (group: 0, workers: 6));
    expect(verifiedCCD({...status, 'mode': 'balanced'}), (
      group: 0,
      workers: 6,
    ));
    for (final change in [
      {'mode': '1'},
      {'mode': 'off'},
      {'active': null},
      {'exceeds_capacity': true},
      {'workers': 0},
      {'workers': 65},
    ]) {
      expect(verifiedCCD({...status, ...change}), isNull);
    }
  });

  test('a concurrent single CCD edit only conflicts with the same setting', () {
    const old = {
      'config': {'ccd_affinity': 'auto'},
    };
    const updated = {
      'config': {'ccd_affinity': 'off'},
    };
    expect(settingsConflict(old, updated, ['ccd_affinity']), isTrue);
    expect(settingsConflict(old, updated, ['cpu']), isFalse);
  });
}
