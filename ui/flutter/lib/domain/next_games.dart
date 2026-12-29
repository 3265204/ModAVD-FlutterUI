import 'values.dart';

typedef DeviceId = ({String root, int index, String created});

bool validSlot(Object? slot) =>
    slot is int && slot >= 0 && slot <= 9 && slot != 5;

/// Only these fixed mappings can enter the first-install route.
enum PlayCoverGame {
  arknights(
    'com.hypergryph.arknights',
    'com.hypergryph.arknights',
    'https://ak.hypergryph.com/',
  ),
  endfield(
    'com.hypergryph.endfield',
    'com.hypergryph.endfield',
    'https://endfield.hypergryph.com/',
  ),
  reverse(
    'com.bluepoch.m.reverse1999',
    'com.shenlan.m.reverse1999',
    'https://re.bluepoch.com/',
  );

  const PlayCoverGame(this.bundle, this.package, this.website);
  final String bundle, package, website;

  static List<PlayCoverGame> detected(Iterable<String> bundles) =>
      values.where((g) => bundles.contains(g.bundle)).toList();
}

/// Mirrors ModAVDManager internal/emu/appctl.ParseAppTarget, including
/// the different rule for a class segment starting with an underscore.
bool validGameTarget(String target) {
  final parts = target.split('/');
  bool segments(String value, RegExp rule) =>
      value.isNotEmpty &&
      value.length <= 255 &&
      value.split('.').every(rule.hasMatch);
  if (parts.length > 2 ||
      !parts.first.contains('.') ||
      !segments(parts.first, RegExp(r'^[a-zA-Z][a-zA-Z0-9_]*$'))) {
    return false;
  }
  if (parts.length == 1) return true;
  final activity = parts.last;
  return activity.length <= 255 &&
      segments(
        activity.startsWith('.') ? activity.substring(1) : activity,
        RegExp(r'^[a-zA-Z_][a-zA-Z0-9_]*$'),
      );
}

bool validGameLabel(String label) =>
    label.trim().isNotEmpty &&
    label.length <= 80 &&
    !RegExp(r'[\x00-\x1f\x7f-\x9f\u2028-\u202e\u2066-\u2069]').hasMatch(label);

final class GameShortcut {
  const GameShortcut(
    this.device,
    this.target,
    this.label, {
    this.window = true,
  });
  final bool window;
  final DeviceId device;
  final String target, label;

  Json toJson() => {
    'root': device.root,
    'slot': device.index,
    'createdAt': device.created,
    'target': target,
    'label': label,
    'window': window,
  };

  static GameShortcut? parse(Json entry) {
    final root = entry['root'],
        slot = entry['slot'],
        birth = entry['createdAt'];
    final target = entry['target'], label = entry['label'];
    if (root is! String ||
        root.isEmpty ||
        slot is! int ||
        !validSlot(slot) ||
        target is! String ||
        !validGameTarget(target) ||
        label is! String ||
        !validGameLabel(label)) {
      return null;
    }
    // Never attach a legacy entry lacking a birth time to a reused slot.
    return GameShortcut(
      (root: root, index: slot, created: birth is String ? birth : ''),
      target,
      label,
      window: entry['window'] != false,
    );
  }

  bool belongsTo(DeviceId item) => device.created.isNotEmpty && device == item;
  bool orphaned(Iterable<Json> instances) {
    final row = instances.where((x) => x['index'] == device.index).firstOrNull;
    // An older manager may omit created_at. A missing value alone is
    // insufficient evidence that the instance has been replaced.
    return row == null ||
        device.created.isEmpty ||
        (val(row['created_at']).isNotEmpty &&
            row['created_at'] != device.created);
  }

  bool sameAs(GameShortcut other) =>
      target == other.target && device == other.device;
}

/// A separate install is always an explicit choice. A detected iOS bundle
/// by itself never authorizes installing or launching another client.
final class GameRequest {
  GameRequest.existing(this.target, this.label, {required this.window})
    : source = null,
      apk = null {
    if (!validGameLabel(label) || !validGameTarget(target)) {
      throw const FormatException('Invalid game request');
    }
  }
  GameRequest.separate(
    PlayCoverGame game,
    this.label, {
    required bool consent,
    required this.window,
    this.apk,
  }) : source = game,
       target = game.package {
    if (!consent || !validGameLabel(label)) {
      throw const FormatException('Invalid game request');
    }
  }
  final PlayCoverGame? source;
  final String target, label;
  final String? apk;
  final bool window;
  String get package => target.split('/').first;
}
