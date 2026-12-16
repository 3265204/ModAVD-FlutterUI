import 'package:fluent_ui/fluent_ui.dart';

import '../pane_motion.dart';
import 'manager_controls.dart';
import 'manager_typography.dart';

class EditorFrame extends StatelessWidget {
  const EditorFrame(this.heading, this.contents, this.actions, {super.key});

  final String heading;
  final Widget contents;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final dark = FluentTheme.of(context).brightness == Brightness.dark;
    Widget bounded(Widget w) => Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 760),
        child: SizedBox(width: double.infinity, child: w),
      ),
    );
    return ColoredBox(
      key: const ValueKey('editor-page'),
      color: dark ? const Color(0xff202020) : const Color(0xfff7f7f7),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(24, 13, 24, 10),
            child: bounded(
              Text(
                heading,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                  fontVariations: ManagerTypography.semibold,
                ),
              ),
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(24, 0, 24, 10),
              child: WorkspaceBody(child: bounded(contents)),
            ),
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: surfaceBorder(context))),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
              child: bounded(
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: Wrap(spacing: 8, runSpacing: 5, children: actions),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
