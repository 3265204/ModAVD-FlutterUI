// Isolated Windows Profile heap fixture; never package this target.
// Build --profile -t tool/windows_heap_bench.dart. Run with --heap [--snapshot | --attribute].
import 'dart:async';
import 'dart:convert';
import 'dart:developer';
import 'dart:io';
import 'dart:isolate';
import 'dart:ui' as ui;

import 'package:fluent_ui/fluent_ui.dart' show FluentApp, ScaffoldPage;
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart' show RenderImage;
import 'package:modavd_fluent/brand.dart';
import 'package:modavd_fluent/live_viewer.dart' show LiveViewer;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:modavd_fluent/backend.dart';
import 'package:modavd_fluent/main.dart' show Device, Launcher, ShellState;
import 'package:modavd_fluent/presentation/navigation.dart';

import 'windows_frame_bench.dart' show FrameFixture;

const _timeout = Duration(seconds: 5);
typedef _Json = Map<String, dynamic>;

class _Model extends FrameFixture {
  _Model(super.image) : viewer = _Screen(image);
  final _Screen viewer;
  @override
  Backend get api => viewer;
  @override
  void dispose() {
    viewer.close();
    super.dispose();
  }
}

class _Screen extends Backend {
  _Screen(this.bytes)
    : super(
        Session.parse('heap-fixture', {
          'root': 'heap-fixture',
          'pid': 1,
          'port': 1,
          'url': 'http://127.0.0.1:1/',
          'token': List.filled(64, '0').join(),
        }),
      );
  final Uint8List bytes;
  int reads = 0, pictures = 0;

  @override
  Future<dynamic> request(
    String method,
    String route, {
    Object? body,
    Map<String, dynamic>? query,
    List<String>? files,
    String field = 'file',
    Uint8List? raw,
    bool binary = false,
    bool plain = false,
  }) async {
    if (method != 'GET') throw UnsupportedError('Offline read-only fixture');
    return <String, dynamic>{};
  }

  @override
  Future<PreviewFrame> galleryFrame(
    int index,
    Future<void>? canceled, {
    String? after,
  }) async {
    reads++;
    if (after == null) pictures++;
    return (png: after == null ? bytes : null, frame: 'heap-fixture');
  }
}

Future<Uint8List> _picture() async {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  for (var i = 0; i < 20; i++) {
    canvas.drawRect(
      Rect.fromLTWH(0, 96.0 * i, 1080, 96),
      Paint()..color = Color(0xff141412 + i * 0x060808),
    );
  }
  final picture = recorder.endRecording();
  try {
    final image = await picture.toImage(1080, 1920);
    try {
      return Uint8List.sublistView(
        (await image.toByteData(format: ui.ImageByteFormat.png))!,
      );
    } finally {
      image.dispose();
    }
  } finally {
    picture.dispose();
  }
}

class _Connection {
  _Connection(this.socket, this.isolateId) {
    listener = socket.listen(_receive);
  }

  final WebSocket socket;
  final String isolateId;
  late final StreamSubscription<dynamic> listener;
  int seq = 0;
  final waiting = <int, Completer<_Json>>{};
  void Function(Uint8List bytes, bool last)? chunk;

  void _receive(dynamic input) {
    if (input is String) {
      final message = jsonDecode(input) as _Json;
      final next = waiting.remove(message['id']);
      if (next == null) return;
      final result = message['result'];
      if (result is _Json) {
        next.complete(result);
      } else {
        next.completeError(StateError('VM service rejected the request'));
      }
      return;
    }
    if (chunk == null || input is! Uint8List || input.length < 4) return;
    final offset = ByteData.sublistView(input).getUint32(0, Endian.little);
    if (offset <= 4 || offset > input.length) return;
    final meta =
        jsonDecode(utf8.decode(Uint8List.sublistView(input, 4, offset)))
            as _Json;
    final params = meta['params'];
    if (params is! _Json || params['streamId'] != 'HeapSnapshot') return;
    chunk!(
      Uint8List.sublistView(input, offset),
      params['event']['last'] == true,
    );
  }

