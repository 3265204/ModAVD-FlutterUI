import 'dart:async';
import 'dart:math' as math;

import 'package:fluent_ui/fluent_ui.dart' show SelectableText, Tooltip;
import 'package:flutter/widgets.dart';

import '../../../backend.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../model.dart';
import '../state/classic_format.dart';
import '../state/classic_icons.dart';
import '../state/classic_pane_controller.dart';
import '../state/classic_problems.dart';
import '../state/classic_receipts.dart';
import '../state/classic_steps.dart';
import '../state/classic_tokens.dart';
import 'classic_pane_parts.dart';

/// Diagnostic log export, job/failure history & live log viewer (`pane-feed.js`).
class ClassicPaneFeed extends StatefulWidget {
  const ClassicPaneFeed({super.key, required this.svc});

  final ClassicPaneServices svc;

  @override
  State<ClassicPaneFeed> createState() => _ClassicPaneFeedState();
}

class _ClassicPaneFeedState extends State<ClassicPaneFeed> {
  static const int _githubAttachLimit = 25 * (1 << 20);
  static final Map<int, bool> _wanted = {};
  static bool _wantFull = false;

  final ScrollController _scroll = ScrollController();
  final ScrollController _logScroll = ScrollController();
  final Map<String, GlobalKey> _recordKeys = {};
  final Set<String> _expandedRecords = {};

  Set<int>? _recent;
  final Map<int, bool> _usual = {};
  bool _posting = false;
  ({String text, bool copied})? _config;
  String _askingRemoveKey = '';
  bool _removing = false;
  String _targetKey = '';
  int _lastHandledSeq = -1;

