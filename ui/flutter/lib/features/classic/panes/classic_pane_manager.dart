import 'dart:async';
import 'dart:math' as math;

import 'package:fluent_ui/fluent_ui.dart' show Tooltip;
import 'package:flutter/widgets.dart';

import '../../../backend.dart';
import '../../../brand.dart';
import '../../tools/about_client.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../state/classic_diagnostics_store.dart';
import '../state/classic_format.dart';
import '../state/classic_icons.dart';
import '../state/classic_palette.dart';
import '../state/classic_pane_controller.dart';
import '../state/classic_store.dart';
import '../state/classic_tokens.dart';
import 'classic_pane_parts.dart';

/// Manager settings pane: update, interface style, accent color, language/root,
/// disk usage breakdown, and about (`pane-manager.js` + `update.js` + `palette.js`).
class ClassicPaneManager extends StatefulWidget {
  const ClassicPaneManager({super.key, required this.svc});

  final ClassicPaneServices svc;

  @override
  State<ClassicPaneManager> createState() => _ClassicPaneManagerState();
}

class _ClassicPaneManagerState extends State<ClassicPaneManager> {
  static const String _homeUrl = 'https://github.com/ModAVD/ModAVD';

  final Map<String, GlobalKey> _fieldKeys = {
    'update': GlobalKey(),
    'usage': GlobalKey(),
  };

  final TextEditingController _keyCtrl = TextEditingController();
  final TextEditingController _proxyCtrl = TextEditingController();
  final TextEditingController _mirrorCtrl = TextEditingController();
  final TextEditingController _hexCtrl = TextEditingController();

  List<int>? _askedUpdate;
  String _lastSource = '';

  // Telemetry state
  bool? _bootCountStat;
  bool _bootCountAsking = false;

  // Usage state
  Json? _usageData;
  bool _usageWorking = false;