  Future<_Json> call(String method, [_Json params = const {}]) {
    final id = ++seq;
    final result = waiting[id] = Completer<_Json>();
    socket.add(
      jsonEncode({
        'jsonrpc': '2.0',
        'id': id,
        'method': method,
        'params': params,
      }),
    );
    return result.future
        .timeout(_timeout)
        .whenComplete(() => waiting.remove(id));
  }

  Future<_Json> sample() async {
    final res = await call('getAllocationProfile', {
      'isolateId': isolateId,
      'gc': true,
    });
    final mem = res['memoryUsage'] as _Json;
    final classes = <_Json>[
      for (final row in (res['members'] as List).cast<_Json>())
        if ((row['instancesCurrent'] as int? ?? 0) > 0)
          {
            'class': row['class']['name'],
            'cid': row['class']['id'],
            'bytes': row['bytesCurrent'] as int? ?? 0,
            'n': row['instancesCurrent'],
          },
    ]..sort((a, b) => (b['bytes'] as int).compareTo(a['bytes'] as int));
    return {
      'dartUsed': mem['heapUsage'],
      'dartCapacity': mem['heapCapacity'],
      'vmExternal': mem['externalUsage'],
      'classes': classes,
    };
  }

  Future<List<_Json>> roots(List<_Json> classes) async {
    const targets = {
      '_LiveViewerState',
      '_InstanceTileState',
      'WorkspacePaintFrame',
      'ResizeImage',
    };
    final roots = <_Json>[];
    for (final c in classes.where((c) => targets.contains(c['class']))) {
      try {
        final found = await call('getInstances', {
          'isolateId': isolateId,
          'objectId': c['cid'],
          'limit': 1,
        });
        final refs = found['instances'] as List;
        if (refs.isEmpty) continue;
        final path = await call('getRetainingPath', {
          'isolateId': isolateId,
          'targetId': refs.first['id'],
          'limit': 16,
        });
        roots.add({
          'class': c['class'],
          'gcRoot': path['gcRootType'],
          'length': path['length'],
          'path': [
            for (final e in path['elements'] as List? ?? const [])
              e['value']?['class']?['name'] ?? e['value']?['type'],
          ],
        });
      } on Object {
        roots.add({'class': c['class'], 'unavailable': true});
      }
    }
    return roots;
  }

  Future<_Json> snapshot(String stage) async {
    final name = 'front-heap-$pid-$stage.heapsnapshot';
    final file = File(name);
    await file.create(exclusive: true);
    final out = await file.open(mode: FileMode.writeOnly);
    final end = Completer<bool>();
    var bytes = 0, complete = false;
    chunk = (data, last) {
      if (end.isCompleted) return;
      if (bytes + data.length > (32 << 20)) {
        end.complete(false);
        return;
      }
      out.writeFromSync(data);
      bytes += data.length;
      if (last) end.complete(bytes > 0);
    };
    try {
      await call('streamListen', {'streamId': 'HeapSnapshot'});
      await call('requestHeapSnapshot', {'isolateId': isolateId});
      complete = await end.future.timeout(_timeout);
    } finally {
      chunk = null;
      await out.close();
      if (!complete) await file.delete();
      await call('streamCancel', {'streamId': 'HeapSnapshot'});
    }
    return {'bytes': bytes, 'complete': complete, if (complete) 'file': name};
  }

  Future<void> close() async {
    await listener.cancel();
    await socket.close();
  }
}

// Measuring isolate: the service and data parsing cannot inflate the UI heap.
Future<void> _worker((String, String, SendPort) args) async {
  final inbox = ReceivePort();
  _Connection? connection;
  try {
    connection = _Connection(
      await WebSocket.connect(args.$1).timeout(_timeout),
      args.$2,
    );
    args.$3.send(inbox.sendPort);
    await for (final message in inbox) {
      if (message == 'stop') break;
      final (String stage, bool graph, SendPort reply) =
          message as (String, bool, SendPort);
      try {
        final result = await connection.sample();
        final classes = (result['classes'] as List).cast<_Json>();
        if (graph) {
          try {
            result['graph'] = await connection.snapshot(stage);
          } on Object {
            result['graph'] = {'complete': false};
          }
          if (stage == 'previewClosed') {
            result['roots'] = await connection.roots(classes);
          }
        }
        for (final c in classes) {
          c.remove('cid');
        }
        reply.send(result);
      } on Object {
        reply.send({'error': 'allocation profile RPC failed'});
      }
    }
  } on Object {
    args.$3.send(null);
  } finally {
    inbox.close();
    await connection?.close();
  }
}

