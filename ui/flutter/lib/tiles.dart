import 'dart:async';
import 'dart:typed_data';

import 'package:fluent_ui/fluent_ui.dart';

import 'backend.dart' show Backend;
import 'brand.dart';
import 'domain/instance_state.dart';
import 'domain/instance_target.dart';
import 'domain/values.dart';
import 'features/instances/gallery_source.dart';
import 'features/instances/instance_visuals.dart';
import 'instance_activity.dart';
import 'l10n/locale_policy.dart';
import 'motion_overlays.dart';
import 'pane_motion.dart';
import 'presentation/manager_controls.dart';
import 'presentation/manager_text.dart';
import 'transport/frame_issue.dart';
import 'explorer_motion.dart';
import 'presentation/manager_typography.dart';

/// A screenshot has exactly the lifetime of the displayed widget. Unlike
/// assets/icons it should never outlive that widget in the shared image cache.
class _LiveResizeImage extends ResizeImage {
  const _LiveResizeImage(super.imageProvider, {super.width, super.height})
    : super(policy: ResizeImagePolicy.fit);

  @override
  void resolveStreamForKey(
    ImageConfiguration configuration,
    ImageStream stream,
    ResizeImageKey key,
    ImageErrorListener handleError,
  ) {
    if (stream.completer != null) return;
    try {
      stream.setCompleter(
        loadImage(key, PaintingBinding.instance.instantiateImageCodecWithSize),
      );
    } on Object catch (error, stack) {
      handleError(error, stack);
    }
  }
}

/// Limit PNG encoding and transfer to two in-flight visible thumbnails.
class _TileQueue {
  var _active = 0;
  final _pending = <Completer<void>>[];

  Future<T?> run<T>(
    bool Function() eligible,
    Future<T> Function() fetch,
  ) async {
    if (_active >= 2) {
      final slot = Completer<void>();
      _pending.add(slot);
      await slot.future;
    } else {
      _active++;
    }
    try {
      return eligible() ? await fetch() : null;
    } finally {
      if (_pending.isEmpty) {
        _active--;
      } else {
        _pending.removeAt(0).complete();
      }
    }
  }
}

enum _PreviewState {
  waiting,
  booting,
  manualOnly,
  unsupported,
  unavailable,
  idle,
  loading,
  ready,
}

class _InstanceTile extends StatefulWidget {
  final Json item;
  final GallerySource manager;
  final Object session;
  final _TileQueue queue;
  final _PreviewState mode;
  final InstancePower condition;
  final int revision;
  final bool selected, focused;
  final bool Function() freezePreviewSize;
  final VoidCallback select, open, openComponents;
  final ValueChanged<TapUpDetails> activate;
  final VoidCallback? power, showScreen, installApk, delete;

  final ExplorerMotion selectionMotion;

  const _InstanceTile({
    required super.key,
    required this.item,
    required this.manager,
    required this.session,
    required this.queue,
    required this.mode,
    required this.condition,
    required this.revision,
    required this.selected,
    required this.selectionMotion,
    required this.focused,
    required this.select,
    required this.activate,
    required this.freezePreviewSize,
    required this.open,
    required this.openComponents,
    required this.power,
    required this.showScreen,
    this.installApk,
    this.delete,
  });

  @override
  State<_InstanceTile> createState() => _InstanceTileState();
}

