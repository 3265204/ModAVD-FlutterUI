import '../../../domain/values.dart';
import '../../../l10n/generated/app_localizations.dart';
import 'classic_format.dart';
import 'classic_store.dart';

class ClassicReceiptAction {
  const ClassicReceiptAction({
    required this.text,
    required this.run,
  });

  final String text;
  final void Function() run;
}

class ClassicReceiptSpec {
  const ClassicReceiptSpec({
    this.tone = 'ok',
    this.icon = '',
    this.title = '',
    this.word = '',
    this.text = '',
    this.acts = const [],
    this.kind = '',
    this.name = '',
    this.ms = 0,
  });

  final String tone; // ok | info | warn | err
  final String icon;
  final String title;
  final String word;
  final String text;
  final List<ClassicReceiptAction> acts;
  final String kind;
  final String name;
  final int ms;
}

class ClassicReceiptHandlers {
  const ClassicReceiptHandlers({
    this.detail,
    this.start,
    this.view,
    this.openApp,
    this.openExport,
    this.appName,
  });

  final void Function(String jobId)? detail;
  final void Function(int index)? start;
  final void Function(int index)? view;
  final void Function(int index, String pkg)? openApp;
  final void Function(String jobId)? openExport;
  final String Function(int index, String pkg)? appName;
}

/// Exact 1:1 port of `internal/ui/web/js/receipts.js`.
abstract final class ClassicReceipts {
  static String _size(num? bytes) =>
      ClassicFormat.fmtBytes(bytes).replaceFirst('.0 ', ' ');

  static String taskName(
    AppLocalizations l10n,
    Json job, [
    Json? inst,
  ]) {
    final kind = val(job['kind']);
    final what = kind == 'bridge-restore' && inst?['engine'] == 'next'
        ? l10n.clJobBridgeOff
        : ClassicFormat.jobKindLabel(l10n, kind);
    if (inst == null) return what;
    return l10n.clJobOf(ClassicFormat.label(inst), what);
  }

  static String failedWord(
    AppLocalizations l10n,
    String kind, {
    bool made = true,
  }) =>
      switch (kind) {
        'start' => l10n.clStFail,
        'create' => made ? l10n.clStCreateN : l10n.clStripNoInst,
        'resume' => l10n.clStCreateN,
        'install' => l10n.clStripApkBad,
        'components' => l10n.clStripGetBad,
        _ => l10n.clStripBad,
      };

  static String advise(
    AppLocalizations l10n,
    ClassicStore store,
    String what,
  ) {
    final hasLogs = store.hostCan('reports');
    return switch ((hasLogs, what)) {
      (true, 'slow') => l10n.clAdviceLogsSlow,
      (true, 'quit') => l10n.clAdviceLogsQuit,
      (true, 'halfSlow') => l10n.clAdviceLogsHalfSlow,
      (true, 'halfQuit') => l10n.clAdviceLogsHalfQuit,
      (true, _) => l10n.clAdviceLogsUnknown,
      (false, 'slow') => l10n.clAdviceNoneSlow,
      (false, 'quit') => l10n.clAdviceNoneQuit,
      (false, 'halfSlow') => l10n.clAdviceNoneHalfSlow,
      (false, 'halfQuit') => l10n.clAdviceNoneHalfQuit,
      (false, _) => l10n.clAdviceNoneUnknown,
    };
  }

  static String _knownCause(AppLocalizations l10n, Json? error) {
    final d = obj(error?['details']);
    switch (d['reason']) {
      case 'hypervisor_access_denied':
        return l10n.clStripDenied;
      case 'graphics_driver_too_old':
        final gpu = val(d['graphics_card']);
        final have = val(d['driver_current']);
        final need = val(d['driver_required']);
        return have.isNotEmpty
            ? l10n.clStripDriverWithHave(gpu, have, need)
            : l10n.clStripDriverNoHave(gpu, need);
      case 'graphics_card_too_old':
        return l10n.clStripCard(val(d['graphics_card']));
      default:
        return '';
    }
  }

