import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:file_selector/file_selector.dart';
import 'package:fluent_ui/fluent_ui.dart'
    show FluentLocalizations, SelectableText, Tooltip;
import 'package:fluent_ui/fluent_ui.dart' as win;
import '../../../presentation/manager_controls.dart';
import '../../../presentation/manager_combo_box.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../../../backend.dart';
import '../../../brand.dart';
import '../../../domain/jobs.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../transport/view_preference.dart';
import '../state/classic_apps_store.dart';
import '../state/classic_batch.dart';
import '../state/classic_boot_gate.dart';
import '../state/classic_card_look.dart';
import '../state/classic_diagnostics_store.dart';
import '../state/classic_draft.dart';
import '../state/classic_edits.dart';
import '../state/classic_engine_caps.dart';
import '../state/classic_format.dart';
import '../state/classic_icons.dart';
import '../state/classic_inst_rows.dart';
import '../state/classic_keymap_store.dart';
import '../state/classic_multi_state.dart';
import '../state/classic_notices.dart';
import '../state/classic_pane_controller.dart';
import '../state/classic_problems.dart';
import '../state/classic_receipts.dart';
import '../state/classic_steps.dart';
import '../state/classic_store.dart';
import '../state/classic_toast_controller.dart';
import '../state/classic_tokens.dart';

/// Optional shell-provided callbacks so panes never import from `shell/`.
class ClassicPaneCallbacks {
  const ClassicPaneCallbacks({
    this.onResizeCard,
    this.onResizeCards,
    this.onThemeStyleChanged,
    this.onOpenExternalUrl,
    this.onZoomIn,
    this.onArrangeWindows,
  });

  final void Function(int index, String size)? onResizeCard;
  final void Function(List<int> indices, String size, bool all)? onResizeCards;
  final void Function(ModAvdThemeStyle style)? onThemeStyleChanged;
  final Future<void> Function(String url)? onOpenExternalUrl;
  final void Function(int index)? onZoomIn;
  final Future<void> Function()? onArrangeWindows;
}

/// Shared dependency bundle passed to every Classic inspector pane & dialog.
class ClassicPaneServices {
  const ClassicPaneServices({
    required this.store,
    required this.edits,
    required this.draft,
    required this.batch,
    required this.multi,
    required this.apps,
    required this.diagnostics,
    required this.keymap,
    required this.cardLook,
    required this.notices,
    required this.toasts,
    required this.pane,
    this.callbacks = const ClassicPaneCallbacks(),
  });

  final ClassicStore store;
  final ClassicEditsStore edits;
  final ClassicDraftController draft;
  final ClassicBatchController batch;
  final ClassicMultiController multi;
  final ClassicAppsStore apps;
  final ClassicDiagnosticsStore diagnostics;
  final ClassicKeymapStore keymap;
  final ClassicCardLook cardLook;
  final ClassicNotices notices;
  final ClassicToastController toasts;
  final ClassicPaneController pane;
  final ClassicPaneCallbacks callbacks;

  ClassicPaneActions get actions => ClassicPaneActions(this);
}

/// Action helpers matching `internal/ui/web/js/actions.js`.
class ClassicPaneActions {
  ClassicPaneActions(this.svc);

  final ClassicPaneServices svc;

  static final Set<int> _switchingWindow = {};
  static final Map<int, ({String name, VoidCallback stop})> _sendingApk = {};
  static final Map<int, String> _openingApp = {};
  static int? _lastExportIndex;

  bool isSwitchingWindow(int i) => _switchingWindow.contains(i);
  ({String name, VoidCallback stop})? sendingApkOf(int i) => _sendingApk[i];
  bool isOpeningApp(int i, String pkg) => _openingApp[i] == pkg;

  Future<Json?> _runInstancePost(
    BuildContext context,
    int i,
    String kind,
    Json body, {
    void Function(Object error)? onError,
    String? endpoint,
  }) async {
    final b = svc.store.api;
    if (b == null) return null;
    final l10n = AppLocalizations.of(context);
    svc.store.setPending(i, body['grace'] == true ? 'grace' : kind);
    try {
      final job = await b.post(endpoint ?? '/instances/$i/$kind', body);
      final id = val(job['id']);
      final seen = svc.store.jobsById[id];
      if (seen != null && seen['state'] != 'running') {
        svc.store.onWatchedJobComplete?.call(seen);
        return seen;
      }
      if (id.isNotEmpty) {
        svc.store.watch.add(id);
        svc.store.manager.saveJob(job, source: JobSource.acceptance);
      }
      return job;
    } catch (e) {
      if (onError != null) {
        onError(e);
      } else if (context.mounted) {
        svc.toasts.toastError(l10n, e);
      }
      return null;
    } finally {
      svc.store.setPending(i, null);
    }
  }

  Future<Json?> start(BuildContext context, int i, {bool bare = false}) =>
      _runInstancePost(context, i, 'start', {if (bare) 'headless': true});

  Future<Json?> play(BuildContext context, int i, String launch) =>
      _runInstancePost(context, i, 'start', {'launch': launch, 'game': true});

  Future<Json?> stop(BuildContext context, int i, {bool force = false}) =>
      _runInstancePost(context, i, 'stop', {'force': force});

  Future<Json?> stopSoon(BuildContext context, int i) =>
      _runInstancePost(context, i, 'stop', {'grace': true});

  Future<Json?> cancelCreate(BuildContext context, int i) =>
      _runInstancePost(context, i, 'stop', {'cancel_create': true});

  Future<Json?> resumeCreate(BuildContext context, int i) =>
      _runInstancePost(context, i, 'resume', const {});

  Future<Json?> restoreBridge(BuildContext context, int i) =>
      _runInstancePost(context, i, 'bridge-restore', const {});

  Future<Json?> diskReclaim(
    BuildContext context,
    int i, {
    required bool yes,
    void Function(Object error)? onError,
  }) =>
      _runInstancePost(
        context,
        i,
        'disk-reclaim',
        {'yes': yes},
        onError: onError,
      );

  Future<Json?> clone(
    BuildContext context,
    int i,
    String title, {
    String? storageDir,
    void Function(Object error)? onError,
  }) =>
      _runInstancePost(
        context,
        i,
        'clone',
        {
          'title': title,
          if (storageDir != null && storageDir.isNotEmpty)
            'storage_dir': storageDir,
        },
        onError: onError,
      );

  Future<Json?> appRoot(BuildContext context, int i, bool enabled) =>
      _runInstancePost(context, i, 'app-root', {'enabled': enabled});

  Future<Json?> playStore(
    BuildContext context,
    int i,
    String action, {
    void Function(Object error)? onError,
  }) =>
      _runInstancePost(
        context,
        i,
        'playstore-$action',
        const {},
        onError: onError,
      );

  Future<Json?> ksuInstall(
    BuildContext context,
    int i, {
    void Function(Object error)? onError,
  }) =>
      _runInstancePost(context, i, 'ksu-install', const {}, onError: onError);

  Future<Json?> ksuUninstall(
    BuildContext context,
    int i, {
    bool purge = false,
  }) =>
      _runInstancePost(context, i, 'ksu-uninstall', {'purge': purge});

  Future<void> ksuModuleInstall(
    BuildContext context,
    int i,
    List<XFile> files,
  ) async {
    final b = svc.store.api;
    if (b == null || files.isEmpty) return;
    final l10n = AppLocalizations.of(context);
    svc.store.setPending(i, 'ksu-module-install');
    try {
      final job = await b.installKsuModules(i, files);
      final id = val(job['id']);
      if (id.isNotEmpty) {
        svc.store.watch.add(id);
        svc.store.manager.saveJob(job, source: JobSource.acceptance);
      }
    } catch (e) {
      if (context.mounted) svc.toasts.toastError(l10n, e);
    } finally {
      svc.store.setPending(i, null);
    }
  }

  Future<Json?> ksuModuleRemove(BuildContext context, int i, String id) =>
      _runInstancePost(context, i, 'ksu-modules/remove', {'id': id});

  Future<Json?> gles32(BuildContext context, int i, String action) =>
      _runInstancePost(context, i, 'gles32-$action', const {});

  Future<Json?> importGames(
    BuildContext context,
    int i,
    Json source,
    List<Json> games,
  ) =>
      _runInstancePost(context, i, 'import-game', {...source, 'games': games});

  Future<void> removeInstance(int i) async {
    final b = svc.store.api;
    if (b == null) return;
    await b.delete('/instances/$i', null, {'confirm': '1'});
    _dropLocalCard(i);
  }

  Future<void> resumeStorageDelete(int i) async {
    final b = svc.store.api;
    if (b == null) return;
    await b.delete('/instances/$i', null, {
      'confirm': '1',
      'resume_storage': '1',
    });
    _dropLocalCard(i);
  }

  Future<void> forgetStorage(int i) async {
    final b = svc.store.api;
    if (b == null) return;
    await b.forgetStorage(i);
    _dropLocalCard(i);
    await svc.store.loadInstances();
  }

  void _dropLocalCard(int i) {
    svc.store.desk.forget(i);
    final next = List<Json>.from(svc.store.instances)
      ..removeWhere((x) => x['index'] == i);
    svc.store.manager.instances = next;
    svc.store.manager.notifyChanged();
  }

  Future<void> pickAndInstallApk(BuildContext context, int i) async {
    final l10n = AppLocalizations.of(context);
    final file = await openFile(
      acceptedTypeGroups: const [
        XTypeGroup(label: 'APK', extensions: ['apk']),
      ],
    );
    if (file == null || !context.mounted) return;
    final b = svc.store.api;
    if (b == null || _sendingApk.containsKey(i)) return;
    var canceled = false;
    _sendingApk[i] = (
      name: file.name,
      stop: () {
        canceled = true;
      },
    );
    svc.store.setPending(i, 'install');
    try {
      final job = obj(
        await b.postMultipartFiles('/instances/$i/install', 'apk', [file]),
      );
      if (canceled) return;
      final id = val(job['id']);
      final seen = svc.store.jobsById[id];
      if (seen != null && seen['state'] != 'running') {
        svc.store.onWatchedJobComplete?.call(seen);
      } else if (id.isNotEmpty) {
        svc.store.watch.add(id);
        svc.store.manager.saveJob(job, source: JobSource.acceptance);
      }
    } catch (e) {
      if (!canceled && context.mounted) svc.toasts.toastError(l10n, e);
    } finally {
      _sendingApk.remove(i);
      svc.store.setPending(i, null);
    }
  }

  Future<void> openApp(BuildContext context, int i, String pkg) async {
    final inst = svc.store.instanceByIndex(i);
    if (inst == null ||
        svc.store.pending[i] != null ||
        isOpeningApp(i, pkg)) {
      return;
    }
    final l10n = AppLocalizations.of(context);
    final appTitle = svc.apps.appName(i, pkg);
    if (inst['status'] != 'online') {
      svc.toasts.show(
        l10n,
        k: 'info',
        title: l10n.clCardAppBoot(appTitle),
      );
      final isGame = svc.store.info?['game_sessions'] == true &&
          !svc.apps.appsOf(i).any((x) => x['package'] == pkg && x['system'] == true);
      await _runInstancePost(context, i, 'start', {
        'launch': pkg,
        if (isGame) 'game': true,
      });
      return;
    }
    _openingApp[i] = pkg;
    svc.store.notifyUi();
    try {
      final res = await svc.store.api!.launchApp(i, pkg);
      if (!context.mounted) return;
      final appRes = obj(res['app']);
      if (appRes['ok'] == true) {
        svc.toasts.show(
          l10n,
          k: 'ok',
          title: l10n.clCardAppOpen(ClassicFormat.label(inst), appTitle),
        );
      } else if (svc.store.instanceByIndex(i)?['status'] == 'online') {
        final failed = ClassicReceipts.appFailed(
          l10n,
          appRes,
          appTitle,
          () => svc.callbacks.onZoomIn?.call(i),
        );
        svc.notices.tell(
          l10n,
          tone: 'warn',
          title: l10n.clDoneAppBad(ClassicFormat.label(inst)),
          text: failed.text,
          acts: failed.acts,
        );
      }
    } catch (e) {
      if (context.mounted) svc.toasts.toastError(l10n, e);
    } finally {
      if (_openingApp[i] == pkg) {
        _openingApp.remove(i);
        svc.store.notifyUi();
      }
    }
  }

  Future<void> cancelJob(BuildContext context, String id) async {
    final l10n = AppLocalizations.of(context);
    try {
      await svc.store.cancelJob(id);
    } catch (e) {
      if (context.mounted) svc.toasts.toastError(l10n, e);
    }
  }

  Future<void> exportLogs(BuildContext context, [int? i]) async {
    final b = svc.store.api;
    if (b == null) return;
    final l10n = AppLocalizations.of(context);
    final running = svc.diagnostics.activeJob('collect-info');
    if (running != null) {
      svc.toasts.show(
        l10n,
        k: _lastExportIndex == i ? 'info' : 'warn',
        title: _lastExportIndex == i ? l10n.clDoingLog : l10n.clDoingLogOther,
      );
      return;
    }
    _lastExportIndex = i;
    try {
      await svc.diagnostics.startJob(
        b.collectDiagnostics(instances: i == null ? null : [i]),
      );
    } catch (e) {
      if (context.mounted) svc.toasts.toastError(l10n, e);
    }
  }

  Future<void> openFolder(
    BuildContext context,
    String what, {
    int? index,
    String? job,
  }) async {
    final b = svc.store.api;
    if (b == null) return;
    final l10n = AppLocalizations.of(context);
    try {
      await b.openTarget(what, index: index, job: job);
    } catch (e) {
      if (context.mounted) svc.toasts.toastError(l10n, e);
    }
  }

