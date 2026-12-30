part of 'main.dart';

const _creationRequest = 'create-instance';

extension CreateInstance on ShellState {
  bool get _createBusy =>
      busy.contains(_creationRequest) ||
      m.jobs.any((j) => j['kind'] == 'create' && _jobActive(j));

  int get _createCapacity =>
      CreationSlots.available(m.instances, m.jobs).length;

  bool get canCreate => m.live && !m.expired && !_createBusy;

  String get _defaultCreateEngine => m.next ? 'next' : 'classic';

  Future<CreationRequirements> _createRequirements(String engine) async {
    final result = await CreationGateway(
      m.api,
    ).check(engine, manualSdk: m.manualSdkAdvice.isNotEmpty);
    if (result == null) throw Problem(strings.requirementsUnavailable);
    return result;
  }

  Future<void> createNextInstance() async {
    if (!canCreate || !m.next) return;
    go(0);
    await _submitCreate(engine: 'next', promptMissing: true);
  }

  Future<void> createInstance() async {
    if (!canCreate) return;
    await _submitCreate(promptMissing: true);
  }

  Future<void> _submitCreate({
    String? engine,
    bool promptMissing = false,
    int count = 1,
    PerformancePlan? plan,
    int? resolution,
    DisplaySize? displaySize,
    int? dpi,
    String? orientation,
    int? disk,
    bool batch = false,
    String? configuredTitle,
    CreationDraft? resume,
  }) async {
    if (!canCreate ||
        (resume != null && !identical(resume.session, m.sessionKey))) {
      return;
    }
    String? customizeTitle;
    MissingProgramChoice? action;
    CreationRequirements? pendingDownload;
    CreationDraft? request;
    Object? session;
    final quantity = resume?.count ?? count;
    final origin = _paneAbort;
    await run(() async {
      if (!m.live || m.expired) throw Problem(strings.waitForConnection);
      if (_createCapacity < quantity) throw Problem(strings.insufficientSlots);
      final backend = m.api;
      final key = m.sessionKey;
      session = key;
      bool sameSession() =>
          mounted && identical(m.sessionKey, key) && m.api == backend;
      bool stillHere() =>
          sameSession() &&
          m.live &&
          !m.expired &&
          identical(origin, _paneAbort);
      createRequirements = null;
      final name = resume == null && !batch
          ? await chooseInstanceName(
              context,
              canCustomize:
                  m.next && EngineResources.read(m.info, 'next').customizable,
              nextFree: CreationSlots.available(
                m.instances,
                m.jobs,
              ).firstOrNull,
            )
          : null;
      if ((resume == null && !batch && name == null) || !stillHere()) return;
      if (name != null && name.customize) {
        customizeTitle = name.title;
        return;
      }
      final title = name?.title ?? configuredTitle;
      final fields =
          resume?.body ??
          <String, dynamic>{
            if (title != null && title.isNotEmpty) 'title': title,
            if (quantity > 1) 'count': quantity,
            if (plan != null) 'cpu': plan.cpu,
            if (plan != null) 'memory_mb': plan.ram,
            if (plan != null) 'fps': plan.fps,
            'resolution': ?resolution,
            ...?displaySize?.fields,
            'dpi': ?dpi,
            'orientation': ?orientation,
            'data_partition_gb': ?disk,
          };
      final requirements = await _createRequirements(
        resume?.engine ?? engine ?? _defaultCreateEngine,
      );
      if (!mounted || !stillHere()) return;
      if (requirements.missing.isNotEmpty && m.manualSdkAdvice.isNotEmpty) {
        throw Problem(m.manualSdkAdvice);
      }
      if (promptMissing && requirements.requiresPackage) {
        final choice = await chooseMissingProgram(context, requirements);
        if (!stillHere()) return;
        redraw(() {
          createDraft = CreationDraft(
            key,
            requirements.engine,
            quantity,
            fields,
          );
          createRequirements = requirements;
        });
        action = choice;
        return;
      }
      final draft = CreationDraft(key, requirements.engine, quantity, fields);
      request = draft;
      void preserve(CreationRequirements absent) {
        if (!sameSession()) return;
        redraw(() {
          createDraft = draft;
          createRequirements = absent.requiresPackage ? absent : null;
        });
        if (!absent.requiresPackage && stillHere()) pendingDownload = absent;
      }

      if (requirements.missing.isNotEmpty) {
        preserve(requirements);
        return;
      }
      if (!stillHere()) return;
      if (_createCapacity < quantity) throw Problem(strings.insufficientSlots);
      final result = await CreationGateway(backend).submit(draft);
      if (!sameSession()) return;
      if (result case ComponentsChanged(:final requirements)) {
        if (m.manualSdkAdvice.isNotEmpty) throw Problem(m.manualSdkAdvice);
        preserve(requirements);
        if (requirements.requiresPackage) {
          notice(
            requirements.engine == 'next'
                ? strings.missingNextProgram
                : strings.missingClassicProgram,
            failure: true,
          );
        }
        return;
      }
      final accepted = (result as CreationReceipt).jobs;
      if (accepted.isNotEmpty &&
          resume != null &&
          identical(createDraft, resume)) {
        redraw(() => createDraft = null);
      }
      if (accepted.isEmpty) {
        notice(strings.createNotAcknowledged, failure: true);
      }
      for (final job in accepted) {
        m.saveJob(job);
      }
      if (accepted.length < quantity && accepted.isNotEmpty) {
        notice(strings.partialCreate(accepted.length, quantity), failure: true);
      }
      if (accepted.isNotEmpty && stillHere()) {
        filter.clear();
        redraw(() {
          search = '';
          group = InstanceFilter.all;
          selection = accepted.first['index'] as int;
        });
      }
      try {
        await m.refresh();
      } catch (_) {
        if (sameSession()) notice(strings.refreshIncomplete, failure: true);
      }
    }, key: _creationRequest);
    if (!mounted ||
        !m.live ||
        m.expired ||
        session != m.sessionKey ||
        !identical(origin, _paneAbort)) {
      return;
    }
    if (customizeTitle != null) {
      // The name dialog's request has released its busy key. Reuse the batch
      // editor with a fixed quantity instead of duplicating its validation.
      await _configureCreation(title: customizeTitle);
    } else if (action == MissingProgramChoice.official) {
      await _openOfficialInstall();
    } else if (pendingDownload case final requirements?) {
      final draft = request!;
      final names = requirements.missing
          .map((entry) => _componentName(requirements.engine, entry))
          .where((name) => name.isNotEmpty)
          .join(' · ');
      await download(
        false,
        forEngine: requirements.engine,
        visitComponents: true,
        intro: strings.downloadRequired(names),
        afterAccepted: (job) {
          final id = val(job['id']);
          if (id.isEmpty || m.sessionKey != draft.session) return;
          if (identical(createDraft, draft)) {
            redraw(() => createDraft = draft.waitingFor(id));
          }
        },
      );
    }
  }

