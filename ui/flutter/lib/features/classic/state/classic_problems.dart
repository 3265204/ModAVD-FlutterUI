import '../../../domain/values.dart';
import '../../../l10n/generated/app_localizations.dart';
import 'classic_format.dart';
import 'classic_store.dart';

class ClassicProblem {
  const ClassicProblem({
    required this.key,
    required this.text,
    this.job,
    this.inst,
  });

  final String key;
  final String text;
  final String? job;
  final int? inst;
}

/// Exact 1:1 port of `internal/ui/web/js/problems.js`.
abstract final class ClassicProblems {
  static const int maxProblems = 100;

  static List<Json> createFailures(ClassicStore store) {
    final jobs = store.manager.jobs;
    return [
      for (final inst in store.instances)
        if (inst['status'] == 'create_failed' &&
            !jobs.any(
              (j) =>
                  j['index'] == inst['index'] &&
                  (j['kind'] == 'create' || j['kind'] == 'resume'),
            ))
          inst,
    ];
  }

  static String _jobName(AppLocalizations l10n, ClassicStore store, Json j) {
    final kindLabel = ClassicFormat.cap(
      l10n,
      ClassicFormat.jobKindLabel(l10n, val(j['kind'])),
    );
    final idx = j['index'];
    if (idx is! int || idx < 0) return kindLabel;
    final inst = store.instanceByIndex(idx);
    final name =
        inst != null ? ClassicFormat.label(inst) : ClassicFormat.defaultName(idx);
    return '$kindLabel${ClassicFormat.gap(l10n)}${ClassicFormat.quote(l10n, name)}';
  }

  static String _createKey(Json inst) =>
      '${inst['index']}:create:${val(inst['creation_log'], val(inst['creation_error']))}';

  static List<ClassicProblem> problems(
    AppLocalizations l10n,
    ClassicStore store,
  ) {
    final out = <ClassicProblem>[];
    for (final j in store.jobsSorted()) {
      if (j['state'] != 'failed') continue;
      final id = val(j['id']);
      out.add(
        ClassicProblem(
          key: 'job:$id@${val(j['created_at'])}',
          job: id,
          text: _jobName(l10n, store, j),
        ),
      );
    }
    for (final inst in createFailures(store)) {
      out.add(
        ClassicProblem(
          key: _createKey(inst),
          inst: inst['index'] as int,
          text: ClassicFormat.quote(l10n, ClassicFormat.label(inst)),
        ),
      );
    }
    return out.length > maxProblems ? out.sublist(0, maxProblems) : out;
  }

  static List<String> _later(ClassicStore store, ClassicProblem p) {
    final jid = p.job;
    if (jid == null) return const [];
    final job = store.jobsById[jid];
    if (job == null ||
        (job['kind'] != 'create' && job['kind'] != 'resume')) {
      return const [];
    }
    final inst = store.instanceByIndex(job['index'] as int?);
    if (inst?['status'] == 'create_failed') {
      return [_createKey(inst!)];
    }
    return const [];
  }

  static List<ClassicProblem> unseenProblems(
    AppLocalizations l10n,
    ClassicStore store,
  ) =>
      problems(l10n, store).where((p) => !store.isSeen(p.key)).toList();

  static void markSeen(ClassicStore store, List<ClassicProblem> list) {
    if (list.every((p) => store.isSeen(p.key))) return;
    final keys = [
      for (final p in list) ...[p.key, ..._later(store, p)],
    ].reversed.toList();
    store.see(keys);
  }
}
