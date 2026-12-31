part of 'main.dart';

extension InstancePage on ShellState {
  bool get customResolution => m.info['custom_resolution'] == true;

  Map<String, String> resolutionChoices([Object? current]) => {
    ...presets.resolutionChoices(current),
    if (customResolution) '0': strings.custom,
  };

  Map<String, String> get switches => {
    'true': strings.onLabel,
    'false': strings.close,
  };
  VoidCallback? powerAction(Json? row) {
    if (row == null ||
        !m.live ||
        busy.contains('action') ||
        val(row['busy']).isNotEmpty) {
      return null;
    }
    final phase = m.power(row).phase;
    if (phase.changing ||
        phase == PowerPhase.unknown ||
        !allowed(row, phase.creatingOutcome ? 'resume' : 'boot')) {
      return null;
    }
    return () => power(row);
  }

  bool matchesInstance(Json x) {
    final query = search.trim().toLowerCase();
    if (query.isNotEmpty &&
        !'${strings.instanceLabel(x)} #${x['index']} ${x['adb_address']} ${strings.engineLabel(x)}'
            .toLowerCase()
            .contains(query)) {
      return false;
    }
    return group == InstanceFilter.all ||
        (group == InstanceFilter.online
            ? x['running'] == true
            : group == InstanceFilter.offline
            ? m.power(x).phase == PowerPhase.offline
            : m.power(x).phase.problem);
  }

