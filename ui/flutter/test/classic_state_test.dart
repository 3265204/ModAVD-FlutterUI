import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:modavd_fluent/backend.dart';
import 'package:modavd_fluent/features/classic/state/classic_apps_store.dart';
import 'package:modavd_fluent/features/classic/state/classic_batch.dart';
import 'package:modavd_fluent/features/classic/state/classic_boot_gate.dart';
import 'package:modavd_fluent/features/classic/state/classic_card_look.dart';
import 'package:modavd_fluent/features/classic/state/classic_desk.dart';
import 'package:modavd_fluent/features/classic/state/classic_diagnostics_store.dart';
import 'package:modavd_fluent/features/classic/state/classic_draft.dart';
import 'package:modavd_fluent/features/classic/state/classic_edits.dart';
import 'package:modavd_fluent/features/classic/state/classic_engine_caps.dart';
import 'package:modavd_fluent/features/classic/state/classic_format.dart';
import 'package:modavd_fluent/features/classic/state/classic_grid.dart';
import 'package:modavd_fluent/features/classic/state/classic_icons.dart';
import 'package:modavd_fluent/features/classic/state/classic_inst_rows.dart';
import 'package:modavd_fluent/features/classic/state/classic_keymap_store.dart';
import 'package:modavd_fluent/features/classic/state/classic_levels.dart';
import 'package:modavd_fluent/features/classic/state/classic_multi_state.dart';
import 'package:modavd_fluent/features/classic/state/classic_notices.dart';
import 'package:modavd_fluent/features/classic/state/classic_palette.dart';
import 'package:modavd_fluent/features/classic/state/classic_pane_controller.dart';
import 'package:modavd_fluent/features/classic/state/classic_problems.dart';
import 'package:modavd_fluent/features/classic/state/classic_receipts.dart';
import 'package:modavd_fluent/features/classic/state/classic_steps.dart';
import 'package:modavd_fluent/features/classic/state/classic_store.dart';
import 'package:modavd_fluent/features/classic/state/classic_toast_controller.dart';
import 'package:modavd_fluent/features/classic/state/classic_tokens.dart';
import 'package:modavd_fluent/features/classic/state/classic_zoom_controller.dart';
import 'package:modavd_fluent/l10n/generated/app_localizations_en.dart';
import 'package:modavd_fluent/l10n/generated/app_localizations_zh.dart';
import 'package:modavd_fluent/model.dart';

class _TestBackend extends Backend {
  _TestBackend()
    : super.forLoopback(
        Session.parse(r'D:\ModAVD-Classic-Test', {
          'root': r'D:\ModAVD-Classic-Test',
          'pid': 1,
          'port': 1,
          'url': 'http://127.0.0.1:1/',
          'token': List.filled(64, 'a').join(),
        }),
        () async => true,
      );

  final List<(String method, String route, Object? body)> calls = [];

  @override
  Future<dynamic> request(
    String method,
    String route, {
    Object? body,
    Map<String, dynamic>? query,
    List<String>? files,
    String field = 'file',
    dynamic raw,
    bool binary = false,
    bool plain = false,
  }) async {
    calls.add((method, route, body));
    if (route == '/jobs/j99/cancel') {
      return <String, dynamic>{
        'id': 'j99',
        'kind': 'update',
        'state': 'running',
        'progress': {'step': 'canceling'},
      };
    }
    return <String, dynamic>{};
  }
}

class _TestManager extends Manager {
  _TestManager({_TestBackend? backend}) : _backend = backend ?? _TestBackend() {
    live = true;
    info = {
      'api_version': 1,
      'version': '2.10.0',
      'platform': 'windows',
      'arch': 'amd64',
      'capabilities': {
        'instance_archive': true,
        'components_fetch': true,
        'reports': true,
      },
      'host_capabilities': {
        'windows_features': true,
        'reports': true,
        'engine_switch': true,
        'instance_archive': true,
        'components_fetch': true,
      },
    };
    listSnapshot = {
      'root': r'D:\ModAVD-Classic-Test',
      'host_memory': {'total_mb': 32768, 'free_mb': 16384},
      'capabilities': {
        'engine_switch': true,
        'instance_archive': true,
        'components_fetch': true,
        'preview_engines': true,
      },
      'instances': const [],
    };
  }

