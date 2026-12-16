import 'dart:typed_data';

import '../backend.dart';
import '../domain/jobs.dart';

enum WriteMethod { post, put, patch, delete }

enum ReceiptKind {
  shortcutTaken,
  warnings,
  task,
  mixed,
  accepted,
  unacknowledged,
  saved,
}

/// A successful HTTP response can contain a warning, an asynchronous job,
/// the original job being canceled, or a synchronous update. Never infer the
/// result from the request method or a translated message.
final class ActionReceipt {
  ActionReceipt._(this.response, this.tasks, this.source);
  final Json response;
  final List<JobSnapshot> tasks;
  final JobSource source;

  String get warnings {
    final warnings = response['warnings'];
    return warnings is List ? safe(warnings.join('; ')) : '';
  }

  ReceiptKind get kind {
    if (response['boss_key_taken'] == true) return ReceiptKind.shortcutTaken;
    if (warnings.isNotEmpty) return ReceiptKind.warnings;
    if (tasks.length == 1) return ReceiptKind.task;
    if (tasks.isNotEmpty) {
      return tasks.any(
            (task) =>
                task.state == JobState.failed ||
                task.state == JobState.canceled ||
                task.launchFailed,
          )
          ? ReceiptKind.mixed
          : ReceiptKind.accepted;
    }
    if (source == JobSource.cancellation ||
        response.containsKey('jobs') ||
        response.containsKey('id') && response.containsKey('state')) {
      return ReceiptKind.unacknowledged;
    }
    return ReceiptKind.saved;
  }
}

/// A lease on one authenticated manager. All state reconciliation happens
/// here, whether the original page is still visible or not. Retries are never
/// automatic: the caller must initiate each write exactly once.
final class ManagerActions {
  const ManagerActions({
    required this.owner,
    required Backend backend,
    required bool Function() ownsSession,
    required bool Function() ready,
    required JobSnapshot Function(Json, JobSource) reconcile,
  }) : _backend = backend,
       _ownsSession = ownsSession,
       _ready = ready,
       _reconcile = reconcile;

  final Object owner;
  final Backend _backend;
  final bool Function() _ownsSession, _ready;
  final JobSnapshot Function(Json, JobSource) _reconcile;

  bool get current => _ownsSession();
  bool get writable => current && _ready();

  /// Re-check a target through the same transport that would perform the
  /// write. A late read cannot leak into a replacement session.
  Future<Json?> preflight(String route) async {
    if (!writable) return null;
    try {
      final row = await _backend.get(route);
      return writable ? row : null;
    } catch (_) {
      if (!writable) return null;
      rethrow;
    }
  }

  Future<ActionReceipt?> submit(
    String route, {
    WriteMethod method = WriteMethod.post,
    Object? body = const <String, dynamic>{},
    Json? query,
    List<String>? files,
    String field = 'file',
    Uint8List? raw,
    JobSource source = JobSource.acceptance,
  }) async {
    if (!current) return null;
    if (!writable) throw const Problem.local(ManagerFault.reconnectToChange);
    final Object? result;
    try {
      result = await _backend.request(
        method.name.toUpperCase(),
        route,
        body: method == WriteMethod.delete ? null : body,
        query: query,
        files: files,
        field: field,
        raw: raw,
      );
    } catch (_) {
      if (!current) return null;
      rethrow;
    }
    if (!current) return null;
    if (result is! Json) {
      throw const Problem.local(ManagerFault.invalidJsonResponse);
    }
    final effective = <JobSnapshot>[];
    final known = <String>{};
    for (final row in [result, ...rows(result['jobs'])]) {
      if (!current) return null;
      final id = row['id'];
      if (id is! String ||
          id.isEmpty ||
          row['state'] is! String ||
          !known.add(id)) {
        continue;
      }
      effective.add(_reconcile(row, source));
    }
    if (!current) return null;
    return ActionReceipt._(result, List.unmodifiable(effective), source);
  }
}