  // Language switching state
  bool _langBusy = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (!widget.svc.diagnostics.updateByHand) {
        unawaited(widget.svc.diagnostics.checkUpdate());
      }
      unawaited(_loadBootCount());
      if (widget.svc.pane.at?.field == 'usage') {
        unawaited(_countUsage());
      }
    });
  }

  @override
  void dispose() {
    _keyCtrl.dispose();
    _proxyCtrl.dispose();
    _mirrorCtrl.dispose();
    _hexCtrl.dispose();
    super.dispose();
  }

  void _onFieldFocus(String field) {
    if (field == 'usage') {
      unawaited(_countUsage());
    }
  }

  Future<void> _loadBootCount() async {
    final api = widget.svc.store.api;
    if (api == null) return;
    setState(() => _bootCountAsking = true);
    try {
      final res = await api.getBootCount();
      if (mounted) {
        setState(() => _bootCountStat = res['enabled'] == true);
      }
    } catch (_) {
      // Optional; leave disabled until known.
    } finally {
      if (mounted) setState(() => _bootCountAsking = false);
    }
  }

  Future<void> _setBootCount(bool enabled) async {
    final api = widget.svc.store.api;
    if (api == null || _bootCountAsking) return;
    final l10n = AppLocalizations.of(context);
    setState(() => _bootCountAsking = true);
    try {
      final res = await api.putBootCount(enabled);
      if (mounted) {
        setState(() => _bootCountStat = res['enabled'] == true);
      }
    } catch (e) {
      if (mounted) widget.svc.toasts.toastError(l10n, e);
    } finally {
      if (mounted) setState(() => _bootCountAsking = false);
    }
  }

  Future<void> _countUsage() async {
    if (_usageWorking) return;
    final api = widget.svc.store.api;
    if (api == null) return;
    final l10n = AppLocalizations.of(context);
    setState(() {
      _usageWorking = true;
      _usageData = null;
    });
    try {
      final res = await api.get('/usage');
      if (mounted) setState(() => _usageData = res);
    } catch (e) {
      if (mounted) widget.svc.toasts.toastError(l10n, e);
    } finally {
      if (mounted) setState(() => _usageWorking = false);
    }
  }

  void _startUpdate() {
    if (widget.svc.diagnostics.updateBusy) return;
    final running = widget.svc.store.instances
        .where((x) => x['running'] == true)
        .map((x) => x['index'] as int)
        .toList();
    if (running.isEmpty) {
      unawaited(widget.svc.diagnostics.installUpdate(running));
      return;
    }
    setState(() => _askedUpdate = running);
  }

  Future<void> _saveKey() async {
    final value = _keyCtrl.text.trim();
    if (value.isEmpty || widget.svc.diagnostics.updateBusy) return;
    final ok = await widget.svc.diagnostics.setUpdateKey(value);
    if (!ok || !mounted) return;
    _keyCtrl.clear();
    final l10n = AppLocalizations.of(context);
    widget.svc.toasts.show(l10n, k: 'ok', title: l10n.clSaveOk);
    setState(() {});
  }

  Future<void> _clearKey() async {
    if (widget.svc.diagnostics.updateBusy) return;
    final ok = await widget.svc.diagnostics.setUpdateKey('');
    if (!ok || !mounted) return;
    final l10n = AppLocalizations.of(context);
    widget.svc.toasts.show(l10n, k: 'ok', title: l10n.clUpdCleared);
  }

  Future<void> _pickColor(String id) async {
    final l10n = AppLocalizations.of(context);
    try {
      await widget.svc.store.manager.writeThemeColor(
        id == ClassicPalette.defaultId ? '' : id,
      );
    } catch (e) {
      if (mounted) widget.svc.toasts.toastError(l10n, e);
    }
  }

  Future<void> _pickLanguage(String value) async {
    if (_langBusy) return;
    final l10n = AppLocalizations.of(context);
    setState(() => _langBusy = true);
    try {
      await widget.svc.store.manager.writeLanguage(value);
    } catch (e) {
      if (mounted) widget.svc.toasts.toastError(l10n, e);
    } finally {
      if (mounted) setState(() => _langBusy = false);
    }
  }

  static String _errText(Object? error, [String fallback = '']) {
    if (error == null) return fallback;
    if (error is Problem) {
      final adv = val(error.details['advice'], fallback);
      return [error.message, adv].where((s) => s.isNotEmpty).join('\n');
    }
    if (error is Map) {
      final adv = val(error['advice'], fallback);
      return [val(error['message']), adv].where((s) => s.isNotEmpty).join('\n');
    }
    return error.toString();
  }

  static String _errField(Object? error, String key) {
    if (error is Problem) return val(error.details[key]);
    if (error is Map) return val(error[key]);
    return '';
  }

  String _swatchName(AppLocalizations l10n, String id) => switch (id) {
        'coral' => l10n.clPalCoral,
        'amber' => l10n.clPalAmber,
        'pine' => l10n.clPalPine,
        'lake' => l10n.clPalLake,
        'sea' => l10n.clPalSea,
        'wist' => l10n.clPalWist,
        'sakura' => l10n.clPalSakura,
        'graphite' => l10n.clPalGraphite,
        _ => l10n.clPalOwn,
      };

  String _inPageLang(AppLocalizations l10n, String path) =>
      'https://modavd.github.io/${l10n.localeName.startsWith('en') ? 'en/' : ''}$path';

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = ClassicTokensScope.of(context);
    final store = widget.svc.store;
    final diag = widget.svc.diagnostics;
    final manager = store.manager;

    return ListenableBuilder(
      listenable: Listenable.merge([
        diag,
        manager.themeStyle,
        manager.themeColor,
        manager.uiPreferences,
      ]),
      builder: (context, _) {
        final upd = diag.updateNow(l10n);
        if (_askedUpdate != null && !upd.can) {
          _askedUpdate = null;
        }
        final src = diag.sourceNow();
        if (_lastSource != src.source) {
          if (_lastSource.isNotEmpty) _keyCtrl.clear();
          _lastSource = src.source;
        }

        final colorId = ClassicPalette.byId(manager.themeColor.value).id;
        final prefs = manager.uiPreferences.value;
        final langPref = prefs.languageChoice ?? 'auto';
        final sysCode = prefs.systemLanguage ?? 'en';
        final sysName = sysCode.startsWith('zh') ? '简体中文' : 'English';
        final rootPath = val(
          obj(store.info?['root'])['root'],
          val(store.list?['root']),
        );

        return ClassicPaneScaffold(
          svc: widget.svc,
          title: l10n.clPageSet,
          fieldKeys: _fieldKeys,
          onFieldFocus: _onFieldFocus,
          onEscape: _askedUpdate != null
              ? () {
                  setState(() => _askedUpdate = null);
                  return true;
                }
              : null,
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // ---- 更新
              KeyedSubtree(
                key: _fieldKeys['update'],
                child: _buildUpdateSection(context, l10n, tokens, upd, src),
              ),

              // ---- 界面风格 (FlutterUI Fluent <-> Classic switcher)
              ClassicSection(
                title: l10n.themeStyle,
                children: [
                  ClassicRadios<ModAvdThemeStyle>(
                    key: const ValueKey('theme-style-choice'),
                    value: manager.themeStyle.value,
                    options: [
                      ClassicRadioOption(
                        value: ModAvdThemeStyle.fluent,
                        label: l10n.themeStyleFluent,
                      ),
                      ClassicRadioOption(
                        value: ModAvdThemeStyle.classic,
                        label: l10n.themeStyleClassic,
                      ),
                    ],
                    onChanged: widget.svc.actions.switchThemeStyle,
                  ),
                  ClassicTip(l10n.themeStyleHint, top: 8),
                ],
              ),

              ClassicSection(
                title: l10n.workspaceLayout,
                children: [
                  ClassicRadios<bool>(
                    key: const ValueKey('workspace-layout-choice'),
                    value: manager.cardWorkspace,
                    options: [
                      ClassicRadioOption(value: false, label: l10n.navigationLayout),
                      ClassicRadioOption(value: true, label: l10n.cardPanelLayout),
                    ],
                    onChanged: manager.setCardWorkspace,
                  ),
                  ClassicTip(l10n.workspaceLayoutHint, top: 8),
                ],
              ),

              // ---- 颜色
              ClassicSection(
                title: l10n.clPalTitle,
                trailing: Text(
                  _swatchName(l10n, colorId),
                  style: tokens.textStyle(size: 12, color: tokens.ink2),
                ),
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: 5,
                      horizontal: 5,
                    ),
                    child: _SwatchRow(
                      swatches: ClassicPalette.presets,
                      activeId: colorId,
                      dark: tokens.dark,
                      size: 30,
                      radius: 15,
                      onPick: (id) {
                        _hexCtrl.clear();
                        unawaited(_pickColor(id));
                      },
                      tooltipOf: (p, _) => _swatchName(l10n, p.id),
                    ),
                  ),
                  const SizedBox(height: 6),
                  ClassicFoldRow(
                    title: l10n.clPalMore,
                    showDivider: true,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _SwatchGrid(
                          swatches: ClassicPalette.grid,
                          activeId: colorId,
                          dark: tokens.dark,
                          onPick: (id) {
                            _hexCtrl.clear();
                            unawaited(_pickColor(id));
                          },
                          tooltipOf: (i) {
                            final idx = (i % 12) + 1;
                            return switch (i ~/ 12) {
                              0 => l10n.clPalVivid(idx),
                              1 => l10n.clPalSoft(idx),
                              _ => l10n.clPalPlain(idx),
                            };
                          },
                        ),
                        const SizedBox(height: 10),
                        ClassicTextBox(
                          controller: _hexCtrl,
                          mono: true,
                          maxLength: 7,
                          placeholder: '#2F6FDE',
                          onChanged: (v) {
                            final p = ClassicPalette.ofHex(v);
                            if (p != null) unawaited(_pickColor(p.id));
                          },
                        ),
                      ],
                    ),
                  ),
                ],
              ),

              // ---- 通用
              ClassicSection(
                title: l10n.clGenTitle,
                children: [
                  ClassicLine(
                    name: l10n.clGenLang,
                    control: SizedBox(
                      width: 188,
                      child: ClassicChoice<String>(
                        value: langPref,
                        disabled: _langBusy,
                        groups: [
                          ClassicChoiceGroup(
                            items: [
                              ClassicChoiceItem(
                                value: 'auto',
                                label: l10n.clGenAuto(sysName),
                              ),
                              const ClassicChoiceItem(
                                value: 'zh-CN',
                                label: '简体中文',
                              ),
                              const ClassicChoiceItem(
                                value: 'en',
                                label: 'English',
                              ),
                            ],
                          ),
                        ],
                        onChanged: (v) => unawaited(_pickLanguage(v)),
                      ),
                    ),
                  ),
                  ClassicLine(
                    name: l10n.clGenRoot,
                    showDivider: true,
                    control: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 150),
                          child: Tooltip(
                            message: rootPath,
                            child: Text(
                              rootPath,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: tokens.textStyle(
                                size: 12.5,
                                mono: true,
                                color: tokens.ink2,
                              ),
                            ),
                          ),
                        ),
                        if (store.hostCan('open_folders')) ...[
                          const SizedBox(width: 6),
                          ClassicIconButton(
                            iconName: 'folder',
                            tooltip: l10n.clGenOpenRoot,
                            disabled: rootPath.isEmpty,
                            onTap: () => unawaited(
                              widget.svc.actions.openFolder(context, 'root'),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  ClassicLine(
                    name: l10n.clGenStat,
                    note: l10n.clGenStatNote,
                    showDivider: true,
                    titleSuffix: Padding(
                      padding: const EdgeInsets.only(left: 8),
                      child: ClassicLinkText(
                        text: l10n.clGenPrivacy,
                        onTap: () => unawaited(
                          widget.svc.actions.openExternalUrl(
                            _inPageLang(l10n, 'guide/privacy'),
                          ),
                        ),
                      ),
                    ),
                    control: ClassicSwitch(
                      value: _bootCountStat == true,
                      disabled: _bootCountStat == null || _bootCountAsking,
                      label: l10n.clGenStat,
                      onChanged: (on) => unawaited(_setBootCount(on)),
                    ),
                  ),
                ],
              ),

              // ---- 存储空间
              KeyedSubtree(
                key: _fieldKeys['usage'],
                child: _buildUsageSection(context, l10n, tokens, store),
              ),

              // ---- 关于
              ClassicSection(children: [
                ClassicEntryRow(
                  iconName: 'info',
                  label: l10n.aboutTitle,
                  note: l10n.aboutSummary,
                  onTap: () => widget.svc.pane.openPane(
                    const ClassicPaneLocation(kind: 'set', page: 'about'),
                  ),
                ),
              ]),
            ],
          ),
        );
      },
    );
  }

  Widget _buildUpdateSection(
    BuildContext context,
    AppLocalizations l10n,
    ClassicTokens tokens,
    ClassicUpdateView upd,
    ({String source, bool mirror, bool set, String tail, Object? error}) src,
  ) {
    final store = widget.svc.store;
    final diag = widget.svc.diagnostics;
    final cur = upd.cur.isNotEmpty ? l10n.clUpdCur(upd.cur) : '';
    final v = store.updateRaw ?? const <String, dynamic>{};

    if (diag.updateByHand) {
      final root = store.hostCan('update') && store.updateRaw != null;
      return ClassicSection(
        first: true,
        title: l10n.clUpdTitle,
        children: [
          ClassicNoticeBanner(
            spec: ClassicNoticeSpec(
              tone: 'idle',
              title: root ? l10n.clUpdManualRoot : l10n.clUpdManual,
              text: root
                  ? [
                      cur,
                      val(v['not_updatable_reason']),
                      val(v['advice']),
                    ].where((s) => s.isNotEmpty).join('\n')
                  : cur,
            ),
          ),
        ],
      );
    }

    final byHand = v['can_install'] == false;
    final againBtn = ClassicNoticeBtn(
      text: l10n.clUpdCheck,
      onTap: () => unawaited(diag.checkUpdate()),
    );

    final ClassicNoticeSpec? stateSpec = _askedUpdate != null
        ? null
        : switch (upd.state) {
            'check' => ClassicNoticeSpec(
              tone: 'idle',
              title: l10n.clUpdChecking,
              text: cur,
            ),
            'leave' => ClassicNoticeSpec(
              tone: 'idle',
              title: l10n.clUpdLeave,
            ),
            'bad' => ClassicNoticeSpec(
              tone: 'err',
              title: byHand ? l10n.clUpdUnchecked : l10n.clUpdBad,
              text: byHand
                  ? _errText(upd.error)
                  : v['proxy_set'] == true
                  ? _errText(upd.error, l10n.clUpdProxyCheck)
                  : (src.set && _errField(upd.error, 'advice').isNotEmpty)
                  ? _errText(upd.error)
                  : src.mirror
                  ? l10n.clUpdBadMir
                  : l10n.clUpdBadGh,
              acts: [
                ClassicNoticeBtn(
                  text: l10n.clActRetry,
                  onTap: () => unawaited(diag.checkUpdate()),
                ),
              ],
            ),
            'fail' => ClassicNoticeSpec(
              tone: 'err',
              title: l10n.clUpdFail,
              text: [
                _errText(upd.error),
                if (upd.cur.isNotEmpty) l10n.clUpdFailNote(upd.cur),
              ].where((s) => s.isNotEmpty).join('\n'),
              more: _errField(upd.error, 'output'),
              acts: [
                ClassicNoticeBtn(
                  text: l10n.clActRetry,
                  onTap: () {
                    if (upd.can) {
                      _startUpdate();
                    } else {
                      unawaited(diag.checkUpdate());
                    }
                  },
                ),
              ],
            ),
            'min' => ClassicNoticeSpec(
              tone: 'warn',
              title: l10n.clUpdMin(upd.min),
              text: [
                l10n.clUpdMinNote(upd.latest),
                upd.advice,
              ].where((s) => s.isNotEmpty).join('\n'),
              acts: [
                ClassicNoticeBtn(
                  text: l10n.clUpdPage,
                  onTap: () => unawaited(
                    widget.svc.actions.openExternalUrl(
                      '$_homeUrl/releases/tag/v${upd.min}',
                    ),
                  ),
                ),
              ],
            ),
            'has' => ClassicNoticeSpec(
              tone: 'ok',
              title: l10n.clUpdHas(upd.latest),
              text: [
                upd.repair,
                upd.size > 0
                    ? (upd.cur.isNotEmpty
                          ? l10n.clUpdCurSize(
                              upd.cur,
                              ClassicFormat.shortBytes(upd.size),
                            )
                          : l10n.clUpdSize(ClassicFormat.shortBytes(upd.size)))
                    : cur,
                if (upd.ahead.isNotEmpty) l10n.clUpdAhead(upd.ahead),
                upd.why,
              ].where((s) => s.isNotEmpty).join('\n'),
            ),
            'missing' => ClassicNoticeSpec(
              tone: 'warn',
              title: upd.repair,
              text: upd.why,
              acts: [againBtn],
            ),
            _ => ClassicNoticeSpec(
              tone: upd.checked ? 'ok' : 'idle',
              title: upd.checked ? l10n.clUpdLatest : cur,
              text: [
                if (upd.checked && cur.isNotEmpty) cur,
                if (upd.ahead.isNotEmpty) l10n.clUpdAhead(upd.ahead),
                upd.why,
              ].where((s) => s.isNotEmpty).join('\n'),
              acts: [againBtn],
            ),
          };

    final busy = diag.updateBusy;
    final secrets = store.hostCan('update_credentials');
    final chan = diag.channelNow();
    final chanNote = chan.channel == 'beta'
        ? l10n.clUpdChannelBetaNote
        : (chan.back.isNotEmpty ? l10n.clUpdChannelBack(chan.back) : '');

    return ClassicSection(
      first: true,
      title: l10n.clUpdTitle,
      children: [
        if (stateSpec != null) ClassicNoticeBanner(spec: stateSpec),
        if (upd.job != null && upd.state == 'run')
          ClassicTaskRow(
            task: classicRootTask(
              context,
              widget.svc,
              upd.job!,
              upd.latest.isNotEmpty
                  ? l10n.clUpdTo(upd.latest)
                  : l10n.clJobUpdate,
            ),
          )
        else if (upd.state == 'start')
          ClassicTaskRow(
            task: ClassicTaskSpec(
              title: upd.latest.isNotEmpty
                  ? l10n.clUpdTo(upd.latest)
                  : l10n.clJobUpdate,
              progress: classicRoamingProgress(),
            ),
          ),
        if ((upd.state == 'has' || upd.state == 'bad') &&
            upd.can &&
            _askedUpdate == null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: ClassicButton(
              label: l10n.clUpdTitle,
              iconName: 'download',
              variant: ClassicButtonVariant.primary,
              wide: true,
              onTap: _startUpdate,
            ),
          ),
        if (_askedUpdate != null)
          ClassicQuestion(
            text: l10n.clUpdAsk(_askedUpdate!.length),
            yesLabel: l10n.clUpdYes,
            onCancel: () => setState(() => _askedUpdate = null),
            onConfirm: () {
              final list = List<int>.from(_askedUpdate!);
              setState(() => _askedUpdate = null);
              unawaited(diag.installUpdate(list));
            },
          ),
        if (upd.warning.isNotEmpty) ClassicTip(upd.warning),
        if (secrets) ...[
          ClassicLine(
            name: l10n.clUpdSrc,
            showDivider: true,
            control: SizedBox(
              width: 188,
              child: ClassicRadios<String>(
                value: src.source,
                disabled: busy,
                compact: true,
                options: [
                  const ClassicRadioOption(value: 'github', label: 'GitHub'),
                  ClassicRadioOption(
                    value: 'mirrorchyan',
                    label: l10n.clUpdMirror,
                  ),
                ],
                onChanged: (v) {
                  if (!busy) unawaited(diag.setUpdateSource(v));
                },
              ),
            ),
          ),
          if (src.set)
            ClassicLine(
              name: src.mirror ? 'CDK' : 'GitHub token',
              control: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '•••• ${src.tail}',
                    style: tokens.textStyle(
                      size: 13,
                      mono: true,
                      color: tokens.ink2,
                    ),
                  ),
                  const SizedBox(width: 8),
                  ClassicButton(
                    label: l10n.clActClear,
                    small: true,
                    disabled: busy,
                    onTap: () => unawaited(_clearKey()),
                  ),
                ],
              ),
            )
          else
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                children: [
                  Expanded(
                    child: ClassicTextBox(
                      controller: _keyCtrl,
                      mono: true,
                      obscure: true,
                      maxLength: 256,
                      placeholder: src.mirror ? 'CDK' : l10n.clUpdToken,
                      onChanged: (_) => setState(() {}),
                      onSubmitted: (_) => unawaited(_saveKey()),
                    ),
                  ),
                  const SizedBox(width: 8),
                  ClassicButton(
                    label: l10n.clActSave,
                    disabled: busy || _keyCtrl.text.trim().isEmpty,
                    onTap: () => unawaited(_saveKey()),
                  ),
                ],
              ),
            ),
          if (src.error != null)
            ClassicTip(_errText(src.error), tone: 'bad'),
        ],
        ClassicLine(
          name: l10n.clUpdChannel,
          showDivider: true,
          control: SizedBox(
            width: 188,
            child: ClassicRadios<String>(
              value: chan.channel,
              disabled: busy,
              compact: true,
              options: [
                ClassicRadioOption(
                  value: 'stable',
                  label: l10n.clUpdChannelStable,
                ),
                ClassicRadioOption(
                  value: 'beta',
                  label: l10n.clUpdChannelBeta,
                ),
              ],
              onChanged: (v) {
                if (!busy) unawaited(diag.setUpdateChannel(v));
              },
            ),
          ),
        ),
        if (chanNote.isNotEmpty) ClassicTip(chanNote, top: 2),
        if (chan.error != null) ClassicTip(_errText(chan.error), tone: 'bad'),
        _UpdateAddressRow(
          svc: widget.svc,
          field: 'proxy',
          name: l10n.clUpdProxy,
          placeholder: '127.0.0.1:7890',
          saveLabel: l10n.clUpdProxySave,
          noteText: l10n.clUpdProxyNote,
          controller: _proxyCtrl,
        ),
        _UpdateAddressRow(
          svc: widget.svc,
          field: 'github_mirror',
          name: l10n.clUpdGithubMirror,
          placeholder: 'https://mirror.example/',
          saveLabel: l10n.clUpdMirrorSave,
          noteText: l10n.clUpdMirrorNote,
          controller: _mirrorCtrl,
        ),
      ],
    );
  }

  Widget _buildUsageSection(
    BuildContext context,
    AppLocalizations l10n,
    ClassicTokens tokens,
    ClassicStore store,
  ) {
    final data = _usageData;
    final parts = [
      ('instances_bytes', l10n.clUsageInst, tokens.coral),
      (
        'components_bytes',
        l10n.clUsageProg,
        Color.lerp(tokens.panel, tokens.coral, 0.52)!,
      ),
      ('cache_bytes', l10n.clUsageCache, tokens.ink2),
      (
        'logs_bytes',
        l10n.clUsageLog,
        Color.lerp(tokens.panel, tokens.ink3, 0.66)!,
      ),
      ('other_bytes', l10n.clUsageOther, tokens.line2),
    ];

    final drive = ClassicFormat.driveOf(val(store.list?['root']));
    final freeBytes = data?['free_bytes'] as num?;
    final freeGb = freeBytes != null ? (freeBytes / (1 << 30)).round() : null;
    final totalBytes = (data?['total_bytes'] as num?) ?? 0;
    final instList = rows(data?['instances'])
      ..sort(
        (a, b) => ((b['total_bytes'] as num?) ?? 0).compareTo(
          (a['total_bytes'] as num?) ?? 0,
        ),
      );
    final unread = (data?['unreadable'] as num?)?.toInt() ?? 0;
    final skippedLinks = (data?['skipped_links'] as num?)?.toInt() ?? 0;

    return ClassicSection(
      title: l10n.clPageDisk,
      children: [
        if (!_usageWorking && data == null)
          ClassicButton(
            label: l10n.clStripUsage,
            iconName: 'disk',
            wide: true,
            onTap: () => unawaited(_countUsage()),
          ),
        if (_usageWorking)
          ClassicMeter(progress: classicRoamingProgress(l10n.clUsageIng)),
        if (data != null) ...[
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.clUsageUsed,
                      style: tokens.textStyle(size: 12, color: tokens.ink3),
                    ),
                    Text(
                      ClassicFormat.fmtBytes(totalBytes),
                      style: tokens.textStyle(
                        size: 16,
                        weight: FontWeight.w600,
                        tabular: true,
                      ),
                    ),
                  ],
                ),
              ),
              if (freeGb != null)
                Text(
                  drive.isNotEmpty
                      ? l10n.clCompLeft(drive, '$freeGb')
                      : l10n.clUsageLeft('$freeGb'),
                  style: tokens.textStyle(
                    size: 12.5,
                    color: tokens.ink2,
                    tabular: true,
                  ),
                ),
              const SizedBox(width: 6),
              ClassicIconButton(
                iconName: 'refresh',
                tooltip: l10n.clUsageAgain,
                onTap: () => unawaited(_countUsage()),
              ),
            ],
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 8,
            child: Row(
              children: [
                for (var idx = 0; idx < parts.length; idx++)
                  if (((data[parts[idx].$1] as num?) ?? 0) > 0) ...[
                    if (idx > 0 &&
                        parts
                            .sublist(0, idx)
                            .any((p) => ((data[p.$1] as num?) ?? 0) > 0))
                      const SizedBox(width: 2),
                    Expanded(
                      flex: math.max(
                        1,
                        (((data[parts[idx].$1] as num) /
                                    math.max(1, totalBytes / 200))
                                .round())
                            .clamp(1, 100000),
                      ),
                      child: Container(
                        decoration: BoxDecoration(
                          color: parts[idx].$3,
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                    ),
                  ],
              ],
            ),
          ),
          const SizedBox(height: 8),
          if (instList.isNotEmpty)
            ClassicFoldRow(
              title: l10n.clUsageInst,
              value: ClassicFormat.fmtBytes(data['instances_bytes'] as num?),
              leading: _UseDot(color: parts[0].$3),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var idx = 0; idx < instList.length; idx++)
                    ClassicLine(
                      name: ClassicFormat.label(
                        store.instanceByIndex(instList[idx]['index'] as int?) ??
                            instList[idx],
                      ),
                      note: l10n.clUsageParts(
                        ClassicFormat.fmtBytes(
                          instList[idx]['data_bytes'] as num?,
                        ),
                        ClassicFormat.fmtBytes(
                          instList[idx]['overlay_bytes'] as num?,
                        ),
                        ClassicFormat.fmtBytes(
                          instList[idx]['other_bytes'] as num?,
                        ),
                      ),
                      showDivider: idx > 0,
                      control: Text(
                        ClassicFormat.fmtBytes(
                          instList[idx]['total_bytes'] as num?,
                        ),
                        style: tokens.textStyle(
                          size: 13,
                          color: tokens.ink2,
                          tabular: true,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          for (var idx = 1; idx < parts.length; idx++)
            ClassicLine(
              name: parts[idx].$2,
              leading: _UseDot(color: parts[idx].$3),
              showDivider: idx > 1 || instList.isNotEmpty,
              control: Text(
                ClassicFormat.fmtBytes(data[parts[idx].$1] as num?),
                style: tokens.textStyle(
                  size: 13,
                  color: tokens.ink2,
                  tabular: true,
                ),
              ),
            ),
          if (data['external_instances'] == true ||
              unread > 0 ||
              skippedLinks > 0)
            ClassicTip(
              [
                if (data['external_instances'] == true) l10n.clStorageTotal,
                if (unread > 0) l10n.clUsageUnread(unread),
                if (skippedLinks > 0) l10n.clUsageLinks(skippedLinks),
              ].join('\n'),
            ),
          ClassicTip(l10n.clUsageTip),
        ],
      ],
    );
  }
}

