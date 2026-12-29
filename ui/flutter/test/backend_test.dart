import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:modavd_fluent/backend.dart';
import 'package:modavd_fluent/model.dart';

const root = r'C:\FluentLab';
String get token => 'a' * 64;
Json state(int port, {String? customRoot, String? customToken, int pid = 1}) => {
  'root': customRoot ?? root,
  'pid': pid,
  'port': port,
  'url': 'http://127.0.0.1:$port/',
  'token': customToken ?? token,
};

void main() {
  test('session validates the exact loopback endpoint and root', () {
    expect(Session.sameRoot(root, r'c:\fluentlab\', windows: true), isTrue);
    expect(Session.sameRoot('/opt/ModAVD/', '/opt/ModAVD', windows: false), isTrue);
    for (final change in [
      {'root': r'C:\Other'},
      {'url': 'http://localhost:1000/'},
      {'url': 'http://127.0.0.1:1000/?t=x'},
      {'port': 0},
      {'token': 'short'},
      {'pid': -1},
    ]) {
      expect(
        () => Session.parse(root, {...state(1000), ...change}, windows: true),
        throwsA(isA<Problem>()),
      );
    }
  });

  test('ui-*.json discovery scans state directory and skips stale files', () async {
    final temp = await Directory.systemTemp.createTemp('modavd-state-');
    addTearDown(() => temp.delete(recursive: true));
    final rootA = r'D:\ModAVD-A';
    final rootB = r'D:\ModAVD-B';

    // Valid active state file for rootA
    await File('${temp.path}${Platform.pathSeparator}ui-0123456789abcdef.json')
        .writeAsString(jsonEncode(state(41001, customRoot: rootA, pid: 101)));
    // Valid state file for rootB, but ownerCheck will treat pid 202 as stale
    await File('${temp.path}${Platform.pathSeparator}ui-fedcba9876543210.json')
        .writeAsString(jsonEncode(state(41002, customRoot: rootB, pid: 202)));
    // Unrelated / malformed files must be ignored safely
    await File('${temp.path}${Platform.pathSeparator}ui-nothex1234567890.json')
        .writeAsString('not-json');
    await File('${temp.path}${Platform.pathSeparator}other.json')
        .writeAsString('{}');

    final foundA = await Session.findForRoot(
      r'd:\modavd-a\',
      stateDir: temp,
      windows: true,
      ownerCheck: (s) async => s.pid == 101,
    );
    expect(foundA, isNotNull);
    expect(foundA!.port, 41001);

    final foundB = await Session.findForRoot(
      rootB,
      stateDir: temp,
      windows: true,
      ownerCheck: (s) async => s.pid == 101,
    );
    expect(foundB, isNull);

    final running = await Session.discoverRunning(
      stateDir: temp,
      windows: true,
      ownerCheck: (s) async => s.pid == 101,
    );
    expect(running.map((s) => s.root), [rootA]);
  });

  test('handshake rejects missing or unsupported api_version', () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    final b = Backend.forLoopback(
      Session.parse(root, state(server.port), windows: true),
      () async => true,
    );
    addTearDown(() async {
      b.close();
      await server.close(force: true);
    });
    var apiVersion = Object(); // omitted on first call
    server.listen((req) async {
      final res = req.response;
      if (apiVersion is int) {
        res.write(
          jsonEncode({
            'api_version': apiVersion,
            'protocol': 2,
            'root': {'root': root},
          }),
        );
      } else {
        res.write(
          jsonEncode({
            'protocol': 2,
            'root': {'root': root},
          }),
        );
      }
      await res.close();
    });

    await expectLater(
      b.handshake(),
      throwsA(
        isA<Problem>().having(
          (e) => e.fault,
          'fault',
          ManagerFault.protocolMismatch,
        ),
      ),
    );
    apiVersion = 2;
    await expectLater(
      b.handshake(),
      throwsA(
        isA<Problem>().having(
          (e) => e.fault,
          'fault',
          ManagerFault.protocolMismatch,
        ),
      ),
    );
    apiVersion = 1;
    expect((await b.handshake())['api_version'], 1);
  });

  test(
    'real loopback contract: owner, cookie, origin, no redirection, SSE and upload',
    () async {
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      var owner = true;
      final b = Backend.forLoopback(
        Session.parse(root, state(server.port), windows: true),
        () async => owner,
      );
      final visited = <String>[];
      addTearDown(() async {
        b.close();
        await server.close(force: true);
      });
      server.listen((request) async {
        visited.add(request.uri.path);
        expect(
          request.headers.value('cookie'),
          'modavd_ui_${server.port}=$token',
        );
        expect(
          request.headers.value('origin'),
          'http://127.0.0.1:${server.port}',
        );
        final response = request.response;
        switch (request.uri.path) {
          case '/api/info':
            response.write(
              jsonEncode({
                'api_version': 1,
                'protocol': 2,
                'root': {'root': root},
              }),
            );
          case '/api/redirect':
            response.statusCode = 307;
            response.headers.set('Location', '/not-allowed');
          case '/api/events':
            response.headers.contentType = ContentType(
              'text',
              'event-stream',
              charset: 'utf-8',
            );
            response.write(
              'event: job\r\ndata: {"id":"j1",\r\ndata: "state":"done"}\r\n\r\n',
            );
          case '/api/instances/2':
            expect(request.method, 'PATCH');
            expect(jsonDecode(await utf8.decoder.bind(request).join()), {
              'title': '测试',
            });
            response.write('{}');
          case '/api/instances/2/install':
            expect(
              request.headers.contentType?.mimeType,
              'multipart/form-data',
            );
            expect(
              await utf8.decoder.bind(request).join(),
              contains('name="apk"'),
            );
            response.statusCode = 202;
            response.write('{"state":"running","id":"j2"}');
          case '/api/failure':
            response.statusCode = 422;
            response.write(
              jsonEncode({
                'error': {
                  'message': 'blocked',
                  'advice': 'review',
                  'code': 'not_ready',
                  'details': {'missing_components': 'system-image,emulator'},
                },
              }),
            );
          default:
            response.statusCode = 404;
        }
        await response.close();
      });
      expect((await b.handshake())['api_version'], 1);
      await b.request('PATCH', '/instances/2', body: {'title': '测试'});
      final temp = await Directory.systemTemp.createTemp('fluent-contract-');
      final file = await File(
        '${temp.path}${Platform.pathSeparator}fixture.apk',
      ).writeAsString('synthetic');
      addTearDown(() async {
        await file.delete();
        await temp.delete();
      });
      final result = await b.request(
        'POST',
        '/instances/2/install',
        files: [file.path],
        field: 'apk',
      );
      expect(result['state'], 'running');
      final events = await b.events().toList();
      expect(events.last.data['id'], 'j1');
      await expectLater(b.get('/redirect'), throwsA(isA<Problem>()));
      await expectLater(
        b.get('/failure'),
        throwsA(
          isA<Problem>()
              .having((e) => e.status, 'status', 422)
              .having((e) => e.code, 'code', 'not_ready')
              .having((e) => e.missingComponents, 'components', {
                'system-image',
                'emulator',
              })
              .having((e) => e.message, 'diagnostic', 'blocked\nreview'),
        ),
      );
      owner = false;
      await expectLater(b.get('/info'), throwsA(isA<Problem>()));
      expect(visited, [
        '/api/info',
        '/api/instances/2',
        '/api/instances/2/install',
        '/api/events',
        '/api/redirect',
        '/api/failure',
      ]);
    },
  );

  test(
    'Manager automatically rediscovers new port and token after 401/restart',
    () async {
      final server1 = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      final server2 = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      final token1 = 'a' * 64;
      final token2 = 'b' * 64;
      var s1Events = 0;
      HttpResponse? s1Feed;
      HttpResponse? s2Feed;

      addTearDown(() async {
        await server1.close(force: true);
        await server2.close(force: true);
      });

      server1.listen((req) async {
        final res = req.response;
        switch (req.uri.path) {
          case '/api/info':
            res.write(
              jsonEncode({
                'api_version': 1,
                'version': '1.8.0',
                'root': {'root': root},
              }),
            );
          case '/api/instances':
            res.write(jsonEncode({'instances': []}));
          case '/api/jobs':
            res.write(jsonEncode({'jobs': []}));
          case '/api/theme' || '/api/locale':
            res.write('{}');
          case '/api/events':
            s1Events++;
            if (s1Events == 1) {
              s1Feed = res;
              res.headers.contentType = ContentType('text', 'event-stream');
              res.bufferOutput = false;
              res.write(':ok\r\n\r\n');
              await res.flush();
              return;
            }
            res.statusCode = 401;
            res.write('{}');
          default:
            res.statusCode = 404;
        }
        await res.close();
      });

      server2.listen((req) async {
        expect(
          req.headers.value('cookie'),
          'modavd_ui_${server2.port}=$token2',
        );
        final res = req.response;
        switch (req.uri.path) {
          case '/api/info':
            res.write(
              jsonEncode({
                'api_version': 1,
                'version': '1.9.0',
                'root': {'root': root},
              }),
            );
          case '/api/instances':
            res.write(
              jsonEncode({
                'instances': [
                  {'index': 1, 'title': 'Rotated', 'running': false},
                ],
              }),
            );
          case '/api/jobs':
            res.write(jsonEncode({'jobs': []}));
          case '/api/theme' || '/api/locale':
            res.write('{}');
          case '/api/events':
            s2Feed = res;
            res.headers.contentType = ContentType('text', 'event-stream');
            res.bufferOutput = false;
            res.write(':ok\r\n\r\n');
            await res.flush();
            return;
          default:
            res.statusCode = 404;
        }
        await res.close();
      });

      final session1 = Session.parse(
        root,
        state(server1.port, customToken: token1, pid: 10),
        windows: true,
      );
      final session2 = Session.parse(
        root,
        state(server2.port, customToken: token2, pid: 20),
        windows: true,
      );

      var rotated = false;
      final manager = Manager.withTransport(
        (s) => Backend.forLoopback(s, () async => !rotated || s.pid == 20),
        reopenSession: (_) async => rotated ? session2 : null,
        reconnectTimeout: const Duration(seconds: 5),
        reconnectPollInterval: const Duration(milliseconds: 20),
      );
      addTearDown(manager.dispose);

      await manager.connectSession(() async => session1);
      final live1 = Completer<void>();
      void onLive1() {
        if (manager.live && !live1.isCompleted) live1.complete();
      }
      manager.addListener(onLive1);
      onLive1();
      await live1.future.timeout(const Duration(seconds: 3));
      manager.removeListener(onLive1);
      expect(manager.info['version'], '1.8.0');

      // Simulate manager update restart: old server drops stream and rotates to server2.
      rotated = true;
      await s1Feed?.close();

      final live2 = Completer<void>();
      void onLive2() {
        if (manager.live && manager.info['version'] == '1.9.0' && !live2.isCompleted) {
          live2.complete();
        }
      }
      manager.addListener(onLive2);
      onLive2();
      await live2.future.timeout(const Duration(seconds: 5));
      manager.removeListener(onLive2);

      expect(manager.expired, isFalse);
      expect(manager.instances.single['title'], 'Rotated');
      await s2Feed?.close();
    },
  );

  test('leaving a page aborts its pending manual macOS screenshot', () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    final client = Backend.forLoopback(
      Session.parse(root, state(server.port), windows: true),
      () async => true,
    );
    addTearDown(() async {
      client.close();
      await server.close(force: true);
    });
    final page = Completer<void>();
    final pending = Completer<void>();
    server.listen((req) {
      expect(req.uri.path, '/api/instances/2/screenshot');
      pending.complete();
    });
    final result = runZoned(
      () => client.captureManually(2),
      zoneValues: {Backend.pageReadCancellation: page.future},
    );
    final check = expectLater(
      result,
      throwsA(isA<http.RequestAbortedException>()),
    );
    await pending.future.timeout(const Duration(seconds: 2));
    page.complete();
    await check.timeout(const Duration(seconds: 2));
  }, skip: !Platform.isMacOS);

  test(
    'tile PNG request is authenticated, capped and opt-in for a specific instance',
    () async {
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      final b = Backend.forLoopback(
        Session.parse(root, state(server.port), windows: true),
        () async => true,
      );
      addTearDown(() async {
        b.close();
        await server.close(force: true);
      });
      final png = base64Decode(
        'iVBORw0KGgoAAAANSUhEUgAAAAIAAAABCAIAAAB7QOjdAAAAD0lEQVR4nGNgiN/BEL8DAAY4Ai/VBmROAAAAAElFTkSuQmCC',
      );
      var seen = 0;
      server.listen((req) async {
        seen++;
        expect(req.method, 'GET');
        expect(req.headers.value('accept'), 'image/png');
        expect(req.headers.value('cookie'), 'modavd_ui_${server.port}=$token');
        final r = req.response;
        switch (req.uri.path) {
          case '/api/instances/2/screenshot':
            r.headers.contentType = ContentType('image', 'png');
            r.headers.set('X-Shot-Frame', 'frame-1');
            if (req.uri.queryParameters['after'] == 'frame-1') {
              r.statusCode = 204;
            } else {
              r.add(png);
            }
          case '/api/instances/3/screenshot':
            r.headers.contentType = ContentType('image', 'png');
            r.add(List.filled(40, 0));
          case '/api/instances/4/screenshot':
            r.statusCode = 409;
          default:
            r.statusCode = 404;
        }
        await r.close();
      });
      final cancel = Completer<void>().future;
      await expectLater(b.thumbnail(-1, cancel), throwsA(isA<Problem>()));
      expect(await b.thumbnail(2, cancel), png);
      await expectLater(b.thumbnail(3, cancel), throwsA(isA<Problem>()));
      await expectLater(
        b.thumbnail(4, cancel),
        throwsA(isA<Problem>().having((e) => e.status, 'status', 409)),
      );
      final snapshot = await b.galleryFrame(2, cancel);
      expect(snapshot.frame, 'frame-1');
      expect((await b.galleryFrame(2, cancel, after: 'frame-1')).png, isNull);
      expect(seen, 5);
    },
  );
}
