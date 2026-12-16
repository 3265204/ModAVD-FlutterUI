import 'package:fluent_ui/fluent_ui.dart';

import '../../l10n/locale_policy.dart';
import '../../model.dart';
import '../../presentation/manager_controls.dart';
import '../../presentation/manager_typography.dart';

/// The mounted task page owns this projection. Job progress events can redraw
/// the surrounding page, but only a new log revision changes the selectable
/// text. Leaving the page drops the joined log and its text layout.
class SessionMessages extends StatefulWidget {
  const SessionMessages({required this.manager, super.key});

  final Manager manager;

  @override
  State<SessionMessages> createState() => _SessionMessagesState();
}

class _SessionMessagesState extends State<SessionMessages> {
  int? _revision;
  late Widget _body;

  @override
  void didUpdateWidget(SessionMessages oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.manager, widget.manager)) _revision = null;
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<int>(
    valueListenable: widget.manager.logRevision,
    builder: (_, revision, _) {
      if (revision != _revision) {
        final text = widget.manager.logs.join('\n');
        _body = text.isEmpty
            ? const _EmptySessionMessages()
            : surface(
                SelectableText(
                  text,
                  style: ManagerTypography.technical.copyWith(height: 1.6),
                ),
              );
        _revision = revision;
      }
      return _body;
    },
  );
}

class _EmptySessionMessages extends StatelessWidget {
  const _EmptySessionMessages();

  @override
  Widget build(BuildContext context) => muted(context.strings.noMessages);
}
