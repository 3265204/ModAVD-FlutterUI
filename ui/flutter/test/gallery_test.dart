import 'dart:async';
import 'dart:typed_data';

import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:modavd_fluent/backend.dart' show Backend, PreviewFrame;
import 'package:modavd_fluent/domain/instance_state.dart';
import 'package:modavd_fluent/domain/values.dart';
import 'package:modavd_fluent/explorer_motion.dart';
import 'package:modavd_fluent/features/instances/gallery_source.dart';
import 'package:modavd_fluent/features/instances/instance_sort.dart';
import 'package:modavd_fluent/l10n/generated/app_localizations.dart';
import 'package:modavd_fluent/l10n/generated/app_localizations_en.dart';
import 'package:modavd_fluent/tiles.dart';

class _Gallery implements GallerySource {
  _Gallery({this.live = false});

  int reads = 0;
  @override
  Object get sessionKey => this;
  @override
  final bool live;
  @override
  String get installationRoot => '';
  @override
  final ValueNotifier<bool> viewSuspended = ValueNotifier(false);
  @override
  InstancePower power(Json row) {
    reads++;
    return powerState(row, const []);
  }

  @override
  InstanceActivity? activityFor(Json row, InstancePower value) => null;
  @override
  Future<PreviewFrame> galleryFrame(
    int index,
    Future<void> canceled, {
    String? after,
  }) async {
    if (!live) throw StateError('offline surface cannot read a live frame');
    return (png: null, frame: null);
  }

  int cancelled = 0;
  @override
  Future<Uint8List> captureManually(int index) async {
    await (Zone.current[Backend.pageReadCancellation] as Future<void>);
    cancelled++;
    throw StateError('late capture error');
  }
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

  testWidgets('tile actions are equal at narrow width and gate the viewer', (
    t,
  ) async {
    final source = _Gallery(live: true);
    final motion = ExplorerMotion(const TestVSync());
    final scroll = ScrollController();
    final controller = GalleryController();
    addTearDown(source.viewSuspended.dispose);
    addTearDown(motion.dispose);
    addTearDown(scroll.dispose);
    final powered = <int>[];
    final opened = <int>[];
    final activated = <int>[];
    Future<void> update(Json row) async {
      await t.pumpWidget(
        FluentApp(
          locale: const Locale('en'),
          localizationsDelegates: const [AppLocalizations.delegate],
          home: Center(
            child: SizedBox(
              width: 215,
              child: GalleryGrid(
                rows: [row],
                selected: null,
                selectionMotion: motion,
                geometry: GalleryGeometry.layout(215, 215),
                source: source,
                controller: controller,
                scroll: scroll,
                focused: false,
                revision: 0,
                freezePreviewSize: () => false,
                onSelect: (_) {},
                onOpen: (_) {},
                onShowScreen: opened.add,
                onActivate: (index, _) => activated.add(index),
                onComponents: (_) {},
                powerAction: (x) => source.power(x).phase.changing
                    ? null
                    : () => powered.add(x['index'] as int),
              ),
            ),
          ),
        ),
      );
      await t.pump();
      await t.pump(const Duration(milliseconds: 250));
    }

    final power = find.byKey(const ValueKey('instance-power-2'));
    final show = find.byKey(const ValueKey('instance-show-2'));
    const online = {
      'index': 2,
      'title': 'Device',
      'status': 'online',
      'running': true,
      'booted': true,
    };
    await update({'index': 2, 'title': 'Device', 'status': 'offline'});
    expect(t.getSize(power).width, t.getSize(show).width);
    expect(t.widget<Button>(show).onPressed, isNull);
    await t.tap(power);
    expect(powered, [2]);
    expect(activated, isEmpty);

    await update(online);
    expect(t.widget<Button>(show).onPressed, isNotNull);
    await t.tap(show);
    expect(opened, [2]);
    expect(activated, isEmpty);

    await update({
      ...online,
      'engine_caps': {'known': false},
    });
    final capture = find.byKey(const ValueKey('instance-manual-2'));
    for (final pause in ['overlay', 'hidden', 'inactive']) {
      final before = source.cancelled;
      await t.tap(capture);
      await t.pump();
      expect(t.widget<Button>(capture).onPressed, isNull);
      if (pause == 'overlay') {
        final context = t.element(capture);
        final dialog = showDialog<void>(
          context: context,
          builder: (_) => const SizedBox.shrink(),
        );
        await t.pumpAndSettle();
        Navigator.of(context).pop();
        await t.pumpAndSettle();
        await dialog;
      } else if (pause == 'hidden') {
        source.viewSuspended.value = true;
        await t.pump();
        source.viewSuspended.value = false;
      } else {
        t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
        await t.pump();
        t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      }
      await t.pump();
      expect(source.cancelled, before + 1);
      expect(t.widget<Button>(capture).onPressed, isNotNull);
      expect(find.textContaining('late capture error'), findsNothing);
    }

    await update({...online, 'busy': 'bridging'});
    expect(t.widget<Button>(show).onPressed, isNull);
    expect(t.widget<Button>(power).onPressed, isNull);
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox.shrink());
  });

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
            onShowScreen: (_) {},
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
