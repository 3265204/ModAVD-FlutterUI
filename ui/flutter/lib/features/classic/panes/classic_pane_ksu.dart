import 'dart:async';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/widgets.dart';

import '../../../backend.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../state/classic_inst_rows.dart';
import '../state/classic_pane_controller.dart';
import '../state/classic_tokens.dart';
import 'classic_pane_parts.dart';

/// KernelSU & module manager pane for Android 14 instances (`pane-ksu.js`).
class ClassicPaneKsu extends StatefulWidget {
  const ClassicPaneKsu({
    super.key,
    required this.svc,
    required this.inst,
  });

  final ClassicPaneServices svc;
  final Json inst;

  @override
  State<ClassicPaneKsu> createState() => _ClassicPaneKsuState();
}

class _ClassicPaneKsuState extends State<ClassicPaneKsu> {
  static const List<String> _kinds = [
    'ksu-install',
    'ksu-uninstall',
    'ksu-module-install',
    'ksu-module-remove',
  ];

  String _asking = ''; // '' | 'on' | 'add' | 'off' | 'mod:<id>'
  List<Json>? _mods;
  bool _modsBad = false;
  String _readFor = '';
  List<XFile> _pickedFiles = const [];
  bool _clean = false;

  int get _index => widget.inst['index'] as int;

  @override
  void initState() {
    super.initState();
    unawaited(widget.svc.store.reloadComponents());
    _syncModsRead();
  }

