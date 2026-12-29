import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter/services.dart' show Clipboard, ClipboardData;
import 'package:path/path.dart' as p;

import '../../application/next_controller.dart';
import '../../domain/next_games.dart';
import '../../domain/next_workspace.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../l10n/locale_policy.dart';
import '../../motion_overlays.dart';
import '../../presentation/manager_controls.dart';
import '../../presentation/manager_text.dart';

extension GameText on AppLocalizations {
  String titleFor(PlayCoverGame game) => switch (game) {
    PlayCoverGame.arknights => nextMacArknights,
    PlayCoverGame.endfield => nextMacEndfield,
    PlayCoverGame.reverse => nextMacReverse,
  };
}

class GamePicker extends StatefulWidget {
  const GamePicker({super.key, required this.controller, required this.item});
  final NextController controller;
  final NextInstance item;
  @override
  State<GamePicker> createState() => _GamePickerState();
}

class _GamePickerState extends State<GamePicker> {
  final _name = TextEditingController(), _target = TextEditingController();
  List<PlayCoverGame>? _games;
  PlayCoverGame? _source;
  String? _apk;
  bool _consent = false;
  late bool _window = widget.controller.windows;

  @override
  void initState() {
    super.initState();
    _read();
  }

  Future<void> _read() async {
    List<PlayCoverGame> found;
    try {
      found = await widget.controller.discover();
    } catch (_) {
      found = [];
    }
    if (mounted) {
      setState(() {
        _games = found;
        _source = found.firstOrNull;
      });
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _target.dispose();
    super.dispose();
  }

  Future<void> _choose() async {
    final source = _source;
    final path = await widget.controller.chooseApk();
    if (mounted && source == _source && _consent && path != null) {
      setState(() => _apk = path);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.strings, game = _source, games = _games;
    final canLaunch =
        games != null &&
        (game == null
            ? validGameLabel(_name.text) && validGameTarget(_target.text.trim())
            : _consent);
    return ManagerDialog(
      constraints: const BoxConstraints(maxWidth: 560),
      title: Text(s.nextMacAddGame),
      content: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              s.nextMacInstance(s.instanceLabel(widget.item.row)),
              style: TextStyle(color: secondaryInk(context)),
            ),
            gap12,
            if (games == null)
              const ManagerProgressBar()
            else ...[
              if (games.isEmpty)
                Text(s.nextMacNoPlayCover)
              else
                choice(
                  {
                    for (final g in games)
                      g.bundle: 'PlayCover · ${s.titleFor(g)}',
                    'installed': s.nextMacInstalled,
                  },
                  game?.bundle ?? 'installed',
                  (key) => setState(() {
                    _source = games.where((g) => g.bundle == key).firstOrNull;
                    _consent = false;
                    _apk = null;
                  }),
                  width: 440,
                ),
              gap12,
              if (game != null) ...[
                // Keep changing display values out of read-only text-field
                // semantics. Flutter macOS AX can try to edit them on update.
                Text(game.package),
                gap12,
                Text(
                  s.nextMacKeepSession,
                  style: FluentTheme.of(context).typography.bodyStrong,
                ),
                gap8,
                Text(s.nextMacSessionHint),
                gap12,
                Checkbox(
                  key: const ValueKey('separate-client'),
                  checked: _consent,
                  content: Text(s.nextMacConsent),
                  onChanged: (v) => setState(() {
                    _consent = v == true;
                    _apk = null;
                  }),
                ),
                if (_consent) ...[
                  gap12,
                  Text(s.nextMacCheckGame),
                  gap8,
                  if (!widget.controller.newPackage) Text(s.nextMacUnsupported),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      Button(
                        onPressed: widget.controller.newPackage
                            ? _choose
                            : null,
                        child: Text(s.nextMacApk),
                      ),
                      HyperlinkButton(
                        onPressed: () => widget.controller.website(game),
                        child: Text(s.nextMacOfficial),
                      ),
                    ],
                  ),
                  if (_apk != null)
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            p.basename(_apk!),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        HyperlinkButton(
                          onPressed: () => setState(() => _apk = null),
                          child: Text(s.nextMacClearApk),
                        ),
                      ],
                    ),
                ],
              ] else ...[
                InfoLabel(
                  label: s.nextMacGameName,
                  child: TextBox(
                    key: const ValueKey('game-name'),
                    controller: _name,
                    maxLength: 80,
                    onChanged: (_) => setState(() {}),
                  ),
                ),
                gap12,
                InfoLabel(
                  label: s.nextMacPackage,
                  child: TextBox(
                    key: const ValueKey('game-target'),
                    controller: _target,
                    placeholder: 'com.example.game',
                    onChanged: (_) => setState(() {}),
                  ),
                ),
              ],
              if (widget.controller.windows && (game == null || _consent)) ...[
                gap12,
                Checkbox(
                  checked: _window,
                  content: Text(s.nextMacOpenWindow),
                  onChanged: (v) => setState(() => _window = v == true),
                ),
              ],
            ],
          ],
        ),
      ),
      actions: [
        Button(onPressed: () => Navigator.pop(context), child: Text(s.cancel)),
        FilledButton(
          key: const ValueKey('add-and-launch'),
          onPressed: canLaunch
              ? () {
                  final request = game == null
                      ? GameRequest.existing(
                          _target.text.trim(),
                          _name.text.trim(),
                          window: _window,
                        )
                      : GameRequest.separate(
                          game,
                          s.titleFor(game),
                          consent: _consent,
                          window: _window,
                          apk: _apk,
                        );
                  Navigator.pop(context, request);
                }
              : null,
          child: Text(s.nextMacPlay),
        ),
      ],
    );
  }
}

