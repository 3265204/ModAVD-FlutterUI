import 'dart:math' as math;

import '../../../domain/values.dart';
import '../../../l10n/generated/app_localizations.dart';
import 'classic_boot_gate.dart';
import 'classic_engine_caps.dart';
import 'classic_format.dart';
import 'classic_steps.dart';
import 'classic_store.dart';

class ClassicViewState {
  const ClassicViewState({
    required this.key,
    this.job,
    required this.kind,
    this.failed,
    required this.held,
    this.since,
  });

  final String key; // offline | starting | online | stopping | creating | createfail | error
  final Json? job;
  final String kind;
  final Json? failed;
  final bool held;
  final int? since;
}

class ClassicButtonSpec {
  const ClassicButtonSpec({
    required this.act,
    required this.text,
    this.icon = '',
    this.go = false,
    this.off = false,
    this.why = '',
  });

  final String act;
  final String text;
  final String icon;
  final bool go;
  final bool off;
  final String why;
}

class ClassicStorageAction {
  const ClassicStorageAction({
    required this.act,
    required this.text,
    required this.icon,
    required this.off,
    required this.why,
  });

  final String act;
  final String text;
  final String icon;
  final bool off;
  final String why;
}

class ClassicFailureInfo {
  const ClassicFailureInfo({
    required this.text,
    required this.advice,
    this.job,
    this.inst,
  });

  final String text;
  final String advice;
  final String? job;
  final int? inst;
}

class ClassicSpaceNote {
  const ClassicSpaceNote({
    required this.own,
    required this.title,
    required this.text,
  });

  final bool own;
  final String title;
  final String text;
}

class ClassicCardNote {
  const ClassicCardNote({
    required this.text,
    this.more = '',
  });

  final String text;
  final String more;
}

class ClassicAppsLook {
  const ClassicAppsLook({
    required this.act,
    required this.why,
  });

  final String act; // open | start | ''
  final String why;
}

class ClassicCardLookData {
  const ClassicCardLookData({
    required this.st,
    required this.word,
    this.sub = '',
    required this.sun,
    this.progress,
    this.note,
    this.screen = '',
    this.screenWhy = '',
    required this.power,
    required this.show,
  });

  final String st; // on | busy | stop | off | warn | bad
  final String word;
  final String sub;
  final String sun; // power | alert | puzzle
  final ClassicProgress? progress;
  final ClassicCardNote? note;
  final String screen; // view | retry | failure | gate | start | ''
  final String screenWhy;
  final ClassicButtonSpec power;
  final ClassicButtonSpec show;
}

/// Exact 1:1 port of `internal/ui/web/js/cardlook.js`.
class ClassicCardLook {
  static const Set<String> holds = {
    'clone',
    'export-instance',
    'disk-compact',
    'disk-reclaim',
    'app-root',
    'playstore-install',
    'playstore-uninstall',
    'ksu-install',
    'ksu-uninstall',
    'ksu-module-install',
    'ksu-module-remove',
    'bridge-restore',
    'gles32-on',
    'gles32-off',
  };

  static const Set<String> cancels = {
    'clone',
    'export-instance',
    'disk-compact',
    'disk-reclaim',
  };

  final Set<String> _past = {};
  final Map<int, int> _clicked = {};
  final Map<String, int> _reached = {};

  static bool _isStart(Json job) =>
      job['kind'] == 'start' || job['kind'] == 'bridge-restore';

  bool _isPast(Json inst, Json job) {
    final jid = val(job['id']);
    final startedAt =
        ClassicFormat.parseTimeMs(inst['started_at_ms'] ?? inst['started_at']);
    final finishedAt = ClassicFormat.parseTimeMs(job['finished_at']);
    if (_isStart(job) &&
        startedAt != null &&
        finishedAt != null &&
        startedAt >= finishedAt + 1000) {
      _past.add(jid);
    }
    return _past.contains(jid);
  }

