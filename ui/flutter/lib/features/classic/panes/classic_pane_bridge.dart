import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../../domain/values.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../state/classic_boot_gate.dart';
import '../state/classic_inst_rows.dart';
import '../state/classic_receipts.dart';
import 'classic_pane_parts.dart';

/// Execution bridge recovery / toggle pane (`pane-bridge.js`).
class ClassicPaneBridge extends StatefulWidget {
  const ClassicPaneBridge({
    super.key,
    required this.svc,
    required this.inst,
  });

  final ClassicPaneServices svc;
  final Json inst;

  @override
  State<ClassicPaneBridge> createState() => _ClassicPaneBridgeState();
}

class _ClassicPaneBridgeState extends State<ClassicPaneBridge> {
  bool _asking = false;
  final FocusNode _goFocus = FocusNode();

  int get _index => widget.inst['index'] as int;

  @override
  void didUpdateWidget(covariant ClassicPaneBridge oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.inst['index'] != widget.inst['index']) {
      _asking = false;
    }
  }

  @override
  void dispose() {
    _goFocus.dispose();
    super.dispose();
  }

  void _onFieldFocus(String field) {
    if (field != 'go') return;
    if (widget.inst['engine'] == 'next') {
      setState(() => _asking = true);
    } else {
      _goFocus.requestFocus();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final inst = widget.inst;
    final st = ClassicInstRows.stateOf(
      inst,
      widget.svc.store,
      widget.svc.cardLook,
    );
    final task = classicTaskOf(context, widget.svc, inst);
    final isNext = inst['engine'] == 'next';
    final bad = inst['bridge_recovery'] == true;
    final there = val(inst['bridge']).isNotEmpty && inst['bridge'] != 'off';
    final works = bad || (isNext && there);

    final lost = task != null
        ? null
        : classicFailedTask(context, widget.svc, _index, const ['bridge-restore']);
    final lastJob = lost != null
        ? classicLastOf(widget.svc.store, _index, const ['bridge-restore'])
        : null;
    final failedSpec = lost == null
        ? null
        : ClassicNoticeSpec(
            tone: lost.tone,
            title: lost.title,
            text: lastJob != null
                ? ClassicReceipts.whyFailed(
                    l10n,
                    widget.svc.store,
                    obj(lastJob['error']),
                    up: inst['running'] == true,
                  )
                : lost.text,
            acts: lost.acts,
            onClose: lost.onClose,
          );

    final nowSpec = bad
        ? ClassicNoticeSpec(
            tone: 'err',
            title: inst['bridge_retry'] == true
                ? l10n.clValFailed
                : l10n.clBridgeBad,
            text: isNext
                ? l10n.clBridgeBadNext
                : inst['bridge_retry'] == true
                ? l10n.clBridgeBadRetry
                : l10n.clBridgeBadNote,
          )
        : there
        ? ClassicNoticeSpec(tone: 'ok', title: l10n.clValEnabled)
        : ClassicNoticeSpec(
            tone: 'idle',
            title: l10n.clValUnused,
            text: l10n.clBridgeOffNote,
          );

    final note = bad
        ? ''
        : there
        ? (isNext ? l10n.clBridgeTip : '')
        : l10n.clBridgeOffTip;

    final gateNeeded = works && task == null;
    final gateClosed =
        gateNeeded && ClassicGate.isClosed(widget.svc, inst, 'off');
    final lack = (works && !gateClosed && task == null)
        ? ClassicBootGate.bootGate(
            inst,
            check: widget.svc.store.check,
            list: widget.svc.store.list,
          )
        : null;
    final ready = works && !gateClosed && lack == null;
    final asking = ready && isNext && _asking;
    final disabled = st.off || val(inst['busy']).isNotEmpty;

    return ClassicPaneScaffold(
      svc: widget.svc,
      title: l10n.clPageBridge,
      onFieldFocus: _onFieldFocus,
      onEscape: asking
          ? () {
              setState(() => _asking = false);
              return true;
            }
          : null,
      body: task != null
          ? ClassicSection(
              first: true,
              children: [ClassicTaskRow(task: task)],
            )
          : ClassicSection(
              first: true,
              children: [
                if (failedSpec != null) ClassicNoticeBanner(spec: failedSpec),
                ClassicNoticeBanner(spec: nowSpec),
                if (note.isNotEmpty) ClassicTip(note, top: 8),
                if (gateClosed)
                  Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: ClassicGate(
                      svc: widget.svc,
                      inst: inst,
                      need: 'off',
                      text: isNext ? l10n.clBridgeNeed : l10n.clBridgeNeedMend,
                    ),
                  ),
                if (lack != null)
                  ClassicNoticeBanner(
                    spec: ClassicNoticeSpec(
                      tone: 'warn',
                      title: ClassicBootGate.bootGateHint(
                        l10n,
                        lack,
                        info: widget.svc.store.info,
                        list: widget.svc.store.list,
                      ),
                      acts: [
                        ClassicNoticeBtn(
                          text: ClassicBootGate.bootGateFetch(
                                lack,
                                info: widget.svc.store.info,
                                list: widget.svc.store.list,
                              )
                              ? l10n.clActGetComp
                              : l10n.clActHow,
                          onTap: () => widget.svc.actions.openBootGate(
                            context,
                            inst,
                          ),
                        ),
                      ],
                    ),
                  ),
                if (ready && !asking)
                  Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: Focus(
                      focusNode: _goFocus,
                      child: ClassicButton(
                        label: isNext ? l10n.clActUnbridge : l10n.clActMend,
                        variant: ClassicButtonVariant.primary,
                        wide: true,
                        disabled: disabled,
                        tooltip: disabled ? l10n.clMenuTaken : '',
                        onTap: () {
                          if (isNext) {
                            setState(() => _asking = true);
                          } else {
                            unawaited(
                              widget.svc.actions.restoreBridge(context, _index),
                            );
                          }
                        },
                      ),
                    ),
                  ),
                if (asking)
                  ClassicQuestion(
                    text: l10n.clBridgeAsk,
                    yesLabel: l10n.clActUnbridge,
                    disabled: disabled,
                    onCancel: () => setState(() => _asking = false),
                    onConfirm: () {
                      setState(() => _asking = false);
                      unawaited(
                        widget.svc.actions.restoreBridge(context, _index),
                      );
                    },
                  ),
              ],
            ),
    );
  }
}
