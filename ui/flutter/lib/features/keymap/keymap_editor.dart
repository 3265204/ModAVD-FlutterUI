import 'dart:convert';
import 'package:fluent_ui/fluent_ui.dart';
import '../../domain/manager_problem.dart';
import '../../domain/values.dart';
import '../../l10n/locale_policy.dart';
import '../../presentation/manager_controls.dart';
import '../../presentation/manager_text.dart';

/// Never persist a draft until the user explicitly saves or exports it.
final class KeymapDraft {
  KeymapDraft(Json source)
    : revision = source['revision'],
      initial = const JsonEncoder.withIndent('  ').convert(source);
  final Object? revision;
  final String initial;
  late String text = initial;
  bool writing = false;
  bool get dirty => text != initial;
}

class KeymapEditor extends StatefulWidget {
  const KeymapEditor({
    super.key,
    required this.draft,
    required this.exportOnly,
    required this.onSave,
    required this.onExport,
    required this.finish,
  });
  final KeymapDraft draft;
  final bool exportOnly;
  final Future<bool> Function(Json) onSave, onExport;
  final ValueChanged<Json?> finish;

  @override
  State<KeymapEditor> createState() => _KeymapEditorState();
}

class _KeymapEditorState extends State<KeymapEditor> {
  late final _text = TextEditingController(text: widget.draft.text);
  bool conflict = false;
  Object? error;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> submit(bool export) async {
    final draft = widget.draft;
    if (draft.writing || (!export && conflict)) return;
    final strings = context.strings;
    final Object? decoded;
    try {
      decoded = jsonDecode(_text.text);
    } on FormatException {
      setState(() => error = Problem(strings.invalidJson));
      return;
    }
    if (decoded is! Json || decoded['revision'] != draft.revision) {
      setState(() => error = Problem(strings.retainRevision));
      return;
    }
    setState(() {
      draft.writing = true;
      error = null;
    });
    bool saved = false;
    try {
      saved = await (export
          ? widget.onExport(decoded)
          : widget.onSave(decoded));
    } catch (failure) {
      if (!mounted) return;
      if (!export && failure is Problem && failure.status == 409) {
        conflict = true;
      } else {
        error = failure;
      }
    } finally {
      draft.writing = false;
      if (mounted) setState(() {});
    }
    if (saved && mounted) widget.finish({'exported': export});
  }

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    final busy = widget.draft.writing;
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            widget.exportOnly ? strings.saveDraft : strings.editMapping,
            style: FluentTheme.of(context).typography.subtitle,
          ),
          const SizedBox(height: 8),
          Text(
            widget.exportOnly
                ? strings.exportDraftHint
                : strings.editMappingHint,
          ),
          const SizedBox(height: 12),
          Expanded(
            child: FocusAccentFrame(
              expand: true,
              child: TextBox(
                key: const ValueKey('keymap-document'),
                controller: _text,
                readOnly: busy,
                maxLines: null,
                minLines: null,
                expands: true,
                highlightColor: Colors.transparent,
                onChanged: (text) => widget.draft.text = text,
              ),
            ),
          ),
          const SizedBox(height: 12),
          if (conflict || error != null)
            InfoBar(
              severity: InfoBarSeverity.warning,
              title: Text(
                error == null
                    ? strings.mappingConflict
                    : strings.errorText(error!),
              ),
            ),
          const SizedBox(height: 8),
          Wrap(
            alignment: WrapAlignment.end,
            spacing: 8,
            runSpacing: 8,
            children: [
              Button(
                onPressed: busy ? null : () => widget.finish(null),
                child: Text(strings.cancel),
              ),
              if (!widget.exportOnly && !conflict)
                FilledButton(
                  onPressed: busy ? null : () => submit(false),
                  child: Text(strings.save),
                ),
              if (widget.exportOnly || conflict)
                FilledButton(
                  onPressed: busy ? null : () => submit(true),
                  child: Text(strings.saveAs),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
