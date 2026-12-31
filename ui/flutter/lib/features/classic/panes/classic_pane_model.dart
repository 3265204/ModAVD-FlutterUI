import 'dart:async';

import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

import '../../../backend.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../state/classic_edits.dart';
import '../state/classic_tokens.dart';
import 'classic_pane_parts.dart';

@immutable
class ClassicDeviceProfile {
  const ClassicDeviceProfile({
    required this.id,
    required this.name,
    this.manufacturer = '',
    this.brand = '',
    this.model = '',
  });

  final String id;
  final String name;
  final String manufacturer;
  final String brand;
  final String model;
}

@immutable
class ClassicHardwarePreset {
  const ClassicHardwarePreset({
    this.socManufacturer = '',
    this.socModel = '',
    this.glVendor = '',
    this.glRenderer = '',
  });

  final String socManufacturer;
  final String socModel;
  final String glVendor;
  final String glRenderer;
}

@immutable
class ClassicDeviceOptions {
  const ClassicDeviceOptions({
    this.profiles = const [],
    this.presets = const {},
    this.profileAvailable = false,
    this.openglAvailable = false,
    this.loaded = false,
    this.reading = false,
    this.error,
  });

  final List<ClassicDeviceProfile> profiles;
  final Map<String, ClassicHardwarePreset> presets;
  final bool profileAvailable;
  final bool openglAvailable;
  final bool loaded;
  final bool reading;
  final Object? error;
}

/// Shared per-instance cache of `/instances/{i}/device-options` (`pane-model.js`).
class ClassicModelCache extends ChangeNotifier {
  ClassicModelCache._();
  static final ClassicModelCache instance = ClassicModelCache._();

  final Map<int, ClassicDeviceOptions> _cache = {};
  final Map<int, Future<ClassicDeviceOptions>> _inflight = {};

  ClassicDeviceOptions? cached(int index) => _cache[index];

  String? modelName(Json inst, {AppLocalizations? l10n}) {
    final idx = inst['index'];
    if (idx is! int) return null;
    final savedProfile = ClassicEditsStore.saved(inst, 'device_profile');
    if (savedProfile == 'default') {
      return l10n?.clModelSys;
    }
    final id = val(obj(inst['config'])['device_profile']);
    if (id.isEmpty) return null;
    final opts = _cache[idx];
    if (opts == null) return null;
    for (final p in opts.profiles) {
      if (p.id == id) return p.name.isNotEmpty ? p.name : p.model;
    }
    return null;
  }

  void forget(int index) {
    _cache.remove(index);
  }

  Future<ClassicDeviceOptions> ensureLoaded(
    Backend? api,
    int index, {
    bool force = false,
  }) {
    if (!force &&
        (_cache[index]?.loaded ?? false) &&
        _cache[index]?.error == null) {
      return Future.value(_cache[index]!);
    }
    if (!force && _inflight.containsKey(index)) {
      return _inflight[index]!;
    }
    if (api == null) {
      return Future.value(const ClassicDeviceOptions());
    }
    _cache[index] = ClassicDeviceOptions(
      profiles: _cache[index]?.profiles ?? const [],
      presets: _cache[index]?.presets ?? const {},
      profileAvailable: _cache[index]?.profileAvailable ?? false,
      openglAvailable: _cache[index]?.openglAvailable ?? false,
      reading: true,
    );
    notifyListeners();

    final fut = () async {
      try {
        final raw = await api.get('/instances/$index/device-options');
        final rawProfiles = raw['device_profiles'];
        if (rawProfiles is! List) {
          throw Exception('device_profiles');
        }
        final profiles = <ClassicDeviceProfile>[];
        for (final item in rawProfiles) {
          if (item is Map) {
            final m = Map<String, Object?>.from(item);
            profiles.add(
              ClassicDeviceProfile(
                id: val(m['id']),
                name: val(m['name']),
                manufacturer: val(m['manufacturer']),
                brand: val(m['brand']),
                model: val(m['model']),
              ),
            );
          }
        }
        final rawPresets = obj(raw['hardware_presets']);
        final presets = <String, ClassicHardwarePreset>{};
        for (final entry in rawPresets.entries) {
          final m = obj(entry.value);
          presets[entry.key] = ClassicHardwarePreset(
            socManufacturer: val(m['soc_manufacturer']),
            socModel: val(m['soc_model']),
            glVendor: val(m['gl_vendor']),
            glRenderer: val(m['gl_renderer']),
          );
        }
        final opts = ClassicDeviceOptions(
          profiles: profiles,
          presets: presets,
          profileAvailable: raw['profile_available'] == true,
          openglAvailable: raw['opengl_available'] == true,
          loaded: true,
        );
        _cache[index] = opts;
        notifyListeners();
        return opts;
      } catch (e) {
        final opts = ClassicDeviceOptions(loaded: true, error: e);
        _cache[index] = opts;
        notifyListeners();
        return opts;
      } finally {
        _inflight.remove(index);
      }
    }();
    _inflight[index] = fut;
    return fut;
  }
}

