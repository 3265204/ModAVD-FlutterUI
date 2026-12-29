import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:modavd_fluent/application/next_controller.dart';
import 'package:modavd_fluent/application/next_session.dart';
import 'package:modavd_fluent/domain/next_games.dart';
import 'package:modavd_fluent/domain/next_workspace.dart';
import 'package:modavd_fluent/transport/next_cli.dart';

import 'next_host.dart';

void main() {
  late TestHost host;
  late NextController controller;
  late NextInstance item;
  setUp(() async {
    host = TestHost();
    controller = NextController(host);
    await controller.restore();
    item = controller.current!;
  });
  tearDown(() => controller.dispose());

  test('single capability lookup requires command and whole flag', () {
    final help = {
      'commands': [
        {
          'name': 'install',
          'options': [
            {'flag': '--new-package 包名'},
          ],
        },
      ],
    };
    expect(hasFlag(help, 'install', '--new-package'), isTrue);
    expect(hasFlag(help, 'start', '--new-package'), isFalse);
    expect(hasFlag(help, 'install', '--new'), isFalse);
  });

  test(
    'matches Manager ParseAppTarget including relative activity and length',
    () {
      for (final input in [
        'com.android.settings',
        'a.b/.Main',
        'a.b/_Main',
        'a.b/App.A2',
        'a.b/._',
      ]) {
        expect(validGameTarget(input), isTrue, reason: input);
      }
      for (final input in [
        'a',
        'a.2b',
        'a._b',
        'a.b/',
        'a.b/.',
        'a.b/\$Main',
        'a.b/1Main',
        'a.b/c/d',
        'a.b;cmd',
        'a.b\n',
        'a.b/.A..B',
        'a.b/${'a' * 256}',
        'a.${'b' * 254}',
      ]) {
        expect(validGameTarget(input), isFalse, reason: input);
      }
      expect(() => queryPackage('a.b/.Main'), throwsA(NextError.invalid));
      expect(() => queryPackage('a.b; echo x'), throwsA(NextError.invalid));
    },
  );

  test(
    'no implicit transfers, unsupported bundles or empty initial selection',
    () {
      expect(PlayCoverGame.detected([]), isEmpty);
      expect(
        PlayCoverGame.detected(['com.apple.App', 'com.bluepoch.m.reverse1999']),
        [PlayCoverGame.reverse],
      );
      expect(PlayCoverGame.reverse.package, 'com.shenlan.m.reverse1999');
      expect(
        () => GameRequest.separate(
          PlayCoverGame.reverse,
          'Example',
          consent: false,
          window: true,
        ),
        throwsA(NextError.invalid),
      );
    },
  );

  test(
    'pm path rejects truncation, diagnostic output and nonzero shell status',
    () {
      for (final reply in [
        '',
        'Error',
        'package:/a.apk',
        'package:/a.apk\nmodavd-path:1',
        'Error\nmodavd-path:1',
        'package:a.b\nmodavd-path:0',
        'modavd-path:3',
      ]) {
        expect(
          () => packagePresent({'exit_code': 0, 'output': reply}),
          throwsA(NextError.query),
        );
      }
      expect(
        () => packagePresent({'exit_code': 1, 'output': 'modavd-path:1'}),
        throwsA(NextError.query),
      );
      expect(
        packagePresent({
          'exit_code': 0,
          'output':
              'package:/data/a.apk\npackage:/data/another.apk\nmodavd-path:0',
        }),
        isTrue,
      );
      expect(
        packagePresent({'exit_code': 0, 'output': 'modavd-path:1'}),
        isFalse,
      );
    },
  );

  test('CLI failures are stable and never treat nonzero play as success', () {
    for (final entry in {
      'package_mismatch': NextError.wrongPackage,
      'package_already_installed': NextError.alreadyInstalled,
    }.entries) {
      final data = utf8.encode(
        jsonEncode({
          'ok': false,
          'error': {
            'details': {'reason': entry.key},
          },
        }),
      );
      expect(() => decodeNextReply(data, 1), throwsA(entry.value));
    }
    expect(
      () => decodeNextReply(
        utf8.encode('{"ok":true,"data":{"app":{"ok":false}}}'),
        1,
      ),
      throwsA(NextError.game),
    );
    expect(
      () => decodeNextReply(utf8.encode('{"ok":true,"data":{}}'), 1),
      throwsA(NextError.invalid),
    );
    expect(() => decodeNextReply([0xff], 0), throwsA(NextError.invalid));
  });

  test(
    'reject mismatched root, ambiguous rows, reserved slots and stale state',
    () async {
      for (final data in [
        {...host.inventory, 'root': '/other'},
        {
          ...host.inventory,
          'instances': [device(0), device(0)],
        },
        {
          ...host.inventory,
          'instances': [device(5)],
        },
        {
          ...host.inventory,
          'instances': [
            {...device(0, online: false), 'window': true},
          ],
        },
      ]) {
        expect(
          () => NextInventory.parse(root, data, host.births),
          throwsA(NextError.invalid),
        );
      }
      host.rootId = 'different';
      await controller.power(item, NextOperation.stop);
      expect(controller.error, NextError.workspace);
      expect(host.commands.where((a) => a.first == 'stop'), isEmpty);
    },
  );

  test(
    'Maa picker cannot export to an instance selected later, even after switching back',
    () async {
      host.picker = Completer();
      final future = controller.exportMaa(item);
      controller.select(1);
      controller.select(0);
      host.picker!.complete({'path': '/export'});
      await future;
      expect(host.exports, isEmpty);
      expect(controller.connection, isNull);
    },
  );

  test('a late export cannot escape its detail panel', () async {
    host.export = Completer();
    final future = controller.exportMaa(item);
    await Future<void>.delayed(Duration.zero);
    expect(host.exports, hasLength(1));
    controller.select(1);
    host.export!.complete({'path': '/saved/adb', 'serial': item.serial});
    await future;
    expect(controller.connection, isNull);
  });

  test(
    'Maa path and serial stay together until reboot or endpoint change',
    () async {
      await controller.exportMaa(item);
      expect(controller.connection, (
        path: '/export/adb',
        serial: item.serial,
        boot: item.boot,
      ));
      host.devices[1]!['title'] = 'Another';
      host.devices[0]!['window'] = true;
      await controller.refresh();
      expect(controller.connection?.path, '/export/adb');
      host.scriptPort++;
      await controller.refresh();
      expect(controller.connection, isNull);
      await controller.exportMaa(controller.current!);
      expect(controller.connection, isNotNull);
      host.devices[0] = device(0, started: 'boot-2');
      await controller.refresh();
      expect(controller.connection, isNull);
      await controller.exportMaa(controller.current!);
      host.devices[0]!['serial'] = 'emulator-32120';
      await controller.refresh();
      expect(controller.connection, isNull);
    },
  );

  test('export refuses incorrect serial returned by native bridge', () async {
    host.export = Completer()
      ..complete({'path': '/saved/adb', 'serial': 'emulator-32110'});
    await controller.exportMaa(item);
    expect(controller.error, NextError.stale);
    expect(controller.connection, isNull);
  });

  test(
    'stale shortcuts are removable with an empty list and do not cross roots',
    () async {
      host.prefs['games'] = [
        GameShortcut(item.id, 'a.b', 'first').toJson(),
        {...GameShortcut(item.id, 'a.c', 'old').toJson()}..remove('createdAt'),
        {
          ...GameShortcut(item.id, 'a.e', 'unrelated').toJson(),
          'root': 'other',
        },
      ];
      await controller.restore();
      expect(controller.games(item), hasLength(1));
      expect(controller.hasStale, isTrue);
      host.births['0'] = 'replacement';
      await controller.refresh();
      expect(controller.games(controller.current!), isEmpty);
      host.devices.clear();
      await controller.refresh();
      expect(controller.current, isNull);
      expect(controller.hasStale, isTrue);
      await controller.forget();
      expect(controller.hasStale, isFalse);
      expect(host.prefs['games'], hasLength(1));
      expect(host.prefs['games'].first['root'], 'other');
    },
  );

  test(
    'do not expose a screenshot or Maa connection during shutdown',
    () async {
      host.probe = TestHost.frame;
      await controller.capture(item);
      await controller.exportMaa(item);
      expect(controller.preview?.boot, item.boot);
      expect(controller.connection?.boot, item.boot);
      final stop = controller.power(item, NextOperation.stop);
      expect(controller.connection, isNull);
      expect(controller.preview, isNull);
      await stop;
      expect(controller.error, isNull);
    },
  );

  test('invalid PNG dimensions fail without publishing a preview', () async {
    final bytes = base64Decode(TestHost.frame);
    bytes.fillRange(16, 20, 0);
    host.probe = base64Encode(bytes);
    await controller.capture(item);
    expect(controller.preview, isNull);
    expect(controller.error, NextError.screen);
  });

  test('a late read cannot undo a confirmed shutdown', () async {
    final snapshot = host.inventory;
    host.listing = Completer();
    final pending = host.listing!;
    final read = controller.refresh();
    await Future<void>.delayed(Duration.zero);
    await controller.power(item, NextOperation.stop);
    pending.complete(snapshot);
    await read;
    expect(controller.error, isNull);
    expect(controller.current!.offline, isTrue);
  });

  test(
    'synchronized shutdown requires both method and positive sync acknowledgement',
    () async {
      host.synced = false;
      await controller.power(item, NextOperation.stop);
      expect(controller.error, NextError.unconfirmedStop);
    },
  );

  test(
    'Settings package in a custom game keeps game-specific feedback',
    () async {
      host.failLaunch = true;
      await controller.play(
        item,
        GameRequest.existing('com.android.settings', 'Test', window: true),
      );
      expect(controller.error, NextError.game);
      expect(controller.games(item), isEmpty);
      await controller.power(item, NextOperation.settings);
      expect(controller.error, NextError.settings);
    },
  );

  for (final entry in {
    'drawn': NextNotice.drawn,
    'timeout': NextNotice.drawTimeout,
    'unavailable': NextNotice.drawUnknown,
    'unknown': null,
  }.entries) {
    test(
      'play validates and reports Android draw status ${entry.key}',
      () async {
        host.launchReply = {
          'launched': false,
          'instance': {...item.row, 'window': true},
          'app': {'ok': true, 'package': 'example.app'},
          'game': {'window': entry.key},
        };
        await controller.play(
          item,
          GameRequest.existing('example.app', 'Test', window: true),
        );
        expect(controller.notice, entry.value);
        expect(
          controller.error,
          entry.value == null ? NextError.invalid : null,
        );
        expect(controller.games(item), hasLength(entry.value == null ? 0 : 1));
      },
    );
  }

  test(
    'cold boot, programmatic show, hide and detach go through Manager',
    () async {
      host.devices[0] = device(0, online: false);
      await controller.refresh();
      for (final action in [
        NextOperation.open,
        NextOperation.show,
        NextOperation.hide,
        NextOperation.detach,
      ]) {
        await controller.power(controller.current!, action);
        expect(controller.error, isNull);
      }
      expect(controller.current!.online, isTrue);
      expect(controller.current!.window, isFalse);
      expect(
        host.commands.where((a) => a.first == 'window').map((a) => a.last),
        ['show', 'hide', 'detach'],
      );
    },
  );

  group('PlayCover Android onboarding', () {
    late Directory dir;
    late File apk;
    GameRequest game({bool window = true}) => GameRequest.separate(
      PlayCoverGame.reverse,
      'Example',
      consent: true,
      window: window,
      apk: apk.path,
    );
    setUp(() async {
      dir = await Directory.systemTemp.createTemp('next-apk-');
      apk = await File('${dir.path}/Game sample.apk').writeAsString('test');
    });
    tearDown(() async => dir.delete(recursive: true));

    test(
      'missing app uses exact package and never replaces, independent of window changes',
      () async {
        host.devices[0]!['window'] = true;
        await controller.refresh();
        host.onInstall = () {
          host.devices[0]!['window'] = false;
        };
        await controller.play(controller.current!, game());
        expect(controller.error, isNull);
        expect(
          host.commands.singleWhere((a) => a.first == 'shell').last,
          'pm path --user 0 com.shenlan.m.reverse1999 2>&1; echo modavd-path:\$?',
        );
        expect(host.commands.singleWhere((a) => a.first == 'install'), [
          'install',
          '0',
          apk.path,
          '--new-package',
          'com.shenlan.m.reverse1999',
        ]);
        expect(controller.games(controller.current!).single.device, item.id);
        expect(host.prefs['games'].first['createdAt'], 'birth-0');
      },
    );

    test(
      'restart during install suppresses automatic launch and shortcut',
      () async {
        host.onInstall = () {
          host.devices[0] = device(0, started: 'restarted');
        };
        await controller.play(item, game());
        expect(controller.error, NextError.stale);
        expect(controller.games(item), isEmpty);
        expect(host.commands.where((a) => a.first == 'play'), isEmpty);
      },
    );

    test('an existing package launches without opening a source APK', () async {
      host.probe = 'package:/data/app/base.apk\nmodavd-path:0';
      await apk.delete();
      await controller.play(item, game(window: false));
      expect(controller.error, isNull);
      expect(host.commands.where((a) => a.first == 'install'), isEmpty);
      expect(host.commands.singleWhere((a) => a.first == 'start'), [
        'start',
        '0',
        '--headless',
        '--launch',
        'com.shenlan.m.reverse1999',
      ]);
    });

    test(
      'no installation on ambiguous response, link or unsupported flag',
      () async {
        host.probe = 'shell failed\nmodavd-path:1';
        await controller.play(item, game());
        expect(controller.error, NextError.query);
        host.probe = 'modavd-path:1';
        if (!Platform.isWindows) {
          final link = await Link('${dir.path}/linked.apk').create(apk.path);
          await expectLater(checkLocalApk(link.path), throwsA(NextError.apk));
        }
        host.supportsInstall = false;
        final session = await NextSession.connect(host, root.path);
        await expectLater(
          session.launch(item, game()),
          throwsA(NextError.unsupported),
        );
        expect(host.commands.where((a) => a.first == 'install'), isEmpty);
      },
    );
  });
}