  Future<void> showWindow(BuildContext context, int i) async {
    final b = svc.store.api;
    if (b == null) return;
    final l10n = AppLocalizations.of(context);
    final inst = svc.store.instanceByIndex(i);
    try {
      await b.showWindow(i);
      if (!context.mounted) return;
      final name = ClassicFormat.label(inst ?? {'index': i});
      final msg = (inst?['window'] == false ||
              svc.store.list?['arrange_windows_supported'] != true)
          ? l10n.clStageWinOpen(name)
          : l10n.clStageWinTo(name);
      svc.toasts.show(l10n, k: 'ok', icon: 'window', title: msg);
    } catch (e) {
      if (context.mounted) svc.toasts.toastError(l10n, e);
    }
  }

  Future<void> switchWindow(BuildContext context, int i) async {
    if (_switchingWindow.contains(i)) return;
    final b = svc.store.api;
    if (b == null) return;
    final l10n = AppLocalizations.of(context);
    _switchingWindow.add(i);
    svc.store.notifyUi();
    try {
      if (svc.store.instanceByIndex(i)?['window'] == false) {
        await showWindow(context, i);
      } else {
        await b.detachWindow(i);
        if (context.mounted) {
          final name = ClassicFormat.label(
            svc.store.instanceByIndex(i) ?? {'index': i},
          );
          svc.toasts.show(
            l10n,
            k: 'ok',
            icon: 'monitorOff',
            title: l10n.clStageWinOff(name),
          );
        }
      }
      await Future<void>.delayed(const Duration(milliseconds: 800));
    } catch (e) {
      if (context.mounted) svc.toasts.toastError(l10n, e);
    } finally {
      _switchingWindow.remove(i);
      svc.store.notifyUi();
    }
  }

  Future<void> archiveInstance(
    BuildContext context,
    int? i,
    String path, {
    String? title,
    void Function(Object error)? onError,
  }) async {
    final b = svc.store.api;
    if (b == null) return;
    final l10n = AppLocalizations.of(context);
    if (i == null) {
      try {
        final job = await b.importInstance(path, title: title);
        final id = val(job['id']);
        if (id.isNotEmpty) {
          svc.store.watch.add(id);
          svc.store.manager.saveJob(job, source: JobSource.acceptance);
        }
      } catch (e) {
        if (onError != null) {
          onError(e);
        } else if (context.mounted) {
          svc.toasts.toastError(l10n, e);
        }
      }
    } else {
      await _runInstancePost(
        context,
        i,
        'export-instance',
        {'path': path},
        endpoint: '/instances/$i/export',
        onError: onError,
      );
    }
  }

  Future<bool> copyToClipboard(
    BuildContext context,
    String text, {
    String? title,
    String? subtitle,
    bool showToast = true,
  }) async {
    if (text.isEmpty) return false;
    final l10n = AppLocalizations.of(context);
    try {
      await Clipboard.setData(ClipboardData(text: text));
      if (showToast && context.mounted) {
        svc.toasts.show(
          l10n,
          k: 'ok',
          icon: 'copy',
          title: title ?? l10n.clUiCopied,
          text: subtitle ?? '',
        );
      }
      return true;
    } catch (_) {
      if (showToast && context.mounted) {
        svc.toasts.show(
          l10n,
          k: 'bad',
          title: l10n.clUiCopyFailed,
        );
      }
      return false;
    }
  }

  Future<void> openExternalUrl(String url) async {
    if (svc.callbacks.onOpenExternalUrl != null) {
      await svc.callbacks.onOpenExternalUrl!(url);
      return;
    }
    try {
      if (Platform.isWindows) {
        await Process.start('cmd', ['/c', 'start', '', url], runInShell: false);
      } else if (Platform.isMacOS) {
        await Process.start('open', [url], runInShell: false);
      } else {
        await Process.start('xdg-open', [url], runInShell: false);
      }
    } catch (_) {}
  }

  void switchThemeStyle(ModAvdThemeStyle next) {
    svc.store.manager.setThemeStyle(next);
    if (svc.callbacks.onThemeStyleChanged != null) {
      svc.callbacks.onThemeStyleChanged!(next);
    } else {
      ViewPreference.saveThemeStyle(next.storageKey);
      svc.store.manager.welcomeFiles?.saveThemeStyle(next.storageKey);
    }
  }

  void openComponentFetch(
    BuildContext context, {
    String? engine,
    bool playStore = false,
    bool pick = false,
  }) {
    final next = ClassicEngineCaps.hasNextEngine(svc.store.list);
    final files = engine ?? (next ? 'next' : 'classic');
    if (files == 'classic' && next) return;
    if (!svc.store.canFetchComponents ||
        svc.diagnostics.activeJob('components') != null ||
        svc.diagnostics.activeJob('playstore-import') != null) {
      svc.pane.openPane(const ClassicPaneLocation(kind: 'comp'));
      return;
    }
    svc.pane.openPane(
      ClassicPaneLocation(
        kind: 'comp',
        page: 'lic',
        field: {
          'files': files,
          'named': engine != null,
          'playStore': playStore,
          'pick': pick,
        },
      ),
    );
  }

  void openFrameFetch(String id) {
    svc.pane.openPane(
      ClassicPaneLocation(kind: 'comp', page: 'lic', field: {'frames': id}),
    );
  }

  void openBootGate(BuildContext context, Json inst) {
    final gate = ClassicBootGate.bootGate(
      inst,
      check: svc.store.check,
      list: svc.store.list,
    );
    if (gate == null) return;
    if (ClassicBootGate.bootGateFetch(
      gate,
      info: svc.store.info,
      list: svc.store.list,
    )) {
      openComponentFetch(
        context,
        engine: gate.kind == 'next' ? 'next' : null,
      );
    } else {
      svc.pane.openPane(const ClassicPaneLocation(kind: 'comp'));
    }
  }

  void openActivity(String? jobId, [int? instIndex]) {
    svc.pane.openPane(
      ClassicPaneLocation(
        kind: 'feed',
        field: {
          'job': jobId,
          'inst': instIndex,
          'one': jobId != null || instIndex != null,
          'records': true,
        },
      ),
    );
  }

  void executeCardAction(BuildContext context, int i, String act) {
    final inst = svc.store.instanceByIndex(i);
    switch (act) {
      case 'start':
        unawaited(start(context, i));
      case 'bare':
        unawaited(start(context, i, bare: true));
      case 'stop':
        unawaited(stop(context, i));
      case 'stop-soon':
        unawaited(stopSoon(context, i));
      case 'force':
        unawaited(stop(context, i, force: true));
      case 'resume':
        unawaited(resumeCreate(context, i));
      case 'cancel-create':
        unawaited(cancelCreate(context, i));
      case 'cancel-job':
        final j = svc.store.lastJob(i, runningOnly: true);
        if (j != null && j['id'] is String) {
          unawaited(cancelJob(context, j['id'] as String));
        }
      case 'folder':
        unawaited(openFolder(context, 'instance', index: i));
      case 'gate':
        if (inst != null) openBootGate(context, inst);
      case 'log':
        unawaited(exportLogs(context, i));
      case 'window':
        unawaited(switchWindow(context, i));
      case 'view':
        svc.callbacks.onZoomIn?.call(i);
    }
  }
}

// =============================================================================
// Shared UI Constants & Helpers (pane-parts.js, pane-lists.js, pane-bits.js)
// =============================================================================

const int classicSettleMs = 450;
const int classicAskMs = 700;

ClassicProgress classicRoamingProgress([String text = '']) =>
    ClassicProgress(
      at: 0,
      share: null,
      text: text,
      percent: '',
      left: '',
      steps: const [''],
      fills: const [0.0],
      grows: const [1],
      roam: true,
    );

class ClassicTaskSpec {
  const ClassicTaskSpec({
    required this.title,
    required this.progress,
    this.onCancel,
  });

  final String title;
  final ClassicProgress progress;
  final VoidCallback? onCancel;
}

const Set<String> _powerTaskKinds = {'start', 'stop', 'grace', 'create', 'resume'};

ClassicTaskSpec? classicTaskOf(
  BuildContext context,
  ClassicPaneServices svc,
  Json inst, [
  List<String>? kinds,
]) {
  final l10n = AppLocalizations.of(context);
  final v = svc.cardLook.viewState(inst, svc.store);
  if (v.kind.isEmpty ||
      _powerTaskKinds.contains(v.kind) ||
      (kinds != null && !kinds.contains(v.kind))) {
    return null;
  }
  final title = v.kind == 'bridge-restore' && inst['engine'] == 'next'
      ? l10n.clJobBridgeOff
      : ClassicFormat.jobKindLabel(l10n, v.kind);
  final look = svc.cardLook.look(
    l10n,
    inst,
    v,
    info: svc.store.info,
    list: svc.store.list,
  );
  if (look.progress == null) return null;
  final stops = v.job != null &&
      (look.power.act == 'cancel-job' || v.kind == 'import-game');
  return ClassicTaskSpec(
    title: title,
    progress: look.progress!,
    onCancel: stops
        ? () => unawaited(svc.actions.cancelJob(context, val(v.job!['id'])))
        : null,
  );
}

Json? classicLastOf(ClassicStore store, int i, List<String> kinds) {
  for (final j in store.jobsSorted()) {
    if (j['index'] == i &&
        kinds.contains(j['kind']) &&
        j['state'] != 'canceled') {
      return j;
    }
    if ((j['kind'] == 'create' && j['index'] == i) ||
        ((j['kind'] == 'clone' || j['kind'] == 'import-instance') &&
            obj(obj(j['result'])['instance'])['index'] == i)) {
      return null;
    }
  }
  return null;
}

ClassicNoticeSpec? classicFailedTask(
  BuildContext context,
  ClassicPaneServices svc,
  int i,
  List<String> kinds,
) {
  final l10n = AppLocalizations.of(context);
  final job = classicLastOf(svc.store, i, kinds);
  if (job == null || job['state'] != 'failed') return null;
  final unseen = ClassicProblems.unseenProblems(l10n, svc.store);
  ClassicProblem? p;
  for (final x in unseen) {
    if (x.job == job['id']) {
      p = x;
      break;
    }
  }
  if (p == null) return null;
  final problem = p;
  final inst = svc.store.instanceByIndex(i);
  return ClassicNoticeSpec(
    tone: 'err',
    title: ClassicReceipts.failedWord(l10n, val(job['kind'])),
    text: ClassicReceipts.whyTask(l10n, svc.store, job, inst).text,
    acts: [
      if (ClassicReceipts.isFull(job) && ClassicReceipts.inRoot(svc.store, job))
        ClassicNoticeBtn(
          text: l10n.clStripUsage,
          onTap: () => svc.pane.openPane(
            const ClassicPaneLocation(kind: 'set', field: 'usage'),
          ),
        ),
      ClassicNoticeBtn(
        text: l10n.clActDetail,
        onTap: () => svc.actions.openActivity(val(job['id'])),
      ),
    ],
    onClose: () => ClassicProblems.markSeen(svc.store, [problem]),
  );
}

ClassicTaskSpec classicRootTask(
  BuildContext context,
  ClassicPaneServices svc,
  Json job, [
  String? customTitle,
]) {
  final l10n = AppLocalizations.of(context);
  final kind = val(job['kind']);
  final p = obj(job['progress']);
  final done = p['done'];
  final total = p['total'];
  final canceling = svc.store.updateCanceling(job);
  var progress = ClassicSteps.rootProgress(
    l10n,
    JobSnapshot(job),
    canceling: canceling,
  );
  if (kind == 'collect-info' && progress.text.isEmpty) {
    progress = progress.copyWith(text: l10n.clFeedCollect);
  }
  String size = '';
  if (!canceling && p['step'] == 'downloading' && total is num && total >= (1 << 20)) {
    final isGb = total >= (1 << 30);
    final div = isGb ? (1 << 30) : (1 << 20);
    final unit = isGb ? 'GB' : 'MB';
    String fmt(num x) =>
        isGb ? (x / div).toStringAsFixed(1) : (x / div).round().toString();
    size = '${fmt(done is num ? done : 0)} / ${fmt(total)} $unit';
  }
  final leftText = [
    if (size.isNotEmpty) size,
    if (progress.left.isNotEmpty) progress.left,
  ].join(ClassicFormat.comma(l10n));
  return ClassicTaskSpec(
    title: customTitle ?? ClassicFormat.jobKindLabel(l10n, kind),
    progress: progress.copyWith(left: leftText),
    onCancel: !svc.store.canCancelRootJob(job)
        ? null
        : () => unawaited(svc.actions.cancelJob(context, val(job['id']))),
  );
}

ClassicTaskSpec classicTaskSpec(
  BuildContext context,
  ClassicPaneServices svc,
  Json job, [
  Json? inst,
]) {
  final l10n = AppLocalizations.of(context);
  final kind = val(job['kind']);
  final title = (kind == 'bridge-restore' && inst?['engine'] == 'next')
      ? l10n.clJobBridgeOff
      : null;
  final base = classicRootTask(context, svc, job, title);
  if (inst == null) return base;
  final v = svc.cardLook.viewState(inst, svc.store);
  final look = svc.cardLook.look(
    l10n,
    inst,
    v,
    info: svc.store.info,
    list: svc.store.list,
  );
  final stops = look.power.act == 'cancel-job' || kind == 'import-game';
  return ClassicTaskSpec(
    title: base.title,
    progress: base.progress,
    onCancel: stops
        ? () => unawaited(svc.actions.cancelJob(context, val(job['id'])))
        : null,
  );
}

// =============================================================================
// Classic Pane Primitives
// =============================================================================

class ClassicSection extends StatelessWidget {
  const ClassicSection({
    super.key,
    this.title = '',
    this.trailing,
    this.first = false,
    this.topPadding,
    required this.children,
  });

