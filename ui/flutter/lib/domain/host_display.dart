import 'values.dart';

const hostSuperResolutionTargets = ['1080p', '1440p', '2160p'];
const hostFrameGenerationBackends = ['fsr', 'nvof', 'xess', 'dlss'];

Set<String> _verifiedTargets(Json config) => {
  for (final value in hostSuperResolutionTargets)
    if (config['host_super_resolution_available'] == true &&
        config['host_super_resolution_targets'] is List &&
        (config['host_super_resolution_targets'] as List).contains(value))
      value,
};

Set<int> _multipliers(Object? raw) => {
  for (final value in (raw is List ? raw : const []))
    if (value is int && value >= 2) value,
};

Map<String, Set<int>> _verifiedMultipliersByBackend(Json config) {
  if (config['host_frame_generation_available'] != true ||
      config['host_frame_generation_backends'] is! List) {
    return const {};
  }
  final available = config['host_frame_generation_backends'] as List;
  final hasMap = config.containsKey(
    'host_frame_generation_multipliers_by_backend',
  );
  final map = obj(config['host_frame_generation_multipliers_by_backend']);
  return {
    for (final backend in hostFrameGenerationBackends)
      if (available.contains(backend))
        if (hasMap && map[backend] is List)
          backend: Set.unmodifiable(_multipliers(map[backend]))
        else if (!hasMap && backend == config['host_frame_generation_backend'])
          backend: Set.unmodifiable(
            _multipliers(config['host_frame_generation_multipliers']),
          ),
  };
}

/// A per-instance display draft. Guest resolution is deliberately not part of
/// the contract. Old managers do not advertise either capability, so editing
/// other settings never manufactures new writes for them.
final class HostDisplayDraft {
  HostDisplayDraft._(
    this._originalResolution,
    this.resolutionTargets,
    this._originalBackend,
    this._originalMultiplier,
    this._multipliersByBackend,
  ) : _resolution = _originalResolution,
      _selectedBackend = _originalBackend,
      _multiplier = _originalMultiplier;

  factory HostDisplayDraft.from(Json row) {
    final config = obj(row['config']);
    if (row['engine'] != 'next') {
      return HostDisplayDraft._(null, const {}, null, 2, const {});
    }
    final resolution = config['host_super_resolution'];
    final backend = config['host_frame_generation_backend'];
    final multiplier = config['host_frame_generation_multiplier'];
    return HostDisplayDraft._(
      resolution == 'off' || hostSuperResolutionTargets.contains(resolution)
          ? resolution as String
          : null,
      Set.unmodifiable(_verifiedTargets(config)),
      backend == 'off' || hostFrameGenerationBackends.contains(backend)
          ? backend as String
          : null,
      multiplier is int && multiplier >= 2 ? multiplier : 2,
      Map.unmodifiable(_verifiedMultipliersByBackend(config)),
    );
  }

  final String? _originalResolution, _originalBackend;
  final int _originalMultiplier;
  final Set<String> resolutionTargets;
  final Map<String, Set<int>> _multipliersByBackend;
  String? _resolution, _selectedBackend;
  int _multiplier;

  String? get shownResolution =>
      _originalResolution != null &&
          (_originalResolution != 'off' || resolutionTargets.isNotEmpty)
      ? _resolution
      : null;

  void selectResolution(String value) {
    if (shownResolution != null &&
        (value == 'off' || resolutionTargets.contains(value))) {
      _resolution = value;
    }
  }

  Set<int> multiplierTargets(String? selectedBackend) =>
      _multipliersByBackend[selectedBackend] ?? const {};

  int _defaultMultiplier(String? backend, Set<int> options) =>
      backend == 'nvof' && options.isNotEmpty
      ? options.reduce((a, b) => a > b ? a : b)
      : options.contains(2) || options.isEmpty
      ? 2
      : options.reduce((a, b) => a < b ? a : b);

  // Do not carry a multiplier between different providers. Returning to the
  // saved provider restores the saved value, so a cancelled switch is clean.
  void selectBackend(String? selectedBackend) {
    if (selectedBackend == _selectedBackend) return;
    _selectedBackend = selectedBackend;
    final options = multiplierTargets(selectedBackend);
    _multiplier = selectedBackend == _originalBackend
        ? _originalMultiplier
        : _defaultMultiplier(selectedBackend, options);
  }

  int _valueFor(String? selectedBackend) => _selectedBackend == selectedBackend
      ? _multiplier
      : selectedBackend == _originalBackend
      ? _originalMultiplier
      : _defaultMultiplier(selectedBackend, multiplierTargets(selectedBackend));

  // A single verified mode (normally 2x) has nothing for the user to select.
  // The old flat capability list is bound exclusively to the saved provider.
  int? shownMultiplier(String? selectedBackend) =>
      multiplierTargets(selectedBackend).length > 1
      ? _valueFor(selectedBackend)
      : null;

  void selectMultiplier(String? selectedBackend, int value) {
    if (shownMultiplier(selectedBackend) != null &&
        multiplierTargets(selectedBackend).contains(value)) {
      selectBackend(selectedBackend);
      _multiplier = value;
    }
  }

  Json changes(String? selectedBackend) {
    final options = multiplierTargets(selectedBackend);
    final value = _valueFor(selectedBackend);
    return {
      if (shownResolution != null && _resolution != _originalResolution)
        'host_super_resolution': _resolution,
      // Pair the multiplier with a provider switch even when both were 2x.
      // The manager validates this transaction against the destination SDK.
      if (options.contains(value) &&
          (selectedBackend != _originalBackend || value != _originalMultiplier))
        'host_frame_generation_multiplier': value,
    };
  }
}

Record hostResolutionConflictValue(Json config) => (
  config['host_super_resolution'],
  config['host_super_resolution_available'] == true,
  _verifiedTargets(config).join(','),
);

Record hostMultiplierConflictValue(Json config) {
  // Canonical order and by-value comparison, including every advertised
  // provider, not just the provider originally saved in the instance.
  final map = _verifiedMultipliersByBackend(config);
  final options = [
    for (final backend in hostFrameGenerationBackends)
      if (map.containsKey(backend))
        '$backend:${(map[backend]!.toList()..sort()).join(',')}',
  ].join(';');
  return (
    config['host_frame_generation_multiplier'],
    config['host_frame_generation_backend'],
    config['host_frame_generation_available'],
    options,
  );
}