  Widget explorer() => LayoutBuilder(
    builder: (context, c) {
      final awaiting = pendingCreationRows;
      final list = m.instances.where(matchesInstance).toList();
      order.sort(list, strings, m);
      final current = list.where((x) => x['index'] == selection).firstOrNull;
      final id = current?['index'] as int?;
      final shellWidth = MediaQuery.sizeOf(context).width;
      // Use the fully docked workspace as the gallery's row/height basis.
      // Expanding either dock changes horizontal room, not scroll geometry.
      final galleryWidth = shellWidth >= ShellState._railDockWidth
          ? (shellWidth - 204).clamp(0.0, c.maxWidth).toDouble()
          : c.maxWidth;
      // Match the true 16:9 preview aspect ratio of the docked gallery width
      // instead of shrinking cards down for an unopened inspector dock.
      final geometry = GalleryGeometry.layout(galleryWidth, galleryWidth);
      final columns = geometry.columns, extent = geometry.extent;
      final gallery = tiles && list.isNotEmpty
          ? GalleryGrid(
              rows: list,
              selected: id,
              selectionMotion: _explorerMotion,
              geometry: geometry,
              source: m,
              controller: galleryController,
              scroll: viewScroll,
              focused: viewFocused,
              revision: tileRevision,
              onSelect: _selectInstance,
              onActivate: _activateInstance,
              onOpen: openInstance,
              onShowScreen: openLiveViewer,
              onComponents: (engine) {
                platform = engine;
                go(1);
              },
              powerAction: powerAction,
              onInstallApk: (x) => apkReady(x) ? () => installApk(x) : null,
              onDelete: (x) {
                final phase = m.power(x).phase;
                final idleRow =
                    val(x['busy']).isEmpty && x['status'] != 'creating';
                return !phase.active && idleRow
                    ? () => remove(x, '/instances/${x['index']}')
                    : null;
              },
              freezePreviewSize: () =>
                  _explorerMotion.dockMoving || _railExtent.isAnimating,
            )
          : null;
      final table = InstanceTableLayout(
        c.maxWidth,
        ShellState._inspectorWidth,
        _inspectorExtent,
      );
      final listing =
          gallery ??
          ListView.builder(
            key: const ValueKey('instance-detail-list'),
            controller: viewScroll,
            padding: const EdgeInsets.fromLTRB(8, 4, 8, 8),
            itemExtent: 46,
            itemCount: list.length,
            addAutomaticKeepAlives: false,
            scrollCacheExtent: const ScrollCacheExtent.pixels(0),
            itemBuilder: (_, offset) {
              final x = list[offset];
              final rowId = x['index'] as int;
              final rowPhase = m.power(x).phase;
              final rowIdle =
                  m.live &&
                  x['running'] == true &&
                  allowed(x, 'known') &&
                  rowPhase == PowerPhase.online &&
                  x['status'] == 'online';
              final rowCanCapture =
                  rowPhase.active && x['booted'] == true && m.live;
              final rowNotBusy =
                  val(x['busy']).isEmpty && x['status'] != 'creating';
              return InstanceTableRow(
                controller: tableController,
                layout: table,
                source: m,
                item: x,
                active: rowId == id,
                selectionMotion: _explorerMotion,
                onSelect: _selectInstance,
                onActivate: _activateInstance,
                onOpen: openInstance,
                powerAction: powerAction,
                onRefreshScreen: rowIdle ? () => openLiveViewer(rowId) : null,
                onManualScreenshot: rowCanCapture
                    ? () => captureInstanceScreenshot(x)
                    : null,
                onInstallApk: apkReady(x) ? () => installApk(x) : null,
                onDelete: !rowPhase.active && rowNotBusy
                    ? () => remove(x, '/instances/$rowId')
                    : null,
              );
            },
          );
      final header = !tiles && list.isNotEmpty
          ? InstanceTableHeader(
              layout: table,
              order: order,
              onChange: (value) => redraw(() => order = value),
            )
          : null;
      final currentOffset = list.indexWhere((x) => x['index'] == id);
      final show = _inspectorTarget;
      final phase = current == null
          ? PowerPhase.unknown
          : m.power(current).phase;
      final running = phase.active;
      final failed = phase.problem;
      final idle =
          current != null &&
          val(current['busy']).isEmpty &&
          current['status'] != 'creating';
      final apkTarget =
          id != null && id == selection && current != null && apkReady(current)
          ? current
          : null;
      final apkAction = apkTarget == null ? null : () => installApk(apkTarget);
      final compactCommands = c.maxWidth < 620;
      final action = powerAction(current);
      CommandBarItem cmd(String label, IconData symbol, VoidCallback? fn) =>
          CommandBarBuilderItem(
            builder: (_, mode, child) =>
                mode == CommandBarItemDisplayMode.inSecondary
                ? child
                : Tooltip(
                    message: label,
                    child: CommandPressure(enabled: fn != null, child: child),
                  ),
            wrappedItem: CommandBarButton(
              icon: WindowsIcon(symbol, size: 16),
              label: Text(label),
              onPressed: fn,
            ),
          );
      final tokens = context.tokens;
      return ColoredBox(
        color: Colors.transparent,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (m.instances.isNotEmpty)
              Container(
                key: _explorerToolbarKey,
                constraints: const BoxConstraints(
                  minHeight: ShellState._defaultToolbarHeight,
                ),
                decoration: BoxDecoration(
                  color: tokens.cardFill,
                  border: Border(
                    bottom: BorderSide(
                      color: tokens.dividerStroke,
                      width: tokens.strokeWidth,
                    ),
                  ),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: Row(
                  children: [
                    if (compactCommands) ...[
                      SizedBox(
                        height: 32,
                        child: button(
                          strings.newEmulator,
                          canCreate ? createInstance : null,
                          symbol: WindowsIcons.add,
                        ),
                      ),
                      const SizedBox(width: 8),
                    ],
                    Expanded(
                      child: CommandBar(
                        isCompact: c.maxWidth < 820,
                        primaryItems: [
                          if (!compactCommands)
                            cmd(
                              strings.newEmulator,
                              WindowsIcons.add,
                              canCreate ? createInstance : null,
                            ),
                          if (current != null) ...[
                            if (!compactCommands) const CommandBarSeparator(),
                            cmd(
                              phase.changing
                                  ? strings.powerLabel(phase)
                                  : failed
                                  ? strings.retry
                                  : running
                                  ? strings.shutDown
                                  : strings.start,
                              running
                                  ? WindowsIcons.power_button
                                  : WindowsIcons.play,
                              action,
                            ),
                            if (id != null)
                              cmd(
                                strings.viewScreen,
                                WindowsIcons.camera,
                                m.live &&
                                        phase != PowerPhase.creating &&
                                        !phase.creatingOutcome
                                    ? () => openLiveViewer(id)
                                    : null,
                              ),
                            if (id != null)
                              cmd(
                                strings.manage,
                                WindowsIcons.view,
                                () => openInstance(id),
                              ),
                          ],
                        ],
                        secondaryItems: [
                          if (m.instances.isNotEmpty)
                            cmd(
                              strings.clPageBatch,
                              WindowsIcons.settings,
                              m.live ? () => openTools('batch') : null,
                            ),
                          cmd(
                            strings.bulkCreate,
                            WindowsIcons.add,
                            canCreate ? createBatch : null,
                          ),

                          if (id != null && c.maxWidth >= 800)
                            cmd(
                              show
                                  ? strings.hideInspector
                                  : strings.showInspector,
                              WindowsIcons.open_pane_mirrored,
                              () => redraw(() {
                                if (tiles) {
                                  galleryInspector = !show;
                                } else {
                                  inspector = !show;
                                }
                              }),
                            ),
                          if (current != null &&
                              idle &&
                              !running &&
                              allowed(current, 'clone'))
                            cmd(
                              strings.clone,
                              WindowsIcons.copy,
                              () => clone(current, '/instances/$id'),
                            ),

                          if (m.root['arrange_windows_supported'] == true &&
                              m.running >= 2)
                            cmd(
                              strings.arrangeWindows,
                              WindowsIcons.switch_apps,
                              () => mutate(
                                '/windows/arrange',
                                done: strings.windowsArranged,
                              ),
                            ),
                          cmd(
                            strings.openInstallFolder,
                            WindowsIcons.folder_open,
                            () => mutate('/open', body: {'what': 'root'}),
                          ),
                          cmd(
                            strings.refresh,
                            WindowsIcons.refresh,
                            refreshAll,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Tooltip(
                      message: current == null
                          ? strings.selectEmulator
                          : apkTarget == null
                          ? strings.startToInstall
                          : strings.installOn(strings.instanceLabel(apkTarget)),
                      child: Semantics(
                        label: strings.installApk,
                        button: true,
                        child: c.maxWidth < 840 && !compactCommands
                            ? SizedBox(
                                width: 34,
                                height: 32,
                                child: IconButton(
                                  icon: const WindowsIcon(
                                    WindowsIcons.package,
                                    size: 15,
                                  ),
                                  onPressed: apkAction,
                                ),
                              )
                            : SizedBox(
                                height: 32,
                                child: button(
                                  strings.installApk,
                                  apkAction,
                                  symbol: WindowsIcons.package,
                                ),
                              ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    if (tiles) ...[
                      InstanceSortMenu(
                        order: order,
                        onChanged: (value) => redraw(() => order = value),
                        compact: c.maxWidth < 880,
                      ),
                      const SizedBox(width: 8),
                    ],
                    InstanceFilterMenu(
                      group: group,
                      onChanged: (value) => redraw(() => group = value),
                      compact: c.maxWidth < 880,
                    ),

                    const SizedBox(width: 8),
                    InstanceViewSwitch(
                      tiles: tiles,
                      onChanged: setTiles,
                      compact: c.maxWidth < 910,
                    ),
                  ],
                ),
              ),
            Expanded(
              child: AnimatedBuilder(
                animation: _inspectorExtent,
                // Only geometry follows this tick. The table and gallery
                // children keep their identity, including texts and images.
                child: listing,
                builder: (context, rows) {
                  final w =
                      c.maxWidth -
                      ShellState._inspectorWidth * _inspectorExtent.value;
                  final rtl = Directionality.of(context) == TextDirection.rtl;
                  void reveal(int offset) {
                    if (offset < 0 || !viewScroll.hasClients) return;
                    final p = viewScroll.position;
                    final top = tiles
                        ? geometry.top(offset)
                        : 4 + offset * 46.0;
                    final bottom = top + (tiles ? extent : 46.0);
                    final target = top < p.pixels
                        ? top
                        : bottom > p.pixels + p.viewportDimension
                        ? bottom - p.viewportDimension
                        : p.pixels;
                    final next = target.clamp(0.0, p.maxScrollExtent);
                    if (next != p.pixels) viewScroll.jumpTo(next);
                  }

                  layoutReveal = () => reveal(currentOffset);
                  void selectAt(int pos) {
                    if (list.isEmpty) return;
                    final offset = pos.clamp(0, list.length - 1);
                    _selectInstance(list[offset]['index'] as int);
                    reveal(offset);
                  }

                  void move(int delta) =>
                      selectAt(currentOffset < 0 ? 0 : currentOffset + delta);

                  return Padding(
                    padding: EdgeInsetsDirectional.only(end: c.maxWidth - w),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(22, 18, 22, 9),
                          child: Text(
                            strings.emulators,
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w600,
                              fontVariations: ManagerTypography.semibold,
                            ),
                          ),
                        ),
                        MotionPresence(
                          child:
                              awaiting.isNotEmpty ||
                                  createRequirements != null ||
                                  activeCreateDraft != null
                              ? creationNotices(awaiting)
                              : null,
                        ),
                        ?header,
                        Expanded(
                          child: WorkspaceBody(
                            child: MotionRegion(
                              key: const ValueKey(
                                'instance-composition-motion',
                              ),
                              role: MotionRole.composition,
                              route: (
                                tiles,
                                list.isEmpty,
                                m.instances.isEmpty,
                                awaiting.isNotEmpty && list.isEmpty,
                              ),
                              child: list.isEmpty
                                  ? awaiting.isNotEmpty
                                        ? const SizedBox.shrink()
                                        : Center(
                                            child: Column(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                WindowsIcon(
                                                  WindowsIcons.devices3,
                                                  size: 32,
                                                  color: minor,
                                                ),
                                                gap12,
                                                if (awaiting.isEmpty)
                                                  Text(
                                                    m.instances.isEmpty
                                                        ? strings.emptyInstances
                                                        : strings.noMatches,
                                                  ),
                                                gap8,
                                                if (m.instances.isEmpty &&
                                                    awaiting.isEmpty)
                                                  button(
                                                    _createBusy
                                                        ? strings.creating
                                                        : strings.newEmulator,
                                                    canCreate
                                                        ? createInstance
                                                        : null,
                                                    primary: true,
                                                    symbol: WindowsIcons.add,
                                                  )
                                                else if (awaiting.isEmpty &&
                                                    m.instances.isNotEmpty)
                                                  button(
                                                    strings.clearFilters,
                                                    () {
                                                      filter.clear();
                                                      redraw(() {
                                                        search = '';
                                                        group =
                                                            InstanceFilter.all;
                                                      });
                                                    },
                                                  ),
                                                if (m.instances.isEmpty &&
                                                    awaiting.isEmpty) ...[
                                                  gap8,
                                                  Wrap(
                                                    alignment:
                                                        WrapAlignment.center,
                                                    spacing: 7,
                                                    children: [
                                                      HyperlinkButton(
                                                        onPressed: canCreate
                                                            ? createBatch
                                                            : null,
                                                        child: Text(
                                                          strings.bulkCreate,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ],
                                              ],
                                            ),
                                          )
                                  : CallbackShortcuts(
                                      bindings: {
                                        const SingleActivator(
                                          LogicalKeyboardKey.arrowDown,
                                        ): () =>
                                            move(tiles ? columns : 1),
                                        const SingleActivator(
                                          LogicalKeyboardKey.arrowUp,
                                        ): () =>
                                            move(tiles ? -columns : -1),
                                        if (tiles && columns > 1)
                                          const SingleActivator(
                                            LogicalKeyboardKey.arrowLeft,
                                          ): () {
                                            if (rtl
                                                ? currentOffset % columns <
                                                      columns - 1
                                                : currentOffset % columns > 0) {
                                              move(rtl ? 1 : -1);
                                            }
                                          },
                                        if (tiles && columns > 1)
                                          const SingleActivator(
                                            LogicalKeyboardKey.arrowRight,
                                          ): () {
                                            if (rtl
                                                ? currentOffset % columns > 0
                                                : currentOffset % columns <
                                                      columns - 1) {
                                              move(rtl ? -1 : 1);
                                            }
                                          },
                                        if (id != null)
                                          const SingleActivator(
                                            LogicalKeyboardKey.contextMenu,
                                          ): () => tiles
                                              ? galleryController.showActions(
                                                  id,
                                                )
                                              : tableController.showActions(id),
                                        if (id != null)
                                          const SingleActivator(
                                            LogicalKeyboardKey.f10,
                                            shift: true,
                                          ): () => tiles
                                              ? galleryController.showActions(
                                                  id,
                                                )
                                              : tableController.showActions(id),
                                        const SingleActivator(
                                          LogicalKeyboardKey.home,
                                        ): () =>
                                            selectAt(0),
                                        const SingleActivator(
                                          LogicalKeyboardKey.end,
                                        ): () =>
                                            selectAt(list.length - 1),
                                        const SingleActivator(
                                          LogicalKeyboardKey.enter,
                                        ): () {
                                          if (id != null) openInstance(id);
                                        },
                                      },
                                      child: Focus(
                                        autofocus: true,
                                        focusNode: rowFocus,
                                        onFocusChange: (v) =>
                                            redraw(() => viewFocused = v),
                                        child: KeyedSubtree(
                                          key: PageStorageKey((
                                            'instance-scroll',
                                            tiles,
                                          )),
                                          child: _instanceSelectionTrack(
                                            offset: currentOffset,
                                            width: w,
                                            geometry: geometry,
                                            child: rows!,
                                          ),
                                        ),
                                      ),
                                    ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      );
    },
  );

  Widget _instanceSelectionTrack({
    required int offset,
    required double width,
    required GalleryGeometry geometry,
    required Widget child,
  }) {
    final isGallery = tiles;
    return ClipRect(
      child: Stack(
        fit: StackFit.expand,
        children: [
          child,
          if (offset >= 0)
            AnimatedBuilder(
              animation: viewScroll,
              child: Stack(
                fit: StackFit.expand,
                clipBehavior: Clip.none,
                children: [
                  FluentSelectionTrack(
                    key: ValueKey(
                      isGallery
                          ? 'instance-gallery-selection-track'
                          : 'instance-list-selection-track',
                    ),
                    slot: offset,
                    axis: isGallery ? Axis.horizontal : Axis.vertical,
                    start: isGallery ? geometry.markerLeft(width, offset) : 8,
                    top: isGallery
                        ? geometry.top(offset) + geometry.extent - 5
                        : 4 + offset * 46.0 + (46 - 18) / 2,
                    length: isGallery ? 28 : 18,
                    accent: context.tokens.highContrast
                        ? FluentTheme.of(context).accentColor.defaultBrushFor(
                            FluentTheme.of(context).brightness,
                          )
                        : ModAvdBrand.ink(dark),
                    duration: motion(MotionSpec.explorerSelect),
                    explorer: _explorerMotion,
                  ),
                ],
              ),
              builder: (_, track) => IgnorePointer(
                child: Transform.translate(
                  offset: Offset(
                    0,
                    -(viewScroll.positions.length == 1
                        ? viewScroll.offset
                        : 0.0),
                  ),
                  child: track,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Future<void> captureInstanceScreenshot(Json x) async {
    final index = x['index'] as int;
    final page = _paneAbort;
    Uint8List? pixels;
    final ok = await run(() async {
      try {
        pixels = await runZoned(
          () => m.captureManually(index),
          zoneValues: {Backend.pageReadCancellation: page.future},
        );
      } on Object {
        if (!page.isCompleted) rethrow;
      }
    }, key: 'capture-$index');
    if (!ok || page.isCompleted || pixels == null || !mounted) return;
    await showManagerDialog<void>(
      context: context,
      builder: (dialog) => ManagerDialog(
        constraints: const BoxConstraints(maxWidth: 680),
        title: Text(strings.manualScreenshot),
        content: ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: ColoredBox(
            color: dialog.tokens.videoViewportFill,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 420),
              child: Image.memory(
                pixels!,
                fit: BoxFit.contain,
                semanticLabel: strings.manualNotLive,
              ),
            ),
          ),
        ),
        actions: [
          Button(
            onPressed: () => Navigator.pop(dialog),
            child: Text(strings.close),
          ),
        ],
      ),
    );
  }

  Future<void> power(Json x) async {
    final route = '/instances/${x['index']}';
    if (x['status'] == 'create_failed') {
      await postAsk(
        '$route/resume',
        strings.reinitializeTitle(strings.instanceLabel(x)),
        strings.reinitializeHint,
      );
    } else if (x['running'] == true) {
      await postAsk(
        '$route/stop',
        strings.shutdownTitle(strings.instanceLabel(x)),
        strings.unsavedAppData,
      );
    } else {
      await mutate(
        '$route/start',
        body: {if (Platform.isMacOS && x['engine'] == 'next') 'headless': true},
      );
    }
  }

  Future<void> editInstance(Json existing) async {
    final index = existing['index'];
    if (!mounted ||
        chosen != index ||
        detailTab != DeviceTab.configuration ||
        _editorBuilder != null) {
      return;
    }
    final session = m.sessionKey;
    final backend = m.api;
    Json item = {};
    final route = '/instances/${existing['index']}';
    if (!await run(() async {
      item = await backend.get(route);
      if (item['index'] != index) throw Problem(strings.instanceChanged);
    }, key: 'detail')) {
      return;
    }
    if (!mounted ||
        chosen != index ||
        detailTab != DeviceTab.configuration ||
        m.sessionKey != session) {
      return;
    }
    final target = InstanceTarget.capture(session, item);
    final lease = m.actions;
    final c = obj(item['config']), region = obj(item['regional']);
    final limits = EngineResources.read(
      m.info,
      val(item['engine'], 'classic'),
      instance: item,
    );
    final original = (
      cpu: int.tryParse(val(c['cpu'])) ?? limits.cpu.preferred,
      ram: int.tryParse(val(c['memory_mb'])) ?? limits.memory.preferred,
      fps: int.tryParse(val(c['fps'])) ?? limits.fps.preferred,
    );
    final fpsInvalid =
        val(item['engine']) == 'next' && c['fps_invalid'] == true;
    final recommended = performancePreset(limits, false);
    final light = performancePreset(limits, true);
    var selectedMode = fpsInvalid
        ? PerformanceMode.custom
        : original == recommended
        ? PerformanceMode.recommended
        : original == light
        ? PerformanceMode.light
        : PerformanceMode.custom;
    var tuned = original;
    var repairFps = false;
    final initialSmartMemory = smartMemorySetting(item);
    var smartMemory = initialSmartMemory;
    final initialWindowFps =
        item['engine'] == 'next' && c['show_window_fps'] is bool
        ? c['show_window_fps'] as bool
        : null;
    var windowFps = initialWindowFps;
    final ccd = item['engine'] == 'next' ? CCDSetting.read(c) : null;
    var ccdMode = ccd?.mode;
    final device = item['engine'] == 'next' ? DeviceDraft.from(item) : null;
    Map<String, String>? hostGpuChoices;
    if (m.info['host_gpu_supported'] == true) {
      try {
        final gpuData = await backend.get('/host-gpus');
        if (gpuData['supported'] == true) {
          final map = <String, String>{'auto': strings.automatic};
          for (final dev in rows(gpuData['devices'])) {
            final key = val(dev['key']);
            if (key.isNotEmpty) {
              map[key] = val(dev['name'], key);
            }
          }
          final savedGpu = val(c['host_gpu']);
          if (savedGpu.isNotEmpty &&
              savedGpu != 'auto' &&
              !map.containsKey(savedGpu)) {
            map[savedGpu] = savedGpu;
          }
          if (map.length > 1) hostGpuChoices = map;
        }
      } catch (_) {
        // GPU list is optional; proceed without blocking instance settings.
      }
      if (!mounted ||
          chosen != index ||
          detailTab != DeviceTab.configuration ||
          m.sessionKey != session) {
        return;
      }
    }
    final canvas = DisplaySize.fromConfig(c);
    final values = await form(
      strings.instanceSettingsTitle(strings.instanceLabel(item)),
      [
        Field(
          'title',
          strings.name,
          initial: val(item['title']),
          hint: strings.instanceName,
          wide: true,
        ),
        Field(
          'resolution',
          strings.resolution,
          number: true,
          initial: val(c['resolution'], '1080'),
          choices: resolutionChoices(c['resolution']),
        ),
        Field(
          'orientation',
          strings.orientation,
          initial: val(c['orientation'], 'landscape'),
          choices: {
            'landscape': strings.landscape,
            'portrait': strings.portrait,
          },
        ),
        if (customResolution) ...[
          Field(
            'width',
            strings.displayWidth,
            initial: canvas.width,
            number: true,
            required: true,
            visibleWhen: (v) => v['resolution'] == '0',
          ),
          Field(
            'height',
            strings.displayHeight,
            initial: canvas.height,
            number: true,
            required: true,
            visibleWhen: (v) => v['resolution'] == '0',
          ),
        ],
        Field(
          'dpi',
          strings.density,
          number: true,
          initial: val(c['dpi_setting']),
          choices: {
            '0': strings.automatic,
            '160': '160 DPI',
            '240': '240 DPI',
            '280': '280 DPI',
            '320': '320 DPI',
            '400': '400 DPI',
            '480': '480 DPI',
          },
        ),
        if (allowed(item, 'grow')) ...[
          Field(
            'data_partition_gb',
            strings.diskGb,
            number: true,
            initial: c['data_disk_mode'] == 'manual'
                ? val(c['data_partition_gb'])
                : '',
            hint: strings.leaveUnchanged,
          ),
          if (c['data_disk_mode'] == 'manual')
            Field(
              'data_disk_auto',
              strings.autoGrow,
              initial: false,
              choices: switches,
            ),
        ],
        Field(
          'sound',
          strings.audio,
          initial: val(c['sound'], 'off'),
          choices: {
            'off': strings.close,
            'window': strings.windowOnly,
            'always': strings.alwaysOn,
          },
        ),
        if (allowed(item, 'app_keepalive'))
          Field(
            'app_keepalive',
            strings.keepAlive,
            initial: c['app_keepalive'] == true,
            choices: switches,
          ),
        Field(
          'boss_key',
          strings.bossKey,
          initial: val(item['boss_key']),
          shortcut: true,
        ),
        if (hostGpuChoices != null)
          Field(
            'host_gpu',
            strings.hostGpu,
            initial: val(c['host_gpu'], 'auto'),
            choices: hostGpuChoices,
          ),
        if (item['engine'] == 'next' && c['next_translator'] != null)
          Field(
            'next_translator',
            strings.nextTranslator,
            initial: val(c['next_translator'], 'auto'),
            choices: {
              'auto': strings.automatic,
              'digitalis': 'Digitalis',
              'google': 'Google',
            },
          ),
        if (item['engine'] == 'next' && c.containsKey('frame_generation')) ...[
          Field(
            'frame_generation',
            strings.frameGeneration,
            initial: val(c['frame_generation'], 'off'),
            choices: {
              'off': strings.close,
              'fsr': 'FSR',
              'xess': 'XeSS',
              'dlss': 'DLSS',
            },
          ),
          Field(
            'frame_multiplier',
            strings.frameMultiplier,
            number: true,
            initial: val(c['frame_multiplier'], '2'),
            choices: const {
              '2': '2×',
              '3': '3×',
              '4': '4×',
              '5': '5×',
              '6': '6×',
            },
          ),
          Field(
            'super_resolution',
            strings.superResolution,
            initial: val(c['super_resolution'], 'off'),
            choices: {
              'off': strings.close,
              '1080p': '1080p',
              '1440p': '1440p',
              '2160p': '2160p',
            },
          ),
        ],
        if (m.root['regional_supported'] == true) ...[
          Field(
            'language',
            strings.androidLanguage,
            initial: val(region['language']),
            hint: strings.androidLanguageHint,
          ),
          Field(
            'time_zone',
            strings.androidTimezone,
            initial: val(region['time_zone']),
            hint: strings.androidTimezoneHint,
          ),
        ],
      ],
      performance: (update) => PerformancePicker(
        mode: selectedMode,
        selected: tuned,
        limits: limits,
        fpsInvalid: fpsInvalid && !repairFps,
        onMode: (value) => update(() {
          selectedMode = value;
          if (value == PerformanceMode.recommended) tuned = recommended;
          if (value == PerformanceMode.light) tuned = light;
          if (fpsInvalid && value != PerformanceMode.custom) {
            repairFps = true;
          }
        }),
        onFpsSelected: () => repairFps = fpsInvalid,
        onTune: (value) => update(() => tuned = value),
        layerReadout: item['engine'] != 'next' || item['booted'] != true
            ? null
            : LayerReadout(
                key: ObjectKey(target),
                read: () async {
                  bool sameInstance() =>
                      mounted &&
                      m.live &&
                      !m.expired &&
                      chosen == index &&
                      target.matches(
                        m.sessionKey,
                        m.instances
                            .where((row) => row['index'] == index)
                            .firstOrNull,
                        sameProcess: true,
                      );
                  if (!sameInstance()) throw Problem(strings.instanceChanged);
                  final data = await runZoned(
                    () => backend.get('$route/layer-fps'),
                    zoneValues: {
                      Backend.pageReadCancellation: _paneAbort.future,
                    },
                  );
                  if (!sameInstance()) throw Problem(strings.instanceChanged);
                  return data;
                },
              ),
        windowFps: windowFps,
        onWindowFps: (value) => update(() => windowFps = value),
        smartMemory: smartMemory,
        onSmartMemory: (value) => update(() => smartMemory = value),
        advanced: device == null
            ? null
            : (row) => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (ccd != null)
                    CCDPanel(
                      key: ObjectKey(ccd),
                      setting: ccd,
                      mode: ccdMode!,
                      cpu: tuned.cpu,
                      initial: item['ccd'],
                      read: item['running'] != true
                          ? null
                          : () async {
                              final fresh = await runZoned(
                                () => backend.get(route),
                                zoneValues: {
                                  Backend.pageReadCancellation:
                                      _paneAbort.future,
                                },
                              );
                              if (!mounted ||
                                  chosen != index ||
                                  !target.matches(
                                    m.sessionKey,
                                    fresh,
                                    sameProcess: true,
                                  )) {
                                return null;
                              }
                              return fresh['ccd'];
                            },
                      onChanged: (mode) => update(() => ccdMode = mode),
                      row: row,
                    ),
                  DeviceOptionsPanel(
                    key: ObjectKey(target),
                    read: () => runZoned(
                      () => backend.get('$route/device-options'),
                      zoneValues: {
                        Backend.pageReadCancellation: _paneAbort.future,
                      },
                    ),
                    draft: device,
                    update: update,
                    row: row,
                  ),
                ],
              ),
      ),
      performanceChanges: () => {
        if (ccdMode != null && ccdMode != ccd?.mode) 'ccd_affinity': ccdMode,
        ...?device?.changes,
        if (tuned.cpu != original.cpu) 'cpu': tuned.cpu,
        if (tuned.ram != original.ram) 'memory_mb': tuned.ram,
        if (repairFps || tuned.fps != original.fps) 'fps': tuned.fps,
        if (windowFps != null && windowFps != initialWindowFps)
          'show_window_fps': windowFps,
        if (smartMemory != null && smartMemory != initialSmartMemory)
          'smart_memory_optimization': smartMemory,
      },
      wide: true,
      changes: true,
      inline: true,
      beforeFinish: (changes) => run(() async {
        final values = canvas.patch(changes);
        if (!m.live ||
            m.expired ||
            m.sessionKey != session ||
            chosen != index) {
          throw Problem(strings.reconnectToChange);
        }
        final fresh = await backend.get(route);
        if (!mounted ||
            !m.live ||
            m.expired ||
            chosen != index ||
            detailTab != DeviceTab.configuration ||
            !target.matches(m.sessionKey, fresh)) {
          throw Problem(strings.instanceChanged);
        }
        if (settingsConflict(item, fresh, values.keys)) {
          throw Problem(strings.settingsConflict);
        }
        final receipt = await lease.submit(
          route,
          method: WriteMethod.patch,
          body: values,
        );
        if (!mounted || receipt == null || !lease.current) return;
        final result = receipt.response;
        if (receipt.kind == ReceiptKind.shortcutTaken) {
          notice(strings.shortcutConflictSaved, failure: true);
        } else if (receipt.kind == ReceiptKind.warnings) {
          notice(receipt.warnings, failure: true);
        } else {
          notice(
            result['applies_next_boot'] == true
                ? strings.savedNextBoot
                : strings.instanceSaved,
          );
        }
        try {
          await m.refresh();
        } catch (_) {
          notice(strings.refreshIncomplete, failure: true);
        }
      }, key: 'save-instance'),
      validate: (v) => canvas.edit(v)?.valid == false
          ? strings.displaySizeHint
          : v['data_partition_gb'] != null && v['data_disk_auto'] == true
          ? strings.incompatibleDiskOptions
          : performanceError(
              strings,
              limits,
              tuned,
              original: original,
              repairFps: repairFps,
            ),
    );
    if (values != null &&
        mounted &&
        identical(session, m.sessionKey) &&
        chosen == index &&
        detailTab == DeviceTab.configuration) {
      await editInstance(existing);
    }
  }
}
