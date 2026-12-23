import 'jobs.dart';
import 'values.dart';

enum UpdateChannel {
  github('github'),
  mirror('mirrorchyan');

  const UpdateChannel(this.wire);
  final String wire;
  static UpdateChannel? read(Object? wire) {
    if (wire == null || wire == '') return github;
    return values.where((channel) => channel.wire == wire).firstOrNull;
  }
}

enum UpdateCredential {
  mirror('cdk', 'cdk_set'),
  github('github_token', 'github_token_set');

  const UpdateCredential(this.field, this.statusField);
  final String field, statusField;
}

typedef UpdateStatus = ({
  String installed,
  String latest,
  String message,
  String error,
  String unsupported,
  bool linuxDesktop,
  String? handoffId,
  bool checking,
  bool staged,
  bool available,
  bool installOffered,
  bool? updatable,
  bool? mirrorSaved,
  bool? githubSaved,
  UpdateChannel? channel,
});

String _text(Object? x) => x is String ? safe(x) : '';
bool? _flag(Object? value) => value is bool ? value : null;

/// The updater status and SSE event never retain credentials or raw payloads.
UpdateStatus readUpdateStatus(Json raw) {
  String error(Object? raw) {
    final data = obj(raw);
    return [
      for (final key in ['message', 'advice'])
        if (_text(data[key]).isNotEmpty) _text(data[key]),
    ].join('\n');
  }

  final checkError = error(raw['error']);
  final linux = raw['linux_desktop'] == true;
  final id = obj(raw['handoff'])['id'];
  return (
    installed: _text(raw['current_version']),
    latest: _text(raw['latest_version']),
    message: _text(raw['message']),
    error: checkError.isNotEmpty
        ? checkError
        : error(raw['last_update_failure']),
    unsupported: _text(raw['not_updatable_reason']),
    linuxDesktop: linux,
    handoffId: linux && id is String && RegExp(r'^[a-f0-9]{32}$').hasMatch(id)
        ? id
        : null,
    checking: raw['checking'] == true,
    staged: raw['prepared_update'] == true,
    available: raw['update_available'] == true,
    installOffered: raw['can_install'] == true && raw['install_by_cli'] != true,
    updatable: _flag(raw['updatable']),
    mirrorSaved: _flag(raw['cdk_set']),
    githubSaved: _flag(raw['github_token_set']),
    channel: UpdateChannel.read(raw['source']),
  );
}

typedef UpdateResult = ({String message, bool failure});

UpdateResult? readClaimedUpdate(String id, Json reply) {
  if (reply['id'] != id || reply['ok'] is! bool) return null;
  final failure = reply['ok'] == false;
  final error = obj(reply['error']);
  final detail = failure ? _text(error['message']) : '';
  final message = detail.isEmpty ? _text(reply['message']) : detail;
  if (message.isEmpty) return null;
  final advice = failure ? _text(error['advice']) : '';
  return (
    message: advice.isEmpty ? message : '$message\n$advice',
    failure: failure,
  );
}

extension UpdateStatusMeaning on UpdateStatus {
  bool? saved(UpdateCredential credential) => switch (credential) {
    UpdateCredential.mirror => mirrorSaved,
    UpdateCredential.github => githubSaved,
  };
  bool get canInstall => installOffered && updatable != false;
  bool get hasCandidate =>
      (available || staged) && (!linuxDesktop || latest.isNotEmpty);

  bool sameCandidateAs(UpdateStatus other) =>
      installed == other.installed &&
      latest == other.latest &&
      staged == other.staged &&
      channel == other.channel &&
      linuxDesktop == other.linuxDesktop;
}

JobSnapshot? activeUpdate(Iterable<Json> jobs) {
  for (final raw in jobs) {
    if (raw['kind'] != 'update') continue;
    final job = JobSnapshot(raw);
    if (job.active) return job;
  }
  return null;
}
