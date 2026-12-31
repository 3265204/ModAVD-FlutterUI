import 'values.dart';

enum JobSource { acceptance, event, snapshot, cancellation }

enum JobState { queued, running, completed, failed, canceled, unknown }

/// An accepted request isn't a new job event. The Go worker may have published
/// progress or even the terminal state before HTTP 202 reached this client.
extension type JobSnapshot(Json raw) {
  String get id => val(raw['id']);
  int get sequence =>
      id.startsWith('j') ? int.tryParse(id.substring(1)) ?? 0 : 0;
  String get kind => val(raw['kind']);
  int? get instance => switch (raw['index']) {
    int index when index >= 0 => index,
    _ => null,
  };
  String get target => val(raw['target']);
  String get batchId => val(raw['batch_id']);
  String get batchStage => val(raw['batch_stage']);
  bool get batchCancelRequested => raw['batch_cancel_requested'] == true;
  Json get progress => obj(raw['progress']);
  Json? get createEta =>
      progress['create_eta'] is Json ? obj(progress['create_eta']) : null;
  double? get remaining =>
      progress['remaining'] is num ? (progress['remaining'] as num).toDouble() : null;
  double? get estimate =>
      progress['estimate'] is num ? (progress['estimate'] as num).toDouble() : null;
  num? get speed =>
      progress['speed'] is num ? progress['speed'] as num : null;
  double? get percent {
    final done = progress['done'], total = progress['total'];
    if (state == JobState.queued ||
        done is! num ||
        !done.isFinite ||
        done < 0 ||
        total is! num ||
        !total.isFinite ||
        total <= 0) {
      return null;
    }
    return (done / total * 100).clamp(0.0, 100.0).toDouble();
  }

  List<String> get warnings => switch (raw['warnings']) {
    List data => data.whereType<String>().map(safe).toList(),
    _ => const [],
  };
  JobState get state => switch (raw['state']) {
    'running' when obj(raw['progress'])['step'] == 'queued' => JobState.queued,
    'running' => JobState.running,
    'queued' => JobState.queued,
    'done' => JobState.completed,
    'failed' || 'error' => JobState.failed,
    'canceled' => JobState.canceled,
    _ => JobState.unknown,
  };
  bool get active => state == JobState.queued || state == JobState.running;
  bool get cancelable =>
      active && (kind != 'update' || progress['step'] == 'downloading');
  bool get cancelingUpdate =>
      active && kind == 'update' && progress['step'] == 'canceling';
  bool get terminal =>
      state == JobState.completed ||
      state == JobState.failed ||
      state == JobState.canceled;
  bool get stoppedDuringStart =>
      kind == 'start' &&
      state == JobState.canceled &&
      obj(obj(raw['error'])['details'])['reason'] == 'stopped';
  bool get launchFailed =>
      state == JobState.completed &&
      obj(obj(raw['result'])['app'])['ok'] == false;
}

abstract final class JobLedger {
  static const capacity = 50;

  /// The server uses RFC 3339 times with one-second resolution; j10 is newer
  /// than j9 in the same second. Both activity and power use this ordering.
  static int newestFirst(Json a, Json b) {
    final time = val(b['created_at']).compareTo(val(a['created_at']));
    return time == 0
        ? JobSnapshot(b).sequence.compareTo(JobSnapshot(a).sequence)
        : time;
  }

  static Json? latest(List<Json> jobs, Object? index, Set<String> kinds) {
    Json? result;
    for (final job in jobs) {
      if (job['index'] != index || !kinds.contains(job['kind'])) continue;
      if (result == null || newestFirst(job, result) < 0) result = job;
    }
    return result;
  }

  static Json _prefer(Json? previous, Json incoming, JobSource source) {
    if (previous == null) return incoming;
    final old = JobSnapshot(previous), next = JobSnapshot(incoming);
    if (old.terminal) return previous;
    if (next.terminal) return incoming;
    if (old.kind == 'update' && next.kind == 'update') {
      // Cancellation stays active until cleanup finishes. Neither a delayed
      // download event nor an older snapshot should enable Cancel again.
      if (old.progress['step'] == 'canceling') return previous;
      if (next.progress['step'] == 'canceling') return incoming;
    }
    if (source == JobSource.acceptance || source == JobSource.cancellation) {
      return previous;
    }
    return incoming;
  }

  /// An active-to-active SSE replacement with unchanged sort keys cannot
  /// alter ordering or the history budget. Any other case uses full merge.
  static int progressSlot(List<Json> current, Json event) {
    final id = event['id'];
    if (id is! String || id.isEmpty || !JobSnapshot(event).active) return -1;
    final slot = current.indexWhere((row) => row['id'] == id);
    if (slot < 0) return -1;
    final old = current[slot];
    if (old['kind'] == 'update' &&
        JobSnapshot(old).progress['step'] == 'canceling') {
      return -1;
    }
    if (!JobSnapshot(old).active ||
        old['created_at'] != event['created_at'] ||
        old['kind'] != event['kind'] ||
        old['index'] != event['index']) {
      return -1;
    }
    return slot;
  }

  static List<Json> merge(
    List<Json> current,
    Iterable<Json> incoming,
    JobSource source,
  ) {
    final old = {for (final row in current) row['id']: row};
    // /jobs is a complete set. Do not resurrect pruned jobs on reconnect.
    final next = source == JobSource.snapshot
        ? <Object?, Json>{}
        : Map<Object?, Json>.of(old);
    for (final row in incoming) {
      final id = row['id'];
      if (id is! String || id.isEmpty) continue;
      next[id] = _prefer(next[id] ?? old[id], row, source);
    }
    final records = next.values.toList()..sort(newestFirst);
    // Match jobTable.prune: retain every active task, then newest history.
    var budget = capacity - records.where((e) => JobSnapshot(e).active).length;
    return [
      for (final job in records)
        if (JobSnapshot(job).active || budget-- > 0) job,
    ];
  }
}

enum JobFeedback {
  queued,
  running,
  completed,
  failed,
  cancelRequested,
  canceled,
  interrupted,
  launchFailed,
  unknown,
}

JobFeedback feedbackFor(JobSnapshot job, JobSource source) =>
    switch (job.state) {
      JobState.queued || JobState.running
          when source == JobSource.cancellation =>
        JobFeedback.cancelRequested,
      JobState.queued => JobFeedback.queued,
      JobState.running => JobFeedback.running,
      JobState.completed when job.launchFailed => JobFeedback.launchFailed,
      JobState.completed => JobFeedback.completed,
      JobState.failed => JobFeedback.failed,
      JobState.canceled when job.stoppedDuringStart => JobFeedback.interrupted,
      JobState.canceled => JobFeedback.canceled,
      JobState.unknown => JobFeedback.unknown,
    };
