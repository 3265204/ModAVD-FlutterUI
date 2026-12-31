import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../../backend.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../state/classic_card_look.dart';
import '../state/classic_inst_rows.dart';
import '../state/classic_pane_controller.dart';
import '../state/classic_tokens.dart';
import 'classic_pane_parts.dart';

/// Instance app manager, APK installer & card pinning pane (`pane-apps.js`).
class ClassicPaneApps extends StatefulWidget {
  const ClassicPaneApps({super.key, required this.svc, required this.inst});

  final ClassicPaneServices svc;
  final Json inst;

  @override
  State<ClassicPaneApps> createState() => _ClassicPaneAppsState();
}

class _ClassicPaneAppsState extends State<ClassicPaneApps> {
  final TextEditingController _pkgCtrl = TextEditingController();
  final FocusNode _pkgFocus = FocusNode();
  final Map<String, GlobalKey> _fieldKeys = {'apps': GlobalKey()};
  bool _sysOpen = false;
  bool _byPkgOpen = false;
  String _pkgError = '';

  static final RegExp _targetRegex = RegExp(
    r'^[A-Za-z]\w*(\.[A-Za-z]\w*)+(/[\w.$]+)?$',
  );

  int get _index => widget.inst['index'] as int;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      widget.svc.apps.readApps(_index);
      widget.svc.apps.needApps(widget.inst);
    });
  }

  @override
  void didUpdateWidget(covariant ClassicPaneApps oldWidget) {
    super.didUpdateWidget(oldWidget);
    final idxChanged = oldWidget.inst['index'] != widget.inst['index'];
    if (idxChanged) {
      _pkgError = '';
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (idxChanged) widget.svc.apps.readApps(_index);
      widget.svc.apps.needApps(widget.inst);
    });
  }

  @override
  void dispose() {
    _pkgCtrl.dispose();
    _pkgFocus.dispose();
    super.dispose();
  }

  void _openTyped(ClassicAppsLook can) {
    if (can.act.isEmpty) return;
    final l10n = AppLocalizations.of(context);
    final raw = _pkgCtrl.text.trim();
    if (!_targetRegex.hasMatch(raw)) {
      setState(() => _pkgError = l10n.clAppPkgBad);
      _pkgFocus.requestFocus();
      return;
    }
    setState(() => _pkgError = '');
    if (widget.svc.store.info?['game_sessions'] == true) {
      unawaited(widget.svc.actions.play(context, _index, raw));
    } else {
      unawaited(widget.svc.actions.openApp(context, _index, raw));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = ClassicTokensScope.of(context);
    final appsStore = widget.svc.apps;
    final store = widget.svc.store;
    final inst = widget.inst;
    final closed = ClassicGate.isClosed(widget.svc, inst, 'on');
    final all = appsStore.appsOf(_index);
    final state = appsStore.appsState(_index);
    final can = ClassicInstRows.appsNow(
      l10n,
      inst,
      store,
      widget.svc.cardLook,
    );
    final userApps = [for (final a in all) if (a['system'] != true) a];
    final sysApps = [for (final a in all) if (a['system'] == true) a];
    final pinnedPkgs = {
      for (final a in appsStore.cardApps(_index)) val(a['package']),
    };
    final activeInstall = classicTaskOf(
      context,
      widget.svc,
      inst,
      const ['install'],
    );
    final failedInstall = activeInstall == null
        ? classicFailedTask(context, widget.svc, _index, const ['install'])
        : null;
    final sending = widget.svc.actions.sendingApkOf(_index);
    final v = widget.svc.cardLook.viewState(inst, store);
    final whyNoApk = ClassicInstRows.noApk(l10n, inst, v);
    final importsSupported = store.list?['game_import_supported'] == true;
    final waits = all.isEmpty &&
        (state == 'ing' || (state == 'none' && inst['status'] == 'online'));
    final bad = all.isEmpty && state == 'bad';
    final noneText = (userApps.isNotEmpty || waits)
        ? ''
        : bad
        ? l10n.clAppBad
        : state == 'none'
        ? l10n.clAppLater
        : importsSupported
        ? l10n.clAppNone
        : l10n.clAppNoneHere;

    Widget appTile(Json app, {bool divider = false}) {
      final pkg = val(app['package']);
      final name = val(app['name']).isNotEmpty ? val(app['name']) : pkg;
      final pinned = pinnedPkgs.contains(pkg);
      final opening = widget.svc.actions.isOpeningApp(_index, pkg);
      return Container(
        constraints: const BoxConstraints(minHeight: 46),
        padding: const EdgeInsets.symmetric(vertical: 6),
        decoration: divider
            ? BoxDecoration(border: Border(top: BorderSide(color: tokens.line)))
            : null,
        child: Row(
          children: [
            ClassicAppIcon(apps: appsStore, app: app, size: 30),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: tokens.textStyle(size: 13.5, color: tokens.ink),
                  ),
                  if (name != pkg)
                    Text(
                      pkg,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: tokens.textStyle(size: 11.5, color: tokens.ink3),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 6),
            ClassicIconButton(
              iconName: 'pin',
              tooltip: pinned ? l10n.clAppUnpin : l10n.clAppPin,
              color: pinned ? tokens.coral : tokens.ink3,
              size: 28,
              iconSize: 14,
              onTap: () {
                appsStore.toggleApp(_index, pkg);
                setState(() {});
              },
            ),
            const SizedBox(width: 6),
            ClassicButton(
              label: l10n.clActOpen,
              small: true,
              busy: opening,
              disabled: can.act.isEmpty,
              tooltip: can.why,
              onTap: can.act.isEmpty
                  ? null
                  : () => unawaited(
                      widget.svc.actions.openApp(context, _index, pkg),
                    ),
            ),
          ],
        ),
      );
    }

    return ClassicPaneScaffold(
      svc: widget.svc,
      title: l10n.clPageApps,
      fieldKeys: _fieldKeys,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ClassicSection(
            first: true,
            children: [
              if (failedInstall != null)
                ClassicNoticeBanner(spec: failedInstall),
              if (activeInstall != null)
                ClassicTaskRow(
                  task: ClassicTaskSpec(
                    title: l10n.clAppIng(
                      sending?.name ??
                          val(
                            classicLastOf(store, _index, const ['install'])?[
                              'target'
                            ],
                            'APK',
                          ),
                    ),
                    progress: activeInstall.progress,
                    onCancel: sending?.stop ?? activeInstall.onCancel,
                  ),
                ),
              if (closed)
                ClassicGate(
                  svc: widget.svc,
                  inst: inst,
                  need: 'on',
                  text: l10n.clCardApkOff,
                )
              else if (activeInstall == null)
                ClassicButton(
                  label: l10n.clMenuApk,
                  iconName: 'apk',
                  variant: ClassicButtonVariant.primary,
                  wide: true,
                  disabled: whyNoApk.isNotEmpty,
                  tooltip: whyNoApk,
                  onTap: whyNoApk.isNotEmpty
                      ? null
                      : () => unawaited(
                          widget.svc.actions.pickAndInstallApk(context, _index),
                        ),
                ),
            ],
          ),
          KeyedSubtree(
            key: _fieldKeys['apps'],
            child: ClassicSection(
              title: l10n.clAppOwn,
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (userApps.isNotEmpty)
                    Text(
                      l10n.clAppCount(userApps.length),
                      style: tokens.textStyle(
                        size: 12,
                        color: tokens.ink3,
                        tabular: true,
                      ),
                    ),
                  const SizedBox(width: 6),
                  ClassicIconButton(
                    iconName: 'refresh',
                    tooltip: l10n.clImpRefresh,
                    size: 26,
                    iconSize: 13,
                    onTap: () => appsStore.readApps(_index),
                  ),
                ],
              ),
              children: [
                if (userApps.isNotEmpty)
                  for (var k = 0; k < userApps.length; k++)
                    appTile(userApps[k], divider: k > 0),
                if (waits)
                  ClassicMeter(
                    progress: classicRoamingProgress(l10n.clAppReading),
                  ),
                if (noneText.isNotEmpty) ClassicTip(noneText, tone: 'lead'),
                if (bad) ...[
                  const SizedBox(height: 6),
                  ClassicButton(
                    label: l10n.clActRetry,
                    wide: true,
                    onTap: () => appsStore.readApps(_index),
                  ),
                ],
                if (userApps.isEmpty && state.isEmpty && importsSupported) ...[
                  const SizedBox(height: 6),
                  ClassicButton(
                    label: l10n.clPageImport,
                    iconName: 'import',
                    wide: true,
                    onTap: () => widget.svc.pane.openPane(
                      ClassicPaneLocation(
                        kind: 'inst',
                        id: _index,
                        page: 'import',
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          ClassicSection(
            children: [
              if (sysApps.isNotEmpty)
                ClassicFoldRow(
                  title: l10n.clAppSys,
                  value: l10n.clAppCount(sysApps.length),
                  open: _sysOpen,
                  onToggle: (open) => setState(() => _sysOpen = open),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (var k = 0; k < sysApps.length; k++)
                        appTile(sysApps[k], divider: k > 0),
                    ],
                  ),
                ),
              ClassicFoldRow(
                title: l10n.clAppByPkg,
                open: _byPkgOpen,
                showDivider: sysApps.isNotEmpty,
                onToggle: (open) {
                  setState(() => _byPkgOpen = open);
                  if (open) {
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      if (mounted) _pkgFocus.requestFocus();
                    });
                  }
                },
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: ClassicTextBox(
                            controller: _pkgCtrl,
                            focusNode: _pkgFocus,
                            mono: true,
                            placeholder: 'com.example.game',
                            invalid: _pkgError.isNotEmpty,
                            onSubmitted: (_) => _openTyped(can),
                            onChanged: (_) => setState(() => _pkgError = ''),
                          ),
                        ),
                        const SizedBox(width: 8),
                        ClassicButton(
                          label: l10n.clActOpen,
                          disabled:
                              can.act.isEmpty || _pkgCtrl.text.trim().isEmpty,
                          tooltip: can.why,
                          onTap: () => _openTyped(can),
                        ),
                      ],
                    ),
                    if (_pkgError.isNotEmpty)
                      ClassicTip(_pkgError, tone: 'bad'),
                  ],
                ),
              ),
              if (can.act == 'start') ClassicTip(l10n.clAppBootTip),
            ],
          ),
        ],
      ),
    );
  }
}
