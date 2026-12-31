import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../../../domain/values.dart';
import '../../../l10n/generated/app_localizations.dart';
import 'classic_boot_gate.dart';
import 'classic_card_look.dart';
import 'classic_engine_caps.dart';
import 'classic_format.dart';
import 'classic_problems.dart';
import 'classic_receipts.dart';
import 'classic_steps.dart';
import 'classic_store.dart';

abstract final class ClassicNoticeLevel {
  static const int wrong = 1;
  static const int ask = 2;
  static const int now = 3;
  static const int done = 4;
  static const int doing = 5;
  static const int link = 6;
}

class ClassicNoticeAction {
  const ClassicNoticeAction({
    required this.id,
    required this.text,
    required this.run,
    this.short = '',
    this.title = '',
    this.off = false,
  });

  final String id;
  final String text;
  final void Function() run;
  final String short;
  final String title;
  final bool off;
}

class ClassicQuestionOnLine {
  const ClassicQuestionOnLine({
    required this.title,
    required this.word,
    required this.text,
    required this.yes,
    required this.run,
    this.valid,
  });

  final String title;
  final String word;
  final String text;
  final String yes;
  final void Function() run;
  final bool Function()? valid;
}

class ClassicNotice {
  ClassicNotice({
    required this.level,
    required this.k,
    required this.key,
    this.icon = '',
    this.inst,
    this.batch,
    this.verb = '',
    required this.title,
    this.word = '',
    this.tail = '',
    this.text = '',
    this.progress,
    this.drain = false,
    this.since,
    this.got,
    this.acts = const [],
    this.members,
  });

  final int level;
  final String k; // bad | ask | busy | done | info
  String key;
  final String icon;
  final int? inst;
  final String? batch;
  final String verb;
  final String title;
  final String word;
  final String tail;
  final String text;
  final ClassicProgress? progress;
  final bool drain;
  final int? since;
  final ClassicNoticeAction? got;
  List<ClassicNoticeAction> acts;
  final List<ClassicNotice>? members;
}

class ClassicNoticeHandlers {
  const ClassicNoticeHandlers({
    this.relink,
    this.components,
    this.start,
    this.stop,
    this.force,
    this.resume,
    this.create,
    this.remove,
    this.folder,
    this.cancelCreate,
    this.cancelJob,
    this.cancelBatch,
    this.readBatch,
    this.log,
    this.detail,
    this.usage,
  });

  final void Function()? relink;
  final void Function(bool missing)? components;
  final void Function(int index)? start;
  final void Function(int index)? stop;
  final void Function(int index)? force;
  final void Function(int index)? resume;
  final void Function()? create;
  final void Function(int index)? remove;
  final void Function(int index)? folder;
  final void Function(int index)? cancelCreate;
  final void Function(String jobId)? cancelJob;
  final void Function(String batchId)? cancelBatch;
  final void Function(String batchId)? readBatch;
  final void Function([int? index])? log;
  final void Function(String? jobId, [int? instIndex])? detail;
  final void Function()? usage;
}

class _ReceiptEntry {
  _ReceiptEntry({
    required this.id,
    required this.tone,
    required this.icon,
    required this.title,
    required this.word,
    required this.text,
    required this.acts,
    required this.kind,
    required this.slot,
    required this.names,
    required this.until,
    required this.stay,
    required this.last,
  });

  final int id;
  final String tone;
  final String icon;
  String title;
  String word;
  String text;
  List<ClassicReceiptAction> acts;
  final String kind;
  final String slot;
  final List<String> names;
  int until;
  final int stay;
  final int? last;
}

class _SoonGroup {
  _SoonGroup(this.id, this.of);

  final int id;
  final Set<int> of;
}

/// Exact 1:1 port of `internal/ui/web/js/notices.js` (strictly omitting internal
/// `/api/phone*` notices per API v1 third-party boundary).
class ClassicNotices extends ChangeNotifier {
  ClassicNotices(this.store, this.cardLook);

  final ClassicStore store;
  final ClassicCardLook cardLook;

  static const List<int> _fullerGb = [1, 5];
  static const int _hangsMs = 12000;

  int _receiptSeq = 0;
  final List<_ReceiptEntry> _receipts = [];
  ClassicQuestionOnLine? _question;
  int _groupsSeq = 0;
  final List<_SoonGroup> _soon = [];
  final Map<int, int> _going = {};
  final List<Timer> _timers = [];
  bool _disposed = false;

