import '../../backend.dart';
import '../../domain/jobs.dart';

/// The manager also accounts for orphaned files and ports: this is an upper
/// bound only, and must never be used as the explicit index of a command.
abstract final class CreationSlots {
  static const valid = {0, 1, 2, 3, 4, 6, 7, 8, 9};

  static Set<int> available(Iterable<Json> instances, Iterable<Json> jobs) {
    final used = <int>{
      ...instances.map((x) => x['index']).whereType<int>(),
      ...jobs
          .where((x) => x['kind'] == 'create' && JobSnapshot(x).active)
          .map((x) => x['index'])
          .whereType<int>(),
    };
    return valid.difference(used);
  }
}

final class CreationRequirements {
  CreationRequirements._(this.engine, Iterable<Json> absent)
    : missing = List.unmodifiable(absent);
  final String engine;
  final List<Json> missing;
  static const bundled = {'emulator', 'next-emulator', 'fishtank'};
  bool get requiresPackage => missing.any((row) => bundled.contains(row['id']));

  static CreationRequirements? read(
    String engine,
    Json response, {
    bool manualSdk = false,
  }) {
    final components = response['components'];
    if (components is! List ||
        components.any((row) => row is! Json || row['id'] is! String)) {
      return null;
    }
    return CreationRequirements._(
      engine,
      rows(components).where(
        (row) =>
            row['optional'] != true &&
            (row['installed'] != true ||
                (!manualSdk &&
                    engine == 'next' &&
                    bundled.contains(row['id']) &&
                    val(row['build']).isEmpty)),
      ),
    );
  }

  /// Between preflight and POST a component can disappear. Only the Go
  /// machine-readable refusal is safe to route back into the guided flow.
  static CreationRequirements? refusal(String engine, Problem problem) {
    final ids = problem.missingComponents;
    if (problem.status != 422 ||
        ids.isEmpty ||
        !ids.every((id) => id == 'system-image' || bundled.contains(id))) {
      return null;
    }
    return CreationRequirements._(engine, [
      for (final id in ids) {'id': id, 'installed': false},
    ]);
  }
}

/// A user-approved configuration, not a scheduled command. No disk persistence
/// and no automatic POST on completion or reconnect.
final class CreationDraft {
  CreationDraft(
    this.session,
    this.engine,
    this.count,
    Json fields, {
    this.componentJob,
  }) : body = Map.unmodifiable({...fields, 'engine': engine});
  final Object session;
  final String engine;
  final int count;
  final Json body;
  final String? componentJob;

  CreationDraft waitingFor(String id) =>
      CreationDraft(session, engine, count, body, componentJob: id);
}

sealed class CreationResult {
  const CreationResult();
}

final class ComponentsChanged extends CreationResult {
  const ComponentsChanged(this.requirements);
  final CreationRequirements requirements;
}

final class CreationReceipt extends CreationResult {
  CreationReceipt.from(Json response)
    : jobs = List.unmodifiable(_accepted(response));
  final List<Json> jobs;

  static Iterable<Json> _accepted(Json response) sync* {
    final known = <String>{};
    for (final job in [response, ...rows(response['jobs'])]) {
      final id = job['id'];
      if (id is! String ||
          id.isEmpty ||
          job['kind'] != 'create' ||
          job['index'] is! int ||
          !CreationSlots.valid.contains(job['index']) ||
          JobSnapshot(job).state == JobState.unknown ||
          !known.add(id)) {
        continue;
      }
      yield job;
    }
  }
}

/// Owns only the two creation routes. Dismissal, switching pages or changing
/// engine cannot retarget an in-flight operation to another backend.
final class CreationGateway {
  const CreationGateway(this._backend);
  final Backend _backend;
  Future<CreationRequirements?> check(
    String engine, {
    bool manualSdk = false,
  }) async => CreationRequirements.read(
    engine,
    await _backend.get('/components', {'engine': engine}),
    manualSdk: manualSdk,
  );

  Future<CreationResult> submit(CreationDraft draft) async {
    try {
      return CreationReceipt.from(
        obj(await _backend.request('POST', '/instances', body: draft.body)),
      );
    } on Problem catch (problem) {
      final missing = CreationRequirements.refusal(draft.engine, problem);
      if (missing == null) rethrow;
      return ComponentsChanged(missing);
    }
  }
}
