import 'dart:typed_data';

import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:modavd_fluent/backend.dart' show PreviewFrame;
import 'package:modavd_fluent/domain/instance_state.dart';
import 'package:modavd_fluent/domain/values.dart';
import 'package:modavd_fluent/explorer_motion.dart';
import 'package:modavd_fluent/features/instances/gallery_source.dart';
import 'package:modavd_fluent/features/instances/instance_sort.dart';
import 'package:modavd_fluent/l10n/generated/app_localizations.dart';
import 'package:modavd_fluent/l10n/generated/app_localizations_en.dart';
import 'package:modavd_fluent/tiles.dart';

class _Gallery implements GallerySource {
  int reads = 0;
  @override
  Object get sessionKey => this;
  @override
  bool get live => false;
  @override
  String get installationRoot => '';
  @override
  final ValueNotifier<bool> viewSuspended = ValueNotifier(false);
  @override
  InstancePower power(Json row) {
    reads++;
    return (phase: PowerPhase.offline, progress: null);
  }

  @override
  InstanceActivity? activityFor(Json row, InstancePower value) => null;
  @override
  Future<PreviewFrame> galleryFrame(
    int index,
    Future<void> canceled, {
    String? after,
  }) => throw StateError('offline surface cannot read a live frame');
  @override
  Future<Uint8List> captureManually(int index) =>
      throw StateError('no manual request');
}

void main() {
  test(
    'label and state ties remain stable by index; evaluate each power key once',
    () {
      final source = _Gallery();
      addTearDown(source.viewSuspended.dispose);
      final rows = <Json>[
        for (final index in [3, 0, 2, 1]) {'index': index, 'title': 'same'},
      ];
      final strings = AppLocalizationsEn();
      final ascending = const InstanceOrder().toggle(InstanceColumn.state);
      ascending.sort(rows, strings, source);
      expect(source.reads, 4);
      expect(rows.map((x) => x['index']), [0, 1, 2, 3]);
      final reverse = ascending.toggle(InstanceColumn.state);
      expect(reverse.descending, isTrue);
      expect(reverse.toggle(InstanceColumn.engine).descending, isFalse);
      const InstanceOrder(InstanceColumn.id, true).sort(rows, strings, source);
      expect(rows.map((x) => x['index']), [3, 2, 1, 0]);
      expect(source.reads, 4);
    },
  );

  test(
    'gallery marker stays in its cell while dock width changes, without changing row height',
    () {
      final layout = GalleryGeometry.layout(1060, 818);
      expect(layout.columns, 3);
      for (final w in [1060.0, 997.0, 818.0]) {
        expect(layout.top(3), 8 + layout.extent + GalleryGeometry.gap);
        expect(layout.markerLeft(w, 1) + 14, closeTo(w / 2, .001));
      }
    },
  );

  testWidgets(
    'two gallery projections with the same index do not share focus keys or access a shell',
    (t) async {
      Widget gallery(String label) {
        final source = _Gallery();
        final scroll = ScrollController();
        final selectionMotion = ExplorerMotion(const TestVSync());
        addTearDown(selectionMotion.dispose);
        addTearDown(source.viewSuspended.dispose);
        addTearDown(scroll.dispose);
        return Expanded(
          child: GalleryGrid(
            controller: GalleryController(),
            source: source,
            scroll: scroll,
            rows: [
              {'index': 2, 'title': label, 'status': 'offline'},
            ],
            selected: null,
            selectionMotion: selectionMotion,
            geometry: GalleryGeometry.layout(400, 400),
            focused: false,
            revision: 0,
            freezePreviewSize: () => false,
            onSelect: (_) {},
            onOpen: (_) {},
            onActivate: (_, _) {},
            onComponents: (_) {},
            powerAction: (_) => null,
          ),
        );
      }

      await t.pumpWidget(
        FluentApp(
          locale: const Locale('en'),
          localizationsDelegates: const [AppLocalizations.delegate],
          home: Row(children: [gallery('Left'), gallery('Right')]),
        ),
      );
      await t.pumpAndSettle();
      expect(find.text('Left'), findsOneWidget);
      expect(find.text('Right'), findsOneWidget);
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox.shrink());
    },
  );
}
