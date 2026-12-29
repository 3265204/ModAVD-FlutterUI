part of 'backend.dart';

// A deliberately narrow fallback for builds without shared frames. No adb.exe
// subprocess, no server startup, no scanned ports and no caller-provided command.
extension PrivateAdbCapture on Backend {
  Future<Uint8List> captureManually(int index) async {
    if (Platform.isMacOS) {
      return thumbnail(
        index,
        Zone.current[Backend.pageReadCancellation] as Future<void>?,
      );
    }
    if ((!Platform.isWindows && !Platform.isLinux) ||
        index < 0 ||
        index > 9 ||
        index == 5) {
      throw const Problem.local(ManagerFault.captureUnavailable);
    }
    final data = await Future.wait([
      handshake(),
      get('/instances/$index'),
    ]).timeout(const Duration(seconds: 5));
    final root = obj(data[0]['root']), device = data[1];
    final host = root['adb_server_port'], base = root['port_base'];
    final pid = device['pid'], port = obj(device['ports'])['console'];
    final directory = paths.join(session.root, 'avd', 'mas_$index.avd');
    final executable = paths.join(
      session.root,
      'sdk',
      'platform-tools',
      Platform.isWindows ? 'adb.exe' : 'adb',
    );
    if (host is! int ||
        host < 1024 ||
        host > 65535 ||
        host == 5037 ||
        base is! int ||
        base < 1024 ||
        base > 65400 ||
        host >= base &&
            host <= base + 92 &&
            (host - base) % 10 <= 2 &&
            (host - base) ~/ 10 != 5 ||
        pid is! int ||
        pid <= 0 ||
        port != base + 10 * index ||
        device['index'] != index ||
        device['serial'] != 'emulator-$port' ||
        device['running'] != true ||
        device['booted'] != true ||
        device['busy'] == 'stopping' ||
        Session.normalize(val(device['path'])) !=
            Session.normalize(directory) ||
        Session.normalize(val(root['adb_exe'])) !=
            Session.normalize(executable)) {
      throw const Problem.local(ManagerFault.captureNotVerified);
    }

    const owner = MethodChannel('modavd/owner');
    final adbProcess = await owner.invokeMethod<int>('listener', [
      host,
      executable,
    ]);
    if (adbProcess == null || adbProcess <= 0) {
      throw const Problem.local(ManagerFault.adbOwnerMissing);
    }
    Future<void> verify() async {
      if (closed ||
          !await _owner() ||
          await owner.invokeMethod<int>('listener', [host, executable]) !=
              adbProcess) {
        throw const Problem.local(ManagerFault.captureOwnerChanged);
      }
    }

    final png = await _OneAdbImage(
      host: host,
      serial: 'emulator-$port',
      verify: verify,
    ).get();
    final latest = await get(
      '/instances/$index',
    ).timeout(const Duration(seconds: 4));
    if (latest['pid'] != pid ||
        latest['serial'] != device['serial'] ||
        latest['path'] != device['path'] ||
        latest['running'] != true ||
        latest['booted'] != true ||
        latest['busy'] == 'stopping') {
      throw const Problem.local(ManagerFault.captureInstanceChanged);
    }
    return png;
  }
}

class _OneAdbImage {
  final int host;
  final String serial;
  final Future<void> Function() verify;
  _OneAdbImage({
    required this.host,
    required this.serial,
    required this.verify,
  });
  final _sockets = <Socket>{};
  var _deadline = false;
  static const maxPng = 12 * 1024 * 1024;

  Future<_AdbStream> _connect() async {
    await verify();
    if (_deadline) throw const Problem.local(ManagerFault.captureTimeout);
    final s = await Socket.connect(
      InternetAddress.loopbackIPv4,
      host,
      timeout: const Duration(seconds: 2),
    );
    _sockets.add(s);
    if (_deadline) {
      s.destroy();
      throw const Problem.local(ManagerFault.captureTimeout);
    }
    await verify();
    return _AdbStream(s);
  }

  Future<Uint8List> get() async {
    try {
      return await _capture().timeout(const Duration(seconds: 8));
    } finally {
      _deadline = true;
      for (final s in _sockets) {
        s.destroy();
      }
    }
  }