  CreationDraft? get activeCreateDraft {
    final draft = createDraft;
    return draft?.session == m.sessionKey ? draft : null;
  }

  Widget _createDraftLine(CreationDraft draft) {
    final job = m.jobs
        .where((row) => row['id'] == draft.componentJob)
        .firstOrNull;
    final working = job != null && _jobActive(job);
    final error = job?['state'] == 'failed' || job?['state'] == 'canceled';
    return line(
      WindowsIcons.add,
      draft.count == 1
          ? strings.pendingEmulator
          : strings.pendingEmulators(draft.count),
      working
          ? strings.createAfterDownload
          : error
          ? strings.createDraftRetained
          : '',
      action: Wrap(
        spacing: 8,
        runSpacing: 4,
        children: [
          button(
            strings.discardCreation,
            () => redraw(() {
              createDraft = null;
              createRequirements = null;
            }),
          ),
          button(
            working ? strings.waitingForDownload : strings.continueCreation,
            working || !canCreate
                ? null
                : () {
                    go(0);
                    unawaited(
                      _submitCreate(promptMissing: true, resume: draft),
                    );
                  },
            primary: !working,
          ),
        ],
      ),
    );
  }

  List<Json> get pendingCreationRows {
    final real = m.instances.map((item) => item['index']).toSet();
    return m.jobs
        .where((job) {
          if (job['kind'] != 'create' || real.contains(job['index'])) {
            return false;
          }
          final id = val(job['id']);
          return id.isNotEmpty && _jobActive(job);
        })
        .toList(growable: false);
  }