  void tell(
    AppLocalizations l10n, {
    String tone = 'ok',
    String icon = '',
    String? title,
    String word = '',
    String text = '',
    List<ClassicReceiptAction> acts = const [],
    String kind = '',
    String name = '',
    String slot = '',
    int ms = 0,
    int last = 0,
    int? nowMs,
  }) {
    final now = nowMs ?? DateTime.now().millisecondsSinceEpoch;
    if (slot.isNotEmpty) {
      _receipts.removeWhere((r) => r.slot == slot);
    }
    final stay =
        ms > 0 ? ms : (tone == 'err' ? 10000 : (acts.isNotEmpty || text.isNotEmpty ? 6000 : 3200));

    String doneTitle(List<String> names) {
      if (kind == 'start') {
        return names.length > 1
            ? l10n.clDoneStartMany(names.length)
            : l10n.clDoneStartOne(names.first);
      }
      if (kind == 'create') {
        return names.length > 1
            ? l10n.clDoneCreateMany(names.length)
            : l10n.clDoneCreateOne(names.first);
      }
      return '';
    }

    _ReceiptEntry? same;
    if (kind.isNotEmpty) {
      for (final r in _receipts) {
        if (r.kind == kind && r.until > now) {
          same = r;
          break;
        }
      }
    }
    if (same != null) {
      if (!same.names.contains(name)) same.names.add(name);
      same.title = doneTitle(same.names);
      same.acts = const [];
      same.word = '';
      same.text = '';
      same.until = now + stay;
    } else {
      _receipts.add(
        _ReceiptEntry(
          id: ++_receiptSeq,
          tone: tone,
          icon: icon,
          title: title ?? doneTitle([name]),
          word: word,
          text: text,
          acts: List<ClassicReceiptAction>.from(acts),
          kind: kind,
          slot: slot,
          names: [name],
          until: now + stay,
          stay: stay,
          last: last > 0 ? now + last : null,
        ),
      );
    }
    _scheduleNotify(stay + 50);
    if (last > 0) _scheduleNotify(last + 50);
    notifyListeners();
  }

  void _scheduleNotify(int delayMs) {
    late final Timer t;
    t = Timer(Duration(milliseconds: delayMs), () {
      _timers.remove(t);
      if (!_disposed) notifyListeners();
    });
    _timers.add(t);
  }

  void askOnLine(ClassicQuestionOnLine? q) {
    _question = q;
    notifyListeners();
  }

  void holdReceipts([int? nowMs]) {
    final now = nowMs ?? DateTime.now().millisecondsSinceEpoch;
    for (final r in _receipts) {
      if (r.until > now) {
        final cap = r.last ?? (now + 1500);
        r.until = math.max(r.until, math.min(now + 1500, cap));
      }
    }
  }

  void dropReceipt(int id) {
    _receipts.removeWhere((r) => r.id == id);
    notifyListeners();
  }

  void shutTogether(List<int> indices) {
    if (indices.length > 1) {
      _soon.add(_SoonGroup(++_groupsSeq, indices.toSet()));
    }
  }

  void _hush(String key, [List<String> also = const []]) {
    store.see([...also, key]);
    notifyListeners();
  }

  String _driveKey(Json inst) {
    final drive = ClassicFormat.driveOf(val(inst['path']));
    final rootDrive = ClassicFormat.driveOf(val(store.list?['root']));
    return drive.isNotEmpty && drive != rootDrive ? 'drive:$drive' : 'drive';
  }

  List<String> _driveKeys(String key, [int below = 0]) => [
        key,
        for (final n in _fullerGb)
          if (n > below) '$key:$n',
      ];

  void _joinSoon(AppLocalizations l10n, List<ClassicNotice> out) {
    for (var i = _soon.length - 1; i >= 0; i--) {
      final group = _soon[i];
      final members = out
          .where(
            (x) =>
                x.level == ClassicNoticeLevel.now &&
                x.inst != null &&
                group.of.contains(x.inst),
          )
          .toList();
      group.of.removeWhere((idx) => !members.any((m) => m.inst == idx));
      if (members.isEmpty) {
        _soon.removeAt(i);
      } else if (members.length == 1) {
        members.first.key = 'soon${group.id}';
      } else {
        final allHaveAct = members.every((m) => m.acts.isNotEmpty);
        final acts = allHaveAct
            ? [
                ClassicNoticeAction(
                  id: 'keepsoon${group.id}',
                  text: l10n.clActCancel,
                  run: () {
                    for (final m in members) {
                      m.acts.first.run();
                    }
                  },
                ),
              ]
            : const <ClassicNoticeAction>[];
        final insertAt = out.indexOf(members.first);
        for (final m in members) {
          out.remove(m);
        }
        out.insert(
          insertAt,
          ClassicNotice(
            level: ClassicNoticeLevel.now,
            k: 'ask',
            key: 'soon${group.id}',
            title: l10n.clStripSoon(members.length),
            drain: true,
            since: members.first.since,
            acts: acts,
            members: members,
          ),
        );
      }
    }
  }

