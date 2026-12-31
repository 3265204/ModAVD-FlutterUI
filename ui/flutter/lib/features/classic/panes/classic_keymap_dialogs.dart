import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:file_selector/file_selector.dart';
import 'package:fluent_ui/fluent_ui.dart' as win;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../../../backend.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../state/classic_icons.dart';
import '../state/classic_keymap_store.dart';
import '../state/classic_receipts.dart';
import '../state/classic_tokens.dart';
import 'classic_pane_parts.dart';

String _tr(AppLocalizations l10n, String zh, String en) =>
    l10n.localeName.startsWith('en') ? en : zh;

String classicUuid() {
  final r = math.Random.secure();
  final b = List<int>.generate(16, (_) => r.nextInt(256));
  b[6] = (b[6] & 0x0f) | 0x40;
  b[8] = (b[8] & 0x3f) | 0x80;
  String h(int i) => b[i].toRadixString(16).padLeft(2, '0');
  return '${h(0)}${h(1)}${h(2)}${h(3)}-${h(4)}${h(5)}-${h(6)}${h(7)}-'
      '${h(8)}${h(9)}-${h(10)}${h(11)}${h(12)}${h(13)}${h(14)}${h(15)}';
}

Json _cloneJson(Json m) => obj(jsonDecode(jsonEncode(m)));
List<Json> _cloneSteps(List<Json> steps) => [
      for (final s in steps) _cloneJson(s),
    ];

Future<bool> classicSaveJsonFile(
  BuildContext context,
  ClassicPaneServices svc,
  Uint8List bytes,
  String filename, {
  String? toastTitle,
}) async {
  final l10n = AppLocalizations.of(context);
  final loc = await getSaveLocation(
    suggestedName: filename,
    acceptedTypeGroups: const [
      XTypeGroup(label: 'JSON', extensions: ['json']),
    ],
  );
  if (loc == null) return false;
  await File(loc.path).writeAsBytes(bytes, flush: true);
  if (!context.mounted) return true;
  final title = toastTitle ?? l10n.clKeymapExported(filename);
  if (svc.toasts.inDialog) {
    svc.toasts.show(l10n, k: 'ok', icon: 'file', title: title);
  } else {
    svc.notices.tell(
      l10n,
      tone: 'ok',
      icon: 'file',
      title: title,
      acts: [
        ClassicReceiptAction(
          text: l10n.clActFolder,
          run: () => unawaited(svc.actions.openFolder(context, 'downloads')),
        ),
      ],
    );
  }
  return true;
}

// =============================================================================
// Keymap bindings & key capture (`keymap-bindings.js`)
// =============================================================================

const _modifierCodes = {'Control', 'Shift', 'Alt'};
const _extraCodes = {
  'Insert', 'Delete', 'Home', 'End', 'PageUp', 'PageDown',
  'Minus', 'Equal', 'BracketLeft', 'BracketRight', 'Semicolon', 'Quote',
  'Backquote', 'Backslash', 'IntlBackslash', 'Comma', 'Period', 'Slash',
  'NumpadAdd', 'NumpadSubtract', 'NumpadMultiply', 'NumpadDivide',
  'NumpadDecimal', 'NumpadEnter',
};

bool classicExtendedKey(String code) => _extraCodes.contains(code) ||
    code == 'MouseMiddle' ||
    RegExp(r'^(F([1-9]|1[0-9]|2[0-4])|Numpad[0-9])$').hasMatch(code);

bool classicWheel(String code) => code == 'MouseWheelUp' || code == 'MouseWheelDown';

Json? classicMacroTrigger(Json macro, String code, List<String> mods) {
  final hold = macro['mode'] == 'holdLoop';
  final release = macro['onRelease'] != null || macro['mode'] == 'pressRelease';
  if (classicWheel(code) && (hold || release)) return null;
  if (_modifierCodes.contains(code)) {
    if (mods.isNotEmpty || release) return null;
    return {
      'type': 'modifier',
      'key': code,
      'mode': hold ? 'immediateHold' : 'isolatedTap',
    };
  }
  return {
    'type': 'button',
    'device': code.startsWith('Mouse') ? 'mouse' : 'keyboard',
    'code': code,
    if (mods.isNotEmpty) 'modifiers': mods,
  };
}

List<(String code, String label)> classicKeyOptions(AppLocalizations l10n) => [
      for (var c = 65; c <= 90; c++)
        ('Key${String.fromCharCode(c)}', String.fromCharCode(c)),
      for (var d = 0; d <= 9; d++) ('Digit$d', '$d'),
      ('Space', l10n.clUiSpace),
      ('Enter', 'Enter'),
      ('Tab', 'Tab'),
      ('Escape', 'Esc'),
      ('Backspace', 'Backspace'),
      ('ArrowUp', '↑'),
      ('ArrowDown', '↓'),
      ('ArrowLeft', '←'),
      ('ArrowRight', '→'),
      for (final key in _modifierCodes) (key, key == 'Control' ? 'Ctrl' : key),
      for (var i = 1; i <= 24; i++) ('F$i', 'F$i'),
      for (final key in _extraCodes) (key, key),
      for (var i = 0; i <= 9; i++) ('Numpad$i', 'Num $i'),
      ('MouseWheelUp', l10n.clMacroWheelUp),
      ('MouseWheelDown', l10n.clMacroWheelDown),
      ('MouseMiddle', l10n.clUiMouseMiddle),
      ('MouseRight', l10n.clUiMouseRight),
      ('MouseBack', l10n.clUiMouseBack),
      ('MouseForward', l10n.clUiMouseForward),
    ];

String classicKeyLabel(AppLocalizations l10n, Json tr) {
  if (tr['type'] == 'modifier') {
    final k = val(tr['key']);
    return k == 'Control' ? 'Ctrl' : k;
  }
  final names = {
    for (final e in classicKeyOptions(l10n)) e.$1: e.$2,
  };
  if (tr['type'] == 'directional') {
    return [
      val(tr['up']),
      val(tr['down']),
      val(tr['left']),
      val(tr['right']),
    ].map((k) => names[k] ?? k).join(' / ');
  }
  final mods = [
    if (tr['modifiers'] is List)
      for (final m in tr['modifiers'] as List)
        m == 'Control' ? 'Ctrl' : val(m),
  ];
  final code = val(tr['code'] ?? tr['key']);
  return [...mods, names[code] ?? code].join(' + ');
}

bool classicReservedShortcut(String code, List<String> modifiers) {
  final alt = modifiers.contains('Alt');
  final ctrl = modifiers.contains('Control');
  return (code == 'F11' && modifiers.isEmpty) ||
      (code == 'Delete' && alt && ctrl) ||
      (code == 'Escape' && (alt || ctrl)) ||
      (alt && (code == 'Tab' || code == 'Space' || code == 'F4'));
}

Json? classicTakenBy(Json profile, Json trigger) {
  final tMods = [
    if (trigger['modifiers'] is List)
      for (final m in trigger['modifiers'] as List) val(m),
  ]..sort();
  final tCode = val(trigger['code']);
  for (final b in rows(profile['bindings'])) {
    final tr = obj(b['trigger']);
    final type = val(tr['type']);
    if (trigger['type'] == 'modifier') {
      if (type == 'modifier' && tr['key'] == trigger['key']) return b;
      if (trigger['mode'] == 'immediateHold' &&
          tr['modifiers'] is List &&
          (tr['modifiers'] as List).contains(trigger['key'])) {
        return b;
      }
      continue;
    }
    if (type == 'directional') {
      if (tMods.isEmpty &&
          [tr['up'], tr['down'], tr['left'], tr['right']].contains(tCode)) {
        return b;
      }
      continue;
    }
    if (type == 'modifier') {
      if (tr['mode'] == 'immediateHold' && tMods.contains(val(tr['key']))) {
        return b;
      }
      continue;
    }
    final bMods = [
      if (tr['modifiers'] is List)
        for (final m in tr['modifiers'] as List) val(m),
    ]..sort();
    if (val(tr['code']) == tCode && bMods.join(',') == tMods.join(',')) {
      return b;
    }
  }
  return null;
}

String? classicKeyCodeFromEvent(KeyEvent event) {
  final physical = event.physicalKey.usbHidUsage;
  if (physical >= 0x70004 && physical <= 0x7001d) {
    return 'Key${String.fromCharCode(65 + physical - 0x70004)}';
  }
  if (physical >= 0x7001e && physical <= 0x70027) {
    return 'Digit${(physical - 0x7001d) % 10}';
  }
  if (physical >= 0x7003a && physical <= 0x70045) return 'F${physical-0x70039}';
  if (physical >= 0x70068 && physical <= 0x70073) return 'F${physical-0x70068+13}';
  if (physical >= 0x70059 && physical <= 0x70062) return 'Numpad${(physical-0x70058)%10}';
  final extended = const {
    0x7002d:'Minus',0x7002e:'Equal',0x7002f:'BracketLeft',0x70030:'BracketRight',
    0x70031:'Backslash',0x70033:'Semicolon',0x70034:'Quote',0x70035:'Backquote',
    0x70036:'Comma',0x70037:'Period',0x70038:'Slash',0x70049:'Insert',
    0x7004a:'Home',0x7004b:'PageUp',0x7004c:'Delete',0x7004d:'End',
    0x7004e:'PageDown',0x70054:'NumpadDivide',0x70055:'NumpadMultiply',
    0x70056:'NumpadSubtract',0x70057:'NumpadAdd',0x70058:'NumpadEnter',
    0x70063:'NumpadDecimal',0x70064:'IntlBackslash',
  }[physical];
  if (extended != null) return extended;
  final key = event.logicalKey;
  final id = key.keyId;
  if (id >= LogicalKeyboardKey.keyA.keyId &&
      id <= LogicalKeyboardKey.keyZ.keyId) {
    return 'Key${String.fromCharCode(65 + (id - LogicalKeyboardKey.keyA.keyId))}';
  }
  if (id >= LogicalKeyboardKey.digit0.keyId &&
      id <= LogicalKeyboardKey.digit9.keyId) {
    return 'Digit${String.fromCharCode(48 + (id - LogicalKeyboardKey.digit0.keyId))}';
  }
  if (key == LogicalKeyboardKey.space) return 'Space';
  if (key == LogicalKeyboardKey.enter || key == LogicalKeyboardKey.numpadEnter) {
    return 'Enter';
  }
  if (key == LogicalKeyboardKey.tab) return 'Tab';
  if (key == LogicalKeyboardKey.escape) return 'Escape';
  if (key == LogicalKeyboardKey.backspace) return 'Backspace';
  if (key == LogicalKeyboardKey.arrowUp) return 'ArrowUp';
  if (key == LogicalKeyboardKey.arrowDown) return 'ArrowDown';
  if (key == LogicalKeyboardKey.arrowLeft) return 'ArrowLeft';
  if (key == LogicalKeyboardKey.arrowRight) return 'ArrowRight';
  return null;
}

/// Delay committing a modifier until release, so Ctrl+A stays a chord.
class ClassicMacroCapture {
  String? code;
  List<String> mods = const [];
  PhysicalKeyboardKey? _pending;

  void clear() {
    code = null;
    mods = const [];
    _pending = null;
  }

  void handle(KeyEvent event, AppLocalizations l, ValueChanged<String?> feedback,
      void Function(String, List<String>) done) {
    if (event.synthesized) {
      clear();
      return;
    }
    if (event is KeyUpEvent && event.physicalKey == _pending) {
      final key = code!;
      final modifiers = mods;
      clear();
      done(key, modifiers);
      return;
    }
    if (event is! KeyDownEvent || (code != null && !_modifierCodes.contains(code))) {
      return;
    }
    final key = event.logicalKey;
    final modifier = switch (key) {
      LogicalKeyboardKey.shiftLeft || LogicalKeyboardKey.shiftRight => 'Shift',
      LogicalKeyboardKey.controlLeft || LogicalKeyboardKey.controlRight => 'Control',
      LogicalKeyboardKey.altLeft || LogicalKeyboardKey.altRight => 'Alt',
      _ => null,
    };
    clear();
    final candidate = modifier ?? classicKeyCodeFromEvent(event);
    if (HardwareKeyboard.instance.isMetaPressed || candidate == null) {
      feedback(l.clMacroBadKey);
      return;
    }
    final held = classicModifiersFromHardware();
    if (modifier != null && held.length > 1) return;
    if (classicReservedShortcut(candidate, held)) {
      feedback(candidate == 'F11' ? l.clMacroReservedF11 : l.clMacroReserved);
      return;
    }
    code = candidate;
    mods = modifier == null ? held : const [];
    _pending = event.physicalKey;
    feedback(null);
  }
}

List<String> classicModifiersFromHardware() {
  final hw = HardwareKeyboard.instance;
  return [
    if (hw.isControlPressed) 'Control',
    if (hw.isShiftPressed) 'Shift',
    if (hw.isAltPressed) 'Alt',
  ];
}

String classicMacroInfo(AppLocalizations l10n, Json m) {
  final steps = [...rows(m['onPress']), ...rows(m['onRelease'])];
  final totalMs = steps.fold<num>(
    0,
    (sum, s) => sum + ((s['durationMs'] as num?) ?? 0),
  );
  return l10n.clMacroInfo(steps.length, (totalMs / 1000).toStringAsFixed(2));
}

String classicMacroSummary(AppLocalizations l10n, Json m) {
  int msSum(List<Json> list) => list.fold<int>(
        0,
        (n, s) => n + ((s['durationMs'] as num?)?.toInt() ?? 0),
      );
  final vp = obj(m['viewport']);
  final w = (vp['width'] as num?)?.toInt() ?? 0;
  final h = (vp['height'] as num?)?.toInt() ?? 0;
  final onPress = rows(m['onPress']);
  if (m['onRelease'] != null) {
    final onRelease = rows(m['onRelease']);
    return _tr(
      l10n,
      '按下 ${onPress.length} 步（${msSum(onPress)} 毫秒）· 松开 ${onRelease.length} 步（${msSum(onRelease)} 毫秒）· $w × $h',
      'Press ${onPress.length} steps (${msSum(onPress)} ms) · Release ${onRelease.length} steps (${msSum(onRelease)} ms) · $w × $h',
    );
  }
  return _tr(
    l10n,
    '${onPress.length} 步 · $w × $h · ${msSum(onPress)} 毫秒',
    '${onPress.length} steps · $w × $h · ${msSum(onPress)} ms',
  );
}

String classicActionLabel(AppLocalizations l10n, Json a, Json? macro) {
  final ms = (a['durationMs'] as num?)?.toInt() ?? 0;
  switch (val(a['type'])) {
    case 'tap':
      return '${l10n.clMacroTap} · $ms ms';
    case 'hold':
      return l10n.clMacroHold;
    case 'swipe':
      return '${l10n.clMacroSwipe} · $ms ms';
    case 'swipeToCursor':
      return '${l10n.clKeymapCursorSwipe} · $ms ms';
    case 'joystick':
      return _tr(l10n, '摇杆', 'Joystick');
    case 'ldPlayerJoystick':
      return _tr(l10n, '方向盘', 'D-pad');
    case 'systemKey':
      return a['key'] == 'HOME'
          ? _tr(l10n, 'Android 主页', 'Android Home')
          : _tr(l10n, 'Android 返回', 'Android Back');
    case 'guestKey':
      return a['mode'] == 'pulse'
          ? _tr(l10n, '短按 Android 返回', 'Tap Android Back')
          : _tr(l10n, '按住 Android 返回', 'Hold Android Back');
    case 'sequence':
      final total = rows(a['steps']).fold<int>(
        0,
        (n, s) => n + ((s['durationMs'] as num?)?.toInt() ?? 0),
      );
      return '${_tr(l10n, '连续点按', 'Tap sequence')} · $total ms';
    case 'macroRef':
      final twoPhase = macro?['onRelease'] != null;
      final kind = twoPhase
          ? _tr(l10n, '两段宏', 'Two-phase macro')
          : _tr(l10n, '宏', 'Macro');
      return '$kind · ${val(macro?['name'])}';
    default:
      return val(a['type']);
  }
}

List<double>? _pointOf(Object? raw) {
  if (raw is List && raw.length >= 2 && raw[0] is num && raw[1] is num) {
    return [(raw[0] as num).toDouble(), (raw[1] as num).toDouble()];
  }
  return null;
}

List<List<double>> classicBindingPoints(Json action, Json? macro) {
  final centerOrPoint = _pointOf(action['center']) ?? _pointOf(action['point']);
  if (centerOrPoint != null) return [centerOrPoint];
  final from = _pointOf(action['from']);
  if (from != null) {
    final to = _pointOf(action['to']);
    return to != null ? [from, to] : [from];
  }
  final steps = macro != null
      ? [...rows(macro['onPress']), ...rows(macro['onRelease'])]
      : rows(action['steps']);
  final out = <List<double>>[];
  for (final s in steps) {
    final pt = _pointOf(s['point']);
    if (pt != null) {
      out.add(pt);
    } else {
      final sf = _pointOf(s['from']);
      if (sf != null) out.add(sf);
      final st = _pointOf(s['to']);
      if (st != null) out.add(st);
    }
  }
  return out;
}

Future<void> showClassicInspectBindingsDialog(
  BuildContext context,
  ClassicPaneServices svc,
  Json profile, {
  List<Json> macros = const [],
}) async {
  final tokens = ClassicTokensScope.of(context);
  await showClassicDialog<void>(
    context: context,
    tokens: tokens,
    barrierDismissible: true,
    builder: (_) => _InspectBindingsDialog(
      svc: svc,
      profile: profile,
      macros: macros,
    ),
  );
}

class _InspectBindingsDialog extends StatefulWidget {
  const _InspectBindingsDialog({
    required this.svc,
    required this.profile,
    required this.macros,
  });

  final ClassicPaneServices svc;
  final Json profile;
  final List<Json> macros;

  @override
  State<_InspectBindingsDialog> createState() => _InspectBindingsDialogState();
}

class _InspectBindingsDialogState extends State<_InspectBindingsDialog> {
  int _selected = 0;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = ClassicTokensScope.of(context);
    final vp = obj(widget.profile['viewport']);
    final vw = math.max(1, (vp['width'] as num?)?.toInt() ?? 1280);
    final vh = math.max(1, (vp['height'] as num?)?.toInt() ?? 720);
    final vrot = (vp['rotation'] as num?)?.toInt() ?? 0;

    final library = {
      for (final m in widget.macros) val(m['id']): m,
    };
    final bindings = rows(widget.profile['bindings']);
    final entries = [
      for (final b in bindings)
        () {
          final tr = obj(b['trigger']);
          final ac = obj(b['action']);
          final macro = library[val(ac['macroId'])];
          return (
            trigger: classicKeyLabel(l10n, tr),
            label: classicActionLabel(l10n, ac, macro),
            radius: (ac['radius'] as num?)?.toDouble(),
            points: classicBindingPoints(ac, macro),
            swipe: ac['type'] == 'swipe',
          );
        }(),
    ];

    final idx = entries.isEmpty ? -1 : _selected.clamp(0, entries.length - 1);
    final cur = idx >= 0 ? entries[idx] : null;
    final wide = MediaQuery.sizeOf(context).width >= 640;

