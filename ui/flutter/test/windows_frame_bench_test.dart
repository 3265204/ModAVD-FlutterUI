import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:modavd_fluent/main.dart' show Launcher, ShellState;

import '../tool/windows_frame_bench.dart';

void main() {
  test('nearest ranks and two pipeline stages do not double count', () {
    ui.FrameTiming frame(int build, int raster) => ui.FrameTiming(
      vsyncStart: 0,
      buildStart: 0,
      buildFinish: build,
      rasterStart: build,
      rasterFinish: build + raster,
      rasterFinishWallTime: build + raster,
    );
    final sample = [
      frame(8000, 6000),
      for (var i = 19; i > 0; i--) frame(i * 100, 5000),
    ];
    final report = frameStats(sample, 200);
    expect(report['frames'], 20);
    expect(report['eitherStageOver'], 1);
    expect(report['buildUs'], {
      'p50': 1000,
      'p95': 1900,
      'max': 8000,
      'sum': 27000,
      'over': 1,
    });
    expect((report['rasterUs']! as Map)['over'], 1);
    expect((report['spanUs']! as Map)['over'], 20);
    expect(frameStats(sample, 60)['eitherStageOver'], 0);
    expect(frameStats([], 200)['buildUs'], isNull);
    expect(() => frameStats(sample, 0), throwsArgumentError);
  });

  test('frame clock reports intervals independently of display refresh', () {
    final frames = [
      for (final t in [100, 16767, 33434, 66768])
        ui.FrameTiming(
          vsyncStart: t,
          buildStart: t,
          buildFinish: t + 200,
          rasterStart: t + 200,
          rasterFinish: t + 1500,
          rasterFinishWallTime: t + 1500,
        ),
    ];
    final report = frameStats(frames, 144);
    expect((report['vsyncIntervalUs']! as Map)['p50'], 16667);
    expect((report['vsyncIntervalUs']! as Map)['max'], 33334);
    expect(report['eitherStageOver'], 0);
    expect(frameStats(frames.take(1), 144)['vsyncIntervalUs'], isNull);
  });

  test('144 Hz accepts both rounded intervals but counts a missed tick', () {
    final frames = [
      for (final t in [0, 6944, 13889, 27778])
        ui.FrameTiming(
          vsyncStart: t,
          buildStart: t,
          buildFinish: t + 10,
          rasterStart: t + 10,
          rasterFinish: t + 30,
          rasterFinishWallTime: t + 30,
        ),
    ];
    final intervals = frameStats(frames, 144)['vsyncIntervalUs']! as Map;
    expect(intervals['p50'], 6945);
    expect(intervals['over'], 1);
  });

  testWidgets('fixture exercises offline phases, not GPU timings', (t) async {
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(1144, 702);
    addTearDown(t.view.resetDevicePixelRatio);
    addTearDown(t.view.resetPhysicalSize);
    final shell = GlobalKey<ShellState>();
    final image = await rootBundle.load('assets/modavd-icon-256.png');
    final fixture = FrameFixture(Uint8List.sublistView(image));
    addTearDown(fixture.dispose);
    await t.pumpWidget(Launcher(shell: shell, manager: fixture));
    await t.pumpAndSettle();

    final phases = <String>[];
    await exercise(
      shell.currentState!,
      fixture,
      (name, action) async {
        phases.add(name);
        await action();
        expect(t.takeException(), isNull);
      },
      wait: (ms) async {
        await t.pump();
        await t.pump(Duration(milliseconds: ms));
        await t.pump();
      },
    );
    expect(phases, [
      'selection',
      'layout',
      'tabs',
      'backgroundProgress',
      'unchangedGallery',
    ]);
    expect(shell.currentState!.tiles, isTrue);
    expect(
      fixture.jobs.singleWhere((j) => j['id'] == 'j52')['progress']['done'],
      40,
    );
    expect(fixture.initial, greaterThanOrEqualTo(2));
    expect(fixture.unchanged, 2);
    await t.pumpWidget(const SizedBox.shrink());
  });
}
