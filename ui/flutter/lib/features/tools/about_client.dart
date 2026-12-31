import 'dart:async';

import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart' show LicenseRegistry;
import '../../presentation/manager_controls.dart';

import '../../brand.dart';
import '../../l10n/generated/app_localizations.dart';
import '../classic/panes/classic_pane_parts.dart';
import '../classic/state/classic_tokens.dart';

class AboutClient extends StatefulWidget {
  const AboutClient({
    super.key,
    required this.managerVersion,
    required this.packageVersion,
    required this.apiVersion,
    this.classic,
  });

  final String managerVersion;
  final String packageVersion;
  final String apiVersion;
  final ClassicTokens? classic;

  @override
  State<AboutClient> createState() => _AboutClientState();
}

class _AboutClientState extends State<AboutClient> {
  Timer? _timer;
  bool? _copied;

  Future<void> _copy(String text) async {
    bool success;
    try {
      await Clipboard.setData(ClipboardData(text: text));
      success = true;
    } catch (_) {
      success = false;
    }
    if (!mounted) return;
    _timer?.cancel();
    setState(() => _copied = success);
    _timer = Timer(
      const Duration(seconds: 2),
      () => setState(() => _copied = null),
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final classic = widget.classic;
    final rows = [
      (l.aboutClient, ModAvdBrand.version),
      (l.aboutManager, widget.managerVersion),
      (l.aboutPackage, widget.packageVersion),
      (l.aboutApi, widget.apiVersion),
    ];
    String version(String value) => value.isEmpty
        ? '—'
        : RegExp(r'^\d').hasMatch(value)
        ? 'v$value'
        : value;
    final label = switch (_copied) {
      true => l.aboutCopied,
      false => l.aboutCopyFailed,
      null => l.aboutCopyVersions,
    };
    void copy() => _copy(
      [
        '${ModAvdBrand.appName} ${l.flutterUiClient}',
        for (final (name, value) in rows) '$name  ${version(value)}',
      ].join('\n'),
    );
    final typography = FluentTheme.of(context).typography;
    final caption =
        classic?.textStyle(size: 13, color: classic.ink2) ??
        typography.body?.copyWith(
          color: FluentTheme.of(context).resources.textFillColorSecondary,
        );
    final identity = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            SizedBox.square(
              dimension: 44,
              child: ModAvdBrand.logo(l, large: true),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text.rich(
                    TextSpan(
                      text: '${ModAvdBrand.appName} ',
                      children: [
                        TextSpan(
                          text: l.flutterUiClient,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                    style: (classic?.textStyle(size: 16) ?? typography.subtitle)
                        ?.copyWith(fontWeight: FontWeight.w400),
                  ),
                  const SizedBox(height: 4),
                  Text(l.aboutDescription, style: caption),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Container(
          height: 1,
          color:
              classic?.line ??
              FluentTheme.of(context).resources.dividerStrokeColorDefault,
        ),
        const SizedBox(height: 12),
        LayoutBuilder(
          builder: (context, box) {
            final columns = box.maxWidth >= 720
                ? 4
                : box.maxWidth >= 320
                ? 2
                : 1;
            return Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                for (final (name, value) in rows)
                  SizedBox(
                    width: (box.maxWidth - 12 * (columns - 1)) / columns,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(name, style: caption),
                        const SizedBox(height: 4),
                        Text(
                          version(value),
                          style:
                              classic?.textStyle(weight: FontWeight.w600) ??
                              typography.bodyStrong,
                        ),
                      ],
                    ),
                  ),
              ],
            );
          },
        ),
        const SizedBox(height: 16),
        Align(
          alignment: Alignment.centerLeft,
          child: classic != null
              ? IntrinsicWidth(
                  child: ClassicButton(
                    label: label,
                    iconName: 'copy',
                    small: true,
                    onTap: copy,
                  ),
                )
              : Button(
                  onPressed: copy,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(FluentIcons.copy, size: 14),
                      const SizedBox(width: 8),
                      Flexible(child: Text(label)),
                    ],
                  ),
                ),
        ),
      ],
    );

    Widget card(Widget child) => classic == null
        ? surface(child)
        : Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: classic.well,
              borderRadius: BorderRadius.circular(12),
            ),
            child: child,
          );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        card(identity),
        title(l.aboutTrademarks),
        card(
          LayoutBuilder(
            builder: (context, box) {
              final dark =
                  classic?.dark ??
                  FluentTheme.of(context).brightness == Brightness.dark;
              final logo = Container(
                padding: dark
                    ? const EdgeInsets.symmetric(horizontal: 12, vertical: 8)
                    : null,
                decoration: dark
                    ? BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(6),
                      )
                    : null,
                child: SvgPicture.asset(
                  'assets/built-with-flutter.svg',
                  width: 152,
                  height: 44,
                  semanticsLabel: 'Built with Flutter',
                ),
              );
              final notice = Text(l.aboutFlutterNotice, style: caption);
              if (box.maxWidth < 520) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [logo, const SizedBox(height: 12), notice],
                );
              }
              return Row(
                children: [
                  logo,
                  const SizedBox(width: 20),
                  Expanded(child: notice),
                ],
              );
            },
          ),
        ),
        title(l.aboutLicenses),
        ManagerExpander(
          leading: const Icon(FluentIcons.document, size: 16),
          header: Text(l.aboutProjectLicense),
          content: const _LicenseAsset('assets/licenses/LICENSE.txt'),
        ),
        const SizedBox(height: 4),
        ManagerExpander(
          leading: const Icon(FluentIcons.info, size: 16),
          header: Text(l.aboutNotices),
          content: const _LicenseAsset('assets/licenses/NOTICE.txt'),
        ),
        const SizedBox(height: 4),
        ManagerExpander(
          leading: const Icon(FluentIcons.library, size: 16),
          header: Text(l.aboutDependencies),
          onStateChanged: (open) {
            if (open && !_loadDependencies) {
              setState(() => _loadDependencies = true);
            }
          },
          content: _loadDependencies
              ? const _Dependencies()
              : const SizedBox.shrink(),
        ),
      ],
    );
  }

  bool _loadDependencies = false;
}

