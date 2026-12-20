import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:modavd_fluent/backend.dart';
import 'package:modavd_fluent/domain/manager_launch.dart';
import 'package:modavd_fluent/main.dart';
import 'package:modavd_fluent/presentation/manager_text.dart';
import 'package:modavd_fluent/model.dart';

import '../tool/motion_preview.dart';

class _DiagnosticTransport extends Backend {
  _DiagnosticTransport()
    : super.forLoopback(
        Session.parse(r'D:\test', {
          'root': r'D:\test',
          'pid': 1,
          'port': 1,
          'url': 'http://127.0.0.1:1/',
          'token': 'f' * 64,
        }),
        () async => true,
      );
  int stoppedFeeds = 0;
  int closedClients = 0;

  @override
  Future<Json> get(String route, [Json? query]) async => switch (route) {
    '/info' => {
      'root': {'root': session.root},
      'version': '0.51',
      'protocol': 2,
    },
    '/instances' => {
      'instances': [
        {'index': 3, 'name': 'Example', 'running': false, 'status': 'offline'},
      ],
    },
    '/jobs' => {'jobs': []},
    '/theme' => {'preference': 'light'},
    '/locale' => {'language': 'en'},
    '/update' => {'can_install': false},
    _ => throw StateError(route),
  };

  @override
  Stream<Event> events({Future<void>? abort}) async* {
    yield (name: 'connected', data: <String, dynamic>{});
    await abort!;
    stoppedFeeds++;
  }

  @override
  void close() {
    closedClients++;
    super.close();
  }
}

void main() {
  const runner = r'D:\测试目录\ui\flutter\modavd_fluent.exe';
  ManagerLaunch detect(List<String> args, {String executable = runner}) =>
      ManagerLaunch.detect(
        windows: true,
        executable: executable,
        arguments: args,
      );

  test(
    'only the single bootstrap flag requests the pipe; a bundled runner never offers an alternate root',
    () {
      expect(ManagerLaunch.packageRoot(runner), r'D:\测试目录');
      expect(ManagerLaunch.runnerFor(r'D:\测试目录'), runner);
      expect(detect(['--managed-session']), ManagerLaunch.managed);
      expect(detect([]), ManagerLaunch.packageEntryOnly);
      expect(
        detect(['--managed-session', '--other']),
        ManagerLaunch.packageEntryOnly,
      );
      expect(
        detect([], executable: r'D:\tools\modavd_fluent.exe'),
        ManagerLaunch.diagnostics,
      );
      expect(
        detect([], executable: r'd:\test\UI\Flutter\ModAVD_Fluent.EXE'),
        ManagerLaunch.packageEntryOnly,
      );
    },
  );

  for (final entry in ManagerLaunch.values) {
    testWidgets('Launcher limits alternate connections in ${entry.name}', (
      t,
    ) async {
      final model = Manager.forLaunch(entry);
      addTearDown(model.dispose);
      await t.pumpWidget(Launcher(manager: model));
      await t.pumpAndSettle();
      final shell = t.state<ShellState>(find.byType(Shell));
      final advanced = find.text(shell.strings.advancedConnection);
      if (entry == ManagerLaunch.diagnostics) {
        expect(advanced, findsOneWidget);
        await t.tap(advanced);
        await t.pumpAndSettle();
        expect(find.text(shell.strings.selectInstallHintText), findsOneWidget);
        expect(find.text(shell.strings.connectExisting), findsOneWidget);
        expect(find.text(shell.strings.launchAndConnect), findsOneWidget);
      } else {
        expect(advanced, findsNothing);
        expect(find.text(shell.strings.packageEntryOnlyText), findsOneWidget);
        await expectLater(
          model.connect(r'D:\unrelated'),
          throwsA(
            isA<Problem>().having(
              (e) => e.fault,
              'fault',
              ManagerFault.packageEntryOnly,
            ),
          ),
        );
        expect(model.connecting, isFalse);
        expect(model.connected, isFalse);
      }
      await t.pumpWidget(const SizedBox.shrink());
      expect(t.takeException(), isNull);
    });
  }

  testWidgets('engine rows translate names without changing versions', (
    t,
  ) async {
    final manager = MotionPreviewManager(probeFrames: false);
    addTearDown(manager.dispose);
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(1140, 980);
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    await manager.writeLanguage('zh-CN');
    await t.pumpWidget(Launcher(manager: manager));
    await t.pumpAndSettle();
    final shell = t.state<ShellState>(find.byType(Shell));
    shell.go(1);
    await t.pumpAndSettle();
    expect(find.text('模拟器程序'), findsOneWidget);
    expect(find.text('Android 系统镜像'), findsOneWidget);
    expect(find.text('平台工具'), findsOneWidget);
    expect(find.text('35.6.11'), findsOneWidget);
    expect(find.text('DEV fixture'), findsNothing);
    await manager.writeLanguage('en');
    await t.pumpAndSettle();
    expect(find.text('Emulator'), findsOneWidget);
    expect(find.text('Android system image'), findsOneWidget);
    expect(find.text('Platform tools'), findsOneWidget);
    expect(find.text('35.6.11'), findsOneWidget);
    await t.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('fake integrated DEV Settings never offers a manual disconnect', (
    t,
  ) async {
    final manager = MotionPreviewManager(probeFrames: false);
    addTearDown(manager.dispose);
    expect(manager.entry, ManagerLaunch.managed);
    expect(manager.connected, isTrue);
    expect(manager.entry.permitsManualConnection, isFalse);
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(1140, 830);
    addTearDown(t.view.resetDevicePixelRatio);
    addTearDown(t.view.resetPhysicalSize);
    await t.pumpWidget(Launcher(manager: manager));
    await t.pumpAndSettle();
    final shell = t.state<ShellState>(find.byType(Shell));
    shell.go(5);
    await t.pumpAndSettle();
    expect(find.text(shell.strings.appSettings), findsWidgets);
    expect(find.text(shell.strings.disconnectService), findsNothing);
    await manager.writeLanguage('en');
    await t.pumpAndSettle();
    expect(find.text(shell.strings.disconnectService), findsNothing);
    expect(manager.connected, isTrue);
    expect(manager.instances, isNotEmpty);
    await t.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
    'standalone diagnostics disconnect aborts only its own connection',
    (t) async {
      final frontend = _DiagnosticTransport();
      final manager = Manager.withTransport((_) => frontend);
      addTearDown(manager.dispose);
      await manager.connectManaged(() async => frontend.session);
      expect(manager.entry, ManagerLaunch.diagnostics);
      expect(manager.entry.permitsManualConnection, isTrue);
      await t.pumpWidget(Launcher(manager: manager));
      await t.pumpAndSettle();
      final shell = t.state<ShellState>(find.byType(Shell));
      expect(manager.connected, isTrue);
      expect(manager.live, isTrue);
      final lease = manager.actions;
      shell.go(5);
      await t.pumpAndSettle();
      final button = find.text(shell.strings.disconnectService);
      expect(button, findsOneWidget);
      await t.tap(button);
      await t.pumpAndSettle();
      expect(manager.connected, isFalse);
      expect(manager.live, isFalse);
      expect(frontend.closedClients, 1);
      expect(frontend.stoppedFeeds, 1);
      expect(lease.current, isFalse);
      expect(find.text(shell.strings.advancedConnection), findsOneWidget);
      await t.tap(find.text(shell.strings.advancedConnection));
      await t.pumpAndSettle();
      expect(find.text(shell.strings.connectExisting), findsOneWidget);
      await t.pumpWidget(const SizedBox.shrink());
    },
  );
}
