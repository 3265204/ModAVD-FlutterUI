import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:file_selector/file_selector.dart';
import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter/services.dart';

import '../../../backend.dart';
import '../../../brand.dart';
import '../../../domain/values.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../model.dart';
import '../state/classic_apps_store.dart';
import '../state/classic_batch.dart';
import '../state/classic_boot_gate.dart';
import '../state/classic_card_look.dart';
import '../state/classic_desk.dart';
import '../state/classic_draft.dart';
import '../state/classic_edits.dart';
import '../state/classic_engine_caps.dart';
import '../state/classic_format.dart';
import '../state/classic_grid.dart';
import '../state/classic_multi_state.dart';
import '../state/classic_notices.dart';
import '../state/classic_pane_controller.dart';
import '../state/classic_problems.dart';
import '../state/classic_receipts.dart';
import '../state/classic_store.dart';
import '../state/classic_toast_controller.dart';
import '../state/classic_tokens.dart';
import '../state/classic_zoom_controller.dart';
import 'classic_arrange_controller.dart';
import 'classic_context_menu.dart';
import 'classic_desk_view.dart';
import 'classic_head_bar.dart';
import 'classic_multi_dock.dart';
import 'classic_status_line.dart';
import 'classic_toasts.dart';
import 'classic_top_bar.dart';

typedef ClassicConnectBuilder = Widget Function(BuildContext context);
typedef ClassicPaneBuilder = Widget Function(
  BuildContext context,
  ClassicPaneLocation location,
  ClassicShellHost host,
);
typedef ClassicLiveStageBuilder = Widget Function(
  BuildContext context,
  Json inst,
  ClassicTile tile,
  ClassicShellHost host,
);
typedef ClassicDeleteDialogHandler = Future<void> Function(
  BuildContext context,
  int index,
  ClassicShellHost host,
);
typedef ClassicStorageDialogHandler = Future<void> Function(
  BuildContext context,
  int index,
  String action,
  ClassicShellHost host,
);
typedef ClassicCanShowPage = bool Function(
  ClassicPaneLocation where,
  ClassicShellHost host,
);
typedef ClassicImportArchiveHandler = Future<void> Function(
  BuildContext context,
  ClassicShellHost host,
);

/// Public controller/host facade exposed to M3 `panes/` and `live/` builders
/// and M4 `classic_layout.dart`.
class ClassicShellHost {
  ClassicShellHost({
    required this.manager,
    required this.store,
    required this.desk,
    required this.edits,
    required this.cardLook,
    required this.notices,
    required this.batch,
    required this.appsStore,
    required this.draft,
    required this.multi,
    required this.pane,
    required this.toasts,
    required this.zoom,
    required this.arrange,
    required this.menu,
    required this.statusLine,
    required Future<void> Function(int index, {bool bare, String? launch, bool game})
        startFn,
    required Future<void> Function(int index, {bool force}) stopFn,
    required Future<void> Function(int index) stopSoonFn,
    required Future<void> Function(int index) resumeCreateFn,
    required Future<void> Function(int index) cancelCreateFn,
    required Future<void> Function(String jobId) cancelJobFn,
    required Future<void> Function(int index) removeFn,
    required Future<void> Function(int index) resumeStorageDeleteFn,
    required Future<void> Function(int index) forgetStorageFn,
    required Future<void> Function(int index, String title, {String? storageDir})
        cloneFn,
    required Future<void> Function(int index, bool yes) diskReclaimFn,
    required Future<void> Function(int index, String path) exportInstanceFn,
    required Future<void> Function(String path, {String? title}) importInstanceFn,
    required Future<void> Function(String what, {int? index, String? job})
        openFolderFn,
    required Future<void> Function([int? index]) exportLogsFn,
    required Future<void> Function() openHomepageFn,
    required Future<void> Function() arrangeWindowsFn,
    required Future<void> Function(int index) showWindowFn,
    required Future<void> Function(int index) switchWindowFn,
    required Future<void> Function(int index) saveShotFn,
    required Future<void> Function(int index, String pkg) openAppFn,
    required Future<void> Function(int index) pickApkAndInstallFn,
    required Future<void> Function(String text) copyTextFn,
    required void Function(Json inst) openBootGateFn,
    required void Function([String target]) openComponentsFn,
    required void Function({String? engine, bool playStore, bool pick})
        openComponentFetchFn,
    required void Function([String? frameId]) openFrameFetchFn,
    required void Function() openFeedbackFn,
    required void Function([String? jobId, int? instIndex]) openActivityFn,
    required void Function([String target]) openManagerSettingsFn,
    required Future<void> Function(String preference) setThemePreferenceFn,
    required Future<void> Function(String color) setThemeColorFn,
    required void Function(ModAvdThemeStyle style) setThemeStyleFn,
    required Future<void> Function(String localePref) setLanguageFn,
    required Future<void> Function(String url) openExternalUrlFn,
    required String? Function() openingPackageFn,
  })  : _startFn = startFn,
        _stopFn = stopFn,
        _stopSoonFn = stopSoonFn,
        _resumeCreateFn = resumeCreateFn,
        _cancelCreateFn = cancelCreateFn,
        _cancelJobFn = cancelJobFn,
        _removeFn = removeFn,
        _resumeStorageDeleteFn = resumeStorageDeleteFn,
        _forgetStorageFn = forgetStorageFn,
        _cloneFn = cloneFn,
        _diskReclaimFn = diskReclaimFn,
        _exportInstanceFn = exportInstanceFn,
        _importInstanceFn = importInstanceFn,
        _openFolderFn = openFolderFn,
        _exportLogsFn = exportLogsFn,
        _openHomepageFn = openHomepageFn,
        _arrangeWindowsFn = arrangeWindowsFn,
        _showWindowFn = showWindowFn,
        _switchWindowFn = switchWindowFn,
        _saveShotFn = saveShotFn,
        _openAppFn = openAppFn,
        _pickApkAndInstallFn = pickApkAndInstallFn,
        _copyTextFn = copyTextFn,
        _openBootGateFn = openBootGateFn,
        _openComponentsFn = openComponentsFn,
        _openComponentFetchFn = openComponentFetchFn,
        _openFrameFetchFn = openFrameFetchFn,
        _openFeedbackFn = openFeedbackFn,
        _openActivityFn = openActivityFn,
        _openManagerSettingsFn = openManagerSettingsFn,
        _setThemePreferenceFn = setThemePreferenceFn,
        _setThemeColorFn = setThemeColorFn,
        _setThemeStyleFn = setThemeStyleFn,
        _setLanguageFn = setLanguageFn,
        _openExternalUrlFn = openExternalUrlFn,
        _openingPackageFn = openingPackageFn;

  final Manager manager;
  final ClassicStore store;
  final ClassicDeskState desk;
  final ClassicEditsStore edits;
  final ClassicCardLook cardLook;
  final ClassicNotices notices;
  final ClassicBatchController batch;
  final ClassicAppsStore appsStore;
  final ClassicDraftController draft;
  final ClassicMultiController multi;
  final ClassicPaneController pane;
  final ClassicToastController toasts;
  final ClassicZoomController zoom;
  final ClassicArrangeController arrange;
  final ClassicMenuController menu;
  final ClassicStatusLineController statusLine;

