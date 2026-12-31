import '../../../domain/values.dart';
import '../../../l10n/generated/app_localizations.dart';
import 'classic_boot_gate.dart';
import 'classic_card_look.dart';
import 'classic_edits.dart';
import 'classic_engine_caps.dart';
import 'classic_format.dart';
import 'classic_store.dart';

class ClassicInstStateInfo {
  const ClassicInstStateInfo({
    required this.v,
    required this.held,
    required this.taken,
    required this.off,
    required this.running,
  });

  final ClassicViewState v;
  final bool held;
  final bool taken;
  final bool off;
  final bool running;
}

class ClassicInstRowEntry {
  const ClassicInstRowEntry({
    required this.key,
    required this.icon,
    required this.label,
    this.value = '',
    this.note = '',
    this.title = '',
    this.disabled = false,
    this.dirty = false,
    this.page,
    this.act,
  });

  final String key;
  final String icon;
  final String label;
  final String value;
  final String note;
  final String title;
  final bool disabled;
  final bool dirty;
  final String? page;
  final String? act; // folder | window | export-instance | start | bare | force
}

class ClassicPowerRowSpec {
  const ClassicPowerRowSpec({
    required this.force,
    required this.disabled,
    required this.title,
    required this.act, // force | start
  });

  final bool force;
  final bool disabled;
  final String title;
  final String act;
}

class ClassicRemovalSpec {
  const ClassicRemovalSpec({
    this.ok = false,
    required this.text,
    required this.yes,
    this.disabled = false,
    this.act = '', // '' | stop | stop-soon
  });

  final bool ok;
  final String text;
  final String yes;
  final bool disabled;
  final String act;
}

/// Exact 1:1 port of `internal/ui/web/js/inst-rows.js` pure entry/state logic.
abstract final class ClassicInstRows {
  static String noApk(
    AppLocalizations l10n,
    Json inst,
    ClassicViewState v,
  ) {
    if (inst['status'] != 'online') return l10n.clCardApkOff;
    if (v.held || v.key == 'stopping') return l10n.clMenuWait;
    if (v.kind.isNotEmpty || val(inst['busy']).isNotEmpty) {
      return l10n.clMenuTaken;
    }
    return '';
  }

  static ClassicInstStateInfo stateOf(
    Json inst,
    ClassicStore store,
    ClassicCardLook cardLook,
  ) {
    final v = cardLook.viewState(inst, store);
    final held = v.held;
    final taken = held || v.kind.isNotEmpty;
    final off = taken ||
        const {'starting', 'stopping', 'creating', 'createfail'}.contains(v.key);
    return ClassicInstStateInfo(
      v: v,
      held: held,
      taken: taken,
      off: off,
      running: inst['running'] == true || v.key == 'starting',
    );
  }

  static bool canGrow(Json inst) =>
      ClassicEngineCaps.can(inst, 'change') &&
      (ClassicEngineCaps.engineCapsOf(inst) == null ||
          obj(ClassicEngineCaps.engineCapsOf(inst)!['disk'])['grow'] == true);

  static bool hasModels(Json inst) =>
      ClassicEngineCaps.can(inst, 'change') &&
      inst['engine'] == 'next' &&
      obj(inst['config'])['device_profile'] is String &&
      (ClassicEngineCaps.declares(inst, 'device_profile') ||
          ClassicEditsStore.saved(inst, 'device_profile') != 'default');

  static bool hasRoot(Json inst) =>
      inst['engine'] == 'next' &&
      inst['next_app_root'] != null &&
      ClassicEngineCaps.declares(inst, 'app_root');

  static bool hasBridge(Json inst) =>
      ClassicEngineCaps.can(inst, 'bridge') &&
      (inst['bridge_recovery'] == true ||
          (inst['engine'] == 'next'
              ? val(inst['bridge']).isNotEmpty && inst['bridge'] != 'off'
              : inst['bridge'] == 'off'));

  static ClassicCardLookData _lookOf(
    AppLocalizations l10n,
    Json inst,
    ClassicViewState v,
    ClassicStore store,
    ClassicCardLook cardLook,
  ) {
    final gate = ClassicBootGate.bootGate(
      inst,
      check: store.check,
      list: store.list,
    );
    return cardLook.look(
      l10n,
      inst,
      v,
      gate: gate,
      info: store.info,
      list: store.list,
    );
  }

