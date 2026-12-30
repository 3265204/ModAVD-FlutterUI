import 'dart:async';
import 'dart:io' show Platform;

import '../backend.dart';
import '../domain/instance_state.dart';
import '../domain/proxy_state.dart';
import '../domain/jobs.dart';
import '../l10n/generated/app_localizations.dart';

/// Pure presentation of typed session/instance state. Unknown server fields,
/// user data and remote diagnostics are not translation keys.
extension ManagerText on AppLocalizations {
  String get managerExecutable => Platform.isWindows
      ? 'ModAVD.exe'
      : Platform.isMacOS
      ? 'ModAVD'
      : 'modavd-gui';

  String get installExamplePath => Platform.isWindows
      ? r'D:\ModAVD'
      : Platform.isMacOS
      ? '/Volumes/Data/ModAVD'
      : '/opt/ModAVD';

  String get packageEntryOnlyText => packageEntryOnly(managerExecutable);

  String get sessionInvalidText => sessionInvalid(managerExecutable);

  String get incompleteInstallText => incompleteInstall(managerExecutable);

  String get serviceMissingText => serviceMissing(managerExecutable);

  String get bootstrapMissingText => bootstrapMissing(managerExecutable);

  String launchServiceWarningText(String directory) =>
      launchServiceWarning(managerExecutable, directory);

  String get startupHintText => startupHint(managerExecutable);

  String get selectInstallHintText => selectInstallHint(managerExecutable);

  String get installExampleText => installExample(installExamplePath);

  String errorText(Object e) {
    if (e is TimeoutException) return operationTimeout;
    if (e is! Problem) return safe(e);
    return switch (e.fault) {
      null => e.message,
      ManagerFault.captureUnavailable => captureUnavailable,
      ManagerFault.captureNotVerified => captureNotVerified,
      ManagerFault.adbOwnerMissing => adbOwnerMissing,
      ManagerFault.captureOwnerChanged => captureOwnerChanged,
      ManagerFault.captureInstanceChanged => captureInstanceChanged,
      ManagerFault.captureTimeout => captureTimeout,
      ManagerFault.adbStatusInvalid => adbStatusInvalid,
      ManagerFault.adbInstanceAmbiguous => adbInstanceAmbiguous,
      ManagerFault.adbTransportAmbiguous => adbTransportAmbiguous,
      ManagerFault.adbImageInvalid => adbImageInvalid,
      ManagerFault.adbIncomplete => adbIncomplete,
      ManagerFault.adbCaptureRejected => adbCaptureRejected,
      ManagerFault.adbImageTooLarge => adbImageTooLarge,
      ManagerFault.sessionRootMismatch => sessionRootMismatch,
      ManagerFault.sessionInvalid => sessionInvalidText,
      ManagerFault.packageEntryOnly => packageEntryOnlyText,
      ManagerFault.windowsRequired => windowsRequired,
      ManagerFault.selectLocalDrive => selectLocalDrive,
      ManagerFault.incompleteInstall => incompleteInstallText,
      ManagerFault.appDataNotFound => appDataNotFound,
      ManagerFault.sessionFileInvalid => sessionFileInvalid,
      ManagerFault.serviceMissing => serviceMissingText,
      ManagerFault.serviceStartTimeout => serviceStartTimeout,
      ManagerFault.routeUnsupported => routeUnsupported,
      ManagerFault.responseTooLarge => responseTooLarge,
      ManagerFault.managerChanged => managerChanged,
      ManagerFault.sessionExpired => sessionExpired,
      ManagerFault.targetUnavailable => targetUnavailable,
      ManagerFault.managerRequestFailed => managerRequestFailed(e.status),
      ManagerFault.invalidJsonResponse => invalidJsonResponse,
      ManagerFault.frameUnchanged => frameUnchanged,
      ManagerFault.invalidInstanceId => invalidInstanceId,
      ManagerFault.invalidApkFile => chooseSingleApk,
      ManagerFault.instanceTargetChanged => instanceChanged,
      ManagerFault.invalidSnapshot => invalidSnapshot,
      ManagerFault.oversizedSnapshot => oversizedSnapshot,
      ManagerFault.unsupportedSnapshot => unsupportedSnapshot,
      ManagerFault.protocolMismatch => protocolMismatch,
      ManagerFault.streamUnavailable => streamUnavailable,
      ManagerFault.bootstrapMissing => bootstrapMissingText,
      ManagerFault.connectFirst => connectFirst,
      ManagerFault.reconnectToChange => reconnectToChange,
      ManagerFault.invalidInstanceList => invalidInstanceList,
      ManagerFault.reconnectAfter => reconnectAfter(e.retrySeconds!),
    };
  }

  String powerLabel(PowerPhase phase) => switch (phase) {
    PowerPhase.offline => offline,
    PowerPhase.starting => starting,
    PowerPhase.online => online,
    PowerPhase.stopping => stopping,
    PowerPhase.failed => startFailed,
    PowerPhase.createFailed => initializationFailed,
    PowerPhase.createCanceled => initializationCanceled,
    PowerPhase.creating => creating,
    PowerPhase.unknown => unknownState,
  };