  ClassicViewState viewState(
    Json inst,
    ClassicStore store, {
    int? nowMs,
  }) {
    final i = inst['index'] as int;
    final job = store.lastJob(i, runningOnly: true);
    var kind = val(job?['kind'], store.pending[i] ?? '');
    final held = kind == 'grace' ||
        (kind == 'stop' && obj(job?['progress'])['step'] == 'grace');
    if (held) {
      kind = '';
      _clicked.putIfAbsent(
        i,
        () => nowMs ?? DateTime.now().millisecondsSinceEpoch,
      );
    } else {
      _clicked.remove(i);
    }

    var key = 'offline';
    final status = inst['status'];
    final busy = inst['busy'];
    if (kind == 'create' || kind == 'resume' || status == 'creating') {
      key = 'creating';
    } else if (status == 'create_failed') {
      key = 'createfail';
    } else if (kind == 'stop' || busy == 'stopping') {
      key = 'stopping';
    } else if (kind == 'start' ||
        status == 'starting' ||
        busy == 'starting' ||
        busy == 'bridging') {
      key = 'starting';
    } else if (status == 'online') {
      key = 'online';
    }

    Json? failed;
    if (kind.isEmpty) {
      final last = store.lastJob(i);
      if (last != null && last['state'] == 'failed' && !_isPast(inst, last)) {
        failed = last;
      }
    }
    if (failed != null && key == 'offline' && _isStart(failed)) {
      key = 'error';
    }
    return ClassicViewState(
      key: key,
      job: job,
      kind: kind,
      failed: failed,
      held: held,
      since: _clicked[i],
    );
  }

  bool hasSettings(Json inst, ClassicStore store) =>
      inst['storage_unavailable'] != true &&
      !const {'creating', 'createfail'}.contains(viewState(inst, store).key);

  ClassicStorageAction storageAction(
    AppLocalizations l10n,
    Json inst,
    ClassicViewState v,
  ) {
    final off = v.kind.isNotEmpty ||
        v.held ||
        val(inst['busy']).isNotEmpty ||
        inst['running'] == true ||
        inst['creation'] == 'creating' ||
        const {'starting', 'stopping', 'online', 'creating'}.contains(v.key);
    if (inst['storage_removing'] == true) {
      return ClassicStorageAction(
        act: 'resume-delete',
        text: l10n.clStorageResume,
        icon: 'trash',
        off: off,
        why: l10n.clStorageRetry,
      );
    }
    return ClassicStorageAction(
      act: 'forget-storage',
      text: l10n.clStorageForget,
      icon: 'minus',
      off: off,
      why: inst['storage_root_moved'] == true
          ? l10n.clStorageOriginal
          : l10n.clStorageCheck,
    );
  }

  ClassicFailureInfo? failureOf(
    AppLocalizations l10n,
    Json inst,
    ClassicViewState v,
    ClassicStore store,
  ) {
    if (v.key == 'createfail') {
      final idx = inst['index'];
      Json? job;
      for (final j in store.jobsSorted()) {
        if (j['index'] == idx &&
            (j['kind'] == 'create' || j['kind'] == 'resume')) {
          job = j;
          break;
        }
      }
      final errText = val(inst['creation_error'], l10n.clCardHalf);
      final logPath = val(inst['creation_log']);
      return ClassicFailureInfo(
        text: errText,
        advice: logPath.isNotEmpty ? l10n.clCardLog(logPath) : '',
        job: job?['id'] as String?,
        inst: job == null ? idx as int : null,
      );
    }
    if (v.key != 'error' || v.failed == null) return null;
    final e = obj(v.failed!['error']);
    return ClassicFailureInfo(
      text: val(e['message'], l10n.clCardUnknown),
      advice: val(e['advice']),
      job: v.failed!['id'] as String?,
      inst: null,
    );
  }

  static ClassicSpaceNote? spaceNote(
    AppLocalizations l10n,
    Json inst, {
    Json? list,
  }) {
    final space = obj(inst['data_space']);
    String fmtGb(num? bytes) {
      if (bytes == null || bytes < 0) return '0';
      final n = bytes / (1 << 30);
      return n >= 10
          ? n.round().toString()
          : (n * 10).round().toDouble() / 10 == (n * 10).round() / 10
              ? ((n * 10).round() / 10).toString()
              : n.toStringAsFixed(1);
    }

    if (space['state'] == 'low') {
      final cfg = obj(inst['config']);
      final size = (cfg['data_partition_gb'] as num?)?.toInt() ?? 0;
      final mode = val(cfg['data_disk_mode']);
      final freeBytes = space['free_bytes'] as num?;
      return ClassicSpaceNote(
        own: true,
        title: l10n.clLowOwn(fmtGb(freeBytes)),
        text: mode == 'auto' && size < 256
            ? l10n.clLowSoon
            : size < 512
                ? l10n.clLowMore
                : l10n.clLowFull,
      );
    }
    if (space['state'] != 'host_low') return null;
    final drive = ClassicFormat.driveOf(
      val(inst['path'], val(list?['root'])),
    );
    final hostFree = fmtGb(space['host_free_bytes'] as num?);
    return ClassicSpaceNote(
      own: false,
      title: drive.isNotEmpty
          ? l10n.clLowDrive(drive, hostFree)
          : l10n.clLowDisk(hostFree),
      text: drive.isNotEmpty
          ? l10n.clLowDriveWhy(drive)
          : l10n.clLowDiskWhy,
    );
  }