  static bool _quitUnknown(Json error) {
    if (error['code'] != 'launch_failed') return false;
    final combined = '${val(error['message'])}\n${val(error['output'])}';
    return RegExp(r'emulator\.exe|\bpid \d').hasMatch(combined);
  }

  static String whyHalf(
    AppLocalizations l10n,
    ClassicStore store,
    Json? error,
  ) {
    final e = error ?? const <String, dynamic>{};
    if (e['code'] == 'timeout') {
      final known = _knownCause(l10n, e);
      return known.isNotEmpty ? known : advise(l10n, store, 'halfSlow');
    }
    final known = _knownCause(l10n, e);
    if (known.isNotEmpty) return known;
    return _quitUnknown(e) ? advise(l10n, store, 'halfQuit') : '';
  }

  static String whyFailed(
    AppLocalizations l10n,
    ClassicStore store,
    Json? error, {
    bool up = false,
  }) {
    final e = error ?? const <String, dynamic>{};
    final known = _knownCause(l10n, e);
    if (known.isNotEmpty) return known;
    if (e['code'] == 'insufficient_memory') return l10n.clStripMemWhy;
    if (e['code'] == 'timeout') {
      return up ? l10n.clStripSlowUp : advise(l10n, store, 'slow');
    }
    if (!up && val(e['advice']).isEmpty && _quitUnknown(e)) {
      return advise(l10n, store, 'quit');
    }
    final joined = [
      val(e['message']),
      val(e['advice']),
    ].where((s) => s.isNotEmpty).join('\n');
    return joined.isNotEmpty ? joined : advise(l10n, store, 'unknown');
  }

  static String driveOf(String? dir) => ClassicFormat.driveOf(dir);

  static bool isFull(Json? job) =>
      obj(obj(job?['error'])['details'])['reason'] == 'disk_full';

  static bool inRoot(ClassicStore store, Json? job) =>
      driveOf(val(obj(obj(job?['error'])['details'])['volume'])) ==
      driveOf(val(store.list?['root']));

  static String importAdvice(AppLocalizations l10n, Json? error) {
    if (error == null) return '';
    final adv = val(error['advice']);
    if (adv.isNotEmpty) return adv;
    if (error['code'] != 'components_rejected') return '';
    return switch (obj(error['details'])['reason']) {
      'unknown_file' => l10n.clRefusedUnknownFile,
      'mismatch' => l10n.clRefusedMismatch,
      'incomplete' => l10n.clRefusedIncomplete,
      _ => '',
    };
  }

  static ({String text, bool known}) whyTask(
    AppLocalizations l10n,
    ClassicStore store,
    Json job, [
    Json? inst,
  ]) {
    final e = obj(job['error']);
    if (isFull(job)) {
      final vol = driveOf(val(obj(e['details'])['volume']));
      return (
        text: vol.isNotEmpty
            ? l10n.clStripDriveUp(vol)
            : l10n.clStripDiskUp,
        known: true,
      );
    }
    if (job['kind'] == 'install') {
      final msg = '${val(e['message'])}\n${val(e['output'])}';
      if (RegExp(r'INSTALL_FAILED_(UPDATE|SHARED_USER)_INCOMPATIBLE')
          .hasMatch(msg)) {
        return (text: l10n.clApkSigned, known: true);
      }
      if (RegExp(r'INSTALL_FAILED_VERSION_DOWNGRADE').hasMatch(msg)) {
        return (text: l10n.clApkOlder, known: true);
      }
      if (RegExp(r'INSTALL_PARSE_FAILED|INSTALL_FAILED_INVALID_APK')
          .hasMatch(msg)) {
        return (text: l10n.clApkBroken, known: true);
      }
      if (RegExp(
        r'INSTALL_FAILED_(OLDER_SDK|NEWER_SDK|DEPRECATED_SDK_VERSION|NO_MATCHING_ABIS|CPU_ABI_INCOMPATIBLE)',
      ).hasMatch(msg)) {
        return (
          text: l10n.clApkAndroid(inst?['engine'] == 'next' ? 17 : 14),
          known: true,
        );
      }
      if (RegExp(r'INSTALL_FAILED_INSUFFICIENT_STORAGE').hasMatch(msg)) {
        return (text: l10n.clApkRoom, known: true);
      }
    }
    final advice = job['kind'] == 'playstore-import'
        ? importAdvice(l10n, e)
        : val(e['advice']);
    final fallback = job['kind'] == 'collect-info'
        ? l10n.clStripLogTip
        : advise(l10n, store, 'unknown');
    final text = [
      val(e['message']),
      advice.isNotEmpty ? advice : fallback,
    ].where((s) => s.isNotEmpty).join('\n');
    return (text: text, known: advice.isNotEmpty);
  }