  String? stageLabel(InstanceStage stage) => switch (stage) {
    InstanceStage.queued => jobQueued,
    InstanceStage.create => preparingAndroid,
    InstanceStage.launch => stageLaunch,
    InstanceStage.boot => startingAndroid,
    InstanceStage.tune => stageTune,
    InstanceStage.ime => stageIme,
    InstanceStage.firstBoot => initializingEmulator,
    InstanceStage.vulkanFix => stageGraphics,
    InstanceStage.setup => stageSetup,
    InstanceStage.createStop => stageShutdown,
    InstanceStage.stop => stoppingAndroid,
    InstanceStage.done => completed,
    InstanceStage.unknown => null,
  };

  String activityLabel(InstanceActivity activity) {
    final label = stageLabel(activity.stage);
    if (label != null) return label;
    if (activity.message.isNotEmpty) return activity.message;
    return switch (activity.phase) {
      PowerPhase.createCanceled => initializationCanceledHint,
      PowerPhase.starting => waitingForAndroid,
      PowerPhase.stopping => stoppingAndroid,
      PowerPhase.creating => preparingAndroid,
      _ => tryAgain,
    };
  }

  String instanceLabel(Json row) => val(
    row['title'],
    val(row['name'], fallbackInstanceName(val(row['index']))),
  );
  String proxyStatus(ProxyStatus state) => switch (state) {
    ProxyStatus.configured => proxyConfigured,
    ProxyStatus.disabled => proxyDisabled,
    ProxyStatus.failed => proxyFailure,
    ProxyStatus.verified => proxyApplied,
    ProxyStatus.nextBoot => proxyNextBoot,
    ProxyStatus.booting => proxyBooting,
    ProxyStatus.warning => proxyWarningStatus,
    ProxyStatus.noApps => proxyNoApps,
  };

  String feedbackMessage(JobFeedback outcome, String task) => switch (outcome) {
    JobFeedback.queued => taskQueued(task),
    JobFeedback.running => jobAccepted,
    JobFeedback.completed => '$task · $completed',
    JobFeedback.failed => '$task · $failed',
    JobFeedback.canceled => '$task · $canceled',
    JobFeedback.cancelRequested => jobCancelRequested,
    JobFeedback.interrupted => jobStoppedDuringStart,
    JobFeedback.launchFailed => appLaunchFailed,
    JobFeedback.unknown => taskNotAcknowledged,
  };

  String taskName(String kind) => switch (kind) {
    'start' => start,
    'stop' => shutDown,
    'install' => installApk,
    'create' => createInstance,
    'components' => downloadComponents,
    'framegen-fetch' => downloadComponents,
    'ksu-import' => prepareKernelSu,
    'playstore-import' => importPlay,
    'collect-info' => exportDiagnostics,
    'disk-compact' => compactStorage,
    'clone' => cloneInstance,
    'playstore-install' => installPlay,
    'playstore-uninstall' => removePlay,
    'bridge-restore' => restoreBridge,
    'import-game' => importGame,
    'update' => managerUpdate,
    _ => backgroundTask,
  };

  String taskSummary(JobSnapshot job) {
    if (job.state == JobState.failed) {
      final reason = fault(obj(job.raw['error']));
      return reason.isEmpty ? failed : reason;
    }
    if (job.state == JobState.canceled && job.kind == 'start') {
      return job.stoppedDuringStart ? jobStoppedDuringStart : waitingCanceled;
    }
    if (job.launchFailed) {
      return safe(
        val(obj(obj(job.raw['result'])['app'])['message'], appLaunchFailed),
      );
    }
    if (job.state == JobState.queued) return jobQueued;
    if (job.active && const {'start', 'create', 'stop'}.contains(job.kind)) {
      final stage = stageLabel(InstanceStage.parse(job.progress['step']));
      if (stage != null) return stage;
    }
    return safe(val(job.progress['message'], jobStatus(job.raw)));
  }

  String jobStatus(Json i) => JobSnapshot(i).state == JobState.queued
      ? jobQueued
      : switch (val(i['busy'], val(i['state'] ?? i['status']))) {
          'online' => online,
          'offline' => offline,
          'creating' => creatingStatus,
          'create_failed' => initializationFailed,
          'starting' => startingStatus,
          'stopping' => stoppingStatus,
          'bridging' => installingBridge,
          'running' => runningTask,
          'done' => completed,
          'failed' || 'error' => failed,
          'canceled' => canceled,
          _ => val(i['status'] ?? i['state'], unknown),
        };
  String engineLabel(Json item) => switch (item['engine']) {
    null || 'classic' => classic,
    'next' => 'Next',
    _ => unknown,
  };
  String formatSize(dynamic n) {
    if (n is! num || n < 0) return notRead;
    var count = n.toDouble();
    for (final unit in ['B', 'KB', 'MB', 'GB', 'TB']) {
      if (count < 1024 || unit == 'TB') {
        return '${count.toStringAsFixed(unit == "B" || count >= 100 ? 0 : 1)} $unit';
      }
      count /= 1024;
    }
    return '—';
  }
}
