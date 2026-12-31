part of 'backend.dart';

typedef LiveCapture = ({
  Uint8List? data,
  String? id,
  int width,
  int height,
  int stride,
  int turns,
});

typedef ClassicLiveCapture = ({
  Uint8List? data,
  String? id,
  int width,
  int height,
  int stride,
  int turns,
  String? layout,
});

typedef ClassicThumbnailResult = ({
  Uint8List? png,
  String? frame,
  bool offline,
});

extension LiveCaptureBackend on Backend {
  Future<LiveCapture> captureLive(
    int index,
    Future<void> canceled,
    String? after,
  ) async {
    if (index < 0 || index > 9 || index == 5) {
      throw const Problem.local(ManagerFault.invalidInstanceId);
    }
    final end = Completer<void>();
    final timer = Timer(const Duration(seconds: 8), end.complete);
    try {
      final req = http.AbortableRequest(
        'GET',
        _uri('/instances/$index/screenshot', {
          'format': 'rgba',
          'after': ?after,
        }),
        abortTrigger: Future.any([canceled, end.future]),
      );
      final res = await _send(req);
      if (res.statusCode == 204 && after != null) {
        await res.stream.drain<void>();
        return (
          data: null,
          id: after,
          width: 0,
          height: 0,
          stride: 0,
          turns: 0,
        );
      }
      int head(String k) => int.tryParse(res.headers[k] ?? '') ?? -1;
      final w = head('x-shot-width'),
          h = head('x-shot-height'),
          s = head('x-shot-stride'),
          r = head('x-shot-rotation');
      if (res.statusCode != 200 ||
          res.headers['content-type']?.split(';').first.trim() !=
              'application/octet-stream' ||
          w < 1 ||
          h < 1 ||
          w > 4096 ||
          h > 4096 ||
          s < w * 4 ||
          s * h > (24 << 20) ||
          !const {0, 90, 180, 270}.contains(r)) {
        end.complete();
        throw const Problem.local(ManagerFault.invalidSnapshot);
      }
      final b = await Backend._boundedBytes(res, s * h);
      if (b.length != s * h) {
        throw const Problem.local(ManagerFault.unsupportedSnapshot);
      }
      final id = res.headers['x-shot-frame'];
      return (
        data: b,
        id: id != null && id.isNotEmpty && id.length <= 128 ? id : null,
        width: w,
        height: h,
        stride: s,
        turns: -(r ~/ 90),
      );
    } finally {
      timer.cancel();
    }
  }

  Future<ClassicLiveCapture> captureClassicLive(
    int index,
    Future<void> canceled,
    String? after,
  ) async {
    if (index < 0 || index > 9 || index == 5) {
      throw const Problem.local(ManagerFault.invalidInstanceId);
    }
    final end = Completer<void>();
    final timer = Timer(const Duration(seconds: 8), end.complete);
    try {
      final res = await getBinary(
        '/instances/$index/screenshot',
        query: {'format': 'rgba', 'after': ?after},
        abort: Future.any([canceled, end.future]),
        timeout: const Duration(seconds: 8),
        maxBytes: 24 << 20,
      );
      if (res.statusCode == 204 && after != null) {
        return (
          data: null,
          id: after,
          width: 0,
          height: 0,
          stride: 0,
          turns: 0,
          layout: null,
        );
      }
      if (res.statusCode == 409) {
        throw const Problem.local(ManagerFault.targetUnavailable, 409);
      }
      int head(String k) => int.tryParse(res.headers[k] ?? '') ?? -1;
      final w = head('x-shot-width'),
          h = head('x-shot-height'),
          s = head('x-shot-stride'),
          r = head('x-shot-rotation');
      if (res.statusCode != 200 ||
          res.headers['content-type']?.split(';').first.trim() !=
              'application/octet-stream' ||
          w < 1 ||
          h < 1 ||
          w > 4096 ||
          h > 4096 ||
          s < w * 4 ||
          s * h > (24 << 20) ||
          !const {0, 90, 180, 270}.contains(r)) {
        end.complete();
        throw const Problem.local(ManagerFault.invalidSnapshot);
      }
      if (res.bytes.length != s * h) {
        throw const Problem.local(ManagerFault.unsupportedSnapshot);
      }
      final id = res.headers['x-shot-frame'];
      final layout = res.headers['x-shot-layout'];
      return (
        data: res.bytes,
        id: id != null && id.isNotEmpty && id.length <= 128 ? id : null,
        width: w,
        height: h,
        stride: s,
        turns: -(r ~/ 90),
        layout: layout != null && layout.isNotEmpty ? layout : null,
      );
    } finally {
      timer.cancel();
    }
  }

  Future<ClassicThumbnailResult> classicThumbnailFrame(
    int index,
    Future<void>? canceled, {
    int? edge,
    String? after,
  }) async {
    if (index < 0 || index > 9 || index == 5) {
      throw const Problem.local(ManagerFault.invalidInstanceId);
    }
    final end = Completer<void>();
    final timer = Timer(const Duration(seconds: 8), end.complete);
    try {
      final abort = canceled == null
          ? end.future
          : Future.any([canceled, end.future]);
      final res = await getBinary(
        '/instances/$index/screenshot',
        query: {
          'format': 'thumbnail',
          if (edge != null && edge > 0) 'edge': edge,
          if (after != null && after.isNotEmpty) 'after': after,
        },
        abort: abort,
        timeout: const Duration(seconds: 8),
        maxBytes: 12 * 1024 * 1024,
        accept: 'image/png',
      );
      if (res.statusCode == 204 && after != null) {
        return (png: null, frame: after, offline: false);
      }
      if (res.statusCode == 409) {
        return (png: null, frame: null, offline: true);
      }
      final mime = res.headers['content-type']?.split(';').first.toLowerCase();
      if (res.statusCode != 200 || mime != 'image/png') {
        throw const Problem.local(ManagerFault.invalidSnapshot);
      }
      if (!validPreviewPng(res.bytes)) {
        throw const Problem.local(ManagerFault.unsupportedSnapshot);
      }
      final frame = res.headers['x-shot-frame'];
      return (
        png: res.bytes,
        frame: frame != null && frame.isNotEmpty && frame.length <= 128
            ? frame
            : null,
        offline: false,
      );
    } finally {
      timer.cancel();
    }
  }

  Future<Json> sendClassicInput(int index, Json body) =>
      post('/instances/$index/input', body);

  Future<Json> sendClassicTouch(
    int index,
    String layout,
    List<Json> fingers,
  ) => post('/instances/$index/input', {
    'type': 'touch',
    'layout': layout,
    'fingers': fingers,
  });

  Future<Json> sendClassicTyping(int index, List<Json> ops) =>
      post('/instances/$index/input', {'type': 'typing', 'ops': ops});

  Future<Json> sendClassicTypingEnd(int index) =>
      post('/instances/$index/input', const {'type': 'typing_end'});
}
