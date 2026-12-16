import 'dart:typed_data';

import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:modavd_fluent/backend.dart';
import 'package:modavd_fluent/domain/instance_target.dart';
import 'package:modavd_fluent/features/tools/target_dialogs.dart';
import 'package:modavd_fluent/features/tools/targeted_actions.dart';
import 'package:modavd_fluent/main.dart';
import 'package:modavd_fluent/model.dart';

Json row(int index) => {
  'index': index,
  'title': 'Example',
  'name': 'test_$index',
  'pid': 1020,
  'started_at_ms': 700,
  'status': 'online',
  'running': true,
  'booted': true,
};

class _Transport extends Backend {
  _Transport()
    : super.forLoopback(
        Session.parse(r'D:\test', {
          'root': r'D:\test',
          'pid': 1,
          'port': 1,
          'url': 'http://127.0.0.1:1/',
          'token': 'a' * 64,
        }),
        () async => true,
      );
  List<Json> instances = [row(3), row(1)];
  final writes =
      <({String route, Object? body, List<String>? files, String field})>[];
  VoidCallback? onRead;

  @override
  Future<Json> get(String route, [Json? q]) async {
    onRead?.call();
    return switch (route) {
      '/instances' => {'instances': instances},
      '/instances/3' => instances.first,
      _ => throw StateError(route),
    };
  }

  @override
  Future<dynamic> request(
    String method,
    String route, {
    Object? body,
    Json? query,
    List<String>? files,
    String field = 'file',
    Uint8List? raw,
    bool binary = false,
    bool plain = false,
  }) async {
    if (method != 'POST') throw StateError(method);
    writes.add((route: route, body: body, files: files, field: field));
    return {
      'id': 'j${writes.length}',
      'state': 'running',
      'kind': route == '/diag/collect' ? 'collect-info' : 'install',
    };
  }
}

void main() {
  late _Transport api;
  late TargetedActions tools;
  late InstanceTarget target;
  late bool visible, live;
  final session = Object();
  setUp(() {
    api = _Transport();
    visible = live = true;
    target = InstanceTarget.capture(session, row(3));
    final actions = ManagerActions(
      owner: session,
      backend: api,
      ownsSession: () => live,
      ready: () => live,
      reconcile: (job, _) => JobSnapshot(job),
    );
    tools = TargetedActions(actions, () => visible);
  });
  tearDown(() => api.close());

  test(
    'one APK is bound to one live instance; a new process or busy device cannot receive it',
    () async {
      final receipt = await tools.install(target, r'D:\chosen.APK');
      expect(receipt!.tasks.single.kind, 'install');
      expect(api.writes.single.route, '/instances/3/install');
      expect(api.writes.single.files, [r'D:\chosen.APK']);
      expect(api.writes.single.field, 'apk');
      for (final change in [
        {'pid': 1021},
        {'started_at_ms': 800},
        {'busy': 'start'},
        {'booted': false},
        {'running': false},
        {'index': 1},
      ]) {
        api.instances[0] = {...row(3), ...change};
        await expectLater(
          tools.install(target, 'old.apk'),
          throwsA(
            isA<Problem>().having(
              (e) => e.fault,
              'fault',
              ManagerFault.instanceTargetChanged,
            ),
          ),
        );
      }
      await expectLater(
        tools.install(target, 'old.zip'),
        throwsA(isA<Problem>()),
      );
      expect(api.writes.length, 1);
    },
  );

  test(
    'export never expands an empty or frozen selection to newly discovered rows',
    () async {
      await tools.export(DiagnosticSelection(session, []), r'D:\reports');
      expect(api.writes.single.body, {
        'instances': [],
        'out_dir': r'D:\reports',
      });
      final choice = DiagnosticSelection(session, [
        target,
        InstanceTarget.capture(session, row(1)),
      ]);
      api.instances.add(row(2));
      await tools.export(choice, r'D:\reports');
      expect(api.writes.last.route, '/diag/collect');
      expect(api.writes.last.body, {
        'instances': [1, 3],
        'out_dir': r'D:\reports',
      });
      api.instances[0]['title'] = 'Renamed';
      await expectLater(
        tools.export(choice, r'D:\reports'),
        throwsA(isA<Problem>()),
      );
      expect(api.writes.length, 2);
    },
  );

  test(
    'a lost session, replaced page or target from a different manager cannot post',
    () async {
      expect(
        await tools.install(InstanceTarget.capture(Object(), row(3)), 'a.apk'),
        isNull,
      );
      api.onRead = () => visible = false;
      expect(await tools.install(target, 'a.apk'), isNull);
      visible = true;
      api.onRead = () => live = false;
      expect(
        await tools.export(DiagnosticSelection(session, [target]), 'dir'),
        isNull,
      );
      expect(api.writes, isEmpty);
    },
  );

  testWidgets(
    'Launcher shows duplicate display names with separate IDs before directory selection',
    (t) async {
      final model = Manager();
      addTearDown(model.dispose);
      await t.pumpWidget(Launcher(manager: model));
      await t.pumpAndSettle();
      final shell = t.state<ShellState>(find.byType(Shell));
      final pending = chooseDiagnosticTargets(
        shell.context,
        session,
        api.instances,
      );
      await t.pumpAndSettle();
      expect(find.text('Example  #1'), findsOneWidget);
      await t.tap(find.text('Example  #3'));
      await t.pumpAndSettle();
      await t.tap(find.text(shell.strings.selectDirectory));
      await t.pumpAndSettle();
      expect((await pending)!.targets.single.index, 3);
      expect(api.writes, isEmpty);
      await t.pumpWidget(const SizedBox.shrink());
    },
  );
}