/// Device model & hardware identity editor (`pane-model.js`).
class ClassicPaneModel extends StatefulWidget {
  const ClassicPaneModel({super.key, required this.svc, required this.inst});

  final ClassicPaneServices svc;
  final Json inst;

  @override
  State<ClassicPaneModel> createState() => _ClassicPaneModelState();
}

class _ClassicPaneModelState extends State<ClassicPaneModel> {
  static const List<String> _hwKeys = [
    'soc_manufacturer',
    'soc_model',
    'gl_vendor',
    'gl_renderer',
  ];

  final TextEditingController _searchCtrl = TextEditingController();
  late final Map<String, TextEditingController> _hwCtrls;
  final _cache = ClassicModelCache.instance;

  int get _index => widget.inst['index'] as int;

  @override
  void initState() {
    super.initState();
    _hwCtrls = {for (final k in _hwKeys) k: TextEditingController()};
    _syncHwControllers();
    _cache.addListener(_onCache);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        unawaited(_cache.ensureLoaded(widget.svc.store.api, _index));
      }
    });
  }

  @override
  void didUpdateWidget(covariant ClassicPaneModel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.inst['index'] != widget.inst['index']) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          unawaited(_cache.ensureLoaded(widget.svc.store.api, _index));
        }
      });
    }
    _syncHwControllers();
  }

  @override
  void dispose() {
    _cache.removeListener(_onCache);
    _searchCtrl.dispose();
    for (final c in _hwCtrls.values) {
      c.dispose();
    }
    super.dispose();
  }

  void _onCache() {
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

  void _syncHwControllers() {
    for (final k in _hwKeys) {
      final target = val(widget.svc.edits.valueOf(widget.inst, k));
      final ctrl = _hwCtrls[k]!;
      if (ctrl.text != target) {
        ctrl.text = target;
      }
    }
  }

  void _applyHardwarePreset(ClassicHardwarePreset? preset) {
    if (preset == null) return;
    widget.svc.edits.change(
      widget.inst,
      'soc_manufacturer',
      preset.socManufacturer,
    );
    widget.svc.edits.change(widget.inst, 'soc_model', preset.socModel);
    widget.svc.edits.change(widget.inst, 'gl_vendor', preset.glVendor);
    widget.svc.edits.change(widget.inst, 'gl_renderer', preset.glRenderer);
    _syncHwControllers();
  }

  void _clearHardwareNames() {
    for (final k in _hwKeys) {
      widget.svc.edits.change(widget.inst, k, '');
    }
    _syncHwControllers();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = ClassicTokensScope.of(context);
    final opts = _cache.cached(_index) ?? const ClassicDeviceOptions();
    final inst = widget.inst;
    final edits = widget.svc.edits;
    final free = opts.profileAvailable;
    final has = val(ClassicEditsStore.saved(inst, 'device_profile'));
    final currentId = val(edits.valueOf(inst, 'device_profile'));
    final stuck = opts.loaded &&
        opts.error == null &&
        !free &&
        (has.isEmpty || has == 'default');

    final items = <({String value, String text, String note, String more})>[
      (value: 'default', text: l10n.clModelSys, note: '', more: ''),
      for (final p in opts.profiles)
        if (free || p.id == has)
          (
            value: p.id,
            text: p.name.isNotEmpty ? p.name : p.model,
            note: (p.name.isNotEmpty &&
                    p.model.isNotEmpty &&
                    !p.name.endsWith(p.model))
                ? p.model
                : '',
            more: p.manufacturer,
          ),
    ];
    if (has.isNotEmpty && !items.any((x) => x.value == has)) {
      items.add((value: has, text: has, note: '', more: ''));
    }

    final query = _searchCtrl.text.trim().toLowerCase();
    final filtered = items.where((x) {
      if (query.isEmpty) return true;
      return '${x.text} ${x.note} ${x.more}'.toLowerCase().contains(query);
    }).toList();

    final waitsProfile =
        inst['running'] == true && edits.changed(inst).contains('device_profile');

    final hasPresets = opts.presets.isNotEmpty;
    final hasAnySavedHw = _hwKeys.any(
      (k) => val(ClassicEditsStore.saved(inst, k)).isNotEmpty,
    );
    final hasAnyCurrentHw = _hwKeys.any(
      (k) => val(edits.valueOf(inst, k)).isNotEmpty,
    );
    final showHardware =
        opts.loaded && opts.error == null && hasPresets && (free || hasAnySavedHw);
    final selectedPreset = opts.presets[currentId];

    return ClassicPaneScaffold(
      svc: widget.svc,
      title: l10n.clPageModel,
      foot: ClassicSaveBar(svc: widget.svc, inst: inst),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (opts.error != null)
            ClassicNoticeBanner(
              spec: ClassicNoticeSpec(
                tone: 'err',
                title: l10n.clModelBad,
                acts: [
                  ClassicNoticeBtn(
                    text: l10n.clActRetry,
                    onTap: () => unawaited(
                      _cache.ensureLoaded(
                        widget.svc.store.api,
                        _index,
                        force: true,
                      ),
                    ),
                  ),
                ],
              ),
            )
          else if (opts.reading && !opts.loaded)
            ClassicLine(
              name: l10n.clPageModel,
              control: Text(
                l10n.clPartWait,
                style: tokens.textStyle(size: 13, color: tokens.ink3),
              ),
            )
          else if (stuck)
            ClassicTip(l10n.clModelNone)
          else if (opts.loaded) ...[
            ClassicSection(
              first: true,
              children: [
                ClassicTextBox(
                  controller: _searchCtrl,
                  placeholder: l10n.clModelFind,
                  onChanged: (_) => setState(() {}),
                ),
                const SizedBox(height: 10),
                if (filtered.isEmpty)
                  ClassicTip(l10n.clModelMiss)
                else
                  for (var k = 0; k < filtered.length; k++)
                    ClassicPickRow(
                      name: filtered[k].text,
                      note: filtered[k].note,
                      later: waitsProfile && currentId == filtered[k].value
                          ? l10n.clSaveTagNext
                          : '',
                      selected: currentId == filtered[k].value,
                      radio: true,
                      showDivider: k > 0,
                      onTap: () => edits.change(
                        inst,
                        'device_profile',
                        filtered[k].value,
                      ),
                    ),
                ClassicTip(l10n.clModelNote),
              ],
            ),
          ],
          if (showHardware) ...[
            ClassicSection(
              children: [
                _hwField(
                  l10n,
                  inst,
                  label: l10n.clModelSocMfg,
                  fieldKey: 'soc_manufacturer',
                  readOnly: !free,
                ),
                _hwField(
                  l10n,
                  inst,
                  label: l10n.clModelSocModel,
                  fieldKey: 'soc_model',
                  readOnly: !free,
                ),
                _hwField(
                  l10n,
                  inst,
                  label: l10n.clModelGlVendor,
                  fieldKey: 'gl_vendor',
                  readOnly: !free,
                ),
                _hwField(
                  l10n,
                  inst,
                  label: l10n.clModelGlRenderer,
                  fieldKey: 'gl_renderer',
                  readOnly: !free,
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: ClassicButton(
                        label: l10n.clModelFill,
                        disabled: !free || selectedPreset == null,
                        onTap: () => _applyHardwarePreset(selectedPreset),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ClassicButton(
                        label: l10n.clModelClear,
                        disabled: !hasAnyCurrentHw,
                        onTap: _clearHardwareNames,
                      ),
                    ),
                  ],
                ),
                ClassicTip(l10n.clModelNamesNote),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _hwField(
    AppLocalizations l10n,
    Json inst, {
    required String label,
    required String fieldKey,
    required bool readOnly,
  }) {
    final ctrl = _hwCtrls[fieldKey]!;
    final later = inst['running'] == true &&
            widget.svc.edits.changed(inst).contains(fieldKey)
        ? l10n.clSaveTagNext
        : '';
    return ClassicLine(
      name: label,
      later: later,
      stacked: true,
      control: ClassicTextBox(
        controller: ctrl,
        placeholder: l10n.clModelOriginal,
        maxLength: 63,
        readOnly: readOnly,
        onChanged: (v) {
          widget.svc.edits.change(inst, fieldKey, v);
          setState(() {});
        },
      ),
    );
  }
}
