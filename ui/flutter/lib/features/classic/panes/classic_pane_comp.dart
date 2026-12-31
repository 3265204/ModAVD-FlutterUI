import 'dart:async';

import 'package:file_selector/file_selector.dart';
import 'package:fluent_ui/fluent_ui.dart' show Tooltip;
import 'package:flutter/widgets.dart';

import '../../../backend.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../state/classic_boot_gate.dart';
import '../state/classic_diagnostics_store.dart';
import '../state/classic_engine_caps.dart';
import '../state/classic_format.dart';
import '../state/classic_icons.dart';
import '../state/classic_pane_controller.dart';
import '../state/classic_receipts.dart';
import '../state/classic_store.dart';
import '../state/classic_tokens.dart';
import 'classic_pane_parts.dart';

/// Host capability check, required/optional components & frame runtimes (`pane-comp.js`).
/// Strictly omits internal `/api/components/legacy`, `/api/components/prune-legacy`,
/// and `/api/phone/remote` per API.md third-party boundary.
class ClassicPaneComp extends StatefulWidget {
  const ClassicPaneComp({super.key, required this.svc});

  final ClassicPaneServices svc;

  static const Map<String, String> sdkSize = {
    'next': '2.2 GB',
    'classic': '1.5 GB',
  };

  static bool showClassicOptions(Json? list) {
    if (!ClassicEngineCaps.hasNextEngine(list)) return true;
    final insts = list?['instances'];
    return insts is! List ||
        insts.any((x) => x is Map && x['engine'] != 'next');
  }

  @override
  State<ClassicPaneComp> createState() => _ClassicPaneCompState();
}

class _ClassicPaneCompState extends State<ClassicPaneComp> {
  final Map<String, GlobalKey> _fieldKeys = {
    'playStore': GlobalKey(),
    'ksu': GlobalKey(),
    'fsr': GlobalKey(),
    'xess': GlobalKey(),
    'dlss': GlobalKey(),
  };

  String _askingFrame = '';
  bool _removingFrame = false;
  final Map<String, Object?> _frameErrors = {};

