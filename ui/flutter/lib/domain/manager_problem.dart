/// A client-side fault never uses display text as a protocol identifier.
/// Remote messages are separate, redacted at the transport boundary and
/// rendered verbatim. HTTP status is retained for session and retry policy.
enum ManagerFault {
  captureUnavailable,
  captureNotVerified,
  adbOwnerMissing,
  captureOwnerChanged,
  captureInstanceChanged,
  captureTimeout,
  adbStatusInvalid,
  adbInstanceAmbiguous,
  adbTransportAmbiguous,
  adbImageInvalid,
  adbIncomplete,
  adbCaptureRejected,
  adbImageTooLarge,
  sessionRootMismatch,
  sessionInvalid,
  packageEntryOnly,
  windowsRequired,
  selectLocalDrive,
  incompleteInstall,
  appDataNotFound,
  sessionFileInvalid,
  serviceMissing,
  serviceStartTimeout,
  routeUnsupported,
  responseTooLarge,
  managerChanged,
  sessionExpired,
  targetUnavailable,
  managerRequestFailed,
  invalidJsonResponse,
  frameUnchanged,
  invalidInstanceId,
  invalidApkFile,
  instanceTargetChanged,
  invalidSnapshot,
  oversizedSnapshot,
  unsupportedSnapshot,
  protocolMismatch,
  streamUnavailable,
  bootstrapMissing,
  connectFirst,
  reconnectToChange,
  invalidInstanceList,
  reconnectAfter,
}

final class Problem implements Exception {
  Problem.remote(
    this.message,
    this.status, {
    required this.code,
    required Map<String, dynamic> details,
  }) : fault = message.isEmpty ? ManagerFault.managerRequestFailed : null,
       retrySeconds = null,
       details = Map.unmodifiable(details);
  final String? code;
  final Map<String, dynamic> details;
  Set<String> get missingComponents {
    final value = details['missing_components'];
    if (value is! String) return const {};
    return value
        .split(',')
        .map((item) => item.trim())
        .where((item) => item.isNotEmpty)
        .toSet();
  }

  const Problem(this.message, [this.status = 0])
    : code = null,
      details = const {},
      fault = null,
      retrySeconds = null;
  const Problem.local(ManagerFault this.fault, [this.status = 0])
    : code = null,
      details = const {},
      message = '',
      retrySeconds = null;
  const Problem.reconnecting(int this.retrySeconds)
    : code = null,
      details = const {},
      fault = ManagerFault.reconnectAfter,
      status = 0,
      message = '';
  final String message;
  final ManagerFault? fault;
  final int status;
  final int? retrySeconds;
  @override
  String toString() => fault?.name ?? message;
}