class _UpdateAddressRow extends StatefulWidget {
  const _UpdateAddressRow({
    required this.svc,
    required this.field,
    required this.name,
    required this.placeholder,
    required this.saveLabel,
    required this.noteText,
    required this.controller,
  });

  final ClassicPaneServices svc;
  final String field;
  final String name;
  final String placeholder;
  final String saveLabel;
  final String noteText;
  final TextEditingController controller;

  @override
  State<_UpdateAddressRow> createState() => _UpdateAddressRowState();
}

class _UpdateAddressRowState extends State<_UpdateAddressRow> {
  bool get _isMirror => widget.field == 'github_mirror';

  String _mode() {
    final v = widget.svc.store.updateRaw;
    if (_isMirror) return val(v?['github_mirror_mode'], 'auto');
    return v?['proxy_set'] == true ? 'custom' : 'auto';
  }

  String _draft() {
    final value = widget.controller.text.trim();
    if (_isMirror && !RegExp(r'^https://', caseSensitive: false).hasMatch(value)) {
      return '';
    }
    return value;
  }

  Future<void> _save([String next = 'custom']) async {
    final diag = widget.svc.diagnostics;
    final value = next == 'custom'
        ? _draft()
        : next == 'off'
        ? 'off'
        : '';
    if (diag.updateBusy ||
        (next == 'custom' ? value.isEmpty : next == _mode())) {
      return;
    }
    final ok = await diag.setUpdateAddress(widget.field, value);
    if (!ok || !mounted) return;
    if (next == 'custom' && widget.controller.text.trim() == value) {
      widget.controller.clear();
    }
    final l10n = AppLocalizations.of(context);
    widget.svc.toasts.show(
      l10n,
      k: 'ok',
      title: (_isMirror || value.isNotEmpty)
          ? l10n.clSaveOk
          : l10n.clUpdCleared,
    );
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final diag = widget.svc.diagnostics;
    final busy = diag.updateBusy;
    final error = diag.addressError(widget.field);
    final current = _mode();
    final modeText = switch (current) {
      'custom' => _isMirror ? l10n.clUpdMirrorCustom : l10n.clUpdProxySet,
      'off' => l10n.clUpdMirrorOff,
      _ => l10n.clUpdAddressAuto,
    };
    final draft = _draft();
    final waitingCheck = widget.controller.text.trim().isNotEmpty &&
        diag.updateNow(l10n).state == 'check';

    return ClassicFoldRow(
      title: widget.name,
      value: modeText,
      showDivider: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_isMirror) ClassicTip(l10n.clUpdMirrorNotice, top: 2),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: ClassicTextBox(
                  controller: widget.controller,
                  mono: true,
                  placeholder: widget.placeholder,
                  onChanged: (_) => setState(() {}),
                  onSubmitted: (_) => unawaited(_save()),
                ),
              ),
              const SizedBox(width: 8),
              ClassicButton(
                label: widget.saveLabel,
                disabled: busy || draft.isEmpty,
                onTap: () => unawaited(_save()),
              ),
            ],
          ),
          if (error != null)
            ClassicTip(_PaneManagerErr.format(error), tone: 'bad', top: 6),
          if (_isMirror || current != 'auto') ...[
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: ClassicButton(
                    label: l10n.clUpdAddressReset,
                    disabled: busy || current == 'auto',
                    onTap: () => unawaited(_save('auto')),
                  ),
                ),
                if (_isMirror) ...[
                  const SizedBox(width: 8),
                  Expanded(
                    child: ClassicButton(
                      label: l10n.clUpdMirrorOff,
                      disabled: busy || current == 'off',
                      onTap: () => unawaited(_save('off')),
                    ),
                  ),
                ],
              ],
            ),
          ],
          ClassicTip(
            waitingCheck ? l10n.clUpdAddressWait : widget.noteText,
            top: 8,
          ),
        ],
      ),
    );
  }
}

