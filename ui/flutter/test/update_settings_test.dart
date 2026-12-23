import 'dart:async';
import 'dart:io' show Platform;
import 'dart:typed_data';

import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:modavd_fluent/backend.dart';
import 'package:modavd_fluent/domain/manager_update.dart';
import 'package:modavd_fluent/features/updates/update_flow.dart';
import 'package:modavd_fluent/features/updates/update_panel.dart';
import 'package:modavd_fluent/main.dart';
import 'package:modavd_fluent/model.dart';

Json candidate({bool canInstall = false}) => {
  'can_install': canInstall,
  'install_by_cli': !canInstall,
  'updatable': true,
  'source': 'github',
  'current_version': '0.51',
  'latest_version': '0.52',
  'update_available': true,
  'cdk_set': false,
  'github_token_set': true,
};

Json running(int index) => {
  'index': index,
  'name': 'test_$index',
  'running': true,
  'pid': 1000 + index,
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

  Json status = candidate();
  Json? checkReply, settingsReply, handoffReply;
  List<Json> instances = [running(3), running(1)];
  final reads = <String>[];
  final commands = <({String route, Object? body})>[];
  Object? settingsError;
  Future<Json>? pendingCheck;

  @override
  Future<Json> get(String route, [Json? q]) async {
    reads.add(route);
    return switch (route) {
      '/update' => status,
      '/instances' => {'instances': instances},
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
    expect(method, 'POST');
    commands.add((route: route, body: body));
    return switch (route) {
      '/update/settings' when settingsError != null => throw settingsError!,
      '/update/settings' => settingsReply ?? status,
      '/update/check' => pendingCheck ?? checkReply ?? status,
      '/update/apply' => {'id': 'j9', 'kind': 'update', 'state': 'running'},
      '/update/handoff/take' => handoffReply,
      _ => throw StateError(route),
    };
  }
}

class _Manager extends Manager {
  _Manager(this.api, {super.managed}) {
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
  Future<void> refreshUiPreferences() async {}
  bool get listening => hasListeners;
  void feed(Json response) {
    update = readUpdateStatus(response);
    notifyListeners();
  }
}

void main() {
  late _Transport api;
  late UpdateFlow flow;
  late bool live, visible;
  setUp(() {
    api = _Transport();
    live = visible = true;
    final scope = ManagerActions(
      backend: api,
      owner: api,
      ownsSession: () => live,
      ready: () => live,
      reconcile: (job, _) => JobSnapshot(job),
    );
    flow = UpdateFlow(scope, () => visible);
  });
  tearDown(() => api.close());

  test(
    'CLI-only builds may check, never review or write apply even when staged',
    () async {
      api.status = {...candidate(), 'prepared_update': true};
      final check = await flow.check();
      expect(check!.hasCandidate, isTrue);
      expect(check.canInstall, isFalse);
      await expectLater(
        flow.review(),
        throwsA(isA<UpdateInstallUnavailable>()),
      );
      api.status = {...api.status, 'can_install': true};
      await expectLater(
        flow.review(),
        throwsA(isA<UpdateInstallUnavailable>()),
      );
      expect(api.commands.map((x) => x.route), ['/update/check']);
      expect(api.reads, everyElement('/update'));
    },
  );

  test(
    'one reviewed request includes exactly the confirmed running instances',
    () async {
      api.status = candidate(canInstall: true);
      final review = (await flow.review())!;
      expect(review.instances.map((i) => i.index), [1, 3]);
      expect(api.commands, isEmpty);
      final reply = await review.confirm();
      expect(reply!.tasks.single.kind, 'update');
      expect(api.commands.single.route, '/update/apply');
      expect(api.commands.single.body, {
        'confirmed': [1, 3],
      });
      expect(await review.confirm(), isNull);
    },
  );

  test(
    'changing the install version, target process, or page invalidates approval',
    () async {
      api.status = candidate(canInstall: true);
      var review = (await flow.review())!;
      api.status = {...api.status, 'latest_version': '0.53'};
      await expectLater(review.confirm(), throwsA(isA<UpdateReviewExpired>()));
      review = (await flow.review())!;
      api.instances[1] = {...api.instances[1], 'pid': 998};
      await expectLater(review.confirm(), throwsA(isA<UpdateReviewExpired>()));
      review = (await flow.review())!;
      visible = false;
      expect(await review.confirm(), isNull);
      expect(api.commands, isEmpty);
    },
  );

  test(
    'Linux desktop requires a version and a consistent update contract',
    () async {
      api.status = {
        ...candidate(canInstall: true),
        'linux_desktop': true,
        'latest_version': '',
      };
      await expectLater(flow.review(), throwsA(isA<UpdateReviewExpired>()));
      api.status['latest_version'] = 'v0.52.0';
      final displayed = readUpdateStatus(api.status);
      api.status['latest_version'] = 'v0.53.0';
      await expectLater(
        flow.review(displayed: displayed),
        throwsA(isA<UpdateReviewExpired>()),
      );
      final review = (await flow.review())!;
      api.status.remove('linux_desktop');
      await expectLater(review.confirm(), throwsA(isA<UpdateReviewExpired>()));
      expect(api.commands, isEmpty);
    },
  );

  test('a Linux handoff must be claimed and its ID must match', () async {
    final claims = UpdateResults();
    final id = 'a' * 32;
    api.status = {
      'handoff': {'id': id},
    };
    expect(await claims.take(api), isNull);
    expect(api.commands, isEmpty);
    api.status['linux_desktop'] = true;
    api.handoffReply = {'ok': true, 'id': 'b' * 32, 'message': 'wrong result'};
    expect(await claims.take(api), isNull);
    api.handoffReply = null;
    api.status['handoff'] = {'id': 'c' * 32};
    expect(await claims.take(api), isNull);
    expect(api.commands, hasLength(2));
  });

  testWidgets('Linux restart shows only the claimed update result once', (
    t,
  ) async {
    final id = 'a' * 32;
    api.status = {
      'linux_desktop': true,
      'handoff': {'id': id, 'message': 'unclaimed'},
    };
    api.handoffReply = {'id': id, 'ok': true, 'message': 'Updated to 1.2.3'};
    final manager = _Manager(api, managed: true);
    addTearDown(manager.dispose);
    await t.pumpWidget(Launcher(manager: manager));
    await t.pumpAndSettle();
    final shell = t.state<ShellState>(find.byType(Shell));
    expect(shell.message, 'Updated to 1.2.3');
    expect(api.commands.single.route, '/update/handoff/take');
    expect(api.commands.single.body, {'id': id});
    manager.feed(api.status);
    await t.pump();
    expect(api.commands, hasLength(1));
    final next = 'b' * 32;
    api.handoffReply = {
      'id': next,
      'ok': false,
      'error': {'message': 'Failed', 'advice': 'Try again'},
    };
    manager.feed({
      'linux_desktop': true,
      'handoff': {'id': next},
    });
    await t.pumpAndSettle();
    expect(shell.error, 'Failed\nTry again');
    expect(api.commands, hasLength(2));
    await t.pumpWidget(const SizedBox.shrink());
    expect(manager.listening, isFalse);
  }, skip: !Platform.isLinux);

  test(
    'credentials use boolean receipts and never surface arbitrary secret text',
    () async {
      const secret = 'credential-secret-example';
      api.settingsReply = {
        ...api.status,
        'cdk_set': true,
        'message': 'repeated $secret',
        'error': {'message': secret},
      };
      final result = await flow.save(
        UpdateCredential.mirror,
        secret,
        wasSaved: false,
      );
      expect(result!.confirmed, isTrue);
      expect(result.status.message, isEmpty);
      expect(result.status.error, isEmpty);
      expect(api.commands.single.body, {'cdk': secret});
      api.status = {...api.status, 'cdk_set': true};
      await expectLater(
        flow.save(UpdateCredential.mirror, secret, wasSaved: false),
        throwsA(isA<UpdateCredentialConflict>()),
      );
      expect(api.commands, hasLength(1));
      api.settingsError = StateError(secret);
      await expectLater(
        flow.save(UpdateCredential.mirror, '', wasSaved: true),
        throwsA(
          isA<UpdateCredentialFailed>().having(
            (e) => '$e',
            'without secret',
            isNot(contains(secret)),
          ),
        ),
      );
    },
  );

  test(
    'waiting update selection uses active jobs rather than the newest terminal',
    () {
      final active = activeUpdate([
        {'kind': 'update', 'state': 'done'},
        {
          'kind': 'update',
          'state': 'running',
          'progress': {'step': 'queued', 'done': 1, 'total': 2},
        },
      ]);
      expect(active!.state, JobState.queued);
      expect(active.percent, isNull);
    },
  );

  testWidgets(
    'Linux desktop checks GitHub and pins the reviewed version during installation',
    (t) async {
      api.status = {
        'linux_desktop': true,
        'current_version': '',
        'source': 'github',
        'not_updatable_reason': 'Missing Linux bundle',
      };
      final manager = _Manager(api)..info = {'version': '1.0.2'};
      addTearDown(manager.dispose);
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = const Size(1060, 1050);
      addTearDown(t.view.resetDevicePixelRatio);
      addTearDown(t.view.resetPhysicalSize);
      await t.pumpWidget(Launcher(manager: manager));
      await t.pumpAndSettle();
      final shell = t.state<ShellState>(find.byType(Shell));
      shell.go(5);
      await t.pumpAndSettle();
      final strings = shell.strings;
      expect(
        find.text(strings.currentVersion(strings.unknown, '')),
        findsOneWidget,
      );
      expect(find.text('GitHub'), findsOneWidget);
      expect(find.text('Missing Linux bundle'), findsOneWidget);
      expect(find.text(strings.downloadCredential), findsNothing);
      expect(find.text(strings.mirrorChyan), findsNothing);
      expect(find.text(strings.downloadInstall), findsNothing);

      api.status = {
        ...candidate(canInstall: true),
        'linux_desktop': true,
        'current_version': 'v1.2.0',
        'latest_version': 'v1.3.0',
      };
      final check = find.text(strings.checkUpdates);
      await t.ensureVisible(check);
      await t.tap(check);
      await t.pumpAndSettle();
      expect(check, findsOneWidget);
      expect(find.text(strings.downloadCredential), findsNothing);
      expect(
        find.text(
          strings.currentVersion('v1.2.0', strings.latestVersion('v1.3.0')),
        ),
        findsOneWidget,
      );
      final install = find.text(strings.downloadInstall);
      await t.ensureVisible(install);
      await t.tap(install);
      // The manager stays busy while the shutdown confirmation is open.
      await t.pump();
      await t.pump(const Duration(seconds: 1));
      expect(find.text(strings.shutdownUpdateTitle), findsOneWidget);
      expect(api.commands.single.route, '/update/check');
      await t.tap(find.text(strings.shutdownAndUpdate));
      await t.pump(const Duration(seconds: 1));
      expect(api.commands.last.route, '/update/apply');
      expect(api.commands.last.body, {
        'confirmed': [1, 3],
        'version': 'v1.3.0',
      });
      await t.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'Launcher settings stays check-only; a delayed check cannot replace a newer event',
    (t) async {
      final manager = _Manager(api);
      addTearDown(manager.dispose);
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = const Size(1060, 1050);
      addTearDown(t.view.resetDevicePixelRatio);
      addTearDown(t.view.resetPhysicalSize);
      await t.pumpWidget(Launcher(manager: manager));
      await t.pumpAndSettle();
      final shell = t.state<ShellState>(find.byType(Shell));
      shell.go(5);
      await t.pumpAndSettle();
      final strings = shell.strings;
      expect(find.byType(UpdateSettingsPanel), findsOneWidget);
      expect(find.text(strings.downloadCredential), findsOneWidget);
      expect(find.text(strings.checkOnlyBuild), findsOneWidget);
      expect(find.text(strings.downloadInstall), findsNothing);
      final answer = Completer<Json>();
      api.pendingCheck = answer.future;
      final check = find.text(strings.checkUpdates);
      await t.ensureVisible(check);
      await t.tap(check);
      await t.pump();
      manager.feed({...api.status, 'latest_version': '0.53'});
      await t.pump();
      answer.complete({...api.status, 'latest_version': '0.52'});
      await t.pumpAndSettle();
      expect(
        t
            .widget<UpdateSettingsPanel>(find.byType(UpdateSettingsPanel))
            .status
            .latest,
        '0.53',
      );
      expect(api.commands.single.route, '/update/check');
      await t.pumpWidget(const SizedBox.shrink());
    },
  );
}
