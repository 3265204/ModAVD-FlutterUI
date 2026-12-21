import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:modavd_fluent/backend.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Linux accepts only a managed session for the local package', () {
    const root = '/tmp/Flutter test';
    Session launch(String image, int pid) => Session.managed(
      executable: '$root/ui/flutter/modavd_fluent',
      parentPid: pid,
      parentImagePath: image,
      packet: jsonEncode({
        'bootstrap': 1,
        'pid': 12,
        'port': 3456,
        'url': 'http://127.0.0.1:3456/',
        'root': root,
        'token': 'b' * 64,
      }),
    );
    expect(launch('$root/modavd-gui', 12).root, root);
    expect(() => launch('/tmp/modavd-gui', 12), throwsA(isA<Problem>()));
    expect(() => launch('$root/modavd-gui', 13), throwsA(isA<Problem>()));
  });

  test(
    'managed bootstrap pins the renamed OS parent in the same package',
    () async {
      const executable = r'C:\ModAVD\ui\flutter\modavd_fluent.exe';
      final state = <String, Object>{
        'bootstrap': 1,
        'pid': 912,
        'port': 47149,
        'url': 'http://127.0.0.1:47149/',
        'root': r'C:\ModAVD',
        'token': 'a' * 64,
      };
      const manager = r'C:\ModAVD\ModAVD-FlutterUI(beta).exe';
      Session boot(
        String exe,
        int parent,
        Map<String, Object> fields, {
        String image = manager,
      }) => Session.managed(
        executable: exe,
        parentPid: parent,
        parentImagePath: image,
        packet: jsonEncode(fields),
      );
      final accepted = boot(executable, 912, state);
      expect(accepted.root, r'C:\ModAVD');
      expect(accepted.pid, 912);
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
      expect(await accepted.validOwner(), isTrue);
      expect(args, [912, 47149, manager]);
      expect(
        await boot(
          executable,
          912,
          state,
          image: r'C:\ModAVD\ModAVD.exe',
        ).validOwner(),
        isTrue,
      );
      expect(args, [912, 47149, r'C:\ModAVD\ModAVD.exe']);
      expect(
        () => boot(executable, 912, state, image: r'C:\Other\ModAVD.exe'),
        throwsA(isA<Problem>()),
      );
      expect(
        () => boot(executable, 912, state, image: 'ModAVD.exe'),
        throwsA(isA<Problem>()),
      );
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
        () => boot(executable, 912, {
          ...state,
          'url': 'http://example.org:47149/',
        }),
        throwsA(isA<Problem>()),
      );
      expect(
        () => boot(executable, 912, {...state, 'bootstrap': 2}),
        throwsA(isA<Problem>()),
      );
    },
  );
}
