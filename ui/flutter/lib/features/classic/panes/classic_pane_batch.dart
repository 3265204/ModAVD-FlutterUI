import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../state/classic_batch.dart';
import '../state/classic_format.dart';
import '../state/classic_grid.dart';
import '../state/classic_levels.dart';
import '../state/classic_tokens.dart';
import 'classic_pane_parts.dart';

/// Multi-instance batch settings pane (`pane-batch.js`).
class ClassicPaneBatch extends StatefulWidget {
  const ClassicPaneBatch({super.key, required this.svc});

  final ClassicPaneServices svc;

  @override
  State<ClassicPaneBatch> createState() => _ClassicPaneBatchState();
}

class _ClassicPaneBatchState extends State<ClassicPaneBatch> {
  final Map<String, GlobalKey> _fieldKeys = {
    'memory_mb': GlobalKey(),
    'cpu': GlobalKey(),
    'fps': GlobalKey(),
    'smart_memory_optimization': GlobalKey(),
    'resolution': GlobalKey(),
    'dpi': GlobalKey(),
    'orientation': GlobalKey(),
    'sound': GlobalKey(),
    'app_keepalive': GlobalKey(),
  };

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    final batch = widget.svc.batch;
    if (batch.isSavingAll || batch.lostKeys().isNotEmpty) return;
    final res = await batch.saveAll(l10n);
    if (!mounted) return;
    if (res.title.isNotEmpty) {
      widget.svc.notices.tell(
        l10n,
        tone: res.tone,
        title: res.title,
        text: res.text,
        ms: res.ms,
      );
    }
    if (res.restartCandidates.isNotEmpty) {
      batch.askRestart(
        l10n,
        res.restartCandidates,
        onRestart: (idx) {
          unawaited(widget.svc.actions.stop(context, idx));
        },
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = ClassicTokensScope.of(context);
    final store = widget.svc.store;
    final batch = widget.svc.batch;
    final picked = batch.pickedNow();
    final list = batch.settable();
    final changed = batch.changedKeys(list);
    final lost = batch.lostKeys(list);
    final plan = batch.plan(l10n, list);
    final saving = batch.isSavingAll;

    String sizeLabel(String sz) => switch (sz) {
      'S' => l10n.clSizeS,
      'M' => l10n.clSizeM,
      'L' => l10n.clSizeL,
      'X' => l10n.clSizeX,
      _ => sz,
    };

    String labelForKey(String key) => switch (key) {
      'memory_mb' => l10n.clSetMem,
      'cpu' => l10n.clSetCpu,
      'fps' => l10n.clSetFps,
      'smart_memory_optimization' => l10n.clSetSmart,
      'resolution' => l10n.clSetRes,
      'dpi' => l10n.clSetDpi,
      'orientation' => l10n.clSetDir,
      'sound' => l10n.clSetSnd,
      'app_keepalive' => l10n.clSetKeep,
      _ => key,
    };

    final showCardSizes = picked.isNotEmpty &&
        store.desk.mode != 'list' &&
        widget.svc.callbacks.onResizeCards != null;
    final firstSize = picked.isNotEmpty
        ? store.desk.sizeOf(picked.first['index'] as int)
        : '';
    final oneSize = picked.isNotEmpty &&
            picked.every((x) => store.desk.sizeOf(x['index'] as int) == firstSize)
        ? firstSize
        : '';

    Widget mixedBadge(bool show) {
      if (!show) return const SizedBox.shrink();
      return Padding(
        padding: const EdgeInsets.only(left: 7),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 6),
          height: 17,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: tokens.well2,
            borderRadius: BorderRadius.circular(5),
          ),
          child: Text(
            l10n.clBatchMixed,
            style: tokens.textStyle(size: 11, color: tokens.ink3),
          ),
        ),
      );
    }

    Widget undoBtn(String key, String name) {
      if (!(changed.contains(key) && batch.isTouched(key))) {
        return const SizedBox.shrink();
      }
      return Padding(
        padding: const EdgeInsets.only(left: 4),
        child: ClassicIconButton(
          iconName: 'undo',
          tooltip: l10n.clBatchUndo(name),
          size: 24,
          iconSize: 13,
          onTap: () => batch.undo(key),
        ),
      );
    }

    Widget? choiceInt(String key, String label, {bool divider = false}) {
      final some = [
        for (final x in list)
          if (ClassicBatchController.fits(x, key)) x,
      ];
      if (some.isEmpty) return null;
      final isLost = lost.contains(key);
      final common = isLost ? null : batch.common(some, key) as int?;
      return KeyedSubtree(
        key: _fieldKeys[key],
        child: ClassicLine(
          name: label,
          even: true,
          showDivider: divider,
          titleSuffix: undoBtn(key, label),
          control: ClassicChoice<int>(
            value: common,
            placeholder: isLost ? l10n.clBatchLost : l10n.clBatchMixed,
            invalid: isLost,
            groups: _toChoiceGroups(
              key == 'dpi'
                  ? ClassicLevels.densities(common)
                  : ClassicLevels.groupsOf(l10n, some, key, common),
            ),
            onChanged: (v) => batch.setAll(key, v),
          ),
        ),
      );
    }

    Widget? switchLine(
      String key,
      String label, {
      String note = '',
      bool divider = false,
    }) {
      final fitList = [
        for (final x in list)
          if (ClassicBatchController.fits(x, key)) x,
      ];
      if (fitList.isEmpty) return null;
      final isLost = lost.contains(key);
      final common = isLost ? null : batch.common(fitList, key);
      final mixed = common == null;
      return KeyedSubtree(
        key: _fieldKeys[key],
        child: ClassicLine(
          name: label,
          note: note,
          showDivider: divider,
          titleSuffix: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              mixedBadge(mixed),
              undoBtn(key, label),
            ],
          ),
          control: ClassicSwitch(
            value: common == true,
            mixed: mixed,
            onChanged: (v) => batch.setAll(key, v),
          ),
        ),
      );
    }

    final smartRow = switchLine(
      'smart_memory_optimization',
      l10n.clSetSmart,
      note: list.any((x) => x['engine'] != 'next')
          ? l10n.clBatchNotOld
          : l10n.clSetSmartNote,
      divider: true,
    );
    final keepRow = switchLine('app_keepalive', l10n.clSetKeep);
    final resCommon = lost.contains('resolution')
        ? null
        : batch.common(list, 'resolution');
    final oriCommon = lost.contains('orientation')
        ? null
        : batch.common(list, 'orientation') as String?;
    final sndCommon = lost.contains('sound')
        ? null
        : batch.common(list, 'sound') as String?;

    final lostNames = [
      for (final k in lost) ClassicFormat.quote(l10n, labelForKey(k)),
    ].join(ClassicFormat.gap(l10n));

    return ClassicPaneScaffold(
      svc: widget.svc,
      title: '${l10n.clPageBatch}  ${l10n.clMultiPicked(picked.length)}',
      fieldKeys: _fieldKeys,
      foot: changed.isNotEmpty
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  lost.isNotEmpty ? l10n.clBatchLostWhy(lostNames) : plan.text,
                  style: tokens.textStyle(
                    size: 12.5,
                    color: lost.isNotEmpty ? tokens.alarm : tokens.ink2,
                  ),
                ),
                if (plan.later.isNotEmpty && lost.isEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    plan.later,
                    style: tokens.textStyle(size: 12, color: tokens.ink3),
                  ),
                ],
                const SizedBox(height: 8),
                Row(
                  children: [
                    ClassicButton(
                      label: l10n.clActDiscard,
                      disabled: saving,
                      onTap: saving ? null : batch.forgetAll,
                    ),
                    const Spacer(),
                    ClassicButton(
                      label: l10n.clActSave,
                      variant: ClassicButtonVariant.primary,
                      disabled: lost.isNotEmpty,
                      busy: saving,
                      onTap: (saving || lost.isNotEmpty)
                          ? null
                          : () => unawaited(_save()),
                    ),
                  ],
                ),
              ],
            )
          : null,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (list.isEmpty)
            ClassicTip(
              picked.isNotEmpty ? l10n.clBatchCant : l10n.clBatchEmpty,
              tone: 'lead',
            ),
          if (showCardSizes)
            ClassicSection(
              first: list.isNotEmpty,
              title: l10n.clSizeTitle,
              trailing: mixedBadge(oneSize.isEmpty),
              children: [
                ClassicRadios<String>(
                  value: oneSize,
                  options: [
                    for (final sz in ClassicGrid.sizes)
                      ClassicRadioOption(value: sz, label: sizeLabel(sz)),
                  ],
                  onChanged: (sz) {
                    final ids = [for (final x in picked) x['index'] as int];
                    widget.svc.callbacks.onResizeCards?.call(
                      ids,
                      sz,
                      picked.length == store.instances.length,
                    );
                  },
                ),
              ],
            ),
          if (list.isNotEmpty)
            IgnorePointer(
              ignoring: saving,
              child: Opacity(
                opacity: saving ? 0.65 : 1.0,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ClassicSection(
                      title: l10n.clSetPerf,
                      children: [
                        ?choiceInt('memory_mb', l10n.clSetMem),
                        ?choiceInt('cpu', l10n.clSetCpu, divider: true),
                        ?choiceInt('fps', l10n.clSetFps, divider: true),
                        ?smartRow,
                      ],
                    ),
                    ClassicSection(
                      title: l10n.clSetDisp,
                      children: [
                        KeyedSubtree(
                          key: _fieldKeys['resolution'],
                          child: ClassicLine(
                            name: l10n.clSetRes,
                            even: true,
                            titleSuffix: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                mixedBadge(resCommon == null),
                                undoBtn('resolution', l10n.clSetRes),
                              ],
                            ),
                            control: ClassicRadios<String>(
                              value: resCommon != null ? '$resCommon' : '',
                              options: [
                                for (final r in ClassicLevels.resolutions)
                                  ClassicRadioOption(value: r.$1, label: r.$2),
                              ],
                              onChanged: (v) =>
                                  batch.setAll('resolution', int.parse(v)),
                            ),
                          ),
                        ),
                        ?choiceInt('dpi', l10n.clSetDpi, divider: true),
                        KeyedSubtree(
                          key: _fieldKeys['orientation'],
                          child: ClassicLine(
                            name: l10n.clSetDir,
                            even: true,
                            showDivider: true,
                            titleSuffix: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                mixedBadge(oriCommon == null),
                                undoBtn('orientation', l10n.clSetDir),
                              ],
                            ),
                            control: ClassicRadios<String>(
                              value: oriCommon ?? '',
                              options: [
                                for (final d in ClassicLevels.directions(l10n))
                                  ClassicRadioOption(value: d.$1, label: d.$2),
                              ],
                              onChanged: (v) => batch.setAll('orientation', v),
                            ),
                          ),
                        ),
                        if (changed.contains('resolution'))
                          ClassicTip(l10n.clSetResTip),
                      ],
                    ),
                    ClassicSection(
                      title: l10n.clSetSnd,
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          mixedBadge(sndCommon == null),
                          undoBtn('sound', l10n.clSetSnd),
                        ],
                      ),
                      children: [
                        KeyedSubtree(
                          key: _fieldKeys['sound'],
                          child: ClassicRadios<String>(
                            value: sndCommon ?? '',
                            options: [
                              ClassicRadioOption(
                                value: 'always',
                                label: l10n.clSetSndOn,
                              ),
                              ClassicRadioOption(
                                value: 'window',
                                label: l10n.clSetSndWin,
                              ),
                              ClassicRadioOption(
                                value: 'off',
                                label: l10n.clSetSndOff,
                              ),
                            ],
                            onChanged: (v) => batch.setAll('sound', v),
                          ),
                        ),
                      ],
                    ),
                    if (keepRow != null)
                      ClassicSection(
                        title: l10n.clSetRun,
                        children: [keepRow],
                      ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  List<ClassicChoiceGroup<int>> _toChoiceGroups(
    List<ClassicOptionGroup> groups,
  ) =>
      [
        for (final g in groups)
          ClassicChoiceGroup<int>(
            label: g.label,
            items: [
              for (final opt in g.options)
                ClassicChoiceItem<int>(
                  value: opt.value,
                  label: opt.label,
                  note: opt.badge,
                ),
            ],
          ),
      ];
}
