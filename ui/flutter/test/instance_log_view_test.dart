import 'dart:async';

import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:modavd_fluent/backend.dart';
import 'package:modavd_fluent/brand.dart';
import 'package:modavd_fluent/domain/log_buffer.dart';
import 'package:modavd_fluent/features/instances/log_viewer.dart';
import 'package:modavd_fluent/l10n/generated/app_localizations.dart';
import 'package:modavd_fluent/main.dart';
import 'package:modavd_fluent/model.dart';
import 'package:modavd_fluent/presentation/manager_combo_box.dart';
import 'package:modavd_fluent/presentation/manager_typography.dart';
import 'package:modavd_fluent/presentation/navigation.dart';

const _emulator =
    'INFO    | Starting engine\r\n'
    'WARNING | Slow startup\r\n'
    'ERROR   | Renderer unavailable\r\n'
    '    at com.example.Renderer.init(Renderer.java:30)\r\n'
    'A message about ERROR with no severity prefix\r\n'
    'FATAL   | Boot failed\r\n'
    'Proxy bearer example-for-redaction\r\n';

Widget _host(String text, {bool dark = false}) => FluentApp(
  theme: ModAvdBrand.theme(dark: dark),
  locale: const Locale('en'),
  localizationsDelegates: const [AppLocalizations.delegate],
  supportedLocales: AppLocalizations.supportedLocales,
  home: ScaffoldPage(
    content: Center(
      child: SizedBox(
        width: 650,
        height: 390,
        child: InstanceLogView(kind: LogKind.emulator, text: text),
      ),
    ),
  ),
);

class _LogApi extends Backend {
  _LogApi()
    : super.forLoopback(
        Session.parse(r'D:\log-fixture', {
          'root': r'D:\log-fixture',
          'pid': 1,
          'port': 1,
          'url': 'http://127.0.0.1:1/',
          'token': 'a' * 64,
        }),
        () async => true,
      );

  final reads = <String>[];
  final lineCounts = <String>[];
  String crashLog = '';
  Completer<String>? pendingCrash;

  @override
  Future<Json> get(String route, [Json? query]) async {
    return route == '/diag/recent-instances'
        ? {
            'instances': [3],
          }
        : {};
  }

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
    if (method != 'GET' || route != '/instances/3/log' || !plain) {
      throw StateError('Unexpected log request: $method $route $query');
    }
    final kind = query!['kind'] as String;
    reads.add(kind);
    lineCounts.add(query['lines'] as String);
    if (kind == 'crash') return pendingCrash?.future ?? crashLog;
    return kind == 'emulator'
        ? _emulator
        : '10-28 11:00:04.331  1001  1002 W LogTag: fixture logcat';
  }
}

class _LogManager extends Manager {
  _LogManager(this.api) {
    live = true;
    instances = [
      {'index': 3, 'name': 'Log fixture', 'status': 'offline'},
    ];
    uiPreferences.value = (
      theme: 'light',
      languageChoice: 'en',
      language: 'en',
      systemLanguage: 'en',
    );
  }

  @override
  final _LogApi api;
  @override
  bool get connected => true;
}