  static String _cannot(AppLocalizations l10n, Json inst, String action) {
    if (ClassicEngineCaps.can(inst, action)) return '';
    final caps = ClassicEngineCaps.engineCapsOf(inst);
    if (caps == null || caps['known'] != true) return l10n.clCardEngine;
    return inst['legacy_next_image'] == true
        ? l10n.clCardOld
        : l10n.clCardCant;
  }

  ClassicProgress _progressIn(
    AppLocalizations l10n,
    Json inst,
    ClassicViewState v,
    int nowMs,
  ) {
    final jid = v.job?['id'] as String?;
    final from = jid != null ? (_reached[jid] ?? 0) : 0;
    final progress = _progressAt(l10n, inst, v, nowMs, from);
    if (jid != null) {
      if (_reached.length > 50) _reached.clear();
      _reached[jid] = progress.at;
    }
    return progress;
  }

  ClassicProgress _progressAt(
    AppLocalizations l10n,
    Json inst,
    ClassicViewState v,
    int nowMs,
    int from,
  ) {
    final p = v.job != null ? obj(v.job!['progress']) : null;
    final name = val(p?['step']);
    if (v.key == 'creating') {
      final undoing = name == 'create_stop' && p?['create_eta'] == null;
      final eta = undoing
          ? null
          : (p?['create_eta'] is Json
              ? obj(p?['create_eta'])
              : (inst['create_eta'] is Json ? obj(inst['create_eta']) : null));
      final totalMs = eta?['total_ms'];
      final endMs = eta?['end_ms'];
      final rest = (totalMs is num && totalMs > 0 && endMs is num)
          ? math.max(0.0, (endMs - nowMs).toDouble())
          : null;
      final elapsed =
          (rest == null || totalMs is! num) ? 0.0 : 1.0 - rest / totalMs;
      final done =
          (ClassicFormat.pct(p) ?? (inst['creation_progress'] as num?) ?? 0) /
              100.0;
      final progress = ClassicSteps.progressOf(
        l10n,
        'create',
        share: math.min(0.95, math.max(done, elapsed)),
        name: undoing ? '' : name,
        left: rest == null ? null : rest / 1000.0,
        from: undoing ? 0 : from,
      );
      return undoing ? progress.copyWith(text: l10n.clStStop) : progress;
    }
    if (v.key == 'starting' && !holds.contains(v.kind)) {
      final bootProg = inst['boot_progress'];
      final share = ClassicFormat.pct(p) ??
          (bootProg is num && bootProg > 0
              ? math.min(bootProg.toDouble(), 999.0) / 10.0
              : null);
      final progress = ClassicSteps.progressOf(
        l10n,
        'start',
        share: share == null ? null : share / 100.0,
      );
      final growth = obj(inst['data_growth']);
      if (growth['state'] == 'growing' && val(growth['message']).isNotEmpty) {
        return progress.copyWith(text: val(growth['message']));
      }
      return progress;
    }
    final doneVal = p?['done'];
    final share =
        (p != null && doneVal is num && doneVal > 0) ? ClassicFormat.pct(p) : null;
    final rem = p?['remaining'];
    final est = p?['estimate'];
    final progress = ClassicSteps.progressOf(
      l10n,
      v.kind,
      share: share == null ? null : share / 100.0,
      name: name,
      left: rem is num ? rem : null,
      from: from,
    );
    if (est is num && est > 0 && progress.left.isEmpty) {
      return progress.copyWith(left: ClassicSteps.needText(l10n, est));
    }
    return progress;
  }

