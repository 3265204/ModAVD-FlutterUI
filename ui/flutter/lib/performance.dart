import 'package:fluent_ui/fluent_ui.dart';

import 'domain/engine_resources.dart';
import 'l10n/generated/app_localizations.dart';
import 'l10n/locale_policy.dart';
import 'motion_presence.dart';
import 'presentation/manager_combo_box.dart';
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
    this.smartMemory,
    this.onSmartMemory,
  });
  final PerformanceMode mode;
  final PerformancePlan selected;
  final EngineResources limits;
  final ValueChanged<PerformanceMode> onMode;
  final ValueChanged<PerformancePlan> onTune;
  final bool fpsInvalid;
  final VoidCallback? onFpsSelected;
  final bool? smartMemory;
  final ValueChanged<bool>? onSmartMemory;

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    final frames = limits.fps.choices;
    Widget preset(PerformanceMode value, String label) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: RadioButton<PerformanceMode>(
        key: ValueKey('performance-${value.id}'),
        value: value,
        content: Wrap(
          spacing: 9,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              label,
              style: TextStyle(
                fontWeight: mode == value ? FontWeight.w600 : FontWeight.w400,
                fontVariations: mode == value
                    ? ManagerTypography.semibold
                    : ManagerTypography.regular,
              ),
            ),
          ],
        ),
      ),
    );
    Widget step(
      String id,
      String label,
      int current,
      ResourceLimit limit,
      ValueChanged<int> changed,
      String Function(int) display,
    ) {
      if (limit.divisions == 0) {
        return InfoLabel(label: label, child: Text(display(limit.min)));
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
        editor: limit.ranged
            ? _ExactValue(
                key: ValueKey('performance-$id-input'),
                label: label,
                value: current,
                onChange: changed,
              )
            : null,
      );
    }

    void setRam(int ram) =>
        onTune((cpu: selected.cpu, ram: ram, fps: selected.fps));

    Widget suggestions(
      Iterable<int> values,
      int current,
      String Function(int) label,
      ValueChanged<int> onChanged,
    ) => Wrap(
      spacing: 6,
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

    return surface(
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              WindowsIcon(WindowsIcons.speed_high, size: 16),
              space8,
              Text(
                strings.performance,
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  fontVariations: ManagerTypography.semibold,
                  fontSize: 15,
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
          RadioGroup<PerformanceMode>(
            groupValue: mode,
            onChanged: (v) {
              if (v != null) onMode(v);
            },
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                preset(PerformanceMode.recommended, strings.defaultOption),
                preset(PerformanceMode.light, strings.saveResources),
                preset(PerformanceMode.custom, strings.custom),
              ],
            ),
          ),
          if (smartMemory case final checked?) ...[
            gap8,
            ToggleSwitch(
              key: const ValueKey('smart-memory-optimization'),
              checked: checked,
              onChanged: onSmartMemory,
              content: Text(strings.smartMemoryOptimization),
            ),
            gap8,
            Text(strings.smartMemoryOptimizationHint),
          ],
          MotionPresence(
            key: const ValueKey('performance-custom-settings'),
            child: mode == PerformanceMode.custom
                ? Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        step(
                          'cpu',
                          'CPU',
                          selected.cpu,
                          limits.cpu,
                          (v) => onTune((
                            cpu: v,
                            ram: selected.ram,
                            fps: selected.fps,
                          )),
                          strings.coreCount,
                        ),
                        gap8,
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
                          gap8,
                          suggestions(
                            limits.memory.choices,
                            selected.ram,
                            (v) => '${_gb(v)} GB',
                            setRam,
                          ),
                        ],
                        gap12,
                        if (limits.next) ...[
                          InfoLabel(
                            label: strings.refreshTarget,
                            child: ManagerComboBox<int>(
                              key: const ValueKey('performance-fps-preset'),
                              value:
                                  !fpsInvalid && frames.contains(selected.fps)
                                  ? selected.fps
                                  : null,
                              placeholder: Text(
                                fpsInvalid
                                    ? strings.targetFpsPresetRequired
                                    : '${selected.fps} Hz',
                              ),
                              items: [
                                for (final fps in frames)
                                  ManagerComboBoxItem<int>(
                                    value: fps,
                                    child: Text('$fps Hz'),
                                  ),
                              ],
                              onChanged: (fps) {
                                if (fps != null) setFps(fps);
                              },
                            ),
                          ),
                          gap8,
                          Text(
                            strings.refreshHelp,
                            style: FluentTheme.of(context).typography.caption,
                          ),
                        ] else
                          InfoLabel(
                            label: strings.frameRate,
                            child: suggestions(
                              frames,
                              selected.fps,
                              (v) => '$v FPS',
                              setFps,
                            ),
                          ),
                      ],
                    ),
                  )
                : null,
          ),
        ],
      ),
      pad: 11,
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
  });
  final String label;
  final int value;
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
      child: TextBox(
        controller: _input,
        keyboardType: TextInputType.number,
        textAlign: TextAlign.right,
        onChanged: (_) => widget.onChange(_value),
      ),
    ),
  );
}
