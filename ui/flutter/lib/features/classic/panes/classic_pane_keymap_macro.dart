import 'dart:async';
import 'dart:convert';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/widgets.dart';
import 'package:fluent_ui/fluent_ui.dart' as win;

import '../../../backend.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../state/classic_format.dart';
import '../state/classic_icons.dart';
import '../state/classic_keymap_store.dart';
import '../state/classic_receipts.dart';
import '../state/classic_tokens.dart';
import 'classic_keymap_dialogs.dart';
import 'classic_pane_keymap.dart';
import 'classic_pane_parts.dart';

/// Macro list, quick step editor & trigger key binder (`pane-keymap-macro.js`).
class ClassicPaneKeymapMacro extends StatefulWidget {
  const ClassicPaneKeymapMacro({
    super.key,
    required this.svc,
    required this.inst,
    this.inline = false,
  });

  final ClassicPaneServices svc;
  final Json inst;
  final bool inline;

  @override
  State<ClassicPaneKeymapMacro> createState() =>
      _ClassicPaneKeymapMacroState();
}

class _ClassicPaneKeymapMacroState extends State<ClassicPaneKeymapMacro> {
  static const List<String> _phases = ['onPress', 'onRelease'];
  static const int _mostSteps = 256;

  String _was = '';
  Completer<bool>? _upgrading;
  String? _recordingMacroId;
  String _bad = '';
  final Set<String> _openMacros = {};

  int get _index => widget.inst['index'] as int;
  ClassicKeymapInstance get _k => widget.svc.keymap.keymapOf(_index);

  @override
  void initState() {
    super.initState();
    widget.svc.keymap.addListener(_onKeymapChanged);
    _was = _how(widget.inst);
    unawaited(_k.read());
  }

