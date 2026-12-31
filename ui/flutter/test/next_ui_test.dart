import 'dart:convert';
import 'dart:io';

import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:modavd_fluent/domain/manager_launch.dart';
import 'package:modavd_fluent/domain/next_games.dart';
import 'package:modavd_fluent/features/next/next_games.dart';
import 'package:modavd_fluent/main.dart';
import 'package:modavd_fluent/model.dart';
import 'package:modavd_fluent/motion_overlays.dart';
import 'package:modavd_fluent/presentation/manager_combo_box.dart';
import 'package:modavd_fluent/transport/view_preference.dart';
import 'package:path/path.dart' as p;

void main() {
  late Directory root;
  late ClientFiles files;
  setUp(() {
    root = Directory.systemTemp.createTempSync('modavd-welcome-');
    files = ClientFiles(root);
  });
  tearDown(() => root.deleteSync(recursive: true));

  test(
    'local appearance is independent of Manager and broken values use system defaults',
    () {
      final file = File(p.join(root.path, 'welcome.json'));
      for (final data in ['not json', '{"theme":"unknown","language":"fr"}']) {
        file.writeAsStringSync(data);
        expect(files.appearance(), (theme: 'system', language: 'auto'));
      }
      files.saveAppearance('dark', 'en');
      final other = Manager()..loadWelcome(ClientFiles(root));
      addTearDown(other.dispose);
      expect(other.uiPreferences.value.language, 'en');
      other.uiPreferences.value = emptyUiPreferences;
      other.disconnect();
      expect(other.uiPreferences.value.theme, 'dark');
      expect(other.uiPreferences.value.languageChoice, 'en');
      expect(root.listSync().length, 1);
    },
  );

  testWidgets(
    'welcome controls are live offline, persist before exit and never initiate diagnostics',
    (t) async {
      final manager = Manager()..loadWelcome(files);
      await t.pumpWidget(Launcher(manager: manager));
      await t.pumpAndSettle();
      final shell = t.state<ShellState>(find.byType(Shell));
      shell.redraw(() => shell.message = 'untouched');
      await t.tap(find.byKey(const ValueKey('welcome-settings')));
      await t.pumpAndSettle();
      final choices = find.byType(ManagerComboBox<String>);
      expect(choices, findsNWidgets(3));
      expect(find.text(shell.strings.nextMacWelcomeAppearance), findsOneWidget);
      expect(find.text(shell.strings.themeHint), findsNothing);
      for (final (index, setting) in [(0, 'dark'), (1, 'classic'), (2, 'en')]) {
        final choice = t.widget<ManagerComboBox<String>>(choices.at(index));
        expect(choice.onChanged, isNotNull);
        choice.onChanged!(setting);
        await t.pumpAndSettle();
        expect(shell.busy, isEmpty);
        expect(shell.message, 'untouched');
        expect(manager.connected, isFalse);
      }
      expect(ClientFiles(root).appearance(), (theme: 'dark', language: 'en'));
      expect(ClientFiles(root).themeStyle(), 'classic');
      await t.pumpWidget(const SizedBox.shrink());
      expect(t.takeException(), isNull);
      manager.dispose();
    },
  );

  testWidgets(
    'changing a detected game clears consent and does not open the website or picker',
    (t) async {
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      final calls = <String>[];
      messenger.setMockMethodCallHandler(nextBridge, (call) async {
        calls.add(call.method);
        if (call.method != 'playCover') {
          throw PlatformException(code: 'unexpected');
        }
        return [for (final g in PlayCoverGame.values) g.bundle];
      });
      addTearDown(() => messenger.setMockMethodCallHandler(nextBridge, null));
      final manager = Manager()..loadWelcome(files);
      await t.pumpWidget(Launcher(manager: manager));
      await t.pumpAndSettle();
      final shell = t.state<ShellState>(find.byType(Shell));
      final result = showManagerDialog<GameRequest>(
        context: shell.context,
        builder: (_) => const GamePicker(
          item: {'index': 0, 'name': 'mas_0'},
          windows: true,
          newPackage: true,
        ),
      );
      await t.pumpAndSettle();
      final consent = find.byKey(const ValueKey('separate-client'));
      final submit = find.byKey(const ValueKey('add-and-launch'));
      VoidCallback? submitAction() => t.widget<FilledButton>(submit).onPressed;
      expect(submitAction(), isNull);
      await t.tap(consent);
      await t.pumpAndSettle();
      expect(submitAction(), isNotNull);
      t
          .widget<ManagerComboBox<String>>(find.byType(ManagerComboBox<String>))
          .onChanged!(PlayCoverGame.reverse.bundle);
      await t.pumpAndSettle();
      expect(find.text('com.shenlan.m.reverse1999'), findsOneWidget);
      expect(submitAction(), isNull);
      expect(t.widget<Checkbox>(consent).checked, isFalse);
      await t.tap(find.text(shell.strings.cancel));
      await t.pumpAndSettle();
      expect(await result, isNull);
      expect(calls, ['playCover']);
      await t.pumpWidget(const SizedBox.shrink());
      manager.dispose();
    },
  );

  test(
    'shortcut follows root and creation, preserves headless choice and never revives a legacy row',
    () {
      const id = (root: '1:42', index: 3, created: 'first');
      const game = GameShortcut(
        id,
        'com.test.example',
        'Example',
        window: false,
      );
      files.changeGame(game);
      final read = ClientFiles(root).games().single;
      expect(read.window, isFalse);
      expect(read.orphaned([]), isTrue);
      expect(
        read.orphaned([
          {'index': 3},
        ]),
        isFalse,
      );
      expect(
        read.orphaned([
          {'index': 3, 'created_at': 'first'},
        ]),
        isFalse,
      );
      expect(
        read.orphaned([
          {'index': 3, 'created_at': 'second'},
        ]),
        isTrue,
      );
      expect(read.belongsTo(id), isTrue);
      expect(
        read.belongsTo((root: id.root, index: 3, created: 'second')),
        isFalse,
      );
      expect(
        read.belongsTo((root: '1:43', index: 3, created: id.created)),
        isFalse,
      );
      final old = game.toJson()..remove('createdAt');
      expect(GameShortcut.parse(old)!.belongsTo(id), isFalse);
      files.changeGame(game, remove: true);
      expect(files.games(), isEmpty);
      final stored = File(p.join(root.path, 'games.json'));
      expect(jsonDecode(stored.readAsStringSync()), {'games': []});
      for (final bad in ['{', '[]', '{}', '{"games":{}}']) {
        stored.writeAsStringSync(bad);
        expect(() => files.changeGame(game), throwsFormatException);
        expect(stored.readAsStringSync(), bad);
      }
    },
  );

  test('one invalid shortcut cannot block reading or editing other games', () {
    const id = (root: '1:42', index: 3, created: 'first');
    const good = GameShortcut(id, 'com.example.game', 'First');
    const other = GameShortcut(id, 'com.example.other', 'Other');
    final stored = File(p.join(root.path, 'games.json'));
    final raw = jsonEncode({
      'games': [
        null,
        {},
        good.toJson(),
        3,
        {'target': '../bad'},
      ],
    });
    stored.writeAsStringSync(raw);
    expect(files.games().single.target, good.target);
    expect(stored.readAsStringSync(), raw);
    files.changeGame(other);
    expect(files.games().map((g) => g.target), [other.target, good.target]);
    files.changeGame(good, remove: true);
    expect(files.games().single.target, other.target);
    stored.writeAsStringSync('{"games":[{}]}');
    expect(files.games(), isEmpty);
    files.changeGame(good);
    expect(files.games().single.target, good.target);
  });

  test(
    'unrecognized apps and ambiguous package targets never grant an installation',
    () {
      expect(
        PlayCoverGame.detected(['com.shenlan.m.reverse1999', 'unrelated']),
        isEmpty,
      );
      expect(
        PlayCoverGame.detected(['com.bluepoch.m.reverse1999']).single,
        PlayCoverGame.reverse,
      );
      expect(
        () => GameRequest.separate(
          PlayCoverGame.reverse,
          'Game',
          consent: false,
          window: true,
        ),
        throwsFormatException,
      );
      for (final s in [
        'a',
        'com.example/',
        'a.b/../c',
        'com.example;id',
        'com.1a',
        'a.b\n',
        'a.b/a/b',
      ]) {
        expect(validGameTarget(s), isFalse, reason: s);
      }
      expect(validGameTarget('com.example/._Activity'), isTrue);
      expect(validGameLabel('name\u202e'), isFalse);
    },
  );

  test(
    'macOS Manager discovery finds official layouts and an explicit private peer, never a CLI',
    () {
      String manager() =>
          ManagerLaunch.executablePath(root.path, windows: false, macOS: true);
      String create(String name) =>
          (File(p.join(root.path, name))..createSync(recursive: true)).path;
      create('tools/modavd');
      expect(File(manager()).existsSync(), isFalse);
      for (final name in [
        '.modavd-manager.noindex/ModAVD',
        'tools/modavd-manager',
        'ModAVD.app/Contents/MacOS/ModAVD',
        'ModAVD',
      ]) {
        final path = create(name);
        expect(manager(), path);
      }
    },
    skip: Platform.isWindows,
  );
}