class _LicenseAsset extends StatefulWidget {
  const _LicenseAsset(this.path);
  final String path;
  @override
  State<_LicenseAsset> createState() => _LicenseAssetState();
}

class _LicenseAssetState extends State<_LicenseAsset> {
  late final _text = rootBundle.loadString(widget.path);

  @override
  Widget build(BuildContext context) => FutureBuilder<String>(
    future: _text,
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return Text(AppLocalizations.of(context).unavailable);
      }
      if (!snapshot.hasData) return const ProgressBar();
      return _LicenseText(snapshot.requireData);
    },
  );
}

class _LicenseText extends StatelessWidget {
  const _LicenseText(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: BoxConstraints(
      maxHeight: MediaQuery.sizeOf(context).height * .44,
    ),
    child: SingleChildScrollView(
      primary: false,
      child: SelectableText(
        text,
        style: const TextStyle(fontSize: 13, height: 1.5),
      ),
    ),
  );
}

class _Dependencies extends StatefulWidget {
  const _Dependencies();
  @override
  State<_Dependencies> createState() => _DependenciesState();
}

class _DependenciesState extends State<_Dependencies> {
  late final _entries = _load();
  String _query = '';
  String? _selected;

  Future<Map<String, List<String>>> _load() async {
    final packages = <String, List<String>>{};
    await for (final entry in LicenseRegistry.licenses) {
      if (!mounted) break;
      final text = entry.paragraphs
          .map((p) => '${'  ' * (p.indent > 0 ? p.indent : 0)}${p.text}')
          .join('\n\n');
      for (final package in entry.packages) {
        (packages[package] ??= []).add(text);
      }
    }
    return packages;
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return FutureBuilder<Map<String, List<String>>>(
      future: _entries,
      builder: (context, snapshot) {
        if (snapshot.hasError) return Text(l.unavailable);
        if (!snapshot.hasData) return const ProgressBar();
        final entries = snapshot.requireData;
        final names =
            entries.keys
                .where((name) => name.toLowerCase().contains(_query))
                .toList()
              ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
        if (_selected case final name?) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Tooltip(
                    message: l.back,
                    child: IconButton(
                      icon: const Icon(FluentIcons.back),
                      onPressed: () => setState(() => _selected = null),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      name,
                      style: FluentTheme.of(context).typography.bodyStrong,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              _LicenseText(entries[name]!.join('\n\n────────\n\n')),
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextBox(
              controller: _search,
              placeholder: l.aboutSearch,
              onChanged: (value) =>
                  setState(() => _query = value.trim().toLowerCase()),
            ),
            const SizedBox(height: 8),
            if (names.isEmpty)
              Text(l.aboutNoResults)
            else
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 300),
                child: ListView.builder(
                  key: ValueKey(_query),
                  primary: false,
                  shrinkWrap: true,
                  itemCount: names.length,
                  itemBuilder: (_, i) => ListTile(
                    title: Text(names[i]),
                    trailing: const Icon(FluentIcons.chevron_right, size: 12),
                    onPressed: () => setState(() => _selected = names[i]),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  final _search = TextEditingController();
  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }
}
