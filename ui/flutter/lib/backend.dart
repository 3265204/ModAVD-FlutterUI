import 'dart:typed_data' show BytesBuilder;
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:http/http.dart' as http;
import 'package:http/io_client.dart';
import 'package:path/path.dart' as paths;

import 'domain/manager_problem.dart';
import 'domain/manager_launch.dart';
import 'transport/manager_events.dart';
export 'transport/manager_events.dart' show Event;
import 'domain/values.dart';
export 'domain/values.dart';
export 'domain/manager_problem.dart';

part 'adb_capture.dart';
part 'live_capture.dart';

typedef PreviewFrame = ({Uint8List? png, String? frame});
String fault(Json error) => safe(
  [
    error['message'],
    error['advice'],
  ].where((s) => val(s).isNotEmpty).join('\n'),
);

/// Root-local identity, never a URL supplied by the user or the network.
class Session {
  final String root;
  final int pid, port;
  final String _token;
  final String _ownerImagePath;
  Session._(this.root, this.pid, this.port, this._token, this._ownerImagePath);
  static final win = paths.Context(style: paths.Style.windows);
  static final posix = paths.Context(style: paths.Style.posix);
  static String normalize(String path) => Platform.isWindows
      ? win.normalize(path).toLowerCase()
      : posix.normalize(path);
  // Only Windows keys sessions by path. Linux uses the directory's device
  // and inode via the native rootKey method.
  static String key(String path) {
    final identity = win.normalize(path).toLowerCase();
    return sha256.convert(utf8.encode(identity)).toString().substring(0, 16);
  }

  factory Session.parse(String root, Json state) => Session._parse(
    root,
    state,
    Platform.isWindows
        ? win.join(root, 'ModAVD.exe')
        : posix.join(root, 'modavd-gui'),
  );

  static Session _parse(String root, Json state, String ownerImagePath) {
    final pid = state['pid'], port = state['port'], token = state['token'];
    if (pid is! int ||
        pid <= 0 ||
        port is! int ||
        port < 1 ||
        port > 65535 ||
        state['url'] != 'http://127.0.0.1:$port/' ||
        state['root'] is! String ||
        normalize(state['root']) != normalize(root) ||
        token is! String ||
        !RegExp(r'^[a-fA-F0-9]{64}$').hasMatch(token)) {
      throw const Problem.local(ManagerFault.sessionRootMismatch);
    }
    return Session._(root, pid, port, token, ownerImagePath);
  }

  /// Accepts the packaged parent only: bounded boot v1 from our inherited
  /// pipe, with the OS parent PID and the executable's own directory.
  factory Session.managed({
    required String executable,
    required int parentPid,
    required String parentImagePath,
    required String packet,
  }) {
    const failure = Problem.local(ManagerFault.sessionInvalid);
    final isWindows = !executable.startsWith('/');
    final ownRoot = ManagerLaunch.packageRoot(executable, windows: isWindows);
    final parentOk = isWindows
        ? win.isAbsolute(parentImagePath) &&
              win.extension(parentImagePath).toLowerCase() == '.exe' &&
              normalize(win.dirname(parentImagePath)) ==
                  normalize(ownRoot ?? '')
        : posix.isAbsolute(parentImagePath) &&
              posix.dirname(parentImagePath) == ownRoot;
    if (packet.length > 8192 ||
        parentPid <= 0 ||
        ownRoot == null ||
        !parentOk) {
      throw failure;
    }
    try {
      final state = obj(jsonDecode(packet));
      if (state['bootstrap'] != 1 || state['pid'] != parentPid) throw failure;
      return _parse(ownRoot, state, parentImagePath);
    } on FormatException {
      throw failure;
    }
  }

  Future<bool> validOwner() async =>
      (await const MethodChannel(
        'modavd/owner',
      ).invokeMethod<bool>('check', [pid, port, _ownerImagePath])) ==
      true;

