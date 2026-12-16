import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:modavd_fluent/domain/proxy_state.dart';
import 'package:modavd_fluent/features/instances/proxy_report.dart';
import 'package:modavd_fluent/l10n/generated/app_localizations.dart';
import 'package:modavd_fluent/l10n/generated/app_localizations_en.dart';

void main() {
  test('a system proxy or probe cannot prove an Android proxy is applied', () {
    for (final kind in [ProxyReportKind.suggestion, ProxyReportKind.probe]) {
      final result = ProxyReport(kind, {
        'applied': 'now',
        'enabled': true,
        'apps': ['app'],
        'notes': ['one', 'two'],
      });
      expect(result.status, isNull);
      expect(result.notes, ['one', 'two']);
    }
    final details = ProxyReport(ProxyReportKind.details, {
      'index': 3,
      'enabled': true,
      'apps': ['app'],
      'mark': {'tone': 'err', 'text': 'offline'},
    }, online: true);
    expect(details.status!.status, ProxyStatus.failed);
    expect(details.status!.detail, 'offline');
  });
  testWidgets(
    'readable host probe hides credentials and does not infer UDP support',
    (t) async {
      final report = ProxyReport(ProxyReportKind.probe, {
        'server': 'socks5://example:password@10.0.2.2:9000',
        'host_addr': '127.0.0.1:9000',
        'kind': 'socks5',
        'password': 'not-to-display',
        'notes': ['source', 'read only'],
      });
      final strings = AppLocalizationsEn();
      await t.pumpWidget(
        FluentApp(
          locale: const Locale('en'),
          localizationsDelegates: const [AppLocalizations.delegate],
          home: Builder(
            builder: (context) => Button(
              onPressed: () => showProxyReport(context, report),
              child: const Text('show'),
            ),
          ),
        ),
      );
      await t.tap(find.text('show'));
      await t.pumpAndSettle();
      final details = t
          .widgetList<SelectableText>(find.byType(SelectableText))
          .map((w) => w.data)
          .toList();
      expect(details, contains(strings.notChecked));
      expect(details, contains('127.0.0.1:9000'));
      expect(details.join(), isNot(contains('password')));
      expect(find.text(strings.proxyProbeScope), findsOneWidget);
      expect(find.text('read only'), findsOneWidget);
      expect(details.join(), isNot(contains('host_addr')));
      await t.tap(find.text(strings.taskTechnicalDetails));
      await t.pumpAndSettle();
      expect(report.technical, contains('host_addr'));
      expect(report.technical, isNot(contains('not-to-display')));
      expect(find.text(report.technical), findsOneWidget);
    },
  );
}
