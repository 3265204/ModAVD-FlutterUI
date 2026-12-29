import 'instance_state.dart';
import 'values.dart';

/// Only the small set of identifiers needed by the UI crosses the native bridge.
/// Neither an instance title nor the order of a response participates in identity.
typedef Workspace = ({String path, String id});
typedef DeviceId = ({String root, int index, String created});
typedef BootId = ({
  DeviceId device,
  String started,
  int millis,
  int pid,
  String serial,
});

enum NextError implements Exception {
  workspace,
  bundle,
  invalid,
  stale,
  busy,
  ports,
  notReady,
  window,
  timeout,
  unconfirmedStop,
  settings,
  game,
  wrongPackage,
  alreadyInstalled,
  apk,
  query,
  needsInstall,
  unsupported,
  export,
  exists,
  preferences,
  screen,
  failed;

  static NextError fromCode(Object? code) => switch (code) {
    'workspace' => workspace,
    'bundle' => bundle,
    'invalid' => invalid,
    'stale' || 'not_found' => stale,
    'busy' || 'locked' || 'starting' || 'stopping' => busy,
    'port_conflict' || 'port_in_use' || 'port_other_root' => ports,
    'not_ready' || 'precheck_failed' || 'insufficient_memory' => notReady,
    'display_unavailable' ||
    'untrusted_peer' ||
    'unsafe_rendezvous' ||
    'socket_path_too_long' ||
    'stale_session' ||
    'window_control_failed' => window,
    'timeout' => timeout,
    'app_launch_failed' || 'app_not_installed' => game,
    'package_mismatch' => wrongPackage,
    'package_already_installed' => alreadyInstalled,
    'apk' => apk,
    'unsupported' => unsupported,
    'export' => export,
    'exists' => exists,
    'preferences' => preferences,
    _ => failed,
  };
}

bool hasFlag(Json help, String command, String flag) =>
    rows(help['commands']).any(
      (c) =>
          c['name'] == command &&
          rows(c['options']).any(
            (o) =>
                o['flag'] is String &&
                (o['flag'] as String).split(RegExp(r'\s+')).first == flag,
          ),
    );

bool validSlot(Object? slot) =>
    slot is int && slot >= 0 && slot <= 9 && slot != 5;

final class NextInstance {
  NextInstance._(this.row, this.id);

  final Json row;
  final DeviceId id;
  int get index => id.index;
  String get slot => index.toString();
  bool get window => row['window'] == true;
  bool get running => row['running'] == true;
  String get serial => row['serial'] as String;
  BootId get boot => (
    device: id,
    started: row['started_at'] as String,
    millis: row['started_at_ms'] as int? ?? 0,
    pid: row['pid'] as int,
    serial: serial,
  );
  bool get supported =>
      id.created.isNotEmpty &&
      row['engine'] == 'next' &&
      row['name'] == 'mas_$slot' &&
      allowed(row, 'boot') &&
      obj(row['engine_caps'])['known'] == true;
  bool get idle => supported && val(row['busy']).isEmpty;
  PowerPhase get phase => powerState(row, const []).phase;
  bool get online =>
      idle &&
      phase.active &&
      boot.started.isNotEmpty &&
      boot.pid > 0 &&
      serial.isNotEmpty;
  bool get offline => idle && !running && phase == PowerPhase.offline;
  bool get failed => idle && !running && phase.creatingOutcome;
  bool get resumable => failed && allowed(row, 'resume');
  bool get editable => offline || online;
}

final class NextInventory {
  NextInventory._(this.root, this.instances, this.engine, this.plan);
  final Workspace root;
  final Map<int, NextInstance> instances;
  final Json engine;
  final Json plan;
  bool get canCreate =>
      engine['boot'] == true && engine['known'] == true && instances.length < 9;

  factory NextInventory.parse(Workspace root, Json data, Json births) {
    final raw = data['instances'];
    if (data['root'] != root.path || raw is! List || raw.length > 9) {
      throw NextError.invalid;
    }
    final instances = <int, NextInstance>{};
    for (final item in raw) {
      final row = obj(item);
      final index = row['index'];
      if (index is! int ||
          !validSlot(index) ||
          instances.containsKey(index) ||
          row['running'] is! bool ||
          row['window'] is! bool ||
          row['window'] == true && row['running'] != true ||
          row['serial'] is! String ||
          row['pid'] is! int ||
          row['started_at'] is! String ||
          row['started_at_ms'] != null && row['started_at_ms'] is! int ||
          row['status'] is! String ||
          row['name'] is! String) {
        throw NextError.invalid;
      }
      final birth = births['$index'];
      final id = (
        root: root.id,
        index: index,
        created: birth is String ? birth : '',
      );
      instances[index] = NextInstance._(row, id);
    }
    final engine = rows(
      data['engines'],
    ).where((e) => e['kind'] == 'next').singleOrNull;
    return NextInventory._(root, Map.unmodifiable(instances), engine ?? {}, {
      for (final key in [
        'adb_server_port',
        'script_adb_server_port',
        'port_base',
        'adb_exe',
      ])
        key: data[key],
    });
  }

  /// Do not lock the current visibility into an install. A user can close or
  /// detach the display without changing the boot or the recipient of the APK.
  NextInstance match(NextInstance expected, {bool allowWindowChange = false}) {
    final found = instances[expected.index];
    if (found == null ||
        !found.idle ||
        found.boot != expected.boot ||
        found.phase != expected.phase ||
        found.running != expected.running ||
        (!allowWindowChange && found.window != expected.window)) {
      throw NextError.stale;
    }
    return found;
  }
}

enum NextOperation {
  create,
  edit,
  resume,
  delete,
  start,
  open,
  stop,
  show,
  hide,
  detach,
  settings,
  screen,
  export,
  game,
  install,
  check,
  usage;

  bool get starts =>
      this == start || this == open || this == game || this == settings;
  bool get needsWindow =>
      this == open ||
      this == settings ||
      this == show ||
      this == hide ||
      this == detach;
}

enum NextNotice {
  done,
  nextBoot,
  cleaned,
  ready,
  drawn,
  drawTimeout,
  drawUnknown,
}

typedef MaaConnection = ({String path, String serial, BootId boot});

final class NextProfile {
  const NextProfile({
    required this.title,
    required this.cpu,
    required this.memory,
    required this.fps,
    required this.resolution,
    required this.orientation,
    this.dpi = 0,
    this.data = 0,
  });
  final String title, orientation;
  final int cpu, memory, fps, resolution, dpi, data;

  List<String> options([NextInstance? previous]) {
    if (title.trim().isEmpty ||
        title.contains(RegExp(r'[\x00-\x1f\x7f-\x9f\u2028\u2029]')) ||
        cpu <= 0 ||
        memory <= 0 ||
        fps <= 0 ||
        ![720, 1080].contains(resolution) ||
        !['landscape', 'portrait'].contains(orientation) ||
        dpi < 0 ||
        data < 0) {
      throw NextError.invalid;
    }
    final old = obj(previous?.row['config']);
    return [
      if (previous == null) '--data-gb=${data == 0 ? 'auto' : data}',
      if (title != previous?.row['title']) '--title=$title',
      if (cpu != old['cpu']) '--cpu=$cpu',
      if (memory != old['memory_mb']) '--memory=$memory',
      if (fps != old['fps']) '--fps=$fps',
      if (resolution != old['resolution']) '--resolution=$resolution',
      if (dpi != old['dpi_setting']) '--dpi=${dpi == 0 ? 'auto' : dpi}',
      if (orientation != old['orientation']) '--orientation=$orientation',
    ];
  }
}
