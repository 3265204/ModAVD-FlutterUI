import 'dart:async';

import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

import '../../../backend.dart';
import '../../../domain/ccd_affinity.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../instances/ccd_panel.dart' show ccdChoices;
import '../state/classic_engine_caps.dart';
import '../state/classic_format.dart';
import '../state/classic_grid.dart';
import '../state/classic_inst_rows.dart';
import '../state/classic_levels.dart';
import '../state/classic_pane_controller.dart';
import '../state/classic_tokens.dart';
import 'classic_archive_dialog.dart';
import 'classic_pane_model.dart';
import 'classic_pane_parts.dart';

/// Shared cache for `/host-gpus` & `/frame-generation` (`pane-settings.js`).
class _HostGpuAndFrameCache extends ChangeNotifier {
  _HostGpuAndFrameCache._();
  static final _HostGpuAndFrameCache instance = _HostGpuAndFrameCache._();

  bool gpuLoaded = false;
  bool gpuBackend = true;
  bool gpuFailed = false;
  String gpuError = '';
  List<({String key, String name})> gpuDevices = const [];

  String fgOf = '';
  Map<String, ({bool available, String reason})> fgCaps = const {};

  Future<void> ensureGpus(Backend? api) async {
    if (gpuLoaded || api == null) return;
    try {
      final raw = await api.getHostGpus();
      if (raw['supported'] == true) {
        gpuBackend = true;
        gpuFailed = false;
        gpuError = val(raw['error']).trim();
        final list = <({String key, String name})>[];
        if (raw['devices'] is List) {
          for (final item in raw['devices'] as List) {
            if (item is Map) {
              final k = val(item['key']);
              final n = val(item['name']);
              if (k.isNotEmpty) list.add((key: k, name: n.isNotEmpty ? n : k));
            }
          }
        }
        gpuDevices = list;
      } else {
        gpuBackend = false;
        gpuFailed = true;
        gpuError = '';
      }
    } catch (_) {
      gpuFailed = true;
      gpuError = '';
    } finally {
      gpuLoaded = true;
      notifyListeners();
    }
  }

  Future<void> ensureFrameGen(Backend? api, String here) async {
    if (api == null || here.isEmpty || fgOf == here) return;
    fgOf = here;
    fgCaps = const {};
    try {
      final raw = await api.getFrameGenCapabilities();
      final caps = <String, ({bool available, String reason})>{};
      final items = obj(
        raw['capabilities'] ?? raw['methods'] ?? raw['runtimes'] ?? raw,
      );
      for (final entry in items.entries) {
        final m = obj(entry.value);
        if (m.containsKey('available') || m.containsKey('supported')) {
          caps[entry.key] = (
            available: (m['available'] ?? m['supported']) == true,
            reason: val(m['reason']),
          );
        }
      }
      fgCaps = caps;
    } catch (_) {
      fgCaps = const {};
    } finally {
      notifyListeners();
    }
  }
}

/// Primary instance settings pane (`pane-settings.js`).
class ClassicPaneSettings extends StatefulWidget {
  const ClassicPaneSettings({super.key, required this.svc, required this.inst});

  final ClassicPaneServices svc;
  final Json inst;

  @override
  State<ClassicPaneSettings> createState() => _ClassicPaneSettingsState();
}

class _ClassicPaneSettingsState extends State<ClassicPaneSettings> {
  static final Map<int, ({String value, String was})> _unsentNames = {};

  final TextEditingController _titleCtrl = TextEditingController();
  final TextEditingController _wCtrl = TextEditingController();
  final TextEditingController _hCtrl = TextEditingController();
  final FocusNode _titleFocus = FocusNode();
  final Map<String, GlobalKey> _fieldKeys = {
    'memory_mb': GlobalKey(),
    'cpu': GlobalKey(),
    'fps': GlobalKey(),
    'host_gpu': GlobalKey(),
    'ccd_affinity': GlobalKey(),
    'resolution': GlobalKey(),
    'dpi': GlobalKey(),
    'orientation': GlobalKey(),
    'sound': GlobalKey(),
    'app_keepalive': GlobalKey(),
    'smart_memory_optimization': GlobalKey(),
    'show_window_fps': GlobalKey(),
    'diagnostics': GlobalKey(),
    'frame_generation': GlobalKey(),
    'frame_multiplier': GlobalKey(),
    'super_resolution': GlobalKey(),
    'next_translator': GlobalKey(),
    'graphics_backend': GlobalKey(),
    'next_installer': GlobalKey(),
    'delete': GlobalKey(),
  };

  bool _editingTitle = false;
  String? _sentTitle;
  String _asking = ''; // '' | 'diag' | 'force' | 'del'
  String _working = ''; // '' | 'diag' | 'del'
  int _diagFiles = 0;
  int _diagBytes = 0;
  bool? _bossKeys;
  String _scheme = '';

  int get _index => widget.inst['index'] as int;

