import 'package:fluent_ui/fluent_ui.dart';

import 'domain/instance_state.dart';
import 'l10n/locale_policy.dart';
import 'presentation/manager_controls.dart';
import 'presentation/manager_text.dart';

class InstanceStep extends StatelessWidget {
  final InstanceActivity activity;
  const InstanceStep({super.key, required this.activity});

  @override
  Widget build(BuildContext context) {
    final status = context.strings.activityLabel(activity);
    final text = activity.percent == null
        ? status
        : '$status · ${activity.percent}%';
    return Text(
      text,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(fontSize: 11, color: secondaryInk(context)),
    );
  }
}
