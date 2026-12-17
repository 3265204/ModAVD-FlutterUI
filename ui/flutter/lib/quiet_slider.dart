import 'package:fluent_ui/fluent_ui.dart';
import 'presentation/manager_typography.dart';

/// Keep pointer sampling on the slider/readout only, not the whole dialog.
/// Keyboard changes still commit to the dialog's local draft individually.
class QuietSlider extends StatefulWidget {
  final String label, lowLabel, highLabel;
  final String Function(double value, bool isAdjusting) readout;
  final double value, min, max;
  final int divisions;
  final ValueChanged<double> onCommit;
  final Widget? restore, editor;
  const QuietSlider({
    super.key,
    required this.label,
    required this.value,
    this.min = 0,
    required this.max,
    required this.divisions,
    required this.lowLabel,
    required this.highLabel,
    required this.readout,
    required this.onCommit,
    this.restore,
    this.editor,
  });
  @override
  State<QuietSlider> createState() => _QuietSliderState();
}

class _QuietSliderState extends State<QuietSlider> {
  bool dragging = false;
  late double draft;
  @override
  void initState() {
    super.initState();
    draft = widget.value;
  }

  @override
  void didUpdateWidget(QuietSlider oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!dragging) draft = widget.value;
  }

  @override
  Widget build(BuildContext context) {
    final value = draft.clamp(widget.min, widget.max);
    final theme = FluentTheme.of(context);
    final active = widget.readout(value, dragging);
    final readout = Text(
      active,
      style: const TextStyle(
        fontWeight: FontWeight.w600,
        fontVariations: ManagerTypography.semibold,
      ),
    );
    return RepaintBoundary(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: Text(widget.label)),
              if (widget.editor == null)
                readout
              else
                Stack(
                  alignment: AlignmentDirectional.centerEnd,
                  children: [
                    // Keep the slider under the pointer while scrubbing.
                    Visibility.maintain(
                      visible: !dragging,
                      child: widget.editor!,
                    ),
                    if (dragging) readout,
                  ],
                ),
              if (widget.restore != null) widget.restore!,
            ],
          ),
          Semantics(
            label: widget.label,
            child: Slider(
              value: value,
              min: widget.min,
              max: widget.max,
              divisions: widget.divisions,
              label: active,
              onChangeStart: (v) => setState(() {
                dragging = true;
                draft = v;
              }),
              onChanged: (v) {
                if (dragging) {
                  if (v != draft) setState(() => draft = v);
                } else {
                  widget.onCommit(v);
                }
              },
              onChangeEnd: (v) {
                setState(() {
                  draft = v;
                  dragging = false;
                });
                widget.onCommit(v);
              },
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(widget.lowLabel, style: theme.typography.caption),
              Text(widget.highLabel, style: theme.typography.caption),
            ],
          ),
        ],
      ),
    );
  }
}
