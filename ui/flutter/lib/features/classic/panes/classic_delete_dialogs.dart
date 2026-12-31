import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../state/classic_format.dart';
import '../state/classic_icons.dart';
import '../state/classic_inst_rows.dart';
import '../state/classic_tokens.dart';
import 'classic_pane_parts.dart';

/// Delete confirmation & missing/removing storage action dialogs (`delete.js`).
Future<void> showClassicDeleteDialog(
  BuildContext context,
  ClassicPaneServices svc,
  int index,
) async {
  final inst = svc.store.instanceByIndex(index);
  if (inst == null || inst['storage_unavailable'] == true) return;
  final tokens = ClassicTokensScope.of(context);
  await showClassicDialog<void>(
    context: context,
    tokens: tokens,
    builder: (_) => _ClassicDeleteDialog(svc: svc, index: index),
  );
}

Future<void> showClassicStorageActionDialog(
  BuildContext context,
  ClassicPaneServices svc,
  int index,
  String act,
) async {
  final inst = svc.store.instanceByIndex(index);
  if (inst == null || inst['storage_unavailable'] != true) return;
  final l10n = AppLocalizations.of(context);
  final v = svc.cardLook.viewState(inst, svc.store);
  final power = svc.cardLook.storageAction(l10n, inst, v);
  if (power.off || power.act != act) return;
  final tokens = ClassicTokensScope.of(context);
  await showClassicDialog<void>(
    context: context,
    tokens: tokens,
    builder: (_) => _ClassicStorageActionDialog(
      svc: svc,
      index: index,
      act: act,
      initialMoved: inst['storage_root_moved'] == true,
      initialName: ClassicFormat.label(inst),
    ),
  );
}

class _ClassicDeleteDialog extends StatefulWidget {
  const _ClassicDeleteDialog({required this.svc, required this.index});
  final ClassicPaneServices svc;
  final int index;

  @override
  State<_ClassicDeleteDialog> createState() => _ClassicDeleteDialogState();
}

class _ClassicDeleteDialogState extends State<_ClassicDeleteDialog> {
  bool _busy = false;
  Object? _error;
  String _lastYes = '';
  int _readyAt = 0;
  Timer? _guardTimer;

  @override
  void initState() {
    super.initState();
    widget.svc.store.addListener(_onStoreChanged);
    _syncGuard();
  }

  void _onStoreChanged() {
    if (!mounted || _busy) return;
    final inst = widget.svc.store.instanceByIndex(widget.index);
    if (inst == null || inst['storage_unavailable'] == true) {
      Navigator.of(context).pop();
      return;
    }
    _syncGuard();
    setState(() {});
  }

  void _syncGuard() {
    final inst = widget.svc.store.instanceByIndex(widget.index);
    if (inst == null || !mounted) return;
    final l10n = AppLocalizations.of(context);
    final spec = ClassicInstRows.removal(
      l10n,
      inst,
      widget.svc.store,
      widget.svc.cardLook,
    );
    if (_lastYes != spec.yes) {
      _lastYes = spec.yes;
      _readyAt = DateTime.now().millisecondsSinceEpoch + classicAskMs;
      _guardTimer?.cancel();
      _guardTimer = Timer(const Duration(milliseconds: classicAskMs + 10), () {
        if (mounted) setState(() {});
      });
    }
  }

  @override
  void dispose() {
    _guardTimer?.cancel();
    widget.svc.store.removeListener(_onStoreChanged);
    super.dispose();
  }

  Future<void> _submit(ClassicRemovalSpec spec) async {
    if (_busy ||
        spec.disabled ||
        DateTime.now().millisecondsSinceEpoch < _readyAt) {
      return;
    }
    if (!spec.ok) {
      widget.svc.actions.executeCardAction(context, widget.index, spec.act);
      return;
    }
    final l10n = AppLocalizations.of(context);
    final inst = widget.svc.store.instanceByIndex(widget.index);
    if (inst == null) return;
    final name = ClassicFormat.label(inst);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.svc.actions.removeInstance(widget.index);
      if (!mounted) return;
      Navigator.of(context).pop();
      widget.svc.toasts.show(
        l10n,
        k: 'ok',
        icon: 'trash',
        title: l10n.clDoneDeleted(name),
      );
    } catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = e;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = ClassicTokensScope.of(context);
    final l10n = AppLocalizations.of(context);
    final inst = widget.svc.store.instanceByIndex(widget.index);
    if (inst == null) return const SizedBox.shrink();
    final spec = ClassicInstRows.removal(
      l10n,
      inst,
      widget.svc.store,
      widget.svc.cardLook,
    );