  static Future<Session> open(String selected, {required bool launch}) async {
    if (!Platform.isWindows && !Platform.isLinux) {
      throw const Problem.local(ManagerFault.windowsRequired);
    }
    final isWindows = Platform.isWindows;
    final ctx = isWindows ? win : posix;
    final root = ctx.normalize(selected.trim());
    if (isWindows
        ? (!RegExp(r'^[a-zA-Z]:\\').hasMatch(root) ||
              root.contains('"') ||
              root.contains('\n') ||
              root.length <= 3)
        : (!posix.isAbsolute(root) ||
              root.contains('\n') ||
              root.length <= 1)) {
      throw const Problem.local(ManagerFault.selectLocalDrive);
    }
    final exe = ctx.join(root, isWindows ? 'ModAVD.exe' : 'modavd-gui');
    if (!await File(exe).exists() ||
        !await Directory(ctx.join(root, 'sdk')).exists()) {
      throw const Problem.local(ManagerFault.incompleteInstall);
    }
    // Do not read stale credentials or start a headless manager that will
    // never publish a diagnostic file. The same-package entry owns startup.
    if (await FileSystemEntity.type(
          ManagerLaunch.runnerFor(root, windows: isWindows),
          followLinks: false,
        ) !=
        FileSystemEntityType.notFound) {
      throw const Problem.local(ManagerFault.packageEntryOnly);
    }
    final String? dir;
    final String? rootKey;
    if (isWindows) {
      dir = Platform.environment['LOCALAPPDATA'];
      rootKey = key(root);
    } else {
      rootKey = await const MethodChannel(
        'modavd/owner',
      ).invokeMethod<String>('rootKey', root);
      final cacheHome = Platform.environment['XDG_CACHE_HOME'];
      final home = Platform.environment['HOME'];
      dir = (cacheHome != null && posix.isAbsolute(cacheHome))
          ? cacheHome
          : (home != null && posix.isAbsolute(home))
          ? posix.join(home, '.cache')
          : null;
    }
    if (dir == null) throw const Problem.local(ManagerFault.appDataNotFound);
    if (rootKey == null || !RegExp(r'^[0-9a-f]{16}$').hasMatch(rootKey)) {
      throw const Problem.local(ManagerFault.sessionRootMismatch);
    }
    final file = File(ctx.join(dir, 'ModAVD', 'ui-$rootKey.json'));
    Future<Session?> available() async {
      if (!await file.exists()) return null;
      try {
        if (await file.length() > 16384) {
          throw const Problem.local(ManagerFault.sessionFileInvalid);
        }
        final s = Session.parse(
          root,
          obj(jsonDecode(await file.readAsString())),
        );
        return await s.validOwner() ? s : null;
      } on FileSystemException {
        return null;
      } on FormatException {
        return null;
      }
    }

    final prior = await available();
    if (prior != null) return prior;
    if (!launch) {
      throw const Problem.local(ManagerFault.serviceMissing);
    }
    // Never invoke cmd.exe; startup is tied to the user's explicit choice.
    await Process.start(
      exe,
      ['--root', root, '--no-window'],
      workingDirectory: root,
      mode: ProcessStartMode.detached,
      runInShell: false,
    );
    for (var i = 0; i < 60; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 250));
      final session = await available();
      if (session != null) return session;
    }
    throw const Problem.local(ManagerFault.serviceStartTimeout);
  }
}

class Backend {
  final Session session;
  final Future<bool> Function() _owner;
  final IOClient _client = IOClient(
    HttpClient()
      ..findProxy = ((_) => 'DIRECT')
      ..connectionTimeout = const Duration(seconds: 5)
      ..idleTimeout = const Duration(seconds: 15),
  );
  bool closed = false;
  Backend(this.session) : _owner = session.validOwner;
  @visibleForTesting
  Backend.forLoopback(this.session, this._owner);
  void close() {
    closed = true;
    _client.close();
  }

  Uri _uri(String route, Map<String, dynamic>? query) {
    if (!RegExp(r'^/[a-zA-Z0-9_/-]+$').hasMatch(route)) {
      throw const Problem.local(ManagerFault.routeUnsupported);
    }
    return Uri(
      scheme: 'http',
      host: '127.0.0.1',
      port: session.port,
      path: '/api$route',
      queryParameters: query,
    );
  }

  // Only selected-pane GETs run in this local zone. Explicit commands and
  // uploads neither inherit a page lifetime nor get cancelled by navigation.
  static final Object pageReadCancellation = Object();

  static Future<Uint8List> _boundedBytes(
    http.StreamedResponse response,
    int maximum,
  ) async {
    if ((response.contentLength ?? 0) > maximum) {
      final sub = response.stream.listen(null);
      await sub.cancel();
      throw const Problem.local(ManagerFault.responseTooLarge);
    }
    final sink = BytesBuilder(copy: false);
    await for (final chunk in response.stream) {
      if (chunk.length > maximum - sink.length) {
        throw const Problem.local(ManagerFault.responseTooLarge);
      }
      sink.add(chunk);
    }
    return sink.takeBytes();
  }

