import 'dart:typed_data' show BytesBuilder;
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:file_selector/file_selector.dart';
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
    await Process.start(
      exe,
      launchArgs,
      workingDirectory: root,
      environment: environment,
      includeParentEnvironment: !isMacOS,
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
  Backend(this.session) : _owner = session.validOwner;
  @visibleForTesting
  Backend.forLoopback(this.session, this._owner);
  void close() {
    closed = true;
    _client.close();
  }

  Uri _uri(String route, Map<String, dynamic>? query) {
    // Dots are only valid inside an exact Android package segment or icon filename.
    if (!RegExp(r'^/[a-zA-Z0-9_/-]+$').hasMatch(route) &&
        !RegExp(
          r'^/instances/[0-9]+/install-new/[a-zA-Z][a-zA-Z0-9_]*(?:\.[a-zA-Z][a-zA-Z0-9_]*)+$',
        ).hasMatch(route) &&
        !RegExp(r'^/app-icons/[a-zA-Z0-9_-]+(?:\.[a-zA-Z0-9]+)?$').hasMatch(route)) {
      throw const Problem.local(ManagerFault.routeUnsupported);
    }
    Map<String, dynamic>? normalized;
    if (query != null && query.isNotEmpty) {
      normalized = <String, dynamic>{};
      query.forEach((key, value) {
        if (value == null) return;
        if (value is Iterable) {
          final items = value.where((e) => e != null).map((e) => e.toString()).toList();
          if (items.isNotEmpty) normalized![key] = items;
        } else {
          normalized![key] = value.toString();
        }
      });
      if (normalized.isEmpty) normalized = null;
    }
    return Uri(
      scheme: 'http',
      host: '127.0.0.1',
      port: session.port,
      path: '/api$route',
      queryParameters: normalized,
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

  Future<http.StreamedResponse> _rawSend(
    http.BaseRequest req, {
    Duration? timeout,
  }) async {
    if (closed || !await _owner()) {
      throw const Problem.local(ManagerFault.managerChanged, 401);
    }
    req.followRedirects = false;
    req.headers['Cookie'] = 'modavd_ui_${session.port}=${session._token}';
    req.headers['Origin'] = req.url.origin;
    return _client.send(req).timeout(timeout ?? const Duration(seconds: 90));
  }

  Future<Never> _throwForStatus(http.StreamedResponse response) async {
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

  Future<http.StreamedResponse> _send(
    http.BaseRequest req, {
    bool upload = false,
  }) async {
    final response = await _rawSend(
      req,
      timeout: Duration(seconds: upload ? 900 : 90),
    );
    if (response.statusCode >= 300) {
      await _throwForStatus(response);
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

  /// Sends a raw GET request that preserves `200`, `204`, and `409` status
  /// codes (draining `204`/`409`) while enforcing owner, cookie/origin, and
  /// `401`/`403`/error handling identically to [_send].
  Future<({int statusCode, Uint8List bytes, Map<String, String> headers})>
  getBinary(
    String route, {
    Map<String, dynamic>? query,
    Future<void>? abort,
    Duration timeout = const Duration(seconds: 90),
    int maxBytes = 32 << 20,
    String? accept,
  }) async {
    final url = _uri(route, query);
    final effectiveAbort =
        abort ?? Zone.current[pageReadCancellation] as Future<void>?;
    final req = effectiveAbort == null
        ? http.Request('GET', url)
        : http.AbortableRequest('GET', url, abortTrigger: effectiveAbort);
    if (accept != null) req.headers['Accept'] = accept;
    final res = await _rawSend(req, timeout: timeout);
    final code = res.statusCode;
    final headers = Map<String, String>.unmodifiable(res.headers);
    if (code == 204 || code == 409) {
      await res.stream.drain<void>();
      return (statusCode: code, bytes: Uint8List(0), headers: headers);
    }
    if (code >= 300) {
      await _throwForStatus(res);
    }
    final bytes = await _boundedBytes(res, maxBytes).timeout(timeout);
    return (statusCode: code, bytes: bytes, headers: headers);
  }

  Future<dynamic> postBytes(
    String route,
    Uint8List bytes, {
    required String contentType,
    Map<String, dynamic>? query,
    bool binary = false,
  }) async {
    final url = _uri(route, query);
    final req = http.Request('POST', url)
      ..headers['Content-Type'] = contentType
      ..bodyBytes = bytes;
    final response = await _send(req);
    final out = await _boundedBytes(
      response,
      (binary ? 32 : 8) << 20,
    ).timeout(const Duration(seconds: 90));
    if (binary) return out;
    if (out.isEmpty) return <String, dynamic>{};
    try {
      return jsonDecode(utf8.decode(out));
    } on FormatException {
      throw const Problem.local(ManagerFault.invalidJsonResponse);
    }
  }

  Future<dynamic> postMultipartFiles(
    String route,
    String fieldName,
    List<XFile> files, {
    Map<String, dynamic>? query,
  }) async {
    final url = _uri(route, query);
    final multi = http.MultipartRequest('POST', url);
    for (final file in files) {
      final path = file.path;
      final filename = file.name.isNotEmpty
          ? file.name
          : (path.isNotEmpty ? paths.basename(path) : 'file.bin');
      if (path.isNotEmpty && await File(path).exists()) {
        multi.files.add(
          await http.MultipartFile.fromPath(
            fieldName,
            path,
            filename: filename,
          ),
        );
      } else {
        multi.files.add(
          http.MultipartFile.fromBytes(
            fieldName,
            await file.readAsBytes(),
            filename: filename,
          ),
        );
      }
    }
    final response = await _send(multi, upload: true);
    final bytes = await _boundedBytes(
      response,
      8 << 20,
    ).timeout(const Duration(seconds: 90));
    if (bytes.isEmpty) return <String, dynamic>{};
    try {
      return jsonDecode(utf8.decode(bytes));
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
  Future<Json> postWithQuery(
    String route, {
    Object? body = const <String, dynamic>{},
    Map<String, dynamic>? query,
  }) async => obj(await request('POST', route, body: body, query: query));
  Future<Json> put(
    String route, [
    Object? body = const <String, dynamic>{},
    Map<String, dynamic>? query,
  ]) async => obj(await request('PUT', route, body: body, query: query));
  Future<Json> patch(
    String route, [
    Object? body = const <String, dynamic>{},
    Map<String, dynamic>? query,
  ]) async => obj(await request('PATCH', route, body: body, query: query));
  Future<Json> delete(
    String route, [
    Object? body = const <String, dynamic>{},
    Map<String, dynamic>? query,
  ]) async => obj(await request('DELETE', route, body: body, query: query));

  // ---- Public HTTP API v1 Typed Endpoints (strictly excluding internal APIs)

  // Theme, PageState, Locale, BootCount
  Future<Json> getTheme() => get('/theme');
  Future<Json> putTheme({String? preference, String? color}) => put('/theme', {
    'preference': ?preference,
    'color': ?color,
  });
  Future<Json> getPageState() => get('/page-state');
  Future<Json> putPageState(Json body) => put('/page-state', body);
  Future<Json> getLocale() => get('/locale');
  Future<Json> putLocale(String preference) =>
      put('/locale', {'preference': preference});
  Future<Json> getBootCount() => get('/boot-count');
  Future<Json> putBootCount(bool enabled) =>
      put('/boot-count', {'enabled': enabled});

  // Create batches, Diagnostics, Archive, Host, Open
  Future<Json> getCreateBatch(String id) => get('/create-batches/$id');
  Future<Json> cancelCreateBatch(String id) =>
      post('/create-batches/$id/cancel');
  Future<Json> getRecentDiagInstances() => get('/diag/recent-instances');
  Future<Json> getDiagReportConfig() => get('/diag/report-config');
  Future<Json> collectDiagnostics({List<int>? instances, bool? bugReport}) =>
      post('/diag/collect', {
        'instances': ?instances,
        'bug_report': ?bugReport,
      });
  Future<Json> getDiagnosticsPreview(int index) =>
      get('/instances/$index/diagnostics/preview');
  Future<Json> exportInstance(int index, String path) =>
      post('/instances/$index/export', {'path': path});
  Future<Json> importInstance(String path, {String? title}) =>
      post('/instances/import', {
        'path': path,
        if (title != null && title.isNotEmpty) 'title': title,
      });
  Future<Json> forgetStorage(int index) => post(
    '/instances/$index/forget-storage',
    {'confirm_forget_storage': true},
  );
  Future<Json> getHostGpus() => get('/host-gpus');
  Future<Json> arrangeWindows() => post('/windows/arrange');
  Future<Json> openTarget(String what, {int? index, String? job}) =>
      post('/open', {
        'what': what,
        'index': ?index,
        if (job != null && job.isNotEmpty) 'job': job,
      });

  // Proxy, Apps, Launcher
  Future<Json> getProxy(int index) => get('/instances/$index/proxy');
  Future<Json> putProxy(int index, Json body) =>
      put('/instances/$index/proxy', body);
  Future<Json> getPackages(int index) => get('/instances/$index/packages');
  Future<Json> suggestProxy() => get('/proxy/suggest');
  Future<Json> probeProxy(String addr) =>
      post('/proxy/probe', {'addr': addr});
  Future<Json> getApps(int index, {bool fresh = false}) =>
      get('/instances/$index/apps', fresh ? {'fresh': '1'} : null);
  Future<({int statusCode, Uint8List bytes, Map<String, String> headers})>
  getAppIcon(String hash, {Future<void>? abort}) =>
      getBinary('/app-icons/$hash', abort: abort, maxBytes: 4 << 20);
  Future<Json> launchApp(int index, String app) =>
      post('/instances/$index/launch', {'app': app});

  // Instance Disk, System, Window, Lifecycle, Boss Keys
  Future<Json> getDiskDetails(int index) => get('/instances/$index/disk');
  Future<Json> compactDisk(int index) =>
      post('/instances/$index/disk-compact');
  Future<Json> reclaimDisk(int index, {required bool yes}) =>
      post('/instances/$index/disk-reclaim', {'yes': yes});
  Future<Json> detachWindow(int index) => delete('/instances/$index/window');
  Future<Json> showWindow(int index) => post('/instances/$index/window');
  Future<Json> hideWindow(int index) => post('/instances/$index/window/hide');
  Future<Json> getAppRoot(int index) => get('/instances/$index/app-root');
  Future<Json> setAppRoot(int index, bool enabled) =>
      post('/instances/$index/app-root', {'enabled': enabled});
  Future<Json> installPlayStore(int index) =>
      post('/instances/$index/playstore-install');
  Future<Json> uninstallPlayStore(int index) =>
      post('/instances/$index/playstore-uninstall');
  Future<Json> getGsfId(int index) =>
      get('/instances/$index/playstore-gsfid');
  Future<Json> installKsu(int index) => post('/instances/$index/ksu-install');
  Future<Json> uninstallKsu(int index, {bool purge = false}) =>
      post('/instances/$index/ksu-uninstall', {'purge': purge});
  Future<Json> getKsuModules(int index) =>
      get('/instances/$index/ksu-modules');
  Future<Json> installKsuModules(int index, List<XFile> files) async => obj(
    await postMultipartFiles('/instances/$index/ksu-modules/install', 'file', files),
  );
  Future<Json> removeKsuModule(int index, String id) =>
      post('/instances/$index/ksu-modules/remove', {'id': id});
  Future<Json> setGles32(int index, {required bool enabled}) =>
      post('/instances/$index/${enabled ? 'gles32-on' : 'gles32-off'}');
  Future<Json> restoreBridge(int index) =>
      post('/instances/$index/bridge-restore');
  Future<Json> resumeCreate(int index) => post('/instances/$index/resume');
  Future<Json> cloneInstance(int index, String title, {String? storageDir}) =>
      post('/instances/$index/clone', {
        'title': title,
        if (storageDir != null && storageDir.isNotEmpty)
          'storage_dir': storageDir,
      });
  Future<Json> getBossKeys() => get('/boss-keys');
  Future<Json> checkBossKey(String key, {int? ignoreIndex}) => post(
    '/boss-keys/check',
    {'key': key, 'ignore_index': ?ignoreIndex},
  );

  // Components, FrameGen, Game Import, Update
  Future<Json> getComponents({String? engine}) => get(
    '/components',
    engine != null && engine.isNotEmpty ? {'engine': engine} : null,
  );
  Future<Json> getComponentsLicense({String? source, bool? playStore}) => get(
    '/components/license',
    {
      if (source != null && source.isNotEmpty) 'source': source,
      if (playStore == true) 'play_store': '1',
    },
  );
  Future<Json> getComponentsSource() => get('/components/source');
  Future<Json> putComponentsSource(Json body) =>
      put('/components/source', body);
  Future<Json> fetchComponents(Json body) => post('/components/fetch', body);
  Future<Json> importPlayStoreFiles(List<XFile> files) async =>
      obj(await postMultipartFiles('/components/import-playstore', 'file', files));
  Future<Json> importKsuFiles(List<XFile> files) async =>
      obj(await postMultipartFiles('/components/import-ksu', 'file', files));
  Future<Json> getFrameGenLicense(String id) =>
      get('/components/framegen-license', {'id': id});
  Future<Json> fetchFrameGen(
    String id, {
    required bool acceptLicense,
    required String licenseSha256,
  }) => post('/components/fetch-framegen', {
    'id': id,
    'accept_license': acceptLicense,
    'license_sha256': licenseSha256,
  });
  Future<Json> removeFrameGen(String id) =>
      post('/components/remove-framegen', {'id': id});
  Future<Json> getFrameGenCapabilities() =>
      get('/components/framegen-capabilities');
  Future<Json> fetchKsu() => post('/components/fetch-ksu');

  Future<Json> getGameSources({int? target}) => get(
    '/game-sources',
    target != null ? {'target': target.toString()} : null,
  );
  Future<Json> pickGameSource() => post('/game-sources/pick');
  Future<Json> addAdbGameSource(int port) =>
      post('/game-sources/adb', {'port': port});
  Future<Json> browseGameSource(Json body) =>
      post('/game-sources/browse', body);
  Future<Json> endBrowseGameSource(String sessionId) =>
      post('/game-sources/browse/end', {'session_id': sessionId});
  Future<Json> estimateGameImport(int index, Json body) =>
      post('/game-sources/estimate', {'target': index, ...body});
  Future<Json> importGames(int index, Json body) =>
      post('/instances/$index/import-game', body);

  Future<Json> getUpdate() => get('/update');
  Future<Json> checkUpdate() => post('/update/check');
  Future<Json> updateSettings(Json body) => post('/update/settings', body);
  Future<Json> applyUpdate(Json body) => post('/update/apply', body);

  // Keymap Native / Vendor / Macro
  Future<Json> getKeymap(int index) => get('/instances/$index/keymap');
  Future<Json> putKeymap(
    int index,
    Json doc, {
    required int revision,
    bool upgrade = false,
  }) => put(
    '/instances/$index/keymap',
    doc,
    {'revision': revision, if (upgrade) 'upgrade': '2'},
  );
  Future<Json> getKeymapCapabilities(int index) =>
      get('/instances/$index/keymap/capabilities');
  Future<Json> importKeymap(
    int index, {
    required int revision,
    bool upgrade = false,
    String? vendor,
    int? rotation,
    String? keyboardLayout,
    int? width,
    int? height,
    String? sourceInstall,
    String? sourceIndex,
    String? sourceFile,
    String? candidateHash,
    String? sourceHash,
    bool allowPartial = false,
    Uint8List? bytes,
    String contentType = 'application/json',
  }) async {
    final query = <String, dynamic>{
      'revision': revision,
      if (upgrade) 'upgrade': '2',
      'vendor': ?vendor,
      'rotation': ?rotation,
      'keyboardLayout': ?keyboardLayout,
      'width': ?width,
      'height': ?height,
      'sourceInstall': ?sourceInstall,
      'sourceIndex': ?sourceIndex,
      'sourceFile': ?sourceFile,
      'candidateHash': ?candidateHash,
      'sourceHash': ?sourceHash,
      if (allowPartial) 'allowPartial': '1',
    };
    if (bytes != null) {
      return obj(
        await postBytes(
          '/instances/$index/keymap/import',
          bytes,
          contentType: contentType,
          query: query,
        ),
      );
    }
    return postWithQuery(
      '/instances/$index/keymap/import',
      body: const <String, dynamic>{},
      query: query,
    );
  }

  Future<Json> replaceKeymap(
    int index, {
    required String profileId,
    required int revision,
    bool upgrade = false,
    required Uint8List bytes,
    String contentType = 'application/json',
  }) async => obj(
    await postBytes(
      '/instances/$index/keymap/replace',
      bytes,
      contentType: contentType,
      query: {
        'profile': profileId,
        'revision': revision,
        if (upgrade) 'upgrade': '2',
      },
    ),
  );

  Future<Json> undoReplaceKeymap(int index, {required int revision}) =>
      postWithQuery(
        '/instances/$index/keymap/undo-replace',
        body: const <String, dynamic>{},
        query: {'revision': revision},
      );
  Future<Json> restoreKeymapV1(
    int index, {
    required int revision,
    bool disabled = false,
  }) => postWithQuery(
    '/instances/$index/keymap/restore-v1',
    body: const <String, dynamic>{},
    query: {'revision': revision, if (disabled) 'disabled': '1'},
  );
  Future<Uint8List> exportKeymap(
    int index, {
    String? profile,
    String? macro,
    int? revision,
  }) async =>
      (await getBinary(
        '/instances/$index/keymap/export',
        query: {
          'profile': ?profile,
          'macro': ?macro,
          'revision': ?revision,
        },
      )).bytes;
  Future<List<int>> getMacroBackups(int index) async {
    final res = await request('GET', '/instances/$index/keymap/macro-backups');
    return res is List ? res.whereType<int>().toList() : const [];
  }

  Future<Json> getMacroBackup(int index, int revision) =>
      get('/instances/$index/keymap/macro-backups/$revision');
  Future<Uint8List> exportKeymapDraft(Json doc) async => Uint8List.fromList(
    await request(
          'POST',
          '/keymap/draft-export',
          body: doc,
          binary: true,
        )
        as List<int>,
  );
  Future<dynamic> previewNativeKeymap(
    Uint8List bytes, {
    String contentType = 'application/json',
    bool binary = false,
  }) => postBytes(
    '/keymap/native-preview',
    bytes,
    contentType: contentType,
    binary: binary,
  );
  Future<Json> previewVendorKeymap({
    required String vendor,
    required int rotation,
    String? keyboardLayout,
    int? width,
    int? height,
    String? sourceInstall,
    String? sourceIndex,
    String? sourceFile,
    Uint8List? bytes,
  }) async {
    final query = <String, dynamic>{
      'vendor': vendor,
      'rotation': rotation,
      'keyboardLayout': ?keyboardLayout,
      'width': ?width,
      'height': ?height,
      'sourceInstall': ?sourceInstall,
      'sourceIndex': ?sourceIndex,
      'sourceFile': ?sourceFile,
    };
    if (bytes != null) {
      return obj(
        await postBytes(
          '/keymap/vendor-preview',
          bytes,
          contentType: 'application/octet-stream',
          query: query,
        ),
      );
    }
    return postWithQuery(
      '/keymap/vendor-preview',
      body: const <String, dynamic>{},
      query: query,
    );
  }

  Future<Json> previewInstanceVendorKeymap(
    int index, {
    required String vendor,
    required int rotation,
    String? keyboardLayout,
    int? width,
    int? height,
    String? sourceInstall,
    String? sourceIndex,
    String? sourceFile,
    Uint8List? bytes,
  }) async {
    final query = <String, dynamic>{
      'vendor': vendor,
      'rotation': rotation,
      'keyboardLayout': ?keyboardLayout,
      'width': ?width,
      'height': ?height,
      'sourceInstall': ?sourceInstall,
      'sourceIndex': ?sourceIndex,
      'sourceFile': ?sourceFile,
    };
    if (bytes != null) {
      return obj(
        await postBytes(
          '/instances/$index/keymap/vendor-preview',
          bytes,
          contentType: 'application/octet-stream',
          query: query,
        ),
      );
    }
    return postWithQuery(
      '/instances/$index/keymap/vendor-preview',
      body: const <String, dynamic>{},
      query: query,
    );
  }

  Future<Uint8List> createVendorDraft(
    int index, {
    required String vendor,
    required int rotation,
    required String draftHash,
    required List<int> rewrite,
    String? keyboardLayout,
    int? width,
    int? height,
    String? sourceInstall,
    String? sourceIndex,
    String? sourceFile,
    bool allowPartial = false,
    bool macros = false,
    Uint8List? bytes,
  }) async {
    final query = <String, dynamic>{
      'vendor': vendor,
      'rotation': rotation,
      'draftHash': draftHash,
      'rewrite': rewrite.map((e) => e.toString()).toList(),
      'keyboardLayout': ?keyboardLayout,
      'width': ?width,
      'height': ?height,
      'sourceInstall': ?sourceInstall,
      'sourceIndex': ?sourceIndex,
      'sourceFile': ?sourceFile,
      if (allowPartial) 'allowPartial': '1',
      if (macros) 'macros': '1',
    };
    return Uint8List.fromList(
      await postBytes(
            '/instances/$index/keymap/vendor-draft',
            bytes ?? Uint8List(0),
            contentType: 'application/octet-stream',
            query: query,
            binary: true,
          )
          as List<int>,
    );
  }

  Future<List<Json>> getVendorSources({
    required String vendor,
    String? sourceInstall,
    String? sourceIndex,
  }) async {
    final res = await request(
      'GET',
      '/keymap/vendor-sources',
      query: {
        'vendor': vendor,
        'sourceInstall': ?sourceInstall,
        'sourceIndex': ?sourceIndex,
      },
    );
    return rows(res);
  }

  Future<Json> previewLdPlayerMacro(String text) async => obj(
    await postBytes(
      '/keymap/ldplayer-macro-preview',
      Uint8List.fromList(utf8.encode(text)),
      contentType: 'text/plain; charset=utf-8',
    ),
  );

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
