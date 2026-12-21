// Build in a disposable output tree, never package this target:
//   flutter build windows --profile --no-pub -t tool/windows_frame_bench.dart
//   modavd_fluent.exe --bench [refreshHz]
// Linux: flutter build linux --release --no-pub -t tool/windows_frame_bench.dart
//   build/linux/x64/release/bundle/modavd_fluent --bench
// Compare matching mode, display, DPR, window, focus and workload counts.
// Collect Windows GPU engines independently for the recorded PID and UTC
// intervals. Raster thread time is not GPU utilization or presentation time.
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:modavd_fluent/backend.dart';
import 'package:modavd_fluent/main.dart' show Launcher, ShellState;
import 'package:modavd_fluent/model.dart' show JobSource;
import 'package:modavd_fluent/presentation/navigation.dart';

import 'motion_preview.dart';

class FrameFixture extends MotionPreviewManager {
  FrameFixture(this.image) : super(probeFrames: false) {
    for (var i = 0; i < 2; i++) {
      instances[i] = {
        ...instances[i],
        'pid': 100 + i,
        'running': true,
        'booted': true,
        'status': 'online',
        'screencap': {'shm_ready': true},
      };
    }
  }

  final Uint8List image;
  int initial = 0, unchanged = 0;

  @override
  Future<PreviewFrame> galleryFrame(
    int index,
    Future<void> canceled, {
    String? after,
  }) async {
    if (after == null) {
      initial++;
    } else {
      unchanged++;
    }
    return (png: after == null ? image : null, frame: 'fixture-$index');
  }

  void progress(int done) => saveJob({
    'id': 'j52',
    'kind': 'components',
    'state': 'running',
    'progress': {'step': 'download', 'done': done, 'total': 1000000},
  }, source: JobSource.event);
}

typedef Phase =
    Future<void> Function(String name, Future<void> Function() body);

// Drive only this launcher's view state. No pointer injection, disk preferences,
// session bootstrap or manager requests. Keep idle windows idle: don't pump
// extra frames between events.
Future<void> exercise(
  ShellState shell,
  FrameFixture fixture,
  Phase measure, {
  required Future<void> Function(int milliseconds) wait,
}) async {
  void select(int id) => shell.redraw(() => shell.selection = id);
  void tab(DeviceTab next) => shell.redraw(() {
    shell.releasePane();
    shell.detailTab = next;
  });

  select(0);
  await wait(350);
  shell.setTiles(true);
  await wait(600);
  shell.setTiles(false);
  await wait(600);
  shell.openInstance(2);
  await wait(600);
  tab(DeviceTab.logs);
  await wait(600);
  shell.go(0);
  await wait(650);

  await measure('selection', () async {
    for (final id in [0, 3, 1, 2, 0, 3, 2, 1]) {
      select(id);
      await wait(300);
    }
  });
  await measure('layout', () async {
    for (var i = 0; i < 6; i++) {
      shell.setTiles(i.isEven);
      await wait(550);
    }
  });
  shell.openInstance(2);
  await wait(600);
  await measure('tabs', () async {
    for (var i = 0; i < 6; i++) {
      tab(i.isEven ? DeviceTab.logs : DeviceTab.overview);
      await wait(600);
    }
  });
  shell.go(0);
  fixture.progress(0);
  await wait(650);
  await measure('backgroundProgress', () async {
    for (var i = 1; i <= 40; i++) {
      fixture.progress(i);
      await wait(100);
    }
  });
  shell.setTiles(true);
  await wait(800);
  await measure('unchangedGallery', () => wait(4400));
}

Map<String, Object?> frameStats(Iterable<ui.FrameTiming> sample, double hz) {
  if (!hz.isFinite || hz <= 0) throw ArgumentError.value(hz, 'hz');
  final budget = 1000000 / hz;
  final build = <int>[], raster = <int>[], span = <int>[];
  final intervals = <int>[];
  int? lastVsync;
  var over = 0;
  for (final frame in sample) {
    final now = frame.timestampInMicroseconds(ui.FramePhase.vsyncStart);
    if (lastVsync != null && now > lastVsync) intervals.add(now - lastVsync);
    lastVsync = now;
    build.add(frame.buildDuration.inMicroseconds);
    raster.add(frame.rasterDuration.inMicroseconds);
    span.add(frame.totalSpan.inMicroseconds);
    if (build.last > budget || raster.last > budget) over++;
  }

  Map<String, int>? stats(List<int> us, {double? limit}) {
    if (us.isEmpty) return null;
    us.sort();
    return {
      'p50': us[(us.length * .50).ceil() - 1],
      'p95': us[(us.length * .95).ceil() - 1],
      'max': us.last,
      'sum': us.fold(0, (sum, value) => sum + value),
      'over': us.where((value) => value > (limit ?? budget)).length,
    };
  }

  return {
    'frames': build.length,
    // Pauses between actions are included, so this is not display FPS.
    // Timestamps are quantized to whole microseconds. At 144 Hz a
    // single refresh can therefore span either 6944 or 6945 us.
    'vsyncIntervalUs': stats(intervals, limit: budget.ceilToDouble()),
    'buildUs': stats(build),
    'rasterUs': stats(raster),
    'spanUs': stats(span),
    'eitherStageOver': over,
  };
}