    final listWidget = ConstrainedBox(
      constraints: BoxConstraints(maxHeight: wide ? 420 : 180),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < entries.length; i++)
              GestureDetector(
                onTap: () => setState(() => _selected = i),
                child: Container(
                  margin: const EdgeInsets.only(bottom: 4),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: i == idx ? tokens.coralTint : tokens.well,
                    borderRadius: BorderRadius.circular(ClassicTokens.rCtl),
                    border: i == idx
                        ? Border.all(color: tokens.coral, width: 1.5)
                        : null,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        entries[i].trigger,
                        style: tokens.textStyle(
                          size: 13,
                          weight: FontWeight.w600,
                          color: i == idx ? tokens.coralInk : tokens.ink,
                        ),
                      ),
                      const SizedBox(height: 1),
                      Text(
                        entries[i].label,
                        style: tokens.textStyle(size: 12, color: tokens.ink2),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );

    final viewWidget = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          _tr(
            l10n,
            '源画面 $vw × $vh，旋转 $vrot°',
            'Source viewport $vw × $vh, rotation $vrot°',
          ),
          style: tokens.textStyle(size: 12.5, color: tokens.ink2),
        ),
        const SizedBox(height: 8),
        ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 340),
          child: Center(
            child: AspectRatio(
              aspectRatio: vw / vh,
              child: Container(
                decoration: BoxDecoration(
                  color: tokens.well,
                  borderRadius: BorderRadius.circular(ClassicTokens.rCtl),
                  border: Border.all(color: tokens.line),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(ClassicTokens.rCtl),
                  child: CustomPaint(
                    painter: _BindingsMapPainter(
                      entries: entries,
                      selectedIndex: idx,
                      tokens: tokens,
                    ),
                    child: const SizedBox.expand(),
                  ),
                ),
              ),
            ),
          ),
        ),
        if (cur != null) ...[
          const SizedBox(height: 8),
          Text(
            '${cur.trigger} · ${cur.label}',
            style: tokens.textStyle(size: 13, weight: FontWeight.w600),
          ),
          if (cur.points.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(
              cur.points
                  .map(
                    (pt) =>
                        '${(pt[0] * (vw - 1)).round()}, ${(pt[1] * (vh - 1)).round()}',
                  )
                  .join(' → '),
              style: tokens.textStyle(
                size: 12,
                color: tokens.ink2,
                tabular: true,
              ),
            ),
          ],
        ],
      ],
    );

    return ClassicDialogScaffold(
      svc: widget.svc,
      title: val(widget.profile['name']),
      maxWidth: 880,
      showCancel: true,
      body: wide
          ? Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(width: 220, child: listWidget),
                const SizedBox(width: 16),
                Expanded(child: viewWidget),
              ],
            )
          : SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  listWidget,
                  const SizedBox(height: 12),
                  viewWidget,
                ],
              ),
            ),
    );
  }
}

class _BindingsMapPainter extends CustomPainter {
  _BindingsMapPainter({
    required this.entries,
    required this.selectedIndex,
    required this.tokens,
  });

  final List<
      ({
        String trigger,
        String label,
        double? radius,
        List<List<double>> points,
        bool swipe,
      })> entries;
  final int selectedIndex;
  final ClassicTokens tokens;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final gridPaint = Paint()
      ..color = tokens.line
      ..strokeWidth = 1;
    for (var i = 1; i < 6; i++) {
      canvas.drawLine(Offset(w * i / 6, 0), Offset(w * i / 6, h), gridPaint);
      canvas.drawLine(Offset(0, h * i / 6), Offset(w, h * i / 6), gridPaint);
    }

    if (selectedIndex < 0 || selectedIndex >= entries.length) return;
    final cur = entries[selectedIndex];
    if (cur.points.isEmpty) return;

    Offset ptAt(List<double> p) =>
        Offset(p[0] * math.max(1, w - 1), p[1] * math.max(1, h - 1));

    final otherPaint = Paint()..color = tokens.ink3;
    for (var i = 0; i < entries.length; i++) {
      if (i == selectedIndex || entries[i].points.isEmpty) continue;
      canvas.drawCircle(ptAt(entries[i].points.first), 4.5, otherPaint);
    }

    if (cur.radius != null || cur.swipe) {
      final strokePaint = Paint()
        ..color = tokens.coralInk
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5;
      if (cur.radius != null) {
        canvas.drawCircle(
          ptAt(cur.points.first),
          cur.radius! * math.min(w, h),
          strokePaint,
        );
      } else if (cur.points.length >= 2) {
        canvas.drawLine(
          ptAt(cur.points[0]),
          ptAt(cur.points[1]),
          strokePaint,
        );
      }
    }

    final dotPaint = Paint()..color = tokens.coralInk;
    for (var i = 0; i < cur.points.length; i++) {
      final pos = ptAt(cur.points[i]);
      canvas.drawCircle(pos, 11, dotPaint);
      final tp = TextPainter(
        text: TextSpan(
          text: '${i + 1}',
          style: tokens.textStyle(
            size: 11.5,
            weight: FontWeight.w600,
            color: tokens.tile,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, pos - Offset(tp.width / 2, tp.height / 2));
    }
  }

  @override
  bool shouldRepaint(_BindingsMapPainter oldDelegate) =>
      oldDelegate.selectedIndex != selectedIndex ||
      oldDelegate.entries != entries ||
      oldDelegate.tokens != tokens;
}

// =============================================================================
// Vendor helpers & conversion table dialog (`keymap-vendor.js`)
// =============================================================================

String classicControlName(AppLocalizations l10n, String kind) => switch (kind) {
      'ClassKeyboardPoint' => _tr(l10n, '固定点', 'Fixed point'),
      'ClassKeyboardCurve' => _tr(l10n, '普通按键', 'Button'),
      'ClassKeyboardDisc' => _tr(l10n, '方向盘', 'D-pad'),
      'ClassKeyboardDirection' => _tr(l10n, '方向键', 'Directional keys'),
      'ClassMouseDrag' => _tr(l10n, '鼠标拖动', 'Mouse drag'),
      'ClassMouseDisc' => _tr(l10n, '鼠标方向盘', 'Mouse D-pad'),
      'ClassKeyboardMacros' || 'Macro' => _tr(l10n, '宏', 'Macro'),
      'Click' => _tr(l10n, '点击', 'Click'),
      'Joystick' => _tr(l10n, '摇杆', 'Joystick'),
      'Aim' => _tr(l10n, '瞄准', 'Aim'),
      'Combo' => _tr(l10n, '组合键', 'Combo'),
      'Repeat' => _tr(l10n, '连击', 'Repeat'),
      'Swipe' => _tr(l10n, '滑动', 'Swipe'),
      _ => _tr(l10n, '未知操作', 'Unknown action'),
    };

String _featureName(AppLocalizations l10n, String feature) => switch (feature) {
      'fixed_point' => _tr(l10n, '固定点', 'Fixed point'),
      'tap_sequence' => _tr(l10n, '连续点按', 'Tap sequence'),
      'key_reference' => _tr(l10n, '按键引用', 'Key reference'),
      'key_release' => _tr(l10n, '松键步骤', 'Release step'),
      'multi_touch' => _tr(l10n, '多指触控', 'Multi-touch'),
      'mouse_input' => _tr(l10n, '鼠标输入', 'Mouse input'),
      _ => '',
    };

String classicKeyName(AppLocalizations l10n, String code) => switch (code) {
      'Space' => l10n.clUiSpace,
      'BracketLeft' => '[',
      'BracketRight' => ']',
      'MouseLeft' => l10n.clUiMouseLeft,
      'MouseRight' => l10n.clUiMouseRight,
      'MouseMiddle' => l10n.clUiMouseMiddle,
      'MouseBack' => l10n.clUiMouseBack,
      'MouseForward' => l10n.clUiMouseForward,
      _ => code.replaceFirst(RegExp(r'^(Key|Digit)'), ''),
    };

String classicMacroDiagnostic(AppLocalizations l10n, String code) =>
    switch (code) {
      'unknown_instruction' => _tr(l10n, '指令未获支持', 'Unsupported instruction'),
      'invalid_arguments' => _tr(l10n, '指令参数无效', 'Invalid instruction arguments'),
      'unknown_key' => _tr(l10n, '无法识别键名', 'Unrecognized key name'),
      'invalid_duration' => _tr(l10n, '时长超出允许范围', 'Duration out of range'),
      'unmapped_touch_time' => _tr(
          l10n,
          'touch 的第三个参数不能直接用作原生点按的触点持续时长',
          'Third parameter of touch cannot map directly to native tap duration',
        ),
      'unmapped_tap_retrigger' => _tr(
          l10n,
          '尚未验证能同时保留短触点和密集重按的原生点按设置',
          'No verified native setting preserves both short contact and rapid retrigger',
        ),
      'missing_size' => _tr(
          l10n,
          '使用坐标前需要声明 size',
          'size must be declared before coordinates',
        ),
      'invalid_size' => _tr(l10n, 'size 的宽高无效', 'Invalid size dimensions'),
      'duplicate_size' => _tr(l10n, '重复的 size 声明', 'Duplicate size declaration'),
      'misplaced_size' => _tr(
          l10n,
          'size 必须放在宏的开头',
          'size must appear at the start of the macro',
        ),
      'misplaced_ondown' => _tr(
          l10n,
          'ondown 必须位于按下段开头',
          'ondown must appear at the start of the press section',
        ),
      'duplicate_onup' => _tr(l10n, '重复的 onup 指令', 'Duplicate onup directive'),
      'unknown_viewport' => _tr(
          l10n,
          '无法确定源画面尺寸',
          'Could not determine source viewport size',
        ),
      'unverified_size' => _tr(
          l10n,
          '尺寸不同时的坐标换算尚未验证',
          'Coordinate scaling across different sizes is unverified',
        ),
      'unverified_aspect_ratio' => _tr(
          l10n,
          '纵横比不同时的坐标换算尚未验证',
          'Coordinate scaling across different aspect ratios is unverified',
        ),
      'invalid_geometry' => _tr(
          l10n,
          '坐标超出宏的基准画面',
          'Coordinates exceed macro reference viewport',
        ),
      'too_many_instructions' => _tr(
          l10n,
          '宏的指令过多',
          'Too many macro instructions',
        ),
      'incompatible_shared_touch' => _tr(
          l10n,
          '在雷电中，别名键与目标键共用一个触点，松开任一键就会抬起该触点',
          'In LDPlayer, alias and target share one contact; releasing either lifts it',
        ),
      'missing_target' => _tr(l10n, '未找到引用的按键', 'Referenced key not found'),
      'ambiguous_target' => _tr(
          l10n,
          '引用的按键对应多个操作',
          'Referenced key maps to multiple actions',
        ),
      'self_reference' => _tr(l10n, '宏引用了自身', 'Macro references itself'),
      'cyclic_reference' => _tr(
          l10n,
          '宏引用形成循环或指向循环中的宏',
          'Macro reference forms or points into a cycle',
        ),
      'unsupported_target' => _tr(
          l10n,
          '当前无法保留引用目标的操作或时序',
          'Cannot preserve referenced target action or timing',
        ),
      'unmapped_contact_slots' => _tr(
          l10n,
          '无法保留编号触点的共享和释放规则',
          'Cannot preserve numbered contact slot sharing/release rules',
        ),
      'unmapped_cursor_input' => _tr(
          l10n,
          '操作依赖当前光标位置，无法转换为固定点',
          'Action depends on cursor position and cannot map to a fixed point',
        ),
      _ => '',
    };

String classicRowDecision(AppLocalizations l10n, Json row, bool next) {
  final reason = val(row['reason']);
  final kind = val(row['kind']);
  switch (reason) {
    case 'unsupported_trigger':
      return _tr(l10n, '按键格式不受支持', 'Unsupported trigger format');
    case 'unsupported_options':
      return _tr(l10n, '附加设置不受支持', 'Unsupported extra options');
    case 'trigger_conflict':
      return _tr(
        l10n,
        '与其他厂商操作共用同一按键',
        'Shares trigger key with another vendor action',
      );
    case 'invalid_geometry':
      return kind == 'ClassKeyboardDisc'
          ? _tr(
              l10n,
              '摇杆中心或半径无效，整个摇杆必须在画面内',
              'Invalid joystick center or radius; must fit inside viewport',
            )
          : _tr(
              l10n,
              '点击位置必须在源画面内',
              'Click point must be within source viewport',
            );
    case 'keyboard_layout_required':
      return _tr(
        l10n,
        '需确认美式 QWERTY 键盘布局',
        'Requires confirming US QWERTY keyboard layout',
      );
    case 'unverified_behavior':
      return _tr(l10n, '该操作的行为尚未验证', 'Behavior not yet verified');
    case 'incompatible_shared_touch':
      final diags = rows(row['diagnostics']);
      if (diags.any((d) => d['code'] == reason)) return '';
      return classicMacroDiagnostic(l10n, reason);
    case 'runtime_capability_required':
      return next
          ? _tr(
              l10n,
              '当前实例未确认支持 Android 返回',
              'Instance has not confirmed Android Back support',
            )
          : _tr(
              l10n,
              '当前实例未确认支持客体 Escape',
              'Instance has not confirmed guest Escape support',
            );
    case 'incompatible_key_output':
      return _tr(
        l10n,
        '雷电发送 Esc，新引擎会执行 Android 返回。',
        'LDPlayer sends Esc; Next engine triggers Android Back.',
      );
    case 'incompatible_key_cancel':
      return _tr(
        l10n,
        '雷电在失焦后仍保持 Escape 按下',
        'LDPlayer keeps Escape held after losing focus',
      );
    case 'incompatible_retrigger':
      return _tr(l10n, '运行时重按行为不兼容', 'Incompatible retrigger behavior');
    default:
      return kind == 'ClassKeyboardDisc'
          ? _tr(l10n, '此雷电方向盘模式不受支持', 'Unsupported LDPlayer D-pad mode')
          : _tr(l10n, '操作类型不受支持', 'Unsupported action type');
  }
}

Json classicConversionReport(
  AppLocalizations l10n,
  Json result,
  List<String> decisions,
) {
  final counts = {'direct': 0, 'pending': 0, 'rewrite': 0, 'preview': 0};
  final resultRows = rows(result['rows']);
  final outRows = <Json>[];
  for (var i = 0; i < resultRows.length; i++) {
    final row = resultRows[i];
    final decision = i < decisions.length ? decisions[i] : 'preview';
    counts[decision] = (counts[decision] ?? 0) + 1;
    outRows.add({
      'row': row['row'],
      'decision': decision,
      'reason': row['reason'],
      if (row['supported'] != true)
        'description': classicRowDecision(l10n, row, true),
      if (row['diagnostics'] is List)
        'diagnostics': [
          for (final d in rows(row['diagnostics']))
            {
              'line': d['line'],
              'code': d['code'],
              'description': classicMacroDiagnostic(l10n, val(d['code'])),
            },
        ],
      if (row['references'] is List)
        'references': [
          for (final r in rows(row['references']))
            if (r['row'] is int && (r['row'] as int) > 0) r['row'],
        ],
    });
  }
  return {
    'format': 'modavd-keymap-report',
    'version': 1,
    'source': result['source'],
    'family': result['family'],
    'sourceVersion': result['sourceVersion'],
    'counts': counts,
    'rows': outRows,
  };
}

class ClassicVendorStart {
  const ClassicVendorStart({
    required this.vendor,
    this.install,
    this.index,
    this.scheme = '',
    this.uploadName = '',
    this.uploadBytes,
    this.qwerty = false,
  });

  final String vendor;
  final String? install;
  final int? index;
  final String scheme;
  final String uploadName;
  final Uint8List? uploadBytes;
  final bool qwerty;
}

Future<void> showClassicVendorKeymapDialog({
  required BuildContext context,
  required ClassicPaneServices svc,
  required int index,
  required int revision,
  required bool next,
  required void Function(Json doc) onImport,
  ClassicVendorStart? start,
}) async {
  final tokens = ClassicTokensScope.of(context);
  await showClassicDialog<void>(
    context: context,
    tokens: tokens,
    builder: (_) => _VendorKeymapDialog(
      svc: svc,
      index: index,
      revision: revision,
      next: next,
      onImport: onImport,
      start: start,
    ),
  );
}

class _VendorKeymapDialog extends StatefulWidget {
  const _VendorKeymapDialog({
    required this.svc,
    required this.index,
    required this.revision,
    required this.next,
    required this.onImport,
    this.start,
  });

  final ClassicPaneServices svc;
  final int index;
  final int revision;
  final bool next;
  final void Function(Json doc) onImport;
  final ClassicVendorStart? start;

  @override
  State<_VendorKeymapDialog> createState() => _VendorKeymapDialogState();
}

class _VendorKeymapDialogState extends State<_VendorKeymapDialog> {
  String _vendor = 'ldplayer';
  String _mode = 'file';
  String _fileName = '';
  Uint8List? _fileBytes;

  List<Json> _installs = const [];
  List<Json> _instances = const [];
  List<Json> _schemes = const [];
  String _installId = '';
  String _instanceIdx = '';
  String _schemeId = '';

  final TextEditingController _macroCtrl = TextEditingController();
  final TextEditingController _wCtrl = TextEditingController();
  final TextEditingController _hCtrl = TextEditingController();
  final TextEditingController _searchCtrl = TextEditingController();
  final ScrollController _reportScroll = ScrollController();

  int? _rotation = 0;
  bool _qwerty = false;
  bool _consent = false;
  bool _onlyMacros = false;
  String _filter = 'all';

  bool _busy = false;
  Object? _error;
  String _status = '';

  Json? _reviewedResult;
  Json? _reviewedReport;
  List<String> _decisions = const [];
  Uint8List? _reviewedBytes;
  Map<String, String> _reviewedParams = const {};
  Json? _macroRow;
  final Set<int> _selectedRewrites = {};

