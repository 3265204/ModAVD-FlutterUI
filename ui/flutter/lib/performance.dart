import 'dart:io' show Platform;

import 'package:fluent_ui/fluent_ui.dart';

import 'domain/engine_resources.dart';
import 'domain/ccd_affinity.dart';
import 'brand.dart';
import 'l10n/generated/app_localizations.dart';
import 'l10n/locale_policy.dart';
import 'motion_presence.dart';
import 'presentation/manager_controls.dart';
import 'quiet_slider.dart';
import 'presentation/manager_typography.dart';

enum PerformanceMode {
  recommended('default'),
  light('light'),
  custom('custom');

  const PerformanceMode(this.id);
  final String id;
}

typedef PerformancePlan = ({int cpu, int ram, int fps});
PerformancePlan performancePreset(EngineResources limits, bool light) {
  int value(ResourceLimit limit, int economical) {
    if (!light) return limit.preferred;
    return limit.accepts(economical) ? economical : limit.min;
  }

  return (
    cpu: value(limits.cpu, 2),
    ram: value(limits.memory, 3072),
    fps: value(limits.fps, 30),
  );
}

String? performanceError(
  AppLocalizations strings,
  EngineResources limits,
  PerformancePlan plan, {
  PerformancePlan? original,
  bool repairFps = false,
}) {
  for (final (label, field, value, saved) in [
    ('CPU', limits.cpu, plan.cpu, original?.cpu),
    (strings.memory, limits.memory, plan.ram, original?.ram),
  ]) {
    // An existing value from a different host should not block unrelated edits.
    if (value != saved && !field.accepts(value)) {
      return strings.resourceRange(label, field.min, field.max);
    }
  }
  if ((repairFps || plan.fps != original?.fps) &&
      !limits.fps.accepts(plan.fps)) {
    return limits.next
        ? strings.targetFpsPresetRequired
        : strings.resourceRange(
            strings.refreshTarget,
            limits.fps.min,
            limits.fps.max,
          );
  }
  return null;
}

String _gb(int mb) =>
    mb % 1024 == 0 ? (mb ~/ 1024).toString() : (mb / 1024).toStringAsFixed(1);

/// Reuse the performance section's standard row layout for instance settings.
typedef PerformanceRowBuilder =
    Widget Function(String label, Widget value, {String? hint});
typedef PerformanceAdditionalRowBuilder =
    Widget Function(PerformanceRowBuilder row, Widget? divider);

/// A controlled input. The configuration editor and batch wizard each own
/// their respective draft and decide when, if ever, to write it.
class PerformancePicker extends StatelessWidget {
  const PerformancePicker({
    super.key,
    required this.mode,
    required this.selected,
    required this.limits,
    required this.onMode,
    required this.onTune,
    this.fpsInvalid = false,
    this.onFpsSelected,
    this.extendedCpu = false,
    this.onExtendedCpu,
    this.ccdMode,
    this.ccdGroups = const [],
    this.onCCDMode,
    this.graphicsBackend,
    this.onGraphicsBackend,
    this.runtimePerformance,
    this.onRuntimePerformance,
    this.fixedCpuPerformance,
    this.onFixedCpuPerformance,
    this.unityRefresh,
    this.onUnityRefresh,
    this.unityReadout,
    this.windowFps,
    this.onWindowFps,
    this.smartMemory,
    this.onSmartMemory,
    this.additionalRow,
  });
  final PerformanceMode mode;
  final PerformancePlan selected;
  final EngineResources limits;
  final ValueChanged<PerformanceMode> onMode;
  final ValueChanged<PerformancePlan> onTune;
  final bool fpsInvalid;
  final VoidCallback? onFpsSelected;
  final bool extendedCpu;
  final ValueChanged<bool>? onExtendedCpu;
  final String? ccdMode;
  final List<CCDGroup> ccdGroups;
  final ValueChanged<String>? onCCDMode;
  final String? graphicsBackend;
  final ValueChanged<String>? onGraphicsBackend;
  final bool? runtimePerformance;
  final ValueChanged<bool>? onRuntimePerformance;
  final bool? fixedCpuPerformance;
  final ValueChanged<bool>? onFixedCpuPerformance;
  final int? unityRefresh;
  final ValueChanged<int>? onUnityRefresh;
  final Widget? unityReadout;
  final bool? windowFps;
  final ValueChanged<bool>? onWindowFps;
  final bool? smartMemory;
  final ValueChanged<bool>? onSmartMemory;
  final PerformanceAdditionalRowBuilder? additionalRow;