  final Future<void> Function(int index, {bool bare, String? launch, bool game})
      _startFn;
  final Future<void> Function(int index, {bool force}) _stopFn;
  final Future<void> Function(int index) _stopSoonFn;
  final Future<void> Function(int index) _resumeCreateFn;
  final Future<void> Function(int index) _cancelCreateFn;
  final Future<void> Function(String jobId) _cancelJobFn;
  final Future<void> Function(int index) _removeFn;
  final Future<void> Function(int index) _resumeStorageDeleteFn;
  final Future<void> Function(int index) _forgetStorageFn;
  final Future<void> Function(int index, String title, {String? storageDir})
      _cloneFn;
  final Future<void> Function(int index, bool yes) _diskReclaimFn;
  final Future<void> Function(int index, String path) _exportInstanceFn;
  final Future<void> Function(String path, {String? title}) _importInstanceFn;
  final Future<void> Function(String what, {int? index, String? job})
      _openFolderFn;
  final Future<void> Function([int? index]) _exportLogsFn;
  final Future<void> Function() _openHomepageFn;
  final Future<void> Function() _arrangeWindowsFn;
  final Future<void> Function(int index) _showWindowFn;
  final Future<void> Function(int index) _switchWindowFn;
  final Future<void> Function(int index) _saveShotFn;
  final Future<void> Function(int index, String pkg) _openAppFn;
  final Future<void> Function(int index) _pickApkAndInstallFn;
  final Future<void> Function(String text) _copyTextFn;
  final void Function(Json inst) _openBootGateFn;
  final void Function([String target]) _openComponentsFn;
  final void Function({String? engine, bool playStore, bool pick})
      _openComponentFetchFn;
  final void Function([String? frameId]) _openFrameFetchFn;
  final void Function() _openFeedbackFn;
  final void Function([String? jobId, int? instIndex]) _openActivityFn;
  final void Function([String target]) _openManagerSettingsFn;
  final Future<void> Function(String preference) _setThemePreferenceFn;
  final Future<void> Function(String color) _setThemeColorFn;
  final void Function(ModAvdThemeStyle style) _setThemeStyleFn;
  final Future<void> Function(String localePref) _setLanguageFn;
  final Future<void> Function(String url) _openExternalUrlFn;
  final String? Function() _openingPackageFn;

  String? openingPackageFor(int index) => _openingPackageFn();

  Future<void> start(int index, {bool bare = false, String? launch, bool game = false}) =>
      _startFn(index, bare: bare, launch: launch, game: game);
  Future<void> stop(int index, {bool force = false}) =>
      _stopFn(index, force: force);
  Future<void> stopSoon(int index) => _stopSoonFn(index);
  Future<void> resumeCreate(int index) => _resumeCreateFn(index);
  Future<void> cancelCreate(int index) => _cancelCreateFn(index);
  Future<void> cancelJob(String jobId) => _cancelJobFn(jobId);
  Future<void> remove(int index) => _removeFn(index);
  Future<void> resumeStorageDelete(int index) => _resumeStorageDeleteFn(index);
  Future<void> forgetStorage(int index) => _forgetStorageFn(index);
  Future<void> cloneInstance(int index, String title, {String? storageDir}) =>
      _cloneFn(index, title, storageDir: storageDir);
  Future<void> diskReclaim(int index, bool yes) => _diskReclaimFn(index, yes);
  Future<void> exportInstance(int index, String path) =>
      _exportInstanceFn(index, path);
  Future<void> importInstance(String path, {String? title}) =>
      _importInstanceFn(path, title: title);
  Future<void> openFolder(String what, {int? index, String? job}) =>
      _openFolderFn(what, index: index, job: job);
  Future<void> exportLogs([int? index]) => _exportLogsFn(index);
  Future<void> openHomepage() => _openHomepageFn();
  Future<void> arrangeWindows() => _arrangeWindowsFn();
  Future<void> showWindow(int index) => _showWindowFn(index);
  Future<void> switchWindow(int index) => _switchWindowFn(index);
  Future<void> saveShot(int index) => _saveShotFn(index);
  Future<void> openApp(int index, String pkg) => _openAppFn(index, pkg);
  Future<void> pickApkAndInstall(int index) => _pickApkAndInstallFn(index);
  Future<void> copyText(String text) => _copyTextFn(text);
  void openBootGate(Json inst) => _openBootGateFn(inst);
  void openComponents([String target = '']) => _openComponentsFn(target);
  void openComponentFetch({String? engine, bool playStore = false, bool pick = false}) =>
      _openComponentFetchFn(engine: engine, playStore: playStore, pick: pick);
  void openFrameFetch([String? frameId]) => _openFrameFetchFn(frameId);
  void openFeedback() => _openFeedbackFn();
  void openActivity([String? jobId, int? instIndex]) =>
      _openActivityFn(jobId, instIndex);
  void openManagerSettings([String target = '']) =>
      _openManagerSettingsFn(target);
  Future<void> setThemePreference(String preference) =>
      _setThemePreferenceFn(preference);
  Future<void> setThemeColor(String color) => _setThemeColorFn(color);
  void setThemeStyle(ModAvdThemeStyle style) => _setThemeStyleFn(style);
  Future<void> setLanguage(String localePref) => _setLanguageFn(localePref);
  Future<void> openExternalUrl(String url) => _openExternalUrlFn(url);
}

/// Top-level 1:1 Classic ("ModAVDManager 原版") shell widget (`app.js` + `index.html`).
class ClassicShellWidget extends StatefulWidget {
  const ClassicShellWidget({
    super.key,
    required this.manager,
    this.customFrame = false,
    this.zoomed = false,
    this.maxHover = false,
    this.maxPressed = false,
    this.windowActive = true,
    this.titleBarKey,
    this.leftHeaderKey,
    this.endHeaderKey,
    this.minCaptionKey,
    this.maxCaptionKey,
    this.closeCaptionKey,
    this.onWindowCommand,
    this.onThemeStyleChanged,
    this.connectBuilder,
    this.paneBuilder,
    this.liveStageBuilder,
    this.liveKeysBuilder,
    this.activeEditor,
    this.onDeleteInstance,
    this.onStorageAction,
    this.canShowPage,
    this.onImportArchive,
  });

  final Manager manager;
  final bool customFrame;
  final bool zoomed;
  final bool maxHover;
  final bool maxPressed;
  final bool windowActive;

  final GlobalKey? titleBarKey;
  final GlobalKey? leftHeaderKey;
  final GlobalKey? endHeaderKey;
  final GlobalKey? minCaptionKey;
  final GlobalKey? maxCaptionKey;
  final GlobalKey? closeCaptionKey;

  final Future<void> Function(String command)? onWindowCommand;
  final ValueChanged<ModAvdThemeStyle>? onThemeStyleChanged;

  final ClassicConnectBuilder? connectBuilder;
  final ClassicPaneBuilder? paneBuilder;
  final ClassicLiveStageBuilder? liveStageBuilder;
  final ClassicLiveStageBuilder? liveKeysBuilder;
  final Widget? activeEditor;
  final ClassicDeleteDialogHandler? onDeleteInstance;
  final ClassicStorageDialogHandler? onStorageAction;
  final ClassicCanShowPage? canShowPage;
  final ClassicImportArchiveHandler? onImportArchive;

  @override
  State<ClassicShellWidget> createState() => _ClassicShellWidgetState();
}

