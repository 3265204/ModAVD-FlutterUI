part of 'next_workspace_view.dart';

class _Environment extends StatelessWidget {
  const _Environment({required this.controller});
  final NextController controller;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) {
      final c = controller, s = context.strings;
      final report = c.report, usage = c.usage;
      final style = FluentTheme.of(context).typography.bodyStrong;
      return ManagerDialog(
        constraints: const BoxConstraints(maxWidth: 580),
        title: Text(s.appSettings),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              ManagerSettingCard(
                title: Text(s.theme),
                trailing: choice(
                  {'auto': s.followSystem, 'light': s.light, 'dark': s.dark},
                  c.theme,
                  (mode) => c.appearance(mode: mode),
                  width: 178,
                  enabled: !c.busy,
                ),
              ),
              gap8,
              ManagerSettingCard(
                title: Text(s.language),
                trailing: choice(
                  {'auto': s.followSystem, 'zh-CN': '简体中文', 'en': 'English'},
                  c.language,
                  (locale) => c.appearance(locale: locale),
                  width: 178,
                  enabled: !c.busy,
                ),
              ),
              if (c.inventory != null) ...[
                gap20,
                Text(s.nextMacEnvironment, style: style),
                gap8,
                if (c.busy)
                  const ManagerProgressBar()
                else if (report != null) ...[
                  for (final item in rows(report['items']))
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 3),
                      child: Row(
                        children: [
                          WindowsIcon(
                            item['ok'] == true
                                ? WindowsIcons.check_mark
                                : WindowsIcons.info,
                            size: 14,
                            color: item['ok'] == true
                                ? context.tokens.successInk
                                : context.tokens.cautionInk,
                          ),
                          space8,
                          Expanded(
                            child: Text(val(item['title'], val(item['id']))),
                          ),
                        ],
                      ),
                    ),
                  for (final component in rows(report['components']))
                    Text(
                      "${val(component['name'])} · ${component['installed'] == true ? s.installed : s.notInstalled}",
                    ),
                ] else
                  Text(s.nextMacFailed),
                if (usage != null) ...[
                  gap12,
                  Text(s.storageSpace, style: style),
                  gap8,
                  for (final entry in {
                    'instances_bytes': s.allInstances,
                    'components_bytes': s.installedComponents,
                    'free_bytes': s.nextMacFree,
                  }.entries)
                    if (usage[entry.key] is num)
                      Row(
                        children: [
                          Expanded(child: Text(entry.value)),
                          Text(s.formatSize(usage[entry.key])),
                        ],
                      ),
                ],
              ],
              gap12,
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: HyperlinkButton(
                  onPressed: () => nextLicenses(context),
                  child: Text(s.nextMacLicenses),
                ),
              ),
            ],
          ),
        ),
        actions: [
          Button(onPressed: () => Navigator.pop(context), child: Text(s.close)),
        ],
      );
    },
  );
}
