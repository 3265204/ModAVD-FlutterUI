import 'dart:async';

import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:modavd_fluent/backend.dart';
import 'package:modavd_fluent/features/instances/instance_table.dart';
import 'package:modavd_fluent/features/tasks/job_card.dart';
import 'package:modavd_fluent/main.dart';
import 'package:modavd_fluent/model.dart';

Json _download(int done) => {
  'id': 'j1',
  'kind': 'components',
  'state': 'running',
  'progress': {'step': 'download', 'done': done, 'total': 100},
};

class _Feed extends Backend {
  _Feed()
    : super.forLoopback(
        Session.parse(r'D:\offline-events', {
          'root': r'D:\offline-events',
          'pid': 1,
          'port': 1,
          'url': 'http://127.0.0.1:1/',
          'token': '0' * 64,
        }),
        () async => true,
      );

  final stream = StreamController<Event>();
  int done = 0;
  int ram = 4096;

  @override
  Future<Json> get(String route, [Json? q]) async => switch (route) {
    '/info' => {
      'api_version': 1,
      'protocol': 2,
      'root': {'root': session.root},
    },
    '/instances' => {
      'instances': [
        for (var i = 0; i < 8; i++)
          {
            'index': i,
            'title': 'Demo $i',
            'status': 'offline',
            'running': false,
            'config': {'memory_mb': ram},
          },
      ],
    },
    '/jobs' => {
      'jobs': [_download(done)],
    },
    '/theme' || '/locale' => {},
    _ => throw StateError(route),
  };

  @override
  Stream<Event> events({Future<void>? abort}) => stream.stream;
}

void main() {
  test(
    'progress wins over a pending refresh and retains ledger semantics',
    () async {
      final feed = _Feed();
      final model = Manager.withTransport((_) => feed);
      addTearDown(feed.stream.close);
      addTearDown(model.dispose);
      await model.connectSession(() async => feed.session);
      final stale = model.refresh();
      model.saveJob(_download(11), source: JobSource.event);
      await stale;
      expect(model.jobs.single['progress']['done'], 11);
      final retained = model.jobs;
      model.saveJob(_download(11), source: JobSource.event);
      expect(model.jobs, same(retained));

      for (final event in <Json>[
        {..._download(1), 'id': 'j2'},
        _download(12),
        {..._download(13), 'created_at': '2026-12-16T10:00:00Z'},
        {..._download(14), 'state': 'failed'},
        _download(15),
      ]) {
        final expected = JobLedger.merge(model.jobs, [event], JobSource.event);
        model.saveJob(event, source: JobSource.event);
        expect(model.jobs, expected);
      }
      final task = model.jobs.singleWhere((job) => job['id'] == 'j1');
      expect(task['state'], 'failed');
    },
  );

  testWidgets('background telemetry leaves the instance list alone', (t) async {
    final feed = _Feed();
    final model = Manager.withTransport((_) => feed);
    addTearDown(feed.stream.close);
    addTearDown(model.dispose);
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(1280, 800);
    addTearDown(t.view.resetDevicePixelRatio);
    addTearDown(t.view.resetPhysicalSize);
    await model.connectSession(() async => feed.session);
    Future<void> send(String name, Json data) async {
      feed.stream.add((name: name, data: data));
      await t.idle();
      await t.pump(const Duration(milliseconds: 100));
    }

    await send('connected', {});
    await t.pumpWidget(Launcher(manager: model));
    await t.pumpAndSettle();
    final shell = t.state<ShellState>(find.byType(Shell));
    expect(find.byType(InstanceTableRow), findsNWidgets(8));
    final previous = debugOnRebuildDirtyWidget;
    var rows = 0;
    debugOnRebuildDirtyWidget = (element, built) {
      previous?.call(element, built);
      if (element.widget is InstanceTableRow) rows++;
    };
    addTearDown(() => debugOnRebuildDirtyWidget = previous);

    for (var i = 1; i <= 10; i++) {
      feed.done = i;
      await send('job', _download(i));
      expect(model.jobs.single['progress']['done'], i);
    }
    final downloads = rows;
    await send('proxy', {'marks': []});
    await send('update', {'checking': true});
    final metadata = rows - downloads;
    expect(model.proxy['marks'], isEmpty);
    expect(model.update?.checking, isTrue);
    await model.refresh();
    await t.pump();
    final refresh = rows - downloads - metadata;
    debugPrint(
      'Explorer row builds: download=$downloads, metadata=$metadata, unchanged refresh=$refresh',
    );
    expect([downloads, metadata, refresh], [0, 0, 0]);

    feed.ram = 8192;
    await model.refresh();
    await t.pump();
    expect(rows, greaterThan(0));
    expect(
      t
          .widget<InstanceTableRow>(find.byType(InstanceTableRow).first)
          .item['config']['memory_mb'],
      8192,
    );
    shell.go(3);
    await t.pumpAndSettle();
    expect(t.widget<JobCard>(find.byType(JobCard)).job.percent, 10);
    await send('job', _download(17));
    expect(t.widget<JobCard>(find.byType(JobCard)).job.percent, 17);
    shell.go(0);
    await t.pumpAndSettle();
    rows = 0;
    await send('job', _download(18));
    expect(rows, 0);
    final boot = {'id': 'j2', 'kind': 'start', 'state': 'running', 'index': 0};
    await send('job', boot);
    expect(rows, greaterThan(0));
    rows = 0;
    await send('job', {
      ...boot,
      'progress': {'step': 'boot', 'done': 1, 'total': 4},
    });
    expect(rows, greaterThan(0));
    expect(model.power(model.instances.first).progress, .25);
    await t.pumpWidget(const SizedBox.shrink());
  });
}
