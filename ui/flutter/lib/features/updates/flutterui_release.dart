import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:http/io_client.dart';

import '../../domain/values.dart';

typedef FlutterUiRelease = ({
  String tag,
  String version,
  String url,
  bool prerelease,
});

/// Lightweight checker for standalone ModAVD-FlutterUI GitHub Releases,
/// separate from the upstream ModAVDManager package updater (`/api/update`).
abstract final class FlutterUiUpdater {
  static final Uri releasesApi = Uri.parse(
    'https://api.github.com/repos/ModAVD/ModAVD-FlutterUI/releases?per_page=10',
  );
  static const String releasesPageUrl =
      'https://github.com/ModAVD/ModAVD-FlutterUI/releases';

  /// Compares two semantic-ish version strings (ignoring leading `v` and any
  /// build metadata after `+`). Returns > 0 when [latest] is newer than
  /// [current].
  static int compareVersions(String latest, String current) {
    final a = _parseVersion(latest);
    final b = _parseVersion(current);
    final coreLen = a.core.length > b.core.length
        ? a.core.length
        : b.core.length;
    for (var i = 0; i < coreLen; i++) {
      final av = i < a.core.length ? a.core[i] : 0;
      final bv = i < b.core.length ? b.core[i] : 0;
      if (av != bv) return av.compareTo(bv);
    }
    if (a.pre.isEmpty && b.pre.isEmpty) return 0;
    if (a.pre.isEmpty) return 1; // stable > prerelease
    if (b.pre.isEmpty) return -1;
    final preLen = a.pre.length > b.pre.length ? a.pre.length : b.pre.length;
    for (var i = 0; i < preLen; i++) {
      if (i >= a.pre.length) return -1;
      if (i >= b.pre.length) return 1;
      final ap = a.pre[i];
      final bp = b.pre[i];
      final ai = int.tryParse(ap);
      final bi = int.tryParse(bp);
      if (ai != null && bi != null) {
        if (ai != bi) return ai.compareTo(bi);
      } else if (ap != bp) {
        return ap.compareTo(bp);
      }
    }
    return 0;
  }

  static ({List<int> core, List<String> pre}) _parseVersion(String raw) {
    var clean = raw.trim();
    if (clean.startsWith('v') || clean.startsWith('V')) {
      clean = clean.substring(1);
    }
    final plus = clean.indexOf('+');
    if (plus >= 0) clean = clean.substring(0, plus);
    final dash = clean.indexOf('-');
    final coreStr = dash >= 0 ? clean.substring(0, dash) : clean;
    final preStr = dash >= 0 ? clean.substring(dash + 1) : '';
    final core = coreStr
        .split('.')
        .map((part) => int.tryParse(part) ?? 0)
        .toList(growable: false);
    final pre = preStr.isEmpty
        ? const <String>[]
        : preStr.split('.').where((p) => p.isNotEmpty).toList(growable: false);
    return (core: core, pre: pre);
  }

  static FlutterUiRelease? pickLatest(
    List<dynamic> releases, {
    bool includePrerelease = true,
  }) {
    FlutterUiRelease? best;
    for (final entry in releases) {
      if (entry is! Map) continue;
      if (entry['draft'] == true) continue;
      final prerelease = entry['prerelease'] == true;
      if (prerelease && !includePrerelease) continue;
      final tag = val(entry['tag_name']);
      if (tag.isEmpty || tag.startsWith('package-linux-x64-')) continue;
      final version = tag.startsWith('v') || tag.startsWith('V')
          ? tag.substring(1)
          : tag;
      final url = val(entry['html_url'], releasesPageUrl);
      final candidate = (
        tag: tag,
        version: version,
        url: url.startsWith('https://github.com/ModAVD/ModAVD-FlutterUI/')
            ? url
            : releasesPageUrl,
        prerelease: prerelease,
      );
      if (best == null || compareVersions(candidate.version, best.version) > 0) {
        best = candidate;
      }
    }
    return best;
  }

  static Future<FlutterUiRelease?> checkLatest({http.Client? client}) async {
    final ownClient = client == null;
    final httpClient =
        client ??
        IOClient(
          HttpClient()
            ..connectionTimeout = const Duration(seconds: 8)
            ..idleTimeout = const Duration(seconds: 10),
        );
    try {
      final response = await httpClient
          .get(
            releasesApi,
            headers: const {
              'Accept': 'application/vnd.github+json',
              'User-Agent': 'ModAVD-FlutterUI',
            },
          )
          .timeout(const Duration(seconds: 12));
      if (response.statusCode != 200) {
        throw HttpException('HTTP ${response.statusCode}');
      }
      final decoded = jsonDecode(response.body);
      if (decoded is! List) return null;
      return pickLatest(decoded);
    } finally {
      if (ownClient) httpClient.close();
    }
  }
}
