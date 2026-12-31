import 'dart:async';

import 'package:fluent_ui/fluent_ui.dart' show SelectableText;
import 'package:flutter/widgets.dart';

import '../../../backend.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../state/classic_engine_caps.dart';
import '../state/classic_inst_rows.dart';
import '../state/classic_pane_controller.dart';
import '../state/classic_tokens.dart';
import 'classic_pane_parts.dart';

/// Google Play Store & GSF ID registration pane (`pane-play.js`).
class ClassicPanePlay extends StatefulWidget {
  const ClassicPanePlay({
    super.key,
    required this.svc,
    required this.inst,
  });

  final ClassicPaneServices svc;
  final Json inst;

  @override
  State<ClassicPanePlay> createState() => _ClassicPanePlayState();
}

class _ClassicPanePlayState extends State<ClassicPanePlay> {
  String _asking = ''; // '' | 'in' | 'out'
  Json? _gsfId; // {decimal, hex}
  String _gsfState = ''; // '' | 'reading' | 'copied' | 'none' | 'byHand'

  int get _index => widget.inst['index'] as int;

  @override
  void initState() {
    super.initState();
    unawaited(widget.svc.store.reloadComponents());
  }

  @override
  void didUpdateWidget(covariant ClassicPanePlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.inst['index'] != widget.inst['index']) {
      _asking = '';
      _gsfId = null;
      _gsfState = '';
    }
  }

  @override
  void dispose() {
    unawaited(widget.svc.store.reloadComponents());
    super.dispose();
  }

  Future<void> _readId() async {
    if (_gsfState == 'reading') return;
    final api = widget.svc.store.api;
    if (api == null) return;
    final l10n = AppLocalizations.of(context);
    setState(() => _gsfState = 'reading');
    try {
      final res = await api.getGsfId(_index);
      if (!mounted) return;
      _gsfId = res;
      final ok = await widget.svc.actions.copyToClipboard(
        context,
        val(res['decimal']),
        showToast: false,
      );
      if (!mounted) return;
      setState(() => _gsfState = ok ? 'copied' : 'byHand');
    } catch (e) {
      if (!mounted) return;
      if (e is Problem && e.details['reason'] == 'no_gsf_id') {
        setState(() => _gsfState = 'none');
      } else {
        setState(() => _gsfState = '');
        widget.svc.toasts.toastError(l10n, e);
      }
    }
  }

  Future<void> _register() async {
    final api = widget.svc.store.api;
    if (api == null) return;
    final l10n = AppLocalizations.of(context);
    try {
      await api.openTarget('uncertified');
      if (mounted) {
        widget.svc.toasts.show(l10n, k: 'ok', title: l10n.clGsfOpened);
      }
    } catch (e) {
      if (mounted) widget.svc.toasts.toastError(l10n, e);
    }
  }

  void _runInstall(bool install) {
    final l10n = AppLocalizations.of(context);
    unawaited(
      widget.svc.actions.playStore(
        context,
        _index,
        install ? 'install' : 'uninstall',
        onError: (e) {
          if (e is Problem && e.details['reason'] == 'playstore_files_missing') {
            unawaited(widget.svc.store.reloadComponents());
          } else if (mounted) {
            widget.svc.toasts.toastError(l10n, e);
          }
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = ClassicTokensScope.of(context);
    final inst = widget.inst;
    final st = ClassicInstRows.stateOf(
      inst,
      widget.svc.store,
      widget.svc.cardLook,
    );
    final why = st.v.kind.isNotEmpty ? l10n.clMenuTaken : l10n.clMenuWait;
    final task = classicTaskOf(context, widget.svc, inst);
    final there = inst['play_store'] == true;
    final part = !there && inst['play_store_partial'] == true;
    final files = widget.svc.diagnostics.storeStatus;
    final missing = !there && files != null && files['ready'] != true;
    final noBridge = !there &&
        ClassicEngineCaps.can(inst, 'bridge') &&
        inst['bridge'] == 'off';
    final own = ClassicEngineCaps.hasNextEngine(widget.svc.store.list);

    var asking = _asking;
    if ((asking == 'in' && (there || missing || noBridge)) ||
        (asking == 'out' && !there && !part)) {
      asking = '';
    }

    final failed = task != null
        ? null
        : classicFailedTask(
            context,
            widget.svc,
            _index,
            const ['playstore-install', 'playstore-uninstall'],
          );
    final nowBanner = ClassicNoticeSpec(
      tone: there ? 'ok' : part ? 'warn' : 'idle',
      title: there ? l10n.clValYes : part ? l10n.clValPart : l10n.clValNo,
      text: [
        if (part) l10n.clPlayPartNote,
        if (noBridge)
          l10n.clBridgeFirst
        else if (missing)
          (own ? l10n.clPlayNeedOwn : l10n.clPlayNeed),
      ].join('\n'),
      acts: [
        if (missing && !noBridge)
          ClassicNoticeBtn(
            text: own ? l10n.clPlayOwn : l10n.clPlayGet,
            onTap: () => widget.svc.pane.openPane(
              const ClassicPaneLocation(kind: 'comp', field: 'playStore'),
            ),
          ),
      ],
    );

    final showPut = !there && !missing && !noBridge && asking.isEmpty;
    final showOut = (there || part) && asking.isEmpty;
    final on = inst['running'] == true;
    final gateClosed = ClassicGate.isClosed(widget.svc, inst, 'on');

    Widget stepRow(int num, String text, [Widget? trailing]) => Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Text(
            '$num. ',
            style: tokens.textStyle(
              size: 13,
              color: tokens.ink3,
              tabular: true,
            ),
          ),
          Expanded(
            child: Text(text, style: tokens.textStyle(size: 13, height: 1.45)),
          ),
          if (trailing != null) ...[
            const SizedBox(width: 8),
            trailing,
          ],
        ],
      ),
    );

    return ClassicPaneScaffold(
      svc: widget.svc,
      title: l10n.clPagePlay,
      onEscape: asking.isNotEmpty
          ? () {
              setState(() => _asking = '');
              return true;
            }
          : null,
      body: task != null
          ? ClassicSection(
              first: true,
              children: [ClassicTaskRow(task: task)],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ClassicSection(
                  first: true,
                  children: [
                    if (failed != null) ClassicNoticeBanner(spec: failed),
                    ClassicNoticeBanner(spec: nowBanner),
                    if (showPut || showOut)
                      Padding(
                        padding: const EdgeInsets.only(top: 10),
                        child: Row(
                          children: [
                            if (showPut)
                              Expanded(
                                child: ClassicButton(
                                  label: part
                                      ? l10n.clPlayAgain
                                      : l10n.clPlayInstall,
                                  variant: ClassicButtonVariant.primary,
                                  wide: true,
                                  disabled: st.off,
                                  tooltip: st.off ? why : '',
                                  onTap: () => setState(() => _asking = 'in'),
                                ),
                              ),
                            if (showPut && showOut) const SizedBox(width: 8),
                            if (showOut)
                              Expanded(
                                child: ClassicButton(
                                  label: l10n.clPlayRemove,
                                  variant: ClassicButtonVariant.alarm,
                                  wide: true,
                                  disabled: st.off,
                                  tooltip: st.off ? why : '',
                                  onTap: () => setState(() => _asking = 'out'),
                                ),
                              ),
                          ],
                        ),
                      ),
                    if (asking == 'in')
                      ClassicQuestion(
                        text: on ? l10n.clPlayAskOn : l10n.clPlayAskOff,
                        yesLabel: part ? l10n.clPlayAgain : l10n.clPlayInstall,
                        disabled: st.off,
                        onCancel: () => setState(() => _asking = ''),
                        onConfirm: () {
                          setState(() => _asking = '');
                          _runInstall(true);
                        },
                      ),
                    if (asking == 'out')
                      ClassicQuestion(
                        text: on ? l10n.clPlayGoneOn : l10n.clPlayGoneOff,
                        yesLabel: l10n.clPlayRemove,
                        bad: true,
                        disabled: st.off,
                        onCancel: () => setState(() => _asking = ''),
                        onConfirm: () {
                          setState(() => _asking = '');
                          _runInstall(false);
                        },
                      ),
                  ],
                ),
                if (there)
                  ClassicSection(
                    title: l10n.clGsfTitle,
                    children: [
                      if (gateClosed)
                        ClassicGate(
                          svc: widget.svc,
                          inst: inst,
                          need: 'on',
                          text: l10n.clGsfNeed,
                        )
                      else ...[
                        stepRow(
                          1,
                          l10n.clGsfWay1,
                          ClassicButton(
                            label: _gsfState == 'copied'
                                ? l10n.clGsfCopied
                                : l10n.clActCopy,
                            disabled: _gsfState == 'reading',
                            onTap: () => unawaited(_readId()),
                          ),
                        ),
                        stepRow(
                          2,
                          l10n.clGsfWay2,
                          ClassicButton(
                            label: l10n.clActOpen,
                            onTap: () => unawaited(_register()),
                          ),
                        ),
                        stepRow(3, l10n.clGsfWay3),
                        if (_gsfState == 'none')
                          ClassicTip(l10n.clGsfNone)
                        else if (_gsfState == 'byHand')
                          ClassicTip(l10n.clGsfByHand),
                        if (_gsfId != null)
                          Container(
                            margin: const EdgeInsets.only(top: 10),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: tokens.well,
                              borderRadius: BorderRadius.circular(12),
                              border: tokens.highContrast
                                  ? Border.all(color: tokens.line)
                                  : null,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Row(
                                  children: [
                                    Text(
                                      l10n.clGsfDec,
                                      style: tokens.textStyle(
                                        size: 12,
                                        color: tokens.ink3,
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: SelectableText(
                                        val(_gsfId!['decimal']),
                                        style: tokens.textStyle(
                                          size: 12.5,
                                          mono: true,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Row(
                                  children: [
                                    Text(
                                      l10n.clGsfHex,
                                      style: tokens.textStyle(
                                        size: 12,
                                        color: tokens.ink3,
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: SelectableText(
                                        val(_gsfId!['hex']),
                                        style: tokens.textStyle(
                                          size: 12.5,
                                          mono: true,
                                        ),
                                      ),
                                    ),
                                    ClassicIconButton(
                                      iconName: 'copy',
                                      tooltip: l10n.clGsfHexCopy,
                                      size: 26,
                                      iconSize: 14,
                                      onTap: () => unawaited(
                                        widget.svc.actions.copyToClipboard(
                                          context,
                                          val(_gsfId!['hex']),
                                          title: l10n.clGsfCopied,
                                          subtitle: val(_gsfId!['hex']),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ClassicTip(l10n.clGsfTip),
                      ],
                    ],
                  ),
              ],
            ),
    );
  }
}