  void _joinBatches(
    AppLocalizations l10n,
    List<ClassicNotice> out,
    ClassicNoticeHandlers does,
  ) {
    for (final b in store.createBatches.values) {
      final members = out.where((x) => x.batch == b.id).toList();
      final stopping = b.cancelRequested || b.cancelPending;
      if (members.length < (stopping ? 1 : 2)) continue;
      if (stopping) {
        for (final m in members) {
          m.acts = const [];
        }
      }
      final share = members.fold<double>(
            0.0,
            (sum, m) => sum + (m.progress?.share ?? 0.0),
          ) /
          members.length;
      final roam = members.every((m) => m.progress?.roam ?? true);
      final progress = ClassicProgress(
        at: 0,
        share: share,
        text: '',
        percent: roam ? '' : '${(share * 100).floor()}%',
        left: '',
        steps: const [''],
        fills: [share],
        grows: const [1],
        roam: roam,
      );
      final stopAct = stopping
          ? ClassicNoticeAction(
              id: 'stopall${b.id}',
              text: l10n.clBatchCreateStopping,
              off: true,
              run: () {},
            )
          : ClassicNoticeAction(
              id: 'stopall${b.id}',
              text: l10n.clActCancel,
              title: l10n.clBatchCreateKeeps,
              run: () => does.cancelBatch?.call(b.id),
            );
      final insertAt = out.indexOf(members.first);
      for (final m in members) {
        out.remove(m);
      }
      out.insert(
        insertAt,
        ClassicNotice(
          level: ClassicNoticeLevel.doing,
          k: 'busy',
          key: 'batch${b.id}',
          title: l10n.clStripGroupCreating(members.length),
          progress: progress,
          acts: [stopAct],
          members: members,
        ),
      );
    }
  }

  static bool _mending(Json inst) =>
      inst['bridge_recovery'] == true && inst['bridge_retry'] != true;

  static const Map<String, String> _kinMap = {
    'resume': 'create',
    'bridge-restore': 'start',
  };

  static String _kindOf(Json job) {
    final k = val(job['kind']);
    return _kinMap[k] ?? k;
  }

  static String _kin(Json job) =>
      '${job['index']}:${_kindOf(job)}:${val(job['target'])}';

  Map<String, Json> _latestTries() {
    final newest = <String, Json>{};
    for (final job in store.jobsSorted()) {
      if (job['state'] != 'canceled') {
        newest.putIfAbsent(_kin(job), () => job);
      }
    }
    return newest;
  }

  bool _hangs(Json inst, ClassicViewState v, int nowMs) {
    final idx = inst['index'] as int;
    if (inst['closing_itself'] != true || v.kind.isNotEmpty) {
      _going.remove(idx);
      return false;
    }
    final since = _going.putIfAbsent(idx, () => nowMs);
    return nowMs - since > _hangsMs;
  }

  ClassicNotice? _linkNotice(
    AppLocalizations l10n,
    ClassicNoticeHandlers does,
    int nowMs,
  ) {
    if (store.conn == 'auth') {
      return ClassicNotice(
        level: ClassicNoticeLevel.wrong,
        k: 'bad',
        key: 'link',
        icon: 'alert',
        title: l10n.clStripLost,
        word: l10n.clStripLostDo,
        text: l10n.clStripStaleOff,
      );
    }
    if (store.lostSince(nowMs) == 0) return null;
    if (!store.isStale(nowMs)) {
      return ClassicNotice(
        level: ClassicNoticeLevel.wrong,
        k: 'busy',
        key: 'link',
        title: l10n.clStripLinking,
        progress: ClassicSteps.progressOf(l10n, '').copyWith(text: ''),
      );
    }
    return ClassicNotice(
      level: ClassicNoticeLevel.wrong,
      k: 'bad',
      key: 'link',
      icon: 'alert',
      title: l10n.clStripDead,
      text: l10n.clStripStale,
      acts: [
        ClassicNoticeAction(
          id: 'relink',
          text: l10n.clActRelink,
          run: () => does.relink?.call(),
        ),
      ],
    );
  }

