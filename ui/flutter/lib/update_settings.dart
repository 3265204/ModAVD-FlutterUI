part of 'main.dart';

extension UpdateSettings on ShellState {
  void _observeUpdateResult() {
    if (!mounted || !m.connected || !m.live || m.expired) return;
    final session = m.sessionKey;
    final first = !identical(session, _updateSession);
    _updateSession = session;
    // The initial event stream omits update status. Read it once on a
    // managed Linux launch. Later handoffs arrive in update events.
    if (m.update?.handoffId == null &&
        !(first && m.managed && Platform.isLinux)) {
      return;
    }
    unawaited(
      _updateResults.take(m.api, m.update).then((result) {
        if (result != null && mounted && identical(session, m.sessionKey)) {
          notice(result.message, failure: result.failure);
        }
      }),
    );
  }

  Widget _updateSection(Json cached) {
    final status = m.update ?? readUpdateStatus(cached);
    return UpdateSettingsPanel(
      status: status,
      fallbackVersion: val(m.info['version']),
      job: activeUpdate(m.jobs),
      live: m.live && !m.expired,
      checking:
          status.checking ||
          busy.contains('update-check') ||
          busy.contains('update-review'),
      saving: busy.contains('update-settings'),
      reducedMotion: _reducedMotion(context),
      disclosureDuration: motion(MotionSpec.disclosure),
      onCheck: () => _updateSettingsAction(
        (flow) async => (await flow.check(), true),
        key: 'update-check',
      ),
      onSource: (channel) => _updateSettingsAction((flow) async {
        final reply = await flow.select(channel);
        return (reply?.status, reply?.confirmed ?? false);
      }),
      onCredential: _editManagerCredential,
      onInstall: () => _reviewManagerUpdate(status),
      onHomepage: m.root['homepage_supported'] == true
          ? () => mutate('/open', body: {'what': 'homepage'})
          : null,
    );
  }

  UpdateFlow _updateFlowForPage() {
    final page = _paneAbort;
    return UpdateFlow(m.actions, () => mounted && identical(page, _paneAbort));
  }

  Future<void> _updateSettingsAction(
    Future<(UpdateStatus?, bool)> Function(UpdateFlow) request, {
    String key = 'update-settings',
    UpdateFlow? flow,
  }) async {
    if (!mounted || !m.live || m.expired) return;
    final owner = flow ?? _updateFlowForPage();
    final observed = m.update;
    await run(() async {
      try {
        final (value, confirmed) = await request(owner);
        if (!mounted || !owner.current || value == null) return;
        if (identical(m.update, observed)) redraw(() => m.update = value);
        if (!confirmed) notice(strings.changeUnconfirmed, failure: true);
      } on UpdateCredentialFailed {
        throw Problem(strings.saveCredentialFailed);
      } on UpdateCredentialConflict {
        throw Problem(strings.changeUnconfirmed);
      }
    }, key: key);
  }

  Future<void> _editManagerCredential(
    UpdateCredential credential,
    bool hasSaved,
  ) async {
    final flow = _updateFlowForPage();
    if (!flow.current) return;
    final secret = await editUpdateCredential(
      context,
      credential,
      hasSaved: hasSaved,
    );
    if (secret == null || !flow.current) return;
    await _updateSettingsAction((owner) async {
      final result = await owner.save(credential, secret, wasSaved: hasSaved);
      return (result?.status, result?.confirmed ?? false);
    }, flow: flow);
  }

  Future<void> _reviewManagerUpdate(UpdateStatus displayed) async {
    final flow = _updateFlowForPage();
    await run(() async {
      try {
        final review = await flow.review(displayed: displayed);
        if (review == null || !review.current) return;
        final active = review.instances;
        if (active.isNotEmpty) {
          final names = active
              .map((item) => '#${item.index} ${item.name}')
              .join('\n');
          if (!await confirm(
            strings.shutdownUpdateTitle,
            strings.shutdownUpdateWarning(names),
            ok: strings.shutdownAndUpdate,
          )) {
            return;
          }
        }
        if (!review.current) return;
        final reply = await review.confirm();
        if (reply == null || !review.current) return;
        _toolReceipt(reply);
      } on UpdateInstallUnavailable catch (failure) {
        throw Problem(val(failure.reason, strings.updateUnsupported));
      } on UpdateReviewExpired {
        throw Problem(strings.updateReviewExpired);
      }
    }, key: 'update-review');
  }
}
