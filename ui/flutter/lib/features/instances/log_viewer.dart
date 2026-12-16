import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter/services.dart' show Clipboard, ClipboardData;

import '../../domain/log_buffer.dart';
import '../../domain/values.dart';
import '../../l10n/locale_policy.dart';
import '../../motion_overlays.dart';
import '../../presentation/manager_controls.dart';
import '../../presentation/manager_typography.dart';

Future<void> showInstanceLog(
  BuildContext context, {
  required String title,
  required String text,
  required LogKind kind,
}) => showManagerDialog<void>(
  context: context,
  builder: (dialog) => ContentDialog(
    constraints: const BoxConstraints(maxWidth: 820),
    title: Text(title, style: FluentTheme.of(dialog).typography.subtitle),
    content: InstanceLogView(text: text, kind: kind),
    actions: [
      Button(
        onPressed: () => Navigator.of(dialog).pop(),
        child: Text(dialog.strings.close),
      ),
    ],
  ),
);

class InstanceLogView extends StatefulWidget {
  const InstanceLogView({super.key, required this.text, required this.kind});

  final String text;
  final LogKind kind;

  @override
  State<InstanceLogView> createState() => _InstanceLogViewState();
}

class _InstanceLogViewState extends State<InstanceLogView> {
  late LogBuffer _buffer = _readBuffer();
  final _scroll = ScrollController();
  LogLevel? _level;

  LogBuffer _readBuffer() => LogBuffer(safe(widget.text), widget.kind);

  @override
  void didUpdateWidget(InstanceLogView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.kind != widget.kind) _level = null;
    if (oldWidget.text != widget.text || oldWidget.kind != widget.kind) {
      _buffer = _readBuffer();
    }
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    final levels = {
      LogLevel.verbose.name: strings.logVerbose,
      LogLevel.debug.name: strings.logDebug,
      LogLevel.info.name: strings.logInformation,
      LogLevel.warning.name: strings.logWarning,
      LogLevel.error.name: strings.logError,
      LogLevel.fatal.name: strings.logFatal,
    };
    final empty = _buffer.text.trim().isEmpty;
    final lines = _buffer.visible(_level);
    final dark = FluentTheme.of(context).brightness == Brightness.dark;
    final highContrast = MediaQuery.highContrastOf(context);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 12,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            ExcludeSemantics(child: Text(strings.logLevel)),
            Semantics(
              label: strings.logLevel,
              child: choice({'': strings.all, ...levels}, _level?.name ?? '', (
                value,
              ) {
                setState(() {
                  _level = value.isEmpty ? null : LogLevel.values.byName(value);
                });
                if (_scroll.hasClients) _scroll.jumpTo(0);
              }, width: 156),
            ),
            Button(
              onPressed: empty
                  ? null
                  : () => Clipboard.setData(ClipboardData(text: _buffer.text)),
              child: Text(strings.copyFullLog),
            ),
          ],
        ),
        gap12,
        Flexible(
          child: Container(
            width: double.infinity,
            height: 340,
            decoration: BoxDecoration(
              border: Border.all(color: surfaceBorder(context)),
              borderRadius: BorderRadius.circular(8),
              color: dark ? const Color(0xff1d1d1d) : const Color(0xfff6f7f9),
            ),
            child: empty || lines.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Text(
                        empty ? strings.logIsEmpty : strings.logNoMatchingLines,
                        textAlign: TextAlign.center,
                      ),
                    ),
                  )
                : Scrollbar(
                    controller: _scroll,
                    child: SingleChildScrollView(
                      controller: _scroll,
                      padding: const EdgeInsets.fromLTRB(14, 12, 18, 12),
                      child: SelectableText.rich(
                        TextSpan(
                          children: [
                            for (final line in lines)
                              TextSpan(
                                text: line.text,
                                style: highContrast || line.level == null
                                    ? null
                                    : TextStyle(color: _ink(line.level!, dark)),
                              ),
                          ],
                        ),
                        style: ManagerTypography.technical,
                      ),
                    ),
                  ),
          ),
        ),
      ],
    );
  }
}

Color _ink(LogLevel level, bool dark) => switch ((level, dark)) {
  (LogLevel.verbose, false) => const Color(0xff5d616b),
  (LogLevel.verbose, true) => const Color(0xffb0b4bf),
  (LogLevel.debug, false) => const Color(0xff385486),
  (LogLevel.debug, true) => const Color(0xffacbdeb),
  (LogLevel.info, false) => const Color(0xff125d64),
  (LogLevel.info, true) => const Color(0xff88d4ce),
  (LogLevel.warning, false) => const Color(0xff855000),
  (LogLevel.warning, true) => const Color(0xffefc16f),
  (LogLevel.error, false) => const Color(0xffa02d29),
  (LogLevel.error, true) => const Color(0xffffaaa4),
  (LogLevel.fatal, false) => const Color(0xff8c2448),
  (LogLevel.fatal, true) => const Color(0xffffa1c0),
};
