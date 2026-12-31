import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../../../backend.dart';
import '../../../domain/jobs.dart';
import '../../../l10n/generated/app_localizations.dart';
import 'classic_boot_gate.dart';
import 'classic_edits.dart';
import 'classic_format.dart';
import 'classic_receipts.dart';
import 'classic_store.dart';

class ClassicDraftObstacle {
  const ClassicDraftObstacle({
    required this.kind,
    required this.title,
    required this.text,
  });

  final String kind; // full | fetch | help
  final String title;
  final String text;
}

class ClassicDraftSummary {
  const ClassicDraftSummary({
    required this.plain,
    required this.text,
  });

  final bool plain;
  final String text;
}

class ClassicDraftData {
  ClassicDraftData({
    this.name = '',
    this.storage = '',
    this.count = 1,
    required this.memoryMb,
    required this.cpu,
    required this.fps,
    this.resolution = 1080,
    this.width = '1600',
    this.height = '900',
    required this.dpi,
    this.orientation = 'landscape',
    this.disk = 'auto',
    this.gb = '64',
    this.encrypt = false,
    this.manualDpi = false,
    this.wrong,
    this.missingIds,
    this.missingCheck,
    this.busy = '',
    this.madeJobId,
    this.madeIndex,
  });

  String name;
  String storage;
  int count;
  int memoryMb;
  int cpu;
  int fps;
  int resolution;
  String width;
  String height;
  int dpi;
  String orientation;
  String disk;
  String gb;
  bool encrypt;
  bool manualDpi;
  ({String title, String text})? wrong;
  List<String>? missingIds;
  Json? missingCheck;
  String busy; // '' | 'check' | 'send' | 'made'
  String? madeJobId;
  int? madeIndex;
}

/// Exact 1:1 port of `internal/ui/web/js/draft.js`.
class ClassicDraftController extends ChangeNotifier {
  ClassicDraftController(this.store);

  final ClassicStore store;

  static const List<int> indexes = [0, 1, 2, 3, 4, 6, 7, 8, 9];
  static const int gbMin = 16;
  static const int gbMax = 512;

  ClassicDraftData? _draft;
  bool _away = false;

  ClassicDraftData? get draft => _away ? null : _draft;

  void hideDraft(bool on) {
    if (_away == on) return;
    _away = on;
    notifyListeners();
  }

  Json? _nextEngine() {
    final engines = store.list?['engines'];
    if (engines is! List) return null;
    for (final e in engines) {
      if (e is Json && e['kind'] == 'next') return e;
    }
    return null;
  }

  Json likeInstance() {
    final n = _nextEngine();
    return n != null ? {'engine': 'next', 'engine_caps': n} : {};
  }

  bool get fixedDisk {
    final n = _nextEngine();
    return n != null && obj(n['disk'])['grow'] != true;
  }

  bool get canChooseStorage => _nextEngine()?['storage_dir'] == true;
  bool get canEncrypt => _nextEngine()?['data_encryption_option'] == true;

  void startDraft() {
    if (store.list == null || _draft != null) return;
    final like = likeInstance();
    int usual(String key) => ClassicEditsStore.defaultOf(like, key) ?? 6;
    _draft = ClassicDraftData(
      memoryMb: usual('memory_mb'),
      cpu: usual('cpu'),
      fps: usual('fps'),
      dpi: ClassicEditsStore.dpiOf[1080]!,
    );
    notifyListeners();
  }

  bool get canDrop =>
      _draft != null && (_draft!.busy.isEmpty || _draft!.busy == 'check');

  void dropDraft() {
    if (!canDrop) return;
    _draft = null;
    notifyListeners();
  }

  void setField(String key, Object? value) {
    final d = _draft;
    if (d == null || d.busy.isNotEmpty) return;
    switch (key) {
      case 'name':
        d.name = value as String;
      case 'storage':
        d.storage = value as String;
      case 'count':
        d.count = value as int;
      case 'memory_mb':
        d.memoryMb = value as int;
      case 'cpu':
        d.cpu = value as int;
      case 'fps':
        d.fps = value as int;
      case 'resolution':
        d.resolution = value as int;
        d.manualDpi = false;
      case 'width':
        d.width = value as String;
      case 'height':
        d.height = value as String;
      case 'dpi':
        d.dpi = value as int;
        d.manualDpi = true;
      case 'orientation':
        d.orientation = value as String;
      case 'disk':
        d.disk = value as String;
      case 'gb':
        d.gb = value as String;
      case 'encrypt':
        d.encrypt = value as bool;
    }
    if (key == 'resolution' || (key == 'height' && !d.manualDpi)) {
      d.dpi = ClassicEditsStore.dpiOf[d.resolution] ??
          ClassicEditsStore.customDpi(d.height);
    }
    d.wrong = null;
    notifyListeners();
  }

  List<int> room() => [
        for (final i in indexes)
          if (store.instanceByIndex(i) == null) i,
      ];

