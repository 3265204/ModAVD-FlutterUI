import 'package:fluent_ui/fluent_ui.dart';

import '../../domain/jobs.dart';
import '../../domain/manager_update.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../l10n/locale_policy.dart';
import '../../motion_overlays.dart';
import '../../motion_presence.dart';
import '../../pane_motion.dart';
import '../../presentation/manager_controls.dart';
import '../../presentation/manager_text.dart';

extension on UpdateCredential {
  String label(AppLocalizations strings) => switch (this) {
    UpdateCredential.mirror => strings.mirrorChyanCdk,
    UpdateCredential.github => strings.githubToken,
  };
}

class UpdateSettingsPanel extends StatelessWidget {
  const UpdateSettingsPanel({
    super.key,
    required this.status,
    required this.fallbackVersion,
    required this.job,
    required this.live,
    required this.checking,
    required this.saving,
    required this.reducedMotion,
    required this.disclosureDuration,
    required this.onCheck,
    required this.onSource,
    required this.onCredential,
    required this.onInstall,
    this.onReleaseChannel,
    this.onNetworkSetting,
    this.onHomepage,
    this.onCancel,
  });
  final UpdateStatus status;
  final String fallbackVersion;
  final JobSnapshot? job;
  final bool live, checking, saving, reducedMotion;
  final Duration disclosureDuration;
  final VoidCallback onCheck, onInstall;
  final VoidCallback? onHomepage, onCancel;
  final ValueChanged<UpdateChannel> onSource;
  final ValueChanged<ReleaseChannel>? onReleaseChannel;
  final void Function(String field, String current)? onNetworkSetting;
  final void Function(UpdateCredential, bool) onCredential;

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    final canChange = live && !checking && !saving && job == null;
    final installed = status.installed.isEmpty
        ? fallbackVersion
        : status.installed;
    final progress = job == null
        ? ''
        : job!.cancelingUpdate
        ? strings.clBatchCreateStopping
        : strings.taskSummary(job!);
    final summary = status.error.isNotEmpty
        ? status.error
        : checking
        ? strings.checking
        : job != null
        ? progress.isEmpty
              ? strings.updating
              : progress
        : status.staged && status.canInstall
        ? strings.updateDownloaded
        : status.message.isNotEmpty
        ? status.message
        : status.latest.isEmpty
        ? strings.updateUnchecked
        : strings.checkComplete;
    final percent = job?.percent;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        line(
          FluentIcons.update_restore,
          strings.currentVersion(
            installed,
            status.latest.isEmpty ? '' : strings.latestVersion(status.latest),
          ),
          summary,
          action: job?.cancelable == true && onCancel != null
              ? button(strings.cancel, live ? onCancel : null)
              : status.hasCandidate && status.installOffered
              ? button(
                  status.staged
                      ? strings.installDownloaded
                      : strings.downloadInstall,
                  canChange && status.canInstall ? onInstall : null,
                  primary: true,
                )
              : button(
                  strings.checkUpdates,
                  canChange ? onCheck : null,
                  busy: checking,
                ),
        ),
        line(
          FluentIcons.cloud_download,
          strings.updateSource,
          status.channel == null ? strings.unknown : '',
          action: choice(
            {
              UpdateChannel.github.wire: 'GitHub',
              UpdateChannel.mirror.wire: strings.mirrorChyan,
            },
            status.channel?.wire ?? '',
            (value) {
              final channel = UpdateChannel.read(value);
              if (channel != null && channel != status.channel) {
                onSource(channel);
              }
            },
            width: 136,
            enabled: canChange,
          ),
        ),
        if (status.releaseChannel != null && onReleaseChannel != null)
          line(
            FluentIcons.branch_fork2,
            strings.updateReleaseChannel,
            strings.updateReleaseChannelHint,
            action: choice(
              {
                ReleaseChannel.stable.wire: strings.releaseChannelStable,
                ReleaseChannel.beta.wire: strings.releaseChannelBeta,
              },
              status.releaseChannel!.wire,
              (value) {
                final channel = ReleaseChannel.read(value);
                if (channel != null && channel != status.releaseChannel) {
                  onReleaseChannel!(channel);
                }
              },
              width: 136,
              enabled: canChange,
            ),
          ),
        MotionPresence(
          child: job == null
              ? null
              : Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: ManagerProgressBar(
                    value: percent,
                    reducedMotion: reducedMotion,
                  ),
                ),
        ),
        ManagerExpander(
          animationDuration: disclosureDuration,
          animationCurve: MotionSpec.unfold,
          header: Text(strings.downloadCredential),
          content: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final credential in UpdateCredential.values)
                line(
                  FluentIcons.lock,
                  credential.label(strings),
                  switch (status.saved(credential)) {
                    true => strings.saved,
                    false => strings.notSet,
                    null => strings.notRead,
                  },
                  action: button(
                    strings.configureMenu,
                    canChange && status.saved(credential) != null
                        ? () => onCredential(
                            credential,
                            status.saved(credential)!,
                          )
                        : null,
                  ),
                ),
              if (onNetworkSetting != null) ...[
                line(
                  FluentIcons.globe,
                  strings.updateProxy,
                  status.proxy.isEmpty ? strings.automatic : status.proxy,
                  action: button(
                    strings.configureMenu,
                    canChange
                        ? () => onNetworkSetting!('proxy', status.proxy)
                        : null,
                  ),
                ),
                line(
                  FluentIcons.cloud,
                  strings.githubMirror,
                  status.githubMirror.isEmpty
                      ? strings.automatic
                      : status.githubMirror,
                  action: button(
                    strings.configureMenu,
                    canChange
                        ? () => onNetworkSetting!(
                            'github_mirror',
                            status.githubMirror,
                          )
                        : null,
                  ),
                ),
              ],
            ],
          ),
        ),
        if (status.hasCandidate && !status.installOffered)
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 8, 4, 0),
            child: muted(
              status.unsupported.isEmpty
                  ? strings.checkOnlyBuild
                  : status.unsupported,
            ),
          ),
        if (onHomepage != null)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: HyperlinkButton(
              onPressed: live ? onHomepage : null,
              child: Text(strings.projectHome),
            ),
          ),
      ],
    );
  }
}

