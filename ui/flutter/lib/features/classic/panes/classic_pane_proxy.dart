import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../../backend.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../state/classic_engine_caps.dart';
import '../state/classic_tokens.dart';
import 'classic_pane_parts.dart';

/// Per-instance app proxy & package routing pane (`pane-proxy.js` + `proxy.js`).
class ClassicPaneProxy extends StatefulWidget {
  const ClassicPaneProxy({super.key, required this.svc, required this.inst});

  final ClassicPaneServices svc;
  final Json inst;

  @override
  State<ClassicPaneProxy> createState() => _ClassicPaneProxyState();
}

class _ClassicPaneProxyState extends State<ClassicPaneProxy> {
  static const int _maxApps = 64;
  static const String _gmsPkg = 'com.google.android.gms';
  static final RegExp _pkgRegex = RegExp(
    r'^[A-Za-z][A-Za-z0-9_]*(\.[A-Za-z][A-Za-z0-9_]*)+$',
  );

  final TextEditingController _serverCtrl = TextEditingController();
  final TextEditingController _pkgCtrl = TextEditingController();
  final FocusNode _serverFocus = FocusNode();
  final FocusNode _pkgFocus = FocusNode();

  Json? _saved;
  Object? _bad;
  String _asking = ''; // '' | 'read' | 'probe' | 'save'

  List<Json>? _packages;
  Object? _packagesOf;
  bool _noList = false;
  List<String> _extra = [];

  ({String tone, String text})? _probeResult;
  bool _droppedAuth = false;
  String _pkgError = '';