  int countOf() {
    final d = _draft;
    if (d == null) return 1;
    final available = room().length;
    if (available <= 0) return 1;
    return math.max(1, math.min(d.count, available));
  }

  String autoName() {
    final free = room();
    var highest = -1;
    for (final inst in store.instances) {
      final idx = inst['index'];
      if (idx is int && idx > highest) highest = idx;
    }
    final nextSlot = free.firstWhere(
      (i) => i > highest,
      orElse: () => free.isNotEmpty ? free.first : 0,
    );
    return ClassicFormat.defaultName(nextSlot);
  }

  bool get _sized => fixedDisk || (_draft?.disk == 'manual');

  bool get badDisplay {
    final d = _draft;
    if (d == null) return false;
    return d.resolution == 0 &&
        !ClassicEditsStore.validDimensions(d.width, d.height);
  }

  bool get badSize {
    final d = _draft;
    if (d == null || !_sized) return false;
    final trimmed = d.gb.trim();
    if (!RegExp(r'^\d+$').hasMatch(trimmed)) return true;
    final n = int.tryParse(trimmed);
    return n == null || n < gbMin || n > gbMax;
  }

  ClassicDraftSummary summary(AppLocalizations l10n) {
    final d = _draft;
    if (d == null) return const ClassicDraftSummary(plain: true, text: '');
    final n = countOf();
    final more = <String>[
      if (d.resolution == 0)
        '${d.width} × ${d.height}'
      else if (d.resolution != 1080)
        '${d.resolution}p',
      if (d.orientation == 'portrait') l10n.clSetPort,
      if (_sized && !badSize) l10n.clDraftLimit(int.parse(d.gb.trim())),
      if (d.encrypt) l10n.clDraftEnc,
      if (n > 1) l10n.clUnitSetsCount(n),
    ];
    if (fixedDisk && d.gb == '64' && more.length == 1) {
      more.clear();
    }
    final plain = more.isEmpty &&
        d.fps == ClassicEditsStore.defaultOf(likeInstance(), 'fps');
    final head =
        l10n.clCardCfg('${d.cpu}', ClassicFormat.fmtMem(d.memoryMb, ''), '${d.fps}');
    return ClassicDraftSummary(
      plain: plain,
      text: [head, ...more].join(' · '),
    );
  }

  ClassicDraftObstacle _fetchFirst(
    AppLocalizations l10n,
    List<String> ids,
    bool noVirt,
  ) =>
      ClassicDraftObstacle(
        kind: 'fetch',
        title: l10n.clStripComp,
        text: [
          if (ids.length == 1 && ids.first == 'system-image')
            l10n.clCreateImage
          else
            l10n.clStripCompWhy,
          if (noVirt) l10n.clStripCompVirt,
        ].join('\n'),
      );

  ClassicDraftObstacle? obstacle(AppLocalizations l10n) {
    if (room().isEmpty) {
      return ClassicDraftObstacle(
        kind: 'full',
        title: l10n.clTopFull,
        text: l10n.clCreateFull,
      );
    }
    final like = likeInstance();
    final gate = ClassicBootGate.bootGate(
      {...like, 'path': (_draft?.storage ?? '').trim()},
      check: store.check,
      list: store.list,
    );
    final items = rows(store.check?['items']);
    bool off(String id) =>
        items.any((x) => x['id'] == id && x['ok'] == false);
    final noVirt = off('acceleration') || off('acceleration-next');
    if (gate != null &&
        ClassicBootGate.bootGateFetch(
          gate,
          info: store.info,
          list: store.list,
        )) {
      return _fetchFirst(l10n, gate.missing, noVirt);
    }
    if (_draft?.missingIds != null &&
        identical(_draft!.missingCheck, store.check)) {
      return _fetchFirst(l10n, _draft!.missingIds!, noVirt);
    }
    if (gate == null) return null;
    if (gate.missing.isNotEmpty) {
      return ClassicDraftObstacle(
        kind: 'help',
        title: l10n.clCreateCant,
        text: ClassicBootGate.bootGateHint(
          l10n,
          gate,
          info: store.info,
          list: store.list,
        ),
      );
    }
    if (noVirt && store.hostCan('windows_features')) {
      return ClassicDraftObstacle(
        kind: 'help',
        title: l10n.clStripNoVirt,
        text: l10n.clCreateVirt,
      );
    }
    final wrongText = items
        .where((x) => x['blocking'] == true && x['ok'] == false)
        .expand((x) => [val(x['reason']), val(x['advice'])])
        .where((s) => s.isNotEmpty)
        .join('\n');
    return ClassicDraftObstacle(
      kind: 'help',
      title: l10n.clCreateCant,
      text: wrongText.isNotEmpty
          ? wrongText
          : ClassicBootGate.bootGateHint(
              l10n,
              gate,
              info: store.info,
              list: store.list,
            ),
    );
  }

