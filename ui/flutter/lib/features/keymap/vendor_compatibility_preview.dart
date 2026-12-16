import 'dart:convert';

import 'package:fluent_ui/fluent_ui.dart';

import '../../domain/values.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../l10n/locale_policy.dart';
import '../../motion_overlays.dart';
import '../../presentation/manager_controls.dart';

enum PreviewSupport { compatible, unsupported, unknown }

String _text(Object? value) => value is String ? safe(value.trim()) : '';

final class CompatibilityDecision {
  CompatibilityDecision.read(Json row)
    : number = row['row'] is int && (row['row'] as int) > 0 ? row['row'] : null,
      kind = _text(row['kind']),
      reason = _text(row['reason']),
      keys = List.unmodifiable({
        for (final key in [
          row['key'],
          row['secondKey'],
          if (row['keys'] case final List directions) ...directions,
        ])
          if (_text(key).isNotEmpty) _text(key),
      }),
      support = switch (row['supported']) {
        true => PreviewSupport.compatible,
        false => PreviewSupport.unsupported,
        _ => PreviewSupport.unknown,
      };
  final int? number;
  final String kind, reason;
  final List<String> keys;
  final PreviewSupport support;
}

/// This is the server's shared action-set check, not a target emulator's
/// capability verdict and never proof a mapping has been written.
final class VendorCompatibilityPreview {
  VendorCompatibilityPreview.read(Json response)
    : _response = Map.unmodifiable(response),
      source = _text(response['source']),
      family = _text(response['family']),
      version = switch (response['sourceVersion']) {
        final String value => _text(value),
        final num value => val(value),
        _ => '',
      },
      partial = response['partial'] == true,
      decisions = List.unmodifiable(
        rows(response['rows']).map(CompatibilityDecision.read),
      );
  final Json _response;
  final String source, family, version;
  final bool partial;
  final List<CompatibilityDecision> decisions;
  int count(PreviewSupport state) =>
      decisions.where((v) => v.support == state).length;
  String get technical =>
      safe(const JsonEncoder.withIndent('  ').convert(_response));
}

String _sourceName(AppLocalizations strings, String label) =>
    switch (label.toLowerCase()) {
      'ldplayer' => strings.ldPlayer,
      'mumu' => 'MuMu',
      _ => label,
    };

Future<void> showVendorCompatibilityPreview(
  BuildContext context,
  VendorCompatibilityPreview preview,
) {
  var technical = false;
  return showManagerDialog<void>(
    context: context,
    builder: (dialog) => StatefulBuilder(
      builder: (context, redraw) {
        final strings = context.strings;
        final source = _sourceName(strings, preview.source);
        final format = [
          _sourceName(strings, preview.family),
          preview.version,
        ].where((p) => p.isNotEmpty).join(' · ');
        return ContentDialog(
          constraints: const BoxConstraints(maxWidth: 680),
          title: Semantics(
            header: true,
            child: Text(
              technical ? strings.taskTechnicalDetails : strings.genericPreview,
            ),
          ),
          content: SizedBox(
            width: double.infinity,
            height: 415,
            child: technical
                ? ListView(
                    key: const ValueKey('vendor-technical'),
                    children: [
                      SelectableText(
                        preview.technical,
                        key: const ValueKey('vendor-raw'),
                      ),
                    ],
                  )
                : ListView.builder(
                    key: const ValueKey('vendor-compatibility'),
                    itemCount: 1 + preview.decisions.length,
                    itemBuilder: (context, index) {
                      if (index == 0) {
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(strings.genericPreviewScope),
                            if (source.isNotEmpty) ...[
                              gap8,
                              Text('${strings.source}: $source'),
                            ],
                            if (format.isNotEmpty) ...[
                              gap8,
                              Text('${strings.fileFormat}: $format'),
                            ],
                            gap12,
                            Text(
                              strings.previewActionCounts(
                                preview.count(PreviewSupport.compatible),
                                preview.count(PreviewSupport.unsupported),
                                preview.count(PreviewSupport.unknown),
                              ),
                            ),
                            if (preview.partial) ...[
                              gap8,
                              muted(strings.previewCandidatePartial),
                            ],
                            if (preview.decisions.isEmpty) ...[
                              gap12,
                              muted(strings.previewNoActions),
                            ],
                            gap12,
                          ],
                        );
                      }
                      final row = preview.decisions[index - 1];
                      final status = switch (row.support) {
                        PreviewSupport.compatible => strings.previewCompatible,
                        PreviewSupport.unsupported => strings.unsupported,
                        PreviewSupport.unknown => strings.notChecked,
                      };
                      final heading = [
                        if (row.number != null) '#${row.number}',
                        if (row.keys.isNotEmpty) row.keys.join(' · '),
                        if (row.kind.isNotEmpty) row.kind,
                      ].join('  ');
                      final reason = switch (row.reason) {
                        'runtime_capability_required' =>
                          strings.previewNeedsRuntime,
                        _ => row.reason,
                      };
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: surface(
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (heading.isNotEmpty) Text(heading),
                              muted(status),
                              if (reason.isNotEmpty) Text(reason),
                            ],
                          ),
                          pad: 12,
                        ),
                      );
                    },
                  ),
          ),
          actions: [
            Button(
              onPressed: () => redraw(() => technical = !technical),
              child: Text(
                technical ? strings.back : strings.taskTechnicalDetails,
              ),
            ),
            button(strings.close, () => Navigator.pop(dialog), primary: true),
          ],
        );
      },
    ),
  );
}
