import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:modavd_fluent/application/next_actions.dart';
import 'package:modavd_fluent/backend.dart';
import 'package:modavd_fluent/domain/next_games.dart';
import 'package:modavd_fluent/l10n/generated/app_localizations_en.dart';
import 'package:modavd_fluent/model.dart';

const source = PlayCoverGame.reverse;
const route = '/api/instances/0';
const root = '/test/ModAVD';

Json instance({bool online = true}) => {
  'index': 0,
  'name': 'mas_0',
  'title': '',
  'created_at': 'first',
  'path': '/test/mas_0.avd',
  'engine': 'next',
  'engine_caps': {'known': true, 'boot': true, 'window_hide': true},
  'running': online,
  'booted': online,
  'status': online ? 'online' : 'offline',
  'pid': online ? 144 : 0,
  'started_at_ms': online ? 710 : 0,
};

/// Exercise the real session, multipart request, SSE decoder and job ledger.
class _Device {
  final manager = Manager.withTransport(
    (session) => Backend.forLoopback(session, () async => true),
  );
  final page = Completer<void>();
  final strings = AppLocalizationsEn();
  final writes = <String>[];
  final ready = Completer<void>();
  final uploaded = Completer<void>();
  late final HttpServer server;
  late final HttpResponse feed;
  late final Session session;
  Json row = instance();
  bool installed = false, cached = false, hold = false;
  String? refused;
  String launchTarget = source.package;
  bool missing = false;
  Json? job;
  int checks = 0;
  NextActions get action => NextActions(manager, row, strings, page);

  Future<void> init() async {
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    session = Session.parse(
      root,
      {
        'root': root,
        'port': server.port,
        'pid': 1,
        'token': 'f' * 64,
        'url': 'http://127.0.0.1:${server.port}/',
      },
      windows: false,
      macOS: true,
    );
    server.listen(handle);
    manager.addListener(() {
      if (manager.live && !ready.isCompleted) ready.complete();
    });
    await manager.connectSession(() async => session);
    await ready.future.timeout(const Duration(seconds: 5));
  }

  Future<void> close() async {
    if (!page.isCompleted) page.complete();
    manager.dispose();
    await server.close(force: true);
  }

  Future<void> handle(HttpRequest req) async {
    final out = req.response;
    out.headers.contentType = ContentType.json;
    final body = await utf8.decodeStream(req);
    final path = req.uri.path;
    expect(req.headers.value('Cookie'), 'modavd_ui_${server.port}=${'f' * 64}');
    if (req.method != 'GET') writes.add('${req.method} $path');
    void send(Json result) => out.write(jsonEncode(result));
    switch (path) {
      case '/api/info':
        send({
          'api_version': 1,
          'root': {'root': root},
          'install_new_package': true,
          'game_sessions': true,
        });
      case '/api/theme':
      case '/api/locale':
        send({});
      case '/api/instances':
        send({
          'instances': [row],
        });
      case '/api/jobs':
        send({
          'jobs': [?job],
        });
      case '/api/events':
        feed = out;
        feed.headers.contentType = ContentType(
          'text',
          'event-stream',
          charset: 'utf-8',
        );
        feed.bufferOutput = false;
        feed.write(':connected\n\n');
        await feed.flush();
        return;
      case route:
        send(row);
      case '$route/packages':
        checks++;
        send({
          'packages': [
            if (installed) {'package': source.package},
          ],
          if (cached) 'cached': true,
        });
      case '$route/start':
      case '$route/install-new/com.shenlan.m.reverse1999':
        final boot = path.endsWith('/start');
        if (boot) {
          expect(jsonDecode(body), {'headless': true});
          row = instance();
        } else {
          expect(req.headers.contentType!.mimeType, 'multipart/form-data');
          expect(body, contains('name="apk"; filename="sample.apk"'));
          expect(body, contains('TEST-APK'));
          installed = refused == null;
          uploaded.complete();
        }
        final receipt = {
          'id': 'j${writes.length}',
          'index': 0,
          'kind': boot ? 'start' : 'install',
          'state': 'running',
        };
        job = receipt;
        out.statusCode = 202;
        send(receipt);
        await out.close();
        if (hold) return;
        job = {
          ...receipt,
          'state': refused == null ? 'done' : 'failed',
          if (refused != null)
            'error': {
              'details': {'reason': refused},
            },
        };
        feed.write('event: job\ndata: ${jsonEncode(job)}\n\n');
        await feed.flush();
        return;
      case '$route/launch':
        expect(jsonDecode(body), {'app': launchTarget});
        send({
          'instance': row,
          'app': {'ok': !missing, if (missing) 'code': 'app_not_installed'},
        });
      case '$route/window':
      case '$route/window/hide':
        send({});
      default:
        out.statusCode = 404;
        send({
          'error': {'message': 'unexpected $path'},
        });
    }
    await out.close();
  }
}

