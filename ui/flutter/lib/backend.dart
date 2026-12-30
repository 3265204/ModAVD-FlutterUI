import 'dart:typed_data' show BytesBuilder;
import 'dart:async';
import 'dart:convert';
import 'dart:io';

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

/// Root-local identity discovered from ModAVDManager's standardized `ui-*.json`
/// state files (API v1), never a URL supplied by the user or the network.
class Session {
  final String root;
  final int pid, port;
  final String _token;
  // macOS binds to one verified executable on first discovery. Subsequent
  // requests must still belong to that exact image, even in a mixed layout.
  String? _ownerImagePath;
  Session._(this.root, this.pid, this.port, this._token, this._ownerImagePath);

  static final win = paths.Context(style: paths.Style.windows);
  static final posix = paths.Context(style: paths.Style.posix);
  static final _stateFilePattern = RegExp(r'^ui-[0-9a-f]{16}\.json$');

  static String normalize(String path, {bool? windows}) {
    final isWin = windows ?? Platform.isWindows;
    return isWin ? win.normalize(path).toLowerCase() : posix.normalize(path);
  }

  /// Compares two ModAVD root paths according to the API v1 contract:
  /// case-insensitive normalized paths on Windows, and symlink-resolved
  /// directory identity on POSIX (Linux/macOS).
  static bool sameRoot(String a, String b, {bool? windows}) {
    final isWin = windows ?? Platform.isWindows;
    if (isWin) {
      return normalize(a, windows: true) == normalize(b, windows: true);
    }
    final normA = posix.normalize(a);
    final normB = posix.normalize(b);
    if (normA == normB) return true;
    try {
      final realA = Directory(normA).resolveSymbolicLinksSync();
      final realB = Directory(normB).resolveSymbolicLinksSync();
      return posix.normalize(realA) == posix.normalize(realB);
    } on FileSystemException {
      return false;
    }
  }

  /// Returns the OS directory where ModAVDManager writes `ui-<16-hex>.json`.
  static Directory? stateDirectory({
    bool? windows,
    bool? linux,
    bool? macOS,
    Map<String, String>? environment,
  }) {
    final env = environment ?? Platform.environment;
    final isWin = windows ?? Platform.isWindows;
    final isLinux = linux ?? Platform.isLinux;
    final isMac = macOS ?? Platform.isMacOS;
    if (isWin) {
      final localAppData = env['LOCALAPPDATA'];
      if (localAppData == null || localAppData.isEmpty) return null;
      return Directory(win.join(localAppData, 'ModAVD'));
    }
    if (isMac) {
      final home = env['HOME'];
      if (home == null || !posix.isAbsolute(home)) return null;
      return Directory(
        posix.join(home, 'Library', 'Application Support', 'ModAVD'),
      );
    }
    if (isLinux) {
      final cacheHome = env['XDG_CACHE_HOME'];
      final home = env['HOME'];
      final base = (cacheHome != null && posix.isAbsolute(cacheHome))
          ? cacheHome
          : (home != null && posix.isAbsolute(home))
          ? posix.join(home, '.cache')
          : null;
      if (base == null) return null;
      return Directory(posix.join(base, 'ModAVD'));
    }
    return null;
  }

  static String? _ownerExeFor(String root, {bool? windows, bool? macOS}) {
    final isWin = windows ?? Platform.isWindows;
    final isMac = macOS ?? Platform.isMacOS;
    if (!isWin && isMac) return null;
    final exe = ManagerLaunch.executablePath(root, windows: isWin);
    if (!isWin) {
      try {
        return File(exe).resolveSymbolicLinksSync();
      } on FileSystemException {
        return exe;
      }
    }
    return exe;
  }

  factory Session.parse(
    String root,
    Json state, {
    bool? windows,
    bool? macOS,
    String? ownerImagePath,
  }) => Session._parse(
    root,
    state,
    ownerImagePath ?? _ownerExeFor(root, windows: windows, macOS: macOS),
    windows: windows,
  );

