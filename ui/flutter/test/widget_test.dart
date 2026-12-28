import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter/gestures.dart' show kSecondaryMouseButton;
import 'package:flutter_test/flutter_test.dart';
import 'package:fluent_ui/fluent_ui.dart';
import 'package:modavd_fluent/main.dart';
import 'package:modavd_fluent/backend.dart';
import 'package:modavd_fluent/model.dart';

class _CreationApi extends Backend {
  _CreationApi()
    : super.forLoopback(
        Session.parse(r'D:\isolated-create', {
          'root': r'D:\isolated-create',
          'pid': 1,
          'port': 1,
          'url': 'http://127.0.0.1:1/',
          'token': List.filled(64, '0').join(),
        }),
        () async => true,
      );
  @override
  Future<Json> get(String route, [Json? query]) async {
    if (route != '/components') throw StateError(route);
    return {'components': []};
  }
}

class _Fixture extends Manager {
  @override
  late final Backend api = _CreationApi();

  @override
  bool get connected => true;
  _Fixture() {
    live = true;
    uiPreferences.value = (
      theme: 'system',
      languageChoice: 'zh-CN',
      language: 'zh-CN',
      systemLanguage: 'zh-CN',
    );
    info = {'root': {}, 'version': 'test'};
    instances = [
      for (int i = 0; i < 4; i++)
        {
          'index': i,
          'title': '测试 $i',
          'status': 'offline',
          'running': false,
          'config': {
            'width': 1280,
            'height': 720,
            'cpu': 4,
            'memory_mb': 4096,
            'fps': 60,
          },
        },
    ];
  }
}

class _TileFixture extends _Fixture {
  final requested = <int>[];
  _TileFixture() {
    info['live_screenshots'] = true;
    instances[1].addAll({
      'running': true,
      'booted': true,
      'status': 'online',
      'screencap': {'shm_ready': true},
    });
    instances[2].addAll({
      'engine': 'next',
      'engine_caps': {'known': true},
      'running': true,
      'booted': true,
      'status': 'online',
      'screencap': {'shm_ready': true},
    });
    instances[3].addAll({
      'engine': 'next',
      'engine_caps': {'known': false},
      'running': true,
      'booted': true,
      'status': 'online',
      'screencap': {'shm_ready': false},
    });
  }
  @override
  Future<PreviewFrame> galleryFrame(
    int index,
    Future<void> canceled, {
    String? after,
  }) async {
    requested.add(index);
    if (index == 2) throw const Problem('not supported', 404);
    return (
      frame: 'fixture-1',
      png: base64Decode(
        'iVBORw0KGgoAAAANSUhEUgAAAAIAAAABCAIAAAB7QOjdAAAAD0lEQVR4nGNgiN/BEL8DAAY4Ai/VBmROAAAAAElFTkSuQmCC',
      ),
    );
  }

  void updateRows() => notifyListeners();
}

