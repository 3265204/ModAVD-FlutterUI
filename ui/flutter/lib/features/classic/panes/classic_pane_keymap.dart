import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/widgets.dart';

import '../../../backend.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../state/classic_format.dart';
import '../state/classic_icons.dart';
import '../state/classic_keymap_store.dart';
import '../state/classic_pane_controller.dart';
import '../state/classic_receipts.dart';
import '../state/classic_tokens.dart';
import 'classic_keymap_dialogs.dart';
import '../../keymap/recordings.dart';
import 'classic_pane_parts.dart';

class _KeymapStateBanner {
  const _KeymapStateBanner({
    required this.tone,
    required this.title,
    this.text = '',
  });

  final String tone; // ok | warn | idle
  final String title;
  final String text;
}

class _CheckingFile {
  const _CheckingFile({
    required this.bytes,
    required this.profiles,
    required this.macros,
    required this.schemaVersion,
    this.over,
    required this.said,
    required this.upgrade,
  });

  final Uint8List bytes;
  final List<Json> profiles;
  final List<Json> macros;
  final int schemaVersion;
  final Json? over;
  final String Function(String name) said;
  final bool upgrade;
}

/// Key mapping pane (`pane-keymap.js` + `keymap-parts.js`).
class ClassicPaneKeymap extends StatefulWidget {
  const ClassicPaneKeymap({
    super.key,
    required this.svc,
    required this.inst,
  });

  final ClassicPaneServices svc;
  final Json inst;

  static bool isBare(Json inst) =>
      inst['status'] == 'online' && inst['window'] == false;

  @override
  State<ClassicPaneKeymap> createState() => _ClassicPaneKeymapState();
}

class _ClassicPaneKeymapState extends State<ClassicPaneKeymap> {
  String _openedId = '';
  String _doing = ''; // '' | 'rename' | 'frame' | 'delete'
  String _restoring = ''; // '' | 'v1' | 'off'
  _CheckingFile? _checking;
  bool _importing = false;
  String _wasHow = '';
  String _addBad = '';
  String _nameBad = '';
  String _frameBad = '';

  // Copy from another instance state
  bool _othersOpen = false;
  String _otherInst = '';
  Json? _otherDoc;
  String _otherProfile = '';
  int _otherAsked = 0;
  String _otherBad = '';

  final TextEditingController _nameCtrl = TextEditingController();
  final TextEditingController _wCtrl = TextEditingController();
  final TextEditingController _hCtrl = TextEditingController();
  final FocusNode _nameFocus = FocusNode();
  final FocusNode _wFocus = FocusNode();
  int _frameRotation = 0;

  int get _index => widget.inst['index'] as int;
  ClassicKeymapInstance get _k => widget.svc.keymap.keymapOf(_index);
  bool get _isNext => widget.inst['engine'] == 'next';

  static bool isBare(Json inst) => ClassicPaneKeymap.isBare(inst);

  @override
  void initState() {
    super.initState();
    widget.svc.keymap.addListener(_onKeymapChanged);
    _wasHow = _how(widget.inst);
    unawaited(_k.read());
  }

