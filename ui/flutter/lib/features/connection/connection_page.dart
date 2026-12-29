import 'package:file_selector/file_selector.dart';
import 'package:fluent_ui/fluent_ui.dart';

import '../../brand.dart';
import '../../l10n/locale_policy.dart';
import '../../presentation/manager_controls.dart';
import '../../presentation/manager_text.dart';
import '../../presentation/manager_typography.dart';

class ConnectionPage extends StatelessWidget {
  const ConnectionPage({
    super.key,
    required this.connecting,
    required this.issue,
    required this.folder,
    required this.progress,
    required this.discoveredRoots,
    required this.onConnect,
    required this.onConnectRoot,
    required this.onRefreshDiscovery,
    this.onAppearance,
  });

  final VoidCallback? onAppearance;
  final bool connecting;
  final Object? issue;
  final TextEditingController folder;
  final Widget progress;
  final List<String> discoveredRoots;
  final ValueChanged<bool> onConnect;
  final ValueChanged<String> onConnectRoot;
  final VoidCallback onRefreshDiscovery;

  Color _errorInk(BuildContext context) => context.tokens.criticalInk;

  Widget _muted(BuildContext context, String text, [double size = 12]) => Text(
    text,
    style: TextStyle(color: secondaryInk(context), fontSize: size, height: 1.5),
  );

  @override
  Widget build(BuildContext context) {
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
              Row(
                children: [
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: ModAvdBrand.logo(strings, large: true),
                    ),
                  ),
                  if (onAppearance != null)
                    Tooltip(
                      message: strings.appearanceLanguage,
                      child: IconButton(
                        key: const ValueKey('welcome-settings'),
                        icon: const Icon(FluentIcons.settings),
                        onPressed: connecting ? null : onAppearance,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 20),
              Text(
                connecting ? strings.openingModAvd : strings.launchModAvd,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w600,
                  fontVariations: ManagerTypography.semibold,
                ),
              ),
              gap8,
              _muted(
                context,
                connecting
                    ? strings.loadingInstances
                    : strings.selectInstallHintText,
                14,
              ),
              const SizedBox(height: 24),
              if (discoveredRoots.isNotEmpty) ...[
                surface(
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              strings.connectExisting,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                fontVariations: ManagerTypography.semibold,
                              ),
                            ),
                          ),
                          Button(
                            onPressed: connecting ? null : onRefreshDiscovery,
                            child: const WindowsIcon(
                              WindowsIcons.refresh,
                              size: 13,
                            ),
                          ),
                        ],
                      ),
                      gap8,
                      for (final root in discoveredRoots)
                        Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Row(
                            children: [
                              const WindowsIcon(
                                WindowsIcons.devices3,
                                size: 15,
                              ),
                              space8,
                              Expanded(
                                child: Text(
                                  root,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              space8,
                              Button(
                                onPressed: connecting
                                    ? null
                                    : () => onConnectRoot(root),
                                child: Text(strings.connectExisting),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                  pad: 20,
                ),
                gap12,
              ],
              surface(
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      strings.installDirectory,
                      style: const TextStyle(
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
                                : () => onConnect(true),
                            child: Text(strings.launchAndConnect),
                          ),
                          Button(
                            onPressed: connecting || value.text.trim().isEmpty
                                ? null
                                : () => onConnect(false),
                            child: Text(strings.connectExisting),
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
            ],
          ),
        ),
      ),
    );
  }
}