  Future<http.StreamedResponse> _send(
    http.BaseRequest req, {
    bool upload = false,
  }) async {
    if (closed || !await _owner()) {
      throw const Problem.local(ManagerFault.managerChanged, 401);
    }
    req.followRedirects = false;
    req.headers['Cookie'] = 'modavd_ui_${session.port}=${session._token}';
    req.headers['Origin'] = req.url.origin;
    final response = await _client
        .send(req)
        .timeout(Duration(seconds: upload ? 900 : 90));
    if (response.statusCode >= 300) {
      final code = response.statusCode;
      final bytes = await _boundedBytes(
        response,
        64 << 10,
      ).timeout(const Duration(seconds: 10));
      if (code == 401 || code == 403) {
        throw Problem.local(ManagerFault.sessionExpired, code);
      }
      try {
        final error = obj(obj(jsonDecode(utf8.decode(bytes)))['error']);
        final detail = fault(error);
        if (detail.isNotEmpty ||
            error['code'] is String ||
            error['details'] is Json) {
          throw Problem.remote(
            detail,
            code,
            code: val(error['code']),
            details: obj(error['details']),
          );
        }
      } on FormatException {
        /* no HTML or redirects */
      }
      throw Problem.local(
        code == 404
            ? ManagerFault.targetUnavailable
            : ManagerFault.managerRequestFailed,
        code,
      );
    }
    return response;
  }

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
    final url = _uri(route, query);
    late http.BaseRequest req;
    if (files != null) {
      final multi = http.MultipartRequest(method, url);
      for (final path in files) {
        multi.files.add(await http.MultipartFile.fromPath(field, path));
      }
      req = multi;
    } else {
      final abort = method == 'GET'
          ? Zone.current[pageReadCancellation] as Future<void>?
          : null;
      final r = abort == null
          ? http.Request(method, url)
          : http.AbortableRequest(method, url, abortTrigger: abort);
      if (raw != null) {
        r.headers['Content-Type'] = 'application/octet-stream';
        r.bodyBytes = raw;
      } else if (body != null) {
        r.headers['Content-Type'] = 'application/json; charset=utf-8';
        r.bodyBytes = utf8.encode(jsonEncode(body));
      }
      req = r;
    }
    final response = await _send(req, upload: files != null);
    final bytes = await _boundedBytes(
      response,
      (binary ? 32 : 8) << 20,
    ).timeout(const Duration(seconds: 90));
    if (binary) return bytes;
    if (bytes.isEmpty) return <String, dynamic>{};
    final text = utf8.decode(bytes, allowMalformed: plain);
    if (plain) return safe(text);
    try {
      return jsonDecode(text);
    } on FormatException {
      throw const Problem.local(ManagerFault.invalidJsonResponse);
    }
  }

  /// A bounded, cancellable PNG for the visible tile. No arbitrary URLs or ADB.
  Future<Uint8List> thumbnail(int index, Future<void> canceled) async =>
      (await galleryFrame(index, canceled)).png ??
      (throw const Problem.local(ManagerFault.frameUnchanged));

  Future<PreviewFrame> galleryFrame(
    int index,
    Future<void> canceled, {
    String? after,
  }) async {
    if (index < 0) throw const Problem.local(ManagerFault.invalidInstanceId);
    final timeout = Completer<void>();
    final timer = Timer(const Duration(seconds: 8), timeout.complete);
    const ceiling = 12 * 1024 * 1024;
    try {
      final req = http.AbortableRequest(
        'GET',
        _uri(
          '/instances/$index/screenshot',
          after == null ? null : {'after': after},
        ),
        abortTrigger: Future.any([canceled, timeout.future]),
      );
      req.headers['Accept'] = 'image/png';
      final res = await _send(req);
      if (res.statusCode == 204 && after != null) {
        await res.stream.drain<void>();
        return (png: null, frame: after);
      }
      final frame = res.headers['x-shot-frame'];
      final mime = res.headers['content-type']?.split(';').first.toLowerCase();
      if (res.statusCode != 200 ||
          res.contentLength != null && res.contentLength! > ceiling ||
          mime != 'image/png') {
        if (!timeout.isCompleted) timeout.complete();
        throw const Problem.local(ManagerFault.invalidSnapshot);
      }
      final body = BytesBuilder(copy: false);
      await for (final chunk in res.stream) {
        if (body.length + chunk.length > ceiling) {
          throw const Problem.local(ManagerFault.oversizedSnapshot);
        }
        body.add(chunk);
      }
      final data = body.takeBytes();
      if (!validPreviewPng(data)) {
        throw const Problem.local(ManagerFault.unsupportedSnapshot);
      }
      return (
        png: data,
        frame: frame != null && frame.length <= 128 ? frame : null,
      );
    } finally {
      timer.cancel();
    }
  }

  Future<Json> get(String route, [Json? q]) async =>
      obj(await request('GET', route, query: q));
  Future<Json> post(
    String route, [
    Object? body = const <String, dynamic>{},
  ]) async => obj(await request('POST', route, body: body));
  Future<Json> handshake() async {
    final info = await get('/info');
    if (info['protocol'] != 2 ||
        Session.normalize(val(obj(info['root'])['root'])) !=
            Session.normalize(session.root)) {
      throw const Problem.local(ManagerFault.protocolMismatch);
    }
    return info;
  }

  Stream<Event> events({Future<void>? abort}) async* {
    final req = http.AbortableRequest(
      'GET',
      _uri('/events', null),
      abortTrigger: abort,
    );
    req.headers['Accept'] = 'text/event-stream';
    final response = await _send(req);
    if (!val(
      response.headers['content-type'],
    ).startsWith('text/event-stream')) {
      throw const Problem.local(ManagerFault.streamUnavailable);
    }
    yield (name: 'connected', data: <String, dynamic>{});
    yield* managerEvents(response.stream.timeout(const Duration(seconds: 45)));
  }
}
