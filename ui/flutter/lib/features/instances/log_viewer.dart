import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter/services.dart' show Clipboard, ClipboardData;

import '../../brand.dart';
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
  builder: (dialog) => ManagerDialog(
    constraints: const BoxConstraints(maxWidth: 820),
    title: Text(title),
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
    final tokens = context.tokens;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            ExcludeSemantics(child: Text(strings.logLevel)),
            Semantics(
              label: strings.logLevel,
              child: SizedBox(
                height: 32,
                child: choice(
                  {'': strings.all, ...levels},
                  _level?.name ?? '',
                  (value) {
                    setState(() {
                      _level = value.isEmpty
                          ? null
                          : LogLevel.values.byName(value);
                    });
                    if (_scroll.hasClients) _scroll.jumpTo(0);
                  },
                  width: 156,
                ),
              ),
            ),
            SizedBox(
              height: 32,
              child: Button(
                onPressed: empty
                    ? null
                    : () =>
                          Clipboard.setData(ClipboardData(text: _buffer.text)),
                child: Text(strings.copyFullLog),
              ),
            ),
          ],
        ),
        gap12,
        Flexible(
          child: Container(
            width: double.infinity,
            height: 340,
            decoration: BoxDecoration(
              border: Border.all(
                color: tokens.cardStroke,
                width: tokens.strokeWidth,
              ),
              borderRadius: BorderRadius.circular(tokens.isClassic ? 10 : 8),
              color: tokens.terminalBackground,
            ),
            child: empty || lines.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Text(
                        !empty
                            ? strings.logNoMatchingLines
                            : widget.kind == LogKind.crash
                            ? strings.crashLogIsEmpty
                            : strings.logIsEmpty,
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
                                style: tokens.highContrast || line.level == null
                                    ? null
                                    : TextStyle(
                                        color: _ink(line.level!, tokens),
                                      ),
                              ),
                          ],
                        ),
                        style: ManagerTypography.technical.copyWith(
                          color: tokens.terminalForeground,
                        ),
                      ),
                    ),
                  ),
          ),
        ),
      ],
    );
  }
}

Color _ink(LogLevel level, ModAvdTokens tokens) => switch (level) {
  LogLevel.verbose => tokens.logVerboseInk,
  LogLevel.debug => tokens.logDebugInk,
  LogLevel.info => tokens.logInfoInk,
  LogLevel.warning => tokens.logWarningInk,
  LogLevel.error => tokens.logErrorInk,
  LogLevel.fatal => tokens.logFatalInk,
};