  static ClassicAppsLook appsNow(
    AppLocalizations l10n,
    Json inst,
    ClassicStore store,
    ClassicCardLook cardLook,
  ) {
    final v = cardLook.viewState(inst, store);
    return ClassicCardLook.appsLook(
          l10n,
          inst,
          v,
          _lookOf(l10n, inst, v, store, cardLook),
        ) ??
        const ClassicAppsLook(act: '', why: '');
  }

  static ClassicPowerRowSpec powerRow(
    AppLocalizations l10n,
    Json inst,
    ClassicStore store,
    ClassicCardLook cardLook,
  ) {
    final st = stateOf(inst, store, cardLook);
    final v = st.v;
    final busyOff = inst['status'] == 'offline' &&
        inst['running'] != true &&
        (ClassicCardLook.holds.contains(v.kind) || inst['busy'] == 'bridging');
    if (!busyOff && (st.running || st.held || v.key == 'stopping')) {
      final selfClosing = v.key == 'stopping' &&
          inst['closing_itself'] == true &&
          (v.kind.isEmpty || v.kind == 'start');
      return ClassicPowerRowSpec(
        force: true,
        disabled: st.held ||
            !st.running ||
            (v.key == 'stopping' && !selfClosing),
        title: '',
        act: 'force',
      );
    }
    final power = _lookOf(l10n, inst, v, store, cardLook).power;
    final mend =
        inst['bridge_recovery'] == true && inst['bridge_retry'] != true;
    final disabled = power.act != 'start' || power.off || mend;
    final title = !disabled
        ? l10n.clCardBareWhy
        : power.why.isNotEmpty
            ? power.why
            : inst['legacy_next_image'] == true
                ? l10n.clCardOld
                : mend
                    ? l10n.clMenuMended
                    : l10n.clMenuTaken;
    return ClassicPowerRowSpec(
      force: false,
      disabled: disabled,
      title: title,
      act: 'start',
    );
  }

  static List<ClassicInstRowEntry> quickRows(
    AppLocalizations l10n,
    Json inst,
    ClassicStore store,
    ClassicCardLook cardLook, {
    bool isSwitchingWindow = false,
  }) {
    final winEntry = windowRow(
      l10n,
      inst,
      store,
      cardLook,
      isSwitchingWindow: isSwitchingWindow,
    );
    return [
      ClassicInstRowEntry(
        key: 'apps',
        icon: 'apk',
        label: l10n.clPageApps,
        page: 'apps',
      ),
      if (store.list?['game_import_supported'] == true)
        ClassicInstRowEntry(
          key: 'import',
          icon: 'import',
          label: l10n.clPageImport,
          page: 'import',
        ),
      if (store.hostCan('open_folders'))
        ClassicInstRowEntry(
          key: 'folder',
          icon: 'folder',
          label: l10n.clActFolder,
          act: 'folder',
        ),
      ?winEntry,
    ];
  }

  static ClassicInstRowEntry? windowRow(
    AppLocalizations l10n,
    Json inst,
    ClassicStore store,
    ClassicCardLook cardLook, {
    bool isSwitchingWindow = false,
  }) {
    if (inst['status'] != 'online') {
      final start = powerRow(l10n, inst, store, cardLook);
      return ClassicInstRowEntry(
        key: 'window',
        icon: 'monitorOff',
        label: l10n.clActBare,
        disabled: start.force || start.disabled,
        title: start.force ? l10n.clMenuTaken : start.title,
        act: 'bare',
      );
    }
    final bare = inst['window'] == false;
    final canSwitch = bare
        ? ClassicEngineCaps.canShowWindow(
            inst,
            info: store.info,
            list: store.list,
          )
        : ClassicEngineCaps.canCloseWindow(inst, list: store.list);
    if (inst['engine'] != 'next' || !canSwitch) return null;
    final st = stateOf(inst, store, cardLook);
    final busy = st.taken || st.v.key != 'online';
    return ClassicInstRowEntry(
      key: 'window',
      icon: bare ? 'window' : 'monitorOff',
      label: bare ? l10n.clActWin : l10n.clActWinOff,
      disabled: busy || isSwitchingWindow,
      title: busy
          ? l10n.clMenuTaken
          : (bare ? l10n.clStageWinOnWhy : l10n.clStageWinOffWhy),
      act: 'window',
    );
  }

