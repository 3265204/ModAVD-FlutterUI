import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:modavd_fluent/backend.dart';
import 'package:modavd_fluent/domain/manager_launch.dart';
import 'package:modavd_fluent/main.dart';
import 'package:modavd_fluent/presentation/manager_text.dart';
import 'package:modavd_fluent/model.dart';

import '../tool/motion_preview.dart';

class _StandaloneTransport extends Backend {
  _StandaloneTransport()
    : super.forLoopback(
        Session.parse(
          r'D:\test',
          {
            'root': r'D:\test',
            'pid': 1,
            'port': 1,
            'url': 'http://127.0.0.1:1/',
            'token': 'f' * 64,
          },
          windows: true,
        ),
        () async => true,
      );
  int stoppedFeeds = 0;
  int closedClients = 0;

  @override
  Future<Json> get(String route, [Json? query]) async => switch (route) {
    '/info' => {
      'api_version': 1,
      'root': {'root': session.root},
      'version': '1.9.0',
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
    '/boot-count' => {'enabled': true},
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
  test('ManagerLaunch parses --root arguments and detects adjacent installs', () {
    expect(
      ManagerLaunch.parseRootArgument(['--root', r'D:\ModAVD']),
      r'D:\ModAVD',
    );
    expect(
      ManagerLaunch.parseRootArgument(['--root=/opt/ModAVD']),
      '/opt/ModAVD',
    );
    expect(ManagerLaunch.parseRootArgument([]), isNull);

    expect(
      ManagerLaunch.candidateRootsForExecutable(
        r'D:\ModAVD\ui\flutter\modavd_fluent.exe',
        windows: true,
      ),
      [r'D:\ModAVD\ui\flutter', r'D:\ModAVD'],
    );
    expect(
      ManagerLaunch.candidateRootsForExecutable(
        '/opt/ModAVD/ui/flutter/modavd_fluent',
        windows: false,
      ),
      ['/opt/ModAVD/ui/flutter', '/opt/ModAVD'],
    );

    final explicit = ManagerLaunch.detect(
      windows: true,
      executable: r'D:\tools\modavd_fluent.exe',
      arguments: ['--root', r'E:\MyModAVD'],
      isValidInstall: (_) => false,
    );
    expect(explicit.initialRoot, r'E:\MyModAVD');
    expect(explicit.autoConnect, isTrue);

    final adjacent = ManagerLaunch.detect(
      windows: false,
      linux: true,
      executable: '/opt/ModAVD/ui/flutter/modavd_fluent',
      arguments: const [],
      isValidInstall: (dir) => dir == '/opt/ModAVD',
    );
    expect(adjacent.initialRoot, '/opt/ModAVD');
    expect(adjacent.autoConnect, isTrue);

    final standalone = ManagerLaunch.detect(
      windows: true,
      executable: r'D:\tools\modavd_fluent.exe',
      arguments: const [],
      isValidInstall: (_) => false,
    );
    expect(standalone.initialRoot, isNull);
    expect(standalone.autoConnect, isFalse);
  });

  testWidgets('standalone Launcher shows direct connection form immediately', (
    t,
  ) async {
    final model = Manager();
    addTearDown(model.dispose);
    await t.pumpWidget(Launcher(manager: model));
    await t.pumpAndSettle();
    final shell = t.state<ShellState>(find.byType(Shell));
    expect(find.text(shell.strings.selectInstallHintText), findsOneWidget);
    expect(find.text(shell.strings.launchAndConnect), findsOneWidget);
    expect(find.text(shell.strings.connectExisting), findsOneWidget);
    await t.pumpWidget(const SizedBox.shrink());
    expect(t.takeException(), isNull);
  });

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

  testWidgets('standalone Settings allows disconnecting and switching root', (
    t,
  ) async {
    final frontend = _StandaloneTransport();
    final manager = Manager.withTransport((_) => frontend);
    addTearDown(manager.dispose);
    await manager.connectSession(() async => frontend.session);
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
    expect(find.text(shell.strings.launchAndConnect), findsOneWidget);
    expect(find.text(shell.strings.connectExisting), findsOneWidget);
    await t.pumpWidget(const SizedBox.shrink());
  });
}