  @override
  void didUpdateWidget(covariant ClassicPaneKsu oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.inst['index'] != widget.inst['index']) {
      _asking = '';
      _mods = null;
      _modsBad = false;
      _readFor = '';
      _pickedFiles = const [];
      _clean = false;
    }
    _syncModsRead();
  }

  @override
  void dispose() {
    unawaited(widget.svc.store.reloadComponents());
    super.dispose();
  }

  String _currentRun() {
    final inst = widget.inst;
    final st = ClassicInstRows.stateOf(
      inst,
      widget.svc.store,
      widget.svc.cardLook,
    );
    final task = classicTaskOf(context, widget.svc, inst);
    final enabled = inst['kernelsu'] == true;
    if (enabled && task == null && !st.off && st.v.key == 'online') {
      final started = inst['started_at_ms'] ?? inst['started_at'];
      return val(started, 'on');
    }
    return '';
  }

  void _syncModsRead() {
    // context is safe after initState; guard in initState via post-frame or direct calc
    final inst = widget.inst;
    final st = ClassicInstRows.stateOf(
      inst,
      widget.svc.store,
      widget.svc.cardLook,
    );
    final busy = st.v.kind.isNotEmpty &&
        !const {'start', 'stop', 'grace', 'create', 'resume'}.contains(
          st.v.kind,
        );
    final enabled = inst['kernelsu'] == true;
    final run = (enabled && !busy && !st.off && st.v.key == 'online')
        ? val(inst['started_at_ms'] ?? inst['started_at'], 'on')
        : '';
    if (run == _readFor) return;
    _readFor = run;
    _mods = null;
    _modsBad = false;
    if (run.isNotEmpty) {
      unawaited(_readMods(run));
    }
  }

  Future<void> _readMods(String run) async {
    final api = widget.svc.store.api;
    if (api == null) return;
    if (mounted) {
      setState(() {
        _mods = null;
        _modsBad = false;
      });
    }
    List<Json>? got;
    try {
      final res = await api.getKsuModules(_index);
      got = rows(res['modules']);
    } catch (_) {
      got = null;
    }
    if (!mounted || _readFor != run) return;
    setState(() {
      _mods = got;
      _modsBad = got == null;
    });
  }

  void _turnOn() {
    if (widget.inst['running'] == true) {
      setState(() => _asking = 'on');
    } else {
      _install();
    }
  }

  void _install() {
    final l10n = AppLocalizations.of(context);
    unawaited(
      widget.svc.actions.ksuInstall(
        context,
        _index,
        onError: (e) {
          if (e is Problem && e.details['reason'] == 'kernelsu_files_missing') {
            unawaited(widget.svc.store.reloadComponents());
          } else if (mounted) {
            widget.svc.toasts.toastError(l10n, e);
          }
        },
      ),
    );
  }

  Future<void> _pickModules() async {
    final files = await openFiles(
      acceptedTypeGroups: const [
        XTypeGroup(label: 'KernelSU Module', extensions: ['zip']),
      ],
    );
    if (files.isEmpty || !mounted) return;
    setState(() {
      _pickedFiles = files;
      _asking = 'add';
    });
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
    final enabled = inst['kernelsu'] == true;
    final data = inst['kernelsu_data'] == true;
    final some = enabled || inst['kernelsu_partial'] == true;
    final offered = !enabled && widget.svc.store.ksuOffered;
    final ksuStatus = widget.svc.diagnostics.ksuStatus;
    final missing = offered && ksuStatus?['ready'] != true;
    final ready = offered && !missing;

    final run = _currentRun();
    final shownMods = (run.isNotEmpty && _mods != null) ? _mods! : const <Json>[];

    var asking = _asking;
    if ((asking == 'on' && !ready) ||
        (asking == 'add' && !enabled) ||
        (asking == 'off' && !some) ||
        (asking.startsWith('mod:') &&
            !shownMods.any((m) => 'mod:${val(m['id'])}' == asking))) {
      asking = '';
    }

    final badSpec =
        task != null ? null : classicFailedTask(context, widget.svc, _index, _kinds);
    final lastJob = badSpec != null ? classicLastOf(widget.svc.store, _index, _kinds) : null;
    final lost = !enabled && lastJob?['kind'] == 'ksu-install';
    final ClassicNoticeSpec? failedBanner;
    if (badSpec != null && lost) {
      final restored = obj(obj(lastJob!['error'])['details'])['kernelsu_restored'] == true;
      failedBanner = ClassicNoticeSpec(
        tone: 'err',
        title: l10n.clKsuFail,
        text: [
          if (restored) l10n.clKsuFailNote,
          badSpec.text,
        ].where((s) => s.isNotEmpty).join('\n'),
        acts: [
          if (ready && !st.off)
            ClassicNoticeBtn(text: l10n.clActRetry, onTap: _turnOn),
          if (widget.svc.store.hostCan('reports'))
            ClassicNoticeBtn(
              text: l10n.clActLog,
              onTap: () => unawaited(widget.svc.actions.exportLogs(context, _index)),
            ),
        ],
        onClose: badSpec.onClose,
      );
    } else {
      failedBanner = badSpec;
    }

    final nowBanner = enabled
        ? ClassicNoticeSpec(
            tone: 'ok',
            title: l10n.clValEnabled,
            text: l10n.clRootOnNote,
          )
        : ClassicNoticeSpec(
            tone: 'idle',
            title: l10n.clValDisabled,
            text: missing ? l10n.clKsuNeed : (data ? l10n.clKsuLeft : ''),
            acts: [
              if (missing)
                ClassicNoticeBtn(
                  text: l10n.clPlayGet,
                  onTap: () => widget.svc.pane.openPane(
                    const ClassicPaneLocation(kind: 'comp', field: 'ksu'),
                  ),
                ),
            ],
          );

    final plain = ready && !lost && asking != 'on';
    final wipe = !enabled && data;

    return ClassicPaneScaffold(
      svc: widget.svc,
      title: l10n.clPageKsu,
      onEscape: asking.isNotEmpty
          ? () {
              setState(() => _asking = '');
              return true;
            }
          : null,
      body: task != null
          ? ClassicSection(
              first: true,
              children: [
                ClassicTaskRow(task: task),
                if (_kinds.contains(st.v.kind)) ClassicTip(l10n.clKsuAfter),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ClassicSection(
                  first: true,
                  children: [
                    if (failedBanner != null) ClassicNoticeBanner(spec: failedBanner),
                    ClassicNoticeBanner(spec: nowBanner),
                    if (offered)
                      ClassicNoticeBanner(
                        spec: ClassicNoticeSpec(
                          tone: 'warn',
                          title: l10n.clKsuWarn,
                        ),
                      ),
                    if (plain) ...[
                      const SizedBox(height: 10),
                      ClassicButton(
                        label: l10n.clKsuYes,
                        variant: ClassicButtonVariant.primary,
                        wide: true,
                        disabled: st.off,
                        tooltip: st.off ? why : '',
                        onTap: _turnOn,
                      ),
                      ClassicTip(l10n.clKsuNote, center: true),
                    ],
                    if (asking == 'on')
                      ClassicQuestion(
                        text: inst['running'] == true
                            ? l10n.clKsuAsk
                            : l10n.clKsuNote,
                        yesLabel: inst['running'] == true
                            ? l10n.clKsuAskYes
                            : l10n.clKsuYes,
                        disabled: st.off,
                        onCancel: () => setState(() => _asking = ''),
                        onConfirm: () {
                          setState(() => _asking = '');
                          _install();
                        },
                      ),
                  ],
                ),
                if (enabled)
                  ClassicSection(
                    title: l10n.clKsuMods,
                    children: [
                      if (run.isEmpty)
                        ClassicTip(l10n.clKsuModLater, top: 0)
                      else if (_modsBad)
                        ClassicTip(l10n.clKsuModBad, top: 0)
                      else if (_mods == null)
                        ClassicTip(l10n.clKsuModRead, top: 0)
                      else if (shownMods.isEmpty)
                        ClassicTip(l10n.clKsuModNone, top: 0),
                      for (var idx = 0; idx < shownMods.length; idx++) ...[
                        () {
                          final m = shownMods[idx];
                          final id = val(m['id']);
                          final name = val(m['name'], id);
                          final note = [val(m['version']), val(m['author'])]
                              .where((s) => s.isNotEmpty)
                              .join(' · ');
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              ClassicLine(
                                name: name,
                                note: note,
                                showDivider: idx > 0,
                                control: ClassicIconButton(
                                  iconName: 'trash',
                                  tooltip: l10n.clKsuModDel(name),
                                  disabled: st.off,
                                  onTap: () =>
                                      setState(() => _asking = 'mod:$id'),
                                ),
                              ),
                              if (asking == 'mod:$id')
                                ClassicQuestion(
                                  text: l10n.clKsuModAsk,
                                  yesLabel: l10n.clKsuModYes,
                                  bad: true,
                                  disabled: st.off,
                                  onCancel: () => setState(() => _asking = ''),
                                  onConfirm: () {
                                    setState(() => _asking = '');
                                    unawaited(
                                      widget.svc.actions.ksuModuleRemove(
                                        context,
                                        _index,
                                        id,
                                      ),
                                    );
                                  },
                                ),
                            ],
                          );
                        }(),
                      ],
                      if (run.isNotEmpty && _modsBad)
                        Padding(
                          padding: const EdgeInsets.only(top: 10),
                          child: ClassicButton(
                            label: l10n.clActRetry,
                            wide: true,
                            onTap: () => unawaited(_readMods(run)),
                          ),
                        ),
                      if (asking != 'add')
                        Padding(
                          padding: const EdgeInsets.only(top: 10),
                          child: ClassicButton(
                            label: l10n.clKsuModAdd,
                            iconName: 'plus',
                            wide: true,
                            disabled: st.off,
                            tooltip: st.off ? why : '',
                            onTap: () => unawaited(_pickModules()),
                          ),
                        ),
                      if (asking == 'add')
                        ClassicQuestion(
                          text: inst['running'] == true
                              ? l10n.clKsuModAddOn(_pickedFiles.length)
                              : l10n.clKsuModAddOff(_pickedFiles.length),
                          yesLabel: inst['running'] == true
                              ? l10n.clKsuModAddYes
                              : l10n.clPlayInstall,
                          disabled: st.off,
                          onCancel: () => setState(() => _asking = ''),
                          onConfirm: () {
                            final files = List<XFile>.from(_pickedFiles);
                            setState(() => _asking = '');
                            unawaited(
                              widget.svc.actions.ksuModuleInstall(
                                context,
                                _index,
                                files,
                              ),
                            );
                          },
                        ),
                      ClassicTip(l10n.clKsuModTip),
                    ],
                  ),
                if (some)
                  Container(
                    margin: const EdgeInsets.only(top: 18),
                    padding: const EdgeInsets.only(top: 18),
                    decoration: BoxDecoration(
                      border: Border(top: BorderSide(color: tokens.line)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (asking != 'off')
                          ClassicButton(
                            label: wipe ? l10n.clKsuWipe : l10n.clKsuStop,
                            variant: ClassicButtonVariant.alarm,
                            wide: true,
                            disabled: st.off,
                            tooltip: st.off ? why : '',
                            onTap: () => setState(() {
                              _clean = false;
                              _asking = 'off';
                            }),
                          ),
                        if (asking == 'off')
                          ClassicQuestion(
                            text: wipe
                                ? (inst['running'] == true
                                    ? l10n.clKsuWipeOn
                                    : l10n.clKsuWipeOff)
                                : inst['running'] == true
                                ? l10n.clKsuOffOn
                                : data && _clean
                                ? l10n.clKsuOffClean
                                : l10n.clKsuOffOff,
                            yesLabel: wipe ? l10n.clActDel : l10n.clKsuOffYes,
                            bad: true,
                            disabled: st.off,
                            extra: !wipe && data
                                ? ClassicPickRow(
                                    name: l10n.clKsuClean,
                                    selected: _clean,
                                    minHeight: 36,
                                    onTap: () =>
                                        setState(() => _clean = !_clean),
                                  )
                                : null,
                            onCancel: () => setState(() => _asking = ''),
                            onConfirm: () {
                              final purge = data && (!enabled || _clean);
                              setState(() => _asking = '');
                              unawaited(
                                widget.svc.actions.ksuUninstall(
                                  context,
                                  _index,
                                  purge: purge,
                                ),
                              );
                            },
                          ),
                      ],
                    ),
                  ),
              ],
            ),
    );
  }
}
