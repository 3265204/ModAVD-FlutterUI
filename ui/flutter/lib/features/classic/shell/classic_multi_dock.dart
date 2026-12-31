import 'dart:async' show unawaited;
import 'dart:math' as math;

import 'package:fluent_ui/fluent_ui.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../state/classic_boot_gate.dart';
import '../state/classic_card_look.dart';
import '../state/classic_format.dart';
import '../state/classic_icons.dart';
import '../state/classic_multi_state.dart';
import '../state/classic_store.dart';
import '../state/classic_tokens.dart';

/// Floating cocoa bottom action bar for multi-select (`internal/ui/web/js/multi.js`
/// & `.dock` in `app.css`).
class ClassicMultiDock extends StatelessWidget {
  const ClassicMultiDock({
    super.key,
    required this.appWidth,
    required this.paneOpen,
    required this.batchPaneOpen,
    required this.store,
    required this.cardLook,
    required this.multi,
    required this.onBoot,
    required this.onStop,
    required this.onOpenBatchPane,
    required this.onDeleteInstances,
    required this.onSaveBatch,
  });

  final double appWidth;
  final bool paneOpen;
  final bool batchPaneOpen;
  final ClassicStore store;
  final ClassicCardLook cardLook;
  final ClassicMultiController multi;

  final void Function(List<int> indices, {required bool bare}) onBoot;
  final void Function(List<int> indices) onStop;
  final void Function({String? field}) onOpenBatchPane;
  final Future<void> Function(List<int> indices) onDeleteInstances;
  final Future<bool> Function() onSaveBatch;

