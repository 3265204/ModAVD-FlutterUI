import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../../domain/values.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../state/classic_inst_rows.dart';
import 'classic_pane_parts.dart';

/// OpenGL ES version (3.1 / 3.2) toggle pane for Android 14 (`pane-gles.js`).
class ClassicPaneGles extends StatefulWidget {
  const ClassicPaneGles({
    super.key,
    required this.svc,
    required this.inst,
  });

  final ClassicPaneServices svc;
  final Json inst;

  @override
  State<ClassicPaneGles> createState() => _ClassicPaneGlesState();
}

class _ClassicPaneGlesState extends State<ClassicPaneGles> {
  bool _asking = false;

  int get _index => widget.inst['index'] as int;

  @override
  void didUpdateWidget(covariant ClassicPaneGles oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.inst['index'] != widget.inst['index']) {
      _asking = false;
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
    final high = inst['gles32'] == true;
    final noBridge = !high && inst['bridge'] == 'off';
    final asking = (task == null && !noBridge) && _asking;

    final failed = task != null
        ? null
        : classicFailedTask(
            context,
            widget.svc,
            _index,
            const ['gles32-on', 'gles32-off'],
          );
    final nowSpec = ClassicNoticeSpec(
      tone: high ? 'ok' : 'idle',
      title: l10n.clGlesNow(high ? '3.2' : '3.1'),
      text: noBridge ? l10n.clBridgeFirst : '',
    );
    final note = !high
        ? l10n.clGlesTip31
        : (inst['play_store'] == true ? l10n.clGlesTip32 : '');
    final yesLabel = high ? l10n.clGlesTo31 : l10n.clGlesTo32;
    final why = st.v.kind.isNotEmpty ? l10n.clMenuTaken : l10n.clMenuWait;

    return ClassicPaneScaffold(
      svc: widget.svc,
      title: l10n.clPageGles,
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
                if (failed != null) ClassicNoticeBanner(spec: failed),
                ClassicNoticeBanner(spec: nowSpec),
                if (note.isNotEmpty) ClassicTip(note, top: 8),
                if (!noBridge && !asking)
                  Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: ClassicButton(
                      label: yesLabel,
                      wide: true,
                      disabled: st.off,
                      tooltip: st.off ? why : '',
                      onTap: () => setState(() => _asking = true),
                    ),
                  ),
                if (asking)
                  ClassicQuestion(
                    text: inst['running'] == true
                        ? l10n.clGlesAskOn
                        : l10n.clGlesAskOff,
                    yesLabel: yesLabel,
                    disabled: st.off,
                    onCancel: () => setState(() => _asking = false),
                    onConfirm: () {
                      setState(() => _asking = false);
                      unawaited(
                        widget.svc.actions.gles32(
                          context,
                          _index,
                          high ? 'off' : 'on',
                        ),
                      );
                    },
                  ),
              ],
            ),
    );
  }
}