class _SwatchRow extends StatelessWidget {
  const _SwatchRow({
    required this.swatches,
    required this.activeId,
    required this.dark,
    required this.size,
    required this.radius,
    required this.onPick,
    required this.tooltipOf,
  });

  final List<ClassicSwatch> swatches;
  final String activeId;
  final bool dark;
  final double size;
  final double radius;
  final ValueChanged<String> onPick;
  final String Function(ClassicSwatch, int) tooltipOf;

  @override
  Widget build(BuildContext context) {
    final base = ClassicTokens.baseMap(dark: dark);
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (var i = 0; i < swatches.length; i++)
          _SwatchButton(
            swatch: swatches[i],
            base: base,
            dark: dark,
            selected: swatches[i].id == activeId,
            size: size,
            radius: radius,
            tooltip: tooltipOf(swatches[i], i),
            onTap: () => onPick(swatches[i].id),
          ),
      ],
    );
  }
}

class _SwatchGrid extends StatelessWidget {
  const _SwatchGrid({
    required this.swatches,
    required this.activeId,
    required this.dark,
    required this.onPick,
    required this.tooltipOf,
  });

  final List<ClassicSwatch> swatches;
  final String activeId;
  final bool dark;
  final ValueChanged<String> onPick;
  final String Function(int) tooltipOf;