    return ClassicDialogScaffold(
      svc: widget.svc,
      title: l10n.clActDel,
      subtitle: ClassicFormat.label(inst),
      maxWidth: 480,
      busy: _busy,
      lead: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: tokens.alarmTint,
          shape: BoxShape.circle,
        ),
        alignment: Alignment.center,
        child: ClassicIcon('trash', size: 18, color: tokens.alarm),
      ),
      body: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            spec.text,
            style: tokens.textStyle(size: 13.5, color: tokens.ink2, height: 1.5),
          ),
          ClassicFormError(error: _error),
        ],
      ),
      okAction: ClassicButton(
        label: _busy ? l10n.clMultiDeleting : spec.yes,
        variant: spec.ok
            ? ClassicButtonVariant.danger
            : ClassicButtonVariant.primary,
        busy: _busy,
        disabled: spec.disabled,
        onTap: () => unawaited(_submit(spec)),
      ),
    );
  }
}

class _ClassicStorageActionDialog extends StatefulWidget {
  const _ClassicStorageActionDialog({
    required this.svc,
    required this.index,
    required this.act,
    required this.initialMoved,
    required this.initialName,
  });

  final ClassicPaneServices svc;
  final int index;
  final String act;
  final bool initialMoved;
  final String initialName;

  @override
  State<_ClassicStorageActionDialog> createState() =>
      _ClassicStorageActionDialogState();
}

class _ClassicStorageActionDialogState
    extends State<_ClassicStorageActionDialog> {
  bool _busy = false;
  Object? _error;
  late final int _readyAt =
      DateTime.now().millisecondsSinceEpoch + classicAskMs;
  Timer? _guardTimer;

  @override
  void initState() {
    super.initState();
    widget.svc.store.addListener(_onStoreChanged);
    _guardTimer = Timer(const Duration(milliseconds: classicAskMs + 10), () {
      if (mounted) setState(() {});
    });
  }

  bool _eligible(BuildContext context) {
    final now = widget.svc.store.instanceByIndex(widget.index);
    if (now == null ||
        now['storage_unavailable'] != true ||
        (now['storage_root_moved'] == true) != widget.initialMoved ||
        ClassicFormat.label(now) != widget.initialName) {
      return false;
    }
    final l10n = AppLocalizations.of(context);
    final v = widget.svc.cardLook.viewState(now, widget.svc.store);
    final current = widget.svc.cardLook.storageAction(l10n, now, v);
    return !current.off && current.act == widget.act;
  }

  void _onStoreChanged() {
    if (!mounted || _busy) return;
    if (!_eligible(context)) {
      Navigator.of(context).pop();
    } else {
      setState(() {});
    }
  }

  @override
  void dispose() {
    _guardTimer?.cancel();
    widget.svc.store.removeListener(_onStoreChanged);
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy ||
        !_eligible(context) ||
        DateTime.now().millisecondsSinceEpoch < _readyAt) {
      return;
    }
    final l10n = AppLocalizations.of(context);
    final resume = widget.act == 'resume-delete';
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      if (resume) {
        await widget.svc.actions.resumeStorageDelete(widget.index);
      } else {
        await widget.svc.actions.forgetStorage(widget.index);
      }
      if (!mounted) return;
      Navigator.of(context).pop();
      widget.svc.toasts.show(
        l10n,
        k: 'ok',
        icon: resume ? 'trash' : 'minus',
        title: resume
            ? l10n.clDoneDeleted(widget.initialName)
            : l10n.clStorageForgotten(widget.initialName),
      );
    } catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = e;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = ClassicTokensScope.of(context);
    final l10n = AppLocalizations.of(context);
    final inst = widget.svc.store.instanceByIndex(widget.index);
    if (inst == null) return const SizedBox.shrink();
    final v = widget.svc.cardLook.viewState(inst, widget.svc.store);
    final power = widget.svc.cardLook.storageAction(l10n, inst, v);
    final resume = widget.act == 'resume-delete';
    final ask = resume
        ? l10n.clStorageResumeAsk(widget.initialName)
        : l10n.clStorageAsk(widget.initialName);

    return ClassicDialogScaffold(
      svc: widget.svc,
      title: power.text,
      subtitle: widget.initialName,
      maxWidth: 480,
      busy: _busy,
      lead: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: tokens.alarmTint,
          shape: BoxShape.circle,
        ),
        alignment: Alignment.center,
        child: ClassicIcon(power.icon, size: 18, color: tokens.alarm),
      ),
      body: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '${power.why}\n$ask',
            style: tokens.textStyle(size: 13.5, color: tokens.ink2, height: 1.5),
          ),
          ClassicFormError(error: _error),
        ],
      ),
      okAction: ClassicButton(
        label: _busy
            ? (resume ? l10n.clMultiDeleting : l10n.clStorageForgetting)
            : power.text,
        variant: ClassicButtonVariant.danger,
        busy: _busy,
        onTap: () => unawaited(_submit()),
      ),
    );
  }
}