  @override
  void initState() {
    super.initState();
    if (widget.start != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unawaited(_applyStart(widget.start!));
      });
    }
  }

  @override
  void dispose() {
    _macroCtrl.dispose();
    _wCtrl.dispose();
    _hCtrl.dispose();
    _searchCtrl.dispose();
    _reportScroll.dispose();
    super.dispose();
  }

  Future<void> _applyStart(ClassicVendorStart s) async {
    _vendor = s.vendor;
    if (s.install != null && s.install!.isNotEmpty) {
      _mode = 'installed';
    }
    _qwerty = s.qwerty;
    _rotation = _vendor == 'ldplayer' ? 0 : null;
    if (s.uploadBytes != null) {
      _fileBytes = s.uploadBytes;
      _fileName = s.uploadName;
    }
    if (mounted) setState(() {});
    if (_mode == 'installed') {
      await _loadInstalls();
      if (s.install != null && _installs.any((x) => x['id'] == s.install)) {
        _installId = s.install!;
        await _loadInstances();
        final idxStr = s.index?.toString() ?? '';
        if (_instances.any((x) => '${x['index']}' == idxStr)) {
          _instanceIdx = idxStr;
          await _loadSchemes();
          if (s.scheme.isNotEmpty && _schemes.any((x) => x['id'] == s.scheme)) {
            _schemeId = s.scheme;
          }
        }
      }
    }
    if (mounted) setState(() {});
    if (_vendor == 'ldplayer' &&
        ((_mode == 'file' && _fileBytes != null) ||
            (_mode == 'installed' && _schemeId.isNotEmpty))) {
      await _previewNow();
    }
  }

  void _invalidate() {
    _reviewedResult = null;
    _reviewedReport = null;
    _decisions = const [];
    _reviewedBytes = null;
    _reviewedParams = const {};
    _macroRow = null;
    _selectedRewrites.clear();
    _consent = false;
    _onlyMacros = false;
    _status = '';
    _error = null;
  }

  Future<void> _pickFile() async {
    final l10n = AppLocalizations.of(context);
    final f = await openFile(
      acceptedTypeGroups: const [
        XTypeGroup(label: 'Keymap', extensions: ['json', 'cfg', 'kmp']),
      ],
    );
    if (f == null || !mounted) return;
    final bytes = await f.readAsBytes();
    if (!mounted) return;
    if (bytes.length > ClassicKeymapStore.maxFileBytes) {
      setState(() => _error = l10n.clKeymapBig);
      return;
    }
    setState(() {
      _invalidate();
      _qwerty = false;
      _fileName = f.name;
      _fileBytes = bytes;
    });
  }

  Future<void> _loadInstalls() async {
    final b = widget.svc.store.api;
    if (b == null) return;
    final list = await b.getVendorSources(vendor: _vendor);
    if (!mounted) return;
    setState(() {
      _installs = list;
      _installId = '';
      _instances = const [];
      _instanceIdx = '';
      _schemes = const [];
      _schemeId = '';
    });
  }

  Future<void> _loadInstances() async {
    final b = widget.svc.store.api;
    if (b == null || _installId.isEmpty) return;
    final list = await b.getVendorSources(
      vendor: _vendor,
      sourceInstall: _installId,
    );
    if (!mounted) return;
    setState(() {
      _instances = list;
      _instanceIdx = '';
      _schemes = const [];
      _schemeId = '';
    });
  }

  Future<void> _loadSchemes() async {
    final b = widget.svc.store.api;
    if (b == null || _installId.isEmpty || _instanceIdx.isEmpty) return;
    final list = await b.getVendorSources(
      vendor: _vendor,
      sourceInstall: _installId,
      sourceIndex: _instanceIdx,
    );
    if (!mounted) return;
    setState(() {
      _schemes = list;
      _schemeId = '';
    });
  }

  Future<void> _runBusy(Future<void> Function() action) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await action();
    } on Problem catch (e) {
      if (e.status == 409) _invalidate();
      if (mounted) setState(() => _error = e);
    } catch (e) {
      if (mounted) setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _previewNow() => _runBusy(() async {
        final l10n = AppLocalizations.of(context);
        final b = widget.svc.store.api;
        if (b == null) return;
        _invalidate();
        if (_mode == 'macro') {
          final res = await b.previewLdPlayerMacro(_macroCtrl.text);
          if (!mounted) return;
          final r0 = rows(res['rows']).isNotEmpty ? rows(res['rows']).first : null;
          setState(() {
            _macroRow = r0;
            _status = _tr(
              l10n,
              '独立宏文本仅供检查。要核对引用和转换条件，请选择完整的雷电方案。',
              'Standalone macro text is preview-only. Choose a full LDPlayer profile to check references and conditions.',
            );
          });
          return;
        }
        final fromInstall = _mode == 'installed';
        if (fromInstall ? _schemeId.isEmpty : _fileBytes == null) {
          throw _tr(l10n, '请选择源方案。', 'Select a source profile.');
        }
        final sourceHasSize = _vendor == 'ldplayer';
        final w = int.tryParse(_wCtrl.text.trim());
        final h = int.tryParse(_hCtrl.text.trim());
        if (!sourceHasSize &&
            (_rotation == null ||
                w == null ||
                h == null ||
                w < 1 ||
                w > 16384 ||
                h < 1 ||
                h > 16384)) {
          throw _tr(
            l10n,
            '填写原方案使用的画面尺寸和方向。',
            'Enter the viewport size and rotation of the source profile.',
          );
        }
        final params = <String, String>{
          'vendor': _vendor,
          'rotation': '${_rotation ?? 0}',
          if (fromInstall) ...{
            'sourceInstall': _installId,
            'sourceIndex': _instanceIdx,
            'sourceFile': _schemeId,
          },
          if (!sourceHasSize) ...{
            'width': '$w',
            'height': '$h',
          } else if (_qwerty)
            'keyboardLayout': 'us-qwerty',
        };
        final bytes = fromInstall ? null : _fileBytes;
        final res = await b.previewInstanceVendorKeymap(
          widget.index,
          vendor: _vendor,
          rotation: _rotation ?? 0,
          keyboardLayout: sourceHasSize && _qwerty ? 'us-qwerty' : null,
          width: sourceHasSize ? null : w,
          height: sourceHasSize ? null : h,
          sourceInstall: fromInstall ? _installId : null,
          sourceIndex: fromInstall ? _instanceIdx : null,
          sourceFile: fromInstall ? _schemeId : null,
          bytes: bytes,
        );
        if (!mounted) return;
        final resultRows = rows(res['rows']);
        final decs = <String>[];
        for (final row in resultRows) {
          final canRewrite = res['draftHash'] != null &&
              row['rewrite'] is Json &&
              _rewriteText(l10n, obj(row['rewrite']), widget.next) != null;
          final reason = val(row['reason']);
          final kind = row['supported'] == true
              ? 'direct'
              : canRewrite
                  ? 'rewrite'
                  : const {
                      'keyboard_layout_required',
                      'runtime_capability_required',
                      'trigger_conflict',
                    }.contains(reason)
                      ? 'pending'
                      : 'preview';
          decs.add(kind);
        }
        final report = classicConversionReport(l10n, res, decs);
        setState(() {
          _reviewedResult = res;
          _reviewedReport = report;
          _decisions = decs;
          _reviewedBytes = bytes;
          _reviewedParams = params;
          _filter = 'all';
          _searchCtrl.clear();
        });
      });

  String? _rewriteText(AppLocalizations l10n, Json action, bool next) {
    if (action['type'] == 'sequence' && rows(action['steps']).length == 3) {
      final steps = rows(action['steps']);
      if (steps[0]['type'] == 'tap' &&
          steps[1]['type'] == 'wait' &&
          steps[2]['type'] == 'tap') {
        final d0 = steps[0]['durationMs'];
        final d1 = steps[1]['durationMs'];
        final d2 = steps[2]['durationMs'];
        return _tr(
          l10n,
          '改写为连续点按（点按 $d0 毫秒，等待 $d1 毫秒，再点按 $d2 毫秒）。执行中重按会被忽略，失焦会停止。',
          'Rewrite as tap sequence (tap $d0 ms, wait $d1 ms, tap $d2 ms). Retriggers ignored while running; stops on blur.',
        );
      }
    }
    if (action['type'] == 'guestKey' &&
        action['key'] == 'ESCAPE' &&
        action['mode'] == 'pulse' &&
        next) {
      return _tr(
        l10n,
        '将短按 Esc 改为短按 Android 返回，可能退出当前页面。',
        'Rewrite Escape tap as Android Back tap; may exit the current screen.',
      );
    }
    if (action['type'] == 'guestKey' &&
        action['key'] == 'ESCAPE' &&
        action['mode'] == 'hold') {
      return next
          ? _tr(
              l10n,
              '将按住 Esc 改为按住 Android 返回。失焦或短按返回时会松开。',
              'Rewrite Escape hold as Android Back hold; releases on blur or Back tap.',
            )
          : _tr(
              l10n,
              '改写为按住客体 Esc。长按可能重复，失焦或短按客体 Esc 时会松开。',
              'Rewrite as guest Escape hold; releases on blur or guest Escape tap.',
            );
    }
    return null;
  }

  String _targetActionText(AppLocalizations l10n, Json? action) {
    if (action == null) return '';
    if (action['type'] == 'guestKey' && action['key'] == 'ESCAPE') {
      return _tr(l10n, '短按客体 Esc', 'Tap guest Esc');
    }
    final pt = _pointOf(action['point']) ?? _pointOf(action['center']);
    if (pt == null) return '';
    final x = ((pt[0] * 10000).round() / 100).toString();
    final y = ((pt[1] * 10000).round() / 100).toString();
    if (action['type'] == 'hold') {
      return _tr(l10n, '按住（$x%, $y%）', 'Hold ($x%, $y%)');
    }
    if (action['type'] == 'ldPlayerJoystick') {
      return _tr(l10n, '方向盘中心（$x%, $y%）', 'D-pad center ($x%, $y%)');
    }
    return '';
  }

  Future<void> _applyNow() => _runBusy(() async {
        final l10n = AppLocalizations.of(context);
        final b = widget.svc.store.api;
        final res = _reviewedResult;
        if (b == null || res == null) return;
        final partial = res['partial'] == true;
        if (partial && !_consent) return;

        if (_selectedRewrites.isNotEmpty) {
          final bytes = await b.createVendorDraft(
            widget.index,
            vendor: _reviewedParams['vendor'] ?? _vendor,
            rotation: int.tryParse(_reviewedParams['rotation'] ?? '0') ?? 0,
            draftHash: val(res['draftHash']),
            rewrite: _selectedRewrites.toList(),
            keyboardLayout: _reviewedParams['keyboardLayout'],
            width: int.tryParse(_reviewedParams['width'] ?? ''),
            height: int.tryParse(_reviewedParams['height'] ?? ''),
            sourceInstall: _reviewedParams['sourceInstall'],
            sourceIndex: _reviewedParams['sourceIndex'],
            sourceFile: _reviewedParams['sourceFile'],
            allowPartial: _consent,
            macros: _onlyMacros,
            bytes: _reviewedBytes,
          );
          final fname = _onlyMacros
              ? 'ldplayer-modified.modavd-macro.json'
              : 'ldplayer-modified.modavd-keymap.json';
          if (!mounted) return;
          await classicSaveJsonFile(context, widget.svc, bytes, fname);
          if (!mounted) return;
          setState(() {
            _status = _onlyMacros
                ? _tr(
                    l10n,
                    '已请求下载。保存后可在「宏」页面中从文件导入。',
                    'Saved. Import it from file on the Macros page.',
                  )
                : _tr(
                    l10n,
                    '已请求下载。保存后可在「按键映射」页面中从文件导入。',
                    'Saved. Import it from file on the Key Mapping page.',
                  );
          });
          return;
        }
        if (res['candidate'] == null) return;
        final doc = await b.importKeymap(
          widget.index,
          revision: widget.revision,
          vendor: _reviewedParams['vendor'] ?? _vendor,
          rotation: int.tryParse(_reviewedParams['rotation'] ?? '0') ?? 0,
          keyboardLayout: _reviewedParams['keyboardLayout'],
          width: int.tryParse(_reviewedParams['width'] ?? ''),
          height: int.tryParse(_reviewedParams['height'] ?? ''),
          sourceInstall: _reviewedParams['sourceInstall'],
          sourceIndex: _reviewedParams['sourceIndex'],
          sourceFile: _reviewedParams['sourceFile'],
          candidateHash: val(res['candidateHash']).isNotEmpty
              ? val(res['candidateHash'])
              : null,
          sourceHash:
              val(res['sourceHash']).isNotEmpty ? val(res['sourceHash']) : null,
          allowPartial: _consent,
          bytes: _reviewedBytes,
          contentType: 'application/octet-stream',
        );
        widget.onImport(doc);
        if (mounted) Navigator.of(context).pop();
      });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = ClassicTokensScope.of(context);
    final ldplayer = _vendor == 'ldplayer';
    final res = _reviewedResult;
    final hasCandidate = res?['candidate'] != null;
    final showPartial =
        res != null && _selectedRewrites.isEmpty && res['partial'] == true;
    final showMacroScope = widget.next && _selectedRewrites.isNotEmpty;
    final applyHidden = _mode == 'macro' ||
        (!hasCandidate &&
            _selectedRewrites.isEmpty &&
            (res != null || _vendor == 'mumu'));
    final applyDisabled =
        _busy || (!hasCandidate && _selectedRewrites.isEmpty) || (showPartial && !_consent);
    final applyLabel = _onlyMacros
        ? l10n.clUiSaveRewrittenMacros
        : _selectedRewrites.isNotEmpty
            ? l10n.clUiSaveRewrittenProfile
            : l10n.clUiImportProfile;

    final resultRows = rows(res?['rows']);
    final query = _searchCtrl.text.trim().toLowerCase();
    final visibleRows = <int>[];
    for (var idx = 0; idx < resultRows.length; idx++) {
      final row = resultRows[idx];
      final disp = idx < _decisions.length ? _decisions[idx] : 'preview';
      final matches = _filter == 'macro'
          ? (row['kind'] == 'ClassKeyboardMacros' || row['kind'] == 'Macro')
          : (_filter == 'all' || _filter == disp);
      final keys = <String>[
        if (val(row['key']).isNotEmpty) val(row['key']),
        if (val(row['secondKey']).isNotEmpty) val(row['secondKey']),
        if (row['keys'] is List)
          for (final k in row['keys'] as List) val(k),
      ];
      final matchesQuery = query.isEmpty ||
          keys.any(
            (k) => classicKeyName(l10n, k).toLowerCase().contains(query),
          );
      if (matches && matchesQuery) visibleRows.add(idx);
    }

    final counts = obj(_reviewedReport?['counts']);
    final vp = obj(res?['viewport']);
    final candidateBindings =
        rows(rows(obj(res?['candidate'])['profiles']).firstOrNull?['bindings']);

    var directIndex = 0;
    final directDetails = <int, String>{};
    for (var i = 0; i < resultRows.length; i++) {
      if (resultRows[i]['supported'] == true) {
        final action = directIndex < candidateBindings.length
            ? obj(candidateBindings[directIndex]['action'])
            : null;
        directIndex++;
        directDetails[i] = _targetActionText(l10n, action);
      }
    }

    return ClassicDialogScaffold(
      svc: widget.svc,
      title: l10n.clVendorDetail,
      maxWidth: 920,
      busy: _busy,
      beforeClose: () async => !_busy,
      leftAction: ClassicButton(
        label: _mode == 'macro'
            ? l10n.clUiCheckMacro
            : l10n.clUiPreviewConversion,
        disabled: _busy,
        onTap: () => unawaited(_previewNow()),
      ),
      okAction: applyHidden
          ? null
          : ClassicButton(
              label: applyLabel,
              variant: ClassicButtonVariant.primary,
              disabled: applyDisabled,
              busy: _busy,
              onTap: () => unawaited(_applyNow()),
            ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _tr(l10n, '厂商方案来源', 'Vendor source'),
                        style: tokens.textStyle(size: 12, color: tokens.ink3),
                      ),
                      const SizedBox(height: 5),
                      ClassicChoice<String>(
                        value: _vendor,
                        disabled: _busy,
                        groups: [
                          ClassicChoiceGroup(
                            items: [
                              ClassicChoiceItem(
                                value: 'ldplayer',
                                label: l10n.clVendorLd,
                              ),
                              ClassicChoiceItem(
                                value: 'mumu',
                                label: _tr(
                                  l10n,
                                  'MuMu（仅预览）',
                                  'MuMu (preview only)',
                                ),
                              ),
                            ],
                          ),
                        ],
                        onChanged: (v) {
                          setState(() {
                            _vendor = v;
                            _qwerty = false;
                            if (!ldplayer && _mode == 'macro') _mode = 'file';
                            _rotation = v == 'ldplayer' ? 0 : null;
                            _invalidate();
                          });
                          if (_mode == 'installed') unawaited(_loadInstalls());
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _tr(l10n, '读取方式', 'Input method'),
                        style: tokens.textStyle(size: 12, color: tokens.ink3),
                      ),
                      const SizedBox(height: 5),
                      ClassicChoice<String>(
                        value: _mode,
                        disabled: _busy,
                        groups: [
                          ClassicChoiceGroup(
                            items: [
                              ClassicChoiceItem(
                                value: 'file',
                                label: _tr(l10n, '方案文件', 'Profile file'),
                              ),
                              ClassicChoiceItem(
                                value: 'installed',
                                label: _tr(
                                  l10n,
                                  '本机模拟器',
                                  'Installed emulator',
                                ),
                              ),
                              if (widget.next && ldplayer)
                                ClassicChoiceItem(
                                  value: 'macro',
                                  label: _tr(
                                    l10n,
                                    '粘贴雷电宏（仅预览）',
                                    'Paste LDPlayer macro (preview)',
                                  ),
                                ),
                            ],
                          ),
                        ],
                        onChanged: (v) {
                          setState(() {
                            _mode = v;
                            _qwerty = false;
                            _invalidate();
                          });
                          if (v == 'installed') unawaited(_loadInstalls());
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (_mode == 'file')
              Row(
                children: [
                  ClassicButton(
                    label: l10n.clVendorFile,
                    iconName: 'file',
                    disabled: _busy,
                    onTap: () => unawaited(_pickFile()),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      _fileName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: tokens.textStyle(size: 12.5, color: tokens.ink2),
                    ),
                  ),
                ],
              ),
            if (_mode == 'installed') ...[
              Row(
                children: [
                  Expanded(
                    child: ClassicChoice<String>(
                      value: _installId.isEmpty ? null : _installId,
                      placeholder: _tr(l10n, '选择安装', 'Select install'),
                      disabled: _busy || _installs.isEmpty,
                      groups: [
                        ClassicChoiceGroup(
                          items: [
                            for (final x in _installs)
                              ClassicChoiceItem(
                                value: val(x['id']),
                                label: val(x['name'], val(x['path'], val(x['id']))),
                              ),
                          ],
                        ),
                      ],
                      onChanged: (v) {
                        setState(() {
                          _installId = v;
                          _qwerty = false;
                          _invalidate();
                        });
                        unawaited(_loadInstances());
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ClassicChoice<String>(
                      value: _instanceIdx.isEmpty ? null : _instanceIdx,
                      placeholder: _tr(l10n, '选择实例', 'Select instance'),
                      disabled: _busy || _instances.isEmpty,
                      groups: [
                        ClassicChoiceGroup(
                          items: [
                            for (final x in _instances)
                              ClassicChoiceItem(
                                value: '${x['index']}',
                                label: val(x['name']).isNotEmpty
                                    ? '${x['index']} · ${x['name']}'
                                    : '${x['index']}',
                              ),
                          ],
                        ),
                      ],
                      onChanged: (v) {
                        setState(() {
                          _instanceIdx = v;
                          _qwerty = false;
                          _invalidate();
                        });
                        unawaited(_loadSchemes());
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ClassicChoice<String>(
                      value: _schemeId.isEmpty ? null : _schemeId,
                      placeholder: _tr(l10n, '选择方案', 'Select profile'),
                      disabled: _busy || _schemes.isEmpty,
                      groups: [
                        ClassicChoiceGroup(
                          items: [
                            for (final x in _schemes)
                              ClassicChoiceItem(
                                value: val(x['id']),
                                label: val(x['name'], val(x['id'])),
                              ),
                          ],
                        ),
                      ],
                      onChanged: (v) {
                        setState(() {
                          _schemeId = v;
                          _qwerty = false;
                          _invalidate();
                        });
                      },
                    ),
                  ),
                ],
              ),
            ],
            if (_mode == 'macro' && widget.next) ...[
              ClassicTextBox(
                controller: _macroCtrl,
                mono: true,
                maxLines: 6,
                height: null,
                disabled: _busy,
                placeholder: _tr(
                  l10n,
                  '粘贴雷电宏文本，保留原始行号',
                  'Paste LDPlayer macro text keeping original line numbers',
                ),
                onChanged: (_) => setState(_invalidate),
              ),
            ],
            if (!ldplayer) ...[
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: ClassicTextBox(
                      controller: _wCtrl,
                      tabular: true,
                      disabled: _busy,
                      placeholder: l10n.clKeymapWidth,
                      keyboardType: TextInputType.number,
                      onChanged: (_) => setState(_invalidate),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ClassicTextBox(
                      controller: _hCtrl,
                      tabular: true,
                      disabled: _busy,
                      placeholder: l10n.clKeymapHeight,
                      keyboardType: TextInputType.number,
                      onChanged: (_) => setState(_invalidate),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ClassicChoice<int>(
                      value: _rotation,
                      placeholder: _tr(l10n, '选择方向', 'Rotation'),
                      disabled: _busy,
                      groups: const [
                        ClassicChoiceGroup(
                          items: [
                            ClassicChoiceItem(value: 0, label: '0°'),
                            ClassicChoiceItem(value: 90, label: '90°'),
                            ClassicChoiceItem(value: 180, label: '180°'),
                            ClassicChoiceItem(value: 270, label: '270°'),
                          ],
                        ),
                      ],
                      onChanged: (v) => setState(() {
                        _rotation = v;
                        _invalidate();
                      }),
                    ),
                  ),
                ],
              ),
            ],
            if (_mode != 'macro' && ldplayer) ...[
              const SizedBox(height: 10),
              ClassicPickRow(
                name: _tr(
                  l10n,
                  '源和目标的字母、数字使用美式 QWERTY 键位',
                  'Both source and target use US QWERTY for letters and digits',
                ),
                selected: _qwerty,
                disabled: _busy,
                minHeight: 34,
                onTap: () => setState(() {
                  _qwerty = !_qwerty;
                  _invalidate();
                }),
              ),
            ],
            if (_macroRow != null) ...[
              const SizedBox(height: 10),
              if (_macroRow!['macroBasis'] is Json)
                Text(
                  _tr(
                    l10n,
                    '宏基准 ${obj(_macroRow!['macroBasis'])['width']} × ${obj(_macroRow!['macroBasis'])['height']}',
                    'Macro basis ${obj(_macroRow!['macroBasis'])['width']} × ${obj(_macroRow!['macroBasis'])['height']}',
                  ),
                  style: tokens.textStyle(size: 12.5, color: tokens.ink2),
                ),
              for (final d in rows(_macroRow!['diagnostics']))
                if (classicMacroDiagnostic(l10n, val(d['code'])).isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: ClassicLinkText(
                      text: _tr(
                        l10n,
                        '宏第 ${d['line']} 行 · ${classicMacroDiagnostic(l10n, val(d['code']))}',
                        'Macro line ${d['line']} · ${classicMacroDiagnostic(l10n, val(d['code']))}',
                      ),
                      onTap: () {
                        final line = (d['line'] as num?)?.toInt() ?? 1;
                        final lines = _macroCtrl.text.split('\n');
                        if (line >= 1 && line <= lines.length) {
                          var start = 0;
                          for (var k = 0; k < line - 1; k++) {
                            start += lines[k].length + 1;
                          }
                          _macroCtrl.selection = TextSelection(
                            baseOffset: start,
                            extentOffset: start + lines[line - 1].length,
                          );
                        }
                      },
                    ),
                  ),
              if (rows(_macroRow!['macroTimeline']).isNotEmpty)
                _MacroTimelineDetails(
                  l10n: l10n,
                  steps: rows(_macroRow!['macroTimeline']),
                  initiallyOpen: true,
                ),
            ],
            if (res != null) ...[
              const SizedBox(height: 10),
              Text(
                [
                  if (vp.isNotEmpty)
                    _tr(
                      l10n,
                      '源画面 ${vp['width']} × ${vp['height']}，旋转 ${vp['rotation']}°',
                      'Source ${vp['width']} × ${vp['height']}, rotation ${vp['rotation']}°',
                    ),
                  _tr(
                    l10n,
                    '可转换 ${counts['direct']} 项，待处理 ${counts['pending']} 项，可改写 ${counts['rewrite']} 项，仅预览 ${counts['preview']} 项',
                    '${counts['direct']} convertible, ${counts['pending']} pending, ${counts['rewrite']} rewritable, ${counts['preview']} preview-only',
                  ),
                ].join(' · '),
                style: tokens.textStyle(size: 12.5, color: tokens.ink2),
              ),
              if (widget.next) ...[
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    if (resultRows.length > 1)
                      SizedBox(
                        width: 140,
                        child: ClassicChoice<String>(
                          value: _filter,
                          groups: [
                            ClassicChoiceGroup(
                              items: [
                                ClassicChoiceItem(
                                  value: 'all',
                                  label: _tr(l10n, '全部操作', 'All actions'),
                                ),
                                ClassicChoiceItem(
                                  value: 'macro',
                                  label: _tr(l10n, '只看宏', 'Macros only'),
                                ),
                                ClassicChoiceItem(
                                  value: 'pending',
                                  label: _tr(l10n, '待处理', 'Pending'),
                                ),
                                ClassicChoiceItem(
                                  value: 'rewrite',
                                  label: _tr(l10n, '可改写', 'Rewritable'),
                                ),
                                ClassicChoiceItem(
                                  value: 'preview',
                                  label: _tr(l10n, '仅预览', 'Preview only'),
                                ),
                              ],
                            ),
                          ],
                          onChanged: (v) => setState(() => _filter = v),
                        ),
                      ),
                    if (resultRows.length > 1)
                      SizedBox(
                        width: 150,
                        child: ClassicTextBox(
                          controller: _searchCtrl,
                          placeholder: _tr(l10n, '搜索按键', 'Search keys'),
                          onChanged: (_) => setState(() {}),
                        ),
                      ),
                    if (candidateBindings.isNotEmpty)
                      ClassicButton(
                        label: l10n.clUiInspectPositions,
                        small: true,
                        onTap: () => unawaited(
                          showClassicInspectBindingsDialog(
                            context,
                            widget.svc,
                            rows(obj(res['candidate'])['profiles']).first,
                          ),
                        ),
                      ),
                    ClassicButton(
                      label: l10n.clUiExportReport,
                      small: true,
                      onTap: () {
                        if (_reviewedReport == null) return;
                        final encoded = utf8.encode(
                          '${const JsonEncoder.withIndent('  ').convert(_reviewedReport)}\n',
                        );
                        unawaited(
                          classicSaveJsonFile(
                            context,
                            widget.svc,
                            Uint8List.fromList(encoded),
                            'keymap-report.json',
                          ),
                        );
                      },
                    ),
                    if (_searchCtrl.text.trim().isNotEmpty || _filter != 'all')
                      Text(
                        _tr(
                          l10n,
                          '显示 ${visibleRows.length} 项，导入范围不变',
                          'Showing ${visibleRows.length}; import scope unchanged',
                        ),
                        style: tokens.textStyle(size: 12, color: tokens.ink3),
                      ),
                  ],
                ),
              ],
              const SizedBox(height: 8),
              Container(
                constraints: const BoxConstraints(maxHeight: 280),
                decoration: BoxDecoration(
                  border: Border.all(color: tokens.line),
                  borderRadius: BorderRadius.circular(ClassicTokens.rCtl),
                ),
                child: ListView.separated(
                  controller: _reportScroll,
                  shrinkWrap: true,
                  itemCount: visibleRows.length,
                  separatorBuilder: (_, _) =>
                      Container(height: 1, color: tokens.line),
                  itemBuilder: (_, pos) {
                    final idx = visibleRows[pos];
                    final row = resultRows[idx];
                    final rowNum = (row['row'] as num?)?.toInt() ?? (idx + 1);
                    final disp =
                        idx < _decisions.length ? _decisions[idx] : 'preview';
                    final dispText = switch (disp) {
                      'direct' => _tr(l10n, '可转换', 'Convertible'),
                      'pending' => _tr(l10n, '待处理', 'Pending'),
                      'rewrite' => _tr(l10n, '可改写', 'Rewritable'),
                      _ => _tr(l10n, '仅预览', 'Preview'),
                    };
                    final keys = <String>{
                      if (val(row['key']).isNotEmpty) val(row['key']),
                      if (val(row['secondKey']).isNotEmpty)
                        val(row['secondKey']),
                      if (row['keys'] is List)
                        for (final k in row['keys'] as List) val(k),
                    }.map((k) => classicKeyName(l10n, k)).join(', ');
                    final kindLabel =
                        classicControlName(l10n, val(row['kind']));
                    final rewriteAction = res['draftHash'] != null &&
                            row['rewrite'] is Json
                        ? obj(row['rewrite'])
                        : null;
                    final rewriteMsg = rewriteAction != null
                        ? _rewriteText(l10n, rewriteAction, widget.next)
                        : null;
                    final detail = row['supported'] == true
                        ? (directDetails[idx] ?? '')
                        : classicRowDecision(l10n, row, widget.next);
                    final pt = row['sourcePoint'];
                    final hasPt = pt is List &&
                        pt.length == 2 &&
                        pt[0] is int &&
                        pt[1] is int &&
                        (pt[0] as int) >= 0 &&
                        (pt[1] as int) >= 0;

                    return Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                '#$rowNum',
                                style: tokens.textStyle(
                                  size: 12,
                                  color: tokens.ink3,
                                  tabular: true,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  [kindLabel, if (keys.isNotEmpty) keys]
                                      .join(' · '),
                                  style: tokens.textStyle(
                                    size: 13,
                                    weight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              Text(
                                dispText,
                                style: tokens.textStyle(
                                  size: 12,
                                  color: disp == 'direct'
                                      ? tokens.ok
                                      : disp == 'rewrite'
                                          ? tokens.coralInk
                                          : tokens.ink2,
                                ),
                              ),
                            ],
                          ),
                          if (rows(row['features']).isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(top: 2),
                              child: Text(
                                [
                                  for (final f
                                      in (row['features'] as List).map(val))
                                    if (f != 'key_reference' ||
                                        rows(row['references']).isEmpty)
                                      _featureName(l10n, f),
                                ]
                                    .where((s) => s.isNotEmpty && s != kindLabel)
                                    .toSet()
                                    .join('、'),
                                style: tokens.textStyle(
                                  size: 12,
                                  color: tokens.ink3,
                                ),
                              ),
                            ),
                          if (detail.isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(top: 2),
                              child: Text(
                                detail,
                                style: tokens.textStyle(
                                  size: 12,
                                  color: tokens.ink2,
                                ),
                              ),
                            ),
                          if (hasPt)
                            Padding(
                              padding: const EdgeInsets.only(top: 2),
                              child: Text(
                                _tr(
                                  l10n,
                                  '源画面落点（${pt[0]}, ${pt[1]}）',
                                  'Source point (${pt[0]}, ${pt[1]})',
                                ),
                                style: tokens.textStyle(
                                  size: 12,
                                  color: tokens.ink3,
                                  tabular: true,
                                ),
                              ),
                            ),
                          if (rows(row['macroTimeline']).isNotEmpty)
                            _MacroTimelineDetails(
                              l10n: l10n,
                              steps: rows(row['macroTimeline']),
                            ),
                          for (final d in rows(row['diagnostics']))
                            if (classicMacroDiagnostic(l10n, val(d['code']))
                                .isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(top: 2),
                                child: Text(
                                  _tr(
                                    l10n,
                                    '宏第 ${d['line']} 行 · ${classicMacroDiagnostic(l10n, val(d['code']))}',
                                    'Macro line ${d['line']} · ${classicMacroDiagnostic(l10n, val(d['code']))}',
                                  ),
                                  style: tokens.textStyle(
                                    size: 12,
                                    color: tokens.warn,
                                  ),
                                ),
                              ),
                          if (rewriteMsg != null)
                            Padding(
                              padding: const EdgeInsets.only(top: 4),
                              child: ClassicPickRow(
                                name: rewriteMsg,
                                selected: _selectedRewrites.contains(rowNum),
                                minHeight: 32,
                                onTap: () => setState(() {
                                  if (_selectedRewrites.contains(rowNum)) {
                                    _selectedRewrites.remove(rowNum);
                                  } else {
                                    _selectedRewrites.add(rowNum);
                                  }
                                  if (_selectedRewrites.isEmpty) {
                                    _onlyMacros = false;
                                  }
                                }),
                              ),
                            ),
                        ],
                      ),
                    );
                  },
                ),
              ),
              if (showPartial) ...[
                const SizedBox(height: 8),
                ClassicPickRow(
                  name: _tr(
                    l10n,
                    '仅导入可转换的 ${counts['direct']} 项，跳过其余项',
                    'Import only ${counts['direct']} convertible items and skip the rest',
                  ),
                  selected: _consent,
                  minHeight: 34,
                  onTap: () => setState(() => _consent = !_consent),
                ),
              ],
              if (showMacroScope) ...[
                const SizedBox(height: 6),
                ClassicPickRow(
                  name: _tr(
                    l10n,
                    '仅另存选中的连续点按宏，不带按键绑定',
                    'Save only selected tap-sequence macros without key bindings',
                  ),
                  selected: _onlyMacros,
                  minHeight: 34,
                  onTap: () => setState(() => _onlyMacros = !_onlyMacros),
                ),
              ],
            ],
            if (_status.isNotEmpty) ...[
              const SizedBox(height: 8),
              ClassicTip(_status),
            ],
            ClassicFormError(error: _error),
          ],
        ),
      ),
    );
  }
}

