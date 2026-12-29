import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:modavd_fluent/domain/next_games.dart';
import 'package:modavd_fluent/main.dart';
import 'package:modavd_fluent/model.dart';

import 'next_host.dart';

void main() {
  late TestHost host;
  setUp(() => host = TestHost());

  Future<void> view(WidgetTester t, {Size size = const Size(1120, 740)}) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = size;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    await t.pumpWidget(Launcher(manager: Manager(), nextHost: host));
    await t.pumpAndSettle();
  }

  Future<void> finish(WidgetTester t) async {
    await t.pumpWidget(const SizedBox.shrink());
    await t.pumpAndSettle();
  }

  Finder keyed(String value) => find.byKey(ValueKey(value));
  Future<void> tap(WidgetTester t, String key) async {
    await t.ensureVisible(keyed(key));
    await t.tap(keyed(key));
    await t.pumpAndSettle();
  }

  Future<void> refresh(WidgetTester t) async {
    await t.sendKeyDownEvent(LogicalKeyboardKey.metaLeft);
    await t.sendKeyEvent(LogicalKeyboardKey.keyR);
    await t.sendKeyUpEvent(LogicalKeyboardKey.metaLeft);
    await t.pumpAndSettle();
  }

  testWidgets(
    'first run never guesses a workspace, opens with Command-O and has no custom caption row',
    (t) async {
      host.prefs = {'language': 'zh-CN'};
      await view(t);
      expect(keyed('choose-workspace'), findsOneWidget);
      expect(host.commands, isEmpty);
      expect(keyed('caption-plate'), findsNothing);
      await t.sendKeyDownEvent(LogicalKeyboardKey.metaLeft);
      await t.sendKeyEvent(LogicalKeyboardKey.keyO);
      await t.sendKeyUpEvent(LogicalKeyboardKey.metaLeft);
      await t.pumpAndSettle();
      expect(find.text('所有实例'), findsOneWidget);
      expect(keyed('caption-plate'), findsNothing);
      expect(host.prefs['id'], root.id);
      await finish(t);
    },
  );

  testWidgets(
    'Maa copy controls follow one export only, never a different boot or row',
    (t) async {
      await view(t);
      await tap(t, 'export-maa');
      expect(find.text('复制序列号'), findsOneWidget);
      expect(find.text('/export/adb'), findsOneWidget);
      await tap(t, 'instance-row-1');
      await t.tap(keyed('instance-row-0'));
      await t.pump(const Duration(milliseconds: 24));
      await t.tap(keyed('instance-row-1'));
      await t.pumpAndSettle();
      expect(find.text('复制序列号'), findsNothing);
      expect(find.text('/export/adb'), findsNothing);
      await tap(t, 'export-maa');
      expect(host.exports.last['slot'], 1);
      expect(find.text('复制序列号'), findsOneWidget);
      host.devices[1] = device(1, started: 'later');
      await refresh(t);
      expect(find.text('/export/adb'), findsNothing);
      await finish(t);
    },
  );

  testWidgets('manual preview is visible, enlarged and cleared on reboot', (
    t,
  ) async {
    host.probe = TestHost.frame;
    await view(t, size: const Size(780, 540));
    expect(keyed('manual-preview'), findsNothing);
    expect(host.commands.where((args) => args.first == 'shell'), isEmpty);
    await tap(t, 'capture-frame');
    expect(keyed('manual-preview'), findsOneWidget);
    expect(keyed('enlarge-preview').hitTestable(), findsOneWidget);
    await tap(t, 'enlarge-preview');
    expect(find.text('关闭'), findsOneWidget);
    host.devices[0] = device(0, started: 'later');
    await t.pump(const Duration(seconds: 6));
    await t.pumpAndSettle();
    expect(keyed('manual-preview'), findsNothing);
    await t.tap(find.text('关闭'));
    await t.pumpAndSettle();
    await tap(t, 'capture-frame');
    await tap(t, 'close-preview');
    expect(keyed('manual-preview'), findsNothing);
    await finish(t);
  });

  testWidgets(
    'clean stale shortcuts remains reachable after deleting the last device',
    (t) async {
      host.prefs['games'] = [
        GameShortcut(
          (root: root.id, index: 0, created: 'birth-0'),
          'a.b',
          'Example',
        ).toJson(),
      ];
      host.devices.clear();
      await view(t);
      await tap(t, 'clean-shortcuts');
      expect(host.prefs['games'], isEmpty);
      expect(keyed('clean-shortcuts'), findsNothing);
      await finish(t);
    },
  );

  testWidgets(
    'separate login defaults off and changing game clears consent and local APK',
    (t) async {
      host.selectedApk = '/game/demo.apk';
      await view(t);
      await tap(t, 'add-game');
      expect(find.text('保留 PlayCover 当前会话'), findsOneWidget);
      expect(t.widget<FilledButton>(keyed('add-and-launch')).onPressed, isNull);
      await tap(t, 'separate-client');
      await t.tap(find.text('选择本地 APK'));
      await t.pumpAndSettle();
      expect(find.text('demo.apk'), findsOneWidget);
      await t.tap(find.text('PlayCover · 明日方舟').first);
      await t.pumpAndSettle();
      await t.tap(find.text('PlayCover · 重返未来：1999').last);
      await t.pumpAndSettle();
      expect(t.widget<FilledButton>(keyed('add-and-launch')).onPressed, isNull);
      expect(find.text('com.shenlan.m.reverse1999'), findsOneWidget);
      // A changing, read-only EditableText value can crash macOS AX.
      expect(find.byType(EditableText), findsNothing);
      await tap(t, 'separate-client');
      expect(find.text('demo.apk'), findsNothing);
      expect(
        host.commands.where(
          (a) => ['shell', 'play', 'install'].contains(a.first),
        ),
        isEmpty,
      );
      await t.tap(find.text('取消'));
      await t.pumpAndSettle();
      await finish(t);
    },
  );

  testWidgets(
    'no PlayCover titles and small English window still permit installed games',
    (t) async {
      host.bundles.clear();
      host.prefs['language'] = 'en';
      host.prefs['theme'] = 'dark';
      await view(t, size: const Size(780, 540));
      expect(find.text('2 running out of 2 instances'), findsOneWidget);
      await tap(t, 'add-game');
      expect(keyed('separate-client'), findsNothing);
      await t.enterText(
        find.descendant(
          of: keyed('game-name'),
          matching: find.byType(EditableText),
        ),
        'Test 1',
      );
      await t.enterText(
        find.descendant(
          of: keyed('game-target'),
          matching: find.byType(EditableText),
        ),
        'com.example.app',
      );
      await t.pumpAndSettle();
      await tap(t, 'add-and-launch');
      expect(host.prefs['games'].first['target'], 'com.example.app');
      expect(find.text('Test 1'), findsOneWidget);
      await finish(t);
    },
  );

  testWidgets(
    'narrow settings, profile and offline controls stay available without window flag',
    (t) async {
      host.supportsWindow = false;
      host.devices[0] = device(0, online: false);
      await view(t, size: const Size(780, 540));
      expect(keyed('next-open'), findsNothing);
      expect(keyed('next-start'), findsOneWidget);
      await tap(t, 'next-settings');
      expect(find.text('应用设置'), findsOneWidget);
      await t.tap(find.text('关闭').last);
      await t.pumpAndSettle();
      await tap(t, 'create-instance');
      expect(find.text('分辨率'), findsOneWidget);
      await t.tap(find.text('取消').last);
      await t.pumpAndSettle();
      await tap(t, 'next-start');
      expect(keyed('next-stop'), findsOneWidget);
      await finish(t);
    },
  );
}
