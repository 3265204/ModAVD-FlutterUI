import 'dart:async';

import 'package:fluent_ui/fluent_ui.dart' show Tooltip;
import 'package:flutter/widgets.dart';

import '../../../domain/values.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../state/classic_inst_rows.dart';
import '../state/classic_tokens.dart';
import 'classic_pane_parts.dart';

/// App root permission pane for Android 17 instances (`pane-root.js`).
class ClassicPaneRoot extends StatefulWidget {
  const ClassicPaneRoot({
    super.key,
    required this.svc,
    required this.inst,
  });

  final ClassicPaneServices svc;
  final Json inst;

  @override
  State<ClassicPaneRoot> createState() => _ClassicPaneRootState();
}

class _ClassicPaneRootState extends State<ClassicPaneRoot> {
  bool _askingOff = false;
  bool _appLoaded = false;
  bool? _appInstalled;
  String _readFor = '';

  int get _index => widget.inst['index'] as int;

  @override
  void initState() {
    super.initState();
    _syncAppRead();
  }

  @override
  void didUpdateWidget(covariant ClassicPaneRoot oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.inst['index'] != widget.inst['index']) {
      _askingOff = false;
      _appLoaded = false;
      _appInstalled = null;
      _readFor = '';
    }
    _syncAppRead();
  }

  String _currentRun() {
    final inst = widget.inst;
    final state = inst['next_app_root'];
    if (state is! Json) return '';
    final st = ClassicInstRows.stateOf(
      inst,
      widget.svc.store,
      widget.svc.cardLook,
    );
    final bad =
        state['unreadable'] == true || state['settings_invalid'] == true;
    final left = !bad && state['cleanup_pending'] == true;
    final on = !bad && !left && state['enabled'] == true;
    final busy = st.v.kind.isNotEmpty &&
        !const {'start', 'stop', 'grace', 'create', 'resume'}.contains(
          st.v.kind,
        );
    if (on && !busy && !st.off && st.v.key == 'online') {
      final started = inst['started_at_ms'] ?? inst['started_at'];
      return val(started, 'on');
    }
    return '';
  }

  void _syncAppRead() {
    final run = _currentRun();
    if (run == _readFor) return;
    _readFor = run;
    _appLoaded = false;
    _appInstalled = null;
    if (run.isNotEmpty) {
      unawaited(_readApp(run));
    }
  }

  Future<void> _readApp(String run) async {
    final api = widget.svc.store.api;
    if (api == null) return;
    bool? installed;
    try {
      final res = await api.getAppRoot(_index);
      installed = res['manager_installed'] is bool
          ? res['manager_installed'] as bool
          : null;
    } catch (_) {
      installed = null;
    }
    if (!mounted || _readFor != run) return;
    setState(() {
      _appInstalled = installed;
      _appLoaded = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = ClassicTokensScope.of(context);
    final inst = widget.inst;
    final rawState = inst['next_app_root'];
    if (rawState is! Json) {
      return ClassicPaneScaffold(
        svc: widget.svc,
        title: l10n.clPageRoot,
        body: const SizedBox.shrink(),
      );
    }

    final st = ClassicInstRows.stateOf(
      inst,
      widget.svc.store,
      widget.svc.cardLook,
    );
    final task = classicTaskOf(context, widget.svc, inst);
    final bad =
        rawState['unreadable'] == true || rawState['settings_invalid'] == true;
    final left = !bad && rawState['cleanup_pending'] == true;
    final on = !bad && !left && rawState['enabled'] == true;
    final blocked = !bad && rawState['blocked'] == true;
    final without =
        blocked && (inst['running'] != true || rawState['boot_blocked'] == true);

    final failed = task != null
        ? null
        : classicFailedTask(context, widget.svc, _index, const ['app-root']);

    final ClassicNoticeSpec nowSpec;
    if (rawState['unreadable'] == true) {
      nowSpec = ClassicNoticeSpec(tone: 'warn', title: l10n.clRootUnread);
    } else if (bad) {
      nowSpec = ClassicNoticeSpec(
        tone: 'warn',
        title: rawState['cleanup_pending'] == true
            ? l10n.clRootWrongLeft
            : l10n.clRootWrong,
        text: l10n.clRootFix,
      );
    } else if (left) {
      nowSpec = ClassicNoticeSpec(
        tone: 'warn',
        title: l10n.clRootLeft,
        text: blocked ? l10n.clRootBlocked : l10n.clRootLeftNote,
      );
    } else if (on) {
      nowSpec = ClassicNoticeSpec(
        tone: blocked ? 'warn' : 'ok',
        title: without ? l10n.clRootOff : l10n.clRootOn,
        text: blocked ? l10n.clRootBlocked : l10n.clRootOnNote,
      );
    } else {
      nowSpec = ClassicNoticeSpec(
        tone: 'idle',
        title: l10n.clRootOff,
        text: blocked ? l10n.clRootBlocked : '',
      );
    }

    final why = st.v.kind.isNotEmpty ? l10n.clMenuTaken : l10n.clMenuWait;
    final last = widget.svc.store.lastJob(_index);
    final laterTag = on &&
            !blocked &&
            inst['running'] != true &&
            last?['kind'] == 'app-root' &&
            last?['state'] == 'done' &&
            obj(last?['result'])['enabled'] == true
        ? l10n.clSaveTagNext
        : '';

    final askingOff = (on || left) && _askingOff;
    final restarts =
        inst['running'] == true && rawState['boot_blocked'] != true;

    return ClassicPaneScaffold(
      svc: widget.svc,
      title: l10n.clPageRoot,
      onEscape: askingOff
          ? () {
              setState(() => _askingOff = false);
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
                if (!bad && !left)
                  ClassicLine(
                    name: l10n.clRootSw,
                    later: laterTag,
                    control: Tooltip(
                      message: st.off ? why : '',
                      child: ClassicSwitch(
                        value: on,
                        disabled: st.off || (blocked && !on),
                        label: l10n.clRootSw,
                        onChanged: (next) {
                          if (next) {
                            unawaited(
                              widget.svc.actions.appRoot(context, _index, true),
                            );
                          } else {
                            setState(() => _askingOff = true);
                          }
                        },
                      ),
                    ),
                  ),
                if (left && !askingOff)
                  Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: ClassicButton(
                      label: l10n.clRootAgain,
                      wide: true,
                      disabled: st.off,
                      tooltip: st.off ? why : '',
                      onTap: () => setState(() => _askingOff = true),
                    ),
                  ),
                if (askingOff)
                  ClassicQuestion(
                    text: restarts ? l10n.clRootAskOn : l10n.clRootAskOff,
                    yesLabel: restarts ? l10n.clRootYesOn : l10n.clRootYesOff,
                    disabled: st.off,
                    onCancel: () => setState(() => _askingOff = false),
                    onConfirm: () {
                      setState(() => _askingOff = false);
                      unawaited(
                        widget.svc.actions.appRoot(context, _index, false),
                      );
                    },
                  ),
                if (_readFor.isNotEmpty && _appLoaded)
                  ClassicLine(
                    name: l10n.clRootApp,
                    note: l10n.clRootAppNote,
                    showDivider: !bad && !left,
                    control: Text(
                      _appInstalled == null
                          ? l10n.clRootAppBad
                          : (_appInstalled! ? l10n.clValYes : l10n.clValNo),
                      style: tokens.textStyle(size: 13, color: tokens.ink2),
                    ),
                  ),
                if (!on && !bad && !askingOff)
                  ClassicNoticeBanner(
                    spec: ClassicNoticeSpec(
                      tone: 'warn',
                      title: l10n.clRootWarn,
                    ),
                  ),
              ],
            ),
    );
  }
}
