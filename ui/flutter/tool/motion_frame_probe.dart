import 'dart:async';
import 'dart:ui' show FramePhase, FrameTiming;

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/scheduler.dart';

/// Dev-only, bounded timing probe. Records durations, not clicks/coordinates,
/// screenshots, backend calls, or anything outside this fixture process.
abstract final class MotionFrameProbe {
  static bool _attached = false;
  static int? _first, _last;
  static Timer? _finish;
  static final _frames = <FrameTiming>[];

  static void attach() {
    if (_attached) return;
    _attached = true;
    SchedulerBinding.instance.addTimingsCallback((batch) {
      final first = _first, last = _last;
      if (first == null || last == null) return;
      for (final frame in batch) {
        final time = frame.timestampInMicroseconds(FramePhase.vsyncStart);
        if (time >= first && time <= last + 320000 && _frames.length < 120) {
          _frames.add(frame);
        }
      }
    });
    GestureBinding.instance.pointerRouter.addGlobalRoute((event) {
      if (event is! PointerUpEvent) return;
      SchedulerBinding.instance.addPostFrameCallback((_) {
        final time = SchedulerBinding
            .instance
            .currentSystemFrameTimeStamp
            .inMicroseconds;
        if (_last == null || time - _last! > 500000) {
          _frames.clear();
          _first = time;
        }
        _last = time;
        _finish?.cancel();
        _finish = Timer(const Duration(milliseconds: 1250), _report);
      });
    });
  }

  static void _report() {
    if (_frames.isEmpty) return;
    final views = SchedulerBinding.instance.platformDispatcher.views;
    final hz = views.isEmpty ? 60.0 : views.first.display.refreshRate;
    final budget = 1000000 / (hz > 0 ? hz : 60);
    final build = _frames.map((t) => t.buildDuration.inMicroseconds).toList()
      ..sort();
    final raster = _frames.map((t) => t.rasterDuration.inMicroseconds).toList()
      ..sort();
    final over = _frames
        .where(
          (t) =>
              t.buildDuration.inMicroseconds > budget ||
              t.rasterDuration.inMicroseconds > budget,
        )
        .length;
    String ms(int micros) => (micros / 1000).toStringAsFixed(2);
    debugPrint(
      'DEV_FRAME_BUDGET frames=${_frames.length} hz=${hz.toStringAsFixed(1)} '
      'buildP50=${ms(build[build.length ~/ 2])} buildMax=${ms(build.last)} '
      'rasterP50=${ms(raster[raster.length ~/ 2])} rasterMax=${ms(raster.last)} '
      'overOnePipelineBudget=$over',
    );
    _frames.clear();
    _first = _last = null;
  }
}