  static List<ClassicInstRowEntry> moreRows(
    AppLocalizations l10n,
    Json inst,
    ClassicStore store,
    ClassicEditsStore edits,
    ClassicCardLook cardLook, {
    String scheme = '',
    String model = '',
    bool bossSupported = false,
  }) {
    final i = inst['index'] as int;
    final st = stateOf(inst, store, cardLook);
    final proxy = obj(inst['app_proxy']);
    final used = obj(inst['data_space'])['host_bytes'];
    final edited = edits.changed(inst);
    final mark = store.proxyMarks[i];
    final markUnreachable = mark?['tone'] == 'err';
    final proxyVal = markUnreachable
        ? l10n.clValBroken
        : proxy['enabled'] == true
            ? l10n.clUnitApps((proxy['apps'] as num?)?.toInt() ?? 0)
            : l10n.clValOff;

    const modelFields = {
      'device_profile',
      'soc_manufacturer',
      'soc_model',
      'gl_vendor',
      'gl_renderer',
    };

    return [
      if (store.list?['keymap_supported'] == true &&
          ClassicEngineCaps.can(inst, 'keymap'))
        ClassicInstRowEntry(
          key: 'keymap',
          icon: 'keymap',
          label: l10n.clPageKeymap,
          value: scheme,
          disabled: st.taken,
          title: st.taken ? l10n.clMenuTaken : '',
          page: 'keymap',
        ),
      if (ClassicEngineCaps.can(inst, 'appProxy'))
        ClassicInstRowEntry(
          key: 'proxy',
          icon: 'cat',
          label: l10n.clPageProxy,
          value: proxyVal,
          dirty: edits.draftOf(i, 'proxy').isNotEmpty,
          page: 'proxy',
        ),
      if (ClassicEngineCaps.can(inst, 'compact') || canGrow(inst))
        ClassicInstRowEntry(
          key: 'disk',
          icon: 'disk',
          label: l10n.clPageDisk,
          value: used is num && used >= 0
              ? l10n.clCardDisk(ClassicFormat.shortBytes(used))
              : '',
          dirty: edited.contains('data_limit'),
          page: 'disk',
        ),
      if (ClassicEngineCaps.can(inst, 'change') &&
          (bossSupported ||
              (val(inst['boss_key']).isNotEmpty &&
                  store.hostCan('windows_features'))))
        ClassicInstRowEntry(
          key: 'boss',
          icon: 'eyeOff',
          label: l10n.clPageBoss,
          value: val(inst['boss_key'], l10n.clValNoKey),
          page: 'boss',
        ),
      if (hasModels(inst))
        ClassicInstRowEntry(
          key: 'model',
          icon: 'phone',
          label: l10n.clPageModel,
          value: model,
          dirty: edited.any(modelFields.contains),
          page: 'model',
        ),
      if (store.instanceArchiveOffered && inst['engine'] == 'next')
        ClassicInstRowEntry(
          key: 'export-instance',
          icon: 'file',
          label: l10n.clJobExportInstance,
          disabled: inst['status'] != 'offline' ||
              inst['initialized'] == false ||
              st.taken ||
              val(inst['busy']).isNotEmpty,
          title: inst['status'] != 'offline'
              ? l10n.clArchiveOff
              : (st.taken || val(inst['busy']).isNotEmpty)
                  ? l10n.clMenuTaken
                  : '',
          act: 'export-instance',
        ),
      if (inst['engine'] == 'next' && ClassicEngineCaps.can(inst, 'clone'))
        ClassicInstRowEntry(
          key: 'clone',
          icon: 'copy',
          label: l10n.clPageClone,
          page: 'clone',
        ),
    ];
  }

  static String installerNote(
    AppLocalizations l10n,
    Json inst,
    ClassicEditsStore edits,
  ) {
    final want = edits.valueOf(inst, 'next_installer');
    final installer = obj(inst['installer']);
    final actual = val(installer['actual']);
    final reason = val(installer['reason']);
    final failed = installer['failed'] == true;
    if (want != ClassicEditsStore.saved(inst, 'next_installer')) {
      return want == 'installerx'
          ? l10n.clInstallerOn
          : l10n.clInstallerOff;
    }
    if (failed) {
      return reason == 'boot_failed'
          ? l10n.clInstallerBoot
          : l10n.clInstallerBad;
    }
    if (reason == 'module_disabled' &&
        obj(inst['config'])['next_installer'] == 'installerx') {
      return l10n.clInstallerWhyDisabled;
    }
    if (want == 'stock') {
      return actual == 'installerx' ? l10n.clInstallerBack : '';
    }
    if (actual != 'stock') return '';
    return switch (reason) {
      'kernelsu_off' => l10n.clInstallerWhyKsuOff,
      'component_missing' => l10n.clInstallerWhyMissing,
      'component_invalid' => l10n.clInstallerWhyInvalid,
      'module_disabled' => l10n.clInstallerWhyDisabled,
      'boot_unfinished' => l10n.clInstallerWhyBootUnfinished,
      'conflict' => l10n.clInstallerWhyConflict,
      _ => l10n.clInstallerLater,
    };
  }