  int get _index => widget.inst['index'] as int;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      widget.svc.apps.needApps(widget.inst);
      unawaited(_read());
    });
  }

  @override
  void didUpdateWidget(covariant ClassicPaneProxy oldWidget) {
    super.didUpdateWidget(oldWidget);
    final idxChanged = oldWidget.inst['index'] != widget.inst['index'];
    if (idxChanged) {
      _saved = null;
      _bad = null;
      _asking = '';
      _packages = null;
      _packagesOf = null;
      _noList = false;
      _extra = [];
      _probeResult = null;
      _droppedAuth = false;
      _pkgError = '';
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (idxChanged) unawaited(_read());
      widget.svc.apps.needApps(widget.inst);
      _maybeReadPackages();
    });
  }

  @override
  void dispose() {
    _serverCtrl.dispose();
    _pkgCtrl.dispose();
    _serverFocus.dispose();
    _pkgFocus.dispose();
    super.dispose();
  }

  static String _shown(String server) =>
      server.replaceAll('//10.0.2.2:', '//127.0.0.1:');

  static String _wire(String server) => server
      .trim()
      .replaceAllMapped(
        RegExp(r'^\/\/(127\.0\.0\.1|localhost):', caseSensitive: false),
        (_) => '//10.0.2.2:',
      )
      .replaceAllMapped(
        RegExp(r'\/\/(127\.0\.0\.1|localhost):', caseSensitive: false),
        (_) => '//10.0.2.2:',
      );

  static bool _sameList(List<String> a, List<String> b) {
    if (a.length != b.length) return false;
    final sa = List<String>.from(a)..sort();
    final sb = List<String>.from(b)..sort();
    for (var i = 0; i < sa.length; i++) {
      if (sa[i] != sb[i]) return false;
    }
    return true;
  }

  Map<String, Object?> _draft() => widget.svc.edits.draftOf(_index, 'proxy');

  Object? _savedField(String key) {
    final v = _saved!;
    if (key == 'server') return _shown(val(v['server']));
    if (key == 'apps') {
      return [
        if (v['apps'] is List)
          for (final a in v['apps'] as List)
            if (a is String && a.isNotEmpty) a,
      ];
    }
    return v[key] == true;
  }

  Object? _value(String key) {
    final d = _draft();
    return d.containsKey(key) ? d[key] : _savedField(key);
  }

  bool _isSavedValue(String key, Object? x) {
    if (key == 'apps') {
      return _sameList(
        x is List ? x.whereType<String>().toList() : const [],
        _savedField('apps') as List<String>,
      );
    }
    return x == _savedField(key);
  }

  void _putDraft(Map<String, Object?> mine) {
    final filtered = <String, Object?>{
      for (final entry in mine.entries)
        if (!_isSavedValue(entry.key, entry.value)) entry.key: entry.value,
    };
    widget.svc.edits.keepDraft(_index, 'proxy', filtered);
  }

  void _setField(String key, Object? x) {
    _putDraft({..._draft(), key: x});
    setState(() {});
  }

  void _taken(Json r) {
    _saved = r;
    final mark = r['mark'];
    if (mark is Json) {
      widget.svc.store.proxyMarks[_index] = mark;
    } else {
      widget.svc.store.proxyMarks.remove(_index);
    }
    final apps = [
      if (r['apps'] is List)
        for (final a in r['apps'] as List)
          if (a is String && a.isNotEmpty) a,
    ];
    final draftApps = _draft()['apps'];
    for (final pkg in [
      ...apps,
      if (draftApps is List) ...draftApps.whereType<String>(),
    ]) {
      if (!_extra.contains(pkg)) _extra.add(pkg);
    }
  }

  Future<void> _read() async {
    final api = widget.svc.store.api;
    if (api == null) return;
    setState(() {
      _asking = 'read';
      if (_noList) _packagesOf = null;
    });
    try {
      final r = await api.getProxy(_index);
      if (!mounted) return;
      _bad = null;
      _taken(r);
      _putDraft(_draft());
      final s = val(_value('server'));
      if (!_serverFocus.hasFocus && _serverCtrl.text.trim() != s) {
        _serverCtrl.text = s;
      }
      _maybeReadPackages();
    } catch (e) {
      if (mounted) _bad = e;
    } finally {
      if (mounted) setState(() => _asking = '');
    }
  }

  void _maybeReadPackages() {
    final inst = widget.inst;
    final online = inst['status'] == 'online' && val(inst['busy']).isEmpty;
    final run = online
        ? (inst['started_at_ms'] ?? inst['started_at'] ?? 'on')
        : 'off';
    if (_packagesOf != run) {
      unawaited(_readPackages(run));
    }
  }

  Future<void> _readPackages(Object run) async {
    final api = widget.svc.store.api;
    if (api == null) return;
    _packagesOf = run;
    try {
      final res = await api.getPackages(_index);
      if (!mounted) return;
      setState(() {
        _packages = rows(res['packages']);
        _noList = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _packages = null;
        _noList = !(e is Problem && e.code == 'busy');
      });
    }
  }

  ({String tone, String text})? _needsAuth(AppLocalizations l10n, Object e) {
    if (e is Problem && val(e.details['reason']) == 'proxy_auth') {
      return (tone: 'err', text: l10n.clProxyAuth);
    }
    return null;
  }

  ({String tone, String text})? _refused(AppLocalizations l10n, Object e) {
    final auth = _needsAuth(l10n, e);
    if (auth != null) return auth;
    if (e is Problem) {
      if (e.code == 'invalid_argument') {
        return (tone: 'err', text: l10n.clProxyAddrBad);
      }
      if (e.code == 'proxy_unavailable') {
        return (tone: 'err', text: l10n.clProxyTestBad);
      }
    }
    return null;
  }

  Future<void> _probe(bool system) async {
    final api = widget.svc.store.api;
    if (api == null ||
        _asking.isNotEmpty ||
        (!system && _serverCtrl.text.trim().isEmpty)) {
      return;
    }
    final l10n = AppLocalizations.of(context);
    setState(() {
      _asking = 'probe';
      _probeResult = null;
    });
    try {
      if (system) {
        _droppedAuth = false;
        try {
          final own = await api.suggestProxy();
          if (!mounted) return;
          final s = _shown(val(own['server']));
          _serverCtrl.text = s;
          _setField('server', s);
          _droppedAuth = own['auth_dropped'] == true;
        } on Problem catch (e) {
          if (e.code != 'proxy_unavailable') rethrow;
          _probeResult =
              _needsAuth(l10n, e) ?? (tone: 'err', text: l10n.clProxyNoSys);
        }
      }
      if (_probeResult == null) {
        final typed = _serverCtrl.text.trim();
        final r = await api.post('/proxy/probe', {'server': _wire(typed)});
        if (!mounted) return;
        if (_serverCtrl.text.trim() == typed) {
          final s = _shown(val(r['server']));
          if (s.isNotEmpty) {
            _serverCtrl.text = s;
            _setField('server', s);
          }
          final udpOk = r['udp'] == 'ok' || r['udp'] == true;
          _probeResult = udpOk
              ? (tone: 'ok', text: l10n.clProxyGood)
              : (tone: 'warn', text: l10n.clProxyNoUdp);
        }
      }
    } catch (e) {
      if (!mounted) return;
      final r = _refused(l10n, e);
      if (r != null) {
        _probeResult = r;
      } else {
        widget.svc.toasts.toastError(l10n, e);
      }
    } finally {
      if (mounted) setState(() => _asking = '');
    }
  }

  void _tick(String pkg, bool on) {
    final l10n = AppLocalizations.of(context);
    final apps = (_value('apps') as List<String>);
    if (on && !apps.contains(pkg) && apps.length >= _maxApps) {
      setState(() => _pkgError = l10n.clProxyMax);
      return;
    }
    _pkgError = '';
    if (!_extra.contains(pkg)) _extra.add(pkg);
    final next = on
        ? <String>{...apps, pkg}.toList()
        : [for (final x in apps) if (x != pkg) x];
    _setField('apps', next);
  }

  void _addTyped() {
    final l10n = AppLocalizations.of(context);
    final pkg = _pkgCtrl.text.trim();
    if (pkg.isEmpty) return;
    if (!_pkgRegex.hasMatch(pkg)) {
      setState(() => _pkgError = l10n.clAppPkgBad);
      _pkgFocus.requestFocus();
      return;
    }
    _tick(pkg, true);
    if (_pkgError.isEmpty) {
      _pkgCtrl.clear();
    } else {
      _pkgFocus.requestFocus();
    }
    setState(() {});
  }

  ClassicNoticeSpec _stateOf(
    AppLocalizations l10n,
    Json v,
    Json inst,
    bool online,
  ) {
    final mark = online
        ? (widget.svc.store.proxyMarks[_index] ??
              (v['mark'] is Json ? obj(v['mark']) : null))
        : null;
    final apps = v['apps'] is List ? (v['apps'] as List) : const [];
    final n = apps.length;
    final wait = mark?['tone'] == 'info' ? l10n.clSaveTagNext : '';
    final retryActs = [
      ClassicNoticeBtn(
        text: _asking == 'read' ? l10n.clProxyTesting : l10n.clActRetry,
        onTap: () {
          if (_asking.isEmpty) unawaited(_read());
        },
      ),
    ];
    if (v['enabled'] != true) {
      return ClassicNoticeSpec(
        tone: 'idle',
        title: l10n.clProxyOff,
        text: wait,
      );
    }
    if (n == 0) {
      return ClassicNoticeSpec(
        tone: 'warn',
        title: l10n.clProxyNoApp,
        text: l10n.clProxyNoAppNote,
      );
    }
    if (wait.isNotEmpty) {
      return ClassicNoticeSpec(
        tone: 'idle',
        title: l10n.clProxyPicked(n),
        text: wait,
      );
    }
    if (mark?['unreachable'] == true) {
      return ClassicNoticeSpec(
        tone: 'err',
        title: l10n.clProxyBad,
        text: l10n.clProxyBadNote(n),
        acts: retryActs,
      );
    }
    if (mark?['tone'] == 'ok') {
      return ClassicNoticeSpec(
        tone: 'ok',
        title: l10n.clProxyOn(n),
      );
    }
    if (mark != null) {
      return ClassicNoticeSpec(
        tone: val(mark['tone'], 'idle'),
        title: l10n.clProxyOdd,
        text: val(mark['text']),
        acts: retryActs,
      );
    }
    return ClassicNoticeSpec(
      tone: 'idle',
      title: l10n.clProxyLater(n),
    );
  }

  Future<void> _save() async {
    final api = widget.svc.store.api;
    if (api == null || _asking.isNotEmpty) return;
    final l10n = AppLocalizations.of(context);
    final sent = _draft();
    setState(() => _asking = 'save');
    try {
      final body = <String, Object?>{
        ...sent,
        if (sent['server'] != null) 'server': _wire(val(sent['server'])),
      };
      final r = await api.putProxy(_index, body);
      if (!mounted) return;
      _taken(r);
      final cur = _draft();
      final remaining = <String, Object?>{};
      cur.forEach((k, x) {
        final same = (k == 'apps')
            ? _sameList(
                x is List ? x.whereType<String>().toList() : const [],
                sent[k] is List
                    ? (sent[k] as List).whereType<String>().toList()
                    : const [],
              )
            : sent[k] == x;
        if (!same) remaining[k] = x;
      });
      widget.svc.edits.keepDraft(_index, 'proxy', remaining);
      await widget.svc.store.loadInstances();
      if (!mounted) return;

      final notes = r['notes'] is List
          ? (r['notes'] as List).whereType<String>().join('\n')
          : '';
      final applied = val(r['applied']);
      final rMark = r['mark'] is Json ? obj(r['mark']) : null;
      final nextBoot =
          ClassicEngineCaps.engineCapsOf(widget.inst)?['proxy_next_boot'] ==
          true;
      if (applied == 'failed') {
        widget.svc.toasts.show(
          l10n,
          k: 'bad',
          title: l10n.clProxyOkBad,
          text: val(r['error']),
        );
      } else if (applied == 'now' &&
          rMark?['tone'] == 'err' &&
          rMark?['unreachable'] != true) {
        widget.svc.toasts.show(
          l10n,
          k: 'warn',
          title: l10n.clProxyOkBad,
          text: val(rMark?['text']),
        );
      } else if (nextBoot) {
        widget.svc.toasts.show(
          l10n,
          k: 'ok',
          title: widget.inst['running'] == true
              ? l10n.clSaveNext
              : l10n.clSaveOk,
          text: notes,
        );
      } else if (applied == 'now' ||
          (applied == 'off' && widget.inst['status'] == 'online')) {
        widget.svc.toasts.show(
          l10n,
          k: 'ok',
          title: l10n.clProxyOkNow,
          text: notes,
        );
      } else if (applied == 'off') {
        widget.svc.toasts.show(l10n, k: 'ok', title: l10n.clSaveOk, text: notes);
      } else {
        widget.svc.toasts.show(
          l10n,
          k: 'ok',
          title: l10n.clProxyOkBoot,
          text: notes,
        );
      }
    } catch (e) {
      if (!mounted) return;
      final ref = sent['server'] != null ? _refused(l10n, e) : null;
      if (ref != null) {
        _probeResult = ref;
        _serverFocus.requestFocus();
      } else {
        widget.svc.toasts.toastError(l10n, e);
      }
    } finally {
      if (mounted) setState(() => _asking = '');
    }
  }

  void _discard() {
    if (_asking == 'save') return;
    _probeResult = null;
    _droppedAuth = false;
    _pkgError = '';
    if (_saved != null) {
      _extra = List<String>.from(_savedField('apps') as List<String>);
    }
    widget.svc.edits.keepDraft(_index, 'proxy', const {});
    if (_saved != null) {
      _serverCtrl.text = val(_savedField('server'));
    }
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = ClassicTokensScope.of(context);
    final inst = widget.inst;
    final online = inst['status'] == 'online' && val(inst['busy']).isEmpty;
    final draftMap = _draft();
    final draftCount = draftMap.length;
    final ready = _saved != null;
    final apps = ready ? (_value('apps') as List<String>) : const <String>[];
    final known = _packages ??
        [
          for (final a in widget.svc.apps.appsOf(_index))
            if (a['system'] != true) a,
        ];
    final knownSet = {for (final x in known) val(x['package'])};
    final allApps = <({String pkg, String name, String icon, bool missing})>[
      for (final x in known)
        (
          pkg: val(x['package']),
          name: widget.svc.apps.appName(_index, val(x['package'])) ==
                  val(x['package'])
              ? val(x['name'], val(x['package']))
              : widget.svc.apps.appName(_index, val(x['package'])),
          icon: val(
            widget.svc.apps.appsOf(_index).cast<Json?>().firstWhere(
              (q) => q?['package'] == x['package'],
              orElse: () => null,
            )?['icon'],
          ),
          missing: false,
        ),
      for (final pkg in _extra)
        if (!knownSet.contains(pkg))
          (pkg: pkg, name: pkg, icon: '', missing: _packages != null),
    ];

    final nextBoot =
        ClassicEngineCaps.engineCapsOf(inst)?['proxy_next_boot'] == true;
    final footLabel = draftCount > 0
        ? (inst['running'] != true
              ? l10n.clSaveChanged(draftCount)
              : nextBoot
              ? l10n.clProxyChangedNext(draftCount)
              : online
              ? l10n.clProxyChangedNow(draftCount)
              : l10n.clSaveChanged(draftCount))
        : '';

    return ClassicPaneScaffold(
      svc: widget.svc,
      title: l10n.clPageProxy,
      foot: ready && draftCount > 0
          ? Row(
              children: [
                Expanded(
                  child: Text(
                    footLabel,
                    style: tokens.textStyle(size: 12.5, color: tokens.ink2),
                  ),
                ),
                ClassicButton(
                  label: l10n.clActDiscard,
                  disabled: _asking == 'save',
                  onTap: _discard,
                ),
                const SizedBox(width: 8),
                ClassicButton(
                  label: l10n.clActSave,
                  variant: ClassicButtonVariant.primary,
                  disabled: _asking.isNotEmpty,
                  busy: _asking == 'save',
                  onTap: () => unawaited(_save()),
                ),
              ],
            )
          : null,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ClassicSection(
            first: true,
            children: [
              if (!ready && _bad == null)
                ClassicMeter(
                  progress: classicRoamingProgress(l10n.clProxyReading),
                )
              else if (!ready && _bad != null)
                ClassicNoticeBanner(
                  spec: ClassicNoticeSpec(
                    tone: 'err',
                    title: _bad is Problem
                        ? (_bad as Problem).message
                        : _bad.toString(),
                    text: _bad is Problem
                        ? val((_bad as Problem).details['advice'])
                        : '',
                    acts: [
                      ClassicNoticeBtn(
                        text: l10n.clActRetry,
                        onTap: () {
                          if (_asking.isEmpty) unawaited(_read());
                        },
                      ),
                    ],
                  ),
                )
              else ...[
                ClassicNoticeBanner(
                  spec: _stateOf(l10n, _saved!, inst, online),
                ),
                ClassicLine(
                  name: l10n.clProxySw,
                  control: ClassicSwitch(
                    value: _value('enabled') == true,
                    onChanged: (v) => _setField('enabled', v),
                  ),
                ),
              ],
            ],
          ),
          if (ready) ...[
            ClassicSection(
              title: l10n.clProxyAddr,
              children: [
                ClassicTextBox(
                  controller: _serverCtrl,
                  focusNode: _serverFocus,
                  mono: true,
                  placeholder: 'socks5://127.0.0.1:7890',
                  invalid: _probeResult?.tone == 'err',
                  onSubmitted: (_) => unawaited(_probe(false)),
                  onChanged: (v) {
                    _probeResult = null;
                    _droppedAuth = false;
                    _setField('server', v.trim());
                  },
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: ClassicButton(
                        label: l10n.clProxySys,
                        disabled: _asking.isNotEmpty,
                        onTap: () => unawaited(_probe(true)),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ClassicButton(
                        label: _asking == 'probe'
                            ? l10n.clProxyTesting
                            : l10n.clProxyTest,
                        disabled:
                            _asking.isNotEmpty ||
                            _serverCtrl.text.trim().isEmpty,
                        busy: _asking == 'probe',
                        onTap: () => unawaited(_probe(false)),
                      ),
                    ),
                  ],
                ),
                ClassicTip(
                  _probeResult != null ? _probeResult!.text : l10n.clProxyAddrTip,
                  tone: _probeResult == null
                      ? ''
                      : (_probeResult!.tone == 'err'
                            ? 'bad'
                            : _probeResult!.tone),
                ),
                if (_droppedAuth &&
                    _probeResult != null &&
                    _probeResult!.text != l10n.clProxyAuth)
                  ClassicTip(l10n.clProxyAuth, tone: 'warn'),
              ],
            ),
            ClassicSection(
              title: l10n.clProxyWhich(apps.length),
              children: [
                for (var k = 0; k < allApps.length; k++)
                  ClassicPickRow(
                    name: allApps[k].name,
                    note: allApps[k].missing
                        ? l10n.clProxyNotIn
                        : (allApps[k].name == allApps[k].pkg
                              ? ''
                              : allApps[k].pkg),
                    lead: ClassicAppIcon(
                      apps: widget.svc.apps,
                      app: {
                        'name': allApps[k].name,
                        'package': allApps[k].pkg,
                        'icon': allApps[k].icon,
                      },
                      size: 28,
                    ),
                    selected: apps.contains(allApps[k].pkg),
                    showDivider: k > 0,
                    onTap: () => _tick(
                      allApps[k].pkg,
                      !apps.contains(allApps[k].pkg),
                    ),
                  ),
                if (_noList || allApps.isEmpty)
                  ClassicTip(
                    _noList
                        ? l10n.clProxyNoList
                        : _packages != null
                        ? l10n.clAppNoneHere
                        : online
                        ? ''
                        : l10n.clAppLater,
                    tone: 'lead',
                  ),
                if (apps.isNotEmpty && !apps.contains(_gmsPkg))
                  ClassicNoticeBanner(
                    spec: ClassicNoticeSpec(
                      tone: 'idle',
                      title: l10n.clProxyGms,
                      acts: [
                        ClassicNoticeBtn(
                          text: l10n.clProxyGmsYes,
                          onTap: () => _tick(_gmsPkg, true),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: ClassicTextBox(
                        controller: _pkgCtrl,
                        focusNode: _pkgFocus,
                        mono: true,
                        placeholder: l10n.clProxyPkg,
                        invalid: _pkgError.isNotEmpty,
                        onSubmitted: (_) => _addTyped(),
                        onChanged: (_) => setState(() => _pkgError = ''),
                      ),
                    ),
                    const SizedBox(width: 8),
                    ClassicButton(
                      label: l10n.clActAdd,
                      disabled: _pkgCtrl.text.trim().isEmpty,
                      onTap: _addTyped,
                    ),
                  ],
                ),
                if (_pkgError.isNotEmpty) ClassicTip(_pkgError, tone: 'bad'),
                ClassicTip(l10n.clProxyTip),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
