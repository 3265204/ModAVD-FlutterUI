import 'package:fluent_ui/fluent_ui.dart';

import 'brand.dart';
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
  final bool inlineReadout, commitOnlyOnMovement;
  final String Function(double)? describeDetent;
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
    this.inlineReadout = false,
    this.commitOnlyOnMovement = false,
    this.describeDetent,
  });
  @override
  State<QuietSlider> createState() => _QuietSliderState();
}

class _QuietSliderState extends State<QuietSlider> {
  bool dragging = false;
  bool moved = false;
  final _detentFocus = FocusNode(debugLabel: 'Stepped setting');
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
  void dispose() {
    _detentFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final value = draft.clamp(widget.min, widget.max);
    final theme = FluentTheme.of(context);
    final tokens = context.tokens;
    final dark = tokens.dark;
    final active = widget.readout(value, dragging);
    final readout = Text(
      active,
      style: const TextStyle(
        fontWeight: FontWeight.w600,
        fontVariations: ManagerTypography.semibold,
      ),
    );
    final valueControl = widget.editor == null
        ? readout
        : Stack(
            alignment: AlignmentDirectional.centerEnd,
            children: [
              Visibility.maintain(visible: !dragging, child: widget.editor!),
              if (dragging) readout,
            ],
          );
    final slider = Slider(
      value: value,
      min: widget.min,
      max: widget.max,
      divisions: widget.divisions,
      label: active,
      style: ModAvdBrand.sliders(
        theme.resources,
        dark,
        highContrast: tokens.highContrast,
      ),
      focusNode: widget.describeDetent == null ? null : _detentFocus,
      onChangeStart: (v) => setState(() {
        if (widget.describeDetent != null) _detentFocus.requestFocus();
        dragging = true;
        moved = v != widget.value;
        draft = v;
      }),
      onChanged: (v) {
        if (dragging) {
          moved = moved || v != widget.value;
          if (v != draft) setState(() => draft = v);
        } else if (!widget.commitOnlyOnMovement || v != widget.value) {
          widget.onCommit(v);
        }
      },
      onChangeEnd: (v) {
        final commit =
            !widget.commitOnlyOnMovement || moved || v != widget.value;
        setState(() {
          draft = v;
          dragging = false;
          moved = false;
        });
        if (commit) widget.onCommit(v);
      },
    );
    final detent = widget.describeDetent;
    final unit = (widget.max - widget.min) / widget.divisions;
    final increase = (value + unit).clamp(widget.min, widget.max);
    final decrease = (value - unit).clamp(widget.min, widget.max);
    final track = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (detent == null)
          Semantics(label: widget.label, child: slider)
        else
          Semantics(
            label: widget.label,
            slider: true,
            value: active,
            increasedValue: value < widget.max ? detent(increase) : null,
            decreasedValue: value > widget.min ? detent(decrease) : null,
            onIncrease: value < widget.max
                ? () => widget.onCommit(increase)
                : null,
            onDecrease: value > widget.min
                ? () => widget.onCommit(decrease)
                : null,
            child: ExcludeSemantics(child: slider),
          ),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(widget.lowLabel, style: theme.typography.caption),
            Text(widget.highLabel, style: theme.typography.caption),
          ],
        ),
      ],
    );
    return RepaintBoundary(
      child: widget.inlineReadout
          ? Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: track),
                const SizedBox(width: 12),
                SizedBox(
                  width: 96,
                  height: 32,
                  child: Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: valueControl,
                  ),
                ),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(child: Text(widget.label)),
                    valueControl,
                    if (widget.restore != null) widget.restore!,
                  ],
                ),
                track,
              ],
            ),
    );
  }
}
