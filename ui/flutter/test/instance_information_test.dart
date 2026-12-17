import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:modavd_fluent/domain/values.dart';
import 'package:modavd_fluent/features/instances/instance_information.dart';
import 'package:modavd_fluent/l10n/generated/app_localizations.dart';
import 'package:modavd_fluent/l10n/generated/app_localizations_en.dart';
import 'package:modavd_fluent/l10n/generated/app_localizations_zh.dart';

void main() {
  test(
    'overview uses stable field identities independent of translated labels',
    () {
      final row = <String, dynamic>{
        'config': {
          'cpu': 4,
          'memory_mb': 2048,
          'width': 900,
          'height': 1600,
          'fps': 60,
        },
        'data_space': {
          'host_bytes': 1024,
          'free_bytes': 300,
          'total_bytes': 200,
        },
      };
      final en = AppLocalizationsEn(), zh = AppLocalizationsZh();
      final english = instanceFacts(row, en), chinese = instanceFacts(row, zh);
      expect(english.keys, orderedEquals(InstanceFact.values));
      expect(chinese.keys, orderedEquals(english.keys));
      expect(english[InstanceFact.processor], en.coreCount(4));
      expect(english[InstanceFact.displaySettings], '900 × 1600 · 60 FPS');
      expect(
        instanceFacts({
          ...row,
          'engine': 'next',
        }, en)[InstanceFact.displaySettings],
        '900 × 1600 · 60 Hz',
      );
      expect(chinese[InstanceFact.processor], zh.coreCount(4));
      expect(english[InstanceFact.dataDisk], en.storageUsed('1.0 KB'));
      expect(
        instanceFacts({
          'config': {'cpu': 'not a number'},
        }, en).keys,
        [InstanceFact.engine],
      );
    },
  );

  testWidgets('copy is only offered for a ready local ADB endpoint', (t) async {
    String? copied;
    final en = AppLocalizationsEn();
    Future<void> render(Json row) => t.pumpWidget(
      FluentApp(
        locale: const Locale('en'),
        localizationsDelegates: const [AppLocalizations.delegate],
        home: InstanceOverview(
          instance: row,
          copyAddress: (address) => copied = address,
        ),
      ),
    );
    for (final address in ['10.0.0.1:5555', '127.0.0.1:0', '127.0.0.1:65536']) {
      await render({'running': true, 'booted': true, 'adb_address': address});
      expect(find.text(en.noConnectionAddress), findsOneWidget);
    }
    await render({'running': true, 'adb_address': '127.0.0.1:5555'});
    expect(find.text(en.startToCopy), findsOneWidget);
    await render({
      'running': true,
      'booted': true,
      'adb_address': '127.0.0.1:5555',
    });
    expect(copied, isNull);
    await t.tap(find.text(en.copyAddress));
    await t.pumpAndSettle();
    expect(copied, '127.0.0.1:5555');
  });
}
