import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:modavd_fluent/backend.dart';
import 'package:modavd_fluent/model.dart';
import 'package:modavd_fluent/transport/manager_events.dart';

Stream<List<int>> oneByte(String text) =>
    Stream.fromIterable(utf8.encode(text).map((byte) => [byte]));

Future<void> until(Manager manager, bool Function() ready) async {
  if (ready()) return;
  final signal = Completer<void>();
  void check() {
    if (ready() && !signal.isCompleted) signal.complete();
  }

  manager.addListener(check);
  try {
    await signal.future.timeout(const Duration(seconds: 6));
  } finally {
    manager.removeListener(check);
  }
}

void main() {
  test(
    'SSE is framed by blank lines across CRLF, UTF-8 and multiline JSON boundaries',
    () async {
      const packet =
          ':keepalive\r\nevent: log\r\ndata: {"job_id":"j1",\r\ndata: "msg":"你好"}\r\n\r\n'
          'event: ping\ndata: {}\n\nevent: job\ndata: {"state":"run';
      final messages = await managerEvents(oneByte(packet)).toList();
      expect(messages.map((event) => event.name), ['log', 'ping']);
      expect(messages.first.data['msg'], '你好');
      expect(messages.last.data, isEmpty);
    },
  );

  test(
    'overlong frames, truncated UTF-8 and invalid JSON never become empty valid snapshots',
    () async {
      await expectLater(
        managerEvents(
          oneByte("event: job\ndata: ${'x' * 200}"),
          maximum: 64,
        ).drain<void>(),
        throwsA(
          isA<Problem>().having(
            (e) => e.fault,
            'fault',
            ManagerFault.responseTooLarge,
          ),
        ),
      );
      for (final input in [
        oneByte('event: instances\ndata: []\n\n'),
        oneByte('event: job\ndata: {\n\n'),
        Stream.value([0xf0, 0x9f]),
      ]) {
        await expectLater(
          managerEvents(input).drain<void>(),
          throwsA(
            isA<Problem>().having(
              (e) => e.fault,
              'fault',
              ManagerFault.invalidJsonResponse,
            ),
          ),
        );
      }
    },
  );

  test(
    'real loopback: event beats HTTP 202, bad snapshot preserves state, disconnect never replays a write',
    () async {
      const root = r'D:\manager-loopback';
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      final session = Session.parse(root, {
        'root': root,
        'pid': 1,
        'port': server.port,
        'url': 'http://127.0.0.1:${server.port}/',
        'token': 'a' * 64,
      });
      final manager = Manager.withTransport(
        (s) => Backend.forLoopback(s, () async => true),
      );
      addTearDown(() async {
        manager.dispose();
        await server.close(force: true);
      });
      final job = {
        'id': 'j41',
        'index': 2,
        'kind': 'start',
        'state': 'running',
      };
      final delivered = Completer<void>();
      manager.addListener(() {
        if (!delivered.isCompleted &&
            manager.jobs.firstOrNull?['state'] == 'done') {
          delivered.complete();
        }
      });
      late HttpResponse feed;
      int writes = 0, subscriptions = 0;
      bool malformed = false;
      server.listen((req) async {
        final out = req.response;
        out.headers.contentType = ContentType.json;
        await req.drain<void>();
        switch (req.uri.path) {
          case '/api/info':
            out.write(
              jsonEncode({
                'api_version': 1,
                'protocol': 2,
                'root': {'root': root},
              }),
            );
          case '/api/theme':
          case '/api/locale':
            out.write('{}');
          case '/api/instances':
            out.write(
              jsonEncode({
                'instances': [
                  {'index': 2, 'name': malformed ? 'must not leak' : 'Demo'},
                ],
              }),
            );
          case '/api/jobs':
            out.write(
              jsonEncode(
                malformed
                    ? {'jobs': 'bad'}
                    : {
                        'jobs': [if (writes > 0) job],
                      },
              ),
            );
          case '/api/events':
            subscriptions++;
            if (subscriptions == 1) {
              feed = out;
              feed.headers.contentType = ContentType(
                'text',
                'event-stream',
                charset: 'utf-8',
              );
              feed.bufferOutput = false;
              feed.write(':ready\r\n\r\n');
              await feed.flush();
              return;
            }
            out.statusCode = 401;
            out.write('{}');
          case '/api/instances/2/start':
            writes++;
            expect(req.method, 'POST');
            final done = jsonEncode({...job, 'state': 'done'});
            feed.write('event: job\r\ndata: $done\r\n\r\n');
            await feed.flush();
            await delivered.future.timeout(const Duration(seconds: 5));
            out.statusCode = 202;
            out.write(jsonEncode(job));
          case '/api/no-message':
            out.statusCode = 422;
            out.write(
              jsonEncode({
                'error': {
                  'code': 'not_ready',
                  'details': {'missing_components': 'system-image'},
                },
              }),
            );
          default:
            out.statusCode = 404;
        }
        await out.close();
      });
      await manager.connectSession(() async => session);
      await until(manager, () => manager.live);
      final actions = manager.actions;
      final result = await actions.submit('/instances/2/start');
      expect(result?.kind, ReceiptKind.task);
      expect(result?.tasks.single.state, JobState.completed);
      expect(manager.pending, 0);
      malformed = true;
      await expectLater(
        manager.refresh(),
        throwsA(
          isA<Problem>().having(
            (e) => e.fault,
            'fault',
            ManagerFault.invalidJsonResponse,
          ),
        ),
      );
      expect(manager.instances.single['name'], 'Demo');
      expect(manager.jobs.single['state'], 'done');
      malformed = false;
      await expectLater(
        manager.api.get('/no-message'),
        throwsA(
          isA<Problem>()
              .having((e) => e.status, 'status', 422)
              .having((e) => e.code, 'code', 'not_ready')
              .having((e) => e.missingComponents, 'components', {
                'system-image',
              })
              .having(
                (e) => e.fault,
                'fallback',
                ManagerFault.managerRequestFailed,
              ),
        ),
      );
      await feed.close();
      await until(manager, () => manager.expired);
      expect(subscriptions, 2);
      expect(writes, 1);
      expect(manager.jobs.single['state'], 'done');
      expect(actions.writable, isFalse);
      await expectLater(
        actions.submit('/instances/2/start'),
        throwsA(isA<Problem>()),
      );
      manager.disconnect();
      expect(actions.current, isFalse);
      expect(await actions.submit('/instances/2/start'), isNull);
      expect(writes, 1);
    },
  );
}
