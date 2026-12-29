// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get captureUnavailable =>
      'Preview does not support manual capture for this instance.';

  @override
  String get captureNotVerified =>
      'Could not verify the instance\'s dedicated ADB connection. No screen was captured.';

  @override
  String get adbOwnerMissing =>
      'No loopback ADB service was found for this installation.';

  @override
  String get captureOwnerChanged =>
      'The manager or ADB service changed. Capture stopped.';

  @override
  String get captureInstanceChanged =>
      'The instance changed while preparing the capture. No screenshot was shown.';

  @override
  String get captureTimeout => 'Manual capture timed out.';

  @override
  String get adbStatusInvalid => 'Unexpected ADB device status response.';

  @override
  String get adbInstanceAmbiguous =>
      'The dedicated ADB service did not report one unique online instance.';

  @override
  String get adbTransportAmbiguous =>
      'This ADB device does not have a unique transport ID.';

  @override
  String get adbImageInvalid => 'ADB did not return a valid PNG image.';

  @override
  String get adbIncomplete => 'The data returned by ADB is incomplete.';

  @override
  String get adbCaptureRejected =>
      'The dedicated ADB service rejected the read-only capture.';

  @override
  String get adbImageTooLarge => 'The ADB screenshot exceeds the read limit.';

  @override
  String get sessionRootMismatch =>
      'The session does not match the selected installation. Reopen the manager and try again.';

  @override
  String packageEntryOnly(String executable) {
    return 'Open $executable in this installation folder. It launches the manager directly, without an advanced connection.';
  }

  @override
  String sessionInvalid(String executable) {
    return 'The bundled session is invalid. Open $executable in the installation folder again.';
  }

  @override
  String get windowsRequired =>
      'Local manager launch is not supported on this platform.';

  @override
  String get selectLocalDrive => 'Select a valid ModAVD installation folder.';

  @override
  String incompleteInstall(String executable) {
    return 'Select a folder containing both $executable and the SDK.';
  }

  @override
  String get appDataNotFound =>
      'Could not find the current user\'s configuration folder.';

  @override
  String get sessionFileInvalid => 'The session file is invalid.';

  @override
  String serviceMissing(String executable) {
    return 'No manager is running from $executable in this folder. Open it first or choose Start and connect.';
  }

  @override
  String get serviceStartTimeout =>
      'Timed out waiting for a connection. Check that ModAVD in the selected folder can start on its own.';

  @override
  String get routeUnsupported => 'Unsupported manager path.';

  @override
  String get responseTooLarge =>
      'This data is too large. Browse the original file in its local folder.';

  @override
  String get managerChanged =>
      'The manager exited or the port owner changed. Reconnect to continue.';

  @override
  String get sessionExpired =>
      'The manager session expired. Disconnect and reconnect.';

  @override
  String get targetUnavailable =>
      'The current backend does not support this action or the target no longer exists.';

  @override
  String managerRequestFailed(int statusCode) {
    return 'Manager request failed (HTTP $statusCode).';
  }

  @override
  String get invalidJsonResponse => 'The manager did not return valid JSON.';

  @override
  String get frameUnchanged => 'No new frame is available.';

  @override
  String get invalidInstanceId => 'Invalid instance number.';

  @override
  String get invalidSnapshot => 'No valid emulator snapshot was received.';

  @override
  String get oversizedSnapshot => 'The emulator snapshot is too large.';

  @override
  String get unsupportedSnapshot => 'Unsupported emulator snapshot format.';

  @override
  String get protocolMismatch =>
      'The ModAVD version or installation folder does not match. Open ModAVD from the correct installation folder. If the problem persists, reinstall ModAVD.';

  @override
  String get streamUnavailable => 'Status cannot update in real time.';

  @override
  String get projectLogo => 'ModAVD project logo';

  @override
  String get close => 'Close';

  @override
  String get emulators => 'Emulators';

  @override
  String get requestInProgress => 'Wait for the previous request to finish.';

  @override
  String get waitForConnection => 'Wait for the local service to reconnect.';

  @override
  String get shortcutConflictSaved =>
      'Settings saved, but the boss key is already in use. Choose a different shortcut.';

  @override
  String get backgroundTask => 'Background task';

  @override
  String taskQueued(String task) {
    return '$task queued';
  }

  @override
  String tasksQueued(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'tasks',
      one: 'task',
    );
    return 'Queued $count $_temp0';
  }

  @override
  String get refreshIncomplete =>
      'Request submitted, but the status could not be refreshed. Do not submit it again.';

  @override
  String get confirm => 'Confirm';

  @override
  String get cancel => 'Cancel';

  @override
  String get unavailable => 'Unable to load';

  @override
  String get retry => 'Retry';

  @override
  String get save => 'Save';

  @override
  String fieldRequired(String fieldName) {
    return 'Enter a value for “$fieldName”.';
  }

  @override
  String fieldInteger(String fieldName) {
    return '“$fieldName” must be a whole number.';
  }

  @override
  String get advanced => 'Advanced settings';

  @override
  String get requirementsUnavailable =>
      'Could not read the required components.';

  @override
  String get nextNotReady => 'The Next emulator program is not ready';

  @override
  String get missingClassicProgram => 'The Classic emulator program is missing';

  @override
  String get nextPackageRequired =>
      'Get the full package that includes Next, or use Classic for now.';

  @override
  String get programNotDownloadable =>
      'Downloading components cannot restore the emulator program.';

  @override
  String get useClassic => 'Use Classic for now';

  @override
  String get getFullPackage => 'Get the full package';

  @override
  String get createEmulator => 'New emulator';

  @override
  String get name => 'Name';

  @override
  String get automaticName => 'Name automatically';

  @override
  String get create => 'Create';

  @override
  String get insufficientSlots => 'There are not enough free instance slots.';

  @override
  String get createNotAcknowledged =>
      'The request was sent, but no tasks were returned. Refresh before trying again.';

  @override
  String partialCreate(int received, int expected) {
    return 'Only $received of $expected creation tasks were returned.';
  }

  @override
  String get all => 'All';

  @override
  String downloadRequired(String components) {
    return 'Download required: $components';
  }

  @override
  String get pendingEmulator => 'Simulator ready to create';

  @override
  String pendingEmulators(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'simulators',
      one: 'simulator',
    );
    return '$count $_temp0 ready to create';
  }

  @override
  String get createAfterDownload => 'Continue creating after the download';

  @override
  String get createDraftRetained =>
      'Download incomplete. Your settings are retained.';

  @override
  String get discardCreation => 'Discard creation';

  @override
  String get waitingForDownload => 'Waiting for download';

  @override
  String get continueCreation => 'Continue creating';

  @override
  String creatingEmulator(String index) {
    return 'Creating emulator #$index';
  }

  @override
  String get missingNextProgram => 'The Next emulator program is missing';

  @override
  String get componentsMissing => 'Components required';

  @override
  String get downloadMissing => 'Download missing components';

  @override
  String get noEngine => 'No emulator engine is available.';

  @override
  String get bulkCreate => 'Create in bulk';

  @override
  String get createCount => 'Number of instances';

  @override
  String get decreaseCreateCount => 'Decrease instance count';

  @override
  String get increaseCreateCount => 'Increase instance count';

  @override
  String batchCapacity(int count, int available) {
    return '$count in this batch · Up to $available free slots based on the list';
  }

  @override
  String get engine => 'Engine';

  @override
  String get classicAndroid14 => 'Classic · Android 14';

  @override
  String get displayAndStorage => 'Display and storage';

  @override
  String get resolution => 'Resolution';

  @override
  String get defaultOption => 'Default';

  @override
  String get orientation => 'Orientation';

  @override
  String get landscape => 'Landscape';

  @override
  String get portrait => 'Portrait';

  @override
  String get density => 'Display density';

  @override
  String get dataDisk => 'Data disk';

  @override
  String get useDefault => 'Use default';

  @override
  String get nextDiskAtCreation =>
      'Next storage size can only be set when creating the emulator.';

  @override
  String get reading => 'Loading…';

  @override
  String createEmulators(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'emulators',
      one: 'emulator',
    );
    return 'Create $count $_temp0';
  }

  @override
  String get instanceNotFound => 'Instance not found';

  @override
  String get instanceRemoved =>
      'The instance was removed or the connection just changed.';

  @override
  String get overview => 'Overview';

  @override
  String get configuration => 'Configuration';

  @override
  String get apps => 'Apps';

  @override
  String get screen => 'Screen';

  @override
  String get system => 'System';

  @override
  String get keyMappings => 'Key mapping';

  @override
  String get logs => 'Logs';

  @override
  String instanceEngine(String index, String engineName) {
    return '#$index    ·    $engineName engine';
  }

  @override
  String get shutDown => 'Shut down';

  @override
  String get start => 'Start';

  @override
  String get emulatorLog => 'Emulator log';

  @override
  String get lastLogLines => 'Shows the last 300 lines.';

  @override
  String get view => 'View';

  @override
  String get androidLog => 'Android log';

  @override
  String get recentLogcat => 'Shows recent Logcat output.';

  @override
  String get liveLogcatHint =>
      'Select View to read the last 2,000 logcat lines from the running instance.';

  @override
  String get androidCrashLog => 'Android crash log';

  @override
  String get androidCrashLogHint =>
      'Select View to read the Android crash buffer and Unity CRASH logs from the running instance.';

  @override
  String get crashLogIsEmpty =>
      'No recent crash reports found. Check again after an app crashes.';

  @override
  String get logsDirectory => 'Log folder';

  @override
  String get openInExplorer => 'Opens in File Explorer.';

  @override
  String get open => 'Open';

  @override
  String get instanceDiagnostics => 'Instance diagnostics';

  @override
  String get diagnosticsCleanupHint =>
      'Checks which files will be removed before turning off diagnostics.';

  @override
  String get disableDiagnostics => 'Turn off diagnostics';

  @override
  String get enableDiagnostics => 'Turn on diagnostics';

  @override
  String get instanceActions => 'Instance actions';

  @override
  String get openInstanceFolder => 'Open emulator folder';

  @override
  String get launchAppMenu => 'Start and open an app…';

  @override
  String get cloneMenu => 'Clone…';

  @override
  String get compactDisk => 'Compact disk';

  @override
  String compactDiskTitle(String instanceName) {
    return 'Compact the data disk for “$instanceName”?';
  }

  @override
  String get compactDiskWarning =>
      'Compacts powered-off instances only. Do not start the emulator or shut down the computer during compaction. Compaction is skipped if the expected savings are too small.';

  @override
  String get restoreBridge => 'Restore translation bridge';

  @override
  String get restoreBridgeTitle =>
      'Restore the translation bridge from backup?';

  @override
  String get restoreBridgeWarning =>
      'This replaces the translation bridge in this instance. Back it up first.';

  @override
  String get forceShutdownMenu => 'Force stop…';

  @override
  String get forceShutdownTitle => 'Force stop the instance?';

  @override
  String get forceShutdownWarning =>
      'This skips normal shutdown and may corrupt data.';

  @override
  String get cancelCreationMenu => 'Cancel initialization';

  @override
  String get cancelCreationTitle => 'Cancel initialization?';

  @override
  String get cancelCreationWarning => 'Initialization will be interrupted.';

  @override
  String get removeInstance => 'Remove instance';

  @override
  String deleteInstanceMenu(String instanceName) {
    return 'Delete “$instanceName”…';
  }

  @override
  String get backupBeforeDelete =>
      'This removes apps, accounts, and local data. Shut down the instance and back up first.';

  @override
  String get deleteMenu => 'Delete…';

  @override
  String get loadConfiguration => 'Load settings';

  @override
  String configuredCapacity(String capacity) {
    return 'Configured capacity: $capacity GB';
  }

  @override
  String storageUsed(String size) {
    return 'PC storage used: $size';
  }

  @override
  String androidFreeSpace(String size) {
    return 'Android free space at last check: $size';
  }

  @override
  String get processor => 'Processor';

  @override
  String coreCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'cores',
      one: 'core',
    );
    return '$count $_temp0';
  }

  @override
  String get memory => 'Memory';

  @override
  String get displaySettings => 'Display settings';

  @override
  String get playStore => 'Google Play Store';

  @override
  String get bridge => 'Device bridge';

  @override
  String get installedComponents => 'Installed components';

  @override
  String get adbConnection => 'ADB connection';

  @override
  String get noConnectionAddress =>
      'This emulator has not reported a connection address.';

  @override
  String get startToCopy =>
      'Start the emulator to copy its connection address.';

  @override
  String get copyAddress => 'Copy connection address';

  @override
  String get addressCopied => 'Connection address copied';

  @override
  String permanentDeleteTitle(String id, String instanceName) {
    return 'Permanently delete $id $instanceName?';
  }

  @override
  String get permanentDeleteWarning =>
      'Apps, game progress, and saved data in this instance cannot be recovered.';

  @override
  String get deletePermanently => 'Permanently delete';

  @override
  String get instanceChanged =>
      'The instance state changed. Refresh and check again.';

  @override
  String instanceDeleted(String id) {
    return 'Deleted $id.';
  }

  @override
  String cloneInstanceTitle(String instanceName) {
    return 'Clone “$instanceName”…';
  }

  @override
  String get newName => 'New name';

  @override
  String get autoNameHint => 'Generate a name automatically';

  @override
  String get cloneWarning =>
      'Copies apps, accounts, and data from the original instance. Make sure there is enough disk space.';

  @override
  String get clone => 'Clone';

  @override
  String get launchApp => 'Launch an Android app';

  @override
  String get packageActivity => 'Package name / Activity';

  @override
  String get logLevel => 'Severity';

  @override
  String get logVerbose => 'Verbose';

  @override
  String get logDebug => 'Debug';

  @override
  String get logInformation => 'Info';

  @override
  String get logWarning => 'Warning';

  @override
  String get logError => 'Error';

  @override
  String get logFatal => 'Fatal';

  @override
  String get logIsEmpty => 'The log is empty.';

  @override
  String get logNoMatchingLines => 'No lines match this severity.';

  @override
  String get copyFullLog => 'Copy full log';

  @override
  String logTitle(String kind) {
    return 'Log · $kind';
  }

  @override
  String get diagnosticsPrivacy =>
      'Collects debugging information. Logs may contain private information.';

  @override
  String get diagnosticsPoolNotice =>
      'Older logs from other instances in this installation may also be removed to stay within the shared 1 GB limit.';

  @override
  String diagnosticsCleaned(int count, String size) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'files',
      one: 'file',
    );
    return 'Diagnostics off. Removed $count $_temp0 ($size).';
  }

  @override
  String get diagnosticsEnabled => 'Instance diagnostics are on.';

  @override
  String get diagnosticsOffUncounted =>
      'Diagnostics are off. The service did not report how many files were removed.';

  @override
  String diagnosticsCleanup(int count, String size) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'diagnostic files',
      one: 'diagnostic file',
    );
    return 'About $count $_temp0 ($size total) will be removed. Turn off diagnostics?';
  }

  @override
  String get disableDiagnosticsTitle => 'Turn off instance diagnostics?';

  @override
  String get enableDiagnosticsTitle => 'Turn on instance diagnostics?';

  @override
  String get installApk => 'Install APK';

  @override
  String get chooseApkHint => 'Select an Android installer from this computer.';

  @override
  String get startToInstall => 'Start the simulator to install an APK';

  @override
  String get chooseFile => 'Select file…';

  @override
  String get importGameFromEmulator => 'Import a game from another emulator';

  @override
  String get gameSourceHint =>
      'Browse supported instances from MuMu, LDPlayer, and other emulators.';

  @override
  String get chooseSource => 'Choose a source…';

  @override
  String get appProxy => 'App proxy';

  @override
  String get proxyEnabled => 'Proxy on';

  @override
  String get proxyDisabled => 'Proxy off';

  @override
  String selectedApps(int count, String error) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'apps',
      one: 'app',
    );
    return 'Selected $count $_temp0. $error';
  }

  @override
  String get configureMenu => 'Configure…';

  @override
  String get readSystemProxy => 'Read system proxy';

  @override
  String get systemProxySuggestion => 'System proxy recommendation';

  @override
  String get testAddress => 'Test address…';

  @override
  String get proxyDetails => 'Proxy details';

  @override
  String get installedApps => 'Installed apps';

  @override
  String get appList => 'App list';

  @override
  String get readAppsHint =>
      'Reads package names, app names, and UIDs only on request.';

  @override
  String get startAndroidFirst => 'Start Android first.';

  @override
  String installedAppCount(int count) {
    return 'Installed apps ($count)';
  }

  @override
  String get unnamed => 'Unnamed';

  @override
  String get enable => 'Enable';

  @override
  String get proxyServer => 'Proxy server';

  @override
  String get proxyServerHint => 'auto or host:port';

  @override
  String get packageList => 'One app package name per line';

  @override
  String get proxyWarning =>
      'Applies immediately to running instances. Use only trusted proxies without usernames or passwords.';

  @override
  String get noProxyCredentials =>
      'Enter a server address without credentials.';

  @override
  String get testProxy => 'Test proxy';

  @override
  String get managedProxyAddress => 'Proxy address to test';

  @override
  String get proxyTestHint =>
      'The backend will connect to this address to test connectivity and DNS.';

  @override
  String get testAction => 'Test';

  @override
  String get proxyHostAddress => 'Address on this computer';

  @override
  String get proxyProtocol => 'Detected protocol';

  @override
  String get proxyProbeScope =>
      'Tested from this computer. This does not confirm that Android apps are using the proxy.';

  @override
  String get proxyTest => 'Proxy test result';

  @override
  String get viewScreen => 'View screen';

  @override
  String get screenControlHint =>
      'Click the screen to interact with the emulator.';

  @override
  String get saveScreenshot => 'Save screenshot…';

  @override
  String get screenshotSaved => 'Screenshot saved.';

  @override
  String get applying => 'Applying…';

  @override
  String get bridgeRequired => 'Install the translation bridge first';

  @override
  String get experimentalGles => 'Report GLES 3.2 (experimental)';

  @override
  String get changeUnconfirmed => 'The change could not be confirmed.';

  @override
  String get applyFailed => 'Could not apply';

  @override
  String get restartToApply => 'Restart the emulator to apply this change?';

  @override
  String get restartWarning =>
      'The emulator will restart once. Save your game progress first.';

  @override
  String get restartAndApply => 'Restart and apply';

  @override
  String get componentsWarning =>
      'System features may require an Android restart. Back up before making changes.';

  @override
  String get incompleteInstallStatus => 'Installation incomplete';

  @override
  String get installed => 'Installed';

  @override
  String get notInstalled => 'Not installed';

  @override
  String get removeMenu => 'Remove…';

  @override
  String get installMenu => 'Install…';

  @override
  String get remove => 'Remove';

  @override
  String get install => 'Install';

  @override
  String get playRemovalWarning =>
      'Removes the Store and its updates. On Next, this also removes services from the overlay.';

  @override
  String get playInstallWarning =>
      'Uses Google components from the installation folder. The instance may restart.';

  @override
  String get viewGsfId => 'View GSF ID for registration';

  @override
  String get gsfPrivacy => 'GSF ID · Do not post publicly';

  @override
  String get graphicsCompatibility => 'Graphics compatibility';

  @override
  String get graphicsHint =>
      'Overrides the reported version; it does not add hardware capabilities.';

  @override
  String get rootWarning =>
      'Not installed. Enabling it changes Android\'s permission boundaries.';

  @override
  String get uninstallMenu => 'Uninstall…';

  @override
  String get removeKernelSuTitle => 'Uninstall KernelSU?';

  @override
  String get installKernelSuTitle => 'Install KernelSU?';

  @override
  String get kernelSuRemovalHint =>
      'This uninstalls KernelSU and keeps module data.';

  @override
  String get kernelSuInstallWarning =>
      'Use only trusted components on your own test instances. This changes the boot image and may affect app compatibility.';

  @override
  String get moduleList => 'Modules';

  @override
  String get installModuleMenu => 'Install module…';

  @override
  String get installTrustedModule => 'Install a trusted module (root)';

  @override
  String get removeModuleMenu => 'Remove module…';

  @override
  String get noSystemComponents =>
      'The current backend does not expose a supported system capability.';

  @override
  String get removeModule => 'Remove module';

  @override
  String get moduleId => 'Module ID';

  @override
  String get continueAction => 'Continue';

  @override
  String get removeModuleTitle => 'Remove this module?';

  @override
  String moduleIdValue(String id) {
    return 'Module ID: $id';
  }

  @override
  String get discardChangesTitle => 'Discard changes?';

  @override
  String get discardChangesWarning => 'Unsaved changes will be lost.';

  @override
  String get discard => 'Discard';

  @override
  String get onLabel => 'On';

  @override
  String get online => 'Running';

  @override
  String get offline => 'Powered off';

  @override
  String get newEmulator => 'New';

  @override
  String get manage => 'Manage';

  @override
  String get hideInspector => 'Hide details pane';

  @override
  String get showInspector => 'Show details pane';

  @override
  String get arrangeWindows => 'Arrange emulator windows';

  @override
  String get windowsArranged => 'Arranged available emulator windows';

  @override
  String get openInstallFolder => 'Open installation folder';

  @override
  String get refresh => 'Refresh';

  @override
  String get selectEmulator => 'Select a simulator first';

  @override
  String installOn(String instanceName) {
    return 'Install on “$instanceName”';
  }

  @override
  String get emptyInstances => 'No emulators yet';

  @override
  String get noMatches => 'No matching instances';

  @override
  String get creating => 'Creating';

  @override
  String get clearFilters => 'Clear filters';

  @override
  String get instanceId => 'ID';

  @override
  String get state => 'Status';

  @override
  String get vCpu => 'vCPU';

  @override
  String get frameRate => 'Frame rate';

  @override
  String instanceAccessibility(String id, String instanceName) {
    return 'Instance $id $instanceName';
  }

  @override
  String get manageInstance => 'Manage instance';

  @override
  String emulatorNumber(String id) {
    return 'Emulator  #$id';
  }

  @override
  String reinitializeTitle(String instanceName) {
    return 'Reinitialize “$instanceName”?';
  }

  @override
  String get reinitializeHint =>
      'Setup will resume for the failed instance. It will shut down when setup finishes.';

  @override
  String shutdownTitle(String instanceName) {
    return 'Shut down “$instanceName”?';
  }

  @override
  String get unsavedAppData => 'Unsaved app data may be lost.';

  @override
  String instanceSettingsTitle(String instanceName) {
    return 'Settings · $instanceName';
  }

  @override
  String get instanceName => 'Instance name';

  @override
  String get automatic => 'Automatic';

  @override
  String get diskGb => 'Data disk (GB)';

  @override
  String get leaveUnchanged => 'Leave blank to keep the current value';

  @override
  String get autoGrow => 'Enable auto-expansion';

  @override
  String get audio => 'Audio';

  @override
  String get windowOnly => 'Windowed mode only';

  @override
  String get alwaysOn => 'Always on';

  @override
  String get keepAlive => 'Keep background apps alive';

  @override
  String get bossKey => 'Boss key';

  @override
  String get androidLanguage => 'Android language';

  @override
  String get androidLanguageHint => 'Default, e.g. zh-CN';

  @override
  String get androidTimezone => 'Android time zone';

  @override
  String get androidTimezoneHint => 'Default, e.g. Asia/Shanghai';

  @override
  String get reconnectToChange => 'Reconnect to change settings.';

  @override
  String get instanceSaved => 'Instance settings saved';

  @override
  String get incompatibleDiskOptions =>
      'You cannot resize the disk and enable auto-expansion at the same time.';

  @override
  String get initializingEmulator => 'Initializing the simulator';

  @override
  String get startingAndroid => 'Starting Android';

  @override
  String get captureRetry => 'Could not get a frame. Retrying shortly.';

  @override
  String get loadingScreen => 'Loading preview';

  @override
  String get screenAfterBoot => 'The screen will appear after startup';

  @override
  String get back => 'Back';

  @override
  String get home => 'Home';

  @override
  String get recentApps => 'Recent apps';

  @override
  String targetFps(int fps) {
    return 'Target: $fps fps';
  }

  @override
  String bootstrapMissing(String executable) {
    return 'No local manager session was received. Close this window and open $executable in the same installation.';
  }

  @override
  String get engineComponents => 'Engine components';

  @override
  String get componentEmulator => 'Emulator';

  @override
  String get componentNextEmulator => 'Next emulator';

  @override
  String get componentNextWindow => 'Next instance window (Fishtank)';

  @override
  String get componentAndroidImage => 'Android system image';

  @override
  String get componentPlatformTools => 'Platform tools';

  @override
  String get storageSpace => 'Storage';

  @override
  String get taskCenter => 'Tasks';

  @override
  String get diagnosticsAndLogs => 'Diagnostics & logs';

  @override
  String get appSettings => 'App settings';

  @override
  String get officialPackages => 'Official packages';

  @override
  String get launchServiceTitle => 'Start the local manager?';

  @override
  String launchServiceWarning(String executable, String directory) {
    return 'This runs $executable (--no-window) from the selected folder. Only choose a trusted installation. Closing this window will not stop the original manager or running instances.\n\n$directory';
  }

  @override
  String get launchAndConnect => 'Start and connect';

  @override
  String get openingModAvd => 'Opening ModAVD';

  @override
  String get launchModAvd => 'Start ModAVD';

  @override
  String get loadingInstances =>
      'Reading emulator instances from this installation…';

  @override
  String startupHint(String executable) {
    return 'For normal use, open $executable in the full installation folder. Use Advanced connection only to troubleshoot a separately running manager.';
  }

  @override
  String get advancedConnection => 'Advanced connection';

  @override
  String selectInstallHint(String executable) {
    return 'For diagnostics only. Select an installation that provides a local session file. For a bundled Flutter installation, open $executable instead.';
  }

  @override
  String get installDirectory => 'Installation folder';

  @override
  String installExample(String example) {
    return 'For example, $example';
  }

  @override
  String get chooseInstallation => 'Select installation folder';

  @override
  String get browse => 'Browse…';

  @override
  String get connectExisting => 'Connect to running service';

  @override
  String get localSessionHint =>
      'Connects only to a local protocol 2 service. Session credentials are not saved after disconnecting.';

  @override
  String get collapseSidebar => 'Collapse sidebar';

  @override
  String get expandSidebar => 'Expand sidebar';

  @override
  String get searchEmulator => 'Search emulators';

  @override
  String get minimize => 'Minimize';

  @override
  String get restore => 'Restore';

  @override
  String get maximize => 'Maximize';

  @override
  String get clearText => 'Clear';

  @override
  String get errorDetails => 'View error details';

  @override
  String get requestIncomplete => 'Request failed';

  @override
  String get dismissNotice => 'Dismiss notification';

  @override
  String get disconnect => 'Disconnect';

  @override
  String get notRunning => 'Not running';

  @override
  String get noGameSource => 'No readable sources found.';

  @override
  String get importFromEmulator => 'Import from an emulator';

  @override
  String get source => 'Source';

  @override
  String get browseSourceWarning =>
      'The next step may start the selected source instance and read its app list. Import only your own apps and resources.';

  @override
  String get readApps => 'Read apps';

  @override
  String get noImportableApps =>
      'The source instance has no third-party apps to import.';

  @override
  String get selectApps => 'Choose an app';

  @override
  String get importAction => 'Import';

  @override
  String get skip => 'Skip';

  @override
  String get overwriteApps => 'Overwrite matching apps and resources';

  @override
  String get allowReplace => 'Replace on conflict';

  @override
  String get keepExisting => 'Keep existing data';

  @override
  String get localImportHint =>
      'Migrates Android/data and OBB resources. You may need to sign in again.';

  @override
  String get externalImportHint =>
      'Imports the installer and OBB by default. Enable this to include more resources.';

  @override
  String get estimateSize => 'Estimate size';

  @override
  String get selectAtLeastOne => 'Choose an app first.';

  @override
  String publicData(String packageName) {
    return '$packageName · Public data';
  }

  @override
  String get include => 'Include';

  @override
  String get wholeDirectoryHint =>
      'Selecting an entire folder also includes its contents.';

  @override
  String gameImportTitle(int index, String instanceName) {
    return 'Import into #$index $instanceName?';
  }

  @override
  String gameImportEstimate(
    String size,
    String seconds,
    String overwrite,
    String packages,
  ) {
    return 'Estimated $size, about $seconds seconds. $overwrite\n\n$packages';
  }

  @override
  String get importWillOverwrite =>
      'Apps and resources with matching names will be overwritten.';

  @override
  String get importKeepExisting => 'Existing apps will not be overwritten.';

  @override
  String get startImport => 'Start import';

  @override
  String get connectionChanged => 'The connection changed.';

  @override
  String get browseCloseFailed =>
      'Could not confirm that browsing ended. Check whether the source emulator is still running.';

  @override
  String mappingRevision(int count, String revision) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'mappings',
      one: 'mapping',
    );
    return '$count $_temp0    ·    Revision $revision';
  }

  @override
  String get mappingEnabled =>
      'The mapping is enabled. The emulator window determines the current state.';

  @override
  String get mappingDisabled => 'Key mapping is not enabled.';

  @override
  String get exportMenu => 'Export…';

  @override
  String get editDocument => 'Edit document';

  @override
  String get importCopyMenu => 'Import copy…';

  @override
  String get exportAll => 'Export all…';

  @override
  String get exportDraft => 'Export draft…';

  @override
  String get supportedActions => 'Supported actions';

  @override
  String get noReportedMappingActions => 'None reported';

  @override
  String get mappingFromRunningEmulator => 'Reported by the running emulator.';

  @override
  String get mappingFromSavedCapabilities =>
      'Based on saved capabilities. Actual support may change when the emulator starts.';

  @override
  String get mappingCapabilitiesUnsupportedProtocol =>
      'These details use an unknown protocol. Live support could not be confirmed.';

  @override
  String get mappingExecuteActions => 'Supported in the emulator';

  @override
  String get mappingEditActions => 'Available in the editor';

  @override
  String get mappingGuestKeys => 'Android keys';

  @override
  String get mappingEscapeRequiresSupport =>
      'Using Escape in an import requires support from both the emulator and the editor.';

  @override
  String get mappingReviewExpired =>
      'The key mapping changed. Review your file again before importing.';

  @override
  String get keySupport => 'Key support';

  @override
  String get otherEmulatorProfiles => 'Import emulator key mapping';

  @override
  String get keymapCompatibility =>
      'Each action is checked against the target instance before import. Incompatible actions will not be enabled silently.';

  @override
  String get previewAndImport => 'Preview and import…';

  @override
  String get genericPreviewMenu => 'Compatibility preview';

  @override
  String get rewriteSaveAs => 'Edit and save as…';

  @override
  String get findLocalSources => 'Find local sources';

  @override
  String get localProfileSources => 'Emulator source';

  @override
  String get ldPlayer => 'LDPlayer';

  @override
  String get installationId => 'Installation ID';

  @override
  String get listInstallationsHint => 'Leave blank to list installations';

  @override
  String get sourceIndex => 'Source instance number';

  @override
  String get listInstancesHint => 'Leave blank to list instances';

  @override
  String get listAction => 'List';

  @override
  String profileExported(String filename) {
    return 'File exported to $filename.';
  }

  @override
  String get saveDraft => 'Save a draft';

  @override
  String get editMapping => 'Edit mapping document';

  @override
  String get saveAs => 'Save as…';

  @override
  String get exportDraftHint =>
      'Validate and save as a local file without changing the instance.';

  @override
  String get editMappingHint =>
      'Edit the mapping document. Keep its revision and export a draft if versions conflict.';

  @override
  String get retainRevision => 'Keep the original document revision.';

  @override
  String get invalidJson => 'Enter valid JSON.';

  @override
  String get saveKeymapTitle => 'Save the key mapping?';

  @override
  String get saveKeymapWarning =>
      'Replaces the instance\'s current mapping in full. Changes made in parallel will not be overwritten.';

  @override
  String get profileTooLarge => 'The mapping file is too large.';

  @override
  String get nativeFormatRequired => 'Select a native mapping exchange file.';

  @override
  String get importProfileTitle => 'Import a copy of the mapping?';

  @override
  String get vendorPreview => 'Preview a third-party key map';

  @override
  String get fileFormat => 'Format';

  @override
  String get sourceRotation => 'Source rotation';

  @override
  String get sourceWidth => 'Source width';

  @override
  String get sourceHeight => 'Source height';

  @override
  String get ldPlayerHint =>
      'Leave both empty to read the LDPlayer file dimensions. Use US QWERTY.';

  @override
  String get genericPreviewScope =>
      'This checks common actions, not a specific emulator. No mappings are changed.';

  @override
  String get previewCompatible => 'Recognized in this preview';

  @override
  String previewActionCounts(int supported, int unsupported, int unchecked) {
    return 'Recognized: $supported · Unsupported: $unsupported · Not checked: $unchecked';
  }

  @override
  String get previewCandidatePartial =>
      'The preview skips actions it cannot convert.';

  @override
  String get previewNoActions => 'No mapping actions were reported.';

  @override
  String get previewNeedsRuntime =>
      'This action requires support from the running emulator.';

  @override
  String get genericPreview => 'Compatibility preview';

  @override
  String get importable => 'Ready to import';

  @override
  String get unsupported => 'Not supported';

  @override
  String get noRewrites => 'The preview has no editable parameters.';

  @override
  String get chooseRewrites => 'Choose actions to edit';

  @override
  String get rewrite => 'Edit';

  @override
  String get rewriteHint =>
      'The edited mapping may behave differently. The result is saved only as a separate file.';

  @override
  String get nextStep => 'Next';

  @override
  String get noRewriteSelected => 'No editable actions selected.';

  @override
  String get omitRemainingTitle => 'Skip the remaining actions?';

  @override
  String get noCandidate => 'No valid import candidate was produced.';

  @override
  String skipActionsTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'incompatible actions',
      one: 'incompatible action',
    );
    return 'Skip $count $_temp0?';
  }

  @override
  String get importMappingTitle => 'Import this mapping?';

  @override
  String get allowPartialImport => 'Allow partial import';

  @override
  String get importCopy => 'Import a copy';

  @override
  String get operationTimeout =>
      'The operation timed out. Check the task and instance before submitting it again.';

  @override
  String fallbackInstanceName(String index) {
    return 'Instance $index';
  }

  @override
  String get creatingStatus => 'Creating';

  @override
  String get initializationFailed => 'Initialization failed';

  @override
  String get startingStatus => 'Starting';

  @override
  String get stoppingStatus => 'Shutting down';

  @override
  String get installingBridge => 'Installing execution bridge';

  @override
  String get runningTask => 'In progress';

  @override
  String get completed => 'Completed';

  @override
  String get failed => 'Failed';

  @override
  String get canceled => 'Canceled';

  @override
  String get unknown => 'Unknown';

  @override
  String get classic => 'Classic';

  @override
  String get notRead => 'Not loaded';

  @override
  String get starting => 'Starting';

  @override
  String get stopping => 'Shutting down';

  @override
  String get startFailed => 'Startup failed';

  @override
  String get initializationCanceled => 'Setup canceled';

  @override
  String get unknownState => 'Status unknown';

  @override
  String get connectFirst => 'Connect to the manager first.';

  @override
  String get initializationCanceledHint =>
      'Setup canceled. You can run setup again.';

  @override
  String get tryAgain => 'Could not complete. Please retry.';

  @override
  String get waitingForAndroid => 'Waiting for Android to start';

  @override
  String get stoppingAndroid => 'Shutting down Android';

  @override
  String get preparingAndroid => 'Setting up Android';

  @override
  String get invalidInstanceList => 'Incompatible instance list format.';

  @override
  String reconnectAfter(int seconds) {
    String _temp0 = intl.Intl.pluralLogic(
      seconds,
      locale: localeName,
      other: 'seconds',
      one: 'second',
    );
    return 'Connection lost. The list may be out of date. Reconnecting in $seconds $_temp0…';
  }

  @override
  String performanceSummary(int cores, String memory, int fps) {
    String _temp0 = intl.Intl.pluralLogic(
      cores,
      locale: localeName,
      other: 'cores',
      one: 'core',
    );
    return '$cores $_temp0   ·   $memory GB   ·   $fps FPS';
  }

  @override
  String get performance => 'Performance';

  @override
  String get customizeResources => 'Customize settings';

  @override
  String allowExtendedCpu(int count) {
    return 'Allow more than $count CPU cores';
  }

  @override
  String cpuReturnToStandard(int count) {
    return 'Turning this off selects $count cores. Save and cold boot to apply.';
  }

  @override
  String get cpuColdBoot =>
      'Unlock the full CPU slider under Custom. The new count applies on the next cold boot. More vCPUs can increase scheduling overhead.';

  @override
  String ccdUsingSMT(int cores) {
    return 'Each group has up to $cores physical cores. This selection uses hardware threads on the same cores.';
  }

  @override
  String ccdOverLimit(int count) {
    return 'One group allows up to $count logical CPUs. This core count uses system scheduling and retains the single-CCD preference.';
  }

  @override
  String get ccdNotEnough =>
      'The running vCPU count exceeds one group. System scheduling is active.';

  @override
  String guestCoresOnline(int count) {
    return 'Android currently has $count CPUs online';
  }

  @override
  String get ccdAffinity => 'Single CCD';

  @override
  String get ccdOffHint =>
      'Restore the original CPU masks of the vCPU threads managed here.';

  @override
  String get ccdOff => 'Off · System scheduling';

  @override
  String get ccdAuto => 'Auto · By load';

  @override
  String ccdChoice(int id, int cores) {
    return 'CCD $id · $cores physical cores';
  }

  @override
  String get ccdHint => 'Applies to vCPU threads. Save to switch live.';

  @override
  String get ccdAutoHint =>
      'Groups share an L3 cache. Switches require sustained imbalance and a 30-second cooldown. Read FPS to verify.';

  @override
  String ccdCpus(String cpus) {
    return 'Logical processors $cpus.';
  }

  @override
  String get ccdUnavailable =>
      'Multiple L3 groups are unavailable. Choose Off to clear the saved setting.';

  @override
  String get ccdUnconfirmed =>
      'Single CCD unconfirmed. Wait briefly or check available logical CPUs.';

  @override
  String ccdActive(int id, int count) {
    return 'Bound to CCD $id · $count vCPU threads';
  }

  @override
  String get graphicsBackend => 'Graphics backend';

  @override
  String get graphicsBackendHint =>
      'Applies on the next cold boot. Vulkan uses ANGLE for OpenGL ES and applies the preset SoC and GPU names when available. Switch back to OpenGL if graphics break or apps crash.';

  @override
  String get runtimePerformance => 'CPU and memory optimization';

  @override
  String get runtimePerformanceHint =>
      'On the next cold boot, enable FMA, AVX2, BMI1 and BMI2 if the host and KVM support them. If memory allows, cap swap for the emulator at 1 GiB. This may use more RAM. Select Read FPS to verify.';

  @override
  String get runtimeConfirmed => 'verified';

  @override
  String get runtimeUnconfirmed => 'unconfirmed';

  @override
  String runtimeActive(String cpu, String swap) {
    return 'Current session · CPU extensions $cpu · 1 GiB swap cap $swap';
  }

  @override
  String get fixedCpuPerformance => 'Keep virtual CPUs at maximum';

  @override
  String get fixedCpuPerformanceHint =>
      'On the next cold boot, compatible images show a fixed nominal virtual frequency. The host still controls its own clock.';

  @override
  String get unityRefresh => 'Unity refresh';

  @override
  String get unityOff => 'Off';

  @override
  String get unityFollow => 'Follow target';

  @override
  String get unityCompare => 'Compare automatically';

  @override
  String get unityRefreshHint =>
      'Targets foreground Unity IL2CPP apps on next boot. Games may still cap FPS.';

  @override
  String get unityCompareHint =>
      'On next boot, compare both display policies whenever a supported Unity app gains focus. Restore the original policy if the improvement is small.';

  @override
  String get frameCauseWait =>
      'The vCPUs spent time waiting to run. Reduce competing host work and compare in the same scene.';

  @override
  String get frameCauseConflict =>
      'Presentation and system readings disagree. Repeat in the same scene.';

  @override
  String get frameCauseAlreadyFollowing =>
      'Follow display is already selected. Check whether this boot applied the choice and recheck Android rendering.';

  @override
  String frameHostSpeed(String low, String median, String count) {
    return 'Busy host clock P10 / median ≈ $low / $median GHz ($count samples)';
  }

  @override
  String frameVcpuWait(String percent) {
    return 'vCPU runnable wait $percent%';
  }

  @override
  String frameFaults(String count) {
    return 'Emulator process major faults $count';
  }

  @override
  String frameVirtual(String state) {
    return 'virtual CPU $state';
  }

  @override
  String get framePolicyIncomplete =>
      'Some system policies are unavailable. Leave settings unchanged for now.';

  @override
  String get frameNoClock => 'Too few busy host clock samples';

  @override
  String get frameCauseNoDraft =>
      'Android rendering is below target. Check thermal and CPU readings first.';

  @override
  String frameGapCounts(String p95, String short, String long) {
    return 'P95 $p95 ms · 25–100 ms gaps $short · Over 100 ms $long';
  }

  @override
  String get frameDiagnose => 'Diagnose frame drops · 30 s';

  @override
  String get frameWait =>
      'Keep one app full screen and stay in the same scene.';

  @override
  String get frameFailed =>
      'No continuous sample. Keep a single game surface in full screen and try again.';

  @override
  String get frameTarget => 'Game target (FPS, estimate only)';

  @override
  String get frameTargetHint =>
      'Defaults to display rate. Enter the game target and press Enter to recalculate without changing the game.';

  @override
  String frameHeader(String panel, String render, String fps) {
    return 'Display $panel Hz · Android render rate $render Hz · Presented $fps FPS';
  }

  @override
  String frameGaps(String p95, String long) {
    return 'P95 frame interval $p95 ms · $long gaps over 100 ms';
  }

  @override
  String frameEstimate(
    String count,
    String fps,
    String result,
    String boundary,
  ) {
    return 'After excluding $count gaps over 50 ms, $fps FPS was $result the $boundary FPS reference.';
  }

  @override
  String get frameBelow => 'below';

  @override
  String get frameAbove => 'at or above';

  @override
  String get frameNoEstimate => 'Too few valid intervals for an estimate.';

  @override
  String get frameReference =>
      'Based on the Naruto battle heuristic. The actual in-game decision is unavailable.';

  @override
  String frameLimits(String host, String guest) {
    return 'CPU limits · Visible host policies $host · Android $guest';
  }

  @override
  String get framePolicyOpen => 'no reduction seen';

  @override
  String framePolicyLimited(String percent) {
    return 'repeatedly limited, low $percent%';
  }

  @override
  String framePolicyBrief(String percent) {
    return 'brief limit, low $percent%';
  }

  @override
  String frameHeat(String status, String counter) {
    return 'Android thermal status $status · Host thermal counter $counter';
  }

  @override
  String get frameHeatCounted => 'increased';

  @override
  String get frameHeatQuiet => 'unchanged';

  @override
  String get frameHeatUnknown => 'unavailable';

  @override
  String get frameCauseHeat =>
      'Thermal signal detected. Reduce load and keep thermal protection enabled.';

  @override
  String get frameCausePower =>
      'Android power saving is on. Check power settings and retry.';

  @override
  String get frameCausePolicy =>
      'A CPU policy limit is lower than its maximum. Check power settings on the affected side.';

  @override
  String get frameCauseVarying =>
      'A CPU limit changed. Repeat in the same scene to check persistence.';

  @override
  String get frameCausePreference =>
      'The Android refresh preference is below the panel rate. Check manual display settings.';

  @override
  String get frameCauseAndroid =>
      'Android renders below target. Try following the display and compare actual frame delivery.';

  @override
  String get frameCauseChanging =>
      'The Android render rate varied. Repeat in the same scene.';

  @override
  String get frameCauseUnknown =>
      'Insufficient evidence. Keep the current settings.';

  @override
  String get frameCauseStalled =>
      'Pauses account for most of the gap. Compare initial and repeat loads.';

  @override
  String frameCausePlateau(String fps) {
    return 'Delivery is steady near $fps FPS, below target. Check the scene’s FPS and frame priority options.';
  }

  @override
  String get frameCauseWorkload =>
      'Delivery varies. Keep the target and compare with lower effects or resolution.';

  @override
  String get frameCauseNear => 'Frame delivery is near or above the target.';

  @override
  String get frameStageFollow => 'Select follow display';

  @override
  String frameStageHz(String hz) {
    return 'Try $hz Hz for even spacing';
  }

  @override
  String get frameDivisorHint =>
      'May improve pacing. Lowers the display ceiling without adding game frames.';

  @override
  String get frameDraft => 'Staged here. Save and cold boot to apply.';

  @override
  String get unityRead => 'Read frame rate';

  @override
  String unityMetrics(String hz, String fps) {
    return 'Last reading · Display $hz Hz · Recent task rate $fps FPS';
  }

  @override
  String unityComparedKept(String before, String after) {
    return 'Kept high refresh · Before and after $before → $after FPS';
  }

  @override
  String unityComparedBack(String before, String after) {
    return 'Restored original policy · Before and after $before → $after FPS';
  }

  @override
  String get unityNearPanel =>
      'Already near the display rate. Kept the original policy.';

  @override
  String get unityBasePhase => 'Measuring the original frame rate.';

  @override
  String get unityTrialPhase =>
      'Trying high refresh. Read again shortly for the result.';

  @override
  String get unityNoBaseline => 'Waiting for a stable scene to measure.';

  @override
  String get unityNoTrial => 'No valid comparison was available.';

  @override
  String get unityInactive => 'Unity refresh is currently off.';

  @override
  String get unityStandby =>
      'No eligible foreground task, or the system has restricted refresh.';

  @override
  String get unityCollecting =>
      'No recent samples. Try again in a few seconds.';

  @override
  String get unityReadFailed =>
      'Could not read. Check that the instance is running.';

  @override
  String get refreshTarget => 'Target refresh rate';

  @override
  String resourceRange(String label, int low, int high) {
    return 'Enter a whole number between $low and $high for $label.';
  }

  @override
  String get saveResources => 'Low resource use';

  @override
  String get custom => 'Custom';

  @override
  String get coresUnit => 'cores';

  @override
  String get shortcutUnavailable =>
      'This key combination is unavailable. Try another one.';

  @override
  String get shortcutModifierHint =>
      'Hold Ctrl, Alt, or Shift and press another key.';

  @override
  String recordedShortcut(String keys) {
    return 'Recorded: $keys';
  }

  @override
  String get recording => 'Recording…';

  @override
  String get recordAgain => 'Record again';

  @override
  String get recordShortcut => 'Record shortcut';

  @override
  String get clearShortcut => 'Clear';

  @override
  String get recordHint => 'Press the key combination now. Esc cancels.';

  @override
  String get shortcutTaken => 'Already in use';

  @override
  String get shortcutAvailable => 'No conflict detected';

  @override
  String get checking => 'Checking…';

  @override
  String get missingSharedScreen => 'The screen capture component is missing.';

  @override
  String get retryInitialization => 'Retry initialization';

  @override
  String get shutdownInstance => 'Shut down instance';

  @override
  String get startInstance => 'Start instance';

  @override
  String get refreshScreen => 'Refresh preview';

  @override
  String get manualScreenshot => 'Manual screenshot';

  @override
  String get openInitializationLogs =>
      'Open details to view initialization logs';

  @override
  String get canReinitialize => 'Run setup again';

  @override
  String get openStartupLogs => 'Open details to view startup logs';

  @override
  String get waitingForFirstFrame => 'Waiting for Android’s first frame';

  @override
  String get awaitingSharedFrame => 'Shared preview is not available yet';

  @override
  String get frameReadFailed => 'Could not load the preview';

  @override
  String get previewUnsupported =>
      'This instance does not support screen previews';

  @override
  String get awaitingScreen => 'Waiting for the emulator screen';

  @override
  String get viewEngineComponents => 'View engine components';

  @override
  String get retryCapture => 'Retry preview';

  @override
  String get capturing => 'Taking a screenshot…';

  @override
  String tileAccessibility(int index, String instanceName, String status) {
    return 'Instance #$index $instanceName, $status';
  }

  @override
  String get manualNotLive => 'Manual screenshot, not live';

  @override
  String get emulatorSnapshot => 'Emulator screenshot';

  @override
  String get frameDecodeFailed => 'Unable to decode screenshot';

  @override
  String get lastFrameStale => 'Last frame · refresh failed';

  @override
  String manualSnapshotTime(String time) {
    return 'Manual screenshot · $time · Not live';
  }

  @override
  String get moreActions => 'More actions';

  @override
  String get tileView => 'Tile view';

  @override
  String get listView => 'List view';

  @override
  String get listLabel => 'List';

  @override
  String get tileLabel => 'Tiles';

  @override
  String get sort => 'Sort';

  @override
  String get filter => 'Filter';

  @override
  String get allInstances => 'All instances';

  @override
  String get errors => 'Issues';

  @override
  String get startupOrSetupFailed => 'Startup or initialization failed';

  @override
  String get autoSelect => 'Auto-select';

  @override
  String get googleChinaMirror => 'Google mirror (China)';

  @override
  String get tencentMirror => 'Tencent Cloud mirror';

  @override
  String get customMirror => 'Custom mirror';

  @override
  String get createInstance => 'Create instance';

  @override
  String get downloadComponents => 'Download components';

  @override
  String get prepareKernelSu => 'Prepare KernelSU';

  @override
  String get importPlay => 'Import Google Play';

  @override
  String get exportDiagnostics => 'Export diagnostics';

  @override
  String get compactStorage => 'Compact disk';

  @override
  String get cloneInstance => 'Clone instance';

  @override
  String get installPlay => 'Install Play Store';

  @override
  String get removePlay => 'Remove Play Store';

  @override
  String get importGame => 'Import game';

  @override
  String get managerUpdate => 'Update manager';

  @override
  String get android17Image => 'Android 17 system image';

  @override
  String get chooseSingleApk => 'Select one APK file.';

  @override
  String get apkQueued => 'APK installation is queued.';

  @override
  String get taskNotAcknowledged =>
      'Request sent, but no task was returned. Refresh before retrying.';

  @override
  String trustedFilesWarning(String filenames) {
    return 'Use only trusted files. Installing will change the selected instance or components.\n\n$filenames';
  }

  @override
  String get downloadSource => 'Download source';

  @override
  String get refreshComponents => 'Refresh components';

  @override
  String get downloading => 'Downloading';

  @override
  String get retryDownload => 'Retry download';

  @override
  String get downloadAndroid17 => 'Download the Android 17 image';

  @override
  String get createNext => 'Create a Next emulator';

  @override
  String get requiredComponents => 'Required components';

  @override
  String get ready => 'Ready';

  @override
  String get missing => 'Missing';

  @override
  String get bundledComponents => 'Included components';

  @override
  String get notBundled => 'Not included in this package';

  @override
  String get optionalComponents => 'Optional components';

  @override
  String get installInInstance => 'Available to install in an instance.';

  @override
  String get installProgramFirst =>
      'Install the complete simulator package first.';

  @override
  String get downloadRequiredHint =>
      'Also downloads any missing required components.';

  @override
  String get optionalInstallHint =>
      'Download now, then install in an instance when needed.';

  @override
  String get importPlayFiles => 'Import Google Play files';

  @override
  String get availableOnSupported =>
      'Available to enable in supported instances.';

  @override
  String get verifyOnlyHint =>
      'Downloads and verifies files without installing them into an instance.';

  @override
  String get importKernelSuFiles => 'Import KernelSU files';

  @override
  String get downloadCanceled => 'Download canceled.';

  @override
  String get downloadFailed => 'Could not finish. Try again.';

  @override
  String get preparingDownload => 'Preparing download…';

  @override
  String get download => 'Download';

  @override
  String get moreOptions => 'More options';

  @override
  String get viewFiles => 'View files';

  @override
  String get importLocal => 'Import local files…';

  @override
  String get componentSource => 'Component download source';

  @override
  String get mirror => 'Mirror';

  @override
  String get customUrls => 'Custom addresses (one per line)';

  @override
  String get enterMirror => 'Enter a mirror address.';

  @override
  String get licenseMissing =>
      'Download stopped because the full license could not be retrieved.';

  @override
  String licenseTitle(String engineName, String suffix) {
    return 'License agreement · $engineName$suffix';
  }

  @override
  String licenseMessage(String source, String license) {
    return 'Mirror: $source. The download may require several GB of space.\n\n$license';
  }

  @override
  String get acceptAndDownload => 'Accept and download';

  @override
  String get storage => 'Storage';

  @override
  String get storageUsageHint =>
      'Shows actual space used, not the capacity of sparse disks.';

  @override
  String get scanAgain => 'Rescan';

  @override
  String get instance => 'Instances';

  @override
  String get components => 'Components';

  @override
  String get cache => 'Cache';

  @override
  String get other => 'Other';

  @override
  String usedSpace(String size) {
    return 'Used: $size';
  }

  @override
  String availableSpace(String space) {
    return 'Available on this drive: $space';
  }

  @override
  String get usageByInstance => 'Usage by instance';

  @override
  String diskUsage(String disk, String overlay) {
    return 'Data disk: $disk    ·    Overlay: $overlay';
  }

  @override
  String scanSkipped(int entries, int links) {
    String _temp0 = intl.Intl.pluralLogic(
      links,
      locale: localeName,
      other: 'links',
      one: 'link',
    );
    String _temp1 = intl.Intl.pluralLogic(
      entries,
      locale: localeName,
      other: 'entries',
      one: 'entry',
    );
    return 'Skipped $links $_temp0 and could not read $entries $_temp1.';
  }

  @override
  String get tasks => 'Tasks';

  @override
  String runningTasks(int count) {
    return '$count active    ·    Up to 50 recent tasks, plus any still active';
  }

  @override
  String get refreshTasks => 'Refresh list';

  @override
  String get noTasks => 'No tasks';

  @override
  String get taskHint =>
      'Creation, startup, and installation tasks update here.';

  @override
  String get sessionMessages => 'Messages from this connection';

  @override
  String get noMessages => 'No messages yet.';

  @override
  String get waitingCanceled =>
      'Stopped waiting without shutting down the simulator.';

  @override
  String get appLaunchFailed =>
      'The simulator started, but the app could not be opened.';

  @override
  String cancelTaskTitle(String id) {
    return 'Cancel task $id?';
  }

  @override
  String get cancelWaitHint =>
      'Stop waiting, without shutting down the simulator.';

  @override
  String get cancelTaskHint =>
      'ModAVD will try to cancel the task safely. Completed steps will not be undone automatically.';

  @override
  String get openDirectory => 'Open folder';

  @override
  String get details => 'Details';

  @override
  String get taskCreatedAt => 'Created';

  @override
  String get taskFinishedAt => 'Finished';

  @override
  String get taskTechnicalDetails => 'Technical details';

  @override
  String get taskProgress => 'Progress';

  @override
  String taskTitle(String id) {
    return 'Task $id';
  }

  @override
  String get copyFeedback => 'Copy feedback details';

  @override
  String get exportDiagnosticsMenu => 'Export diagnostics…';

  @override
  String get openLogs => 'Open logs folder';

  @override
  String get more => 'More';

  @override
  String get checkAgain => 'Recheck';

  @override
  String get noRecentDiagnostics =>
      'No startup logs or failure reports in the past seven days.';

  @override
  String get recentLogs => 'Recent instance logs';

  @override
  String get lastSevenDays => 'Past seven days';

  @override
  String get engineReady => 'Ready';

  @override
  String get engineNotReady => 'Not ready';

  @override
  String get classicEngine => 'Classic engine';

  @override
  String engineStatus(String engineName, String status) {
    return '$engineName engine · $status';
  }

  @override
  String get viewComponents => 'View components';

  @override
  String get environmentCheck => 'Environment checks';

  @override
  String get passed => 'Pass';

  @override
  String get notPassed => 'Fail';

  @override
  String get notChecked => 'Not checked';

  @override
  String get feedbackFailed => 'Could not generate feedback details.';

  @override
  String get feedbackCopied => 'Feedback details copied';

  @override
  String get diagnosticsPrivacyHint =>
      'With no simulators selected, only host information is collected. The archive may contain paths, app names and logs, and is saved locally.';

  @override
  String get selectAllInstances => 'Select all simulators';

  @override
  String get selectDirectory => 'Select folder';

  @override
  String get exportHere => 'Choose an export folder';

  @override
  String get disconnectService => 'Disconnect';

  @override
  String managerVersion(String version) {
    return 'Local manager $version';
  }

  @override
  String managerProtocol(String root, String protocol) {
    return '$root    ·    Protocol $protocol';
  }

  @override
  String get appearanceLanguage => 'Appearance and language';

  @override
  String get followSystem => 'Follow system';

  @override
  String get light => 'Light';

  @override
  String get dark => 'Dark';

  @override
  String get simplifiedChinese => 'Simplified Chinese';

  @override
  String get theme => 'Theme';

  @override
  String get themeHint =>
      'Shared with the emulator. Running emulators pick up changes after restart.';

  @override
  String get language => 'Language';

  @override
  String get activeLanguage => 'Current language:';

  @override
  String get languageFallback =>
      ' (English is used here for the currently selected language)';

  @override
  String get otherLanguage => 'Other language selected in ModAVD';

  @override
  String get shortcuts => 'Shortcuts';

  @override
  String get checkShortcut => 'Check shortcut';

  @override
  String get shortcutSupport => 'Shortcut support';

  @override
  String get showReservedKeys => 'View shortcuts in use';

  @override
  String get updateReviewExpired =>
      'The update or running emulators changed. Check the current list before trying again.';

  @override
  String get updateUnsupported => 'This build cannot install updates.';

  @override
  String get shutdownUpdateTitle => 'Shut down and update?';

  @override
  String shutdownUpdateWarning(String instances) {
    return 'The update will be downloaded and verified before these emulators shut down: $instances. Save your progress first.';
  }

  @override
  String get shutdownAndUpdate => 'Shut down and update';

  @override
  String get mirrorChyanCdk => 'MirrorChyan CDK';

  @override
  String get githubToken => 'GitHub access token';

  @override
  String get updating => 'Updating…';

  @override
  String get updateDownloaded => 'Downloaded. Ready to install.';

  @override
  String get updateUnchecked => 'No update check yet';

  @override
  String get checkComplete => 'Check complete';

  @override
  String currentVersion(String version, String suffix) {
    return 'Current version: $version$suffix';
  }

  @override
  String latestVersion(String version) {
    return '    ·    Latest: $version';
  }

  @override
  String get checkUpdates => 'Check for updates';

  @override
  String get updateSource => 'Update source';

  @override
  String get mirrorChyan => 'MirrorChyan';

  @override
  String get downloadCredential => 'Download credentials';

  @override
  String get saved => 'Saved';

  @override
  String get notSet => 'Not set';

  @override
  String get installDownloaded => 'Install downloaded update';

  @override
  String get downloadInstall => 'Download and install';

  @override
  String get checkOnlyBuild =>
      'This build can check for updates but cannot install them.';

  @override
  String get projectHome => 'Project homepage';

  @override
  String get saveCredentialFailed =>
      'Could not save update credentials. Try again.';

  @override
  String get replaceCredentialHint =>
      'Enter a new credential to replace the saved one.';

  @override
  String get enterCredentialHint => 'Enter a credential to save it.';

  @override
  String get clearCredential => 'Clear saved credential';

  @override
  String get jobCancelRequested =>
      'Cancellation requested. Waiting for the task to finish.';

  @override
  String get jobStoppedDuringStart =>
      'A shutdown interrupted startup. Check the emulator status.';

  @override
  String get jobQueued => 'Queued';

  @override
  String get jobAccepted => 'Request accepted. Track progress in Tasks.';

  @override
  String get jobMixed => 'Some tasks need attention. Check Tasks for details.';

  @override
  String get proxyConfigured =>
      'Proxy configured. Waiting for confirmation from Android.';

  @override
  String get proxyApplied => 'Proxy active';

  @override
  String get proxyFailure => 'Proxy failed to apply';

  @override
  String get proxyWarningStatus => 'Check the proxy connection';

  @override
  String get proxyBooting => 'Proxy will apply when startup finishes';

  @override
  String get proxyNextBoot => 'Proxy will apply on the next boot';

  @override
  String get proxyNoApps => 'No apps selected for this proxy';

  @override
  String get savedNextBoot => 'Settings saved. Changes apply on the next boot.';

  @override
  String get differentSession =>
      'The manager session changed. Reopen the page and try again.';

  @override
  String get mappingConflict =>
      'The mappings changed elsewhere. Your draft is still here. Save a copy before reloading.';

  @override
  String get smartMemoryOptimization => 'Smart memory optimization';

  @override
  String get smartMemoryOptimizationHint =>
      'Manages memory while running to reduce memory usage. May affect gameplay smoothness.';

  @override
  String get invalidSavedFps =>
      'The saved target frame rate is invalid. Select a valid rate and save to repair it.';

  @override
  String get targetFpsPresetRequired => 'Select a target refresh rate preset.';

  @override
  String get settingsConflict =>
      'These settings changed elsewhere. Your edits are still here. Reopen settings to compare before saving.';

  @override
  String get hardwareNames => 'CPU and GPU names';

  @override
  String get fillModelNames => 'Use model preset';

  @override
  String get resetModelNames => 'Clear names';

  @override
  String get hardwareNamesHint =>
      'Leave blank for image defaults. Cold boot to apply. Clocks, thermal controls and Vulkan devices stay unchanged.';

  @override
  String get socMaker => 'SoC manufacturer';

  @override
  String get cpuSocName => 'CPU model (SoC)';

  @override
  String get glMaker => 'GPU vendor';

  @override
  String get glName => 'GPU name (OpenGL ES)';

  @override
  String get defaultHardwareName => 'Image default';

  @override
  String get deviceModel => 'Device model';

  @override
  String get defaultDeviceModel => 'System default';

  @override
  String unavailableSelection(String value) {
    return '$value (unavailable)';
  }

  @override
  String get deviceOptionsReadError =>
      'Could not load device models. Reopen settings to retry.';

  @override
  String get stageLaunch => 'Launching the emulator';

  @override
  String get stageTune => 'Applying Android settings';

  @override
  String get stageIme => 'Setting up the keyboard';

  @override
  String get stageGraphics => 'Adjusting graphics compatibility';

  @override
  String get stageSetup => 'Finishing Android setup';

  @override
  String get stageShutdown => 'Setup complete. Shutting down the emulator';

  @override
  String get showWindowFps => 'Show Android FPS';

  @override
  String get showWindowFpsLinuxHint =>
      'The top-left counter measures the Android display stream. Compatible Linux windows update as soon as you save.';

  @override
  String get showWindowFpsHint =>
      'Shows the actual Android frame rate in the top-left corner of the emulator window. Takes effect the next time the window opens.';
}
