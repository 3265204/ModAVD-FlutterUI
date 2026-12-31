import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../../../backend.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../state/classic_format.dart';
import '../state/classic_inst_rows.dart';
import '../state/classic_pane_controller.dart';
import '../state/classic_problems.dart';
import '../state/classic_receipts.dart';
import '../state/classic_tokens.dart';
import 'classic_pane_parts.dart';

/// Game APK + data import pane (`pane-import.js`).
class ClassicPaneImport extends StatefulWidget {
  const ClassicPaneImport({super.key, required this.svc, required this.inst});

  final ClassicPaneServices svc;
  final Json inst;

  @override
  State<ClassicPaneImport> createState() => _ClassicPaneImportState();
}

class _ImportDirNode {
  _ImportDirNode({
    required this.name,
    required this.path,
    required this.directory,
  });

  final String name;
  final String path;
  final bool directory;
}

class _ClassicPaneImportState extends State<ClassicPaneImport> {
  static const List<String> _importKinds = ['import-game'];
  static final Map<String, ({String name, Json source, List<Json> games})>
      _sent = {};
  static final Set<String> _over = {};

  final TextEditingController _portCtrl = TextEditingController();
  final FocusNode _portFocus = FocusNode();

  List<Json>? _sources;
  Json? _direct;
  bool _connecting = false;
  String? _portError;
  List<String> _names = const [];
  bool _readingSources = false;
  Object? _badFrom;
  String _fromKey = '';

  List<Json>? _games;
  Object? _badGames;
  bool _readingGames = false;
  Json? _browsingSource;
  int _browseSeq = 0;
  int _sumSeq = 0;

  final Set<String> _pickedGames = {};
  final Set<String> _readyGames = {};
  final Map<String, Set<String>> _pickedDirs = {};
  final Map<String, List<_ImportDirNode>> _dirCache = {};
  final Set<String> _loadingDirs = {};
  final Map<String, String> _dirErrors = {};
  final Set<String> _expandedGames = {};
  final Set<String> _expandedDirs = {};

  bool _overwrite = false;
  Json? _estimate;
  bool _estimating = false;
  String _startingName = '';

  int get _index => widget.inst['index'] as int;

  @override
  void initState() {
    super.initState();
    _markInitialStaleEnd();
  }