  /// Parses a state file entry discovered by scanning `ui-*.json`.
  factory Session.fromState(Json state, {bool? windows, bool? macOS}) {
    final rawRoot = state['root'];
    if (rawRoot is! String || rawRoot.trim().isEmpty) {
      throw const Problem.local(ManagerFault.sessionRootMismatch);
    }
    final isWin = windows ?? Platform.isWindows;
    final ctx = isWin ? win : posix;
    final normalizedRoot = ctx.normalize(rawRoot.trim());
    if (!_isValidRootPath(normalizedRoot, windows: isWin)) {
      throw const Problem.local(ManagerFault.sessionRootMismatch);
    }
    return Session.parse(normalizedRoot, state, windows: isWin, macOS: macOS);
  }

  static bool _isValidRootPath(String root, {required bool windows}) {
    return windows
        ? (RegExp(r'^[a-zA-Z]:\\').hasMatch(root) &&
              !root.contains('"') &&
              !root.contains('\n') &&
              root.length > 3)
        : (posix.isAbsolute(root) && !root.contains('\n') && root.length > 1);
  }

  static Session _parse(
    String root,
    Json state,
    String? ownerImagePath, {
    bool? windows,
  }) {
    final pid = state['pid'], port = state['port'], token = state['token'];
    if (pid is! int ||
        pid <= 0 ||
        port is! int ||
        port < 1 ||
        port > 65535 ||
        state['url'] != 'http://127.0.0.1:$port/' ||
        state['root'] is! String ||
        !sameRoot(state['root'] as String, root, windows: windows) ||
        token is! String ||
        !RegExp(r'^[a-fA-F0-9]{64}$').hasMatch(token)) {
      throw const Problem.local(ManagerFault.sessionRootMismatch);
    }
    return Session._(root, pid, port, token, ownerImagePath);
  }

