import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../../../backend.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../state/classic_edits.dart';
import '../state/classic_engine_caps.dart';
import '../state/classic_format.dart';
import '../state/classic_inst_rows.dart';
import '../state/classic_receipts.dart';
import '../state/classic_tokens.dart';
import 'classic_pane_parts.dart';

/// Data disk size, encryption & reclaim pane (`pane-disk.js`).
class ClassicPaneDisk extends StatefulWidget {
  const ClassicPaneDisk({super.key, required this.svc, required this.inst});

  final ClassicPaneServices svc;
  final Json inst;

  @override
  State<ClassicPaneDisk> createState() => _ClassicPaneDiskState();
}

class _ClassicPaneDiskState extends State<ClassicPaneDisk> {
  static const List<String> _tidyKinds = ['disk-reclaim', 'disk-compact'];

  final TextEditingController _gbCtrl = TextEditingController();
  final FocusNode _gbFocus = FocusNode();
  final Map<String, GlobalKey> _fieldKeys = {
    'limit': GlobalKey(),
    'tidy': GlobalKey(),
  };

  bool _asking = false;
  ClassicNoticeSpec? _refused;

  int get _index => widget.inst['index'] as int;

  @override
  void initState() {
    super.initState();
    _syncGb();
  }

  @override
  void didUpdateWidget(covariant ClassicPaneDisk oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.inst['index'] != widget.inst['index']) {
      _asking = false;
      _refused = null;
    }
    _syncGb();
  }

  @override
  void dispose() {
    _gbCtrl.dispose();
    _gbFocus.dispose();
    super.dispose();
  }

  void _syncGb() {
    final v = widget.svc.edits.valueOf(widget.inst, 'data_limit');
    if (v != 'auto') {
      final s = v is int ? '$v' : (v == null ? '' : '$v');
      if (_gbCtrl.text != s) _gbCtrl.text = s;
    }
  }

  int _firstManualGb(Json inst) {
    final saved = ClassicEditsStore.saved(inst, 'data_limit');
    return saved == 'auto'
        ? math.max(ClassicEditsStore.leastLimit(inst), 64)
        : (saved is int ? saved : 64);
  }

  void _startTidy({required bool yes}) {
    final l10n = AppLocalizations.of(context);
    setState(() {
      _asking = false;
      _refused = null;
    });
    unawaited(
      widget.svc.actions.diskReclaim(
        context,
        _index,
        yes: yes,
        onError: (e) {
          if (!mounted) return;
          final msg = e is Problem ? e.message : e.toString();
          final advice = e is Problem ? val(e.details['advice']) : '';
          setState(() {
            _refused = ClassicNoticeSpec(
              tone: 'err',
              title: msg.isNotEmpty ? msg : l10n.clStripBad,
              text: advice,
              onClose: () => setState(() => _refused = null),
            );
          });
        },
      ),
    );
  }

  ({String title, String text})? _outcome(AppLocalizations l10n) {
    final job = classicLastOf(widget.svc.store, _index, _tidyKinds);
    if (job == null ||
        job['state'] != 'done' ||
        widget.svc.store.lastJob(_index) != job) {
      return null;
    }
    final r = obj(job['result']);
    final whole = job['kind'] == 'disk-reclaim';
    final bytes = ClassicReceipts.bytesOf(whole ? obj(r['compact']) : r);
    final trimmed =
        !whole || (r['trim_confirmed'] == true && r['reclaim_skipped'] != true);
    return (
      title: bytes > 0
          ? l10n.clDiskFreed(ClassicFormat.shortBytes(bytes))
          : (trimmed ? l10n.clDiskFreedNone : ''),
      text: trimmed
          ? ''
          : (r['reclaim_skipped'] == true
                ? l10n.clDoneFreedRoot
                : l10n.clDoneFreedLater),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = ClassicTokensScope.of(context);
    final store = widget.svc.store;
    final edits = widget.svc.edits;
    final inst = widget.inst;
    final cfg = obj(inst['config']);
    final space = obj(inst['data_space']);
    final bytes = space['host_bytes'] is num ? space['host_bytes'] as num : -1;
    final free =
        space['host_free_bytes'] is num ? space['host_free_bytes'] as num : -1;
    final drive = ClassicFormat.driveOf(
      val(inst['path'], val(store.list?['root'])),
    );

    final grows = ClassicInstRows.canGrow(inst);
    final curLimit = edits.valueOf(inst, 'data_limit');
    final isAuto = curLimit == 'auto';
    final held = grows && ClassicEditsStore.limitWaits(inst);
    final limitBad = edits.limitBad(inst);
    final minGb = ClassicEditsStore.leastLimit(inst);
    final laterText = held
        ? l10n.clDiskOff
        : (inst['running'] == true && edits.changed(inst).contains('data_limit')
              ? l10n.clSaveTagNext
              : '');

    final growth = obj(inst['data_growth']);
    final growthMsg = val(growth['message']);
    final growthAdv = val(growth['advice']);
    final encMode = val(cfg['data_encryption']);

    final v = widget.svc.cardLook.viewState(inst, store);
    final doing = classicTaskOf(context, widget.svc, inst);
    final still = inst['status'] == 'offline' || inst['status'] == 'online';
    final off = !still || v.held || v.kind.isNotEmpty;
    if (doing != null || inst['running'] != true) {
      _asking = false;
    }
    final tidyNotice =
        doing != null ? null : (_refused ?? classicFailedTask(context, widget.svc, _index, _tidyKinds));
    final said = doing != null ? null : _outcome(l10n);

    final shareRatio =
        (free >= 0 && bytes >= 0 && (bytes + free) > 0)
            ? (bytes / (bytes + free)).clamp(0.0, 1.0)
            : 0.0;

    return ClassicPaneScaffold(
      svc: widget.svc,
      title: l10n.clPageDisk,
      fieldKeys: _fieldKeys,
      onFieldFocus: (field) {
        if (field == 'limit' && !held && !isAuto) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) _gbFocus.requestFocus();
          });
        }
      },
      onEscape: _asking
          ? () {
              setState(() => _asking = false);
              return true;
            }
          : null,
      foot: ClassicSaveBar(svc: widget.svc, inst: inst),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (bytes >= 0)
            ClassicSection(
              first: true,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        l10n.clCardDisk(ClassicFormat.shortBytes(bytes)),
                        style: tokens.textStyle(
                          size: 13.5,
                          weight: FontWeight.w600,
                          tabular: true,
                        ),
                      ),
                    ),
                    if (free >= 0)
                      Text(
                        drive.isNotEmpty
                            ? l10n.clDiskLeft(
                                drive,
                                ClassicFormat.shortBytes(free),
                              )
                            : l10n.clDiskLeftAny(ClassicFormat.shortBytes(free)),
                        style: tokens.textStyle(
                          size: 12,
                          color: tokens.ink3,
                          tabular: true,
                        ),
                      ),
                  ],
                ),
                if (free >= 0) ...[
                  const SizedBox(height: 8),
                  Container(
                    height: 8,
                    decoration: BoxDecoration(
                      color: tokens.well2,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: FractionallySizedBox(
                      alignment: Alignment.centerLeft,
                      widthFactor: shareRatio,
                      child: Container(
                        color: shareRatio > 0.9 ? tokens.alarm : tokens.coral,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          KeyedSubtree(
            key: _fieldKeys['limit'],
            child: ClassicSection(
              title: l10n.clDiskSize,
              trailing: laterText.isNotEmpty
                  ? Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7),
                      height: 18,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: tokens.coralTint,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        laterText,
                        style: tokens.textStyle(
                          size: 11,
                          color: tokens.coralInk,
                          height: 1.1,
                        ),
                      ),
                    )
                  : null,
              children: [
                if (grows) ...[
                  ClassicRadios<String>(
                    value: isAuto ? 'auto' : 'manual',
                    disabled: held,
                    options: [
                      ClassicRadioOption(value: 'auto', label: l10n.clDiskAuto),
                      ClassicRadioOption(value: 'manual', label: l10n.clDiskFix),
                    ],
                    onChanged: (x) => edits.change(
                      inst,
                      'data_limit',
                      x == 'auto' ? 'auto' : _firstManualGb(inst),
                    ),
                  ),
                  if (isAuto) ClassicTip(l10n.clDiskAutoTip),
                  if (!isAuto)
                    ClassicLine(
                      name: l10n.clDiskMax,
                      note: limitBad ? l10n.clDiskBad(minGb) : l10n.clDiskGrowOnly,
                      noteBad: limitBad,
                      control: SizedBox(
                        width: 112,
                        child: ClassicInput(
                          controller: _gbCtrl,
                          focusNode: _gbFocus,
                          maxLength: 3,
                          tabular: true,
                          disabled: held,
                          invalid: limitBad,
                          keyboardType: TextInputType.number,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                          ],
                          suffixText: 'GB',
                          onChanged: (raw) {
                            final digits = raw.replaceAll(RegExp(r'\D'), '');
                            if (digits != raw) {
                              _gbCtrl.text = digits;
                              _gbCtrl.selection = TextSelection.collapsed(
                                offset: digits.length,
                              );
                            }
                            edits.change(
                              inst,
                              'data_limit',
                              digits.isEmpty ? '' : int.parse(digits),
                            );
                          },
                        ),
                      ),
                    ),
                ] else
                  ClassicLine(
                    name: l10n.clDiskMax,
                    control: Text(
                      '${cfg['data_partition_gb'] ?? 16} GB',
                      style: tokens.textStyle(
                        size: 13.5,
                        color: tokens.ink2,
                        tabular: true,
                      ),
                    ),
                  ),
                if (growthMsg.isNotEmpty)
                  ClassicNoticeBanner(
                    spec: ClassicNoticeSpec(
                      tone: growthAdv.isNotEmpty ? 'warn' : 'idle',
                      title: growthMsg,
                      text: growthAdv,
                    ),
                  ),
                if (inst['engine'] == 'next' && encMode.isNotEmpty)
                  ClassicLine(
                    name: l10n.clDiskEnc,
                    note: l10n.clDiskEncNote,
                    showDivider: true,
                    control: Text(
                      encMode == 'none' ? l10n.clValOff : l10n.clValOn,
                      style: tokens.textStyle(
                        size: 13.5,
                        color: tokens.ink2,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          if (ClassicEngineCaps.can(inst, 'compact'))
            KeyedSubtree(
              key: _fieldKeys['tidy'],
              child: ClassicSection(
                title: l10n.clDiskTidy,
                children: [
                  if (tidyNotice != null) ClassicNoticeBanner(spec: tidyNotice),
                  if (doing != null)
                    ClassicTaskRow(task: doing)
                  else if (!_asking)
                    ClassicLine(
                      name: (said?.title.isNotEmpty ?? false)
                          ? said!.title
                          : l10n.clDiskTidyNote,
                      control: ClassicButton(
                        label: l10n.clDiskTidy,
                        disabled: off,
                        tooltip: !off
                            ? ''
                            : (still && !v.held
                                  ? l10n.clMenuTaken
                                  : l10n.clMenuWait),
                        onTap: off
                            ? null
                            : () {
                                if (inst['running'] == true) {
                                  setState(() => _asking = true);
                                } else {
                                  _startTidy(yes: false);
                                }
                              },
                      ),
                    ),
                  if (!_asking && (said?.text.isNotEmpty ?? false))
                    ClassicTip(said!.text),
                  if (_asking)
                    ClassicQuestion(
                      text: l10n.clDiskTidyAsk,
                      yesLabel: l10n.clDiskTidyYes,
                      disabled: off,
                      onCancel: () => setState(() => _asking = false),
                      onConfirm: () => _startTidy(yes: true),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
