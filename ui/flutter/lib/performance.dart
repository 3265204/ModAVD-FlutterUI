import 'package:fluent_ui/fluent_ui.dart';

import 'domain/engine_memory.dart';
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
const _performanceDefault = (cpu: 6, ram: 6144, fps: 60);
const _performanceLight = (cpu: 2, ram: 3072, fps: 30);

PerformancePlan performancePreset(EngineMemory memory, bool light) {
  final p = light ? _performanceLight : _performanceDefault;
  return (
    cpu: p.cpu,
    ram: light
        ? (memory.choices.contains(p.ram) ? p.ram : memory.choices.first)
        : memory.defaultMb,
    fps: p.fps,
  );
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
    required this.memory,
    required this.onMode,
    required this.onTune,
  });
  final PerformanceMode mode;
  final PerformancePlan selected;
  final List<int> memory;
  final ValueChanged<PerformanceMode> onMode;
  final ValueChanged<PerformancePlan> onTune;

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    const cores = [2, 4, 6];
    const frames = [15, 30, 60];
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
      String label,
      int selectedValue,
      List<int> values,
      ValueChanged<int> changed,
      bool isMemory,
    ) {
      String display(int value) =>
          isMemory ? '${_gb(value)} GB' : strings.coreCount(value);
      if (values.length == 1) {
        return InfoLabel(label: label, child: Text(display(values.single)));
      }
      return QuietSlider(
        key: ValueKey(isMemory ? 'performance-ram' : 'performance-cpu'),
        label: label,
        value: values
            .indexOf(selectedValue)
            .clamp(0, values.length - 1)
            .toDouble(),
        max: (values.length - 1).toDouble(),
        divisions: values.length - 1,
        lowLabel: display(values.first),
        highLabel: display(values.last),
        readout: (value, _) => display(values[value.round()]),
        onCommit: (value) => changed(values[value.round()]),
      );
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
          MotionPresence(
            key: const ValueKey('performance-custom-settings'),
            child: mode == PerformanceMode.custom
                ? Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        step(
                          'CPU',
                          selected.cpu,
                          cores,
                          (v) => onTune((
                            cpu: v,
                            ram: selected.ram,
                            fps: selected.fps,
                          )),
                          false,
                        ),
                        gap8,
                        step(
                          strings.memory,
                          selected.ram,
                          memory,
                          (v) => onTune((
                            cpu: selected.cpu,
                            ram: v,
                            fps: selected.fps,
                          )),
                          true,
                        ),
                        gap12,
                        InfoLabel(
                          label: strings.frameRate,
                          child: Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            children: [
                              for (final value in frames)
                                Semantics(
                                  selected: selected.fps == value,
                                  child: Button(
                                    style: subtleCommand(
                                      context,
                                      selected: selected.fps == value,
                                    ),
                                    onPressed: () => onTune((
                                      cpu: selected.cpu,
                                      ram: selected.ram,
                                      fps: value,
                                    )),
                                    child: Text('$value FPS'),
                                  ),
                                ),
                            ],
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