void main() {
  testWidgets(
    'single creation asks for a name only; bulk creation has performance and display settings',
    (t) async {
      final model = _Fixture()..instances = [];
      addTearDown(model.api.close);
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = const Size(1144, 702);
      addTearDown(() {
        t.view.resetPhysicalSize();
        t.view.resetDevicePixelRatio();
      });
      await t.pumpWidget(Launcher(manager: model));
      await t.pumpAndSettle();
      expect(find.byType(PaneBackButton), findsNothing);
      expect(find.byKey(const ValueKey('instance-view-switch')), findsNothing);
      expect(find.text('新建'), findsOneWidget);
      await t.tap(find.text('新建'));
      await t.pumpAndSettle();
      expect(find.text('新建模拟器'), findsOneWidget);
      expect(find.byKey(const ValueKey('customize-instance')), findsNothing);
      final input = find.descendant(
        of: find.byType(ContentDialog),
        matching: find.byType(TextBox),
      );
      expect(input, findsOneWidget);
      expect(t.widget<TextBox>(input).controller!.text, 'mas_0');
      expect(find.byKey(const ValueKey('performance-default')), findsNothing);
      expect(find.text('创建数量'), findsNothing);
      await t.tap(find.text('取消').last);
      await t.pumpAndSettle();
      await t.tap(find.text('批量新建'));
      await t.pumpAndSettle();
      expect(find.text('创建数量'), findsOneWidget);
      expect(find.byKey(const ValueKey('performance-default')), findsOneWidget);
      expect(find.byKey(const ValueKey('performance-ram')), findsNothing);
      await t.tap(find.byKey(const ValueKey('performance-custom')));
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('performance-ram')), findsOneWidget);
      expect(find.byKey(const ValueKey('performance-cpu')), findsOneWidget);
      expect(find.text('60 FPS'), findsOneWidget);
      expect(find.text('显示与数据盘'), findsOneWidget);
      expect(find.text('帧率'), findsOneWidget);
      expect(find.byKey(const ValueKey('create-batch-submit')), findsOneWidget);
      await t.tap(find.text('取消').last);
      await t.pumpAndSettle();
      expect(find.text('放弃更改？'), findsOneWidget);
      await t.tap(find.text('放弃').last);
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('editor-page')), findsNothing);
      expect(t.takeException(), isNull);
    },
  );

  testWidgets(
    'automatic mirror keeps custom URLs out of the form until selected',
    (t) async {
      final model = _Fixture();
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = const Size(1144, 702);
      addTearDown(() {
        t.view.resetPhysicalSize();
        t.view.resetDevicePixelRatio();
      });
      await t.pumpWidget(Launcher(manager: model));
      await t.pumpAndSettle();
      final shell = t.state<ShellState>(find.byType(Shell));
      final _ = shell.source({
        'source': 'auto',
        'mirror_urls': ['https://example.com'],
      });
      await t.pumpAndSettle();
      expect(find.text('自定义地址（每行一个）'), findsNothing);
      await t.tap(find.text('自动选择'));
      await t.pumpAndSettle();
      await t.tap(find.text('自定义镜像').last);
      await t.pumpAndSettle();
      expect(find.text('自定义地址（每行一个）'), findsOneWidget);
      await t.tap(find.text('取消').last);
      await t.pumpAndSettle();
      await t.pump(const Duration(milliseconds: 760));
    },
  );

  testWidgets(
    'navigation toggle docks on desktop and overlays on narrow windows',
    (t) async {
      final model = _Fixture();
      addTearDown(() {
        t.view.resetPhysicalSize();
        t.view.resetDevicePixelRatio();
      });
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = const Size(1144, 702);
      await t.pumpWidget(Launcher(manager: model));
      await t.pumpAndSettle();
      final toggle = find.byKey(const ValueKey('navigation-toggle'));
      final railOpen = find.byKey(const ValueKey('navigation-expanded'));
      final railClosed = find.byKey(const ValueKey('navigation-compact'));
      final list = find.byKey(const ValueKey('instance-detail-list'));
      final switcher = find.byKey(const ValueKey('instance-view-switch'));
      final listMode = find.byKey(const ValueKey('view-list'));
      final tileMode = find.byKey(const ValueKey('view-tiles'));
      expect(toggle, findsOneWidget);
      expect(find.byType(PaneBackButton), findsNothing);
      expect(railOpen, findsOneWidget);
      expect(t.getSize(railOpen).width, 204);
      final listBefore = t.getSize(list).width;
      await t.tap(toggle);
      await t.pump(const Duration(milliseconds: 360));
      await t.pumpAndSettle();
      expect(t.getSize(railClosed).width, 48);
      expect(t.getSize(list).width, greaterThan(listBefore));
      expect(find.text('引擎组件'), findsNothing);
      await t.tap(toggle);
      await t.pump(const Duration(milliseconds: 360));
      await t.pumpAndSettle();
      expect(railOpen, findsOneWidget);
      expect(t.getSize(list).width, listBefore);
      expect(t.getTopLeft(tileMode).dx, greaterThan(t.getTopLeft(listMode).dx));
      expect(t.getTopLeft(switcher).dx, greaterThan(800));

      await t.tap(tileMode);
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('instance-tile-grid')), findsOneWidget);
      await t.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await t.pumpAndSettle();
      expect(list, findsOneWidget);
      await t.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('instance-tile-grid')), findsOneWidget);
      expect(find.byKey(const ValueKey('instance-view-menu')), findsNothing);
      await t.tap(listMode);
      await t.pumpAndSettle();

      for (final dpr in [1.0, 1.5]) {
        t.view.devicePixelRatio = dpr;
        t.view.physicalSize = Size(740 * dpr, 530 * dpr);
        await t.pumpAndSettle();
        expect(railClosed, findsOneWidget);
        expect(t.getSize(listMode).width, 34);
        expect(t.getSize(tileMode).width, 34);
        final narrowWidth = t.getSize(list).width;
        await t.tap(toggle);
        await t.pump(const Duration(milliseconds: 360));
        await t.pumpAndSettle();
        expect(railOpen, findsOneWidget);
        expect(find.text('引擎组件'), findsOneWidget);
        expect(t.getSize(list).width, narrowWidth);
        await t.sendKeyEvent(LogicalKeyboardKey.escape);
        await t.pumpAndSettle();
        expect(railClosed, findsOneWidget);
        expect(t.getSize(list).width, narrowWidth);
        await t.tap(toggle);
        await t.pump(const Duration(milliseconds: 360));
        await t.pumpAndSettle();
        await t.tapAt(const Offset(430, 255));
        await t.pumpAndSettle();
        expect(railClosed, findsOneWidget);
        expect(t.takeException(), isNull);
      }
    },
  );

  testWidgets('a thousand rows are built only when visible', (t) async {
    final m = _Fixture();
    final template = m.instances.first;
    m.instances = [
      for (var i = 0; i < 1000; i++)
        {...template, 'index': i, 'title': '实例数据 $i'},
    ];
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(1144, 702);
    addTearDown(() {
      t.view.resetPhysicalSize();
      t.view.resetDevicePixelRatio();
    });
    await t.pumpWidget(Launcher(manager: m));
    await t.pumpAndSettle();
    final list = find.byKey(const ValueKey('instance-detail-list'));
    expect(t.widget<ListView>(list).childrenDelegate.estimatedChildCount, 1000);
    expect(
      find.descendant(of: list, matching: find.text('实例数据 0')),
      findsOneWidget,
    );
    expect(
      find
          .descendant(
            of: list,
            matching: find.byWidgetPredicate(
              (widget) =>
                  widget.key is ValueKey<String> &&
                  (widget.key! as ValueKey<String>).value.startsWith(
                    'instance-row-',
                  ),
            ),
          )
          .evaluate()
          .length,
      lessThan(17),
    );
    expect(find.text('实例数据 999'), findsNothing);
    await t.tap(find.descendant(of: list, matching: find.text('实例数据 0')));
    await t.sendKeyEvent(LogicalKeyboardKey.end);
    await t.pumpAndSettle();
    expect(
      find.descendant(of: list, matching: find.text('实例数据 999')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: list, matching: find.text('实例数据 0')),
      findsNothing,
    );
    await t.sendKeyEvent(LogicalKeyboardKey.home);
    await t.pumpAndSettle();
    expect(
      find.descendant(of: list, matching: find.text('实例数据 0')),
      findsOneWidget,
    );
  });

  testWidgets(
    'native client starts disconnected and never guesses an installation',
    (t) async {
      final model = Manager();
      t.binding.platformDispatcher.localeTestValue = const Locale('zh', 'CN');
      addTearDown(t.binding.platformDispatcher.clearLocaleTestValue);
      await t.pumpWidget(Launcher(manager: model));
      await t.pumpAndSettle();
      expect(find.text('启动 ModAVD'), findsOneWidget);
      expect(find.byType(TextBox), findsNothing);
      await t.tap(find.text('高级连接'));
      await t.pumpAndSettle();
      expect(find.text('连接已运行的服务'), findsOneWidget);
      expect(find.byType(TextBox), findsOneWidget);
      expect(model.connected, false);
    },
  );
  testWidgets(
    'Explorer layout, selection and dark mode at 100 and 150 percent',
    (t) async {
      final m = _Fixture();
      addTearDown(() {
        t.view.resetPhysicalSize();
        t.view.resetDevicePixelRatio();
      });
      for (final dpr in [1.0, 1.5]) {
        t.view.devicePixelRatio = dpr;
        for (final width in [1144.0, 740.0, 1440.0]) {
          t.view.physicalSize = Size(width * dpr, 702 * dpr);
          await t.pumpWidget(Launcher(manager: m));
          await t.pumpAndSettle();
          expect(find.text('测试 1'), findsWidgets);
          await t.tap(find.text('测试 1').first);
          await t.pump(const Duration(milliseconds: 420));
          await t.pumpAndSettle();
          if (width >= 1000) expect(find.text('模拟器  #1'), findsOneWidget);
          m.uiPreferences.value = (
            theme: dpr > 1 ? 'dark' : 'light',
            languageChoice: 'zh-CN',
            language: 'zh-CN',
            systemLanguage: 'zh-CN',
          );
          await t.pumpAndSettle();
          expect(t.takeException(), isNull);
        }
      }
    },
  );

  testWidgets(
    'one-step layout switch preserves selection and bounds thumbnails to ready tiles',
    (t) async {
      final model = _TileFixture();
      final choices = <bool>[];
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      addTearDown(() {
        t.view.resetPhysicalSize();
        t.view.resetDevicePixelRatio();
      });
      t.view.devicePixelRatio = 1.0;
      t.view.physicalSize = const Size(1144, 702);
      await t.pumpWidget(Launcher(manager: model, onViewChanged: choices.add));
      await t.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('instance-detail-list')),
        findsOneWidget,
      );
      expect(model.requested, isEmpty);
      await t.tap(find.text('测试 0').first);
      await t.pump(const Duration(milliseconds: 420));
      Future<void> mode(String name) async {
        await t.tap(
          find.byKey(ValueKey(name == '平铺' ? 'view-tiles' : 'view-list')),
        );
        await t.pumpAndSettle();
      }

      await mode('平铺');
      // Isolate grid navigation from the platform's flyout focus/animation.
      final shell = t.state<ShellState>(find.byType(Shell));
      shell.redraw(() => shell.galleryInspector = true);
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('instance-tile-grid')), findsOneWidget);
      expect(find.text('模拟器  #0'), findsOneWidget);
      expect(find.text('开机后显示画面'), findsOneWidget);
      expect(find.text('当前实例不支持画面预览'), findsOneWidget);
      expect(find.text('读取画面失败'), findsOneWidget);
      expect(find.byKey(const ValueKey('gallery-picture-1')), findsOneWidget);
      expect(find.text('运行中'), findsWidgets);
      expect(find.text('已关机'), findsWidgets);
      expect(model.requested.toSet(), {1, 2});
      expect(model.requested.length, 2);
      model.updateRows();
      await t.pump(const Duration(milliseconds: 500));
      expect(model.requested.length, 2);
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await t.pump(const Duration(seconds: 20));
      expect(model.requested.length, 2);

      final grid = find.byKey(const ValueKey('instance-tile-grid'));
      await t.tap(find.descendant(of: grid, matching: find.text('测试 0')));
      await t.pump(const Duration(milliseconds: 420));
      await t.pumpAndSettle();
      await t.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await t.pumpAndSettle();
      expect(find.text('模拟器  #1'), findsOneWidget);

      await t.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
      await t.sendKeyEvent(LogicalKeyboardKey.f10);
      await t.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
      await t.pumpAndSettle();
      expect(
        find.descendant(of: find.byType(MenuFlyout), matching: find.text('管理')),
        findsOneWidget,
      );
      expect(find.text('关闭实例'), findsOneWidget);
      await t.sendKeyEvent(LogicalKeyboardKey.escape);
      await t.pumpAndSettle();
      final thirdTile = find.descendant(of: grid, matching: find.text('测试 2'));
      await t.ensureVisible(thirdTile);
      await t.pumpAndSettle();
      await t.tap(thirdTile.hitTestable(), buttons: kSecondaryMouseButton);
      await t.pumpAndSettle();
      expect(find.text('模拟器  #2'), findsOneWidget);
      expect(
        find.descendant(of: find.byType(MenuFlyout), matching: find.text('管理')),
        findsOneWidget,
      );
      await t.sendKeyEvent(LogicalKeyboardKey.escape);
      await t.pumpAndSettle();
      await t.tap(find.text('测试 1').first);
      await t.pump(const Duration(milliseconds: 420));

      model.instances[1].addAll({'running': false, 'status': 'offline'});
      model.updateRows();
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('gallery-picture-1')), findsNothing);
      expect(model.requested.length, 2);
      await mode('列表');
      expect(
        find.byKey(const ValueKey('instance-detail-list')),
        findsOneWidget,
      );
      expect(find.text('模拟器  #1'), findsOneWidget);
      expect(choices, [true, false]);
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      expect(t.takeException(), isNull);
    },
  );

  testWidgets('grid fits 150% narrow window and preserves empty/error states', (
    t,
  ) async {
    final model = _Fixture();
    addTearDown(() {
      t.view.resetPhysicalSize();
      t.view.resetDevicePixelRatio();
    });
    t.view.devicePixelRatio = 1.5;
    t.view.physicalSize = const Size(1110, 750);
    model.uiPreferences.value = (
      theme: 'dark',
      languageChoice: 'zh-CN',
      language: 'zh-CN',
      systemLanguage: 'zh-CN',
    );
    model.instances.last['status'] = 'create_failed';
    await t.pumpWidget(Launcher(manager: model, initialTiles: true));
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('instance-tile-grid')), findsOneWidget);
    await t.enterText(find.byType(TextBox).first, '没有这台');
    await t.pumpAndSettle();
    expect(find.text('找不到匹配的实例'), findsOneWidget);
    await t.tap(find.text('清除筛选'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextBox).first, '测试 3');
    await t.pumpAndSettle();
    expect(find.text('打开详情查看初始化日志'), findsOneWidget);
    expect(find.text('初始化失败'), findsOneWidget);
    expect(t.takeException(), isNull);
  });
}
