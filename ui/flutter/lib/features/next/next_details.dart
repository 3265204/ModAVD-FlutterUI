part of 'next_workspace_view.dart';

class _Details extends StatelessWidget {
  const _Details({
    super.key,
    required this.controller,
    required this.item,
    required this.power,
    required this.configure,
    required this.remove,
    required this.install,
  });
  final NextController controller;
  final NextInstance item;
  final InstancePower power;
  final VoidCallback configure, remove, install;

  @override
  Widget build(BuildContext context) {
    final c = controller, s = context.strings;
    final typography = FluentTheme.of(context).typography;
    Widget command(String title, NextOperation op, {bool primary = false}) {
      final onPressed = c.busy ? null : () => c.power(item, op);
      final key = ValueKey('next-${op.name}');
      return primary
          ? FilledButton(key: key, onPressed: onPressed, child: Text(title))
          : Button(key: key, onPressed: onPressed, child: Text(title));
    }

    Widget rule() => Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Container(color: context.tokens.dividerStroke, height: 1),
    );

    return ListView(
      key: ValueKey(item.boot),
      padding: const EdgeInsets.all(18),
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                s.instanceLabel(item.row),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: typography.subtitle,
              ),
            ),
            space8,
            PowerMark(power),
          ],
        ),
        gap12,
        if (!item.supported)
          Text(s.nextMacUnsupported)
        else if (item.offline || item.online) ...[
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (c.windows && !item.window)
                command(
                  item.offline ? s.nextMacNewWindow : s.nextMacOpenWindow,
                  NextOperation.open,
                  primary: true,
                ),
              if (item.offline)
                command(
                  s.nextMacHeadless,
                  NextOperation.start,
                  primary: !c.windows,
                ),
              if (item.online && c.windows && item.window) ...[
                command(s.nextMacShow, NextOperation.show, primary: true),
                command(s.nextMacHide, NextOperation.hide),
                command(s.nextMacDetach, NextOperation.detach),
              ],
              if (item.online) ...[
                command(s.shutdownInstance, NextOperation.stop),
                Button(
                  key: const ValueKey('capture-frame'),
                  onPressed: c.busy ? null : () => c.capture(item),
                  child: Text(s.manualScreenshot),
                ),
              ],
            ],
          ),
          if (!c.windows || item.offline) ...[
            gap8,
            Text(
              !c.windows ? s.nextMacNoWindow : s.nextMacOfflineHint,
              style: TextStyle(color: secondaryInk(context), fontSize: 12),
            ),
          ],
        ] else if (item.resumable)
          command(s.retryInitialization, NextOperation.resume)
        else
          Text(s.nextMacBusy),
        if (item.supported) ...[
          rule(),
          GameShortcuts(item: item, controller: c),
          rule(),
          MaaPanel(
            key: ValueKey(('maa', item.boot)),
            item: item,
            controller: c,
          ),
        ],
        rule(),
        Row(
          children: [
            Expanded(child: Text(s.overview, style: typography.bodyStrong)),
            if (item.editable)
              Button(
                onPressed: c.busy ? null : configure,
                child: Text(s.configuration),
              ),
          ],
        ),
        gap12,
        for (final entry in instanceFacts(item.row, s).entries)
          Padding(
            padding: const EdgeInsets.only(bottom: 7),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 2,
                  child: Text(
                    entry.key.label(s),
                    style: TextStyle(color: secondaryInk(context)),
                  ),
                ),
                space8,
                Expanded(
                  flex: 3,
                  child: Text(entry.value, textAlign: TextAlign.end),
                ),
              ],
            ),
          ),
        if (item.online && item.row['adb_address'] is String)
          Row(
            children: [
              Expanded(child: Text(item.row['adb_address'] as String)),
              Tooltip(
                message: s.copyAddress,
                child: IconButton(
                  icon: const WindowsIcon(WindowsIcons.copy, size: 14),
                  onPressed: c.busy
                      ? null
                      : () => Clipboard.setData(
                          ClipboardData(
                            text: item.row['adb_address'] as String,
                          ),
                        ),
                ),
              ),
            ],
          ),
        if (item.supported) ...[
          gap12,
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (c.windows && item.editable)
                command(s.nextMacAndroid, NextOperation.settings),
              if (item.online) ...[
                Button(
                  onPressed: c.busy ? null : install,
                  child: Text(s.installApk),
                ),
              ],
              if (item.offline || item.failed)
                Button(
                  onPressed: c.busy ? null : remove,
                  child: Text(s.removeInstance),
                ),
            ],
          ),
        ],
      ],
    );
  }
}