  Future<bool> validOwner() async {
    const owner = MethodChannel('modavd/owner');
    try {
      final image = _ownerImagePath;
      if (image != null) {
        return await owner.invokeMethod<bool>('check', [pid, port, image]) ==
            true;
      }
      final candidates = ManagerLaunch.macCandidates(root).toList();
      if (candidates.isEmpty) return false;
      final match = await owner.invokeMethod<String>('match', [
        pid,
        port,
        root,
        candidates,
      ]);
      if (match == null || !posix.isAbsolute(match)) return false;
      return (_ownerImagePath ??= match) == match;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  /// Scans `ui-*.json` in the manager state directory and returns all active
  /// sessions whose owning process is verified.
  static Future<List<Session>> discoverRunning({
    Directory? stateDir,
    Future<bool> Function(Session)? ownerCheck,
    bool? windows,
    bool? macOS,
  }) async {
    final dir = stateDir ?? stateDirectory(windows: windows, macOS: macOS);
    if (dir == null || !await dir.exists()) return const [];
    final verify = ownerCheck ?? (s) => s.validOwner();
    final found = <Session>[];
    final seenRoots = <String>[];
    try {
      await for (final entity in dir.list(followLinks: false)) {
        if (entity is! File) continue;
        final name = paths.basename(entity.path);
        if (!_stateFilePattern.hasMatch(name)) continue;
        try {
          if (await entity.length() > 16384) continue;
          final raw = obj(jsonDecode(await entity.readAsString()));
          final session = Session.fromState(
            raw,
            windows: windows,
            macOS: macOS,
          );
          if (!await verify(session)) continue;
          if (seenRoots.any(
            (r) => sameRoot(r, session.root, windows: windows),
          )) {
            continue;
          }
          seenRoots.add(session.root);
          found.add(session);
        } on Object {
          // Ignore stale, partial or unreadable state files.
        }
      }
    } on FileSystemException {
      return const [];
    }
    return found;
  }

  /// Scans `ui-*.json` for an active manager session matching [root].
  static Future<Session?> findForRoot(
    String root, {
    Directory? stateDir,
    Future<bool> Function(Session)? ownerCheck,
    bool? windows,
    bool? macOS,
  }) async {
    final isWin = windows ?? Platform.isWindows;
    final ctx = isWin ? win : posix;
    final normalizedRoot = ctx.normalize(root.trim());
    final dir = stateDir ?? stateDirectory(windows: isWin, macOS: macOS);
    if (dir == null || !await dir.exists()) return null;
    final verify = ownerCheck ?? (s) => s.validOwner();
    try {
      await for (final entity in dir.list(followLinks: false)) {
        if (entity is! File) continue;
        final name = paths.basename(entity.path);
        if (!_stateFilePattern.hasMatch(name)) continue;
        try {
          if (await entity.length() > 16384) continue;
          final raw = obj(jsonDecode(await entity.readAsString()));
          final candidateRoot = raw['root'];
          if (candidateRoot is! String ||
              !sameRoot(candidateRoot, normalizedRoot, windows: isWin)) {
            continue;
          }
          final session = Session.parse(
            normalizedRoot,
            raw,
            windows: isWin,
            macOS: macOS,
          );
          if (await verify(session)) return session;
        } on Object {
          // Ignore stale or invalid state files and keep scanning.
        }
      }
    } on FileSystemException {
      return null;
    }
    return null;
  }

  static Future<Session> open(
    String selected, {
    required bool launch,
    Directory? stateDir,
    Future<bool> Function(Session)? ownerCheck,
  }) async {
    if (!Platform.isWindows && !Platform.isLinux && !Platform.isMacOS) {
      throw const Problem.local(ManagerFault.windowsRequired);
    }
    final isWindows = Platform.isWindows;
    final isMacOS = Platform.isMacOS;
    final ctx = isWindows ? win : posix;
    final root = ctx.normalize(selected.trim());
    if (!_isValidRootPath(root, windows: isWindows)) {
      throw const Problem.local(ManagerFault.selectLocalDrive);
    }
    var exe = ManagerLaunch.executablePath(
      root,
      windows: isWindows,
      macOS: isMacOS,
    );
    if (!await File(exe).exists() ||
        !await Directory(ctx.join(root, 'sdk')).exists()) {
      throw const Problem.local(ManagerFault.incompleteInstall);
    }
    final dir = stateDir ?? stateDirectory();
    if (dir == null) throw const Problem.local(ManagerFault.appDataNotFound);

    Future<Session?> available() =>
        findForRoot(root, stateDir: dir, ownerCheck: ownerCheck);

    final prior = await available();
    if (prior != null) return prior;
    if (!launch) {
      throw const Problem.local(ManagerFault.serviceMissing);
    }
    // Start the upstream ModAVDManager backend in headless API mode per API v1:
    // `<exe> --root <root> --no-window` (plus `--no-tray` on Windows when
    // supported, so FlutterUI owns the notification-area icon). Never invoke a shell.
    Map<String, String>? environment;
    if (isMacOS) {
      // Only start a validated external Manager. The optional display
      // pairing is local to this Mac and carries no HTTP credentials.
      try {
        final binding = await const MethodChannel(
          'modavd/owner',
        ).invokeMapMethod<String, String>('prepare', [root, exe]);
        if (binding == null || binding['executable'] == null) {
          throw const Problem.local(ManagerFault.incompleteInstall);
        }
        exe = binding['executable']!;
        environment = {
          for (final key in [
            'HOME',
            'CFFIXED_USER_HOME',
            'TMPDIR',
            'LANG',
            'LC_ALL',
            'USER',
            'LOGNAME',
          ])
            key: ?Platform.environment[key],
          'PATH': '/usr/bin:/bin:/usr/sbin:/sbin',
          'MODAVD_NEXT_DISPLAY': ?binding['display'],
          'MODAVD_NEXT_PEER_MANIFEST': ?binding['peer'],
        };
      } on PlatformException {
        throw const Problem.local(ManagerFault.incompleteInstall);
      }
    }
    final launchArgs = <String>['--root', root, '--no-window'];
    if (isWindows && await _supportsNoTray(exe, root)) {
      launchArgs.add('--no-tray');
    }
    if (Platform.isLinux) {
      // GLib reaps the intermediate child and leaves the manager independent.
      final started = await const MethodChannel(
        'modavd/owner',
      ).invokeMethod<bool>('launchManager', root);
      if (started != true) {
        throw const Problem.local(ManagerFault.incompleteInstall);
      }
    } else {
      await Process.start(
        exe,
        launchArgs,
        workingDirectory: root,
        environment: environment,
        includeParentEnvironment: !isMacOS,
        mode: ProcessStartMode.detached,
        runInShell: false,
      );
    }
    for (var i = 0; i < 60; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 250));
      final session = await available();
      if (session != null) return session;
    }
    throw const Problem.local(ManagerFault.serviceStartTimeout);
  }

