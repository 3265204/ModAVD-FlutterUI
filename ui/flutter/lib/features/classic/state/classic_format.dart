import '../../../domain/values.dart';
import '../../../l10n/generated/app_localizations.dart';

/// Exact 1:1 port of `internal/ui/web/js/format.js` and `i18n.js` punctuation
/// helpers for Classic UI.
abstract final class ClassicFormat {
  static bool _isEn(AppLocalizations l10n) => l10n.localeName.startsWith('en');

  static String comma(AppLocalizations l10n) => _isEn(l10n) ? ', ' : '，';
  static String stop(AppLocalizations l10n) => _isEn(l10n) ? '.' : '。';
  static String enumComma(AppLocalizations l10n) => _isEn(l10n) ? ', ' : '、';
  static String colon(AppLocalizations l10n) => _isEn(l10n) ? ': ' : '：';
  static String gap(AppLocalizations l10n) => _isEn(l10n) ? ' ' : '';
  static String quote(AppLocalizations l10n, String s) =>
      _isEn(l10n) ? '“$s”' : '「$s」';
  static String cap(AppLocalizations l10n, String s) {
    final trimmed = s.trim();
    if (!_isEn(l10n) || trimmed.isEmpty) return s;
    return trimmed[0].toUpperCase() + trimmed.substring(1);
  }

  static String jobKindLabel(AppLocalizations l10n, String kind) =>
      switch (kind) {
        'export-instance' => l10n.clJobExportInstance,
        'import-instance' => l10n.clJobImportInstance,
        'import-game' => l10n.clJobImportGame,
        'start' => l10n.clJobStart,
        'stop' => l10n.clJobStop,
        'install' => l10n.clJobInstall,
        'create' => l10n.clJobCreate,
        'components' => l10n.clJobComponents,
        'collect-info' => l10n.clJobCollectInfo,
        'disk-compact' => l10n.clJobDiskCompact,
        'disk-reclaim' => l10n.clJobDiskReclaim,
        'clone' => l10n.clJobClone,
        'app-root' => l10n.clJobAppRoot,
        'playstore-install' => l10n.clJobPlayInstall,
        'playstore-uninstall' => l10n.clJobPlayUninstall,
        'playstore-import' => l10n.clJobPlayImport,
        'ksu-install' => l10n.clJobKsuInstall,
        'ksu-uninstall' => l10n.clJobKsuUninstall,
        'ksu-import' => l10n.clJobKsuImport,
        'ksu-module-install' => l10n.clJobKsuModInstall,
        'ksu-module-remove' => l10n.clJobKsuModRemove,
        'framegen-fetch' => l10n.clJobFramegenFetch,
        'bridge-restore' => l10n.clJobBridgeRestore,
        'gles32-on' || 'gles32-off' => l10n.clJobGles32,
        'update' => l10n.clJobUpdate,
        _ => kind,
      };

  static String fmtMem(num? mb, [String unit = ' GB']) {
    if (mb == null || mb <= 0) return '—';
    final gb = mb / 1024;
    final numText =
        (mb % 1024 != 0) ? gb.toStringAsFixed(1) : gb.round().toString();
    return '$numText$unit';
  }

  static String ownTitle(Json? inst) {
    if (inst == null) return '';
    final title = val(inst['title']).trim();
    final name = val(inst['name']);
    return title.isNotEmpty && title != name ? title : '';
  }

  static String defaultName(int i) => 'emu-$i';

  static String label(Json? inst) {
    if (inst == null) return '';
    final own = ownTitle(inst);
    if (own.isNotEmpty) return own;
    final idx = inst['index'];
    return defaultName(idx is int ? idx : 0);
  }

  static String quoted(AppLocalizations l10n, Json? inst, int i) =>
      quote(l10n, inst != null ? label(inst) : defaultName(i));

  static int? parseTimeMs(Object? s) {
    if (s is int) return s;
    if (s is! String || s.isEmpty) return null;
    return DateTime.tryParse(s)?.millisecondsSinceEpoch;
  }

