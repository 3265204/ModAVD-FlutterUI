import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'dart:async';
import 'dart:typed_data';

import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:modavd_fluent/backend.dart';
import 'package:modavd_fluent/domain/manager_update.dart';
import 'package:modavd_fluent/features/updates/flutterui_release.dart';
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
  Json? checkReply, settingsReply;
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
      '/boot-count' => {'enabled': true},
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
      _ => throw StateError(route),
    };
  }
}

class _Manager extends Manager {
  _Manager(this.api) {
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

  test(
    'release channel and network settings submit standalone API v1 payloads',
    () async {
      api.status = {
        ...candidate(canInstall: true),
        'channel': 'stable',
        'proxy': '',
        'github_mirror': '',
      };
      api.settingsReply = {...api.status, 'channel': 'beta'};
      final chReply = await flow.selectReleaseChannel(ReleaseChannel.beta);
      expect(chReply?.confirmed, isTrue);
      expect(chReply?.status.releaseChannel, ReleaseChannel.beta);
      expect(api.commands.last.route, '/update/settings');
      expect(api.commands.last.body, {'channel': 'beta'});

      api.settingsReply = {...api.status, 'proxy': 'http://127.0.0.1:7890'};
      final proxyReply = await flow.saveNetworkSetting(
        'proxy',
        'http://127.0.0.1:7890',
      );
      expect(proxyReply?.confirmed, isTrue);
      expect(proxyReply?.status.proxy, 'http://127.0.0.1:7890');
      expect(api.commands.last.body, {'proxy': 'http://127.0.0.1:7890'});
    },
  );

  test('FlutterUiUpdater compares versions and filters release tags', () {
    expect(FlutterUiUpdater.compareVersions('1.1.0', '1.0.0'), greaterThan(0));
    expect(FlutterUiUpdater.compareVersions('1.0.0', '1.0.0-preview.1'), greaterThan(0));
    expect(FlutterUiUpdater.compareVersions('1.0.0', '1.0.0'), 0);
    expect(FlutterUiUpdater.compareVersions('0.9.0', '1.0.0'), lessThan(0));

    final picked = FlutterUiUpdater.pickLatest([
      {'tag_name': 'package-linux-x64-v0.61.2', 'draft': false, 'prerelease': true},
      {'tag_name': 'v1.0.0-flutterui.1', 'draft': false, 'prerelease': true, 'html_url': 'https://github.com/ModAVD/ModAVD-FlutterUI/releases/tag/v1.0.0-flutterui.1'},
      {'tag_name': 'v1.2.0', 'draft': false, 'prerelease': false, 'html_url': 'https://github.com/ModAVD/ModAVD-FlutterUI/releases/tag/v1.2.0'},
      {'tag_name': 'v9.0.0', 'draft': true, 'prerelease': false},
    ]);
    expect(picked?.tag, 'v1.2.0');
    expect(picked?.version, '1.2.0');
  });

  testWidgets('Fluent settings only offer cancellation during download', (t) async {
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
    final about = find.text(shell.strings.aboutTitle);
    expect(about, findsOneWidget);
    expect(find.text(shell.strings.aboutCopyVersions), findsNothing);
    await t.ensureVisible(about);
    await t.pumpAndSettle();
    await t.tap(about);
    await t.pumpAndSettle();
    expect(find.text(shell.strings.aboutCopyVersions), findsOneWidget);
    expect(find.text(shell.strings.aboutFlutterNotice), findsOneWidget);
    expect(find.bySemanticsLabel('Built with Flutter'), findsOneWidget);
    expect(find.text('ModAVD PrismUI'), findsOneWidget);
    expect(find.text('v0.51'), findsOneWidget);
    final dependencies = find.text(shell.strings.aboutDependencies);
    await t.ensureVisible(dependencies);
    await t.pumpAndSettle();
    await t.tap(dependencies);
    await t.pumpAndSettle();
    final search = find.byType(EditableText).last;
    await t.enterText(search, 'jetbrains');
    await t.pumpAndSettle();
    final font = find.text('JetBrains Mono');
    await t.ensureVisible(font);
    await t.pumpAndSettle();
    await t.tap(font);
    await t.pumpAndSettle();
    expect(find.textContaining('SIL OPEN FONT LICENSE'), findsWidgets);
    expect(api.reads.where((route) => route == '/update'), hasLength(1));
    await t.sendKeyEvent(LogicalKeyboardKey.escape);
    await t.pumpAndSettle();
    expect(find.text(shell.strings.aboutCopyVersions), findsNothing);
    for (final step in ['downloading', 'canceling', 'extracting']) {
      manager.jobs = [
        {
          'id': 'j13',
          'kind': 'update',
          'state': 'running',
          'progress': {'step': step, 'done': 20, 'total': 100},
        },
      ];
      manager.notifyChanged();
      await t.pump();
      final panel = find.byType(UpdateSettingsPanel);
      expect(
        find.descendant(of: panel, matching: find.text(shell.strings.cancel)),
        step == 'downloading' ? findsOneWidget : findsNothing,
      );
      if (step == 'canceling') {
        expect(find.text(shell.strings.clBatchCreateStopping), findsOneWidget);
      }
    }
    await t.pumpWidget(const SizedBox.shrink());
  });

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
      expect(find.text(strings.checkOnlyBuild), findsOneWidget);
      expect(find.text(strings.downloadInstall), findsNothing);
      final answer = Completer<Json>();
      api.pendingCheck = answer.future;
      final check = find.descendant(
        of: find.byType(UpdateSettingsPanel),
        matching: find.text(strings.checkUpdates),
      );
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