  final String title;
  final Widget? trailing;
  final bool first;
  final double? topPadding;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final tokens = ClassicTokensScope.of(context);
    return Padding(
      padding: EdgeInsets.only(top: topPadding ?? (first ? 6 : 18)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (title.isNotEmpty || trailing != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 9),
              child: Row(
                children: [
                  if (title.isNotEmpty)
                    Expanded(
                      child: Text(
                        title,
                        style: tokens.textStyle(
                          size: 12,
                          color: tokens.ink3,
                          height: 18 / 12,
                        ),
                      ),
                    )
                  else
                    const Spacer(),
                  ?trailing,
                ],
              ),
            ),
          ...children,
        ],
      ),
    );
  }
}

class ClassicLine extends StatelessWidget {
  const ClassicLine({
    super.key,
    required this.name,
    required this.control,
    this.note = '',
    this.noteBad = false,
    this.later = '',
    this.even = false,
    this.stacked = false,
    this.showDivider = false,
    this.leading,
    this.titlePrefix,
    this.titleSuffix,
  });

  final String name;
  final Widget control;
  final String note;
  final bool noteBad;
  final String later;
  final bool even;
  final bool stacked;
  final bool showDivider;
  final Widget? leading;
  final Widget? titlePrefix;
  final Widget? titleSuffix;

  @override
  Widget build(BuildContext context) {
    final tokens = ClassicTokensScope.of(context);
    final nameCol = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            ?titlePrefix,
            Flexible(
              child: Text(
                name,
                style: tokens.textStyle(size: 13.5, height: 20 / 13.5),
              ),
            ),
            if (later.isNotEmpty && !even) ...[
              const SizedBox(width: 8),
              _LaterPill(text: later, compact: false),
            ],
            ?titleSuffix,
          ],
        ),
        if (later.isNotEmpty && even)
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: _LaterPill(text: later, compact: true),
          ),
        if (note.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: Text(
              note,
              style: tokens.textStyle(
                size: 12,
                color: noteBad ? tokens.alarm : tokens.ink3,
                height: 1.45,
              ),
            ),
          ),
      ],
    );

    final inner = stacked
        ? Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                nameCol,
                const SizedBox(height: 6),
                control,
              ],
            ),
          )
        : ConstrainedBox(
            constraints: BoxConstraints(minHeight: note.isNotEmpty ? 54 : 42),
            child: Padding(
              padding: EdgeInsets.symmetric(
                vertical: note.isNotEmpty ? 6 : 2,
              ),
              child: Row(
                children: [
                  if (leading != null) ...[leading!, const SizedBox(width: 12)],
                  Expanded(child: nameCol),
                  const SizedBox(width: 12),
                  if (even)
                    SizedBox(width: 188, child: control)
                  else
                    control,
                ],
              ),
            ),
          );

    if (!showDivider) return inner;
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: tokens.line)),
      ),
      child: inner,
    );
  }
}

class _LaterPill extends StatelessWidget {
  const _LaterPill({required this.text, required this.compact});

  final String text;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final tokens = ClassicTokensScope.of(context);
    return Container(
      padding: EdgeInsets.symmetric(horizontal: compact ? 6 : 7),
      height: compact ? 16 : 18,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: tokens.coralTint,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        text,
        style: tokens.textStyle(
          size: 11,
          color: tokens.coralInk,
          height: 1.1,
        ),
      ),
    );
  }
}

class ClassicSwitch extends StatelessWidget {
  const ClassicSwitch({
    super.key,
    required this.value,
    this.mixed = false,
    this.disabled = false,
    this.label,
    required this.onChanged,
  });

  final bool value;
  final bool mixed;
  final bool disabled;
  final String? label;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final tokens = ClassicTokensScope.of(context);
    if (tokens.isFluent && !mixed) {
      return Semantics(
        label: label,
        child: win.ToggleSwitch(checked: value, onChanged: disabled ? null : onChanged),
      );
    }
    final noAnim = MediaQuery.disableAnimationsOf(context);
    final trackColor = tokens.highContrast
        ? (value || mixed ? tokens.coral : tokens.panel)
        : mixed
        ? Color.lerp(tokens.panel, tokens.coral, 0.45)!
        : value
        ? tokens.coral
        : Color.lerp(tokens.panel, tokens.fieldLine, 0.7)!;
    final thumbLeft = mixed ? 11.5 : (value ? 20.0 : 3.0);

