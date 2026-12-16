import '../../backend.dart';

/// One immutable source selection, used for both license review and fetch.
/// Re-reading the settings after accepting could switch mirror or terms.
final class ComponentSource {
  ComponentSource._(this.id, Iterable<String> urls)
    : mirrors = List.unmodifiable(urls);
  final String id;
  final List<String> mirrors;

  static ComponentSource? read(Json value) {
    final id = value['source'];
    if (id is! String || id.trim().isEmpty) return null;
    if (id != 'custom') return ComponentSource._(id, const []);
    final urls = value['mirror_urls'];
    if (urls is! List ||
        urls.isEmpty ||
        urls.any((url) => url is! String || url.trim().isEmpty)) {
      return null;
    }
    return ComponentSource._(id, urls.cast<String>());
  }

  Json get query => {'source': id, if (id == 'custom') 'mirror_urls': mirrors};
}

final class ComponentPlan {
  const ComponentPlan._({
    required this.source,
    required this.engine,
    required this.play,
    required this.terms,
    required this.licenseSource,
    required this.digest,
  });
  final ComponentSource source;
  final String engine;
  final bool play;
  final String terms, licenseSource, digest;

  static Future<ComponentPlan?> review(
    Backend backend, {
    required String engine,
    required bool play,
    required bool Function() current,
  }) async {
    if (!current()) return null;
    final source = ComponentSource.read(
      await backend.get('/components/source'),
    );
    if (!current() || source == null) return null;
    final license = await backend.get('/components/license', source.query);
    if (!current()) return null;
    final terms = license['license'];
    final digest = license['license_sha256'];
    if (terms is! String ||
        terms.trim().isEmpty ||
        digest is! String ||
        !RegExp(r'^[a-fA-F0-9]{64}$').hasMatch(digest)) {
      return null;
    }
    return ComponentPlan._(
      source: source,
      engine: engine,
      play: play,
      terms: terms,
      licenseSource: val(license['license_source']),
      digest: digest,
    );
  }

  /// Only the affirmative dialog result is permitted to invoke this.
  Json acceptedBody() => {
    ...source.query,
    'license_sha256': digest,
    'accept_license': true,
    'engine': engine,
    'play_store': play,
  };
}