class _InstanceTileState extends State<_InstanceTile>
    with WidgetsBindingObserver {
  ImageProvider? _image;
  Uint8List? _encoded;
  (int, int)? _decodeBounds;
  DateTime? _taken;
  bool _manual = false, _captureBusy = false, _missingRuntime = false;
  String? _captureError, _previewError;
  String? _frame;
  Timer? _timer;
  int _failures = 0;
  Completer<void>? _cancel, _manualCancel;
  _PreviewState _state = _PreviewState.waiting;
  final _menu = FlyoutController();
  bool _routeCurrent = true;

  bool get _foreground =>
      !widget.manager.viewSuspended.value &&
      WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;

  bool get _requestVisible {
    if (!_foreground || !_routeCurrent || _menu.isOpen) {
      return false;
    }
    final tile = context.findRenderObject();
    final view = Scrollable.maybeOf(context)?.context.findRenderObject();
    if (tile is! RenderBox || !tile.attached || !tile.hasSize) return false;
    final viewport = view is RenderBox && view.attached && view.hasSize
        ? view.localToGlobal(Offset.zero) & view.size
        : Offset.zero & MediaQuery.sizeOf(context);
    return (tile.localToGlobal(Offset.zero) & tile.size).overlaps(viewport);
  }

  void _highlightModeChanged(FocusHighlightMode _) {
    if (mounted && widget.focused) setState(() {});
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    FocusManager.instance.addHighlightModeListener(_highlightModeChanged);
    widget.manager.viewSuspended.addListener(_presentationChanged);
    _schedule();
  }

  @override
  void didUpdateWidget(_InstanceTile oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.manager != widget.manager) {
      oldWidget.manager.viewSuspended.removeListener(_presentationChanged);
      widget.manager.viewSuspended.addListener(_presentationChanged);
    }
    final sameTarget = InstanceTarget.capture(
      oldWidget.session,
      oldWidget.item,
    ).matches(widget.session, widget.item, sameProcess: true);
    if (widget.mode != oldWidget.mode ||
        !sameTarget ||
        widget.revision != oldWidget.revision) {
      final sameRun =
          sameTarget &&
          widget.item['pid'] is int &&
          (widget.item['pid'] as int) > 0 &&
          widget.item['running'] == true;
      _schedule(keepLast: sameRun);
    } else if (_encoded == null &&
        _cancel == null &&
        widget.mode == _PreviewState.idle &&
        obj(widget.item['screencap'])['shm_ready'] == true &&
        obj(oldWidget.item['screencap'])['shm_ready'] != true) {
      // This is an optional wake hint, not permission to request a frame.
      _schedule();
    }
  }

  void _pauseFrames() {
    _manualCancel?.complete();
    _manualCancel = null;
    _captureBusy = false;
    _timer?.cancel();
    _timer = null;
    if (_cancel case final pending? when !pending.isCompleted) {
      pending.complete();
    }
    _cancel = null;
  }

  void _resumeFrames() {
    if (!_foreground ||
        !_routeCurrent ||
        widget.mode != _PreviewState.idle ||
        _state == _PreviewState.unsupported ||
        _cancel != null) {
      return;
    }
    if (_encoded == null) {
      _schedule();
    } else {
      _arm();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Nothing behind a modal needs its own periodic wake. Preserve the last
    // painted preview and resume the same normal cadence when visible again.
    final current = ModalRoute.isCurrentOf(context) ?? true;
    if (current == _routeCurrent) return;
    _routeCurrent = current;
    if (current) {
      _resumeFrames();
    } else {
      _pauseFrames();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _resumeFrames();
    } else if (_captureBusy && !widget.manager.viewSuspended.value) {
      setState(_pauseFrames);
    } else {
      _pauseFrames();
    }
  }

  void _presentationChanged() {
    if (!mounted) return;
    if (widget.manager.viewSuspended.value) {
      _pauseFrames();
      _discardDecoded();
      // Do not request a frame just to replace a hidden image. Windows has
      // already invalidated the renderer surface, and a new paint here could
      // reallocate it. Encoded bytes are retained for a fast restore.
      return;
    }
    _resumeFrames();
    setState(() {});
  }

  void _discardDecoded() {
    // The widget owns its stream; there is no cache entry to evict.
    _image = null;
    _decodeBounds = null;
  }

  ImageProvider _fitPreview(BuildContext context, BoxConstraints box) {
    final source = _encoded!;
    if (widget.freezePreviewSize() && _image != null && _decodeBounds != null) {
      return _image!;
    }
    final dpr = MediaQuery.devicePixelRatioOf(context);
    int target(double value) => value.isFinite
        ? ((value * dpr / 64).ceil() * 64).clamp(64, 8192)
        : 8192;
    final bounds = (target(box.maxWidth), target(box.maxHeight));
    if (_decodeBounds != bounds) {
      _discardDecoded();
      _decodeBounds = bounds;
      _image = _LiveResizeImage(
        MemoryImage(source),
        width: bounds.$1,
        height: bounds.$2,
      );
    }
    return _image!;
  }

  void _reset() {
    _pauseFrames();
    _discardDecoded();
    _encoded = null;
    _taken = null;
    _frame = null;
    _failures = 0;
    _manual = false;
    _captureError = null;
    _missingRuntime = false;
  }

  void _schedule({bool keepLast = false}) {
    final previous = keepLast ? _encoded : null;
    final taken = _taken, wasManual = _manual;
    _reset();
    _encoded = previous;
    if (previous != null) {
      _taken = taken;
      _manual = wasManual;
    }
    _previewError = null;
    _state = widget.mode;
    if (_state != _PreviewState.idle ||
        !_routeCurrent ||
        widget.manager.viewSuspended.value) {
      return;
    }
    _state = _PreviewState.loading;
    final cancel = _cancel = Completer<void>();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || cancel.isCompleted || !identical(_cancel, cancel)) return;
      if (_requestVisible) {
        unawaited(_load(cancel));
      } else {
        _cancel = null;
        _arm();
      }
    });
  }

  void _arm() {
    if (!mounted ||
        !_foreground ||
        !_routeCurrent ||
        widget.mode != _PreviewState.idle ||
        _state == _PreviewState.unsupported) {
      return;
    }
    _timer?.cancel();
    _timer = Timer(
      Duration(seconds: [4, 8, 16, 30][_failures.clamp(0, 3)]),
      () {
        _timer = null;
        if (!mounted ||
            !_foreground ||
            !_routeCurrent ||
            widget.mode != _PreviewState.idle ||
            _cancel != null) {
          return;
        }
        if (!_requestVisible) {
          _arm();
          return;
        }
        final cancel = _cancel = Completer<void>();
        unawaited(_load(cancel));
      },
    );
  }

  Future<void> _load(Completer<void> cancel) async {
    final index = widget.item['index'] as int;
    final client = widget.manager;
    final target = InstanceTarget.capture(widget.session, widget.item);
    bool eligible() =>
        mounted &&
        !cancel.isCompleted &&
        identical(client, widget.manager) &&
        target.matches(client.sessionKey, widget.item, sameProcess: true) &&
        widget.mode == _PreviewState.idle &&
        _requestVisible;
    try {
      final result = await widget.queue.run(
        eligible,
        () => client.galleryFrame(index, cancel.future, after: _frame),
      );
      if (result == null || !eligible()) return;
      _frame = result.frame;
      _failures = 0;
      final png = result.png;
      // A 204 is the ordinary steady state. Keep the same image provider,
      // footer and layout unless visible status actually needs clearing.
      if (png == null && !_missingRuntime && _previewError == null) return;
      setState(() {
        _missingRuntime = false;
        _previewError = null;
        if (png != null) {
          _setImage(png, manual: false);
          _state = _PreviewState.ready;
        }
      });
    } on Object catch (e) {
      if (!mounted || !eligible()) return;
      final issue = await FrameIssue.gallery(
        e,
        runtimeMissing: () => missingSharedRuntime(client.installationRoot),
      );
      if (!mounted || !eligible()) return;
      setState(() {
        _failures++;
        // A stable frame must be returned successfully on the next poll.
        _frame = null;
        _missingRuntime = issue == FrameIssue.missingRuntime;
        _previewError = switch (issue) {
          FrameIssue.booting => null,
          FrameIssue.missingRuntime => context.strings.missingSharedScreen,
          FrameIssue.retry => context.strings.captureRetry,
          _ => context.strings.errorText(e),
        };
        _state = switch (issue) {
          FrameIssue.booting => _PreviewState.booting,
          FrameIssue.unsupported => _PreviewState.unsupported,
          _ => _PreviewState.unavailable,
        };
      });
    } finally {
      if (mounted && identical(_cancel, cancel)) {
        _cancel = null;
        _arm();
      }
    }
  }

  void _setImage(Uint8List png, {required bool manual}) {
    _discardDecoded();
    _encoded = png;
    _taken = DateTime.now();
    _manual = manual;
  }

  bool get _canCapture =>
      widget.condition.phase.active &&
      widget.item['booted'] == true &&
      widget.manager.live &&
      ([
            _PreviewState.unavailable,
            _PreviewState.manualOnly,
            _PreviewState.unsupported,
          ].contains(_state) ||
          _manual);
  Future<void> _captureOnce() async {
    if (!_canCapture || _captureBusy) return;
    final cancel = _manualCancel = Completer<void>();
    final target = InstanceTarget.capture(widget.session, widget.item);
    final revision = widget.revision;
    bool current() =>
        mounted &&
        !cancel.isCompleted &&
        widget.revision == revision &&
        target.matches(
          widget.manager.sessionKey,
          widget.item,
          sameProcess: true,
        );
    setState(() {
      _captureBusy = true;
      _captureError = null;
    });
    try {
      final pixels = await runZoned(
        () => widget.manager.captureManually(widget.item['index'] as int),
        zoneValues: {Backend.pageReadCancellation: cancel.future},
      );
      if (current() && _canCapture) {
        if (widget.manager.viewSuspended.value) {
          _setImage(pixels, manual: true);
        } else {
          setState(() => _setImage(pixels, manual: true));
        }
      }
    } on Object catch (e) {
      if (mounted && current()) {
        if (widget.manager.viewSuspended.value) {
          _captureError = context.strings.errorText(e);
        } else {
          setState(() => _captureError = context.strings.errorText(e));
        }
      }
    } finally {
      if (identical(_manualCancel, cancel)) _manualCancel = null;
      if (mounted && current()) {
        if (widget.manager.viewSuspended.value) {
          _captureBusy = false;
        } else {
          setState(() => _captureBusy = false);
        }
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    FocusManager.instance.removeHighlightModeListener(_highlightModeChanged);
    widget.manager.viewSuspended.removeListener(_presentationChanged);
    _reset();
    _menu.dispose();
    super.dispose();
  }

  void showActions([Offset? position]) {
    if (_menu.isOpen || !mounted) return;
    widget.select();
    unawaited(
      _menu.showFlyout<void>(
        transitionDuration: MotionSpec.time(context, MotionSpec.flyoutIn),
        reverseTransitionDuration: MotionSpec.time(
          context,
          MotionSpec.flyoutOut,
        ),
        transitionCurve: Curves.linear,
        transitionBuilder: managerFlyoutTransition,
        position: position,
        placementMode: FlyoutPlacementMode.bottomRight,
        builder: (context) {
          MenuFlyoutItem command(
            String label,
            IconData icon,
            VoidCallback? action,
          ) => MenuFlyoutItem(
            leading: WindowsIcon(icon, size: 16),
            text: Text(label),
            onPressed: action,
          );
          final phase = widget.condition.phase;
          return MenuFlyout(
            shape: managerMenuShape(context),
            constraints: const BoxConstraints(minWidth: 164),
            items: [
              command(context.strings.manage, WindowsIcons.view, widget.open),
              const MenuFlyoutSeparator(),
              command(
                phase.creatingOutcome
                    ? context.strings.retryInitialization
                    : phase.active
                    ? context.strings.shutdownInstance
                    : context.strings.startInstance,
                phase.active ? WindowsIcons.power_button : WindowsIcons.play,
                widget.power,
              ),
              if (widget.mode == _PreviewState.idle)
                command(
                  context.strings.refreshScreen,
                  WindowsIcons.refresh,
                  () {
                    if (mounted) setState(_schedule);
                  },
                ),
              if (_canCapture)
                command(
                  context.strings.manualScreenshot,
                  WindowsIcons.tablet,
                  _captureBusy ? null : _captureOnce,
                ),
              command(
                context.strings.installApk,
                WindowsIcons.package,
                widget.installApk,
              ),
              const MenuFlyoutSeparator(),
              command(
                context.strings.deleteMenu,
                WindowsIcons.delete,
                widget.delete,
              ),
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = FluentTheme.of(context);
    final tokens = context.tokens;
    final item = widget.item, selected = widget.selected;
    final index = item['index'] as int,
        name = context.strings.instanceLabel(item);
    final phase = widget.condition.phase;
    final secondary = secondaryInk(context);
    final well = tokens.thumbnailViewportFill;
    final detail = switch (phase) {
      PowerPhase.offline => context.strings.screenAfterBoot,
      PowerPhase.starting => context.strings.waitingForAndroid,
      PowerPhase.stopping => context.strings.stoppingAndroid,
      PowerPhase.creating => context.strings.preparingAndroid,
      PowerPhase.createFailed => context.strings.openInitializationLogs,
      PowerPhase.createCanceled => context.strings.canReinitialize,
      PowerPhase.failed => context.strings.openStartupLogs,
      _ => switch (_state) {
        _PreviewState.loading => context.strings.loadingScreen,
        _PreviewState.booting => context.strings.waitingForFirstFrame,
        _PreviewState.manualOnly => context.strings.awaitingSharedFrame,
        _PreviewState.unavailable => context.strings.frameReadFailed,
        _PreviewState.unsupported => context.strings.previewUnsupported,
        _ => context.strings.awaitingScreen,
      },
    };
    final hasImage = _encoded != null && !widget.manager.viewSuspended.value;
    final strings = context.strings;
    final powerLabel = phase.changing
        ? strings.powerLabel(phase)
        : phase.creatingOutcome
        ? strings.retryInitialization
        : phase.problem
        ? strings.retry
        : phase.active
        ? strings.shutDown
        : strings.start;
    final powerIcon = phase.active
        ? WindowsIcons.power_button
        : WindowsIcons.play;
    Widget action(
      String id,
      String label,
      IconData icon,
      VoidCallback? callback, {
      String? hint,
    }) => Expanded(
      child: Tooltip(
        message: hint ?? label,
        excludeFromSemantics: true,
        child: SizedBox(
          height: 32,
          child: Button(
            key: ValueKey('instance-$id-$index'),
            style: subtleCommand(context),
            onPressed: callback,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                WindowsIcon(icon, size: 13),
                const SizedBox(width: 4),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    Widget wellMessage(String message) {
      final dotColor = tokens.placeholderDot;
      final tileFill = tokens.placeholderTileFill;
      final tileInk = tokens.placeholderTileInk;
      final showClassicPh =
          tokens.isClassic &&
          dotColor != null &&
          tileFill != null &&
          tileInk != null;
      final body = Center(
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (showClassicPh) ...[
                Container(
                  key: ValueKey('classic-ph-tile-$index'),
                  width: 52,
                  height: 52,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: tileFill,
                    borderRadius: BorderRadius.circular(15),
                    border:
                        tokens.placeholderTileRing != null &&
                            tokens.placeholderTileRing != Colors.transparent
                        ? Border.all(color: tokens.placeholderTileRing!)
                        : null,
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x4028140F),
                        blurRadius: 2,
                        offset: Offset(0, 1),
                      ),
                      BoxShadow(
                        color: Color(0x294A2C25),
                        blurRadius: 20,
                        offset: Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Text(
                    '$index',
                    style: TextStyle(
                      color: tileInk,
                      fontSize: 20,
                      fontWeight: FontWeight.w600,
                      fontVariations: ManagerTypography.semibold,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
                const SizedBox(height: 10),
              ],
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (phase.changing) ...[
                    SizedBox(
                      width: 15,
                      height: 15,
                      child:
                          widget.condition.progress == null &&
                              MotionSpec.reduced(context)
                          ? const WindowsIcon(WindowsIcons.sync, size: 13)
                          : ProgressRing(
                              value: widget.condition.progress == null
                                  ? null
                                  : widget.condition.progress! * 100,
                            ),
                    ),
                    const SizedBox(width: 8),
                  ],
                  Flexible(
                    child: Text(
                      message,
                      maxLines: _canCapture ? 2 : null,
                      overflow: _canCapture ? TextOverflow.ellipsis : null,
                      textAlign: TextAlign.center,
                      style: TextStyle(color: secondary, fontSize: 12),
                    ),
                  ),
                ],
              ),
              if (_state == _PreviewState.unavailable &&
                  _previewError != null) ...[
                const SizedBox(height: 4),
                Text(
                  _previewError!,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: secondary, fontSize: 12),
                ),
                HyperlinkButton(
                  onPressed: _missingRuntime
                      ? widget.openComponents
                      : () => setState(() => _schedule(keepLast: true)),
                  child: Text(
                    _missingRuntime
                        ? context.strings.viewEngineComponents
                        : context.strings.retryCapture,
                  ),
                ),
              ],
              if (_canCapture) ...[
                const SizedBox(height: 4),
                Button(
                  key: ValueKey('instance-manual-$index'),
                  style: subtleCommand(context),
                  onPressed: _captureBusy ? null : _captureOnce,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const WindowsIcon(WindowsIcons.tablet, size: 13),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          _captureBusy
                              ? context.strings.capturing
                              : context.strings.manualScreenshot,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
                if (_captureError != null)
                  Text(
                    _captureError!,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: TextStyle(color: secondary, fontSize: 12),
                  ),
              ],
            ],
          ),
        ),
      );
      if (!showClassicPh) {
        return ColoredBox(color: well, child: body);
      }
      return ColoredBox(
        color: well,
        child: CustomPaint(
          painter: _ClassicDotGridPainter(background: well, dotColor: dotColor),
          child: body,
        ),
      );
    }

    return Semantics(
      label: context.strings.tileAccessibility(
        index,
        name,
        context.strings.powerLabel(phase),
      ),
      selected: selected,
      button: true,
      focused: selected && widget.focused,
      onTap: widget.select,
      child: FocusBorder(
        focused:
            selected &&
            widget.focused &&
            FocusManager.instance.highlightMode ==
                FocusHighlightMode.traditional,
        renderOutside: false,
        style: FocusTheme.of(context).merge(
          FocusThemeData(borderRadius: BorderRadius.circular(tokens.cardRadius)),
        ),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: tokens.cardFill,
            borderRadius: BorderRadius.circular(tokens.cardRadius),
            border: Border.all(
              color: tokens.highContrast && selected
                  ? theme.accentColor.defaultBrushFor(theme.brightness)
                  : tokens.cardStroke,
              width: tokens.strokeWidth,
            ),
            boxShadow: tokens.cardShadows,
          ),
          child: InstanceHit(
            selected: selected,
            selectionId: index,
            selectionMotion: widget.selectionMotion,
            gallery: true,
            onTap: widget.activate,
            onSecondaryTap: (details) => showActions(details.globalPosition),
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                tokens.isClassic ? 8 : 6,
                tokens.isClassic ? 8 : 6,
                tokens.isClassic ? 8 : 6,
                2,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: DecoratedBox(
                      position: DecorationPosition.foreground,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(
                          tokens.isClassic ? 8 : 4,
                        ),
                        border: Border.all(
                          color: tokens.thumbnailViewportBorder,
                          width: tokens.strokeWidth,
                        ),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(
                          tokens.isClassic ? 8 : 4,
                        ),
                        child: !hasImage
                            ? wellMessage(detail)
                            : ColoredBox(
                                color: tokens.videoViewportFill,
                                child: LayoutBuilder(
                                  builder: (context, bounds) => Image(
                                    key: ValueKey('gallery-picture-$index'),
                                    image: _fitPreview(context, bounds),
                                    fit: BoxFit.contain,
                                    gaplessPlayback: true,
                                    semanticLabel: _manual
                                        ? context.strings.manualNotLive
                                        : context.strings.emulatorSnapshot,
                                    errorBuilder: (_, _, _) => wellMessage(
                                      context.strings.frameDecodeFailed,
                                    ),
                                  ),
                                ),
                              ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  SizedBox(
                    key: ValueKey('tile-footer-$index'),
                    height: 49,
                    child: Row(
                      children: [
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Tooltip(
                                message:
                                    '#$index · $name · ${context.strings.engineLabel(item)}',
                                child: Text(
                                  name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    fontVariations: ManagerTypography.semibold,
                                  ),
                                ),
                              ),
                              if (widget.manager.activityFor(
                                    item,
                                    widget.condition,
                                  )
                                  case final activity?)
                                InstanceStep(activity: activity)
                              else if (_previewError != null && hasImage)
                                Tooltip(
                                  message: _previewError!,
                                  child: Text(
                                    context.strings.lastFrameStale,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: secondary,
                                    ),
                                  ),
                                )
                              else if (_manual && hasImage)
                                Tooltip(
                                  message: _taken == null
                                      ? context.strings.manualNotLive
                                      : context.strings.manualSnapshotTime(
                                          _taken!
                                              .toLocal()
                                              .toString()
                                              .substring(11, 19),
                                        ),
                                  child: Text(
                                    context.strings.manualScreenshot,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: secondary,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          fit: FlexFit.loose,
                          flex: 0,
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 88),
                            child: PowerMark(widget.condition),
                          ),
                        ),
                        FlyoutTarget(
                          controller: _menu,
                          child: Tooltip(
                            message: context.strings.moreActions,
                            child: SizedBox(
                              width: 29,
                              height: 32,
                              child: IconButton(
                                icon: const WindowsIcon(
                                  WindowsIcons.more,
                                  size: 14,
                                ),
                                onPressed: showActions,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      action('power', powerLabel, powerIcon, widget.power),
                      const SizedBox(width: 8),
                      action(
                        'show',
                        strings.viewScreen,
                        WindowsIcons.camera,
                        widget.showScreen,
                        hint: widget.showScreen == null
                            ? phase == PowerPhase.online
                                  ? strings.previewUnsupported
                                  : detail
                            : null,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// An explicit neutral placeholder, not a fake Android wallpaper or cached desktop.

/// Keyboard actions and the thumbnail queue belong to one gallery, not to
/// global integer keys. Two managers can independently show the same index.
final class GalleryController {
  final _queue = _TileQueue();
  final _anchors = <int, GlobalKey<_InstanceTileState>>{};
  GlobalKey<_InstanceTileState> _key(int index) =>
      _anchors.putIfAbsent(index, GlobalKey<_InstanceTileState>.new);
  void showActions(int index) => _anchors[index]?.currentState?.showActions();
}

final class GalleryGeometry {
  const GalleryGeometry._(this.columns, this.extent);
  final int columns;
  final double extent;
  static const gap = 10.0, pad = 16.0;

  factory GalleryGeometry.layout(double width, double heightBasis) {
    final count = ((width - 2 * pad + gap) / (310 + gap)).floor().clamp(1, 5);
    final cell = (heightBasis - 2 * pad - (count - 1) * gap) / count;
    return GalleryGeometry._(
      count,
      ((cell - 12) * 9 / 16).clamp(148.0, 345.0) + 97,
    );
  }
  double top(int offset) => 8 + (offset ~/ columns) * (extent + gap);
  double cellWidth(double width) =>
      (width - 2 * pad - (columns - 1) * gap) / columns;
  double markerLeft(double width, int offset) {
    final cell = cellWidth(width);
    return pad + (offset % columns) * (cell + gap) + (cell - 28) / 2;
  }
}

/// Receives an immutable view of the current projection and typed intents.
/// Navigation, filter state and destructive decisions stay outside the grid.
class GalleryGrid extends StatelessWidget {
  const GalleryGrid({
    super.key,
    required this.rows,
    required this.selected,
    required this.selectionMotion,
    required this.geometry,
    required this.source,
    required this.controller,
    required this.scroll,
    required this.focused,
    required this.revision,
    required this.onSelect,
    required this.onActivate,
    required this.freezePreviewSize,
    required this.onOpen,
    required this.onShowScreen,
    required this.onComponents,
    required this.powerAction,
    this.onInstallApk,
    this.onDelete,
  });
  final List<Json> rows;
  final int? selected;
  final ExplorerMotion selectionMotion;
  final GalleryGeometry geometry;
  final GallerySource source;
  final GalleryController controller;
  final ScrollController scroll;
  final bool focused;
  final int revision;
  final bool Function() freezePreviewSize;
  final ValueChanged<int> onSelect, onOpen, onShowScreen;
  final ValueChanged<String> onComponents;
  final void Function(int, TapUpDetails) onActivate;
  final VoidCallback? Function(Json) powerAction;
  final VoidCallback? Function(Json)? onInstallApk;
  final VoidCallback? Function(Json)? onDelete;

  _PreviewState _mode(Json row, InstancePower power) {
    if (!source.live || row['running'] != true) return _PreviewState.waiting;
    if (!allowed(row, 'known')) return _PreviewState.unsupported;
    if (power.phase != PowerPhase.online || row['status'] != 'online') {
      return row['status'] == 'starting'
          ? _PreviewState.booting
          : _PreviewState.waiting;
    }
    return _PreviewState.idle;
  }

  @override
  Widget build(BuildContext context) => GridView.builder(
    key: const ValueKey('instance-tile-grid'),
    controller: scroll,
    padding: const EdgeInsets.fromLTRB(
      GalleryGeometry.pad,
      8,
      GalleryGeometry.pad,
      12,
    ),
    scrollCacheExtent: const ScrollCacheExtent.pixels(0),
    itemCount: rows.length,
    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
      crossAxisCount: geometry.columns,
      mainAxisExtent: geometry.extent,
      mainAxisSpacing: GalleryGeometry.gap,
      crossAxisSpacing: GalleryGeometry.gap,
    ),
    findChildIndexCallback: (key) {
      final p = rows.indexWhere((e) => controller._anchors[e['index']] == key);
      return p < 0 ? null : p;
    },
    itemBuilder: (_, offset) {
      final row = rows[offset], index = row['index'] as int;
      final power = source.power(row);
      final mode = _mode(row, power);
      return _InstanceTile(
        key: controller._key(index),
        item: row,
        manager: source,
        session: source.sessionKey,
        queue: controller._queue,
        mode: mode,
        condition: power,
        revision: revision,
        selected: index == selected,
        selectionMotion: selectionMotion,
        focused: focused,
        select: () => onSelect(index),
        activate: (tap) => onActivate(index, tap),
        freezePreviewSize: freezePreviewSize,
        open: () => onOpen(index),
        openComponents: () =>
            onComponents(row['engine'] == 'next' ? 'next' : 'classic'),
        power: powerAction(row),
        showScreen: mode == _PreviewState.idle
            ? () => onShowScreen(index)
            : null,
        installApk: onInstallApk?.call(row),
        delete: onDelete?.call(row),
      );
    },
  );
}

/// 1:1 recreation of ModAVDManager `.ph` 14x14 radial dot grid with soft
/// center vignette behind the cocoa number tile.
class _ClassicDotGridPainter extends CustomPainter {
  const _ClassicDotGridPainter({
    required this.background,
    required this.dotColor,
  });

  final Color background;
  final Color dotColor;

  @override
  void paint(Canvas canvas, Size size) {
    const spacing = 14.0;
    const radius = 1.1;
    final dotPaint = Paint()..color = dotColor;
    for (var y = spacing / 2; y < size.height; y += spacing) {
      for (var x = spacing / 2; x < size.width; x += spacing) {
        canvas.drawCircle(Offset(x, y), radius, dotPaint);
      }
    }
    final rect = Offset.zero & size;
    final vignette = Paint()
      ..shader = RadialGradient(
        colors: [background, background.withValues(alpha: 0)],
        stops: const [0.30, 1.0],
        radius: 0.58,
      ).createShader(rect);
    canvas.drawRect(rect, vignette);
  }

  @override
  bool shouldRepaint(_ClassicDotGridPainter oldDelegate) =>
      oldDelegate.background != background || oldDelegate.dotColor != dotColor;
}