  @override
  void initState() {
    super.initState();
    unawaited(widget.svc.diagnostics.loadDiagnostics().catchError((_) {}));
    if (widget.svc.store.check == null && !widget.svc.store.checking) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        if (widget.svc.store.check == null && !widget.svc.store.checking) {
          unawaited(widget.svc.store.runCheck());
        }
      });
    }
  }

  static String _itemName(AppLocalizations l10n, Json it) =>
      switch (it['id']) {
        'path' => l10n.clCompItemPath,
        'components' => l10n.clCompItemComponents,
        'emulator' => l10n.clCompItemEmulator,
        'acceleration' => l10n.clCompItemAcceleration,
        'vulkan' => l10n.clCompItemVulkan,
        'disk' => l10n.clCompItemDisk,
        'clock' => l10n.clCompItemClock,
        _ => val(it['title']),
      };

  static String _found(AppLocalizations l10n, Json it) {
    final reason = val(it['reason']);
    switch (it['id']) {
      case 'acceleration':
        return l10n.clCompCan;
      case 'components':
        return l10n.clCompFull;
      case 'vulkan':
        return reason
            .replaceFirst(RegExp(r'^[^:：]*[:：]\s*'), '')
            .replaceAll(
              RegExp(r'\s*[（(][^（()）]*Vulkan [\d.]+[)）]'),
              '',
            );
      case 'disk':
        final m = RegExp(r'([A-Za-z]):.*?([\d.]+) GB').firstMatch(reason);
        if (m == null) return reason;
        final n = double.tryParse(m.group(2)!);
        final formatted = n == null
            ? m.group(2)!
            : (n == n.roundToDouble() ? n.round().toString() : n.toString());
        return l10n.clCompLeft(m.group(1)!.toUpperCase(), formatted);
      default:
        return reason;
    }
  }

  static ({
    List<Json> need,
    bool fetch,
    bool virt,
    List<Json> wrong,
    List<Json> passed,
    List<String> missing,
  }) _readCheck(AppLocalizations l10n, ClassicStore store, Json c) {
    final items = rows(c['items']);
    final need = ClassicDiagnosticsStore.requiredComponents(c);
    final engineChecks = rows(c['engine_checks']);
    final canFetchEngine = obj(c['system_image'])['choice'] == false ||
        engineChecks.any((e) => e['kind'] == 'next') ||
        engineChecks.isEmpty;
    final fetch = store.canFetchComponents &&
        canFetchEngine &&
        need.any(
          (x) =>
              x['installed'] != true &&
              (x['id'] == 'platform-tools' || x['id'] == 'system-image'),
        );
    final virt = store.hostCan(
          'windows_features',
          c['homepage_supported'] == true,
        ) &&
        items.any(
          (x) =>
              x['ok'] == false &&
              x['blocking'] == true &&
              x['cause'] == 'no_virtualization',
        );
    final wrong = items
        .where(
          (x) =>
              x['ok'] != true &&
              !(virt && x['cause'] == 'no_virtualization') &&
              !(fetch && x['id'] == 'components'),
        )
        .toList();
    final passed = items.where((x) => x['ok'] == true).toList();
    final missing = need
        .where((x) => x['installed'] != true && x['id'] != 'emulator')
        .map((x) => ClassicDiagnosticsStore.partName(l10n, x))
        .toList();
    return (
      need: need,
      fetch: fetch,
      virt: virt,
      wrong: wrong,
      passed: passed,
      missing: missing,
    );
  }

  ClassicNoticeSpec _verdictOf(
    AppLocalizations l10n,
    ClassicStore store,
    Json c,
    ({
      List<Json> need,
      bool fetch,
      bool virt,
      List<Json> wrong,
      List<Json> passed,
      List<String> missing,
    }) x,
  ) {
    if (c['ready'] == true) {
      return ClassicNoticeSpec(tone: 'ok', title: l10n.clCompOk);
    }
    var manual = '';
    if (x.missing.isNotEmpty && !x.fetch) {
      manual = val(store.list?['manual_sdk_advice']);
      if (manual.isEmpty) {
        for (final g in rows(c['engine_checks'])) {
          if (g['ready'] != true &&
              g['missing'] is List &&
              (g['missing'] as List).isNotEmpty) {
            manual = ClassicBootGate.bootGateHint(
              l10n,
              ClassicBootGateInfo(
                kind: val(g['kind']),
                ready: g['ready'] == true,
                missing: (g['missing'] as List).whereType<String>().toList(),
              ),
              info: store.info,
              list: store.list,
            );
            break;
          }
        }
      }
    }
    final others = x.wrong
        .where(
          (it) =>
              it['blocking'] == true &&
              it['ok'] == false &&
              it['id'] != 'components',
        )
        .map((it) => l10n.clCompFailed(_itemName(l10n, it)));
    final sep = l10n.localeName.startsWith('en')
        ? '${ClassicFormat.stop(l10n)}${ClassicFormat.gap(l10n)}'
        : ClassicFormat.comma(l10n);
    final why = [
      if (x.missing.isNotEmpty)
        l10n.clCompMissing(x.missing.join(ClassicFormat.enumComma(l10n))),
      if (x.virt) l10n.clStripNoVirt,
      ...others,
    ].where((s) => s.isNotEmpty).join(sep);
    final stop = ClassicFormat.stop(l10n);
    final gap = ClassicFormat.gap(l10n);
    final cleanManual = manual.replaceFirst(RegExp(r'[。.]$'), '');
    return ClassicNoticeSpec(
      tone: 'err',
      title: l10n.clCompCant,
      text: manual.isNotEmpty ? '$why$stop$gap$cleanManual$stop' : why,
    );
  }

  Future<void> _openWindowsFeatures() async {
    final api = widget.svc.store.api;
    if (api == null) return;
    final l10n = AppLocalizations.of(context);
    try {
      await api.openTarget('windows-features');
      if (mounted) {
        widget.svc.toasts.show(l10n, k: 'ok', title: l10n.clCompOpened);
      }
    } catch (e) {
      if (mounted) widget.svc.toasts.toastError(l10n, e);
    }
  }

  Future<void> _pickAndImportPlayStore() async {
    final l10n = AppLocalizations.of(context);
    final files = await openFiles(
      acceptedTypeGroups: const [
        XTypeGroup(label: 'Play Store', extensions: ['zip', 'apk', 'der']),
      ],
    );
    if (files.isEmpty || !mounted) return;
    try {
      await widget.svc.diagnostics.importPlayStore(l10n, files);
    } catch (_) {
      // Refusal error is stored in diagnostics.refusalOf('playstore-import').
    }
  }

  Future<void> _pickAndImportKsu() async {
    final l10n = AppLocalizations.of(context);
    final files = await openFiles();
    if (files.isEmpty || !mounted) return;
    try {
      await widget.svc.diagnostics.importKernelSU(l10n, files);
    } catch (_) {
      // Refusal error is stored in diagnostics.refusalOf('ksu-import').
    }
  }

  Future<void> _removeFrameRuntime(String id, String name) async {
    if (_removingFrame) return;
    final l10n = AppLocalizations.of(context);
    setState(() {
      _removingFrame = true;
      _frameErrors.remove(id);
    });
    try {
      await widget.svc.diagnostics.removeFrames(id);
      if (mounted) {
        widget.svc.toasts.show(
          l10n,
          k: 'ok',
          icon: 'trash',
          title: l10n.clCompFramesGone(name),
        );
      }
    } catch (e) {
      if (mounted) _frameErrors[id] = e;
    } finally {
      if (mounted) {
        setState(() {
          _removingFrame = false;
          _askingFrame = '';
        });
      }
    }
  }

  static String _errorText(Object e) {
    if (e is Problem) {
      final advice = val(e.details['advice'], val(e.details['hint']));
      if (advice.isNotEmpty && !e.message.contains(advice)) {
        return [e.message, advice].where((s) => s.isNotEmpty).join('\n');
      }
      return e.message;
    }
    return e.toString();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = ClassicTokensScope.of(context);
    final store = widget.svc.store;
    final diag = widget.svc.diagnostics;

    return ListenableBuilder(
      listenable: diag,
      builder: (context, _) {
        final c = store.check;
        final job = diag.activeJob('components');
        final x = c != null ? _readCheck(l10n, store, c) : null;

        final lastComp = job != null ? null : diag.latestJob('components');
        final failedComp = (lastComp != null &&
                lastComp['state'] == 'failed' &&
                (x?.fetch ?? false))
            ? lastComp
            : null;

        final classic =
            store.loadError != null || ClassicPaneComp.showClassicOptions(store.list);
        final extra = rows(store.components?['components'])
            .where(
              (p) =>
                  p['optional'] == true &&
                  p['id'] != 'play-store' &&
                  p['id'] != 'kernelsu',
            )
            .toList();
        final insts = store.instances;
        final told = insts.isNotEmpty &&
            insts.every(
              (inst) => const {'installerx', 'stock'}
                  .contains(obj(inst['installer'])['actual']),
            );
        final users = insts
            .where((inst) => obj(inst['installer'])['actual'] == 'installerx')
            .length;

        final storeStatus = diag.storeStatus;
        final ksuStatus = diag.ksuStatus;
        final showShop = classic && storeStatus != null;
        final showKsu = classic && store.ksuOffered && ksuStatus != null;
        final runtimes = diag.frameRuntimes;
        final showOptional = store.componentsError != null ||
            extra.isNotEmpty ||
            showShop ||
            showKsu ||
            runtimes.isNotEmpty;

        final sdkKey =
            ClassicEngineCaps.hasNextEngine(store.list) ? 'next' : 'classic';
        final laterMissing = c != null &&
            rows(c['items']).any(
              (it) =>
                  it['id'] == 'new-instance' &&
                  it['ok'] == false &&
                  it['blocking'] != true,
            ) &&
            rows(c['items']).any(
              (it) => it['id'] == 'components' && it['ok'] == true,
            );

        return ClassicPaneScaffold(
          svc: widget.svc,
          title: l10n.clPageComp,
          fieldKeys: _fieldKeys,
          onEscape: _askingFrame.isNotEmpty
              ? () {
                  if (!_removingFrame) setState(() => _askingFrame = '');
                  return true;
                }
              : null,
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ClassicSection(
                first: true,
                children: [
                  if (store.checking)
                    ClassicTaskRow(
                      task: ClassicTaskSpec(
                        title: l10n.clCompChecking,
                        progress: classicRoamingProgress(),
                      ),
                    )
                  else if (store.checkError != null)
                    ClassicNoticeBanner(
                      spec: ClassicNoticeSpec(
                        tone: 'err',
                        title: l10n.clCompBad,
                        text: _errorText(store.checkError!),
                      ),
                    )
                  else if (c != null && x != null)
                    ClassicNoticeBanner(spec: _verdictOf(l10n, store, c, x)),
                ],
              ),
              if (x?.virt == true)
                ClassicSection(
                  title: l10n.clCompHow,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        children: [
                          Text(
                            '1. ',
                            style: tokens.textStyle(
                              size: 13,
                              color: tokens.ink3,
                              tabular: true,
                            ),
                          ),
                          Expanded(
                            child: Text(
                              l10n.clCompWay1,
                              style: tokens.textStyle(size: 13),
                            ),
                          ),
                          const SizedBox(width: 8),
                          ClassicButton(
                            label: l10n.clActOpen,
                            small: true,
                            onTap: () => unawaited(_openWindowsFeatures()),
                          ),
                        ],
                      ),
                    ),
                    Row(
                      children: [
                        Text(
                          '2. ',
                          style: tokens.textStyle(
                            size: 13,
                            color: tokens.ink3,
                            tabular: true,
                          ),
                        ),
                        Expanded(
                          child: Text(
                            l10n.clCompWay2,
                            style: tokens.textStyle(size: 13),
                          ),
                        ),
                      ],
                    ),
                    ClassicTip(l10n.clCompBios),
                  ],
                ),
              if (job != null || (x?.fetch ?? false))
                ClassicSection(
                  children: [
                    if (job != null)
                      ClassicTaskRow(
                        task: classicRootTask(context, widget.svc, job),
                      )
                    else if (failedComp != null)
                      ClassicNoticeBanner(
                        spec: ClassicNoticeSpec(
                          tone: 'err',
                          title: l10n.clStripGetBad,
                          text: ClassicReceipts.whyTask(
                            l10n,
                            store,
                            failedComp,
                          ).text,
                          acts: [
                            ClassicNoticeBtn(
                              text: l10n.clStripGetOn,
                              onTap: () =>
                                  widget.svc.actions.openComponentFetch(context),
                            ),
                            ClassicNoticeBtn(
                              text: l10n.clCompMirror,
                              onTap: () => widget.svc.actions.openComponentFetch(
                                context,
                                pick: true,
                              ),
                            ),
                            if (ClassicReceipts.isFull(failedComp) &&
                                ClassicReceipts.inRoot(store, failedComp))
                              ClassicNoticeBtn(
                                text: l10n.clStripUsage,
                                onTap: () => widget.svc.pane.openPane(
                                  const ClassicPaneLocation(
                                    kind: 'set',
                                    field: 'usage',
                                  ),
                                ),
                              ),
                          ],
                        ),
                      )
                    else ...[
                      ClassicButton(
                        label: l10n.clActGetComp,
                        iconName: 'download',
                        variant: ClassicButtonVariant.primary,
                        wide: true,
                        onTap: () =>
                            widget.svc.actions.openComponentFetch(context),
                      ),
                      ClassicTip(
                        l10n.clCompGet(ClassicPaneComp.sdkSize[sdkKey]!),
                        center: true,
                      ),
                    ],
                  ],
                ),
              if (x != null &&
                  (x.wrong.isNotEmpty ||
                      x.passed.isNotEmpty ||
                      x.need.isNotEmpty))
                ClassicSection(
                  children: [
                    for (final it in x.wrong)
                      ClassicNoticeBanner(
                        spec: ClassicNoticeSpec(
                          tone: it['ok'] == false
                              ? (it['blocking'] == true ? 'err' : 'warn')
                              : 'idle',
                          title: _itemName(l10n, it),
                          text: [
                            val(it['reason']),
                            if (!(x.fetch && it['id'] == 'new-instance'))
                              val(it['advice']),
                          ].where((s) => s.isNotEmpty).join('\n'),
                        ),
                      ),
                    if (x.passed.isNotEmpty)
                      ClassicFoldRow(
                        title: '',
                        value: x.passed.length == rows(c?['items']).length
                            ? l10n.clCompPass(x.passed.length)
                            : l10n.clCompRest(x.passed.length),
                        child: _PlainRows(
                          items: [
                            for (final it in x.passed)
                              _PlainRowItem(
                                key: val(it['id']),
                                name: _itemName(l10n, it),
                                value: _found(l10n, it),
                                tooltip: val(it['reason']),
                              ),
                          ],
                        ),
                      ),
                    if (x.need.isNotEmpty)
                      ClassicFoldRow(
                        title: l10n.clCompNeed,
                        value:
                            '${x.need.where((p) => p['installed'] == true).length} / ${x.need.length}',
                        showDivider: x.passed.isNotEmpty,
                        child: _PlainRows(
                          items: [
                            for (final p in x.need)
                              () {
                                final installed = p['installed'] == true;
                                final getting = job != null &&
                                    (p['id'] == 'system-image' ||
                                        p['id'] == 'platform-tools');
                                return _PlainRowItem(
                                  key: val(p['id']),
                                  name: ClassicDiagnosticsStore.partName(
                                    l10n,
                                    p,
                                  ),
                                  tooltip: val(p['name']),
                                  value: [
                                    val(p['version']),
                                    val(p['build']),
                                  ].where((s) => s.isNotEmpty).join(' · '),
                                  ok: installed,
                                  note: p['id'] == 'classic-system-image' &&
                                          !installed
                                      ? l10n.clGateImage
                                      : '',
                                  tag: installed
                                      ? ''
                                      : getting
                                      ? l10n.clCompGetting
                                      : laterMissing
                                      ? l10n.clCompLater
                                      : l10n.clCompNo,
                                  tone: installed
                                      ? ''
                                      : getting
                                      ? 'warn'
                                      : laterMissing
                                      ? ''
                                      : 'err',
                                );
                              }(),
                          ],
                        ),
                      ),
                  ],
                ),
              if (showOptional)
                ClassicSection(
                  title: l10n.clCompOpt,
                  children: [
                    if (store.componentsError != null)
                      ClassicNoticeBanner(
                        spec: ClassicNoticeSpec(
                          tone: 'err',
                          title: l10n.clCompOptBad,
                          text: _errorText(store.componentsError!),
                        ),
                      ),
                    if (extra.isNotEmpty)
                      _PlainRows(
                        items: [
                          for (final p in extra)
                            () {
                              final id = val(p['id']);
                              final (name, note) = switch (id) {
                                'launcher' => (
                                  l10n.clCompOwnLauncherName,
                                  l10n.clCompOwnLauncherDesc,
                                ),
                                'ime' => (
                                  l10n.clCompOwnImeName,
                                  l10n.clCompOwnImeDesc,
                                ),
                                'installer' => (
                                  l10n.clCompOwnInstallerName,
                                  l10n.clCompOwnInstallerDesc,
                                ),
                                _ => (val(p['name'], id), ''),
                              };
                              final installed = p['installed'] == true;
                              return _PlainRowItem(
                                key: id,
                                name: name,
                                note: note,
                                value: [
                                  val(p['version']),
                                  val(p['build']),
                                ].where((s) => s.isNotEmpty).join(' · '),
                                ok: installed && id != 'installer',
                                tag: !installed ? l10n.clValNo : '',
                                extraValue: installed && id == 'installer'
                                    ? (!told
                                          ? ''
                                          : users > 0
                                          ? l10n.clCompUsed(users)
                                          : l10n.clCompUnused)
                                    : null,
                              );
                            }(),
                        ],
                      ),
                    if (showShop)
                      KeyedSubtree(
                        key: _fieldKeys['playStore'],
                        child: _FileComponentRow(
                          svc: widget.svc,
                          name: l10n.clPagePlay,
                          kind: 'playstore-import',
                          status: storeStatus,
                          canGet: !ClassicEngineCaps.hasNextEngine(store.list),
                          about: [
                            l10n.clCompPack(
                              val(storeStatus['archive'], 'x86_64-34_r14.zip'),
                            ),
                          ],
                          showTopDivider: extra.isNotEmpty,
                          onPickFiles: () => unawaited(_pickAndImportPlayStore()),
                          onGet: () => widget.svc.actions.openComponentFetch(
                            context,
                            playStore: true,
                          ),
                        ),
                      ),
                    if (showKsu)
                      KeyedSubtree(
                        key: _fieldKeys['ksu'],
                        child: _FileComponentRow(
                          svc: widget.svc,
                          name: l10n.clPageKsu,
                          kind: 'ksu-import',
                          status: ksuStatus,
                          canGet: true,
                          whyDisabled: ksuStatus['download_available'] == true
                              ? ''
                              : l10n.clCompUnreleased,
                          about: [
                            if (ksuStatus['ready'] == true)
                              switch (ksuStatus['lkm_verification']) {
                                'official' => l10n.clCompOfficial,
                                'trusted' => l10n.clCompTrusted,
                                _ => '',
                              }
                            else if (val(ksuStatus['kernel_version']).isNotEmpty)
                              l10n.clCompKernel(
                                val(ksuStatus['kernel_version']),
                              ),
                          ].where((s) => s.isNotEmpty).toList(),
                          showTopDivider: extra.isNotEmpty || showShop,
                          onPickFiles: () => unawaited(_pickAndImportKsu()),
                          onGet: () => unawaited(
                            diag.fetchKernelSU().catchError((e) {
                              if (mounted) widget.svc.toasts.toastError(l10n, e);
                              return <String, dynamic>{};
                            }),
                          ),
                        ),
                      ),
                    for (var idx = 0; idx < runtimes.length; idx++)
                      KeyedSubtree(
                        key: _fieldKeys[val(runtimes[idx]['id'])],
                        child: _FrameRuntimeRow(
                          svc: widget.svc,
                          rt: runtimes[idx],
                          asking: _askingFrame == val(runtimes[idx]['id']),
                          busy: _removingFrame,
                          error: _frameErrors[val(runtimes[idx]['id'])],
                          showTopDivider:
                              extra.isNotEmpty || showShop || showKsu || idx > 0,
                          onAskRemove: () => setState(() {
                            _askingFrame = val(runtimes[idx]['id']);
                            _frameErrors.remove(val(runtimes[idx]['id']));
                          }),
                          onCancelRemove: () =>
                              setState(() => _askingFrame = ''),
                          onConfirmRemove: () => unawaited(
                            _removeFrameRuntime(
                              val(runtimes[idx]['id']),
                              val(runtimes[idx]['name']),
                            ),
                          ),
                          onDismissError: () => setState(
                            () => _frameErrors.remove(val(runtimes[idx]['id'])),
                          ),
                        ),
                      ),
                  ],
                ),
              Container(
                margin: const EdgeInsets.only(top: 18),
                padding: const EdgeInsets.only(top: 18),
                decoration: BoxDecoration(
                  border: Border(top: BorderSide(color: tokens.line)),
                ),
                child: ClassicButton(
                  label: l10n.clCompAgain,
                  iconName: 'refresh',
                  wide: true,
                  disabled: store.checking || job != null,
                  onTap: () => unawaited(store.runCheck(refresh: true)),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _PlainRowItem {
  const _PlainRowItem({
    required this.key,
    required this.name,
    this.note = '',
    this.value = '',
    this.extraValue,
    this.tooltip = '',
    this.href = '',
    this.ok = false,
    this.tag = '',
    this.tone = '',
  });

  final String key;
  final String name;
  final String note;
  final String value;
  final String? extraValue;
  final String tooltip;
  final String href;
  final bool ok;
  final String tag;
  final String tone;
}

class _PlainRows extends StatelessWidget {
  const _PlainRows({required this.items, this.onOpenUrl});

  final List<_PlainRowItem> items;
  final void Function(String url)? onOpenUrl;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();
    final tokens = ClassicTokensScope.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < items.length; i++)
          () {
            final x = items[i];
            final displayVal = x.extraValue ?? x.value;
            final titleWidget = x.href.isNotEmpty && onOpenUrl != null
                ? ClassicLinkText(
                    text: x.name,
                    onTap: () => onOpenUrl!(x.href),
                  )
                : Text(
                    x.name,
                    style: tokens.textStyle(size: 13.5, color: tokens.ink),
                  );
            final row = Container(
              constraints: BoxConstraints(minHeight: x.note.isNotEmpty ? 46 : 36),
              padding: const EdgeInsets.symmetric(vertical: 4),
              decoration: i > 0
                  ? BoxDecoration(
                      border: Border(top: BorderSide(color: tokens.line)),
                    )
                  : null,
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        titleWidget,
                        if (x.note.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 1),
                            child: Text(
                              x.note,
                              style: tokens.textStyle(
                                size: 12,
                                color: tokens.ink3,
                                height: 1.45,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  if (displayVal.isNotEmpty) ...[
                    const SizedBox(width: 10),
                    Text(
                      displayVal,
                      style: tokens.textStyle(
                        size: 13,
                        color: tokens.ink2,
                        tabular: true,
                      ),
                    ),
                  ],
                  if (x.tag.isNotEmpty) ...[
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: switch (x.tone) {
                          'err' => tokens.alarmTint,
                          'warn' => tokens.warnTint,
                          _ => tokens.well,
                        },
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        x.tag,
                        style: tokens.textStyle(
                          size: 11.5,
                          color: switch (x.tone) {
                            'err' => tokens.alarm,
                            'warn' => tokens.warn,
                            _ => tokens.ink2,
                          },
                        ),
                      ),
                    ),
                  ] else if (x.ok) ...[
                    const SizedBox(width: 8),
                    ClassicIcon('check', size: 16, color: tokens.okDot),
                  ],
                ],
              ),
            );
            return x.tooltip.isNotEmpty
                ? Tooltip(message: x.tooltip, child: row)
                : row;
          }(),
      ],
    );
  }
}