class _MacroTimelineDetails extends StatelessWidget {
  const _MacroTimelineDetails({
    required this.l10n,
    required this.steps,
    this.initiallyOpen = false,
  });

  final AppLocalizations l10n;
  final List<Json> steps;
  final bool initiallyOpen;

  @override
  Widget build(BuildContext context) {
    final tokens = ClassicTokensScope.of(context);
    var phase = '';
    return ClassicFoldRow(
      title: _tr(l10n, '宏步骤与累计等待', 'Macro steps & elapsed wait'),
      initiallyOpen: initiallyOpen,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final step in steps) ...[
            if (val(step['phase']) != phase) ...[
              () {
                phase = val(step['phase']);
                return Padding(
                  padding: const EdgeInsets.only(top: 4, bottom: 2),
                  child: Text(
                    phase == 'up'
                        ? _tr(l10n, '松开阶段', 'Release phase')
                        : _tr(l10n, '按下阶段', 'Press phase'),
                    style: tokens.textStyle(
                      size: 12,
                      weight: FontWeight.w600,
                    ),
                  ),
                );
              }(),
            ],
            Text(
              _formatStep(step),
              style: tokens.textStyle(
                size: 12,
                color: tokens.ink2,
                tabular: true,
              ),
            ),
          ],
        ],
      ),
    );
  }

  String _formatStep(Json step) {
    var action = val(step['op']);
    if (val(step['key']).isNotEmpty) {
      final k = classicKeyName(l10n, val(step['key']));
      final tr = step['targetRow'];
      action += tr is int && tr > 0 ? ' $k (#$tr)' : ' $k';
    }
    if (step['op'] == 'press-N') action = 'press-${step['slot']}';
    if (step['op'] == 'wait') {
      action = _tr(l10n, '等待 ${step['waitMs']} 毫秒', 'Wait ${step['waitMs']} ms');
    }
    if (step['from'] is List) {
      action += ' (${(step['from'] as List).join(', ')})';
      if (step['to'] is List) {
        action += ' → (${(step['to'] as List).join(', ')})';
      }
    }
    if (step['touchTimeMs'] is num && (step['touchTimeMs'] as num) > 0) {
      action = _tr(
        l10n,
        '$action，时间参数 ${step['touchTimeMs']} 毫秒',
        '$action, touch time ${step['touchTimeMs']} ms',
      );
    }
    return _tr(
      l10n,
      '第 ${step['line']} 行 · ${step['offsetMs']} 毫秒 · $action',
      'Line ${step['line']} · ${step['offsetMs']} ms · $action',
    );
  }
}

// =============================================================================
// Macro selection, backup picker, step/timeline/commands editor (`keymap-macro-*.js`)
// =============================================================================

bool classicMacroCompatible(Json a, Json b) =>
    a['width'] == b['width'] &&
    a['height'] == b['height'] &&
    a['rotation'] == b['rotation'];

Json classicNewMacroStep([String op = 'tap']) {
  if (op == 'BACK' || op == 'HOME') return {'op': 'systemKey', 'key': op};
  final step = <String, dynamic>{'op': op};
  if (op != 'wait' && op != 'releaseMacroTouches') step['slot'] = 0;
  if (const {'tap', 'hold', 'touchDown', 'touchMove'}.contains(op)) {
    step['point'] = [0.5, 0.5];
  }
  if (op == 'swipe') {
    step['from'] = [0.25, 0.5];
    step['to'] = [0.75, 0.5];
  }
  if (const {'tap', 'hold', 'swipe', 'wait'}.contains(op)) {
    step['durationMs'] = op == 'tap' ? 40 : 100;
  }
  return step;
}

Json classicSequenceMacro(AppLocalizations l10n, Json profile, Json binding) {
  final triggerLabel = classicKeyLabel(l10n, obj(binding['trigger']));
  final pname = val(profile['name']);
  final runes = pname.runes.toList();
  final maxLen = math.max(0, 125 - triggerLabel.length);
  final prefix = String.fromCharCodes(runes.take(maxLen));
  return {
    'name': '$prefix · $triggerLabel',
    'viewport': _cloneJson(obj(profile['viewport'])),
    'mode': 'once',
    'reentry': 'ignore',
    'onPress': [
      for (final s in rows(obj(binding['action'])['steps']))
        if (s['type'] == 'wait')
          {'op': 'wait', 'durationMs': s['durationMs']}
        else
          {
            'op': 'tap',
            'slot': 0,
            'point': List<dynamic>.from(s['point'] as List),
            'durationMs': s['durationMs'],
          },
    ],
  };
}

Future<List<Json>> showClassicChooseMacrosDialog({
  required BuildContext context,
  required ClassicPaneServices svc,
  required List<Json> macros,
  required List<Json> profiles,
  required int capacity,
}) async {
  final l10n = AppLocalizations.of(context);
  final tokens = ClassicTokensScope.of(context);
  final groups = <({String name, Json? profile, List<Json> items})>[];
  if (macros.isNotEmpty) {
    groups.add((
      name: _tr(l10n, '原生宏', 'Native macros'),
      profile: null,
      items: macros,
    ));
  }
  for (final p in profiles) {
    final seqs = [
      for (final b in rows(p['bindings']))
        if (obj(b['action'])['type'] == 'sequence') b,
    ];
    if (seqs.isNotEmpty) {
      groups.add((name: val(p['name']), profile: p, items: seqs));
    }
  }
  if (groups.isEmpty) {
    throw _tr(
      l10n,
      '文件中没有可提取的宏。',
      'No extractable macros found in file.',
    );
  }
  if (macros.length == 1 && groups.length == 1) return macros;

  final res = await showClassicDialog<List<Json>>(
    context: context,
    tokens: tokens,
    builder: (_) => _ChooseMacrosDialog(
      svc: svc,
      groups: groups,
      capacity: capacity,
    ),
  );
  return res ?? const [];
}

class _ChooseMacrosDialog extends StatefulWidget {
  const _ChooseMacrosDialog({
    required this.svc,
    required this.groups,
    required this.capacity,
  });

