import 'dart:convert';
import 'dart:typed_data';

import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:modavd_fluent/backend.dart';
import 'package:modavd_fluent/features/keymap/keymap_transfer.dart';
import 'package:modavd_fluent/features/keymap/recording_timeline.dart';
import 'package:modavd_fluent/main.dart';
import 'package:modavd_fluent/model.dart';

Json row(int id) => {'index': id, 'name': 'Test $id', 'engine': 'classic'};
Json capabilities() => {
  'protocol': 1,
  'source': 'offline',
  'execute': ['guestKey.v1', 'press.v1'],
  'edit': ['guestKey.v1'],
  'guestKeys': ['ESCAPE'],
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

  Json instance = row(3);
  Json profile = {'revision': 7, 'profiles': <Json>[]};
  final posts = <({String route, Json? query, Object? document})>[];
  @override
  Future<Json> get(String route, [Json? q]) async => switch (route) {
    '/instances/3' => instance,
    '/instances/3/keymap' => profile,
    '/instances/3/keymap/recordings' => {
      'revision': 8,
      'recordings': [
        {
          'id': 'rec',
          'name': 'Tap',
          'viewport': {'width': 900, 'height': 600},
          'playback': {
            'speed': 1,
            'loopMode': 'count',
            'loopCount': 1,
            'loopIntervalMs': 500,
          },
          'events': [
            {
              'op': 'touchDown',
              'slot': 0,
              'point': [0.1, 0.3],
              'atMs': 0,
            },
            {
              'op': 'touchUp',
              'slot': 0,
              'point': [0.1, 0.3],
              'atMs': 200,
            },
          ],
        },
      ],
    },
    '/instances/3/keymap/capabilities' => capabilities(),
    _ => throw StateError(route),
  };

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
    if (route == '/instances/3/keymap/recordings') {
      expect(method, 'PUT');
      posts.add((route: route, query: query, document: body));
      return {...obj(body), 'revision': 9};
    }
    expect(method, 'POST');
    posts.add((route: route, query: query, document: body));
    return {
      'revision': 8,
      'profiles': ['imported'],
    };
  }
}