  Widget creationNotices(List<Json> awaiting) {
    final blocked = createRequirements;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (activeCreateDraft case final draft?)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: _createDraftLine(draft),
          ),
        if (blocked != null) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: _missingCreateLine(blocked),
          ),
        ],
        if (awaiting.isNotEmpty)
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 160),
            child: ListView.builder(
              shrinkWrap: true,
              primary: false,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: awaiting.length,
              itemBuilder: (context, i) {
                final job = awaiting[i];
                final progress = obj(job['progress']),
                    error = obj(job['error']);
                final message = val(
                  error['message'],
                  val(progress['message'], strings.jobStatus(job)),
                );
                return line(
                  _jobActive(job) ? WindowsIcons.sync : WindowsIcons.info,
                  strings.creatingEmulator(val(job['index'])),
                  _jobActive(job)
                      ? strings.stageLabel(
                              InstanceStage.parse(progress['step']),
                            ) ??
                            safe(message)
                      : safe(message),
                );
              },
            ),
          ),
      ],
    );
  }

  Widget _missingCreateLine(
    CreationRequirements requirements, {
    VoidCallback? open,
  }) {
    if (m.manualSdkAdvice.isNotEmpty) {
      return line(
        WindowsIcons.package,
        strings.componentsMissing,
        m.manualSdkAdvice,
      );
    }
    final detail = requirements.missing
        .map((item) => _componentName(requirements.engine, item))
        .where((name) => name.isNotEmpty)
        .join(' · ');
    final packagedProgramNeeded = requirements.requiresPackage;
    return line(
      WindowsIcons.package,
      packagedProgramNeeded
          ? (requirements.engine == 'next'
                ? strings.missingNextProgram
                : strings.missingClassicProgram)
          : strings.componentsMissing,
      packagedProgramNeeded ? strings.programNotDownloadable : detail,
      action: button(
        packagedProgramNeeded
            ? strings.getFullPackage
            : strings.downloadMissing,
        packagedProgramNeeded
            ? _openOfficialInstall
            : !m.live
            ? null
            : open ??
                  () {
                    platform = requirements.engine;
                    go(1);
                    if (!packagedProgramNeeded) unawaited(download(false));
                  },
        symbol: packagedProgramNeeded ? null : WindowsIcons.download,
      ),
    );
  }

  Future<void> createBatch() => _configureCreation();

  Future<void> _configureCreation({String? title}) async {
    final single = title != null;
    if (!canCreate) return;
    if (_createCapacity < 1) {
      notice(strings.insufficientSlots, failure: true);
      return;
    }
    final session = m.sessionKey;
    if (single && !m.next) {
      notice(strings.noEngine, failure: true);
      return;
    }
    final initialCount = !single && _createCapacity >= 2 ? 2 : 1;
    final initialMode = single
        ? PerformanceMode.custom
        : PerformanceMode.recommended;
    final engine = _defaultCreateEngine;
    final countBoxKey = GlobalKey<NumberBoxState<int>>();
    var mode = initialMode, count = initialCount;
    var tuned = performancePreset(EngineResources.read(m.info, engine), false);
    var advanced = false;
    int? resolution, dpi, disk;
    var displayWidth = '1600', displayHeight = '900';
    String? orientation;
    Future<({CreationRequirements? requirements, String? error})> check(
      String selected,
    ) async {
      try {
        return (requirements: await _createRequirements(selected), error: null);
      } catch (e) {
        return (requirements: null, error: strings.errorText(e));
      }
    }

    var requirements = check(engine);
    final values = await _openEditor(
      (dialog, finish) => StatefulBuilder(
        builder: (context, redrawBatch) {
          final cap = _createCapacity;
          final limits = EngineResources.read(m.info, engine);
          final selected = switch (mode) {
            PerformanceMode.light => performancePreset(limits, true),
            PerformanceMode.custom => tuned,
            _ => performancePreset(limits, false),
          };
          final size = resolution == 0
              ? DisplaySize(
                  int.tryParse(displayWidth) ?? 0,
                  int.tryParse(displayHeight) ?? 0,
                )
              : null;
          final invalid = size?.valid == false
              ? strings.displaySizeHint
              : performanceError(strings, limits, selected);
          return FutureBuilder(
            future: requirements,
            builder: (context, loading) {
              // FutureBuilder retains the previous engine's snapshot while
              // rebinding. Never let it render an actionable old requirement.
              final readySnapshot =
                  loading.connectionState == ConnectionState.done;
              final data = readySnapshot ? loading.data : null;
              final reported = data?.requirements;
              final blocked = reported?.engine == engine ? reported : null;
              final missing = blocked?.missing.isNotEmpty == true;
              final ready =
                  canCreate &&
                  count <= cap &&
                  invalid == null &&
                  loading.connectionState == ConnectionState.done &&
                  blocked != null &&
                  !missing;
              Json values() => {
                'engine': engine,
                'count': count,
                if (mode != PerformanceMode.recommended) 'plan': selected,
                if (size != null)
                  'displaySize': size
                else
                  'resolution': ?resolution,
                'orientation': ?orientation,
                'dpi': ?dpi,
                'disk': ?disk,
              };
              return EditorFrame(
                single ? strings.createEmulator : strings.bulkCreate,
                SizedBox(
                  width: 500,
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (single && title.isNotEmpty) ...[
                          Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ] else if (!single) ...[
                          Builder(
                            builder: (context) {
                              final theme = FluentTheme.of(context);
                              final res = theme.resources;
                              final tokens = context.tokens;
                              final boxHeight =
                                  MediaQuery.textScalerOf(context).scale(14) +
                                  18;
                              return ManagerSettingCard(
                                compact: true,
                                title: Text(strings.createCount),
                                description: Text(
                                  strings.batchCapacity(count, cap),
                                ),
                                trailing: SizedBox(
                                  width: 148,
                                  height: boxHeight,
                                  child: Semantics(
                                    label: strings.createCount,
                                    hint:
                                        '${strings.decreaseCreateCount}, ${strings.increaseCreateCount}',
                                    value: '$count',
                                    increasedValue: count < cap
                                        ? '${count + 1}'
                                        : null,
                                    decreasedValue: count > 1
                                        ? '${count - 1}'
                                        : null,
                                    onIncrease: count < cap
                                        ? () => countBoxKey.currentState
                                              ?.incrementSmall()
                                        : null,
                                    onDecrease: count > 1
                                        ? () => countBoxKey.currentState
                                              ?.decrementSmall()
                                        : null,
                                    child: FocusAccentFrame(
                                      expand: true,
                                      child: NumberBox<int>(
                                        key: countBoxKey,
                                        value: count,
                                        mode: SpinButtonPlacementMode.inline,
                                        min: 1,
                                        max: cap,
                                        smallChange: 1,
                                        clearButton: false,
                                        highlightColor: Colors.transparent,
                                        decoration: WidgetStateProperty.resolveWith((
                                          states,
                                        ) {
                                          final borderColor =
                                              tokens.highContrast
                                              ? (states.isFocused
                                                    ? theme.accentColor
                                                          .defaultBrushFor(
                                                            theme.brightness,
                                                          )
                                                    : tokens.cardStroke)
                                              : res.controlStrokeColorDefault;
                                          final fill = tokens.highContrast
                                              ? tokens.cardFill
                                              : states.isDisabled
                                              ? res.controlFillColorDisabled
                                              : states.isFocused
                                              ? res.controlFillColorInputActive
                                              : states.isHovered
                                              ? res.controlFillColorSecondary
                                              : res.controlFillColorDefault;
                                          return BoxDecoration(
                                            color: fill,
                                            borderRadius: BorderRadius.circular(
                                              4,
                                            ),
                                            border: Border.all(
                                              color: borderColor,
                                              width: tokens.strokeWidth,
                                            ),
                                          );
                                        }),
                                        onTextChange: (text) {
                                          final parsed = int.tryParse(
                                            text.trim(),
                                          );
                                          if (parsed != null &&
                                              parsed >= 1 &&
                                              parsed <= cap) {
                                            countBoxKey
                                                    .currentState
                                                    ?.previousValidValue =
                                                parsed;
                                            if (parsed != count) {
                                              redrawBatch(() => count = parsed);
                                            }
                                          }
                                        },
                                        onChanged: (value) {
                                          final next = (value ?? count).clamp(
                                            1,
                                            cap,
                                          );
                                          if (value == null) {
                                            final state =
                                                countBoxKey.currentState;
                                            if (state != null) {
                                              state.previousValidValue = next;
                                              state.controller
                                                ..text = '$next'
                                                ..selection =
                                                    TextSelection.collapsed(
                                                      offset: '$next'.length,
                                                    );
                                            }
                                          }
                                          if (next != count) {
                                            redrawBatch(() => count = next);
                                          }
                                        },
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        ],
                        gap12,
                        PerformancePicker(
                          mode: mode,
                          selected: selected,
                          limits: limits,
                          onMode: (value) => redrawBatch(() {
                            if (value == PerformanceMode.custom) {
                              tuned = selected;
                            }
                            mode = value;
                          }),
                          onTune: (value) => redrawBatch(() => tuned = value),
                        ),
                        gap12,
                        Semantics(
                          expanded: advanced,
                          child: ManagerExpander(
                            header: Text(strings.displayAndStorage),
                            animationDuration: motion(MotionSpec.disclosure),
                            animationCurve: MotionSpec.unfold,
                            onStateChanged: (value) =>
                                redrawBatch(() => advanced = value),
                            content: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Wrap(
                                  spacing: 12,
                                  runSpacing: 8,
                                  children: [
                                    InfoLabel(
                                      label: strings.resolution,
                                      child: choice(
                                        {
                                          '': strings.defaultOption,
                                          '720': '1280 × 720',
                                          '1080': '1920 × 1080',
                                          if (m.info['custom_resolution'] ==
                                              true)
                                            '0': strings.custom,
                                        },
                                        resolution?.toString() ?? '',
                                        (v) => redrawBatch(
                                          () => resolution = int.tryParse(v),
                                        ),
                                        width: 150,
                                      ),
                                    ),
                                    InfoLabel(
                                      label: strings.orientation,
                                      child: choice(
                                        {
                                          '': strings.defaultOption,
                                          'landscape': strings.landscape,
                                          'portrait': strings.portrait,
                                        },
                                        orientation ?? '',
                                        (v) => redrawBatch(
                                          () => orientation = v.isEmpty
                                              ? null
                                              : v,
                                        ),
                                        width: 118,
                                      ),
                                    ),
                                    InfoLabel(
                                      label: strings.density,
                                      child: choice(
                                        {
                                          '': strings.defaultOption,
                                          '160': '160 DPI',
                                          '240': '240 DPI',
                                          '280': '280 DPI',
                                          '320': '320 DPI',
                                          '400': '400 DPI',
                                          '480': '480 DPI',
                                        },
                                        dpi?.toString() ?? '',
                                        (v) => redrawBatch(
                                          () => dpi = int.tryParse(v),
                                        ),
                                        width: 125,
                                      ),
                                    ),
                                  ],
                                ),
                                if (size != null) ...[
                                  gap12,
                                  Wrap(
                                    spacing: 12,
                                    runSpacing: 8,
                                    children: [
                                      for (final isWidth in [true, false])
                                        SizedBox(
                                          width: 150,
                                          child: InfoLabel(
                                            label: isWidth
                                                ? strings.displayWidth
                                                : strings.displayHeight,
                                            child: TextFormBox(
                                              key: ValueKey(
                                                isWidth
                                                    ? 'create-width'
                                                    : 'create-height',
                                              ),
                                              initialValue: isWidth
                                                  ? displayWidth
                                                  : displayHeight,
                                              keyboardType:
                                                  TextInputType.number,
                                              onChanged: (text) =>
                                                  redrawBatch(() {
                                                    if (isWidth) {
                                                      displayWidth = text;
                                                    } else {
                                                      displayHeight = text;
                                                    }
                                                  }),
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                ],
                                gap12,
                                QuietSlider(
                                  key: const ValueKey('configured-data-disk'),
                                  label: strings.dataDisk,
                                  value: (disk ?? 64).toDouble(),
                                  min: 16,
                                  max: 512,
                                  divisions: 496,
                                  lowLabel: '16 GB',
                                  highLabel: '512 GB',
                                  readout: (value, adjusting) =>
                                      disk == null && !adjusting
                                      ? strings.defaultOption
                                      : '${value.round()} GB',
                                  onCommit: (value) =>
                                      redrawBatch(() => disk = value.round()),
                                  restore: disk == null
                                      ? null
                                      : HyperlinkButton(
                                          onPressed: () =>
                                              redrawBatch(() => disk = null),
                                          child: Text(strings.useDefault),
                                        ),
                                ),
                                if (engine == 'next')
                                  muted(strings.nextDiskAtCreation),
                              ],
                            ),
                          ),
                        ),
                        if (!readySnapshot) ...[
                          gap12,
                          SizedBox(
                            height: 44,
                            child: Row(
                              children: [
                                SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: _readProgress(context, ring: true),
                                ),
                                space12,
                                Text(strings.reading),
                              ],
                            ),
                          ),
                        ],
                        if (invalid != null) ...[gap12, strip(invalid, bad)],
                        if (missing && blocked != null && invalid == null) ...[
                          gap12,
                          _missingCreateLine(
                            blocked,
                            open: () => finish(values()),
                          ),
                        ],
                        if (data?.error case final String reason) ...[
                          gap12,
                          strip(
                            reason,
                            bad,
                            action: strings.retry,
                            onTap: () {
                              final retry = check(engine);
                              redrawBatch(() {
                                requirements = retry;
                              });
                            },
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                [
                  Button(
                    onPressed: () => finish(null),
                    child: Text(strings.cancel),
                  ),
                  FilledButton(
                    key: const ValueKey('create-batch-submit'),
                    onPressed: !ready
                        ? null
                        : () {
                            countBoxKey.currentState?.updateValue();
                            finish(values());
                          },
                    child: Text(
                      single ? strings.create : strings.createEmulators(count),
                    ),
                  ),
                ],
              );
            },
          );
        },
      ),
      dirty: () =>
          mode != PerformanceMode.recommended ||
          count != initialCount ||
          resolution != null ||
          orientation != null ||
          dpi != null ||
          disk != null,
    );
    if (values == null || !mounted) return;
    if (!identical(session, m.sessionKey)) {
      notice(strings.differentSession, failure: true);
      return;
    }
    await _submitCreate(
      engine: values['engine'] as String,
      batch: true,
      configuredTitle: title,
      promptMissing: true,
      count: values['count'] as int,
      plan: values['plan'] as PerformancePlan?,
      resolution: values['resolution'] as int?,
      displaySize: values['displaySize'] as DisplaySize?,
      orientation: values['orientation'] as String?,
      dpi: values['dpi'] as int?,
      disk: values['disk'] as int?,
    );
  }
}