    return Semantics(
      toggled: mixed ? null : value,
      mixed: mixed,
      enabled: !disabled,
      label: label,
      child: MouseRegion(
        cursor: disabled ? SystemMouseCursors.wait : SystemMouseCursors.click,
        child: GestureDetector(
          onTap: disabled ? null : () => onChanged(!value),
          child: Opacity(
            opacity: disabled ? 0.55 : 1.0,
            child: AnimatedContainer(
              duration: noAnim
                  ? Duration.zero
                  : const Duration(milliseconds: 200),
              curve: ClassicTokens.ease,
              width: 42,
              height: 25,
              decoration: BoxDecoration(
                color: trackColor,
                borderRadius: BorderRadius.circular(13),
                border: tokens.highContrast
                    ? Border.all(color: tokens.line)
                    : null,
              ),
              child: Stack(
                children: [
                  AnimatedPositioned(
                    duration: noAnim
                        ? Duration.zero
                        : const Duration(milliseconds: 200),
                    curve: ClassicTokens.ease,
                    left: thumbLeft,
                    top: 3,
                    child: Container(
                      width: 19,
                      height: 19,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: tokens.highContrast
                            ? tokens.ink
                            : const Color(0xFFFFFFFF),
                        boxShadow: tokens.highContrast
                            ? null
                            : const [
                                BoxShadow(
                                  color: Color(0x4D28140C),
                                  blurRadius: 4,
                                  offset: Offset(0, 1),
                                ),
                              ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class ClassicRadioOption<T> {
  const ClassicRadioOption({required this.value, required this.label});
  final T value;
  final String label;
}

class ClassicRadios<T> extends StatelessWidget {
  const ClassicRadios({
    super.key,
    required this.options,
    required this.value,
    this.disabled = false,
    this.compact = false,
    required this.onChanged,
  });

  final List<ClassicRadioOption<T>> options;
  final T? value;
  final bool disabled;
  final bool compact;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final tokens = ClassicTokensScope.of(context);
    return Opacity(
      opacity: disabled ? 0.45 : 1.0,
      child: Container(
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          color: tokens.well,
          borderRadius: BorderRadius.circular(11),
          border: tokens.highContrast ? Border.all(color: tokens.line) : null,
        ),
        child: Row(
          children: [
            for (var i = 0; i < options.length; i++) ...[
              if (i > 0) const SizedBox(width: 2),
              Expanded(
                child: _RadioSegButton(
                  label: options[i].label,
                  selected: value == options[i].value,
                  disabled: disabled,
                  compact: compact,
                  onTap: () => onChanged(options[i].value),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _RadioSegButton extends StatefulWidget {
  const _RadioSegButton({
    required this.label,
    required this.selected,
    required this.disabled,
    required this.compact,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final bool disabled;
  final bool compact;
  final VoidCallback onTap;

  @override
  State<_RadioSegButton> createState() => _RadioSegButtonState();
}

class _RadioSegButtonState extends State<_RadioSegButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final tokens = ClassicTokensScope.of(context);
    return Semantics(
      selected: widget.selected,
      button: true,
      enabled: !widget.disabled,
      child: MouseRegion(
        cursor: widget.disabled
            ? SystemMouseCursors.basic
            : SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: GestureDetector(
          onTap: widget.disabled ? null : widget.onTap,
          child: Container(
            height: 29,
            padding: EdgeInsets.symmetric(horizontal: widget.compact ? 2 : 8),
            decoration: BoxDecoration(
              color: widget.selected ? tokens.segOn : const Color(0x00000000),
              borderRadius: BorderRadius.circular(8),
              border: widget.selected && tokens.highContrast
                  ? Border.all(color: tokens.coral, width: 2)
                  : null,
              boxShadow: widget.selected ? tokens.shadow1 : null,
            ),
            alignment: Alignment.center,
            child: Text(
              widget.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: tokens.textStyle(
                size: 13,
                color: widget.selected || _hovered ? tokens.ink : tokens.ink2,
                tabular: true,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class ClassicChoiceItem<T> {
  const ClassicChoiceItem({
    required this.value,
    required this.label,
    this.note = '',
  });

  final T value;
  final String label;
  final String note;
}

class ClassicChoiceGroup<T> {
  const ClassicChoiceGroup({this.label = '', required this.items});
  final String label;
  final List<ClassicChoiceItem<T>> items;
}

class ClassicChoice<T> extends StatefulWidget {
  const ClassicChoice({
    super.key,
    required this.groups,
    required this.value,
    this.placeholder = '',
    this.disabled = false,
    this.invalid = false,
    this.maxWidth = 188,
    required this.onChanged,
  });

  final List<ClassicChoiceGroup<T>> groups;
  final T? value;
  final String placeholder;
  final bool disabled;
  final bool invalid;
  final double maxWidth;
  final ValueChanged<T> onChanged;

  @override
  State<ClassicChoice<T>> createState() => _ClassicChoiceState<T>();
}

class _ClassicChoiceState<T> extends State<ClassicChoice<T>> {
  final GlobalKey _anchorKey = GlobalKey();
  bool _hovered = false;
  bool _open = false;

  ClassicChoiceItem<T>? get _selectedItem {
    for (final g in widget.groups) {
      for (final item in g.items) {
        if (item.value == widget.value) return item;
      }
    }
    return null;
  }

  void _openPicker() {
    if (widget.disabled || _open) return;
    final box = _anchorKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null) return;
    final tokens = ClassicTokensScope.of(context);
    final overlay =
        Overlay.of(context).context.findRenderObject() as RenderBox;
    final pos = box.localToGlobal(Offset.zero, ancestor: overlay);
    final anchorWidth = box.size.width;
    final anchorHeight = box.size.height;
    final menuWidth = math.max(anchorWidth, 210.0);
    final left = (pos.dx + anchorWidth - menuWidth).clamp(
      8.0,
      math.max(8.0, overlay.size.width - menuWidth - 8.0),
    );
    final spaceBelow = overlay.size.height - (pos.dy + anchorHeight) - 14;
    final spaceAbove = pos.dy - 14;
    final showAbove = spaceBelow < 180 && spaceAbove > spaceBelow;
    final maxH = math.min(324.0, showAbove ? spaceAbove : spaceBelow);
    final top = showAbove
        ? math.max(8.0, pos.dy - maxH - 6)
        : pos.dy + anchorHeight + 6;

    setState(() => _open = true);
    late OverlayEntry entry;
    void close() {
      entry.remove();
      if (mounted) setState(() => _open = false);
    }

    entry = OverlayEntry(
      builder: (_) => Stack(
        children: [
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.translucent,
              onTap: close,
            ),
          ),
          Positioned(
            left: left.toDouble(),
            top: showAbove ? null : top,
            bottom: showAbove
                ? overlay.size.height - pos.dy + 6
                : null,
            child: ClassicTokensScope(
              tokens: tokens,
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minWidth: anchorWidth,
                  maxWidth: math.max(menuWidth, 300),
                  maxHeight: math.max(120, maxH),
                ),
                child: Container(
                  padding: const EdgeInsets.all(5),
                  decoration: BoxDecoration(
                    color: tokens.panel,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: tokens.line),
                    boxShadow: tokens.shadow3,
                  ),
                  child: SingleChildScrollView(
                    child: IntrinsicWidth(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          for (var gi = 0; gi < widget.groups.length; gi++) ...[
                            if (gi > 0)
                              Container(
                                height: 1,
                                margin: const EdgeInsets.symmetric(vertical: 5),
                                color: tokens.line,
                              ),
                            if (widget.groups[gi].label.isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 7,
                                  vertical: 4,
                                ),
                                child: Text(
                                  widget.groups[gi].label,
                                  style: tokens.textStyle(
                                    size: 12,
                                    color: tokens.ink3,
                                  ),
                                ),
                              ),
                            for (final item in widget.groups[gi].items)
                              _ChoiceOptionRow(
                                label: item.label,
                                note: item.note,
                                selected: item.value == widget.value,
                                onTap: () {
                                  close();
                                  widget.onChanged(item.value);
                                },
                              ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
    Overlay.of(context).insert(entry);
  }

  @override
  Widget build(BuildContext context) {
    final tokens = ClassicTokensScope.of(context);
    final selected = _selectedItem;
    if (tokens.isFluent && widget.groups.length == 1 &&
        widget.groups.first.label.isEmpty &&
        widget.groups.first.items.every((e) => e.note.isEmpty)) {
      return ConstrainedBox(
        constraints: BoxConstraints(maxWidth: widget.maxWidth),
        child: ManagerComboBox<T>(
          isExpanded: true,
          value: selected?.value,
          placeholder: Text(widget.placeholder, overflow: TextOverflow.ellipsis),
          items: [
            for (final item in widget.groups.first.items)
              ManagerComboBoxItem<T>(value: item.value, child: Text(item.label,
                  maxLines: 1, overflow: TextOverflow.ellipsis)),
          ],
          onChanged: widget.disabled ? null : (v) {
            if (v != null) widget.onChanged(v);
          },
        ),
      );
    }
    final text = selected?.label ?? widget.placeholder;

    return MouseRegion(
      cursor: widget.disabled
          ? SystemMouseCursors.basic
          : SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        key: _anchorKey,
        onTap: _openPicker,
        child: Opacity(
          opacity: widget.disabled ? 0.45 : 1.0,
          child: Container(
            height: 34,
            padding: const EdgeInsets.only(left: 13, right: 10),
            decoration: BoxDecoration(
              color: _hovered && !widget.disabled ? tokens.well2 : tokens.well,
              borderRadius: BorderRadius.circular(ClassicTokens.rCtl),
              border: widget.invalid
                  ? Border.all(color: tokens.alarm, width: 1.5)
                  : tokens.highContrast
                  ? Border.all(color: tokens.line)
                  : _open
                  ? Border.all(color: tokens.coral, width: 1.5)
                  : null,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    text,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: tokens.textStyle(
                      size: 13,
                      color: widget.invalid
                          ? tokens.alarm
                          : selected == null
                          ? tokens.ink3
                          : tokens.ink,
                      tabular: true,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Transform.rotate(
                  angle: _open ? math.pi : 0.0,
                  child: ClassicIcon('chevron', size: 15, color: tokens.ink3),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ChoiceOptionRow extends StatefulWidget {
  const _ChoiceOptionRow({
    required this.label,
    required this.note,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final String note;
  final bool selected;
  final VoidCallback onTap;

  @override
  State<_ChoiceOptionRow> createState() => _ChoiceOptionRowState();
}

class _ChoiceOptionRowState extends State<_ChoiceOptionRow> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final tokens = ClassicTokensScope.of(context);
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 34),
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
          decoration: BoxDecoration(
            color: widget.selected
                ? tokens.coralTint
                : _hovered
                ? tokens.hover
                : const Color(0x00000000),
            borderRadius: BorderRadius.circular(9),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  widget.label,
                  style: tokens.textStyle(
                    size: 13,
                    weight: widget.selected ? FontWeight.w600 : FontWeight.w400,
                    color: widget.selected ? tokens.coralInk : tokens.ink,
                    tabular: true,
                  ),
                ),
              ),
              if (widget.note.isNotEmpty) ...[
                const SizedBox(width: 12),
                Text(
                  widget.note,
                  style: tokens.textStyle(size: 12, color: tokens.ink3),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class ClassicPickRow extends StatefulWidget {
  const ClassicPickRow({
    super.key,
    required this.name,
    this.note = '',
    this.later = '',
    this.selected = false,
    this.disabled = false,
    this.radio = false,
    this.circlePick = false,
    this.lead,
    this.tooltip = '',
    this.minHeight = 46,
    this.showDivider = false,
    required this.onTap,
  });

  final String name;
  final String note;
  final String later;
  final bool selected;
  final bool disabled;
  final bool radio;
  final bool circlePick;
  final Widget? lead;
  final String tooltip;
  final double minHeight;
  final bool showDivider;
  final VoidCallback onTap;

  @override
  State<ClassicPickRow> createState() => _ClassicPickRowState();
}

class _ClassicPickRowState extends State<ClassicPickRow> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final tokens = ClassicTokensScope.of(context);
    final isCircle = widget.radio || widget.circlePick;
    final tick = Container(
      width: 21,
      height: 21,
      decoration: BoxDecoration(
        color: widget.selected ? tokens.coral : const Color(0x00000000),
        borderRadius: BorderRadius.circular(isCircle ? 11 : 7),
        border: widget.selected
            ? null
            : Border.all(
                color: widget.circlePick ? tokens.fieldLine : tokens.fieldLine,
                width: 1.5,
              ),
      ),
      alignment: Alignment.center,
      child: widget.selected
          ? ClassicIcon(
              'check',
              size: 14,
              color: tokens.onCoral,
              strokeWidth: 2.6,
            )
          : null,
    );

    final row = MouseRegion(
      cursor: widget.disabled
          ? SystemMouseCursors.basic
          : SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.disabled ? null : widget.onTap,
        child: Opacity(
          opacity: widget.disabled ? 0.5 : 1.0,
          child: Container(
            constraints: BoxConstraints(minHeight: widget.minHeight),
            padding: const EdgeInsets.symmetric(vertical: 4),
            decoration: widget.showDivider
                ? BoxDecoration(
                    border: Border(top: BorderSide(color: tokens.line)),
                  )
                : null,
            child: Row(
              children: [
                if (widget.lead != null) ...[
                  widget.lead!,
                  const SizedBox(width: 12),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              widget.name,
                              style: tokens.textStyle(
                                size: 13.5,
                                color: _hovered && !widget.disabled
                                    ? tokens.coralInk
                                    : tokens.ink,
                                height: 20 / 13.5,
                              ),
                            ),
                          ),
                          if (widget.later.isNotEmpty) ...[
                            const SizedBox(width: 8),
                            _LaterPill(text: widget.later, compact: false),
                          ],
                        ],
                      ),
                      if (widget.note.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 1),
                          child: Text(
                            widget.note,
                            style: tokens.textStyle(
                              size: 12,
                              color: tokens.ink3,
                              height: 1.45,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                tick,
              ],
            ),
          ),
        ),
      ),
    );

    if (widget.tooltip.isEmpty) return row;
    return Tooltip(message: widget.tooltip, child: row);
  }
}

class ClassicEntryRow extends StatefulWidget {
  const ClassicEntryRow({
    super.key,
    this.iconName = '',
    this.leading,
    required this.label,
    this.note = '',
    this.value = '',
    this.trailingIcon = 'right',
    this.dirty = false,
    this.disabled = false,
    this.tooltip = '',
    this.showDivider = false,
    required this.onTap,
  });

  final String iconName;
  final Widget? leading;
  final String label;
  final String note;
  final String value;
  final String trailingIcon;
  final bool dirty;
  final bool disabled;
  final String tooltip;
  final bool showDivider;
  final VoidCallback onTap;

  @override
  State<ClassicEntryRow> createState() => _ClassicEntryRowState();
}

class _ClassicEntryRowState extends State<ClassicEntryRow> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final tokens = ClassicTokensScope.of(context);
    if (tokens.isFluent && !widget.dirty) {
      final card = ManagerSettingCard(
        compact: true,
        enabled: !widget.disabled,
        leading: widget.leading ?? (widget.iconName.isEmpty ? null :
            ClassicIcon(widget.iconName, size: 18, color: tokens.ink)),
        title: Text(widget.label),
        description: widget.note.isEmpty ? null : Text(widget.note),
        trailing: widget.value.isEmpty ? null : Text(widget.value),
        onPressed: widget.onTap,
      );
      return Padding(padding: const EdgeInsets.only(bottom: 4),
          child: widget.tooltip.isEmpty ? card : Tooltip(message: widget.tooltip, child: card));
    }
    final row = MouseRegion(
      cursor: widget.disabled
          ? SystemMouseCursors.basic
          : SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.disabled ? null : widget.onTap,
        child: Opacity(
          opacity: widget.disabled ? 0.5 : 1.0,
          child: Container(
            constraints: BoxConstraints(
              minHeight: widget.note.isNotEmpty ? 54 : 42,
            ),
            padding: EdgeInsets.symmetric(
              vertical: widget.note.isNotEmpty ? 6 : 2,
            ),
            decoration: widget.showDivider
                ? BoxDecoration(
                    border: Border(top: BorderSide(color: tokens.line)),
                  )
                : null,
            child: Row(
              children: [
                if (widget.leading != null) ...[
                  widget.leading!,
                  const SizedBox(width: 12),
                ] else if (widget.iconName.isNotEmpty) ...[
                  ClassicIcon(widget.iconName, size: 20, color: tokens.ink2),
                  const SizedBox(width: 12),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              widget.label,
                              style: tokens.textStyle(
                                size: 13.5,
                                color: _hovered && !widget.disabled
                                    ? tokens.coralInk
                                    : tokens.ink,
                                height: 20 / 13.5,
                              ),
                            ),
                          ),
                          if (widget.dirty) ...[
                            const SizedBox(width: 7),
                            Container(
                              width: 6,
                              height: 6,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: tokens.coral,
                              ),
                            ),
                          ],
                        ],
                      ),
                      if (widget.note.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 1),
                          child: Text(
                            widget.note,
                            style: tokens.textStyle(
                              size: 12,
                              color: tokens.ink3,
                              height: 1.45,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                if (widget.value.isNotEmpty) ...[
                  const SizedBox(width: 10),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 160),
                    child: Text(
                      widget.value,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: tokens.textStyle(
                        size: 13,
                        color: tokens.ink2,
                        tabular: true,
                      ),
                    ),
                  ),
                ],
                if (widget.trailingIcon.isNotEmpty) ...[
                  const SizedBox(width: 6),
                  ClassicIcon(
                    widget.trailingIcon,
                    size: 17,
                    color: tokens.ink3,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );

    if (widget.tooltip.isEmpty) return row;
    return Tooltip(message: widget.tooltip, child: row);
  }
}

class ClassicQuickGrid extends StatelessWidget {
  const ClassicQuickGrid({
    super.key,
    required this.entries,
    required this.onTap,
  });

  final List<ClassicInstRowEntry> entries;
  final void Function(ClassicInstRowEntry entry) onTap;

  @override
  Widget build(BuildContext context) {
    if (entries.isEmpty) return const SizedBox.shrink();
    return Row(
      children: [
        for (var i = 0; i < entries.length; i++) ...[
          if (i > 0) const SizedBox(width: 8),
          Expanded(
            child: _QuickTileButton(
              entry: entries[i],
              onTap: () => onTap(entries[i]),
            ),
          ),
        ],
      ],
    );
  }
}

class _QuickTileButton extends StatefulWidget {
  const _QuickTileButton({required this.entry, required this.onTap});

  final ClassicInstRowEntry entry;
  final VoidCallback onTap;

  @override
  State<_QuickTileButton> createState() => _QuickTileButtonState();
}

class _QuickTileButtonState extends State<_QuickTileButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final tokens = ClassicTokensScope.of(context);
    final e = widget.entry;
    final tile = MouseRegion(
      cursor: e.disabled ? SystemMouseCursors.basic : SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: e.disabled ? null : widget.onTap,
        child: Container(
          height: 66,
          padding: const EdgeInsets.symmetric(horizontal: 4),
          decoration: BoxDecoration(
            color: _hovered && !e.disabled ? tokens.well2 : tokens.well,
            borderRadius: BorderRadius.circular(13),
            border: tokens.highContrast ? Border.all(color: tokens.line) : null,
          ),
          child: Opacity(
            opacity: e.disabled ? 0.5 : 1.0,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                ClassicIcon(e.icon, size: 21, color: tokens.ink),
                const SizedBox(height: 6),
                Text(
                  e.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: tokens.textStyle(size: 12, height: 16 / 12),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (e.title.isEmpty) return tile;
    return Tooltip(message: e.title, child: tile);
  }
}

class ClassicFoldRow extends StatefulWidget {
  const ClassicFoldRow({
    super.key,
    required this.title,
    this.value = '',
    this.leading,
    this.initiallyOpen = false,
    this.open,
    this.onToggle,
    this.showDivider = false,
    required this.child,
  });

  final String title;
  final String value;
  final Widget? leading;
  final bool initiallyOpen;
  final bool? open;
  final ValueChanged<bool>? onToggle;
  final bool showDivider;
  final Widget child;

  @override
  State<ClassicFoldRow> createState() => _ClassicFoldRowState();
}

class _ClassicFoldRowState extends State<ClassicFoldRow> {
  late bool _open = widget.open ?? widget.initiallyOpen;
  bool _hovered = false;

  bool get _isOpen => widget.open ?? _open;

  @override
  Widget build(BuildContext context) {
    final tokens = ClassicTokensScope.of(context);
    final noAnim = MediaQuery.disableAnimationsOf(context);
    final head = MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          final next = !_isOpen;
          if (widget.open == null) setState(() => _open = next);
          widget.onToggle?.call(next);
        },
        child: Container(
          constraints: const BoxConstraints(minHeight: 42),
          child: Row(
            children: [
              if (widget.leading != null) ...[
                widget.leading!,
                const SizedBox(width: 10),
              ],
              if (widget.title.isNotEmpty)
                Expanded(
                  child: Text(
                    widget.title,
                    style: tokens.textStyle(
                      size: 13.5,
                      color: _hovered ? tokens.coralInk : tokens.ink,
                      height: 20 / 13.5,
                    ),
                  ),
                ),
              if (widget.value.isNotEmpty) ...[
                if (widget.title.isNotEmpty) const SizedBox(width: 8),
                if (widget.title.isEmpty)
                  Expanded(
                    child: Text(
                      widget.value,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.end,
                      style: tokens.textStyle(
                        size: 13,
                        color: tokens.ink2,
                        tabular: true,
                      ),
                    ),
                  )
                else
                  Flexible(
                    child: Text(
                      widget.value,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.end,
                      style: tokens.textStyle(
                        size: 13,
                        color: tokens.ink2,
                        tabular: true,
                      ),
                    ),
                  ),
              ],
              if (widget.title.isEmpty && widget.value.isEmpty) const Spacer(),
              const SizedBox(width: 6),
              AnimatedRotation(
                turns: _isOpen ? 0.5 : 0.0,
                duration: noAnim ? Duration.zero : ClassicTokens.tMicro,
                curve: ClassicTokens.ease,
                child: ClassicIcon('chevron', size: 19, color: tokens.ink3),
              ),
            ],
          ),
        ),
      ),
    );

    final col = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        head,
        if (_isOpen)
          Padding(
            padding: const EdgeInsets.only(top: 2, bottom: 10),
            child: widget.child,
          ),
      ],
    );

    if (!widget.showDivider) return col;
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: tokens.line)),
      ),
      child: col,
    );
  }
}

enum ClassicButtonVariant { primary, secondary, danger, ghost, alarm }

class ClassicButton extends StatefulWidget {
  const ClassicButton({
    super.key,
    required this.label,
    this.iconName = '',
    this.variant = ClassicButtonVariant.secondary,
    this.small = false,
    this.mini = false,
    this.wide = false,
    this.height,
    this.disabled = false,
    this.busy = false,
    this.tooltip = '',
    this.onTap,
  });

  final String label;
  final String iconName;
  final ClassicButtonVariant variant;
  final bool small;
  final bool mini;
  final bool wide;
  final double? height;
  final bool disabled;
  final bool busy;
  final String tooltip;
  final VoidCallback? onTap;

  @override
  State<ClassicButton> createState() => _ClassicButtonState();
}

class _ClassicButtonState extends State<ClassicButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final tokens = ClassicTokensScope.of(context);
    final off = widget.disabled || widget.busy || widget.onTap == null;

    if (tokens.isFluent) {
      final primary = widget.variant == ClassicButtonVariant.primary;
      final destructive = widget.variant == ClassicButtonVariant.danger ||
          widget.variant == ClassicButtonVariant.alarm;
      final action = off ? null : widget.onTap;
      final child = Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (widget.busy) ...[
            const SizedBox.square(dimension: 14, child: win.ProgressRing(strokeWidth: 2)),
            const SizedBox(width: 8),
          ] else if (widget.iconName.isNotEmpty) ...[
            ClassicIcon(widget.iconName, size: 15, color: primary ? tokens.onCoral : tokens.ink),
            const SizedBox(width: 8),
          ],
          Flexible(child: Text(widget.label, maxLines: 1, overflow: TextOverflow.ellipsis,
              style: destructive && !off ? TextStyle(color: tokens.alarm) : null)),
        ],
      );
      final control = primary
          ? win.FilledButton(onPressed: action, child: child)
          : win.Button(onPressed: action, child: child);
      final result = SizedBox(
        height: widget.height ?? (widget.mini ? 28 : 32),
        width: widget.wide ? double.infinity : null,
        child: control,
      );
      return widget.tooltip.isEmpty ? result : Tooltip(message: widget.tooltip, child: result);
    }

    Color bg;
    Color fg;
    switch (widget.variant) {
      case ClassicButtonVariant.primary:
        bg = _hovered && !off ? tokens.coralHover : tokens.coral;
        fg = tokens.onCoral;
      case ClassicButtonVariant.danger:
        bg = _hovered && !off
            ? tokens.alarm.withValues(alpha: 0.9)
            : tokens.alarm;
        fg = tokens.onAlarm;
      case ClassicButtonVariant.alarm:
        bg = _hovered && !off
            ? tokens.alarm.withValues(alpha: 0.24)
            : tokens.alarmTint;
        fg = tokens.alarm;
      case ClassicButtonVariant.ghost:
        bg = _hovered && !off ? tokens.hover : const Color(0x00000000);
        fg = tokens.ink2;
      case ClassicButtonVariant.secondary:
        bg = _hovered && !off ? tokens.well2 : tokens.well;
        fg = tokens.ink;
    }

    final h = widget.height ??
        (widget.mini
            ? 26.0
            : widget.small
            ? 30.0
            : widget.wide
            ? 36.0
            : 34.0);
    final padH = widget.mini
        ? 11.0
        : widget.small
        ? 11.0
        : 14.0;
    final radius = widget.mini ? 8.0 : ClassicTokens.rCtl;

    final btn = MouseRegion(
      cursor: widget.busy
          ? SystemMouseCursors.wait
          : off
          ? SystemMouseCursors.basic
          : SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: off ? null : widget.onTap,
        child: Opacity(
          opacity: (widget.disabled && !widget.busy) ? 0.5 : 1.0,
          child: Container(
            height: h,
            width: widget.wide ? double.infinity : null,
            padding: EdgeInsets.symmetric(horizontal: padH),
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(radius),
              border: tokens.highContrast
                  ? Border.all(color: tokens.line)
                  : null,
            ),
            alignment: Alignment.center,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (widget.busy) ...[
                  _ClassicSpinner(size: 14, color: fg),
                  const SizedBox(width: 7),
                ] else if (widget.iconName.isNotEmpty) ...[
                  ClassicIcon(widget.iconName, size: 16, color: fg),
                  const SizedBox(width: 7),
                ],
                Flexible(
                  child: Text(
                    widget.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: tokens.textStyle(
                      size: widget.mini ? 12 : 13,
                      weight:
                          widget.variant == ClassicButtonVariant.primary ||
                              widget.variant == ClassicButtonVariant.danger
                          ? FontWeight.w600
                          : FontWeight.w400,
                      color: fg,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (widget.tooltip.isEmpty) return btn;
    return Tooltip(message: widget.tooltip, child: btn);
  }
}

class ClassicIconButton extends StatefulWidget {
  const ClassicIconButton({
    super.key,
    required this.iconName,
    this.tooltip = '',
    this.size = 30,
    this.iconSize = 16,
    this.color,
    this.disabled = false,
    required this.onTap,
  });

  final String iconName;
  final String tooltip;
  final double size;
  final double iconSize;
  final Color? color;
  final bool disabled;
  final VoidCallback onTap;

  @override
  State<ClassicIconButton> createState() => _ClassicIconButtonState();
}

class _ClassicIconButtonState extends State<ClassicIconButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final tokens = ClassicTokensScope.of(context);
    if (tokens.isFluent) {
      final icon = switch (widget.iconName) {
        'x' => win.FluentIcons.chrome_close,
        'back' => win.FluentIcons.back,
        'up' => win.FluentIcons.up,
        'down' => win.FluentIcons.down,
        'plus' => win.FluentIcons.add,
        _ => null,
      };
      final control = SizedBox.square(dimension: widget.size, child: win.IconButton(
        onPressed: widget.disabled ? null : widget.onTap,
        icon: icon == null ? ClassicIcon(widget.iconName, size: widget.iconSize,
            color: widget.color ?? tokens.ink2) : Icon(icon, size: 13),
      ));
      return widget.tooltip.isEmpty ? control : Tooltip(message: widget.tooltip, child: control);
    }
    final btn = MouseRegion(
      cursor: widget.disabled
          ? SystemMouseCursors.basic
          : SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.disabled ? null : widget.onTap,
        child: Opacity(
          opacity: widget.disabled ? 0.4 : 1.0,
          child: Container(
            width: widget.size,
            height: widget.size,
            decoration: BoxDecoration(
              color: _hovered && !widget.disabled
                  ? tokens.hover
                  : const Color(0x00000000),
              borderRadius: BorderRadius.circular(ClassicTokens.rCtl),
            ),
            alignment: Alignment.center,
            child: ClassicIcon(
              widget.iconName,
              size: widget.iconSize,
              color: widget.color ??
                  (_hovered && !widget.disabled ? tokens.ink : tokens.ink2),
            ),
          ),
        ),
      ),
    );
    if (widget.tooltip.isEmpty) return btn;
    return Tooltip(message: widget.tooltip, child: btn);
  }
}

class _ClassicSpinner extends StatefulWidget {
  const _ClassicSpinner({required this.size, required this.color});
  final double size;
  final Color color;

  @override
  State<_ClassicSpinner> createState() => _ClassicSpinnerState();
}

class _ClassicSpinnerState extends State<_ClassicSpinner>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..repeat();

  @override
  void dispose() {
    _ctl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) {
      return ClassicIcon('refresh', size: widget.size, color: widget.color);
    }
    return RotationTransition(
      turns: _ctl,
      child: CustomPaint(
        size: Size.square(widget.size),
        painter: _SpinnerPainter(widget.color),
      ),
    );
  }
}

class _SpinnerPainter extends CustomPainter {
  const _SpinnerPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      Offset.zero & size,
      0,
      math.pi * 1.4,
      false,
      p,
    );
  }

  @override
  bool shouldRepaint(_SpinnerPainter oldDelegate) => color != oldDelegate.color;
}

class ClassicInput extends StatefulWidget {
  const ClassicInput({
    super.key,
    required this.controller,
    this.focusNode,
    this.placeholder = '',
    this.mono = false,
    this.obscure = false,
    this.readOnly = false,
    this.disabled = false,
    this.invalid = false,
    this.tabular = false,
    this.textAlign = TextAlign.start,
    this.maxLength,
    this.maxLines = 1,
    this.height = 34,
    this.suffixText = '',
    this.keyboardType,
    this.inputFormatters,
    this.onChanged,
    this.onSubmitted,
  });

  final TextEditingController controller;
  final FocusNode? focusNode;
  final String placeholder;
  final bool mono;
  final bool obscure;
  final bool readOnly;
  final bool disabled;
  final bool invalid;
  final bool tabular;
  final TextAlign textAlign;
  final int? maxLength;
  final int? maxLines;
  final double? height;
  final String suffixText;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;

  @override
  State<ClassicInput> createState() => _ClassicInputState();
}

class _ClassicInputState extends State<ClassicInput> {
  FocusNode? _ownedFocus;
  FocusNode get _focus => widget.focusNode ?? (_ownedFocus ??= FocusNode());
  bool _focused = false;

  @override
  void initState() {
    super.initState();
    _focus.addListener(_onFocus);
  }

  void _onFocus() {
    if (mounted && _focused != _focus.hasFocus) {
      setState(() => _focused = _focus.hasFocus);
    }
  }

  @override
  void didUpdateWidget(ClassicInput oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.focusNode != widget.focusNode) {
      (oldWidget.focusNode ?? _ownedFocus)?.removeListener(_onFocus);
      _focus.addListener(_onFocus);
    }
  }

  @override
  void dispose() {
    (widget.focusNode ?? _ownedFocus)?.removeListener(_onFocus);
    _ownedFocus?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = ClassicTokensScope.of(context);
    if (tokens.isFluent) {
      return SizedBox(
        height: widget.height,
        child: win.TextBox(
          controller: widget.controller, focusNode: _focus,
          enabled: !widget.disabled, readOnly: widget.readOnly,
          obscureText: widget.obscure, textAlign: widget.textAlign,
          placeholder: widget.placeholder, maxLength: widget.maxLength,
          maxLines: widget.maxLines, keyboardType: widget.keyboardType,
          inputFormatters: widget.inputFormatters,
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
          style: tokens.textStyle(size: 14, mono: widget.mono, tabular: widget.tabular),
          suffix: widget.suffixText.isEmpty ? null : Padding(
            padding: const EdgeInsets.only(right: 8), child: Text(widget.suffixText)),
          decoration: widget.invalid ? WidgetStatePropertyAll(BoxDecoration(
            border: Border.all(color: tokens.alarm), borderRadius: BorderRadius.circular(4))) : null,
          onChanged: widget.onChanged, onSubmitted: widget.onSubmitted,
        ),
      );
    }
    final borderColor = widget.invalid
        ? tokens.alarm
        : _focused
        ? tokens.coral
        : tokens.highContrast
        ? tokens.line
        : const Color(0x00000000);
    final borderWidth = widget.invalid || _focused ? 2.0 : 1.0;

    return Opacity(
      opacity: widget.disabled ? 0.45 : 1.0,
      child: Container(
        height: widget.maxLines == 1 ? widget.height : null,
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
        decoration: BoxDecoration(
          color: tokens.well,
          borderRadius: BorderRadius.circular(ClassicTokens.rCtl),
          border: borderColor.a > 0
              ? Border.all(color: borderColor, width: borderWidth)
              : null,
        ),
        alignment: widget.maxLines == 1 ? Alignment.centerLeft : Alignment.topLeft,
        child: Row(
          children: [
            Expanded(
              child: EditableText(
                controller: widget.controller,
                focusNode: _focus,
                style: tokens.textStyle(
                  size: widget.mono ? 12.5 : 13,
                  mono: widget.mono,
                  tabular: widget.tabular,
                  color: tokens.ink,
                ),
                cursorColor: tokens.coral,
                backgroundCursorColor: tokens.well2,
                obscureText: widget.obscure,
                readOnly: widget.readOnly || widget.disabled,
                maxLines: widget.maxLines,
                textAlign: widget.textAlign,
                keyboardType: widget.keyboardType,
                inputFormatters: [
                  if (widget.maxLength != null)
                    LengthLimitingTextInputFormatter(widget.maxLength),
                  ...?widget.inputFormatters,
                ],
                onChanged: widget.onChanged,
                onSubmitted: widget.onSubmitted,
              ),
            ),
            if (widget.suffixText.isNotEmpty) ...[
              const SizedBox(width: 6),
              Text(
                widget.suffixText,
                style: tokens.textStyle(size: 12.5, color: tokens.ink3),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Hint text widget with optional placeholder display when empty.
class ClassicTextBox extends StatelessWidget {
  const ClassicTextBox({
    super.key,
    required this.controller,
    this.focusNode,
    this.placeholder = '',
    this.mono = false,
    this.obscure = false,
    this.readOnly = false,
    this.disabled = false,
    this.invalid = false,
    this.tabular = false,
    this.textAlign = TextAlign.start,
    this.maxLength,
    this.maxLines = 1,
    this.height = 34,
    this.suffixText = '',
    this.keyboardType,
    this.inputFormatters,
    this.onChanged,
    this.onSubmitted,
  });

  final TextEditingController controller;
  final FocusNode? focusNode;
  final String placeholder;
  final bool mono;
  final bool obscure;
  final bool readOnly;
  final bool disabled;
  final bool invalid;
  final bool tabular;
  final TextAlign textAlign;
  final int? maxLength;
  final int? maxLines;
  final double? height;
  final String suffixText;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;

  @override
  Widget build(BuildContext context) {
    final tokens = ClassicTokensScope.of(context);
    return Stack(
      alignment: Alignment.centerLeft,
      children: [
        ClassicInput(
          controller: controller,
          focusNode: focusNode,
          mono: mono,
          obscure: obscure,
          readOnly: readOnly,
          disabled: disabled,
          invalid: invalid,
          tabular: tabular,
          textAlign: textAlign,
          maxLength: maxLength,
          maxLines: maxLines,
          height: height,
          suffixText: suffixText,
          keyboardType: keyboardType,
          inputFormatters: inputFormatters,
          onChanged: onChanged,
          onSubmitted: onSubmitted,
        ),
        if (placeholder.isNotEmpty)
          ValueListenableBuilder<TextEditingValue>(
            valueListenable: controller,
            builder: (_, v, _) {
              if (v.text.isNotEmpty) return const SizedBox.shrink();
              return IgnorePointer(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 11),
                  child: Align(
                    alignment: textAlign == TextAlign.right
                        ? Alignment.centerRight
                        : textAlign == TextAlign.center
                        ? Alignment.center
                        : Alignment.centerLeft,
                    child: Text(
                      placeholder,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: tokens.textStyle(
                        size: mono ? 12.5 : 13,
                        mono: mono,
                        color: tokens.ink3,
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
      ],
    );
  }
}

class ClassicTip extends StatelessWidget {
  const ClassicTip(
    this.text, {
    super.key,
    this.tone = '',
    this.center = false,
    this.top = 10,
  });

  final String text;
  final String tone; // '' | bad | warn | ok | lead
  final bool center;
  final double top;

  @override
  Widget build(BuildContext context) {
    if (text.isEmpty) return const SizedBox.shrink();
    final tokens = ClassicTokensScope.of(context);
    final color = switch (tone) {
      'bad' => tokens.alarm,
      'warn' => tokens.warn,
      'ok' => tokens.ok,
      _ => tokens.ink3,
    };
    return Padding(
      padding: EdgeInsets.only(
        top: tone == 'bad' || tone == 'lead' ? 0 : top,
        bottom: tone == 'bad' || tone == 'lead' ? 8 : 0,
      ),
      child: Text(
        text,
        textAlign: center ? TextAlign.center : TextAlign.start,
        style: tokens.textStyle(size: 12.5, color: color, height: 1.5),
      ),
    );
  }
}

class ClassicNoticeBtn {
  const ClassicNoticeBtn({required this.text, required this.onTap});
  final String text;
  final VoidCallback onTap;
}

class ClassicNoticeSpec {
  const ClassicNoticeSpec({
    this.tone = 'idle',
    required this.title,
    this.text = '',
    this.more = '',
    this.acts = const [],
    this.onClose,
  });

  final String tone; // ok | warn | err | idle
  final String title;
  final String text;
  final String more;
  final List<ClassicNoticeBtn> acts;
  final VoidCallback? onClose;
}

class ClassicNoticeBanner extends StatelessWidget {
  const ClassicNoticeBanner({super.key, required this.spec});
  final ClassicNoticeSpec spec;

  @override
  Widget build(BuildContext context) {
    final tokens = ClassicTokensScope.of(context);
    final l10n = AppLocalizations.of(context);
    final (bg, fg) = switch (spec.tone) {
      'ok' => (tokens.okTint, tokens.ok),
      'warn' => (tokens.warnTint, tokens.warn),
      'err' => (tokens.alarmTint, tokens.alarm),
      _ => (tokens.well, tokens.ink),
    };

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 6),
      padding: const EdgeInsets.fromLTRB(14, 11, 8, 12),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14),
        border: tokens.highContrast ? Border.all(color: tokens.line) : null,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(right: 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    spec.title,
                    style: tokens.textStyle(
                      size: 13.5,
                      color: fg,
                      height: 20 / 13.5,
                    ),
                  ),
                  if (spec.text.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      spec.text,
                      style: tokens.textStyle(size: 12.5, height: 1.5),
                    ),
                  ],
                  if (spec.more.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: ClassicFoldRow(
                        title: l10n.clFeedMore,
                        child: SelectableText(
                          spec.more,
                          style: tokens.textStyle(
                            size: 12,
                            color: tokens.ink2,
                          ),
                        ),
                      ),
                    ),
                  if (spec.acts.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final a in spec.acts)
                          _TileSurfaceButton(label: a.text, onTap: a.onTap),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
          if (spec.onClose != null)
            ClassicIconButton(
              iconName: 'x',
              tooltip: l10n.clPartClose,
              size: 26,
              iconSize: 15,
              onTap: spec.onClose!,
            ),
        ],
      ),
    );
  }
}

class _TileSurfaceButton extends StatefulWidget {
  const _TileSurfaceButton({
    required this.label,
    required this.onTap,
    this.fullWidth = false,
  });

  final String label;
  final VoidCallback onTap;
  final bool fullWidth;

  @override
  State<_TileSurfaceButton> createState() => _TileSurfaceButtonState();
}

class _TileSurfaceButtonState extends State<_TileSurfaceButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final tokens = ClassicTokensScope.of(context);
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: Container(
          height: widget.fullWidth ? 36 : 30,
          width: widget.fullWidth ? double.infinity : null,
          padding: const EdgeInsets.symmetric(horizontal: 11),
          decoration: BoxDecoration(
            color: _hovered ? tokens.well2 : tokens.tile,
            borderRadius: BorderRadius.circular(ClassicTokens.rCtl),
            border: tokens.highContrast ? Border.all(color: tokens.line) : null,
          ),
          alignment: Alignment.center,
          child: Text(
            widget.label,
            style: tokens.textStyle(size: 12.5, color: tokens.ink),
          ),
        ),
      ),
    );
  }
}

/// Inline confirmation banner matching `.ask` + `ASK_MS = 700` double-click guard.
class ClassicQuestion extends StatefulWidget {
  const ClassicQuestion({
    super.key,
    required this.text,
    required this.yesLabel,
    this.bad = false,
    this.disabled = false,
    this.alignLeft = false,
    this.extra,
    required this.onCancel,
    required this.onConfirm,
  });

  final String text;
  final String yesLabel;
  final bool bad;
  final bool disabled;
  final bool alignLeft;
  final Widget? extra;
  final VoidCallback onCancel;
  final VoidCallback onConfirm;

  @override
  State<ClassicQuestion> createState() => _ClassicQuestionState();
}

class _ClassicQuestionState extends State<ClassicQuestion> {
  late int _readyAt;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _armGuard();
  }

  @override
  void didUpdateWidget(ClassicQuestion oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.yesLabel != widget.yesLabel) {
      _armGuard();
    }
  }

  void _armGuard() {
    _readyAt = DateTime.now().millisecondsSinceEpoch + classicAskMs;
    _timer?.cancel();
    _timer = Timer(const Duration(milliseconds: classicAskMs + 10), () {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = ClassicTokensScope.of(context);
    final l10n = AppLocalizations.of(context);
    final now = DateTime.now().millisecondsSinceEpoch;
    final guarded = widget.disabled || now < _readyAt;

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8),
      padding: const EdgeInsets.fromLTRB(14, 13, 14, 14),
      decoration: BoxDecoration(
        color: widget.bad ? tokens.alarmTint : tokens.well,
        borderRadius: BorderRadius.circular(14),
        border: tokens.highContrast ? Border.all(color: tokens.line) : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(widget.text, style: tokens.textStyle(size: 13, height: 1.5)),
          if (widget.extra != null) ...[
            const SizedBox(height: 10),
            widget.extra!,
          ],
          const SizedBox(height: 11),
          Wrap(
            alignment: widget.alignLeft
                ? WrapAlignment.start
                : WrapAlignment.end,
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _TileSurfaceButton(
                label: l10n.clActCancel,
                onTap: widget.onCancel,
              ),
              ClassicButton(
                label: widget.yesLabel,
                height: 30,
                small: true,
                variant: widget.bad
                    ? ClassicButtonVariant.danger
                    : ClassicButtonVariant.primary,
                disabled: widget.disabled,
                onTap: guarded ? () {} : widget.onConfirm,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class ClassicStepsBar extends StatefulWidget {
  const ClassicStepsBar({
    super.key,
    required this.progress,
    this.height = 5,
  });

  final ClassicProgress progress;
  final double height;

  @override
  State<ClassicStepsBar> createState() => _ClassicStepsBarState();
}

class _ClassicStepsBarState extends State<ClassicStepsBar>
    with TickerProviderStateMixin {
  AnimationController? _roam;
  AnimationController? _drain;

  @override
  void initState() {
    super.initState();
    _syncAnims();
  }

  @override
  void didUpdateWidget(ClassicStepsBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.progress.roam != widget.progress.roam ||
        oldWidget.progress.drain != widget.progress.drain) {
      _syncAnims();
    }
  }

  void _syncAnims() {
    if (widget.progress.roam) {
      _roam ??= AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 1200),
      )..repeat();
    } else {
      _roam?.dispose();
      _roam = null;
    }
    if (widget.progress.drain) {
      _drain ??= AnimationController(
        vsync: this,
        duration: const Duration(seconds: 3),
      )..forward();
    } else {
      _drain?.dispose();
      _drain = null;
    }
  }

  @override
  void dispose() {
    _roam?.dispose();
    _drain?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = ClassicTokensScope.of(context);
    final p = widget.progress;
    final noAnim = MediaQuery.disableAnimationsOf(context);
    final n = p.fills.length;

    return Row(
      children: [
        for (var i = 0; i < n; i++) ...[
          if (i > 0) const SizedBox(width: 3),
          Expanded(
            flex: math.max(1, i < p.grows.length ? p.grows[i] : 1),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(3),
              child: SizedBox(
                height: widget.height,
                child: ColoredBox(
                  color: tokens.well2,
                  child: p.roam
                      ? (noAnim
                          ? ColoredBox(color: tokens.coral.withValues(alpha: 0.45))
                          : AnimatedBuilder(
                              animation: _roam!,
                              builder: (_, _) => FractionallySizedBox(
                                widthFactor: 0.38,
                                alignment: Alignment(
                                  -1.6 + 3.2 * _roam!.value,
                                  0,
                                ),
                                child: ColoredBox(color: tokens.coral),
                              ),
                            ))
                      : p.drain
                      ? AnimatedBuilder(
                          animation: _drain!,
                          builder: (_, _) => Align(
                            alignment: Alignment.centerLeft,
                            child: FractionallySizedBox(
                              widthFactor: (1.0 - _drain!.value).clamp(0.0, 1.0),
                              child: ColoredBox(color: tokens.warnDot),
                            ),
                          ),
                        )
                      : Align(
                          alignment: Alignment.centerLeft,
                          child: FractionallySizedBox(
                            widthFactor: p.fills[i].clamp(0.0, 1.0),
                            child: ColoredBox(color: tokens.coral),
                          ),
                        ),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class ClassicMeter extends StatelessWidget {
  const ClassicMeter({super.key, required this.progress});
  final ClassicProgress progress;

  @override
  Widget build(BuildContext context) {
    final tokens = ClassicTokensScope.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        const SizedBox(height: 6),
        ClassicStepsBar(progress: progress),
        const SizedBox(height: 6),
        Row(
          children: [
            Flexible(
              child: Text(
                progress.text,
                style: tokens.textStyle(size: 12.5, tabular: true),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                progress.left,
                textAlign: TextAlign.right,
                style: tokens.textStyle(
                  size: 12.5,
                  color: tokens.ink3,
                  tabular: true,
                ),
              ),
            ),
            if (progress.percent.isNotEmpty) ...[
              const SizedBox(width: 10),
              ConstrainedBox(
                constraints: const BoxConstraints(minWidth: 32),
                child: Text(
                  progress.percent,
                  textAlign: TextAlign.right,
                  style: tokens.textStyle(
                    size: 12.5,
                    color: tokens.ink2,
                    tabular: true,
                  ),
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }
}

class ClassicTaskRow extends StatelessWidget {
  const ClassicTaskRow({super.key, required this.task});
  final ClassicTaskSpec task;

  @override
  Widget build(BuildContext context) {
    final tokens = ClassicTokensScope.of(context);
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  task.title,
                  style: tokens.textStyle(size: 13.5),
                ),
              ),
              if (task.onCancel != null)
                ClassicIconButton(
                  iconName: 'x',
                  tooltip: l10n.clPartCancel,
                  size: 28,
                  iconSize: 15,
                  onTap: task.onCancel!,
                ),
            ],
          ),
          ClassicMeter(progress: task.progress),
        ],
      ),
    );
  }
}

class ClassicGate extends StatefulWidget {
  const ClassicGate({
    super.key,
    required this.svc,
    required this.inst,
    required this.need, // 'on' | 'off'
    required this.text,
  });

  final ClassicPaneServices svc;
  final Json inst;
  final String need;
  final String text;

  static bool isClosed(ClassicPaneServices svc, Json inst, String need) {
    final v = svc.cardLook.viewState(inst, svc.store);
    if (v.kind.isNotEmpty &&
        !_powerTaskKinds.contains(v.kind) &&
        (need == 'off' || ClassicCardLook.holds.contains(v.kind))) {
      return true;
    }
    if (v.held) return true;
    return !(need == 'on'
        ? v.key == 'online'
        : (v.key == 'offline' || v.key == 'error'));
  }

  @override
  State<ClassicGate> createState() => _ClassicGateState();
}

class _ClassicGateState extends State<ClassicGate> {
  String _lastAct = '';
  int _settleUntil = 0;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = ClassicTokensScope.of(context);
    final v = widget.svc.cardLook.viewState(widget.inst, widget.svc.store);
    final task = classicTaskOf(context, widget.svc, widget.inst);

    if (task != null &&
        (widget.need == 'off' || ClassicCardLook.holds.contains(v.kind))) {
      return Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: tokens.well,
          borderRadius: BorderRadius.circular(14),
          border: tokens.highContrast ? Border.all(color: tokens.line) : null,
        ),
        child: ClassicTaskRow(task: task),
      );
    }

    final blocked = ClassicBootGate.bootGate(
      widget.inst,
      check: widget.svc.store.check,
      list: widget.svc.store.list,
    );
    final look = widget.svc.cardLook.look(
      l10n,
      widget.inst,
      v,
      gate: blocked,
      info: widget.svc.store.info,
      list: widget.svc.store.list,
    );

    String say;
    ClassicProgress? prog;
    ClassicButtonSpec btn = look.power;

    if (v.held) {
      say = l10n.clStGrace;
    } else if (v.key == 'stopping') {
      say = l10n.clStStop;
      prog = look.progress?.copyWith(text: l10n.clPartSaving);
      btn = const ClassicButtonSpec(act: '', text: '', off: true);
    } else if (v.key == 'starting') {
      if (widget.need == 'on') {
        say = l10n.clPartWait;
        prog = look.progress;
        btn = const ClassicButtonSpec(act: '', text: '', off: true);
      } else {
        say = widget.text;
        if (btn.act == 'stop') {
          btn = ClassicButtonSpec(
            act: btn.act,
            text: l10n.clActCancelBoot,
            icon: btn.icon,
            go: btn.go,
            off: btn.off,
            why: btn.why,
          );
        }
      }
    } else {
      say = widget.text;
    }

    if (_lastAct.isNotEmpty && _lastAct != btn.act) {
      _settleUntil = DateTime.now().millisecondsSinceEpoch + classicSettleMs;
    }
    _lastAct = btn.act;

    if (tokens.isFluent && prog == null) {
      return win.InfoBar(
        title: Text(say),
        isLong: MediaQuery.sizeOf(context).width < 760,
        action: btn.text.isEmpty ? null : win.Button(
          onPressed: btn.off ? null : () {
            if (DateTime.now().millisecondsSinceEpoch < _settleUntil) return;
            widget.svc.actions.executeCardAction(context, widget.inst['index'] as int, btn.act);
          },
          child: Text(btn.text),
        ),
      );
    }
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: tokens.well,
        borderRadius: BorderRadius.circular(14),
        border: tokens.highContrast ? Border.all(color: tokens.line) : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            say,
            textAlign: TextAlign.center,
            style: tokens.textStyle(size: 13.5),
          ),
          if (prog != null) ...[
            const SizedBox(height: 4),
            ClassicMeter(progress: prog),
          ],
          if (btn.text.isNotEmpty) ...[
            const SizedBox(height: 11),
            if (btn.go)
              ClassicButton(
                label: btn.text,
                variant: ClassicButtonVariant.primary,
                wide: true,
                disabled: btn.off,
                tooltip: btn.why,
                onTap: () {
                  if (DateTime.now().millisecondsSinceEpoch < _settleUntil) {
                    return;
                  }
                  widget.svc.actions.executeCardAction(
                    context,
                    widget.inst['index'] as int,
                    btn.act,
                  );
                },
              )
            else
              _TileSurfaceButton(
                label: btn.text,
                fullWidth: true,
                onTap: () {
                  if (btn.off ||
                      DateTime.now().millisecondsSinceEpoch < _settleUntil) {
                    return;
                  }
                  widget.svc.actions.executeCardAction(
                    context,
                    widget.inst['index'] as int,
                    btn.act,
                  );
                },
              ),
          ],
        ],
      ),
    );
  }
}

class ClassicSaveBar extends StatelessWidget {
  const ClassicSaveBar({
    super.key,
    required this.svc,
    required this.inst,
  });

  final ClassicPaneServices svc;
  final Json inst;

  @override
  Widget build(BuildContext context) {
    final i = inst['index'] as int;
    final changed = svc.edits.changed(inst);
    if (changed.isEmpty) return const SizedBox.shrink();

    final l10n = AppLocalizations.of(context);
    final tokens = ClassicTokensScope.of(context);
    final saving = svc.edits.isSaving(i);

    Future<void> onSave() async {
      if (saving) return;
      if (svc.edits.displayBad(inst)) {
        svc.toasts.show(l10n, k: 'warn', title: l10n.clSetBadDimensions);
        return;
      }
      if (svc.edits.limitBad(inst)) {
        svc.pane.openPane(
          ClassicPaneLocation(kind: 'inst', id: i, page: 'disk', field: 'limit'),
        );
        return;
      }
      final held = ClassicEditsStore.limitWaits(inst) &&
          changed.contains('data_limit');
      if (held && svc.edits.patchOf(inst).isEmpty) {
        svc.pane.openPane(
          ClassicPaneLocation(kind: 'inst', id: i, page: 'disk', field: 'limit'),
        );
        svc.toasts.show(
          l10n,
          k: 'warn',
          title: '${l10n.clDiskSize}${ClassicFormat.colon(l10n)}${l10n.clDiskOff}',
        );
        return;
      }
      try {
        final r = await svc.edits.save(inst);
        if (r != null && context.mounted) {
          final warnings = [
            if (r['warnings'] is List)
              ...(r['warnings'] as List).whereType<String>(),
            if (held)
              '${l10n.clDiskSize}${ClassicFormat.colon(l10n)}${l10n.clDiskOff}',
          ];
          svc.toasts.show(
            l10n,
            k: held ? 'warn' : 'ok',
            title: r['applies_next_boot'] == true
                ? l10n.clSaveNext
                : l10n.clSaveOk,
            text: warnings.join('\n'),
          );
        }
      } catch (e) {
        if (context.mounted) svc.toasts.toastError(l10n, e);
      }
    }

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 14, 14),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: tokens.line)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              l10n.clSaveChanged(changed.length),
              style: tokens.textStyle(size: 12.5, color: tokens.ink2),
            ),
          ),
          ClassicButton(
            label: l10n.clActDiscard,
            disabled: saving,
            onTap: () => svc.edits.discard(i),
          ),
          const SizedBox(width: 8),
          ClassicButton(
            label: l10n.clActSave,
            variant: ClassicButtonVariant.primary,
            busy: saving,
            onTap: () => unawaited(onSave()),
          ),
        ],
      ),
    );
  }
}

class ClassicAppIcon extends StatefulWidget {
  const ClassicAppIcon({
    super.key,
    required this.apps,
    required this.app,
    this.size = 30,
  });

  final ClassicAppsStore apps;
  final Json app;
  final double size;

  @override
  State<ClassicAppIcon> createState() => _ClassicAppIconState();
}

class _ClassicAppIconState extends State<ClassicAppIcon> {
  Uint8List? _bytes;
  String _lastHash = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(ClassicAppIcon oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (val(widget.app['icon']) != _lastHash) {
      _load();
    }
  }

  void _load() {
    final hash = val(widget.app['icon']);
    _lastHash = hash;
    _bytes = null;
    if (hash.isEmpty) return;
    unawaited(
      widget.apps.getIconBytes(hash).then((bytes) {
        if (mounted && val(widget.app['icon']) == hash && bytes != null) {
          setState(() => _bytes = bytes);
        }
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = ClassicTokensScope.of(context);
    final bytes = _bytes;
    return ClipRRect(
      borderRadius: BorderRadius.circular(widget.size * 0.28),
      child: Container(
        width: widget.size,
        height: widget.size,
        color: bytes == null ? tokens.well2 : const Color(0x00000000),
        alignment: Alignment.center,
        child: bytes != null
            ? Image.memory(
                bytes,
                width: widget.size,
                height: widget.size,
                fit: BoxFit.cover,
                gaplessPlayback: true,
              )
            : Text(
                ClassicAppsStore.letterFor(widget.app),
                style: tokens.textStyle(
                  size: widget.size * 0.45,
                  weight: FontWeight.w600,
                  color: tokens.ink2,
                ),
              ),
      ),
    );
  }
}

class ClassicStorageField extends StatelessWidget {
  const ClassicStorageField({
    super.key,
    required this.controller,
    required this.onChanged,
  });

  final TextEditingController controller;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final tokens = ClassicTokensScope.of(context);
    final l10n = AppLocalizations.of(context);
    return ClassicSection(
      children: [
        Text(
          l10n.clStorageName,
          style: tokens.textStyle(size: 12, color: tokens.ink3),
        ),
        const SizedBox(height: 8),
        ClassicTextBox(
          controller: controller,
          placeholder: l10n.clStoragePlaceholder,
          onChanged: onChanged,
        ),
        ClassicTip(l10n.clStorageTip),
        ClassicTip(l10n.clStorageKeys),
      ],
    );
  }
}

class ClassicDisplayDimensions extends StatelessWidget {
  const ClassicDisplayDimensions({
    super.key,
    required this.widthController,
    required this.heightController,
    required this.bad,
    required this.onWidthChanged,
    required this.onHeightChanged,
  });

  final TextEditingController widthController;
  final TextEditingController heightController;
  final bool bad;
  final ValueChanged<String> onWidthChanged;
  final ValueChanged<String> onHeightChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = ClassicTokensScope.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        ClassicLine(
          name: l10n.clSetDimensions,
          showDivider: true,
          control: SizedBox(
            width: 188,
            child: Row(
              children: [
                Expanded(
                  child: ClassicTextBox(
                    controller: widthController,
                    tabular: true,
                    invalid: bad,
                    textAlign: TextAlign.center,
                    keyboardType: TextInputType.number,
                    onChanged: onWidthChanged,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: Text('×', style: tokens.textStyle(color: tokens.ink2)),
                ),
                Expanded(
                  child: ClassicTextBox(
                    controller: heightController,
                    tabular: true,
                    invalid: bad,
                    textAlign: TextAlign.center,
                    keyboardType: TextInputType.number,
                    onChanged: onHeightChanged,
                  ),
                ),
              ],
            ),
          ),
        ),
        if (bad) ClassicTip(l10n.clSetBadDimensions, tone: 'bad'),
      ],
    );
  }
}

class ClassicLinkText extends StatefulWidget {
  const ClassicLinkText({
    super.key,
    required this.text,
    required this.onTap,
    this.trailingIcon = '',
  });

  final String text;
  final VoidCallback onTap;
  final String trailingIcon;

  @override
  State<ClassicLinkText> createState() => _ClassicLinkTextState();
}

class _ClassicLinkTextState extends State<ClassicLinkText> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final tokens = ClassicTokensScope.of(context);
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              widget.text,
              style: tokens.textStyle(
                size: 12.5,
                color: tokens.coralInk,
              ).copyWith(
                decoration: _hovered ? TextDecoration.underline : null,
                decorationColor: tokens.coralInk,
              ),
            ),
            if (widget.trailingIcon.isNotEmpty) ...[
              const SizedBox(width: 4),
              ClassicIcon(widget.trailingIcon, size: 14, color: tokens.coralInk),
            ],
          ],
        ),
      ),
    );
  }
}

/// Modal dialog scaffold matching `.dlg` + bottom-left toast overlay (`ui.js`).
class ClassicDialogScaffold extends StatefulWidget {
  const ClassicDialogScaffold({
    super.key,
    required this.svc,
    required this.title,
    this.subtitle = '',
    this.lead,
    this.tools,
    this.maxWidth = 520,
    this.maxHeight,
    this.busy = false,
    this.beforeClose,
    required this.body,
    this.leftAction,
    this.okAction,
    this.showCancel = true,
  });

  final ClassicPaneServices svc;
  final String title;
  final String subtitle;
  final Widget? lead;
  final Widget? tools;
  final double maxWidth;
  final double? maxHeight;
  final bool busy;
  final Future<bool> Function()? beforeClose;
  final Widget body;
  final Widget? leftAction;
  final Widget? okAction;
  final bool showCancel;

  @override
  State<ClassicDialogScaffold> createState() => _ClassicDialogScaffoldState();
}

class _ClassicDialogScaffoldState extends State<ClassicDialogScaffold> {
  bool _closing = false;
  bool _enteredDialog = false;

  @override
  void initState() {
    super.initState();
    final toasts = widget.svc.toasts;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _enteredDialog = true;
      toasts.enterDialog();
    });
  }

  @override
  void dispose() {
    if (_enteredDialog) {
      _enteredDialog = false;
      final toasts = widget.svc.toasts;
      if (SchedulerBinding.instance.schedulerPhase ==
          SchedulerPhase.persistentCallbacks) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          toasts.leaveDialog();
        });
      } else {
        toasts.leaveDialog();
      }
    }
    super.dispose();
  }

  Future<void> _requestClose() async {
    if (widget.busy || _closing) return;
    if (widget.beforeClose != null) {
      _closing = true;
      try {
        final allow = await widget.beforeClose!();
        if (!allow || !mounted) return;
      } finally {
        _closing = false;
      }
    }
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = ClassicTokensScope.of(context);
    final l10n = AppLocalizations.of(context);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) unawaited(_requestClose());
      },
      child: CallbackShortcuts(
        bindings: {
          const SingleActivator(LogicalKeyboardKey.escape): () =>
              unawaited(_requestClose()),
        },
        child: Stack(
          children: [
            Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: widget.maxWidth,
                  maxHeight:
                      widget.maxHeight ??
                      MediaQuery.sizeOf(context).height - 32,
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Container(
                    decoration: BoxDecoration(
                      color: tokens.panel,
                      borderRadius: BorderRadius.circular(tokens.isFluent ? 8 : ClassicTokens.rPanel),
                      border: tokens.highContrast
                          ? Border.all(color: tokens.line)
                          : tokens.darkInnerBorder3 != null
                          ? Border.all(color: tokens.darkInnerBorder3!)
                          : null,
                      boxShadow: tokens.shadow3,
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(tokens.isFluent ? 8 : ClassicTokens.rPanel),
                      // Only editable fields and explicit SelectableText opt in.
                      child: SelectionContainer.disabled(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Padding(
                              padding: const EdgeInsets.fromLTRB(22, 16, 14, 12),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  if (widget.lead != null) ...[
                                    widget.lead!,
                                    const SizedBox(width: 12),
                                  ],
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          widget.title,
                                          style: tokens.textStyle(
                                            size: tokens.isFluent ? 20 : 16,
                                            weight: FontWeight.w600,
                                          ),
                                        ),
                                        if (widget.subtitle.isNotEmpty) ...[
                                          const SizedBox(height: 3),
                                          Text(
                                            widget.subtitle,
                                            style: tokens.textStyle(
                                              size: 12.5,
                                              color: tokens.ink2,
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                  ?widget.tools,
                                  ClassicIconButton(
                                    iconName: 'x',
                                    tooltip: l10n.close,
                                    disabled: widget.busy,
                                    onTap: () => unawaited(_requestClose()),
                                  ),
                                ],
                              ),
                            ),
                            Flexible(
                              child: Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  22,
                                  0,
                                  22,
                                  18,
                                ),
                                child: widget.body,
                              ),
                            ),
                            if (widget.leftAction != null ||
                                widget.okAction != null ||
                                widget.showCancel)
                              Container(
                                padding: const EdgeInsets.fromLTRB(
                                  22,
                                  12,
                                  22,
                                  16,
                                ),
                                decoration: BoxDecoration(
                                  color: tokens.isFluent ? tokens.well : null,
                                  border: Border(
                                    top: BorderSide(color: tokens.line),
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    if (widget.leftAction != null) ...[
                                      Expanded(child: widget.leftAction!),
                                      const SizedBox(width: 12),
                                    ] else
                                      const Spacer(),
                                    if (widget.showCancel) ...[
                                      ClassicButton(
                                        label: l10n.clActCancel,
                                        variant: ClassicButtonVariant.ghost,
                                        disabled: widget.busy,
                                        onTap: () => unawaited(_requestClose()),
                                      ),
                                      if (widget.okAction != null)
                                        const SizedBox(width: 8),
                                    ],
                                    ?widget.okAction,
                                  ],
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              left: 18,
              bottom: 18,
              child: ListenableBuilder(
                listenable: widget.svc.toasts,
                builder: (_, _) {
                  final items = widget.svc.toasts.toasts;
                  if (items.isEmpty) return const SizedBox.shrink();
                  return ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: math.min(
                        380,
                        MediaQuery.sizeOf(context).width - 32,
                      ),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (var i = 0; i < items.length; i++) ...[
                          if (i > 0) const SizedBox(height: 10),
                          _DialogToastCard(
                            entry: items[i],
                            onDismiss: () =>
                                widget.svc.toasts.dismiss(items[i].id),
                          ),
                        ],
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DialogToastCard extends StatelessWidget {
  const _DialogToastCard({required this.entry, required this.onDismiss});
  final ClassicToastEntry entry;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final tokens = ClassicTokensScope.of(context);
    final l10n = AppLocalizations.of(context);
    final iconName = switch (entry.k) {
      'ok' => 'ok',
      'bad' => 'bad',
      'warn' => 'alert',
      _ => entry.icon.isNotEmpty ? entry.icon : 'info',
    };
    final iconColor = switch (entry.k) {
      'ok' => tokens.okDot,
      'bad' => tokens.alarm,
      'warn' => tokens.warnDot,
      _ => tokens.ink2,
    };

    return Container(
      padding: const EdgeInsets.fromLTRB(15, 12, 8, 13),
      decoration: BoxDecoration(
        color: tokens.panel,
        borderRadius: BorderRadius.circular(16),
        border: tokens.highContrast ? Border.all(color: tokens.line) : null,
        boxShadow: tokens.shadow3,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: ClassicIcon(iconName, size: 19, color: iconColor),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  entry.title,
                  style: tokens.textStyle(
                    size: 13.5,
                    weight: FontWeight.w600,
                  ),
                ),
                if (entry.text.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    entry.text,
                    style: tokens.textStyle(size: 12.5, color: tokens.ink2),
                  ),
                ],
              ],
            ),
          ),
          ClassicIconButton(
            iconName: 'x',
            tooltip: l10n.clUiDismiss,
            size: 26,
            iconSize: 14,
            onTap: onDismiss,
          ),
        ],
      ),
    );
  }
}

/// Shows a Classic-styled modal dialog wrapped in [ClassicTokensScope].
Future<T?> showClassicDialog<T>({
  required BuildContext context,
  required ClassicTokens tokens,
  bool barrierDismissible = false,
  required WidgetBuilder builder,
}) {
  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: barrierDismissible,
    barrierLabel: Localizations.of<FluentLocalizations>(
          context,
          FluentLocalizations,
        )?.modalBarrierDismissLabel ??
        Localizations.of<AppLocalizations>(
          context,
          AppLocalizations,
        )?.close ??
        'Dismiss',
    barrierColor: tokens.scrim,
    transitionDuration: MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 160),
    pageBuilder: (ctx, _, _) => ClassicTokensScope(
      tokens: tokens,
      child: builder(ctx),
    ),
  );
}

Future<bool> showClassicConfirmDialog({
  required BuildContext context,
  required ClassicPaneServices svc,
  required String message,
  required String confirmLabel,
  bool bad = false,
}) async {
  final tokens = ClassicTokensScope.of(context);
  final result = await showClassicDialog<bool>(
    context: context,
    tokens: tokens,
    builder: (ctx) => ClassicDialogScaffold(
      svc: svc,
      title: confirmLabel,
      maxWidth: 420,
      body: Text(
        message,
        style: tokens.textStyle(size: 13.5, color: tokens.ink2, height: 1.5),
      ),
      okAction: ClassicButton(
        label: confirmLabel,
        variant: bad
            ? ClassicButtonVariant.danger
            : ClassicButtonVariant.primary,
        onTap: () => Navigator.of(ctx).pop(true),
      ),
    ),
  );
  return result == true;
}

class ClassicFormError extends StatelessWidget {
  const ClassicFormError({super.key, this.error});
  final Object? error;

  @override
  Widget build(BuildContext context) {
    if (error == null) return const SizedBox.shrink();
    final tokens = ClassicTokensScope.of(context);
    final l10n = AppLocalizations.of(context);
    final err = error!;
    final msg = err is Problem
        ? ClassicToastController.formatError(l10n, err)
        : err.toString();
    final rawAdvice = err is Problem
        ? val(err.details['advice'], val(err.details['hint']))
        : '';
    final advice =
        rawAdvice.isNotEmpty && !msg.contains(rawAdvice) ? rawAdvice : '';
    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: tokens.alarmTint,
        borderRadius: BorderRadius.circular(ClassicTokens.rCtl),
        border: tokens.highContrast ? Border.all(color: tokens.alarm) : null,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: ClassicIcon('alert', size: 16, color: tokens.alarm),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  msg,
                  style: tokens.textStyle(size: 13, color: tokens.alarm),
                ),
                if (advice.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    advice,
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

/// Standard `.pane` interior scaffold (`head` + scrollable `body` + `foot`)
/// with scroll preservation and `show(field)` jump support (`pane.js`).
class ClassicPaneScaffold extends StatefulWidget {
  const ClassicPaneScaffold({
    super.key,
    required this.svc,
    this.title = '',
    this.customHead,
    this.backLabel = '',
    this.onBack,
    this.foot,
    this.fieldKeys = const {},
    this.onFieldFocus,
    this.onEscape,
    this.scrollController,
    required this.body,
  });

  final ClassicPaneServices svc;
  final String title;
  final Widget? customHead;
  final String backLabel;
  final VoidCallback? onBack;
  final Widget? foot;
  final Map<String, GlobalKey> fieldKeys;
  final void Function(String field)? onFieldFocus;
  final bool Function()? onEscape;
  final ScrollController? scrollController;
  final Widget body;

  @override
  State<ClassicPaneScaffold> createState() => _ClassicPaneScaffoldState();
}

class _ClassicPaneScaffoldState extends State<ClassicPaneScaffold> {
  late final ScrollController _scrollCtrl;
  bool _ownsScroll = false;
  int _lastFieldSeq = -1;
  final _more = ValueNotifier(false);

  void _trackScroll(ScrollMetrics metrics) {
    _more.value = metrics.extentAfter > 6;
  }

  String _scrollKey = '';

  @override
  void initState() {
    super.initState();
    if (widget.scrollController != null) {
      _scrollCtrl = widget.scrollController!;
    } else {
      _scrollCtrl = ScrollController();
      _ownsScroll = true;
    }
    _scrollKey = widget.svc.pane.at?.pageKey ?? '';
    _lastFieldSeq = widget.svc.pane.fieldSeq;
    _bindEscape();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final saved = _scrollKey.isNotEmpty
          ? widget.svc.pane.savedScrollFor(_scrollKey)
          : 0.0;
      if (saved > 0 && _scrollCtrl.hasClients) {
        final max = _scrollCtrl.position.maxScrollExtent;
        _scrollCtrl.jumpTo(saved.clamp(0.0, max));
      }
      _maybeFocusField(force: true);
    });
  }

  @override
  void didUpdateWidget(covariant ClassicPaneScaffold oldWidget) {
    super.didUpdateWidget(oldWidget);
    final nextKey = widget.svc.pane.at?.pageKey ?? '';
    if (nextKey != _scrollKey) {
      if (_scrollKey.isNotEmpty && _scrollCtrl.hasClients) {
        widget.svc.pane.saveScroll(_scrollKey, _scrollCtrl.offset);
      }
      _scrollKey = nextKey;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || !_scrollCtrl.hasClients) return;
        final saved = _scrollKey.isNotEmpty
            ? widget.svc.pane.savedScrollFor(_scrollKey)
            : 0.0;
        final max = _scrollCtrl.position.maxScrollExtent;
        _scrollCtrl.jumpTo(saved.clamp(0.0, max));
      });
    }
    _bindEscape();
    _maybeFocusField();
  }

  void _bindEscape() {
    widget.svc.pane.activeViewEscape = widget.onEscape;
  }

  void _maybeFocusField({bool force = false}) {
    final pane = widget.svc.pane;
    final seq = pane.fieldSeq;
    final field = pane.at?.field;
    if (!force && seq == _lastFieldSeq) return;
    _lastFieldSeq = seq;
    if (field == null) return;
    final keyStr = field.toString();
    if (keyStr.isEmpty) return;
    widget.onFieldFocus?.call(keyStr);
    final targetKey = widget.fieldKeys[keyStr];
    if (targetKey == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final ctx = targetKey.currentContext;
      if (ctx != null) {
        Scrollable.ensureVisible(
          ctx,
          alignment: 0.2,
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : const Duration(milliseconds: 180),
        );
      }
    });
  }

  @override
  void dispose() {
    _more.dispose();
    if (widget.svc.pane.activeViewEscape == widget.onEscape) {
      widget.svc.pane.activeViewEscape = null;
    }
    if (_ownsScroll) {
      _scrollCtrl.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = ClassicTokensScope.of(context);
    final l10n = AppLocalizations.of(context);
    final at = widget.svc.pane.at;
    final canBack = widget.onBack != null || (at != null && at.page.isNotEmpty);

    final direction = widget.svc.pane.slideDirection;
    Widget body = NotificationListener<ScrollMetricsNotification>(
      onNotification: (n) {
        if (n.depth == 0) _trackScroll(n.metrics);
        return false;
      },
      child: NotificationListener<ScrollNotification>(
        onNotification: (n) {
          if (n.depth == 0) {
            _trackScroll(n.metrics);
            final pane = widget.svc.pane;
            if (_scrollKey == pane.at?.pageKey) {
              pane.saveScroll(_scrollKey, n.metrics.pixels);
            }
          }
          return false;
        },
        child: ValueListenableBuilder<bool>(
          valueListenable: _more,
          builder: (context, more, child) => ShaderMask(
            blendMode: BlendMode.dstIn,
            shaderCallback: (rect) => LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [const Color(0xffffffff), Color(more ? 0x00ffffff : 0xffffffff)],
              stops: [1 - 28 / math.max(28.0, rect.height), 1],
            ).createShader(rect),
            child: child,
          ),
          child: SingleChildScrollView(
            controller: _scrollCtrl,
            padding: const EdgeInsets.fromLTRB(20, 6, 20, 22),
            child: widget.body,
          ),
        ),
      ),
    );
    if (direction != 0 && !MediaQuery.disableAnimationsOf(context)) {
      body = TweenAnimationBuilder<double>(
        duration: ClassicTokens.tPane,
        curve: ClassicTokens.ease,
        tween: Tween(begin: 0.0, end: 1.0),
        builder: (context, t, child) => Opacity(
          opacity: t,
          child: Transform.translate(
            offset: Offset(direction * 26 * (1 - t), 0),
            child: child,
          ),
        ),
        child: body,
      );
    }

    final fitContent = tokens.isFluent && at?.page == 'keymap.macro';
    return Column(
      mainAxisSize: fitContent ? MainAxisSize.min : MainAxisSize.max,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.customHead != null)
          widget.customHead!
        else
          Container(
            constraints: const BoxConstraints(minHeight: 52),
            padding: EdgeInsets.fromLTRB(canBack ? 10 : 20, 10, 10, 2),
            child: Row(
              children: [
                if (canBack)
                  Padding(
                    padding: const EdgeInsets.only(right: 4),
                    child: ClassicIconButton(
                      iconName: 'back',
                      tooltip: widget.backLabel.isNotEmpty
                          ? widget.backLabel
                          : l10n.clActBack,
                      size: 34,
                      iconSize: 18,
                      onTap: widget.onBack ?? widget.svc.pane.back,
                    ),
                  ),
                Expanded(
                  child: Text(
                    widget.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: tokens.textStyle(
                      size: tokens.isFluent ? 20 : 17,
                      height: 2,
                      weight: FontWeight.w600,
                      color: tokens.ink,
                    ),
                  ),
                ),
                ClassicIconButton(
                  iconName: 'x',
                  tooltip: l10n.close,
                  size: 34,
                  iconSize: 18,
                  onTap: widget.svc.pane.closePane,
                ),
              ],
            ),
          ),
        if (fitContent) Flexible(child: body) else Expanded(child: body),
        if (widget.foot != null)
          Container(
            padding: const EdgeInsets.fromLTRB(20, 12, 14, 14),
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: tokens.line)),
            ),
            child: widget.foot,
          ),
      ],
    );
  }
}