  final ClassicPaneServices svc;
  final List<({String name, Json? profile, List<Json> items})> groups;
  final int capacity;

  @override
  State<_ChooseMacrosDialog> createState() => _ChooseMacrosDialogState();
}

class _ChooseMacrosDialogState extends State<_ChooseMacrosDialog> {
  int _groupIdx = 0;
  final Map<Object, Json> _selected = {};

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = ClassicTokensScope.of(context);
    final g = widget.groups[_groupIdx];

    return ClassicDialogScaffold(
      svc: widget.svc,
      title: _tr(l10n, '提取为独立宏', 'Extract as standalone macros'),
      maxWidth: 500,
      okAction: ClassicButton(
        label: _tr(
          l10n,
          '提取所选宏（${_selected.length}）',
          'Extract selected (${_selected.length})',
        ),
        variant: ClassicButtonVariant.primary,
        disabled: _selected.isEmpty,
        onTap: () => Navigator.of(context).pop(_selected.values.toList()),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          ClassicChoice<int>(
            value: _groupIdx,
            groups: [
              ClassicChoiceGroup(
                items: [
                  for (var i = 0; i < widget.groups.length; i++)
                    ClassicChoiceItem(
                      value: i,
                      label: widget.groups[i].profile != null
                          ? '${_tr(l10n, '连续点按', 'Sequence')} · ${widget.groups[i].name}'
                          : widget.groups[i].name,
                    ),
                ],
              ),
            ],
            onChanged: (v) => setState(() => _groupIdx = v),
          ),
          const SizedBox(height: 10),
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 280),
            child: SingleChildScrollView(
              child: Column(
                children: [
                  for (final item in g.items)
                    () {
                      final m = g.profile != null
                          ? classicSequenceMacro(l10n, g.profile!, item)
                          : item;
                      final picked = _selected.containsKey(item);
                      final disabled =
                          !picked && _selected.length >= widget.capacity;
                      return ClassicPickRow(
                        name: val(m['name']),
                        note: classicMacroSummary(l10n, m),
                        selected: picked,
                        disabled: disabled,
                        showDivider: true,
                        onTap: () => setState(() {
                          if (picked) {
                            _selected.remove(item);
                          } else {
                            _selected[item] = m;
                          }
                        }),
                      );
                    }(),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            _tr(
              l10n,
              '只复制动作，原按键绑定保持不变。还可添加 ${widget.capacity} 个宏。',
              'Only copies actions; existing key bindings stay unchanged. ${widget.capacity} slots left.',
            ),
            style: tokens.textStyle(size: 12, color: tokens.ink3),
          ),
        ],
      ),
    );
  }
}

Future<int?> _chooseMacroBackupDialog(
  BuildContext context,
  ClassicPaneServices svc,
  List<int> revisions,
) async {
  final l10n = AppLocalizations.of(context);
  if (revisions.isEmpty) {
    throw _tr(l10n, '没有回退前的 v2 备份。', 'No pre-revert v2 backup found.');
  }
  if (revisions.length == 1) return revisions.first;
  final tokens = ClassicTokensScope.of(context);
  var picked = revisions.first;
  return showClassicDialog<int>(
    context: context,
    tokens: tokens,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setS) => ClassicDialogScaffold(
        svc: svc,
        title: _tr(l10n, '从备份取回宏', 'Recover macros from backup'),
        maxWidth: 400,
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            ClassicTip(_tr(l10n, '回退前的 v2 备份', 'Pre-revert v2 backup')),
            const SizedBox(height: 8),
            ClassicChoice<int>(
              value: picked,
              groups: [
                ClassicChoiceGroup(
                  items: [
                    for (final r in revisions)
                      ClassicChoiceItem(
                        value: r,
                        label: _tr(l10n, '版本 $r', 'Revision $r'),
                      ),
                  ],
                ),
              ],
              onChanged: (v) => setS(() => picked = v),
            ),
          ],
        ),
        okAction: ClassicButton(
          label: _tr(l10n, '打开备份', 'Open backup'),
          variant: ClassicButtonVariant.primary,
          onTap: () => Navigator.of(ctx).pop(picked),
        ),
      ),
    ),
  );
}

// ---- Command text editor (`keymap-macro-commands.js`)

const Map<String, List<String>> _commandFormats = {
  'tap': ['slot', 'point', 'durationMs'],
  'hold': ['slot', 'point', 'durationMs'],
  'swipe': ['slot', 'from', 'to', 'durationMs'],
  'wait': ['durationMs'],
  'touchDown': ['slot', 'point'],
  'touchMove': ['slot', 'point'],
  'touchUp': ['slot'],
  'systemKey': ['key'],
  'releaseMacroTouches': [],
};

String classicCommandsFor(List<Json> steps) => [
      for (final s in steps)
        [
          val(s['op']),
          for (final k in _commandFormats[val(s['op'])] ?? const <String>[])
            if (s[k] is List)
              ...(s[k] as List).map((e) => e.toString())
            else
              s[k].toString(),
        ].join(' '),
    ].join('\n');

({List<Json> steps, List<int> lines}) classicParseCommands(
  AppLocalizations l10n,
  String text,
) {
  Never fail(int line, String reason) =>
      throw (line: line, message: _tr(l10n, '第 $line 行 · $reason', 'Line $line · $reason'));

  if (text.length > 65536) {
    fail(1, _tr(l10n, '宏指令文本不能超过 65536 个字符', 'Macro text cannot exceed 65536 characters'));
  }
  final steps = <Json>[];
  final lines = <int>[];
  final rawLines = text.split('\n');
  final numRe = RegExp(r'^(?:\d+\.?\d*|\.\d+)(?:e[+-]?\d+)?$', caseSensitive: false);

  for (var i = 0; i < rawLines.length; i++) {
    final trimmed = rawLines[i].trim();
    if (trimmed.isEmpty) continue;
    final parts = trimmed.split(RegExp(r'\s+'));
    final op = parts.first;
    final args = parts.sublist(1);
    final fields = _commandFormats[op];
    if (fields == null) {
      fail(i + 1, _tr(l10n, '指令未获支持', 'Unsupported instruction'));
    }
    if (steps.length == 256) {
      fail(i + 1, _tr(l10n, '一个宏最多包含 256 条指令', 'A macro can have at most 256 instructions'));
    }
    var argIdx = 0;
    double readNum(double min, double max, bool integer) {
      if (argIdx >= args.length) {
        fail(i + 1, _tr(l10n, '指令参数无效', 'Invalid arguments'));
      }
      final raw = args[argIdx++];
      final n = double.tryParse(raw);
      if (!numRe.hasMatch(raw) ||
          n == null ||
          n.isNaN ||
          n < min ||
          n > max ||
          (integer && n != n.roundToDouble())) {
        fail(i + 1, _tr(l10n, '指令参数无效', 'Invalid arguments'));
      }
      return n;
    }

    final step = <String, dynamic>{'op': op};
    for (final f in fields) {
      if (f == 'key') {
        if (argIdx >= args.length || !const {'BACK', 'HOME'}.contains(args[argIdx])) {
          fail(i + 1, l10n.clMacroBadKey);
        }
        step['key'] = args[argIdx++];
      } else if (f == 'slot') {
        step['slot'] = readNum(0, 7, true).toInt();
      } else if (f == 'durationMs') {
        step['durationMs'] = readNum(1, 10000, true).toInt();
      } else {
        step[f] = [readNum(0, 1, false), readNum(0, 1, false)];
      }
    }
    if (argIdx < args.length) {
      fail(i + 1, _tr(l10n, '指令参数无效', 'Invalid arguments'));
    }
    steps.add(step);
    lines.add(i + 1);
  }
  if (steps.isEmpty) {
    fail(1, _tr(l10n, '至少保留一条宏指令。', 'Keep at least one macro instruction.'));
  }
  return (steps: steps, lines: lines);
}

Future<void> showClassicEditMacroCommandsDialog({
  required BuildContext context,
  required ClassicPaneServices svc,
  required Json macro,
  required String phase,
  required void Function(List<Json> steps) onApply,
}) async {
  final tokens = ClassicTokensScope.of(context);
  await showClassicDialog<void>(
    context: context,
    tokens: tokens,
    builder: (_) => _EditMacroCommandsDialog(
      svc: svc,
      macro: macro,
      phase: phase,
      onApply: onApply,
    ),
  );
}

class _EditMacroCommandsDialog extends StatefulWidget {
  const _EditMacroCommandsDialog({
    required this.svc,
    required this.macro,
    required this.phase,
    required this.onApply,
  });

  final ClassicPaneServices svc;
  final Json macro;
  final String phase;
  final void Function(List<Json> steps) onApply;

  @override
  State<_EditMacroCommandsDialog> createState() =>
      _EditMacroCommandsDialogState();
}