class _FileComponentRow extends StatelessWidget {
  const _FileComponentRow({
    required this.svc,
    required this.name,
    required this.kind,
    required this.status,
    required this.canGet,
    this.whyDisabled = '',
    required this.about,
    required this.showTopDivider,
    required this.onPickFiles,
    required this.onGet,
  });

  final ClassicPaneServices svc;
  final String name;
  final String kind;
  final Json status;
  final bool canGet;
  final String whyDisabled;
  final List<String> about;
  final bool showTopDivider;
  final VoidCallback onPickFiles;
  final VoidCallback onGet;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = ClassicTokensScope.of(context);
    final diag = svc.diagnostics;
    final ready = status['ready'] == true;
    final version = val(status['version']);
    final job = diag.activeJob(kind);
    final up = diag.sending;
    final last = job != null ? null : diag.latestJob(kind);
    final refused = diag.refusalOf(kind);
    final taken = up != null ||
        diag.activeJob('components') != null ||
        diag.activeJob('playstore-import') != null ||
        diag.activeJob('ksu-import') != null ||
        diag.activeJob('framegen-fetch') != null;

    final ClassicNoticeSpec? badSpec;
    if (ready || job != null || up != null) {
      badSpec = null;
    } else if (refused != null) {
      badSpec = ClassicNoticeSpec(
        tone: 'err',
        title: l10n.clStripBad,
        text: _PaneCompErr.format(refused),
        onClose: () => diag.forgetRefusal(kind),
      );
    } else if (last != null && last['state'] == 'failed') {
      badSpec = ClassicNoticeSpec(
        tone: 'err',
        title: l10n.clStripBad,
        text: ClassicReceipts.whyTask(l10n, svc.store, last).text,
      );
    } else {
      badSpec = null;
    }

