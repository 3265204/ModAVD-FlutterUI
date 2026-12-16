import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';

const liveViewerMaxWidth = 840.0;
const liveViewerAspect = 16 / 9;

/// Layout and input always use the original emulator coordinates. The decode
/// target is independent: a texture only needs enough pixels for the viewer.
final class LiveFrameFit {
  const LiveFrameFit(this.width, this.height, this.turns)
    : assert(width > 0),
      assert(height > 0);

  final int width, height, turns;

  Size get orientedSource => turns.isOdd
      ? Size(height.toDouble(), width.toDouble())
      : Size(width.toDouble(), height.toDouble());

  Size fit(Size viewport) =>
      applyBoxFit(BoxFit.contain, orientedSource, viewport).destination;

  Offset? tapInSource(Offset local, Size displayed) {
    if (displayed.isEmpty ||
        !local.isFinite ||
        local.dx < 0 ||
        local.dy < 0 ||
        local.dx >= displayed.width ||
        local.dy >= displayed.height) {
      return null;
    }
    final source = orientedSource;
    return Offset(
      (local.dx * source.width / displayed.width).floorToDouble(),
      (local.dy * source.height / displayed.height).floorToDouble(),
    );
  }

  ({int width, int height}) textureFor(double devicePixelRatio) {
    if (!devicePixelRatio.isFinite || devicePixelRatio <= 0) {
      return (width: width, height: height);
    }
    final maxW = liveViewerMaxWidth * devicePixelRatio;
    final fitted = fit(Size(maxW, maxW / liveViewerAspect));
    final physical = turns.isOdd ? Size(fitted.height, fitted.width) : fitted;
    // Round up the longest edge, never upsample. Use the dialog's maximum
    // extent so a normal resize will not trigger a re-decode of a still frame.
    final wide = width >= height;
    final longEdge = wide ? width : height;
    final limit = wide ? physical.width : physical.height;
    final target = math.min(longEdge, math.max(1, (limit / 64).ceil() * 64));
    if (target >= longEdge) return (width: width, height: height);
    return wide
        ? (width: target, height: math.max(1, (height * target / width).ceil()))
        : (
            width: math.max(1, (width * target / height).ceil()),
            height: target,
          );
  }
}

typedef DecodedViewerFrame = ({ui.Image image, LiveFrameFit fit});

/// Older managers return PNG rather than raw RGBA. Keep the original
/// dimensions for input, but don't retain pixels outside the dialog's budget.
Future<DecodedViewerFrame> decodePngPreview(
  Uint8List bytes,
  double devicePixelRatio,
) async {
  final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
  try {
    final descriptor = await ui.ImageDescriptor.encoded(buffer);
    try {
      final fit = LiveFrameFit(descriptor.width, descriptor.height, 0);
      final image = await _decodeViewerFrame(
        descriptor,
        fit.textureFor(devicePixelRatio),
      );
      return (image: image, fit: fit);
    } finally {
      descriptor.dispose();
    }
  } finally {
    buffer.dispose();
  }
}

/// Resize the actual retained texture, not just the widget drawing it.
Future<ui.Image> decodeRawPreview(
  Uint8List bytes, {
  required LiveFrameFit fit,
  required int stride,
  required ({int width, int height}) target,
}) async {
  final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
  try {
    final descriptor = ui.ImageDescriptor.raw(
      buffer,
      width: fit.width,
      height: fit.height,
      rowBytes: stride,
      pixelFormat: ui.PixelFormat.rgba8888,
    );
    try {
      return await _decodeViewerFrame(descriptor, target);
    } finally {
      descriptor.dispose();
    }
  } finally {
    buffer.dispose();
  }
}

Future<ui.Image> _decodeViewerFrame(
  ui.ImageDescriptor descriptor,
  ({int width, int height}) target,
) async {
  final codec = await descriptor.instantiateCodec(
    targetWidth: target.width,
    targetHeight: target.height,
  );
  try {
    return (await codec.getNextFrame()).image;
  } finally {
    codec.dispose();
  }
}
