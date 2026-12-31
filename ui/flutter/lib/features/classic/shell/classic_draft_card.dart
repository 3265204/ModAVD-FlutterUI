import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter/services.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../state/classic_draft.dart';
import '../state/classic_icons.dart';
import '../state/classic_levels.dart';
import '../state/classic_tokens.dart';
import 'classic_context_menu.dart';
import 'classic_landscape_painter.dart';

/// Inline `.card.is-draft` card matching `internal/ui/web/js/draft-card.js`.
class ClassicDraftCard extends StatefulWidget {
  const ClassicDraftCard({
    super.key,
    required this.draft,
    required this.inPane,
    required this.menuController,
    required this.onOpenAll,
    required this.onFetchComponents,
    required this.onHelpComponents,
  });

  final ClassicDraftController draft;
  final bool inPane;
  final ClassicMenuController menuController;
  final ValueChanged<String> onOpenAll;
  final VoidCallback onFetchComponents;
  final VoidCallback onHelpComponents;

  @override
  State<ClassicDraftCard> createState() => _ClassicDraftCardState();
}

class _ClassicDraftCardState extends State<ClassicDraftCard> {
  final TextEditingController _nameCtrl = TextEditingController();
  final FocusNode _nameFocus = FocusNode(debugLabel: 'DraftCardName');
  final GlobalKey _memBtnKey = GlobalKey(debugLabel: 'DraftMem');
  final GlobalKey _cpuBtnKey = GlobalKey(debugLabel: 'DraftCpu');
  bool _nameFocused = false;
  bool _didAutoFocus = false;

