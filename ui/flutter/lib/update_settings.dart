part of 'main.dart';

extension UpdateSettings on ShellState {
  Widget _updateSection(Json cached) {
    final status = m.update ?? readUpdateStatus(cached);
    final job = activeUpdate(m.jobs);
    return UpdateSettingsPanel(
      status: status,
      fallbackVersion: val(m.info['version']),
      job: job,
      onCancel: job != null && job.cancelable
          ? () => cancelUpdateDownload(job)
          : null,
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
      onReleaseChannel: (channel) => _updateSettingsAction((flow) async {
        final reply = await flow.selectReleaseChannel(channel);
        return (reply?.status, reply?.confirmed ?? false);
      }),
      onNetworkSetting: _editUpdateNetworkSetting,
      onCredential: _editManagerCredential,
      onInstall: _reviewManagerUpdate,
      onHomepage: m.root['homepage_supported'] == true
          ? () => mutate('/open', body: {'what': 'homepage'})
          : null,
    );
  }

  Future<void> cancelUpdateDownload(JobSnapshot job) async {
    final session = m.sessionKey;
    if (!await confirm(strings.cancelTaskTitle(job.id), strings.cancelTaskHint) ||
        !mounted || m.sessionKey != session) {
      return;
    }
    final current = activeUpdate(m.jobs);
    if (current == null || current.id != job.id || !current.cancelable) return;
    await mutate(
      '/jobs/${Uri.encodeComponent(job.id)}/cancel',
      source: JobSource.cancellation,
      busyKey: 'cancel-update-${job.id}',
    );
  }

  Widget _flutterUiUpdateSection() {
    final release = _flutterUiLatest;
    final hasUpdate =
        release != null &&
        FlutterUiUpdater.compareVersions(
              release.version,
              ModAvdBrand.version,
            ) >
            0;
    final subtitle = _flutterUiCheckError.isNotEmpty
        ? _flutterUiCheckError
        : busy.contains('flutterui-update-check')
        ? strings.checking
        : release == null
        ? strings.flutterUiUpdateHint
        : hasUpdate
        ? strings.flutterUiUpdateAvailable(release.tag)
        : strings.flutterUiUpToDate;
    return line(
      FluentIcons.app_icon_default,
      strings.flutterUiVersion(ModAvdBrand.version),
      subtitle,
      action: Wrap(
        spacing: 8,
        children: [
          if (hasUpdate)
            button(
              strings.openDownloadPage,
              _openFlutterUiReleases,
              primary: true,
            ),
          button(
            strings.checkUpdates,
            busy.contains('flutterui-update-check')
                ? null
                : _checkFlutterUiUpdate,
            busy: busy.contains('flutterui-update-check'),
          ),
        ],
      ),
    );
  }

  Future<void> _checkFlutterUiUpdate() async {
    await run(() async {
      redraw(() => _flutterUiCheckError = '');
      try {
        final latest = await FlutterUiUpdater.checkLatest();
        if (!mounted) return;
        redraw(() => _flutterUiLatest = latest);
      } catch (e) {
        if (!mounted) return;
        redraw(() => _flutterUiCheckError = strings.errorText(e));
      }
    }, key: 'flutterui-update-check');
  }

  Future<void> _openFlutterUiReleases() async {
    try {
      if (await ShellState.frame.invokeMethod<bool>('openFlutterUiReleases') ==
          true) {
        return;
      }
    } catch (_) {
      // Fall back to showing the release URL dialog.
    }
    if (mounted) {
      await inspect(
        strings.flutterUiClient,
        FlutterUiUpdater.releasesPageUrl,
        raw: true,
      );
    }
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

  Future<void> _editUpdateNetworkSetting(String field, String current) async {
    final flow = _updateFlowForPage();
    if (!flow.current) return;
    final isProxy = field == 'proxy';
    final value = await editUpdateTextSetting(
      context,
      title: isProxy ? strings.updateProxy : strings.githubMirror,
      hint: isProxy ? strings.updateProxyHint : strings.githubMirrorHint,
      current: current,
    );
    if (value == null || !flow.current) return;
    await _updateSettingsAction((owner) async {
      final result = await owner.saveNetworkSetting(field, value);
      return (result?.status, result?.confirmed ?? false);
    }, flow: flow);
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

  Future<void> _reviewManagerUpdate() async {
    final flow = _updateFlowForPage();
    await run(() async {
      try {
        final review = await flow.review();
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
