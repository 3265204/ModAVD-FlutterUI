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
  bool linuxPackage,
  String packageId,
  String installed,
  String latest,
  String message,
  String error,
  String unsupported,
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
  return (
    linuxPackage: raw['linux_package'] == true,
    packageId: _text(raw['package_id']),
    installed: _text(raw['current_version']),
    latest: _text(raw['latest_version']),
    message: _text(raw['message']),
    error: checkError.isNotEmpty
        ? checkError
        : error(raw['last_update_failure']),
    unsupported: _text(raw['not_updatable_reason']),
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

extension UpdateStatusMeaning on UpdateStatus {
  bool? saved(UpdateCredential credential) => switch (credential) {
    UpdateCredential.mirror => mirrorSaved,
    UpdateCredential.github => githubSaved,
  };
  bool get canInstall =>
      installOffered &&
      updatable != false &&
      (!linuxPackage || packageId.isNotEmpty);
  bool get hasCandidate => available || staged;
}

JobSnapshot? activeUpdate(Iterable<Json> jobs) {
  for (final raw in jobs) {
    if (raw['kind'] != 'update') continue;
    final job = JobSnapshot(raw);
    if (job.active) return job;
  }
  return null;
}
