import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:modavd_fluent/backend.dart';
import 'package:modavd_fluent/live_viewer.dart';
import 'package:modavd_fluent/main.dart';
import 'package:modavd_fluent/presentation/live_frame_fit.dart';

import '../tool/motion_preview.dart';

class _ReadOnlyScreenFixture extends MotionPreviewManager {
  _ReadOnlyScreenFixture({Uint8List? still})
    : screen = _ScreenFrames(still),
      super(probeFrames: false) {
    instances = [
      {
        ...instances.first,
        'pid': 740,
        'status': 'online',
        'running': true,
        'booted': true,
      },
    ];
  }

  final _ScreenFrames screen;

  @override
  Backend get api => screen;

  @override
  void dispose() {
    screen.close();
    super.dispose();
  }
}

class _ScreenFrames extends Backend {
  _ScreenFrames(this.still)
    : super.forLoopback(
        Session.parse('isolated-picture-test', {
          'root': 'isolated-picture-test',
          'pid': 740,
          'port': 1,
          'url': 'http://127.0.0.1:1/',
          'token': List.filled(64, '0').join(),
        }),
        () async => true,
      );

  static final _twoPixels = base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAIAAAABCAIAAAB7QOjdAAAAD0lEQVR4nGNgiN/BEL8DAAY4Ai/VBmROAAAAAElFTkSuQmCC',
  );
  final Uint8List? still;
  final requests = <String?>[];
  final input = <Json>[];

  @override
  Future<PreviewFrame> galleryFrame(
    int index,
    Future<void>? canceled, {
    String? after,
  }) async {
    requests.add(after);
    if (still != null) {
      return (png: after == null ? still : null, frame: 'still');
    }
    return (png: _twoPixels, frame: 'test-${requests.length}');
  }

  @override
  Future<Json> post(String route, [Object? body]) async {
    if (route != '/instances/0/input' || body is! Json) {
      throw StateError('The synthetic fixture has no side effects');
    }
    input.add(body);
    return {};
  }
}

