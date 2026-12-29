import 'next_workspace.dart';
import 'values.dart';

/// Neither source files nor website content supplies command arguments.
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
  const GameShortcut(this.device, this.target, this.label);
  final DeviceId device;
  final String target, label;

  Json toJson() => {
    'root': device.root,
    'slot': device.index,
    'createdAt': device.created,
    'target': target,
    'label': label,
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
    );
  }

  bool staleIn(NextInventory inventory) =>
      inventory.root.id == device.root &&
      (device.created.isEmpty ||
          inventory.instances[device.index]?.id != device);

  bool belongsTo(NextInstance item) =>
      device.created.isNotEmpty && device == item.id;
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
      throw NextError.invalid;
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
    if (!consent || !validGameLabel(label)) throw NextError.invalid;
  }
  final PlayCoverGame? source;
  final String target, label;
  final String? apk;
  final bool window;
  String get package => target.split('/').first;
}

// Only a validated package (never an activity, a title or a path) reaches
// this fixed guest query. An absent package can return 0 or 1 on Android.
String queryPackage(String package) {
  if (!validGameTarget(package) || package.contains('/')) {
    throw NextError.invalid;
  }
  return 'pm path --user 0 $package 2>&1; echo modavd-path:\$?';
}

bool packagePresent(Json result) {
  if (result['exit_code'] != 0 || result['output'] is! String) {
    throw NextError.query;
  }
  final lines = (result['output'] as String)
      .replaceAll('\r\n', '\n')
      .split('\n');
  if (lines.last.isEmpty) lines.removeLast();
  if (lines.isEmpty) throw NextError.query;
  final marker = lines.removeLast();
  if (lines.isEmpty &&
      (marker == 'modavd-path:1' || marker == 'modavd-path:0')) {
    return false;
  }
  if (marker == 'modavd-path:0' &&
      lines.isNotEmpty &&
      lines.every(RegExp(r'^package:/[^\r\n\x00]+\.apk$').hasMatch)) {
    return true;
  }
  throw NextError.query;
}
