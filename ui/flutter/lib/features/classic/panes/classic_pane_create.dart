import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../state/classic_draft.dart';
import '../state/classic_levels.dart';
import '../state/classic_pane_controller.dart';
import '../state/classic_tokens.dart';
import 'classic_pane_parts.dart';

/// New instance creation pane synced with [ClassicDraftController] (`pane-create.js`).
class ClassicPaneCreate extends StatefulWidget {
  const ClassicPaneCreate({super.key, required this.svc});

  final ClassicPaneServices svc;

  @override
  State<ClassicPaneCreate> createState() => _ClassicPaneCreateState();
}

class _ClassicPaneCreateState extends State<ClassicPaneCreate> {
  final TextEditingController _nameCtrl = TextEditingController();
  final TextEditingController _storageCtrl = TextEditingController();
  final TextEditingController _wCtrl = TextEditingController();
  final TextEditingController _hCtrl = TextEditingController();
  final TextEditingController _gbCtrl = TextEditingController();
  final FocusNode _nameFocus = FocusNode();
  final FocusNode _gbFocus = FocusNode();
  final Map<String, GlobalKey> _fieldKeys = {
    'why': GlobalKey(),
    'name': GlobalKey(),
    'gb': GlobalKey(),
  };

  @override
  void initState() {
    super.initState();
    if (widget.svc.draft.draft == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) widget.svc.draft.startDraft();
      });
    }
    _syncControllers();
  }

  @override
  void didUpdateWidget(covariant ClassicPaneCreate oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncControllers();
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _storageCtrl.dispose();
    _wCtrl.dispose();
    _hCtrl.dispose();
    _gbCtrl.dispose();
    _nameFocus.dispose();
    _gbFocus.dispose();
    super.dispose();
  }

  void _syncControllers() {
    final d = widget.svc.draft.draft;
    if (d == null) return;
    if (_nameCtrl.text != d.name) _nameCtrl.text = d.name;
    if (_storageCtrl.text != d.storage) _storageCtrl.text = d.storage;
    if (_wCtrl.text != d.width) _wCtrl.text = d.width;
    if (_hCtrl.text != d.height) _hCtrl.text = d.height;
    if (_gbCtrl.text != d.gb) _gbCtrl.text = d.gb;
  }

  Future<void> _submit() async {
    final l10n = AppLocalizations.of(context);
    final ok = await widget.svc.draft.make(l10n);
    if (ok && mounted) {
      widget.svc.pane.closePane();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = ClassicTokensScope.of(context);
    final ctrl = widget.svc.draft;
    final d = ctrl.draft;
    if (d == null) {
      return ClassicPaneScaffold(
        svc: widget.svc,
        title: l10n.clPageCreate,
        body: const SizedBox.shrink(),
      );
    }

    _syncControllers();
    final like = ctrl.likeInstance();
    final room = ctrl.room();
    final count = ctrl.countOf();
    final obstacle = ctrl.obstacle(l10n);
    final fixedDisk = ctrl.fixedDisk;
    final autoDisk = !fixedDisk && d.disk == 'auto';
    final badDims = ctrl.badDisplay;
    final badSize = ctrl.badSize;
    final busy = d.busy.isNotEmpty;

    final compJob = obstacle?.kind == 'fetch'
        ? widget.svc.diagnostics.activeJob('components')
        : null;
    final compTask = compJob != null
        ? classicRootTask(context, widget.svc, compJob)
        : null;

    final makeLabel = count > 1
        ? l10n.clDraftMakeN(count)
        : l10n.clDraftMake;

    final String mainLabel;
    final bool mainOff;
    final bool mainBusy;
    final VoidCallback? mainTap;
    if (obstacle?.kind == 'fetch') {
      mainLabel = l10n.clActGetComp;
      mainOff = compTask != null;
      mainBusy = compTask != null;
      mainTap = compTask != null
          ? null
          : () => widget.svc.actions.openComponentFetch(context);
    } else if (obstacle?.kind == 'help') {
      mainLabel = l10n.clActHow;
      mainOff = false;
      mainBusy = false;
      mainTap = () => widget.svc.pane.openPane(
        const ClassicPaneLocation(kind: 'comp'),
      );
    } else {
      mainLabel = makeLabel;
      mainOff = obstacle != null || badDims || badSize || room.isEmpty;
      mainBusy = busy;
      mainTap = mainOff || busy ? null : () => unawaited(_submit());
    }

    final saidTitle = obstacle?.title ?? d.wrong?.title ?? '';
    final saidText = obstacle?.text ?? d.wrong?.text ?? '';
    final showTop = obstacle != null || d.wrong != null;

    return ClassicPaneScaffold(
      svc: widget.svc,
      title: l10n.clPageCreate,
      fieldKeys: _fieldKeys,
      onFieldFocus: (field) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          if (field == 'gb') {
            _gbFocus.requestFocus();
          } else if (field == 'name') {
            _nameFocus.requestFocus();
          }
        });
      },
      foot: Row(
        children: [
          const Spacer(),
          ClassicButton(
            label: l10n.clActCancel,
            disabled: !ctrl.canDrop,
            onTap: ctrl.canDrop
                ? () {
                    ctrl.dropDraft();
                    widget.svc.pane.closePane();
                  }
                : null,
          ),
          const SizedBox(width: 8),
          ClassicButton(
            label: mainLabel,
            variant: ClassicButtonVariant.primary,
            disabled: mainOff,
            busy: mainBusy,
            onTap: mainTap,
          ),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (showTop)
            KeyedSubtree(
              key: _fieldKeys['why'],
              child: ClassicSection(
                first: true,
                children: [
                  ClassicNoticeBanner(
                    spec: ClassicNoticeSpec(
                      tone: obstacle != null ? 'warn' : 'err',
                      title: saidTitle,
                      text: saidText,
                      acts: (obstacle != null &&
                              obstacle.kind != 'full' &&
                              compTask == null &&
                              mainTap != null)
                          ? [
                              ClassicNoticeBtn(
                                text: mainLabel,
                                onTap: mainTap,
                              ),
                            ]
                          : const [],
                    ),
                  ),
                  if (compTask != null) ClassicTaskRow(task: compTask),
                ],
              ),
            ),
          IgnorePointer(
            ignoring: busy,
            child: Opacity(
              opacity: busy ? 0.65 : 1.0,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ClassicSection(
                    first: !showTop,
                    children: [
                      KeyedSubtree(
                        key: _fieldKeys['name'],
                        child: ClassicTextBox(
                          controller: _nameCtrl,
                          focusNode: _nameFocus,
                          placeholder: l10n.clDraftName,
                          maxLength: 40,
                          onChanged: (v) => ctrl.setField('name', v),
                          onSubmitted: (_) => mainTap?.call(),
                        ),
                      ),
                      const SizedBox(height: 6),
                      ClassicLine(
                        name: l10n.clCreateCount,
                        note: count >= 2 ? l10n.clCreateSeveral : '',
                        control: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            ClassicIconButton(
                              iconName: 'minus',
                              tooltip: l10n.clCreateLess,
                              size: 28,
                              iconSize: 14,
                              disabled: count <= 1,
                              onTap: () => ctrl.setField('count', count - 1),
                            ),
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                              ),
                              child: Text(
                                '$count',
                                style: tokens.textStyle(
                                  size: 13.5,
                                  weight: FontWeight.w600,
                                  tabular: true,
                                ),
                              ),
                            ),
                            ClassicIconButton(
                              iconName: 'plus',
                              tooltip: l10n.clCreatePlus,
                              size: 28,
                              iconSize: 14,
                              disabled: count >= room.length,
                              onTap: () => ctrl.setField('count', count + 1),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  if (ctrl.canChooseStorage)
                    ClassicStorageField(
                      controller: _storageCtrl,
                      onChanged: (v) => ctrl.setField('storage', v),
                    ),
                  ClassicSection(
                    title: l10n.clSetPerf,
                    children: [
                      ClassicLine(
                        name: l10n.clSetMem,
                        even: true,
                        control: ClassicChoice<int>(
                          value: d.memoryMb,
                          groups: _groups(
                            ClassicLevels.groupsOf(
                              l10n,
                              [like],
                              'memory_mb',
                              d.memoryMb,
                            ),
                          ),
                          onChanged: (v) => ctrl.setField('memory_mb', v),
                        ),
                      ),
                      ClassicLine(
                        name: l10n.clSetCpu,
                        even: true,
                        showDivider: true,
                        control: ClassicChoice<int>(
                          value: d.cpu,
                          groups: _groups(
                            ClassicLevels.groupsOf(l10n, [like], 'cpu', d.cpu),
                          ),
                          onChanged: (v) => ctrl.setField('cpu', v),
                        ),
                      ),
                      ClassicLine(
                        name: l10n.clSetFps,
                        even: true,
                        showDivider: true,
                        control: ClassicChoice<int>(
                          value: d.fps,
                          groups: _groups(
                            ClassicLevels.groupsOf(l10n, [like], 'fps', d.fps),
                          ),
                          onChanged: (v) => ctrl.setField('fps', v),
                        ),
                      ),
                    ],
                  ),
                  ClassicSection(
                    title: l10n.clSetDisp,
                    children: [
                      ClassicLine(
                        name: l10n.clSetRes,
                        even: true,
                        control: ClassicRadios<String>(
                          value: '${d.resolution}',
                          compact: true,
                          options: [
                            for (final r in ClassicLevels.resolutions)
                              ClassicRadioOption(value: r.$1, label: r.$2),
                            ClassicRadioOption(
                              value: '0',
                              label: l10n.clSetCustom,
                            ),
                          ],
                          onChanged: (v) =>
                              ctrl.setField('resolution', int.parse(v)),
                        ),
                      ),
                      if (d.resolution == 0)
                        ClassicDisplayDimensions(
                          widthController: _wCtrl,
                          heightController: _hCtrl,
                          bad: badDims,
                          onWidthChanged: (w) => ctrl.setField('width', w),
                          onHeightChanged: (h) => ctrl.setField('height', h),
                        ),
                      ClassicLine(
                        name: l10n.clSetDpi,
                        even: true,
                        showDivider: true,
                        control: ClassicChoice<int>(
                          value: d.dpi,
                          groups: _groups(ClassicLevels.densities(d.dpi)),
                          onChanged: (v) => ctrl.setField('dpi', v),
                        ),
                      ),
                      ClassicLine(
                        name: l10n.clSetDir,
                        even: true,
                        showDivider: true,
                        control: ClassicRadios<String>(
                          value: d.orientation,
                          options: [
                            for (final dir in ClassicLevels.directions(l10n))
                              ClassicRadioOption(value: dir.$1, label: dir.$2),
                          ],
                          onChanged: (v) => ctrl.setField('orientation', v),
                        ),
                      ),
                    ],
                  ),
                  ClassicSection(
                    title: l10n.clDiskSize,
                    children: [
                      if (!fixedDisk)
                        ClassicRadios<String>(
                          value: d.disk,
                          options: [
                            ClassicRadioOption(
                              value: 'auto',
                              label: l10n.clDiskAuto,
                            ),
                            ClassicRadioOption(
                              value: 'manual',
                              label: l10n.clDiskFix,
                            ),
                          ],
                          onChanged: (v) => ctrl.setField('disk', v),
                        ),
                      if (autoDisk) ClassicTip(l10n.clDiskAutoTip),
                      if (!autoDisk)
                        KeyedSubtree(
                          key: _fieldKeys['gb'],
                          child: ClassicLine(
                            name: l10n.clCreateMax,
                            note: badSize
                                ? l10n.clDiskBad(ClassicDraftController.gbMin)
                                : fixedDisk
                                ? l10n.clCreateFixed
                                : l10n.clCreateGrow,
                            noteBad: badSize,
                            control: SizedBox(
                              width: 112,
                              child: ClassicInput(
                                controller: _gbCtrl,
                                focusNode: _gbFocus,
                                maxLength: 3,
                                tabular: true,
                                invalid: badSize,
                                keyboardType: TextInputType.number,
                                inputFormatters: [
                                  FilteringTextInputFormatter.digitsOnly,
                                ],
                                suffixText: 'GB',
                                onChanged: (v) => ctrl.setField('gb', v),
                              ),
                            ),
                          ),
                        ),
                      if (ctrl.canEncrypt)
                        ClassicLine(
                          name: l10n.clCreateEnc,
                          note: l10n.clCreateEncNote,
                          showDivider: !autoDisk,
                          control: ClassicSwitch(
                            value: d.encrypt,
                            onChanged: (v) => ctrl.setField('encrypt', v),
                          ),
                        ),
                    ],
                  ),
                  ClassicTip(l10n.clCreateTip),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  List<ClassicChoiceGroup<int>> _groups(List<ClassicOptionGroup> groups) => [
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
