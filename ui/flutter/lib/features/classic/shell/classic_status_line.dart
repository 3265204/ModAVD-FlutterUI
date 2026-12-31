import 'dart:async';
import 'dart:math' as math;

import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter/rendering.dart' show RenderStack;

import '../../../domain/values.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../state/classic_boot_gate.dart';
import '../state/classic_card_look.dart';
import '../state/classic_format.dart';
import '../state/classic_icons.dart';
import '../state/classic_notices.dart';
import '../state/classic_steps.dart';
import '../state/classic_store.dart';
import '../state/classic_tokens.dart';

/// `.steps` segmented progress bar (`steps.js` / `app.css`).
class ClassicStepsBar extends StatefulWidget {
  const ClassicStepsBar({
    super.key,
    required this.progress,
    this.height = 6.0,
    this.plain = false,
    this.drainKey = '',
    this.drainSinceMs,
  });

  final ClassicProgress progress;
  final double height;
  final bool plain;
  final String drainKey;
  final int? drainSinceMs;

  @override
  State<ClassicStepsBar> createState() => _ClassicStepsBarState();
}

class _ClassicStepsBarState extends State<ClassicStepsBar>
    with SingleTickerProviderStateMixin {
  AnimationController? _anim;
  bool _reduceMotion = false;

  void _syncAnim() {
    // Reuse the single ticker when a job alternates between measured progress,
    // indeterminate progress and the shutdown grace period.
    _anim?.stop();
    final progress = widget.progress;
    if (!progress.drain && (!progress.roam || _reduceMotion)) return;
    final anim = _anim ??= AnimationController(vsync: this);
    if (progress.drain) {
      final now = DateTime.now().millisecondsSinceEpoch;
      final elapsed = now - (widget.drainSinceMs ?? now);
      anim.duration = const Duration(seconds: 3);
      anim.forward(from: (elapsed / 3000.0).clamp(0.0, 1.0));
    } else {
      anim.duration = const Duration(milliseconds: 1500);
      anim.value = 0;
      anim.repeat();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduce = MediaQuery.disableAnimationsOf(context);
    if (_anim == null || reduce != _reduceMotion) {
      _reduceMotion = reduce;
      _syncAnim();
    }
  }

  @override
  void didUpdateWidget(ClassicStepsBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.progress.roam != widget.progress.roam ||
        oldWidget.progress.drain != widget.progress.drain ||
        oldWidget.drainKey != widget.drainKey ||
        oldWidget.drainSinceMs != widget.drainSinceMs) {
      _syncAnim();
    }
  }

  @override
  void dispose() {
    _anim?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = ClassicTokensScope.of(context);
    final disableAnim = MediaQuery.disableAnimationsOf(context);
    final p = widget.progress;
    final fills = widget.plain ? [p.share ?? 0.0] : p.fills;
    final grows = widget.plain ? const [1] : p.grows;
    final count = math.max(1, fills.length);

    return Row(
      children: [
        for (var i = 0; i < count; i++) ...[
          if (i > 0) const SizedBox(width: 3),
          Expanded(
            flex: i < grows.length && grows[i] > 0 ? grows[i] : 1,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(widget.height / 2),
              child: Container(
                height: widget.height,
                decoration: BoxDecoration(
                  color: t.line2,
                  border: t.highContrast
                      ? Border.all(color: t.line2, width: 0.75)
                      : null,
                ),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final w = constraints.maxWidth;
                    if (p.drain && _anim != null) {
                      return AnimatedBuilder(
                        animation: _anim!,
                        builder: (context, _) {
                          final scale = (1.0 - _anim!.value).clamp(0.0, 1.0);
                          return Align(
                            alignment: Alignment.centerLeft,
                            child: Container(
                              width: w * scale,
                              height: widget.height,
                              color: t.warnDot,
                            ),
                          );
                        },
                      );
                    }
                    if (p.roam) {
                      if (disableAnim || _anim == null) {
                        return Container(
                          width: w,
                          height: widget.height,
                          color: t.coral.withValues(alpha: 0.45),
                        );
                      }
                      return AnimatedBuilder(
                        animation: _anim!,
                        builder: (context, _) {
                          final pillW = w * 0.38;
                          final v = Curves.easeInOut.transform(_anim!.value);
                          final dx = -pillW + (w + pillW) * v;
                          return Stack(
                            children: [
                              Positioned(
                                left: dx,
                                top: 0,
                                bottom: 0,
                                width: pillW,
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    color: t.coral,
                                    borderRadius: BorderRadius.circular(
                                      widget.height / 2,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          );
                        },
                      );
                    }
                    final fill = fills.isEmpty ? 0.0 : fills[i].clamp(0.0, 1.0);
                    return Align(
                      alignment: Alignment.centerLeft,
                      child: AnimatedContainer(
                        duration: disableAnim
                            ? Duration.zero
                            : const Duration(milliseconds: 300),
                        width: w * fill,
                        height: widget.height,
                        decoration: BoxDecoration(
                          color: t.coral,
                          borderRadius:
                              BorderRadius.circular(widget.height / 2),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// Controller for `.stat` status line open/pin/anchor state (`statusline.js`).
class ClassicStatusLineController extends ChangeNotifier {
  final GlobalKey anchorKey = GlobalKey(debugLabel: 'ClassicStatusLine');
  bool _open = false;
  bool _pinned = false;
  List<String> _order = [];
  bool _table = false;
  Timer? _hoverTimer;
  final Map<String, int> _drains = {};
  final Set<String> _known = {};
  final int _openedAtMs = DateTime.now().millisecondsSinceEpoch;
  bool _flashNew = false;

  bool get isOpen => _open;
  bool get isPinned => _pinned;
  bool get flashNew => _flashNew;

  void clearFlash() {
    if (_flashNew) {
      _flashNew = false;
      notifyListeners();
    }
  }

  int? drainSinceFor(String key, int? since) {
    return _drains.putIfAbsent(
      key,
      () => since ?? DateTime.now().millisecondsSinceEpoch,
    );
  }

  void syncDrains(Iterable<String> activeKeys) {
    final active = activeKeys.toSet();
    _drains.removeWhere((k, _) => !active.contains(k));
  }

  List<ClassicNotice> orderNotices(List<ClassicNotice> raw) {
    const settledMs = 5000;
    final now = DateTime.now().millisecondsSinceEpoch;
    String seenKey(ClassicNotice x) => '${x.k}:${x.key}';

    for (final x in raw) {
      final sk = seenKey(x);
      if (_known.add(sk)) {
        if (x.level == ClassicNoticeLevel.wrong &&
            x.k == 'bad' &&
            now - _openedAtMs > settledMs) {
          _flashNew = true;
        }
      }
    }
    if (!raw.any((x) => x.key == 'link')) {
      _known.removeWhere((k) => !raw.any((x) => seenKey(x) == k));
    }

    if (!_open) {
      _order = [];
      _table = false;
      return raw;
    }

    final lead = _lead(raw);
    if (_order.isEmpty && !_table) {
      _table = lead == null;
      _order = lead != null ? [lead.key] : [];
    }
    int place(ClassicNotice q) {
      final at = _order.indexOf(q.key);
      return at < 0 ? _order.length : at;
    }

    final indexed = raw.asMap().entries.toList()
      ..sort((a, b) {
        final p = place(a.value).compareTo(place(b.value));
        return p != 0 ? p : a.key.compareTo(b.key);
      });
    final sorted = [for (final e in indexed) e.value];
    _order = [for (final q in sorted) q.key];
    if (sorted.isEmpty) _table = true;
    return sorted;
  }

  static ClassicNotice? _lead(List<ClassicNotice> list) {
    for (final x in list) {
      if (x.level == ClassicNoticeLevel.now) return x;
    }
    for (final x in list) {
      if (x.level == ClassicNoticeLevel.done) return x;
    }
    return list.isNotEmpty ? list.first : null;
  }

  ClassicNotice? leadForDisplay(List<ClassicNotice> ordered) {
    if (!_open) return _lead(ordered);
    if (_table) return null;
    return ordered.isNotEmpty ? ordered.first : null;
  }

  void onPointerEnter() {
    _hoverTimer?.cancel();
    if (_open) return;
    _hoverTimer = Timer(const Duration(milliseconds: 110), () {
      _open = true;
      notifyListeners();
    });
  }

  void onPointerLeave() {
    _hoverTimer?.cancel();
    if (_pinned || !_open) return;
    _hoverTimer = Timer(const Duration(milliseconds: 260), () {
      if (!_pinned && _open) {
        _open = false;
        notifyListeners();
      }
    });
  }

  void togglePin() {
    _hoverTimer?.cancel();
    if (_open && !_pinned) {
      _pinned = true;
    } else {
      _open = !_open;
      _pinned = _open;
    }
    notifyListeners();
  }

  void close() {
    _hoverTimer?.cancel();
    if (!_open && !_pinned) return;
    _open = false;
    _pinned = false;
    notifyListeners();
  }

  bool handleEscape() {
    if (!_open) return false;
    close();
    return true;
  }

  @override
  void dispose() {
    _hoverTimer?.cancel();
    super.dispose();
  }
}

/// Collapsed `.stat` pill placed in [ClassicHeadBar] (`statusline.js`).
class ClassicStatusLinePill extends StatelessWidget {
  const ClassicStatusLinePill({
    super.key,
    required this.appWidth,
    required this.store,
    required this.cardLook,
    required this.notices,
    required this.handlers,
    required this.controller,
  });

  final double appWidth;
  final ClassicStore store;
  final ClassicCardLook cardLook;
  final ClassicNotices notices;
  final ClassicNoticeHandlers handlers;
  final ClassicStatusLineController controller;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final raw = notices.collect(l10n, handlers);
    final count = store.instances.length;
    if (raw.isEmpty && count == 0) return const SizedBox.shrink();

    final list = controller.orderNotices(raw);
    controller.syncDrains([
      for (final x in list)
        if (x.drain) x.key,
    ]);
    final lead = controller.leadForDisplay(list);

    return KeyedSubtree(
      key: controller.anchorKey,
      child: MouseRegion(
        onEnter: (_) => controller.onPointerEnter(),
        onExit: (_) => controller.onPointerLeave(),
        child: Visibility(
          visible: !controller.isOpen,
          maintainSize: true,
          maintainAnimation: true,
          maintainState: true,
          child: _StatusLineRow(
            appWidth: appWidth,
            store: store,
            notices: notices,
            controller: controller,
            lead: lead,
            list: list,
            isOpenSurface: false,
          ),
        ),
      ),
    );
  }
}

/// Open downward popover for `.stat` rendered in `ClassicShellWidget` root
/// `Stack` so it grows cleanly past `.head`'s 46px height without clipping.
class ClassicStatusLinePopover extends StatelessWidget {
  const ClassicStatusLinePopover({
    super.key,
    required this.appWidth,
    required this.store,
    required this.cardLook,
    required this.notices,
    required this.handlers,
    required this.controller,
  });

  final double appWidth;
  final ClassicStore store;
  final ClassicCardLook cardLook;
  final ClassicNotices notices;
  final ClassicNoticeHandlers handlers;
  final ClassicStatusLineController controller;

  @override
  Widget build(BuildContext context) {
    final t = ClassicTokensScope.of(context);
    final l10n = AppLocalizations.of(context);

    return ListenableBuilder(
      listenable: Listenable.merge([controller, store, notices]),
      builder: (context, _) {
        if (!controller.isOpen) return const SizedBox.shrink();
        notices.holdReceipts();

        final raw = notices.collect(l10n, handlers);
        final list = controller.orderNotices(raw);
        controller.syncDrains([
          for (final x in list)
            if (x.drain) x.key,
        ]);
        final lead = controller.leadForDisplay(list);

        final anchorCtx = controller.anchorKey.currentContext;
        final shellBox = context.findAncestorRenderObjectOfType<RenderStack>();
        Rect? rect;
        if (anchorCtx != null && shellBox != null) {
          final box = anchorCtx.findRenderObject();
          if (box is RenderBox && box.attached && box.hasSize) {
            final topLeft = box.localToGlobal(Offset.zero, ancestor: shellBox);
            rect = topLeft & box.size;
          }
        }
        if (rect == null) return const SizedBox.shrink();

        final size = MediaQuery.sizeOf(context);
        final left = math.max(8.0, rect.left);
        final top = math.max(0.0, rect.top);
        final popW = math.min(
          math.max(0.0, size.width - left - 10.0),
          math.max(420.0, rect.width + 14.0),
        );
        final maxBodyH = math.max(120.0, size.height - top - 62.0);

        return Positioned.fill(
          child: Stack(
            children: [
              Positioned(
                left: math.max(0.0, left - 7.0),
                top: math.max(0.0, top - 7.0),
                width: popW,
                child: TapRegion(
                  onTapOutside: (_) => controller.close(),
                  child: MouseRegion(
                    onEnter: (_) => controller.onPointerEnter(),
                    onExit: (_) => controller.onPointerLeave(),
                    child: Container(
                      padding: const EdgeInsets.all(7),
                      decoration: BoxDecoration(
                        color: t.panel,
                        borderRadius:
                            BorderRadius.circular(ClassicTokens.rTile),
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
                          _StatusLineRow(
                            appWidth: appWidth,
                            store: store,
                            notices: notices,
                            controller: controller,
                            lead: lead,
                            list: list,
                            isOpenSurface: true,
                          ),
                          ConstrainedBox(
                            constraints: BoxConstraints(maxHeight: maxBodyH),
                            child: SingleChildScrollView(
                              child: _StatusLineBody(
                                l10n: l10n,
                                store: store,
                                cardLook: cardLook,
                                handlers: handlers,
                                controller: controller,
                                lead: lead,
                                list: list,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _StatusLineRow extends StatelessWidget {
  const _StatusLineRow({
    required this.appWidth,
    required this.store,
    required this.notices,
    required this.controller,
    required this.lead,
    required this.list,
    required this.isOpenSurface,
  });

  final double appWidth;
  final ClassicStore store;
  final ClassicNotices notices;
  final ClassicStatusLineController controller;
  final ClassicNotice? lead;
  final List<ClassicNotice> list;
  final bool isOpenSurface;

  @override
  Widget build(BuildContext context) {
    final t = ClassicTokensScope.of(context);
    final l10n = AppLocalizations.of(context);
    final k = lead?.k ?? 'idle';

    final Color bg;
    final Color fg;
    final List<BoxShadow>? shadow;
    switch (k) {
      case 'busy' || 'info':
        bg = isOpenSurface ? t.well : t.tile;
        fg = t.ink2;
        shadow = isOpenSurface ? null : t.shadow1;
      case 'done':
        bg = t.okTint;
        fg = t.ok;
        shadow = isOpenSurface ? null : t.shadow1;
      case 'ask':
        bg = t.warnTint;
        fg = t.warn;
        shadow = isOpenSurface ? null : t.shadow1;
      case 'bad':
        bg = t.alarmTint;
        fg = t.alarm;
        shadow = isOpenSurface ? null : t.shadow1;
      default:
        bg = Colors.transparent;
        fg = t.ink2;
        shadow = null;
    }

    final group = _groupOf(lead, list);
    final others = list
        .where((q) => q != lead && (group == null || !group.contains(q)))
        .toList();
    final wrongCount = others.where((q) => q.k == 'bad').length;
    final showOnLineAct =
        lead != null && (lead!.level <= ClassicNoticeLevel.done || lead!.members != null);
    final onLineAct = showOnLineAct && lead!.acts.isNotEmpty ? lead!.acts.first : null;

    final runningCount =
        store.instances.where((x) => x['status'] == 'online').length;

    return LayoutBuilder(
      builder: (context, constraints) {
        final maxW = constraints.maxWidth;
        final showProgress = maxW >= 180;
        final showPercent = maxW >= 210;
        final showMore = maxW >= 140;
        final showRam = appWidth > 1080 && maxW >= 220;
        final showGlyph = maxW >= 64;

        Widget content;
        if (lead == null) {
          final sum = _summary(l10n, store, list);
          final ram = _memory(l10n, store);
          content = Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: _StatMainTap(
                  compactPad: maxW < 48,
                  onTap: controller.togglePin,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: runningCount > 0 ? t.okDot : t.peak,
                          shape: BoxShape.circle,
                        ),
                      ),
                      SizedBox(width: maxW < 48 ? 4 : 8),
                      Flexible(
                        child: Text(
                          sum,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: t.textStyle(size: 13, color: t.ink),
                        ),
                      ),
                      if (ram.isNotEmpty && showRam) ...[
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            ram,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: t.textStyle(
                              size: 13,
                              color: fg,
                              tabular: true,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              if (wrongCount > 0 && showMore)
                _StatMoreButton(
                  text: l10n.clStripRestBad(wrongCount),
                  isBad: true,
                  onTap: controller.togglePin,
                ),
            ],
          );
        } else if (group != null) {
          final share = group.fold<double>(
                0.0,
                (s, q) => s + (q.progress?.share ?? 0.0),
              ) /
              group.length;
          final roam = group.every((q) => q.progress?.roam ?? true);
          final groupProg = ClassicProgress(
            at: 0,
            share: share,
            text: '',
            percent: roam ? '' : '${(share * 100).floor()}%',
            left: '',
            steps: const [''],
            fills: [share],
            grows: const [1],
            roam: roam,
          );
          content = Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: _StatMainTap(
                  compactPad: maxW < 48,
                  onTap: controller.togglePin,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: Text(
                          _groupTitle(l10n, lead!.verb, group.length),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: t.textStyle(
                            size: 13,
                            weight: FontWeight.w600,
                          ),
                        ),
                      ),
                      if (showProgress) ...[
                        const SizedBox(width: 8),
                        SizedBox(
                          width: 76,
                          child: ClassicStepsBar(
                            progress: groupProg,
                            plain: true,
                          ),
                        ),
                      ],
                      if (!roam && showPercent) ...[
                        const SizedBox(width: 8),
                        SizedBox(
                          width: 29,
                          child: Text(
                            '${(share * 100).floor()}%',
                            textAlign: TextAlign.right,
                            style: t.textStyle(
                              size: 13,
                              weight: FontWeight.w600,
                              color: t.coralInk,
                              tabular: true,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              if (others.isNotEmpty && showMore)
                _StatMoreButton(
                  text: wrongCount > 0 && lead!.k != 'bad'
                      ? l10n.clStripRestBad(wrongCount)
                      : l10n.clStripRest(others.length),
                  isBad: wrongCount > 0,
                  onTap: controller.togglePin,
                ),
            ],
          );
        } else {
          final x = lead!;
          final glyph = x.k == 'bad'
              ? 'alert'
              : x.k == 'busy'
                  ? ''
                  : x.icon;
          final isAlertWord = x.k == 'bad' || x.k == 'ask';
          content = Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: _StatMainTap(
                  compactPad: maxW < 48,
                  onTap: controller.togglePin,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (glyph.isNotEmpty && showGlyph) ...[
                        ClassicIcon(glyph, size: 18, color: fg),
                        const SizedBox(width: 8),
                      ],
                      Flexible(
                        flex: 1,
                        child: Text(
                          x.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: t.textStyle(
                            size: 13,
                            weight: FontWeight.w600,
                          ),
                        ),
                      ),
                      if (x.word.isNotEmpty) ...[
                        const SizedBox(width: 8),
                        Flexible(
                          flex: 2,
                          child: Text(
                            x.tail.isNotEmpty && appWidth > 1080
                                ? '${x.word}${x.tail}'
                                : x.word,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: t.textStyle(
                              size: 13,
                              weight:
                                  isAlertWord ? FontWeight.w600 : FontWeight.w400,
                              color: fg,
                            ),
                          ),
                        ),
                      ],
                      if (x.progress != null && showProgress) ...[
                        const SizedBox(width: 8),
                        SizedBox(
                          width: x.k == 'ask' ? 46 : 76,
                          child: ClassicStepsBar(progress: x.progress!),
                        ),
                        if (x.progress!.percent.isNotEmpty && showPercent) ...[
                          const SizedBox(width: 8),
                          SizedBox(
                            width: 29,
                            child: Text(
                              x.progress!.percent,
                              textAlign: TextAlign.right,
                              style: t.textStyle(
                                size: 13,
                                weight: FontWeight.w600,
                                color: t.coralInk,
                                tabular: true,
                              ),
                            ),
                          ),
                        ],
                      ],
                      if (x.drain && showProgress) ...[
                        const SizedBox(width: 8),
                        SizedBox(
                          width: x.k == 'ask' ? 46 : 76,
                          child: ClassicStepsBar(
                            progress: ClassicSteps.progressOf(l10n, '')
                                .copyWith(drain: true, roam: false),
                            drainKey: x.key,
                            drainSinceMs: controller.drainSinceFor(
                              x.key,
                              x.since,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              if (onLineAct != null && showMore)
                _StatPillActionButton(
                  action: onLineAct,
                  tokens: t,
                ),
              if (others.isNotEmpty && showMore)
                _StatMoreButton(
                  text: wrongCount > 0 && x.k != 'bad'
                      ? l10n.clStripRestBad(wrongCount)
                      : l10n.clStripRest(others.length),
                  isBad: wrongCount > 0,
                  onTap: controller.togglePin,
                ),
            ],
          );
        }

        final radius = BorderRadius.circular(ClassicTokens.rCtl);
        final line = Container(
          height: 32,
          decoration: BoxDecoration(
            color: bg,
            borderRadius: radius,
            boxShadow: shadow,
            border: t.highContrast ? Border.all(color: t.line) : null,
          ),
          child: ClipRRect(borderRadius: radius, child: content),
        );
        if (!controller.flashNew || (!isOpenSurface && controller.isOpen)) {
          return line;
        }
        if (MediaQuery.disableAnimationsOf(context)) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (context.mounted) controller.clearFlash();
          });
          return line;
        }
        return TweenAnimationBuilder<double>(
          duration: const Duration(milliseconds: 1800),
          tween: Tween(begin: 0.0, end: 2.0),
          onEnd: controller.clearFlash,
          builder: (context, phase, child) {
            final pulse = Curves.easeInOut.transform(1 - (phase % 1 * 2 - 1).abs());
            return DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: radius,
                boxShadow: [
                  BoxShadow(
                    color: t.alarm.withValues(alpha: 0.34 * pulse),
                    spreadRadius: 5 * pulse,
                  ),
                ],
              ),
              child: child,
            );
          },
          child: line,
        );
      },
    );
  }
}

class _StatMainTap extends StatefulWidget {
  const _StatMainTap({
    required this.onTap,
    required this.child,
    this.compactPad = false,
  });

  final VoidCallback onTap;
  final Widget child;
  final bool compactPad;

  @override
  State<_StatMainTap> createState() => _StatMainTapState();
}

class _StatMainTapState extends State<_StatMainTap> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final t = ClassicTokensScope.of(context);
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: Container(
          height: 32,
          padding: widget.compactPad
              ? const EdgeInsets.symmetric(horizontal: 6)
              : const EdgeInsets.only(left: 11, right: 12),
          color: _hovered ? t.hover : null,
          child: Align(
            widthFactor: 1,
            alignment: Alignment.centerLeft,
            child: widget.child,
          ),
        ),
      ),
    );
  }
}

// A live refresh can replace the action under the pointer between clicks.
// Ignore a newly substituted action for the same interval as statusline.js.
mixin _StatusActionGuard<T extends StatefulWidget> on State<T> {
  ClassicNoticeAction? _previous;
  final _sinceChange = Stopwatch();

  VoidCallback? guardedTap(ClassicNoticeAction action) {
    if (_previous != null && _previous!.id != action.id) {
      _sinceChange
        ..reset()
        ..start();
    }
    _previous = action;
    if (action.off) return null;
    return () {
      if (_sinceChange.isRunning && _sinceChange.elapsedMilliseconds < 420) return;
      if (_previous?.id == action.id) action.run();
    };
  }
}

class _StatPillActionButton extends StatefulWidget {
  const _StatPillActionButton({
    required this.action,
    required this.tokens,
  });

  final ClassicNoticeAction action;
  final ClassicTokens tokens;

  @override
  State<_StatPillActionButton> createState() => _StatPillActionButtonState();
}

class _StatPillActionButtonState extends State<_StatPillActionButton>
    with _StatusActionGuard {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final t = widget.tokens;
    final off = widget.action.off;
    return MouseRegion(
      cursor: off ? SystemMouseCursors.basic : SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: guardedTap(widget.action),
        child: Opacity(
          opacity: off ? 0.45 : 1.0,
          child: Container(
            height: 24,
            margin: const EdgeInsets.only(right: 6),
            padding: const EdgeInsets.symmetric(horizontal: 11),
            decoration: BoxDecoration(
              color: _hovered && !off ? t.well2 : t.tile,
              borderRadius: BorderRadius.circular(ClassicTokens.rSm),
              boxShadow: t.shadow1,
            ),
            alignment: Alignment.center,
            child: Text(
              widget.action.text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: t.textStyle(size: 12.5, weight: FontWeight.w600),
            ),
          ),
        ),
      ),
    );
  }
}

class _StatMoreButton extends StatelessWidget {
  const _StatMoreButton({
    required this.text,
    required this.isBad,
    required this.onTap,
  });

  final String text;
  final bool isBad;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = ClassicTokensScope.of(context);
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          height: 32,
          padding: const EdgeInsets.only(right: 12),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 1,
                height: 14,
                margin: const EdgeInsets.only(right: 10),
                color: t.line2,
              ),
              Flexible(
                child: Text(
                  text,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t.textStyle(
                    size: 12.5,
                    weight: isBad ? FontWeight.w600 : FontWeight.w400,
                    color: isBad ? t.alarm : t.ink2,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatusLineBody extends StatelessWidget {
  const _StatusLineBody({
    required this.l10n,
    required this.store,
    required this.cardLook,
    required this.handlers,
    required this.controller,
    required this.lead,
    required this.list,
  });

  final AppLocalizations l10n;
  final ClassicStore store;
  final ClassicCardLook cardLook;
  final ClassicNoticeHandlers handlers;
  final ClassicStatusLineController controller;
  final ClassicNotice? lead;
  final List<ClassicNotice> list;

  @override
  Widget build(BuildContext context) {
    final t = ClassicTokensScope.of(context);
    if (lead?.key == 'link') {
      return _detailSection(context, t, lead!);
    }

    if (lead == null) {
      final insts = store.instances;
      final other = list
          .expand((q) => [q, ...?q.members])
          .where((q) =>
              q.inst == null ||
              store.instanceByIndex(q.inst) == null ||
              q.level <= ClassicNoticeLevel.ask)
          .toList();
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (insts.isNotEmpty) _instanceTable(t, insts),
          if (other.isNotEmpty) _noticeList(t, other),
        ],
      );
    }

    final x = lead!;
    final group = _groupOf(x, list);
    final rowsList = group != null
        ? [...group, ...list.where((q) => !group.contains(q))]
        : list.where((q) => q != x).toList();
    final others = [
      ...?x.members,
      ...rowsList.expand((q) => [q, ...?q.members]),
    ];
    final sum = _summary(l10n, store, list);
    final ram = _memory(l10n, store);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (group == null) _detailSection(context, t, x),
        if (others.isNotEmpty) _noticeList(t, others),
        Container(
          height: 36,
          margin: const EdgeInsets.symmetric(horizontal: 11),
          decoration: BoxDecoration(
            border: Border(top: BorderSide(color: t.line)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(sum, style: t.textStyle(size: 12.5, color: t.ink2)),
              if (ram.isNotEmpty)
                Text(
                  ram,
                  style: t.textStyle(
                    size: 12.5,
                    color: t.ink2,
                    tabular: true,
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _detailSection(
    BuildContext context,
    ClassicTokens t,
    ClassicNotice x,
  ) {
    final onLine =
        x.level <= ClassicNoticeLevel.done || x.members != null;
    final moreActs = [
      ...x.acts.skip(onLine ? 1 : 0),
      if (x.got != null) x.got!,
    ];

    if (x.k == 'busy') {
      final p = x.progress;
      final verbText = switch (x.verb) {
        'starting' => l10n.clStripVerbStarting,
        'creating' => l10n.clStripVerbCreating,
        'stopping' => l10n.clStripVerbStopping,
        _ => '',
      };
      final sep = l10n.localeName.startsWith('en') ? ', ' : '，';
      final words = [
        if (verbText.isNotEmpty) verbText,
        if (p != null && p.left.isNotEmpty) p.left,
      ].join(sep);
      final hasSteps = p != null && p.steps.length > 1;
      if (words.isEmpty && moreActs.isEmpty && !hasSteps) {
        return const SizedBox.shrink();
      }
      return Padding(
        padding: const EdgeInsets.fromLTRB(11, 9, 11, 11),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    words,
                    style: t.textStyle(
                      size: 13,
                      color: t.ink2,
                      height: 1.5,
                    ),
                  ),
                ),
                for (var i = 0; i < moreActs.length; i++) ...[
                  if (i > 0) const SizedBox(width: 8),
                  _StatBodyButton(action: moreActs[i]),
                ],
              ],
            ),
            if (hasSteps) ...[
              const SizedBox(height: 9),
              ClassicStepsBar(progress: p),
              const SizedBox(height: 6),
              Wrap(
                spacing: 14,
                runSpacing: 4,
                children: [
                  for (var i = 0; i < p.steps.length; i++)
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (i < p.at) ...[
                          ClassicIcon(
                            'check',
                            size: 13,
                            strokeWidth: 2.4,
                            color: t.coralInk,
                          ),
                          const SizedBox(width: 3),
                        ],
                        Text(
                          p.steps[i],
                          style: t.textStyle(
                            size: 12,
                            weight:
                                i == p.at ? FontWeight.w600 : FontWeight.w400,
                            color: i == p.at ? t.ink : t.ink3,
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ],
          ],
        ),
      );
    }

    if (x.text.isEmpty && moreActs.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.fromLTRB(11, 9, 11, 11),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (x.text.isNotEmpty)
            SelectableText(
              x.text,
              style: t.textStyle(
                size: 13,
                color: t.ink2,
                height: 1.5,
              ),
            ),
          if (moreActs.isNotEmpty) ...[
            if (x.text.isNotEmpty) const SizedBox(height: 9),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                for (final a in moreActs) _StatBodyButton(action: a),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _instanceTable(ClassicTokens t, List<Json> insts) {
    final rowsPairs = <List<Json>>[];
    for (var i = 0; i < insts.length; i += 2) {
      rowsPairs.add(insts.sublist(i, math.min(i + 2, insts.length)));
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(11, 6, 11, 4),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var r = 0; r < rowsPairs.length; r++)
            Row(
              children: [
                for (var c = 0; c < 2; c++) ...[
                  if (c == 1) const SizedBox(width: 20),
                  Expanded(
                    child: c < rowsPairs[r].length
                        ? _instanceTableCell(t, rowsPairs[r][c], showTopBorder: r > 0)
                        : const SizedBox.shrink(),
                  ),
                ],
              ],
            ),
        ],
      ),
    );
  }

  Widget _instanceTableCell(
    ClassicTokens t,
    Json inst, {
    required bool showTopBorder,
  }) {
    final idx = inst['index'] as int;
    final v = cardLook.viewState(inst, store);
    final gate = ClassicBootGate.bootGate(
      inst,
      check: store.check,
      list: store.list,
    );
    final s = cardLook.look(
      l10n,
      inst,
      v,
      gate: gate,
      info: store.info,
      list: store.list,
    );
    final power = s.power;
    final off = power.off || power.act.isEmpty;
    final dotColor = switch (s.st) {
      'on' => t.okDot,
      'off' => t.peak,
      'bad' => t.alarm,
      _ => t.warnDot,
    };

    return Container(
      height: 42,
      decoration: BoxDecoration(
        border: showTopBorder ? Border(top: BorderSide(color: t.line)) : null,
      ),
      child: Row(
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              ClassicFormat.label(inst),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: t.textStyle(size: 13),
            ),
          ),
          if (s.progress != null) ...[
            const SizedBox(width: 8),
            SizedBox(
              width: 38,
              child: ClassicStepsBar(
                progress: s.progress!,
                plain: true,
                drainKey: 'held$idx',
                drainSinceMs: s.progress!.drain ? v.since : null,
              ),
            ),
          ],
          const SizedBox(width: 8),
          if (off)
            Text(
              s.word,
              style: t.textStyle(size: 12.5, color: t.ink3),
            )
          else
            _StatBodyButton(
              height: 28,
              isGo: power.go,
              action: ClassicNoticeAction(
                id: 'power$idx.${power.act}',
                text: power.text,
                run: () {
                  if (power.act == 'start') {
                    handlers.start?.call(idx);
                  } else if (power.act == 'stop-soon' || power.act == 'stop') {
                    handlers.stop?.call(idx);
                  }
                },
              ),
            ),
        ],
      ),
    );
  }

  Widget _noticeList(ClassicTokens t, List<ClassicNotice> items) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 11),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < items.length; i++)
            _noticeListItem(t, items[i], first: i == 0),
        ],
      ),
    );
  }

  Widget _noticeListItem(
    ClassicTokens t,
    ClassicNotice x, {
    required bool first,
  }) {
    final dotColor = switch (x.k) {
      'bad' => t.alarm,
      'ask' || 'busy' => t.warnDot,
      'done' => t.okDot,
      _ => t.peak,
    };
    final sub = x.word.isNotEmpty ? x.word : x.text;
    final act = x.acts.isNotEmpty ? x.acts.first : x.got;

    return Container(
      height: 42,
      margin: first ? const EdgeInsets.only(top: 6) : null,
      decoration: BoxDecoration(
        border: first ? null : Border(top: BorderSide(color: t.line)),
      ),
      child: Row(
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle),
          ),
          const SizedBox(width: 9),
          if (sub.isNotEmpty) ...[
            Flexible(
              child: Text(
                x.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: t.textStyle(size: 13, weight: FontWeight.w600),
              ),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: Text(
                sub,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: t.textStyle(
                  size: 12.5,
                  color: x.k == 'bad' ? t.alarm : t.ink2,
                ),
              ),
            ),
          ] else
            Expanded(
              child: Text(
                x.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: t.textStyle(size: 13, weight: FontWeight.w600),
              ),
            ),
          if (x.progress != null && !x.progress!.roam) ...[
            const SizedBox(width: 8),
            SizedBox(
              width: 54,
              child: ClassicStepsBar(progress: x.progress!, plain: true),
            ),
            if (x.progress!.percent.isNotEmpty) ...[
              const SizedBox(width: 8),
              SizedBox(
                width: 32,
                child: Text(
                  x.progress!.percent,
                  textAlign: TextAlign.right,
                  style: t.textStyle(
                    size: 12.5,
                    weight: FontWeight.w600,
                    color: t.coralInk,
                    tabular: true,
                  ),
                ),
              ),
            ],
          ],
          if (act != null) ...[
            const SizedBox(width: 9),
            _StatBodyButton(
              action: ClassicNoticeAction(
                id: act.id,
                text: act.short.isNotEmpty ? act.short : act.text,
                run: act.run,
                off: act.off,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _StatBodyButton extends StatefulWidget {
  const _StatBodyButton({
    required this.action,
    this.height = 30,
    this.isGo = false,
  });

  final ClassicNoticeAction action;
  final double height;
  final bool isGo;

  @override
  State<_StatBodyButton> createState() => _StatBodyButtonState();
}

class _StatBodyButtonState extends State<_StatBodyButton>
    with _StatusActionGuard {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final t = ClassicTokensScope.of(context);
    final off = widget.action.off;
    final bg = widget.isGo
        ? (_hovered && !off ? t.coralTint2 : t.coralTint)
        : (_hovered && !off ? t.well2 : t.well);
    final fg = widget.isGo ? t.coralInk : t.ink;

    return MouseRegion(
      cursor: off ? SystemMouseCursors.basic : SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: guardedTap(widget.action),
        child: Opacity(
          opacity: off ? 0.45 : 1.0,
          child: Container(
            height: widget.height,
            constraints: const BoxConstraints(minWidth: 52),
            padding: const EdgeInsets.symmetric(horizontal: 13),
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(9),
            ),
            alignment: Alignment.center,
            child: Text(
              widget.action.text,
              style: t.textStyle(
                size: 12.5,
                weight: widget.isGo ? FontWeight.w600 : FontWeight.w400,
                color: fg,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

List<ClassicNotice>? _groupOf(ClassicNotice? x, List<ClassicNotice> list) {
  if (x == null || x.verb.isEmpty) return null;
  final same = list.where((q) => q.verb == x.verb).toList();
  return same.length > 1 ? same : null;
}

String _groupTitle(AppLocalizations l10n, String verb, int n) => switch (verb) {
      'starting' => l10n.clStripGroupStarting(n),
      'creating' => l10n.clStripGroupCreating(n),
      'stopping' => l10n.clStripGroupStopping(n),
      _ => l10n.clStripAllOff,
    };

String _summary(
  AppLocalizations l10n,
  ClassicStore store,
  List<ClassicNotice> list,
) {
  final running =
      store.instances.where((x) => x['status'] == 'online').length;
  if (running > 0) return l10n.clStripRunning(running);
  final each = list.expand((q) => q.members ?? [q]).toList();
  final verb = each.map((q) => q.verb).firstWhere((v) => v.isNotEmpty, orElse: () => '');
  if (verb.isNotEmpty) {
    final count = each.where((q) => q.verb == verb).length;
    return _groupTitle(l10n, verb, count);
  }
  return l10n.clStripAllOff;
}

String _memory(AppLocalizations l10n, ClassicStore store) {
  final m = obj(store.list?['host_memory']);
  final total = m['total_bytes'];
  final avail = m['available_bytes'];
  if (total is! num || total <= 0 || avail is! num) return '';
  final usedGb = ((total - avail) / (1 << 30)).round();
  final totalGb = (total / (1 << 30)).round();
  return l10n.clStripRam('$usedGb', '$totalGb');
}
