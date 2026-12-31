import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../../backend.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../state/classic_engine_caps.dart';
import '../state/classic_format.dart';
import '../state/classic_tokens.dart';
import 'classic_pane_model.dart';
import 'classic_pane_parts.dart';

/// Instance technical diagnostics & ports inspector (`pane-info.js`).
class ClassicPaneInfo extends StatefulWidget {
  const ClassicPaneInfo({super.key, required this.svc, required this.inst});

  final ClassicPaneServices svc;
  final Json inst;

  @override
  State<ClassicPaneInfo> createState() => _ClassicPaneInfoState();
}

class _ClassicPaneInfoState extends State<ClassicPaneInfo> {
  Json? _files;
  bool _readingFiles = false;
  Object? _filesError;

  int get _index => widget.inst['index'] as int;

  @override
  void initState() {
    super.initState();
    _scheduleLoadModel();
  }

  @override
  void didUpdateWidget(covariant ClassicPaneInfo oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.inst['index'] != widget.inst['index']) {
      _files = null;
      _readingFiles = false;
      _filesError = null;
      _scheduleLoadModel();
    }
  }

  void _scheduleLoadModel() {
    if (ClassicModelCache.instance.modelName(widget.inst) != null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(
        ClassicModelCache.instance
            .ensureLoaded(widget.svc.store.api, _index)
            .then((_) {
              if (mounted) setState(() {});
            })
            .catchError((_) {}),
      );
    });
  }

  Future<void> _readFiles() async {
    final api = widget.svc.store.api;
    if (_readingFiles || api == null) return;
    final l10n = AppLocalizations.of(context);
    setState(() {
      _readingFiles = true;
      _filesError = null;
    });
    try {
      final found = await api.getDiskDetails(_index);
      if (found['index'] != _index) {
        throw Problem(l10n.clInfoFilesBad);
      }
      if (mounted) setState(() => _files = found);
    } catch (e) {
      if (mounted) setState(() => _filesError = e);
    } finally {
      if (mounted) setState(() => _readingFiles = false);
    }
  }

  String _stateLine(AppLocalizations l10n, Json inst) {
    final v = widget.svc.cardLook.viewState(inst, widget.svc.store);
    if (v.key == 'online' && !v.held) {
      final from = ClassicFormat.parseTimeMs(inst['started_at']);
      if (from == null) return l10n.clStOn;
      final min = math.max(
        0,
        (DateTime.now().millisecondsSinceEpoch - from) ~/ 60000,
      );
      final time = min < 1
          ? l10n.clInfoNow
          : min < 60
          ? l10n.clInfoMin(min)
          : l10n.clInfoHour(min ~/ 60, min % 60);
      return inst['window'] == false
          ? l10n.clInfoUpBare(time)
          : l10n.clInfoUp(time);
    }
    if (v.held || v.key == 'stopping') return l10n.clStStop;
    return switch (v.key) {
      'starting' => l10n.clStBoot,
      'error' => l10n.clStFail,
      _ => l10n.clStOff,
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = ClassicTokensScope.of(context);
    final store = widget.svc.store;
    final inst = widget.inst;
    final cfg = obj(inst['config']);
    final ports = obj(inst['ports']);
    final screencap = obj(inst['screencap']);
    final shm = obj(inst['shm']);
    final gpuObj = obj(inst['gpu']);
    final regionalErr = val(obj(inst['regional'])['error']);

    final adbAddr = val(inst['adb_address']);
    final serial = val(inst['serial']);
    final pathStr = val(inst['path'], val(inst['storage_dir']));
    final serverPort =
        store.list?['adb_server_port'] ?? ports['adb_server'];

    final knownCaps = ClassicEngineCaps.engineCapsOf(inst)?['known'] != false;
    final androidStr = !knownCaps
        ? ''
        : (val(inst['android_version']).isNotEmpty
              ? val(inst['android_version'])
              : (inst['engine'] == 'next' ? '17' : '14'));
    final modelStr = (inst['engine'] == 'next' &&
            val(cfg['device_profile']).isNotEmpty)
        ? (ClassicModelCache.instance.modelName(inst, l10n: l10n) ?? '')
        : '';

    final renderer = val(inst['renderer'], val(gpuObj['renderer']));
    final gpuVal = renderer.isNotEmpty
        ? renderer
        : ClassicFormat.cap(
            l10n,
            inst['status'] == 'online' ? l10n.clInfoUnknown : l10n.clInfoLater,
          );
    final gpuNote = renderer.isEmpty
        ? ''
        : (inst['renderer_stale'] == true || gpuObj['stale'] == true)
        ? l10n.clInfoStale
        : ClassicFormat.softwareSetting(inst)
        ? l10n.clInfoSoft
        : inst['software_renderer'] == true
        ? l10n.clStripSoftWhy
        : '';

    final shmReady =
        screencap['shm_ready'] == true || shm['available'] == true;
    final shmName = val(screencap['shm']);

    final hostBytes = obj(inst['data_space'])['host_bytes'];
    final canDiskInfo = ClassicEngineCaps.can(inst, 'diskInfo');
    final showUsed =
        (hostBytes is num && hostBytes >= 0) || canDiskInfo;

    final backing = _files?['backing'] is Json
        ? obj(_files!['backing'])
        : null;

    return ClassicPaneScaffold(
      svc: widget.svc,
      title: l10n.clPageInfo,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (regionalErr.isNotEmpty || inst['regional_invalid'] == true)
            ClassicNoticeBanner(
              spec: ClassicNoticeSpec(
                tone: 'err',
                title: l10n.clInfoRegional,
                text: regionalErr.isNotEmpty
                    ? '$regionalErr\n${l10n.clInfoRegionalDo}'
                    : l10n.clInfoRegionalDo,
              ),
            ),
          ClassicSection(
            first: regionalErr.isEmpty && inst['regional_invalid'] != true,
            title: l10n.clInfoRun,
            children: [
              _fact(
                l10n,
                tokens,
                l10n.clInfoState,
                ClassicFormat.cap(l10n, _stateLine(l10n, inst)),
                note: (inst['initialized'] == false &&
                        inst['status'] == 'offline')
                    ? l10n.clCardFirst
                    : '',
              ),
              if (inst['pid'] is int && (inst['pid'] as int) > 0)
                _fact(
                  l10n,
                  tokens,
                  l10n.clInfoPid,
                  'PID ${inst['pid']}',
                  tabular: true,
                ),
              _fact(l10n, tokens, l10n.clInfoNo, '$_index', tabular: true),
            ],
          ),
          ClassicSection(
            title: l10n.clInfoLink,
            children: [
              if (adbAddr.isNotEmpty)
                _fact(
                  l10n,
                  tokens,
                  l10n.clInfoAdb,
                  adbAddr,
                  tabular: true,
                  tools: [
                    ClassicIconButton(
                      iconName: 'copy',
                      tooltip: l10n.clInfoCopyAdb,
                      size: 26,
                      iconSize: 13,
                      onTap: () => unawaited(
                        widget.svc.actions.copyToClipboard(context, adbAddr),
                      ),
                    ),
                  ],
                ),
              if (serial.isNotEmpty)
                _fact(
                  l10n,
                  tokens,
                  l10n.clInfoSerial,
                  serial,
                  tabular: true,
                  tools: [
                    ClassicIconButton(
                      iconName: 'copy',
                      tooltip: l10n.clInfoCopySerial,
                      size: 26,
                      iconSize: 13,
                      onTap: () => unawaited(
                        widget.svc.actions.copyToClipboard(context, serial),
                      ),
                    ),
                  ],
                ),
              if (ports['console'] != null && ports['grpc'] != null)
                _fact(
                  l10n,
                  tokens,
                  l10n.clInfoPort,
                  ClassicFormat.cap(
                    l10n,
                    l10n.clInfoPorts(
                      '${ports['console']}',
                      '${ports['grpc']}',
                    ),
                  ),
                  tabular: true,
                ),
              if (serverPort != null)
                _fact(
                  l10n,
                  tokens,
                  l10n.clInfoServer,
                  '$serverPort',
                  tabular: true,
                ),
            ],
          ),
          ClassicSection(
            title: l10n.clSetSys,
            children: [
              if (androidStr.isNotEmpty)
                _fact(l10n, tokens, l10n.clInfoOs, androidStr),
              if (modelStr.isNotEmpty)
                _fact(l10n, tokens, l10n.clPageModel, modelStr),
              if (cfg['width'] is num && cfg['height'] is num)
                _fact(
                  l10n,
                  tokens,
                  l10n.clSetRes,
                  l10n.clInfoScreen(
                    (cfg['width'] as num).toInt(),
                    (cfg['height'] as num).toInt(),
                    ((cfg['dpi'] ?? cfg['dpi_setting'] ?? 280) as num).toInt(),
                  ),
                  tabular: true,
                ),
              _fact(l10n, tokens, l10n.clInfoGpu, gpuVal, note: gpuNote),
              _fact(
                l10n,
                tokens,
                l10n.clInfoShm,
                ClassicFormat.cap(
                  l10n,
                  shmReady ? l10n.clInfoYes : l10n.clInfoLaterHas,
                ),
                note: shmReady ? shmName : '',
              ),
            ],
          ),
          ClassicSection(
            title: l10n.clInfoWhere,
            children: [
              if (showUsed)
                _fact(
                  l10n,
                  tokens,
                  l10n.clInfoUsed,
                  ClassicFormat.shortBytes(
                    hostBytes is num ? hostBytes : null,
                  ),
                  tabular: true,
                  tools: [
                    if (canDiskInfo && _files == null)
                      ClassicLinkText(
                        text: l10n.clActDetail,
                        onTap: () => unawaited(_readFiles()),
                      ),
                  ],
                ),
              if (_files != null) ...[
                ..._diskFacts(l10n, tokens, '', _files!),
                if (backing != null)
                  ..._diskFacts(
                    l10n,
                    tokens,
                    '${l10n.clInfoBacking} · ',
                    backing,
                  ),
              ],
              if (pathStr.isNotEmpty)
                _fact(
                  l10n,
                  tokens,
                  l10n.clInfoPath,
                  pathStr,
                  tools: [
                    ClassicIconButton(
                      iconName: 'copy',
                      tooltip: l10n.clInfoCopyPath,
                      size: 26,
                      iconSize: 13,
                      onTap: () => unawaited(
                        widget.svc.actions.copyToClipboard(context, pathStr),
                      ),
                    ),
                    if (store.hostCan('open_folders'))
                      ClassicIconButton(
                        iconName: 'folder',
                        tooltip: l10n.clActFolder,
                        size: 26,
                        iconSize: 13,
                        onTap: () => unawaited(
                          widget.svc.actions.openFolder(
                            context,
                            'instance',
                            index: _index,
                          ),
                        ),
                      ),
                  ],
                ),
              if (_filesError != null)
                ClassicNoticeBanner(
                  spec: ClassicNoticeSpec(
                    tone: 'err',
                    title: _filesError is Problem
                        ? (_filesError as Problem).message
                        : _filesError.toString(),
                    text: _filesError is Problem
                        ? val((_filesError as Problem).details['advice'])
                        : '',
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  List<Widget> _diskFacts(
    AppLocalizations l10n,
    ClassicTokens tokens,
    String prefix,
    Json data,
  ) {
    final logical = data['logical_bytes'];
    final onDisk = data['on_disk_bytes'] ?? data['actual_bytes'];
    final sparse = data['sparse'];
    return [
      if (logical is num && logical > 0)
        _fact(
          l10n,
          tokens,
          '$prefix${l10n.clInfoSize}',
          ClassicFormat.fmtBytes(logical),
          tabular: true,
        ),
      if (onDisk is num)
        _fact(
          l10n,
          tokens,
          '$prefix${l10n.clInfoReal}',
          ClassicFormat.fmtBytes(onDisk),
          tabular: true,
        ),
      if (sparse is bool)
        _fact(
          l10n,
          tokens,
          '$prefix${l10n.clInfoSparse}',
          ClassicFormat.cap(
            l10n,
            sparse ? l10n.clInfoIsYes : l10n.clInfoIsNo,
          ),
        ),
    ];
  }

  Widget _fact(
    AppLocalizations l10n,
    ClassicTokens tokens,
    String label,
    String value, {
    String note = '',
    bool tabular = false,
    List<Widget> tools = const [],
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 112,
            child: Text(
              ClassicFormat.cap(l10n, label),
              style: tokens.textStyle(size: 12.5, color: tokens.ink3),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  value,
                  textAlign: TextAlign.right,
                  style: tokens.textStyle(
                    size: 13,
                    color: tokens.ink,
                    tabular: tabular,
                  ),
                ),
                if (note.isNotEmpty)
                  Text(
                    note,
                    textAlign: TextAlign.right,
                    style: tokens.textStyle(size: 11.5, color: tokens.ink3),
                  ),
              ],
            ),
          ),
          if (tools.isNotEmpty) ...[
            const SizedBox(width: 4),
            ...tools,
          ],
        ],
      ),
    );
  }
}