  static String _rootNote(AppLocalizations l10n, Json state) {
    if (state['unreadable'] == true) return l10n.clRootUnread;
    if (state['settings_invalid'] == true) {
      return state['cleanup_pending'] == true
          ? l10n.clRootWrongLeft
          : l10n.clRootWrong;
    }
    if (state['blocked'] == true) return l10n.clMenuKsu;
    if (state['cleanup_pending'] == true) return l10n.clRootLeftNote;
    return '';
  }

  static List<ClassicInstRowEntry> systemRows(
    AppLocalizations l10n,
    Json inst,
    ClassicStore store,
  ) {
    final root = obj(inst['next_app_root']);
    return [
      if (hasRoot(inst))
        ClassicInstRowEntry(
          key: 'root',
          icon: 'lock',
          label: l10n.clPageRoot,
          value: (root['unreadable'] == true || root['settings_invalid'] == true)
              ? ''
              : (root['enabled'] == true ? l10n.clValOn : l10n.clValOff),
          note: _rootNote(l10n, root),
          page: 'root',
        ),
      if (ClassicEngineCaps.can(inst, 'kernelsu') &&
          (inst['kernelsu'] == true ||
              inst['kernelsu_partial'] == true ||
              store.ksuOffered))
        ClassicInstRowEntry(
          key: 'ksu',
          icon: 'shield',
          label: l10n.clPageKsu,
          value: inst['kernelsu'] == true
              ? l10n.clValEnabled
              : l10n.clValDisabled,
          page: 'ksu',
        ),
      if (ClassicEngineCaps.can(inst, 'store'))
        ClassicInstRowEntry(
          key: 'play',
          icon: 'bag',
          label: l10n.clPagePlay,
          value: inst['play_store'] == true
              ? l10n.clValYes
              : inst['play_store_partial'] == true
                  ? l10n.clValPart
                  : l10n.clValNo,
          page: 'play',
        ),
      if (ClassicEngineCaps.can(inst, 'gles'))
        ClassicInstRowEntry(
          key: 'gles',
          icon: 'screen',
          label: l10n.clPageGles,
          value: inst['gles32'] == true ? '3.2' : '3.1',
          page: 'gles',
        ),
      if (hasBridge(inst))
        ClassicInstRowEntry(
          key: 'bridge',
          icon: 'swap',
          label: l10n.clPageBridge,
          value: inst['bridge_recovery'] == true
              ? l10n.clValFailed
              : inst['bridge'] == 'off'
                  ? l10n.clValUnused
                  : l10n.clValEnabled,
          page: 'bridge',
        ),
      ClassicInstRowEntry(
        key: 'info',
        icon: 'info',
        label: l10n.clPageInfo,
        page: 'info',
      ),
    ];
  }

  static ClassicRemovalSpec removal(
    AppLocalizations l10n,
    Json inst,
    ClassicStore store,
    ClassicCardLook cardLook,
  ) {
    final st = stateOf(inst, store, cardLook);
    final v = st.v;
    if (st.held || v.key == 'stopping') {
      return ClassicRemovalSpec(
        text: l10n.clMultiDelOn,
        yes: l10n.clStStop,
        disabled: true,
      );
    }
    if (ClassicCardLook.holds.contains(v.kind) || (st.taken && !st.running)) {
      return ClassicRemovalSpec(
        text: l10n.clMultiDelBusy,
        yes: l10n.clActDel,
        disabled: true,
      );
    }
    if (!st.running) {
      return ClassicRemovalSpec(
        ok: true,
        text: l10n.clSetDelAsk(ClassicFormat.label(inst)),
        yes: l10n.clActDel,
      );
    }
    final power = cardLook.look(l10n, inst, v, info: store.info, list: store.list).power;
    final soon = power.act == 'stop-soon';
    if (soon || v.key != 'starting') {
      return ClassicRemovalSpec(
        text: l10n.clMultiDelOn,
        yes: l10n.clActStop,
        act: soon ? 'stop-soon' : 'stop',
      );
    }
    return ClassicRemovalSpec(
      text: l10n.clSetDelBoot,
      yes: l10n.clActStopBoot,
      disabled: power.off,
      act: 'stop',
    );
  }
}