  ({bool missing, String title, String word, String text})? _rootNotice(
    AppLocalizations l10n,
  ) {
    final c = store.check;
    if (c == null || c['ready'] != false) return null;
    final wrong = rows(c['items'])
        .where((x) => x['blocking'] == true && x['ok'] == false)
        .toList();
    bool has(String id) => wrong.any((x) => x['id'] == id);
    final noVirt = has('acceleration') || has('acceleration-classic');
    if (has('components')) {
      final gates = rows(c['engine_checks'])
          .where((g) => g['ready'] != true && (g['missing'] is List) && (g['missing'] as List).isNotEmpty)
          .map(
            (g) => ClassicBootGateInfo(
              kind: val(g['kind']),
              ready: g['ready'] == true,
              missing: (g['missing'] as List).whereType<String>().toList(),
            ),
          )
          .toList();
      if (gates.isEmpty ||
          gates.any(
            (g) => ClassicBootGate.bootGateFetch(
              g,
              info: store.info,
              list: store.list,
            ),
          )) {
        final image = gates.isNotEmpty &&
            gates.every(
              (g) => g.missing.length == 1 && g.missing.first == 'system-image',
            );
        final text = [
          image ? l10n.clStripCompImage : l10n.clStripCompWhy,
          if (noVirt) l10n.clStripCompVirt,
        ].join('\n');
        return (
          missing: true,
          title: l10n.clStripComp,
          word: l10n.clStripCompCant,
          text: text,
        );
      }
      return (
        missing: false,
        title: l10n.clStripNotReady,
        word: '',
        text: ClassicBootGate.bootGateHint(
          l10n,
          gates.first,
          info: store.info,
          list: store.list,
        ),
      );
    }
    if (noVirt && store.hostCan('windows_features')) {
      return (
        missing: false,
        title: l10n.clStripNoVirt,
        word: l10n.clStripCant,
        text: l10n.clStripVirtWhy,
      );
    }
    final text = wrong
        .expand((x) => [val(x['reason']), val(x['advice'])])
        .where((s) => s.isNotEmpty)
        .join('\n');
    return (
      missing: false,
      title: l10n.clStripNotReady,
      word: '',
      text: text,
    );
  }