    final fileList = rows(status['files']);

    return Container(
      padding: const EdgeInsets.only(top: 6),
      decoration: showTopDivider
          ? BoxDecoration(border: Border(top: BorderSide(color: tokens.line)))
          : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          ClassicLine(
            name: name,
            note: l10n.clCompA14,
            control: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (ready && version.isNotEmpty) ...[
                  Text(
                    version,
                    style: tokens.textStyle(
                      size: 13,
                      color: tokens.ink2,
                      tabular: true,
                    ),
                  ),
                  const SizedBox(width: 8),
                ],
                if (ready)
                  ClassicIcon('check', size: 16, color: tokens.okDot)
                else ...[
                  ClassicButton(
                    label: l10n.clCompFile,
                    small: true,
                    disabled: taken,
                    onTap: onPickFiles,
                  ),
                  if (canGet) ...[
                    const SizedBox(width: 6),
                    ClassicButton(
                      label: l10n.clCompDown,
                      small: true,
                      disabled: taken || whyDisabled.isNotEmpty,
                      tooltip: whyDisabled,
                      onTap: onGet,
                    ),
                  ],
                ],
              ],
            ),
          ),
          if (job != null)
            ClassicTaskRow(task: classicRootTask(context, svc, job))
          else if (up != null && up.kind == kind)
            ClassicTaskRow(
              task: ClassicTaskSpec(
                title: l10n.clCompSending(
                  up.count,
                  ClassicFormat.fmtBytes(up.bytes),
                ),
                progress: classicRoamingProgress(),
              ),
            ),
          if (badSpec != null) ClassicNoticeBanner(spec: badSpec),
          if (about.isNotEmpty || fileList.isNotEmpty)
            ClassicFoldRow(
              title: l10n.clCompFiles,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final w in about) ClassicTip(w, top: 4),
                  _PlainRows(
                    items: [
                      for (final f in fileList)
                        _PlainRowItem(
                          key: val(f['name']),
                          name: val(f['name']),
                          href: val(f['download_url']),
                          value: (f['size'] is num && (f['size'] as num) > 0)
                              ? ClassicFormat.fmtBytes(f['size'] as num)
                              : '',
                          ok: f['present'] == true,
                        ),
                    ],
                    onOpenUrl: (url) =>
                        unawaited(svc.actions.openExternalUrl(url)),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _FrameRuntimeRow extends StatelessWidget {
  const _FrameRuntimeRow({
    required this.svc,
    required this.rt,
    required this.asking,
    required this.busy,
    required this.error,
    required this.showTopDivider,
    required this.onAskRemove,
    required this.onCancelRemove,
    required this.onConfirmRemove,
    required this.onDismissError,
  });

  final ClassicPaneServices svc;
  final Json rt;
  final bool asking;
  final bool busy;
  final Object? error;
  final bool showTopDivider;
  final VoidCallback onAskRemove;
  final VoidCallback onCancelRemove;
  final VoidCallback onConfirmRemove;
  final VoidCallback onDismissError;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = ClassicTokensScope.of(context);
    final diag = svc.diagnostics;
    final id = val(rt['id']);
    final name = val(rt['name'], id);
    final ready = rt['ready'] == true;
    final version = val(rt['version']);
    final desc = switch (id) {
      'fsr' => l10n.clCompFramesFsr,
      'xess' => l10n.clCompFramesXess,
      'dlss' => l10n.clCompFramesDlss,
      _ => '',
    };
    final fromText = ready
        ? ''
        : l10n.clCompFramesFrom(
            ClassicFormat.fmtBytes(rt['download_bytes'] as num?),
          );
    final note = [desc, fromText].where((s) => s.isNotEmpty).join('\n');

    final job = diag.activeJob('framegen-fetch');
    final last = job != null ? null : diag.latestJob('framegen-fetch');
    final taken = job != null ||
        diag.sending != null ||
        const ['components', 'playstore-import', 'ksu-import']
            .any((k) => diag.activeJob(k) != null);
    final failed = !ready &&
        last != null &&
        last['target'] == id &&
        last['state'] == 'failed';

    return Container(
      padding: const EdgeInsets.only(top: 6),
      decoration: showTopDivider
          ? BoxDecoration(border: Border(top: BorderSide(color: tokens.line)))
          : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          ClassicLine(
            name: name,
            note: note,
            control: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (ready && version.isNotEmpty) ...[
                  Text(
                    version,
                    style: tokens.textStyle(
                      size: 13,
                      color: tokens.ink2,
                      tabular: true,
                    ),
                  ),
                  const SizedBox(width: 8),
                ],
                if (ready) ...[
                  ClassicIcon('check', size: 16, color: tokens.okDot),
                  const SizedBox(width: 8),
                  ClassicButton(
                    label: l10n.clPlayRemove,
                    small: true,
                    disabled: taken || busy,
                    onTap: onAskRemove,
                  ),
                ] else
                  ClassicButton(
                    label: l10n.clCompDown,
                    small: true,
                    disabled: taken,
                    onTap: () => svc.actions.openFrameFetch(id),
                  ),
              ],
            ),
          ),
          if (asking && ready)
            ClassicQuestion(
              text: l10n.clCompFramesDrop(name),
              yesLabel: l10n.clPlayRemove,
              bad: true,
              disabled: busy,
              onCancel: onCancelRemove,
              onConfirm: onConfirmRemove,
            ),
          if (job != null && job['target'] == id)
            ClassicTaskRow(task: classicRootTask(context, svc, job)),
          if (error != null)
            ClassicNoticeBanner(
              spec: ClassicNoticeSpec(
                tone: 'err',
                title: l10n.clStripBad,
                text: _PaneCompErr.format(error!),
                onClose: onDismissError,
              ),
            )
          else if (failed)
            ClassicNoticeBanner(
              spec: ClassicNoticeSpec(
                tone: 'err',
                title: l10n.clStripGetBad,
                text: ClassicReceipts.whyTask(l10n, svc.store, last).text,
              ),
            ),
        ],
      ),
    );
  }
}

abstract final class _PaneCompErr {
  static String format(Object e) {
    if (e is Problem) {
      final advice = val(e.details['advice'], val(e.details['hint']));
      if (advice.isNotEmpty && !e.message.contains(advice)) {
        return [e.message, advice].where((s) => s.isNotEmpty).join('\n');
      }
      return e.message;
    }
    return e.toString();
  }
}