_Json _mountedImages(WidgetsBinding binding) {
  final textures = <({ui.Image image, String owner})>[];
  void walk(Element element, String parent) {
    final widget = element.widget;
    final key = widget.key;
    final inGallery =
        key is ValueKey<String> && key.value.startsWith('gallery-picture-');
    final owner = inGallery
        ? 'gallery'
        : widget is LiveViewer
        ? 'viewer'
        : parent;
    final render = element is RenderObjectElement ? element.renderObject : null;
    if (render case RenderImage(:final image?)) {
      if (!textures.any((x) => x.owner == owner && x.image.isCloneOf(image))) {
        textures.add((image: image, owner: owner));
      }
    }
    element.visitChildren((child) => walk(child, owner));
  }

  final root = binding.rootElement;
  if (root != null) walk(root, 'shellAssets');
  return {
    'mountedDecodedImages': [
      for (final t in textures)
        {
          'owner': t.owner,
          'width': t.image.width,
          'height': t.image.height,
          'oneRgbaSurfaceBytes': t.image.width * t.image.height * 4,
        },
    ],
  };
}

Future<void> _run(
  WidgetsBinding binding,
  RandomAccessFile log,
  bool graph,
  bool attribution,
) async {
  final isolateId = Service.getIsolateId(Isolate.current);
  if (isolateId == null) throw StateError('Profile service unavailable');
  final info = await Service.controlWebServer(
    enable: true,
    silenceOutput: true,
  ).timeout(_timeout);
  final uri = info.serverWebSocketUri;
  final ready = ReceivePort();
  Isolate? worker;
  try {
    if (uri == null ||
        !{'127.0.0.1', '::1', 'localhost'}.contains(uri.host) ||
        uri.pathSegments.length < 2) {
      throw StateError('Expected authenticated loopback VM service');
    }
    worker = await Isolate.spawn(_worker, (
      uri.toString(),
      isolateId,
      ready.sendPort,
    ));
    final channel = await ready.first.timeout(_timeout) as SendPort?;
    if (channel == null) throw StateError('No heap collector');
    final cache = PaintingBinding.instance.imageCache;
    cache
      ..maximumSize = 20
      ..maximumSizeBytes = 8 << 20;
    final key = GlobalKey<ShellState>();
    _Model? fixture;
    Future<void> delay(int ms) =>
        Future<void>.delayed(Duration(milliseconds: ms));

    Future<void> persist(_Json data) async {
      final line = jsonEncode(data);
      await log.writeString('$line\n');
      await log.flush();
    }

    Future<void> take(
      String phase, {
      bool snapshot = false,
      String? startUtc,
      String? endUtc,
      bool? foregroundStart,
    }) async {
      final receive = ReceivePort();
      try {
        final foreground = binding.lifecycleState == AppLifecycleState.resumed;
        final view = binding.platformDispatcher.views.single;
        // Read the paint/cache state before asking the VM to collect.
        final rendered = attribution
            ? _mountedImages(binding)
            : const <String, dynamic>{};
        final cached = cache.currentSizeBytes;
        final imageCount = cache.currentSize;
        final liveCount = cache.liveImageCount;
        final pending = cache.pendingImageCount;
        channel.send((phase, graph && snapshot, receive.sendPort));
        final data =
            await receive.first.timeout(const Duration(seconds: 16)) as Map;
        await persist({
          'pid': pid,
          'stage': phase,
          'foreground': foreground,
          'foregroundStart': foregroundStart,
          'startUtc': ?startUtc,
          'stopUtc': ?endUtc,
          'pixelWidth': view.physicalSize.width,
          'pixelHeight': view.physicalSize.height,
          'dpr': view.devicePixelRatio,
          'cacheBytes': cached,
          'cacheEntries': imageCount,
          'cacheLive': liveCount,
          'cachePending': pending,
          'galleryReads': (fixture?.initial ?? 0) + (fixture?.unchanged ?? 0),
          'viewerReads': fixture?.viewer.reads ?? 0,
          'viewerPictures': fixture?.viewer.pictures ?? 0,
          ...rendered,
          ...data,
        });
      } finally {
        receive.close();
      }
    }

    Future<void> hold(String phase) async {
      final started = DateTime.now().toUtc().toIso8601String();
      final active = binding.lifecycleState == AppLifecycleState.resumed;
      await persist({
        'pid': pid,
        'holding': phase,
        'startUtc': started,
        'foreground': active,
      });
      await delay(5250);
      await take(
        phase,
        startUtc: started,
        endUtc: DateTime.now().toUtc().toIso8601String(),
        foregroundStart: active,
      );
    }

    if (attribution) {
      // Same native window, Fluent theme and Latin UI font. Intentionally no
      // launcher navigation, repository, preview data or custom shell state.
      runApp(
        FluentApp(
          debugShowCheckedModeBanner: false,
          theme: ModAvdBrand.theme(dark: true),
          home: const ScaffoldPage(
            content: Center(child: Text('ModAVD Fluent')),
          ),
        ),
      );
      await binding.endOfFrame;
      await delay(800);
      await hold('emptyFluent');
    }
    fixture = _Model(await _picture());
    runApp(Launcher(manager: fixture, shell: key));
    await binding.endOfFrame;
    await delay(800);
    final shell = key.currentState!;

    if (attribution) {
      await hold('homeList');
      shell.setTiles(true);
      await delay(800);
      await hold('galleryWithTwoPictures');
      shell.setTiles(false);
      await delay(800);
      final closed = shell.openLiveViewer(0);
      await delay(800);
      await hold('viewerOverHome');
      if (!shell.mounted) throw StateError('Fixture closed');
      Navigator.of(shell.context).pop();
      await closed;
      await delay(800);
      await hold('viewerClosed');
      await delay(800);
      await hold('closedAfterGc');
      channel.send('stop');
      return;
    }

    await take('listWarm');
    for (var i = 0; i < 8; i++) {
      shell.setTiles(i.isEven);
      await delay(430);
    }
    shell.setTiles(true);
    await delay(800);
    await take('gridWarm');
    shell.setTiles(false);
    shell.openInstance(2);
    await delay(540);
    for (var i = 0; i < 8; i++) {
      shell.redraw(() {
        shell.releasePane();
        shell.detailTab = i.isEven ? DeviceTab.logs : DeviceTab.overview;
      });
      await delay(540);
    }
    await take('workspaceSettled');
    shell.go(0);
    await delay(540);
    for (var i = 0; i < 3; i++) {
      final closed = shell.openLiveViewer(0);
      await delay(550);
      if (i == 2) await take('previewOpen', snapshot: true);
      if (!shell.mounted) throw StateError('Fixture closed');
      Navigator.of(shell.context).pop();
      await closed;
      await delay(420);
    }
    await delay(750);
    await take('previewClosed', snapshot: true);
    await delay(1800);
    await take('idleAgain');
    channel.send('stop');
  } finally {
    worker?.kill();
    ready.close();
    await Service.controlWebServer(
      enable: false,
      silenceOutput: true,
    ).timeout(_timeout);
  }
}

Future<void> main(List<String> args) async {
  final binding = WidgetsFlutterBinding.ensureInitialized();
  final file = File('front-heap-$pid.jsonl');
  RandomAccessFile? output;
  try {
    if (!kProfileMode ||
        args.isEmpty ||
        args.first != '--heap' ||
        (args.length > 1 &&
            (args.length != 2 ||
                !{'--snapshot', '--attribute'}.contains(args.last)))) {
      throw ArgumentError(
        'Expected a Profile fixture with --heap [--snapshot | --attribute]',
      );
    }
    await file.create(exclusive: true);
    output = await file.open(mode: FileMode.writeOnly);
    await _run(
      binding,
      output,
      args.contains('--snapshot'),
      args.contains('--attribute'),
    ).timeout(const Duration(seconds: 55));
    await output.writeString('{"complete":true}\n');
  } on Object catch (e) {
    final line = jsonEncode({'error': e.runtimeType.toString()});
    await output?.writeString('$line\n');
  } finally {
    await output?.close();
    await const MethodChannel('modavd/frame').invokeMethod<void>('close');
  }
}
