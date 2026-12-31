import 'dart:math' as math;

import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter/services.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../state/classic_icons.dart';
import '../state/classic_toast_controller.dart';
import '../state/classic_tokens.dart';

/// `.toasts` stack rendered either bottom-right (desktop overlay) or
/// bottom-left inside an active modal dialog (`dialog > .toasts` in `app.css`).
class ClassicToastOverlay extends StatelessWidget {
  const ClassicToastOverlay({
    super.key,
    required this.controller,
    this.inDialog = false,
  });

  final ClassicToastController controller;
  final bool inDialog;

  @override
  Widget build(BuildContext context) {
    final tokens = ClassicTokensScope.of(context);
    final viewportWidth = MediaQuery.sizeOf(context).width;
    final maxWidth = math.min(380.0, math.max(200.0, viewportWidth - 32.0));
    final disableMotion = MediaQuery.disableAnimationsOf(context);

    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final entries = controller.toasts;
        if (entries.isEmpty) return const SizedBox.shrink();
        return Positioned(
          left: inDialog ? 18 : null,
          right: inDialog ? null : 18,
          bottom: 18,
          child: SizedBox(
            width: maxWidth,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment:
                  inDialog ? CrossAxisAlignment.start : CrossAxisAlignment.end,
              children: [
                for (var i = 0; i < entries.length; i++) ...[
                  if (i > 0) const SizedBox(height: 10),
                  _ClassicToastCard(
                    key: ValueKey(entries[i].id),
                    entry: entries[i],
                    tokens: tokens,
                    disableMotion: disableMotion,
                    onDismiss: () => controller.dismiss(entries[i].id),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

class _ClassicToastCard extends StatefulWidget {
  const _ClassicToastCard({
    super.key,
    required this.entry,
    required this.tokens,
    required this.disableMotion,
    required this.onDismiss,
  });

  final ClassicToastEntry entry;
  final ClassicTokens tokens;
  final bool disableMotion;
  final VoidCallback onDismiss;

  @override
  State<_ClassicToastCard> createState() => _ClassicToastCardState();
}

class _ClassicToastCardState extends State<_ClassicToastCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _anim;
  bool _closeHover = false;

  @override
  void initState() {
    super.initState();
    _anim = AnimationController(
      vsync: this,
      duration: widget.disableMotion
          ? Duration.zero
          : const Duration(milliseconds: 200),
      value: widget.disableMotion ? 1.0 : 0.0,
    );
    if (!widget.disableMotion) {
      _anim.forward();
    }
  }

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.tokens;
    final l10n = AppLocalizations.of(context);
    final e = widget.entry;
    final isErr = e.k == 'bad';
    final isWarn = e.k == 'warn' || e.k == 'ask';
    final iconName = e.icon.isNotEmpty
        ? e.icon
        : switch (e.k) {
            'bad' => 'bad',
            'warn' || 'ask' => 'alert',
            'info' => 'info',
            _ => 'ok',
          };
    final iconColor = isErr
        ? t.alarm
        : isWarn
            ? t.warn
            : e.k == 'info'
                ? t.ink2
                : t.okDot;

    final card = Semantics(
      liveRegion: true,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(15, 12, 8, 13),
        decoration: BoxDecoration(
          color: t.panel,
          borderRadius: BorderRadius.circular(ClassicTokens.rTile),
          boxShadow: t.shadow3,
          border: t.highContrast
              ? Border.all(color: t.line2)
              : t.darkInnerBorder3 != null
                  ? Border.all(color: t.darkInnerBorder3!)
                  : null,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 1),
              child: ClassicIcon(
                iconName,
                size: 19,
                color: iconColor,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    e.title,
                    style: t.textStyle(
                      size: 13.5,
                      weight: FontWeight.w600,
                      height: 1.5,
                    ),
                  ),
                  if (e.text.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      e.text,
                      style: t.textStyle(
                        size: 13,
                        color: t.ink2,
                        height: 1.45,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            Tooltip(
              message: l10n.clUiDismiss,
              child: MouseRegion(
                cursor: SystemMouseCursors.click,
                onEnter: (_) => setState(() => _closeHover = true),
                onExit: (_) => setState(() => _closeHover = false),
                child: GestureDetector(
                  onTap: widget.onDismiss,
                  child: Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: _closeHover ? t.hover : null,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Center(
                      child: ClassicIcon(
                        'x',
                        size: 16,
                        color: _closeHover ? t.ink : t.ink2,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );

    if (widget.disableMotion) return card;

    return AnimatedBuilder(
      animation: _anim,
      builder: (context, child) {
        final v = ClassicTokens.ease.transform(_anim.value);
        return Opacity(
          opacity: v,
          child: Transform.translate(
            offset: Offset(0, 8 * (1 - v)),
            child: child,
          ),
        );
      },
      child: card,
    );
  }
}

/// Helper that tracks dialog nesting inside [ClassicToastController] so toasts
/// appear bottom-left inside the modal dialog (`dialog > .toasts`) and Escape
/// respects dialog priority.
Future<T?> showClassicDialog<T>({
  required BuildContext context,
  required ClassicTokens tokens,
  required ClassicToastController toastController,
  required WidgetBuilder builder,
  bool barrierDismissible = false,
}) async {
  toastController.enterDialog();
  try {
    return await showDialog<T>(
      context: context,
      barrierDismissible: barrierDismissible,
      barrierColor: tokens.scrim,
      builder: (dialogContext) => ClassicTokensScope(
        tokens: tokens,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Center(child: builder(dialogContext)),
            ClassicToastOverlay(
              controller: toastController,
              inDialog: true,
            ),
          ],
        ),
      ),
    );
  } finally {
    toastController.leaveDialog();
  }
}

/// Classic modal `.dlg` container matching `app.css`.
class ClassicDialogFrame extends StatelessWidget {
  const ClassicDialogFrame({
    super.key,
    required this.title,
    this.subtitle,
    this.width = 480,
    this.maxHeight = 680,
    this.leading,
    this.tools,
    required this.body,
    this.footer,
    this.onClose,
    this.busy = false,
  });

  final String title;
  final String? subtitle;
  final double width;
  final double maxHeight;
  final Widget? leading;
  final Widget? tools;
  final Widget body;
  final Widget? footer;
  final VoidCallback? onClose;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final t = ClassicTokensScope.of(context);
    final l10n = AppLocalizations.of(context);
    final size = MediaQuery.sizeOf(context);
    final effectiveW = math.min(width, math.max(280.0, size.width - 32.0));
    final effectiveH = math.min(maxHeight, math.max(220.0, size.height - 32.0));

    return Focus(
      autofocus: true,
      onKeyEvent: (_, event) {
        if (event is KeyDownEvent &&
            event.logicalKey == LogicalKeyboardKey.escape &&
            !busy &&
            onClose != null) {
          onClose!();
          return KeyEventResult.handled;
        }
        return KeyEventResult.ignored;
      },
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: effectiveW,
          maxHeight: effectiveH,
        ),
        child: Container(
          width: effectiveW,
          decoration: BoxDecoration(
            color: t.panel,
            borderRadius: BorderRadius.circular(ClassicTokens.rPanel),
            boxShadow: t.shadow3,
            border: t.highContrast
                ? Border.all(color: t.line2)
                : t.darkInnerBorder3 != null
                    ? Border.all(color: t.darkInnerBorder3!)
                    : null,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(22, 18, 16, 12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (leading != null) ...[
                      leading!,
                      const SizedBox(width: 10),
                    ],
                    Expanded(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: t.textStyle(
                              size: 16,
                              weight: FontWeight.w600,
                              height: 1.35,
                            ),
                          ),
                          if (subtitle != null && subtitle!.isNotEmpty) ...[
                            const SizedBox(height: 3),
                            Text(
                              subtitle!,
                              style: t.textStyle(
                                size: 12.5,
                                color: t.ink2,
                                height: 1.45,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    if (tools != null) ...[
                      tools!,
                      const SizedBox(width: 4),
                    ],
                    if (onClose != null)
                      _DialogCloseButton(
                        tooltip: l10n.close,
                        disabled: busy,
                        onTap: onClose!,
                      ),
                  ],
                ),
              ),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(22, 4, 22, 18),
                  child: body,
                ),
              ),
              if (footer != null)
                Container(
                  padding: const EdgeInsets.fromLTRB(22, 12, 22, 18),
                  decoration: BoxDecoration(
                    border: Border(top: BorderSide(color: t.line)),
                  ),
                  child: footer!,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DialogCloseButton extends StatefulWidget {
  const _DialogCloseButton({
    required this.tooltip,
    required this.disabled,
    required this.onTap,
  });

  final String tooltip;
  final bool disabled;
  final VoidCallback onTap;

  @override
  State<_DialogCloseButton> createState() => _DialogCloseButtonState();
}

class _DialogCloseButtonState extends State<_DialogCloseButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final t = ClassicTokensScope.of(context);
    return Tooltip(
      message: widget.tooltip,
      child: MouseRegion(
        cursor: widget.disabled
            ? SystemMouseCursors.basic
            : SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: GestureDetector(
          onTap: widget.disabled ? null : widget.onTap,
          child: Opacity(
            opacity: widget.disabled ? 0.4 : 1.0,
            child: Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: _hovered && !widget.disabled ? t.hover : null,
                borderRadius: BorderRadius.circular(ClassicTokens.rCtl),
              ),
              child: Center(
                child: ClassicIcon(
                  'x',
                  size: 18,
                  color: _hovered && !widget.disabled ? t.ink : t.ink2,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