  static ClassicReceiptSpec batchReceipt(
    AppLocalizations l10n,
    ClassicStore store,
    List<Json> jobs,
  ) {
    int count(String state, [bool? notStarted]) => jobs.where((j) {
          if (j['state'] != state) return false;
          if (notStarted == null) return true;
          return (j['batch_stage'] == 'not_started') == notStarted;
        }).length;

    final done = count('done');
    if (done == jobs.length) {
      final title = done > 1
          ? l10n.clDoneCreateMany(done)
          : l10n.clDoneCreateOne(
              ClassicFormat.label(
                store.instanceByIndex(jobs.first['index'] as int?) ??
                    {'index': jobs.first['index'] ?? 0},
              ),
            );
      return ClassicReceiptSpec(tone: 'ok', title: title);
    }
    final canceled = count('canceled', false);
    final skipped = count('canceled', true);
    final failed = count('failed');
    final parts = [
      l10n.clBatchCreateDone(done),
      if (canceled > 0) l10n.clBatchCreateCanceled(canceled),
      if (skipped > 0) l10n.clBatchCreateSkipped(skipped),
      if (failed > 0) l10n.clBatchCreateFailed(failed),
    ];
    return ClassicReceiptSpec(
      tone: failed > 0 ? 'warn' : 'info',
      title: l10n.clBatchCreateOver,
      word: parts.join(ClassicFormat.comma(l10n)),
      ms: 9000,
    );
  }

  static ({String text, List<ClassicReceiptAction> acts}) appFailed(
    AppLocalizations l10n,
    Json app,
    String name,
    void Function() view,
  ) {
    final code = val(app['code']);
    final why = switch (code) {
      'app_not_installed' => l10n.clDoneAppNotInstalled(name),
      'timeout' => l10n.clDoneAppTimeout(name),
      'canceled' => l10n.clFeedCanceled,
      _ => l10n.clDoneAppLaunchFailed(name),
    };
    final looks = code != 'app_not_installed' && code != 'canceled';
    return (
      text: why,
      acts: looks
          ? [ClassicReceiptAction(text: l10n.clActView, run: view)]
          : const [],
    );
  }

  static ClassicReceiptSpec? _freed(
    AppLocalizations l10n,
    String name,
    Json? compact,
  ) {
    final bytes = bytesOf(compact);
    return ClassicReceiptSpec(
      tone: 'ok',
      title: bytes > 0
          ? l10n.clDoneFreed(name, _size(bytes))
          : l10n.clDoneFreedNone(name),
    );
  }

  static int bytesOf(Json? compact) {
    if (compact == null || compact['skipped'] == true) return 0;
    final freed = compact['freed_bytes'];
    return freed is num && freed >= (1 << 20) ? freed.toInt() : 0;
  }

