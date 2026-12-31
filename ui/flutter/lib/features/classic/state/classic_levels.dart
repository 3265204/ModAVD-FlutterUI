import '../../../domain/values.dart';
import '../../../l10n/generated/app_localizations.dart';
import 'classic_edits.dart';
import 'classic_engine_caps.dart';

class ClassicOptionItem {
  const ClassicOptionItem({
    required this.value,
    required this.label,
    this.badge = '',
  });

  final int value;
  final String label;
  final String badge;
}

class ClassicOptionGroup {
  const ClassicOptionGroup({
    this.label = '',
    required this.options,
  });

  final String label;
  final List<ClassicOptionItem> options;
}

/// Exact 1:1 port of `internal/ui/web/js/levels.js`.
abstract final class ClassicLevels {
  static const List<int> _mem = [3072, 4096, 5120, 6144, 8192];
  static const List<int> _cpu = [2, 4, 6];
  static const List<int> _fps = [15, 30, 60];
  static const List<int> _dpi = [160, 240, 280, 320, 400, 480];

  static List<(String, String)> get resolutions {
    final keys = ClassicEditsStore.dpiOf.keys.toList()..sort();
    return [for (final n in keys) ('$n', '${n}p')];
  }

  static List<(String, String)> directions(AppLocalizations l10n) => [
        ('landscape', l10n.clSetLand),
        ('portrait', l10n.clSetPort),
      ];

  static List<int> _upTo(int from, int to, int step) => [
        for (var v = from; v <= to; v += step) v,
      ];

  static bool _isRange(Json? caps, String name) =>
      caps?['min_$name'] is int && caps?['max_$name'] is int;

  static List<int> choicesOf(Json inst, String key) {
    final caps = ClassicEngineCaps.engineCapsOf(inst);
    final isNext = inst['engine'] == 'next' &&
        _isRange(caps, 'cpu') &&
        _isRange(caps, 'memory_mb') &&
        _isRange(caps, 'fps');
    if (key == 'cpu') {
      return isNext
          ? _upTo(caps!['min_cpu'] as int, caps['max_cpu'] as int, 1)
          : _cpu;
    }
    if (key == 'fps') {
      final list = caps?['fps_choices'];
      if (isNext && list is List && list.whereType<int>().isNotEmpty) {
        return list.whereType<int>().toList();
      }
      return _fps;
    }
    if (!isNext) {
      final list = caps?['memory_choices'];
      if (list is List && list.whereType<int>().isNotEmpty) {
        return list.whereType<int>().toList();
      }
      return _mem;
    }
    final minM = caps!['min_memory_mb'] as int;
    final maxM = caps['max_memory_mb'] as int;
    return {..._upTo(minM, maxM, 512), maxM}.toList();
  }

  static bool allows(Json inst, String key, Object? value) {
    if (key == 'dpi') return value is int && _dpi.contains(value);
    if (key != 'memory_mb' && key != 'cpu' && key != 'fps') return true;
    return value is int && choicesOf(inst, key).contains(value);
  }

  static String _textFor(AppLocalizations l10n, String key, int n) =>
      switch (key) {
        'memory_mb' => n % 512 != 0
            ? '$n MB'
            : '${n % 1024 != 0 ? (n / 1024).toStringAsFixed(1) : (n ~/ 1024)} GB',
        'cpu' => l10n.clUnitCore(n),
        'fps' => l10n.clUnitFps(n),
        _ => '$n',
      };

  static List<ClassicOptionGroup> groupsOf(
    AppLocalizations l10n,
    List<Json> insts,
    String key,
    int? now,
  ) {
    if (insts.isEmpty) return const [];
    var common = choicesOf(insts.first, key);
    for (final inst in insts.skip(1)) {
      final c = choicesOf(inst, key);
      common = common.where(c.contains).toList();
    }
    final rawSet = <int>{
      ...common,
      if (insts.length == 1)
        if (ClassicEditsStore.saved(insts.first, key) case final int s) s,
      ?now,
    };
    final values = rawSet.toList()..sort();

    ClassicOptionItem option(int n) {
      final isDef = insts.every(
        (inst) => n == ClassicEditsStore.defaultOf(inst, key),
      );
      return ClassicOptionItem(
        value: n,
        label: _textFor(l10n, key, n),
        badge: isDef ? l10n.clUnitDef : '',
      );
    }

    ClassicOptionGroup part(String text, bool Function(int) pred) =>
        ClassicOptionGroup(
          label: text,
          options: [for (final n in values.where(pred)) option(n)],
        );

    if (key == 'memory_mb' && insts.every((inst) => inst['engine'] == 'next')) {
      return [
        part(l10n.clUnitMemLow, (n) => n < 4096),
        part(l10n.clUnitMemStd, (n) => n >= 4096),
      ].where((g) => g.options.isNotEmpty).toList();
    }
    if (key == 'fps' && values.length > 6) {
      return [
        part(l10n.clUnitStd, (n) => n <= 60),
        part(l10n.clUnitHigh, (n) => n > 60),
      ].where((g) => g.options.isNotEmpty).toList();
    }
    return [
      ClassicOptionGroup(
        options: [for (final n in values) option(n)],
      ),
    ];
  }

  static List<ClassicOptionGroup> densities(int? now, {Json? inst}) {
    final values = <int>{
      ..._dpi,
      if (inst != null)
        if (ClassicEditsStore.saved(inst, 'dpi') case final int s) s,
      ?now,
    }.toList()
      ..sort();
    return [
      ClassicOptionGroup(
        options: [
          for (final n in values) ClassicOptionItem(value: n, label: '$n'),
        ],
      ),
    ];
  }
}
