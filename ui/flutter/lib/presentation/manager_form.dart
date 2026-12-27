import 'package:fluent_ui/fluent_ui.dart';

import '../brand.dart';
import '../domain/values.dart';
import '../l10n/generated/app_localizations.dart';
import '../l10n/locale_policy.dart';
import '../motion_overlays.dart';
import '../motion_presence.dart';
import '../pane_motion.dart';
import '../performance.dart';
import '../shortcut.dart';
import 'editor_frame.dart';
import 'manager_controls.dart';
import 'manager_text.dart';

class Field {
  final String name, title, hint;
  final dynamic initial;
  final Map<String, String>? choices;
  final int lines;
  final bool Function(Map<String, String>)? visibleWhen;
  final bool number, required, wide, secret, shortcut;
  const Field(
    this.name,
    this.title, {
    this.initial = '',
    this.hint = '',
    this.choices,
    this.number = false,
    this.lines = 1,
    this.required = false,
    this.wide = false,
    this.secret = false,
    this.shortcut = false,
    this.visibleWhen,
  });
}

/// Session-owned fields survive an editor rebuild. The presenter disposes this
/// draft after the dialog has left the tree, not when an async save starts.
final class ManagerForm {
  ManagerForm(
    this.heading,
    this.fields, {
    this.hint = '',
    this.ok,
    this.changes = false,
    this.validate,
    this.wide = false,
    this.performance,
    this.performanceChanges,
    this.inline = false,
    this.beforeFinish,
    this.feedback,
    required this.disclosureDuration,
  }) : assert(!inline || feedback != null),
       editors = {
         for (final f in fields)
           f.name: TextEditingController(text: val(f.initial)),
       };

  final String heading, hint;
  final String? ok;
  final List<Field> fields;
  final bool changes, wide, inline;
  final String? Function(Json)? validate;
  final PerformancePicker Function(StateSetter update)? performance;
  final Json Function()? performanceChanges;
  final Future<bool> Function(Json)? beforeFinish;
  final Widget Function()? feedback;
  final Duration Function() disclosureDuration;
  final Map<String, TextEditingController> editors;
  bool _advanced = false, _submitting = false;
  String _badInput = '';

  bool get submitting => _submitting;
  bool get dirty =>
      fields.any(
        (field) =>
            editors[field.name]!.text.trim() != val(field.initial).trim(),
      ) ||
      (performanceChanges?.call().isNotEmpty ?? false);

  List<Field> get visible {
    final selection = {for (final e in editors.entries) e.key: e.value.text};
    return fields.where((f) => f.visibleWhen?.call(selection) ?? true).toList();
  }

  /// Re-evaluate visibility at submit, not from the last painted frame.
  ({Json values, String? error}) collect(AppLocalizations strings) {
    final values = <String, dynamic>{...?performanceChanges?.call()};
    for (final f in visible) {
      final text = editors[f.name]!.text.trim();
      if (f.required && text.isEmpty) {
        return (
          values: <String, dynamic>{},
          error: strings.fieldRequired(f.title),
        );
      }
      if (changes && text == val(f.initial).trim()) continue;
      if (f.number && text.isNotEmpty && int.tryParse(text) == null) {
        return (
          values: <String, dynamic>{},
          error: strings.fieldInteger(f.title),
        );
      }
      if (text.isEmpty && (f.number || !changes)) continue;
      values[f.name] = f.number
          ? int.parse(text)
          : f.initial is bool
          ? text == 'true'
          : text;
    }
    return (values: values, error: validate?.call(values));
  }

  void dispose() {
    for (final editor in editors.values) {
      editor.dispose();
    }
  }

