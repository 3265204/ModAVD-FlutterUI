import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart'
    show OffsetLayer, RenderBox, RenderRepaintBoundary;
import 'package:flutter/widgets.dart';

class WorkspacePaintBoundary extends SingleChildRenderObjectWidget {
  const WorkspacePaintBoundary({super.key, required super.child});

  @override
  WorkspacePaintRender createRenderObject(BuildContext context) =>
      WorkspacePaintRender();
}

class WorkspacePaintRender extends RenderRepaintBoundary {
  ui.Image? carry(Rect localBounds, double ratio) {
    final painted = layer;
    if (painted is! OffsetLayer || !painted.attached) return null;
    return painted.toImageSync(localBounds, pixelRatio: ratio);
  }
}

/// A single short-lived painted body, not a second page or a screen capture.
/// The bitmap is clipped to the workspace viewport and never written to disk.
class WorkspacePaintFrame {
  const WorkspacePaintFrame(this.image, this.area, this.layoutHeight);

  final ui.Image image;
  final Rect area;
  final double layoutHeight;

  static WorkspacePaintFrame? read(GlobalKey viewport, GlobalKey? source) {
    final root = viewport.currentContext?.findRenderObject();
    final body = source?.currentContext?.findRenderObject();
    if (root is! RenderBox ||
        body is! WorkspacePaintRender ||
        !root.hasSize ||
        !body.hasSize ||
        !body.attached) {
      return null;
    }
    final offset = body.localToGlobal(Offset.zero, ancestor: root);
    if (!offset.isFinite) return null;
    final visible = (offset & body.size).intersect(Offset.zero & root.size);
    if (visible.isEmpty) return null;
    // Cap this one ephemeral layer even if the Settings window is maximized.
    final ratio = math.min(
      1.0,
      math.min(1200 / visible.width, 800 / visible.height),
    );
    try {
      final image = body.carry(visible.shift(-offset), ratio);
      return image == null
          ? null
          : WorkspacePaintFrame(image, visible, body.size.height);
    } on Object {
      return null;
    }
  }
}

class WorkspaceExitPainter extends CustomPainter {
  const WorkspaceExitPainter({
    required this.frame,
    required this.viewport,
    required this.anchor,
    required this.dx,
    required this.opacity,
  });

  final WorkspacePaintFrame frame;
  final GlobalKey viewport, anchor;
  final double dx, opacity;

  @override
  void paint(Canvas canvas, Size size) {
    final shell = viewport.currentContext?.findRenderObject();
    final body = anchor.currentContext?.findRenderObject();
    if (shell is! RenderBox || body is! RenderBox || !body.hasSize) return;
    final next = body.localToGlobal(Offset.zero, ancestor: shell);
    if (!next.isFinite) return;
    canvas
      ..save()
      ..clipRect(
        Rect.fromLTRB(
          -next.dx,
          0,
          shell.size.width - next.dx,
          math.max(0.0, shell.size.height - next.dy),
        ),
      )
      ..drawImageRect(
        frame.image,
        Rect.fromLTWH(
          0,
          0,
          frame.image.width.toDouble(),
          frame.image.height.toDouble(),
        ),
        frame.area.shift(Offset(dx, 0) - next),
        Paint()
          ..filterQuality = ui.FilterQuality.low
          ..color = const ui.Color.fromARGB(
            255,
            255,
            255,
            255,
          ).withValues(alpha: opacity),
      )
      ..restore();
  }

  @override
  bool shouldRepaint(WorkspaceExitPainter oldDelegate) =>
      oldDelegate.frame != frame ||
      oldDelegate.dx != dx ||
      oldDelegate.opacity != opacity;
}