  ({({String title, String text})? wrong, List<String>? missing})? _verdict(
    AppLocalizations l10n,
    Json report,
  ) {
    final comps = rows(report['components']);
    Json? emulator;
    for (final c in comps) {
      if (c['id'] == 'emulator') {
        emulator = c;
        break;
      }
    }
    final missing = [
      for (final c in comps)
        if (c['optional'] != true && c['installed'] != true) val(c['id']),
    ];
    final manual = val(store.list?['manual_sdk_advice']);
    if (manual.isNotEmpty && (emulator == null || missing.isNotEmpty)) {
      return (wrong: (title: l10n.clStripComp, text: manual), missing: null);
    }
    if (emulator?['installed'] != true ||
        comps.any((c) => c['id'] == 'kernelsu-next' && c['installed'] != true)) {
      return (
        wrong: (title: l10n.clGateEngineT, text: l10n.clGateEngineX),
        missing: null,
      );
    }
    return missing.isNotEmpty ? (wrong: null, missing: missing) : null;
  }

  Future<bool> make(AppLocalizations l10n) async {
    final mine = _draft;
    final b = store.api;
    if (mine == null ||
        b == null ||
        mine.busy.isNotEmpty ||
        badSize ||
        badDisplay ||
        obstacle(l10n) != null) {
      return false;
    }
    final engine = _nextEngine() != null ? 'next' : 'classic';
    mine.busy = 'check';
    mine.wrong = null;
    mine.missingIds = null;
    mine.missingCheck = null;
    mine.count = countOf();
    notifyListeners();
    try {
      if (engine == 'next') {
        final report = await b.getComponents(engine: 'next');
        if (_draft != mine) return true;
        final no = _verdict(l10n, report);
        if (no != null) {
          mine.wrong = no.wrong;
          if (no.missing != null) {
            mine.missingIds = no.missing;
            mine.missingCheck = store.check;
            unawaited(store.runCheck(refresh: true));
          }
          return false;
        }
      }
      mine.busy = 'send';
      notifyListeners();
      final name = mine.name.trim();
      final body = <String, dynamic>{
        'memory_mb': mine.memoryMb,
        'cpu': mine.cpu,
        'fps': mine.fps,
        'engine': engine,
        if (name.isNotEmpty) 'title': name,
        if (!(mine.resolution == 0 && !mine.manualDpi)) 'dpi': mine.dpi,
        if (mine.resolution == 0) ...{
          'width': int.parse(mine.width),
          'height': int.parse(mine.height),
        } else
          'resolution': mine.resolution,
        if (mine.orientation == 'portrait') 'orientation': 'portrait',
        if (_sized) 'data_partition_gb': int.parse(mine.gb.trim()),
        if (canChooseStorage && mine.storage.trim().isNotEmpty)
          'storage_dir': mine.storage.trim(),
        if (mine.count > 1) 'count': mine.count,
        if (mine.encrypt && canEncrypt) 'data_encryption': 'encrypted',
      };
      final res = await b.post('/instances', body);
      final jobs = res['jobs'] is List ? rows(res['jobs']) : [res];
      for (final job in jobs) {
        final jid = val(job['id']);
        final seen = store.jobsById[jid];
        if (seen != null && seen['state'] != 'running') {
          store.onWatchedJobComplete?.call(seen);
        } else if (jid.isNotEmpty) {
          store.watch.add(jid);
        }
        if (val(res['batch_id']).isEmpty) {
          store.manager.saveJob(job, source: JobSource.acceptance);
        }
      }
      if (val(res['batch_id']).isNotEmpty) {
        store.onCreateBatch(res);
      }
      if (jobs.isNotEmpty) {
        mine.madeJobId = val(jobs.first['id']);
        mine.madeIndex = jobs.first['index'] as int?;
      }
      return true;
    } on Problem catch (e) {
      if (_draft != mine) return true;
      mine.wrong = (title: l10n.clStripNoInst, text: e.message);
      return false;
    } catch (e) {
      if (_draft != mine) return true;
      mine.wrong = (title: l10n.clStripNoInst, text: e.toString());
      return false;
    } finally {
      mine.busy = mine.madeJobId != null ? 'made' : '';
      notifyListeners();
    }
  }

  /// Syncs draft after store updates; returns true if the draft came back
  /// with a failure reason so the UI can focus it.
  bool tendDraft(AppLocalizations l10n) {
    final d = _draft;
    if (d == null || d.madeJobId == null) return false;
    final job = store.jobsById[d.madeJobId!];
    if (store.instanceByIndex(d.madeIndex) == null) {
      if (job?['state'] == 'running') return false;
      if (job?['state'] == 'failed' && d.count == 1) {
        d.busy = '';
        d.madeJobId = null;
        d.madeIndex = null;
        d.wrong = (
          title: l10n.clStripNoInst,
          text: ClassicReceipts.whyTask(l10n, store, job!).text,
        );
        return true;
      }
    }
    _draft = null;
    return false;
  }
}
