import 'dart:convert';
import 'dart:io';

import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:modavd_fluent/features/licenses/manager_licenses.dart';
import 'package:modavd_fluent/main.dart';

import '../tool/motion_preview.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  // A registered plugin/engine notice must still appear alongside the bundled fonts.
  LicenseRegistry.addLicense(
    () => Stream.value(
      const LicenseEntryWithLineBreaks([
        'Registry fixture package',
      ], 'Existing notice from another registered source.'),
    ),
  );

  testWidgets('Launcher registers bundled notices before settings is opened', (
    t,
  ) async {
    final manager = MotionPreviewManager(probeFrames: false);
    addTearDown(manager.dispose);
    await t.pumpWidget(Launcher(manager: manager));
    await t.pumpAndSettle();
    final registered = await t.runAsync(
      () => LicenseRegistry.licenses.toList(),
    );
    expect(
      registered!.expand((entry) => entry.packages),
      containsAll(ManagerLicenses.fontNotices.keys),
    );
    await t.pumpWidget(const SizedBox.shrink());
  });

  test('About ships the repository license and notice without edits', () async {
    for (final name in ['LICENSE', 'NOTICE']) {
      final bytes = await rootBundle.load('assets/licenses/$name.txt');
      expect(bytes.buffer.asUint8List(bytes.offsetInBytes, bytes.lengthInBytes),
          await File('../../$name').readAsBytes());
    }
  });

  test(
    'both exact font assets are registered once, alongside existing notices',
    () async {
      ManagerLicenses.ensureRegistered();
      ManagerLicenses.ensureRegistered();
      final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
      final notices = await LicenseRegistry.licenses.toList();
      Iterable<LicenseEntry> forPackage(String name) =>
          notices.where((entry) => entry.packages.contains(name));
      expect(forPackage('Registry fixture package'), hasLength(1));
      expect(
        ManagerLicenses.fontNotices.keys,
        unorderedEquals(['Google Sans', 'JetBrains Mono']),
      );
      expect(forPackage('Noto Sans SC'), isEmpty);

      // Flutter's test binding intentionally disables its default collector.
      // Separately verify that its normal production collector has a bundle
      // to load, rather than registering or duplicating those notices here.
      final bundled = await rootBundle.load('NOTICES.Z');
      final dependencyNotices = utf8.decode(
        gzip.decode(
          bundled.buffer.asUint8List(
            bundled.offsetInBytes,
            bundled.lengthInBytes,
          ),
        ),
      );
      expect(dependencyNotices, contains('fluent_ui'));
      expect(dependencyNotices, contains(RegExp(r'(^|\n)flutter(\n|$)')));
      expect(
        forPackage('Registry fixture package').single.paragraphs.single.text,
        'Existing notice from another registered source.',
      );
      for (final notice in ManagerLicenses.fontNotices.entries) {
        expect(manifest.listAssets(), contains(notice.value));
        expect(forPackage(notice.key), hasLength(1));
        expect(
          forPackage(notice.key).single.paragraphs.single.text,
          await rootBundle.loadString(notice.value),
        );
      }
    },
  );

  for (final (locale, removedLabel) in [
    ('zh-CN', '开源许可'),
    ('en', 'Open-source licenses'),
  ]) {
    testWidgets('Settings does not advertise a project license: $locale', (
      t,
    ) async {
      final manager = MotionPreviewManager(probeFrames: false);
      addTearDown(manager.dispose);
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = const Size(1060, 870);
      addTearDown(t.view.resetDevicePixelRatio);
      addTearDown(t.view.resetPhysicalSize);
      manager.uiPreferences.value = (
        theme: 'dark',
        language: locale,
        languageChoice: locale,
        systemLanguage: locale,
      );
      await t.pumpWidget(Launcher(manager: manager));
      await t.pumpAndSettle();
      final shell = t.state<ShellState>(find.byType(Shell));
      shell.go(5);
      await t.pumpAndSettle();
      expect(find.text(shell.strings.appSettings), findsWidgets);
      expect(find.text(removedLabel), findsNothing);
      await t.pumpWidget(const SizedBox.shrink());
    });
  }
}