  @override
  void didUpdateWidget(covariant ClassicPaneKeymap oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.inst['index'] != widget.inst['index']) {
      _openedId = '';
      _doing = '';
      _restoring = '';
      _checking = null;
      _addBad = '';
      _othersOpen = false;
      _wasHow = _how(widget.inst);
      unawaited(_k.read());
    } else {
      final nowHow = _how(widget.inst);
      if (_wasHow.isNotEmpty && _wasHow != nowHow) {
        unawaited(_k.read());
      }
      _wasHow = nowHow;
    }
  }

  @override
  void dispose() {
    widget.svc.keymap.removeListener(_onKeymapChanged);
    _nameCtrl.dispose();
    _wCtrl.dispose();
    _hCtrl.dispose();
    _nameFocus.dispose();
    _wFocus.dispose();
    super.dispose();
  }

  void _onKeymapChanged() {
    if (mounted) setState(() {});
  }

  String _how(Json inst) =>
      '${inst['status']},${inst['window']},${inst['pid']}';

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

  void _told(
    String icon,
    String title, {
    VoidCallback? undo,
    String tone = 'ok',
    String slot = '',
  }) {
    if (!mounted) return;
    final l10n = AppLocalizations.of(context);
    widget.svc.notices.tell(
      l10n,
      tone: tone,
      icon: icon,
      title: title,
      slot: slot,
      acts: [
        if (undo != null)
          ClassicReceiptAction(text: l10n.clActUndo, run: undo),
      ],
    );
  }

  _KeymapStateBanner _stateOf(
    AppLocalizations l10n,
    ClassicKeymapInstance k,
    Json inst,
  ) {
    final doc = k.doc;
    final caps = k.caps;
    final use = ClassicKeymapStore.inUse(doc);
    final run = caps?['source'] == 'live' && caps?['runtime'] is Json
        ? obj(caps?['runtime'])
        : null;
    _KeymapStateBanner wrong(String text, String title) =>
        _KeymapStateBanner(tone: 'warn', title: title, text: text);
    final drawn = run != null && run['state'] == 'active'
        ? ClassicKeymapStore.byId(
            rows(doc?['profiles']),
            val(run['activeProfileId']),
          )
        : null;
    if (use == null) {
      return drawn != null
          ? wrong(l10n.clKeymapStill(val(drawn['name'])), l10n.clKeymapOff)
          : _KeymapStateBanner(tone: 'idle', title: l10n.clKeymapOff);
    }
    final name = ClassicFormat.quote(l10n, val(use['name']));
    if (!_isNext && ClassicKeymapStore.usesCursorSwipe(use)) {
      return wrong(l10n.clKeymapLockedOld, name);
    }
    if (inst['status'] != 'online') {
      return _KeymapStateBanner(
        tone: 'idle',
        title: name,
        text: l10n.clKeymapBoot,
      );
    }
    if (isBare(inst)) {
      return _KeymapStateBanner(
        tone: 'idle',
        title: name,
        text: l10n.clKeymapWinLater,
      );
    }
    final good = _KeymapStateBanner(
      tone: 'ok',
      title: l10n.clKeymapUsing(val(use['name'])),
      text: l10n.clKeymapKeys(rows(use['bindings']).length),
    );
    if (!_isNext || k.applied) return good;
    if (run == null) {
      if (caps != null &&
          caps['source'] != 'offline' &&
          (ClassicKeymapStore.needsLiveSelection(use) ||
              ClassicKeymapStore.usesMacros(use))) {
        return wrong(l10n.clKeymapOldWin, name);
      }
      return _KeymapStateBanner(
        tone: 'idle',
        title: name,
        text: l10n.clKeymapUnsure,
      );
    }
    if (run['state'] == 'active') {
      return wrong(
        drawn != null && drawn['id'] != use['id']
            ? l10n.clKeymapStill(val(drawn['name']))
            : l10n.clKeymapLater,
        name,
      );
    }
    final rState = val(run['state']);
    final msg = switch (rState) {
      'unsupported' => l10n.clKeymapOldWin,
      'loading' => l10n.clKeymapRunLoading,
      'disabled' => l10n.clKeymapRunDisabled,
      'paused' => l10n.clKeymapRunPaused,
      'guest_stopped' => l10n.clKeymapRunGuestStopped,
      'editing' => l10n.clKeymapRunEditing,
      'text_input' || 'text' => l10n.clKeymapRunText,
      'incompatible' => l10n.clKeymapRunIncompatible,
      'unavailable' => l10n.clKeymapRunUnavailable,
      _ => l10n.clKeymapUnsure,
    };
    return wrong(msg, name);
  }

  bool get _cleared {
    final doc = _k.doc;
    if (doc == null) return false;
    return doc['enabled'] != true &&
        _isNext &&
        ClassicKeymapStore.needsLiveSelection(
          ClassicKeymapStore.byId(
            rows(doc['profiles']),
            val(doc['activeProfileId']),
          ),
        );
  }

  bool get _hasWindow =>
      widget.inst['status'] == 'online' && widget.inst['window'] != false;

  String _lockedWhy(AppLocalizations l10n) =>
      (_isNext && !_hasWindow) ? l10n.clKeymapLocked : l10n.clKeymapLockedOld;

  Future<void> _choose(String id) async {
    final doc = _k.doc;
    if (doc == null) return;
    final l10n = AppLocalizations.of(context);
    final curId = val(ClassicKeymapStore.inUse(doc)?['id']);
    if (id == curId && !(id.isEmpty && _cleared)) return;
    await _attempt(() async {
      final res = await _k.write(
        ClassicKeymapStore.useScheme(id, next: _isNext),
      );
      final old = ClassicKeymapStore.inUse(res.before);
      final back = (old != null && _k.locked(old))
          ? null
          : _undoing(() => _k.write(ClassicKeymapStore.useAgain(res.before, res.after)));
      final nextName = id.isNotEmpty
          ? val(ClassicKeymapStore.byId(rows(res.after['profiles']), id)?['name'])
          : '';
      _told(
        'keymap',
        id.isNotEmpty ? l10n.clKeymapSwitched(nextName) : l10n.clKeymapOff1,
        undo: back,
        slot: 'keymap$_index',
      );
    });
  }

  Json? _openedScheme() => ClassicKeymapStore.byId(
        rows(_k.doc?['profiles']),
        _openedId,
      );

  Future<void> _rename() async {
    final p = _openedScheme();
    final doc = _k.doc;
    if (p == null || doc == null) return;
    final l10n = AppLocalizations.of(context);
    final cleaned = _nameCtrl.text
        .replaceAll(RegExp(r'[\x00-\x1f\x7f-\x9f]'), '')
        .trim();
    final taken = rows(doc['profiles']).any(
      (x) => x['id'] != p['id'] && val(x['name']).toLowerCase() == cleaned.toLowerCase(),
    );
    if (cleaned.isEmpty || taken) {
      setState(() {
        _nameBad = cleaned.isNotEmpty ? l10n.clKeymapDup : l10n.clKeymapEmpty;
      });
      _nameFocus.requestFocus();
      return;
    }
    if (cleaned == val(p['name'])) {
      setState(() => _doing = '');
      return;
    }
    await _attempt(() async {
      await _k.write(
        ClassicKeymapStore.swap('profiles', p, {...p, 'name': cleaned}),
      );
      if (mounted) setState(() => _doing = '');
    });
  }

  Future<void> _reframe() async {
    final p = _openedScheme();
    if (p == null) return;
    final l10n = AppLocalizations.of(context);
    final w = int.tryParse(_wCtrl.text.trim());
    final h = int.tryParse(_hCtrl.text.trim());
    if (w == null || h == null || w < 1 || w > 16384 || h < 1 || h > 16384) {
      setState(() => _frameBad = l10n.clKeymapFrameBad);
      _wFocus.requestFocus();
      return;
    }
    await _attempt(() async {
      final vp = obj(p['viewport']);
      await _k.write(
        ClassicKeymapStore.swap('profiles', p, {
          ...p,
          'viewport': {
            ...vp,
            'width': w,
            'height': h,
            'rotation': _frameRotation,
          },
        }),
      );
      if (mounted) setState(() => _doing = '');
    });
  }

  Future<Json?> _addProfile(
    Json profile,
    String Function(String name) said,
  ) async {
    return _attempt(() async {
      final res = await _k.write((doc) {
        final list = rows(doc['profiles']);
        if (list.length >= ClassicKeymapStore.most) return null;
        return {
          ...doc,
          'profiles': [
            ...list,
            {
              ...profile,
              'name': ClassicKeymapStore.freeName(val(profile['name']), list),
            },
          ],
        };
      });
      final made = ClassicKeymapStore.byId(
        rows(res.after['profiles']),
        val(profile['id']),
      )!;
      _told(
        'keymap',
        said(val(made['name'])),
        undo: _undoing(
          () => _k.write(ClassicKeymapStore.without([made], const [])),
        ),
      );
      return made;
    });
  }

  Future<void> _removeProfile({bool sure = true}) async {
    final p = _openedScheme();
    if (p == null) return;
    if (!sure && _k.locked(p)) {
      setState(() => _doing = 'delete');
      return;
    }
    final l10n = AppLocalizations.of(context);
    await _attempt(() async {
      final locked = _k.locked(p);
      final res = await _k.write((doc) {
        final list = rows(doc['profiles']);
        if (!ClassicKeymapStore.same(
          ClassicKeymapStore.byId(list, val(p['id'])),
          p,
        )) {
          return null;
        }
        final off = doc['activeProfileId'] == p['id']
            ? {'enabled': false, 'activeProfileId': ''}
            : const <String, dynamic>{};
        return {
          ...doc,
          ...off,
          'profiles': [
            for (final x in list)
              if (x['id'] != p['id']) x,
          ],
        };
      });
      final used = ClassicKeymapStore.inUse(res.before)?['id'] == p['id'];
      final at = rows(res.before['profiles']).indexWhere((x) => x['id'] == p['id']);
      final back = locked
          ? null
          : _undoing(() => _k.write((doc) {
                final list = rows(doc['profiles']);
                if (ClassicKeymapStore.byId(list, val(p['id'])) != null ||
                    list.any((x) => x['name'] == p['name'])) {
                  return null;
                }
                final nextList = List<Json>.from(list)..insert(at.clamp(0, list.length), p);
                final again = {...doc, 'profiles': nextList};
                return used &&
                        doc['enabled'] != true &&
                        doc['activeProfileId'] == res.after['activeProfileId']
                    ? {...again, 'enabled': true, 'activeProfileId': p['id']}
                    : again;
              }));
      final pName = val(p['name']);
      _told(
        'trash',
        used ? l10n.clKeymapDeletedUse(pName) : l10n.clDoneDeleted(pName),
        undo: back,
      );
      if (mounted) {
        setState(() {
          _openedId = '';
          _doing = '';
        });
      }
    });
  }

  String _blockedBy(_CheckingFile f) {
    final l10n = AppLocalizations.of(context);
    if (!_isNext && (f.schemaVersion == 2 || f.macros.isNotEmpty)) {
      return l10n.clKeymapNoMacro;
    }
    if (_isNext && f.macros.isNotEmpty && !_k.canMacro()) {
      return l10n.clKeymapOpenMacro;
    }
    if (f.profiles.any(ClassicKeymapStore.usesBack) && !_k.canBack()) {
      return l10n.clKeymapOpenBack;
    }
    if (f.profiles.any(ClassicKeymapStore.usesCursorSwipe) &&
        !_k.canCursorSwipe()) {
      return l10n.clKeymapOpenCursor;
    }
    return '';
  }

  Future<void> _pickNativeFile({Json? over}) async {
    final f = await openFile(
      acceptedTypeGroups: const [
        XTypeGroup(label: 'JSON', extensions: ['json']),
      ],
    );
    if (f == null || !mounted) return;
    final bytes = await f.readAsBytes();
    if (!mounted) return;
    await _takeBytes(bytes, over: over);
  }

  Future<bool> _takeBytes(
    Uint8List bytes, {
    Json? over,
    String Function(String name)? said,
  }) async {
    final l10n = AppLocalizations.of(context);
    setState(() => _addBad = '');
    try {
      if (bytes.length > ClassicKeymapStore.maxFileBytes) {
        throw l10n.clKeymapBig;
      }
      final b = widget.svc.store.api;
      if (b == null) return false;
      final res = obj(await b.previewNativeKeymap(bytes));
      final profiles = rows(res['profiles']);
      final macros = rows(res['macros']);
      final sv = (res['schemaVersion'] as num?)?.toInt() ?? 1;
      if (over != null && profiles.length != 1) {
        throw l10n.clKeymapOneOnly;
      }
      final doc = _k.doc;
      if (over == null &&
          doc != null &&
          profiles.isNotEmpty &&
          profiles.every((p) => ClassicKeymapStore.isThere(doc, p, macros))) {
        _told('alert', l10n.clKeymapHas, tone: 'warn');
        return false;
      }
      await _k.look();
      if (!mounted) return false;
      final inst = widget.inst;
      final upgrade = sv == 2 && doc?['schemaVersion'] != 2;
      final candidate = _CheckingFile(
        bytes: bytes,
        profiles: profiles,
        macros: macros,
        schemaVersion: sv,
        over: over,
        said: said ?? l10n.clVendorDone,
        upgrade: upgrade,
      );
      _checking = candidate;
      final plain = !upgrade &&
          _blockedBy(candidate).isEmpty &&
          profiles.length <= 1 &&
          !profiles.any(
            (p) =>
                (_isNext && ClassicKeymapStore.needsLiveSelection(p)) ||
                ClassicKeymapStore.misfit(p, obj(inst['config'])),
          );
      if (plain) {
        await _bring();
        return true;
      }
      setState(() {});
      return true;
    } on Problem catch (e) {
      if (mounted) widget.svc.toasts.toastError(l10n, e);
      return false;
    } catch (e) {
      if (mounted) setState(() => _addBad = e.toString());
      return false;
    }
  }

  Future<void> _bring() async {
    final c = _checking;
    final doc = _k.doc;
    if (c == null || doc == null || _importing) return;
    final l10n = AppLocalizations.of(context);
    setState(() => _importing = true);
    try {
      final over = c.over;
      if (over != null) {
        final res = await _k.replaceProfile(
          profileId: val(over['id']),
          bytes: c.bytes,
          upgrade: c.upgrade,
          still: (d) => ClassicKeymapStore.same(
            ClassicKeymapStore.byId(rows(d['profiles']), val(over['id'])),
            over,
          ),
        );
        final used = ClassicKeymapStore.inUse(res.before)?['id'] == over['id'];
        final off = used && res.after['enabled'] != true;
        final replaced = ClassicKeymapStore.byId(
          rows(res.after['profiles']),
          val(over['id']),
        );
        final name = val(replaced?['name'], val(over['name']));
        final backup = res.after['replacementBackup'];
        _told(
          'keymap',
          off ? l10n.clKeymapReplacedUse(name) : l10n.clKeymapReplaced(name),
          undo: _undoing(
            () => _k.undoReplace(
              still: (d) => ClassicKeymapStore.same(d['replacementBackup'], backup),
            ),
          ),
        );
      } else {
        final res = await _k.importFile(
          bytes: c.bytes,
          upgrade: c.upgrade,
        );
        final added = ClassicKeymapStore.addedTo(res.before, res.after);
        final title = added.profiles.length > 1
            ? l10n.clKeymapImported(added.profiles.length)
            : added.profiles.isNotEmpty
                ? c.said(val(added.profiles.first['name']))
                : l10n.clMacroAdded;
        _told(
          'keymap',
          title,
          undo: _undoing(
            () => _k.write(
              ClassicKeymapStore.without(added.profiles, added.macros),
            ),
          ),
        );
      }
      if (mounted) {
        setState(() {
          _checking = null;
        });
      }
    } catch (e) {
      if (mounted) widget.svc.toasts.toastError(l10n, e);
    } finally {
      if (mounted) setState(() => _importing = false);
    }
  }

  List<Json> _otherSources() => [
        for (final x in widget.svc.store.instances)
          if (x['index'] != _index &&
              obj(x['engine_caps'])['known'] != false &&
              x['status'] != 'creating')
            x,
      ];

  Future<void> _askOtherInstance(String idxStr) async {
    final b = widget.svc.store.api;
    if (b == null) return;
    final l10n = AppLocalizations.of(context);
    final mine = ++_otherAsked;
    setState(() {
      _otherInst = idxStr;
      _otherDoc = null;
      _otherBad = '';
    });
    try {
      final got = await b.getKeymap(int.parse(idxStr));
      if (!mounted || mine != _otherAsked) return;
      final profiles = rows(got['profiles']);
      setState(() {
        _otherDoc = profiles.isNotEmpty ? got : null;
        if (ClassicKeymapStore.byId(profiles, _otherProfile) == null) {
          _otherProfile = profiles.isNotEmpty ? val(profiles.first['id']) : '';
        }
        _otherBad = _otherDoc == null ? l10n.clKeymapNoScheme : '';
      });
    } catch (e) {
      if (!mounted || mine != _otherAsked) return;
      setState(() => _otherBad = e.toString());
    }
  }

  Future<void> _goBackV1() async {
    final l10n = AppLocalizations.of(context);
    final off = _restoring == 'off';
    await _attempt(() async {
      try {
        await _k.restoreV1(disabled: off);
      } on Problem catch (e) {
        if (!off && e.details['reason'] == 'restore_requires_disable') {
          if (mounted) setState(() => _restoring = 'off');
          return;
        }
        rethrow;
      }
      _told('undo', off ? l10n.clKeymapV1DoneOff : l10n.clKeymapV1Done);
      if (mounted) setState(() => _restoring = '');
    });
  }

  bool _openingRecordings = false;

  Widget _recordingsEntry(AppLocalizations l10n) => ClassicEntryRow(
    iconName: 'file',
    label: l10n.clRecTitle,
    onTap: () async {
      if (_openingRecordings) return;
      _openingRecordings = true;
      try {
        await openRecordings(
          context,
          widget.svc.store.manager,
          _index,
          _otherSources().where((x) => x['engine'] == 'next').toList(),
          svc: widget.svc,
        );
      } catch (error) {
        if (mounted) widget.svc.toasts.toastError(l10n, error);
      } finally {
        _openingRecordings = false;
      }
    },
  );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = ClassicTokensScope.of(context);
    final doc = _k.doc;

    return ClassicPaneScaffold(
      svc: widget.svc,
      title: l10n.clPageKeymap,
      onEscape: () {
        if (_checking != null) {
          setState(() => _checking = null);
          return true;
        }
        if (_restoring.isNotEmpty) {
          setState(() => _restoring = '');
          return true;
        }
        if (_doing.isNotEmpty) {
          setState(() => _doing = '');
          return true;
        }
        if (_openedId.isNotEmpty) {
          setState(() => _openedId = '');
          return true;
        }
        if (_othersOpen) {
          setState(() => _othersOpen = false);
          return true;
        }
        return false;
      },
      body: doc == null
          ? (_k.error != null
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _KmStateCard(
                      banner: _KeymapStateBanner(
                        tone: 'warn',
                        title: l10n.clKeymapBad,
                        text: _k.error is Problem
                            ? (_k.error as Problem).message
                            : _k.error.toString(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    ClassicButton(
                      label: l10n.clActRetry,
                      wide: true,
                      onTap: () => unawaited(_k.read()),
                    ),
                    if (_isNext) _recordingsEntry(l10n),
                  ],
                )
              : ClassicMeter(progress: classicRoamingProgress()))
          : _buildContent(l10n, tokens, doc),
    );
  }

  Widget _buildContent(
    AppLocalizations l10n,
    ClassicTokens tokens,
    Json doc,
  ) {
    final inst = widget.inst;
    final profiles = rows(doc['profiles']);
    final macros = rows(doc['macros']);
    final use = ClassicKeymapStore.inUse(doc);
    final shownProfile = use ??
        ClassicKeymapStore.byId(profiles, val(doc['activeProfileId']));
    final gateClosed = ClassicGate.isClosed(widget.svc, inst, 'on');
    final noWindow = !gateClosed && isBare(inst);
    final full = profiles.length >= ClassicKeymapStore.most;
    final sources = _otherSources();
    final showOthers = _isNext && sources.isNotEmpty;
    final olderBackup = doc['v1BackupRevision'] is int;
    if (_checking?.over != null &&
        !ClassicKeymapStore.same(
          ClassicKeymapStore.byId(profiles, val(_checking!.over!['id'])),
          _checking!.over,
        )) {
      _checking = null;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _KmStateCard(banner: _stateOf(l10n, _k, inst)),
        if (shownProfile != null)
          _KeyPicture(
            seed: _index,
            profile: shownProfile,
            macros: macros,
            on: use != null,
          ),
        if (use != null &&
            ClassicKeymapStore.misfit(use, obj(inst['config'])))
          ClassicTip(l10n.clKeymapFit),
        if (gateClosed) ...[
          const SizedBox(height: 12),
          ClassicGate(
            svc: widget.svc,
            inst: inst,
            need: 'on',
            text: l10n.clKeymapNeed,
          ),
        ],
        if (noWindow) ...[
          const SizedBox(height: 12),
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
                  _isNext ? l10n.clCardBare : l10n.clKeymapBareOld,
                  textAlign: TextAlign.center,
                  style: tokens.textStyle(size: 13.5),
                ),
                const SizedBox(height: 11),
                ClassicButton(
                  label: _isNext ? l10n.clActWin : l10n.clActStop,
                  variant: _isNext
                      ? ClassicButtonVariant.primary
                      : ClassicButtonVariant.secondary,
                  wide: true,
                  onTap: () {
                    if (_isNext) {
                      unawaited(widget.svc.actions.showWindow(context, _index));
                    } else {
                      unawaited(widget.svc.actions.stopSoon(context, _index));
                    }
                  },
                ),
              ],
            ),
          ),
        ],
        if (!gateClosed && !noWindow) ...[
          const SizedBox(height: 12),
          ClassicButton(
            label: l10n.clKeymapEdit,
            iconName: 'keymap',
            variant: ClassicButtonVariant.primary,
            wide: true,
            onTap: () => unawaited(
              _attempt(() async {
                await widget.svc.store.api!.showWindow(_index);
                _told('keymap', l10n.clKeymapEditing);
              }),
            ),
          ),
        ],
        ClassicSection(
          title: l10n.clKeymapWhich,
          children: [
            ClassicPickRow(
              name: l10n.clKeymapNone,
              selected: use == null,
              radio: true,
              onTap: () => unawaited(_choose('')),
            ),
            for (final p in profiles) ...[
              Container(
                decoration: BoxDecoration(
                  border: Border(top: BorderSide(color: tokens.line)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: ClassicPickRow(
                            name: val(p['name']),
                            note: () {
                              final keys = l10n.clKeymapKeys(
                                rows(p['bindings']).length,
                              );
                              final locked =
                                  _k.locked(p) && use?['id'] != p['id'];
                              return locked
                                  ? '$keys${ClassicFormat.comma(l10n)}${_lockedWhy(l10n)}'
                                  : keys;
                            }(),
                            selected: use?['id'] == p['id'],
                            disabled: _k.locked(p) && use?['id'] != p['id'],
                            radio: true,
                            tooltip: (_k.locked(p) && use?['id'] != p['id'])
                                ? _lockedWhy(l10n)
                                : '',
                            onTap: () => unawaited(_choose(val(p['id']))),
                          ),
                        ),
                        ClassicIconButton(
                          iconName: 'more',
                          tooltip: l10n.clActMore,
                          onTap: () => setState(() {
                            final pid = val(p['id']);
                            _openedId = _openedId == pid ? '' : pid;
                            _doing = '';
                          }),
                        ),
                      ],
                    ),
                    if (_openedId == val(p['id']))
                      _buildToolsBox(l10n, tokens, doc, p, use),
                  ],
                ),
              ),
            ],
            if (_cleared) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: ClassicTip(l10n.clKeymapClearWhy, top: 0),
                  ),
                  const SizedBox(width: 12),
                  ClassicButton(
                    label: l10n.clKeymapClear,
                    small: true,
                    onTap: () => unawaited(_choose('')),
                  ),
                ],
              ),
            ],
          ],
        ),
        ClassicSection(
          title: l10n.clKeymapAdd,
          children: [
            ClassicEntryRow(
              label: l10n.clKeymapBlank,
              trailingIcon: '',
              disabled: full,
              tooltip: full ? l10n.clKeymapFull : '',
              onTap: () => unawaited(
                _addProfile(
                  {
                    'id': classicUuid(),
                    'name': l10n.clKeymapNewName,
                    'viewport': {
                      'displayId': 0,
                      ...() {
                        final r = ClassicKeymapStore.reference(
                          obj(inst['config']),
                        );
                        return {
                          'width': r.width,
                          'height': r.height,
                          'rotation': r.rotation,
                        };
                      }(),
                    },
                    'bindings': const <dynamic>[],
                  },
                  l10n.clKeymapAdded,
                ),
              ),
            ),
            ClassicEntryRow(
              label: l10n.clKeymapFile,
              trailingIcon: '',
              showDivider: true,
              onTap: () => unawaited(_pickNativeFile()),
            ),
            ClassicEntryRow(
              label: l10n.clPageVendor,
              showDivider: true,
              disabled: full,
              tooltip: full ? l10n.clKeymapFull : '',
              onTap: () => widget.svc.pane.openPane(
                ClassicPaneLocation(
                  kind: 'inst',
                  id: _index,
                  page: 'keymap.vendor',
                ),
              ),
            ),
            if (showOthers)
              ClassicFoldRow(
                title: l10n.clKeymapCopyFrom,
                leading: ClassicIcon('copy', size: 20, color: tokens.ink2),
                showDivider: true,
                open: _othersOpen,
                onToggle: (open) {
                  setState(() => _othersOpen = open);
                  if (open &&
                      !sources.any((x) => '${x['index']}' == _otherInst)) {
                    unawaited(_askOtherInstance('${sources.first['index']}'));
                  }
                },
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ClassicLine(
                      name: l10n.clKeymapSource,
                      even: true,
                      control: ClassicChoice<String>(
                        value: _otherInst.isEmpty ? null : _otherInst,
                        groups: [
                          ClassicChoiceGroup(
                            items: [
                              for (final x in sources)
                                ClassicChoiceItem(
                                  value: '${x['index']}',
                                  label: ClassicFormat.label(x),
                                ),
                            ],
                          ),
                        ],
                        onChanged: (v) => unawaited(_askOtherInstance(v)),
                      ),
                    ),
                    ClassicLine(
                      name: l10n.clKeymapScheme,
                      even: true,
                      showDivider: true,
                      control: ClassicChoice<String>(
                        value: _otherDoc == null || _otherProfile.isEmpty
                            ? null
                            : _otherProfile,
                        disabled: _otherDoc == null,
                        groups: [
                          ClassicChoiceGroup(
                            items: [
                              for (final p in rows(_otherDoc?['profiles']))
                                ClassicChoiceItem(
                                  value: val(p['id']),
                                  label: val(p['name']),
                                ),
                            ],
                          ),
                        ],
                        onChanged: (v) => setState(() => _otherProfile = v),
                      ),
                    ),
                    if (_otherBad.isNotEmpty)
                      ClassicTip(_otherBad, tone: 'bad'),
                    const SizedBox(height: 8),
                    ClassicButton(
                      label: l10n.clActCopy,
                      wide: true,
                      disabled: _otherDoc == null || _importing,
                      busy: _importing,
                      onTap: () => unawaited(() async {
                        setState(() => _importing = true);
                        try {
                          final bytes = await widget.svc.store.api!.exportKeymap(
                            int.parse(_otherInst),
                            profile: _otherProfile,
                            revision: _otherDoc?['revision'] as int?,
                          );
                          final ok = await _takeBytes(
                            bytes,
                            said: l10n.clDoneClone,
                          );
                          if (ok && mounted) {
                            setState(() => _othersOpen = false);
                          }
                        } on Problem catch (e) {
                          if (mounted) {
                            widget.svc.toasts.toastError(l10n, e);
                            if (e.status == 409) {
                              unawaited(_askOtherInstance(_otherInst));
                            }
                          }
                        } catch (e) {
                          if (mounted) widget.svc.toasts.toastError(l10n, e);
                        } finally {
                          if (mounted) setState(() => _importing = false);
                        }
                      }()),
                    ),
                  ],
                ),
              ),
            if (_addBad.isNotEmpty) ClassicTip(_addBad, tone: 'bad'),
            if (_checking != null && _checking!.over == null)
              _buildCheckCard(l10n, tokens, _checking!),
          ],
        ),
        if (_isNext)
          ClassicSection(
            children: [
              ClassicEntryRow(
                iconName: 'bolt',
                label: l10n.clPageMacro,
                value: l10n.clKeymapMacrosCount(macros.length),
                onTap: () => widget.svc.pane.openPane(
                  ClassicPaneLocation(
                    kind: 'inst',
                    id: _index,
                    page: 'keymap.macro',
                  ),
                ),
              ),
              _recordingsEntry(l10n),
            ],
          ),
        if (olderBackup)
          ClassicSection(
            children: [
              if (_restoring.isEmpty)
                ClassicButton(
                  label: l10n.clKeymapV1,
                  wide: true,
                  onTap: () => setState(() => _restoring = 'v1'),
                )
              else
                ClassicQuestion(
                  text: _restoring == 'off'
                      ? l10n.clKeymapV1Off
                      : l10n.clKeymapV1Ask,
                  yesLabel: _restoring == 'off'
                      ? l10n.clKeymapV1OffYes
                      : l10n.clKeymapV1Yes,
                  onCancel: () => setState(() => _restoring = ''),
                  onConfirm: () => unawaited(_goBackV1()),
                ),
            ],
          ),
      ],
    );
  }

  Widget _buildToolsBox(
    AppLocalizations l10n,
    ClassicTokens tokens,
    Json doc,
    Json p,
    Json? use,
  ) {
    final locked = _k.locked(p);
    final why = _lockedWhy(l10n);
    final full = rows(doc['profiles']).length >= ClassicKeymapStore.most;
    final backup = doc['replacementBackup'] is Json
        ? obj(doc['replacementBackup'])
        : null;
    final omitted = rows(obj(p['vendorOrigin'])['omitted']).length;
    final bindings = rows(p['bindings']);
    final macros = rows(doc['macros']);

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (omitted > 0) ClassicTip(l10n.clKeymapOmitted(omitted), top: 0),
          if (_isNext && ClassicKeymapStore.usesBack(p))
            ClassicTip(l10n.clKeymapBack, top: 2),
          if (ClassicKeymapStore.misfit(p, obj(widget.inst['config'])) &&
              p['id'] != use?['id'])
            ClassicTip(l10n.clKeymapFit, top: 2),
          if (ClassicKeymapStore.usesCursorSwipe(p))
            ClassicTip(l10n.clKeymapCursorHint, top: 2),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              ClassicButton(
                label: l10n.clActRename,
                small: true,
                disabled: locked,
                tooltip: locked ? why : '',
                onTap: () {
                  _nameCtrl.text = val(p['name']);
                  _nameBad = '';
                  setState(() {
                    _doing = _doing == 'rename' ? '' : 'rename';
                  });
                  if (_doing == 'rename') {
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      if (mounted) _nameFocus.requestFocus();
                    });
                  }
                },
              ),
              ClassicButton(
                label: l10n.clActCopy,
                small: true,
                disabled: locked || full,
                tooltip: locked ? why : (full ? l10n.clKeymapFull : ''),
                onTap: () {
                  final cloned = obj(jsonDecode(jsonEncode(p)));
                  cloned['id'] = classicUuid();
                  cloned['bindings'] = [
                    for (final b in rows(cloned['bindings']))
                      {...b, 'id': classicUuid()},
                  ];
                  unawaited(_addProfile(cloned, l10n.clDoneClone));
                },
              ),
              ClassicButton(
                label: l10n.clKeymapReplace,
                small: true,
                disabled: locked,
                tooltip: locked ? why : '',
                onTap: () {
                  setState(() => _doing = '');
                  unawaited(_pickNativeFile(over: p));
                },
              ),
              if (backup != null && obj(backup['profile'])['id'] == p['id'])
                ClassicButton(
                  label: l10n.clKeymapUnreplace,
                  small: true,
                  onTap: () => _undoing(() async {
                    await _k.undoReplace(
                      still: (d) =>
                          ClassicKeymapStore.same(d['replacementBackup'], backup),
                    );
                    _told(
                      'undo',
                      l10n.clKeymapReplaceBack(val(obj(backup['profile'])['name'])),
                    );
                  })(),
                ),
              if (bindings.isNotEmpty)
                ClassicButton(
                  label: l10n.clKeymapPoints,
                  small: true,
                  onTap: () => unawaited(
                    showClassicInspectBindingsDialog(
                      context,
                      widget.svc,
                      p,
                      macros: macros,
                    ),
                  ),
                )
              else
                ClassicButton(
                  label: l10n.clKeymapFrame,
                  small: true,
                  onTap: () {
                    final vp = obj(p['viewport']);
                    _wCtrl.text = '${vp['width'] ?? 1280}';
                    _hCtrl.text = '${vp['height'] ?? 720}';
                    _frameRotation = (vp['rotation'] as num?)?.toInt() ?? 0;
                    _frameBad = '';
                    setState(() {
                      _doing = _doing == 'frame' ? '' : 'frame';
                    });
                    if (_doing == 'frame') {
                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        if (mounted) _wFocus.requestFocus();
                      });
                    }
                  },
                ),
              ClassicButton(
                label: l10n.clKeymapExp,
                small: true,
                onTap: () => unawaited(
                  _attempt(() async {
                    final bytes = await _k.exported(profile: val(p['id']));
                    if (!mounted) return;
                    final fname = ClassicKeymapStore.fileName(
                      val(p['name']),
                      'keymap',
                    );
                    await classicSaveJsonFile(
                      context,
                      widget.svc,
                      bytes,
                      fname,
                      toastTitle: l10n.clKeymapExported(val(p['name'])),
                    );
                  }),
                ),
              ),
              ClassicButton(
                label: l10n.clActDel,
                small: true,
                variant: ClassicButtonVariant.alarm,
                onTap: () => unawaited(_removeProfile(sure: false)),
              ),
            ],
          ),
          if (_doing == 'rename') ...[
            const SizedBox(height: 9),
            Row(
              children: [
                Expanded(
                  child: ClassicInput(
                    controller: _nameCtrl,
                    focusNode: _nameFocus,
                    maxLength: 128,
                    onChanged: (_) {
                      if (_nameBad.isNotEmpty) setState(() => _nameBad = '');
                    },
                    onSubmitted: (_) => unawaited(_rename()),
                  ),
                ),
                const SizedBox(width: 8),
                ClassicButton(
                  label: l10n.clActSave,
                  variant: ClassicButtonVariant.primary,
                  onTap: () => unawaited(_rename()),
                ),
              ],
            ),
            if (_nameBad.isNotEmpty) ClassicTip(_nameBad, tone: 'bad'),
          ],
          if (_doing == 'frame' && bindings.isEmpty) ...[
            const SizedBox(height: 9),
            Row(
              children: [
                Expanded(
                  child: ClassicInput(
                    controller: _wCtrl,
                    focusNode: _wFocus,
                    tabular: true,
                    keyboardType: TextInputType.number,
                    onChanged: (_) {
                      if (_frameBad.isNotEmpty) setState(() => _frameBad = '');
                    },
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: Text('×', style: tokens.textStyle(color: tokens.ink2)),
                ),
                Expanded(
                  child: ClassicInput(
                    controller: _hCtrl,
                    tabular: true,
                    keyboardType: TextInputType.number,
                    onChanged: (_) {
                      if (_frameBad.isNotEmpty) setState(() => _frameBad = '');
                    },
                  ),
                ),
                const SizedBox(width: 8),
                SizedBox(
                  width: 78,
                  child: ClassicChoice<int>(
                    value: _frameRotation,
                    groups: const [
                      ClassicChoiceGroup(
                        items: [
                          ClassicChoiceItem(value: 0, label: '0°'),
                          ClassicChoiceItem(value: 90, label: '90°'),
                          ClassicChoiceItem(value: 180, label: '180°'),
                          ClassicChoiceItem(value: 270, label: '270°'),
                        ],
                      ),
                    ],
                    onChanged: (v) => setState(() => _frameRotation = v),
                  ),
                ),
                const SizedBox(width: 8),
                ClassicButton(
                  label: l10n.clActSave,
                  variant: ClassicButtonVariant.primary,
                  onTap: () => unawaited(_reframe()),
                ),
              ],
            ),
            if (_frameBad.isNotEmpty) ClassicTip(_frameBad, tone: 'bad'),
          ],
          if (_doing == 'delete')
            ClassicQuestion(
              text: use?['id'] == p['id']
                  ? l10n.clKeymapDelAskUse(val(p['name']))
                  : l10n.clKeymapDelAsk(val(p['name'])),
              yesLabel: l10n.clActDel,
              bad: true,
              onCancel: () => setState(() => _doing = ''),
              onConfirm: () => unawaited(_removeProfile()),
            ),
          if (_checking != null && _checking!.over?['id'] == p['id'])
            _buildCheckCard(l10n, tokens, _checking!),
        ],
      ),
    );
  }

  Widget _buildCheckCard(
    AppLocalizations l10n,
    ClassicTokens tokens,
    _CheckingFile c,
  ) {
    final blocked = _blockedBy(c);
    final over = c.over;
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8),
      padding: const EdgeInsets.fromLTRB(14, 13, 14, 14),
      decoration: BoxDecoration(
        color: tokens.well,
        borderRadius: BorderRadius.circular(14),
        border: tokens.highContrast ? Border.all(color: tokens.line) : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            over != null
                ? l10n.clKeymapCheckOver(val(over['name']))
                : l10n.clKeymapCheckNew,
            style: tokens.textStyle(size: 13, weight: FontWeight.w600),
          ),
          for (var i = 0; i < c.profiles.length; i++)
            () {
              final p = c.profiles[i];
              final vp = obj(p['viewport']);
              final bindings = rows(p['bindings']);
              return Container(
                padding: const EdgeInsets.symmetric(vertical: 8),
                decoration: i > 0
                    ? BoxDecoration(
                        border: Border(top: BorderSide(color: tokens.line)),
                      )
                    : null,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                val(p['name']),
                                style: tokens.textStyle(size: 13.5),
                              ),
                              Text(
                                l10n.clKeymapSize(
                                  bindings.length,
                                  (vp['width'] as num?)?.toInt() ?? 0,
                                  (vp['height'] as num?)?.toInt() ?? 0,
                                ),
                                style: tokens.textStyle(
                                  size: 12,
                                  color: tokens.ink3,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (bindings.isNotEmpty)
                          ClassicButton(
                            label: l10n.clKeymapPoints,
                            small: true,
                            onTap: () => unawaited(
                              showClassicInspectBindingsDialog(
                                context,
                                widget.svc,
                                p,
                                macros: c.macros,
                              ),
                            ),
                          ),
                      ],
                    ),
                    if (_isNext && ClassicKeymapStore.usesBack(p))
                      ClassicTip(l10n.clKeymapBack, top: 6),
                    if (ClassicKeymapStore.usesCursorSwipe(p))
                      ClassicTip(l10n.clKeymapCursorHint, top: 6),
                    if (ClassicKeymapStore.misfit(p, obj(widget.inst['config'])))
                      ClassicTip(l10n.clKeymapFit, top: 6),
                  ],
                ),
              );
            }(),
          for (final m in c.macros)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(val(m['name']), style: tokens.textStyle(size: 13.5)),
                  Text(
                    classicMacroInfo(l10n, m),
                    style: tokens.textStyle(size: 12, color: tokens.ink3),
                  ),
                ],
              ),
            ),
          if (over != null &&
              ClassicKeymapStore.inUse(_k.doc)?['id'] == over['id'])
            ClassicTip(l10n.clKeymapCheckUse, top: 6),
          if (c.upgrade) ClassicTip(l10n.clKeymapUpgrade, top: 6),
          if (blocked.isNotEmpty) ClassicTip(blocked, tone: 'bad', top: 6),
          const SizedBox(height: 11),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              ClassicButton(
                label: l10n.clActCancel,
                small: true,
                onTap: () => setState(() => _checking = null),
              ),
              const SizedBox(width: 8),
              ClassicButton(
                label: over != null
                    ? l10n.clKeymapOver
                    : c.upgrade
                        ? l10n.clKeymapUpgradeYes
                        : l10n.clKeymapTake,
                small: true,
                variant: over != null
                    ? ClassicButtonVariant.danger
                    : ClassicButtonVariant.primary,
                disabled: blocked.isNotEmpty || _importing,
                busy: _importing,
                tooltip: blocked,
                onTap: () => unawaited(_bring()),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _KmStateCard extends StatelessWidget {
  const _KmStateCard({required this.banner});
  final _KeymapStateBanner banner;

  @override
  Widget build(BuildContext context) {
    final tokens = ClassicTokensScope.of(context);
    final (bg, dotColor) = switch (banner.tone) {
      'ok' => (tokens.okTint, tokens.okDot),
      'warn' => (tokens.warnTint, tokens.warnDot),
      _ => (tokens.well, tokens.ink3),
    };

    return Container(
      constraints: const BoxConstraints(minHeight: 52),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14),
        border: tokens.highContrast ? Border.all(color: tokens.line) : null,
      ),
      child: Row(
        children: [
          Container(
            width: 9,
            height: 9,
            decoration: BoxDecoration(shape: BoxShape.circle, color: dotColor),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  banner.title,
                  style: tokens.textStyle(size: 14, weight: FontWeight.w600),
                ),
                if (banner.text.isNotEmpty) ...[
                  const SizedBox(height: 1),
                  Text(
                    banner.text,
                    style: tokens.textStyle(size: 12.5, color: tokens.ink2),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _KeyPicture extends StatelessWidget {
  const _KeyPicture({
    required this.seed,
    required this.profile,
    required this.macros,
    required this.on,
  });

  final int seed;
  final Json profile;
  final List<Json> macros;
  final bool on;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = ClassicTokensScope.of(context);
    final vp = obj(profile['viewport']);
    final vw = math.max(1, (vp['width'] as num?)?.toInt() ?? 1280);
    final vh = math.max(1, (vp['height'] as num?)?.toInt() ?? 720);
    final places = <({String key, double x, double y})>[];

    for (final b in rows(profile['bindings'])) {
      final tr = obj(b['trigger']);
      final ac = obj(b['action']);
      if (tr['type'] == 'directional' && ac['center'] is List) {
        final c = ac['center'] as List;
        final cx = (c[0] as num).toDouble();
        final cy = (c[1] as num).toDouble();
        final r = ((ac['radius'] as num?) ?? 0.1).toDouble() * math.min(vw, vh);
        for (final dir in [
          (val(tr['up']), 0, -1),
          (val(tr['down']), 0, 1),
          (val(tr['left']), -1, 0),
          (val(tr['right']), 1, 0),
        ]) {
          places.add((
            key: classicKeyLabel(l10n, {'code': dir.$1}),
            x: cx + dir.$2 * r / vw,
            y: cy + dir.$3 * r / vh,
          ));
        }
      } else {
        final macro = ClassicKeymapStore.byId(macros, val(ac['macroId']));
        final pts = classicBindingPoints(ac, macro);
        if (pts.isNotEmpty) {
          places.add((
            key: classicKeyLabel(l10n, tr),
            x: pts.first[0],
            y: pts.first[1],
          ));
        }
      }
    }
    if (places.isEmpty) return const SizedBox.shrink();

    final isTall = vh > vw;
    Widget box = AspectRatio(
      aspectRatio: vw / vh,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: ColoredBox(
          color: tokens.sky2,
          child: LayoutBuilder(
            builder: (_, constraints) => Stack(
              children: [
                Positioned.fill(
                  child: CustomPaint(
                    painter: _KeymapLandscapePainter(
                      seed: seed,
                      tokens: tokens,
                    ),
                    child: const SizedBox.expand(),
                  ),
                ),
                for (final p in places)
                  Positioned(
                    left: (p.x.clamp(0.0, 1.0) * constraints.maxWidth),
                    top: (p.y.clamp(0.0, 1.0) * constraints.maxHeight),
                    child: FractionalTranslation(
                      translation: const Offset(-0.5, -0.5),
                      child: Opacity(
                        opacity: on ? 1.0 : 0.4,
                        child: Container(
                          constraints: const BoxConstraints(
                            minWidth: 25,
                            minHeight: 25,
                            maxHeight: 25,
                          ),
                          padding: const EdgeInsets.symmetric(horizontal: 7),
                          decoration: BoxDecoration(
                            color: tokens.dock,
                            borderRadius: BorderRadius.circular(13),
                            border: Border.all(color: tokens.line2),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            p.key,
                            style: tokens.textStyle(
                              size: 11.5,
                              weight: FontWeight.w600,
                              color: tokens.dockOn,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );

    if (isTall) {
      box = SizedBox(height: 300, child: Center(child: box));
    }

    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: box,
    );
  }
}

class _KeymapLandscapePainter extends CustomPainter {
  _KeymapLandscapePainter({required this.seed, required this.tokens});

  final int seed;
  final ClassicTokens tokens;

  static const double _vbW = 320.0;
  static const double _vbH = 180.0;
  static const List<double> _shifts = [0, -46, 18, -20, 34];

  static final List<({Path far, Path near})> _ridges = [
    (
      far: _poly(const [
        (0, 124), (26, 112), (44, 118), (74, 92), (96, 104), (118, 96),
        (150, 122), (320, 150), (320, 180), (0, 180),
      ]),
      near: _poly(const [
        (0, 146), (34, 132), (58, 138), (92, 116), (120, 134), (158, 128),
        (196, 152), (320, 140), (320, 180), (0, 180),
      ]),
    ),
    (
      far: _poly(const [
        (0, 138), (40, 120), (70, 128), (112, 104), (150, 130), (210, 112),
        (252, 92), (284, 108), (320, 98), (320, 180), (0, 180),
      ]),
      near: _poly(const [
        (0, 156), (52, 142), (98, 150), (150, 138), (214, 140), (262, 122),
        (296, 132), (320, 126), (320, 180), (0, 180),
      ]),
    ),
    (
      far: _poly(const [
        (0, 108), (22, 100), (48, 116), (86, 108), (128, 130), (190, 122),
        (236, 134), (282, 118), (320, 126), (320, 180), (0, 180),
      ]),
      near: _poly(const [
        (0, 132), (30, 124), (64, 140), (110, 132), (160, 150), (230, 142),
        (276, 148), (320, 140), (320, 180), (0, 180),
      ]),
    ),
  ];

  static final Path _peak = _poly(const [
    (88, 180), (136, 136), (152, 130), (182, 92), (194, 82), (204, 80),
    (214, 88), (224, 106), (242, 120), (254, 140), (292, 160), (316, 180),
  ]);

  static final Path _shade = _poly(const [
    (204, 80), (214, 88), (224, 106), (242, 120), (254, 140), (292, 160),
    (316, 180), (232, 180), (220, 152), (206, 134), (212, 112),
  ]);

  static final Path _snow = _poly(const [
    (182, 92), (194, 82), (204, 80), (214, 88), (219, 97), (209, 103),
    (203, 97), (195, 106), (188, 99), (176, 104),
  ]);

  static Path _poly(List<(double, double)> pts) {
    final path = Path()..moveTo(pts.first.$1, pts.first.$2);
    for (var i = 1; i < pts.length; i++) {
      path.lineTo(pts[i].$1, pts[i].$2);
    }
    return path..close();
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final full = Offset.zero & size;
    canvas.save();
    canvas.clipRect(full);
    canvas.drawRect(
      full,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [tokens.sky1, tokens.sky2],
        ).createShader(full),
    );
    final scale = math.max(size.width / _vbW, size.height / _vbH);
    canvas.translate((size.width - _vbW * scale) / 2, size.height - _vbH * scale);
    canvas.scale(scale, scale);

    final s = seed < 0 ? 0 : seed;
    final ridge = _ridges[s % _ridges.length];
    final shift = _shifts[s % _shifts.length];

    canvas.drawPath(ridge.far, Paint()..color = tokens.ridge1);
    canvas.save();
    canvas.clipRect(const Rect.fromLTWH(0, 0, 318.5, 180));
    canvas.translate(shift, 0);
    canvas.drawPath(_peak, Paint()..color = tokens.peak);
    canvas.drawPath(_shade, Paint()..color = tokens.peak2);
    canvas.drawPath(_snow, Paint()..color = tokens.sky1.withValues(alpha: 0.5));
    canvas.restore();
    canvas.drawPath(ridge.near, Paint()..color = tokens.ridge2);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_KeymapLandscapePainter oldDelegate) =>
      oldDelegate.seed != seed || oldDelegate.tokens != tokens;
}