class _Manager extends Manager {
  _Manager(this.api) {
    live = true;
    info = {
      'root': {'keymap_supported': true},
    };
    instances = [api.instance];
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
}

void main() {
  late _Transport api;
  late MappingTransfer transfer;
  late bool visible;
  final bytes = Uint8List.fromList(
    utf8.encode('{"profiles":[{"name":"Imported"}]}'),
  );
  setUp(() {
    api = _Transport();
    visible = true;
    final actions = ManagerActions(
      backend: api,
      owner: api,
      ownsSession: () => true,
      ready: () => true,
      reconcile: (job, _) => JobSnapshot(job),
    );
    transfer = MappingTransfer(actions, row(3), 7, () => visible);
  });
  tearDown(() => api.close());

  test(
    'native import binds exact file, target, and revision; it never writes twice',
    () async {
      final content = Uint8List.fromList(bytes);
      final selection = NativeMappingSource.read('reviewed.json', content);
      content.fillRange(0, content.length, 32);
      expect(api.posts, isEmpty);
      expect((await transfer.importCopy(selection))?.response['revision'], 8);
      expect(await transfer.importCopy(selection), isNull);
      final post = api.posts.single;
      expect(post.route, '/instances/3/keymap/import');
      expect(post.query, {'revision': '7'});
      expect(post.document, jsonDecode(utf8.decode(bytes)));
    },
  );
  test(
    'external revision changes and replaced instance cannot consume stale consent',
    () async {
      api.profile = {'revision': 8};
      final selected = NativeMappingSource.read('one.json', bytes);
      await expectLater(
        transfer.importCopy(selected),
        throwsA(isA<MappingReviewExpired>()),
      );
      api.instance = row(1);
      await expectLater(transfer.capabilities(), throwsA(isA<Problem>()));
      visible = false;
      expect(await transfer.capabilities(), isNull);
      expect(api.posts, isEmpty);
    },
  );
  test(
    'invalid and oversized files rejected; unknown capability protocols do not infer Escape',
    () {
      for (final bad in [
        Uint8List(0),
        Uint8List.fromList(utf8.encode('[]')),
        Uint8List(maximumMappingBytes + 1),
      ]) {
        expect(
          () => NativeMappingSource.read('bad.json', bad),
          throwsA(isA<InvalidMappingFile>()),
        );
      }
      expect(MappingCapabilities.read(capabilities()).guestEscape, isTrue);
      expect(
        MappingCapabilities.read({
          ...capabilities(),
          'protocol': 2,
        }).guestEscape,
        isFalse,
      );
      expect(
        MappingCapabilities.read({...capabilities(), 'edit': null}).guestEscape,
        isFalse,
      );
    },
  );
  test('reading stops as soon as the native file exceeds the limit', () async {
    var addedLateChunk = false;
    Stream<List<int>> fixture() async* {
      yield Uint8List(maximumMappingBytes);
      yield [0];
      addedLateChunk = true;
      yield [1];
    }

    await expectLater(
      NativeMappingSource.load('large.json', fixture()),
      throwsA(
        isA<InvalidMappingFile>().having((e) => e.tooLarge, 'tooLarge', isTrue),
      ),
    );
    expect(addedLateChunk, isFalse);
  });
  test(
    'Timeline edits preserve multi-touch pairs and immutable undo history',
    () {
      final rows = <Json>[
        {'op': 'touchDown', 'slot': 0, 'atMs': 0},
        {'op': 'touchDown', 'slot': 1, 'atMs': 20},
        {'op': 'touchUp', 'slot': 0, 'atMs': 40},
        {'op': 'touchUp', 'slot': 1, 'atMs': 60},
      ];
      final removed = editRecordingTimeline(rows, 2, RecordingEdit.remove);
      expect(removed, [rows[1], rows[3]]);
      final delayed = editRecordingTimeline(
        rows,
        1,
        RecordingEdit.delay,
        delay: 50,
      );
      expect(delayed.last['atMs'], 90);
      expect(rows.last['atMs'], 60);
      expect(
        () => editRecordingTimeline(rows, 1, RecordingEdit.before),
        throwsA(RecordingError.cut),
      );
      expect(
        () =>
            editRecordingTimeline(rows, 1, RecordingEdit.delay, delay: 3600000),
        throwsA(RecordingError.large),
      );
      expect(
        editRecordingTimeline(
          rows,
          0,
          RecordingEdit.append,
          append: removed,
        ).last['atMs'],
        120,
      );
    },
  );

  testWidgets('Fluent recordings copy, undo, redo and save with revision', (
    t,
  ) async {
    api.instance['engine'] = 'next';
    api.instance['engine_caps'] = {'keymap_manage': true};
    final manager = _Manager(api);
    addTearDown(manager.dispose);
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(1540, 950);
    addTearDown(t.view.resetDevicePixelRatio);
    addTearDown(t.view.resetPhysicalSize);
    await t.pumpWidget(Launcher(manager: manager));
    await t.pumpAndSettle();
    final shell = t.state<ShellState>(find.byType(Shell));
    final strings = shell.strings;
    shell.openInstance(3);
    await t.pumpAndSettle();
    for (final label in [
      strings.keyMappings,
      strings.clRecTitle,
      strings.clActCopy,
      strings.clRecUndo,
      strings.clRecRedo,
      strings.clRecSave,
    ]) {
      if (label == strings.clRecSave) {
        await t.enterText(
          find.byWidgetPredicate(
            (w) => w is EditableText && w.controller.text == 'Tap 2',
          ),
          'Edited tap',
        );
        await t.pump();
      }
      final button = find.text(label).last;
      await t.ensureVisible(button);
      await t.pumpAndSettle();
      await t.tap(button);
      await t.pumpAndSettle();
    }
    expect(api.posts.single.query, {'revision': '8'});
    final records = rows(obj(api.posts.single.document)['recordings']);
    expect(records.last['name'], 'Edited tap');
    expect(records.last['id'], isNot('rec'));
    expect(records, hasLength(2));
    await t.pumpWidget(const SizedBox.shrink());
  });
  testWidgets(
    'Launcher shows capabilities by purpose instead of a raw wire object',
    (t) async {
      final manager = _Manager(api);
      addTearDown(manager.dispose);
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = const Size(1540, 950);
      addTearDown(t.view.resetDevicePixelRatio);
      addTearDown(t.view.resetPhysicalSize);
      await t.pumpWidget(Launcher(manager: manager));
      await t.pumpAndSettle();
      final shell = t.state<ShellState>(find.byType(Shell));
      final strings = shell.strings;
      shell.openInstance(3);
      await t.pumpAndSettle();
      await t.ensureVisible(find.text(strings.keyMappings));
      await t.tap(find.text(strings.keyMappings));
      await t.pumpAndSettle();
      await t.ensureVisible(find.text(strings.profileFiles));
      await t.pumpAndSettle();
      await t.tap(find.text(strings.profileFiles));
      await t.pumpAndSettle();
      await t.ensureVisible(find.text(strings.supportedActions));
      await t.pumpAndSettle();
      await t.tap(find.text(strings.supportedActions));
      await t.pumpAndSettle();
      expect(find.text(strings.mappingFromSavedCapabilities), findsOneWidget);
      expect(find.text(strings.mappingExecuteActions), findsOneWidget);
      expect(find.text(strings.mappingEditActions), findsOneWidget);
      expect(find.text('ESCAPE'), findsOneWidget);
      expect(find.textContaining('guestKeys'), findsNothing);
      expect(api.posts, isEmpty);
      await t.tap(find.text(strings.close));
      await t.pumpAndSettle();
      await t.pumpWidget(const SizedBox.shrink());
    },
  );
}
