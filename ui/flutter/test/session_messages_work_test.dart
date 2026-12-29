import 'dart:async';

import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:modavd_fluent/backend.dart';
import 'package:modavd_fluent/features/tasks/job_card.dart';
import 'package:modavd_fluent/main.dart';
import 'package:modavd_fluent/model.dart';

Json _job(int done) => {
  'id': 'j1',
  'kind': 'components',
  'state': 'running',
  'progress': {'step': 'download', 'done': done, 'total': 100},
};

class _CountedManager extends Manager {
  _CountedManager(_Feed feed) : super.withTransport((_) => feed);

  int logPasses = 0, decodedLines = 0;

  @override
  Iterable<String> get logs {
    logPasses++;
    return super.logs.map((line) {
      decodedLines++;
      return line;
    });
  }
}

class _Feed extends Backend {
  _Feed()
    : super.forLoopback(
        Session.parse('offline-session-message-fixture', {
          'root': 'offline-session-message-fixture',
          'pid': 1,
          'port': 1,
          'url': 'http://127.0.0.1:1/',
          'token': '0' * 64,
        }),
        () async => true,
      );

  final stream = StreamController<Event>();

  @override
  Future<Json> get(String route, [Json? query]) async => switch (route) {
    '/info' => {
      'api_version': 1,
      'protocol': 2,
      'root': {'root': session.root},
    },
    '/instances' => {'instances': <Json>[]},
    '/jobs' => {
      'jobs': [_job(0)],
    },
    '/theme' || '/locale' => {},
    _ => throw StateError(route),
  };

  @override
  Stream<Event> events({Future<void>? abort}) => stream.stream;
}

void main() {
  testWidgets('task progress does not decode the session messages again', (
    t,
  ) async {
    final feed = _Feed();
    final manager = _CountedManager(feed);
    addTearDown(feed.stream.close);
    addTearDown(manager.dispose);
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(1280, 1000);
    addTearDown(t.view.resetDevicePixelRatio);
    addTearDown(t.view.resetPhysicalSize);
    await manager.connectSession(() async => feed.session);

    void addLog(int line) => feed.stream.add((
      name: 'log',
      data: {'time': 'T', 'job_id': 'j1', 'msg': 'message-$line'},
    ));

    feed.stream.add((name: 'connected', data: {}));
    for (var i = 1; i <= 83; i++) {
      addLog(i);
    }
    await t.idle();
    await t.pumpWidget(Launcher(manager: manager));
    await t.pumpAndSettle();
    final shell = t.state<ShellState>(find.byType(Shell));
    shell.go(3);
    await t.pumpAndSettle();

    final log = find.byWidgetPredicate(
      (w) =>
          w is SelectableText &&
          (w.data?.startsWith('T   j1   message-') ?? false),
    );
    final original = t.widget<SelectableText>(log);
    final lines = original.data!.split('\n');
    expect(lines.length, 80);
    expect(lines.first, 'T   j1   message-83');
    expect(lines.last, 'T   j1   message-4');
    final logEditor = find.descendant(
      of: log,
      matching: find.byType(EditableText),
    );
    final editor = t.widget<EditableText>(logEditor);
    const selection = TextSelection(baseOffset: 9, extentOffset: 19);
    editor.controller.selection = selection;

    manager.logPasses = 0;
    manager.decodedLines = 0;
    for (var i = 1; i <= 40; i++) {
      feed.stream.add((name: 'job', data: _job(i)));
      await t.idle();
      await t.pump(const Duration(milliseconds: 100));
    }
    expect(t.widget<JobCard>(find.byType(JobCard)).job.percent, 40);
    debugPrint(
      'session log passes=${manager.logPasses}; decoded lines=${manager.decodedLines}',
    );
    expect(manager.logPasses, 0);
    expect(manager.decodedLines, 0);
    expect(t.widget<SelectableText>(log), same(original));
    expect(t.widget<EditableText>(logEditor).controller.selection, selection);

    addLog(84);
    await t.idle();
    await t.pump();
    final updated = t.widget<SelectableText>(log).data!.split('\n');
    expect(manager.logPasses, 1);
    expect(manager.decodedLines, 80);
    expect(updated.first, 'T   j1   message-84');
    expect(updated.last, 'T   j1   message-5');

    shell.go(0);
    await t.pumpAndSettle();
    expect(log, findsNothing);
    addLog(85);
    await t.idle();
    await t.pump();
    expect(manager.logPasses, 1);
    expect(manager.decodedLines, 80);

    shell.go(3);
    await t.pumpAndSettle();
    expect(
      t.widget<SelectableText>(log).data!,
      startsWith('T   j1   message-85\n'),
    );
    expect(t.widget<SelectableText>(log), isNot(same(original)));
    expect(manager.logPasses, 2);
    expect(manager.decodedLines, 160);
    await t.pumpWidget(const SizedBox.shrink());
    expect(t.takeException(), isNull);
  });
}