  static String _doingText(AppLocalizations l10n, String kind) =>
      switch (kind) {
        'export-instance' => l10n.clDoingExportInstance,
        'import-instance' => l10n.clDoingImportInstance,
        'import-game' => l10n.clDoingImportGame,
        'install' => l10n.clDoingInstall,
        'clone' => l10n.clDoingClone,
        'disk-compact' || 'disk-reclaim' => l10n.clDoingDisk,
        'app-root' => l10n.clDoingAppRoot,
        'playstore-install' => l10n.clDoingPlayInstall,
        'playstore-uninstall' => l10n.clDoingPlayUninstall,
        'ksu-install' => l10n.clDoingKsuInstall,
        'ksu-uninstall' => l10n.clDoingKsuUninstall,
        'ksu-module-install' => l10n.clDoingKsuModInstall,
        'ksu-module-remove' => l10n.clDoingKsuModRemove,
        'bridge-restore' => l10n.clDoingBridgeRestore,
        'gles32-on' || 'gles32-off' => l10n.clDoingGles32,
        _ => '',
      };

  static ClassicAppsLook? appsLook(
    AppLocalizations l10n,
    Json inst,
    ClassicViewState v,
    ClassicCardLookData s,
  ) {
    if (v.key == 'creating' ||
        v.key == 'createfail' ||
        inst['storage_unavailable'] == true ||
        inst['legacy_next_image'] == true) {
      return null;
    }
    ClassicAppsLook no(String why) => ClassicAppsLook(act: '', why: why);
    if (v.held || v.key == 'starting' || v.key == 'stopping') {
      return no(l10n.clMenuWait);
    }
    if (v.kind.isNotEmpty || val(inst['busy']).isNotEmpty) {
      final fallback = _doingText(l10n, v.kind);
      return no(
        s.show.why.isNotEmpty
            ? s.show.why
            : (fallback.isNotEmpty ? fallback : l10n.clStBusy),
      );
    }
    if (v.key == 'online') return const ClassicAppsLook(act: 'open', why: '');
    if (inst['bridge_recovery'] == true && inst['bridge_retry'] != true) {
      return no(l10n.clMenuMended);
    }
    return (s.power.act == 'start' && !s.power.off)
        ? const ClassicAppsLook(act: 'start', why: '')
        : no(s.power.why);
  }

