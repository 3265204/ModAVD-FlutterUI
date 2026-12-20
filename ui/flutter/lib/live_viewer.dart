import 'dart:async';
import 'dart:typed_data';

import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter/services.dart' show LogicalKeyboardKey;

import 'backend.dart';
import 'brand.dart';
import 'domain/instance_target.dart';
import 'transport/frame_issue.dart';
import 'l10n/locale_policy.dart';
import 'model.dart';
import 'motion_overlays.dart';
import 'presentation/live_frame_fit.dart';
import 'presentation/manager_text.dart';

/// The viewer owns its timer and decoded frame. It cannot navigate the
/// workspace or select another instance through the shell.
class LiveViewer extends StatefulWidget {
  final Manager m;
  final InstanceTarget target;
  int get index => target.index;
  final String title;
  final VoidCallback start;
  const LiveViewer(this.m, this.target, this.title, this.start, {super.key});
  @override
  State<LiveViewer> createState() => _LiveViewerState();
}

class _LiveViewerState extends State<LiveViewer> with WidgetsBindingObserver {
  Manager get m => widget.m;
  final _frames = ValueNotifier<DecodedViewerFrame?>(null);
  double _devicePixelRatio = 1;
  Timer? _shrinkSettle;
  bool _mayShrink = false;
  Completer<void>? pending;
  Timer? timer;
  Record? run;
  PowerPhase _phase = PowerPhase.unknown;
  bool _sameTarget = false;
  String? id, error;
  int fps = 15, fails = 0;
  String? inputError;
  bool sending = false, fresh = false;
  bool get canInput =>
      active &&
      fresh &&
      !sending &&
      _frames.value != null &&
      error == null &&
      run != null &&
      run == identity();
  bool get raw => m.info['live_screenshots'] == true;
  bool get active =>
      WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed &&
      !m.viewSuspended.value;
  Json? get selected {
    final row = m.instances
        .where((item) => item['index'] == widget.index)
        .firstOrNull;
    return widget.target.matches(m.sessionKey, row) ? row : null;
  }

  Record? identity() {
    if (!m.live || m.expired) return null;
    final x = selected;
    if (x == null ||
        x['running'] != true ||
        x['status'] != 'online' ||
        x['busy'] == 'stopping' ||
        x['pid'] is! int ||
        (x['pid'] as int) <= 0) {
      return null;
    }
    return (x['pid'], x['started_at_ms'], x['started_at']);
  }

  void stop() {
    timer?.cancel();
    timer = null;
    final old = pending;
    pending = null;
    if (old != null && !old.isCompleted) old.complete();
  }

