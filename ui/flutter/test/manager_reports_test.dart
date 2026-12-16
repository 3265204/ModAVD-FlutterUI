import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:modavd_fluent/backend.dart';
import 'package:modavd_fluent/domain/manager_reports.dart';
import 'package:modavd_fluent/features/tools/diagnostics.dart';
import 'package:modavd_fluent/features/tools/storage_overview.dart';
import 'package:modavd_fluent/main.dart';
import 'package:modavd_fluent/model.dart';

class _Backend extends Backend {
  _Backend()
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

  final reads = <String>[];
  @override
  Future<Json> get(String route, [Json? query]) async {
    reads.add(route);
    return switch (route) {
      '/usage' => {
        'instances_bytes': 2048,
        'instances': [
          {'index': 3, 'total_bytes': 2048},
        ],
      },
      '/check' => {
        'ready': true,
        'engine_checks': [
          {'kind': 'classic', 'ready': true},
          {
            'kind': 'next',
            'ready': false,
            'missing': ['system-image'],
          },
          {'kind': 'other', 'ready': false},
        ],
        'items': [
          {'title': 'Disk', 'ok': null, 'blocking': true},
        ],
      },
      '/diag/recent-instances' => {
        'instances': [3, 9],
      },
      _ => throw StateError(route),
    };
  }
}

class _Manager extends Manager {
  _Manager(String locale) {
    live = true;
    instances = [
      {'index': 3, 'name': 'Sunrise'},
    ];
    uiPreferences.value = (
      theme: 'dark',
      language: locale,
      languageChoice: locale,
      systemLanguage: locale,
    );
  }
  @override
  bool get connected => true;
  @override
  final _Backend api = _Backend();
}

void main() {
  test(
    'unknown free space and malformed or large usage are not zero allocations',
    () {
      final report = StorageReport.read({
        'free_bytes': null,
        'total_bytes': -1,
        'unreadable': 'n/a',
        'cache_bytes': '1000',
        'logs_bytes': 1,
        'components_bytes': 1 << 51,
        'instances': [
          {'index': -1},
          {'index': 3, 'data_bytes': -1},
          {'index': '1'},
        ],
      });
      expect(report.free, isNull);
      expect(report.total, isNull);
      expect(report.instances.single.index, 3);
      expect(report.instances.single.data, isNull);
      expect(report.categories[StorageCategory.cache], isNull);
      expect(report.distribution[StorageCategory.logs], 1);
      expect(
        report.distribution[StorageCategory.components],
        lessThanOrEqualTo(10000),
      );
      expect(StorageReport.read({}).distribution, isEmpty);
    },
  );
  test(
    'legacy gate belongs only to Classic; missing fields never count as failure',
    () {
      final legacy = DiagnosticReport.read({
        'ready': true,
        'items': [
          {'ok': null},
          {'ok': false},
          {'ok': true},
        ],
      });
      expect(legacy.engines.single.kind, 'classic');
      expect(legacy.engines.single.state, CheckState.ready);
      expect(legacy.checks.map((c) => c.state), [
        CheckState.unchecked,
        CheckState.failed,
        CheckState.ready,
      ]);
      expect(
        DiagnosticReport.read({}).engines.single.state,
        CheckState.unchecked,
      );
      expect(
        recentDiagnosticIds({
          'instances': [3, 7, 3, -1, '1'],
        }),
        [3, 7],
      );
    },
  );
  for (final locale in ['en', 'zh-CN']) {
    testWidgets(
      'Launcher storage and recent diagnostic names are read only: $locale',
      (t) async {
        final manager = _Manager(locale);
        addTearDown(manager.api.close);
        addTearDown(manager.dispose);
        t.view.devicePixelRatio = 1;
        t.view.physicalSize = const Size(840, 790);
        addTearDown(t.view.resetDevicePixelRatio);
        addTearDown(t.view.resetPhysicalSize);
        await t.pumpWidget(Launcher(manager: manager));
        await t.pumpAndSettle();
        final shell = t.state<ShellState>(find.byType(Shell));
        final strings = shell.strings;
        shell.go(2);
        await t.pumpAndSettle();
        expect(find.byType(StorageOverview), findsOneWidget);
        expect(find.textContaining('2.0 KB'), findsWidgets);
        shell.go(4);
        await t.pumpAndSettle();
        expect(find.byType(DiagnosticsOverview), findsOneWidget);
        expect(find.text(strings.android17Image), findsOneWidget);
        expect(find.text(strings.viewComponents), findsOneWidget);
        expect(find.text(strings.notChecked), findsOneWidget);
        final commands = t.widget<DiagnosticCommands>(
          find.byType(DiagnosticCommands),
        );
        commands.onRecent();
        await t.pumpAndSettle();
        expect(find.textContaining('#3   Sunrise'), findsOneWidget);
        expect(
          find.textContaining('#9   ${strings.instanceNotFound}'),
          findsOneWidget,
        );
        expect(find.textContaining('{"instances"'), findsNothing);
        expect(
          manager.api.reads,
          containsAllInOrder(['/usage', '/check', '/diag/recent-instances']),
        );
        await t.tap(find.text(strings.close));
        await t.pumpAndSettle();
        await t.pumpWidget(const SizedBox.shrink());
      },
    );
  }
}