class _EditMacroCommandsDialogState extends State<_EditMacroCommandsDialog> {
  late final String _initial = classicCommandsFor(rows(widget.macro[widget.phase]));
  late final TextEditingController _ctrl = TextEditingController(text: _initial);
  final FocusNode _focus = FocusNode();
  bool _busy = false;
  bool _applied = false;
  Object? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focus.requestFocus();
    });
  }

  @override
  void dispose() {
    _ctrl.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _apply() async {
    if (_busy) return;
    final l10n = AppLocalizations.of(context);
    final b = widget.svc.store.api;
    if (b == null) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    List<int>? lineMap;
    try {
      final parsed = classicParseCommands(l10n, _ctrl.text);
      lineMap = parsed.lines;
      final payload = utf8.encode(
        jsonEncode({
          'format': 'modavd-macro',
          'schemaVersion': 2,
          'macros': [
            {...widget.macro, widget.phase: parsed.steps},
          ],
        }),
      );
      final res = obj(await b.previewNativeKeymap(Uint8List.fromList(payload)));
      final outMacro = rows(res['macros']).first;
      widget.onApply(rows(outMacro[widget.phase]));
      _applied = true;
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      int? errLine;
      Object displayErr = e;
      if (e is ({int line, String message})) {
        errLine = e.line;
        displayErr = e.message;
      } else if (e is Problem) {
        final field = val(e.details['field']);
        final m = RegExp(r'\.(onPress|onRelease)\[(\d+)\]').firstMatch(field);
        if (m != null && m.group(1) == widget.phase && lineMap != null) {
          final idx = int.tryParse(m.group(2)!);
          if (idx != null && idx >= 0 && idx < lineMap.length) {
            errLine = lineMap[idx];
          }
        }
      }
      if (errLine != null) {
        final lines = _ctrl.text.split('\n');
        if (errLine >= 1 && errLine <= lines.length) {
          var start = 0;
          for (var i = 0; i < errLine - 1; i++) {
            start += lines[i].length + 1;
          }
          _ctrl.selection = TextSelection(
            baseOffset: start,
            extentOffset: start + lines[errLine - 1].length,
          );
          _focus.requestFocus();
        }
      }
      if (mounted) setState(() => _error = displayErr);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = ClassicTokensScope.of(context);
    final hasRelease = widget.macro['onRelease'] != null;
    final formatHelp = [
      for (final e in _commandFormats.entries)
        [
          e.key,
          for (final k in e.value)
            switch (k) {
              'point' => 'x y',
              'from' => 'x1 y1',
              'to' => 'x2 y2',
              'durationMs' => 'ms',
              _ => k,
            },
        ].join(' '),
    ].join('\n');

    return ClassicDialogScaffold(
      svc: widget.svc,
      title: _tr(l10n, '编辑指令', 'Edit commands'),
      subtitle: hasRelease
          ? (widget.phase == 'onPress'
              ? _tr(l10n, '按下阶段', 'Press phase')
              : _tr(l10n, '松开阶段', 'Release phase'))
          : '',
      maxWidth: 560,
      busy: _busy,
      beforeClose: () async {
        if (_busy) return false;
        if (_applied || _ctrl.text == _initial) return true;
        return showClassicConfirmDialog(
          context: context,
          svc: widget.svc,
          message: _tr(
            l10n,
            '放弃未应用的指令修改？',
            'Discard unapplied command edits?',
          ),
          confirmLabel: _tr(l10n, '放弃修改', 'Discard changes'),
        );
      },
      okAction: ClassicButton(
        label: _tr(l10n, '应用到步骤', 'Apply to steps'),
        variant: ClassicButtonVariant.primary,
        busy: _busy,
        onTap: () => unawaited(_apply()),
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ClassicTextBox(
              controller: _ctrl,
              focusNode: _focus,
              mono: true,
              maxLines: 11,
              height: null,
              readOnly: _busy,
              onChanged: (_) {
                if (_error != null) setState(() => _error = null);
              },
            ),
            ClassicFormError(error: _error),
            const SizedBox(height: 8),
            ClassicFoldRow(
              title: _tr(l10n, '指令格式', 'Command format'),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _tr(
                      l10n,
                      '每行一条指令，指位为 0 到 7，坐标为 0 到 1，时长单位为毫秒。',
                      'One command per line. Slot 0–7, coordinates 0–1, duration in ms.',
                    ),
                    style: tokens.textStyle(size: 12, color: tokens.ink2),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    formatHelp,
                    style: tokens.textStyle(
                      size: 12,
                      mono: true,
                      color: tokens.ink2,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---- Macro step visualization (`keymap-macro-steps.js`)

Map<int, List<double>> classicContactsAt(List<Json> steps, num time) {
  final fingers = <int, List<double>>{};
  var start = 0.0;
  for (final s in steps) {
    if (time < start) break;
    final dur = ((s['durationMs'] as num?) ?? 0).toDouble();
    final end = start + dur;
    final slot = (s['slot'] as num?)?.toInt() ?? 0;
    switch (val(s['op'])) {
      case 'touchDown' || 'touchMove':
        final pt = _pointOf(s['point']);
        if (pt != null) fingers[slot] = pt;
      case 'touchUp':
        fingers.remove(slot);
      case 'releaseMacroTouches':
        fingers.clear();
      case 'tap' || 'hold':
        if (time < end) {
          final pt = _pointOf(s['point']);
          if (pt != null) fingers[slot] = pt;
        }
      case 'swipe':
        if (time < end && dur > 0) {
          final f = _pointOf(s['from']);
          final t = _pointOf(s['to']);
          if (f != null && t != null) {
            final k = (time - start) / dur;
            fingers[slot] = [
              f[0] + (t[0] - f[0]) * k,
              f[1] + (t[1] - f[1]) * k,
            ];
          }
        }
    }
    start = end;
  }
  return fingers;
}

List<(int slot, List<(int start, int? end)> spans)> classicContactSpans(
  List<Json> steps, {
  bool allowHeld = false,
}) {
  final spans = <int, List<(int, int?)>>{};
  final held = <int, int>{};
  var ms = 0;

  void add(int slot, int start, int? end) {
    if (slot < 0 || slot > 7 || (end != null && end <= start)) return;
    spans.putIfAbsent(slot, () => []).add((start, end));
  }

  void release(int slot) {
    final s = held.remove(slot);
    if (s != null) add(slot, s, ms);
  }

  for (final s in steps) {
    final duration = ((s['durationMs'] as num?) ?? 0).toInt();
    final op = val(s['op']);
    final slot = (s['slot'] as num?)?.toInt() ?? -1;
    if (op == 'touchDown') {
      if (slot >= 0) held[slot] = ms;
    } else if (op == 'touchUp') {
      if (slot >= 0) release(slot);
    } else if (op == 'releaseMacroTouches') {
      for (final k in held.keys.toList()) {
        release(k);
      }
    } else if (op != 'wait' && duration > 0) {
      if (slot >= 0) add(slot, ms, ms + duration);
    }
    ms += duration;
  }
  held.forEach((slot, start) {
    add(slot, start, allowHeld ? null : ms);
  });
  final out = spans.entries.map((e) => (e.key, e.value)).toList()
    ..sort((a, b) => a.$1.compareTo(b.$1));
  return out;
}

// ---- Full macro library dialog (`keymap-macros.js`)

Future<void> showClassicMacroLibraryDialog({
  required BuildContext context,
  required ClassicPaneServices svc,
  required int index,
  String? startMacroId,
  required Json saved,
  required Json viewport,
  required bool writable,
  required bool releaseWritable,
  required Future<bool> Function(Json doc) onSave,
}) async {
  final tokens = ClassicTokensScope.of(context);
  await showClassicDialog<void>(
    context: context,
    tokens: tokens,
    builder: (_) => _MacroLibraryDialog(
      svc: svc,
      index: index,
      startMacroId: startMacroId,
      saved: saved,
      viewport: viewport,
      writable: writable,
      releaseWritable: releaseWritable,
      onSave: onSave,
    ),
  );
}

class _MacroLibraryDialog extends StatefulWidget {
  const _MacroLibraryDialog({
    required this.svc,
    required this.index,
    this.startMacroId,
    required this.saved,
    required this.viewport,
    required this.writable,
    required this.releaseWritable,
    required this.onSave,
  });

  final ClassicPaneServices svc;
  final int index;
  final String? startMacroId;
  final Json saved;
  final Json viewport;
  final bool writable;
  final bool releaseWritable;
  final Future<bool> Function(Json doc) onSave;

  @override
  State<_MacroLibraryDialog> createState() => _MacroLibraryDialogState();
}

class _MacroLibraryDialogState extends State<_MacroLibraryDialog>
    with SingleTickerProviderStateMixin {
  late final Json _doc;
  late final String _baseJson;
  late final List<Json> _macros;
  late final List<Json> _profiles;
  Json? _macro;
  String _phase = 'onPress';
  bool _busy = false;
  bool _committed = false;
  Object? _error;
  String _notice = '';

  final TextEditingController _nameCtrl = TextEditingController();
  final Expando<
    ({
      List<(List<Json> steps, int idx)> past,
      List<(List<Json> steps, int idx)> future,
    })
  > _histories = Expando();

  // Playback / scrub state
  late final AnimationController _playCtrl;
  int _sliderMs = 0;
  int _durationMs = 0;
  void Function(List<double> xy)? _pickTarget;

  // Key binding editor state
  String _destProfileId = '';
  String _bindCode = 'KeyA';
  final Set<String> _bindMods = {};
  bool _listeningBind = false;
  final _capture = ClassicMacroCapture();
  final FocusNode _bindFocus = FocusNode();

  @override
  void initState() {
    super.initState();
    _doc = _cloneJson(widget.saved)..['schemaVersion'] = 2;
    _doc.remove('replacementBackup');
    _doc['macros'] ??= <dynamic>[];
    _macros = (_doc['macros'] as List).cast<Json>();
    for (final macro in _macros) {
      _preparePhases(macro);
    }
    _doc['profiles'] ??= <dynamic>[];
    _profiles = (_doc['profiles'] as List).cast<Json>();
    _baseJson = jsonEncode(_doc);
    _macro = _macros.cast<Json?>().firstWhere(
          (m) => m?['id'] == widget.startMacroId,
          orElse: () => _macros.isNotEmpty ? _macros.first : null,
        );
    _playCtrl = AnimationController(vsync: this)
      ..addListener(() {
        if (!mounted) return;
        setState(() {
          _sliderMs = (_playCtrl.value * _durationMs).round().clamp(0, _durationMs);
        });
      })
      ..addStatusListener((st) {
        if (st == AnimationStatus.completed && mounted) {
          setState(() {});
        }
      });
    _bindFocus.addListener(() {
      if (!_bindFocus.hasFocus && _listeningBind && mounted) {
        setState(() {
          _listeningBind = false;
          _capture.clear();
        });
      }
    });
    _syncMacroState();
  }

  @override
  void dispose() {
    _playCtrl.dispose();
    _nameCtrl.dispose();
    _bindFocus.dispose();
    super.dispose();
  }

  bool get _dirty => jsonEncode(_doc) != _baseJson;
  bool get _needsRelease =>
      !widget.releaseWritable && _macros.any((m) => m['onRelease'] != null);

  // JSON decoding creates List<dynamic>. Keep one mutable list per phase so
  // edits affect the draft and undo history keeps the same identity.
  static void _preparePhases(Json macro) {
    macro['mode'] ??= macro['onRelease'] == null ? 'once' : 'pressRelease';
    for (final phase in ['onPress', 'onRelease']) {
      if (macro[phase] case final List steps) {
        macro[phase] = List<Json>.from(steps);
      }
    }
  }

  List<Json> _currentSteps() => _macro![_phase] as List<Json>;

  void _syncMacroState() {
    _stopPlay();
    _pickTarget = null;
    if (_macro != null) {
      if (_nameCtrl.text != val(_macro!['name'])) {
        _nameCtrl.text = val(_macro!['name']);
      }
      final steps = _currentSteps();
      _durationMs = steps.fold<int>(
        0,
        (n, s) => n + ((s['durationMs'] as num?)?.toInt() ?? 0),
      );
      _sliderMs = _sliderMs.clamp(0, _durationMs);
      _histories[steps] ??= (past: [], future: []);
    } else {
      _durationMs = 0;
      _sliderMs = 0;
    }
  }

  void _stopPlay() {
    if (_playCtrl.isAnimating) {
      _playCtrl.stop();
    }
  }

  void _togglePlay() {
    if (_playCtrl.isAnimating) {
      setState(_stopPlay);
      return;
    }
    if (_durationMs <= 0 || _durationMs > 60000) return;
    _playCtrl.duration = Duration(milliseconds: _durationMs);
    _playCtrl.forward(from: 0.0);
    setState(() {});
  }

  void _checkpoint(int stepIdx) {
    if (_macro == null) return;
    final steps = _currentSteps();
    final hist = _histories[steps] ??= (past: [], future: []);
    if (hist.past.length == 40) hist.past.removeAt(0);
    hist.past.add((_cloneSteps(steps), stepIdx));
    hist.future.clear();
  }

  void _restore(bool undo) {
    if (_macro == null) return;
    final steps = _currentSteps();
    final hist = _histories[steps];
    if (hist == null) return;
    final src = undo ? hist.past : hist.future;
    final dst = undo ? hist.future : hist.past;
    if (src.isEmpty) return;
    final item = src.removeLast();
    dst.add((_cloneSteps(steps), item.$2));
    steps
      ..clear()
      ..addAll(item.$1);
    _syncMacroState();
    setState(() {});
  }

  void _insertMacro(Json m) {
    final copy = _cloneJson(m);
    _preparePhases(copy);
    copy['id'] = classicUuid();
    final name = val(copy['name']);
    if (_macros.any((p) => val(p['name']).toLowerCase() == name.toLowerCase())) {
      copy['name'] = ClassicKeymapStore.freeName(name, _macros);
    }
    _macros.add(copy);
    _macro = copy;
    _phase = 'onPress';
    _syncMacroState();
  }

  Future<void> _runBusy(Future<void> Function() fn) async {
    if (_busy) return;
    _stopPlay();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await fn();
    } catch (e) {
      if (mounted) setState(() => _error = e);
    } finally {
      if (mounted) {
        setState(() => _busy = false);
        if (_committed) Navigator.of(context).pop();
      }
    }
  }

  Future<void> _extractFrom(Json source) async {
    final l10n = AppLocalizations.of(context);
    final extracted = await showClassicChooseMacrosDialog(
      context: context,
      svc: widget.svc,
      macros: rows(source['macros']),
      profiles: rows(source['profiles']),
      capacity: ClassicKeymapStore.most - _macros.length,
    );
    if (extracted.isEmpty || !mounted) return;
    if (extracted.length + _macros.length > ClassicKeymapStore.most) {
      throw _tr(l10n, '导入后最多可保留 128 个宏。', 'At most 128 macros allowed.');
    }
    for (final m in extracted) {
      _insertMacro(m);
    }
    setState(() {
      _notice = _tr(
        l10n,
        '已提取 ${extracted.length} 个宏到草稿，未导入按键绑定。',
        'Extracted ${extracted.length} macros to draft without key bindings.',
      );
    });
  }

  List<({Json profile, Json binding})> _referencesOf(Json macro) {
    final mid = val(macro['id']);
    return [
      for (final p in _profiles)
        for (final b in rows(p['bindings']))
          if (obj(b['action'])['macroId'] == mid) (profile: p, binding: b),
    ];
  }

  bool _validMacro(AppLocalizations l10n) {
    if (_macro == null) return true;
    if (val(_macro!['name']).trim().isEmpty) {
      setState(() => _error = l10n.clKeymapEmpty);
      return false;
    }
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = ClassicTokensScope.of(context);
    final hasSeqInSaved = rows(widget.saved['profiles']).any(
      (p) => rows(p['bindings']).any((b) => obj(b['action'])['type'] == 'sequence'),
    );
    final missingRelease = _needsRelease;
    final k = widget.svc.keymap.keymapOf(widget.index);
    final missingControls = !k.canControls() && ClassicKeymapStore.needsMacroControls(_doc);
    final missingKeys = _profiles.any((profile) {
      final prior = ClassicKeymapStore.byId(rows(widget.saved['profiles']), val(profile['id']));
      if (ClassicKeymapStore.same(profile, prior)) return false;
      return rows(profile['bindings']).any((b) {
        final code = val(obj(b['trigger'])['code']);
        return (classicExtendedKey(code) && !k.canExtendedKeys()) ||
            (classicWheel(code) && !k.canWheelAim());
      });
    });
    final saveDisabled =
        _busy || !widget.writable || missingRelease || missingControls || missingKeys || !_dirty;
    final wide = MediaQuery.sizeOf(context).width >= 900;

    final toolbar = _MacroCommands(
              fluent: tokens.isFluent,
              children: [
                if (!tokens.isFluent || _macro != null)
                SizedBox(
                  width: 190,
                  child: ClassicChoice<String>(
                    value: _macro?['id'] as String?,
                    placeholder: _tr(l10n, '选择宏', 'Select macro'),
                    disabled: _busy || _macro == null,
                    groups: [
                      ClassicChoiceGroup(
                        items: [
                          for (final m in _macros)
                            ClassicChoiceItem(
                              value: val(m['id']),
                              label: val(m['name']),
                            ),
                        ],
                      ),
                    ],
                    onChanged: (id) {
                      if (!_validMacro(l10n)) return;
                      setState(() {
                        _macro = _macros.firstWhere((m) => m['id'] == id);
                        _phase = 'onPress';
                        _notice = '';
                        _syncMacroState();
                      });
                    },
                  ),
                ),
                ClassicButton(
                  iconName: tokens.isFluent ? 'plus' : '',
                  label: l10n.clMacroAdd,
                  variant: tokens.isFluent && _macro == null
                      ? ClassicButtonVariant.primary
                      : ClassicButtonVariant.secondary,
                  small: true,
                  disabled: _busy || _macros.length >= ClassicKeymapStore.most,
                  onTap: () {
                    if (!_validMacro(l10n)) return;
                    setState(() {
                      _insertMacro({
                        'name': _tr(l10n, '新建宏', 'New macro'),
                        'viewport': _cloneJson(widget.viewport),
                        'mode': 'once',
                        'reentry': 'ignore',
                        'onPress': [classicNewMacroStep()],
                      });
                      _notice = '';
                    });
                  },
                ),
                ClassicButton(
                  iconName: tokens.isFluent ? 'import' : '',
                  key: const ValueKey('macro-import'),
                  label: l10n.clUiImportMacro,
                  small: true,
                  disabled: _busy || _macros.length >= ClassicKeymapStore.most,
                  onTap: () => unawaited(_runBusy(() async {
                    final f = await openFile(
                      acceptedTypeGroups: const [
                        XTypeGroup(label: 'JSON', extensions: ['json']),
                      ],
                    );
                    if (f == null || !mounted) return;
                    final bytes = await f.readAsBytes();
                    if (bytes.length > ClassicKeymapStore.maxFileBytes) {
                      throw l10n.clKeymapBig;
                    }
                    final preview = obj(
                      await widget.svc.store.api!.previewNativeKeymap(bytes),
                    );
                    await _extractFrom(preview);
                  })),
                ),
                ClassicButton(
                  key: const ValueKey('macro-backup'),
                  label: l10n.clUiRecoverBackup,
                  small: true,
                  disabled: _busy || _macros.length >= ClassicKeymapStore.most,
                  onTap: () => unawaited(_runBusy(() async {
                    final b = widget.svc.store.api!;
                    final revs = await b.getMacroBackups(widget.index);
                    if (!context.mounted) return;
                    final rev =
                        await _chooseMacroBackupDialog(context, widget.svc, revs);
                    if (rev == null || !mounted) return;
                    await _extractFrom(
                      await b.getMacroBackup(widget.index, rev),
                    );
                  })),
                ),
                if (hasSeqInSaved)
                  ClassicButton(
                    key: const ValueKey('macro-extract'),
                    label: l10n.clUiExtractSeq,
                    small: true,
                    disabled: _busy || _macros.length >= ClassicKeymapStore.most,
                    onTap: () => unawaited(
                      _runBusy(() => _extractFrom({'profiles': _profiles})),
                    ),
                  ),
                if (!tokens.isFluent || _macro != null)
                ClassicButton(
                  iconName: tokens.isFluent ? 'copy' : '',
                  key: const ValueKey('macro-copy'),
                  label: l10n.clUiCopyMacro,
                  small: true,
                  disabled: _busy ||
                      _macro == null ||
                      _macros.length >= ClassicKeymapStore.most,
                  onTap: () {
                    if (_macro == null || !_validMacro(l10n)) return;
                    setState(() {
                      _insertMacro(_cloneJson(_macro!));
                      _notice = '';
                    });
                  },
                ),
                if (!tokens.isFluent || _macro != null)
                ClassicButton(
                  iconName: tokens.isFluent ? 'trash' : '',
                  key: const ValueKey('macro-delete'),
                  label: l10n.clUiDeleteMacro,
                  small: true,
                  variant: ClassicButtonVariant.alarm,
                  disabled: _busy ||
                      _macro == null ||
                      _referencesOf(_macro!).isNotEmpty,
                  onTap: () async {
                    final macro = _macro;
                    if (macro == null) return;
                    final ok = await showClassicConfirmDialog(
                      context: context,
                      svc: widget.svc,
                      message: _tr(
                        l10n,
                        '从草稿删除宏「${macro['name']}」？',
                        'Delete macro “${macro['name']}” from draft?',
                      ),
                      confirmLabel: _tr(l10n, '删除宏', 'Delete macro'),
                      bad: true,
                    );
                    if (!ok || !mounted) return;
                    setState(() {
                      _macros.remove(macro);
                      _macro = _macros.isNotEmpty ? _macros.first : null;
                      _phase = 'onPress';
                      _syncMacroState();
                    });
                  },
                ),
              ],
            );

    return ClassicDialogScaffold(
      svc: widget.svc,
      title: l10n.clMacroEditor,
      maxWidth: tokens.isFluent && _macro == null ? 720 : 1080,
      busy: _busy,
      beforeClose: () async {
        if (_busy) return false;
        if (_committed || !_dirty) return true;
        return showClassicConfirmDialog(
          context: context,
          svc: widget.svc,
          message: _tr(
            l10n,
            '放弃未保存的宏和绑定修改？',
            'Discard unsaved macro and binding changes?',
          ),
          confirmLabel: _tr(l10n, '放弃修改', 'Discard changes'),
        );
      },
      leftAction: tokens.isFluent && _macros.isEmpty ? null : Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          IntrinsicWidth(child: ClassicButton(
            label: l10n.clUiExportSelectedMacro,
            small: true,
            disabled: _busy || _macro == null,
            onTap: () => unawaited(_runBusy(() async {
              final payload = utf8.encode(
                jsonEncode({
                  'format': 'modavd-macro',
                  'schemaVersion': 2,
                  'macros': [_macro],
                }),
              );
              final bytes = Uint8List.fromList(
                await widget.svc.store.api!.previewNativeKeymap(
                  Uint8List.fromList(payload),
                  binary: true,
                ) as List<int>,
              );
              if (!context.mounted) return;
              await classicSaveJsonFile(
                context,
                widget.svc,
                bytes,
                'macro.modavd-macro.json',
              );
            })),
          )),
          IntrinsicWidth(child: ClassicButton(
            label: l10n.clUiExportAllDraft,
            small: true,
            disabled: _busy || (_profiles.isEmpty && _macros.isEmpty),
            onTap: () => unawaited(_runBusy(() async {
              final bytes =
                  await widget.svc.store.api!.exportKeymapDraft(_doc);
              if (!context.mounted) return;
              final fname = _profiles.isNotEmpty
                  ? 'draft.modavd-keymap.json'
                  : 'draft.modavd-macro.json';
              final ok = await classicSaveJsonFile(
                context,
                widget.svc,
                bytes,
                fname,
              );
              if (ok && mounted) {
                setState(() {
                  _notice = _tr(
                    l10n,
                    '已导出全部方案和宏。重新加载后可导入为副本。',
                    'Exported all profiles and macros. Reload and import as copy later.',
                  );
                });
              }
            })),
          )),
        ],
      ),
      okAction: ClassicButton(
        label: l10n.clUiSaveToInstance,
        variant: ClassicButtonVariant.primary,
        disabled: saveDisabled,
        busy: _busy,
        onTap: () => unawaited(_runBusy(() async {
          if (!_validMacro(l10n) || saveDisabled) return;
          final savedMacros = rows(widget.saved['macros']);
          final affected = [
            for (final m in _macros)
              if (savedMacros.any(
                (old) =>
                    old['id'] == m['id'] &&
                    !ClassicKeymapStore.same(old, m),
              ))
                m,
          ];
          final shared = [
            for (final p in rows(widget.saved['profiles']))
              if (rows(p['bindings']).any(
                (b) => affected.any((m) => m['id'] == obj(b['action'])['macroId']),
              ))
                val(p['name']),
          ];
          if (shared.isNotEmpty) {
            final ok = await showClassicConfirmDialog(
              context: context,
              svc: widget.svc,
              message: _tr(
                l10n,
                '修改会影响以下方案中的宏绑定，继续保存吗？${shared.join(' / ')}',
                'Changes affect macro bindings in: ${shared.join(' / ')}. Continue?',
              ),
              confirmLabel: l10n.clActSave,
            );
            if (!ok) return;
          }
          _committed = await widget.onSave(_doc);
        })),
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (missingKeys)
              ClassicTip(l10n.clKeymapOldWin)
            else if (missingControls)
              ClassicTip(l10n.clMacroNeedControls)
            else if (!widget.writable || missingRelease) ...[
              ClassicTip(
                top: tokens.isFluent ? 0 : 10,
                missingRelease
                    ? _tr(
                        l10n,
                        '可离线预演和导出。保存到实例需要打开支持两段宏的新引擎窗口。',
                        'Offline preview and export available. Saving requires an open Next window supporting two-phase macros.',
                      )
                    : _tr(
                        l10n,
                        '可离线预演和导出。保存到实例需要打开支持单次宏的新引擎窗口。',
                        'Offline preview and export available. Saving requires an open Next window supporting macros.',
                      ),
              ),
            ],
            if (missingKeys || missingControls || !widget.writable || missingRelease)
              const SizedBox(height: 8),
            if (!tokens.isFluent || _macro != null) toolbar,
            const SizedBox(height: 12),
            if (_macro == null && tokens.isFluent)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 32),
                child: Column(children: [
                  win.Icon(win.FluentIcons.lightning_bolt, size: 32, color: tokens.ink2),
                  const SizedBox(height: 12),
                  Text(l10n.clMacroNone, style: win.FluentTheme.of(context).typography.subtitle),
                  const SizedBox(height: 6),
                  Text(l10n.clMacroTip, textAlign: TextAlign.center, style: tokens.textStyle(color: tokens.ink2)),
                  const SizedBox(height: 20),
                  toolbar,
                ]),
              )
            else if (_macro == null)
              ClassicTip(l10n.clMacroNone)
            else
              _buildMacroBody(l10n, tokens, wide),
            if (_notice.isNotEmpty) ...[
              const SizedBox(height: 8),
              ClassicTip(_notice, tone: 'ok'),
            ],
            ClassicFormError(error: _error),
          ],
        ),
      ),
    );
  }

  void _changeMode(Json macro, String mode, AppLocalizations l10n) {
    final changes = <(Json, Json)>[];
    for (final ref in _referencesOf(macro)) {
      final old = obj(ref.binding['trigger']);
      if (mode == 'holdLoop' && classicWheel(val(old['code']))) {
        setState(() => _error = l10n.clMacroHoldKey);
        return;
      }
      if (old['type'] != 'modifier') continue;
      final next = classicMacroTrigger({'mode': mode}, val(old['key']), const [])!;
      final others = rows(ref.profile['bindings'])..remove(ref.binding);
      if (classicTakenBy({'bindings': others}, next) != null) {
        setState(() => _error = l10n.clMacroUsedTrigger);
        return;
      }
      changes.add((ref.binding, next));
    }
    setState(() {
      _error = null;
      for (final (binding, trigger) in changes) {
        binding['trigger'] = trigger;
      }
      macro['mode'] = mode;
      macro['reentry'] = 'ignore';
      if (mode == 'once') {
        macro.remove('loopCount');
        macro.remove('loopDurationMs');
        macro.remove('loopIntervalMs');
      } else {
        macro['loopIntervalMs'] ??= 100;
      }
    });
  }

  Widget _playbackFields(AppLocalizations l, ClassicTokens tokens, Json m) {
    final mode = val(m['mode'], 'once');
    final limit = m['loopCount'] != null ? 'count' :
        m['loopDurationMs'] != null ? 'duration' : 'none';
    Widget field(String label, Widget input) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label, style: tokens.textStyle(size: 12, color: tokens.ink2)),
        const SizedBox(height: 4),
        SizedBox(width: 154, child: input),
      ],
    );
    Widget choice(String value, Map<String, String> options, ValueChanged<String> select) =>
        ClassicChoice<String>(
          disabled: _busy,
          value: value,
          groups: [ClassicChoiceGroup(items: [
            for (final e in options.entries) ClassicChoiceItem(value: e.key, label: e.value),
          ])],
          onChanged: select,
        );
    Widget number(String label, String key, int min, int max) => field(
      label,
      _StepNumberField(
        value: val(m[key]),
        onEdit: (raw) {
          final n = int.tryParse(raw);
          if (n != null && n >= min && n <= max) setState(() => m[key] = n);
        },
      ),
    );
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Wrap(spacing: 10, runSpacing: 8, children: [
        field(l.clMacroRunMode, choice(mode, {
          'once': l.clMacroOnce,
          'holdLoop': l.clMacroHoldLoop,
          'toggleLoop': l.clMacroToggleLoop,
        }, (v) => _changeMode(m, v, l))),
        if (mode == 'once')
          field(l.clMacroReentry, choice(val(m['reentry'], 'ignore'), {
            'ignore': l.clMacroIgnore, 'restart': l.clMacroRestart,
          }, (v) => setState(() => m['reentry'] = v)))
        else ...[
          number(l.clRecGap, 'loopIntervalMs', 20, 10000),
          field(l.clRecMode, choice(limit, {
            'none': l.clMacroUnlimited,
            'count': l.clRecCount,
            'duration': l.clRecDurationMode,
          }, (v) => setState(() {
            m.remove('loopCount');
            m.remove('loopDurationMs');
            if (v == 'count') m['loopCount'] = 3;
            if (v == 'duration') m['loopDurationMs'] = 10000;
          }))),
          if (limit == 'count') number(l.clRecLimit, 'loopCount', 1, 10000),
          if (limit == 'duration') number(l.clRecDuration, 'loopDurationMs', 1, 86400000),
        ],
      ]),
    );
  }

  Widget _buildMacroBody(
    AppLocalizations l10n,
    ClassicTokens tokens,
    bool wide,
  ) {
    final m = _macro!;
    final vp = obj(m['viewport']);
    final vw = math.max(1, (vp['width'] as num?)?.toInt() ?? 1280);
    final vh = math.max(1, (vp['height'] as num?)?.toInt() ?? 720);
    final vrot = (vp['rotation'] as num?)?.toInt() ?? 0;

    final steps = _currentSteps();
    final other = rows(m[_phase == 'onPress' ? 'onRelease' : 'onPress']);
    final limit = 256 - other.length;
    final hist = _histories[steps] ?? (past: const [], future: const []);
    final spans = classicContactSpans(
      steps,
      allowHeld: _phase == 'onPress' && m['onRelease'] != null,
    );
    final activeContacts = classicContactsAt(steps, _sliderMs);

    final mainCol = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Text(
              _tr(l10n, '宏名称', 'Name'),
              style: tokens.textStyle(size: 12.5, color: tokens.ink2),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: ClassicInput(
                controller: _nameCtrl,
                disabled: _busy,
                onChanged: (v) => setState(() => m['name'] = v),
              ),
            ),
            const SizedBox(width: 10),
            Text(
              '$vw × $vh · $vrot°',
              style: tokens.textStyle(
                size: 12,
                color: tokens.ink3,
                tabular: true,
              ),
            ),
          ],
        ),
        if (m['onRelease'] == null) _playbackFields(l10n, tokens, m),
        if (m['onRelease'] != null) ...[
          const SizedBox(height: 8),
          Row(
            children: [
              SizedBox(
                width: 150,
                child: ClassicChoice<String>(
                  value: _phase,
                  groups: [
                    ClassicChoiceGroup(
                      items: [
                        ClassicChoiceItem(
                          value: 'onPress',
                          label: _tr(l10n, '按下阶段', 'Press phase'),
                        ),
                        ClassicChoiceItem(
                          value: 'onRelease',
                          label: _tr(l10n, '松开阶段', 'Release phase'),
                        ),
                      ],
                    ),
                  ],
                  onChanged: (v) {
                    if (!_validMacro(l10n)) return;
                    setState(() {
                      _phase = v;
                      _syncMacroState();
                    });
                  },
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  _tr(
                    l10n,
                    '正常松键时先抬起本次触点，再执行松开阶段。失焦时只抬起。',
                    'On release, lifts press contacts first, then runs release phase. Blur only lifts.',
                  ),
                  style: tokens.textStyle(size: 12, color: tokens.ink3),
                ),
              ),
            ],
          ),
        ],
        const SizedBox(height: 10),
        _buildStepsTable(l10n, tokens, steps, limit),
        const SizedBox(height: 10),
        _MacroCommands(
          fluent: tokens.isFluent,
          steps: true,
          children: [
            ClassicButton(
              iconName: tokens.isFluent ? 'plus' : '',
              label: l10n.clMacroAddStep,
              small: true,
              disabled: _busy || steps.length >= limit,
              onTap: () => setState(() {
                _checkpoint(steps.length - 1);
                steps.add(classicNewMacroStep());
                _syncMacroState();
              }),
            ),
            ClassicButton(
              key: const ValueKey('macro-commands'),
              label: l10n.clUiEditCommands,
              small: true,
              disabled: _busy,
              onTap: () {
                if (!_validMacro(l10n)) return;
                _stopPlay();
                unawaited(
                  showClassicEditMacroCommandsDialog(
                    context: context,
                    svc: widget.svc,
                    macro: m,
                    phase: _phase,
                    onApply: (next) {
                      if (ClassicKeymapStore.same(next, steps)) return;
                      _checkpoint(0);
                      steps
                        ..clear()
                        ..addAll(next);
                      _syncMacroState();
                      if (mounted) setState(() {});
                    },
                  ),
                );
              },
            ),
            ClassicButton(
              iconName: tokens.isFluent ? 'undo' : '',
              key: const ValueKey('macro-undo'),
              label: l10n.clActUndo,
              small: true,
              disabled: _busy ||
                  hist.past.isEmpty ||
                  hist.past.last.$1.length > limit,
              onTap: () => _restore(true),
            ),
            ClassicButton(
              key: const ValueKey('macro-redo'),
              label: l10n.clUiRedo,
              small: true,
              disabled: _busy ||
                  hist.future.isEmpty ||
                  hist.future.last.$1.length > limit,
              onTap: () => _restore(false),
            ),
            if (m['onRelease'] != null ||
                (m['mode'] == 'once' && m['reentry'] != 'restart'))
            ClassicButton(
              label: m['onRelease'] != null
                  ? l10n.clUiRemoveReleasePhase
                  : l10n.clUiAddReleasePhase,
              small: true,
              disabled: _busy ||
                  (m['onRelease'] == null && rows(m['onPress']).length >= 256),
              onTap: () async {
                if (!_validMacro(l10n)) return;
                if (m['onRelease'] != null) {
                  final ok = await showClassicConfirmDialog(
                    context: context,
                    svc: widget.svc,
                    message: _tr(
                      l10n,
                      '移除松开阶段并改为单次宏？',
                      'Remove release phase and convert to single-phase macro?',
                    ),
                    confirmLabel: _tr(l10n, '移除松开阶段', 'Remove release phase'),
                  );
                  if (!ok || !mounted) return;
                  setState(() {
                    m['mode'] = 'once';
                    m.remove('onRelease');
                    _phase = 'onPress';
                    _syncMacroState();
                  });
                } else {
                  if (_referencesOf(m).any((ref) {
                    final tr = obj(ref.binding['trigger']);
                    return tr['type'] == 'modifier' || classicWheel(val(tr['code']));
                  })) {
                    setState(() => _error = l10n.clMacroHoldKey);
                    return;
                  }
                  setState(() {
                    m['mode'] = 'pressRelease';
                    m['onRelease'] = <Json>[classicNewMacroStep()];
                    _phase = 'onRelease';
                    _syncMacroState();
                  });
                }
              },
            ),
          ],
        ),
      ],
    );

    final sideCol = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          decoration: BoxDecoration(
            color: tokens.well,
            borderRadius: BorderRadius.circular(ClassicTokens.rCtl),
            border: Border.all(color: tokens.line),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 194),
                child: Center(
                  child: AspectRatio(
                    aspectRatio: vw / vh,
                    child: LayoutBuilder(
                      builder: (_, box) => GestureDetector(
                        onTapDown: _pickTarget == null
                            ? null
                            : (d) {
                                final w = math.max(1.0, box.maxWidth - 1);
                                final h = math.max(1.0, box.maxHeight - 1);
                                final x = (d.localPosition.dx / w).clamp(0.0, 1.0);
                                final y = (d.localPosition.dy / h).clamp(0.0, 1.0);
                                _pickTarget!([x, y]);
                              },
                        child: MouseRegion(
                          cursor: _pickTarget != null
                              ? SystemMouseCursors.precise
                              : SystemMouseCursors.basic,
                          child: CustomPaint(
                            painter: _MacroStagePainter(
                              contacts: activeContacts,
                              tokens: tokens,
                            ),
                            child: const SizedBox.expand(),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              if (spans.isNotEmpty)
                Container(
                  height: spans.length * 30.0 + 12.0,
                  decoration: BoxDecoration(
                    border: Border(top: BorderSide(color: tokens.line)),
                  ),
                  child: LayoutBuilder(
                    builder: (_, box) {
                      const left = 36.0;
                      final trackW = math.max(1.0, box.maxWidth - left - 12.0);
                      void seek(Offset pos) {
                        _stopPlay();
                        final ratio = ((pos.dx - left) / trackW).clamp(0.0, 1.0);
                        setState(() {
                          _sliderMs = (ratio * _durationMs).round();
                        });
                      }

                      return GestureDetector(
                        onTapDown: (d) => seek(d.localPosition),
                        onHorizontalDragUpdate: (d) => seek(d.localPosition),
                        child: MouseRegion(
                          cursor: SystemMouseCursors.resizeLeftRight,
                          child: CustomPaint(
                            painter: _MacroTimelinePainter(
                              spans: spans,
                              durationMs: _durationMs,
                              currentMs: _sliderMs,
                              tokens: tokens,
                            ),
                            child: const SizedBox.expand(),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  border: Border(top: BorderSide(color: tokens.line)),
                ),
                child: Row(
                  children: [
                    ClassicButton(
                      label: _playCtrl.isAnimating
                          ? l10n.clUiPausePreview
                          : l10n.clUiPreview,
                      small: true,
                      disabled: _durationMs == 0 || _durationMs > 60000,
                      onTap: _togglePlay,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _ClassicScrubSlider(
                        value: _sliderMs.toDouble(),
                        max: math.max(1.0, _durationMs.toDouble()),
                        onChanged: (v) {
                          _stopPlay();
                          setState(() => _sliderMs = v.round());
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '$_sliderMs / $_durationMs ms',
                      style: tokens.textStyle(
                        size: 12,
                        mono: true,
                        tabular: true,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (!tokens.isFluent || !wide) ...[
          const SizedBox(height: 12),
          _buildBindingEditor(l10n, tokens, m),
        ],
      ],
    );

    if (wide) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(flex: 2, child: tokens.isFluent ? Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              mainCol,
              const SizedBox(height: 16),
              win.Divider(),
              const SizedBox(height: 12),
              _buildBindingEditor(l10n, tokens, m),
            ],
          ) : mainCol),
          const SizedBox(width: 20),
          SizedBox(width: 310, child: sideCol),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        mainCol,
        const SizedBox(height: 16),
        sideCol,
      ],
    );
  }

  Widget _buildStepsTable(
    AppLocalizations l10n,
    ClassicTokens tokens,
    List<Json> steps,
    int limit,
  ) {
    final opItems = [
      ('tap', l10n.clMacroTap),
      ('wait', l10n.clMacroWait),
      ('hold', l10n.clMacroHold),
      ('swipe', l10n.clMacroSwipe),
      ('touchDown', l10n.clMacroTouchDown),
      ('touchMove', l10n.clMacroTouchMove),
      ('touchUp', l10n.clMacroTouchUp),
      ('BACK', l10n.clActBack),
      ('HOME', l10n.clStageHome),
      ('releaseMacroTouches', l10n.clMacroReleaseAll),
    ];

    return Container(
      constraints: const BoxConstraints(maxHeight: 340),
      decoration: BoxDecoration(
        border: Border.all(color: tokens.line),
        borderRadius: BorderRadius.circular(ClassicTokens.rCtl),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            decoration: BoxDecoration(
              color: tokens.well,
              border: Border(bottom: BorderSide(color: tokens.line)),
            ),
            child: Row(
              children: [
                SizedBox(
                  width: 32,
                  child: Text(
                    l10n.clUiStep,
                    style: tokens.textStyle(size: 12, color: tokens.ink2),
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: Text(
                    l10n.clUiAction,
                    style: tokens.textStyle(size: 12, color: tokens.ink2),
                  ),
                ),
                SizedBox(
                  width: 48,
                  child: Text(
                    l10n.clUiSlot,
                    style: tokens.textStyle(size: 12, color: tokens.ink2),
                  ),
                ),
                Expanded(
                  flex: 3,
                  child: Text(
                    l10n.clUiPositionPct,
                    style: tokens.textStyle(size: 12, color: tokens.ink2),
                  ),
                ),
                SizedBox(
                  width: 68,
                  child: Text(
                    l10n.clUiMillis,
                    style: tokens.textStyle(size: 12, color: tokens.ink2),
                  ),
                ),
                SizedBox(
                  width: 108,
                  child: Text(
                    l10n.clUiAdjust,
                    style: tokens.textStyle(size: 12, color: tokens.ink2),
                  ),
                ),
              ],
            ),
          ),
          Flexible(
            child: ListView.separated(
              shrinkWrap: true,
              itemCount: steps.length,
              separatorBuilder: (_, _) =>
                  Container(height: 1, color: tokens.line),
              itemBuilder: (_, idx) {
                final s = steps[idx];
                final stepStartMs = steps.take(idx).fold<int>(
                      0,
                      (n, x) => n + ((x['durationMs'] as num?)?.toInt() ?? 0),
                    );
                return Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 5,
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      SizedBox(
                        width: 32,
                        child: Text(
                          '${idx + 1}',
                          style: tokens.textStyle(
                            size: 12.5,
                            color: tokens.ink3,
                            tabular: true,
                          ),
                        ),
                      ),
                      Expanded(
                        flex: 2,
                        child: Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: ClassicChoice<String>(
                            value: val(s['op'] == 'systemKey' ? s['key'] : s['op']),
                            groups: [
                              ClassicChoiceGroup(
                                items: [
                                  for (final item in opItems)
                                    ClassicChoiceItem(
                                      value: item.$1,
                                      label: item.$2,
                                    ),
                                ],
                              ),
                            ],
                            onChanged: (nextOp) {
                              _checkpoint(idx);
                              final next = classicNewMacroStep(nextOp);
                              if (next.containsKey('slot') &&
                                  s.containsKey('slot')) {
                                next['slot'] = s['slot'];
                              }
                              if (next['point'] != null && s['point'] != null) {
                                next['point'] = List<dynamic>.from(s['point'] as List);
                              }
                              setState(() {
                                steps[idx] = next;
                                _syncMacroState();
                              });
                            },
                          ),
                        ),
                      ),
                      SizedBox(
                        width: 48,
                        child: s.containsKey('slot')
                            ? _StepNumberField(
                                value: ((s['slot'] as num?) ?? 0).toString(),
                                onEdit: (raw) {
                                  final n = int.tryParse(raw);
                                  if (n == null || n < 0 || n > 7) return;
                                  _checkpoint(idx);
                                  setState(() {
                                    s['slot'] = n;
                                    _syncMacroState();
                                  });
                                },
                              )
                            : const SizedBox.shrink(),
                      ),
                      Expanded(
                        flex: 3,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (s['point'] is List)
                                _StepPointRow(
                                  point: s['point'] as List,
                                  onFocusPick: () {
                                    _stopPlay();
                                    setState(() {
                                      _sliderMs = stepStartMs;
                                      _pickTarget = (xy) {
                                        _checkpoint(idx);
                                        setState(() {
                                          s['point'] = xy;
                                          _syncMacroState();
                                        });
                                      };
                                    });
                                  },
                                  onChangeAxis: (axis, pct) {
                                    _checkpoint(idx);
                                    setState(() {
                                      (s['point'] as List)[axis] =
                                          (pct / 100.0).clamp(0.0, 1.0);
                                      _syncMacroState();
                                    });
                                  },
                                ),
                              if (s['from'] is List) ...[
                                _StepPointRow(
                                  point: s['from'] as List,
                                  onFocusPick: () {
                                    _stopPlay();
                                    setState(() {
                                      _sliderMs = stepStartMs;
                                      _pickTarget = (xy) {
                                        _checkpoint(idx);
                                        setState(() {
                                          s['from'] = xy;
                                          _syncMacroState();
                                        });
                                      };
                                    });
                                  },
                                  onChangeAxis: (axis, pct) {
                                    _checkpoint(idx);
                                    setState(() {
                                      (s['from'] as List)[axis] =
                                          (pct / 100.0).clamp(0.0, 1.0);
                                      _syncMacroState();
                                    });
                                  },
                                ),
                                const SizedBox(height: 4),
                              ],
                              if (s['to'] is List)
                                _StepPointRow(
                                  point: s['to'] as List,
                                  onFocusPick: () {
                                    _stopPlay();
                                    setState(() {
                                      _sliderMs = stepStartMs;
                                      _pickTarget = (xy) {
                                        _checkpoint(idx);
                                        setState(() {
                                          s['to'] = xy;
                                          _syncMacroState();
                                        });
                                      };
                                    });
                                  },
                                  onChangeAxis: (axis, pct) {
                                    _checkpoint(idx);
                                    setState(() {
                                      (s['to'] as List)[axis] =
                                          (pct / 100.0).clamp(0.0, 1.0);
                                      _syncMacroState();
                                    });
                                  },
                                ),
                            ],
                          ),
                        ),
                      ),
                      SizedBox(
                        width: 68,
                        child: s.containsKey('durationMs')
                            ? _StepNumberField(
                                value: ((s['durationMs'] as num?) ?? 40).toString(),
                                onEdit: (raw) {
                                  final n = int.tryParse(raw);
                                  if (n == null || n < 1 || n > 10000) return;
                                  _checkpoint(idx);
                                  setState(() {
                                    s['durationMs'] = n;
                                    _syncMacroState();
                                  });
                                },
                              )
                            : const SizedBox.shrink(),
                      ),
                      SizedBox(
                        width: 108,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            _StepMiniBtn(
                              text: '↑',
                              disabled: idx == 0,
                              onTap: () {
                                _checkpoint(idx);
                                setState(() {
                                  final tmp = steps[idx - 1];
                                  steps[idx - 1] = steps[idx];
                                  steps[idx] = tmp;
                                  _syncMacroState();
                                });
                              },
                            ),
                            _StepMiniBtn(
                              text: '↓',
                              disabled: idx == steps.length - 1,
                              onTap: () {
                                _checkpoint(idx);
                                setState(() {
                                  final tmp = steps[idx + 1];
                                  steps[idx + 1] = steps[idx];
                                  steps[idx] = tmp;
                                  _syncMacroState();
                                });
                              },
                            ),
                            _StepMiniBtn(
                              text: '+',
                              disabled: steps.length >= limit,
                              onTap: () {
                                _checkpoint(idx);
                                setState(() {
                                  steps.insert(idx + 1, _cloneJson(s));
                                  _syncMacroState();
                                });
                              },
                            ),
                            _StepMiniBtn(
                              text: '×',
                              disabled: steps.length == 1,
                              onTap: () {
                                _checkpoint(idx);
                                setState(() {
                                  steps.removeAt(idx);
                                  _syncMacroState();
                                });
                              },
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBindingEditor(
    AppLocalizations l10n,
    ClassicTokens tokens,
    Json macro,
  ) {
    final vp = obj(macro['viewport']);
    final choices = [
      for (final p in _profiles)
        if (classicMacroCompatible(obj(p['viewport']), vp)) p,
    ];
    final refs = _referencesOf(macro);
    final keyOpts = classicKeyOptions(l10n);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          _tr(l10n, '按键绑定', 'Key bindings'),
          style: tokens.textStyle(size: 13, weight: FontWeight.w600),
        ),
        if (refs.isNotEmpty) ...[
          const SizedBox(height: 6),
          Container(
            constraints: const BoxConstraints(maxHeight: 115),
            child: SingleChildScrollView(
              child: Column(
                children: [
                  for (final r in refs)
                    Container(
                      decoration: BoxDecoration(
                        border: Border(bottom: BorderSide(color: tokens.line)),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              '${r.profile['name']} · ${classicKeyLabel(l10n, obj(r.binding['trigger']))}',
                              style: tokens.textStyle(size: 12.5),
                            ),
                          ),
                          ClassicButton(
                            label: l10n.clUiUnbind,
                            variant: ClassicButtonVariant.ghost,
                            mini: true,
                            onTap: () => setState(() {
                              final list =
                                  (r.profile['bindings'] as List).cast<Json>();
                              list.remove(r.binding);
                              final savedProfiles = rows(widget.saved['profiles']);
                              if (list.isEmpty &&
                                  !savedProfiles.any(
                                    (sp) => sp['id'] == r.profile['id'],
                                  )) {
                                _profiles.remove(r.profile);
                              }
                            }),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
        const SizedBox(height: 8),
        _BindingFields(
          profile: ClassicChoice<String>(
          value: choices.any((p) => p['id'] == _destProfileId)
              ? _destProfileId
              : '',
          groups: [
            ClassicChoiceGroup(
              items: [
                ClassicChoiceItem(
                  value: '',
                  label: _tr(l10n, '新建同名方案', 'Create matching profile'),
                ),
                for (final p in choices)
                  ClassicChoiceItem(
                    value: val(p['id']),
                    label: val(p['name']),
                  ),
              ],
            ),
          ],
          onChanged: (v) => setState(() => _destProfileId = v),
        ),
          trigger: Row(
          children: [
            Expanded(
              child: ClassicChoice<String>(
                value: _bindCode,
                groups: [
                  ClassicChoiceGroup(
                    items: [
                      for (final k in keyOpts)
                        ClassicChoiceItem(value: k.$1, label: k.$2),
                    ],
                  ),
                ],
                onChanged: (v) => setState(() => _bindCode = v),
              ),
            ),
            const SizedBox(width: 8),
            Focus(
              focusNode: _bindFocus,
              onKeyEvent: (_, event) {
                if (!_listeningBind) return KeyEventResult.ignored;
                _capture.handle(event, l10n, (message) {
                  setState(() => _error = message);
                }, (code, mods) {
                  setState(() {
                    _bindCode = code;
                    _bindMods
                      ..clear()
                      ..addAll(mods);
                    _listeningBind = false;
                  });
                });
                return KeyEventResult.handled;
              },
              child: ClassicButton(
                label: _listeningBind
                    ? _tr(l10n, '取消录入', 'Cancel capture')
                    : _tr(l10n, '录入按键', 'Capture key'),
                small: true,
                onTap: () => setState(() {
                  if (_listeningBind) {
                    _listeningBind = false;
                    _capture.clear();
                  } else {
                    _listeningBind = true;
                    _error = null;
                    _bindFocus.requestFocus();
                  }
                }),
              ),
            ),
          ],
        ),
        ),
        if (_listeningBind) ...[
          const SizedBox(height: 4),
          Text(
            _capture.code != null
                ? _tr(
                    l10n,
                    '松开 ${classicKeyLabel(l10n, {'code': _capture.code, 'modifiers': _capture.mods})} 完成录入。',
                    'Release ${classicKeyLabel(l10n, {'code': _capture.code, 'modifiers': _capture.mods})} to finish.',
                  )
                : _tr(
                    l10n,
                    '按下再松开一个键，可同时按 Ctrl、Shift 或 Alt。',
                    'Press and release a key; Ctrl, Shift, or Alt allowed.',
                  ),
            style: tokens.textStyle(size: 12, color: tokens.coralInk),
          ),
        ],
        const SizedBox(height: 8),
        _ModifierActions(fluent: tokens.isFluent,
          children: [
            for (final mod in const [('Control', 'Ctrl'), ('Shift', 'Shift'), ('Alt', 'Alt')])
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: tokens.isFluent ? win.Checkbox(
                  checked: _bindMods.contains(mod.$1),
                  content: Text(mod.$2),
                  onChanged: (checked) => setState(() {
                    if (checked == true) {
                      _bindMods.add(mod.$1);
                    } else {
                      _bindMods.remove(mod.$1);
                    }
                  }),
                ) : GestureDetector(
                  onTap: () => setState(() {
                    if (_bindMods.contains(mod.$1)) {
                      _bindMods.remove(mod.$1);
                    } else {
                      _bindMods.add(mod.$1);
                    }
                  }),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 16,
                        height: 16,
                        decoration: BoxDecoration(
                          color: _bindMods.contains(mod.$1)
                              ? tokens.coral
                              : const Color(0x00000000),
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(
                            color: _bindMods.contains(mod.$1)
                                ? tokens.coral
                                : tokens.fieldLine,
                          ),
                        ),
                        alignment: Alignment.center,
                        child: _bindMods.contains(mod.$1)
                            ? ClassicIcon('check', size: 11, color: tokens.onCoral)
                            : null,
                      ),
                      const SizedBox(width: 4),
                      Text(mod.$2, style: tokens.textStyle(size: 12)),
                    ],
                  ),
                ),
              ),
            if (!tokens.isFluent) const Spacer(),
            ClassicButton(
              label: l10n.clUiBind,
              small: true,
              onTap: () {
                if (!_validMacro(l10n)) return;
                final mods = _bindMods.toList();
                if (classicReservedShortcut(_bindCode, mods)) {
                  setState(() => _error = _bindCode == 'F11'
                      ? l10n.clMacroReservedF11
                      : l10n.clMacroReserved);
                  return;
                }
                final trigger = classicMacroTrigger(macro, _bindCode, mods);
                if (trigger == null) {
                  setState(() => _error = classicWheel(_bindCode)
                      ? l10n.clMacroHoldKey
                      : l10n.clMacroBadKey);
                  return;
                }
                Json? profile = ClassicKeymapStore.byId(choices, _destProfileId);
                if (profile == null) {
                  if (_profiles.length >= ClassicKeymapStore.most) {
                    setState(
                      () => _error = _tr(
                        l10n,
                        '方案已达上限，请选择已有方案。',
                        'Profile limit reached; choose an existing profile.',
                      ),
                    );
                    return;
                  }
                  final mName = val(macro['name']);
                  final pName = _profiles.any(
                    (p) => val(p['name']).toLowerCase() == mName.toLowerCase(),
                  )
                      ? ClassicKeymapStore.freeName(mName, _profiles)
                      : mName;
                  profile = <String, dynamic>{
                    'id': classicUuid(),
                    'name': pName,
                    'viewport': _cloneJson(vp),
                    'bindings': <dynamic>[],
                  };
                  _profiles.add(profile);
                  _destProfileId = val(profile['id']);
                }
                final bindings = (profile['bindings'] as List).cast<Json>();
                if (bindings.length >= 256) {
                  setState(
                    () => _error = _tr(
                      l10n,
                      '该方案已有 256 个绑定，请选择其他方案。',
                      'Profile already has 256 bindings.',
                    ),
                  );
                  return;
                }
                if (classicTakenBy(profile, trigger) != null) {
                  setState(
                    () => _error = _tr(
                      l10n,
                      '此按键已被占用，请更换按键或先解绑。',
                      'Key already bound; choose another or unbind first.',
                    ),
                  );
                  return;
                }
                setState(() {
                  _error = null;
                  bindings.add({
                    'id': classicUuid(),
                    'trigger': trigger,
                    'action': {'type': 'macroRef', 'macroId': macro['id']},
                  });
                });
              },
            ),
          ],
        ),
      ],
    );
  }
}

class _StepNumberField extends StatefulWidget {
  const _StepNumberField({required this.value, required this.onEdit});
  final String value;
  final ValueChanged<String> onEdit;

  @override
  State<_StepNumberField> createState() => _StepNumberFieldState();
}

class _StepNumberFieldState extends State<_StepNumberField> {
  late final TextEditingController _ctrl =
      TextEditingController(text: widget.value);

  @override
  void didUpdateWidget(_StepNumberField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.value != oldWidget.value && _ctrl.text != widget.value) {
      _ctrl.text = widget.value;
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ClassicInput(
      controller: _ctrl,
      height: 30,
      tabular: true,
      keyboardType: TextInputType.number,
      onChanged: widget.onEdit,
    );
  }
}

class _StepPointRow extends StatefulWidget {
  const _StepPointRow({
    required this.point,
    required this.onFocusPick,
    required this.onChangeAxis,
  });

  final List point;
  final VoidCallback onFocusPick;
  final void Function(int axis, double pct) onChangeAxis;

  @override
  State<_StepPointRow> createState() => _StepPointRowState();
}

class _StepPointRowState extends State<_StepPointRow> {
  late final TextEditingController _xCtrl =
      TextEditingController(text: _fmt(widget.point[0]));
  late final TextEditingController _yCtrl =
      TextEditingController(text: _fmt(widget.point[1]));
  final FocusNode _xFocus = FocusNode();
  final FocusNode _yFocus = FocusNode();

  static String _fmt(Object? v) =>
      (((((v as num?) ?? 0.5).toDouble()) * 10000).round() / 100).toString();

  @override
  void initState() {
    super.initState();
    _xFocus.addListener(() {
      if (_xFocus.hasFocus) widget.onFocusPick();
    });
    _yFocus.addListener(() {
      if (_yFocus.hasFocus) widget.onFocusPick();
    });
  }

  @override
  void didUpdateWidget(_StepPointRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    final fx = _fmt(widget.point[0]);
    final fy = _fmt(widget.point[1]);
    if (!_xFocus.hasFocus && _xCtrl.text != fx) _xCtrl.text = fx;
    if (!_yFocus.hasFocus && _yCtrl.text != fy) _yCtrl.text = fy;
  }

  @override
  void dispose() {
    _xCtrl.dispose();
    _yCtrl.dispose();
    _xFocus.dispose();
    _yFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: ClassicInput(
            controller: _xCtrl,
            focusNode: _xFocus,
            height: 30,
            tabular: true,
            keyboardType: TextInputType.number,
            onChanged: (raw) {
              final n = double.tryParse(raw);
              if (n != null && n >= 0 && n <= 100) widget.onChangeAxis(0, n);
            },
          ),
        ),
        const SizedBox(width: 4),
        Expanded(
          child: ClassicInput(
            controller: _yCtrl,
            focusNode: _yFocus,
            height: 30,
            tabular: true,
            keyboardType: TextInputType.number,
            onChanged: (raw) {
              final n = double.tryParse(raw);
              if (n != null && n >= 0 && n <= 100) widget.onChangeAxis(1, n);
            },
          ),
        ),
      ],
    );
  }
}

class _StepMiniBtn extends StatelessWidget {
  const _StepMiniBtn({
    required this.text,
    required this.disabled,
    required this.onTap,
  });

  final String text;
  final bool disabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = ClassicTokensScope.of(context);
    return GestureDetector(
      onTap: disabled ? null : onTap,
      child: Opacity(
        opacity: disabled ? 0.35 : 1.0,
        child: Container(
          width: 24,
          height: 26,
          margin: const EdgeInsets.only(left: 2),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(6),
            color: tokens.well,
          ),
          alignment: Alignment.center,
          child: Text(text, style: tokens.textStyle(size: 13)),
        ),
      ),
    );
  }
}

class _MacroStagePainter extends CustomPainter {
  _MacroStagePainter({required this.contacts, required this.tokens});

  final Map<int, List<double>> contacts;
  final ClassicTokens tokens;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final gridPaint = Paint()
      ..color = tokens.line
      ..strokeWidth = 1;
    for (var i = 1; i < 6; i++) {
      canvas.drawLine(Offset(w * i / 6, 0), Offset(w * i / 6, h), gridPaint);
      canvas.drawLine(Offset(0, h * i / 6), Offset(w, h * i / 6), gridPaint);
    }

    final dotPaint = Paint()..color = tokens.coralInk;
    contacts.forEach((slot, xy) {
      final x = xy[0] * math.max(1, w - 1);
      final y = xy[1] * math.max(1, h - 1);
      if (!x.isFinite || !y.isFinite) return;
      canvas.drawCircle(Offset(x, y), 10, dotPaint);
      final tp = TextPainter(
        text: TextSpan(
          text: '$slot',
          style: tokens.textStyle(
            size: 11,
            weight: FontWeight.w600,
            color: tokens.tile,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(x - tp.width / 2, y - tp.height / 2));
    });
  }

  @override
  bool shouldRepaint(_MacroStagePainter oldDelegate) =>
      oldDelegate.contacts != contacts || oldDelegate.tokens != tokens;
}

class _MacroTimelinePainter extends CustomPainter {
  _MacroTimelinePainter({
    required this.spans,
    required this.durationMs,
    required this.currentMs,
    required this.tokens,
  });

  final List<(int slot, List<(int start, int? end)> spans)> spans;
  final int durationMs;
  final int currentMs;
  final ClassicTokens tokens;

  @override
  void paint(Canvas canvas, Size size) {
    const left = 36.0;
    final trackW = math.max(1.0, size.width - left - 12.0);
    double xOf(num time) => left + trackW * time / math.max(1, durationMs);

    final trackPaint = Paint()..color = tokens.line;
    final fillPaint = Paint()..color = tokens.coralInk;

    for (var i = 0; i < spans.length; i++) {
      final (slot, times) = spans[i];
      final y = 20.0 + i * 30.0;
      final tp = TextPainter(
        text: TextSpan(
          text: '$slot',
          style: tokens.textStyle(size: 12, mono: true, color: tokens.ink2),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(14, y - tp.height / 2));

      canvas.drawRect(Rect.fromLTWH(left, y - 5, trackW, 10), trackPaint);
      for (final (start, end) in times) {
        final sx = xOf(start);
        final fx = xOf(end ?? durationMs);
        canvas.drawRect(
          Rect.fromLTWH(sx, y - 5, math.max(2.0, fx - sx), 10),
          fillPaint,
        );
        if (end == null) {
          final arrow = Path()
            ..moveTo(fx, y - 9)
            ..lineTo(fx + 9, y)
            ..lineTo(fx, y + 9)
            ..close();
          canvas.drawPath(arrow, fillPaint);
        }
      }
    }

    final playX = xOf(currentMs);
    canvas.drawRect(
      Rect.fromLTWH(playX - 1.5, 4, 3, size.height - 8),
      Paint()..color = tokens.ink,
    );
  }

  @override
  bool shouldRepaint(_MacroTimelinePainter oldDelegate) =>
      oldDelegate.spans != spans ||
      oldDelegate.durationMs != durationMs ||
      oldDelegate.currentMs != currentMs ||
      oldDelegate.tokens != tokens;
}

/// Use the same callbacks and enabled states in both workspace styles.
class _MacroCommands extends StatelessWidget {
  const _MacroCommands({required this.children, required this.fluent, this.steps = false});
  final List<Widget> children;
  final bool fluent;
  final bool steps;

  @override
  Widget build(BuildContext context) {
    if (!fluent) {
      return Wrap(spacing: 8, runSpacing: 8,
          crossAxisAlignment: steps ? WrapCrossAlignment.start : WrapCrossAlignment.center,
          children: children);
    }
    final primary = <win.CommandBarItem>[];
    final secondary = <win.CommandBarItem>[];
    final picker = children.whereType<SizedBox>().firstOrNull;
    for (final command in children.whereType<ClassicButton>()) {
      final label = command.label;
      final action = command.key;
      final icon = switch (action) {
        const ValueKey('macro-copy') => win.FluentIcons.copy,
        const ValueKey('macro-delete') => win.FluentIcons.delete,
        const ValueKey('macro-import') => win.FluentIcons.open_folder_horizontal,
        const ValueKey('macro-backup') => win.FluentIcons.history,
        const ValueKey('macro-undo') => win.FluentIcons.undo,
        const ValueKey('macro-redo') => win.FluentIcons.redo,
        const ValueKey('macro-commands') => win.FluentIcons.code,
        _ => win.FluentIcons.add,
      };
      final more = picker != null && (action == const ValueKey('macro-backup') ||
          action == const ValueKey('macro-delete') || action == const ValueKey('macro-extract'));
      (more ? secondary : primary).add(win.CommandBarButton(
        icon: Icon(icon, size: 16),
        label: Text(label),
        onPressed: command.disabled || command.busy ? null : command.onTap,
      ));
    }
    if (!steps && picker == null) {
      return Wrap(
        alignment: WrapAlignment.center, spacing: 8, runSpacing: 8,
        children: children,
      );
    }
    final bar = win.CommandBarTheme(
      data: const win.CommandBarThemeData(padding: EdgeInsets.zero, decoration: BoxDecoration()),
      child: steps
          ? win.CommandBar(primaryItems: primary, overflowBehavior: win.CommandBarOverflowBehavior.wrap)
          : win.CommandBar(primaryItems: primary, secondaryItems: secondary),
    );
    if (picker == null) return bar;
    return LayoutBuilder(builder: (_, constraints) => constraints.maxWidth < 560
        ? Column(crossAxisAlignment: CrossAxisAlignment.start, children: [picker, bar])
        : Row(children: [picker, const SizedBox(width: 12), Expanded(child: bar)]));
  }
}

class _BindingFields extends StatelessWidget {
  const _BindingFields({required this.profile, required this.trigger});
  final Widget profile;
  final Widget trigger;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (_, constraints) => constraints.maxWidth >= 480
        ? Row(children: [
            Expanded(child: profile), const SizedBox(width: 8), Expanded(child: trigger),
          ])
        : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            profile, const SizedBox(height: 8), trigger,
          ]),
  );
}

class _ModifierActions extends StatelessWidget {
  const _ModifierActions({required this.fluent, required this.children});
  final bool fluent;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => fluent
      ? Wrap(runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: children)
      : Row(children: children);
}

class _ClassicScrubSlider extends StatelessWidget {
  const _ClassicScrubSlider({
    required this.value,
    required this.max,
    required this.onChanged,
  });

  final double value;
  final double max;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    final tokens = ClassicTokensScope.of(context);
    if (tokens.isFluent) {
      return win.Slider(value: value.clamp(0, max).toDouble(), max: max, onChanged: onChanged);
    }
    final ratio = (value / math.max(1.0, max)).clamp(0.0, 1.0);
    return LayoutBuilder(
      builder: (_, box) {
        void update(Offset local) {
          final r = (local.dx / math.max(1.0, box.maxWidth)).clamp(0.0, 1.0);
          onChanged(r * max);
        }

        return GestureDetector(
          onTapDown: (d) => update(d.localPosition),
          onHorizontalDragUpdate: (d) => update(d.localPosition),
          child: SizedBox(
            height: 22,
            child: Stack(
              alignment: Alignment.centerLeft,
              children: [
                Container(
                  height: 4,
                  decoration: BoxDecoration(
                    color: tokens.well2,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                FractionallySizedBox(
                  widthFactor: ratio,
                  child: Container(
                    height: 4,
                    decoration: BoxDecoration(
                      color: tokens.coral,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                Align(
                  alignment: Alignment(ratio * 2 - 1, 0),
                  child: Container(
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: tokens.coral,
                    ),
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