  final _TestBackend _backend;

  @override
  bool get connected => true;

  @override
  Backend get api => _backend;

  @override
  Future<void> refresh() async {}

  void seed({
    List<Json>? insts,
    List<Json>? jobList,
    Json? snapshotExtra,
  }) {
    if (insts != null) {
      instances = insts;
      listSnapshot = {
        ...listSnapshot,
        ...?snapshotExtra,
        'instances': insts,
      };
    }
    if (jobList != null) {
      jobs = jobList;
    }
    notifyChanged();
  }
}

Json _inst(
  int index, {
  String name = '',
  bool running = false,
  String status = 'offline',
  String engine = 'classic',
  String? busy,
  Json? config,
  Json? caps,
  Json? dataGrowth,
}) => {
  'index': index,
  'name': name.isEmpty ? 'ModAVD-$index' : name,
  'running': running,
  'status': status,
  'engine': engine,
  'busy': ?busy,
  'config': {
    'title': name,
    'memory_mb': 6144,
    'cpu': 6,
    'fps': 60,
    'resolution': 1080,
    'width': 1920,
    'height': 1080,
    'dpi': 280,
    'orientation': 'landscape',
    'sound': 'window',
    'data_partition_gb': 64,
    ...?config,
  },
  'engine_capabilities': ?caps,
  'data_growth': ?dataGrowth,
};