  @override
  void initState() {
    super.initState();
    _nameFocus.addListener(() {
      if (mounted) setState(() => _nameFocused = _nameFocus.hasFocus);
    });
    _syncText();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !widget.inPane && !_didAutoFocus) {
        _didAutoFocus = true;
        _nameFocus.requestFocus();
      }
    });
  }

  @override
  void didUpdateWidget(ClassicDraftCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncText();
  }

  void _syncText() {
    final d = widget.draft.draft;
    if (d != null && _nameCtrl.text != d.name) {
      _nameCtrl.value = TextEditingValue(
        text: d.name,
        selection: TextSelection.collapsed(offset: d.name.length),
      );
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _nameFocus.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final l10n = AppLocalizations.of(context);
    final dc = widget.draft;
    if (dc.badDisplay) {
      widget.onOpenAll('name');
      return;
    }
    if (dc.badSize) {
      widget.onOpenAll('gb');
      return;
    }
    final ok = await dc.make(l10n);
    if (!ok && dc.draft != null) {
      widget.onOpenAll('why');
    }
  }

  void _openSelectMenu(GlobalKey anchorKey, String fieldKey, int currentVal) {
    final l10n = AppLocalizations.of(context);
    final groups = ClassicLevels.groupsOf(
      l10n,
      [widget.draft.likeInstance()],
      fieldKey,
      currentVal,
    );
    final entries = <ClassicMenuEntry>[];
    for (var gi = 0; gi < groups.length; gi++) {
      if (gi > 0) entries.add(const ClassicMenuSeparator());
      for (final opt in groups[gi].options) {
        entries.add(
          ClassicMenuAction(
            label: opt.label,
            hint: opt.badge,
            checked: opt.value == currentVal,
            onTap: () => widget.draft.setField(fieldKey, opt.value),
          ),
        );
      }
    }
    widget.menuController.open(
      anchorKey: anchorKey,
      startAligned: true,
      entries: entries,
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = ClassicTokensScope.of(context);
    final l10n = AppLocalizations.of(context);
    final dc = widget.draft;
    final d = dc.draft;
    if (d == null) return const SizedBox.shrink();

    final summary = dc.summary(l10n);
    final no = dc.obstacle(l10n);
    final n = dc.countOf();

    final String mainLabel;
    final bool mainOff;
    final bool mainBusy = d.busy.isNotEmpty;
    VoidCallback? mainRun;

    if (mainBusy) {
      mainLabel = l10n.clStCreate;
      mainOff = true;
      mainRun = null;
    } else if (no?.kind == 'fetch') {
      mainLabel = l10n.clActGetComp;
      mainOff = false;
      mainRun = widget.onFetchComponents;
    } else if (no?.kind == 'help') {
      mainLabel = l10n.clActHow;
      mainOff = false;
      mainRun = widget.onHelpComponents;
    } else {
      mainLabel = n > 1 ? l10n.clDraftMakeN(n) : l10n.clDraftMake;
      mainOff = no != null;
      mainRun = _submit;
    }

    return Focus(
      onKeyEvent: (_, event) {
        if (event is KeyDownEvent &&
            event.logicalKey == LogicalKeyboardKey.escape &&
            dc.canDrop &&
            !widget.menuController.isOpen) {
          dc.dropDraft();
          return KeyEventResult.handled;
        }
        return KeyEventResult.ignored;
      },
      child: Container(
        decoration: BoxDecoration(
          color: t.tile,
          borderRadius: BorderRadius.circular(ClassicTokens.rTile),
          border: Border.all(
            color: t.coral,
            width: 2.5,
          ),
          boxShadow: t.shadow3,
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(ClassicTokens.rTile - 2),
          child: widget.inPane
              ? _buildPreviewMode(t, l10n, d, dc.autoName(), summary.text)
              : _buildFormMode(
                  t,
                  l10n,
                  d,
                  dc,
                  summary,
                  mainLabel,
                  mainOff,
                  mainBusy,
                  mainRun,
                ),
        ),
      ),
    );
  }

  Widget _buildPreviewMode(
    ClassicTokens t,
    AppLocalizations l10n,
    ClassicDraftData d,
    String autoName,
    String summaryText,
  ) {
    final trimmed = d.name.trim();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Expanded(
          child: ClassicLandscape(seed: 1),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(13, 9, 13, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                trimmed.isNotEmpty ? trimmed : l10n.clDraftAuto(autoName),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: t.textStyle(
                  size: 15,
                  weight: trimmed.isNotEmpty ? FontWeight.w600 : FontWeight.w400,
                  color: trimmed.isNotEmpty ? t.ink : t.ink3,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                summaryText,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: t.textStyle(
                  size: 12,
                  color: t.ink3,
                  tabular: true,
                  height: 1.5,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildFormMode(
    ClassicTokens t,
    AppLocalizations l10n,
    ClassicDraftData d,
    ClassicDraftController dc,
    ClassicDraftSummary summary,
    String mainLabel,
    bool mainOff,
    bool mainBusy,
    VoidCallback? mainRun,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: IgnorePointer(
            ignoring: mainBusy,
            child: Opacity(
              opacity: mainBusy ? 0.55 : 1.0,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(13, 10, 13, 9),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          l10n.clDraftTitle,
                          style: t.textStyle(size: 14, weight: FontWeight.w600),
                        ),
                        _DraftLinkButton(
                          label: l10n.clDraftAll,
                          onTap: () => widget.onOpenAll('name'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 9),
                    Container(
                      height: 34,
                      decoration: BoxDecoration(
                        color: t.well,
                        borderRadius: BorderRadius.circular(ClassicTokens.rCtl),
                        border: Border.all(
                          color: _nameFocused ? t.coral : t.line,
                          width: _nameFocused ? 2 : 1,
                        ),
                      ),
                      alignment: Alignment.center,
                      child: TextBox(
                        controller: _nameCtrl,
                        focusNode: _nameFocus,
                        maxLength: 40,
                        maxLines: 1,
                        placeholder: l10n.clDraftName,
                        placeholderStyle:
                            t.textStyle(size: 13, color: t.ink3),
                        style: t.textStyle(size: 13),
                        cursorColor: t.coral,
                        decoration: const WidgetStatePropertyAll(
                          BoxDecoration(color: Colors.transparent),
                        ),
                        foregroundDecoration: const WidgetStatePropertyAll(
                          BoxDecoration(color: Colors.transparent),
                        ),
                        highlightColor: Colors.transparent,
                        unfocusedColor: Colors.transparent,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 11,
                          vertical: 5,
                        ),
                        onChanged: (v) => dc.setField('name', v),
                        onSubmitted: (_) {
                          if (!mainOff) _submit();
                        },
                      ),
                    ),
                    const SizedBox(height: 9),
                    if (summary.plain)
                      Row(
                        children: [
                          Expanded(
                            child: _DraftInlineSelect(
                              key: _memBtnKey,
                              label: l10n.clSetMem,
                              valueText: _optionText(
                                l10n,
                                dc.likeInstance(),
                                'memory_mb',
                                d.memoryMb,
                              ),
                              onTap: () => _openSelectMenu(
                                _memBtnKey,
                                'memory_mb',
                                d.memoryMb,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _DraftInlineSelect(
                              key: _cpuBtnKey,
                              label: l10n.clSetCpu,
                              valueText: _optionText(
                                l10n,
                                dc.likeInstance(),
                                'cpu',
                                d.cpu,
                              ),
                              onTap: () =>
                                  _openSelectMenu(_cpuBtnKey, 'cpu', d.cpu),
                            ),
                          ),
                        ],
                      )
                    else
                      _DraftSummaryButton(
                        text: summary.text,
                        onTap: () => widget.onOpenAll('name'),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
          child: Row(
            children: [
              Expanded(
                child: _DraftActionButton(
                  label: l10n.clActCancel,
                  primary: false,
                  disabled: !dc.canDrop,
                  busy: false,
                  onTap: dc.dropDraft,
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: _DraftActionButton(
                  label: mainLabel,
                  primary: true,
                  disabled: mainOff,
                  busy: mainBusy,
                  onTap: mainRun,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  String _optionText(
    AppLocalizations l10n,
    Map<String, dynamic> inst,
    String key,
    int value,
  ) {
    for (final g in ClassicLevels.groupsOf(l10n, [inst], key, value)) {
      for (final o in g.options) {
        if (o.value == value) return o.label;
      }
    }
    return '$value';
  }
}

class _DraftLinkButton extends StatefulWidget {
  const _DraftLinkButton({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  State<_DraftLinkButton> createState() => _DraftLinkButtonState();
}

class _DraftLinkButtonState extends State<_DraftLinkButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final t = ClassicTokensScope.of(context);
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: Text(
          widget.label,
          style: t.textStyle(size: 12.5, color: t.coralInk).copyWith(
                decoration:
                    _hovered ? TextDecoration.underline : TextDecoration.none,
              ),
        ),
      ),
    );
  }
}

class _DraftInlineSelect extends StatefulWidget {
  const _DraftInlineSelect({
    super.key,
    required this.label,
    required this.valueText,
    required this.onTap,
  });

  final String label;
  final String valueText;
  final VoidCallback onTap;

  @override
  State<_DraftInlineSelect> createState() => _DraftInlineSelectState();
}

class _DraftInlineSelectState extends State<_DraftInlineSelect> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final t = ClassicTokensScope.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 2, bottom: 3),
          child: Text(
            widget.label,
            style: t.textStyle(size: 11.5, color: t.ink3, height: 1.2),
          ),
        ),
        MouseRegion(
          cursor: SystemMouseCursors.click,
          onEnter: (_) => setState(() => _hovered = true),
          onExit: (_) => setState(() => _hovered = false),
          child: GestureDetector(
            onTap: widget.onTap,
            child: Container(
              height: 34,
              padding: const EdgeInsets.fromLTRB(10, 0, 7, 0),
              decoration: BoxDecoration(
                color: _hovered ? t.well2 : t.well,
                borderRadius: BorderRadius.circular(ClassicTokens.rCtl),
                border: t.highContrast ? Border.all(color: t.line) : null,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      widget.valueText,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: t.textStyle(size: 13, tabular: true),
                    ),
                  ),
                  ClassicIcon('chevron', size: 17, color: t.ink3),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _DraftSummaryButton extends StatefulWidget {
  const _DraftSummaryButton({required this.text, required this.onTap});

  final String text;
  final VoidCallback onTap;

  @override
  State<_DraftSummaryButton> createState() => _DraftSummaryButtonState();
}

class _DraftSummaryButtonState extends State<_DraftSummaryButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final t = ClassicTokensScope.of(context);
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 40),
          padding: const EdgeInsets.fromLTRB(12, 4, 8, 4),
          decoration: BoxDecoration(
            color: _hovered ? t.well2 : t.well,
            borderRadius: BorderRadius.circular(ClassicTokens.rCtl),
            border: t.highContrast ? Border.all(color: t.line) : null,
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  widget.text,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: t.textStyle(
                    size: 12.5,
                    color: t.ink2,
                    tabular: true,
                    height: 1.3,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              ClassicIcon('right', size: 16, color: t.ink3),
            ],
          ),
        ),
      ),
    );
  }
}

class _DraftActionButton extends StatefulWidget {
  const _DraftActionButton({
    required this.label,
    required this.primary,
    required this.disabled,
    required this.busy,
    this.onTap,
  });

  final String label;
  final bool primary;
  final bool disabled;
  final bool busy;
  final VoidCallback? onTap;

  @override
  State<_DraftActionButton> createState() => _DraftActionButtonState();
}

class _DraftActionButtonState extends State<_DraftActionButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final t = ClassicTokensScope.of(context);
    final bg = widget.primary
        ? (_hovered && !widget.disabled ? t.coralHover : t.coral)
        : (_hovered && !widget.disabled ? t.well2 : t.well);
    final fg = widget.primary
        ? t.onCoral
        : (widget.disabled ? t.ink3 : t.ink);

    return MouseRegion(
      cursor: widget.disabled ? SystemMouseCursors.basic : SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.disabled ? null : widget.onTap,
        child: Opacity(
          opacity: widget.busy ? 0.85 : (widget.disabled ? 0.55 : 1.0),
          child: Container(
            height: 34,
            padding: const EdgeInsets.symmetric(horizontal: 8),
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(ClassicTokens.rCtl),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (widget.busy) ...[
                  SizedBox(
                    width: 12,
                    height: 12,
                    child: ProgressRing(
                      strokeWidth: 1.75,
                      activeColor: fg,
                    ),
                  ),
                  const SizedBox(width: 6),
                ],
                Flexible(
                  child: Text(
                    widget.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: t.textStyle(
                      size: 13,
                      weight: widget.primary ? FontWeight.w600 : FontWeight.w400,
                      color: fg,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
