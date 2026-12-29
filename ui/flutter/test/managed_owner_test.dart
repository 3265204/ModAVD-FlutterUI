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

      final macSession = Session.fromState(
        {
          'pid': 2048,
          'port': 31457,
          'url': 'http://127.0.0.1:31457/',
          'root': '/Volumes/Test/ModAVD',
          'token': 'c' * 64,
        },
        windows: false,
        macOS: true,
      );
      expect(await macSession.validOwner(), isTrue);
      expect(args, [2048, 31457, '/Volumes/Test/ModAVD/ModAVD']);
    },
  );
}
