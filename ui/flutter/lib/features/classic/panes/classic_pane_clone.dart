import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../../backend.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../state/classic_engine_caps.dart';
import '../state/classic_format.dart';
import '../state/classic_pane_controller.dart';
import '../state/classic_tokens.dart';
import 'classic_pane_parts.dart';

/// Instance clone pane (`pane-clone.js`).
class ClassicPaneClone extends StatefulWidget {
  const ClassicPaneClone({super.key, required this.svc, required this.inst});

  final ClassicPaneServices svc;
  final Json inst;

  @override
  State<ClassicPaneClone> createState() => _ClassicPaneCloneState();
}

class _ClassicPaneCloneState extends State<ClassicPaneClone> {
  static const int _most = 9;
  static const int _spare = 2 * (1 << 30);
  static const int _longest = 40;
  static final Map<String, String> _called = {};

  final TextEditingController _nameCtrl = TextEditingController();
  final TextEditingController _storageCtrl = TextEditingController();
  String? _typed;
  bool _sending = false;
  ClassicNoticeSpec? _refused;

  int get _index => widget.inst['index'] as int;

  @override
  void initState() {
    super.initState();
    _syncProposed();
  }

  @override
  void didUpdateWidget(covariant ClassicPaneClone oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.inst['index'] != widget.inst['index']) {
      _typed = null;
      _refused = null;
      _storageCtrl.clear();
    }
    _syncProposed();
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _storageCtrl.dispose();
    super.dispose();
  }

  String _copyName() {
    final m = RegExp(r'^(.*?)(?: (\d+))?$', dotAll: true)
        .firstMatch(ClassicFormat.label(widget.inst));
    final base = m?.group(1) ?? ClassicFormat.label(widget.inst);
    final n = m?.group(2);
    final used = {
      for (final x in widget.svc.store.instances) ClassicFormat.label(x),
    };
    for (var k = n != null ? int.parse(n) + 1 : 2;; k++) {
      final maxBase = _longest - '$k'.length - 1;
      final prefix = base.length > maxBase ? base.substring(0, maxBase) : base;
      final name = '$prefix $k';
      if (!used.contains(name)) return name;
    }
  }

  void _syncProposed() {
    final proposed = _typed ?? _copyName();
    if (_nameCtrl.text != proposed) {
      _nameCtrl.text = proposed;
    }
  }

  ClassicNoticeSpec? _copiedNotice(AppLocalizations l10n) {
    final job = classicLastOf(widget.svc.store, _index, const ['clone']);
    if (job == null ||
        job['state'] != 'done' ||
        widget.svc.store.lastJob(_index) != job) {
      return null;
    }
    final madeIdx = obj(obj(job['result'])['instance'])['index'];
    final made = madeIdx is int
        ? widget.svc.store.instanceByIndex(madeIdx)
        : null;
    if (made == null) return null;
    final mIdx = made['index'] as int;
    return ClassicNoticeSpec(
      tone: 'ok',
      title: l10n.clDoneClone(ClassicFormat.label(made)),
      acts: (made['status'] == 'offline' &&
              widget.svc.store.lastJob(mIdx, runningOnly: true) == null)
          ? [
              ClassicNoticeBtn(
                text: l10n.clActBoot,
                onTap: () => unawaited(widget.svc.actions.start(context, mIdx)),
              ),
            ]
          : const [],
    );
  }

  Future<void> _submit({required bool disabled}) async {
    if (_sending || disabled) return;
    final l10n = AppLocalizations.of(context);
    final name = _nameCtrl.text.trim();
    final canStorage =
        ClassicEngineCaps.engineCapsOf(widget.inst)?['storage_dir'] == true;
    final folder = canStorage ? _storageCtrl.text.trim() : '';
    setState(() {
      _sending = true;
      _refused = null;
    });
    final job = await widget.svc.actions.clone(
      context,
      _index,
      name,
      storageDir: folder.isEmpty ? null : folder,
      onError: (e) {
        if (!mounted) return;
        final msg = e is Problem ? e.message : e.toString();
        final advice = e is Problem ? val(e.details['advice']) : '';
        _refused = ClassicNoticeSpec(
          tone: 'err',
          title: msg.isNotEmpty ? msg : l10n.clStripBad,
          text: advice,
          onClose: () => setState(() => _refused = null),
        );
      },
    );
    if (!mounted) return;
    setState(() => _sending = false);
    if (job != null) {
      _typed = null;
      _storageCtrl.clear();
      final jid = val(job['id']);
      if (jid.isNotEmpty && name.isNotEmpty) {
        _called[jid] = name;
      }
      _syncProposed();
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = ClassicTokensScope.of(context);
    final store = widget.svc.store;
    final inst = widget.inst;
    final doing = classicTaskOf(context, widget.svc, inst, const ['clone']);
    final runningJob = store.lastJob(_index, runningOnly: true);
    final customName = doing != null ? _called[val(runningJob?['id'])] : null;
    final said = doing != null
        ? null
        : (_refused ??
              classicFailedTask(context, widget.svc, _index, const ['clone']) ??
              _copiedNotice(l10n));
    final many = doing == null && store.instances.length >= _most;
    final closed = ClassicGate.isClosed(widget.svc, inst, 'off');
    final shut = doing != null || many || closed;

    final canStorage =
        ClassicEngineCaps.engineCapsOf(inst)?['storage_dir'] == true;
    final space = obj(inst['data_space']);
    final bytes = space['host_bytes'] is num ? space['host_bytes'] as num : -1;
    final free =
        space['host_free_bytes'] is num ? space['host_free_bytes'] as num : -1;
    final rootPath = val(store.list?['root']);
    final folder = canStorage ? _storageCtrl.text.trim() : '';
    final drive = ClassicFormat.driveOf(
      folder.isNotEmpty ? folder : rootPath,
    );
    final sameDrive = drive ==
        ClassicFormat.driveOf(val(inst['path'], rootPath));
    final lacks = sameDrive &&
        bytes >= 0 &&
        free >= 0 &&
        free < bytes + _spare;

    return ClassicPaneScaffold(
      svc: widget.svc,
      title: l10n.clPageClone,
      body: ClassicSection(
        first: true,
        children: [
          if (doing != null)
            ClassicTaskRow(
              task: ClassicTaskSpec(
                title: (customName != null && customName.isNotEmpty)
                    ? l10n.clCloneIng(customName)
                    : l10n.clDoingClone,
                progress: doing.progress,
                onCancel: doing.onCancel,
              ),
            ),
          if (said != null) ClassicNoticeBanner(spec: said),
          if (many)
            ClassicNoticeBanner(
              spec: ClassicNoticeSpec(
                tone: 'warn',
                title: l10n.clTopFull,
                text: l10n.clCloneFull,
              ),
            ),
          if (doing == null && !many && closed)
            ClassicGate(
              svc: widget.svc,
              inst: inst,
              need: 'off',
              text: l10n.clCloneOff,
            ),
          if (!shut) ...[
            Text(
              l10n.clCloneName,
              style: tokens.textStyle(size: 12, color: tokens.ink3),
            ),
            const SizedBox(height: 6),
            ClassicTextBox(
              controller: _nameCtrl,
              maxLength: _longest,
              onChanged: (v) => _typed = v,
              onSubmitted: (_) => unawaited(_submit(disabled: lacks)),
            ),
            if (canStorage)
              ClassicStorageField(
                controller: _storageCtrl,
                onChanged: (_) => setState(() {}),
              ),
            if (lacks) ...[
              const SizedBox(height: 8),
              ClassicNoticeBanner(
                spec: ClassicNoticeSpec(
                  tone: 'err',
                  title: l10n.clPartRoom,
                  text: drive.isNotEmpty
                      ? l10n.clPartRoomOn(
                          ClassicFormat.shortBytes(bytes + _spare),
                          ClassicFormat.shortBytes(free),
                          drive,
                        )
                      : l10n.clPartRoomAny(
                          ClassicFormat.shortBytes(bytes + _spare),
                          ClassicFormat.shortBytes(free),
                        ),
                  acts: [
                    ClassicNoticeBtn(
                      text: l10n.clStripUsage,
                      onTap: () => widget.svc.pane.openPane(
                        const ClassicPaneLocation(kind: 'set', field: 'usage'),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 12),
            ClassicButton(
              label: l10n.clActCopy,
              variant: ClassicButtonVariant.primary,
              wide: true,
              disabled: lacks,
              busy: _sending,
              onTap: lacks ? null : () => unawaited(_submit(disabled: lacks)),
            ),
            ClassicTip(
              l10n.clCloneNote(
                ClassicFormat.shortBytes(bytes < 0 ? 0 : bytes),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