class GameShortcuts extends StatelessWidget {
  const GameShortcuts({
    super.key,
    required this.controller,
    required this.item,
  });
  final NextController controller;
  final NextInstance item;

  Future<void> _add(BuildContext context) async {
    final request = await showManagerDialog<GameRequest>(
      context: context,
      builder: (_) => GamePicker(controller: controller, item: item),
    );
    if (context.mounted &&
        request != null &&
        controller.current?.boot == item.boot) {
      await controller.play(item, request);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.strings;
    final enabled = !controller.busy && item.editable;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                s.nextMacGames,
                style: FluentTheme.of(context).typography.bodyStrong,
              ),
            ),
            Button(
              key: const ValueKey('add-game'),
              onPressed: enabled ? () => _add(context) : null,
              child: Text(s.nextMacAddGame),
            ),
          ],
        ),
        for (final game in controller.games(item))
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: ManagerSettingCard(
              compact: true,
              title: Text(game.label, overflow: TextOverflow.ellipsis),
              description: Text(game.target, overflow: TextOverflow.ellipsis),
              onPressed: enabled
                  ? () => controller.play(
                      item,
                      GameRequest.existing(
                        game.target,
                        game.label,
                        window: controller.windows,
                      ),
                    )
                  : null,
              trailing: Tooltip(
                message: s.nextMacRemoveGame,
                child: IconButton(
                  icon: const WindowsIcon(WindowsIcons.delete, size: 14),
                  onPressed: controller.busy
                      ? null
                      : () => controller.forget(game: game),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class MaaPanel extends StatelessWidget {
  const MaaPanel({super.key, required this.item, required this.controller});
  final NextInstance item;
  final NextController controller;

  @override
  Widget build(BuildContext context) {
    final s = context.strings;
    final pair = controller.connection;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                s.nextMacMaa,
                style: FluentTheme.of(context).typography.bodyStrong,
              ),
            ),
            Button(
              key: const ValueKey('export-maa'),
              onPressed: !controller.busy && item.online
                  ? () => controller.exportMaa(item)
                  : null,
              child: Text(s.nextMacExport),
            ),
          ],
        ),
        gap8,
        Text(
          s.nextMacMaaTip,
          style: TextStyle(fontSize: 12, color: secondaryInk(context)),
        ),
        if (item.online && pair != null && pair.boot == item.boot) ...[
          gap8,
          Text(s.nextMacMaaHelp),
          gap8,
          Text(pair.path),
          Text(pair.serial),
          gap8,
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              Button(
                onPressed: () =>
                    Clipboard.setData(ClipboardData(text: pair.path)),
                child: Text(s.nextMacCopyAdb),
              ),
              Button(
                onPressed: () =>
                    Clipboard.setData(ClipboardData(text: pair.serial)),
                child: Text(s.nextMacCopySerial),
              ),
            ],
          ),
        ],
      ],
    );
  }
}
