import 'dart:ui' as ui;

import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:modavd_fluent/domain/values.dart';
import 'package:modavd_fluent/features/keymap/vendor_compatibility_preview.dart';
import 'package:modavd_fluent/l10n/generated/app_localizations.dart';

final Json response = {
  'source': 'ldplayer',
  'family': 'Test family',
  'sourceVersion': 7,
  'partial': true,
  'rows': [
    {
      'row': 1,
      'kind': 'tap',
      'key': 'F1',
      'secondKey': 'Alt',
      'supported': true,
    },
    {
      'row': 2,
      'kind': 'direction',
      'keys': ['W', 'A', 'S', 'D'],
      'supported': false,
      'reason': 'runtime_capability_required',
      'references': [
        {'key': 'F1', 'row': 1},
      ],
    },
    {
      'row': 3,
      'kind': 'macro',
      'key': 'F2',
      'reason': 'Not reported',
      'macroTimeline': [
        {'line': 5, 'phase': 'up', 'op': 'release'},
      ],
    },
  ],
  'candidate': {'format': 'technical-only-sentinel'},
};

void main() {
  test(
    'typed preview keeps major keys and distinguishes not checked from failure',
    () {
      final report = VendorCompatibilityPreview.read(response);
      expect(report.decisions[0].keys, ['F1', 'Alt']);
      expect(report.decisions[1].keys, ['W', 'A', 'S', 'D']);
      expect(report.decisions[1].reason, 'runtime_capability_required');
      expect(report.decisions.map((r) => r.number), [1, 2, 3]);
      expect(report.decisions.map((r) => r.support), PreviewSupport.values);
      expect(report.version, '7');
      expect(report.partial, isTrue);
      expect(report.technical, contains('"macroTimeline"'));
      expect(report.technical, contains('"references"'));
      final unknown = VendorCompatibilityPreview.read({
        'rows': [
          {
            'row': 'not an index',
            'keys': [null, 4],
            'supported': 'bad',
          },
        ],
      });
      expect(unknown.decisions.single.keys, isEmpty);
      expect(unknown.decisions.single.number, isNull);
      expect(unknown.count(PreviewSupport.unknown), 1);
    },
  );

  for (final lang in ['en', 'zh']) {
    testWidgets(
      'Fluent compatibility preview does not expose JSON unless requested: $lang',
      (t) async {
        final locale = Locale(lang);
        final strings = lookupAppLocalizations(locale);
        t.view.devicePixelRatio = 1.5;
        t.view.physicalSize = const Size(735, 1020);
        addTearDown(t.view.resetDevicePixelRatio);
        addTearDown(t.view.resetPhysicalSize);
        final dispatcher = t.binding.platformDispatcher;
        dispatcher.textScaleFactorTestValue = 1.4;
        dispatcher.accessibilityFeaturesTestValue =
            const FakeAccessibilityFeatures(disableAnimations: true);
        addTearDown(dispatcher.clearTextScaleFactorTestValue);
        addTearDown(dispatcher.clearAccessibilityFeaturesTestValue);
        await t.pumpWidget(
          FluentApp(
            locale: locale,
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: const [AppLocalizations.delegate],
            home: Builder(
              builder: (context) => Button(
                onPressed: () => showVendorCompatibilityPreview(
                  context,
                  VendorCompatibilityPreview.read(response),
                ),
                child: Text(strings.genericPreviewMenu),
              ),
            ),
          ),
        );
        await t.tap(find.byType(Button), kind: ui.PointerDeviceKind.mouse);
        await t.pumpAndSettle();
        final modal = find.byType(ContentDialog);
        expect(modal, findsOneWidget);
        final normal = find.byKey(const ValueKey('vendor-compatibility'));
        expect(normal, findsOneWidget);
        expect(find.text(strings.genericPreviewScope), findsOneWidget);
        expect(find.text(strings.previewActionCounts(1, 1, 1)), findsOneWidget);
        expect(find.textContaining('Test family'), findsOneWidget);
        final json = find.byKey(const ValueKey('vendor-raw'));
        expect(json, findsNothing);
        await t.scrollUntilVisible(
          find.text(strings.previewNeedsRuntime),
          125,
          scrollable: find.descendant(
            of: normal,
            matching: find.byType(Scrollable),
          ),
        );
        expect(find.text(strings.previewNeedsRuntime), findsOneWidget);
        await t.tap(find.text(strings.taskTechnicalDetails));
        await t.pumpAndSettle();
        expect(normal, findsNothing);
        final raw = t.widget<SelectableText>(json).data;
        expect(raw, contains('technical-only-sentinel'));
        expect(raw, contains('"macroTimeline"'));
        await t.tap(find.text(strings.back));
        await t.pumpAndSettle();
        expect(normal, findsOneWidget);
        expect(json, findsNothing);
        await t.tap(find.text(strings.close));
        await t.pumpAndSettle();
        expect(modal, findsNothing);
        expect(t.takeException(), isNull);
      },
    );
  }
}