void main() {
  late _Device device;
  late Directory dir;
  late File file;
  late GameRequest request;
  Future<bool> yes(String path) async => true;
  setUp(() async {
    device = _Device();
    await device.init();
    dir = await Directory.systemTemp.createTemp('next-test-');
    file = await File('${dir.path}/sample.apk').writeAsString('TEST-APK');
    request = GameRequest.separate(
      source,
      'Reverse',
      consent: true,
      window: false,
      apk: file.path,
    );
  });
  tearDown(() async {
    await device.close();
    await dir.delete(recursive: true);
  });

  test(
    'offline device uses one headless start, bounded first install and SSE completion before launch',
    () async {
      device.row = instance(online: false);
      expect(
        await device.action.play(
          request,
          confirmInstall: (path) async {
            expect(path, file.path);
            expect(device.writes, ['POST $route/start']);
            return true;
          },
        ),
        isTrue,
      );
      expect(device.checks, 2);
      expect(device.writes, [
        'POST $route/start',
        'POST $route/install-new/${source.package}',
        'POST $route/launch',
      ]);
    },
  );

  for (final target in [
    'com.android.settings/.Settings',
    'com.android.vending',
    source.package,
  ]) {
    test(
      'launch $target directly without consulting the filtered package list',
      () async {
        device.launchTarget = target;
        device.cached = true;
        final choice = GameRequest.existing(target, 'Saved', window: false);
        expect(
          await device.action.play(
            choice,
            confirmInstall: (_) async => fail('unexpected install'),
          ),
          isTrue,
        );
        expect(device.checks, 0);
        expect(device.writes, ['POST $route/launch']);
      },
    );
  }

  test(
    'a missing existing app never triggers an install or a saved shortcut',
    () async {
      device.missing = true;
      await expectLater(
        device.action.play(
          GameRequest.existing(source.package, 'Missing', window: false),
          confirmInstall: yes,
        ),
        throwsA(
          isA<Problem>().having(
            (e) => e.message,
            'launch error',
            device.strings.nextMacGameError,
          ),
        ),
      );
      expect(device.checks, 0);
      expect(device.writes, ['POST $route/launch']);
    },
  );

  test(
    'a headless manager can launch a saved windowed game without a display',
    () async {
      device.manager.info.remove('game_sessions');
      final action = device.action;
      await expectLater(action.window(), throwsA(isA<Problem>()));
      await expectLater(action.window(detach: true), throwsA(isA<Problem>()));
      await expectLater(action.window(hide: true), throwsA(isA<Problem>()));
      expect(
        await action.play(
          GameRequest.existing(source.package, 'Saved', window: true),
          confirmInstall: yes,
        ),
        isTrue,
      );
      expect(device.writes, ['POST $route/launch']);
    },
  );

  test(
    'an installed game is opened without reinstalling or asking for a file',
    () async {
      device.installed = true;
      await file.delete();
      await device.action.play(
        request,
        confirmInstall: (_) async => fail('unexpected install'),
      );
      expect(device.writes, ['POST $route/launch']);
    },
  );

  test(
    'cancel, stale package cache, missing capability or a missing birth never fall back to regular install',
    () async {
      expect(
        await device.action.play(request, confirmInstall: (_) async => false),
        isFalse,
      );
      device.cached = true;
      await expectLater(
        device.action.play(request, confirmInstall: yes),
        throwsA(isA<Problem>()),
      );
      device.cached = false;
      device.manager.info.remove('install_new_package');
      await expectLater(
        device.action.play(request, confirmInstall: yes),
        throwsA(isA<Problem>()),
      );
      device.manager.info['install_new_package'] = true;
      device.row.remove('created_at');
      await expectLater(
        device.action.play(request, confirmInstall: yes),
        throwsA(isA<Problem>()),
      );
      expect(device.writes, isEmpty);
    },
  );

  for (final link in [false, true]) {
    test(
      'a confirmed APK cannot turn into a ${link ? 'link' : 'different file'}',
      () async {
        await expectLater(
          device.action.play(
            request,
            confirmInstall: (_) async {
              if (link) {
                final copy = await file.rename('${dir.path}/target.apk');
                await Link(file.path).create(copy.path);
              } else {
                await file.writeAsString('DIFFERENT APK');
              }
              return true;
            },
          ),
          throwsA(
            isA<Problem>().having(
              (p) => p.fault,
              'fault',
              ManagerFault.invalidApkFile,
            ),
          ),
        );
        expect(device.writes, isEmpty);
      },
      skip: link && Platform.isWindows,
    );
  }

  for (final change in [
    'created_at',
    'pid',
    'started_at_ms',
    'serial',
    'title',
    'page',
    'session',
  ]) {
    test(
      'a change to $change while confirming cannot redirect the APK',
      () async {
        await expectLater(
          device.action.play(
            request,
            confirmInstall: (_) async {
              switch (change) {
                case 'page':
                  device.page.complete();
                case 'session':
                  device.manager.disconnect();
                default:
                  device.row[change] = 'changed';
              }
              return true;
            },
          ),
          throwsA(
            isA<Problem>().having(
              (p) => p.fault,
              'fault',
              ManagerFault.instanceTargetChanged,
            ),
          ),
        );
        expect(device.writes, isEmpty);
      },
    );
  }

  for (final reason in ['package_already_installed', 'package_mismatch']) {
    test('a $reason event cannot lead to a launch or second upload', () async {
      device.refused = reason;
      await expectLater(
        device.action.play(request, confirmInstall: yes),
        throwsA(
          isA<Problem>().having(
            (p) => p.message,
            'reason',
            reason == 'package_mismatch'
                ? device.strings.nextMacWrongPackage
                : device.strings.nextMacExistsPackage,
          ),
        ),
      );
      expect(device.writes, ['POST $route/install-new/${source.package}']);
    });
  }

  test(
    'closing the page while the server owns an install abandons the follow-up only',
    () async {
      device.hold = true;
      final result = expectLater(
        device.action.play(request, confirmInstall: yes),
        throwsA(isA<Problem>()),
      );
      await device.uploaded.future;
      device.page.complete();
      await result.timeout(const Duration(seconds: 3));
      expect(device.writes, ['POST $route/install-new/${source.package}']);
    },
  );

  test('a disabled display action does not block a saved game', () async {
    final next = device.action;
    obj(
      device.row['engine_caps'],
    ).addAll(<String, bool>{'window_show': false, 'window_detach': false});
    await expectLater(next.window(), throwsA(isA<Problem>()));
    await expectLater(next.window(detach: true), throwsA(isA<Problem>()));
    expect(
      await next.play(
        GameRequest.existing(source.package, 'Saved', window: true),
        confirmInstall: yes,
      ),
      isTrue,
    );
    expect(device.writes, ['POST $route/launch']);
  });

  test('window verbs remain distinct and hide is capability-gated', () async {
    final next = device.action;
    await next.window();
    await next.window(hide: true);
    await next.window(detach: true);
    obj(device.row['engine_caps']).remove('window_hide');
    await expectLater(next.window(hide: true), throwsA(isA<Problem>()));
    expect(device.writes, [
      'POST $route/window',
      'POST $route/window/hide',
      'DELETE $route/window',
    ]);
  });

  test(
    'package-specific URI validation does not allow arbitrary paths with dots',
    () async {
      for (final path in [
        '../app',
        'com.app/..',
        'a.b/c.d',
        'bad..pkg',
        'missing.dot/other',
      ]) {
        await expectLater(
          device.manager.api.post('/instances/0/install-new/$path', {}),
          throwsA(
            isA<Problem>().having(
              (p) => p.fault,
              'fault',
              ManagerFault.routeUnsupported,
            ),
          ),
        );
      }
      expect(device.writes, isEmpty);
    },
  );
}