  void swap(DecodedViewerFrame? next) {
    final old = _frames.value;
    _frames.value = next;
    if (old != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        old.image.dispose();
      });
    }
  }

  void change() {
    if (!mounted) return;
    final now = identity();
    final row = selected;
    final phase = row == null ? PowerPhase.unknown : m.power(row).phase;
    if (phase != _phase || (row != null) != _sameTarget) {
      setState(() {
        _phase = phase;
        _sameTarget = row != null;
      });
    }
    if (run != now) {
      stop();
      setState(() {
        run = now;
        id = null;
        error = null;
        fails = 0;
        fresh = false;
        inputError = null;
        swap(null);
      });
    }
    if (!active) {
      if (fresh) {
        setState(() {
          fresh = false;
          id = null;
        });
      }
      stop();
    } else if (timer == null && pending == null) {
      schedule(0);
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    m.addListener(change);
    m.viewSuspended.addListener(change);
    change();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final ratio = MediaQuery.devicePixelRatioOf(context);
    if (ratio == _devicePixelRatio) return;
    _shrinkSettle?.cancel();
    _shrinkSettle = null;
    _mayShrink = false;
    if (ratio < _devicePixelRatio) {
      // Drop excess texture pixels only after the monitor scale settles.
      // This timer never polls or repaints the viewer.
      _shrinkSettle = Timer(const Duration(milliseconds: 250), () {
        _shrinkSettle = null;
        _mayShrink = true;
      });
    }
    _devicePixelRatio = ratio;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) => change();
  void schedule(int ms) {
    if (!mounted || !active || run == null || pending != null) return;
    timer = Timer(Duration(milliseconds: ms), () {
      timer = null;
      unawaited(poll());
    });
  }

  Future<DecodedViewerFrame> decode(
    Uint8List data,
    LiveCapture? shot,
    double ratio,
  ) async {
    if (shot == null) return decodePngPreview(data, ratio);
    final fit = LiveFrameFit(shot.width, shot.height, shot.turns);
    final target = fit.textureFor(ratio);
    final pixels = await decodeRawPreview(
      data,
      fit: fit,
      stride: shot.stride,
      target: target,
    );
    return (image: pixels, fit: fit);
  }

  String? get _after {
    final current = _frames.value;
    if (current != null) {
      final required = current.fit.textureFor(_devicePixelRatio);
      final width = current.image.width, height = current.image.height;
      final requiredPixels = required.width * required.height;
      if (width < required.width ||
          height < required.height ||
          _mayShrink && width * height > requiredPixels + requiredPixels ~/ 4) {
        // The next normal tick refreshes a still frame after a DPI change.
        // Keep slight overage to avoid churning textures near a size bucket.
        return null;
      }
    }
    return id;
  }

  String wording(Object error) {
    final issue = FrameIssue.classify(error);
    if (issue == FrameIssue.booting || issue == FrameIssue.retry) {
      return context.strings.captureRetry;
    }
    return context.strings.errorText(error);
  }

  Future<void> poll() async {
    if (!mounted || !active || run == null || run != identity()) return;
    final token = pending = Completer<void>(), expected = run;
    final watch = Stopwatch()..start();
    bool valid() =>
        mounted &&
        active &&
        identical(token, pending) &&
        identity() == expected;
    try {
      final api = m.api;
      LiveCapture? shot;
      Uint8List? bytes;
      String? newId;
      final after = _after;
      if (raw) {
        shot = await api.captureLive(widget.index, token.future, after);
        bytes = shot.data;
        newId = shot.id;
      } else {
        final png = await api.galleryFrame(
          widget.index,
          token.future,
          after: after,
        );
        bytes = png.png;
        newId = png.frame;
      }
      if (!valid()) return;
      final ratio = _devicePixelRatio;
      final frame = bytes == null ? null : await decode(bytes, shot, ratio);
      if (!valid() ||
          frame != null &&
              ratio != _devicePixelRatio &&
              frame.fit.textureFor(ratio) !=
                  frame.fit.textureFor(_devicePixelRatio)) {
        // A monitor change during decode leaves the last usable frame in place.
        frame?.image.dispose();
        return;
      }
      final reenableControls = frame != null && !fresh || error != null;
      if (frame != null) {
        fresh = true;
        swap(frame);
      }
      // Once controls are live, a frame only invalidates the screen island.
      // Text, dialog layout, buttons and their focus never rebuild at FPS.
      if (reenableControls) setState(() => error = null);
      id = newId;
      fails = 0;
    } catch (e) {
      if (valid()) {
        id = null;
        fails++;
        setState(() {
          fresh = false;
          error = wording(e);
        });
      }
    } finally {
      if (identical(token, pending)) {
        pending = null;
        final delay = fails > 0
            ? [500, 1000, 2000, 4000, 8000][fails.clamp(1, 5) - 1]
            : (raw ? (1000 / fps).round() : 2500);
        schedule((delay - watch.elapsedMilliseconds).clamp(0, delay).toInt());
      }
    }
  }

  Future<void> send(Json data) async {
    if (!canInput) return;
    final expected = run;
    setState(() {
      sending = true;
      inputError = null;
    });
    try {
      await m.api.post('/instances/${widget.index}/input', data);
    } catch (e) {
      if (mounted && identity() == expected) {
        setState(() => inputError = context.strings.errorText(e));
      }
    } finally {
      if (mounted) setState(() => sending = false);
    }
  }

  @override
  void dispose() {
    stop();
    _shrinkSettle?.cancel();
    m.removeListener(change);
    m.viewSuspended.removeListener(change);
    WidgetsBinding.instance.removeObserver(this);
    _frames.value?.image.dispose();
    _frames.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final row = selected;
    final phase = _phase;
    final theme = FluentTheme.of(context);
    final tokens = context.tokens;
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.escape): () =>
            Navigator.of(context).pop(),
      },
      child: ManagerDialog(
        constraints: const BoxConstraints(maxWidth: liveViewerMaxWidth),
        title: Text(widget.title),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(context.strings.screenControlHint),
            const SizedBox(height: 8),
            Flexible(
              child: Center(
                child: AspectRatio(
                  aspectRatio: liveViewerAspect,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: tokens.thumbnailViewportFill,
                      borderRadius: BorderRadius.circular(4),
                      border: Border.all(
                        color: tokens.thumbnailViewportBorder,
                        width: tokens.strokeWidth,
                      ),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: ValueListenableBuilder(
                        valueListenable: _frames,
                        builder: (context, frame, child) {
                          if (frame == null) {
                            return Center(
                              child: Text(
                                row == null
                                    ? context.strings.instanceChanged
                                    : error ??
                                          (run != null
                                              ? context.strings.loadingScreen
                                              : phase.changing
                                              ? context.strings.powerLabel(
                                                  phase,
                                                )
                                              : context
                                                    .strings
                                                    .screenAfterBoot),
                                style: TextStyle(
                                  color: theme.resources.textFillColorPrimary,
                                ),
                              ),
                            );
                          }
                          return LayoutBuilder(
                            builder: (_, bounds) {
                              final fit = frame.fit.fit(bounds.biggest);
                              return Center(
                                child: SizedBox.fromSize(
                                  size: fit,
                                  child: GestureDetector(
                                    onTapUp: !canInput
                                        ? null
                                        : (event) {
                                            if (!identical(
                                              frame.image,
                                              _frames.value?.image,
                                            )) {
                                              return;
                                            }
                                            final tap = frame.fit.tapInSource(
                                              event.localPosition,
                                              fit,
                                            );
                                            if (tap == null) return;
                                            unawaited(
                                              send({
                                                'type': 'tap',
                                                'x': tap.dx.toInt(),
                                                'y': tap.dy.toInt(),
                                              }),
                                            );
                                          },
                                    child: RotatedBox(
                                      quarterTurns: frame.fit.turns,
                                      child: RawImage(
                                        image: frame.image,
                                        fit: BoxFit.fill,
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            },
                          );
                        },
                      ),
                    ),
                  ),
                ),
              ),
            ),
            if (inputError != null)
              Text(inputError!, maxLines: 2, overflow: TextOverflow.ellipsis),
            if (_frames.value != null && error != null)
              Text(error!, maxLines: 2, overflow: TextOverflow.ellipsis),
            const SizedBox(height: 8),
            if (run == null && row?['status'] == 'offline')
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: Button(
                  onPressed: m.live && !m.expired ? widget.start : null,
                  child: Text(context.strings.start),
                ),
              ),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final (label, key) in [
                  (context.strings.back, 'back'),
                  (context.strings.home, 'home'),
                  (context.strings.recentApps, 'recents'),
                ])
                  Button(
                    onPressed: !canInput
                        ? null
                        : () => send({'type': 'key', 'key': key}),
                    child: Text(label),
                  ),
              ],
            ),
            if (raw) ...[
              const SizedBox(height: 8),
              Text(context.strings.targetFps(fps)),
              Slider(
                min: 2,
                max: 30,
                divisions: 28,
                value: fps.toDouble(),
                onChanged: (x) => setState(() => fps = x.round()),
              ),
            ],
          ],
        ),
        actions: [
          Button(
            autofocus: true,
            onPressed: () => Navigator.of(context).pop(),
            child: Text(context.strings.close),
          ),
        ],
      ),
    );
  }
}