  ClassicCardLookData look(
    AppLocalizations l10n,
    Json inst,
    ClassicViewState v, {
    ClassicBootGateInfo? gate,
    Json? info,
    Json? list,
    String shot = '',
    int? nowMs,
  }) {
    final now = nowMs ?? DateTime.now().millisecondsSinceEpoch;
    final view = ClassicButtonSpec(
      act: 'view',
      text: l10n.clActView,
      icon: 'expand',
    );
    final noView = ClassicButtonSpec(
      act: 'view',
      text: l10n.clActView,
      icon: 'expand',
      off: true,
      why: l10n.clCardViewOff,
    );
    final trash = ClassicButtonSpec(
      act: 'delete',
      text: l10n.clActDel,
      icon: 'trash',
    );

    ClassicCardLookData busy(
      String word,
      String label,
      ClassicButtonSpec power, {
      String sub = '',
    }) {
      final progress = _progressIn(l10n, inst, v, now);
      return ClassicCardLookData(
        st: 'busy',
        word: progress.percent.isNotEmpty ? '$word ${progress.percent}' : word,
        sub: sub,
        sun: 'power',
        progress: progress.text.isNotEmpty
            ? progress
            : progress.copyWith(text: label),
        screenWhy: label,
        power: power,
        show: ClassicButtonSpec(
          act: noView.act,
          text: noView.text,
          icon: noView.icon,
          off: true,
          why: label,
        ),
      );
    }

    if (inst['storage_unavailable'] == true) {
      final sa = storageAction(l10n, inst, v);
      final word = inst['storage_removing'] == true
          ? l10n.clStorageUnfinished
          : inst['storage_root_moved'] == true
              ? l10n.clStorageMoved
              : l10n.clStorageOff;
      return ClassicCardLookData(
        st: 'warn',
        word: word,
        sub: sa.why,
        sun: 'alert',
        note: ClassicCardNote(
          text: inst['storage_removing'] == true ? word : sa.why,
        ),
        screenWhy: sa.why,
        power: ClassicButtonSpec(
          act: sa.act,
          text: sa.text,
          icon: sa.icon,
          off: sa.off,
          why: sa.why,
        ),
        show: ClassicButtonSpec(
          act: noView.act,
          text: noView.text,
          icon: noView.icon,
          off: true,
          why: sa.why,
        ),
      );
    }

    if (v.held) {
      final graceProg = ClassicSteps.progressOf(l10n, '');
      return ClassicCardLookData(
        st: 'stop',
        word: l10n.clStGrace,
        sun: 'power',
        progress: graceProg.copyWith(
          text: l10n.clStGrace,
          roam: false,
          drain: true,
          fills: const [1.0],
          grows: const [1],
        ),
        power: ClassicButtonSpec(
          act: 'cancel-job',
          text: l10n.clActCancel,
          icon: 'x',
          off: v.job == null,
          why: v.job != null ? '' : l10n.clStGrace,
        ),
        show: ClassicButtonSpec(
          act: noView.act,
          text: noView.text,
          icon: noView.icon,
          off: true,
          why: l10n.clStGrace,
        ),
      );
    }

    if (holds.contains(v.kind)) {
      final text = v.kind == 'bridge-restore' && inst['engine'] == 'next'
          ? l10n.clDoingBridgeOff
          : _doingText(l10n, v.kind);
      final canCancel = cancels.contains(v.kind) && v.job != null;
      return busy(
        l10n.clStBusy,
        text,
        canCancel
            ? ClassicButtonSpec(
                act: 'cancel-job',
                text: l10n.clActCancel,
                icon: 'x',
              )
            : ClassicButtonSpec(
                act: '',
                text: l10n.clStBusy,
                off: true,
                why: text,
              ),
        sub: text,
      );
    }

    if (v.key == 'creating') {
      return busy(
        l10n.clStCreate,
        l10n.clStCreate,
        ClassicButtonSpec(
          act: 'cancel-create',
          text: l10n.clActCancel,
          icon: 'x',
          why: l10n.clActCancelNew,
        ),
      );
    }

    if (v.key == 'starting') {
      final again = inst['busy'] == 'bridging' ||
          inst['setup_step'] == 'bridge-restart' ||
          obj(v.job?['progress'])['step'] == 'bridge-restart';
      final off = again ||
          !(v.job != null ||
              inst['status'] == 'starting' ||
              inst['busy'] == 'starting');
      final s = busy(
        l10n.clStBoot,
        l10n.clStBoot,
        ClassicButtonSpec(
          act: 'stop',
          text: l10n.clActCancel,
          icon: 'x',
          why: off ? l10n.clStBoot : l10n.clActCancelBoot,
          off: off,
        ),
      );
      if (inst['status'] != 'online' || again) return s;
      return ClassicCardLookData(
        st: s.st,
        word: s.word,
        sub: s.sub,
        sun: s.sun,
        progress: s.progress,
        note: s.note,
        screen: 'view',
        screenWhy: '',
        power: val(inst['busy']).isNotEmpty
            ? s.power
            : ClassicButtonSpec(
                act: 'stop-soon',
                text: l10n.clActStop,
                icon: 'power',
              ),
        show: view,
      );
    }

    if (v.key == 'stopping') {
      final stopProg = ClassicSteps.progressOf(l10n, 'stop');
      return ClassicCardLookData(
        st: 'stop',
        word: l10n.clStStop,
        sun: 'power',
        progress: stopProg.copyWith(text: l10n.clStStop),
        power: ClassicButtonSpec(
          act: '',
          text: l10n.clStStop,
          off: true,
          why: l10n.clStStop,
        ),
        show: ClassicButtonSpec(
          act: noView.act,
          text: noView.text,
          icon: noView.icon,
          off: true,
          why: l10n.clStStop,
        ),
      );
    }

    if (v.key == 'online') {
      final doing = v.kind.isNotEmpty ? _doingText(l10n, v.kind) : '';
      final running =
          doing.isNotEmpty ? _progressIn(l10n, inst, v, now) : null;
      final note = doing.isNotEmpty
          ? null
          : shot == 'bad'
              ? ClassicCardNote(text: l10n.clStLoadBad, more: l10n.clActRetry)
              : null;
      final prog = running != null
          ? (running.text.isNotEmpty ? running : running.copyWith(text: doing))
          : shot == 'ing'
              ? ClassicSteps.progressOf(l10n, '').copyWith(
                  text: l10n.clStLoading,
                )
              : null;
      return ClassicCardLookData(
        st: 'on',
        word: l10n.clStOn,
        sub: doing,
        sun: 'power',
        note: note,
        progress: prog,
        screen: shot == 'bad' ? 'retry' : 'view',
        power: ClassicButtonSpec(
          act: 'stop-soon',
          text: l10n.clActStop,
          icon: 'power',
        ),
        show: view,
      );
    }

    if (v.key == 'createfail') {
      final why = _cannot(l10n, inst, 'resume');
      return ClassicCardLookData(
        st: 'bad',
        word: l10n.clStCreateN,
        sun: 'alert',
        note: ClassicCardNote(text: l10n.clStCreateN, more: l10n.clActWhy),
        screen: 'failure',
        power: ClassicButtonSpec(
          act: 'resume',
          text: l10n.clActResume,
          icon: 'refresh',
          go: true,
          off: why.isNotEmpty,
          why: why,
        ),
        show: trash,
      );
    }

    final why = _cannot(l10n, inst, 'boot');
    if (inst['legacy_next_image'] == true) {
      return ClassicCardLookData(
        st: 'warn',
        word: l10n.clStOld,
        sun: 'alert',
        note: ClassicCardNote(text: l10n.clStOld),
        screenWhy: l10n.clCardOld,
        power: ClassicEngineCaps.hostCan(info, list, 'open_folders')
            ? ClassicButtonSpec(
                act: 'folder',
                text: l10n.clActFolder,
                icon: 'folder',
              )
            : ClassicButtonSpec(
                act: '',
                text: l10n.clActBoot,
                icon: 'power',
                off: true,
                why: l10n.clCardOld,
              ),
        show: trash,
      );
    }

    final gateFetch = gate != null &&
        ClassicBootGate.bootGateFetch(gate, info: info, list: list);
    final gateWhy = gate != null
        ? ClassicBootGate.bootGateHint(l10n, gate, info: info, list: list)
        : '';
    final fix = (gate != null && why.isEmpty)
        ? ClassicButtonSpec(
            act: 'gate',
            text: gateFetch ? l10n.clActGetComp : l10n.clActHow,
            icon: 'puzzle',
            go: true,
            why: gateWhy,
          )
        : null;
    final logBtn = ClassicEngineCaps.hostCan(info, list, 'reports')
        ? ClassicButtonSpec(
            act: 'log',
            text: l10n.clActLog,
            icon: 'download',
          )
        : noView;

    if (inst['bridge_recovery'] == true &&
        inst['bridge_retry'] != true &&
        why.isEmpty) {
      final power = fix ??
          ClassicButtonSpec(
            act: 'start',
            text: inst['engine'] == 'next'
                ? l10n.clActUnbridge
                : l10n.clActMend,
            icon: 'refresh',
            go: true,
          );
      if (v.key == 'error') {
        return ClassicCardLookData(
          st: 'bad',
          word: l10n.clStBridge,
          sun: 'alert',
          note: ClassicCardNote(text: l10n.clStBridge, more: l10n.clActWhy),
          screen: 'failure',
          power: power,
          show: logBtn,
        );
      }
      return ClassicCardLookData(
        st: 'warn',
        word: l10n.clStBridge,
        sun: 'alert',
        note: ClassicCardNote(text: l10n.clStBridge),
        screen: fix != null ? 'gate' : 'start',
        screenWhy: fix != null ? gateWhy : '',
        power: power,
        show: noView,
      );
    }

    if (v.key == 'error') {
      return ClassicCardLookData(
        st: 'bad',
        word: l10n.clStFail,
        sun: 'alert',
        note: ClassicCardNote(text: l10n.clStFail, more: l10n.clActWhy),
        screen: 'failure',
        power: fix ??
            ClassicButtonSpec(
              act: 'start',
              text: l10n.clActReboot,
              icon: 'power',
              go: true,
              off: why.isNotEmpty,
              why: why,
            ),
        show: logBtn,
      );
    }

    if (fix != null) {
      return ClassicCardLookData(
        st: 'off',
        word: l10n.clStOff,
        sun: 'puzzle',
        screen: 'gate',
        screenWhy: gateWhy,
        power: fix,
        show: noView,
      );
    }

    final first = why.isEmpty &&
            inst['initialized'] != true &&
            val(inst['creation']).isEmpty
        ? l10n.clCardFirst
        : '';
    return ClassicCardLookData(
      st: 'off',
      word: l10n.clStOff,
      sun: 'power',
      screen: why.isNotEmpty ? '' : 'start',
      screenWhy: why.isNotEmpty ? why : first,
      power: ClassicButtonSpec(
        act: 'start',
        text: l10n.clActBoot,
        icon: 'power',
        go: true,
        off: why.isNotEmpty,
        why: why.isNotEmpty ? why : first,
      ),
      show: noView,
    );
  }
}
