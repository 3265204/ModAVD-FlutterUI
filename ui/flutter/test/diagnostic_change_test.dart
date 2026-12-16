import 'dart:typed_data';

import 'package:fluent_ui/fluent_ui.dart';
import 'package:modavd_fluent/main.dart';
import 'package:modavd_fluent/features/instances/instance_logs.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:modavd_fluent/backend.dart';
import 'package:modavd_fluent/features/tools/diagnostic_change.dart';
import 'package:modavd_fluent/model.dart';

Json instance({bool enabled = true}) => {
  'index': 3,
  'name': 'test_3',
  'pid': 100,
  'diagnostics': enabled,
  if (enabled) 'diagnostics_since': '2026-01-01',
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
  Json fresh = instance();
  Json preview = {'index': 3, 'files': 4, 'bytes': 1024};
  Json? reply;
  VoidCallback? onRead;
  final writes = <Object?>[];

  @override
  Future<Json> get(String route, [Json? query]) async {
    onRead?.call();
    return switch (route) {
      '/instances/3/diagnostics/preview' => preview,
      '/instances/3' => fresh,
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
    expect(route, '/instances/3');
    expect(method, 'PATCH');
    writes.add(body);
    return reply ??
        {
          'instance': instance(enabled: false),
          'diagnostics_cleanup': {'files': 2, 'bytes': 512},
        };
  }
}

class _Manager extends Manager {
  _Manager(this.api) {
    instances = [api.fresh];
    live = true;
    uiPreferences.value = (
      theme: 'light',
      language: 'en',
      languageChoice: 'en',
      systemLanguage: 'en',
    );
  }
  @override
  bool get connected => true;
  @override
  final _Transport api;
  @override
  Future<void> refresh() async {
    instances = [instance(enabled: false)];
    notifyListeners();
  }
}

void main() {
  late _Transport api;
  late ManagerActions actions;
  late bool visible, live;
  setUp(() {
    api = _Transport();
    visible = live = true;
    actions = ManagerActions(
      owner: api,
      backend: api,
      ownsSession: () => live,
      ready: () => live,
      reconcile: (job, _) => JobSnapshot(job),
    );
  });
  tearDown(() => api.close());
  Future<DiagnosticChange?> prepare() =>
      DiagnosticChange.prepare(actions, instance(), () => visible);

  test(
    'cleanup is never written during preview; the receipt replaces the estimate',
    () async {
      final plan = (await prepare())!;
      expect(plan.preview, (files: 4, bytes: 1024));
      expect(api.writes, isEmpty);
      final reply = await plan.confirm();
      expect(reply!.confirmed, isTrue);
      expect(reply.actual, (files: 2, bytes: 512));
      expect(await plan.confirm(), isNull);
      expect(api.writes, [
        {'diagnostics': false},
      ]);
    },
  );

  test(
    'ambiguous cleanup preview, stale process and different diagnostic period fail closed',
    () async {
      for (final change in [
        {'files': -1},
        {'index': 4},
        {'bytes': null},
      ]) {
        api.preview = {'index': 3, 'files': 0, 'bytes': 0, ...change};
        await expectLater(prepare(), throwsA(isA<Problem>()));
      }
      api.preview = {'index': 3, 'files': 0, 'bytes': 0};
      for (final change in [
        {'pid': 200},
        {'diagnostics': false},
        {'diagnostics_since': 'new'},
        {'name': 'replacement'},
      ]) {
        final plan = (await prepare())!;
        api.fresh = {...instance(), ...change};
        await expectLater(plan.confirm(), throwsA(isA<Problem>()));
      }
      expect(api.writes, isEmpty);
    },
  );

  test('late preview or target read cannot cross a page or session', () async {
    api.onRead = () => visible = false;
    expect(await prepare(), isNull);
    visible = true;
    api.onRead = null;
    final plan = (await prepare())!;
    api.onRead = () => live = false;
    expect(await plan.confirm(), isNull);
    expect(api.writes, isEmpty);
  });

  test(
    'enabling never requests a deletion preview and does not invent confirmation',
    () async {
      api.fresh = instance(enabled: false);
      api.reply = {'instance': instance(enabled: false)};
      api.onRead = () => fail('unexpected preview');
      final plan = await DiagnosticChange.prepare(
        actions,
        api.fresh,
        () => visible,
      );
      expect(plan!.preview, isNull);
      api.onRead = null;
      final reply = await plan.confirm();
      expect(reply!.confirmed, isFalse);
      expect(reply.actual, isNull);
      expect(api.writes, [
        {'diagnostics': true},
      ]);
    },
  );

  testWidgets(
    'Logs switch remains unchanged until confirmation and shows actual cleanup',
    (t) async {
      final manager = _Manager(api);
      addTearDown(manager.dispose);
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = const Size(1680, 1000);
      addTearDown(t.view.resetDevicePixelRatio);
      addTearDown(t.view.resetPhysicalSize);
      await t.pumpWidget(Launcher(manager: manager));
      await t.pumpAndSettle();
      final shell = t.state<ShellState>(find.byType(Shell));
      final strings = shell.strings;
      shell.openInstance(3);
      await t.pumpAndSettle();
      await t.ensureVisible(find.text(strings.logs));
      await t.pumpAndSettle();
      await t.tap(find.text(strings.logs));
      await t.pumpAndSettle();
      t.view.physicalSize = const Size(860, 900);
      await t.pumpAndSettle();
      final toggle = find.descendant(
        of: find.byType(InstanceLogs),
        matching: find.byType(ToggleSwitch),
      );
      await t.ensureVisible(toggle);
      await t.pumpAndSettle();
      await t.tap(toggle);
      await t.pumpAndSettle();
      expect(api.writes, isEmpty);
      expect(t.widget<ToggleSwitch>(toggle).checked, isTrue);
      expect(find.byType(ContentDialog), findsOneWidget);
      final preview = t.widget<SelectableText>(
        find.descendant(
          of: find.byType(ContentDialog),
          matching: find.byType(SelectableText),
        ),
      );
      expect(preview.data, contains(strings.diagnosticsCleanup(4, '1.0 KB')));
      expect(preview.data, contains('test_3'));
      expect(preview.data, contains(strings.diagnosticsPoolNotice));
      await t.tap(find.text(strings.cancel));
      await t.pumpAndSettle();
      expect(api.writes, isEmpty);
      await t.ensureVisible(toggle);
      await t.pumpAndSettle();
      await t.tap(toggle);
      await t.pumpAndSettle();
      await t.tap(find.text(strings.confirm));
      await t.pumpAndSettle();
      expect(api.writes, [
        {'diagnostics': false},
      ]);
      expect(find.text(strings.diagnosticsCleaned(2, '512 B')), findsOneWidget);
      expect(t.widget<ToggleSwitch>(toggle).checked, isFalse);
      await t.pumpWidget(const SizedBox.shrink());
    },
  );
}