  Future<Uint8List> _capture() async {
    final list = await _connect();
    late final String listing;
    try {
      await list.service('host:devices-l');
      final length = int.tryParse(ascii.decode(await list.read(4)), radix: 16);
      if (length == null || length > 32 * 1024) {
        throw const Problem.local(ManagerFault.adbStatusInvalid);
      }
      listing = utf8.decode(await list.read(length), allowMalformed: true);
    } finally {
      list.close();
    }
    final matches = listing
        .split('\n')
        .where((line) => line.trim().split(RegExp(r'\s+')).first == serial)
        .toList();
    final match = matches.length == 1
        ? RegExp(
            '^${RegExp.escape(serial)}\\s+device\\s+.*\\btransport_id:(\\d+)\\s*\$',
          ).firstMatch(matches.single.trim())
        : null;
    final transport = match?.group(1);
    if (transport == null ||
        transport.length > 15 ||
        int.tryParse(transport) == 0) {
      throw const Problem.local(ManagerFault.adbInstanceAmbiguous);
    }

    final duplicateTransport = listing
        .split('\n')
        .where(
          (line) => line
              .trim()
              .split(RegExp(r'\s+'))
              .contains('transport_id:$transport'),
        );
    if (duplicateTransport.length != 1) {
      throw const Problem.local(ManagerFault.adbTransportAmbiguous);
    }
    final image = await _connect();
    try {
      await image.service('host:transport-id:$transport');
      await verify();
      if (_deadline) throw const Problem.local(ManagerFault.captureTimeout);
      await image.service('exec:screencap -p');
      final png = await image.untilClosed(maxPng);
      await verify();
      if (!validPreviewPng(png)) {
        throw const Problem.local(ManagerFault.adbImageInvalid);
      }
      return png;
    } finally {
      image.close();
    }
  }
}

class _AdbStream {
  final Socket socket;
  final StreamIterator<Uint8List> _chunks;
  Uint8List _current = Uint8List(0);
  var _offset = 0;
  _AdbStream(this.socket) : _chunks = StreamIterator(socket);

  void close() {
    socket.destroy();
    unawaited(_chunks.cancel());
  }

  Future<Uint8List> read(int count) async {
    final out = Uint8List(count);
    var length = 0;
    while (length < count) {
      if (_offset == _current.length) {
        if (!await _chunks.moveNext()) {
          throw const Problem.local(ManagerFault.adbIncomplete);
        }
        _current = _chunks.current;
        _offset = 0;
      }
      final remaining = _current.length - _offset;
      final n = remaining < count - length ? remaining : count - length;
      out.setRange(length, length + n, _current, _offset);
      _offset += n;
      length += n;
    }
    return out;
  }

  Future<void> service(String constantOrVerifiedTransport) async {
    final bytes = ascii.encode(constantOrVerifiedTransport);
    socket.add(ascii.encode(bytes.length.toRadixString(16).padLeft(4, '0')));
    socket.add(bytes);
    await socket.flush();
    if (ascii.decode(await read(4)) != 'OKAY') {
      throw const Problem.local(ManagerFault.adbCaptureRejected);
    }
  }

  Future<Uint8List> untilClosed(int limit) async {
    final out = BytesBuilder(copy: false);
    out.add(Uint8List.sublistView(_current, _offset));
    while (await _chunks.moveNext()) {
      final bytes = _chunks.current;
      if (out.length + bytes.length > limit) {
        throw const Problem.local(ManagerFault.adbImageTooLarge);
      }
      out.add(bytes);
    }
    return out.takeBytes();
  }
}

bool validPreviewPng(Uint8List bytes) {
  if (bytes.length < 33) return false;
  final head = ByteData.sublistView(bytes);
  final w = head.getUint32(16), h = head.getUint32(20);
  return head.getUint32(0) == 0x89504e47 &&
      head.getUint32(4) == 0x0d0a1a0a &&
      head.getUint32(8) == 13 &&
      head.getUint32(12) == 0x49484452 &&
      w > 0 &&
      h > 0 &&
      w <= 4096 &&
      h <= 4096 &&
      w * h <= 8 * 1024 * 1024;
}