  static ClassicReceiptSpec? receiptOf(
    AppLocalizations l10n,
    ClassicStore store,
    Json job,
    ClassicReceiptHandlers does,
  ) {
    final r = obj(job['result']);
    final e = obj(job['error']);
    final i = job['index'] is int ? job['index'] as int : -1;
    final inst = i >= 0 ? store.instanceByIndex(i) : null;
    final name = i < 0 ? '' : ClassicFormat.label(inst ?? {'index': i});
    final jobId = val(job['id']);
    final detail = ClassicReceiptAction(
      text: l10n.clActDetail,
      run: () => does.detail?.call(jobId),
    );

    ClassicReceiptSpec said(
      String title, {
      String text = '',
      List<ClassicReceiptAction> acts = const [],
      int ms = 0,
    }) =>
        ClassicReceiptSpec(
          tone: 'ok',
          title: title,
          text: text,
          acts: acts,
          ms: ms,
        );

    ClassicReceiptSpec odd(
      String title,
      String text, {
      String word = '',
      List<ClassicReceiptAction>? acts,
      int ms = 0,
    }) =>
        ClassicReceiptSpec(
          tone: 'warn',
          title: title,
          word: word,
          text: text,
          acts: acts ?? [detail],
          ms: ms,
        );

    if (job['state'] == 'failed') return null;

    if (job['state'] == 'canceled') {
      final kind = val(job['kind']);
      final archived =
          kind == 'import-instance' || kind == 'export-instance';
      final left = (kind == 'clone' || archived)
          ? val(e['advice']).isNotEmpty
          : kind == 'import-game' &&
              job['result'] is List &&
              (job['result'] as List).any(
                (g) => g is Map && g['incomplete'] == true,
              );
      if (left) {
        return odd(val(e['message']), val(e['advice']), ms: 15000);
      }
      if (archived) {
        return ClassicReceiptSpec(
          tone: 'info',
          title: l10n.clFeedCanceled,
          acts: [detail],
        );
      }
      if (obj(e['details'])['bridge_recovery'] == 'true') {
        return odd(val(e['message']), val(e['advice']));
      }
      if (kind == 'start' && obj(e['details'])['reason'] != 'stopped') {
        return ClassicReceiptSpec(
          tone: 'info',
          title: l10n.clDoneGoesOn(name),
        );
      }
      return null;
    }

    String appLabel(String pkg) =>
        does.appName?.call(i, pkg) ?? pkg;

    switch (val(job['kind'])) {
      case 'start':
        final owed = [r['setup_pending'], r['language_pending']]
            .where((v) => v == true)
            .length;
        final notes = <String>{
          if (job['warnings'] is List)
            ...(job['warnings'] as List).whereType<String>(),
          if (r['warnings'] is List)
            ...(r['warnings'] as List).whereType<String>(),
        }.toList();
        final appMap = r['app'] is Json ? obj(r['app']) : null;
        final bad = appMap != null && appMap['ok'] != true
            ? appFailed(
                l10n,
                appMap,
                appLabel(val(appMap['package'])),
                () => does.view?.call(i),
              )
            : null;
        final game = r['game'] is Json ? obj(r['game']) : null;
        final gameEnd = val(game?['end']);
        if (gameEnd.isNotEmpty) {
          final gameWhy = switch (gameEnd) {
            'rebooted' => l10n.clDoneGameWhyRebooted,
            'stopped' => l10n.clDoneGameWhyStopped,
            'disconnected' => l10n.clDoneGameWhyDisconnected,
            'canceled' => l10n.clDoneGameWhyCanceled,
            _ => bad?.text ?? '',
          };
          return odd(l10n.clDoneGameEnd(name), gameWhy);
        }
        if (bad != null) {
          return odd(
            l10n.clDoneAppBad(name),
            bad.text,
            acts: [...bad.acts, detail],
          );
        }
        final gameWindow = val(game?['window']);
        if (gameWindow.isNotEmpty && gameWindow != 'drawn') {
          return odd(l10n.clDoneGameWait(name), l10n.clDoneGameLook);
        }
        if (owed > 0) {
          return odd(l10n.clDoneStartOne(name), l10n.clDoneSetupLeft(owed));
        }
        if (notes.length > 1) {
          return odd(
            l10n.clDoneStartOne(name),
            notes.join('\n'),
            word: l10n.clDoneNotes(notes.length),
          );
        }
        if (notes.length == 1) {
          return odd(l10n.clDoneStartOne(name), notes.first);
        }
        if (gameWindow.isNotEmpty) {
          return said(
            l10n.clDoneGame(name),
            acts: [
              ClassicReceiptAction(
                text: l10n.clActView,
                run: () => does.view?.call(i),
              ),
            ],
          );
        }
        if (appMap != null) {
          return said(
            l10n.clDoneStartApp(name, appLabel(val(appMap['package']))),
            acts: [
              ClassicReceiptAction(
                text: l10n.clActView,
                run: () => does.view?.call(i),
              ),
            ],
          );
        }
        return ClassicReceiptSpec(
          tone: 'ok',
          kind: 'start',
          name: name,
          acts: [
            ClassicReceiptAction(
              text: l10n.clActView,
              run: () => does.view?.call(i),
            ),
          ],
        );
      case 'stop':
        final how = val(r['method']).replaceAll('+terminate', '');
        if (r['system_crashed'] == true) {
          return odd(l10n.clDoneStopped(name), l10n.clDoneStoppedCrashed);
        }
        if (how == 'force') return said(l10n.clDoneForced(name));
        if (how == 'sync_kill' && r['synced'] != false) {
          return odd(l10n.clDoneForced(name), l10n.clDoneForcedSaved);
        }
        if (how == 'sync_kill' || how == 'console_kill') {
          return odd(l10n.clDoneForced(name), l10n.clDoneForcedLost);
        }
        return null;
      case 'create':
        return ClassicReceiptSpec(
          tone: 'ok',
          kind: 'create',
          name: name,
          acts: [
            ClassicReceiptAction(
              text: l10n.clActBoot,
              run: () => does.start?.call(i),
            ),
          ],
        );
      case 'bridge-restore':
        return r['next_bridge_restored'] == true
            ? said(l10n.clDoneBridgeOff(name))
            : said(l10n.clDoneBridge(name), text: l10n.clDoneBridgeNote);
      case 'components':
        return said(l10n.clDoneComp);
      case 'collect-info':
        final sizeText =
            val(r['zip_size'], ClassicFormat.fmtBytes(r['zip_bytes'] as num?));
        return said(
          l10n.clDoneLog(sizeText),
          text: val(r['zip_path']),
          acts: store.hostCan('open_folders')
              ? [
                  ClassicReceiptAction(
                    text: l10n.clActFolder,
                    run: () => does.openExport?.call(jobId),
                  ),
                ]
              : const [],
          ms: 9000,
        );
      case 'import-game':
        final games = job['result'] is List
            ? rows(job['result'])
            : const <Json>[];
        final failed = games.where((g) => g['error'] != null).length;
        if (failed > 0) {
          return odd(l10n.clDoneImportPart(games.length - failed, failed), '');
        }
        final skipped = games.any(
          (g) =>
              (g['skipped_dirs'] is List &&
                  (g['skipped_dirs'] as List).isNotEmpty) ||
              (g['skipped_files'] is num && (g['skipped_files'] as num) > 0),
        );
        if (skipped) return odd(l10n.clDoneImportSkip(name), '');
        return said(
          l10n.clDoneImported(name),
          acts: games.length == 1
              ? [
                  ClassicReceiptAction(
                    text: l10n.clActOpen,
                    run: () =>
                        does.openApp?.call(i, val(games.first['package'])),
                  ),
                ]
              : const [],
        );
      case 'install':
        final pkg = val(r['package']);
        final appTitle = pkg.isNotEmpty ? appLabel(pkg) : 'APK';
        return said(
          l10n.clDoneApp(appTitle, name),
          acts: pkg.isNotEmpty
              ? [
                  ClassicReceiptAction(
                    text: l10n.clActOpen,
                    run: () => does.openApp?.call(i, pkg),
                  ),
                ]
              : const [],
        );
      case 'disk-compact':
        return _freed(l10n, name, r);
      case 'disk-reclaim':
        if (r['reclaim_skipped'] == true) {
          return odd(l10n.clDoneFreedNot(name), l10n.clDoneFreedRoot);
        }
        final compact = obj(r['compact']);
        if (r['trim_confirmed'] == true) return _freed(l10n, name, compact);
        final freedSpec = bytesOf(compact) > 0
            ? _freed(l10n, name, compact)!.title
            : l10n.clDoneFreedNot(name);
        return odd(freedSpec, l10n.clDoneFreedLater);
      case 'export-instance':
        return said(
          l10n.clArchiveExported(name),
          text: l10n.clArchivePath(val(r['path'])),
          acts: [detail],
          ms: 9000,
        );
      case 'import-instance':
        final importedInst =
            r['instance'] is Json ? obj(r['instance']) : null;
        if (importedInst == null) return null;
        return said(
          l10n.clArchiveImported(ClassicFormat.label(importedInst)),
          text: l10n.clArchiveNote,
          acts: [detail],
        );
      case 'clone':
        final clonedInst = r['instance'] is Json ? obj(r['instance']) : null;
        if (clonedInst == null) return null;
        final cloneIdx = clonedInst['index'] as int;
        return said(
          l10n.clDoneClone(ClassicFormat.label(clonedInst)),
          text: l10n.clDoneCloneNote,
          acts: [
            ClassicReceiptAction(
              text: l10n.clActBoot,
              run: () => does.start?.call(cloneIdx),
            ),
          ],
          ms: 9000,
        );
      case 'app-root':
        if (r['cleanup_pending'] == true) {
          return r['blocked'] == true
              ? odd(l10n.clDoneRootLeft(name), l10n.clRootBlocked)
              : ClassicReceiptSpec(
                  tone: 'warn',
                  title: l10n.clDoneRootLater(name),
                );
        }
        return r['enabled'] == true
            ? said(l10n.clDoneRoot(name), text: l10n.clDoneRootNote)
            : said(l10n.clDoneRootOff(name));
      case 'playstore-install':
        return r['installed'] == true
            ? said(
                l10n.clDoneShop(name),
                text: l10n.clDoneShopNote,
                ms: 12000,
              )
            : odd(l10n.clDoneShopPart(name), l10n.clDoneShopPartNote);
      case 'playstore-uninstall':
        return r['state'] == 'absent'
            ? said(l10n.clDoneShopGone(name))
            : odd(l10n.clDoneShopLeft(name), l10n.clDoneAgain);
      case 'framegen-fetch':
        return said(l10n.clDoneComp);
      case 'playstore-import':
      case 'ksu-import':
        return said(
          r['skipped'] == true ? l10n.clDoneFilesSame : l10n.clDoneFiles,
        );
      case 'ksu-install':
        return r['installed'] == true
            ? said(l10n.clDoneKsu(name))
            : odd(l10n.clDoneKsuPart(name), advise(l10n, store, 'unknown'));
      case 'ksu-uninstall':
        final warns =
            r['warnings'] is List ? (r['warnings'] as List).whereType<String>().toList() : const <String>[];
        return r['state'] == 'absent' && warns.isEmpty
            ? said(l10n.clDoneKsuOff(name))
            : odd(
                l10n.clDoneKsuOff(name),
                warns.isNotEmpty
                    ? warns.join('\n')
                    : advise(l10n, store, 'unknown'),
              );
      case 'ksu-module-install':
        final installed = r['installed'] is List ? (r['installed'] as List).length : 0;
        return said(l10n.clDoneMods(name, installed));
      case 'ksu-module-remove':
        return said(l10n.clDoneModGone(name));
      case 'gles32-on':
        final notes = r['notes'] is List
            ? (r['notes'] as List).whereType<String>().toList()
            : const <String>[];
        return r['state'] == 'on'
            ? said(
                l10n.clDoneGles(name, '3.2'),
                text: notes.join(ClassicFormat.gap(l10n)),
              )
            : odd(l10n.clDoneGlesNot(name), advise(l10n, store, 'unknown'));
      case 'gles32-off':
        return r['state'] == 'off'
            ? said(l10n.clDoneGles(name, '3.1'))
            : odd(l10n.clDoneGlesNot(name), advise(l10n, store, 'unknown'));
      default:
        return null;
    }
  }
}