  @override
  void initState() {
    super.initState();
    unawaited(_loadRecent());
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _markSeenForLocation();
      _handleTargetJump(force: true);
    });
  }

  @override
  void didUpdateWidget(covariant ClassicPaneFeed oldWidget) {
    super.didUpdateWidget(oldWidget);
    _pruneWanted();
    _handleTargetJump();
  }

  @override
  void dispose() {
    _scroll.dispose();
    _logScroll.dispose();
    super.dispose();
  }

  void _pruneWanted() {
    if (widget.svc.store.list == null) return;
    _wanted.removeWhere((idx, _) => widget.svc.store.instanceByIndex(idx) == null);
    _usual.removeWhere((idx, _) => widget.svc.store.instanceByIndex(idx) == null);
  }

  Json? get _oneField {
    final f = widget.svc.pane.at?.field;
    return (f is Json && f['one'] == true) ? f : null;
  }

  void _markSeenForLocation([Json? onlyField]) {
    final l10n = _maybeL10n();
    if (l10n == null) return;
    final only = onlyField ?? _oneField;
    final all = ClassicProblems.problems(l10n, widget.svc.store);
    final filtered = only == null
        ? all
        : all.where((p) {
            final jid = only['job'];
            if (jid != null) return p.job == jid;
            return p.inst == only['inst'];
          }).toList();
    ClassicProblems.markSeen(widget.svc.store, filtered);
  }

  AppLocalizations? _maybeL10n() =>
      Localizations.of<AppLocalizations>(context, AppLocalizations);

  void _handleTargetJump({bool force = false}) {
    final pane = widget.svc.pane;
    final seq = pane.fieldSeq;
    if (!force && seq == _lastHandledSeq) return;
    _lastHandledSeq = seq;
    final field = pane.at?.field;
    if (field is! Json) return;
    _markSeenForLocation(field['one'] == true ? field : null);
    final jid = val(field['job']);
    final instIdx = field['inst'];
    final key = jid.isNotEmpty
        ? jid
        : (instIdx is int ? 'create:$instIdx' : '');
    if (key.isEmpty && field['records'] != true) return;
    setState(() => _targetKey = key);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final target = _recordKeys[key]?.currentContext;
      if (target != null) {
        Scrollable.ensureVisible(
          target,
          alignment: 0.4,
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : const Duration(milliseconds: 180),
        );
      }
    });
  }

  Future<void> _loadRecent() async {
    final api = widget.svc.store.api;
    if (api == null) return;
    Set<int> got;
    try {
      final res = await api.getRecentDiagInstances();
      final list = res['instances'];
      got = list is List ? list.whereType<int>().toSet() : <int>{};
    } catch (_) {
      got = <int>{};
    }
    if (!mounted) return;
    setState(() => _recent = got);
  }

  bool _included(Json inst) {
    final idx = inst['index'] as int;
    return _wanted[idx] ?? _usual[idx] ?? false;
  }

  Future<void> _collectLogs() async {
    if (_posting ||
        widget.svc.diagnostics.activeJob('collect-info') != null ||
        _recent == null) {
      return;
    }
    final api = widget.svc.store.api;
    if (api == null) return;
    final l10n = AppLocalizations.of(context);
    setState(() => _posting = true);
    final insts = _recent != null && widget.svc.store.list != null
        ? widget.svc.store.instances
        : const <Json>[];
    final chosen = insts.where(_included).toList();
    final bugReport = widget.svc.store.info?['bug_report_supported'] == true &&
        _wantFull &&
        chosen.any((x) => x['running'] == true);
    try {
      await widget.svc.diagnostics.startJob(
        api.collectDiagnostics(
          instances: [for (final x in chosen) x['index'] as int],
          bugReport: bugReport ? true : null,
        ),
      );
    } catch (e) {
      if (mounted) widget.svc.toasts.toastError(l10n, e);
    } finally {
      if (mounted) setState(() => _posting = false);
    }
  }

  Future<void> _copyConfig() async {
    final api = widget.svc.store.api;
    if (api == null) return;
    final l10n = AppLocalizations.of(context);
    try {
      final res = await api.getDiagReportConfig();
      if (!mounted) return;
      final text = val(res['text']);
      final copied = await widget.svc.actions.copyToClipboard(
        context,
        text,
        showToast: false,
      );
      if (!mounted) return;
      if (copied) {
        widget.svc.toasts.show(
          l10n,
          k: 'ok',
          icon: 'copy',
          title: l10n.clFeedCopied,
        );
      }
      setState(() => _config = (text: text, copied: copied));
    } catch (e) {
      if (mounted) widget.svc.toasts.toastError(l10n, e);
    }
  }

  String _guideUrl(AppLocalizations l10n) =>
      l10n.localeName.startsWith('en')
          ? 'https://modavd.github.io/en/guide/feedback'
          : 'https://modavd.github.io/guide/feedback';

  String _when(AppLocalizations l10n, Object? stamp) {
    final ms = ClassicFormat.parseTimeMs(stamp);
    if (ms == null) return '';
    final now = DateTime.now();
    final nowMs = now.millisecondsSinceEpoch;
    if (nowMs - ms < 60000) return l10n.clFeedNow;
    final d = DateTime.fromMillisecondsSinceEpoch(ms);
    String pad2(int n) => n.toString().padLeft(2, '0');
    if (d.year == now.year && d.month == now.month && d.day == now.day) {
      return '${pad2(d.hour)}:${pad2(d.minute)}';
    }
    final yest = now.subtract(const Duration(days: 1));
    if (d.year == yest.year && d.month == yest.month && d.day == yest.day) {
      return l10n.clFeedYesterday;
    }
    return '${pad2(d.month)}-${pad2(d.day)}';
  }

  String _took(AppLocalizations l10n, num? sec) {
    if (sec == null || sec <= 0) return '';
    if (sec < 60) return l10n.clFeedSec(math.max(1, sec.round()));
    return ClassicFormat.dur(l10n, sec);
  }

  List<String> _gameLines(AppLocalizations l10n, Json job) {
    if (job['kind'] != 'import-game' || job['result'] is! List) return const [];
    final out = <String>[];
    for (final x in rows(job['result'])) {
      final err = val(x['error']);
      final incomplete = x['incomplete'] == true;
      final size =
          ((x['apk_bytes'] as num?) ?? 0) + ((x['resource_bytes'] as num?) ?? 0);
      final skippedDirs = (x['skipped_dirs'] is List)
          ? (x['skipped_dirs'] as List).whereType<String>().toList()
          : const <String>[];
      final resDone = (x['resources_done'] is List)
          ? (x['resources_done'] as List).whereType<String>().toList()
          : const <String>[];
      final resLeft = (x['resources_left'] is List)
          ? (x['resources_left'] as List).whereType<String>().toList()
          : const <String>[];
      final ec = ClassicFormat.enumComma(l10n);
      final col = ClassicFormat.colon(l10n);
      final parts = <String>[
        if (err.isNotEmpty || incomplete)
          [err.isNotEmpty ? l10n.clFeedGameBad : l10n.clFeedGamePart, err]
              .where((s) => s.isNotEmpty)
              .join(col)
        else
          l10n.clFeedGameOk(ClassicFormat.fmtBytes(size)),
        if (x['apk_hash'] == 'mismatch') l10n.clFeedGameOther,
        if (x['skipped_files'] is int && (x['skipped_files'] as int) > 0)
          l10n.clFeedGameFiles(x['skipped_files'] as int),
        if (skippedDirs.isNotEmpty) l10n.clFeedGameDirs(skippedDirs.join(ec)),
        if (resDone.isNotEmpty) l10n.clFeedGameGot(resDone.join(ec)),
        if (resLeft.isNotEmpty) l10n.clFeedGameLeft(resLeft.join(ec)),
        if (x['retry'] == 'safe')
          l10n.clFeedGameAgain
        else if (x['retry'] == 'overwrite')
          l10n.clFeedGameOver,
      ];
      final headline = l10n.clJobOf(
        val(x['name'], val(x['package'])),
        parts.join(ClassicFormat.comma(l10n)),
      );
      final notice = val(x['notice']);
      out.add([headline, notice].where((s) => s.isNotEmpty).join('\n'));
    }
    return out;
  }

  _RecordView _buildInstanceRecord(
    BuildContext context,
    AppLocalizations l10n,
    Json inst,
  ) {
    final idx = inst['index'] as int;
    final look = widget.svc.cardLook.look(
      l10n,
      inst,
      widget.svc.cardLook.viewState(inst, widget.svc.store),
      info: widget.svc.store.info,
      list: widget.svc.store.list,
    );
    final acts = <ClassicNoticeBtn>[
      if (look.power.act == 'resume' && !look.power.off)
        ClassicNoticeBtn(
          text: l10n.clActResume,
          onTap: () => unawaited(widget.svc.actions.resumeCreate(context, idx)),
        ),
      ClassicNoticeBtn(
        text: l10n.clActDel,
        onTap: () => setState(() => _askingRemoveKey = 'create:$idx'),
      ),
    ];
    final clog = val(inst['creation_log']);
    final cerr = val(inst['creation_error']);
    return _RecordView(
      key: 'create:$idx',
      state: 'bad',
      title: l10n.clJobOf(ClassicFormat.label(inst), l10n.clJobCreate),
      removeIndex: idx,
      why: ClassicNoticeSpec(
        tone: 'err',
        title: l10n.clFeedHalf,
        acts: acts,
      ),
      lines: [
        if (cerr.isNotEmpty) cerr,
        if (clog.isNotEmpty) l10n.clCardLog(clog),
      ],
    );
  }

  _RecordView _buildJobRecord(
    BuildContext context,
    AppLocalizations l10n,
    Json job,
  ) {
    final store = widget.svc.store;
    final jid = val(job['id']);
    final kind = val(job['kind']);
    final rawIdx = job['index'];
    final root = rawIdx is! int || rawIdx < 0;
    final inst = root ? null : store.instanceByIndex(rawIdx);
    final what = (kind == 'bridge-restore' && inst?['engine'] == 'next')
        ? l10n.clJobBridgeOff
        : ClassicFormat.jobKindLabel(l10n, kind);
    final title = root
        ? what
        : l10n.clJobOf(
            inst != null
                ? ClassicFormat.label(inst)
                : ClassicFormat.defaultName(rawIdx),
            what,
          );
    final time = _when(l10n, job['finished_at'] ?? job['created_at']);
    final stamp = ClassicFormat.clock(job['finished_at'] ?? job['created_at']);

    if (job['state'] == 'running') {
      if (root) {
        final task = classicRootTask(context, widget.svc, job);
        return _RecordView(
          key: jid,
          jobId: jid,
          state: 'run',
          title: title,
          time: time,
          stamp: stamp,
          progress: task.progress,
          cancelText: task.onCancel != null ? l10n.clActCancel : '',
          onCancel: task.onCancel,
        );
      }
      void cancelJob() =>
          unawaited(widget.svc.actions.cancelJob(context, jid));
      if (inst == null) {
        return _RecordView(
          key: jid,
          jobId: jid,
          state: 'run',
          title: title,
          time: time,
          stamp: stamp,
          progress: ClassicSteps.progressOf(l10n, 'create', name: 'queued'),
          cancelText: l10n.clActCancel,
          onCancel: cancelJob,
        );
      }
      final v = widget.svc.cardLook.viewState(inst, store);
      if (v.job?['id'] != job['id']) {
        return _RecordView(
          key: jid,
          jobId: jid,
          state: 'run',
          title: title,
          time: time,
          stamp: stamp,
          progress: classicRootTask(context, widget.svc, job).progress,
        );
      }
      final look = widget.svc.cardLook.look(
        l10n,
        inst,
        v,
        info: store.info,
        list: store.list,
      );
      String cancelText = '';
      VoidCallback? onCancel;
      if (v.held) {
        cancelText = l10n.clActCancel;
        onCancel = cancelJob;
      } else if (!look.power.off) {
        if (look.power.act == 'stop' && v.key == 'starting') {
          cancelText = l10n.clActCancelBoot;
          onCancel = () => unawaited(widget.svc.actions.stop(context, rawIdx));
        } else if (look.power.act == 'cancel-create') {
          cancelText = l10n.clActCancelNew;
          onCancel = () =>
              unawaited(widget.svc.actions.cancelCreate(context, rawIdx));
        } else if (look.power.act == 'cancel-job' || v.kind == 'import-game') {
          cancelText = l10n.clActCancel;
          onCancel = cancelJob;
        }
      }
      final msg = ClassicFormat.cap(
        l10n,
        ClassicFormat.stripInst(val(obj(job['progress'])['message'])),
      );
      return _RecordView(
        key: jid,
        jobId: jid,
        state: 'run',
        title: title,
        time: time,
        stamp: stamp,
        progress: look.progress ?? classicRootTask(context, widget.svc, job).progress,
        cancelText: cancelText,
        onCancel: onCancel,
        unwait: kind == 'start' && !v.held,
        lines: [if (msg.isNotEmpty) msg],
      );
    }

    final warns = <String>{
      if (job['warnings'] is List)
        ...(job['warnings'] as List).whereType<String>(),
      if (job['result'] is Json && obj(job['result'])['warnings'] is List)
        ...(obj(job['result'])['warnings'] as List).whereType<String>(),
    }.toList();

    final isMake = kind == 'create' || kind == 'resume';
    if (job['state'] == 'failed' ||
        (job['state'] == 'canceled' &&
            isMake &&
            inst?['status'] == 'create_failed')) {
      final errObj = obj(job['error']);
      final raw = [
        val(errObj['message']),
        val(errObj['advice']),
      ].where((s) => s.isNotEmpty).join('\n');
      final memory = errObj['code'] == 'insufficient_memory';
      final isFull =
          ClassicReceipts.isFull(job) && ClassicReceipts.inRoot(store, job);
      final usageBtn = isFull
          ? ClassicNoticeBtn(
              text: l10n.clStripUsage,
              onTap: () => widget.svc.pane.openPane(
                const ClassicPaneLocation(kind: 'set', field: 'usage'),
              ),
            )
          : null;
      final settingsBtn = (memory &&
              inst != null &&
              widget.svc.cardLook.hasSettings(inst, store))
          ? ClassicNoticeBtn(
              text: l10n.clFeedLessMem,
              onTap: () => widget.svc.pane.openPane(
                ClassicPaneLocation(kind: 'inst', id: rawIdx, field: 'memory_mb'),
              ),
            )
          : null;
      final gone = (errObj['code'] == 'not_ready' && inst?['engine'] == 'next')
          ? val(obj(errObj['details'])['missing_components']).split(',')
          : const <String>[];
      final getBtn = (store.canFetchComponents &&
              gone.contains('system-image') &&
              !gone.contains('emulator'))
          ? ClassicNoticeBtn(
              text: l10n.clActGetComp,
              onTap: () => widget.svc.actions.openComponentFetch(
                context,
                engine: 'next',
              ),
            )
          : null;

      _RecordView bad(
        String whyTitle,
        String whyText,
        List<ClassicNoticeBtn> acts, {
        String state = 'bad',
        String tone = 'err',
        int? removeIndex,
        List<String> extraLines = const [],
      }) {
        final combined = [whyTitle, whyText].where((s) => s.isNotEmpty).join('\n');
        return _RecordView(
          key: jid,
          jobId: jid,
          state: state,
          title: title,
          time: time,
          stamp: stamp,
          warns: warns,
          output: val(errObj['output']),
          removeIndex: removeIndex,
          why: ClassicNoticeSpec(
            tone: tone,
            title: whyTitle,
            text: whyText,
            acts: acts,
          ),
          lines: [
            ...extraLines.where((s) => s.isNotEmpty),
            if (raw.isNotEmpty && raw != combined && raw != whyText) raw,
            ..._gameLines(l10n, job),
          ],
        );
      }

      if (isMake) {
        final lastMake = store
            .jobsSorted()
            .where(
              (j) =>
                  j['index'] == rawIdx &&
                  (j['kind'] == 'create' || j['kind'] == 'resume'),
            )
            .firstOrNull;
        if (inst == null ||
            inst['status'] != 'create_failed' ||
            lastMake?['id'] != job['id']) {
          return bad(
            ClassicReceipts.failedWord(l10n, kind, made: inst != null),
            ClassicReceipts.whyTask(l10n, store, job).text,
            [?getBtn],
          );
        }
        final look = widget.svc.cardLook.look(
          l10n,
          inst,
          widget.svc.cardLook.viewState(inst, store),
          info: store.info,
          list: store.list,
        );
        final unfinActs = <ClassicNoticeBtn>[
          if (look.power.act == 'resume' && !look.power.off)
            ClassicNoticeBtn(
              text: l10n.clActResume,
              onTap: () =>
                  unawaited(widget.svc.actions.resumeCreate(context, rawIdx)),
            ),
          ClassicNoticeBtn(
            text: l10n.clActDel,
            onTap: () => setState(() => _askingRemoveKey = jid),
          ),
        ];
        final clog = val(inst['creation_log']);
        final cerr = val(inst['creation_error']);
        final extra = [
          if (cerr.isNotEmpty && cerr != errObj['message']) cerr,
          if (clog.isNotEmpty) l10n.clCardLog(clog),
        ];
        if (job['state'] == 'canceled') {
          return bad(
            l10n.clFeedUndone,
            '',
            unfinActs,
            state: 'no',
            tone: 'idle',
            removeIndex: rawIdx,
            extraLines: extra,
          );
        }
        if (ClassicReceipts.isFull(job)) {
          return bad(
            l10n.clStCreateN,
            ClassicReceipts.whyTask(l10n, store, job).text,
            [?usageBtn, ...unfinActs],
            removeIndex: rawIdx,
            extraLines: extra,
          );
        }
        if (memory) {
          return bad(
            l10n.clFeedHalfMem,
            l10n.clFeedHalfMemTip,
            unfinActs,
            removeIndex: rawIdx,
            extraLines: extra,
          );
        }
        return bad(
          l10n.clFeedHalf,
          ClassicReceipts.whyHalf(l10n, store, errObj),
          [?getBtn, ...unfinActs],
          removeIndex: rawIdx,
          extraLines: extra,
        );
      }

      if (kind == 'start' || kind == 'bridge-restore') {
        final v = inst != null
            ? widget.svc.cardLook.viewState(inst, store)
            : null;
        final power = (inst != null && v?.failed?['id'] == job['id'])
            ? widget.svc.cardLook
                .look(l10n, inst, v!, info: store.info, list: store.list)
                .power
            : null;
        final startBtn = (power != null && power.act == 'start' && !power.off)
            ? ClassicNoticeBtn(
                text: power.text,
                onTap: () => unawaited(widget.svc.actions.start(context, rawIdx)),
              )
            : null;
        if (memory) {
          return bad(
            l10n.clFeedNoMem,
            l10n.clFeedMemTip,
            [?startBtn, ?settingsBtn],
          );
        }
        final whyText = ClassicReceipts.isFull(job)
            ? ClassicReceipts.whyTask(l10n, store, job).text
            : ClassicReceipts.whyFailed(
                l10n,
                store,
                errObj,
                up: inst != null && inst['status'] != 'offline',
              );
        return bad(
          ClassicReceipts.failedWord(l10n, kind),
          whyText,
          [?usageBtn, ?getBtn, ?startBtn],
        );
      }

      final why = val(errObj['message']).isNotEmpty
          ? ClassicReceipts.whyTask(l10n, store, job, inst).text
          : store.hostCan('reports')
          ? l10n.clFeedBadWhy
          : ClassicReceipts.advise(l10n, store, 'unknown');
      final nextBtn = (kind == 'components' &&
              widget.svc.diagnostics.latestJob('components')?['id'] == job['id'])
          ? ClassicNoticeBtn(
              text: l10n.clStripGetOn,
              onTap: () => widget.svc.actions.openComponentFetch(context),
            )
          : null;
      return bad(
        ClassicReceipts.failedWord(l10n, kind),
        why,
        [?usageBtn, ?nextBtn, ?settingsBtn],
      );
    }

    if (job['state'] == 'canceled') {
      return _RecordView(
        key: jid,
        jobId: jid,
        state: 'no',
        title: title,
        note: l10n.clFeedCanceled,
        time: time,
        stamp: stamp,
        warns: warns,
        lines: [
          if (val(obj(job['error'])['message']).isNotEmpty)
            val(obj(job['error'])['message']),
          ..._gameLines(l10n, job),
        ],
      );
    }

    final result = obj(job['result']);
    final startMs = ClassicFormat.parseTimeMs(job['created_at']);
    final endMs = ClassicFormat.parseTimeMs(job['finished_at']);
    final sec = (result['total_seconds'] as num?) ??
        (startMs != null && endMs != null ? (endMs - startMs) / 1000.0 : 0);
    final compact = kind == 'disk-reclaim'
        ? (result['compact'] is Json ? obj(result['compact']) : null)
        : (kind == 'disk-compact' ? result : null);
    final freedBytes = (compact != null &&
            compact['skipped'] != true &&
            compact['freed_bytes'] is num &&
            (compact['freed_bytes'] as num) >= (1 << 20))
        ? compact['freed_bytes'] as num
        : 0;
    final freed =
        freedBytes > 0 ? l10n.clFeedFreed(ClassicFormat.shortBytes(freedBytes)) : '';
    final said = ClassicReceipts.receiptOf(
      l10n,
      store,
      job,
      const ClassicReceiptHandlers(),
    );
    final saidText = said == null
        ? ''
        : [said.title, said.text]
            .where((s) => s.isNotEmpty)
            .join(ClassicFormat.colon(l10n));
    final facts = <(String, String)>[];
    if (kind == 'start' && result['boot_seconds'] is num) {
      facts.add((l10n.clStepBoot2, _took(l10n, result['boot_seconds'] as num)));
      facts.add((l10n.clFeedTotal, _took(l10n, sec)));
    }
    return _RecordView(
      key: jid,
      jobId: jid,
      state: 'ok',
      title: title,
      note: freed.isNotEmpty ? freed : _took(l10n, sec),
      time: time,
      stamp: stamp,
      facts: facts,
      warns: (said?.tone == 'warn' && warns.isEmpty && saidText.isNotEmpty)
          ? [saidText]
          : warns,
      lines: [
        if (said?.tone == 'ok' && saidText.isNotEmpty) saidText,
        if (kind == 'start' && result['launched'] == false) l10n.clFeedWasOn,
        ..._gameLines(l10n, job),
      ],
    );
  }

  Future<void> _removeUnfinished(int idx) async {
    if (_removing) return;
    final l10n = AppLocalizations.of(context);
    final was = widget.svc.store.instanceByIndex(idx);
    setState(() => _removing = true);
    try {
      await widget.svc.actions.removeInstance(idx);
      if (mounted) {
        widget.svc.toasts.show(
          l10n,
          k: 'ok',
          icon: 'trash',
          title: l10n.clDoneDeleted(ClassicFormat.label(was)),
        );
      }
    } catch (e) {
      if (mounted) widget.svc.toasts.toastError(l10n, e);
    } finally {
      if (mounted) {
        setState(() {
          _removing = false;
          _askingRemoveKey = '';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = ClassicTokensScope.of(context);
    final store = widget.svc.store;
    final diag = widget.svc.diagnostics;

    return ListenableBuilder(
      listenable: diag,
      builder: (context, _) {
        final canReports = store.hostCan('reports');
        final canOpenFolders = store.hostCan('open_folders');
        final job = diag.activeJob('collect-info');
        final last = job != null ? null : diag.latestJob('collect-info');
        final r = (last != null &&
                last['state'] == 'done' &&
                last['result'] is Json)
            ? obj(last['result'])
            : null;
        final failed = (last != null && last['state'] == 'failed') ? last : null;
        final big = r != null &&
            ((r['zip_bytes'] as num?) ?? 0) > _githubAttachLimit;

        final ClassicNoticeSpec? doneSpec;
        if (r != null) {
          doneSpec = ClassicNoticeSpec(
            tone: big ? 'warn' : 'ok',
            title: l10n.clDoneLog(
              val(
                r['zip_size'],
                ClassicFormat.fmtBytes(r['zip_bytes'] as num?),
              ),
            ),
            text: big
                ? l10n.clFeedBig
                : val(r['folder']).isNotEmpty
                ? l10n.clFeedLocalAt(val(r['folder']))
                : l10n.clFeedLocal,
            acts: [
              if (canOpenFolders)
                ClassicNoticeBtn(
                  text: l10n.clActFolder,
                  onTap: () => unawaited(
                    widget.svc.actions.openFolder(
                      context,
                      'collect-info',
                      job: val(last!['id']),
                    ),
                  ),
                ),
            ],
          );
        } else if (failed != null) {
          doneSpec = ClassicNoticeSpec(
            tone: 'err',
            title: l10n.clFeedBad,
            text: ClassicReceipts.whyTask(l10n, store, failed).text,
            acts: [
              if (ClassicReceipts.isFull(failed) &&
                  ClassicReceipts.inRoot(store, failed))
                ClassicNoticeBtn(
                  text: l10n.clStripUsage,
                  onTap: () => widget.svc.pane.openPane(
                    const ClassicPaneLocation(kind: 'set', field: 'usage'),
                  ),
                ),
              ClassicNoticeBtn(
                text: l10n.clActRetry,
                onTap: () => unawaited(_collectLogs()),
              ),
            ],
          );
        } else {
          doneSpec = null;
        }

        final insts = (_recent != null && store.list != null)
            ? store.instances
            : const <Json>[];
        if (_recent != null) {
          for (final x in insts) {
            final idx = x['index'] as int;
            _usual.putIfAbsent(
              idx,
              () => x['running'] == true || _recent!.contains(idx),
            );
          }
        }
        final includedCount = insts.where(_included).length;
        final waitExport =
            _posting || _recent == null || (store.list == null && store.loadError == null);
        final bugSupported = store.info?['bug_report_supported'] == true;
        final canFull =
            bugSupported && insts.any((x) => x['running'] == true && _included(x));

        final failInsts = ClassicProblems.createFailures(store);
        final sortedJobs = store.jobsSorted();
        final records = <_RecordView>[
          for (final inst in failInsts)
            _buildInstanceRecord(context, l10n, inst),
          for (final j in sortedJobs) _buildJobRecord(context, l10n, j),
        ];

        final allLogs = store.logs;
        final shownLogs = allLogs.length > 200
            ? allLogs.sublist(allLogs.length - 200)
            : allLogs;

        return ClassicPaneScaffold(
          svc: widget.svc,
          title: l10n.clPageFeed,
          scrollController: _scroll,
          onEscape: _askingRemoveKey.isNotEmpty
              ? () {
                  if (!_removing) setState(() => _askingRemoveKey = '');
                  return true;
                }
              : null,
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ClassicSection(
                first: true,
                children: [
                  if (job != null)
                    ClassicTaskRow(
                      task: classicRootTask(context, widget.svc, job),
                    ),
                  if (doneSpec != null) ClassicNoticeBanner(spec: doneSpec),
                  if (canReports && job == null && r == null && failed == null) ...[
                    ClassicButton(
                      label: l10n.clActLog,
                      iconName: 'download',
                      variant: ClassicButtonVariant.primary,
                      wide: true,
                      disabled: waitExport,
                      onTap: () => unawaited(_collectLogs()),
                    ),
                    ClassicTip(l10n.clFeedBefore, center: true),
                  ],
                  if (r != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 6, bottom: 4),
                      child: ClassicButton(
                        label: l10n.clFeedAgain,
                        iconName: 'download',
                        wide: true,
                        disabled: waitExport,
                        onTap: () => unawaited(_collectLogs()),
                      ),
                    ),
                  if (canReports && store.list == null && store.loadError != null)
                    ClassicTip(l10n.clFeedNoList),
                  if (r != null)
                    ClassicFoldRow(
                      title: l10n.clFeedInside,
                      showDivider: true,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (val(r['zip_path']).isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: SelectableText(
                                val(r['zip_path']),
                                style: tokens.textStyle(size: 12.5, mono: true),
                              ),
                            ),
                          if (val(r['privacy_note']).isNotEmpty)
                            SelectableText(
                              val(r['privacy_note']).replaceAll('\r\n', '\n'),
                              style: tokens.textStyle(
                                size: 12.5,
                                color: tokens.ink2,
                                height: 1.5,
                              ),
                            ),
                          if (r['problems'] is List &&
                              (r['problems'] as List).isNotEmpty)
                            ClassicTip(
                              l10n.clFeedLeft((r['problems'] as List).length),
                            ),
                          if (r['mas_found'] == false)
                            ClassicTip(l10n.clFeedNoMas),
                        ],
                      ),
                    ),
                  if (canReports && insts.isNotEmpty)
                    ClassicFoldRow(
                      title: l10n.clFeedWhich,
                      value: includedCount == 0
                          ? l10n.clFeedNone
                          : includedCount == insts.length
                          ? l10n.clFeedAll
                          : l10n.clUnitSets(includedCount),
                      showDivider: r != null,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          for (var idx = 0; idx < insts.length; idx++)
                            ClassicPickRow(
                              name: ClassicFormat.label(insts[idx]),
                              selected: _included(insts[idx]),
                              showDivider: idx > 0,
                              onTap: () {
                                final instIdx = insts[idx]['index'] as int;
                                setState(
                                  () => _wanted[instIdx] = !_included(insts[idx]),
                                );
                              },
                            ),
                          if (bugSupported)
                            ClassicLine(
                              name: l10n.clFeedFull,
                              note: canFull
                                  ? l10n.clFeedFullNote
                                  : insts.any((x) => x['running'] == true)
                                  ? l10n.clFeedFullPick
                                  : l10n.clFeedFullNeed,
                              showDivider: true,
                              control: ClassicSwitch(
                                value: _wantFull && canFull,
                                disabled: !canFull,
                                label: l10n.clFeedFull,
                                onChanged: (on) =>
                                    setState(() => _wantFull = on),
                              ),
                            ),
                        ],
                      ),
                    ),
                  if (canReports)
                    ClassicEntryRow(
                      label: l10n.clFeedCfg,
                      trailingIcon: 'copy',
                      showDivider: true,
                      onTap: () => unawaited(_copyConfig()),
                    ),
                  if (_config != null && !_config!.copied)
                    ClassicTip(l10n.clFeedUncopied, tone: 'bad'),
                  if (_config != null && _config!.text.isNotEmpty)
                    _LogBox(
                      tokens: tokens,
                      lines: [
                        TextSpan(
                          text: _config!.text,
                          style: tokens.textStyle(
                            size: 12,
                            mono: true,
                            color: tokens.ink2,
                          ),
                        ),
                      ],
                    ),
                  if (!canReports && canOpenFolders)
                    ClassicEntryRow(
                      label: l10n.clFeedDir,
                      trailingIcon: 'folder',
                      showDivider: true,
                      onTap: () => unawaited(
                        widget.svc.actions.openFolder(context, 'logs'),
                      ),
                    ),
                  ClassicEntryRow(
                    label: l10n.clFeedHow,
                    trailingIcon: 'expand',
                    showDivider: true,
                    onTap: () => unawaited(
                      widget.svc.actions.openExternalUrl(_guideUrl(l10n)),
                    ),
                  ),
                ],
              ),
              ClassicSection(
                title: l10n.clFeedHis,
                children: [
                  if (records.isEmpty)
                    ClassicTip(l10n.clFeedEmpty, top: 0)
                  else
                    for (var idx = 0; idx < records.length; idx++)
                      () {
                        final r = records[idx];
                        final key = _recordKeys.putIfAbsent(
                          r.key,
                          () => GlobalKey(),
                        );
                        final asking =
                            _askingRemoveKey == r.key && r.removeIndex != null;
                        final matchingLogs = r.jobId != null
                            ? allLogs
                                  .where((l) => l.jobId == r.jobId)
                                  .toList()
                            : const <ManagerLogEntry>[];
                        final hasUnder = r.facts.isNotEmpty ||
                            r.lines.isNotEmpty ||
                            r.output.isNotEmpty ||
                            r.unwait ||
                            matchingLogs.isNotEmpty;
                        final isOpen =
                            hasUnder && _expandedRecords.contains(r.key);
                        final isTarget =
                            _targetKey.isNotEmpty && _targetKey == r.key;

                        return KeyedSubtree(
                          key: key,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              vertical: 8,
                              horizontal: 4,
                            ),
                            decoration: BoxDecoration(
                              color: isTarget
                                  ? tokens.hover
                                  : const Color(0x00000000),
                              border: idx > 0
                                  ? Border(
                                      top: BorderSide(color: tokens.line),
                                    )
                                  : null,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  children: [
                                    SizedBox(
                                      width: 18,
                                      child: Center(
                                        child: r.state == 'run'
                                            ? Container(
                                                width: 8,
                                                height: 8,
                                                decoration: BoxDecoration(
                                                  shape: BoxShape.circle,
                                                  color: tokens.warnDot,
                                                ),
                                              )
                                            : ClassicIcon(
                                                switch (r.state) {
                                                  'ok' => 'ok',
                                                  'bad' => 'bad',
                                                  _ => 'x',
                                                },
                                                size: 18,
                                                color: switch (r.state) {
                                                  'ok' => tokens.ok,
                                                  'bad' => tokens.alarm,
                                                  _ => tokens.ink3,
                                                },
                                              ),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Text(
                                            r.title,
                                            style: tokens.textStyle(
                                              size: 13.5,
                                              height: 20 / 13.5,
                                            ),
                                          ),
                                          if (r.note.isNotEmpty)
                                            Text(
                                              r.note,
                                              style: tokens.textStyle(
                                                size: 12,
                                                color: tokens.ink3,
                                                tabular: true,
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),
                                    if (r.time.isNotEmpty &&
                                        r.state != 'run') ...[
                                      const SizedBox(width: 8),
                                      Tooltip(
                                        message: r.stamp,
                                        child: Text(
                                          r.time,
                                          style: tokens.textStyle(
                                            size: 12,
                                            color: tokens.ink3,
                                            tabular: true,
                                          ),
                                        ),
                                      ),
                                    ],
                                    if (r.onCancel != null)
                                      ClassicIconButton(
                                        iconName: 'x',
                                        tooltip: r.cancelText,
                                        size: 26,
                                        iconSize: 14,
                                        onTap: r.onCancel!,
                                      ),
                                    if (hasUnder)
                                      Transform.rotate(
                                        angle: isOpen ? math.pi : 0.0,
                                        child: ClassicIconButton(
                                          iconName: 'chevron',
                                          tooltip: l10n.clFeedMore,
                                          size: 26,
                                          iconSize: 15,
                                          onTap: () => setState(() {
                                            if (isOpen) {
                                              _expandedRecords.remove(r.key);
                                            } else {
                                              _expandedRecords.add(r.key);
                                            }
                                          }),
                                        ),
                                      ),
                                  ],
                                ),
                                if (r.progress != null)
                                  Padding(
                                    padding: const EdgeInsets.only(left: 28),
                                    child: ClassicMeter(progress: r.progress!),
                                  ),
                                if (!asking && r.why != null)
                                  Padding(
                                    padding: const EdgeInsets.only(left: 28),
                                    child: ClassicNoticeBanner(spec: r.why!),
                                  ),
                                if (asking)
                                  Padding(
                                    padding: const EdgeInsets.only(left: 28),
                                    child: ClassicQuestion(
                                      text: l10n.clSetDelAsk(
                                        ClassicFormat.label(
                                          store.instanceByIndex(r.removeIndex),
                                        ),
                                      ),
                                      yesLabel: _removing
                                          ? l10n.clMultiDeleting
                                          : l10n.clActDel,
                                      bad: true,
                                      disabled: _removing,
                                      onCancel: () {
                                        if (!_removing) {
                                          setState(() => _askingRemoveKey = '');
                                        }
                                      },
                                      onConfirm: () => unawaited(
                                        _removeUnfinished(r.removeIndex!),
                                      ),
                                    ),
                                  ),
                                if (r.warns.isNotEmpty)
                                  Padding(
                                    padding: const EdgeInsets.only(
                                      left: 28,
                                      top: 6,
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
                                      children: [
                                        for (final w in r.warns)
                                          Padding(
                                            padding: const EdgeInsets.only(
                                              bottom: 4,
                                            ),
                                            child: Row(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Padding(
                                                  padding: const EdgeInsets.only(
                                                    top: 2,
                                                  ),
                                                  child: ClassicIcon(
                                                    'alert',
                                                    size: 15,
                                                    color: tokens.warn,
                                                  ),
                                                ),
                                                const SizedBox(width: 7),
                                                Expanded(
                                                  child: Text(
                                                    w,
                                                    style: tokens.textStyle(
                                                      size: 12.5,
                                                      color: tokens.warn,
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                if (isOpen)
                                  Padding(
                                    padding: const EdgeInsets.only(
                                      left: 28,
                                      top: 8,
                                      bottom: 2,
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
                                      children: [
                                        for (final f in r.facts)
                                          Padding(
                                            padding: const EdgeInsets.symmetric(
                                              vertical: 2,
                                            ),
                                            child: Row(
                                              children: [
                                                Expanded(
                                                  child: Text(
                                                    f.$1,
                                                    style: tokens.textStyle(
                                                      size: 12.5,
                                                      color: tokens.ink2,
                                                    ),
                                                  ),
                                                ),
                                                Text(
                                                  f.$2,
                                                  style: tokens.textStyle(
                                                    size: 12.5,
                                                    color: tokens.ink2,
                                                    tabular: true,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        if (r.lines.isNotEmpty ||
                                            r.output.isNotEmpty)
                                          Padding(
                                            padding: const EdgeInsets.only(
                                              bottom: 8,
                                            ),
                                            child: SelectableText(
                                              [...r.lines, r.output]
                                                  .where((s) => s.isNotEmpty)
                                                  .join('\n'),
                                              style: tokens.textStyle(
                                                size: 12.5,
                                                color: tokens.ink2,
                                                height: 1.5,
                                              ),
                                            ),
                                          ),
                                        if (r.unwait && r.jobId != null)
                                          Padding(
                                            padding: const EdgeInsets.only(
                                              bottom: 8,
                                            ),
                                            child: Row(
                                              children: [
                                                Expanded(
                                                  child: Text(
                                                    l10n.clFeedUnwaitNote,
                                                    style: tokens.textStyle(
                                                      size: 12.5,
                                                      color: tokens.ink2,
                                                    ),
                                                  ),
                                                ),
                                                const SizedBox(width: 10),
                                                ClassicButton(
                                                  label: l10n.clFeedUnwait,
                                                  small: true,
                                                  onTap: () => unawaited(
                                                    widget.svc.actions.cancelJob(
                                                      context,
                                                      r.jobId!,
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        if (matchingLogs.isNotEmpty)
                                          _LogBox(
                                            tokens: tokens,
                                            maxHeight: 220,
                                            lines: [
                                              for (final l in matchingLogs)
                                                ..._logSpans(tokens, l),
                                            ],
                                          ),
                                      ],
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        );
                      }(),
                ],
              ),
              ClassicSection(
                children: [
                  ClassicFoldRow(
                    title: l10n.clFeedMsg,
                    onToggle: (open) {
                      if (open) {
                        WidgetsBinding.instance.addPostFrameCallback((_) {
                          if (_logScroll.hasClients) {
                            _logScroll.jumpTo(
                              _logScroll.position.maxScrollExtent,
                            );
                          }
                        });
                      }
                    },
                    child: shownLogs.isEmpty
                        ? ClassicTip(l10n.clFeedNoMsg, top: 2)
                        : _LogBox(
                            controller: _logScroll,
                            tokens: tokens,
                            maxHeight: 220,
                            lines: [
                              for (final l in shownLogs)
                                ..._logSpans(tokens, l),
                            ],
                          ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  List<InlineSpan> _logSpans(ClassicTokens tokens, ManagerLogEntry l) {
    final msgColor = switch (l.level) {
      'error' => tokens.alarm,
      'warn' => tokens.warn,
      _ => tokens.ink2,
    };
    return [
      TextSpan(
        text: '${ClassicFormat.clock(l.time)}  ',
        style: tokens.textStyle(size: 11.5, mono: true, color: tokens.ink3),
      ),
      TextSpan(
        text: '${l.msg}\n',
        style: tokens.textStyle(size: 11.5, mono: true, color: msgColor),
      ),
    ];
  }
}

class _RecordView {
  const _RecordView({
    required this.key,
    this.jobId,
    required this.state,
    required this.title,
    this.note = '',
    this.time = '',
    this.stamp = '',
    this.progress,
    this.cancelText = '',
    this.onCancel,
    this.why,
    this.warns = const [],
    this.facts = const [],
    this.lines = const [],
    this.output = '',
    this.unwait = false,
    this.removeIndex,
  });

  final String key;
  final String? jobId;
  final String state; // run | ok | bad | no
  final String title;
  final String note;
  final String time;
  final String stamp;
  final ClassicProgress? progress;
  final String cancelText;
  final VoidCallback? onCancel;
  final ClassicNoticeSpec? why;
  final List<String> warns;
  final List<(String, String)> facts;
  final List<String> lines;
  final String output;
  final bool unwait;
  final int? removeIndex;
}

class _LogBox extends StatelessWidget {
  const _LogBox({
    required this.tokens,
    required this.lines,
    this.controller,
    this.maxHeight = 260,
  });

  final ClassicTokens tokens;
  final List<InlineSpan> lines;
  final ScrollController? controller;
  final double maxHeight;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: BoxConstraints(maxHeight: maxHeight),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: tokens.well,
        borderRadius: BorderRadius.circular(12),
        border: tokens.highContrast ? Border.all(color: tokens.line) : null,
      ),
      child: SingleChildScrollView(
        controller: controller,
        child: SelectableText.rich(TextSpan(children: lines)),
      ),
    );
  }
}