  @override
  void didUpdateWidget(covariant ClassicPaneImport oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.inst['index'] != widget.inst['index']) {
      _leaveSource();
      _sources = null;
      _direct = null;
      _badFrom = null;
      _markInitialStaleEnd();
    }
  }

  @override
  void dispose() {
    final end = _ended();
    if (end != null && end.failed == 0) {
      _over.add(val(end.job['id']));
    }
    _leaveSource();
    _portCtrl.dispose();
    _portFocus.dispose();
    super.dispose();
  }

  void _markInitialStaleEnd() {
    final old = _ended();
    if (old != null && old.job['state'] == 'failed') {
      final unseen = ClassicProblems.unseenProblems(
        AppLocalizations.of(context),
        widget.svc.store,
      );
      if (!unseen.any((p) => p.job == old.job['id'])) {
        _over.add(val(old.job['id']));
      }
    }
  }

  static String _keyOf(Json p) =>
      '${val(p['kind'])}|${val(p['installation'])}|${p['index']}';

  String _makerOf(AppLocalizations l10n, Json p) {
    final kind = val(p['kind']);
    if (kind == 'adb') return 'ADB';
    final edition = val(p['edition']);
    if (edition.isNotEmpty) return edition;
    return kind == 'mumu' ? 'MuMu' : l10n.clImpLd;
  }

  List<String> _namesOf(AppLocalizations l10n, List<Json> list) {
    final plain = [
      for (final p in list)
        if (val(p['kind']) == 'modavd')
          ClassicFormat.label(
            widget.svc.store.instanceByIndex(p['index'] as int?) ??
                {'index': p['index'] ?? 0, 'title': p['name']},
          )
        else
          [
            _makerOf(l10n, p),
            if ((p['index'] is int && (p['index'] as int) >= 0) &&
                val(p['name']).isNotEmpty)
              val(p['name']),
          ].join(' · '),
    ];
    final numbered = [
      for (var k = 0; k < list.length; k++)
        plain.indexOf(plain[k]) != plain.lastIndexOf(plain[k])
            ? '${plain[k]} (${list[k]['index']})'
            : plain[k],
    ];
    return [
      for (var k = 0; k < list.length; k++)
        () {
          final id = val(list[k]['installation']);
          if (id.isEmpty ||
              numbered.indexOf(numbered[k]) ==
                  numbered.lastIndexOf(numbered[k])) {
            return numbered[k];
          }
          final others = [
            for (var j = 0; j < list.length; j++)
              if (numbered[j] == numbered[k] &&
                  val(list[j]['installation']) != id)
                list[j],
          ];
          var shortLen = id.length < 8 ? id.length : 8;
          while (shortLen < id.length &&
              others.any(
                (p) => val(p['installation']).startsWith(id.substring(0, shortLen)),
              )) {
            shortLen++;
          }
          return '${numbered[k]} · #${id.substring(0, shortLen)}';
        }(),
    ];
  }

  static bool _under(String path, Set<String> set) =>
      set.any((x) => path.startsWith('$x/'));

  List<String> _dataOf(String pkg) {
    final paths = _pickedDirs[pkg] ?? const <String>{};
    final sorted = paths.toList()..sort();
    return [for (final x in sorted) if (!_under(x, paths)) x];
  }

  String _dirNameOf(AppLocalizations l10n, String path) => switch (path) {
    'files' => l10n.clImpFiles,
    'cache' => l10n.clImpCache,
    _ => path,
  };

  Json? _chosen() {
    final list = _sources;
    if (list == null || _fromKey.isEmpty) return null;
    for (final p in list) {
      if (_keyOf(p) == _fromKey) return p;
    }
    return null;
  }

  Json _origin(Json p) => {
    'player': val(p['kind']),
    'source': p['index'],
    if (val(p['installation']).isNotEmpty)
      'installation': val(p['installation']),
  };

  void _leaveSource() {
    _browseSeq++;
    _sumSeq++;
    final api = widget.svc.store.api;
    final b = _browsingSource;
    if (b != null && api != null) {
      unawaited(api.post('/game-sources/browse/end', b).catchError((_) => <String, dynamic>{}));
    }
    _browsingSource = null;
    _overwrite = false;
    _fromKey = '';
    _games = null;
    _badGames = null;
    _readingGames = false;
    _pickedGames.clear();
    _readyGames.clear();
    _pickedDirs.clear();
    _dirCache.clear();
    _loadingDirs.clear();
    _dirErrors.clear();
    _expandedGames.clear();
    _expandedDirs.clear();
    _estimate = null;
    _estimating = false;
  }

  void _clearDirect() {
    final d = _direct;
    if (d == null) return;
    if (_chosen() == d) _leaveSource();
    _sources = [for (final p in (_sources ?? const <Json>[])) if (p != d) p];
    _direct = null;
    if (mounted) {
      _names = _namesOf(AppLocalizations.of(context), _sources ?? const <Json>[]);
    }
  }

  Future<void> _readSources() async {
    final api = widget.svc.store.api;
    if (api == null || _readingSources) return;
    final l10n = AppLocalizations.of(context);
    setState(() {
      _readingSources = true;
      _badFrom = null;
    });
    List<Json> found = [];
    try {
      final raw = await api.request(
        'GET',
        '/game-sources',
        query: {'target': '$_index'},
      );
      found = rows(raw is Map ? (raw['sources'] ?? raw['items'] ?? raw) : raw);
    } catch (e) {
      if (!mounted) return;
      _badFrom = e;
    }
    if (!mounted) return;
    final next = <Json>[?_direct, ...found];
    _sources = next;
    _names = _namesOf(l10n, next);
    _readingSources = false;
    if (_fromKey.isNotEmpty && _chosen() == null) {
      _leaveSource();
    } else if (_fromKey.isNotEmpty &&
        _badGames != null &&
        val(_chosen()?['kind']) != 'adb') {
      unawaited(_readGames());
    }
    setState(() {});
  }

  Future<void> _chooseFolder() async {
    final api = widget.svc.store.api;
    if (api == null || _readingSources) return;
    final l10n = AppLocalizations.of(context);
    setState(() => _readingSources = true);
    try {
      final raw = await api.request(
        'POST',
        '/game-sources/pick',
        body: const <String, dynamic>{},
      );
      if (!mounted) return;
      final added = rows(
        raw is Map ? (raw['sources'] ?? raw['items'] ?? raw) : raw,
      );
      if (added.isNotEmpty) {
        _leaveSource();
        final instId = val(added.first['installation']);
        final next = <Json>[
          ...added,
          for (final p in (_sources ?? const <Json>[]))
            if (val(p['installation']) != instId) p,
        ];
        _sources = next;
        _names = _namesOf(l10n, next);
        _badFrom = null;
      }
    } catch (e) {
      if (mounted) _badFrom = e;
    } finally {
      if (mounted) setState(() => _readingSources = false);
    }
  }

  Future<void> _connectPort() async {
    final api = widget.svc.store.api;
    if (api == null || _connecting) return;
    final l10n = AppLocalizations.of(context);
    final raw = _portCtrl.text.trim();
    final n = int.tryParse(raw);
    if (!RegExp(r'^\d{1,5}$').hasMatch(raw) ||
        n == null ||
        n <= 0 ||
        n > 65535 ||
        n == 5037) {
      setState(() => _portError = l10n.clImpPortRange);
      _portFocus.requestFocus();
      return;
    }
    _leaveSource();
    _clearDirect();
    setState(() {
      _portError = null;
      _connecting = true;
    });
    try {
      final p = await api.addAdbGameSource(n);
      if (!mounted) return;
      _direct = p;
      final next = <Json>[p, ...(_sources ?? const <Json>[])];
      _sources = next;
      _names = _namesOf(l10n, next);
      _choose(_keyOf(p));
    } catch (e) {
      if (mounted) {
        _portError = e is Problem ? e.message : e.toString();
      }
    } finally {
      if (mounted) setState(() => _connecting = false);
    }
  }

  void _choose(String key) {
    if (key == _fromKey) return;
    _leaveSource();
    setState(() => _fromKey = key);
    unawaited(_readGames());
  }

  Future<void> _readGames() async {
    final src = _chosen();
    final api = widget.svc.store.api;
    if (src == null || api == null) return;
    final seq = ++_browseSeq;
    final source = _origin(src);
    setState(() {
      _games = null;
      _badGames = null;
      _readingGames = true;
      _estimate = null;
      _browsingSource = source;
    });
    try {
      final raw = await api.request(
        'POST',
        '/game-sources/browse',
        body: {...source, 'target': _index, 'names': true},
      );
      if (!mounted || seq != _browseSeq) return;
      final items = rows(
        raw is Map ? (raw['games'] ?? raw['packages'] ?? raw['apps']) : raw,
      );
      final whole = val(source['player']) == 'modavd';
      final normalized = <Json>[];
      for (final x in items) {
        final pkg = val(x['package']);
        if (pkg.isEmpty) continue;
        final name = val(x['name']).trim();
        normalized.add({
          ...x,
          'package': pkg,
          'name': name.isNotEmpty ? name : pkg,
        });
        if (whole) _readyGames.add(pkg);
      }
      setState(() {
        _games = normalized;
        _readingGames = false;
      });
    } catch (e) {
      if (!mounted || seq != _browseSeq) return;
      setState(() {
        _badGames = e;
        _readingGames = false;
      });
    }
  }

  Future<List<_ImportDirNode>?> _loadDirLevel(String pkg, String relPath) async {
    final src = _chosen();
    final api = widget.svc.store.api;
    if (src == null || api == null) return null;
    final l10n = AppLocalizations.of(context);
    final source = _origin(src);
    final cacheKey = '$pkg|$relPath';
    if (_dirCache.containsKey(cacheKey)) return _dirCache[cacheKey];
    if (_loadingDirs.contains(cacheKey)) return null;
    final seq = _browseSeq;
    setState(() {
      _loadingDirs.add(cacheKey);
      _dirErrors.remove(cacheKey);
    });
    try {
      final raw = await api.request(
        'POST',
        '/game-sources/browse',
        body: {
          ...source,
          'package': pkg,
          'path': relPath,
        },
      );
      if (!mounted || seq != _browseSeq) return null;
      final items = rows(
        raw is Map ? (raw['entries'] ?? raw['dirs'] ?? raw['items']) : raw,
      );
      final nodes = [
        for (final item in items)
          _ImportDirNode(
            name: val(item['name']),
            path: relPath.isEmpty
                ? val(item['name'])
                : '$relPath/${val(item['name'])}',
            directory: item['directory'] == true,
          ),
      ];
      setState(() {
        _loadingDirs.remove(cacheKey);
        _dirCache[cacheKey] = nodes;
      });
      return nodes;
    } catch (e) {
      if (!mounted || seq != _browseSeq) return null;
      setState(() {
        _loadingDirs.remove(cacheKey);
        _dirErrors[cacheKey] = val(source['player']) == 'adb'
            ? (e is Problem && e.message.isNotEmpty
                  ? e.message
                  : l10n.clImpCheckFailed)
            : l10n.clImpBadDir;
      });
      return null;
    }
  }

  Future<void> _beginGameDirs(String pkg) async {
    if (_readyGames.contains(pkg)) return;
    final items = await _loadDirLevel(pkg, '');
    if (!mounted || items == null || _readyGames.contains(pkg)) return;
    if (items.any((x) => x.name == 'files' && x.directory)) {
      _pickedDirs.putIfAbsent(pkg, () => {}).add('files');
    }
    setState(() => _readyGames.add(pkg));
    unawaited(_countEstimate());
  }

  Future<void> _countEstimate() async {
    final src = _chosen();
    final api = widget.svc.store.api;
    final seq = ++_sumSeq;
    setState(() {
      _estimate = null;
      _estimating = false;
    });
    if (src == null ||
        api == null ||
        _pickedGames.isEmpty ||
        _pickedGames.any((pkg) => !_readyGames.contains(pkg))) {
      return;
    }
    final whole = val(src['kind']) == 'modavd';
    final gamesBody = <Json>[
      for (final g in (_games ?? const <Json>[]))
        if (_pickedGames.contains(val(g['package'])))
          whole
              ? {
                  'package': val(g['package']),
                  if (g['apk_bytes'] != null) 'apk_bytes': g['apk_bytes'],
                  if (g['resource_bytes'] != null)
                    'resource_bytes': g['resource_bytes'],
                }
              : {
                  'package': val(g['package']),
                  'data': _dataOf(val(g['package'])),
                },
    ];
    setState(() => _estimating = true);
    try {
      final got = await api.estimateGameImport(_index, {
        ..._origin(src),
        'games': gamesBody,
      });
      if (!mounted || seq != _sumSeq) return;
      setState(() {
        _estimating = false;
        _estimate = got;
      });
    } catch (_) {
      if (!mounted || seq != _sumSeq) return;
      setState(() {
        _estimating = false;
        _estimate = null;
      });
    }
  }

  Future<void> _sendImport(
    String name,
    Json source,
    List<Json> allGames,
  ) async {
    _sumSeq++;
    setState(() => _startingName = name);
    final job = await widget.svc.actions.importGames(
      context,
      _index,
      source,
      allGames,
    );
    if (!mounted) return;
    setState(() => _startingName = '');
    if (job != null) {
      final jid = val(job['id']);
      if (jid.isNotEmpty) {
        _sent[jid] = (name: name, source: source, games: allGames);
      }
      for (final j in widget.svc.store.jobsSorted()) {
        final otherId = val(j['id']);
        if (j['index'] == _index &&
            _importKinds.contains(j['kind']) &&
            otherId != jid) {
          _settleJob(j);
        }
      }
      _leaveSource();
      setState(() {});
    } else if (_fromKey.isNotEmpty) {
      final c = _chosen();
      if (c != null) _browsingSource = _origin(c);
      unawaited(_countEstimate());
    }
  }

  ({Json job, List<Json> all, List<Json> good, int failed})? _ended() {
    final job = classicLastOf(widget.svc.store, _index, _importKinds);
    if (job == null ||
        job['state'] == 'running' ||
        _over.contains(val(job['id']))) {
      return null;
    }
    final all = job['result'] is List ? rows(job['result']) : const <Json>[];
    final good = <Json>[
      for (final g in all)
        if (g['error'] == null && g['incomplete'] != true) g,
    ];
    final jid = val(job['id']);
    final wanted = job['state'] == 'done'
        ? 0
        : (_sent[jid]?.games.length ??
              val(job['target'])
                  .split(' ')
                  .skip(1)
                  .where((s) => s.isNotEmpty)
                  .length);
    final total = [
      wanted,
      all.length,
      job['state'] == 'failed' ? 1 : 0,
    ].reduce((a, b) => a > b ? a : b);
    return (job: job, all: all, good: good, failed: total - good.length);
  }

  void _settleJob(Json job) {
    final jid = val(job['id']);
    _over.add(jid);
    _overwrite = false;
    final unseen = ClassicProblems.unseenProblems(
      AppLocalizations.of(context),
      widget.svc.store,
    ).where((p) => p.job == jid).toList();
    ClassicProblems.markSeen(widget.svc.store, unseen);
    setState(() {});
  }

  ({ClassicNoticeSpec spec, bool differs}) _sayEnd(
    AppLocalizations l10n,
    ({Json job, List<Json> all, List<Json> good, int failed}) end,
  ) {
    final job = end.job;
    final all = end.all;
    final good = end.good;
    if (end.failed == 0) {
      final skipped = good.any(
        (g) =>
            (g['skipped_dirs'] is List &&
                (g['skipped_dirs'] as List).isNotEmpty) ||
            (g['skipped_files'] is num && (g['skipped_files'] as num) > 0),
      );
      return (
        spec: ClassicNoticeSpec(
          tone: skipped ? 'warn' : 'ok',
          title: l10n.clImpOk,
          text: [
            if (skipped) l10n.clImpSkipped,
            l10n.clImpOkNote,
          ].join('\n'),
        ),
        differs: false,
      );
    }
    final differs = obj(job['error'])['code'] == 'already_exists' ||
        all.any((g) => g['retry'] == 'overwrite');
    final each = [
      for (final g in all)
        if (g['error'] != null && g['retry'] != 'overwrite')
          '${val(g['name'], widget.svc.apps.appName(_index, val(g['package'])))}${ClassicFormat.colon(l10n)}${g['error']}',
    ];
    final why = (ClassicReceipts.isFull(job) || (!differs && each.isEmpty))
        ? [ClassicReceipts.whyTask(l10n, widget.svc.store, job, widget.inst).text]
        : each;
    return (
      spec: ClassicNoticeSpec(
        tone: good.isNotEmpty ? 'warn' : 'err',
        title: good.isNotEmpty
            ? l10n.clDoneImportPart(good.length, end.failed)
            : l10n.clImpBad,
        text: [
          ...why,
          if (differs) l10n.clImpDiffers,
        ].where((s) => s.isNotEmpty).join('\n'),
        acts: (ClassicReceipts.isFull(job) &&
                ClassicReceipts.inRoot(widget.svc.store, job))
            ? [
                ClassicNoticeBtn(
                  text: l10n.clStripUsage,
                  onTap: () => widget.svc.pane.openPane(
                    const ClassicPaneLocation(kind: 'set', field: 'usage'),
                  ),
                ),
              ]
            : const [],
      ),
      differs: differs,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = ClassicTokensScope.of(context);
    final store = widget.svc.store;
    final inst = widget.inst;
    final v = widget.svc.cardLook.viewState(inst, store);
    final closed = ClassicGate.isClosed(widget.svc, inst, 'on');
    final doing = classicTaskOf(context, widget.svc, inst, _importKinds);
    final end = (doing != null || _startingName.isNotEmpty) ? null : _ended();
    final form = !closed && doing == null && end == null && _startingName.isEmpty;

    if (form && _sources == null && !_readingSources) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _sources == null && !_readingSources) {
          unawaited(_readSources());
        }
      });
    }

    final chosen = _chosen();
    final hasGamesBox = form &&
        (!_readingSources || val(chosen?['kind']) == 'adb') &&
        _fromKey.isNotEmpty;

    final shownSources = _readingSources
        ? [?_direct]
        : (_sources ?? const <Json>[]);

    final estBytes = _estimate?['bytes'] is num ? _estimate!['bytes'] as num : 0;
    final estSec = _estimate?['seconds'] is num
        ? (_estimate!['seconds'] as num).ceil()
        : 0;
    final leftBytes = obj(inst['data_space'])['host_free_bytes'] is num
        ? (obj(inst['data_space'])['host_free_bytes'] as num)
        : 0;
    final spaceSmall =
        !_estimating && _estimate != null && leftBytes > 0 && estBytes > leftBytes;
    final readyPicked =
        _pickedGames.isNotEmpty &&
        _pickedGames.every((pkg) => _readyGames.contains(pkg));
    final taken = v.kind.isNotEmpty || val(inst['busy']).isNotEmpty;

    String footText() {
      if (_estimating) return l10n.clImpCounting;
      if (_estimate == null) return '';
      final sz = ClassicFormat.shortBytes(estBytes);
      return estSec >= 90
          ? l10n.clImpFootMin(sz, (estSec / 60).ceil())
          : l10n.clImpFootSec(sz, estSec);
    }

    final canApps = ClassicInstRows.appsNow(
      l10n,
      inst,
      store,
      widget.svc.cardLook,
    );

    final activeName = _startingName.isNotEmpty
        ? _startingName
        : _sent[val(v.job?['id'])]?.name;

    final endSaid = end != null ? _sayEnd(l10n, end) : null;
    final endSent = end != null ? _sent[val(end.job['id'])] : null;

    return ClassicPaneScaffold(
      svc: widget.svc,
      title: l10n.clPageImport,
      foot: hasGamesBox && _games != null && _games!.isNotEmpty
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (spaceSmall)
                  ClassicNoticeBanner(
                    spec: ClassicNoticeSpec(
                      tone: 'err',
                      title: l10n.clImpFull,
                      text: l10n.clPartRoomOn(
                        ClassicFormat.shortBytes(estBytes),
                        ClassicFormat.shortBytes(leftBytes),
                        ClassicFormat.driveOf(
                          val(inst['path'], val(store.list?['root'])),
                        ),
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
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        footText(),
                        style: tokens.textStyle(
                          size: 12.5,
                          color: tokens.ink2,
                          tabular: true,
                        ),
                      ),
                    ),
                    ClassicButton(
                      label: l10n.clImpGo,
                      variant: ClassicButtonVariant.primary,
                      disabled: !readyPicked || spaceSmall || taken,
                      tooltip: taken ? l10n.clMenuTaken : '',
                      onTap: (!readyPicked || spaceSmall || taken)
                          ? null
                          : () {
                              final all = <Json>[
                                for (final pkg in _pickedGames)
                                  {
                                    'package': pkg,
                                    'overwrite': _overwrite,
                                    'data': _dataOf(pkg),
                                  },
                              ];
                              final nameIndex = _sources?.indexOf(chosen!) ?? -1;
                              final labelName =
                                  (nameIndex >= 0 && nameIndex < _names.length)
                                  ? _names[nameIndex]
                                  : '';
                              final srcPayload = _origin(chosen!);
                              _browsingSource = null;
                              unawaited(
                                _sendImport(labelName, srcPayload, all),
                              );
                            },
                    ),
                  ],
                ),
              ],
            )
          : null,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (closed && doing == null && end == null)
            ClassicSection(
              first: true,
              children: [
                ClassicGate(
                  svc: widget.svc,
                  inst: inst,
                  need: 'on',
                  text: l10n.clMenuImportOff,
                ),
              ],
            ),
          if (doing != null)
            ClassicSection(
              first: true,
              children: [
                ClassicTaskRow(
                  task: ClassicTaskSpec(
                    title: (activeName != null && activeName.isNotEmpty)
                        ? l10n.clImpIng(activeName)
                        : l10n.clDoingImportGame,
                    progress: doing.progress,
                    onCancel: doing.onCancel,
                  ),
                ),
                ClassicTip(l10n.clImpBg),
              ],
            ),
          if (end != null && endSaid != null)
            ClassicSection(
              first: true,
              children: [
                ClassicNoticeBanner(spec: endSaid.spec),
                if (endSaid.differs && endSent != null)
                  ClassicLine(
                    name: l10n.clImpOver,
                    note: l10n.clImpOverNote,
                    control: ClassicSwitch(
                      value: _overwrite,
                      onChanged: (on) => setState(() => _overwrite = on),
                    ),
                  ),
                const SizedBox(height: 8),
                if (end.failed == 0)
                  ClassicButton(
                    label: l10n.clImpOpen,
                    variant: ClassicButtonVariant.primary,
                    wide: true,
                    disabled: canApps.act.isEmpty,
                    tooltip: canApps.why,
                    onTap: canApps.act.isEmpty
                        ? null
                        : () {
                            if (end.good.length == 1) {
                              unawaited(
                                widget.svc.actions.openApp(
                                  context,
                                  _index,
                                  val(end.good.first['package']),
                                ),
                              );
                            } else {
                              widget.svc.pane.openPane(
                                ClassicPaneLocation(
                                  kind: 'inst',
                                  id: _index,
                                  page: 'apps',
                                ),
                              );
                            }
                          },
                  )
                else if (endSent != null)
                  ClassicButton(
                    label: l10n.clActRetry,
                    variant: ClassicButtonVariant.primary,
                    wide: true,
                    disabled:
                        closed || v.kind.isNotEmpty || val(inst['busy']).isNotEmpty,
                    tooltip: closed
                        ? l10n.clMenuImportOff
                        : (v.kind.isNotEmpty || val(inst['busy']).isNotEmpty
                              ? l10n.clMenuTaken
                              : ''),
                    onTap: () {
                      final goodPkgs = {
                        for (final g in end.good) val(g['package']),
                      };
                      final rest = <Json>[
                        for (final g in endSent.games)
                          if (!goodPkgs.contains(val(g['package'])))
                            {
                              ...g,
                              'overwrite':
                                  (g['overwrite'] == true) || _overwrite,
                            },
                      ];
                      unawaited(
                        _sendImport(endSent.name, endSent.source, rest),
                      );
                    },
                  ),
                const SizedBox(height: 8),
                ClassicButton(
                  label: l10n.clImpAgain,
                  wide: true,
                  onTap: () {
                    _settleJob(end.job);
                    unawaited(_readSources());
                  },
                ),
              ],
            ),
          if (form) ...[
            ClassicSection(
              first: true,
              title: l10n.clImpFrom,
              trailing: ClassicButton(
                label: l10n.clImpRefresh,
                mini: true,
                disabled: _readingSources,
                onTap: () => unawaited(_readSources()),
              ),
              children: [
                if (_readingSources)
                  ClassicMeter(
                    progress: classicRoamingProgress(l10n.clImpReading),
                  ),
                for (var k = 0; k < shownSources.length; k++)
                  ClassicPickRow(
                    name: () {
                      final idx = _sources?.indexOf(shownSources[k]) ?? -1;
                      return (idx >= 0 && idx < _names.length)
                          ? _names[idx]
                          : _makerOf(l10n, shownSources[k]);
                    }(),
                    note: _sourceNote(l10n, shownSources[k]),
                    tooltip: val(shownSources[k]['error']),
                    disabled: _connecting ||
                        (shownSources[k]['index'] is int &&
                            (shownSources[k]['index'] as int) < 0) ||
                        val(shownSources[k]['error_code']).isNotEmpty,
                    selected: _keyOf(shownSources[k]) == _fromKey,
                    radio: true,
                    showDivider: k > 0,
                    onTap: () => _choose(_keyOf(shownSources[k])),
                  ),
                if (!_readingSources &&
                    _badFrom == null &&
                    _sources != null &&
                    _sources!.isEmpty)
                  ClassicTip(l10n.clImpNoFrom, tone: 'lead'),
                if (_badFrom != null)
                  ClassicNoticeBanner(
                    spec: ClassicNoticeSpec(
                      tone: 'err',
                      title: l10n.clImpBadFrom,
                      text: _badFrom is Problem
                          ? [
                              (_badFrom as Problem).message,
                              val((_badFrom as Problem).details['advice']),
                            ].where((s) => s.isNotEmpty).join('\n')
                          : _badFrom.toString(),
                    ),
                  ),
                ClassicLine(
                  name: l10n.clImpManual,
                  note: l10n.clImpFolderNote,
                  showDivider: shownSources.isNotEmpty,
                  control: ClassicButton(
                    label: l10n.clImpChooseFolder,
                    mini: true,
                    disabled: _readingSources,
                    onTap: () => unawaited(_chooseFolder()),
                  ),
                ),
              ],
            ),
            ClassicSection(
              title: l10n.clImpAdb,
              children: [
                ClassicTip(l10n.clImpPortHelp, top: 0),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: ClassicTextBox(
                        controller: _portCtrl,
                        focusNode: _portFocus,
                        placeholder: l10n.clImpPort,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        invalid: _portError != null,
                        onSubmitted: (_) => unawaited(_connectPort()),
                        onChanged: (_) {
                          _portError = null;
                          _clearDirect();
                          setState(() {});
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    ClassicButton(
                      label: _connecting
                          ? l10n.clImpConnecting
                          : l10n.clImpConnect,
                      disabled: _connecting,
                      busy: _connecting,
                      onTap: () => unawaited(_connectPort()),
                    ),
                  ],
                ),
                if (_portError != null)
                  ClassicNoticeBanner(
                    spec: ClassicNoticeSpec(
                      tone: 'err',
                      title: l10n.clImpConnectFailed,
                      text: _portError!,
                    ),
                  ),
              ],
            ),
            if (hasGamesBox) ...[
              ClassicSection(
                title: l10n.clImpGames,
                children: [
                  if (_readingGames && _games == null && _badGames == null)
                    ClassicMeter(
                      progress: classicRoamingProgress(l10n.clAppReading),
                    )
                  else if (_badGames != null)
                    ClassicNoticeBanner(
                      spec: ClassicNoticeSpec(
                        tone: 'err',
                        title: l10n.clAppBad,
                        text: _badGames is Problem
                            ? [
                                (_badGames as Problem).message,
                                val((_badGames as Problem).details['advice']),
                              ].where((s) => s.isNotEmpty).join('\n')
                            : _badGames.toString(),
                        acts: [
                          ClassicNoticeBtn(
                            text: l10n.clActRetry,
                            onTap: () => unawaited(_readGames()),
                          ),
                        ],
                      ),
                    )
                  else if (_games != null && _games!.isEmpty)
                    ClassicTip(l10n.clImpNoGame, tone: 'lead')
                  else if (_games != null)
                    for (var k = 0; k < _games!.length; k++)
                      _buildGameRow(l10n, tokens, _games![k], divider: k > 0),
                ],
              ),
              if (_games != null && _games!.isNotEmpty)
                ClassicSection(
                  children: [
                    if (val(chosen?['kind']) == 'adb')
                      ClassicTip(l10n.clImpAdbData, top: 0),
                    ClassicLine(
                      name: l10n.clImpOver,
                      note: l10n.clImpOverNote,
                      control: ClassicSwitch(
                        value: _overwrite,
                        onChanged: (v) => setState(() => _overwrite = v),
                      ),
                    ),
                    ClassicTip(l10n.clImpTip),
                  ],
                ),
            ],
          ],
        ],
      ),
    );
  }

  String _sourceNote(AppLocalizations l10n, Json p) {
    final kind = val(p['kind']);
    if (kind == 'adb') return l10n.clImpAdb;
    if (kind == 'modavd') return l10n.clImpOwn;
    if (val(p['error_code']).isNotEmpty) return l10n.clImpNo;
    return p['running'] == true ? l10n.clImpOn : l10n.clImpOff;
  }

  Widget _buildGameRow(
    AppLocalizations l10n,
    ClassicTokens tokens,
    Json g, {
    bool divider = false,
  }) {
    final pkg = val(g['package']);
    final name = val(g['name']);
    final whole = val(_chosen()?['kind']) == 'modavd';
    final picked = _pickedGames.contains(pkg);
    final dupName = (_games ?? const <Json>[]).any(
      (x) => x != g && val(x['name']) == name,
    );
    final showPkg = (!whole || dupName) && name != pkg;
    final apkBytes = g['apk_bytes'] is num ? (g['apk_bytes'] as num) : 0;
    final resBytes =
        g['resource_bytes'] is num ? (g['resource_bytes'] as num) : 0;
    final note = [
      if (showPkg) pkg,
      if (whole) l10n.clImpSizeOf(ClassicFormat.shortBytes(apkBytes + resBytes)),
    ].join(' · ');

    final dataLabel = !_readyGames.contains(pkg)
        ? ''
        : [
            for (final p in _dataOf(pkg)) _dirNameOf(l10n, p),
          ].join(ClassicFormat.enumComma(l10n));

    return Container(
      decoration: divider
          ? BoxDecoration(border: Border(top: BorderSide(color: tokens.line)))
          : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ClassicPickRow(
            name: name,
            note: note,
            lead: ClassicAppIcon(
              apps: widget.svc.apps,
              app: {'name': name, 'package': pkg},
              size: 28,
            ),
            selected: picked,
            onTap: () {
              setState(() {
                if (picked) {
                  _pickedGames.remove(pkg);
                } else {
                  _pickedGames.add(pkg);
                  if (!whole) unawaited(_beginGameDirs(pkg));
                }
              });
              unawaited(_countEstimate());
            },
          ),
          if (!whole && picked)
            Padding(
              padding: const EdgeInsets.only(left: 28, bottom: 6),
              child: ClassicFoldRow(
                title: l10n.clImpDirs,
                value: dataLabel.isNotEmpty
                    ? dataLabel
                    : (_readyGames.contains(pkg) ? l10n.clImpNoDir : ''),
                open: _expandedGames.contains(pkg),
                onToggle: (open) {
                  setState(() {
                    if (open) {
                      _expandedGames.add(pkg);
                      unawaited(_beginGameDirs(pkg));
                    } else {
                      _expandedGames.remove(pkg);
                    }
                  });
                },
                child: _buildDirLevel(l10n, tokens, pkg, ''),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildDirLevel(
    AppLocalizations l10n,
    ClassicTokens tokens,
    String pkg,
    String relPath,
  ) {
    final cacheKey = '$pkg|$relPath';
    final loading = _loadingDirs.contains(cacheKey);
    final err = _dirErrors[cacheKey];
    final entries = _dirCache[cacheKey];
    final paths = _pickedDirs.putIfAbsent(pkg, () => {});

    if (loading && entries == null) {
      return ClassicTip(l10n.clImpReadingDir, tone: 'lead', top: 4);
    }
    if (err != null) {
      return ClassicTip(err, tone: 'lead', top: 4);
    }
    if (entries == null) return const SizedBox.shrink();
    if (entries.isEmpty) {
      return ClassicTip(l10n.clImpEmptyDir, tone: 'lead', top: 4);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final node in entries)
          () {
            final childKey = '$pkg|${node.path}';
            final expanded = _expandedDirs.contains(childKey);
            final allUnder = _under(node.path, paths);
            final checked = allUnder || paths.contains(node.path);
            final label = _dirNameOf(l10n, node.path) == node.path
                ? node.name
                : _dirNameOf(l10n, node.path);
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    if (node.directory)
                      ClassicIconButton(
                        iconName: 'chevron',
                        tooltip: l10n.clImpUnfold(node.name),
                        size: 26,
                        iconSize: 15,
                        onTap: () {
                          setState(() {
                            if (expanded) {
                              _expandedDirs.remove(childKey);
                            } else {
                              _expandedDirs.add(childKey);
                              unawaited(_loadDirLevel(pkg, node.path));
                            }
                          });
                        },
                      )
                    else
                      const SizedBox(width: 26),
                    Expanded(
                      child: ClassicPickRow(
                        name: label,
                        minHeight: 34,
                        selected: checked,
                        disabled: allUnder,
                        onTap: () {
                          setState(() {
                            if (checked) {
                              paths.remove(node.path);
                            } else {
                              paths.add(node.path);
                            }
                          });
                          unawaited(_countEstimate());
                        },
                      ),
                    ),
                  ],
                ),
                if (node.directory && expanded)
                  Padding(
                    padding: const EdgeInsets.only(left: 20),
                    child: _buildDirLevel(l10n, tokens, pkg, node.path),
                  ),
              ],
            );
          }(),
      ],
    );
  }
}
