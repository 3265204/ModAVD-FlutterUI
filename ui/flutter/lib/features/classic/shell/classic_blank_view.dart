import 'package:flutter/widgets.dart';
import 'package:fluent_ui/fluent_ui.dart' show Tooltip;

import '../../../backend.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../state/classic_icons.dart';
import '../state/classic_toast_controller.dart';
import '../state/classic_tokens.dart';
import 'classic_landscape_painter.dart';

/// Full-desk empty (`none`) and load-error (`failed`) state matching `blank.js`
/// and `#emptyBox` / `.blank` in `app.css`.
class ClassicBlankView extends StatefulWidget {
  const ClassicBlankView({
    super.key,
    required this.failed,
    this.error,
    required this.onCreate,
    required this.onRetry,
  });

  final bool failed;
  final Object? error;
  final VoidCallback onCreate;
  final Future<void> Function() onRetry;

  @override
  State<ClassicBlankView> createState() => _ClassicBlankViewState();
}

class _ClassicBlankViewState extends State<ClassicBlankView>
    with SingleTickerProviderStateMixin {
  bool _busy = false;
  bool _hovered = false;
  late final AnimationController _spin;

  @override
  void initState() {
    super.initState();
    _spin = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 1),
    );
  }

  @override
  void dispose() {
    _spin.dispose();
    super.dispose();
  }

  Future<void> _handleRetry() async {
    if (_busy) return;
    setState(() => _busy = true);
    _spin.repeat();
    try {
      await widget.onRetry();
    } finally {
      if (mounted) {
        _spin.stop();
        _spin.value = 0;
        setState(() => _busy = false);
      }
    }
  }

  String _errorMessage(AppLocalizations l10n) {
    final err = widget.error;
    if (err == null) return l10n.clEmptyBadNote;
    if (err is Problem) {
      if (err.fault == ManagerFault.serviceMissing ||
          err.fault == ManagerFault.serviceStartTimeout) {
        return l10n.clEmptyBadNote;
      }
      return ClassicToastController.formatError(l10n, err);
    }
    final text = err.toString().trim();
    return text.isNotEmpty ? text : l10n.clEmptyBadNote;
  }

  @override
  Widget build(BuildContext context) {
    final t = ClassicTokensScope.of(context);
    final l10n = AppLocalizations.of(context);
    final title = widget.failed ? l10n.clEmptyBad : l10n.clEmptyNone;
    final sub = widget.failed ? _errorMessage(l10n) : l10n.clEmptyWhat;
    final tip = widget.failed ? l10n.clActRetry : l10n.clEmptyNone;

    return LayoutBuilder(
      builder: (context, constraints) {
        final h = constraints.maxHeight.isFinite && constraints.maxHeight > 380
            ? constraints.maxHeight
            : 380.0;
        final sunCenterY = h * 0.36;

        return ClipRRect(
          borderRadius: BorderRadius.circular(22),
          child: SizedBox(
            width: double.infinity,
            height: h,
            child: Stack(
              fit: StackFit.expand,
              children: [
                const ClassicLandscape(seed: 4),
                Positioned(
                  left: 0,
                  right: 0,
                  top: sunCenterY - 48,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Tooltip(
                        message: tip,
                        child: MouseRegion(
                          cursor: SystemMouseCursors.click,
                          onEnter: (_) => setState(() => _hovered = true),
                          onExit: (_) => setState(() => _hovered = false),
                          child: GestureDetector(
                            onTap: widget.failed ? _handleRetry : widget.onCreate,
                            child: Transform.scale(
                              scale: _hovered ? 1.04 : 1.0,
                              child: Container(
                                width: 96,
                                height: 96,
                                decoration: BoxDecoration(
                                  color: _hovered ? t.coralHover : t.coral,
                                  shape: BoxShape.circle,
                                  boxShadow: t.shadow2,
                                ),
                                child: Center(
                                  child: widget.failed
                                      ? RotationTransition(
                                          turns: _spin,
                                          child: ClassicIcon(
                                            'refresh',
                                            size: 38,
                                            strokeWidth: 1.9,
                                            color: t.onCoral,
                                          ),
                                        )
                                      : ClassicIcon(
                                          'plus',
                                          size: 38,
                                          strokeWidth: 1.9,
                                          color: t.onCoral,
                                        ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 24),
                        child: Text(
                          title,
                          textAlign: TextAlign.center,
                          style: t.textStyle(size: 16, weight: FontWeight.w600),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 24),
                        child: Text(
                          sub,
                          textAlign: TextAlign.center,
                          style: t.textStyle(
                            size: 13,
                            color: t.ink2,
                            height: 1.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
