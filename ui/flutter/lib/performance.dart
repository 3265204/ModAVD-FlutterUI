import 'package:fluent_ui/fluent_ui.dart';

import 'domain/engine_resources.dart';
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
typedef PerformanceRowBuilder = Widget Function(
  String label,
  Widget value, {
  String? hint,
});
typedef PerformanceAdditionalRowBuilder = Widget Function(
  PerformanceRowBuilder row,
  Widget? divider,
);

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
  final bool? windowFps;
  final ValueChanged<bool>? onWindowFps;
  final bool? smartMemory;
  final ValueChanged<bool>? onSmartMemory;
  final PerformanceAdditionalRowBuilder? additionalRow;

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    final frames = limits.fps.choices;
    final theme = FluentTheme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final sheet = dark ? const Color(0xff292929) : const Color(0xfff6f6f6);
    Widget preset(PerformanceMode value, String label) => DecoratedBox(
      decoration: BoxDecoration(
        color: mode == value
            ? (dark ? const Color(0xff393939) : Colors.white)
            : null,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: RadioButton<PerformanceMode>(
          key: ValueKey('performance-${value.id}'),
          value: value,
          content: Text(label),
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
        borderRadius: BorderRadius.circular(8),
      ),
      child: child,
    );
    Widget divider() => SizedBox(
      height: 1,
      child: ColoredBox(
        color: dark ? const Color(0x14ffffff) : const Color(0x0f19283f),
      ),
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
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 11),
              child: toggle
                  ? Row(
                      children: [
                        Expanded(child: title),
                        const SizedBox(width: 18),
                        value,
                      ],
                    )
                  : wide
                  ? Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(width: 168, child: title),
                        const SizedBox(width: 18),
                        Expanded(child: value),
                      ],
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [title, const SizedBox(height: 3), value],
                    ),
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
                        limits.cpu,
                        (v) => onTune((
                          cpu: v,
                          ram: selected.ram,
                          fps: selected.fps,
                        )),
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
                  padding: const EdgeInsets.only(top: 10),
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
                          padding: const EdgeInsets.only(top: 10),
                          child: panel(customFields),
                        ),
                ),
              if (windowFps case final checked?) ...[
                const SizedBox(height: 10),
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
                    hint: strings.showWindowFpsHint,
                    toggle: true,
                  ),
                ),
              ],
              if (smartMemory case final checked?) ...[
                const SizedBox(height: 10),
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
      child: TextBox(
        controller: _input,
        suffix: widget.unit == null
            ? null
            : Padding(
                padding: const EdgeInsetsDirectional.only(end: 7),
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
  );
}
