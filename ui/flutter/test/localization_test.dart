import 'dart:convert';
import 'dart:io';

import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:modavd_fluent/backend.dart';
import 'package:modavd_fluent/l10n/generated/app_localizations.dart';
import 'package:modavd_fluent/l10n/locale_policy.dart';
import 'package:modavd_fluent/main.dart';
import 'package:modavd_fluent/model.dart';
import 'package:modavd_fluent/presentation/manager_text.dart';
import 'package:modavd_fluent/presentation/navigation.dart';

class _Connected extends Manager {
  @override
  bool get connected => true;

  _Connected() {
    live = true;
    instances = [
      {
        'index': 2,
        'name': '关闭',
        'status': 'offline',
        'running': false,
        'config': {
          'width': 1280,
          'height': 720,
          'cpu': 2,
          'memory_mb': 4096,
          'fps': 60,
        },
      },
    ];
  }

  void choose(String code) {
    uiPreferences.value = (
      theme: 'light',
      languageChoice: code,
      language: code,
      systemLanguage: 'zh-CN',
    );
  }
}

void main() {
  final en = lookupAppLocalizations(const Locale('en'));
  final zh = lookupAppLocalizations(const Locale('zh', 'CN'));

  test('No locale silently drops a message or interpolation slot', () {
    Map<String, dynamic> read(String code) =>
        jsonDecode(File('lib/l10n/app_$code.arb').readAsStringSync())
            as Map<String, dynamic>;
    final template = read('en');
    final keys = template.keys.where((k) => !k.startsWith('@')).toSet();
    for (final locale in AppLocalizations.supportedLocales) {
      final resources = read(locale.languageCode);
      expect(resources.keys.where((k) => !k.startsWith('@')).toSet(), keys);
      for (final id in keys) {
        expect(id, matches(RegExp(r'^[a-z][a-zA-Z0-9]*$')));
        final text = resources[id] as String;
        expect(text.trim(), isNotEmpty, reason: id);
        final metadata = template['@$id'] as Map?;
        final placeholders = metadata?['placeholders'] as Map? ?? {};
        for (final slot in placeholders.keys) {
          expect(text, matches(RegExp('[{]$slot[},]')), reason: '$id: $slot');
          expect(placeholders[slot]['type'], anyOf('String', 'int'));
        }
      }
    }
  });

  test('Go stage ids, not text from a particular locale, drive progress', () {
    InstanceActivity stage(String key, String message, {bool failed = false}) {
      final row = <String, dynamic>{
        'index': 2,
        'status': failed ? 'create_failed' : 'creating',
      };
      final jobs = <Json>[
        {
          'index': 2,
          'kind': 'create',
          'id': 'j1',
          'state': failed ? 'failed' : 'running',
          'progress': {'step': key, 'message': message},
          if (failed) 'error': {'message': '原始错误'},
        },
      ];
      return activityForInstance(row, powerState(row, jobs), jobs)!;
    }

    final active = stage('first_boot', 'opaque');
    expect(en.activityLabel(active), en.initializingEmulator);
    expect(zh.activityLabel(active), zh.initializingEmulator);
    expect(en.activityLabel(stage('boot', 'opaque')), en.startingAndroid);
    expect(zh.activityLabel(stage('ime', 'opaque')), zh.stageIme);
    expect(en.activityLabel(stage('new_step', '新引擎首次开机')), '新引擎首次开机');
    expect(en.activityLabel(stage('boot', 'opaque', failed: true)), '原始错误');
  });

  test('Locale resolution keeps Go values independent from fallback', () {
    const cn = Locale('zh', 'CN');
    const us = Locale('en');
    expect(resolveManagerLocale('zh-CN', us), cn);
    expect(resolveManagerLocale(null, cn), cn);
    expect(resolveManagerLocale('auto', us), us);
    expect(resolveManagerLocale('ja', cn), us);
    expect(resolveManagerLocale('en', cn), us);
    expect(en.coreCount(1), '1 core');
    expect(en.coreCount(4), '4 cores');
    expect(zh.coreCount(4), '4 核');
    expect(
      en.errorText(const Problem.local(ManagerFault.managerRequestFailed, 502)),
      contains('502'),
    );
    expect(en.errorText(const Problem('关闭')), '关闭');
    expect(en.instanceLabel({'title': '关闭'}), '关闭');
    expect(en.shutdownTitle('关闭'), 'Shut down “关闭”?');
    expect(
      en.launchServiceWarning('ModAVD.exe', r'D:\关闭\应用设置'),
      endsWith(r'D:\关闭\应用设置'),
    );
    expect(
      zh.installExample('/opt/ModAVD'),
      '例如 /opt/ModAVD',
    );
    expect(
      en.packageEntryOnly('modavd-gui'),
      contains('modavd-gui'),
    );
  });

  testWidgets('vCPU uses instance cores and fits the responsive table', (
    t,
  ) async {
    final manager = _Connected()..choose('zh-CN');
    manager.instances = [
      ...manager.instances,
      {
        'index': 3,
        'status': 'offline',
        'name': 'unknown',
        'config': {
          'cpu': 0,
          'width': 1280,
          'height': 720,
          'memory_mb': 2048,
          'fps': 30,
        },
      },
    ];
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(1144, 702);
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    await t.pumpWidget(Launcher(manager: manager));
    await t.pumpAndSettle();

    final header = find.text('vCPU');
    final column = t.getTopLeft(header).dx;
    expect(column, greaterThan(t.getTopLeft(find.text(zh.resolution)).dx));
    expect(column, lessThan(t.getTopLeft(find.text(zh.memory)).dx));
    expect(t.getTopLeft(find.text('2 核')).dx, closeTo(column, 1));
    expect(t.getTopLeft(find.text('—')).dx, closeTo(column, 1));
    manager.choose('en');
    await t.pumpAndSettle();
    expect(find.text('2 cores'), findsOneWidget);
    expect(find.text('0 cores'), findsNothing);
    t.view.physicalSize = const Size(720, 702);
    await t.pumpAndSettle();
    expect(header, findsNothing);
    expect(find.text('2 cores'), findsNothing);
    expect(t.takeException(), isNull);
  });

  testWidgets(
    'Launcher changes locale without translating a title or losing selection',
    (t) async {
      final manager = _Connected()..choose('zh-CN');
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = const Size(1144, 702);
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      await t.pumpWidget(Launcher(manager: manager));
      await t.pumpAndSettle();
      final shell = t.state<ShellState>(find.byType(Shell));
      await t.tap(find.byKey(const ValueKey('instance-row-2')));
      await t.pumpAndSettle();
      expect(shell.selection, 2);
      expect(find.text(zh.engineComponents), findsOneWidget);
      shell.group = InstanceFilter.offline;
      manager.choose('en');
      await t.pumpAndSettle();
      expect(shell.selection, 2);
      expect(shell.group, InstanceFilter.offline);
      expect(find.text(en.engineComponents), findsOneWidget);
      expect(find.text('关闭'), findsWidgets);
      final label = t
          .widget<Semantics>(find.byKey(const ValueKey('instance-row-2')))
          .properties
          .label;
      expect(label, 'Instance 2 关闭');
      manager.choose('ja');
      await t.pumpAndSettle();
      expect(find.text(en.engineComponents), findsOneWidget);
      expect(manager.uiPreferences.value.languageChoice, 'ja');
      expect(t.takeException(), isNull);
    },
  );
}
