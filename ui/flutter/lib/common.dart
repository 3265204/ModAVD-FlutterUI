part of 'main.dart';

const pretty = JsonEncoder.withIndent('  ');

extension Controls on ShellState {
  Widget badge(IconData icon, {bool big = false}) => Builder(
    builder: (context) {
      final tokens = context.tokens;
      return Container(
        width: big ? 60 : 38,
        height: big ? 60 : 38,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(big ? 14 : 9),
          border: tokens.highContrast
              ? Border.all(color: tokens.cardStroke, width: tokens.strokeWidth)
              : null,
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [tokens.brandGradientStart, tokens.brandGradientEnd],
          ),
        ),
        child: Icon(
          icon,
          color: tokens.highContrast
              ? tokens.captionCloseHoverInk
              : Colors.white,
          size: big ? 31 : 21,
        ),
      );
    },
  );
  Widget strip(String s, Color color, {VoidCallback? onTap, String? action}) =>
      InfoBar(
        title: Text(s),
        severity: color == bad ? InfoBarSeverity.warning : InfoBarSeverity.info,
        onClose: action == null ? onTap : null,
        action: action != null ? button(action, onTap) : null,
      );
  Widget icon(String desc, IconData symbol, VoidCallback? click) => Tooltip(
    message: desc,
    child: CommandPressure(
      enabled: click != null,
      child: IconButton(onPressed: click, icon: Icon(symbol, size: 16)),
    ),
  );
  Widget heading(
    String title, {
    String sub = '',
    Widget? right,
    VoidCallback? back,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 18),
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  if (back != null) ...[
                    GestureDetector(
                      onTap: back,
                      child: MouseRegion(
                        cursor: SystemMouseCursors.click,
                        child: Text(
                          strings.emulators,
                          style: TextStyle(
                            color: minor,
                            fontSize: 20,
                            fontWeight: FontWeight.w600,
                            fontVariations: ManagerTypography.semibold,
                          ),
                        ),
                      ),
                    ),
                    space12,
                    WindowsIcon(
                      WindowsIcons.chevron_right,
                      color: minor,
                      size: 14,
                    ),
                    space12,
                  ],
                  Flexible(
                    child: Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w600,
                        fontVariations: ManagerTypography.semibold,
                      ),
                    ),
                  ),
                ],
              ),
              if (sub.isNotEmpty) ...[
                const SizedBox(height: 4),
                muted(sub, 13),
              ],
            ],
          ),
        ),
        ?right,
      ],
    ),
  );
  Widget empty(IconData symbol, String title, String hint, {Widget? action}) =>
      surface(
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 46),
          child: Column(
            children: [
              Icon(symbol, size: 36, color: accent),
              gap12,
              Text(
                title,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  fontVariations: ManagerTypography.semibold,
                ),
              ),
              gap8,
              muted(hint, 13),
              if (action != null) ...[gap12, action],
            ],
          ),
        ),
      );
  Widget tabs<T>(
    List<T> values,
    T current,
    String Function(T) title,
    ValueChanged<T> change,
  ) => FluentSectionTabs(
    labels: values.map(title).toList(),
    ids: [
      for (final value in values) value is Enum ? value.name : value.toString(),
    ],
    selected: values.indexOf(current).clamp(0, values.length - 1).toInt(),
    duration: motion(MotionSpec.segment),
    onChanged: (index) => change(values[index]),
  );

  void notice(String s, {bool failure = false}) {
    if (!mounted) return;
    notifier?.cancel();
    redraw(() {
      error = failure ? s : '';
      message = failure ? '' : s;
    });
    notifier = Timer(Duration(seconds: failure ? 10 : 3), () {
      if (mounted) redraw(() => error = message = '');
    });
  }

  Future<bool> run(
    Future<void> Function() work, {
    String key = 'action',
  }) async {
    if (!mounted) return false;
    if (busy.contains(key)) {
      notice(strings.requestInProgress);
      return false;
    }
    redraw(() => busy.add(key));
    try {
      await work();
      return true;
    } catch (e) {
      notice(strings.errorText(e), failure: true);
      return false;
    } finally {
      if (mounted) redraw(() => busy.remove(key));
    }
  }

  void _notifyTask(JobSnapshot job, JobSource source) {
    final outcome = feedbackFor(job, source);
    final task = strings.taskName(job.kind);
    notice(
      strings.feedbackMessage(outcome, task),
      failure: const {
        JobFeedback.failed,
        JobFeedback.unknown,
        JobFeedback.launchFailed,
      }.contains(outcome),
    );
  }

  Future<void> mutate(
    String route, {
    WriteMethod method = WriteMethod.post,
    Object? body = const <String, dynamic>{},
    Json? query,
    List<String>? files,
    String field = 'file',
    Uint8List? raw,
    String? done,
    String busyKey = 'action',
    void Function(Json)? after,
    void Function(Json)? onCurrentPage,
    JobSource source = JobSource.acceptance,
  }) async {
    await run(() async {
      if (!m.live || m.expired) throw Problem(strings.waitForConnection);
      final session = m.sessionKey;
      final pageAtDispatch = _paneAbort;
      final actions = m.actions;
      final receipt = await actions.submit(
        route,
        method: method,
        body: body,
        query: query,
        files: files,
        field: field,
        raw: raw,
        source: source,
      );
      if (!mounted || receipt == null || !actions.current) return;
      final result = receipt.response;
      switch (receipt.kind) {
        case ReceiptKind.shortcutTaken:
          notice(strings.shortcutConflictSaved, failure: true);
        case ReceiptKind.warnings:
          notice(receipt.warnings, failure: true);
        case ReceiptKind.task:
          _notifyTask(receipt.tasks.single, receipt.source);
        case ReceiptKind.mixed:
          notice(strings.jobMixed, failure: true);
        case ReceiptKind.accepted:
          notice(strings.jobAccepted);
        case ReceiptKind.unacknowledged:
          notice(strings.taskNotAcknowledged, failure: true);
        case ReceiptKind.saved:
          if (done != null && done.isNotEmpty) notice(done);
      }
      if (!mounted) return;
      // Receipts belong to this manager. Navigation and cache invalidation
      // belong only to the precise page that dispatched the command.
      after?.call(result);
      if (identical(pageAtDispatch, _paneAbort)) {
        onCurrentPage?.call(result);
        if (mounted && identical(pageAtDispatch, _paneAbort)) {
          redraw(releasePane);
        }
      }
      try {
        await m.refresh();
      } catch (_) {
        if (mounted && identical(session, m.sessionKey)) {
          notice(strings.refreshIncomplete, failure: true);
        }
      }
    }, key: busyKey);
  }

  Future<void> postAsk(
    String route,
    String title,
    String desc, {
    Json body = const {},
    JobSource source = JobSource.acceptance,
  }) async {
    final session = m.sessionKey;
    if (!await confirm(title, desc) || !mounted) return;
    if (m.sessionKey != session) {
      notice(strings.differentSession, failure: true);
      return;
    }
    await mutate(route, body: body, source: source);
  }

  Future<bool> confirm(String title, String content, {String? ok}) async =>
      (await showManagerDialog<bool>(
        context: context,
        builder: (c) => ManagerDialog(
          constraints: const BoxConstraints(maxWidth: 590),
          title: Text(title),
          content: SingleChildScrollView(child: SelectableText(content)),
          actions: [
            Button(
              onPressed: () => Navigator.pop(c, false),
              child: Text(strings.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(c, true),
              child: Text(ok ?? strings.confirm),
            ),
          ],
        ),
      )) ==
      true;
  Future<void> inspect(
    String title,
    dynamic data, {
    bool raw = false,
    bool technical = false,
  }) async {
    if (!mounted) return;
    final content = data is String ? data : pretty.convert(data);
    await showManagerDialog<void>(
      context: context,
      builder: (c) => ManagerDialog(
        constraints: const BoxConstraints(maxWidth: 740),
        title: Text(title),
        content: surface(
          SingleChildScrollView(
            child: SelectableText(
              raw ? content : safe(content),
              style: technical || data is! String
                  ? ManagerTypography.technical
                  : const TextStyle(fontSize: 12, height: 1.5),
            ),
          ),
          pad: 12,
        ),
        actions: [
          Button(onPressed: () => Navigator.pop(c), child: Text(strings.close)),
        ],
      ),
    );
  }

  Future<void> view(
    String title,
    String route, {
    Json? query,
    bool plain = false,
  }) => run(() async {
    final result = await m.api.request(
      'GET',
      route,
      query: query,
      plain: plain,
    );
    await inspect(title, result, technical: plain);
  });

  void refreshRemote(String id) => redraw(() {
    cache.remove(id);
  });

  Widget remote(
    String id,
    Future<Json> Function() load,
    Widget Function(Json) draw, {
    double pendingHeight = 0,
    String? pendingLabel,
  }) {
    final next = cache.putIfAbsent(id, () {
      final request = runZoned(
        load,
        zoneValues: {Backend.pageReadCancellation: _paneAbort.future},
      );
      unawaited(
        request.then<void>(
          (data) => _settledReads[request] = data,
          onError: (Object _, StackTrace _) {},
        ),
      );
      return request;
    });
    return FutureBuilder<Json>(
      future: next,
      builder: (_, s) {
        // FutureBuilder reports waiting once when rebinding even an already
        // completed Future. Only reuse the record for this exact request.
        Widget stage(
          ConnectionState state,
          Widget child, {
          bool error = false,
        }) => MotionRegion(route: (state, error), child: child);
        if (_settledReads[next] case final data?) {
          return stage(ConnectionState.done, draw(data));
        }
        if (s.connectionState != ConnectionState.done) {
          return stage(
            ConnectionState.waiting,
            ConstrainedBox(
              constraints: BoxConstraints(minHeight: pendingHeight),
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: pendingLabel == null
                    ? Center(child: _readProgress(context, ring: true))
                    : Align(
                        alignment: AlignmentDirectional.topStart,
                        child: Semantics(
                          liveRegion: true,
                          child: Row(
                            children: [
                              SizedBox(
                                width: 16,
                                height: 16,
                                child: _readProgress(context, ring: true),
                              ),
                              space12,
                              Flexible(child: Text(pendingLabel)),
                            ],
                          ),
                        ),
                      ),
              ),
            ),
          );
        }
        if (s.hasError) {
          return stage(
            ConnectionState.done,
            line(
              WindowsIcons.warning,
              strings.unavailable,
              strings.errorText(s.error!),
              color: bad,
              action: button(strings.retry, () => refreshRemote(id)),
            ),
            error: true,
          );
        }
        return stage(ConnectionState.done, draw(s.data!));
      },
    );
  }

  Future<Json?> form(
    String heading,
    List<Field> fields, {
    String hint = '',
    String? ok,
    bool changes = false,
    String? Function(Json)? validate,
    bool wide = false,
    PerformancePicker Function(StateSetter update)? performance,
    Json Function()? performanceChanges,
    bool inline = false,
    Future<bool> Function(Json)? beforeFinish,
  }) async {
    if (!mounted) return null;
    final draft = ManagerForm(
      heading,
      fields,
      hint: hint,
      ok: ok,
      changes: changes,
      validate: validate,
      wide: wide,
      performance: performance,
      performanceChanges: performanceChanges,
      inline: inline,
      beforeFinish: beforeFinish,
      feedback: _feedbackNotice,
      disclosureDuration: () => motion(MotionSpec.disclosure),
    );
    if (performance == null) {
      return showManagerDialog<Json>(
        onClosed: draft.dispose,
        context: context,
        builder: (c) => draft.build(c, (value) => Navigator.pop(c, value)),
      );
    }
    try {
      return await _openEditor(
        draft.build,
        inline: inline,
        isWriting: () => draft.submitting,
        dirty: () => draft.dirty,
      );
    } finally {
      WidgetsBinding.instance.addPostFrameCallback((_) => draft.dispose());
    }
  }
}
