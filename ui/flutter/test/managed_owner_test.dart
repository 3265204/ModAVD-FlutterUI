import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:modavd_fluent/backend.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('stateDirectory follows API v1 OS conventions', () {
    final winDir = Session.stateDirectory(
      windows: true,
      linux: false,
      macOS: false,
      environment: {'LOCALAPPDATA': r'C:\TestProfile\AppData\Local'},
    );
    expect(winDir?.path, r'C:\TestProfile\AppData\Local\ModAVD');

    final linuxXdg = Session.stateDirectory(
      windows: false,
      linux: true,
      macOS: false,
      environment: {'XDG_CACHE_HOME': '/tmp/cache', 'HOME': '/home/alice'},
    );
    expect(linuxXdg?.path, '/tmp/cache/ModAVD');

    final linuxHome = Session.stateDirectory(
      windows: false,
      linux: true,
      macOS: false,
      environment: {'HOME': '/home/alice'},
    );
    expect(linuxHome?.path, '/home/alice/.cache/ModAVD');

    final macDir = Session.stateDirectory(
      windows: false,
      linux: false,
      macOS: true,
      environment: {'HOME': '/Users/alice'},
    );
    expect(macDir?.path, '/Users/alice/Library/Application Support/ModAVD');
  });

  test(
    'Session.fromState and validOwner pin the platform manager executable',
    () async {
      const owner = MethodChannel('modavd/owner');
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      List<Object?>? args;
      messenger.setMockMethodCallHandler(owner, (call) async {
        expect(call.method, 'check');
        args = List<Object?>.from(call.arguments as List);
        return true;
      });
      addTearDown(() => messenger.setMockMethodCallHandler(owner, null));

      final winSession = Session.fromState({
        'pid': 912,
        'port': 47149,
        'url': 'http://127.0.0.1:47149/',
        'root': r'C:\ModAVD',
        'token': 'a' * 64,
      }, windows: true);
      expect(await winSession.validOwner(), isTrue);
      expect(args, [912, 47149, r'C:\ModAVD\ModAVD.exe']);

      final linuxSession = Session.fromState(
        {
          'pid': 1234,
          'port': 51234,
          'url': 'http://127.0.0.1:51234/',
          'root': '/opt/ModAVD',
          'token': 'b' * 64,
        },
        windows: false,
        macOS: false,
      );
      expect(await linuxSession.validOwner(), isTrue);
      expect(args, [1234, 51234, '/opt/ModAVD/modavd-gui']);
    },
  );

  test(
    'macOS discovers the running tools manager and pins only that owner',
    () async {
      final root = await Directory.systemTemp.createTemp('manager-owner-');
      addTearDown(() => root.delete(recursive: true));
      final app = '${root.path}/ModAVD.app/Contents/MacOS/ModAVD';
      final tool = '${root.path}/tools/modavd-manager';
      for (final p in [app, tool, '${root.path}/tools/modavd']) {
        File(p).createSync(recursive: true);
      }
      final pinned = File(tool).resolveSymbolicLinksSync();
      final state = {
        'pid': 2048,
        'port': 31457,
        'url': 'http://127.0.0.1:31457/',
        'root': root.path,
        'token': 'c' * 64,
      };
      const owner = MethodChannel('modavd/owner');
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      var first = true;
      var live = true;
      messenger.setMockMethodCallHandler(owner, (call) async {
        if (first) {
          expect(call.method, 'match');
          expect(call.arguments, [
            2048,
            31457,
            root.path,
            [app, tool],
          ]);
          first = false;
          return live ? pinned : null;
        }
        expect(call.method, 'check');
        expect(call.arguments, [2048, 31457, pinned]);
        return live;
      });
      addTearDown(() => messenger.setMockMethodCallHandler(owner, null));
      final session = Session.fromState(state, windows: false, macOS: true);
      expect(await session.validOwner(), isTrue);
      expect(await session.validOwner(), isTrue);
      live = false;
      expect(await session.validOwner(), isFalse);
      first = true;
      expect(
        await Session.fromState(
          state,
          windows: false,
          macOS: true,
        ).validOwner(),
        isFalse,
      );
    },
    skip: Platform.isWindows,
  );
}