  Widget build(
    BuildContext context,
    ValueChanged<Json?> finish,
  ) => StatefulBuilder(
    builder: (dialog, update) {
      final strings = dialog.strings;
      final bad = dialog.tokens.criticalInk;
      final present = visible;
      final picker = performance?.call(update);

      Future<void> submit() async {
        if (_submitting) return;
        final (:values, :error) = collect(strings);
        if (error != null) {
          update(() => _badInput = error);
          return;
        }
        final save = beforeFinish;
        if (save != null && values.isNotEmpty) {
          update(() {
            _submitting = true;
            _badInput = '';
          });
          try {
            if (!await save(values) || !dialog.mounted) return;
          } catch (e) {
            if (dialog.mounted) update(() => _badInput = strings.errorText(e));
            return;
          } finally {
            if (dialog.mounted) update(() => _submitting = false);
          }
        }
        finish(values);
      }

      final contents = SingleChildScrollView(
        primary: false,
        child: LayoutBuilder(
          builder: (_, bounds) {
            Widget input(Field f, [double? availableWidth]) {
              final ed = editors[f.name]!;
              final max = availableWidth ?? bounds.maxWidth;
              final width = wide && !f.wide && max > 430 ? (max - 14) / 2 : max;
              return SizedBox(
                width: width,
                key: ValueKey(f.name),
                child: InfoLabel(
                  label: f.title,
                  child: f.shortcut
                      ? ShortcutRecorder(
                          value: ed.text,
                          clearable: true,
                          onChanged: (key) => update(() {
                            ed.text = key;
                            _badInput = '';
                          }),
                        )
                      : f.choices == null
                      ? FocusAccentFrame(
                          child: TextBox(
                            controller: ed,
                            placeholder: f.hint,
                            maxLines: f.lines,
                            minLines: f.lines,
                            obscureText: f.secret,
                            highlightColor: Colors.transparent,
                            onChanged:
                                fields.any((field) => field.visibleWhen != null)
                                ? (_) => update(() => _badInput = '')
                                : null,
                          ),
                        )
                      : choice(
                          f.choices!,
                          ed.text,
                          (v) => update(() {
                            ed.text = v;
                            _badInput = '';
                          }),
                          width: width,
                        ),
                ),
              );
            }

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (hint.isNotEmpty) ...[
                  Text(
                    hint,
                    style: TextStyle(
                      color: FluentTheme.of(
                        context,
                      ).resources.textFillColorSecondary,
                      fontSize: 12,
                      height: 1.5,
                    ),
                  ),
                  gap12,
                ],
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: present
                      .where((f) => performance == null || f.name == 'title')
                      .map(input)
                      .toList(),
                ),
                if (picker != null) ...[
                  gap12,
                  picker,
                  gap12,
                  Semantics(
                    expanded: _advanced,
                    child: ManagerExpander(
                      expanded: _advanced,
                      header: Text(
                        picker.hasAdvancedSettings
                            ? strings.advancedCpuSettings
                            : strings.advanced,
                      ),
                      animationDuration: disclosureDuration(),
                      animationCurve: MotionSpec.unfold,
                      onStateChanged: (value) =>
                          update(() => _advanced = value),
                      content: ExcludeSemantics(
                        excluding: !_advanced,
                        child: LayoutBuilder(
                          builder: (_, inner) => Wrap(
                            spacing: 12,
                            runSpacing: 12,
                            children: [
                              if (_advanced && picker.hasAdvancedSettings)
                                SizedBox(
                                  width: inner.maxWidth,
                                  child: picker.advancedSettings,
                                ),
                              for (final field in present)
                                if (field.name != 'title')
                                  input(field, inner.maxWidth),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
                MotionPresence(
                  child: _badInput.isEmpty
                      ? null
                      : Padding(
                          padding: const EdgeInsets.only(top: 12),
                          child: Text(_badInput, style: TextStyle(color: bad)),
                        ),
                ),
              ],
            );
          },
        ),
      );
      // Form contents are shared by compact dialogs and full-page editors.
      final actions = <Widget>[
        Button(
          onPressed: submitting ? null : () => finish(null),
          child: Text(strings.cancel),
        ),
        FilledButton(
          onPressed: submitting ? null : submit,
          child: Text(ok ?? strings.save),
        ),
      ];
      if (inline) {
        // A floating notice at the lower right would intercept Save.
        final footer = Wrap(
          alignment: WrapAlignment.end,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 12,
          runSpacing: 8,
          children: [
            feedback!(),
            Wrap(spacing: 8, runSpacing: 5, children: actions),
          ],
        );
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            performance != null ? boundedSettingsContent(contents) : contents,
            gap12,
            if (performance == null)
              footer
            else
              boundedSettingsContent(
                DecoratedBox(
                  decoration: BoxDecoration(
                    border: Border(
                      top: BorderSide(color: surfaceBorder(dialog)),
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: footer,
                  ),
                ),
              ),
          ],
        );
      }
      return performance != null
          ? EditorFrame(heading, contents, actions)
          : ManagerDialog(
              constraints: BoxConstraints(maxWidth: wide ? 690 : 500),
              title: Text(heading),
              content: contents,
              actions: actions,
            );
    },
  );
}