  List<ClassicNotice> collect(
    AppLocalizations l10n,
    ClassicNoticeHandlers does, {
    int? nowMs,
  }) {
    final now = nowMs ?? DateTime.now().millisecondsSinceEpoch;
    final link = _linkNotice(l10n, does, now);
    if (link != null) return [link];

    final out = <ClassicNotice>[];
    ClassicNoticeAction act(
      String id,
      String text,
      void Function() run, [
      String short = '',
    ]) =>
        ClassicNoticeAction(id: id, text: text, run: run, short: short);

    final blocked = _rootNotice(l10n);
    if (blocked != null) {
      out.add(
        ClassicNotice(
          level: ClassicNoticeLevel.wrong,
          k: 'bad',
          key: 'root',
          icon: 'puzzle',
          title: blocked.title,
          word: blocked.word,
          text: blocked.text,
          acts: [
            act(
              'comp',
              blocked.missing ? l10n.clActGetComp : l10n.clActHow,
              () => does.components?.call(blocked.missing),
            ),
          ],
        ),
      );
    }

    final newest = _latestTries();
    final born = <int, String>{};
    for (final j in store.jobsSorted()) {
      final kind = val(j['kind']);
      final idx = kind == 'create'
          ? j['index']
          : (kind == 'clone' || kind == 'import-instance')
              ? obj(obj(j['result'])['instance'])['index']
              : null;
      if (idx is int && !born.containsKey(idx)) {
        born[idx] = val(j['created_at']);
      }
    }

    final down = <int>{};
    for (final p in ClassicProblems.unseenProblems(l10n, store)) {
      final job = p.job != null ? store.jobsById[p.job!] : null;
      if (job != null && newest[_kin(job)] != job) continue;
      final rawIndex = p.inst ?? (job?['index'] as int? ?? -1);
      if (rawIndex >= 0 && store.list == null) continue;
      final inst = rawIndex >= 0 ? store.instanceByIndex(rawIndex) : null;
      if (job != null && rawIndex >= 0 && _kindOf(job) != 'create') {
        final bornMs = ClassicFormat.parseTimeMs(born[rawIndex]);
        final jobMs = ClassicFormat.parseTimeMs(job['created_at']);
        if (bornMs != null && jobMs != null && bornMs > jobMs) continue;
      }

      final got = act('got${p.key}', l10n.clActGot, () {
        ClassicProblems.markSeen(store, [p]);
        notifyListeners();
      });
      final detail = act(
        'detail${p.key}',
        l10n.clActDetail,
        () => does.detail?.call(p.job, p.inst),
      );
      final logAct = inst != null && store.hostCan('reports')
          ? act(
              'log${p.key}',
              l10n.clActLog,
              () => does.log?.call(inst['index'] as int),
            )
          : null;
      final full = job != null && ClassicReceipts.isFull(job);
      final usage = full && ClassicReceipts.inRoot(store, job)
          ? act(
              'usage${p.key}',
              l10n.clStripUsage,
              () => does.usage?.call(),
            )
          : null;
      final kind = val(job?['kind'], 'create');

      if (kind == 'create' || kind == 'resume') {
        if (inst == null) {
          out.add(
            ClassicNotice(
              level: ClassicNoticeLevel.wrong,
              k: 'bad',
              key: p.key,
              title: ClassicFormat.label({'index': rawIndex}),
              word: ClassicReceipts.failedWord(l10n, kind, made: false),
              text: job != null
                  ? ClassicReceipts.whyTask(l10n, store, job).text
                  : '',
              got: got,
              acts: [detail],
            ),
          );
        } else if (inst['status'] == 'create_failed') {
          final errObj = job != null ? obj(job['error']) : null;
          final text = full
              ? ClassicReceipts.whyTask(l10n, store, job).text
              : errObj?['code'] == 'insufficient_memory'
                  ? l10n.clStripHalfMem
                  : (ClassicReceipts.whyHalf(l10n, store, errObj).isNotEmpty
                      ? ClassicReceipts.whyHalf(l10n, store, errObj)
                      : l10n.clCardHalf);
          out.add(
            ClassicNotice(
              level: ClassicNoticeLevel.wrong,
              k: 'bad',
              key: p.key,
              inst: rawIndex,
              title: ClassicFormat.label(inst),
              word: ClassicReceipts.failedWord(l10n, kind),
              text: text,
              got: got,
              acts: [
                ?usage,
                act(
                  'resume${p.key}',
                  l10n.clActResume,
                  () => does.resume?.call(rawIndex),
                ),
                ?logAct,
                act(
                  'del${p.key}',
                  l10n.clActDel,
                  () => does.remove?.call(rawIndex),
                ),
              ],
            ),
          );
        }
      } else if (kind == 'start' || kind == 'bridge-restore') {
        if (inst == null ||
            cardLook.viewState(inst, store, nowMs: now).failed != job ||
            _mending(inst)) {
          continue;
        }
        final errObj = obj(job!['error']);
        final memory = errObj['code'] == 'insufficient_memory';
        final text = full
            ? ClassicReceipts.whyTask(l10n, store, job).text
            : ClassicReceipts.whyFailed(
                l10n,
                store,
                errObj,
                up: inst['status'] != 'offline',
              );
        if (inst['status'] == 'offline') {
          final again = act(
            'again${p.key}',
            l10n.clActReboot,
            () => does.start?.call(rawIndex),
          );
          out.add(
            ClassicNotice(
              level: ClassicNoticeLevel.wrong,
              k: 'bad',
              key: p.key,
              inst: rawIndex,
              title: ClassicFormat.label(inst),
              word: l10n.clStFail,
              tail: memory ? l10n.clStripMemTail : '',
              text: text,
              got: got,
              acts: [
                if (full) ...[?usage, again] else if (memory) ...[
                  again,
                  ?logAct,
                ] else ...[
                  ?logAct,
                  again,
                ],
                detail,
              ],
            ),
          );
        } else {
          down.add(rawIndex);
          out.add(
            ClassicNotice(
              level: ClassicNoticeLevel.wrong,
              k: 'bad',
              key: p.key,
              inst: rawIndex,
              title: ClassicFormat.label(inst),
              word: inst['status'] == 'online'
                  ? l10n.clStBootPart
                  : l10n.clStFail,
              text: text,
              got: got,
              acts: [
                ?usage,
                act(
                  'again${p.key}',
                  l10n.clActRetry,
                  () => does.start?.call(rawIndex),
                ),
                ?logAct,
                detail,
              ],
            ),
          );
        }
      } else if (rawIndex < 0 || inst != null) {
        if (job == null) continue;
        final why = ClassicReceipts.whyTask(l10n, store, job, inst);
        final first = full
            ? usage
            : kind == 'components'
                ? act(
                    'get${p.key}',
                    l10n.clStripGetOn,
                    () => does.components?.call(true),
                  )
                : kind == 'collect-info'
                    ? act(
                        'again${p.key}',
                        l10n.clActRetry,
                        () => does.log?.call(),
                      )
                    : (!why.known ? logAct : null);
        out.add(
          ClassicNotice(
            level: ClassicNoticeLevel.wrong,
            k: 'bad',
            key: p.key,
            inst: inst?['index'] as int?,
            title: ClassicReceipts.taskName(l10n, job, inst),
            word: ClassicReceipts.failedWord(l10n, kind),
            text: why.text,
            got: got,
            acts: [?first, detail],
          ),
        );
      }
    }

    final list = store.instances;
    final spaces = list.where((x) => x['data_space'] != null).toList();
    final lowDrives = spaces
        .where((x) => obj(x['data_space'])['state'] == 'host_low')
        .map(_driveKey)
        .toSet();
    final recovered = spaces
        .map(_driveKey)
        .toSet()
        .where((k) => !lowDrives.contains(k))
        .toList();
    final toUnsee = <String>[
      for (final k in recovered) ..._driveKeys(k),
      for (final x in spaces)
        if (obj(x['data_space'])['state'] != 'low') '${x['index']}:room',
      for (final x in list)
        if (x['bridge_recovery'] != true) '${x['index']}:bridge',
    ];
    if (toUnsee.isNotEmpty) store.unsee(toUnsee);

    for (final inst in list) {
      final index = inst['index'] as int;
      final v = cardLook.viewState(inst, store, nowMs: now);
      if (v.held) {
        out.add(
          ClassicNotice(
            level: ClassicNoticeLevel.now,
            k: 'ask',
            key: 'held$index',
            inst: index,
            title: ClassicFormat.label(inst),
            word: l10n.clStGrace,
            drain: true,
            since: v.since,
            acts: v.job != null
                ? [
                    act(
                      'keep${v.job!['id']}',
                      l10n.clActCancel,
                      () => does.cancelJob?.call(val(v.job!['id'])),
                    ),
                  ]
                : const [],
          ),
        );
        continue;
      }

      void addOnce(
        String key, {
        required int level,
        required String k,
        required String title,
        String word = '',
        String tail = '',
        String text = '',
        List<ClassicNoticeAction> acts = const [],
        List<String> also = const [],
      }) {
        if (store.isSeen(key)) return;
        out.add(
          ClassicNotice(
            level: level,
            k: k,
            key: key,
            icon: 'alert',
            inst: index,
            title: title,
            word: word,
            tail: tail,
            text: text,
            acts: acts,
            got: act('got$key', l10n.clActGot, () => _hush(key, also)),
          ),
        );
      }

      if (inst['legacy_next_image'] == true) {
        addOnce(
          '$index:old',
          level: ClassicNoticeLevel.wrong,
          k: 'bad',
          title: ClassicFormat.label(inst),
          word: l10n.clStOld,
          tail: l10n.clStripCantTail,
          text: l10n.clCardOld,
          acts: [
            if (store.hostCan('open_folders'))
              act(
                'folder$index',
                l10n.clActFolder,
                () => does.folder?.call(index),
              ),
            act('new', l10n.clPageCreate, () => does.create?.call()),
            act('del$index', l10n.clActDel, () => does.remove?.call(index)),
          ],
        );
        continue;
      }

      if (_mending(inst) &&
          v.kind.isEmpty &&
          (v.key == 'offline' || v.key == 'error')) {
        final failed = v.failed;
        final key = failed != null
            ? '$index:bridge:${failed['id']}@${val(failed['created_at'])}'
            : '$index:bridge';
        addOnce(
          key,
          level: ClassicNoticeLevel.wrong,
          k: 'bad',
          title: ClassicFormat.label(inst),
          word: l10n.clStripCant,
          text: inst['engine'] == 'next'
              ? l10n.clStripBridgeNext
              : l10n.clStripBridge,
          acts: [
            act(
              'mend$index',
              inst['engine'] == 'next' ? l10n.clActUnbridge : l10n.clActMend,
              () => does.start?.call(index),
            ),
            if (failed != null)
              act(
                'detail${failed['id']}',
                l10n.clActDetail,
                () => does.detail?.call(val(failed['id'])),
              ),
          ],
          also: ['$index:bridge'],
        );
      }

      final stuck = '$index:stuck:${val(inst['started_at'])}';
      if (_hangs(inst, v, now) && !store.isSeen(stuck)) {
        final canForce = ClassicEngineCaps.declares(inst, 'force_stop');
        out.add(
          ClassicNotice(
            level: ClassicNoticeLevel.ask,
            k: 'ask',
            key: stuck,
            icon: 'alert',
            inst: index,
            title: ClassicFormat.label(inst),
            word: l10n.clStripStuck,
            text: canForce ? l10n.clStripStuckWhy : l10n.clStripStuckWait,
            acts: [
              act('wait$stuck', l10n.clStripWait, () => _hush(stuck)),
              if (canForce)
                act(
                  'force$stuck',
                  l10n.clActForce,
                  () => does.force?.call(index),
                ),
            ],
          ),
        );
        continue;
      }

      final low = ClassicCardLook.spaceNote(l10n, inst, list: store.list);
      if (low != null && low.own) {
        addOnce(
          '$index:room',
          level: ClassicNoticeLevel.ask,
          k: 'ask',
          title: ClassicFormat.label(inst),
          word: low.title,
          text: low.text,
        );
      } else if (low != null && lowDrives.remove(_driveKey(inst))) {
        final key = _driveKey(inst);
        final hostFree = obj(inst['data_space'])['host_free_bytes'];
        final step = hostFree is num
            ? _fullerGb
                .cast<int?>()
                .firstWhere(
                  (n) => hostFree < n! * (1 << 30),
                  orElse: () => null,
                )
            : null;
        addOnce(
          step != null ? '$key:$step' : key,
          level: ClassicNoticeLevel.ask,
          k: 'ask',
          title: low.title,
          text: low.text,
          acts: [
            act('usage', l10n.clStripUsage, () => does.usage?.call()),
          ],
          also: step != null ? _driveKeys(key, step) : const [],
        );
      }

      if (inst['status'] == 'online' &&
          inst['software_renderer'] == true &&
          inst['renderer_stale'] != true &&
          !ClassicFormat.softwareSetting(inst)) {
        final soft = '$index:soft:${val(inst['started_at'])}';
        if (!store.isSeen(soft)) {
          out.add(
            ClassicNotice(
              level: ClassicNoticeLevel.ask,
              k: 'ask',
              key: soft,
              icon: 'alert',
              inst: index,
              title: ClassicFormat.label(inst),
              word: l10n.clStripSoft,
              tail: l10n.clStripSoftTail,
              text: l10n.clStripSoftWhy,
              acts: [
                act('got$soft', l10n.clActGot, () => _hush(soft)),
              ],
            ),
          );
        }
      }

      final s = cardLook.look(
        l10n,
        inst,
        v,
        info: store.info,
        list: store.list,
        nowMs: now,
      );
      if (s.progress == null || down.contains(index)) continue;
      final job = (v.job != null &&
              v.kind != 'start' &&
              v.kind != 'create' &&
              v.kind != 'stop')
          ? v.job
          : null;
      final power = s.power;
      ClassicNoticeAction? cancel;
      if (!power.off) {
        if (power.act == 'stop' && v.key == 'starting') {
          cancel = act(
            'cancel$index',
            l10n.clActCancelBoot,
            () => does.stop?.call(index),
            l10n.clActCancel,
          );
        } else if (power.act == 'cancel-create') {
          cancel = act(
            'cancel$index',
            l10n.clActCancelNew,
            () => does.cancelCreate?.call(index),
            l10n.clActCancel,
          );
        } else if (job != null &&
            (power.act == 'cancel-job' || v.kind == 'import-game')) {
          cancel = act(
            'cancel$index',
            l10n.clActCancel,
            () => does.cancelJob?.call(val(job['id'])),
          );
        }
      }
      final verb = job == null &&
              const {'starting', 'creating', 'stopping'}.contains(v.key)
          ? v.key
          : '';
      out.add(
        ClassicNotice(
          level: ClassicNoticeLevel.doing,
          k: 'busy',
          key: 'busy$index',
          inst: index,
          batch: v.kind == 'create' ? val(v.job?['batch_id']) : null,
          verb: verb,
          title: job != null
              ? ClassicReceipts.taskName(l10n, job, inst)
              : v.kind == 'install'
                  ? ClassicReceipts.taskName(l10n, {'kind': v.kind}, inst)
                  : ClassicFormat.label(inst),
          word: s.progress!.text,
          progress: s.progress,
          acts: [?cancel],
        ),
      );
    }

    _joinSoon(l10n, out);

    if (_question?.valid?.call() == false) _question = null;
    if (_question case final q?) {
      void answer(void Function()? then) {
        _question = null;
        notifyListeners();
        then?.call();
      }

      out.add(
        ClassicNotice(
          level: ClassicNoticeLevel.now,
          k: 'ask',
          key: 'ask',
          icon: 'refresh',
          title: q.title,
          word: q.word,
          text: q.text,
          acts: [
            act('ask.yes', q.yes, () => answer(q.run)),
            act('ask.no', l10n.clActCancel, () => answer(null)),
          ],
        ),
      );
    }

    for (final job in store.manager.jobs) {
      if (job['state'] != 'running') continue;
      final jIdx = job['index'];
      final jId = val(job['id']);
      final jKind = val(job['kind']);
      if (jIdx is int && jIdx >= 0) {
        if (jKind == 'create' &&
            store.list != null &&
            store.instanceByIndex(jIdx) == null) {
          out.add(
            ClassicNotice(
              level: ClassicNoticeLevel.doing,
              k: 'busy',
              key: 'job$jId',
              batch: val(job['batch_id']).isNotEmpty ? val(job['batch_id']) : null,
              verb: 'creating',
              title: ClassicFormat.label({'index': jIdx}),
              word: l10n.clStepWait,
              progress: ClassicSteps.progressOf(
                l10n,
                'create',
                name: 'queued',
              ),
              acts: [
                act(
                  'cancel$jId',
                  l10n.clActCancel,
                  () => does.cancelJob?.call(jId),
                ),
              ],
            ),
          );
        }
        continue;
      }
      final p = obj(job['progress']);
      final done = p['done'];
      final total = p['total'];
      final share = (done is num && done > 0 && total is num && total > 0)
          ? done / total
          : null;
      final rem = p['remaining'];
      final progress = ClassicSteps.progressOf(
        l10n,
        jKind,
        share: share,
        name: val(p['step']),
        left: rem is num ? rem : null,
      );
      final jobTitle = ClassicFormat.jobKindLabel(l10n, jKind);
      out.add(
        ClassicNotice(
          level: ClassicNoticeLevel.doing,
          k: 'busy',
          key: 'job$jId',
          title: jobTitle.isNotEmpty ? jobTitle : val(p['message']),
          word: progress.text,
          progress: progress,
          acts: jKind == 'update'
              ? const []
              : [
                  act(
                    'cancel$jId',
                    l10n.clActCancel,
                    () => does.cancelJob?.call(jId),
                  ),
                ],
        ),
      );
    }

    _joinBatches(l10n, out, does);

    for (final b in store.createBatches.values) {
      final key = 'unread${b.id}';
      if (!b.readFailed || b.reported || b.hushed) continue;
      out.add(
        ClassicNotice(
          level: ClassicNoticeLevel.ask,
          k: 'ask',
          key: key,
          icon: 'alert',
          title: b.reading
              ? l10n.clBatchCreateReading
              : l10n.clBatchCreateUnread,
          got: act('got$key', l10n.clActGot, () {
            b.hushed = true;
            notifyListeners();
          }),
          acts: b.reading
              ? const []
              : [
                  act(
                    'read${b.id}',
                    l10n.clActRetry,
                    () => does.readBatch?.call(b.id),
                  ),
                ],
        ),
      );
    }

    _receipts.removeWhere((r) => r.until <= now);
    for (final r in _receipts) {
      final k = switch (r.tone) {
        'err' => 'bad',
        'warn' => 'ask',
        'info' => 'info',
        _ => 'done',
      };
      final icon = r.icon.isNotEmpty
          ? r.icon
          : switch (k) {
              'done' => 'check',
              'info' => 'info',
              _ => 'alert',
            };
      out.add(
        ClassicNotice(
          level: ClassicNoticeLevel.done,
          k: k,
          key: 'told${r.id}',
          icon: icon,
          title: r.title,
          word: r.word,
          text: r.text,
          acts: [
            for (var idx = 0; idx < r.acts.length; idx++)
              act('told${r.id}.$idx', r.acts[idx].text, () {
                dropReceipt(r.id);
                r.acts[idx].run();
              }),
          ],
          got: r.tone == 'err'
              ? act('got${r.id}', l10n.clActGot, () => dropReceipt(r.id))
              : null,
        ),
      );
    }

    // Sort: newest receipt first within `done`; everything else in insertion order.
    final indexed = out.asMap().entries.toList();
    indexed.sort((a, b) {
      final cmp = a.value.level.compareTo(b.value.level);
      if (cmp != 0) return cmp;
      if (a.value.level == ClassicNoticeLevel.done) {
        return b.key.compareTo(a.key);
      }
      return a.key.compareTo(b.key);
    });
    return [for (final e in indexed) e.value];
  }

  @override
  void dispose() {
    _disposed = true;
    for (final t in _timers) {
      t.cancel();
    }
    _timers.clear();
    super.dispose();
  }
}
