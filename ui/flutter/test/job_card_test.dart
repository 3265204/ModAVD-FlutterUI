import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:modavd_fluent/backend.dart';
import 'package:modavd_fluent/features/tasks/job_card.dart';
import 'package:modavd_fluent/main.dart';
import 'package:modavd_fluent/model.dart';

final Json task = {
  'id': 'j7',
  'index': 3,
  'kind': 'create',
  'state': 'done',
  'created_at': '2026-03-02T11:42:00Z',
  'finished_at': '2026-03-02T11:45:00Z',
  'progress': {'step': 'done', 'done': 4, 'total': 4},
  'result': {'technical_only': 'trace-id'},
  'warnings': ['Read this warning'],
};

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
    return {
      ...task,
      'state': 'running',
      'progress': {'step': 'first_boot'},
    };
  }
}

class _Manager extends Manager {
  _Manager(String locale) {
    live = true;
    jobs = [task];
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
    'task percentage is typed and bounded; a queued step is indeterminate',
    () {
      double? value(Object? done, Object? total, {String step = 'boot'}) =>
          JobSnapshot({
            'state': 'running',
            'progress': {'done': done, 'total': total, 'step': step},
          }).percent;
      expect(value(1, 8), 12.5);
      expect(value(7, 4), 100);
      expect(value(7, 4, step: 'queued'), isNull);
      expect(value('bad', 4), isNull);
      expect(value(1, 0), isNull);
      expect(value(1, double.nan), isNull);
    },
  );

  for (final locale in ['en', 'zh-CN']) {
    testWidgets(
      'Launcher task status is stable and raw details are opt-in: $locale',
      (t) async {
        final manager = _Manager(locale);
        addTearDown(manager.api.close);
        addTearDown(manager.dispose);
        t.view.devicePixelRatio = 1;
        t.view.physicalSize = const Size(540, 790);
        addTearDown(t.view.resetDevicePixelRatio);
        addTearDown(t.view.resetPhysicalSize);
        await t.pumpWidget(Launcher(manager: manager));
        await t.pumpAndSettle();
        final shell = t.state<ShellState>(find.byType(Shell));
        shell.go(3);
        await t.pumpAndSettle();
        final strings = shell.strings;
        expect(find.byType(JobCard), findsOneWidget);
        await t.tap(
          find.descendant(
            of: find.byType(JobCard),
            matching: find.text(strings.details),
          ),
        );
        await t.pumpAndSettle();
        expect(manager.api.reads, ['/jobs/j7']);
        expect(find.text(strings.completed), findsOneWidget);
        expect(find.text(strings.taskCreatedAt), findsOneWidget);
        expect(find.text(strings.taskFinishedAt), findsOneWidget);
        expect(find.text('Read this warning'), findsOneWidget);
        expect(find.textContaining('technical_only'), findsNothing);
        final technical = find.text(strings.taskTechnicalDetails);
        await t.ensureVisible(technical);
        await t.tap(technical);
        await t.pumpAndSettle();
        expect(find.textContaining('technical_only'), findsOneWidget);
        await t.tap(find.text(strings.close).last);
        await t.pumpAndSettle();
        await t.pumpWidget(const SizedBox.shrink());
        expect(t.takeException(), isNull);
      },
    );
  }
}
