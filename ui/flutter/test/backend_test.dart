import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:modavd_fluent/backend.dart';

const root = r'C:\FluentLab';
String get token => 'a' * 64;
Json state(int port) => {
  'root': root,
  'pid': 1,
  'port': port,
  'url': 'http://127.0.0.1:$port/',
  'token': token,
};

void main() {
  test('managed bootstrap accepts only its runner, OS parent and package', () {
    const executable = r'C:\ModAVD\ui\flutter\modavd_fluent.exe';
    final state = <String, Object>{
      'bootstrap': 1,
      'pid': 912,
      'port': 47149,
      'url': 'http://127.0.0.1:47149/',
      'root': r'C:\ModAVD',
      'token': 'a' * 64,
    };
    Session boot(String exe, int parent, Map<String, Object> fields) =>
        Session.managed(
          executable: exe,
          parentPid: parent,
          parentImagePath: r'C:\ModAVD\ModAVD.exe',
          packet: jsonEncode(fields),
        );
    final accepted = boot(executable, 912, state);
    expect(accepted.root, r'C:\ModAVD');
    expect(accepted.pid, 912);
    expect(() => boot(executable, 913, state), throwsA(isA<Problem>()));
    expect(
      () => boot(r'C:\Other\modavd_fluent.exe', 912, state),
      throwsA(isA<Problem>()),
    );
    expect(
      () => boot(executable, 912, {...state, 'root': r'C:\Other'}),
      throwsA(isA<Problem>()),
    );
    expect(
      () =>
          boot(executable, 912, {...state, 'url': 'http://example.org:47149/'}),
      throwsA(isA<Problem>()),
    );
    expect(
      () => boot(executable, 912, {...state, 'bootstrap': 2}),
      throwsA(isA<Problem>()),
    );
  });
  test('session validates the exact loopback endpoint and root', () {
    expect(Session.key(root), Session.key(r'c:\fluentlab\'));
    for (final change in [
      {'root': r'C:\Other'},
      {'url': 'http://localhost:1000/'},
      {'url': 'http://127.0.0.1:1000/?t=x'},
      {'port': 0},
      {'token': 'short'},
      {'pid': -1},
    ]) {
      expect(
        () => Session.parse(root, {...state(1000), ...change}),
        throwsA(isA<Problem>()),
      );
    }
  });

  test(
    'real loopback contract: owner, cookie, origin, no redirection, SSE and upload',
    () async {
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      var owner = true;
      final b = Backend.forLoopback(
        Session.parse(root, state(server.port)),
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
      expect((await b.handshake())['protocol'], 2);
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
    'tile PNG request is authenticated, capped and opt-in for a specific instance',
    () async {
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      final b = Backend.forLoopback(
        Session.parse(root, state(server.port)),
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
