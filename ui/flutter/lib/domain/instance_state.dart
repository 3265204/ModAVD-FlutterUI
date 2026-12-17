import 'jobs.dart';
import 'values.dart';

bool allowed(Json item, String name) {
  if (item['engine_caps'] == null) {
    return (item['engine'] ?? 'classic') == 'classic';
  }
  final cap = obj(item['engine_caps']);
  if (cap['known'] == false) return false;
  if (name == 'known') return true;
  if (name == 'compact' || name == 'grow') {
    return obj(cap['disk'])[name] == true;
  }
  return cap[name] == true;
}

/// A missing or disabled capability keeps the editor compatible with older
/// managers and hides this Windows Next-only setting on other engines.
bool? smartMemorySetting(Json item) =>
    item['engine'] == 'next' && allowed(item, 'smart_memory_optimization')
    ? obj(item['config'])['smart_memory_optimization'] == true
    : null;

enum PowerPhase {
  offline,
  starting,
  online,
  stopping,
  failed,
  createFailed,
  createCanceled,
  creating,
  unknown;

  bool get changing => [starting, stopping, creating].contains(this);
  bool get creatingOutcome => this == createFailed || this == createCanceled;
  bool get problem => this == failed || creatingOutcome;
  bool get active => this == online;
}

typedef InstancePower = ({PowerPhase phase, double? progress});

/// Stable Go progress.step values; display text is not machine input.
enum InstanceStage {
  queued,
  create,
  launch,
  boot,
  tune,
  ime,
  firstBoot,
  vulkanFix,
  setup,
  createStop,
  stop,
  done,
  unknown;

  static InstanceStage parse(Object? step) => switch (step) {
    'queued' => queued,
    'create' => create,
    'launch' => launch,
    'boot' => boot,
    'tune' => tune,
    'ime' => ime,
    'first_boot' => firstBoot,
    'vulkan_fix' => vulkanFix,
    'setup' => setup,
    'create_stop' => createStop,
    'stop' => stop,
    'done' => done,
    _ => unknown,
  };
}

typedef InstanceActivity = ({
  String message,
  InstanceStage stage,
  PowerPhase phase,
  String? taskId,
  int? percent,
  bool failed,
});

InstancePower powerState(Json row, List<Json> jobs) {
  final task = JobLedger.latest(jobs, row['index'], const {
    'start',
    'stop',
    'create',
    'resume',
    'resume-create',
    'create-resume',
  });
  final working = task?['state'] == 'running';
  final createInterrupted =
      task?['state'] == 'canceled' &&
      const {
        'create',
        'resume',
        'resume-create',
        'create-resume',
      }.contains(task?['kind']);
  final stopInterrupted =
      task?['kind'] == 'stop' &&
      task?['state'] == 'done' &&
      obj(task?['result'])['interrupted_create'] == true;
  final backendStatus = row['status'], busy = row['busy'];
  final kind = task?['kind'];
  final num? percent = switch (backendStatus) {
    'creating' =>
      row['creation_progress'] is num ? row['creation_progress'] as num : null,
    'starting' =>
      row['setup_progress'] is num ? row['setup_progress'] as num : null,
    _ => null,
  };
  final p = obj(task?['progress']);
  final done = p['done'], total = p['total'];
  double? progress;
  if (working &&
      p['step'] != 'queued' &&
      done is num &&
      total is num &&
      total > 0) {
    progress = (done / total).clamp(0.0, 1.0);
  } else if (percent != null && percent > 0) {
    progress = (percent / 100).clamp(0.0, 1.0);
  }

  final phase = switch ((backendStatus, busy, working ? kind : null)) {
    (_, 'stopping', _) || (_, _, 'stop') => PowerPhase.stopping,
    ('creating', _, _) ||
    (
      _,
      _,
      'create' || 'resume' || 'resume-create' || 'create-resume',
    ) => PowerPhase.creating,
    ('starting', _, _) ||
    (_, 'starting' || 'bridging', _) ||
    (_, _, 'start') => PowerPhase.starting,
    ('create_failed', _, _) when createInterrupted || stopInterrupted =>
      PowerPhase.createCanceled,
    ('create_failed', _, _) => PowerPhase.createFailed,
    ('online', _, _) when row['running'] == true && row['booted'] == true =>
      PowerPhase.online,
    ('online', _, _) when row['running'] == true => PowerPhase.starting,
    ('offline', _, _) when kind == 'start' && task?['state'] == 'failed' =>
      PowerPhase.failed,
    ('offline', _, _) => PowerPhase.offline,
    _ => PowerPhase.unknown,
  };
  return (phase: phase, progress: phase.changing ? progress : null);
}

InstanceActivity? activityForInstance(
  Json row,
  InstancePower value,
  List<Json> jobs,
) {
  final phase = value.phase;
  if (!phase.changing && !phase.problem) return null;
  final kinds = phase == PowerPhase.starting || phase == PowerPhase.failed
      ? const {'start'}
      : phase == PowerPhase.stopping
      ? const {'stop'}
      : const {'create', 'resume', 'resume-create', 'create-resume'};
  var task = JobLedger.latest(jobs, row['index'], kinds);
  final expected = phase.changing
      ? const {'running', 'queued'}
      : phase == PowerPhase.createCanceled
      ? const {'canceled'}
      : const {'failed'};
  if (task != null && !expected.contains(task['state'])) task = null;
  final failed = phase.problem;
  final update = obj(task?['progress']);
  final detail = phase == PowerPhase.createCanceled
      ? ''
      : failed
      ? val(obj(task?['error'])['message'], val(row['creation_error']))
      : val(update['message'], val(update['name']));
  final whole = update['total'], part = update['done'];
  final reported = phase == PowerPhase.starting
      ? row['setup_progress']
      : phase == PowerPhase.creating
      ? row['creation_progress']
      : null;
  final percent = failed
      ? null
      : whole is num &&
            part is num &&
            whole > 0 &&
            (part > 0 ||
                update['step'] != 'queued' && val(update['message']).isNotEmpty)
      ? (100 * part / whole).round().clamp(0, 100)
      : reported is num && reported > 0
      ? reported.round().clamp(0, 100)
      : null;
  return (
    phase: phase,
    message: safe(detail),
    stage: failed ? InstanceStage.unknown : InstanceStage.parse(update['step']),
    taskId: task?['id'] is String ? task!['id'] as String : null,
    percent: percent,
    failed: failed,
  );
}