  @override
  Widget build(BuildContext context) {
    final base = ClassicTokens.baseMap(dark: dark);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var row = 0; row < 3; row++) ...[
          if (row > 0) const SizedBox(height: 7),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (var col = 0; col < 12; col++)
                () {
                  final i = row * 12 + col;
                  if (i >= swatches.length) return const SizedBox(width: 22);
                  return _SwatchButton(
                    swatch: swatches[i],
                    base: base,
                    dark: dark,
                    selected: swatches[i].id == activeId,
                    size: 22,
                    radius: 7,
                    tooltip: tooltipOf(i),
                    onTap: () => onPick(swatches[i].id),
                  );
                }(),
            ],
          ),
        ],
      ],
    );
  }
}

class _SwatchButton extends StatelessWidget {
  const _SwatchButton({
    required this.swatch,
    required this.base,
    required this.dark,
    required this.selected,
    required this.size,
    required this.radius,
    required this.tooltip,
    required this.onTap,
  });

  final ClassicSwatch swatch;
  final Map<String, Color> base;
  final bool dark;
  final bool selected;
  final double size;
  final double radius;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = ClassicTokensScope.of(context);
    final chip = ClassicPalette.chipOf(base, swatch, dark: dark);
    return Tooltip(
      message: tooltip,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          onTap: onTap,
          child: Semantics(
            selected: selected,
            button: true,
            label: tooltip,
            child: Container(
              width: size,
              height: size,
              decoration: BoxDecoration(
                color: chip.fill,
                borderRadius: BorderRadius.circular(radius),
                boxShadow: !selected
                    ? null
                    : tokens.highContrast
                    ? [
                        BoxShadow(
                          color: tokens.hcHighlight ?? tokens.coral,
                          spreadRadius: 4.5,
                        ),
                        BoxShadow(color: tokens.panel, spreadRadius: 2.5),
                      ]
                    : [
                        BoxShadow(color: tokens.ink3, spreadRadius: 4.5),
                        BoxShadow(color: tokens.panel, spreadRadius: 2.5),
                      ],
              ),
              alignment: Alignment.center,
              child: selected
                  ? ClassicIcon(
                      'check',
                      size: size * 0.56,
                      color: chip.tick,
                      strokeWidth: 2.5,
                    )
                  : null,
            ),
          ),
        ),
      ),
    );
  }
}

