import 'dart:convert';

import 'package:fluent_ui/fluent_ui.dart';

import '../../presentation/manager_typography.dart';

import '../../domain/proxy_state.dart';
import '../../domain/values.dart';
import '../../l10n/locale_policy.dart';
import '../../motion_overlays.dart';
import '../../presentation/manager_controls.dart';
import '../../presentation/manager_text.dart';

enum ProxyReportKind { suggestion, probe, details }

String _text(Object? value) => value is String
    ? safe(value.trim()).replaceAll(RegExp(r'[^/\s@"]+:[^/\s@"]+@'), '***@')
    : '';

Object? _technical(Object? value) => switch (value) {
  final Json row => {
    for (final field in row.entries)
      field.key:
          const {
            'token',
            'password',
            'authorization',
            'cookie',
            'secret',
          }.contains(field.key.toLowerCase())
          ? '***'
          : _technical(field.value),
  },
  final List list => list.map(_technical).toList(),
  final String text => _text(text),
  _ => value,
};
List<String> _lines(Object? raw) => raw is List
    ? raw
          .whereType<String>()
          .map(_text)
          .where((line) => line.isNotEmpty)
          .toList(growable: false)
    : [if (_text(raw).isNotEmpty) _text(raw)];

/// A host probe says nothing about live routing on an Android instance.
class ProxyReport {
  ProxyReport(this.kind, Json data, {bool online = false, Json? marks})
    : _raw = data,
      server = _text(data['server']),
      address = _text(data['host_addr']),
      protocol = _text(data['kind']),
      notes = _lines(data['notes']),
      applications = _lines(data['apps']),
      dns = _lines(data['dns']),
      udp = _text(data['udp']),
      udpError = _text(data['udp_error']),
      status = kind == ProxyReportKind.details
          ? ProxyState.read(data, online: online, event: marks)
          : null;
  final Json _raw;
  String get technical =>
      const JsonEncoder.withIndent('  ').convert(_technical(_raw));
  final ProxyReportKind kind;
  final String server, address, protocol, udp, udpError;
  final List<String> notes, applications, dns;
  final ProxyState? status;
}

Future<void> showProxyReport(BuildContext context, ProxyReport report) {
  var details = false;
  return showManagerDialog<void>(
    context: context,
    builder: (dialog) => StatefulBuilder(
      builder: (context, redraw) {
        final strings = dialog.strings;
        final title = switch (report.kind) {
          ProxyReportKind.suggestion => strings.systemProxySuggestion,
          ProxyReportKind.probe => strings.proxyTest,
          ProxyReportKind.details => strings.proxyDetails,
        };
        final status = report.status;
        final rows = [
          if (status != null)
            (strings.state, strings.proxyStatus(status.status)),
          (
            strings.proxyServer,
            report.server.isEmpty ? strings.unknown : report.server,
          ),
          if (report.address.isNotEmpty)
            (strings.proxyHostAddress, report.address),
          if (report.protocol.isNotEmpty)
            (strings.proxyProtocol, report.protocol),
          if (report.kind == ProxyReportKind.probe)
            (
              'UDP',
              [
                switch (report.udp) {
                  '' => strings.notChecked,
                  'unsupported' => strings.unsupported,
                  _ => report.udp,
                },
                if (report.udpError.isNotEmpty) report.udpError,
              ].join(' · '),
            ),
          if (report.dns.isNotEmpty) ('DNS', report.dns.join('\n')),
          if (status != null)
            (
              strings.selectedApps(report.applications.length, '').trim(),
              report.applications.join('\n'),
            ),
        ];
        return ContentDialog(
          constraints: const BoxConstraints(maxWidth: 540),
          title: Text(title),
          content: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (status != null && status.detail.isNotEmpty) ...[
                  InfoBar(
                    title: Text(status.detail),
                    severity: status.needsAttention
                        ? InfoBarSeverity.warning
                        : InfoBarSeverity.info,
                  ),
                  gap12,
                ],
                for (final (label, body) in rows) ...[
                  muted(label),
                  if (body.isNotEmpty) SelectableText(body),
                  gap12,
                ],
                for (final note in report.notes) Text(note),
                if (report.kind == ProxyReportKind.probe)
                  muted(strings.proxyProbeScope),
                gap12,
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Semantics(
                    expanded: details,
                    child: Button(
                      onPressed: () => redraw(() => details = !details),
                      child: Text(strings.taskTechnicalDetails),
                    ),
                  ),
                ),
                if (details) ...[
                  gap8,
                  SelectableText(
                    report.technical,
                    style: ManagerTypography.technical,
                  ),
                ],
              ],
            ),
          ),
          actions: [
            button(strings.close, () => Navigator.pop(dialog), primary: true),
          ],
        );
      },
    ),
  );
}