Future<Map<String, Object?>> _run(
  WidgetsBinding binding,
  double? override,
) async {
  final shell = GlobalKey<ShellState>();
  final png = await rootBundle.load('assets/modavd-icon-256.png');
  final fixture = FrameFixture(Uint8List.sublistView(png));
  PaintingBinding.instance.imageCache
    ..maximumSize = 20
    ..maximumSizeBytes = 8 << 20;
  final timings = <ui.FrameTiming>[];
  void collect(List<ui.FrameTiming> batch) => timings.addAll(batch);
  binding.addTimingsCallback(collect);
  var lostFocus = false;
  final listener = AppLifecycleListener(
    onStateChange: (s) {
      if (s != AppLifecycleState.resumed) lostFocus = true;
    },
  );
  try {
    runApp(Launcher(manager: fixture, shell: shell));
    await binding.endOfFrame;
    await Future<void>.delayed(const Duration(milliseconds: 700));
    final view = binding.platformDispatcher.views.single;
    final size = view.physicalSize;
    final dpr = view.devicePixelRatio;
    final observed = view.display.refreshRate;
    final hz = override ?? observed;
    if (!hz.isFinite || hz <= 0) throw StateError('Invalid refresh rate');
    final phases = <String, Map<String, Object>>{};
    var resized = false;
    lostFocus = false;

    // A barrier at each edge allows asynchronous batches (up to ~1s in
    // Release) to be split without including these synthetic marker frames.
    Future<int> fence() async {
      await binding.endOfFrame;
      if (binding.lifecycleState != AppLifecycleState.resumed) lostFocus = true;
      if (view.physicalSize != size ||
          view.devicePixelRatio != dpr ||
          view.display.refreshRate != observed) {
        resized = true;
      }
      return binding.currentSystemFrameTimeStamp.inMicroseconds;
    }

    Future<void> phase(String name, Future<void> Function() action) async {
      final begin = await fence();
      final beginFrame = binding.platformDispatcher.frameData.frameNumber;
      final started = DateTime.now().toUtc();
      final first = fixture.initial, same = fixture.unchanged;
      await action();
      final end = await fence();
      phases[name] = {
        'beginFrame': beginFrame,
        'endFrame': binding.platformDispatcher.frameData.frameNumber,
        'beginUs': begin,
        'endUs': end,
        'startUtc': started.toIso8601String(),
        'stopUtc': DateTime.now().toUtc().toIso8601String(),
        'imageReads': fixture.initial - first,
        'unchangedReads': fixture.unchanged - same,
      };
    }

    final state = shell.currentState!;
    final features = binding.platformDispatcher.accessibilityFeatures;
    final reduced = features.disableAnimations || features.accessibleNavigation;
    if (Platform.isLinux) {
      // Measure the engine clock separately from animations with idle gaps.
      await phase('frameClock', () async {
        final clock = Stopwatch()..start();
        while (clock.elapsedMilliseconds < 2000) {
          await binding.endOfFrame;
        }
      });
    }
    await exercise(
      state,
      fixture,
      phase,
      wait: (ms) => Future<void>.delayed(Duration(milliseconds: ms)),
    );
    int vsync(ui.FrameTiming f) =>
        f.timestampInMicroseconds(ui.FramePhase.vsyncStart);
    // A clean final marker may not be rasterized at all. Wait through the
    // longest reporting batch rather than requiring a final painted frame.
    await Future<void>.delayed(const Duration(milliseconds: 1400));
    final numbered =
        timings.isNotEmpty &&
        timings.first.frameNumber >= 0 &&
        phases.values.every(
          (p) =>
              (p['beginFrame']! as int) >= 0 &&
              (p['endFrame']! as int) > (p['beginFrame']! as int),
        );
    bool belongs(ui.FrameTiming t, Map<String, Object> phase) {
      final key = numbered ? t.frameNumber : vsync(t);
      return key > (phase[numbered ? 'beginFrame' : 'beginUs']! as int) &&
          key < (phase[numbered ? 'endFrame' : 'endUs']! as int);
    }

    return {
      'mode': kReleaseMode
          ? 'release'
          : kProfileMode
          ? 'profile'
          : 'debug',
      'pid': pid,
      'phaseClock': numbered ? 'frameNumber' : 'vsync',
      'received': timings.length,
      'firstVsyncUs': timings.isEmpty ? null : vsync(timings.first),
      'lastVsyncUs': timings.isEmpty ? null : vsync(timings.last),
      'physicalPixels': [size.width, size.height],
      'dpr': dpr,
      'displayHz': observed,
      'budgetHz': hz,
      'focusLost': lostFocus,
      'displayChanged': resized,
      'reducedMotion': reduced,
      'phases': {
        for (final entry in phases.entries)
          entry.key: {
            ...entry.value,
            ...frameStats(timings.where((t) => belongs(t, entry.value)), hz),
          },
      },
    };
  } finally {
    listener.dispose();
    binding.removeTimingsCallback(collect);
  }
}

Future<void> main(List<String> args) async {
  final binding = WidgetsFlutterBinding.ensureInitialized();
  final file = File('front-frame-$pid.json');
  try {
    if (args.isEmpty || args.first != '--bench' || args.length > 2) {
      throw ArgumentError('Expected --bench [refreshHz]');
    }
    final hz = args.length == 2 ? double.parse(args.last) : null;
    final report = await _run(binding, hz).timeout(const Duration(seconds: 40));
    await file.create(exclusive: true);
    await file.writeAsString(jsonEncode(report), flush: true);
  } catch (e) {
    if (!await file.exists()) {
      await file.create(exclusive: true);
      await file.writeAsString(
        jsonEncode({'error': e.runtimeType.toString()}),
        flush: true,
      );
    }
    rethrow;
  } finally {
    // Use the runner's normal WM_CLOSE path, not an engine shutdown inside
    // the Windows platform callback.
    await const MethodChannel('modavd/frame').invokeMethod<void>('close');
  }
}