class _UseDot extends StatelessWidget {
  const _UseDot({required this.color});
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 10,
      height: 10,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(3),
      ),
    );
  }
}

abstract final class _PaneManagerErr {
  static String format(Object e) {
    if (e is Problem) {
      final adv = val(e.details['advice']);
      return [e.message, adv].where((s) => s.isNotEmpty).join('\n');
    }
    if (e is Map) {
      final adv = val(e['advice']);
      return [val(e['message']), adv].where((s) => s.isNotEmpty).join('\n');
    }
    return e.toString();
  }
}

class ClassicPaneAbout extends StatelessWidget {
  const ClassicPaneAbout({super.key, required this.svc});
  final ClassicPaneServices svc;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return ClassicPaneScaffold(
      svc: svc,
      title: l.aboutTitle,
      body: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        AboutClient(
          classic: ClassicTokensScope.of(context),
          managerVersion: val(svc.store.info?['version']),
          apiVersion: val(svc.store.info?['api_version']),
          packageVersion: val(svc.store.updateRaw?['current_version']),
        ),
        const SizedBox(height: 12),
        ClassicLinkText(
          text: l.clGenHome,
          onTap: () => unawaited(svc.actions.openExternalUrl(_ClassicPaneManagerState._homeUrl)),
        ),
      ]),
    );
  }
}