class _Feedback extends StatelessWidget {
  const _Feedback(this.c);
  final NextController c;

  @override
  Widget build(BuildContext context) {
    final s = context.strings, t = context.tokens;
    final error = c.error;
    final caution =
        !c.busy &&
        (c.notice == NextNotice.drawTimeout ||
            c.notice == NextNotice.drawUnknown);
    final label = error != null
        ? _message(s, error)
        : c.busy
        ? (c.operation == NextOperation.game
              ? s.nextMacStartingGame
              : c.operation == null
              ? s.nextMacRefreshing
              : s.nextMacStatus)
        : switch (c.notice) {
            NextNotice.nextBoot => s.nextMacApplies,
            NextNotice.cleaned => s.nextMacCleaned,
            NextNotice.ready => s.nextMacReady,
            NextNotice.drawn => s.nextMacDrawn,
            NextNotice.drawTimeout => s.nextMacDrawTimeout,
            NextNotice.drawUnknown => s.nextMacDrawUnknown,
            _ => s.nextMacDone,
          };
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 4, 12, 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: error != null
            ? t.criticalFill
            : c.busy
            ? t.infoFill
            : caution
            ? t.cautionFill
            : t.successFill,
        borderRadius: BorderRadius.circular(7),
      ),
      child: Row(
        children: [
          WindowsIcon(
            error != null || caution
                ? WindowsIcons.warning
                : c.busy
                ? WindowsIcons.info
                : WindowsIcons.check_mark,
            size: 15,
            color: error != null
                ? t.criticalInk
                : c.busy
                ? t.infoInk
                : caution
                ? t.cautionInk
                : t.successInk,
          ),
          space8,
          Expanded(child: Semantics(liveRegion: true, child: Text(label))),
          if (!c.busy)
            IconButton(
              onPressed: c.dismiss,
              icon: const WindowsIcon(WindowsIcons.cancel, size: 13),
            )
          else
            const SizedBox(height: 30),
        ],
      ),
    );
  }

  String _message(AppLocalizations s, NextError error) => switch (error) {
    NextError.workspace => s.nextMacUnavailable,
    NextError.bundle => s.nextMacBundle,
    NextError.invalid => s.nextMacInvalid,
    NextError.stale => s.instanceChanged,
    NextError.busy => s.nextMacBusy,
    NextError.ports => s.nextMacPorts,
    NextError.notReady => s.nextMacNotReady,
    NextError.window => s.nextMacWindowError,
    NextError.timeout => s.nextMacTimeout,
    NextError.unconfirmedStop => s.nextMacStopError,
    NextError.settings => s.nextMacSettingsError,
    NextError.game => s.nextMacGameError,
    NextError.wrongPackage => s.nextMacWrongPackage,
    NextError.alreadyInstalled => s.nextMacExistsPackage,
    NextError.apk => s.nextMacApkError,
    NextError.query => s.nextMacQuery,
    NextError.needsInstall => s.nextMacNeedsInstall,
    NextError.unsupported => s.nextMacUnsupported,
    NextError.export => s.nextMacExportError,
    NextError.exists => s.nextMacExists,
    NextError.preferences => s.nextMacPreferences,
    NextError.screen => s.nextMacScreenError,
    NextError.failed => s.nextMacFailed,
  };
}