Future<String?> editUpdateTextSetting(
  BuildContext context, {
  required String title,
  required String hint,
  required String current,
}) {
  final strings = context.strings;
  final input = TextEditingController(text: current);
  return showManagerDialog<String>(
    onClosed: input.dispose,
    context: context,
    builder: (dialog) => ManagerDialog(
      title: Text(title),
      constraints: const BoxConstraints(maxWidth: 460),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(hint),
          gap12,
          FocusAccentFrame(
            child: TextBox(
              controller: input,
              placeholder: strings.automatic,
              autocorrect: false,
              enableSuggestions: false,
              highlightColor: Colors.transparent,
            ),
          ),
          if (current.isNotEmpty) ...[
            gap8,
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: HyperlinkButton(
                onPressed: () => Navigator.pop(dialog, ''),
                child: Text(strings.restoreAutomatic),
              ),
            ),
          ],
        ],
      ),
      actions: [
        Button(
          onPressed: () => Navigator.pop(dialog),
          child: Text(strings.cancel),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(dialog, input.text.trim()),
          child: Text(strings.save),
        ),
      ],
    ),
  );
}

Future<String?> editUpdateCredential(
  BuildContext context,
  UpdateCredential credential, {
  required bool hasSaved,
}) {
  final strings = context.strings;
  final input = TextEditingController();
  return showManagerDialog<String>(
    onClosed: () {
      input.clear();
      input.dispose();
    },
    context: context,
    builder: (dialog) => StatefulBuilder(
      builder: (context, refreshForm) => ManagerDialog(
        title: Text(credential.label(strings)),
        constraints: const BoxConstraints(maxWidth: 460),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              hasSaved
                  ? strings.replaceCredentialHint
                  : strings.enterCredentialHint,
            ),
            gap12,
            FocusAccentFrame(
              child: TextBox(
                controller: input,
                placeholder: credential.label(strings),
                obscureText: true,
                autocorrect: false,
                enableSuggestions: false,
                enableIMEPersonalizedLearning: false,
                highlightColor: Colors.transparent,
                onChanged: (_) => refreshForm(() {}),
              ),
            ),
            if (hasSaved) ...[
              gap8,
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: HyperlinkButton(
                  onPressed: () => Navigator.pop(dialog, ''),
                  child: Text(strings.clearCredential),
                ),
              ),
            ],
          ],
        ),
        actions: [
          Button(
            onPressed: () => Navigator.pop(dialog),
            child: Text(strings.cancel),
          ),
          FilledButton(
            onPressed: input.text.trim().isEmpty
                ? null
                : () => Navigator.pop(dialog, input.text.trim()),
            child: Text(strings.save),
          ),
        ],
      ),
    ),
  );
}