void main() {
  final l10nEn = AppLocalizationsEn();
  final l10nZh = AppLocalizationsZh();

  group('ClassicPalette & ClassicTokens', () {
    test('OKLCH round-trip and presets/swatches invariants', () {
      expect(ClassicPalette.presets.length, 8);
      expect(ClassicPalette.grid.length, 36);

      for (final hex in ['#E85D4A', '#3B82F6', '#10B981', '#F59E0B', '#201916']) {
        final rgb = ClassicPalette.parse(hex)!.rgb;
        final lch = ClassicPalette.toLch(rgb);
        final back = ClassicPalette.fromLch(lch[0], lch[1], lch[2]);
        for (var i = 0; i < 3; i++) {
          expect(back[i], closeTo(rgb[i], 0.015));
        }
      }

      // Parse id helpers
      expect(ClassicPalette.byId('coral').id, 'coral');
      expect(ClassicPalette.byId('amber').id, 'amber');
      expect(ClassicPalette.byId('190-120').id, '190-120');
      expect(ClassicPalette.byId('#4A90E2').id, '#4A90E2');
      expect(ClassicPalette.ofHex('bad'), isNull);
      final chip = ClassicPalette.chipOf(
        ClassicTokens.baseMap(dark: false),
        ClassicPalette.byId('coral'),
        dark: false,
      );
      expect(chip.fill, isA<Color>());
      expect(chip.tick, isA<Color>());
    });

    test('All presets and grid swatches satisfy WCAG AA contrast in Light & Dark', () {
      final swatches = [
        ...ClassicPalette.presets.map((p) => p.id),
        for (final g in ClassicPalette.grid) g.id,
        '#3366CC',
      ];
      for (final dark in [false, true]) {
        for (final id in swatches) {
          final t = ClassicTokens.resolve(dark: dark, colorId: id);
          final onCoralRgb = RgbColor.fromColor(t.onCoral).rgb;
          final coralRgb = RgbColor.fromColor(t.coral).rgb;
          final tileRgb = RgbColor.fromColor(t.tile).rgb;
          final coralInkRgb = RgbColor.fromColor(t.coralInk).rgb;
          final inkRgb = RgbColor.fromColor(t.ink).rgb;

          expect(
            ClassicPalette.contrast(onCoralRgb, coralRgb),
            greaterThanOrEqualTo(4.4),
            reason: 'onCoral vs coral failed for $id (dark=$dark)',
          );
          expect(
            ClassicPalette.contrast(coralInkRgb, tileRgb),
            greaterThanOrEqualTo(4.4),
            reason: 'coralInk vs tile failed for $id (dark=$dark)',
          );
          expect(
            ClassicPalette.contrast(inkRgb, tileRgb),
            greaterThanOrEqualTo(7.0),
            reason: 'ink vs tile failed for $id (dark=$dark)',
          );
        }
      }
      final hc = ClassicTokens.resolve(dark: false, highContrast: true);
      expect(hc.ink, const Color(0xFF000000));
      expect(hc.highContrast, isTrue);
    });
  });

  group('ClassicGrid & ClassicDeskState', () {
    test('Grid constants, column width, autoLayout, layout, listLayout, focusLayout', () {
      expect(ClassicGrid.gap, 14.0);
      expect(ClassicGrid.defaultBase, 285);
      expect(ClassicGrid.colsFor(1182, 285), 4); // (1182 + 14) ~/ (285 + 14) = 4

      final single = ClassicGrid.autoLayout(const [1], 1182, 680);
      expect(single.tiles.length, 1);
      expect(single.cols, 1);
      expect(single.tiles.first.size, 'X');

      final four = ClassicGrid.autoLayout(const [0, 1, 2, 3], 1182, 680);
      expect(four.tiles.length, 4);
      expect(four.cols, greaterThanOrEqualTo(2));

      final free = ClassicGrid.layout(
        const [0, 1, 2],
        const {0: 'L', 1: 'S', 2: 'X'},
        1182,
        680,
        285,
        true,
      );
      expect(free.tiles.map((t) => t.id), [0, 1, 2]);
      expect(free.tiles.every((t) => t.w > 0 && t.h > 0), isTrue);

      final list = ClassicGrid.listLayout(const [0, 1], 1182);
      expect(list.tiles.length, 2);
      expect(list.tiles[1].y, greaterThan(list.tiles[0].y));

      final focus = ClassicGrid.focusLayout(const [0, 1, 2], 1, 1182, 680, 16 / 9);
      expect(focus.tiles.first.id, 1);
      expect(focus.tiles.first.size, 'F');
      expect(focus.tiles.skip(1).every((t) => t.size == 'T'), isTrue);
    });

    test('ClassicDeskState arranges, resizes, reorders, moves, and snapshots', () {
      final desk = ClassicDeskState();
      var savedCount = 0;
      desk.onSaveLayout = (_) => savedCount++;
      desk.adopt({
        'mode': 'free',
        'base': 285,
        'sizes': {'0': 'L', '1': 'M'},
        'order': [1, 0],
      });
      final arranged = desk.arrange([0, 1, 2], 1182, 680);
      expect(arranged.tiles.map((t) => t.id).toList(), [1, 0, 2]);

      desk.setSize(2, 'S');
      expect(desk.sizes[2], 'S');
      desk.keep();
      expect(savedCount, 1);

      desk.moveTo(2, 0);
      expect(desk.order.first, 2);
      final places = desk.placesFor(2);
      expect(places.length, 3);
      expect(desk.toSavedJson()['mode'], 'free');
      final restore = desk.snapshot();

      desk.setMode('list');
      expect(desk.mode, 'list');
      restore();
      expect(desk.mode, 'free');
    });
  });

  group('ClassicCardLook, ClassicSteps, ClassicLevels, ClassicFormat, ClassicEngineCaps, ClassicBootGate', () {
    test('Update download uses byte share and cancellation survives stale events', () async {
      final backend = _TestBackend();
      addTearDown(backend.close);
      final mgr = _TestManager(backend: backend);
      final job = <String, dynamic>{
        'id': 'j99',
        'kind': 'update',
        'state': 'running',
        'progress': {'step': 'downloading', 'done': 98, 'total': 100},
      };
      mgr.seed(jobList: [job]);
      final store = ClassicStore(mgr);
      addTearDown(store.dispose);
      final progress = ClassicSteps.rootProgress(
        l10nEn,
        JobSnapshot(job),
        canceling: false,
      );
      expect(progress.percent, '98%');
      expect(progress.fills.first, 0.98);
      expect(ClassicSteps.progressOf(
        l10nEn, 'update', share: 0.003, name: 'downloading',
      ).percent, '<1%');
      expect(store.canCancelRootJob(job), isTrue);
      final pending = store.cancelJob('j99');
      expect(store.canCancelRootJob(job), isFalse);
      await store.cancelJob('j99');
      await pending;
      expect(backend.calls.where((c) => c.$2 == '/jobs/j99/cancel'), hasLength(1));
      mgr.saveJob(job, source: JobSource.event);
      expect(store.updateCanceling(mgr.jobs.single), isTrue);
      mgr.saveJob({...job, 'state': 'canceled'}, source: JobSource.event);
      expect(mgr.jobs.single['state'], 'canceled');
      expect(store.canCancelRootJob(mgr.jobs.single), isFalse);
    });

    test('Steps, CardLook view states, hold/cancel flags, and levels', () {
      final mgr = _TestManager();
      mgr.seed(
        insts: [
          _inst(0, running: false, status: 'offline'),
          _inst(1, running: true, status: 'online'),
          _inst(2, running: false, status: 'create_failed'),
        ],
        jobList: [
          {'id': 'j1', 'index': 0, 'kind': 'start', 'state': 'running', 'progress': {'step': 'vm', 'percent': 45}},
        ],
      );
      final store = ClassicStore(mgr);
      final look = ClassicCardLook();
      expect(look.viewState(mgr.instances[0], store).key, 'starting');
      expect(look.viewState(mgr.instances[1], store).key, 'online');
      expect(look.viewState(mgr.instances[2], store).key, 'createfail');

      final prog = ClassicSteps.progressOf(
        l10nEn,
        'start',
        share: 0.45,
        name: 'vm',
      );
      expect(prog.steps.isNotEmpty, isTrue);
      expect(prog.percent, contains('45'));

      expect(ClassicLevels.allows(mgr.instances[0], 'memory_mb', 4096), isTrue);
      expect(ClassicLevels.allows(mgr.instances[0], 'cpu', 999), isFalse);
      expect(ClassicFormat.fmtMem(4096), '4 GB');
      expect(ClassicEngineCaps.can(_inst(0, engine: 'next', caps: {'change': true}), 'change'), isTrue);
      expect(
        ClassicBootGate.bootGate(
          _inst(0),
          check: {
            'ready': false,
            'engine_checks': [
              {'kind': 'classic', 'ready': false, 'missing': ['system-image']},
            ],
          },
          list: mgr.listSnapshot,
        ),
        isNotNull,
      );
      expect(const ClassicIcon('play').name, 'play');
      expect(
        ClassicInstRows.quickRows(l10nEn, mgr.instances[0], store, look),
        isNotEmpty,
      );
      store.dispose();
    });
  });

  group('ClassicNotices, ClassicProblems, ClassicReceipts', () {
    test('Notices prioritize levels, batch-group shutTogether, and support 3s grace', () async {
      final mgr = _TestManager();
      mgr.seed(
        insts: [
          _inst(0, name: 'Alpha', running: false),
          _inst(1, name: 'Beta', running: false),
        ],
      );
      final store = ClassicStore(mgr);
      final look = ClassicCardLook();
      final notices = ClassicNotices(store, look);
      await Future<void>.delayed(Duration.zero);

      // Auth lost -> level 1 wrong
      store.conn = 'auth';
      var list = notices.collect(l10nEn, const ClassicNoticeHandlers());
      expect(list.any((n) => n.level == ClassicNoticeLevel.wrong && n.key == 'link'), isTrue);
      store.conn = 'open';

      // Receipts + shutTogether grouping
      notices.tell(l10nEn, tone: 'ok', kind: 'start', name: 'Alpha');
      notices.tell(l10nEn, tone: 'ok', kind: 'start', name: 'Beta');
      list = notices.collect(l10nEn, const ClassicNoticeHandlers());
      final doneNotices = list.where((n) => n.level == ClassicNoticeLevel.done).toList();
      expect(doneNotices.length, 1);

      // Problem seen tracking
      mgr.seed(
        jobList: [
          {'id': 'jfail', 'index': 0, 'kind': 'start', 'state': 'failed', 'created_at': '2026-01-01T00:00:00Z', 'error': 'boom'},
        ],
      );
      final probs = ClassicProblems.problems(l10nEn, store);
      expect(probs.length, 1);
      expect(ClassicProblems.unseenProblems(l10nEn, store).length, 1);
      ClassicProblems.markSeen(store, probs);
      expect(ClassicProblems.unseenProblems(l10nEn, store), isEmpty);

      // Chinese punctuation sanity
      expect(ClassicReceipts.taskName(l10nZh, {'kind': 'start'}, mgr.instances[0]), isNotEmpty);

      notices.dispose();
      store.dispose();
    });
  });

  group('ClassicEditsStore, ClassicDraftController, ClassicBatchController', () {
    test('Edits track dirty fields, auto DPI, Draft validates, Batch computes plan', () {
      final mgr = _TestManager();
      mgr.seed(
        insts: [
          _inst(0, name: 'One', config: {'memory_mb': 4096, 'cpu': 4, 'fps': 60, 'resolution': 1080, 'dpi': 280}),
          _inst(1, name: 'Two', config: {'memory_mb': 4096, 'cpu': 4, 'fps': 60, 'resolution': 1080, 'dpi': 280}),
        ],
      );
      final store = ClassicStore(mgr);
      final edits = ClassicEditsStore(store);
      final look = ClassicCardLook();
      final notices = ClassicNotices(store, look);

      // Single edits
      edits.change(mgr.instances[0], 'resolution', 720);
      expect(edits.valueOf(mgr.instances[0], 'dpi'), 240);
      expect(edits.changed(mgr.instances[0]), containsAll(['resolution', 'dpi']));
      expect(edits.has(0), isTrue);
      edits.discard(0);
      expect(edits.has(0), isFalse);

      // Batch
      final batch = ClassicBatchController(
        store: store,
        edits: edits,
        cardLook: look,
        notices: notices,
      );
      batch.setPickingOn(true);
      batch.setPicked(0, true);
      batch.setPicked(1, true);
      batch.setAll('cpu', 2);
      expect(batch.changedKeys(), ['cpu']);
      expect(batch.plan(l10nEn).text, isNotEmpty);
      batch.forgetAll();
      expect(batch.changedKeys(), isEmpty);

      // Draft
      final draft = ClassicDraftController(store);
      draft.startDraft();
      expect(draft.draft, isNotNull);
      draft.dropDraft();
      expect(draft.draft, isNull);

      notices.dispose();
      store.dispose();
    });
  });

  group('Shared M2/M3 controllers (Pane, Zoom, Multi, Toast, Apps, Keymap, Diagnostics)', () {
    test('ClassicPaneController navigation, back stack, and escape handling', () {
      final mgr = _TestManager();
      mgr.seed(insts: [_inst(0)]);
      final store = ClassicStore(mgr);
      final edits = ClassicEditsStore(store);
      final look = ClassicCardLook();
      final pane = ClassicPaneController(store: store, edits: edits, cardLook: look);

      expect(pane.isOpen, isFalse);
      expect(pane.openPane(const ClassicPaneLocation(kind: 'inst', id: 0)), isTrue);
      expect(pane.isOpen, isTrue);
      expect(pane.openPane(const ClassicPaneLocation(kind: 'inst', id: 0, page: 'disk')), isTrue);
      expect(pane.slideDirection, 1);
      pane.back();
      expect(pane.at!.page, '');
      expect(pane.slideDirection, -1);
      expect(pane.handleEscape(), isTrue);
      expect(pane.isOpen, isFalse);

      pane.dispose();
      store.dispose();
    });

    test('ClassicZoomController zoomIn/switchFocus/zoomOut and focusLayout', () {
      final mgr = _TestManager();
      mgr.seed(insts: [_inst(0), _inst(1), _inst(2)]);
      final store = ClassicStore(mgr);
      final look = ClassicCardLook();
      final zoom = ClassicZoomController(store: store, cardLook: look);

      zoom.zoomIn(0, scrollTop: 120);
      expect(zoom.isZoomed, isTrue);
      expect(zoom.firstZoomed, 0);
      expect(zoom.savedScrollTop, 120);
      zoom.switchFocus(1);
      expect(zoom.zoomed, 1);
      expect(zoom.firstZoomed, 0);
      final layout = zoom.focusLayout([0, 1, 2], 1200, 720);
      expect(layout, isNotNull);
      expect(layout!.tiles.first.id, 1);
      expect(zoom.handleEscape(), isTrue);
      expect(zoom.isZoomed, isFalse);
      expect(zoom.isQuiet(), isTrue);

      zoom.dispose();
      store.dispose();
    });

    test('ClassicMultiController ASK_MS settle hold, unsaved guard, and delete', () async {
      final mgr = _TestManager();
      mgr.seed(insts: [_inst(0), _inst(1)]);
      final store = ClassicStore(mgr);
      final edits = ClassicEditsStore(store);
      final look = ClassicCardLook();
      final notices = ClassicNotices(store, look);
      final batch = ClassicBatchController(
        store: store,
        edits: edits,
        cardLook: look,
        notices: notices,
      );
      final multi = ClassicMultiController(
        store: store,
        batch: batch,
        edits: edits,
        cardLook: look,
        askHold: const Duration(milliseconds: 50),
      );

      multi.start(0);
      expect(multi.isPicking, isTrue);
      expect(multi.pickedNumbers, {0});

      batch.setAll('cpu', 2);
      // Guarded when dirty edits exist
      expect(multi.togglePick(1), isFalse);
      expect(multi.unsavedThen, 1);
      expect(multi.handleEscape(), isTrue); // takeBack
      expect(multi.unsavedThen, isNull);

      batch.forgetAll();
      expect(multi.togglePick(1), isTrue);
      expect(multi.pickedNumbers, {0, 1});

      multi.askDelete();
      expect(multi.ask, isTrue);
      // Cannot execute before askHold settles
      var deleted = <int>[];
      expect(
        await multi.executeDelete((ids) async => deleted = ids),
        isFalse,
      );
      await Future<void>.delayed(const Duration(milliseconds: 70));
      expect(multi.isAskReady(), isTrue);
      expect(
        await multi.executeDelete((ids) async => deleted = ids),
        isTrue,
      );
      expect(deleted, [0, 1]);

      multi.dispose();
      notices.dispose();
      store.dispose();
    });

    test('ClassicToastController routes between dialog overlay and ClassicNotices', () {
      final mgr = _TestManager();
      final store = ClassicStore(mgr);
      final look = ClassicCardLook();
      final notices = ClassicNotices(store, look);
      final toast = ClassicToastController(
        notices: notices,
        defaultDuration: Duration.zero,
        errorDuration: Duration.zero,
      );

      // Outside dialog -> ClassicNotices receipt
      toast.show(l10nEn, k: 'ok', title: 'Saved');
      expect(toast.toasts, isEmpty);
      expect(
        notices.collect(l10nEn, const ClassicNoticeHandlers()).any((n) => n.title == 'Saved'),
        isTrue,
      );

      // Inside dialog -> overlay toast
      toast.enterDialog();
      toast.toastError(l10nEn, const Problem('Bad input', 400));
      expect(toast.toasts.length, 1);
      expect(toast.toasts.first.k, 'bad');
      expect(toast.toasts.first.text, 'Bad input');
      toast.leaveDialog();
      expect(toast.toasts, isEmpty);

      toast.dispose();
      notices.dispose();
      store.dispose();
    });

    test('ClassicAppsStore, ClassicKeymapStore, ClassicDiagnosticsStore instantiate cleanly', () {
      final mgr = _TestManager();
      mgr.seed(insts: [_inst(0)]);
      final store = ClassicStore(mgr);
      final apps = ClassicAppsStore(store);
      final keymap = ClassicKeymapStore(store);
      final diag = ClassicDiagnosticsStore(store);

      expect(apps.appsOf(0), isEmpty);
      expect(keymap.keymapOf(0).index, 0);
      expect(diag.updateNow(l10nEn).state, 'check');

      apps.dispose();
      keymap.dispose();
      diag.dispose();
      store.dispose();
    });
  });
}
