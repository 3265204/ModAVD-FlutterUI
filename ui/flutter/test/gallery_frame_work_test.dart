import 'dart:async';
import 'dart:convert';

import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:modavd_fluent/backend.dart';
import 'package:modavd_fluent/domain/instance_state.dart';
import 'package:modavd_fluent/main.dart';
import 'package:modavd_fluent/motion_overlays.dart';

import '../tool/motion_preview.dart';

final _png = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAIAAAABCAIAAAB7QOjdAAAAD0lEQVR4nGNgiN/BEL8DAAY4Ai/VBmROAAAAAElFTkSuQmCC',
);

class _ReadyGallery extends MotionPreviewManager {
  _ReadyGallery() : super(probeFrames: false) {
    instances = [
      {
        ...instances.first,
        'pid': 1234,
        'running': true,
        'booted': true,
        'status': 'online',
        'screencap': {'shm_ready': true},
      },
    ];
  }

  final requestedAfter = <String?>[];
  int footerEvaluations = 0, canceledReads = 0;
  bool stallUpdates = false;

  @override
  Future<PreviewFrame> galleryFrame(
    int index,
    Future<void> canceled, {
    String? after,
  }) async {
    requestedAfter.add(after);
    if (after != null && stallUpdates) {
      await canceled;
      canceledReads++;
    }
    return (png: after == null ? _png : null, frame: 'same-frame');
  }

  @override
  InstanceActivity? activityFor(Json row, InstancePower value) {
    footerEvaluations++;
    return null;
  }
}

void main() {
  testWidgets(
    'unchanged snapshots keep the request cadence without rebuilding a tile',
    (t) async {
      final model = _ReadyGallery();
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = const Size(1144, 702);
      addTearDown(t.view.resetDevicePixelRatio);
      addTearDown(t.view.resetPhysicalSize);
      await t.pumpWidget(Launcher(manager: model, initialTiles: true));
      await t.pumpAndSettle();
      final picture = find.byKey(const ValueKey('gallery-picture-0'));
      expect(picture, findsOneWidget);
      expect(model.requestedAfter, [null]);
      final provider = t.widget<Image>(picture).image;
      final started = model.footerEvaluations;
      for (var i = 0; i < 3; i++) {
        await t.pump(const Duration(seconds: 4));
        await t.pumpAndSettle();
        expect(t.widget<Image>(picture).image, same(provider));
      }
      expect(model.requestedAfter, [
        null,
        'same-frame',
        'same-frame',
        'same-frame',
      ]);
      final redundant = model.footerEvaluations - started;
      debugPrint(
        'Three unchanged gallery polls: footer evaluations = $redundant',
      );
      expect(redundant, 0);
      await t.pumpWidget(const SizedBox.shrink());
    },
  );
  testWidgets(
    'covered gallery cancels a read and resumes with the same frame id',
    (t) async {
      final model = _ReadyGallery();
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = const Size(1144, 702);
      addTearDown(t.view.resetDevicePixelRatio);
      addTearDown(t.view.resetPhysicalSize);
      await t.pumpWidget(Launcher(manager: model, initialTiles: true));
      await t.pumpAndSettle();
      expect(model.requestedAfter, [null]);
      model.stallUpdates = true;
      await t.pump(const Duration(seconds: 4));
      expect(model.requestedAfter, [null, 'same-frame']);
      final context = t.element(find.byType(Shell));
      unawaited(
        showManagerDialog<void>(
          context: context,
          builder: (c) => ContentDialog(
            title: const Text('Fixture overlay'),
            actions: [
              Button(
                onPressed: () => Navigator.of(c).pop(),
                child: const Text('Done'),
              ),
            ],
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(model.canceledReads, 1);
      await t.pump(const Duration(seconds: 12));
      expect(model.requestedAfter, [null, 'same-frame']);
      model.stallUpdates = false;
      await t.tap(find.text('Done'));
      await t.pumpAndSettle();
      await t.pump(const Duration(seconds: 4));
      await t.pumpAndSettle();
      expect(model.requestedAfter, [null, 'same-frame', 'same-frame']);
      await t.pumpWidget(const SizedBox.shrink());
    },
  );
}
