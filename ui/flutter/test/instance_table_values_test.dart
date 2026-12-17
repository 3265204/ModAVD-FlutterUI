import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:modavd_fluent/main.dart';

import '../tool/motion_preview.dart';

void main() {
  testWidgets(
    'instance columns distinguish unknown settings from real values',
    (t) async {
      final manager = MotionPreviewManager(probeFrames: false);
      addTearDown(manager.dispose);
      manager.instances.first.remove('config');
      manager.instances[1]['config'] = {
        'width': 720,
        'memory_mb': 0,
        'fps': -1,
      };
      manager.instances[2]['engine'] = 'next';
      manager.instances[2]['config']['fps'] = 200;
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = const Size(1600, 950);
      addTearDown(t.view.resetDevicePixelRatio);
      addTearDown(t.view.resetPhysicalSize);
      await t.pumpWidget(Launcher(manager: manager));
      await t.pumpAndSettle();
      expect(find.text('1080 × 1920'), findsWidgets);
      expect(find.text('4.0 GB'), findsWidgets);
      expect(find.text('60 FPS'), findsWidgets);
      expect(find.text('200 Hz'), findsOneWidget);
      expect(find.text('—'), findsAtLeastNWidgets(6));
      expect(find.textContaining('null'), findsNothing);
      expect(find.text('0 B'), findsNothing);
      expect(find.text('-1 FPS'), findsNothing);
    },
  );
}
