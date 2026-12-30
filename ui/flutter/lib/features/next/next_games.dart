import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter/services.dart' show MethodChannel, PlatformException;
import 'package:path/path.dart' as p;

import '../tools/target_dialogs.dart';
import '../../domain/next_games.dart';
import '../../domain/values.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../l10n/locale_policy.dart';
import '../../motion_overlays.dart';
import '../../presentation/manager_controls.dart';
import '../../presentation/manager_text.dart';

const nextBridge = MethodChannel('modavd/next');

extension GameText on AppLocalizations {
  String titleFor(PlayCoverGame game) => switch (game) {
    PlayCoverGame.arknights => nextMacArknights,
    PlayCoverGame.endfield => nextMacEndfield,
    PlayCoverGame.reverse => nextMacReverse,
  };
}

class GamePicker extends StatefulWidget {
  const GamePicker({
    super.key,
    required this.item,
    required this.windows,
    required this.newPackage,
  });
  final Json item;
  final bool windows, newPackage;
  @override
  State<GamePicker> createState() => _GamePickerState();
}

class _GamePickerState extends State<GamePicker> {
  final _name = TextEditingController(), _target = TextEditingController();
  List<PlayCoverGame>? _games;
  PlayCoverGame? _source;
  String? _apk;
  bool _consent = false, _failed = false;
  late bool _window = widget.windows;

  @override
  void initState() {
    super.initState();
    _read();
  }

  Future<void> _read() async {
    List<PlayCoverGame> found;
    try {
      found = PlayCoverGame.detected(
        await nextBridge.invokeListMethod<String>('playCover') ?? [],
      );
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
    final strings = context.strings;
    String? path;
    try {
      path = await pickApk(
        strings,
        strings.instanceLabel(widget.item),
        widget.item['index'] as int,
      );
    } on PlatformException {
      if (mounted) setState(() => _failed = true);
      return;
    }
    if (mounted && source == _source && _consent && path != null) {
      setState(() => _apk = path);
    }
  }

  // Fluent's Checkbox lays its content out in an unconstrained Row.
  // Reserve the indicator and gap so long translated labels can wrap.
  Widget _check(
    String label,
    bool checked,
    ValueChanged<bool> change, {
    Key? key,
  }) => LayoutBuilder(
    builder: (_, bounds) => Checkbox(
      key: key,
      checked: checked,
      content: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: (bounds.maxWidth - 32).clamp(0.0, double.infinity),
        ),
        child: Text(label),
      ),
      onChanged: (v) => setState(() => change(v == true)),
    ),
  );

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
              s.nextMacInstance(s.instanceLabel(widget.item)),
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
                _check(s.nextMacConsent, _consent, (v) {
                  _consent = v;
                  _apk = null;
                }, key: const ValueKey('separate-client')),
                if (_consent) ...[
                  gap12,
                  Text(s.nextMacCheckGame),
                  gap8,
                  if (!widget.newPackage) Text(s.nextMacUnsupported),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      Button(
                        onPressed: widget.newPackage ? _choose : null,
                        child: Text(s.nextMacApk),
                      ),
                      HyperlinkButton(
                        onPressed: () async {
                          try {
                            await nextBridge.invokeMethod<void>(
                              'website',
                              game.website,
                            );
                          } on PlatformException {
                            if (mounted) setState(() => _failed = true);
                          }
                        },
                        child: Text(s.nextMacOfficial),
                      ),
                    ],
                  ),
                  if (_failed) Text(s.nextMacFailed),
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
              if (widget.windows && (game == null || _consent)) ...[
                gap12,
                _check(s.nextMacOpenWindow, _window, (v) => _window = v),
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