class _ClassicShellWidgetState extends State<ClassicShellWidget>
    with TickerProviderStateMixin {
  late final ClassicStore _store;
  late final ClassicDeskState _desk;
  late final ClassicEditsStore _edits;
  late final ClassicCardLook _cardLook;
  late final ClassicNotices _notices;
  late final ClassicBatchController _batch;
  late final ClassicAppsStore _appsStore;
  late final ClassicDraftController _draft;
  late final ClassicMultiController _multi;
  late final ClassicPaneController _pane;
  late final ClassicToastController _toasts;
  late final ClassicZoomController _zoom;
  late final ClassicArrangeController _arrange;
  late final ClassicMenuController _menu;
  late final ClassicStatusLineController _statusLine;
  late final ClassicShellHost _host;

  final GlobalKey<ClassicDeskViewState> _deskStateKey =
      GlobalKey<ClassicDeskViewState>(debugLabel: 'ClassicDeskState');
  final GlobalKey _tokensChildKey =
      GlobalKey(debugLabel: 'ClassicTokensChild');
  final FocusNode _shellFocusNode = FocusNode(debugLabel: 'ClassicShellRoot');
  final GlobalKey _layoutBtnKey = GlobalKey(debugLabel: 'ClassicLayoutBtn');
  final GlobalKey _compChipKey = GlobalKey(debugLabel: 'ClassicCompChip');
  final GlobalKey _feedChipKey = GlobalKey(debugLabel: 'ClassicFeedChip');
  final GlobalKey _setChipKey = GlobalKey(debugLabel: 'ClassicSetChip');
  final Map<int, GlobalKey> _moreButtonKeys = {};

  bool _pageStateReady = false;
  bool _arrangingWindows = false;
  bool _switchingWindow = false;
  int? _openingInst;
  String? _openingPkg;
  int? _lastExportInst;
  Timer? _statusTick;
  Object? _lastSession;

  @override
  void initState() {
    super.initState();
    _store = ClassicStore(widget.manager);
    _desk = _store.desk;
    _edits = ClassicEditsStore(_store);
    _cardLook = ClassicCardLook();
    _notices = ClassicNotices(_store, _cardLook);
    _batch = ClassicBatchController(
      store: _store,
      edits: _edits,
      cardLook: _cardLook,
      notices: _notices,
    );
    _appsStore = ClassicAppsStore(_store);
    _draft = ClassicDraftController(_store);
    _multi = ClassicMultiController(
      store: _store,
      batch: _batch,
      edits: _edits,
      cardLook: _cardLook,
    );
    _pane = ClassicPaneController(
      store: _store,
      edits: _edits,
      cardLook: _cardLook,
    )..onClosed = (_) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _shellFocusNode.requestFocus();
        });
      };
    _toasts = ClassicToastController(notices: _notices);
    _zoom = ClassicZoomController(store: _store, cardLook: _cardLook);
    _arrange = ClassicArrangeController(
      store: _store,
      desk: _desk,
      notices: _notices,
      zoom: _zoom,
      vsync: this,
    );
    _menu = ClassicMenuController();
    _statusLine = ClassicStatusLineController();

    _store.onBatchComplete = (jobs) {
      if (!mounted) return;
      final l10n = AppLocalizations.of(context);
      final spec = ClassicReceipts.batchReceipt(l10n, _store, jobs);
      _notices.tell(
        l10n,
        tone: spec.tone,
        icon: spec.icon,
        title: spec.title,
        word: spec.word,
        text: spec.text,
        acts: spec.acts,
        ms: spec.ms,
      );
    };

    _store.onWatchedJobComplete = (job) {
      if (!mounted) return;
      _onWatchedJob(job);
    };

    _host = ClassicShellHost(
      manager: widget.manager,
      store: _store,
      desk: _desk,
      edits: _edits,
      cardLook: _cardLook,
      notices: _notices,
      batch: _batch,
      appsStore: _appsStore,
      draft: _draft,
      multi: _multi,
      pane: _pane,
      toasts: _toasts,
      zoom: _zoom,
      arrange: _arrange,
      menu: _menu,
      statusLine: _statusLine,
      startFn: _start,
      stopFn: _stop,
      stopSoonFn: _stopSoon,
      resumeCreateFn: _resumeCreate,
      cancelCreateFn: _cancelCreate,
      cancelJobFn: _cancelJob,
      removeFn: _remove,
      resumeStorageDeleteFn: _resumeStorageDelete,
      forgetStorageFn: _forgetStorage,
      cloneFn: _clone,
      diskReclaimFn: _diskReclaim,
      exportInstanceFn: _exportInstance,
      importInstanceFn: _importInstance,
      openFolderFn: _openFolder,
      exportLogsFn: _exportLogs,
      openHomepageFn: _openHomepage,
      arrangeWindowsFn: _arrangeWindows,
      showWindowFn: _showWindow,
      switchWindowFn: _switchWindow,
      saveShotFn: _saveShot,
      openAppFn: _openApp,
      pickApkAndInstallFn: _pickApkAndInstall,
      copyTextFn: _copyText,
      openBootGateFn: _openBootGate,
      openComponentsFn: _openComponents,
      openComponentFetchFn: _openComponentFetch,
      openFrameFetchFn: _openFrameFetch,
      openFeedbackFn: _openFeedback,
      openActivityFn: _openActivity,
      openManagerSettingsFn: _openManagerSettings,
      setThemePreferenceFn: _setThemePreference,
      setThemeColorFn: _setThemeColor,
      setThemeStyleFn: _setThemeStyle,
      setLanguageFn: _setLanguage,
      openExternalUrlFn: _openExternalUrl,
      openingPackageFn: () => _openingPkg,
    );
    if (widget.canShowPage != null) {
      _pane.canShowPage = (where) => widget.canShowPage!(where, _host);
    }

    _store.addListener(_onStoreChanged);
    _statusTick = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted && widget.manager.connected) {
        _notices.holdReceipts();
        setState(() {});
      }
    });
    _syncSession();
  }

  @override
  void didUpdateWidget(ClassicShellWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.canShowPage != oldWidget.canShowPage) {
      _pane.canShowPage = widget.canShowPage != null
          ? (where) => widget.canShowPage!(where, _host)
          : null;
    }
  }

  @override
  void dispose() {
    _statusTick?.cancel();
    _shellFocusNode.dispose();
    _store.removeListener(_onStoreChanged);
    _statusLine.dispose();
    _arrange.dispose();
    _zoom.dispose();
    _toasts.dispose();
    _pane.dispose();
    _multi.dispose();
    _draft.dispose();
    _appsStore.dispose();
    _batch.dispose();
    _notices.dispose();
    _edits.dispose();
    _store.dispose();
    _menu.dispose();
    super.dispose();
  }

  void _syncSession() {
    final cur = widget.manager.connected ? widget.manager.sessionKey : null;
    if (identical(cur, _lastSession)) return;
    _lastSession = cur;
    _pageStateReady = !widget.manager.connected;
    if (widget.manager.connected) {
      unawaited(
        _store.loadPageState().whenComplete(() {
          if (mounted) setState(() => _pageStateReady = true);
        }),
      );
    } else {
      _pane.closePane(restoreFocus: false);
      _multi.stopPicking();
      _zoom.zoomOut(quiet: false);
      _draft.dropDraft();
      _menu.close(restoreFocus: false);
      _statusLine.close();
    }
  }

  void _onStoreChanged() {
    if (!mounted) return;
    _syncSession();
    if (_store.list != null) {
      final l10n = AppLocalizations.of(context);
      if (_draft.tendDraft(l10n)) {
        _pane.openPane(const ClassicPaneLocation(kind: 'new', field: 'why'));
      }
    }
    _multi.syncWithStore();
    _pane.syncWithStore();
    _zoom.syncWithStore();
    setState(() {});
  }

  Future<void> _onWatchedJob(Json job) async {
    final l10n = AppLocalizations.of(context);
    final kind = val(job['kind']);
    if (kind == 'create' &&
        val(job['batch_id']).isNotEmpty &&
        job['state'] == 'done') {
      return;
    }
    if (kind == 'install' && job['state'] == 'done') {
      final pkg = val(obj(job['result'])['package']);
      if (pkg.isNotEmpty && job['index'] is int) {
        await _appsStore.appNamed(job['index'] as int, pkg);
        if (!mounted) return;
      }
    }
    final spec = ClassicReceipts.receiptOf(
      l10n,
      _store,
      job,
      ClassicReceiptHandlers(
        detail: (jid) => _openActivity(jid),
        start: (i) => unawaited(_start(i)),
        view: (i) => _zoomIn(i),
        openApp: (i, pkg) => unawaited(_openApp(i, pkg)),
        openExport: (jid) => unawaited(_openFolder('collect-info', job: jid)),
        appName: (i, pkg) => _appsStore.appName(i, pkg),
      ),
    );
    if (spec != null) {
      final title = spec.title.isNotEmpty
          ? spec.title
          : (spec.kind == 'start'
              ? l10n.clDoneStartOne(spec.name)
              : spec.kind == 'create'
                  ? l10n.clDoneCreateOne(spec.name)
                  : '');
      _notices.tell(
        l10n,
        tone: spec.tone,
        icon: spec.icon,
        title: title,
        word: spec.word,
        text: spec.text,
        acts: spec.acts,
        kind: spec.kind,
        name: spec.name,
        ms: spec.ms,
      );
    } else if (job['state'] == 'failed' && _toasts.inDialog) {
      final idx = job['index'] is int ? job['index'] as int : -1;
      final inst = _store.instanceByIndex(idx);
      final own = const {'start', 'create', 'resume'}.contains(kind);
      final who = own
          ? ClassicFormat.label(inst ?? {'index': idx})
          : ClassicReceipts.taskName(l10n, job, inst);
      final word = ClassicReceipts.failedWord(l10n, kind, made: inst != null);
      final text = kind == 'start'
          ? ClassicReceipts.whyFailed(
              l10n,
              _store,
              obj(job['error']),
              up: inst?['running'] == true,
            )
          : ClassicReceipts.whyTask(l10n, _store, job, inst).text;
      _toasts.show(
        l10n,
        k: 'bad',
        title: '$who${ClassicFormat.comma(l10n)}$word',
        text: text,
      );
    }
  }

  // ---- Actions
  Future<Json?> _runInstanceAction(
    int index,
    String kind, {
    Json? body,
    String? route,
    String? pendingOverride,
  }) async {
    final b = _store.api;
    if (b == null) return null;
    final l10n = AppLocalizations.of(context);
    _store.setPending(index, pendingOverride ?? kind);
    try {
      final job = await b.post(route ?? '/instances/$index/$kind', body ?? const {});
      final jid = val(job['id']);
      if (jid.isNotEmpty) {
        widget.manager.saveJob(job, source: JobSource.acceptance);
        final seen = _store.jobsById[jid];
        if (seen != null && seen['state'] != 'running') {
          unawaited(_onWatchedJob(seen));
        } else {
          _store.watch.add(jid);
        }
      }
      return job;
    } catch (e) {
      if (mounted) _toasts.toastError(l10n, e);
      return null;
    } finally {
      _store.setPending(index, null);
    }
  }

  Future<void> _start(
    int index, {
    bool bare = false,
    String? launch,
    bool game = false,
  }) async {
    final body = <String, dynamic>{
      if (bare) 'headless': true,
      if (launch != null && launch.isNotEmpty) 'launch': launch,
      if (game) 'game': true,
    };
    await _runInstanceAction(index, 'start', body: body);
  }

  Future<void> _stop(int index, {bool force = false}) async {
    await _runInstanceAction(index, 'stop', body: {'force': force});
  }

  Future<void> _stopSoon(int index) async {
    await _runInstanceAction(
      index,
      'stop',
      body: const {'grace': true},
      pendingOverride: 'grace',
    );
  }

  Future<void> _resumeCreate(int index) async {
    await _runInstanceAction(index, 'resume');
  }

  Future<void> _cancelCreate(int index) async {
    await _runInstanceAction(
      index,
      'stop',
      body: const {'cancel_create': true},
    );
  }

  Future<void> _cancelJob(String jobId) async {
    final b = _store.api;
    if (b == null) return;
    final l10n = AppLocalizations.of(context);
    try {
      final job = await b.post('/jobs/${Uri.encodeComponent(jobId)}/cancel');
      if (val(job['id']).isNotEmpty) {
        widget.manager.saveJob(job, source: JobSource.cancellation);
      }
    } catch (e) {
      if (mounted) _toasts.toastError(l10n, e);
    }
  }

  Future<void> _remove(int index) async {
    final b = _store.api;
    if (b == null) return;
    await b.delete(
      '/instances/$index',
      const <String, dynamic>{},
      {'confirm': '1'},
    );
    _desk.forget(index);
    widget.manager.instances =
        widget.manager.instances.where((x) => x['index'] != index).toList();
    widget.manager.notifyChanged();
  }

  Future<void> _resumeStorageDelete(int index) async {
    final b = _store.api;
    if (b == null) return;
    await b.delete(
      '/instances/$index',
      const <String, dynamic>{},
      {'confirm': '1', 'resume_storage': '1'},
    );
    _desk.forget(index);
    widget.manager.instances =
        widget.manager.instances.where((x) => x['index'] != index).toList();
    widget.manager.notifyChanged();
  }

  Future<void> _forgetStorage(int index) async {
    final b = _store.api;
    if (b == null) return;
    await b.forgetStorage(index);
    _desk.forget(index);
    await _store.loadInstances();
  }

  Future<void> _clone(int index, String title, {String? storageDir}) async {
    await _runInstanceAction(
      index,
      'clone',
      body: {
        'title': title,
        if (storageDir != null && storageDir.isNotEmpty)
          'storage_dir': storageDir,
      },
    );
  }

  Future<void> _diskReclaim(int index, bool yes) async {
    await _runInstanceAction(index, 'disk-reclaim', body: {'yes': yes});
  }

  Future<void> _exportInstance(int index, String path) async {
    await _runInstanceAction(
      index,
      'export-instance',
      route: '/instances/$index/export',
      body: {'path': path},
    );
  }

  Future<void> _importInstance(String path, {String? title}) async {
    await _runInstanceAction(
      -1,
      'import-instance',
      route: '/instances/import',
      body: {
        'path': path,
        if (title != null && title.isNotEmpty) 'title': title,
      },
    );
  }

  Future<void> _openFolder(String what, {int? index, String? job}) async {
    final b = _store.api;
    if (b == null) return;
    final l10n = AppLocalizations.of(context);
    try {
      await b.openTarget(what, index: index, job: job);
    } catch (e) {
      if (mounted) _toasts.toastError(l10n, e);
    }
  }

  Future<void> _exportLogs([int? index]) async {
    final b = _store.api;
    if (b == null) return;
    final l10n = AppLocalizations.of(context);
    final running = _store.manager.jobs.any(
      (j) => j['kind'] == 'collect-info' && j['state'] == 'running',
    );
    if (running) {
      _toasts.show(
        l10n,
        k: _lastExportInst == index ? 'info' : 'warn',
        title: _lastExportInst == index ? l10n.clDoingLog : l10n.clDoingLogOther,
      );
      return;
    }
    _lastExportInst = index;
    try {
      final job = await b.post(
        '/diag/collect',
        index == null ? const {} : {'instances': [index]},
      );
      final jid = val(job['id']);
      if (jid.isNotEmpty) {
        widget.manager.saveJob(job, source: JobSource.acceptance);
        final seen = _store.jobsById[jid];
        if (seen != null && seen['state'] != 'running') {
          unawaited(_onWatchedJob(seen));
        } else {
          _store.watch.add(jid);
        }
      }
    } catch (e) {
      if (mounted) _toasts.toastError(l10n, e);
    }
  }

  Future<void> _openHomepage() => _openFolder('homepage');

  Future<void> _arrangeWindows() async {
    final b = _store.api;
    if (b == null || _arrangingWindows) return;
    final l10n = AppLocalizations.of(context);
    setState(() => _arrangingWindows = true);
    try {
      final res = await b.arrangeWindows();
      final count = (res['count'] as num?)?.toInt() ?? 0;
      if (!mounted) return;
      _notices.tell(
        l10n,
        tone: count > 0 ? 'ok' : 'warn',
        icon: count > 0 ? 'windows' : 'alert',
        title: count > 0 ? l10n.clLayoutWindows(count) : l10n.clLayoutWindows2,
      );
    } catch (e) {
      if (mounted) _toasts.toastError(l10n, e);
    } finally {
      if (mounted) setState(() => _arrangingWindows = false);
    }
  }

  Future<void> _showWindow(int index) async {
    final b = _store.api;
    if (b == null) return;
    final l10n = AppLocalizations.of(context);
    final inst = _store.instanceByIndex(index);
    final name = ClassicFormat.label(inst ?? {'index': index});
    final wasBare = inst?['window'] == false;
    final arrangeSupported = _store.list?['arrange_windows_supported'] == true;
    try {
      await b.showWindow(index);
      if (!mounted) return;
      _notices.tell(
        l10n,
        tone: 'ok',
        icon: 'window',
        title: (wasBare || !arrangeSupported)
            ? l10n.clStageWinOpen(name)
            : l10n.clStageWinTo(name),
      );
    } catch (e) {
      if (mounted) _toasts.toastError(l10n, e);
    }
  }

  Future<void> _switchWindow(int index) async {
    final b = _store.api;
    if (b == null || _switchingWindow) return;
    final l10n = AppLocalizations.of(context);
    setState(() => _switchingWindow = true);
    try {
      final inst = _store.instanceByIndex(index);
      if (inst?['window'] == false) {
        await _showWindow(index);
      } else {
        await b.detachWindow(index);
        if (!mounted) return;
        _notices.tell(
          l10n,
          tone: 'ok',
          icon: 'monitorOff',
          title: l10n.clStageWinOff(ClassicFormat.label(inst ?? {'index': index})),
        );
      }
      await Future<void>.delayed(const Duration(milliseconds: 800));
    } catch (e) {
      if (mounted) _toasts.toastError(l10n, e);
    } finally {
      if (mounted) setState(() => _switchingWindow = false);
    }
  }

  Future<void> _saveShot(int index) async {
    final b = _store.api;
    if (b == null) return;
    final l10n = AppLocalizations.of(context);
    try {
      await b.post('/instances/$index/screenshot');
      if (!mounted) return;
      _notices.tell(
        l10n,
        tone: 'ok',
        icon: 'camera',
        title: l10n.clStageShotOk,
        acts: _store.hostCan('open_folders')
            ? [
                ClassicReceiptAction(
                  text: l10n.clActFolder,
                  run: () => unawaited(_openFolder('pictures')),
                ),
              ]
            : const [],
      );
    } catch (e) {
      if (mounted) _toasts.toastError(l10n, e);
    }
  }

  Future<void> _openApp(int index, String pkg) async {
    final b = _store.api;
    final inst = _store.instanceByIndex(index);
    if (b == null || inst == null || _store.pending.containsKey(index)) return;
    if (_openingInst == index && _openingPkg == pkg) return;
    final l10n = AppLocalizations.of(context);
    final appName = _appsStore.appName(index, pkg);
    if (inst['status'] != 'online') {
      _notices.tell(
        l10n,
        tone: 'info',
        title: l10n.clCardAppBoot(appName),
      );
      final isSystem = _appsStore
              .appsOf(index)
              .where((x) => x['package'] == pkg)
              .firstOrNull?['system'] ==
          true;
      final game = _store.info?['game_sessions'] == true && !isSystem;
      await _start(index, launch: pkg, game: game);
      return;
    }
    setState(() {
      _openingInst = index;
      _openingPkg = pkg;
    });
    try {
      final res = await b.launchApp(index, pkg);
      if (!mounted) return;
      final appRes = obj(res['app']);
      if (appRes['ok'] == true) {
        _notices.tell(
          l10n,
          tone: 'ok',
          title: l10n.clCardAppOpen(ClassicFormat.label(inst), appName),
        );
      } else if (_store.instanceByIndex(index)?['status'] == 'online') {
        final failed = ClassicReceipts.appFailed(
          l10n,
          appRes,
          appName,
          () => _zoomIn(index),
        );
        _notices.tell(
          l10n,
          tone: 'warn',
          title: l10n.clDoneAppBad(ClassicFormat.label(inst)),
          text: failed.text,
          acts: [
            for (final a in failed.acts)
              ClassicReceiptAction(text: a.text, run: a.run),
          ],
        );
      }
    } catch (e) {
      if (mounted) _toasts.toastError(l10n, e);
    } finally {
      if (mounted && _openingInst == index && _openingPkg == pkg) {
        setState(() {
          _openingInst = null;
          _openingPkg = null;
        });
      }
    }
  }

  Future<void> _pickApkAndInstall(int index) async {
    final b = _store.api;
    if (b == null) return;
    final l10n = AppLocalizations.of(context);
    try {
      final file = await openFile(
        acceptedTypeGroups: [
          const XTypeGroup(label: 'APK', extensions: ['apk']),
        ],
      );
      if (file == null || !mounted) return;
      _store.setPending(index, 'install');
      try {
        final raw = await b.postMultipartFiles(
          '/instances/$index/install',
          'apk',
          [file],
        );
        final job = obj(raw);
        final jid = val(job['id']);
        if (jid.isNotEmpty) {
          widget.manager.saveJob(job, source: JobSource.acceptance);
          final seen = _store.jobsById[jid];
          if (seen != null && seen['state'] != 'running') {
            unawaited(_onWatchedJob(seen));
          } else {
            _store.watch.add(jid);
          }
        }
      } finally {
        _store.setPending(index, null);
      }
    } catch (e) {
      if (mounted) _toasts.toastError(l10n, e);
    }
  }

  Future<void> _pickAndImportInstance() async {
    final b = _store.api;
    if (b == null) return;
    final l10n = AppLocalizations.of(context);
    try {
      final file = await openFile(
        acceptedTypeGroups: [
          const XTypeGroup(label: 'ModAVD Archive', extensions: ['modavd']),
        ],
      );
      if (file == null || !mounted) return;
      await _importInstance(file.path);
    } catch (e) {
      if (mounted) _toasts.toastError(l10n, e);
    }
  }

  Future<void> _copyText(String text) async {
    if (text.isEmpty) return;
    final l10n = AppLocalizations.of(context);
    try {
      await Clipboard.setData(ClipboardData(text: text));
      if (!mounted) return;
      _toasts.show(l10n, k: 'ok', title: l10n.clGsfCopied, text: text);
    } catch (_) {
      if (!mounted) return;
      _toasts.show(l10n, k: 'bad', title: l10n.clUiCopyFailed, text: text);
    }
  }

  void _openBootGate(Json inst) {
    final l10n = AppLocalizations.of(context);
    final gate = ClassicBootGate.bootGate(
      inst,
      check: _store.check,
      list: _store.list,
    );
    if (gate == null) return;
    if (ClassicBootGate.bootGateFetch(
      gate,
      info: _store.info,
      list: _store.list,
    )) {
      _openComponentFetch(engine: gate.kind);
      return;
    }
    if (gate.missing.isNotEmpty) {
      _openComponents();
      return;
    }
    _toasts.show(
      l10n,
      k: 'bad',
      title: ClassicBootGate.bootGateHint(
        l10n,
        gate,
        info: _store.info,
        list: _store.list,
      ),
    );
  }

  void _openComponents([String target = '']) {
    _pane.openPane(ClassicPaneLocation(kind: 'comp', field: target));
  }

  void _openComponentFetch({
    String? engine,
    bool playStore = false,
    bool pick = false,
  }) {
    final next = ClassicEngineCaps.hasNextEngine(_store.list);
    final files = engine ?? (next ? 'next' : 'classic');
    if (files == 'classic' && next) return;
    final runningFetch = _store.manager.jobs.any(
      (j) =>
          (j['kind'] == 'components' || j['kind'] == 'playstore-import') &&
          j['state'] == 'running',
    );
    if (!_store.canFetchComponents || runningFetch) {
      _openComponents();
      return;
    }
    _pane.openPane(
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

  void _openFrameFetch([String? frameId]) {
    if (frameId == null || frameId.isEmpty) return;
    _pane.openPane(
      ClassicPaneLocation(
        kind: 'comp',
        page: 'lic',
        field: {'frames': frameId},
      ),
    );
  }

  void _openFeedback() {
    final l10n = AppLocalizations.of(context);
    final fresh = ClassicProblems.unseenProblems(l10n, _store);
    final p = fresh.where((x) => x.job != null).firstOrNull ?? fresh.firstOrNull;
    _pane.openPane(
      ClassicPaneLocation(
        kind: 'feed',
        field: p != null ? {'job': p.job, 'inst': p.inst} : '',
      ),
    );
  }

  void _openActivity([String? jobId, int? instIndex]) {
    _pane.openPane(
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

  void _openManagerSettings([String target = '']) {
    _pane.openPane(ClassicPaneLocation(kind: 'set', field: target));
  }

  Future<void> _setThemePreference(String preference) async {
    if (!const {'system', 'light', 'dark'}.contains(preference)) return;
    if (!widget.manager.connected) {
      final files = widget.manager.welcomeFiles;
      if (files != null) {
        final cur = files.appearance();
        files.saveAppearance(preference, cur.language);
        widget.manager.loadWelcome(files);
      }
      return;
    }
    try {
      await widget.manager.writeTheme(preference);
    } catch (e) {
      if (mounted) {
        _toasts.toastError(AppLocalizations.of(context), e);
      }
    }
  }

  Future<void> _setThemeColor(String color) async {
    if (!widget.manager.connected) return;
    try {
      await widget.manager.writeThemeColor(color);
    } catch (e) {
      if (mounted) {
        _toasts.toastError(AppLocalizations.of(context), e);
      }
    }
  }

  void _setThemeStyle(ModAvdThemeStyle style) {
    widget.manager.setThemeStyle(style);
    widget.onThemeStyleChanged?.call(style);
  }

  Future<void> _setLanguage(String localePref) async {
    if (!widget.manager.connected) return;
    try {
      await widget.manager.writeLanguage(localePref);
    } catch (e) {
      if (mounted) {
        _toasts.toastError(AppLocalizations.of(context), e);
      }
    }
  }

  Future<void> _openExternalUrl(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null || (uri.scheme != 'https' && uri.scheme != 'http')) return;
    if (Platform.isWindows) {
      await Process.run('cmd', ['/c', 'start', '', uri.toString()]);
    } else if (Platform.isMacOS) {
      await Process.run('open', [uri.toString()]);
    } else {
      await Process.run('xdg-open', [uri.toString()]);
    }
  }

  void _zoomIn(int index) {
    final scrollTop =
        _deskStateKey.currentState?.scrollController.hasClients == true
            ? _deskStateKey.currentState!.scrollController.offset
            : 0.0;
    _zoom.zoomIn(index, scrollTop: scrollTop);
  }

  void _openCreateInstance() {
    if (_store.list == null) return;
    final l10n = AppLocalizations.of(context);
    if (_draft.room().isEmpty) {
      _notices.tell(l10n, tone: 'warn', title: l10n.clTopFullWhy);
      return;
    }
    void startCreate() {
      _zoom.zoomOut(quiet: false);
      _draft.startDraft();
    }

    if (_multi.isPicking) {
      if (_batch.changedKeys().isEmpty) {
        _multi.stopPicking();
        startCreate();
      } else {
        _multi.selectAllToggle(checkUnsaved: true);
      }
    } else {
      startCreate();
    }
  }

  BuildContext get _dialogContext => _tokensChildKey.currentContext ?? context;

  void _handleCardAction(
    int index,
    String act, {
    ClassicFailureInfo? failure,
  }) {
    final inst = _store.instanceByIndex(index);
    switch (act) {
      case 'start':
        if (inst != null &&
            inst['bridge_recovery'] == true &&
            inst['bridge_retry'] != true) {
          _pane.openPane(ClassicPaneLocation(kind: 'inst', id: index, page: 'bridge'));
        } else {
          unawaited(_start(index));
        }
      case 'stop':
        unawaited(_stop(index));
      case 'stop-soon':
        unawaited(_stopSoon(index));
      case 'resume':
        unawaited(_resumeCreate(index));
      case 'cancel-create':
        final job = _store.lastJob(index, runningOnly: true);
        if (job != null && job['kind'] == 'create') {
          unawaited(_cancelJob(val(job['id'])));
        } else {
          unawaited(_cancelCreate(index));
        }
      case 'cancel-job':
        final job = _store.lastJob(index, runningOnly: true);
        if (job != null) unawaited(_cancelJob(val(job['id'])));
      case 'gate':
        if (inst != null) _openBootGate(inst);
      case 'folder':
        unawaited(_openFolder('instance', index: index));
      case 'delete':
        if (widget.onDeleteInstance != null) {
          unawaited(widget.onDeleteInstance!(_dialogContext, index, _host));
        } else {
          _pane.openPane(
            ClassicPaneLocation(kind: 'inst', id: index, field: 'delete'),
          );
        }
      case 'resume-delete' || 'forget-storage':
        if (widget.onStorageAction != null) {
          unawaited(widget.onStorageAction!(_dialogContext, index, act, _host));
        } else if (act == 'resume-delete') {
          unawaited(_resumeStorageDelete(index));
        } else {
          unawaited(_forgetStorage(index));
        }
      case 'log':
        unawaited(_exportLogs(index));
      case 'view' || 'swap':
        _zoomIn(index);
      case 'fold':
        final restoreScroll = _zoom.zoomOut(quiet: true);
        if (restoreScroll != null) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            final sc = _deskStateKey.currentState?.scrollController;
            if (sc != null && sc.hasClients) {
              sc.jumpTo(restoreScroll.clamp(0.0, sc.position.maxScrollExtent));
            }
          });
        }
      case 'failure':
        if (failure != null) {
          _openActivity(failure.job, failure.inst);
        }
    }
  }

  ClassicNoticeHandlers _noticeHandlers() => ClassicNoticeHandlers(
        relink: () => unawaited(widget.manager.reconnectCurrent(launch: true)),
        components: (missing) =>
            missing ? _openComponentFetch() : _openComponents(),
        start: (i) => unawaited(_start(i)),
        stop: (i) => unawaited(_stop(i)),
        force: (i) => unawaited(_stop(i, force: true)),
        resume: (i) => unawaited(_resumeCreate(i)),
        create: _openCreateInstance,
        remove: (i) => _handleCardAction(i, 'delete'),
        folder: (i) => unawaited(_openFolder('instance', index: i)),
        cancelCreate: (i) => unawaited(_cancelCreate(i)),
        cancelJob: (id) => unawaited(_cancelJob(id)),
        cancelBatch: (id) => unawaited(_store.cancelCreateBatch(id)),
        readBatch: (id) => unawaited(_store.loadCreateBatch(id, retry: true)),
        log: ([i]) => unawaited(_exportLogs(i)),
        detail: (jobId, [instIdx]) => _openActivity(jobId, instIdx),
        usage: () => _openManagerSettings('usage'),
      );

  KeyEventResult _handleEscapeKey() {
    if (_toasts.inDialog) return KeyEventResult.ignored;
    if (_menu.isOpen) {
      _menu.close(restoreFocus: true);
      return KeyEventResult.handled;
    }
    if (_statusLine.handleEscape()) return KeyEventResult.handled;
    if (_arrange.isDragging) {
      _arrange.cancelDrag();
      return KeyEventResult.handled;
    }
    if (_pane.handleEscape()) return KeyEventResult.handled;
    if (_multi.handleEscape()) return KeyEventResult.handled;
    if (_zoom.handleEscape()) return KeyEventResult.handled;
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final fluentDark = FluentTheme.of(context).brightness == Brightness.dark;
    final highContrast = MediaQuery.highContrastOf(context);
    final size = MediaQuery.sizeOf(context);
    final disableAnim = MediaQuery.disableAnimationsOf(context);

    return ValueListenableBuilder<String>(
      valueListenable: widget.manager.themeColor,
      builder: (context, colorId, _) {
        final tokens = ClassicTokens.resolve(
          dark: fluentDark,
          colorId: colorId,
          highContrast: highContrast,
        );
        return ClassicTokensScope(
          tokens: tokens,
          child: DefaultTextStyle(
            style: tokens.textStyle(),
            child: ListenableBuilder(
              listenable: Listenable.merge([
                _store,
                _edits,
                _notices,
                _batch,
                _appsStore,
                _draft,
                _multi,
                _pane,
                _zoom,
                _arrange,
                _menu,
                _statusLine,
              ]),
              builder: (context, _) {
                final connected = widget.manager.connected;
                final themePref =
                    widget.manager.uiPreferences.value.theme ?? 'system';
                final paneLoc = _pane.at;
                final paneOpen =
                    connected && paneLoc != null && widget.paneBuilder != null;
                final overlayPane = paneOpen && size.width <= 780;
                final paneW =
                    Localizations.localeOf(context).languageCode == 'en'
                        ? 384.0
                        : 368.0;

                return Focus(
                  key: _tokensChildKey,
                  focusNode: _shellFocusNode,
                  autofocus: true,
                  onKeyEvent: (_, event) {
                    if (event is KeyDownEvent &&
                        event.logicalKey == LogicalKeyboardKey.escape) {
                      return _handleEscapeKey();
                    }
                    return KeyEventResult.ignored;
                  },
                  child: ColoredBox(
                    color: tokens.desk,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            ClassicTopBar(
                              appWidth: size.width,
                              connected: connected,
                              store: _store,
                              themePreference: themePref,
                              activePaneKind: paneLoc?.kind,
                              customFrame: widget.customFrame,
                              zoomed: widget.zoomed,
                              maxHover: widget.maxHover,
                              maxPressed: widget.maxPressed,
                              titleBarKey: widget.titleBarKey,
                              leftHeaderKey: widget.leftHeaderKey,
                              endHeaderKey: widget.endHeaderKey,
                              minCaptionKey: widget.minCaptionKey,
                              maxCaptionKey: widget.maxCaptionKey,
                              closeCaptionKey: widget.closeCaptionKey,
                              compChipKey: _compChipKey,
                              feedbackChipKey: _feedChipKey,
                              settingsChipKey: _setChipKey,
                              onOpenHomepage: () => unawaited(_openHomepage()),
                              onOpenUpdate: () => _openManagerSettings('update'),
                              onTogglePane: (kind) {
                                if (paneLoc?.kind == kind) {
                                  _pane.closePane();
                                } else if (kind == 'comp') {
                                  _openComponents();
                                } else if (kind == 'feed') {
                                  _openFeedback();
                                } else if (kind == 'set') {
                                  _openManagerSettings();
                                }
                              },
                              onSelectTheme: (pref) =>
                                  unawaited(_setThemePreference(pref)),
                              onWindowCommand: widget.onWindowCommand,
                            ),
                            if (!connected)
                              Expanded(
                                child: widget.connectBuilder?.call(context) ??
                                    const SizedBox.shrink(),
                              )
                            else if (widget.activeEditor != null)
                              Expanded(child: widget.activeEditor!)
                            else ...[
                              ClassicHeadBar(
                                appWidth: size.width,
                                store: _store,
                                cardLook: _cardLook,
                                notices: _notices,
                                noticeHandlers: _noticeHandlers(),
                                statusController: _statusLine,
                                isPicking: _multi.isPicking,
                                layoutMenuOpen: _menu.isOpenFor(_layoutBtnKey),
                                arrangingWindows: _arrangingWindows,
                                layoutBtnKey: _layoutBtnKey,
                                onOpenLayoutMenu: () => _arrange.openLayoutMenu(
                                  context,
                                  _layoutBtnKey,
                                  _menu,
                                ),
                                onArrangeWindows: () =>
                                    unawaited(_arrangeWindows()),
                                onTogglePicking: () {
                                  if (_multi.isPicking) {
                                    if (_batch.changedKeys().isEmpty) {
                                      _multi.stopPicking();
                                    } else {
                                      _multi.selectAllToggle(
                                        checkUnsaved: true,
                                      );
                                    }
                                  } else {
                                    _zoom.zoomOut(quiet: false);
                                    _multi.start();
                                  }
                                },
                                onImportInstance: () => widget.onImportArchive != null
                                    ? unawaited(
                                        widget.onImportArchive!(
                                          _dialogContext,
                                          _host,
                                        ),
                                      )
                                    : unawaited(_pickAndImportInstance()),
                                onCancelImport: (jid) =>
                                    unawaited(_cancelJob(jid)),
                                onCreateInstance: _openCreateInstance,
                              ),
                              Expanded(
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.stretch,
                                  children: [
                                    Expanded(
                                      child: Stack(
                                        fit: StackFit.expand,
                                        children: [
                                          ClassicDeskView(
                                            key: _deskStateKey,
                                            store: _store,
                                            desk: _desk,
                                            cardLook: _cardLook,
                                            appsStore: _appsStore,
                                            draftController: _draft,
                                            multiController: _multi,
                                            paneController: _pane,
                                            zoomController: _zoom,
                                            arrangeController: _arrange,
                                            menuController: _menu,
                                            pageStateReady: _pageStateReady,
                                            windowActive: widget.windowActive,
                                            inDialog: _toasts.inDialog,
                                            openingPackage: _openingPkg,
                                            moreButtonKeys: _moreButtonKeys,
                                            liveStageBuilder:
                                                widget.liveStageBuilder != null
                                                    ? (ctx, inst, tile) =>
                                                        widget.liveStageBuilder!(
                                                          ctx,
                                                          inst,
                                                          tile,
                                                          _host,
                                                        )
                                                    : null,
                                            liveKeysBuilder:
                                                widget.liveKeysBuilder != null
                                                    ? (ctx, inst, tile) =>
                                                        widget.liveKeysBuilder!(
                                                          ctx,
                                                          inst,
                                                          tile,
                                                          _host,
                                                        )
                                                    : null,
                                            onCardAction: _handleCardAction,
                                            onOpenMore: (idx, key) =>
                                                _pane.togglePane(
                                              ClassicPaneLocation(
                                                kind: 'inst',
                                                id: idx,
                                              ),
                                            ),
                                            onOpenProxy: (idx) => _pane.openPane(
                                              ClassicPaneLocation(
                                                kind: 'inst',
                                                id: idx,
                                                page: 'proxy',
                                              ),
                                            ),
                                            onCopyAdb: (adb) =>
                                                unawaited(_copyText(adb)),
                                            onOpenApp: (idx, pkg) =>
                                                unawaited(_openApp(idx, pkg)),
                                            onPickApk: (idx) => unawaited(
                                              _pickApkAndInstall(idx),
                                            ),
                                            onCreateInstance:
                                                _openCreateInstance,
                                            onOpenCreateAll: (field) =>
                                                _pane.openPane(
                                              ClassicPaneLocation(
                                                kind: 'new',
                                                field: field,
                                              ),
                                            ),
                                            onFetchComponents: () =>
                                                _openComponentFetch(
                                              engine: 'next',
                                            ),
                                            onHelpComponents: _openComponents,
                                          ),
                                          ClassicMultiDock(
                                            appWidth: size.width,
                                            paneOpen: paneOpen,
                                            batchPaneOpen:
                                                paneLoc?.kind == 'batch',
                                            store: _store,
                                            cardLook: _cardLook,
                                            multi: _multi,
                                            onBoot: (indices, {required bare}) {
                                              for (final idx in indices) {
                                                unawaited(
                                                  _start(idx, bare: bare),
                                                );
                                              }
                                            },
                                            onStop: (indices) {
                                              for (final idx in indices) {
                                                unawaited(_stopSoon(idx));
                                              }
                                            },
                                            onOpenBatchPane: ({field}) =>
                                                _pane.togglePane(
                                              ClassicPaneLocation(
                                                kind: 'batch',
                                                field: field,
                                              ),
                                            ),
                                            onDeleteInstances: (indices) async {
                                              final l10n =
                                                  AppLocalizations.of(context);
                                              final failures =
                                                  <(String, String)>[];
                                              for (final idx in indices) {
                                                final name = ClassicFormat.label(
                                                  _store.instanceByIndex(idx) ??
                                                      {'index': idx},
                                                );
                                                try {
                                                  await _remove(idx);
                                                } catch (e) {
                                                  failures.add(
                                                    (name, e.toString()),
                                                  );
                                                }
                                              }
                                              if (!mounted) return;
                                              final doneCount = indices.length -
                                                  failures.length;
                                              if (failures.isEmpty) {
                                                _notices.tell(
                                                  l10n,
                                                  icon: 'trash',
                                                  title: l10n.clMultiDeleted(
                                                    doneCount,
                                                  ),
                                                );
                                              } else {
                                                _notices.tell(
                                                  l10n,
                                                  tone: 'err',
                                                  title: failures.length > 1
                                                      ? l10n.clMultiFailedMany(
                                                          failures.length,
                                                        )
                                                      : l10n.clMultiFailedOne(
                                                          failures.first.$1,
                                                        ),
                                                  text: [
                                                    if (failures.length > 1)
                                                      for (final f in failures)
                                                        '${f.$1}${ClassicFormat.colon(l10n)}${f.$2}'
                                                    else
                                                      failures.first.$2,
                                                    if (doneCount > 0)
                                                      l10n.clMultiDeleted(
                                                        doneCount,
                                                      ),
                                                  ].join('\n'),
                                                );
                                              }
                                            },
                                            onSaveBatch: () async {
                                              final l10n =
                                                  AppLocalizations.of(context);
                                              final res =
                                                  await _batch.saveAll(l10n);
                                              if (!mounted) return res.ok;
                                              if (res.title.isNotEmpty) {
                                                _notices.tell(
                                                  l10n,
                                                  tone: res.tone,
                                                  title: res.title,
                                                  text: res.text,
                                                  ms: res.ms,
                                                );
                                              }
                                              if (res.restartCandidates
                                                  .isNotEmpty) {
                                                _batch.askRestart(
                                                  l10n,
                                                  res.restartCandidates,
                                                  onRestart: (i) => unawaited(
                                                    _stop(i, force: false),
                                                  ),
                                                );
                                              }
                                              return res.ok;
                                            },
                                          ),
                                        ],
                                      ),
                                    ),
                                    if (paneOpen && !overlayPane)
                                      _ClassicPaneShell(
                                        width: paneW,
                                        margin: const EdgeInsets.fromLTRB(
                                          0,
                                          4,
                                          18,
                                          18,
                                        ),
                                        tokens: tokens,
                                        shadow: tokens.shadow2,
                                        disableAnim: disableAnim,
                                        child: widget.paneBuilder!(
                                          context,
                                          paneLoc,
                                          _host,
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ],
                          ],
                        ),
                        if (overlayPane)
                          Positioned(
                            top: 92,
                            right: 14,
                            bottom: 14,
                            width: math.min(paneW, size.width - 28),
                            child: _ClassicPaneShell(
                              width: math.min(paneW, size.width - 28),
                              margin: EdgeInsets.zero,
                              tokens: tokens,
                              shadow: tokens.shadow3,
                              disableAnim: disableAnim,
                              child: widget.paneBuilder!(
                                context,
                                paneLoc,
                                _host,
                              ),
                            ),
                          ),
                        if (connected)
                          ClassicStatusLinePopover(
                            appWidth: size.width,
                            store: _store,
                            cardLook: _cardLook,
                            notices: _notices,
                            handlers: _noticeHandlers(),
                            controller: _statusLine,
                          ),
                        ClassicMenuOverlay(controller: _menu),
                        if (!_toasts.inDialog)
                          ClassicToastOverlay(
                            controller: _toasts,
                            inDialog: false,
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        );
      },
    );
  }
}

class _ClassicPaneShell extends StatelessWidget {
  const _ClassicPaneShell({
    required this.width,
    required this.margin,
    required this.tokens,
    required this.shadow,
    required this.disableAnim,
    required this.child,
  });

  final double width;
  final EdgeInsets margin;
  final ClassicTokens tokens;
  final List<BoxShadow>? shadow;
  final bool disableAnim;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      margin: margin,
      decoration: BoxDecoration(
        color: tokens.panel,
        borderRadius: BorderRadius.circular(ClassicTokens.rPanel),
        boxShadow: shadow,
        border: tokens.highContrast
            ? Border.all(color: tokens.line2)
            : tokens.darkInnerBorder2 != null
                ? Border.all(color: tokens.darkInnerBorder2!)
                : null,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(ClassicTokens.rPanel),
        child: child,
      ),
    );
  }
}