void main() {
  testWidgets(
    'existing instance and diagnostics commands open the shared viewer',
    (t) async {
      final api = _LogApi();
      final manager = _LogManager(api);
      addTearDown(api.close);
      addTearDown(manager.dispose);
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = const Size(1144, 702);
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      await t.pumpWidget(Launcher(manager: manager));
      await t.pumpAndSettle();
      final shell = t.state<ShellState>(find.byType(Shell));

      shell.openInstance(3);
      await t.pumpAndSettle();
      shell.redraw(() => shell.detailTab = DeviceTab.logs);
      await t.pumpAndSettle();
      expect(api.reads, isEmpty);
      expect(find.text('Android crash log'), findsNothing);
      for (final (index, kind) in [LogKind.emulator, LogKind.logcat].indexed) {
        await t.tap(find.text('View').at(index));
        await t.pumpAndSettle();
        expect(
          t.widget<InstanceLogView>(find.byType(InstanceLogView)).kind,
          kind,
        );
        expect(
          find
              .text(kind == LogKind.emulator ? 'Emulator log' : 'Android log')
              .last,
          findsOneWidget,
        );
        await t.tap(find.text('Close'));
        await t.pumpAndSettle();
      }
      expect(api.reads, ['emulator', 'logcat']);
      expect(api.lineCounts, ['300', '300']);

      shell.go(4);
      await t.pumpAndSettle();
      unawaited(shell.recentDiagnostics());
      await t.pumpAndSettle();
      expect(find.text('Recent instance logs'), findsOneWidget);
      expect(api.reads, ['emulator', 'logcat']);
      await t.tap(find.widgetWithText(Button, 'View'));
      await t.pumpAndSettle();
      expect(api.reads, ['emulator', 'logcat', 'emulator']);
      expect(find.byType(InstanceLogView), findsOneWidget);
      await t.tap(find.text('Close'));
      await t.pumpAndSettle();
    },
  );

  testWidgets('live logcat reads recent Android and crash logs on demand', (
    t,
  ) async {
    final api = _LogApi();
    final manager = _LogManager(api);
    manager.info['root'] = {'live_logcat_supported': true};
    manager.instances.single.addAll({
      'status': 'online',
      'running': true,
      'booted': true,
    });
    addTearDown(api.close);
    addTearDown(manager.dispose);
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(840, 530);
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    await t.pumpWidget(Launcher(manager: manager));
    await t.pumpAndSettle();
    final shell = t.state<ShellState>(find.byType(Shell));
    shell.openInstance(3);
    await t.pumpAndSettle();
    shell.redraw(() => shell.detailTab = DeviceTab.logs);
    await t.pumpAndSettle();
    expect(find.text('Android crash log'), findsOneWidget);
    expect(find.textContaining('crash buffer and Unity CRASH'), findsOneWidget);
    expect(api.reads, isEmpty);

    Future<void> view(int index, LogKind kind) async {
      final button = find.text('View').at(index);
      await t.ensureVisible(button);
      await t.pumpAndSettle();
      await t.tap(button);
      await t.pumpAndSettle();
      expect(
        t.widget<InstanceLogView>(find.byType(InstanceLogView)).kind,
        kind,
      );
    }

    Future<void> close() async {
      await t.tap(find.text('Close'));
      await t.pumpAndSettle();
    }

    await view(0, LogKind.emulator);
    await close();
    await view(1, LogKind.logcat);
    await close();
    await view(2, LogKind.crash);
    expect(find.textContaining('No recent crash reports'), findsOneWidget);
    await close();
    api.crashLog = '10-28 11:00:04.331  1001  1002 E CRASH: signal 11';
    await view(2, LogKind.crash);
    expect(find.textContaining('No recent crash reports'), findsNothing);
    expect(
      t
          .widget<SelectableText>(find.byType(SelectableText))
          .textSpan!
          .toPlainText(),
      api.crashLog,
    );
    await close();
    expect(api.reads, ['emulator', 'logcat', 'crash', 'crash']);
    expect(api.lineCounts, ['300', '2000', '2000', '2000']);
    final pending = api.pendingCrash = Completer<String>();
    await t.tap(find.text('View').at(2));
    await t.pump();
    expect(api.reads.length, 5);
    shell.go(4);
    pending.complete(api.crashLog);
    await t.pumpAndSettle();
    expect(find.byType(InstanceLogView), findsNothing);
  });

  test(
    'emulator lines retain raw shape and attach only stack continuations',
    () {
      final log = LogBuffer(_emulator, LogKind.emulator);
      expect(log.lines.map((l) => l.text).join(), _emulator);
      expect(log.lines.map((l) => l.level), [
        LogLevel.info,
        LogLevel.warning,
        LogLevel.error,
        null,
        null,
        LogLevel.fatal,
        null,
      ]);
      final errors = log.visible(LogLevel.error).toList();
      expect(errors, hasLength(2));
      expect(errors.last.level, isNull);
      expect(errors.last.text, startsWith('    at '));
      expect(errors.last.recordLevel, LogLevel.error);
    },
  );

  test('Android threadtime and legacy lines require a real prefix', () {
    const text =
        '--------- beginning of main\n'
        '10-28 11:00:00.023  1010  1040 D WindowManager: debug\n'
        '10-28 11:00:00 I Tag: legacy\n'
        '10-28 11:00:01.128  1111  2111 A libc: fatal\n'
        '10-28 11:00:02.129  1111  2111 W ActivityManager: warn\n'
        'this is an ERROR inside a neutral line\n'
        '1111 2111 W partial line has no timestamp\n'
        '10-28 11:00:03 I partial line has no tag delimiter\n';
    final log = LogBuffer(text, LogKind.logcat);
    expect(LogBuffer(text, LogKind.crash).lines, log.lines);
    expect(log.lines.map((l) => l.text).join(), text);
    expect(log.lines.map((l) => l.level), [
      null,
      LogLevel.debug,
      LogLevel.info,
      LogLevel.fatal,
      LogLevel.warning,
      null,
      null,
      null,
    ]);
  });

  for (final dark in [false, true]) {
    testWidgets('themed log severity accents with verbatim lines: dark=$dark', (
      t,
    ) async {
      await t.pumpWidget(_host(_emulator, dark: dark));
      await t.pumpAndSettle();
      final log = t.widget<SelectableText>(find.byType(SelectableText));
      final spans = log.textSpan!.children!.cast<TextSpan>();
      expect(log.style!.fontFamily, ManagerTypography.mono);
      expect(
        spans.first.style!.color,
        dark ? const Color(0xff88d4ce) : const Color(0xff125d64),
      );
      expect(spans[1].style!.color, isNot(spans[2].style!.color));
      expect(spans[3].style, isNull);
      expect(spans[4].style, isNull);
      expect(
        log.textSpan!.toPlainText(),
        _emulator.replaceFirst('bearer example-for-redaction', '[***]'),
      );
    });
  }

  testWidgets(
    'keyboard filter sticks on refresh; copying keeps the whole safe log',
    (t) async {
      String? copied;
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = call.arguments['text'] as String;
        }
        return null;
      });
      addTearDown(
        () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
      );

      await t.pumpWidget(_host(_emulator));
      await t.pumpAndSettle();
      final picker = find.byType(ManagerComboBox<String>);
      await t.sendKeyEvent(LogicalKeyboardKey.tab);
      await t.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await t.pumpAndSettle();
      await t.sendKeyEvent(LogicalKeyboardKey.end);
      await t.sendKeyEvent(LogicalKeyboardKey.arrowUp);
      await t.sendKeyEvent(LogicalKeyboardKey.enter);
      await t.pumpAndSettle();

      expect(t.widget<ManagerComboBox<String>>(picker).value, 'error');
      String visible() => t
          .widget<SelectableText>(find.byType(SelectableText))
          .textSpan!
          .toPlainText();
      expect(
        visible(),
        'ERROR   | Renderer unavailable\r\n'
        '    at com.example.Renderer.init(Renderer.java:30)\r\n',
      );
      await t.tap(find.text('Copy full log'));
      expect(
        copied,
        _emulator.replaceFirst('bearer example-for-redaction', '[***]'),
      );

      await t.pumpWidget(_host('INFO | Engine recovered\n'));
      await t.pumpAndSettle();
      expect(t.widget<ManagerComboBox<String>>(picker).value, 'error');
      expect(find.text('No lines match this severity.'), findsOneWidget);

      await t.pumpWidget(
        _host('INFO | Engine recovered\nERROR | Connection closed\n'),
      );
      await t.pumpAndSettle();
      expect(visible(), 'ERROR | Connection closed\n');

      await t.pumpWidget(_host(''));
      await t.pumpAndSettle();
      expect(find.text('The log is empty.'), findsOneWidget);
    },
  );
}