  @override
  void initState() {
    super.initState();
    _titleFocus.addListener(_onTitleFocusChanged);
    _syncDimensions();
    _HostGpuAndFrameCache.instance.addListener(_onExtra);
    ClassicModelCache.instance.addListener(_onExtra);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(_readMore());
      if (widget.svc.store.components == null) {
        unawaited(widget.svc.diagnostics.loadDiagnostics().catchError((_) {}));
      }
    });
  }

  @override
  void didUpdateWidget(covariant ClassicPaneSettings oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.inst['index'] != widget.inst['index']) {
      _editingTitle = false;
      _sentTitle = null;
      _asking = '';
      _working = '';
      _scheme = '';
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unawaited(_readMore());
      });
    }
    _syncDimensions();
  }

  @override
  void dispose() {
    if (_editingTitle) {
      unawaited(_commitTitle(refocus: false));
    }
    _titleFocus.removeListener(_onTitleFocusChanged);
    _HostGpuAndFrameCache.instance.removeListener(_onExtra);
    ClassicModelCache.instance.removeListener(_onExtra);
    _titleCtrl.dispose();
    _wCtrl.dispose();
    _hCtrl.dispose();
    _titleFocus.dispose();
    super.dispose();
  }

  void _onExtra() {
    if (!mounted) return;
    if (SchedulerBinding.instance.schedulerPhase ==
        SchedulerPhase.persistentCallbacks) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() {});
      });
      return;
    }
    setState(() {});
  }

  void _onTitleFocusChanged() {
    if (!_titleFocus.hasFocus && _editingTitle) {
      unawaited(_commitTitle(refocus: false));
    }
  }

  Future<void> _readMore() async {
    final store = widget.svc.store;
    final api = store.api;
    final inst = widget.inst;
    if (api == null) return;

    final futures = <Future<void>>[];
    if (store.list?['keymap_supported'] == true &&
        ClassicEngineCaps.can(inst, 'keymap')) {
      futures.add(
        api.getKeymap(_index).then((x) {
          if (!mounted) return;
          final profiles = rows(x['profiles']);
          final activeId = val(x['activeProfileId']);
          String? activeName;
          if (x['enabled'] != false) {
            for (final p in profiles) {
              if (val(p['id']) == activeId) {
                activeName = val(p['name']);
                break;
              }
            }
          }
          setState(() => _scheme = activeName ?? '');
        }).catchError((_) {}),
      );
    }
    if (_bossKeys == null) {
      futures.add(
        api.getBossKeys().then((x) {
          if (mounted) setState(() => _bossKeys = x['supported'] == true);
        }).catchError((_) {}),
      );
    }
    if (store.info?['host_gpu_supported'] == true ||
        store.hostCan('host_gpu', false)) {
      futures.add(_HostGpuAndFrameCache.instance.ensureGpus(api));
    }
    final cfg = obj(inst['config']);
    if (cfg['graphics_backend'] is String ||
        (val(cfg['device_profile']).isNotEmpty &&
            ClassicModelCache.instance.modelName(inst) == null)) {
      futures.add(ClassicModelCache.instance.ensureLoaded(api, _index));
    }
    if (futures.isNotEmpty) {
      await Future.wait(futures);
      if (mounted) setState(() {});
    }
  }

  void _syncDimensions() {
    final w = val(widget.svc.edits.valueOf(widget.inst, 'width'));
    final h = val(widget.svc.edits.valueOf(widget.inst, 'height'));
    if (_wCtrl.text != w) _wCtrl.text = w;
    if (_hCtrl.text != h) _hCtrl.text = h;
  }

  void _startEditTitle() {
    final own = ClassicFormat.ownTitle(widget.inst);
    final kept = _unsentNames[_index];
    _titleCtrl.text = (kept != null && kept.was == own) ? kept.value : own;
    setState(() => _editingTitle = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _titleFocus.requestFocus();
        _titleCtrl.selection = TextSelection(
          baseOffset: 0,
          extentOffset: _titleCtrl.text.length,
        );
      }
    });
  }

  Future<void> _commitTitle({bool refocus = true}) async {
    if (!_editingTitle || _working.isNotEmpty) return;
    final l10n = AppLocalizations.of(context);
    final value = _titleCtrl.text.trim();
    final own = ClassicFormat.ownTitle(widget.inst);
    setState(() => _editingTitle = false);
    _unsentNames.remove(_index);
    if (value == own) return;
    setState(
      () => _sentTitle = value.isNotEmpty ? value : ClassicFormat.defaultName(_index),
    );
    try {
      await widget.svc.edits.patch(_index, {'title': value});
    } catch (e) {
      _unsentNames[_index] = (value: value, was: own);
      if (mounted) widget.svc.toasts.toastError(l10n, e);
    } finally {
      if (mounted) setState(() => _sentTitle = null);
    }
  }

  Future<void> _setDiagnostics(bool on, {bool sure = false}) async {
    if (_working.isNotEmpty) return;
    final l10n = AppLocalizations.of(context);
    final api = widget.svc.store.api;
    if (api == null) return;
    setState(() => _working = 'diag');
    try {
      if (!on && !sure) {
        final logs = await api.getDiagnosticsPreview(_index);
        final files = logs['files'];
        final bytes = logs['bytes'];
        if (logs['index'] != _index ||
            files is! int ||
            files < 0 ||
            bytes is! num ||
            bytes < 0) {
          throw Problem(l10n.clSetDiagBad);
        }
        if (files > 0) {
          if (mounted) {
            setState(() {
              _diagFiles = files;
              _diagBytes = bytes.toInt();
              _asking = 'diag';
            });
          }
          return;
        }
      }
      final r = await widget.svc.edits.patch(_index, {'diagnostics': on});
      if (!mounted) return;
      if (sure) setState(() => _asking = '');
      final cleaned = obj(r['diagnostics_cleanup']);
      final cleanedFiles = cleaned['files'];
      final cleanedBytes = cleaned['bytes'];
      final warnings = r['warnings'] is List
          ? (r['warnings'] as List).whereType<String>().join('\n')
          : '';
      if (!on) {
        widget.svc.toasts.show(
          l10n,
          k: 'ok',
          title: (cleanedFiles is int && cleanedFiles > 0)
              ? l10n.clSetDiagDone(ClassicFormat.fmtBytes(cleanedBytes as num?))
              : l10n.clSetDiagOff,
          text: warnings,
        );
      } else if (warnings.isNotEmpty) {
        widget.svc.toasts.show(
          l10n,
          k: 'warn',
          title: l10n.clSaveOk,
          text: warnings,
        );
      }
    } catch (e) {
      if (mounted) widget.svc.toasts.toastError(l10n, e);
    } finally {
      if (mounted) setState(() => _working = '');
    }
  }

  Future<void> _remove() async {
    if (_working.isNotEmpty) return;
    final l10n = AppLocalizations.of(context);
    final was = ClassicFormat.label(widget.inst);
    setState(() => _working = 'del');
    try {
      await widget.svc.actions.removeInstance(_index);
      if (mounted) {
        widget.svc.toasts.show(
          l10n,
          k: 'ok',
          icon: 'trash',
          title: l10n.clDoneDeleted(was),
        );
      }
    } catch (e) {
      if (mounted) widget.svc.toasts.toastError(l10n, e);
    } finally {
      if (mounted) setState(() => _working = '');
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = ClassicTokensScope.of(context);
    final store = widget.svc.store;
    final edits = widget.svc.edits;
    final inst = widget.inst;
    final cfg = obj(inst['config']);
    final free = ClassicEngineCaps.can(inst, 'change');
    final nextEngine = inst['engine'] == 'next';
    final ccd = nextEngine ? CCDSetting.read(cfg) : null;
    final ccdValue = val(edits.valueOf(inst, 'ccd_affinity'));
    final edited = edits.changed(inst);
    final marks = inst['running'] == true ? edited.toSet() : <String>{};

    final memVal = edits.valueOf(inst, 'memory_mb') as int?;
    final cpuVal = edits.valueOf(inst, 'cpu') as int?;
    final fpsVal = edits.valueOf(inst, 'fps') as int?;
    final resVal = edits.valueOf(inst, 'resolution');
    final dpiVal = edits.valueOf(inst, 'dpi') as int?;
    final oriVal = val(edits.valueOf(inst, 'orientation'));
    final soundVal = val(edits.valueOf(inst, 'sound'));
    final gpuVal = val(edits.valueOf(inst, 'host_gpu'));
    final fgVal = val(edits.valueOf(inst, 'frame_generation'));
    final fmVal = edits.valueOf(inst, 'frame_multiplier') as int? ?? 2;
    final srVal = val(edits.valueOf(inst, 'super_resolution'));

    String laterTag(String key, [String? tag]) =>
        marks.contains(key) ? (tag ?? l10n.clSaveTagNext) : '';

    final displayName = _sentTitle ?? ClassicFormat.label(inst);
    final customHead = Container(
      constraints: const BoxConstraints(minHeight: 52),
      padding: EdgeInsets.fromLTRB(_editingTitle ? 11 : 20, 10, 10, 2),
      child: Row(
        children: [
          Expanded(
            child: _editingTitle
                ? Row(
                    children: [
                      Expanded(
                        child: ClassicTextBox(
                          controller: _titleCtrl,
                          focusNode: _titleFocus,
                          placeholder: ClassicFormat.defaultName(_index),
                          maxLength: 40,
                          onSubmitted: (_) => unawaited(_commitTitle()),
                        ),
                      ),
                      const SizedBox(width: 6),
                      ClassicIconButton(
                        iconName: 'check',
                        tooltip: l10n.clActSave,
                        size: 30,
                        iconSize: 15,
                        onTap: () => unawaited(_commitTitle()),
                      ),
                    ],
                  )
                : Align(
                    alignment: Alignment.centerLeft,
                    child: GestureDetector(
                      onTap: free ? _startEditTitle : null,
                      child: MouseRegion(
                        cursor: free ? SystemMouseCursors.click : MouseCursor.defer,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Flexible(
                              child: Text(
                                displayName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: tokens.textStyle(
                                  size: 17,
                                  height: 2,
                                  weight: FontWeight.w600,
                                  color: tokens.ink,
                                ),
                              ),
                            ),
                            if (free)
                              ClassicIconButton(
                                iconName: 'pen',
                                tooltip: l10n.clActRename,
                                size: 28,
                                iconSize: 15,
                                onTap: _startEditTitle,
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
          ),
          if (!_editingTitle) ...[
            const SizedBox(width: 4),
            ClassicIconButton(
              iconName: 'x',
              tooltip: l10n.close,
              size: 34,
              iconSize: 18,
              onTap: widget.svc.pane.closePane,
            ),
          ],
        ],
      ),
    );

    final quickEntries = ClassicInstRows.quickRows(
      l10n,
      inst,
      store,
      widget.svc.cardLook,
      isSwitchingWindow: widget.svc.actions.isSwitchingWindow(_index),
    );

    String sizeLabel(String sz) => switch (sz) {
      'S' => l10n.clSizeS,
      'M' => l10n.clSizeM,
      'L' => l10n.clSizeL,
      'X' => l10n.clSizeX,
      _ => sz,
    };

    final showCardSizes = store.desk.mode != 'list' &&
        widget.svc.callbacks.onResizeCard != null;

    final gpuCache = _HostGpuAndFrameCache.instance;
    final gpuCapable =
        (store.info?['host_gpu_supported'] == true ||
            store.hostCan('host_gpu', false)) &&
        gpuCache.gpuBackend;
    final showHostGpu = free && gpuCapable;

    final showKeepalive = free && ClassicEngineCaps.can(inst, 'appKeepalive');
    final showSmartMem = free &&
        nextEngine &&
        ClassicEngineCaps.engineCapsOf(inst)?['smart_memory_optimization'] ==
            true;
    final showWinFps = free &&
        nextEngine &&
        ClassicEngineCaps.declares(inst, 'window_fps') &&
        cfg['show_window_fps'] is bool;
    final showDiagnostics = free && ClassicEngineCaps.can(inst, 'diagnostics');
    if (_asking == 'diag' && !(showDiagnostics && inst['diagnostics'] == true)) {
      _asking = '';
    }
    final showRunSection =
        showKeepalive || showSmartMem || showWinFps || showDiagnostics;

    final runtimes = widget.svc.diagnostics.frameRuntimes;
    final pictured = free &&
        nextEngine &&
        cfg['frame_generation'] is String &&
        runtimes.isNotEmpty;
    if (pictured) {
      final here = [
        for (final x in runtimes)
          if (x['ready'] == true && x['id'] != 'fsr')
            '${val(x['id'])}${val(x['version'])}',
      ].join(' ');
      if (runtimes.any(
        (x) => x['id'] == fgVal && x['ready'] == true && x['id'] != 'fsr',
      )) {
        unawaited(gpuCache.ensureFrameGen(store.api, here));
      }
    }

    final schemeVal = _scheme.isNotEmpty ? _scheme : l10n.clValDisabled;
    final moreEntries = ClassicInstRows.moreRows(
      l10n,
      inst,
      store,
      edits,
      widget.svc.cardLook,
      scheme: schemeVal,
      model: ClassicModelCache.instance.modelName(inst, l10n: l10n) ?? '',
      bossSupported: _bossKeys == true,
    );
    final systemEntries = ClassicInstRows.systemRows(l10n, inst, store);

    final openGL = ClassicModelCache.instance.cached(_index)?.openglAvailable ?? false;
    final backends = [
      for (final x in (ClassicEngineCaps.engineCapsOf(inst)?['graphics_backends']
              as List? ??
          const []))
        if (x is String &&
            (x != 'opengl' || openGL || x == cfg['graphics_backend']))
          x,
    ];
    final showTrans = free &&
        const {'auto', 'google', 'digitalis'}.contains(cfg['next_translator']);
    final showGfx = free &&
        cfg['graphics_backend'] is String &&
        backends.length > 1;
    final showInstaller = free && cfg['next_installer'] is String;

    final powerSpec = ClassicInstRows.powerRow(
      l10n,
      inst,
      store,
      widget.svc.cardLook,
    );
    final showPower = ClassicEngineCaps.declares(inst, 'force_stop');
    final canForce =
        powerSpec.force && !powerSpec.disabled && showPower;
    if (_asking == 'force' && !canForce) {
      _asking = '';
    }
    final gone = ClassicInstRows.removal(
      l10n,
      inst,
      store,
      widget.svc.cardLook,
    );

    return ClassicPaneScaffold(
      svc: widget.svc,
      customHead: customHead,
      fieldKeys: _fieldKeys,
      onFieldFocus: (field) {
        if (field == 'delete') {
          setState(() => _asking = 'del');
        }
      },
      onEscape: () {
        if (_editingTitle) {
          _unsentNames.remove(_index);
          setState(() => _editingTitle = false);
          return true;
        }
        if (_asking.isNotEmpty) {
          if (_working != 'del') {
            setState(() => _asking = '');
          }
          return true;
        }
        return false;
      },
      foot: ClassicSaveBar(svc: widget.svc, inst: inst),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (quickEntries.isNotEmpty)
            ClassicQuickGrid(
              entries: quickEntries,
              onTap: (entry) {
                if (entry.page != null) {
                  widget.svc.pane.openPane(
                    ClassicPaneLocation(
                      kind: 'inst',
                      id: _index,
                      page: entry.page!,
                    ),
                  );
                } else if (entry.act != null) {
                  widget.svc.actions.executeCardAction(
                    context,
                    _index,
                    entry.act!,
                  );
                }
              },
            ),
          if (showCardSizes)
            ClassicSection(
              title: l10n.clSizeTitle,
              children: [
                ClassicRadios<String>(
                  value: store.desk.sizeOf(_index),
                  options: [
                    for (final sz in ClassicGrid.sizes)
                      ClassicRadioOption(value: sz, label: sizeLabel(sz)),
                  ],
                  onChanged: (sz) =>
                      widget.svc.callbacks.onResizeCard?.call(_index, sz),
                ),
              ],
            ),
          if (free) ...[
            ClassicSection(
              title: l10n.clSetPerf,
              children: [
                KeyedSubtree(
                  key: _fieldKeys['memory_mb'],
                  child: ClassicLine(
                    name: l10n.clSetMem,
                    even: true,
                    later: laterTag('memory_mb'),
                    control: ClassicChoice<int>(
                      value: memVal,
                      groups: _groupsToChoice(
                        ClassicLevels.groupsOf(l10n, [inst], 'memory_mb', memVal),
                      ),
                      onChanged: (v) => edits.change(inst, 'memory_mb', v),
                    ),
                  ),
                ),
                KeyedSubtree(
                  key: _fieldKeys['cpu'],
                  child: ClassicLine(
                    name: l10n.clSetCpu,
                    even: true,
                    later: laterTag('cpu'),
                    showDivider: true,
                    control: ClassicChoice<int>(
                      value: cpuVal,
                      groups: _groupsToChoice(
                        ClassicLevels.groupsOf(l10n, [inst], 'cpu', cpuVal),
                      ),
                      onChanged: (v) => edits.change(inst, 'cpu', v),
                    ),
                  ),
                ),
                KeyedSubtree(
                  key: _fieldKeys['fps'],
                  child: ClassicLine(
                    name: l10n.clSetFps,
                    even: true,
                    later: laterTag('fps'),
                    showDivider: true,
                    control: ClassicChoice<int>(
                      value: fpsVal,
                      placeholder: l10n.clSetFpsBad,
                      invalid: fpsVal == null,
                      groups: _groupsToChoice(
                        ClassicLevels.groupsOf(l10n, [inst], 'fps', fpsVal),
                      ),
                      onChanged: (v) => edits.change(inst, 'fps', v),
                    ),
                  ),
                ),
                if (cfg['fps_invalid'] == true && !edited.contains('fps'))
                  ClassicTip(l10n.clSetFpsBad, tone: 'bad'),
                if (ccd != null)
                  KeyedSubtree(
                    key: _fieldKeys['ccd_affinity'],
                    child: ClassicLine(
                      name: l10n.ccdAffinity,
                      stacked: true,
                      note: ccd.groups.length < 2
                          ? l10n.ccdUnavailable
                          : l10n.ccdHint,
                      later: ccd.mode == 'auto' || ccdValue == 'auto'
                          ? laterTag('ccd_affinity')
                          : '',
                      showDivider: true,
                      control: ClassicChoice<String>(
                        value: ccdValue,
                        maxWidth: double.infinity,
                        groups: [
                          ClassicChoiceGroup(
                            items: [
                              for (final e in ccdChoices(
                                l10n,
                                ccd,
                                ccdValue,
                              ).entries)
                                ClassicChoiceItem(value: e.key, label: e.value),
                            ],
                          ),
                        ],
                        onChanged: (v) => edits.change(inst, 'ccd_affinity', v),
                      ),
                    ),
                  ),
                if (showHostGpu) _buildHostGpuLine(l10n, inst, gpuVal, laterTag('host_gpu')),
              ],
            ),
            ClassicSection(
              title: l10n.clSetDisp,
              children: [
                KeyedSubtree(
                  key: _fieldKeys['resolution'],
                  child: ClassicLine(
                    name: l10n.clSetRes,
                    even: true,
                    later: laterTag('resolution'),
                    control: ClassicRadios<String>(
                      value: '$resVal',
                      compact: true,
                      options: [
                        for (final r in ClassicLevels.resolutions)
                          ClassicRadioOption(value: r.$1, label: r.$2),
                        ClassicRadioOption(value: '0', label: l10n.clSetCustom),
                      ],
                      onChanged: (v) =>
                          edits.change(inst, 'resolution', int.parse(v)),
                    ),
                  ),
                ),
                if (resVal == 0)
                  ClassicDisplayDimensions(
                    widthController: _wCtrl,
                    heightController: _hCtrl,
                    bad: edits.displayBad(inst),
                    onWidthChanged: (w) => edits.change(inst, 'width', w),
                    onHeightChanged: (h) => edits.change(inst, 'height', h),
                  ),
                KeyedSubtree(
                  key: _fieldKeys['dpi'],
                  child: ClassicLine(
                    name: l10n.clSetDpi,
                    even: true,
                    later: laterTag('dpi'),
                    showDivider: true,
                    control: ClassicChoice<int>(
                      value: dpiVal,
                      groups: _groupsToChoice(
                        ClassicLevels.densities(dpiVal, inst: inst),
                      ),
                      onChanged: (v) => edits.change(inst, 'dpi', v),
                    ),
                  ),
                ),
                KeyedSubtree(
                  key: _fieldKeys['orientation'],
                  child: ClassicLine(
                    name: l10n.clSetDir,
                    even: true,
                    later: laterTag('orientation'),
                    showDivider: true,
                    control: ClassicRadios<String>(
                      value: oriVal,
                      options: [
                        for (final d in ClassicLevels.directions(l10n))
                          ClassicRadioOption(value: d.$1, label: d.$2),
                      ],
                      onChanged: (v) => edits.change(inst, 'orientation', v),
                    ),
                  ),
                ),
                if (edited.any((k) => k == 'resolution' || k == 'width' || k == 'height'))
                  ClassicTip(l10n.clSetResTip),
              ],
            ),
            ClassicSection(
              title: l10n.clSetSnd,
              trailing: laterTag('sound').isNotEmpty
                  ? _SectionLaterPill(text: laterTag('sound'))
                  : null,
              children: [
                KeyedSubtree(
                  key: _fieldKeys['sound'],
                  child: ClassicRadios<String>(
                    value: soundVal,
                    options: [
                      ClassicRadioOption(value: 'always', label: l10n.clSetSndOn),
                      ClassicRadioOption(value: 'window', label: l10n.clSetSndWin),
                      ClassicRadioOption(value: 'off', label: l10n.clSetSndOff),
                    ],
                    onChanged: (v) => edits.change(inst, 'sound', v),
                  ),
                ),
                if (soundVal == 'window') ClassicTip(l10n.clSetSndTip),
              ],
            ),
            if (showRunSection)
              ClassicSection(
                title: l10n.clSetRun,
                children: [
                  if (showKeepalive)
                    KeyedSubtree(
                      key: _fieldKeys['app_keepalive'],
                      child: ClassicLine(
                        name: l10n.clSetKeep,
                        note: l10n.clSetKeepNote,
                        later: laterTag('app_keepalive'),
                        control: ClassicSwitch(
                          value: edits.valueOf(inst, 'app_keepalive') == true,
                          onChanged: (v) =>
                              edits.change(inst, 'app_keepalive', v),
                        ),
                      ),
                    ),
                  if (showSmartMem)
                    KeyedSubtree(
                      key: _fieldKeys['smart_memory_optimization'],
                      child: ClassicLine(
                        name: l10n.clSetSmart,
                        note: l10n.clSetSmartNote,
                        showDivider: showKeepalive,
                        control: ClassicSwitch(
                          value:
                              edits.valueOf(inst, 'smart_memory_optimization') ==
                              true,
                          onChanged: (v) => edits.change(
                            inst,
                            'smart_memory_optimization',
                            v,
                          ),
                        ),
                      ),
                    ),
                  if (showWinFps)
                    KeyedSubtree(
                      key: _fieldKeys['show_window_fps'],
                      child: ClassicLine(
                        name: l10n.clSetShowFps,
                        later: laterTag('show_window_fps', l10n.clSaveTagWin),
                        showDivider: showKeepalive || showSmartMem,
                        control: ClassicSwitch(
                          value: edits.valueOf(inst, 'show_window_fps') == true,
                          onChanged: (v) =>
                              edits.change(inst, 'show_window_fps', v),
                        ),
                      ),
                    ),
                  if (showDiagnostics)
                    KeyedSubtree(
                      key: _fieldKeys['diagnostics'],
                      child: ClassicLine(
                        name: l10n.clSetDiag,
                        note: l10n.clSetDiagNote,
                        showDivider:
                            showKeepalive || showSmartMem || showWinFps,
                        control: ClassicSwitch(
                          value: inst['diagnostics'] == true,
                          disabled: _working == 'diag',
                          onChanged: (on) => unawaited(_setDiagnostics(on)),
                        ),
                      ),
                    ),
                  if (_asking == 'diag')
                    ClassicQuestion(
                      text: l10n.clSetDiagAsk(
                        _diagFiles,
                        ClassicFormat.fmtBytes(_diagBytes),
                      ),
                      yesLabel: l10n.clSetDiagYes,
                      disabled: _working.isNotEmpty,
                      onCancel: () => setState(() => _asking = ''),
                      onConfirm: () =>
                          unawaited(_setDiagnostics(false, sure: true)),
                    ),
                ],
              ),
            if (pictured)
              _buildPictureSection(
                l10n,
                inst,
                runtimes,
                fgVal,
                fmVal,
                srVal,
                laterTag,
              ),
          ],
          if (moreEntries.isNotEmpty)
            ClassicSection(
              title: l10n.clActMore,
              children: [
                for (var k = 0; k < moreEntries.length; k++)
                  ClassicEntryRow(
                    iconName: moreEntries[k].icon,
                    label: moreEntries[k].label,
                    value: moreEntries[k].value,
                    note: moreEntries[k].note,
                    dirty: moreEntries[k].dirty,
                    disabled: moreEntries[k].disabled,
                    tooltip: moreEntries[k].title,
                    showDivider: k > 0,
                    onTap: () {
                      final entry = moreEntries[k];
                      if (entry.page != null) {
                        widget.svc.pane.openPane(
                          ClassicPaneLocation(
                            kind: 'inst',
                            id: _index,
                            page: entry.page!,
                          ),
                        );
                      } else if (entry.act == 'export-instance') {
                        unawaited(
                          showClassicInstanceArchiveDialog(
                            context,
                            widget.svc,
                            instanceIndex: _index,
                          ),
                        );
                      }
                    },
                  ),
              ],
            ),
          if (showTrans || showGfx || showInstaller || systemEntries.isNotEmpty)
            ClassicSection(
              title: l10n.clSetSys,
              children: [
                if (showTrans)
                  KeyedSubtree(
                    key: _fieldKeys['next_translator'],
                    child: ClassicLine(
                      name: l10n.clPageTranslator,
                      even: true,
                      later: laterTag('next_translator'),
                      control: ClassicChoice<String>(
                        value: val(edits.valueOf(inst, 'next_translator')),
                        groups: [
                          ClassicChoiceGroup(
                            items: [
                              ClassicChoiceItem(
                                value: 'auto',
                                label: l10n.clSetAuto,
                              ),
                              const ClassicChoiceItem(
                                value: 'google',
                                label: 'Google',
                              ),
                              const ClassicChoiceItem(
                                value: 'digitalis',
                                label: 'Digitalis',
                              ),
                            ],
                          ),
                        ],
                        onChanged: (v) =>
                            edits.change(inst, 'next_translator', v),
                      ),
                    ),
                  ),
                if (showGfx)
                  KeyedSubtree(
                    key: _fieldKeys['graphics_backend'],
                    child: ClassicLine(
                      name: l10n.clSetGfx,
                      note: l10n.clSetGfxNote,
                      even: true,
                      later: laterTag('graphics_backend'),
                      showDivider: showTrans,
                      control: ClassicChoice<String>(
                        value: val(edits.valueOf(inst, 'graphics_backend')),
                        groups: [
                          ClassicChoiceGroup(
                            items: [
                              for (final x in backends)
                                ClassicChoiceItem(
                                  value: x,
                                  label: switch (x) {
                                    'vulkan' => 'Vulkan',
                                    'opengl' => 'OpenGL',
                                    _ => x,
                                  },
                                ),
                            ],
                          ),
                        ],
                        onChanged: (v) =>
                            edits.change(inst, 'graphics_backend', v),
                      ),
                    ),
                  ),
                if (showInstaller) ...[
                  KeyedSubtree(
                    key: _fieldKeys['next_installer'],
                    child: ClassicLine(
                      name: l10n.clPageInstaller,
                      even: true,
                      later: laterTag('next_installer'),
                      showDivider: showTrans || showGfx,
                      control: ClassicChoice<String>(
                        value: val(edits.valueOf(inst, 'next_installer')),
                        groups: [
                          ClassicChoiceGroup(
                            items: [
                              const ClassicChoiceItem(
                                value: 'installerx',
                                label: 'InstallerX',
                              ),
                              ClassicChoiceItem(
                                value: 'stock',
                                label: l10n.clInstallerOwn,
                              ),
                            ],
                          ),
                        ],
                        onChanged: (v) =>
                            edits.change(inst, 'next_installer', v),
                      ),
                    ),
                  ),
                  ClassicTip(
                    ClassicInstRows.installerNote(l10n, inst, edits),
                  ),
                ],
                for (var k = 0; k < systemEntries.length; k++)
                  ClassicEntryRow(
                    iconName: systemEntries[k].icon,
                    label: systemEntries[k].label,
                    value: systemEntries[k].value,
                    note: systemEntries[k].note,
                    dirty: systemEntries[k].dirty,
                    disabled: systemEntries[k].disabled,
                    tooltip: systemEntries[k].title,
                    showDivider: showTrans || showGfx || showInstaller || k > 0,
                    onTap: () {
                      final p = systemEntries[k].page;
                      if (p != null) {
                        widget.svc.pane.openPane(
                          ClassicPaneLocation(kind: 'inst', id: _index, page: p),
                        );
                      }
                    },
                  ),
              ],
            ),
          KeyedSubtree(
            key: _fieldKeys['delete'],
            child: ClassicSection(
              children: [
                if (_asking != 'force' && _asking != 'del')
                  Row(
                    children: [
                      if (showPower) ...[
                        Expanded(
                          child: ClassicButton(
                            label: l10n.clActForce,
                            disabled: !canForce,
                            tooltip: powerSpec.force ? '' : l10n.clSetForceOff,
                            onTap: canForce
                                ? () => setState(() => _asking = 'force')
                                : null,
                          ),
                        ),
                        const SizedBox(width: 8),
                      ],
                      Expanded(
                        child: ClassicButton(
                          label: l10n.clActDel,
                          iconName: 'trash',
                          variant: ClassicButtonVariant.alarm,
                          onTap: () => setState(() => _asking = 'del'),
                        ),
                      ),
                    ],
                  ),
                if (_asking == 'force')
                  ClassicQuestion(
                    text: l10n.clSetForceAsk,
                    yesLabel: l10n.clActForce,
                    bad: true,
                    onCancel: () => setState(() => _asking = ''),
                    onConfirm: () {
                      final current = ClassicInstRows.powerRow(
                        l10n,
                        widget.inst,
                        store,
                        widget.svc.cardLook,
                      );
                      final ok = current.force &&
                          !current.disabled &&
                          ClassicEngineCaps.declares(widget.inst, 'force_stop');
                      setState(() => _asking = '');
                      if (ok) {
                        widget.svc.actions.executeCardAction(
                          context,
                          _index,
                          current.act,
                        );
                      }
                    },
                  ),
                if (_asking == 'del')
                  ClassicQuestion(
                    text: gone.text,
                    yesLabel: _working == 'del'
                        ? l10n.clMultiDeleting
                        : gone.yes,
                    bad: _working == 'del' || gone.ok,
                    disabled: _working == 'del' || gone.disabled,
                    onCancel: () {
                      if (_working != 'del') setState(() => _asking = '');
                    },
                    onConfirm: () {
                      final x = ClassicInstRows.removal(
                        l10n,
                        widget.inst,
                        store,
                        widget.svc.cardLook,
                      );
                      if (x.yes != gone.yes) return;
                      if (x.ok) {
                        unawaited(_remove());
                      } else {
                        widget.svc.actions.executeCardAction(
                          context,
                          _index,
                          x.act,
                        );
                      }
                    },
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHostGpuLine(
    AppLocalizations l10n,
    Json inst,
    String gpuVal,
    String later,
  ) {
    final cache = _HostGpuAndFrameCache.instance;
    final found = cache.gpuDevices.any((d) => d.key == gpuVal);
    final items = <ClassicChoiceItem<String>>[
      ClassicChoiceItem(value: 'auto', label: l10n.clSetAuto),
      for (final d in cache.gpuDevices)
        ClassicChoiceItem(value: d.key, label: d.name),
      if (gpuVal != 'auto' && gpuVal.isNotEmpty && !found)
        ClassicChoiceItem(
          value: gpuVal,
          label: cache.gpuLoaded
              ? l10n.clSetGpuMissingItem
              : l10n.clSetGpuLoadingItem,
        ),
    ];

    var note = '';
    var noteBad = false;
    if (!cache.gpuLoaded) {
      note = l10n.clSetGpuLoading;
    } else if (cache.gpuFailed) {
      note = l10n.clSetGpuReadFailed;
      noteBad = true;
    } else if (cache.gpuError.isNotEmpty) {
      note = l10n.clSetGpuReadFailedDetail(cache.gpuError);
      noteBad = true;
    } else if (cache.gpuDevices.isEmpty) {
      note = l10n.clSetGpuNone;
    } else if (gpuVal != 'auto' && gpuVal.isNotEmpty && !found) {
      note = l10n.clSetGpuMissing;
      noteBad = true;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        KeyedSubtree(
          key: _fieldKeys['host_gpu'],
          child: ClassicLine(
            name: l10n.clSetGpu,
            even: true,
            later: later,
            showDivider: true,
            control: ClassicChoice<String>(
              value: gpuVal,
              groups: [ClassicChoiceGroup(items: items)],
              onChanged: (v) => widget.svc.edits.change(inst, 'host_gpu', v),
            ),
          ),
        ),
        if (note.isNotEmpty)
          ClassicTip(note, tone: noteBad ? 'bad' : ''),
      ],
    );
  }

  Widget _buildPictureSection(
    AppLocalizations l10n,
    Json inst,
    List<Json> runtimes,
    String fgVal,
    int fmVal,
    String srVal,
    String Function(String key, [String? tag]) laterTag,
  ) {
    final edits = widget.svc.edits;
    final fgCaps = _HostGpuAndFrameCache.instance.fgCaps;
    Json? runtime;
    for (final x in runtimes) {
      if (x['id'] == fgVal) {
        runtime = x;
        break;
      }
    }
    final cap = fgCaps[fgVal];
    final mostTimes = (fgVal == 'fsr' || fgVal == 'xess' || fgVal == 'dlss')
        ? 2
        : 2;
    final runtimeReady = runtime?['ready'] == true;
    final cannot = runtimeReady &&
        fgVal != 'fsr' &&
        cap != null &&
        !cap.available;

    return ClassicSection(
      title: l10n.clSetPicture,
      children: [
        KeyedSubtree(
          key: _fieldKeys['frame_generation'],
          child: ClassicLine(
            name: l10n.clSetFrames,
            even: true,
            later: laterTag('frame_generation', l10n.clSaveTagWin),
            control: ClassicChoice<String>(
              value: fgVal,
              groups: [
                ClassicChoiceGroup(
                  items: [
                    ClassicChoiceItem(value: 'off', label: l10n.clSetSndOff),
                    for (final rt in runtimes)
                      ClassicChoiceItem(
                        value: val(rt['id']),
                        label: val(rt['name'], val(rt['id'])),
                      ),
                  ],
                ),
              ],
              onChanged: (v) => edits.change(inst, 'frame_generation', v),
            ),
          ),
        ),
        if (runtimeReady && mostTimes > 2)
          KeyedSubtree(
            key: _fieldKeys['frame_multiplier'],
            child: ClassicLine(
              name: l10n.clSetTimes,
              even: true,
              later: laterTag('frame_multiplier', l10n.clSaveTagWin),
              showDivider: true,
              control: ClassicChoice<int>(
                value: fmVal.clamp(2, mostTimes),
                groups: [
                  ClassicChoiceGroup(
                    items: [
                      for (var m = 2; m <= mostTimes; m++)
                        ClassicChoiceItem(value: m, label: l10n.clSetTimesOf(m)),
                    ],
                  ),
                ],
                onChanged: (v) => edits.change(inst, 'frame_multiplier', v),
              ),
            ),
          ),
        if (fgVal == 'dlss') ClassicTip(l10n.clSetFramesDlss),
        if (runtime != null && !runtimeReady)
          ClassicNoticeBanner(
            spec: ClassicNoticeSpec(
              tone: 'warn',
              title: l10n.clSetFramesMiss(val(runtime['name'])),
              acts: [
                ClassicNoticeBtn(
                  text: l10n.clActGetComp,
                  onTap: () =>
                      widget.svc.actions.openFrameFetch(val(runtime!['id'])),
                ),
              ],
            ),
          )
        else if (cannot)
          ClassicNoticeBanner(
            spec: ClassicNoticeSpec(
              tone: 'warn',
              title: l10n.clSetFramesCant(val(runtime!['name'])),
            ),
          ),
        KeyedSubtree(
          key: _fieldKeys['super_resolution'],
          child: ClassicLine(
            name: l10n.clSetLarger,
            even: true,
            later: laterTag('super_resolution', l10n.clSaveTagWin),
            showDivider: true,
            control: ClassicChoice<String>(
              value: srVal,
              groups: [
                ClassicChoiceGroup(
                  items: [
                    ClassicChoiceItem(value: 'off', label: l10n.clSetSndOff),
                    const ClassicChoiceItem(value: '1080p', label: '1080p'),
                    const ClassicChoiceItem(value: '1440p', label: '1440p'),
                    const ClassicChoiceItem(value: '2160p', label: '2160p'),
                  ],
                ),
              ],
              onChanged: (v) => edits.change(inst, 'super_resolution', v),
            ),
          ),
        ),
        ClassicTip(l10n.clSetFramesNote),
      ],
    );
  }

  List<ClassicChoiceGroup<int>> _groupsToChoice(
    List<ClassicOptionGroup> groups,
  ) {
    return [
      for (final g in groups)
        ClassicChoiceGroup<int>(
          label: g.label,
          items: [
            for (final opt in g.options)
              ClassicChoiceItem<int>(
                value: opt.value,
                label: opt.label,
                note: opt.badge,
              ),
          ],
        ),
    ];
  }
}

class _SectionLaterPill extends StatelessWidget {
  const _SectionLaterPill({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) {
    final tokens = ClassicTokensScope.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7),
      height: 18,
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