  static String clock(Object? s, {DateTime? now}) {
    final ms = s is num ? s.round() : parseTimeMs(s);
    if (ms == null) return '';
    final d = DateTime.fromMillisecondsSinceEpoch(ms);
    final ref = now ?? DateTime.now();
    String pad2(int n) => n.toString().padLeft(2, '0');
    final hms = '${pad2(d.hour)}:${pad2(d.minute)}:${pad2(d.second)}';
    if (d.year == ref.year && d.month == ref.month && d.day == ref.day) {
      return hms;
    }
    return '${pad2(d.month)}-${pad2(d.day)} $hms';
  }

  static String dur(AppLocalizations l10n, num sec) {
    final sTotal = sec.isFinite ? sec.round().clamp(0, 1 << 30) : 0;
    if (sTotal < 60) return l10n.clDurSec(sTotal);
    final m = sTotal ~/ 60;
    final s = sTotal % 60;
    if (m < 60) {
      return s > 0 ? l10n.clDurMinSec(m, s) : l10n.clDurMin(m);
    }
    return l10n.clDurHourMin(m ~/ 60, m % 60);
  }

  static String fmtBytes(num? n) {
    if (n == null || n.isNaN || n < 0) return '—';
    const gb = 1024 * 1024 * 1024;
    const mb = 1024 * 1024;
    const kb = 1024;
    if (n >= gb) return '${(n / gb).toStringAsFixed(1)} GB';
    if (n >= mb) return '${(n / mb).round()} MB';
    if (n >= kb) return '${(n / kb).round()} KB';
    return '${n.round()} B';
  }

  static String shortBytes(num? n) => fmtBytes(n).replaceFirst('.0 ', ' ');

  static String stripInst(String? msg) {
    final raw = msg ?? '';
    final stripped = raw.replaceFirst(
      RegExp(r"^(?:实例|Instance)\s*\d+\s*(?:的|'s|[:：])?\s*", caseSensitive: false),
      '',
    );
    if (stripped != raw &&
        stripped.isNotEmpty &&
        RegExp(r'^[a-z]').hasMatch(stripped)) {
      return stripped[0].toUpperCase() + stripped.substring(1);
    }
    return stripped;
  }

  static double? pct(Json? p) {
    if (p == null) return null;
    final total = p['total'];
    final done = p['done'];
    if (total is! num || total <= 0 || done is! num) return null;
    return ((done / total) * 100.0).clamp(0.0, 100.0);
  }

  static String cfgText(
    AppLocalizations l10n,
    Json? cfg,
    Json? space, {
    bool full = false,
  }) {
    final c = cfg ?? const <String, dynamic>{};
    final cpuStr = c['cpu'] is num && (c['cpu'] as num) > 0
        ? '${c['cpu']}'
        : '—';
    final memStr = fmtMem(c['memory_mb'] as num?, '');
    final fpsStr = c['fps_invalid'] == true
        ? '—'
        : (c['fps'] is num && (c['fps'] as num) > 0 ? '${c['fps']}' : '—');
    final parts = <String>[
      l10n.clCardCfg(cpuStr, memStr, fpsStr),
    ];
    if (full && c['data_disk_mode'] == 'manual') {
      final gb = c['data_partition_gb'];
      parts.add(l10n.clCardLimit(gb != null ? '$gb' : '—'));
    }
    final hostBytes = space?['host_bytes'];
    if (hostBytes is num && hostBytes >= 0) {
      parts.add(l10n.clCardDisk(shortBytes(hostBytes)));
    }
    return parts.join(' · ');
  }

  static bool softwareSetting(Json inst) =>
      inst['engine'] == 'next' &&
      val(inst['gpu_mode']).trim().toLowerCase() == 'software';

  static String driveOf(String? dir) {
    final m = RegExp(r'^([A-Za-z]):').firstMatch(dir ?? '');
    return m == null ? '' : m.group(1)!.toUpperCase();
  }
}