  @override
  void didUpdateWidget(covariant ClassicPaneKeymapMacro oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.inst['index'] != widget.inst['index']) {
      _completeUpgrade(false);
      _recordingMacroId = null;
      _bad = '';
      _openMacros.clear();
      _was = _how(widget.inst);
      unawaited(_k.read());
    } else {
      final now = _how(widget.inst);
      if (_was.isNotEmpty && _was != now) {
        unawaited(_k.read());
      }
      _was = now;
    }
  }

  @override
  void dispose() {
    _completeUpgrade(false);
    widget.svc.keymap.removeListener(_onKeymapChanged);
    super.dispose();
  }

  void _onKeymapChanged() {
    if (mounted) setState(() {});
  }

  String _how(Json inst) =>
      '${inst['status']},${inst['window']},${inst['pid']}';

  void _completeUpgrade(bool answer) {
    final c = _upgrading;
    if (c != null && !c.isCompleted) {
      c.complete(answer);
    }
    _upgrading = null;
  }

  Future<T?> _attempt<T>(
    Future<T> Function() fn, {
    void Function(Object err)? onError,
  }) async {
    try {
      return await fn();
    } catch (e) {
      if (mounted) {
        final l10n = AppLocalizations.of(context);
        if (onError != null) {
          onError(e);
        } else {
          widget.svc.toasts.toastError(l10n, e);
        }
      }
      return null;
    }
  }

  VoidCallback _undoing(Future<dynamic> Function() fn) => () {
        unawaited(
          _attempt(() async {
            try {
              await fn();
            } on Problem catch (e) {
              if (e.code != 'moved') rethrow;
              if (mounted) {
                final l10n = AppLocalizations.of(context);
                widget.svc.toasts.show(
                  l10n,
                  k: 'info',
                  title: l10n.clKeymapUnmoved,
                );
              }
            }
          }),
        );
      };

  void _told(String icon, String title, {VoidCallback? undo}) {
    if (!mounted) return;
    final l10n = AppLocalizations.of(context);
    widget.svc.notices.tell(
      l10n,
      tone: 'ok',
      icon: icon,
      title: title,
      acts: [
        if (undo != null)
          ClassicReceiptAction(text: l10n.clActUndo, run: undo),
      ],
    );
  }

  Future<({Json before, Json after})?> _writeMacroDoc(
    Json? Function(Json doc) change,
  ) async {
    final doc = _k.doc;
    if (doc == null) return null;
    final needsUpgrade = doc['schemaVersion'] != 2;
    if (needsUpgrade) {
      final c = Completer<bool>();
      setState(() => _upgrading = c);
      final go = await c.future;
      if (mounted) setState(() {});
      if (!go) return null;
    }
    return _k.write(
      (cur) => change(
        cur['schemaVersion'] == 2
            ? cur
            : {...cur, 'schemaVersion': 2, 'macros': const <dynamic>[]},
      ),
      upgrade: needsUpgrade,
    );
  }

  Future<void> _alter(Json from, Json to, String icon, String title) =>
      _attempt(() async {
        final undo = await ClassicKeymapStore.trade(_k, 'macros', from, to);
        _told(icon, title, undo: _undoing(undo));
      });

  List<Json> _stepsOf(Json m) => [
        for (final p in _phases) ...rows(m[p]),
      ];

  List<Json> _keysIn(Json? profile, Json m) => profile == null
      ? const []
      : [
          for (final b in rows(profile['bindings']))
            if (obj(b['action'])['macroId'] == m['id']) b,
        ];

  String _place(Json s) {
    String pct(List pt) => pt
        .map((v) => '${(((v as num).toDouble() * 1000).round() / 10)}%')
        .join(', ');
    if (s['point'] is List) return pct(s['point'] as List);
    if (s['from'] is List && s['to'] is List) {
      return '${pct(s['from'] as List)} → ${pct(s['to'] as List)}';
    }
    return '';
  }

  Future<void> _rekey(Json from, Json to, String title) => _attempt(() async {
        final undo = await ClassicKeymapStore.trade(_k, 'profiles', from, to);
        _told('keymap', title, undo: _undoing(undo));
      });

  Future<void> _bind(Json m, String code, List<String> modifiers) async {
    final l10n = AppLocalizations.of(context);
    final use = ClassicKeymapStore.inUse(_k.doc);
    if (use == null) return;
    final trigger = classicMacroTrigger(m, code, modifiers);
    if (trigger == null) {
      setState(() => _bad = classicWheel(code) ? l10n.clMacroHoldKey : l10n.clMacroBadKey);
      return;
    }
    if ((classicWheel(code) && !_k.canWheelAim()) ||
        (classicExtendedKey(code) && !_k.canExtendedKeys()) ||
        (trigger['type'] == 'modifier' && !_k.canControls())) {
      setState(() => _bad = l10n.clKeymapOldWin);
      return;
    }
    final keyName = classicKeyLabel(l10n, trigger);
    final mine = _keysIn(use, m);
    final bindings = rows(use['bindings'])..removeWhere(mine.contains);
    final other = classicTakenBy({'bindings': bindings}, trigger);
    if (other != null) {
      setState(() {
        _bad = obj(other['action'])['type'] == 'macroRef'
            ? l10n.clMacroUsed(keyName)
            : l10n.clMacroUsedKey(keyName);
      });
      return;
    }
    if (mine.length == 1 &&
        obj(mine.single['trigger'])['mode'] == trigger['mode'] &&
        classicTakenBy({'bindings': mine}, trigger) != null) {
      return;
    }
    if (bindings.length >= _mostSteps) {
      setState(() => _bad = l10n.clMacroFullKeys);
      return;
    }
    bindings.add({
      'id': classicUuid(),
      'trigger': trigger,
      'action': {'type': 'macroRef', 'macroId': m['id']},
    });
    final to = {...use, 'bindings': bindings};
    await _rekey(use, to, l10n.clMacroBound(val(m['name']), keyName));
  }

  Future<void> _unbind(Json m) async {
    final l10n = AppLocalizations.of(context);
    final use = ClassicKeymapStore.inUse(_k.doc);
    if (use == null) return;
    final mine = _keysIn(use, m);
    final to = {
      ...use,
      'bindings': [
        for (final b in rows(use['bindings']))
          if (!mine.contains(b)) b,
      ],
    };
    await _rekey(use, to, l10n.clMacroUnbound(val(m['name'])));
  }

  Future<void> _addMacros(
    List<Json> wanted,
    String Function(List<Json> made) said,
  ) =>
      _attempt(() async {
        final ids = <String>[];
        final done = await _writeMacroDoc((doc) {
          ids.clear();
          final all = List<Json>.from(rows(doc['macros']));
          for (final m in wanted) {
            final id = classicUuid();
            ids.add(id);
            final copy = obj(jsonDecode(jsonEncode(m)));
            copy['id'] = id;
            copy['name'] = ClassicKeymapStore.freeName(val(m['name']), all);
            all.add(copy);
          }
          if (all.length > ClassicKeymapStore.most) return null;
          return {...doc, 'macros': all};
        });
        if (done == null) return;
        final afterMacros = rows(done.after['macros']);
        final made = [
          for (final id in ids) ?ClassicKeymapStore.byId(afterMacros, id),
        ];
        if (made.isNotEmpty) {
          _told(
            'bolt',
            said(made),
            undo: _undoing(
              () => _k.write(ClassicKeymapStore.without(const [], made)),
            ),
          );
          if (mounted) setState(() => _openMacros.add(ids.first));
        }
      });

  Future<void> _blank() {
    final l10n = AppLocalizations.of(context);
    final doc = _k.doc;
    final use = ClassicKeymapStore.inUse(doc);
    final ref = ClassicKeymapStore.reference(obj(widget.inst['config']));
    final vp = use?['viewport'] ??
        {
          'displayId': 0,
          'width': ref.width,
          'height': ref.height,
          'rotation': ref.rotation,
        };
    final count = rows(doc?['macros']).length;
    return _addMacros(
      [
        {
          'name': l10n.clMacroNewName(count + 1),
          'viewport': vp,
          'mode': 'once',
          'reentry': 'ignore',
          'onPress': [classicNewMacroStep()],
        },
      ],
      (l) => l10n.clMacroMade(val(l.first['name'])),
    );
  }

  Future<void> _remove(Json m) => _attempt(() async {
        final l10n = AppLocalizations.of(context);
        final doc = _k.doc!;
        final macros = rows(doc['macros']);
        final at = macros.indexWhere((x) => x['id'] == m['id']);
        final had = ClassicKeymapStore.usersOf(doc, m);
        final rest = [
          for (final p in had)
            {
              ...p,
              'bindings': [
                for (final b in rows(p['bindings']))
                  if (obj(b['action'])['macroId'] != m['id']) b,
              ],
            },
        ];

        List<Json>? changeList(
          List<Json> list,
          List<Json> from,
          List<Json> to,
        ) {
          if (!from.every(
            (p) => ClassicKeymapStore.same(
              ClassicKeymapStore.byId(list, val(p['id'])),
              p,
            ),
          )) {
            return null;
          }
          return [
            for (final p in list)
              ClassicKeymapStore.byId(to, val(p['id'])) ?? p,
          ];
        }

        final res = await _k.write((cur) {
          final curMacros = rows(cur['macros']);
          if (!ClassicKeymapStore.same(
                ClassicKeymapStore.byId(curMacros, val(m['id'])),
                m,
              ) ||
              ClassicKeymapStore.usersOf(cur, m).length != had.length) {
            return null;
          }
          final profiles = changeList(rows(cur['profiles']), had, rest);
          if (profiles == null) return null;
          return {
            ...cur,
            'profiles': profiles,
            'macros': [
              for (final x in curMacros)
                if (x['id'] != m['id']) x,
            ],
          };
        });
        _told(
          'trash',
          l10n.clDoneDeleted(val(m['name'])),
          undo: _undoing(
            () => _k.write((cur) {
              final curMacros = rows(cur['macros']);
              if (ClassicKeymapStore.byId(curMacros, val(m['id'])) != null ||
                  curMacros.any((x) => x['name'] == m['name'])) {
                return null;
              }
              final profiles = changeList(
                rows(cur['profiles']),
                [
                  for (final p in had)
                    ?ClassicKeymapStore.byId(
                      rows(res.after['profiles']),
                      val(p['id']),
                    ),
                ],
                had,
              );
              if (profiles == null) return null;
              final nextMacros = List<Json>.from(curMacros)
                ..insert(at.clamp(0, curMacros.length), m);
              return {...cur, 'profiles': profiles, 'macros': nextMacros};
            }),
          ),
        );
      });

  Future<void> _pickAndImport() async {
    final l10n = AppLocalizations.of(context);
    final f = await openFile(
      acceptedTypeGroups: const [
        XTypeGroup(label: 'JSON', extensions: ['json']),
      ],
    );
    if (f == null || !mounted) return;
    setState(() => _bad = '');
    try {
      final bytes = await f.readAsBytes();
      if (bytes.length > ClassicKeymapStore.maxFileBytes) {
        throw l10n.clKeymapBig;
      }
      final res = obj(await widget.svc.store.api!.previewNativeKeymap(bytes));
      if (!mounted) return;
      final cap =
          ClassicKeymapStore.most - rows(_k.doc?['macros']).length;
      final wanted = await showClassicChooseMacrosDialog(
        context: context,
        svc: widget.svc,
        macros: rows(res['macros']),
        profiles: rows(res['profiles']),
        capacity: cap,
      );
      if (wanted.isNotEmpty) {
        await _addMacros(wanted, (_) => l10n.clMacroAdded);
      }
    } on Problem catch (e) {
      if (mounted) widget.svc.toasts.toastError(l10n, e);
    } catch (e) {
      if (mounted) setState(() => _bad = e.toString());
    }
  }

  Future<void> _openEditor([String? startId]) async {
    final l10n = AppLocalizations.of(context);
    await _k.look();
    if (!mounted || _k.doc == null) return;
    final saved = _k.doc!;
    final ref = ClassicKeymapStore.reference(obj(widget.inst['config']));
    final vp = obj(ClassicKeymapStore.inUse(saved)?['viewport']).isNotEmpty
        ? obj(ClassicKeymapStore.inUse(saved)!['viewport'])
        : {
            'displayId': 0,
            'width': ref.width,
            'height': ref.height,
            'rotation': ref.rotation,
          };
    await showClassicMacroLibraryDialog(
      context: context,
      svc: widget.svc,
      index: _index,
      startMacroId: startId,
      saved: saved,
      viewport: vp,
      writable: _k.canMacro(false, false),
      releaseWritable: _k.canMacro(true, false),
      onSave: (doc) async {
        final upgrade = saved['schemaVersion'] != 2;
        if (upgrade) {
          final ok = await showClassicConfirmDialog(
            context: context,
            svc: widget.svc,
            message: l10n.clKeymapUpgrade,
            confirmLabel: l10n.clKeymapUpgradeYes,
          );
          if (!ok) return false;
        }
        await _k.save(doc, upgrade: upgrade);
        if (mounted) {
          widget.svc.toasts.show(l10n, k: 'ok', title: l10n.clSaveOk);
        }
        return true;
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = ClassicTokensScope.of(context);
    final inst = widget.inst;
    final doc = _k.doc;
    final gateClosed = ClassicGate.isClosed(widget.svc, inst, 'on');
    final noWindow = !gateClosed && ClassicPaneKeymap.isBare(inst);
    final can = doc != null && _k.canMacro();
    final known = doc != null && _k.caps != null;
    final holdsOff = !(can && !gateClosed && !noWindow);
    final holdsWhy =
        (gateClosed || noWindow) ? l10n.clMacroNeedWin : l10n.clMacroOldWin;

    if (holdsOff && _recordingMacroId != null) {
      _recordingMacroId = null;
    }

    final allMacros = rows(doc?['macros']);
    final full = allMacros.length >= ClassicKeymapStore.most;
    final use = ClassicKeymapStore.inUse(doc);

    final body = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (gateClosed)
            ClassicGate(
              svc: widget.svc,
              inst: inst,
              need: 'on',
              text: l10n.clMacroNeedWin,
            ),
          if (noWindow)
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: tokens.well,
                borderRadius: BorderRadius.circular(14),
                border: tokens.highContrast ? Border.all(color: tokens.line) : null,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    l10n.clCardBare,
                    textAlign: TextAlign.center,
                    style: tokens.textStyle(size: 13.5),
                  ),
                  const SizedBox(height: 11),
                  ClassicButton(
                    label: l10n.clActWin,
                    variant: ClassicButtonVariant.primary,
                    wide: true,
                    onTap: () => unawaited(
                      widget.svc.actions.showWindow(context, _index),
                    ),
                  ),
                ],
              ),
            ),
          if (!gateClosed && !noWindow && known && !can)
            Container(
              constraints: const BoxConstraints(minHeight: 52),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: tokens.warnTint,
                borderRadius: BorderRadius.circular(14),
                border: tokens.highContrast ? Border.all(color: tokens.line) : null,
              ),
              child: Row(
                children: [
                  Container(
                    width: 9,
                    height: 9,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: tokens.warnDot,
                    ),
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Text(
                      l10n.clMacroOldWin,
                      style: tokens.textStyle(size: 14, weight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ),
          if (doc == null) ...[
            if (!gateClosed && !noWindow)
              ClassicMeter(progress: classicRoamingProgress()),
          ] else ...[
            ClassicSection(
              children: [
                if (allMacros.isEmpty && tokens.isFluent)
                  Row(children: [
                    Icon(win.FluentIcons.lightning_bolt, size: 16, color: tokens.ink2),
                    const SizedBox(width: 10),
                    Expanded(child: Text(l10n.clMacroNone, style: tokens.textStyle(size: 14))),
                  ])
                else if (allMacros.isEmpty)
                  ClassicTip(l10n.clMacroNone)
                else
                  for (var i = 0; i < allMacros.length; i++)
                    _buildMacroRow(
                      l10n,
                      tokens,
                      doc,
                      allMacros[i],
                      use,
                      holdsOff,
                      holdsWhy,
                      full,
                      showDivider: i > 0,
                    ),
                if (_bad.isNotEmpty) ClassicTip(_bad, tone: 'bad'),
              ],
            ),
            ClassicSection(
              title: widget.inline ? '' : l10n.clMacroAdd,
              children: [
                if (tokens.isFluent)
                  Wrap(spacing: 8, runSpacing: 8, children: [
                    if (widget.inline)
                      ClassicButton(
                        label: l10n.clMacroEditor,
                        iconName: 'pen',
                        tooltip: l10n.clMacroEditorNote,
                        variant: ClassicButtonVariant.primary,
                        onTap: () => unawaited(_openEditor()),
                      ),
                    if (!widget.inline || !holdsOff) ...[
                    ClassicButton(
                      label: l10n.clMacroBlank,
                      iconName: 'plus',
                      disabled: holdsOff || full,
                      tooltip: holdsOff ? holdsWhy : (full ? l10n.clMacroFull : ''),
                      onTap: () => unawaited(_blank()),
                    ),
                    ClassicButton(
                      label: l10n.clKeymapFile,
                      iconName: 'import',
                      disabled: holdsOff || full,
                      tooltip: holdsOff ? holdsWhy : (full ? l10n.clMacroFull : ''),
                      onTap: () => unawaited(_pickAndImport()),
                    ),
                    ],
                  ])
                else ...[
                ClassicEntryRow(
                  label: l10n.clMacroBlank,
                  trailingIcon: '',
                  disabled: holdsOff || full,
                  tooltip: holdsOff ? holdsWhy : (full ? l10n.clMacroFull : ''),
                  onTap: () => unawaited(_blank()),
                ),
                ClassicEntryRow(
                  label: l10n.clKeymapFile,
                  trailingIcon: '',
                  showDivider: true,
                  disabled: holdsOff || full,
                  tooltip: holdsOff ? holdsWhy : (full ? l10n.clMacroFull : ''),
                  onTap: () => unawaited(_pickAndImport()),
                ),
                ],
                if (_upgrading != null)
                  ClassicQuestion(
                    text: l10n.clKeymapUpgrade,
                    yesLabel: l10n.clKeymapUpgradeYes,
                    disabled: holdsOff,
                    onCancel: () {
                      _completeUpgrade(false);
                      setState(() {});
                    },
                    onConfirm: () {
                      _completeUpgrade(true);
                      setState(() {});
                    },
                  ),
              ],
            ),
            if (widget.inline && use != null)
              ClassicTip(l10n.clMacroTipOf(val(use['name'])))
            else if (!widget.inline)
            ClassicSection(
              children: [
                ClassicEntryRow(
                  iconName: 'pen',
                  label: l10n.clMacroEditor,
                  note: l10n.clMacroEditorNote,
                  onTap: () => unawaited(_openEditor()),
                ),
                ClassicTip(
                  use != null
                      ? l10n.clMacroTipOf(val(use['name']))
                      : l10n.clMacroTip,
                ),
              ],
            ),
          ],
        ],
      );
    if (widget.inline) return body;
    return ClassicPaneScaffold(
      svc: widget.svc,
      title: l10n.clPageMacro,
      onEscape: () {
        if (_upgrading != null) {
          _completeUpgrade(false);
          setState(() {});
          return true;
        }
        return false;
      },
      body: body,
    );
  }

  Widget _buildMacroRow(
    AppLocalizations l10n,
    ClassicTokens tokens,
    Json doc,
    Json m,
    Json? use,
    bool holdsOff,
    String holdsWhy,
    bool full, {
    required bool showDivider,
  }) {
    final mid = val(m['id']);
    final isOpen = _openMacros.contains(mid);
    final allSteps = _stepsOf(m);
    final others = ClassicKeymapStore.usersOf(doc, m)
        .where((p) => p['id'] != use?['id'])
        .toList();
    final bound = _keysIn(use, m)
        .map((b) => classicKeyLabel(l10n, obj(b['trigger'])))
        .join(ClassicFormat.enumComma(l10n));
    final noKey = holdsOff
        ? holdsWhy
        : use == null
            ? l10n.clMacroNoScheme
            : !classicMacroCompatible(
                obj(use['viewport']),
                obj(m['viewport']),
              )
                ? l10n.clMacroOtherView(val(use['name']))
                : '';
    final fingers = allSteps.any((s) => ((s['slot'] as num?) ?? 0) > 0);

    return Container(
      decoration: showDivider
          ? BoxDecoration(border: Border(top: BorderSide(color: tokens.line)))
          : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => setState(() {
                    if (isOpen) {
                      _openMacros.remove(mid);
                    } else {
                      _openMacros.add(mid);
                    }
                  }),
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 46),
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                val(m['name']),
                                style: tokens.textStyle(size: 13.5),
                              ),
                              Text(
                                classicMacroInfo(l10n, m),
                                style: tokens.textStyle(
                                  size: 12,
                                  color: tokens.ink3,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 6),
                        AnimatedRotation(
                          turns: isOpen ? 0.5 : 0.0,
                          duration: MediaQuery.disableAnimationsOf(context)
                              ? Duration.zero
                              : ClassicTokens.tMicro,
                          curve: ClassicTokens.ease,
                          child: ClassicIcon(
                            'chevron',
                            size: 19,
                            color: tokens.ink3,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              _MacroKeyCaptureButton(
                l10n: l10n,
                bound: bound,
                disabledReason: noKey,
                listening: _recordingMacroId == mid,
                onListeningChanged: (yes) => setState(() {
                  _recordingMacroId =
                      yes ? mid : (_recordingMacroId == mid ? null : _recordingMacroId);
                  if (yes) _bad = '';
                }),
                onFeedback: (message) => setState(() => _bad = message ?? ''),
                onDone: (code, mods) => unawaited(_bind(m, code, mods)),
              ),
            ],
          ),
          if (isOpen)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (others.isNotEmpty)
                    ClassicTip(
                      l10n.clMacroAlso(
                        others
                            .map((p) => val(p['name']))
                            .join(ClassicFormat.enumComma(l10n)),
                      ),
                      top: 0,
                    ),
                  for (final phase in _phases)
                    if (rows(m[phase]).isNotEmpty) ...[
                      if (m['onRelease'] != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 4, bottom: 2),
                          child: Text(
                            phase == 'onPress'
                                ? l10n.clMacroOnPress
                                : l10n.clMacroOnRelease,
                            style: tokens.textStyle(size: 12, color: tokens.ink3),
                          ),
                        ),
                      for (var at = 0; at < rows(m[phase]).length; at++)
                        () {
                          final phaseSteps = rows(m[phase]);
                          final s = phaseSteps[at];
                          final op = val(s['op']);
                          final opName = switch (op) {
                            'systemKey' => s['key'] == 'HOME'
                                ? l10n.clStageHome
                                : l10n.clActBack,
                            'tap' => l10n.clMacroTap,
                            'wait' => l10n.clMacroWait,
                            'hold' => l10n.clMacroHold,
                            'swipe' => l10n.clMacroSwipe,
                            'touchDown' => l10n.clMacroTouchDown,
                            'touchMove' => l10n.clMacroTouchMove,
                            'touchUp' => l10n.clMacroTouchUp,
                            'releaseMacroTouches' => l10n.clMacroReleaseAll,
                            _ => op,
                          };
                          final noteParts = <String>[
                            if (fingers && s.containsKey('slot'))
                              l10n.clMacroFinger((s['slot'] as num).toInt()),
                            if (_place(s).isNotEmpty) _place(s),
                          ];
                          final note = noteParts.join(ClassicFormat.comma(l10n));
                          final ms = s['durationMs'];
                          return Container(
                            constraints: const BoxConstraints(minHeight: 40),
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            child: Row(
                              children: [
                                SizedBox(
                                  width: 18,
                                  child: Text(
                                    '${at + 1}',
                                    textAlign: TextAlign.center,
                                    style: tokens.textStyle(
                                      size: 12,
                                      color: tokens.ink3,
                                      tabular: true,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        opName,
                                        style: tokens.textStyle(size: 13.5),
                                      ),
                                      if (note.isNotEmpty)
                                        Text(
                                          note,
                                          style: tokens.textStyle(
                                            size: 12,
                                            color: tokens.ink3,
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                                if (ms is num && ms > 0) ...[
                                  const SizedBox(width: 8),
                                  Text(
                                    l10n.clMacroMs(ms.toInt()),
                                    style: tokens.textStyle(
                                      size: 12.5,
                                      color: tokens.ink2,
                                      tabular: true,
                                    ),
                                  ),
                                ],
                                const SizedBox(width: 4),
                                ClassicIconButton(
                                  iconName: 'x',
                                  tooltip: holdsOff
                                      ? holdsWhy
                                      : l10n.clMacroDrop,
                                  size: 28,
                                  iconSize: 14,
                                  disabled: holdsOff || phaseSteps.length == 1,
                                  onTap: () {
                                    final nextPhase = List<Json>.from(phaseSteps)
                                      ..removeAt(at);
                                    unawaited(
                                      _alter(
                                        m,
                                        {...m, phase: nextPhase},
                                        'undo',
                                        l10n.clMacroDropped(at + 1),
                                      ),
                                    );
                                  },
                                ),
                              ],
                            ),
                          );
                        }(),
                    ],
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      ClassicButton(
                        label: l10n.clMacroAddStep,
                        small: true,
                        disabled: holdsOff || allSteps.length >= _mostSteps,
                        tooltip: holdsOff ? holdsWhy : '',
                        onTap: () {
                          final phase =
                              m['onRelease'] != null ? 'onRelease' : 'onPress';
                          final cur = rows(m[phase]);
                          unawaited(
                            _attempt(
                              () => _k.write(
                                ClassicKeymapStore.swap('macros', m, {
                                  ...m,
                                  phase: [...cur, classicNewMacroStep()],
                                }),
                              ),
                            ),
                          );
                        },
                      ),
                      ClassicButton(
                        label: l10n.clMacroEditIn,
                        small: true,
                        onTap: () => unawaited(_openEditor(mid)),
                      ),
                      if (bound.isNotEmpty)
                        ClassicButton(
                          label: l10n.clMacroUnbind,
                          small: true,
                          disabled: holdsOff,
                          tooltip: holdsOff ? holdsWhy : '',
                          onTap: () => unawaited(_unbind(m)),
                        ),
                      ClassicButton(
                        label: l10n.clActCopy,
                        small: true,
                        disabled: holdsOff || full,
                        tooltip:
                            holdsOff ? holdsWhy : (full ? l10n.clMacroFull : ''),
                        onTap: () => unawaited(
                          _addMacros(
                            [m],
                            (l) => l10n.clDoneClone(val(l.first['name'])),
                          ),
                        ),
                      ),
                      ClassicButton(
                        label: l10n.clKeymapExp,
                        small: true,
                        onTap: () => unawaited(
                          _attempt(() async {
                            final bytes = await _k.exported(macro: mid);
                            if (!mounted) return;
                            final fname = ClassicKeymapStore.fileName(
                              val(m['name']),
                              'macro',
                            );
                            await classicSaveJsonFile(
                              context,
                              widget.svc,
                              bytes,
                              fname,
                              toastTitle: l10n.clKeymapExported(val(m['name'])),
                            );
                          }),
                        ),
                      ),
                      ClassicButton(
                        label: l10n.clActDel,
                        small: true,
                        variant: ClassicButtonVariant.alarm,
                        disabled: holdsOff,
                        tooltip: holdsOff ? holdsWhy : '',
                        onTap: () => unawaited(_remove(m)),
                      ),
                    ],
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _MacroKeyCaptureButton extends StatefulWidget {
  const _MacroKeyCaptureButton({
    required this.l10n,
    required this.bound,
    required this.disabledReason,
    required this.listening,
    required this.onListeningChanged,
    required this.onFeedback,
    required this.onDone,
  });

  final AppLocalizations l10n;
  final String bound;
  final String disabledReason;
  final bool listening;
  final ValueChanged<bool> onListeningChanged;
  final ValueChanged<String?> onFeedback;
  final void Function(String code, List<String> modifiers) onDone;

  @override
  State<_MacroKeyCaptureButton> createState() => _MacroKeyCaptureButtonState();
}

class _MacroKeyCaptureButtonState extends State<_MacroKeyCaptureButton> {
  final FocusNode _focus = FocusNode();
  final _capture = ClassicMacroCapture();
  bool _hovered = false;

  @override
  void initState() {
    super.initState();
    _focus.addListener(() {
      if (!_focus.hasFocus && widget.listening) {
        _cancel();
      }
    });
  }

  @override
  void didUpdateWidget(_MacroKeyCaptureButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.listening) {
      _capture.clear();
    }
  }

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  void _cancel() {
    _capture.clear();
    widget.onListeningChanged(false);
  }

  @override
  Widget build(BuildContext context) {
    final tokens = ClassicTokensScope.of(context);
    final disabled = widget.disabledReason.isNotEmpty;
    final label = widget.listening
        ? (_capture.code != null
            ? classicKeyLabel(widget.l10n, {
                'code': _capture.code,
                'modifiers': _capture.mods,
              })
            : widget.l10n.clMacroRec)
        : (widget.bound.isNotEmpty ? widget.bound : widget.l10n.clMacroBind);

    return Focus(
      focusNode: _focus,
      onKeyEvent: (_, event) {
        if (!widget.listening) return KeyEventResult.ignored;
        _capture.handle(event, widget.l10n, widget.onFeedback, (code, mods) {
          _cancel();
          widget.onDone(code, mods);
        });
        return KeyEventResult.handled;
      },
      child: MouseRegion(
        cursor:
            disabled ? SystemMouseCursors.basic : SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: GestureDetector(
          onTap: disabled
              ? null
              : () {
                  if (widget.listening) {
                    _cancel();
                  } else {
                    _focus.requestFocus();
                    widget.onListeningChanged(true);
                  }
                },
          child: Opacity(
            opacity: disabled ? 0.5 : 1.0,
            child: Container(
              constraints: const BoxConstraints(
                minWidth: 34,
                maxWidth: 132,
                minHeight: 30,
              ),
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
              decoration: BoxDecoration(
                color: _hovered && !disabled ? tokens.well2 : tokens.well,
                borderRadius: BorderRadius.circular(9),
                border: Border.all(
                  color: widget.listening ? tokens.coral : tokens.line,
                  width: widget.listening ? 2 : 1,
                ),
              ),
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: tokens.textStyle(
                  size: 12.5,
                  weight: (widget.bound.isEmpty && !widget.listening)
                      ? FontWeight.w400
                      : FontWeight.w600,
                  color: widget.listening
                      ? tokens.coralInk
                      : (widget.bound.isEmpty ? tokens.ink2 : tokens.ink),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