  static Future<bool> _supportsNoTray(String exe, String workingDir) async {
    try {
      final result = await Process.run(
        exe,
        const ['--help'],
        workingDirectory: workingDir,
        runInShell: false,
      ).timeout(const Duration(seconds: 3));
      final text = '${result.stdout}\n${result.stderr}';
      return text.contains('--no-tray');
    } catch (_) {
      return false;
    }
  }
}

class Backend {
  static const int supportedApiVersion = 1;

  final Session session;
  final Future<bool> Function() _owner;
  final IOClient _client = IOClient(
    HttpClient()
      ..findProxy = ((_) => 'DIRECT')
      ..connectionTimeout = const Duration(seconds: 5)
      ..idleTimeout = const Duration(seconds: 15),
  );
  bool closed = false;
  // Every request shares one session, including an already open event stream.
  // Signal its loss once and let the original operation fail without replay.
  final _invalidated = Completer<void>();
  Future<void> get invalidated => _invalidated.future;
  bool get sessionLost => _invalidated.isCompleted;

  Backend(this.session) : _owner = session.validOwner;
  @visibleForTesting
  Backend.forLoopback(this.session, this._owner);
  void close() {
    closed = true;
    _client.close();
  }

  Uri _uri(String route, Map<String, dynamic>? query) {
    // Dots are only valid inside an exact Android package segment.
    if (!RegExp(r'^/[a-zA-Z0-9_/-]+$').hasMatch(route) &&
        !RegExp(
          r'^/instances/[0-9]+/install-new/[a-zA-Z][a-zA-Z0-9_]*(?:\.[a-zA-Z][a-zA-Z0-9_]*)+$',
        ).hasMatch(route)) {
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
    if (closed || sessionLost || !await _owner()) {
      if (!sessionLost) _invalidated.complete();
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
      if (code == 401 || code == 403) {
        if (!sessionLost) _invalidated.complete();
        await response.stream.listen(null).cancel();
        throw Problem.local(ManagerFault.sessionExpired, code);
      }
      final bytes = await _boundedBytes(
        response,
        64 << 10,
      ).timeout(const Duration(seconds: 10));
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
  Future<Uint8List> thumbnail(int index, Future<void>? canceled) async =>
      (await galleryFrame(index, canceled)).png ??
      (throw const Problem.local(ManagerFault.frameUnchanged));

  Future<PreviewFrame> galleryFrame(
    int index,
    Future<void>? canceled, {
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
        abortTrigger: canceled == null
            ? timeout.future
            : Future.any([canceled, timeout.future]),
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

  /// Verifies the standardized HTTP API version (`api_version == 1`) and
  /// confirms the manager owns the expected installation root.
  Future<Json> handshake() async {
    final info = await get('/info');
    if (info['api_version'] != supportedApiVersion ||
        !Session.sameRoot(val(obj(info['root'])['root']), session.root)) {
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
