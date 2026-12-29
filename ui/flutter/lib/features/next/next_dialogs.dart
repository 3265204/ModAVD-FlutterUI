import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter/foundation.dart' show LicenseRegistry;

import '../../domain/next_workspace.dart';
import '../../domain/values.dart';
import '../../l10n/locale_policy.dart';
import '../../motion_overlays.dart';
import '../../presentation/manager_controls.dart';
import '../../presentation/manager_text.dart';

Future<bool> confirmDevice(
  BuildContext context,
  NextInstance item, {
  required bool remove,
}) async {
  final s = context.strings;
  final action = remove ? s.deletePermanently : s.installApk;
  return await showManagerDialog<bool>(
        context: context,
        builder: (dialog) => ManagerDialog(
          title: Text(remove ? s.removeInstance : s.installApk),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(s.nextMacInstance(s.instanceLabel(item.row))),
              gap12,
              Text(remove ? s.permanentDeleteWarning : s.nextMacInstallWarning),
            ],
          ),
          actions: [
            Button(
              autofocus: true,
              onPressed: () => Navigator.pop(dialog, false),
              child: Text(s.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialog, true),
              child: Text(action),
            ),
          ],
        ),
      ) ??
      false;
}

class ProfileEditor extends StatefulWidget {
  const ProfileEditor({super.key, required this.engine, this.item});
  final Json engine;
  final NextInstance? item;
  @override
  State<ProfileEditor> createState() => _ProfileEditorState();
}

class _ProfileEditorState extends State<ProfileEditor> {
  final title = TextEditingController();
  late int cpu, memory, fps, resolution, dpi;
  late String orientation;
  int disk = 0;

  @override
  void initState() {
    super.initState();
    final row = widget.item?.row, cfg = obj(row?['config']);
    if (row != null) title.text = val(row['title'], val(row['name']));
    int number(String key, String fallback) =>
        cfg[key] as int? ?? widget.engine[fallback] as int? ?? 0;
    cpu = number('cpu', 'default_cpu');
    memory = number('memory_mb', 'default_memory_mb');
    fps = number('fps', 'default_fps');
    resolution = cfg['resolution'] as int? ?? 720;
    orientation = val(cfg['orientation'], 'landscape');
    dpi = cfg['dpi_setting'] as int? ?? 0;
  }

  @override
  void dispose() {
    title.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.strings, creating = widget.item == null;
    final ready =
        title.text.trim().isNotEmpty && cpu > 0 && memory > 0 && fps > 0;
    Iterable<int> values(String key) =>
        (widget.engine[key] as List? ?? []).whereType<int>();
    Widget field(
      String caption,
      Iterable<int> choices,
      int value,
      ValueChanged<int> changed, {
      String Function(int)? display,
    }) {
      final options = {
        for (final n in {...choices, value}) '$n': display?.call(n) ?? '$n',
      };
      return InfoLabel(
        label: caption,
        child: choice(
          options,
          '$value',
          (v) => setState(() => changed(int.parse(v))),
          width: 210,
        ),
      );
    }

    String automatic(int n) => n == 0 ? s.automatic : '$n';
    return ManagerDialog(
      constraints: const BoxConstraints(maxWidth: 530),
      title: Text(creating ? s.createInstance : s.configuration),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            InfoLabel(
              label: s.instanceName,
              child: TextBox(
                controller: title,
                autofocus: creating,
                placeholder: s.nextMacNewProfile,
                maxLength: 80,
                onChanged: (_) => setState(() {}),
              ),
            ),
            gap12,
            Wrap(
              spacing: 14,
              runSpacing: 12,
              children: [
                field(
                  s.processor,
                  values('cpu_choices'),
                  cpu,
                  (v) => cpu = v,
                  display: s.coreCount,
                ),
                field(
                  s.memory,
                  values('memory_choices'),
                  memory,
                  (v) => memory = v,
                  display: (n) => s.formatSize(n << 20),
                ),
                field(
                  s.resolution,
                  [720, 1080],
                  resolution,
                  (v) => resolution = v,
                  display: (v) => '${v}p',
                ),
                field(
                  s.frameRate,
                  values('fps_choices'),
                  fps,
                  (v) => fps = v,
                  display: (v) => '$v Hz',
                ),
                InfoLabel(
                  label: s.orientation,
                  child: choice(
                    {'landscape': s.landscape, 'portrait': s.portrait},
                    orientation,
                    (v) => setState(() => orientation = v),
                    width: 210,
                  ),
                ),
                field(
                  s.nextMacDpi,
                  [0, 160, 240, 320, 480],
                  dpi,
                  (v) => dpi = v,
                  display: automatic,
                ),
                if (creating)
                  field(
                    s.diskGb,
                    [0, 16, 32, 64, 128],
                    disk,
                    (v) => disk = v,
                    display: automatic,
                  ),
              ],
            ),
          ],
        ),
      ),
      actions: [
        Button(onPressed: () => Navigator.pop(context), child: Text(s.cancel)),
        FilledButton(
          onPressed: ready
              ? () => Navigator.pop(
                  context,
                  NextProfile(
                    title: title.text.trim(),
                    cpu: cpu,
                    memory: memory,
                    fps: fps,
                    resolution: resolution,
                    orientation: orientation,
                    dpi: dpi,
                    data: disk,
                  ),
                )
              : null,
          child: Text(creating ? s.create : s.save),
        ),
      ],
    );
  }
}

Future<void> nextLicenses(BuildContext context) {
  final notices = LicenseRegistry.licenses.toList();
  return showManagerDialog<void>(
    context: context,
    builder: (dialog) => ManagerDialog(
      constraints: const BoxConstraints(maxWidth: 680),
      title: Text(context.strings.nextMacLicenses),
      content: SizedBox(
        height: 380,
        child: FutureBuilder(
          future: notices,
          builder: (context, snapshot) {
            if (snapshot.hasError) return Text(context.strings.nextMacFailed);
            final items = snapshot.data;
            if (items == null) return const Center(child: ProgressRing());
            return ListView.builder(
              itemCount: items.length,
              itemBuilder: (context, i) {
                final entry = items[i];
                return Padding(
                  padding: const EdgeInsets.only(bottom: 18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        entry.packages.join(', '),
                        style: FluentTheme.of(context).typography.bodyStrong,
                      ),
                      gap8,
                      Text(
                        entry.paragraphs
                            .map((paragraph) => paragraph.text)
                            .join('\n\n'),
                      ),
                    ],
                  ),
                );
              },
            );
          },
        ),
      ),
      actions: [
        Button(
          onPressed: () => Navigator.pop(dialog),
          child: Text(context.strings.close),
        ),
      ],
    ),
  );
}
