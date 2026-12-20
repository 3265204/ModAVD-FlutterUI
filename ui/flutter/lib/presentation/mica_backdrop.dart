import 'dart:io';
import 'dart:ui' show ImageFilter;

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:fluent_ui/fluent_ui.dart';

/// Where the window sits on its monitor, in physical pixels. The native runner
/// reports it so the wallpaper can be drawn at the matching offset.
@immutable
class MicaGeometry {
  const MicaGeometry({
    required this.originX,
    required this.originY,
    required this.monitorX,
    required this.monitorY,
    required this.monitorWidth,
    required this.monitorHeight,
  });

  final int originX, originY, monitorX, monitorY, monitorWidth, monitorHeight;

  static MicaGeometry? parse(Object? raw) {
    if (raw is! List || raw.length < 6 || raw.any((e) => e is! int)) {
      return null;
    }
    final v = raw.cast<int>();
    if (v[4] <= 0 || v[5] <= 0) return null;
    return MicaGeometry(
      originX: v[0],
      originY: v[1],
      monitorX: v[2],
      monitorY: v[3],
      monitorWidth: v[4],
      monitorHeight: v[5],
    );
  }

  @override
  bool operator ==(Object other) =>
      other is MicaGeometry &&
      originX == other.originX &&
      originY == other.originY &&
      monitorX == other.monitorX &&
      monitorY == other.monitorY &&
      monitorWidth == other.monitorWidth &&
      monitorHeight == other.monitorHeight;

  @override
  int get hashCode => Object.hash(
    originX,
    originY,
    monitorX,
    monitorY,
    monitorWidth,
    monitorHeight,
  );
}

/// Mica Base replicated using Microsoft's WinUI 3 MicaController recipe:
///   1. Desktop wallpaper heavily blurred (aligned to window position).
///   2. Luminosity blend (`BlendMode.luminosity`, opacity 1.0) using the theme
///      tint color so black or neon wallpaper regions stay even & matte.
///   3. Normal tint overlay (`TintOpacity`: 0.50 light / 0.80 dark).
///   4. Solid fallback color when the window is inactive.
/// Drawn entirely in Flutter so Win32 window animations, rounded corners,
/// Snap Layouts and caption buttons remain untouched.
class MicaBackdrop extends StatelessWidget {
  const MicaBackdrop({
    super.key,
    required this.path,
    required this.geometry,
    required this.base,
    required this.dark,
    required this.active,
    required this.child,
  });

  final String? path;
  final ValueListenable<MicaGeometry?> geometry;
  final Color base;
  final bool dark, active;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final scale = MediaQuery.devicePixelRatioOf(context);
    final reduced = MediaQuery.disableAnimationsOf(context);
    final tintColor = dark ? const Color(0xFF202020) : const Color(0xFFF3F3F3);
    // Official Windows 11 MicaController Base TintOpacity values.
    final tintOverlay = tintColor.withValues(alpha: dark ? 0.80 : 0.50);
    return Stack(
      fit: StackFit.expand,
      children: [
        ColoredBox(color: tintColor),
        if (path != null)
          AnimatedOpacity(
            opacity: active ? 1.0 : 0.0,
            duration: reduced
                ? Duration.zero
                : const Duration(milliseconds: 180),
            curve: Curves.easeOutCubic,
            child: Stack(
              fit: StackFit.expand,
              children: [
                ValueListenableBuilder<MicaGeometry?>(
                  valueListenable: geometry,
                  builder: (context, g, _) {
                    if (g == null) return const SizedBox.shrink();
                    final width = g.monitorWidth / scale;
                    final height = g.monitorHeight / scale;
                    return ClipRect(
                      child: OverflowBox(
                        alignment: Alignment.topLeft,
                        minWidth: width,
                        maxWidth: width,
                        minHeight: height,
                        maxHeight: height,
                        child: Transform.translate(
                          offset: Offset(
                            -(g.originX - g.monitorX) / scale,
                            -(g.originY - g.monitorY) / scale,
                          ),
                          child: RepaintBoundary(
                            child: ColorFiltered(
                              // Skia ColorFilter.mode(src, luminosity) computes
                              // SetLum(dst_wallpaper, Lum(src_tint)), matching
                              // WinUI 3 LuminosityOpacity = 1.0.
                              colorFilter: ColorFilter.mode(
                                tintColor,
                                BlendMode.luminosity,
                              ),
                              child: ImageFiltered(
                                imageFilter: ImageFilter.blur(
                                  sigmaX: 80,
                                  sigmaY: 80,
                                  tileMode: TileMode.clamp,
                                ),
                                child: _Wallpaper(
                                  path: path!,
                                  width: width,
                                  height: height,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
                ColoredBox(color: tintOverlay),
              ],
            ),
          ),
        child,
      ],
    );
  }
}

class _Wallpaper extends StatelessWidget {
  const _Wallpaper({
    required this.path,
    required this.width,
    required this.height,
  });

  final String path;
  final double width, height;

  @override
  Widget build(BuildContext context) => Image(
    image: ResizeImage(FileImage(File(path)), width: 128),
    width: width,
    height: height,
    fit: BoxFit.cover,
    filterQuality: FilterQuality.high,
    gaplessPlayback: true,
    errorBuilder: (_, _, _) => const SizedBox.shrink(),
  );
}