  @override
  Widget build(BuildContext context) {
    final t = ClassicTokensScope.of(context);
    final l10n = AppLocalizations.of(context);

    return ListenableBuilder(
      listenable: Listenable.merge([multi, multi.batch, store]),
      builder: (context, _) {
        if (!multi.isPicking) return const SizedBox.shrink();

        final isEn = l10n.localeName.startsWith('en');

        return LayoutBuilder(
          builder: (context, constraints) {
            final availWidth = math.max(0.0, constraints.maxWidth - 36.0);
            final compactIcons =
                availWidth < (isEn ? 940.0 : 760.0) ||
                appWidth <= 800 ||
                (paneOpen && appWidth <= (isEn ? 1320.0 : 1186.0));
            final stackedAlert =
                availWidth < 720 ||
                appWidth <= 760 ||
                (paneOpen && appWidth <= 1160);

            return Align(
              alignment: Alignment.bottomCenter,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(18, 0, 18, 16),
                child: Container(
                  constraints: const BoxConstraints(minHeight: 56),
                  decoration: BoxDecoration(
                    color: t.dock,
                    borderRadius: BorderRadius.circular(18),
                    boxShadow: t.shadow3,
                    border: t.highContrast ? Border.all(color: t.line2) : null,
                  ),
                  child: multi.ask
                      ? _buildDeleteAsk(context, t, l10n, stackedAlert)
                      : multi.unsavedThen != null
                          ? _buildUnsavedAsk(context, t, l10n)
                          : _buildToolbar(context, t, l10n, compactIcons),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildToolbar(
    BuildContext context,
    ClassicTokens t,
    AppLocalizations l10n,
    bool compactIcons,
  ) {
    final allIds = [
      for (final x in store.instances)
        if (x['index'] is int) x['index'] as int,
    ];
    final pickedCount = multi.pickedCount;
    final allPicked =
        allIds.isNotEmpty && allIds.every(multi.pickedNumbers.contains);
    final deletable = multi.deletable();
    final changesCount = multi.batch.changedKeys().length;
    final hasPicked = pickedCount > 0;

    final kinds = multi.kinds();
    final delTip = deletable.isNotEmpty || !hasPicked
        ? l10n.clActDel
        : (kinds.running > 0 ? l10n.clMultiDelOn : l10n.clMultiDelBusy);

    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 6, 9, 6),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.center,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              l10n.clMultiPicked(pickedCount),
              style: t.textStyle(
                size: 13,
                weight: FontWeight.w600,
                color: t.dockOn,
                tabular: true,
              ),
            ),
            const SizedBox(width: 8),
            _DockButton(
              label: allPicked ? l10n.clMultiNone : l10n.clMultiAll,
              compact: false,
              onTap: () => multi.selectAllToggle(),
            ),
            Container(
              width: 1,
              height: 24,
              margin: const EdgeInsets.symmetric(horizontal: 6),
              color: t.dockOn.withValues(alpha: 0.22),
            ),
            _DockButton(
              icon: 'power',
              label: l10n.clActBoot,
              tooltip: l10n.clActBoot,
              compact: compactIcons,
              disabled: !hasPicked,
              onTap: () => _attemptAction(() => _doBoot(l10n, bare: false)),
            ),
            const SizedBox(width: 4),
            _DockButton(
              icon: 'monitorOff',
              label: l10n.clActBare,
              tooltip: l10n.clActBare,
              compact: compactIcons,
              disabled: !hasPicked,
              onTap: () => _attemptAction(() => _doBoot(l10n, bare: true)),
            ),
            const SizedBox(width: 4),
            _DockButton(
              icon: 'stop',
              label: l10n.clActStop,
              tooltip: l10n.clActStop,
              compact: compactIcons,
              disabled: !hasPicked,
              onTap: () => _attemptAction(() => _doStop(l10n)),
            ),
            const SizedBox(width: 4),
            _DockButton(
              icon: 'gear',
              label: l10n.clPageBatch,
              tooltip: l10n.clPageBatch,
              compact: compactIcons,
              disabled: !hasPicked && !batchPaneOpen,
              dotted: changesCount > 0 && !batchPaneOpen,
              onTap: () => onOpenBatchPane(),
            ),
            const SizedBox(width: 4),
            _DockButton(
              icon: 'trash',
              label: l10n.clActDel,
              tooltip: delTip,
              compact: compactIcons,
              disabled: deletable.isEmpty,
              isBad: true,
              onTap: multi.askDelete,
            ),
            const SizedBox(width: 6),
            _DockButton(
              label: l10n.clActDone,
              isMain: true,
              compact: false,
              onTap: () => _attemptAction(multi.stopPicking),
            ),
          ],
        ),
      ),
    );
  }

  void _attemptAction(VoidCallback go) {
    if (multi.deleting || multi.batch.isSavingAll) return;
    if (multi.batch.changedKeys().isEmpty) {
      go();
    } else {
      // Trigger unsaved confirmation prompt
      multi.selectAllToggle(checkUnsaved: true);
    }
  }

  void _doBoot(AppLocalizations l10n, {required bool bare}) {
    final picked = multi.batch.pickedNow();
    final go = <int>[];
    final rest = <({Map<String, dynamic> inst, String vKey, ClassicButtonSpec power})>[];

    for (final inst in picked) {
      final v = cardLook.viewState(inst, store);
      final gate = ClassicBootGate.bootGate(inst, check: store.check, list: store.list);
      final s = cardLook.look(l10n, inst, v, gate: gate, info: store.info, list: store.list);
      if (s.power.act == 'start' &&
          !s.power.off &&
          !(inst['bridge_recovery'] == true && inst['bridge_retry'] != true)) {
        go.add(inst['index'] as int);
      } else {
        rest.add((inst: inst, vKey: v.key, power: s.power));
      }
    }

    if (go.isNotEmpty) {
      multi.stopPicking();
      onBoot(go, bare: bare);
      if (rest.isNotEmpty) {
        final same = rest.every((x) => x.vKey == 'online');
        multi.batch.notices.tell(
          l10n,
          tone: 'info',
          icon: bare ? 'monitorOff' : 'power',
          title: same
              ? l10n.clMultiOnSame(go.length, rest.length)
              : l10n.clMultiOnSkip(go.length, rest.length),
        );
      }
      return;
    }

    final same = rest.every((x) => x.vKey == 'online');
    final missing = rest.any((x) {
      if (x.power.act != 'gate') return false;
      final g = ClassicBootGate.bootGate(x.inst, check: store.check, list: store.list);
      return g != null &&
          ClassicBootGate.bootGateFetch(g, info: store.info, list: store.list);
    });
    multi.batch.notices.tell(
      l10n,
      tone: 'warn',
      title: same
          ? l10n.clMultiAllOn
          : missing
              ? l10n.clGateGet
              : l10n.clMultiCantOn,
    );
  }

  void _doStop(AppLocalizations l10n) {
    final picked = multi.batch.pickedNow();
    final go = <int>[];
    final rest = <String>[];

    for (final inst in picked) {
      final v = cardLook.viewState(inst, store);
      final s = cardLook.look(l10n, inst, v, info: store.info, list: store.list);
      if (s.power.act == 'stop-soon' && !s.power.off) {
        go.add(inst['index'] as int);
      } else {
        rest.add(s.st);
      }
    }

    if (go.isNotEmpty) {
      multi.batch.notices.shutTogether(go);
      multi.stopPicking();
      onStop(go);
      return;
    }

    final same = rest.every((st) => st == 'off' || st == 'warn' || st == 'bad');
    multi.batch.notices.tell(
      l10n,
      tone: 'warn',
      title: same ? l10n.clMultiAllOff : l10n.clMultiCantOff,
    );
  }

  Widget _buildDeleteAsk(
    BuildContext context,
    ClassicTokens t,
    AppLocalizations l10n,
    bool stacked,
  ) {
    final list = multi.deletable();
    final room = list.length == 2 ? 8 : 14;
    String cutName(Map<String, dynamic> inst) {
      final s = ClassicFormat.label(inst);
      final runes = s.runes.toList();
      if (runes.length <= room) return s;
      return '${String.fromCharCodes(runes.take(room - 1))}…';
    }

    final names = [for (final x in list) cutName(x)];
    final title = names.length > 2
        ? l10n.clMultiAskMany(names.first, names.length)
        : names.length > 1
            ? l10n.clMultiAskTwo(names[0], names[1])
            : names.isNotEmpty
                ? l10n.clMultiAskOne(names.first)
                : '';

    final kinds = multi.kinds();
    final skippedLive = math.max(0, kinds.running);
    final skippedBusy = math.max(0, kinds.creating);
    final note = multi.deleting
        ? ''
        : (skippedLive > 0 && skippedBusy > 0)
            ? l10n.clMultiAskBoth(skippedLive + skippedBusy)
            : skippedLive > 0
                ? l10n.clMultiAskLive(skippedLive)
                : skippedBusy > 0
                    ? l10n.clMultiAskBusy(skippedBusy)
                    : l10n.clMultiAsk;

    final ready = multi.isAskReady() && !multi.deleting;
    final cancelBtn = _DockButton(
      label: l10n.clActCancel,
      compact: false,
      disabled: multi.deleting,
      onTap: multi.unask,
    );
    final confirmBtn = _DockButton(
      label: l10n.clActDel,
      compact: false,
      isDanger: true,
      disabled: !ready,
      onTap: () => unawaited(multi.executeDelete(onDeleteInstances)),
    );

    if (stacked) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(18, 9, 9, 9),
        child: Row(
          children: [
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    multi.deleting ? l10n.clMultiDeleting : title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: t.textStyle(
                      size: 13,
                      weight: FontWeight.w600,
                      color: t.dockOn,
                    ),
                  ),
                  if (note.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      note,
                      style: t.textStyle(
                        size: 12.5,
                        color: t.dockOn.withValues(alpha: 0.9),
                        height: 1.4,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 10),
            cancelBtn,
            const SizedBox(width: 6),
            confirmBtn,
          ],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 6, 9, 6),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.center,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              multi.deleting ? l10n.clMultiDeleting : title,
              style: t.textStyle(
                size: 13,
                weight: FontWeight.w600,
                color: t.dockOn,
              ),
            ),
            if (note.isNotEmpty) ...[
              const SizedBox(width: 10),
              Text(
                note,
                style: t.textStyle(
                  size: 12.5,
                  color: t.dockOn.withValues(alpha: 0.9),
                ),
              ),
            ],
            const SizedBox(width: 10),
            cancelBtn,
            const SizedBox(width: 6),
            confirmBtn,
          ],
        ),
      ),
    );
  }

  Widget _buildUnsavedAsk(
    BuildContext context,
    ClassicTokens t,
    AppLocalizations l10n,
  ) {
    final changes = multi.batch.changedKeys().length;
    final saving = multi.batch.isSavingAll;

    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 6, 9, 6),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.center,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              l10n.clSaveChanged(changes),
              style: t.textStyle(
                size: 13,
                weight: FontWeight.w600,
                color: t.dockOn,
                tabular: true,
              ),
            ),
            const SizedBox(width: 12),
            _DockButton(
              label: l10n.clActDiscard,
              compact: false,
              disabled: saving,
              onTap: () => unawaited(
                multi.settle(() async {
                  multi.batch.forgetAll();
                  return true;
                }),
              ),
            ),
            const SizedBox(width: 6),
            _DockButton(
              label: l10n.clActSave,
              compact: false,
              isMain: true,
              disabled: saving,
              onTap: () async {
                final lost = multi.batch.lostKeys();
                if (lost.isNotEmpty) {
                  multi.takeBack();
                  onOpenBatchPane(field: lost.first);
                  return;
                }
                await multi.settle(onSaveBatch);
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _DockButton extends StatefulWidget {
  const _DockButton({
    this.icon = '',
    required this.label,
    this.tooltip = '',
    required this.compact,
    this.disabled = false,
    this.isMain = false,
    this.isBad = false,
    this.isDanger = false,
    this.dotted = false,
    required this.onTap,
  });

  final String icon;
  final String label;
  final String tooltip;
  final bool compact;
  final bool disabled;
  final bool isMain;
  final bool isBad;
  final bool isDanger;
  final bool dotted;
  final VoidCallback onTap;

  @override
  State<_DockButton> createState() => _DockButtonState();
}

class _DockButtonState extends State<_DockButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final t = ClassicTokensScope.of(context);
    final bg = widget.isDanger
        ? (_hovered ? t.dockBad : t.dockAlarm)
        : widget.isMain
            ? (_hovered && !widget.disabled
                ? t.dockOn.withValues(alpha: 0.86)
                : t.dockOn)
            : (_hovered && !widget.disabled
                ? t.dockOn.withValues(alpha: 0.14)
                : null);

    final fg = widget.isDanger
        ? t.onDockAlarm
        : widget.isMain
            ? t.dock
            : widget.isBad
                ? t.dockBad
                : t.dockOn;

    Widget child = MouseRegion(
      cursor: widget.disabled ? SystemMouseCursors.basic : SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.disabled ? null : widget.onTap,
        child: Opacity(
          opacity: widget.disabled ? 0.4 : 1.0,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                constraints: BoxConstraints(minWidth: widget.isMain ? 66 : 0),
                height: 38,
                padding: const EdgeInsets.symmetric(horizontal: 13),
                decoration: BoxDecoration(
                  color: bg,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (widget.icon.isNotEmpty) ...[
                      ClassicIcon(widget.icon, size: 18, color: fg),
                      if (!widget.compact) const SizedBox(width: 7),
                    ],
                    if (!widget.compact)
                      Text(
                        widget.label,
                        style: t.textStyle(
                          size: 13,
                          weight: (widget.isMain || widget.isDanger)
                              ? FontWeight.w600
                              : FontWeight.w400,
                          color: fg,
                        ),
                      ),
                  ],
                ),
              ),
              if (widget.dotted)
                Positioned(
                  left: 27,
                  top: 8,
                  child: Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: t.dockAlarm,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );

    if (widget.tooltip.isNotEmpty) {
      child = Tooltip(message: widget.tooltip, child: child);
    }
    return child;
  }
}
