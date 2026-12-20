import 'package:file_selector/file_selector.dart';
import 'package:fluent_ui/fluent_ui.dart';

import '../../brand.dart';
import '../../domain/manager_launch.dart';
import '../../l10n/locale_policy.dart';
import '../../presentation/manager_controls.dart';
import '../../presentation/manager_text.dart';
import '../../presentation/manager_typography.dart';

class ConnectionPage extends StatelessWidget {
  const ConnectionPage({
    super.key,
    required this.entry,
    required this.connecting,
    required this.issue,
    required this.advanced,
    required this.folder,
    required this.progress,
    required this.onClose,
    required this.onAdvanced,
    required this.onConnect,
  });

  final ManagerLaunch entry;
  final bool connecting, advanced;
  final Object? issue;
  final TextEditingController folder;
  final Widget progress;
  final VoidCallback onClose;
  final ValueChanged<bool> onAdvanced, onConnect;

  Color _errorInk(BuildContext context) => context.tokens.criticalInk;

  Widget _muted(BuildContext context, String text, [double size = 12]) => Text(
    text,
    style: TextStyle(color: secondaryInk(context), fontSize: size, height: 1.5),
  );

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    final bad = _errorInk(context);
    final legacy = entry.permitsManualConnection;
    return !legacy || !advanced
        ? Center(
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ModAvdBrand.logo(strings, large: true),
                    gap12,
                    Text(
                      entry == ManagerLaunch.managed
                          ? strings.openingModAvd
                          : strings.launchModAvd,
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w600,
                        fontVariations: ManagerTypography.semibold,
                      ),
                    ),
                    gap8,
                    if (connecting) ...[
                      _muted(context, strings.loadingInstances, 14),
                      gap12,
                      progress,
                    ] else if (issue != null) ...[
                      Text(
                        strings.errorText(issue!),
                        style: TextStyle(color: bad),
                      ),
                      gap12,
                      Button(onPressed: onClose, child: Text(strings.close)),
                    ] else if (!legacy) ...[
                      _muted(context, strings.packageEntryOnlyText, 14),
                      gap12,
                      Button(onPressed: onClose, child: Text(strings.close)),
                    ] else ...[
                      _muted(context, strings.startupHintText, 14),
                      gap12,
                      Button(
                        onPressed: () => onAdvanced(true),
                        child: Text(strings.advancedConnection),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          )
        : _diagnosticForm(context);
  }

  Widget _diagnosticForm(BuildContext context) {
    final strings = context.strings;
    final bad = _errorInk(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 536),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ModAvdBrand.logo(strings, large: true),
              const SizedBox(height: 20),
              Text(
                strings.advancedConnection,
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w600,
                  fontVariations: ManagerTypography.semibold,
                ),
              ),
              gap8,
              _muted(context, strings.selectInstallHintText, 14),
              const SizedBox(height: 24),
              surface(
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      strings.installDirectory,
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontVariations: ManagerTypography.semibold,
                      ),
                    ),
                    gap8,
                    Row(
                      children: [
                        Expanded(
                          child: FocusAccentFrame(
                            child: TextBox(
                              controller: folder,
                              placeholder: strings.installExampleText,
                              enabled: !connecting,
                              highlightColor: Colors.transparent,
                            ),
                          ),
                        ),
                        space8,
                        Button(
                          onPressed: connecting
                              ? null
                              : () async {
                                  final path = await getDirectoryPath(
                                    confirmButtonText:
                                        strings.chooseInstallation,
                                  );
                                  if (path != null && context.mounted) {
                                    folder.text = path;
                                  }
                                },
                          child: Text(strings.browse),
                        ),
                      ],
                    ),
                    gap12,
                    ValueListenableBuilder<TextEditingValue>(
                      valueListenable: folder,
                      builder: (_, value, _) => Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          FilledButton(
                            onPressed: connecting || value.text.trim().isEmpty
                                ? null
                                : () => onConnect(false),
                            child: Text(strings.connectExisting),
                          ),
                          Button(
                            onPressed: connecting || value.text.trim().isEmpty
                                ? null
                                : () => onConnect(true),
                            child: Text(strings.launchAndConnect),
                          ),
                        ],
                      ),
                    ),
                    if (connecting) ...[gap12, progress],
                    if (issue != null) ...[
                      gap12,
                      Text(
                        strings.errorText(issue!),
                        style: TextStyle(color: bad),
                      ),
                    ],
                  ],
                ),
                pad: 24,
              ),
              gap12,
              _muted(context, strings.localSessionHint),
              gap8,
              Button(
                onPressed: connecting ? null : () => onAdvanced(false),
                child: Text(strings.back),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