  bool get hasAdvancedSettings =>
      limits.hasExtendedCpu ||
      fixedCpuPerformance != null ||
      graphicsBackend != null ||
      runtimePerformance != null ||
      ccdMode != null ||
      unityRefresh != null;

  /// Both panels edit the same draft, including while Advanced is collapsed.
  Widget get advancedSettings =>
      Builder(builder: (context) => _build(context, advanced: true));

  @override
  Widget build(BuildContext context) => _build(context, advanced: false);

  Widget _build(BuildContext context, {required bool advanced}) {
    final strings = context.strings;
    final frames = limits.fps.choices;
    final theme = FluentTheme.of(context);
    final tokens = context.tokens;
    final sheet = tokens.cardSecondaryFill;
    Widget preset(PerformanceMode value, String label) {
      final selectedMode = mode == value;
      final selectedTextColor = selectedMode && tokens.highContrast
          ? tokens.captionNeutralHoverInk
          : null;
      return DecoratedBox(
        decoration: BoxDecoration(
          color: selectedMode
              ? (tokens.highContrast
                    ? tokens.captionNeutralHoverFill
                    : theme.resources.controlSolidFillColorDefault)
              : null,
          border: selectedMode && tokens.highContrast
              ? Border.all(color: tokens.cardStroke, width: tokens.strokeWidth)
              : null,
          borderRadius: BorderRadius.circular(4),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: DefaultTextStyle.merge(
            style: TextStyle(color: selectedTextColor),
            child: RadioButton<PerformanceMode>(
              key: ValueKey('performance-${value.id}'),
              value: value,
              content: Text(label),
            ),
          ),
        ),
      );
    }

    Widget step(
      String id,
      String label,
      int current,
      ResourceLimit limit,
      ValueChanged<int> changed,
      String Function(int) display,
    ) {
      if (limit.divisions == 0) {
        return Text(display(limit.min));
      }
      return QuietSlider(
        key: ValueKey('performance-$id'),
        label: label,
        value: limit.indexOf(current).clamp(0, limit.divisions).toDouble(),
        max: limit.divisions.toDouble(),
        divisions: limit.divisions,
        lowLabel: display(limit.min),
        highLabel: display(limit.max),
        readout: (value, _) => id == 'ram' && limit.ranged
            ? '${limit.valueAt(value.round())} MB'
            : display(limit.valueAt(value.round())),
        onCommit: (value) => changed(limit.valueAt(value.round())),
        inlineReadout: true,
        editor: limit.ranged
            ? _ExactValue(
                key: ValueKey('performance-$id-input'),
                label: label,
                value: current,
                unit: id == 'ram' ? 'MB' : null,
                onChange: changed,
              )
            : null,
      );
    }

    void setCPU(int cpu) {
      if (mode != PerformanceMode.custom) onMode(PerformanceMode.custom);
      onTune((cpu: cpu, ram: selected.ram, fps: selected.fps));
    }

    String ccdHint(String mode) {
      if (ccdGroups.length < 2) return strings.ccdUnavailable;
      if (mode == 'off') return strings.ccdOffHint;
      final candidates = ccdGroups.where(
        (group) => mode == 'auto' || mode == '${group.id}',
      );
      if (candidates.isEmpty) return strings.ccdUnavailable;
      final widest = candidates.reduce(
        (a, b) => a.logical >= b.logical ? a : b,
      );
      if (selected.cpu > widest.logical) {
        return strings.ccdOverLimit(widest.logical);
      }
      final summary = mode == 'auto'
          ? strings.ccdAutoHint
          : strings.ccdCpus(widest.cpus);
      if (selected.cpu <= widest.cores) return summary;
      final smt = strings.ccdUsingSMT(widest.cores);
      return '$summary\n$smt';
    }

    void setRam(int ram) =>
        onTune((cpu: selected.cpu, ram: ram, fps: selected.fps));

    Widget suggestions(
      Iterable<int> values,
      int current,
      String Function(int) label,
      ValueChanged<int> onChanged,
    ) => Wrap(
      spacing: 8,
      runSpacing: 4,
      children: [
        for (final value in values)
          Semantics(
            selected: current == value,
            child: Button(
              style: subtleCommand(context, selected: current == value),
              onPressed: () => onChanged(value),
              child: Text(label(value)),
            ),
          ),
      ],
    );

    void setFps(int fps) {
      onFpsSelected?.call();
      onTune((cpu: selected.cpu, ram: selected.ram, fps: fps));
    }

    Widget refreshControl() {
      if (!limits.next) {
        return suggestions(frames, selected.fps, (v) => '$v FPS', setFps);
      }
      if (frames.length == 1) {
        final only = frames.single;
        return (fpsInvalid || selected.fps != only)
            ? Button(onPressed: () => setFps(only), child: Text('$only Hz'))
            : Text('$only Hz');
      }
      // Use the index, not the numerical Hz difference: each preset is one
      // detent, even between e.g. 360 and 480. An old non-preset value is just
      // positioned near a detent; rendering it never modifies the draft.
      final nearest = List<int>.generate(frames.length, (i) => i).reduce(
        (a, b) =>
            (frames[a] - selected.fps).abs() <= (frames[b] - selected.fps).abs()
            ? a
            : b,
      );
      return QuietSlider(
        key: const ValueKey('performance-fps-preset'),
        label: strings.refreshTarget,
        value: nearest.toDouble(),
        max: (frames.length - 1).toDouble(),
        divisions: frames.length - 1,
        lowLabel: '${frames.first} Hz',
        highLabel: '${frames.last} Hz',
        readout: (i, adjusting) =>
            '${adjusting ? frames[i.round()] : selected.fps} Hz',
        onCommit: (i) => setFps(frames[i.round()]),
        describeDetent: (i) => '${frames[i.round()]} Hz',
        inlineReadout: true,
        commitOnlyOnMovement: !fpsInvalid || !frames.contains(selected.fps),
      );
    }

    Widget panel(Widget child, {Key? key, Color? fill}) => DecoratedBox(
      key: key,
      decoration: BoxDecoration(
        color: fill ?? sheet,
        border: fill == Colors.transparent
            ? null
            : Border.all(color: tokens.cardStroke, width: tokens.strokeWidth),
        borderRadius: BorderRadius.circular(8),
      ),
      child: child,
    );
    Widget divider() => SizedBox(
      height: tokens.strokeWidth,
      child: ColoredBox(color: tokens.dividerStroke),
    );

    return boundedSettingsContent(
      LayoutBuilder(
        builder: (context, constraints) {
          final wide = constraints.maxWidth >= 556;
          Widget row(
            String label,
            Widget value, {
            String? hint,
            bool toggle = false,
          }) {
            final title = Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontVariations: ManagerTypography.semibold,
                  ),
                ),
                if (hint != null) Text(hint, style: theme.typography.caption),
              ],
            );
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: toggle
                  ? Row(
                      children: [
                        Expanded(child: title),
                        const SizedBox(width: 16),
                        value,
                      ],
                    )
                  : wide
                  ? Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(width: 168, child: title),
                        const SizedBox(width: 16),
                        Expanded(child: value),
                      ],
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [title, const SizedBox(height: 4), value],
                    ),
            );
          }

          final standardCpu = limits.standardCpu;
          final extended =
              limits.hasExtendedCpu &&
              (extendedCpu ||
                  selected.cpu > EngineResources.standardMax ||
                  standardCpu == null);
          if (advanced) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (limits.hasExtendedCpu)
                  panel(
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        row(
                          strings.allowExtendedCpu(EngineResources.standardMax),
                          Semantics(
                            label: strings.allowExtendedCpu(
                              EngineResources.standardMax,
                            ),
                            child: ToggleSwitch(
                              key: const ValueKey('extended-cpu'),
                              checked: extended,
                              onChanged:
                                  standardCpu == null || onExtendedCpu == null
                                  ? null
                                  : (value) {
                                      if (value &&
                                          mode != PerformanceMode.custom) {
                                        onMode(PerformanceMode.custom);
                                      }
                                      if (!value &&
                                          !standardCpu.accepts(selected.cpu)) {
                                        setCPU(standardCpu.max);
                                      }
                                      onExtendedCpu!(value);
                                    },
                            ),
                          ),
                          hint:
                              standardCpu != null &&
                                  !standardCpu.accepts(selected.cpu)
                              ? strings.cpuReturnToStandard(standardCpu.max)
                              : strings.cpuColdBoot,
                          toggle: true,
                        ),
                        if (extended &&
                            limits.cpu.choices.any(
                              (v) => v > EngineResources.standardMax,
                            )) ...[
                          divider(),
                          row(
                            'CPU',
                            suggestions(
                              limits.cpu.choices.where(
                                (v) => v >= EngineResources.standardMax,
                              ),
                              selected.cpu,
                              strings.coreCount,
                              setCPU,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                if (fixedCpuPerformance case final checked?) ...[
                  const SizedBox(height: 12),
                  panel(
                    row(
                      strings.fixedCpuPerformance,
                      Semantics(
                        label: strings.fixedCpuPerformance,
                        child: ToggleSwitch(
                          key: const ValueKey('fixed-cpu-performance'),
                          checked: checked,
                          onChanged: onFixedCpuPerformance,
                        ),
                      ),
                      hint: strings.fixedCpuPerformanceHint,
                      toggle: true,
                    ),
                  ),
                ],
                if (runtimePerformance case final checked?) ...[
                  const SizedBox(height: 12),
                  panel(
                    row(
                      strings.runtimePerformance,
                      Semantics(
                        label: strings.runtimePerformance,
                        child: ToggleSwitch(
                          key: const ValueKey('runtime-performance'),
                          checked: checked,
                          onChanged: onRuntimePerformance,
                        ),
                      ),
                      hint: strings.runtimePerformanceHint,
                      toggle: true,
                    ),
                  ),
                ],
                if (graphicsBackend case final backend?) ...[
                  const SizedBox(height: 12),
                  panel(
                    row(
                      strings.graphicsBackend,
                      Semantics(
                        key: const ValueKey('graphics-backend'),
                        label: strings.graphicsBackend,
                        child: choice(
                          const {'opengl': 'OpenGL', 'vulkan': 'Vulkan'},
                          backend,
                          (value) => onGraphicsBackend?.call(value),
                          enabled: onGraphicsBackend != null,
                          width: double.infinity,
                        ),
                      ),
                      hint: strings.graphicsBackendHint,
                    ),
                  ),
                ],
                if (ccdMode case final mode?) ...[
                  const SizedBox(height: 12),
                  panel(
                    row(
                      strings.ccdAffinity,
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Semantics(
                            key: const ValueKey('ccd-affinity'),
                            label: strings.ccdAffinity,
                            child: choice(
                              {
                                'off': strings.ccdOff,
                                if (ccdGroups.length >= 2) ...{
                                  'auto': strings.ccdAuto,
                                  for (final group in ccdGroups)
                                    '${group.id}': strings.ccdChoice(
                                      group.id,
                                      group.cores,
                                    ),
                                },
                              },
                              mode,
                              (value) => onCCDMode?.call(value),
                              enabled: onCCDMode != null,
                              width: double.infinity,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(ccdHint(mode), style: theme.typography.caption),
                        ],
                      ),
                      hint: strings.ccdHint,
                    ),
                  ),
                ],
                if (unityRefresh case final setting?) ...[
                  const SizedBox(height: 12),
                  panel(
                    row(
                      strings.unityRefresh,
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Semantics(
                            key: const ValueKey('unity-refresh-mode'),
                            label: strings.unityRefresh,
                            child: choice(
                              {
                                '0': strings.unityOff,
                                '1': strings.unityFollow,
                                '2': strings.unityCompare,
                              },
                              setting.toString(),
                              (value) => onUnityRefresh?.call(int.parse(value)),
                              enabled: onUnityRefresh != null,
                              width: double.infinity,
                            ),
                          ),
                          ?unityReadout,
                        ],
                      ),
                      hint: setting == 2
                          ? strings.unityCompareHint
                          : strings.unityRefreshHint,
                    ),
                  ),
                ],
              ],
            );
          }

          final customFields = mode == PerformanceMode.custom
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    row(
                      'CPU',
                      step(
                        'cpu',
                        'CPU',
                        selected.cpu,
                        extended ? limits.cpu : standardCpu ?? limits.cpu,
                        setCPU,
                        strings.coreCount,
                      ),
                    ),
                    divider(),
                    row(
                      strings.memory,
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          step(
                            'ram',
                            limits.memory.ranged
                                ? '${strings.memory} (MB)'
                                : strings.memory,
                            selected.ram,
                            limits.memory,
                            setRam,
                            (v) => '${_gb(v)} GB',
                          ),
                          if (limits.memory.ranged &&
                              limits.memory.choices.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            suggestions(
                              limits.memory.choices,
                              selected.ram,
                              (v) => '${_gb(v)} GB',
                              setRam,
                            ),
                          ],
                        ],
                      ),
                    ),
                    divider(),
                    row(
                      limits.next ? strings.refreshTarget : strings.frameRate,
                      refreshControl(),
                    ),
                  ],
                )
              : null;

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  WindowsIcon(WindowsIcons.speed_high, size: 16),
                  space8,
                  Text(
                    strings.performance,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontVariations: ManagerTypography.semibold,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
              gap8,
              if (fpsInvalid) ...[
                InfoBar(
                  title: Text(strings.invalidSavedFps),
                  severity: InfoBarSeverity.warning,
                ),
                gap8,
              ],
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: panel(
                  Padding(
                    padding: const EdgeInsets.all(4),
                    child: RadioGroup<PerformanceMode>(
                      groupValue: mode,
                      onChanged: (v) {
                        if (v != null) onMode(v);
                      },
                      child: Wrap(
                        spacing: 2,
                        runSpacing: 2,
                        children: [
                          preset(
                            PerformanceMode.recommended,
                            strings.defaultOption,
                          ),
                          preset(PerformanceMode.light, strings.saveResources),
                          preset(PerformanceMode.custom, strings.custom),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              if (additionalRow case final extra?)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: panel(
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        MotionPresence(
                          key: const ValueKey('performance-custom-settings'),
                          child: customFields,
                        ),
                        extra(row, customFields == null ? null : divider()),
                      ],
                    ),
                    key: const ValueKey('performance-resource-panel'),
                    fill: customFields == null ? Colors.transparent : null,
                  ),
                )
              else
                MotionPresence(
                  key: const ValueKey('performance-custom-settings'),
                  child: customFields == null
                      ? null
                      : Padding(
                          padding: const EdgeInsets.only(top: 12),
                          child: panel(customFields),
                        ),
                ),
              if (windowFps case final checked?) ...[
                const SizedBox(height: 12),
                panel(
                  row(
                    strings.showWindowFps,
                    Semantics(
                      label: strings.showWindowFps,
                      child: ToggleSwitch(
                        key: const ValueKey('show-window-fps'),
                        checked: checked,
                        onChanged: onWindowFps,
                      ),
                    ),
                    hint: Platform.isLinux
                        ? strings.showWindowFpsLinuxHint
                        : strings.showWindowFpsHint,
                    toggle: true,
                  ),
                ),
              ],
              if (smartMemory case final checked?) ...[
                const SizedBox(height: 12),
                panel(
                  row(
                    strings.smartMemoryOptimization,
                    Semantics(
                      label: strings.smartMemoryOptimization,
                      child: ToggleSwitch(
                        key: const ValueKey('smart-memory-optimization'),
                        checked: checked,
                        onChanged: onSmartMemory,
                      ),
                    ),
                    hint: strings.smartMemoryOptimizationHint,
                    toggle: true,
                  ),
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}

/// Keep an incomplete edit visible. Submitting a blank or invalid number must
/// never silently select a preset or commit the last valid value.
class _ExactValue extends StatefulWidget {
  const _ExactValue({
    super.key,
    required this.label,
    required this.value,
    required this.onChange,
    this.unit,
  });
  final String label;
  final int value;
  final String? unit;
  final ValueChanged<int> onChange;

  @override
  State<_ExactValue> createState() => _ExactValueState();
}

class _ExactValueState extends State<_ExactValue> {
  late final _input = TextEditingController(text: widget.value.toString());

  @override
  void didUpdateWidget(_ExactValue oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.value != oldWidget.value && widget.value != _value) {
      _input.text = widget.value.toString();
    }
  }

  int get _value => int.tryParse(_input.text, radix: 10) ?? 0;

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 96,
    child: Semantics(
      label: widget.label,
      child: FocusAccentFrame(
        child: TextBox(
          controller: _input,
          highlightColor: Colors.transparent,
          suffix: widget.unit == null
              ? null
              : Padding(
                  padding: const EdgeInsetsDirectional.only(end: 8),
                  child: Text(
                    widget.unit!,
                    style: FluentTheme.of(context).typography.caption,
                  ),
                ),
          keyboardType: TextInputType.number,
          textAlign: TextAlign.right,
          onChanged: (_) => widget.onChange(_value),
        ),
      ),
    ),
  );
}
