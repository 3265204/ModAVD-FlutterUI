import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:modavd_fluent/backend.dart';
import 'package:modavd_fluent/features/creation/creation_flow.dart';
import 'package:modavd_fluent/features/components/component_plan.dart';
import 'package:modavd_fluent/main.dart';
import 'package:modavd_fluent/model.dart';

class _CreationManager extends Manager {
  _CreationManager() {
    live = true;
    info = {
      'root': {
        'engines': [
          {'kind': 'next'},
        ],
      },
    };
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
  final _CreationTransport api = _CreationTransport();
  @override
  Future<void> refresh() async {}
}

class _CreationTransport extends Backend {
  _CreationTransport()
    : super.forLoopback(
        Session.parse(r'D:\creation-test', {
          'root': r'D:\creation-test',
          'pid': 1,
          'port': 1,
          'url': 'http://127.0.0.1:1/',
          'token': List.filled(64, '0').join(),
        }),
        () async => true,
      );
  final requests = <(String, Object?)>[];
  final extraComponents = <Json>[];
  String? missing;
  Json settings = {'source': 'auto'};
  String digest = 'a' * 64;
  VoidCallback? afterSource;
  @override
  Future<Json> get(String route, [Json? q]) async {
    requests.add((route, q));
    if (route == '/components/source') afterSource?.call();
    return switch (route) {
      '/components' => {
        'components': [
          {'id': 'emulator', 'installed': true, 'build': 'ok'},
          {'id': 'system-image', 'installed': true},
          ...extraComponents,
        ],
      },
      '/components/source' => settings,
      '/components/license' => {
        'license': 'Example terms',
        'license_source': 'Source',
        'license_sha256': digest,
      },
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
    dynamic raw,
    bool binary = false,
    bool plain = false,
  }) async {
    requests.add((route, body));
    if (method == 'POST' && route == '/components/fetch') {
      return {
        'id': 'j3',
        'kind': 'components',
        'index': -1,
        'state': 'running',
      };
    }
    if (method != 'POST' || route != '/instances') throw StateError(route);
    if (missing != null) {
      throw Problem.remote(
        'untranslated',
        422,
        code: 'not_ready',
        details: {'missing_components': missing},
      );
    }
    return {'id': 'j2', 'index': 0, 'kind': 'create', 'state': 'running'};
  }
}

void main() {
  test(
    'official Linux SDK uses installation status without a ModAVD build',
    () {
      final emulator = <String, dynamic>{
        'id': 'emulator',
        'installed': true,
        'version': '37.3.10',
        'build': '',
      };
      final response = <String, dynamic>{
        'components': [
          emulator,
          {'id': 'launcher', 'optional': true, 'installed': false},
          {'id': 'window', 'optional': true, 'installed': false},
        ],
      };
      CreationRequirements check() =>
          CreationRequirements.read('next', response, manualSdk: true)!;
      expect(check().missing, isEmpty);
      expect(
        CreationRequirements.read('next', response)!.requiresPackage,
        isTrue,
      );
      emulator['installed'] = false;
      expect(check().missing.single['id'], 'emulator');
    },
  );

  testWidgets('manual SDK shows the optional Next window only when reported', (
    t,
  ) async {
    final manager = _CreationManager();
    addTearDown(manager.api.close);
    addTearDown(manager.dispose);
    manager.info['root'] = {
      ...manager.root,
      'manual_sdk_advice': 'Install missing SDK components',
      'sdk': '/example/sdk',
    };
    manager.api.extraComponents.add({
      'id': 'launcher',
      'optional': true,
      'installed': false,
    });
    await t.pumpWidget(Launcher(manager: manager));
    await t.pumpAndSettle();
    final shell = t.state<ShellState>(find.byType(Shell));
    shell.go(1);
    await t.pumpAndSettle();
    expect(find.text(shell.strings.optionalComponents), findsNothing);

    for (final installed in [false, true]) {
      manager.api.extraComponents.removeWhere((row) => row['id'] == 'window');
      manager.api.extraComponents.add({
        'id': 'window',
        'name': '窗口程序',
        'optional': true,
        'installed': installed,
      });
      await t.tap(
        find.byWidgetPredicate(
          (w) => w is Tooltip && w.message == shell.strings.refreshComponents,
        ),
      );
      await t.pumpAndSettle();
      expect(find.text(shell.strings.optionalComponents), findsOneWidget);
      expect(find.text('Next instance window (Fishtank)'), findsOneWidget);
      expect(find.text('launcher'), findsNothing);
      expect(
        find.text(
          installed ? shell.strings.installed : shell.strings.notInstalled,
        ),
        findsOneWidget,
      );
      expect(find.text(manager.manualSdkAdvice), findsNothing);
      expect(find.text(shell.strings.getFullPackage), findsNothing);
    }
    expect(manager.api.requests, hasLength(3));
    for (final (route, query) in manager.api.requests) {
      expect(route, '/components');
      expect(query, {'engine': 'next'});
    }
    await t.pumpWidget(const SizedBox.shrink());
  });

  test(
    'license preflight rejects malformed data and stops at an expired lease',
    () async {
      final api = _CreationTransport();
      addTearDown(api.close);
      var current = true;
      Future<ComponentPlan?> review() => ComponentPlan.review(
        api,
        engine: 'next',
        play: false,
        current: () => current,
      );
      api.settings = {
        'source': 'custom',
        'mirror_urls': [null],
      };
      expect(await review(), isNull);
      expect(api.requests.length, 1);
      api.settings = {'source': 'auto'};
      api.digest = 'missing';
      expect(await review(), isNull);
      expect(api.requests.length, 3);
      api.afterSource = () => current = false;
      expect(await review(), isNull);
      expect(api.requests.length, 4);
      expect(api.requests.last.$1, '/components/source');
    },
  );

  for (final choice in ['accept', 'classic', 'disconnect']) {
    testWidgets(
      'Launcher keeps the reviewed engine, terms and mirror: $choice',
      (t) async {
        final manager = _CreationManager();
        addTearDown(manager.api.close);
        final urls = [
          'https://example.invalid/a/',
          'https://example.invalid/b/',
        ];
        manager.api.settings = {'source': 'custom', 'mirror_urls': urls};
        await t.pumpWidget(Launcher(manager: manager));
        await t.pumpAndSettle();
        final shell = t.state<ShellState>(find.byType(Shell));
        var classic = 0;
        final download = shell.download(
          true,
          forEngine: 'next',
          useClassic: () async {
            classic++;
          },
        );
        await t.pumpAndSettle();
        expect(find.textContaining('Example terms'), findsOneWidget);
        urls[0] = 'https://example.invalid/other/';
        manager.api.digest = 'b' * 64;
        if (choice == 'disconnect') manager.live = false;
        await t.tap(
          find.text(
            choice == 'classic'
                ? shell.strings.useClassic
                : shell.strings.acceptAndDownload,
          ),
        );
        await t.pumpAndSettle();
        await download;
        final fetch = manager.api.requests.where(
          (r) => r.$1 == '/components/fetch',
        );
        expect(classic, choice == 'classic' ? 1 : 0);
        if (choice == 'accept') {
          expect(fetch.single.$2, {
            'accept_license': true,
            'source': 'custom',
            'mirror_urls': [
              'https://example.invalid/a/',
              'https://example.invalid/b/',
            ],
            'engine': 'next',
            'play_store': true,
            'license_sha256': 'a' * 64,
          });
          expect(manager.jobs.single['kind'], 'components');
        } else {
          expect(fetch, isEmpty);
        }
        await t.pumpWidget(const SizedBox.shrink());
        expect(t.takeException(), isNull);
      },
    );
  }

  test(
    'availability reserves pending slots and never offers the reserved index 5',
    () {
      final free = CreationSlots.available(
        [
          {'index': 0},
        ],
        [
          {
            'id': 'j1',
            'kind': 'create',
            'index': 1,
            'state': 'running',
            'progress': {'step': 'queued'},
          },
        ],
      );
      expect(free, {2, 3, 4, 6, 7, 8, 9});
    },
  );
  test(
    'component manifest and late refusal agree on package-only dependencies',
    () {
      final needs = CreationRequirements.read('next', {
        'components': [
          {'id': 'system-image', 'installed': true},
          {'id': 'emulator', 'installed': true, 'build': ''},
          {'id': 'play-store', 'installed': false, 'optional': true},
        ],
      })!;
      expect(needs.requiresPackage, isTrue);
      expect(needs.missing.single['id'], 'emulator');
      expect(
        CreationRequirements.read('next', {
          'components': ['invalid'],
        }),
        isNull,
      );
      final unknown = Problem.remote(
        'system-image',
        422,
        code: 'not_ready',
        details: {'missing_components': 'future-component'},
      );
      expect(CreationRequirements.refusal('next', unknown), isNull);
    },
  );
  test(
    'batch receipt ignores duplicates, unrelated jobs and invalid slots',
    () {
      final row = {
        'id': 'j1',
        'index': 0,
        'kind': 'create',
        'state': 'running',
      };
      final receipt = CreationReceipt.from({
        'jobs': [
          row,
          row,
          {...row, 'id': 'j2', 'index': 5},
          {...row, 'id': 'j3', 'kind': 'start'},
        ],
      });
      expect(receipt.jobs, [row]);
    },
  );

  for (final missing in ['system-image', 'emulator']) {
    testWidgets(
      'Launcher retains title after late missing $missing without replay or silent download',
      (t) async {
        final manager = _CreationManager();
        manager.api.missing = missing;
        addTearDown(manager.api.close);
        await t.pumpWidget(Launcher(manager: manager));
        await t.pumpAndSettle();
        final shell = t.state<ShellState>(find.byType(Shell));
        final submit = shell.createInstance();
        await t.pumpAndSettle();
        await t.enterText(
          find.descendant(
            of: find.byType(ContentDialog),
            matching: find.byType(TextBox),
          ),
          'Example name',
        );
        await t.tap(
          find.descendant(
            of: find.byType(ContentDialog),
            matching: find.text(shell.strings.create),
          ),
        );
        await t.pumpAndSettle();
        if (missing == 'system-image') {
          expect(find.text(shell.strings.acceptAndDownload), findsOneWidget);
          await t.tap(
            find.descendant(
              of: find.byType(ContentDialog),
              matching: find.text(shell.strings.cancel),
            ),
          );
          await t.pumpAndSettle();
        } else {
          expect(find.text(shell.strings.getFullPackage), findsOneWidget);
          expect(
            manager.api.requests.any((r) => r.$1 == '/components/license'),
            isFalse,
          );
        }
        await submit;
        final draft = shell.activeCreateDraft!;
        expect(draft.body, {'engine': 'next', 'title': 'Example name'});
        expect(draft.componentJob, isNull);
        expect(
          manager.api.requests.where((r) => r.$1 == '/instances').length,
          1,
        );
        expect(
          manager.api.requests.any((r) => r.$1 == '/components/fetch'),
          isFalse,
        );
        manager.api.missing = null;
        await t.pump(const Duration(seconds: 11));
        await t.pumpAndSettle();
        expect(
          manager.api.requests.where((r) => r.$1 == '/instances').length,
          1,
        );
        final resume = find.text(shell.strings.continueCreation);
        await t.ensureVisible(resume);
        await t.tap(resume);
        await t.pump();
        await t.pump(const Duration(milliseconds: 450));
        expect(
          manager.api.requests
              .where((r) => r.$1 == '/instances')
              .map((r) => r.$2),
          [draft.body, draft.body],
        );
        expect(shell.activeCreateDraft, isNull);
        expect(manager.pending, 1);
        await t.pumpWidget(const SizedBox.shrink());
        expect(t.takeException(), isNull);
      },
    );
  }
}