void main() {
  test(
    'texture size is bounded to painted pixels without altering tap mapping',
    () {
      const native = LiveFrameFit(1080, 1920, 0);
      final full = 1080 * 1920;
      final texture = native.textureFor(1.25);
      expect(texture, (width: 360, height: 640));
      expect(texture.width * texture.height / full, closeTo(1 / 9, .002));
      final layout = native.fit(const Size(840, 472.5));
      expect(layout.height, 472.5);
      expect(
        native.tapInSource(Offset(layout.width / 2, layout.height / 2), layout),
        const Offset(540, 960),
      );
      expect(native.tapInSource(Offset(layout.width, 0), layout), isNull);

      const rotated = LiveFrameFit(1080, 1920, -1);
      final horizontal = rotated.fit(const Size(840, 472.5));
      expect(horizontal, const Size(840, 472.5));
      expect(rotated.textureFor(1.25), (width: 612, height: 1088));
      expect(
        rotated.tapInSource(const Offset(420, 236.25), horizontal),
        const Offset(960, 540),
      );
      const tiny = LiveFrameFit(200, 100, 0);
      expect(tiny.textureFor(1), (width: 200, height: 100));
    },
  );

  testWidgets('Flutter decoder keeps a smaller actual RGBA texture', (t) async {
    final result = await t.runAsync(() async {
      const fit = LiveFrameFit(1080, 1920, 0);
      final bytes = Uint8List(1080 * 1920 * 4);
      final original = await decodeRawPreview(
        bytes,
        fit: fit,
        stride: 1080 * 4,
        target: (width: fit.width, height: fit.height),
      );
      try {
        final resized = await decodeRawPreview(
          bytes,
          fit: fit,
          stride: 1080 * 4,
          target: fit.textureFor(1.25),
        );
        try {
          return (
            original.width * original.height * 4,
            resized.width * resized.height * 4,
            resized.width,
            resized.height,
          );
        } finally {
          resized.dispose();
        }
      } finally {
        original.dispose();
      }
    });
    expect(result, (8294400, 921600, 360, 640));
  });

  testWidgets('new frames paint but never rebuild the open viewer dialog', (
    t,
  ) async {
    final m = _ReadOnlyScreenFixture();
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await t.pumpWidget(Launcher(manager: m));
    await t.pumpAndSettle();
    final shell = t.state<ShellState>(find.byType(Shell));
    final completion = shell.openLiveViewer(0);
    final view = find.byType(LiveViewer);
    final picture = find.descendant(of: view, matching: find.byType(RawImage));
    Future<void> decode() async {
      for (var i = 0; i < 5; i++) {
        await t.pump();
        await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 5)),
        );
      }
    }

    await t.pump();
    await t.pump(const Duration(milliseconds: 250));
    await decode();
    expect(picture, findsOneWidget);
    final dialog = find.descendant(
      of: view,
      matching: find.byType(ContentDialog),
    );
    final first = t.widget<ContentDialog>(dialog);
    final oldPixels = t.widget<RawImage>(picture).image;
    expect(m.screen.requests, [null]);
    await t.pump(const Duration(milliseconds: 2500));
    await decode();
    expect(m.screen.requests, [null, 'test-1']);
    expect(t.widget<ContentDialog>(dialog), same(first));
    expect(t.widget<RawImage>(picture).image, isNot(same(oldPixels)));
    await t.tapAt(t.getCenter(picture));
    await t.pump();
    expect(m.screen.input, [
      {'type': 'tap', 'x': 1, 'y': 0},
    ]);
    await t.tap(
      find.descendant(of: view, matching: find.text(shell.strings.close)),
    );
    await t.pumpAndSettle();
    await completion;
    await t.pumpWidget(const SizedBox.shrink());
    expect(t.takeException(), isNull);
  });

  testWidgets(
    '4K PNG viewer uses screen-sized pixels and original coordinates',
    (t) async {
      final still = await t.runAsync(() async {
        final recorder = ui.PictureRecorder();
        Canvas(recorder).drawColor(const Color(0xff1462a5), BlendMode.src);
        final picture = recorder.endRecording();
        try {
          final image = await picture.toImage(3840, 2160);
          try {
            final data = (await image.toByteData(
              format: ui.ImageByteFormat.png,
            ))!;
            return Uint8List.sublistView(data);
          } finally {
            image.dispose();
          }
        } finally {
          picture.dispose();
        }
      });
      final m = _ReadOnlyScreenFixture(still: still!);
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = const Size(1400, 1000);
      addTearDown(t.view.resetDevicePixelRatio);
      addTearDown(t.view.resetPhysicalSize);
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await t.pumpWidget(Launcher(manager: m));
      await t.pumpAndSettle();
      final shell = t.state<ShellState>(find.byType(Shell));
      final completion = shell.openLiveViewer(0);
      final view = find.byType(LiveViewer);
      final picture = find.descendant(
        of: view,
        matching: find.byType(RawImage),
      );

      Future<void> waitForTexture({ui.Image? replacing}) async {
        for (var i = 0; i < 30; i++) {
          await t.pump();
          if (picture.evaluate().isNotEmpty &&
              t.widget<RawImage>(picture).image != replacing) {
            return;
          }
          await t.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 5)),
          );
        }
      }

      await t.pump();
      await t.pump(const Duration(milliseconds: 250));
      await waitForTexture();
      final old = t.widget<RawImage>(picture).image!;
      expect((old.width, old.height), (896, 504));
      expect(m.screen.requests, [null]);
      await t.pump(const Duration(milliseconds: 2500));
      expect(m.screen.requests, [null, 'still']);
      expect(t.widget<RawImage>(picture).image, same(old));
      t.view.devicePixelRatio = 2;
      t.view.physicalSize = const Size(2800, 2000);
      await t.pump();
      expect(m.screen.requests, hasLength(2));
      await t.pump(const Duration(milliseconds: 2500));
      await waitForTexture(replacing: old);
      final highDpi = t.widget<RawImage>(picture).image!;
      expect((highDpi.width, highDpi.height), (1728, 972));
      expect(m.screen.requests, [null, 'still', null]);
      expect(old.debugGetOpenHandleStackTraces(), isEmpty);

      // A brief crossing between monitors must not replace a usable frame.
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = const Size(1400, 1000);
      await t.pump(const Duration(milliseconds: 100));
      expect(t.widget<RawImage>(picture).image, same(highDpi));
      t.view.devicePixelRatio = 2;
      t.view.physicalSize = const Size(2800, 2000);
      await t.pump();
      await t.pump(const Duration(milliseconds: 2500));
      expect(m.screen.requests, [null, 'still', null, 'still']);
      expect(t.widget<RawImage>(picture).image, same(highDpi));

      t.view.devicePixelRatio = 1;
      t.view.physicalSize = const Size(1400, 1000);
      await t.pump();
      expect(m.screen.requests, hasLength(4));
      expect(t.widget<RawImage>(picture).image, same(highDpi));
      await t.pump(const Duration(milliseconds: 2500));
      await waitForTexture(replacing: highDpi);
      final lowDpi = t.widget<RawImage>(picture).image!;
      expect((lowDpi.width, lowDpi.height), (896, 504));
      expect(m.screen.requests, [null, 'still', null, 'still', null]);
      expect(highDpi.debugGetOpenHandleStackTraces(), isEmpty);
      await t.pump(const Duration(milliseconds: 2500));
      expect(m.screen.requests, [null, 'still', null, 'still', null, 'still']);
      expect(t.widget<RawImage>(picture).image, same(lowDpi));

      await t.tapAt(t.getCenter(picture));
      await t.pump();
      final tap = m.screen.input.single;
      expect(tap['type'], 'tap');
      expect(tap['x'], closeTo(1920, 1));
      expect(tap['y'], closeTo(1080, 1));
      await t.tap(
        find.descendant(of: view, matching: find.text(shell.strings.close)),
      );
      await t.pumpAndSettle();
      await completion;
      expect(lowDpi.debugGetOpenHandleStackTraces(), isEmpty);
      await t.pumpWidget(const SizedBox.shrink());
      m.dispose();
      expect(t.takeException(), isNull);
    },
  );
}
