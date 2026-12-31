import 'dart:async';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/widgets.dart';

import '../../../backend.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../state/classic_format.dart';
import '../state/classic_tokens.dart';
import 'classic_pane_parts.dart';

/// Export/import `.modavd` instance archive dialog (`instance-archive.js`).
Future<void> showClassicInstanceArchiveDialog(
  BuildContext context,
  ClassicPaneServices svc, {
  int? instanceIndex,
}) async {
  if (!svc.store.instanceArchiveOffered) return;
  if (instanceIndex != null) {
    final inst = svc.store.instanceByIndex(instanceIndex);
    if (inst == null ||
        inst['engine'] != 'next' ||
        inst['status'] != 'offline' ||
        val(inst['busy']).isNotEmpty) {
      return;
    }
  }
  final tokens = ClassicTokensScope.of(context);
  await showClassicDialog<void>(
    context: context,
    tokens: tokens,
    builder: (_) =>
        _ClassicArchiveDialog(svc: svc, instanceIndex: instanceIndex),
  );
}

class _ClassicArchiveDialog extends StatefulWidget {
  const _ClassicArchiveDialog({required this.svc, this.instanceIndex});
  final ClassicPaneServices svc;
  final int? instanceIndex;

  @override
  State<_ClassicArchiveDialog> createState() => _ClassicArchiveDialogState();
}

class _ClassicArchiveDialogState extends State<_ClassicArchiveDialog> {
  final TextEditingController _pathCtrl = TextEditingController();
  final TextEditingController _titleCtrl = TextEditingController();
  bool _picking = false;
  bool _busy = false;
  Object? _error;

  bool get _exporting => widget.instanceIndex != null;
  bool get _isEn =>
      AppLocalizations.of(context).localeName.startsWith('en');

  @override
  void dispose() {
    _pathCtrl.dispose();
    _titleCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickFile() async {
    if (_picking || _busy) return;
    setState(() {
      _picking = true;
      _error = null;
    });
    try {
      const group = XTypeGroup(
        label: 'ModAVD Archive',
        extensions: ['modavd'],
      );
      if (_exporting) {
        final inst = widget.svc.store.instanceByIndex(widget.instanceIndex!);
        final base = inst != null
            ? ClassicFormat.label(inst)
            : ClassicFormat.defaultName(widget.instanceIndex!);
        final cleaned = base.replaceAll(RegExp(r'[<>:"/\\|?*\x00-\x1f]'), '_');
        final loc = await getSaveLocation(
          acceptedTypeGroups: const [group],
          suggestedName: '$cleaned.modavd',
        );
        if (loc != null && mounted) {
          _pathCtrl.text = loc.path;
        }
      } else {
        final file = await openFile(acceptedTypeGroups: const [group]);
        if (file != null && mounted) {
          _pathCtrl.text = file.path;
        }
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _error = Problem(
            _isEn
                ? 'Cannot open file picker. You can paste the local file path directly.'
                : '无法打开文件选择器，可以直接粘贴本机路径。',
          );
        });
      }
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  Future<void> _submit() async {
    if (_busy || _picking) return;
    var raw = _pathCtrl.text.trim();
    if (raw.length >= 2 && raw.startsWith('"') && raw.endsWith('"')) {
      raw = raw.substring(1, raw.length - 1);
    }
    if (!raw.toLowerCase().endsWith('.modavd')) {
      setState(() {
        _error = Problem(
          _isEn
              ? 'Enter the full path to a local .modavd file.'
              : '请选择本机 .modavd 文件的完整路径',
        );
      });
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    Object? err;
    await widget.svc.actions.archiveInstance(
      context,
      widget.instanceIndex,
      raw,
      title: _exporting ? null : _titleCtrl.text.trim(),
      onError: (e) => err = e,
    );
    if (!mounted) return;
    if (err != null) {
      setState(() {
        _busy = false;
        _error = err;
      });
    } else {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = ClassicTokensScope.of(context);
    final inst = widget.instanceIndex != null
        ? widget.svc.store.instanceByIndex(widget.instanceIndex!)
        : null;
    final title = _exporting
        ? l10n.clArchiveTitleExport(
            ClassicFormat.quoted(l10n, inst, widget.instanceIndex!),
          )
        : l10n.clJobImportInstance;
    final sub = _exporting
        ? l10n.clArchiveWarnShare
        : l10n.clArchiveWarnTrusted;

    return ClassicDialogScaffold(
      svc: widget.svc,
      title: title,
      subtitle: sub,
      maxWidth: 520,
      busy: _busy,
      body: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.clArchivePathLabel,
            style: tokens.textStyle(size: 12, color: tokens.ink3),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: ClassicTextBox(
                  controller: _pathCtrl,
                  mono: true,
                  disabled: _busy,
                  placeholder: _exporting ? 'D:\\backup.modavd' : '',
                  onSubmitted: (_) => unawaited(_submit()),
                ),
              ),
              const SizedBox(width: 8),
              ClassicButton(
                label: _exporting
                    ? l10n.clArchiveSaveAs
                    : l10n.clArchiveChooseFile,
                disabled: _busy || _picking,
                onTap: () => unawaited(_pickFile()),
              ),
            ],
          ),
          if (!_exporting) ...[
            const SizedBox(height: 14),
            Text(
              l10n.clArchiveNewName,
              style: tokens.textStyle(size: 12, color: tokens.ink3),
            ),
            const SizedBox(height: 6),
            ClassicTextBox(
              controller: _titleCtrl,
              disabled: _busy,
              onSubmitted: (_) => unawaited(_submit()),
            ),
          ],
          const SizedBox(height: 10),
          Text(
            _exporting
                ? (_isEn
                      ? 'Choose a new file name. Existing files will not be overwritten.'
                      : '选择新文件名，已有文件不会被覆盖。')
                : l10n.clArchiveImageNote,
            style: tokens.textStyle(size: 12.5, color: tokens.ink3),
          ),
          ClassicFormError(error: _error),
        ],
      ),
      okAction: ClassicButton(
        label: _exporting
            ? l10n.clJobExportInstance
            : l10n.clJobImportInstance,
        variant: ClassicButtonVariant.primary,
        busy: _busy,
        disabled: _picking,
        onTap: () => unawaited(_submit()),
      ),
    );
  }
}
