part of 'next_workspace_view.dart';

/// A manual frame stays visible underneath the instance rows. Never poll for
/// images, or keep showing a previous boot in an enlarged view.
class _Snapshot extends StatelessWidget {
  const _Snapshot({required this.controller, required this.item});

  final NextController controller;
  final NextInstance item;

  Widget _image(BuildContext context, {bool enlarged = false}) {
    final preview = controller.preview;
    if (preview == null || preview.boot != item.boot) {
      return Text(context.strings.captureInstanceChanged);
    }
    return Image.memory(
      preview.bytes,
      fit: BoxFit.contain,
      cacheWidth: enlarged ? null : 960,
      semanticLabel: context.strings.emulatorSnapshot,
      errorBuilder: (context, error, stack) =>
          Text(context.strings.frameDecodeFailed),
    );
  }

  void _enlarge(BuildContext context) {
    final s = context.strings;
    showManagerDialog<void>(
      context: context,
      builder: (dialog) => ManagerDialog(
        constraints: const BoxConstraints(maxWidth: 1000),
        title: Text(s.nextMacSnapshot),
        content: ListenableBuilder(
          listenable: controller,
          builder: (context, _) => _image(context, enlarged: true),
        ),
        actions: [
          Button(onPressed: () => Navigator.pop(dialog), child: Text(s.close)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = context.strings;
    return Container(
      key: const ValueKey('manual-preview'),
      margin: const EdgeInsets.symmetric(horizontal: 18),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: context.tokens.dividerStroke)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  s.nextMacSnapshot,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: FluentTheme.of(context).typography.caption,
                ),
              ),
              Tooltip(
                message: s.refreshScreen,
                child: IconButton(
                  onPressed: controller.busy
                      ? null
                      : () => controller.capture(item),
                  icon: const WindowsIcon(WindowsIcons.refresh, size: 14),
                ),
              ),
              Tooltip(
                message: s.close,
                child: IconButton(
                  key: const ValueKey('close-preview'),
                  onPressed: controller.busy ? null : controller.closePreview,
                  icon: const WindowsIcon(WindowsIcons.cancel, size: 14),
                ),
              ),
            ],
          ),
          Expanded(
            child: Tooltip(
              message: s.nextMacEnlarge,
              child: Button(
                key: const ValueKey('enlarge-preview'),
                style: subtleCommand(context),
                onPressed: () => _enlarge(context),
                child: _image(context),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
