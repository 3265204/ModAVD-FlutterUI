part of 'backend.dart';

typedef LiveCapture = ({
  Uint8List? data,
  String? id,
  int width,
  int height,
  int stride,
  int turns,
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
}
