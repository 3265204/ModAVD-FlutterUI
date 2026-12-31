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
  String get advanced => 'Advanced';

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
  String get displayWidth => 'Width';

  @override
  String get displayHeight => 'Height';

  @override
  String get displaySizeHint =>
      'Use even values from 160 to 4096. Width must be at least height. For portrait, change the orientation.';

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
      'View the last 2,000 logcat lines while the instance is running or an existing archive after shutdown.';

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
    return 'Choose a trusted ModAVD workspace containing the sdk folder. Start and connect launches the workspace’s $executable service.';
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
      'Connects only to a local ModAVDManager HTTP API v1 service. Session credentials are not saved after disconnecting.';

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
  String get refreshTarget => 'Target refresh rate';

  @override
  String get layerTitle => 'Foreground layer';

  @override
  String get layerHint => 'Keep one game full screen for about 3 seconds.';

  @override
  String get layerMeasure => 'Measure FPS';

  @override
  String get layerSampling => 'Measuring…';

  @override
  String get layerReadFailed =>
      'Could not read layer timing data. Check that the instance is running and try again.';

  @override
  String get layerUnavailable =>
      'Could not get a continuous sample. Keep the same game full screen and try again.';

  @override
  String layerRate(String fps) {
    return 'Presented at $fps FPS';
  }

  @override
  String layerTiming(String count, String seconds, String gap) {
    return '$count frames · $seconds s · P95 interval $gap ms';
  }

  @override
  String layerDisplay(String display, String render) {
    return 'Display $display Hz · System render rate $render Hz';
  }

  @override
  String get layerCaveat =>
      'This measures layer presentations. It cannot determine the game simulation rate.';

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
  String get aboutTitle => 'About';

  @override
  String get aboutDescription =>
      'This software is the community UI edition of ModAVD. Manage Android emulators, configure instances, install apps and customize key mappings.';

  @override
  String get aboutSummary => 'Versions, trademarks and open source licenses';

  @override
  String get aboutFlutterNotice =>
      'This application is built with the Flutter™ SDK. Flutter and the related logos are trademarks of Google LLC. This software is not endorsed by or affiliated with Google LLC.';

  @override
  String get aboutLicenses => 'Open source licenses';

  @override
  String get aboutProjectLicense => 'Project license';

  @override
  String get aboutNotices => 'Copyright and third-party notices';

  @override
  String get aboutDependencies => 'Dependencies and fonts';

  @override
  String get aboutSearch => 'Search packages or fonts';

  @override
  String get aboutNoResults => 'No matching packages or fonts.';

  @override
  String get aboutTrademarks => 'Trademarks';

  @override
  String get aboutClient => 'PrismUI client';

  @override
  String get aboutManager => 'Local manager';

  @override
  String get aboutPackage => 'ModAVD package';

  @override
  String get aboutApi => 'Local API';

  @override
  String get aboutCopyVersions => 'Copy version info';

  @override
  String get aboutCopied => 'Copied';

  @override
  String get aboutCopyFailed => 'Copy failed';

  @override
  String get managerUpdate => 'ModAVD package update';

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
    return '$root    ·    API v$protocol';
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
  String get themeStyle => 'Interface style';

  @override
  String get themeStyleHint =>
      'Switch between the default Fluent style and the original ModAVDManager warm theme.';

  @override
  String get themeStyleFluent => 'Fluent (Default)';

  @override
  String get themeStyleClassic => 'ModAVDManager Classic';

  @override
  String get classicInstances => 'Instances';

  @override
  String get classicNewInstance => 'New instance';

  @override
  String get classicNewFirstInstance => 'Create first instance';

  @override
  String get classicEmptyTitle => 'No instances yet';

  @override
  String get classicEmptyDesc =>
      'Each instance is an independent Android emulator that can sign in to its own game account.';

  @override
  String get classicEmptyHint =>
      'Creating an instance boots and initializes it in the background, which usually takes a few minutes.';

  @override
  String get classicFeedback => 'Feedback';

  @override
  String get classicSettings => 'Settings';

  @override
  String get classicShow => 'Show';

  @override
  String get classicCardView => 'Cards';

  @override
  String get classicListView => 'List';

  @override
  String get classicCopyAdb => 'Copy ADB address';

  @override
  String get classicNotBooted => 'Not started';

  @override
  String get classicBoot => 'Start';

  @override
  String get classicShutDown => 'Shut down';

  @override
  String get classicBooting => 'Starting';

  @override
  String get classicCreating => 'Creating';

  @override
  String get classicCreateFailed => 'Create failed';

  @override
  String get classicBootFailed => 'Start failed';

  @override
  String classicCores(int count) {
    return '$count cores';
  }

  @override
  String classicDiskShort(String gb) {
    return 'Disk $gb GB';
  }

  @override
  String classicDiskFull(String gb) {
    return 'Data disk $gb GB';
  }

  @override
  String classicUsedShort(String size) {
    return 'Used $size';
  }

  @override
  String classicUsedFull(String size) {
    return 'Disk usage $size';
  }

  @override
  String classicCfgFull(String cpu, String mem, String fps) {
    return '$cpu CPU cores · Memory $mem · $fps Hz';
  }

  @override
  String get classicViewLogs => 'View logs';

  @override
  String get classicSettingsEllipsis => 'Settings…';

  @override
  String get classicProxyEllipsis => 'App proxy…';

  @override
  String get classicKeymapEllipsis => 'Key mappings…';

  @override
  String get classicHeadlessTip =>
      'Headless: started from CLI with no window; can be shut down here';

  @override
  String get classicKernelSUTip => 'KernelSU configured';

  @override
  String classicAndroidNewEngine(int version) {
    return 'Android $version · New engine (preview)';
  }

  @override
  String get classicEngineUnknown => 'Unknown engine';

  @override
  String get classicOpenViewerTip => 'Live screen; click to interact';

  @override
  String get classicStartToViewTip => 'Start the instance to view its screen';

  @override
  String get classicFetchingFrame => 'Fetching screen…';

  @override
  String get classicSoftwareRenderer =>
      'Software rendering: GPU driver unavailable, games may stutter';

  @override
  String get classicSoftwareRendererSetting =>
      'Software rendering: games may stutter';

  @override
  String get classicDiagnosticsMode => 'Diagnostics mode';

  @override
  String get language => 'Language';

  @override
  String get activeLanguage => 'Current language: ';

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
  String get linuxPackage => 'Linux x64 package';

  @override
  String get linuxPackageHint =>
      'Download ModAVD from GitHub. The manager restarts after installation. Your SDK, instances and settings are kept.';

  @override
  String get linuxPreviewHint =>
      'Install the Linux x64 package from the ModAVD releases page first.';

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
  String get ccdAffinity => 'Single CCD';

  @override
  String get ccdOffHint =>
      'Let the operating system schedule vCPUs. Only threads still managed by ModAVD are restored.';

  @override
  String get ccdOff => 'Off · System scheduling';

  @override
  String get ccdAuto => 'Balanced · follow load';

  @override
  String ccdChoice(int id, int cores) {
    return 'CCD $id · $cores physical cores';
  }

  @override
  String get ccdHint =>
      'Manual and balanced modes affect only vCPU threads. Switching to or from the default requires a cold boot.';

  @override
  String get ccdAutoHint =>
      'Switches between L3 groups only after a sustained load imbalance, at least 30 seconds apart.';

  @override
  String ccdCpus(String cpus) {
    return 'Logical processors $cpus.';
  }

  @override
  String get ccdUnavailable =>
      'Saved group unavailable. Choose Default to clear this setting.';

  @override
  String get ccdUnconfirmed =>
      'Binding unconfirmed. Wait a moment after saving, then refresh.';

  @override
  String ccdActive(int id, int count) {
    return 'Bound to CCD $id · $count vCPU threads';
  }

  @override
  String get ccdDefault => 'Default · boot policy';

  @override
  String get ccdDefaultHint =>
      'Keep the scheduling policy selected at boot. Shut down and start again when switching to or from this option.';

  @override
  String ccdCacheChoice(int id, int cores, int cache) {
    return 'CCD $id · $cores cores · $cache MiB L3';
  }

  @override
  String get graphicsBackend => 'Graphics backend';

  @override
  String get graphicsBackendHint =>
      'Vulkan is the default. OpenGL loads KernelSU on the next cold boot, giving the Android ADB shell root access. Saved GPU names apply only with Vulkan.';

  @override
  String get openGLUnavailable =>
      'OpenGL requires verified KernelSU components. Check the components and whether KernelSU is disabled.';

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

  @override
  String get flutterUiClient => 'PrismUI';

  @override
  String flutterUiVersion(String version) {
    return 'PrismUI client v$version';
  }

  @override
  String get flutterUiUpdateHint =>
      'Independent frontend client. Check GitHub Releases for PrismUI updates.';

  @override
  String flutterUiUpdateAvailable(String tag) {
    return 'New PrismUI release available: $tag';
  }

  @override
  String get flutterUiUpToDate => 'PrismUI is up to date.';

  @override
  String get openDownloadPage => 'Open download page';

  @override
  String get updateReleaseChannel => 'Release channel';

  @override
  String get updateReleaseChannelHint =>
      'Switch between stable releases and early preview builds.';

  @override
  String get releaseChannelStable => 'Stable';

  @override
  String get releaseChannelBeta => 'Preview';

  @override
  String get updateProxy => 'Update proxy';

  @override
  String get updateProxyHint =>
      'Optional proxy URL for ModAVD updates. Leave empty to use automatic detection.';

  @override
  String get githubMirror => 'GitHub mirror';

  @override
  String get githubMirrorHint =>
      'Optional GitHub mirror URL for ModAVD updates. Leave empty for automatic selection.';

  @override
  String get restoreAutomatic => 'Restore automatic';

  @override
  String get usageStatistics => 'Usage statistics';

  @override
  String get usageStatisticsHint =>
      'Report anonymous boot counts to help improve ModAVD compatibility.';

  @override
  String get hostGpu => 'Host GPU';

  @override
  String get nextTranslator => 'ARM translator';

  @override
  String get frameGeneration => 'Frame generation (experimental)';

  @override
  String get frameMultiplier => 'Frame multiplier';

  @override
  String get superResolution => 'Super resolution (experimental)';

  @override
  String get frameGenerationComponents =>
      'Frame generation runtimes (experimental)';

  @override
  String get uninstall => 'Uninstall';

  @override
  String get removed => 'Removed';

  @override
  String frameGenLicenseTitle(String name) {
    return '$name license';
  }

  @override
  String removeFrameGenTitle(String name) {
    return 'Uninstall $name';
  }

  @override
  String removeFrameGenWarning(String name) {
    return 'Remove the downloaded $name runtime files? Close any emulator window using it first.';
  }

  @override
  String get nextMacWelcomeAppearance =>
      'These choices apply to the welcome screen. Once connected, the workspace controls the theme and language.';

  @override
  String get nextMacChooseWorkspace => 'Choose workspace';

  @override
  String get nextMacUnavailable =>
      'Choose a trusted workspace with a readable mas-avd.json file.';

  @override
  String get nextMacPorts => 'Check the port settings for this workspace.';

  @override
  String get nextMacTimeout =>
      'The operation may still be running. Refresh before retrying.';

  @override
  String get nextMacSettingsError =>
      'Could not open Android Settings. Check the instance.';

  @override
  String get nextMacGameError =>
      'Could not launch the game. Check the Android package, activity and installation.';

  @override
  String get nextMacWrongPackage =>
      'The APK package did not match the game. Nothing was installed.';

  @override
  String get nextMacExistsPackage =>
      'The game is already installed. Reopen it without replacing it.';

  @override
  String get nextMacApkError =>
      'Choose a single local APK up to 4 GiB. Symbolic links are not supported.';

  @override
  String get nextMacQuery =>
      'Could not check the installed package. Check the instance before retrying.';

  @override
  String get nextMacNeedsInstall =>
      'No installation was found. Add the game again and select its official Android APK.';

  @override
  String get nextMacUnsupported =>
      'This instance or Manager does not support the action.';

  @override
  String get nextMacExportError =>
      'Export failed. Check the running instance and choose a writable folder without spaces or special characters.';

  @override
  String get nextMacExists =>
      'A connection with this name exists. Choose a different folder.';

  @override
  String get nextMacPreferences =>
      'Could not read or save local preferences or shortcuts. Check Application Support permissions.';

  @override
  String get nextMacFailed =>
      'The operation did not finish. Refresh and check the instance.';

  @override
  String get nextMacHeadless => 'Start headless';

  @override
  String get nextMacOpenWindow => 'Open window';

  @override
  String get nextMacShow => 'Show window';

  @override
  String get nextMacHide => 'Hide window';

  @override
  String get nextMacDetach => 'Detach window';

  @override
  String get nextMacAndroid => 'Android Settings';

  @override
  String get nextMacNewWindow => 'Start with window';

  @override
  String get nextMacInstallWarning =>
      'A regular install may replace an existing app. Verify the file source and instance. For PlayCover, use Add game.';

  @override
  String get nextMacGames => 'Games';

  @override
  String get nextMacAddGame => 'Add game';

  @override
  String get nextMacStartingGame => 'Checking and launching the game…';

  @override
  String get nextMacLegacy =>
      'An instance was removed or recreated. Its shortcuts will not follow a reused slot.';

  @override
  String get nextMacRemoveGame => 'Remove shortcut';

  @override
  String get nextMacInstalled => 'Installed Android game';

  @override
  String get nextMacPackage => 'Package or package/activity';

  @override
  String get nextMacGameName => 'Game name';

  @override
  String get nextMacNoPlayCover =>
      'No supported PlayCover games found. You can still add an installed Android game.';

  @override
  String get nextMacArknights => 'Arknights';

  @override
  String get nextMacEndfield => 'Arknights: Endfield';

  @override
  String get nextMacReverse => 'Reverse: 1999';

  @override
  String get nextMacKeepSession => 'Keep the current PlayCover session';

  @override
  String get nextMacSessionHint =>
      'No official sign-in transfer has been verified. Your session and local saves stay in PlayCover. ModAVD does not read or copy them.';

  @override
  String get nextMacConsent =>
      'Use a separate Android client and sign in again';

  @override
  String get nextMacCheckGame =>
      'Installed games open directly. For a missing game, only a first install of the selected APK with the expected package is allowed. Get it from the publisher. Package names do not prove authenticity.';

  @override
  String get nextMacOfficial => 'Publisher website';

  @override
  String get nextMacApk => 'Choose local APK';

  @override
  String get nextMacClearApk => 'Clear selection';

  @override
  String get nextMacPlay => 'Add and launch';

  @override
  String get nextMacMaa => 'Maa connection';

  @override
  String get nextMacExport => 'Export connection';

  @override
  String get nextMacMaaTip =>
      'Export a local connection for maa-cli, MaaEnd and M9A. Give ADB access only to trusted tools.';

  @override
  String get nextMacCopyAdb => 'Copy ADB path';

  @override
  String get nextMacCopySerial => 'Copy serial';

  @override
  String get nextMacMaaHelp =>
      'Place the matching JSON file in the maa-cli profiles folder. In MaaEnd and M9A create an ADB controller with both values below. MaaFramework.json is for reference only.';

  @override
  String nextMacInstance(String name) {
    return 'Target instance is $name';
  }

  @override
  String clUnitSets(int n) {
    return '$n';
  }

  @override
  String clUnitSetsCount(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'instances',
      one: 'instance',
    );
    return '$n $_temp0';
  }

  @override
  String clUnitApps(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'apps',
      one: 'app',
    );
    return '$n $_temp0';
  }

  @override
  String clUnitCore(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'cores',
      one: 'core',
    );
    return '$n $_temp0';
  }

  @override
  String clUnitFps(int n) {
    return '$n FPS';
  }

  @override
  String get clUnitDef => 'Default';

  @override
  String get clUnitMemLow => 'Below 4 GB (may affect games)';

  @override
  String get clUnitMemStd => '4 GB and above';

  @override
  String get clUnitStd => 'Standard';

  @override
  String get clUnitHigh => 'High frame rate';

  @override
  String clTimeSec(int n) {
    return 'About ${n}s left';
  }

  @override
  String clTimeMin(int n) {
    return 'About ${n}m left';
  }

  @override
  String clTimeNeedSec(int n) {
    return 'About ${n}s';
  }

  @override
  String clTimeNeedMin(int n) {
    return 'About ${n}m';
  }

  @override
  String clDurSec(int sec) {
    return '$sec s';
  }

  @override
  String clDurMinSec(int m, int s) {
    return '${m}m ${s}s';
  }

  @override
  String clDurMin(int m) {
    return '$m min';
  }

  @override
  String clDurHourMin(int h, int m) {
    return '${h}h ${m}m';
  }

  @override
  String get clActBoot => 'Start';

  @override
  String get clActStop => 'Shut down';

  @override
  String get clActReboot => 'Start again';

  @override
  String get clActBare => 'Start headless';

  @override
  String get clActCancel => 'Cancel';

  @override
  String get clActCancelBoot => 'Cancel start';

  @override
  String get clActCancelNew => 'Cancel create';

  @override
  String get clActView => 'View screen';

  @override
  String get clActResume => 'Continue create';

  @override
  String get clActMend => 'Restore and start';

  @override
  String get clActUnbridge => 'Disable and start';

  @override
  String get clActDel => 'Delete';

  @override
  String get clActFolder => 'Open folder';

  @override
  String get clActLog => 'Export logs';

  @override
  String get clActGetComp => 'Download components';

  @override
  String get clActHow => 'View help';

  @override
  String get clActWhy => 'View reason';

  @override
  String get clActRetry => 'Retry';

  @override
  String get clActRelink => 'Reconnect';

  @override
  String get clActMore => 'More';

  @override
  String get clActForce => 'Force stop';

  @override
  String get clActDetail => 'View details';

  @override
  String get clActGot => 'Dismiss';

  @override
  String get clActUndo => 'Undo';

  @override
  String get clActDone => 'Done';

  @override
  String get clActSave => 'Save';

  @override
  String get clActDiscard => 'Discard';

  @override
  String get clActBack => 'Back';

  @override
  String get clActFold => 'Collapse';

  @override
  String get clActWin => 'Open window';

  @override
  String get clActWinOff => 'Run in background';

  @override
  String get clActAdd => 'Add';

  @override
  String get clActOpen => 'Open';

  @override
  String get clActRename => 'Rename';

  @override
  String get clActClear => 'Clear';

  @override
  String get clActCopy => 'Copy';

  @override
  String get clActStopBoot => 'Stop starting';

  @override
  String get clValOn => 'On';

  @override
  String get clValOff => 'Off';

  @override
  String get clValEnabled => 'Enabled';

  @override
  String get clValDisabled => 'Disabled';

  @override
  String get clValYes => 'Installed';

  @override
  String get clValPart => 'Incomplete';

  @override
  String get clValNo => 'Not installed';

  @override
  String get clValBroken => 'Unreachable';

  @override
  String get clValFailed => 'Update failed';

  @override
  String get clValUnused => 'Disabled';

  @override
  String get clValNoKey => 'Not set';

  @override
  String get clStOn => 'Running';

  @override
  String get clStOff => 'Stopped';

  @override
  String get clStBoot => 'Starting';

  @override
  String get clStStop => 'Shutting down';

  @override
  String get clStGrace => 'Shutting down in 3s';

  @override
  String get clStCreate => 'Creating';

  @override
  String get clStCreateN => 'Create incomplete';

  @override
  String get clStFail => 'Start failed';

  @override
  String get clStBootPart => 'Start incomplete';

  @override
  String get clStOld => 'Outdated version';

  @override
  String get clStBridge => 'Bridge update failed';

  @override
  String get clStBusy => 'Processing';

  @override
  String get clStLoading => 'Loading screen';

  @override
  String get clStLoadBad => 'Screen failed to load';

  @override
  String get clPageComp => 'Components';

  @override
  String get clPageLic => 'License';

  @override
  String get clPageFeed => 'Feedback';

  @override
  String get clPageSet => 'Settings';

  @override
  String get clPageCreate => 'New instance';

  @override
  String get clPageBatch => 'Batch settings';

  @override
  String get clPageApps => 'Apps';

  @override
  String get clPageImport => 'Import games';

  @override
  String get clPageKeymap => 'Key mapping';

  @override
  String get clPageProxy => 'App proxy';

  @override
  String get clPageDisk => 'Storage';

  @override
  String get clPageBoss => 'Boss key';

  @override
  String get clPageModel => 'Device model';

  @override
  String get clPageClone => 'Clone instance';

  @override
  String get clPageRoot => 'App root access';

  @override
  String get clPageKsu => 'KernelSU';

  @override
  String get clPagePlay => 'Play Store';

  @override
  String get clPageGles => 'OpenGL ES version';

  @override
  String get clPageBridge => 'Execution bridge';

  @override
  String get clPageTranslator => 'ARM64 translator';

  @override
  String get clPageInstaller => 'App installer';

  @override
  String get clPageInfo => 'Instance info';

  @override
  String get clPageVendor => 'Import from emulator';

  @override
  String get componentManager => 'Manage components';

  @override
  String get moreManagerSettings => 'More settings';

  @override
  String get recordingsDescription =>
      'Review, edit and export recorded actions.';

  @override
  String get profileFiles => 'Profile files and supported actions';

  @override
  String get keymapAutomation => 'Automation';

  @override
  String get keymapProfiles => 'Key mapping profiles';

  @override
  String get profileConversion => 'Preview and convert profiles';

  @override
  String get keymapManageProfiles => 'Manage profiles';

  @override
  String get clPageMacro => 'Macros';

  @override
  String get clTopUpdate => 'Update ready';

  @override
  String clTopNewer(String version) {
    return 'ModAVD $version available';
  }

  @override
  String get clTopLook => 'Appearance';

  @override
  String get clTopSys => 'System';

  @override
  String get clTopLight => 'Light';

  @override
  String get clTopDark => 'Dark';

  @override
  String get clTopWindow => 'Window controls';

  @override
  String get clTopMin => 'Minimize';

  @override
  String get clTopMax => 'Maximize';

  @override
  String get clTopRestore => 'Restore';

  @override
  String get clTopClose => 'Close';

  @override
  String get clTopHome => 'Open project homepage in browser';

  @override
  String get clTopInst => 'Instances';

  @override
  String get clTopLayout => 'Layout';

  @override
  String get clTopArrange => 'Arrange windows';

  @override
  String get clTopPick => 'Select';

  @override
  String get clTopFull => 'Instance limit reached (9)';

  @override
  String get clTopFullWhy =>
      'Instance limit reached (9). Delete an unneeded instance first.';

  @override
  String get clLayoutAuto => 'Auto layout';

  @override
  String get clLayoutAutoNote => 'Automatically adjust card sizes';

  @override
  String get clLayoutFree => 'Custom layout';

  @override
  String get clLayoutFreeNote => 'Drag cards to reorder and resize';

  @override
  String get clLayoutList => 'List';

  @override
  String get clLayoutListNote => 'One instance per row';

  @override
  String get clLayoutAll => 'Set all card sizes';

  @override
  String get clLayoutGrip => 'Drag to resize';

  @override
  String clLayoutSized(String name, String size) {
    return '“$name” card size changed to “$size”';
  }

  @override
  String clLayoutMoved(String name, int n) {
    return '“$name” moved to position $n';
  }

  @override
  String clLayoutAllSized(String size) {
    return 'All card sizes changed to “$size”';
  }

  @override
  String clLayoutWindows(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'windows',
      one: 'window',
    );
    return 'Arranged $n $_temp0';
  }

  @override
  String get clLayoutWindows2 =>
      'Open at least 2 windows on the same monitor to arrange them';

  @override
  String get clSizeTitle => 'Card size';

  @override
  String get clSizeS => 'Small';

  @override
  String get clSizeM => 'Medium';

  @override
  String get clSizeL => 'Large';

  @override
  String get clSizeX => 'Extra large';

  @override
  String clMultiPicked(int n) {
    return '$n selected';
  }

  @override
  String get clMultiAll => 'Select all';

  @override
  String get clMultiNone => 'Deselect all';

  @override
  String get clMultiDelOn => 'Shut down before deleting';

  @override
  String get clMultiDelBusy => 'Wait for current operation to finish';

  @override
  String get clMultiUnsaved => 'Unsaved changes';

  @override
  String clMultiAskOne(String name) {
    return 'Delete “$name”?';
  }

  @override
  String clMultiAskTwo(String a, String b) {
    return 'Delete “$a” and “$b”?';
  }

  @override
  String clMultiAskMany(String name, int n) {
    return 'Delete “$name” and $n instances?';
  }

  @override
  String get clMultiAsk =>
      'All data in the instance will be deleted and cannot be recovered';

  @override
  String clMultiAskLive(int n) {
    return 'All data will be deleted and cannot be recovered. $n running will be skipped.';
  }

  @override
  String clMultiAskBusy(int n) {
    return 'All data will be deleted and cannot be recovered. $n busy will be skipped.';
  }

  @override
  String clMultiAskBoth(int n) {
    return 'All data will be deleted and cannot be recovered. $n unavailable will be skipped.';
  }

  @override
  String get clMultiDeleting => 'Deleting';

  @override
  String clMultiDeleted(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'instances',
      one: 'instance',
    );
    return 'Deleted $n $_temp0';
  }

  @override
  String clMultiFailedOne(String name) {
    return 'Could not delete “$name”';
  }

  @override
  String clMultiFailedMany(int n) {
    return 'Could not delete $n instances';
  }

  @override
  String get clMultiAllOn => 'All selected instances are already running';

  @override
  String get clMultiAllOff => 'All selected instances are already stopped';

  @override
  String get clMultiCantOn =>
      'Selected instances cannot start right now; check each status';

  @override
  String get clMultiCantOff =>
      'Selected instances cannot shut down right now; check each status';

  @override
  String clMultiOnSame(int n, int rest) {
    return '$n starting; $rest already running';
  }

  @override
  String clMultiOnSkip(int n, int rest) {
    return '$n starting; $rest skipped';
  }

  @override
  String clMultiOffSame(int n, int rest) {
    return '$n shutting down; $rest already stopped';
  }

  @override
  String clMultiOffSkip(int n, int rest) {
    return '$n shutting down; $rest skipped';
  }

  @override
  String get clGateAny =>
      'Cannot start right now; check Components for details';

  @override
  String get clGateGet => 'Required components missing; download first';

  @override
  String get clGateImage =>
      'Android 14 system image missing and no longer available for download';

  @override
  String get clGateEngine =>
      'Emulator files incomplete; reinstall or update ModAVD';

  @override
  String get clGateEngineT => 'Emulator files incomplete';

  @override
  String get clGateEngineX =>
      'Reinstall or update ModAVD; downloading components alone will not fix this';

  @override
  String get clSetName => 'Name';

  @override
  String get clSetPerf => 'Performance';

  @override
  String get clSetMem => 'Memory';

  @override
  String get clSetCpu => 'Processor';

  @override
  String get clSetFps => 'Frame rate';

  @override
  String get clSetFpsBad => 'Saved frame rate is invalid; choose another';

  @override
  String get clSetGpu => 'GPU';

  @override
  String get clSetGpuLoading => 'Loading GPU list';

  @override
  String get clSetGpuLoadingItem => 'Saved GPU (checking)';

  @override
  String get clSetGpuMissingItem => 'Saved GPU (unavailable)';

  @override
  String get clSetGpuMissing =>
      'Saved GPU is unavailable; next start will use Auto. Switch to Auto or choose another.';

  @override
  String get clSetGpuNone => 'No physical GPU found; next start will use Auto';

  @override
  String get clSetGpuReadFailed =>
      'Failed to read GPU list; next start will use Auto';

  @override
  String clSetGpuReadFailedDetail(String error) {
    return '$error. Next start will use Auto.';
  }

  @override
  String get clSetDisp => 'Display';

  @override
  String get clSetRes => 'Resolution';

  @override
  String get clSetCustom => 'Custom';

  @override
  String get clSetWidth => 'Width';

  @override
  String get clSetHeight => 'Height';

  @override
  String get clSetDimensions => 'Width × Height';

  @override
  String get clSetBadDimensions =>
      'Width and height must be even integers from 160 to 4096, width >= height';

  @override
  String get clSetResTip =>
      'If using automation tools, set the same resolution in those tools';

  @override
  String get clSetDpi => 'Display size (DPI)';

  @override
  String get clSetDir => 'Orientation';

  @override
  String get clSetLand => 'Landscape';

  @override
  String get clSetPort => 'Portrait';

  @override
  String get clSetSnd => 'Sound';

  @override
  String get clSetSndOn => 'Always on';

  @override
  String get clSetSndWin => 'When window is open';

  @override
  String get clSetSndOff => 'Off';

  @override
  String get clSetSndTip => 'No audio when running headless';

  @override
  String get clSetRun => 'Runtime';

  @override
  String get clSetKeep => 'Keep apps running';

  @override
  String get clSetKeepNote =>
      'Previous apps stay running instead of closing 1 minute after switching away';

  @override
  String get clSetSmart => 'Smart memory optimization';

  @override
  String get clSetSmartNote => 'Reduces memory usage, but games may stutter';

  @override
  String get clSetShowFps => 'Show frame rate';

  @override
  String get clSetPicture => 'Window picture';

  @override
  String get clSetFrames => 'Frame generation (Beta)';

  @override
  String get clSetFramesNote =>
      'Frame generation smooths motion; super resolution upscales display. Affects window only, not Android FPS, screenshots, or scripts.';

  @override
  String get clSetFramesDlss =>
      'DLSS uses ~1.4 GB extra memory and only generates frames while the window is active';

  @override
  String clSetFramesMiss(String name) {
    return 'Download $name component first';
  }

  @override
  String clSetFramesCant(String name) {
    return 'This GPU does not support $name';
  }

  @override
  String get clSetTimes => 'Frame multiplier';

  @override
  String clSetTimesOf(int n) {
    return '$n×';
  }

  @override
  String get clSetLarger => 'Super resolution (Beta)';

  @override
  String get clSetDiag => 'Diagnostics mode';

  @override
  String get clSetDiagNote =>
      'Records detailed logs that may contain account info';

  @override
  String clSetDiagAsk(int n, String size) {
    return 'Turning off will clean $n log files ($size) and cannot be undone';
  }

  @override
  String get clSetDiagYes => 'Turn off and clean';

  @override
  String clSetDiagDone(String size) {
    return 'Diagnostics off; cleaned $size of logs';
  }

  @override
  String get clSetDiagOff => 'Diagnostics off';

  @override
  String get clSetDiagBad => 'Could not read logs to clean; try again later';

  @override
  String get clSetSys => 'System';

  @override
  String get clSetGfx => 'Graphics backend';

  @override
  String get clSetGfxNote =>
      'Choosing OpenGL loads KernelSU and grants adb shell root access';

  @override
  String get clSetAuto => 'Auto';

  @override
  String get clSetForceOff => 'Available after starting';

  @override
  String get clSetForceAsk =>
      'Force stop ends the instance immediately and may lose recent seconds of data. Use only if unresponsive.';

  @override
  String clSetDelAsk(String name) {
    return '“$name” and all its games, logins, and data will be deleted and cannot be recovered';
  }

  @override
  String get clSetDelBoot =>
      'This instance is starting; stop starting before deleting';

  @override
  String clSaveChanged(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'changes',
      one: 'change',
    );
    return '$n unsaved $_temp0';
  }

  @override
  String get clSaveOk => 'Saved';

  @override
  String get clSaveNext => 'Saved; applies on next start';

  @override
  String get clSaveTagNext => 'Applies on next start';

  @override
  String get clSaveTagWin => 'Applies on next window open';

  @override
  String get clInstallerOwn => 'Android built-in';

  @override
  String get clInstallerOn =>
      'Will install on next start; first boot restarts once extra';

  @override
  String get clInstallerOff =>
      'Will uninstall InstallerX and its settings on next start; installed apps stay';

  @override
  String get clInstallerLater => 'Will install on next start';

  @override
  String get clInstallerBack => 'Will uninstall InstallerX on next start';

  @override
  String get clInstallerBoot =>
      'Failed to start with InstallerX last time; reverted to built-in installer. Select InstallerX again to retry.';

  @override
  String get clInstallerBad =>
      'InstallerX install failed; using built-in installer. Select InstallerX again to retry.';

  @override
  String get clInstallerWhyKsuOff =>
      'Requires KernelSU; using built-in installer';

  @override
  String get clInstallerWhyMissing =>
      'InstallerX component missing; using built-in installer';

  @override
  String get clInstallerWhyInvalid =>
      'InstallerX component failed verification; using built-in installer';

  @override
  String get clInstallerWhyDisabled =>
      'InstallerX module disabled in KernelSU; select InstallerX again to re-enable';

  @override
  String get clInstallerWhyBootUnfinished =>
      'Repeated incomplete starts; using built-in installer this boot and retrying InstallerX next start';

  @override
  String get clInstallerWhyConflict =>
      'InstallerX conflicts with another KernelSU module; using built-in installer';

  @override
  String get clMenuApk => 'Install APK…';

  @override
  String get clMenuWait => 'Available after start or shutdown completes';

  @override
  String get clMenuTaken => 'Available after current operation finishes';

  @override
  String get clMenuMended => 'Available after restoring execution bridge';

  @override
  String get clMenuKsu => 'Requires KernelSU enabled';

  @override
  String get clMenuImportOff => 'Start instance before importing';

  @override
  String get clPartWait => 'Starting; available once ready';

  @override
  String get clPartSaving => 'Saving data and shutting down';

  @override
  String get clPartCancel => 'Cancel';

  @override
  String get clPartClose => 'Close';

  @override
  String get clPartRoom => 'Insufficient disk space';

  @override
  String clPartRoomOn(String need, String left, String drive) {
    return 'Needs $need, only $left left on $drive:. Free space on $drive: and retry.';
  }

  @override
  String clPartRoomAny(String need, String left) {
    return 'Needs $need, only $left left on disk. Free disk space and retry.';
  }

  @override
  String get clDraftTitle => 'New instance';

  @override
  String get clDraftAll => 'All options';

  @override
  String get clDraftName => 'Enter name';

  @override
  String get clDraftMake => 'Create';

  @override
  String clDraftMakeN(int n) {
    return 'Create $n';
  }

  @override
  String clDraftAuto(String name) {
    return 'Default name: $name';
  }

  @override
  String clDraftLimit(int n) {
    return 'Limit $n GB';
  }

  @override
  String get clDraftEnc => 'Encrypted';

  @override
  String get clStorageName => 'Instance location';

  @override
  String get clStoragePlaceholder => 'Leave blank for default location';

  @override
  String get clStorageTip =>
      'Full path to an existing folder on a local NTFS or ReFS drive outside the ModAVD folder. Each instance uses its own subfolder.';

  @override
  String get clStorageKeys =>
      'On Windows, instances stored outside the installation folder cannot use or edit key mappings yet';

  @override
  String get clStorageMoved => 'Installation location changed';

  @override
  String get clStorageOriginal =>
      'Open ModAVD from the original installation folder';

  @override
  String get clStorageUnfinished => 'Delete incomplete';

  @override
  String get clStorageResume => 'Continue delete';

  @override
  String get clStorageRetry =>
      'Close programs using the instance folder and retry';

  @override
  String clStorageResumeAsk(String name) {
    return 'Will delete “$name” folder and free its slot; cannot be recovered';
  }

  @override
  String get clStorageForget => 'Remove entry';

  @override
  String clStorageAsk(String name) {
    return 'Removes “$name” entry on this PC and frees its slot without touching external files. Cannot auto-restore.';
  }

  @override
  String get clStorageForgetting => 'Removing entry';

  @override
  String clStorageForgotten(String name) {
    return 'Removed “$name” entry';
  }

  @override
  String get clStorageOff => 'Cannot access instance folder';

  @override
  String get clStorageCheck =>
      'Check the disk and restore the instance folder to its original location';

  @override
  String get clStorageTotal =>
      'Used space includes external instances; free space is for the installation drive only';

  @override
  String get clCreateCant => 'Cannot create right now';

  @override
  String get clCreateImage =>
      'Download the system image (2.2 GB) before creating';

  @override
  String get clCreateVirt => 'Enable virtualization before creating';

  @override
  String get clCreateFull => 'Delete unneeded instances before creating';

  @override
  String get clCreateCount => 'Count';

  @override
  String get clCreateLess => 'Decrease by 1';

  @override
  String get clCreatePlus => 'Increase by 1';

  @override
  String get clCreateSeveral =>
      'Created sequentially with numbers appended to the name';

  @override
  String get clCreateMax => 'Limit';

  @override
  String get clCreateGrow => 'Can only increase after creation';

  @override
  String get clCreateFixed => 'Cannot be changed after creation';

  @override
  String get clCreateEnc => 'Data encryption';

  @override
  String get clCreateEncNote =>
      'Encrypt instance data; cannot be changed after creation';

  @override
  String get clCreateTip =>
      'Performance and display settings can be changed later. Closing the manager window does not interrupt creation.';

  @override
  String get clBatchEmpty => 'Select instances on the left first';

  @override
  String get clBatchCant =>
      'Selected instances cannot be edited right now; check each status';

  @override
  String get clBatchMixed => 'Multiple values';

  @override
  String get clBatchLost => 'Choose again';

  @override
  String clBatchLostWhy(String names) {
    return 'Some selected instances do not support the chosen values; choose again: $names';
  }

  @override
  String clBatchUndo(String name) {
    return 'Undo changes to “$name”';
  }

  @override
  String get clBatchNotOld => 'Not available for Android 14 instances';

  @override
  String clBatchSum(int n, String said) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'instances',
      one: 'instance',
    );
    return '$n $_temp0: $said';
  }

  @override
  String clBatchMem(String n) {
    return 'Memory $n GB';
  }

  @override
  String clBatchCpu(int n) {
    return 'Processor $n cores';
  }

  @override
  String clBatchFps(int n) {
    return 'Frame rate $n FPS';
  }

  @override
  String clBatchRes(int n) {
    return 'Resolution ${n}p';
  }

  @override
  String clBatchDpi(int n) {
    return 'Display size $n';
  }

  @override
  String clBatchLater(int n) {
    return '$n running; applies on next start';
  }

  @override
  String clBatchDone(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'instances',
      one: 'instance',
    );
    return 'Updated $n $_temp0';
  }

  @override
  String clBatchDoneOn(int n, int on) {
    return 'Updated $n, $on apply after restart';
  }

  @override
  String clBatchFailedOne(String name) {
    return 'Could not save settings for “$name”';
  }

  @override
  String clBatchFailedMany(int n) {
    return 'Could not save settings for $n instances';
  }

  @override
  String clBatchSized(int n, String size) {
    return '$n cards resized to “$size”';
  }

  @override
  String get clBatchAgain => 'Restart now';

  @override
  String clBatchAsk(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'instances',
      one: 'instance',
    );
    return 'Restart $n $_temp0';
  }

  @override
  String get clBatchAskSave => 'Save game progress first';

  @override
  String get clBatchAskTime => 'Takes a few minutes';

  @override
  String get clBatchYes => 'Restart';

  @override
  String clBatchRestartUnknown(String name) {
    return 'Could not confirm shutdown for “$name”';
  }

  @override
  String get clBatchRestartByHand =>
      'Did not auto-start. Check status and start manually once stopped.';

  @override
  String get clRootOn => 'Apps can request root access';

  @override
  String get clRootOnNote =>
      'Choose authorized apps in the KernelSU app inside the instance';

  @override
  String get clRootOff => 'Apps cannot obtain root access';

  @override
  String get clRootSw => 'Allow apps to request root access';

  @override
  String get clRootWarn =>
      'Apps with root access can read and modify all data in this instance';

  @override
  String get clRootAskOn =>
      'Will revoke all granted root permissions and restart this instance (takes a few minutes). Save game progress first.';

  @override
  String get clRootAskOff => 'Will revoke all granted root permissions';

  @override
  String get clRootYesOn => 'Revoke and restart';

  @override
  String get clRootYesOff => 'Revoke';

  @override
  String get clRootApp => 'KernelSU app';

  @override
  String get clRootAppNote =>
      'Used to manage root permissions inside the instance';

  @override
  String get clRootAppBad => 'Unable to verify';

  @override
  String get clRootUnread =>
      'Could not read config file; current permissions unchanged';

  @override
  String get clRootWrong => 'Invalid config; current permissions unchanged';

  @override
  String get clRootWrongLeft =>
      'Invalid config; cannot auto-revoke permissions';

  @override
  String get clRootFix => 'Check next_app_root under [guest] in modavd.toml';

  @override
  String get clRootLeft => 'Root permissions not yet revoked';

  @override
  String get clRootLeftNote => 'Will be revoked on next start';

  @override
  String get clRootAgain => 'Revoke root access';

  @override
  String get clRootBlocked =>
      'Requires KernelSU. Set next_kernelsu to on or auto in modavd.toml and restart.';

  @override
  String get clKsuWarn =>
      'Some games detect root and may fail to run or ban accounts. Enabling slightly reduces performance.';

  @override
  String get clKsuYes => 'Enable';

  @override
  String get clKsuNote => 'Requires 2 restarts, takes a few minutes';

  @override
  String get clKsuAsk =>
      'Requires shutting down and 2 restarts, takes a few minutes. Save game progress first.';

  @override
  String get clKsuAskYes => 'Shut down and enable';

  @override
  String get clKsuAfter =>
      'When done, this instance will return to its previous state';

  @override
  String get clKsuFail => 'Enable failed';

  @override
  String get clKsuFailNote => 'Reverted to previous state; data unaffected';

  @override
  String get clKsuNeed => 'KernelSU component not downloaded';

  @override
  String get clKsuLeft =>
      'KernelSU app and authorization records remain in this instance';

  @override
  String get clKsuMods => 'Modules';

  @override
  String get clKsuModNone => 'No modules';

  @override
  String get clKsuModLater => 'Start instance to view installed modules';

  @override
  String get clKsuModRead => 'Loading modules';

  @override
  String get clKsuModBad => 'Could not load installed modules';

  @override
  String get clKsuModAdd => 'Install modules…';

  @override
  String get clKsuModTip =>
      'Supports multiple .zip files; requires 1 restart. Modules have root access; only install trusted ones.';

  @override
  String clKsuModAddOn(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'modules',
      one: 'module',
    );
    return 'Will install $n $_temp0 and restart once (takes a few minutes). Save game progress first.';
  }

  @override
  String clKsuModAddOff(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'modules',
      one: 'module',
    );
    return 'Will install $n $_temp0 in headless mode and shut down automatically (takes a few minutes).';
  }

  @override
  String get clKsuModAddYes => 'Install and restart';

  @override
  String clKsuModDel(String name) {
    return 'Uninstall $name';
  }

  @override
  String get clKsuModAsk =>
      'Requires 1 restart after uninstall (takes a few minutes). Save game progress first.';

  @override
  String get clKsuModYes => 'Uninstall and restart';

  @override
  String get clKsuStop => 'Disable KernelSU';

  @override
  String get clKsuOffOn =>
      'Requires 1 restart (takes a few minutes); apps and data are kept. Save game progress first.';

  @override
  String get clKsuOffOff => 'Apps and data are kept after disabling';

  @override
  String get clKsuOffClean =>
      'Will run headless and shut down automatically (takes a few minutes). Apps and data are kept.';

  @override
  String get clKsuOffYes => 'Disable';

  @override
  String get clKsuClean =>
      'Also delete KernelSU app and authorization records (cannot be undone); modules stay';

  @override
  String get clKsuWipe => 'Delete retained data';

  @override
  String get clKsuWipeOn =>
      'Will delete KernelSU app and records (cannot be undone). Requires 1 restart (takes a few minutes). Save game progress first.';

  @override
  String get clKsuWipeOff =>
      'Will delete KernelSU app and records in headless mode and shut down (takes a few minutes).';

  @override
  String get clPlayNeed => 'Play Store component not downloaded';

  @override
  String get clPlayGet => 'Go to Components to download';

  @override
  String get clPlayNeedOwn => 'Play Store component not imported';

  @override
  String get clPlayOwn => 'Go to Components to import';

  @override
  String get clPlayInstall => 'Install';

  @override
  String get clPlayAgain => 'Reinstall';

  @override
  String get clPlayRemove => 'Uninstall';

  @override
  String get clPlayPartNote => 'Reinstall or uninstall';

  @override
  String get clPlayAskOn =>
      'Requires 1 restart (takes a few minutes); instance unavailable meanwhile. Save game progress first.';

  @override
  String get clPlayAskOff =>
      'Will run headless and shut down automatically (takes a few minutes)';

  @override
  String get clPlayGoneOn =>
      'Will uninstall Play Store, Play Services and updates; dependent apps may stop working. Requires 1 restart. Save game progress first.';

  @override
  String get clPlayGoneOff =>
      'Will uninstall Play Store, Play Services and updates in headless mode and shut down (takes a few minutes).';

  @override
  String get clGsfTitle => '“Device is not certified” on sign-in';

  @override
  String get clGsfNeed => 'Start instance to get device ID';

  @override
  String get clGsfWay1 => 'Copy this instance\'s device ID (GSF ID)';

  @override
  String get clGsfWay2 =>
      'Open Google registration page and submit this ID with your account';

  @override
  String get clGsfWay3 =>
      'Wait a few minutes, restart this instance, then sign in';

  @override
  String get clGsfTip =>
      'Each instance has a unique ID and must be registered separately';

  @override
  String get clGsfCopied => 'Copied';

  @override
  String get clGsfDec => 'Decimal';

  @override
  String get clGsfHex => 'Hexadecimal';

  @override
  String get clGsfHexCopy => 'Copy hex ID';

  @override
  String get clGsfNone =>
      'Device ID not obtained yet. Keep network connected and retry in 1–2 minutes.';

  @override
  String get clGsfByHand =>
      'Could not write to clipboard; copy the ID below manually';

  @override
  String get clGsfOpened => 'Registration page opened in browser';

  @override
  String clGlesNow(String v) {
    return 'Current version $v';
  }

  @override
  String get clGlesTip31 =>
      'Only switch to 3.2 if Play Store says a game is incompatible. Rendering still uses 3.1: Vulkan games work, while strict 3.2 games may not launch.';

  @override
  String get clGlesTip32 =>
      'If Play Store still shows incompatible, clear storage under Settings > Apps > Google Play Store > Storage & cache inside the instance (won\'t sign out).';

  @override
  String get clGlesAskOn =>
      'Requires 1 restart (takes a few minutes). Save game progress first.';

  @override
  String get clGlesAskOff =>
      'Will apply headless and shut down automatically (takes a few minutes)';

  @override
  String get clGlesTo32 => 'Change to 3.2';

  @override
  String get clGlesTo31 => 'Restore to 3.1';

  @override
  String get clBridgeOffNote => 'Using built-in system version';

  @override
  String get clBridgeOffTip =>
      'To reinstall, run modavd bridge from command line';

  @override
  String get clBridgeFirst =>
      'Execution bridge required; run modavd bridge from command line';

  @override
  String get clBridgeBad => 'Update failed; this instance cannot start';

  @override
  String get clBridgeBadNote =>
      'Restore previous version to start; apps and data are unaffected';

  @override
  String get clBridgeBadNext =>
      'Disable and switch to built-in version to start; apps and data are unaffected';

  @override
  String get clBridgeBadRetry =>
      'Restart to retry update, or restore previous version. Apps and data are unaffected.';

  @override
  String get clBridgeTip =>
      'Execution bridge runs mobile apps on PC. If games fail to launch or crash often, disable to use built-in version.';

  @override
  String get clBridgeNeed => 'Shut down before disabling';

  @override
  String get clBridgeNeedMend => 'Shut down before restoring';

  @override
  String get clBridgeAsk => 'Once disabled, reinstalling requires command line';

  @override
  String get clKeymapNone => 'Disabled';

  @override
  String get clKeymapOff => 'Disabled';

  @override
  String clKeymapUsing(String name) {
    return 'Using “$name”';
  }

  @override
  String clKeymapKeys(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'keys',
      one: 'key',
    );
    return '$n $_temp0';
  }

  @override
  String get clKeymapBoot => 'Applies after start';

  @override
  String get clKeymapWinLater => 'Applies when window opens';

  @override
  String get clKeymapNeed => 'Start instance to edit keys in emulator window';

  @override
  String get clKeymapBareOld =>
      'Running headless. Shut down and click Start to show window.';

  @override
  String get clKeymapEdit => 'Edit keys in window';

  @override
  String get clKeymapEditing =>
      'Switched to emulator window; drag keys on screen';

  @override
  String clKeymapMapOf(int n) {
    return 'Positions of $n keys on screen';
  }

  @override
  String clKeymapStill(String name) {
    return 'Window still uses “$name”; reopen window to switch';
  }

  @override
  String get clKeymapLater =>
      'Window still uses previous profile; reopen window to update';

  @override
  String get clKeymapUnsure =>
      'Check Key Mapping inside the emulator window to verify';

  @override
  String get clKeymapOldWin =>
      'Current window does not support this profile. Update ModAVD and reopen window.';

  @override
  String get clKeymapRunLoading => 'Window is loading profile';

  @override
  String get clKeymapRunDisabled => 'Window has not enabled this profile yet';

  @override
  String get clKeymapRunPaused => 'Mapping paused; resume in emulator window';

  @override
  String get clKeymapRunGuestStopped => 'Emulator paused or disconnected';

  @override
  String get clKeymapRunEditing => 'Editing keys in emulator window';

  @override
  String get clKeymapRunText => 'Typing text; mapping resumes when done';

  @override
  String get clKeymapRunIncompatible =>
      'Profile viewport differs from instance; click Adapt to Screen in window editor';

  @override
  String get clKeymapRunUnavailable =>
      'Window could not read profile; reopen window';

  @override
  String get clKeymapWhich => 'Active profile';

  @override
  String get clKeymapName => 'Profile name';

  @override
  String get clKeymapReplace => 'Replace from file…';

  @override
  String get clKeymapUnreplace => 'Undo replace';

  @override
  String get clKeymapPoints => 'View points';

  @override
  String get clKeymapFrame => 'Reference viewport';

  @override
  String get clKeymapWidth => 'Reference width';

  @override
  String get clKeymapHeight => 'Reference height';

  @override
  String get clKeymapTurn => 'Reference rotation';

  @override
  String get clKeymapFrameBad =>
      'Width and height must be integers from 1 to 16384';

  @override
  String get clKeymapExp => 'Export';

  @override
  String get clKeymapAdd => 'New profile';

  @override
  String get clKeymapBlank => 'Blank profile';

  @override
  String get clKeymapFile => 'Import from file…';

  @override
  String get clKeymapCopyFrom => 'Copy from instance';

  @override
  String get clKeymapSource => 'Source instance';

  @override
  String get clKeymapScheme => 'Profile';

  @override
  String get clKeymapNoScheme => 'No profiles on source instance';

  @override
  String get clKeymapDup => 'A profile with this name already exists';

  @override
  String get clKeymapEmpty => 'Name cannot be empty';

  @override
  String get clKeymapFull => 'Profile limit reached (128)';

  @override
  String get clKeymapOff1 => 'Key mapping disabled';

  @override
  String clKeymapSwitched(String name) {
    return 'Switched to “$name”';
  }

  @override
  String clKeymapAdded(String name) {
    return 'Created profile “$name”';
  }

  @override
  String get clKeymapHas => 'This profile already exists';

  @override
  String clKeymapReplaced(String name) {
    return 'Replaced “$name” from file';
  }

  @override
  String clKeymapReplacedUse(String name) {
    return 'Replaced “$name” and disabled key mapping';
  }

  @override
  String clKeymapReplaceBack(String name) {
    return 'Restored previous “$name”';
  }

  @override
  String clKeymapDeletedUse(String name) {
    return 'Deleted “$name” and disabled key mapping';
  }

  @override
  String clKeymapExported(String name) {
    return 'Exported “$name”';
  }

  @override
  String get clKeymapNewName => 'New profile';

  @override
  String get clKeymapBack =>
      'Escape action in this profile performs Back on Android 17';

  @override
  String get clKeymapCursorSwipe => 'Swipe to cursor';

  @override
  String get clKeymapCursorHint =>
      'Swipes from the start point to the cursor position on key press';

  @override
  String get clKeymapFit =>
      'Profile viewport differs from this instance; check key positions in window';

  @override
  String clKeymapOmitted(int n) {
    return 'Skipped $n keys when importing from another emulator';
  }

  @override
  String get clKeymapLocked => 'Open emulator window to enable or change';

  @override
  String get clKeymapLockedOld =>
      'Current emulator version does not support this profile';

  @override
  String get clKeymapClearWhy =>
      'Older window may not read the last profile. Clear selection and reopen window; profiles are kept.';

  @override
  String get clKeymapClear => 'Clear selection';

  @override
  String clKeymapDelAsk(String name) {
    return '“$name” will be deleted and cannot be recovered';
  }

  @override
  String clKeymapDelAskUse(String name) {
    return '“$name” will be deleted and key mapping disabled; cannot be recovered';
  }

  @override
  String get clKeymapCheckNew => 'File contents';

  @override
  String clKeymapCheckOver(String name) {
    return 'Profile to replace “$name”';
  }

  @override
  String get clKeymapCheckUse =>
      'Replacing will disable key mapping; reselect to enable';

  @override
  String clKeymapSize(int n, int w, int h) {
    return '$n keys, $w × $h';
  }

  @override
  String get clKeymapUpgrade =>
      'Using macros requires upgrading the profile file; existing profiles are backed up. Older ModAVD cannot read upgraded files.';

  @override
  String get clKeymapUpgradeYes => 'Back up and upgrade';

  @override
  String get clKeymapOpenMacro =>
      'Contains macros; open emulator window to import';

  @override
  String get clKeymapOpenBack =>
      'Contains Back action; open emulator window to import';

  @override
  String get clKeymapOpenCursor =>
      'Contains Swipe to cursor; open emulator window to import';

  @override
  String get clKeymapNoMacro => 'Android 14 instances do not support macros';

  @override
  String get clKeymapTake => 'Import';

  @override
  String get clKeymapOver => 'Replace';

  @override
  String get clKeymapBig => 'Profile file cannot exceed 8 MB';

  @override
  String get clKeymapOneOnly =>
      'Replacement file must contain exactly 1 profile';

  @override
  String clKeymapImported(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'profiles',
      one: 'profile',
    );
    return 'Imported $n $_temp0';
  }

  @override
  String clKeymapMacrosCount(int n) {
    return '$n';
  }

  @override
  String get clKeymapV1 => 'Restore pre-upgrade profiles';

  @override
  String get clKeymapV1Ask =>
      'Restores profiles from before first macro use. Current profiles and macros are backed up.';

  @override
  String get clKeymapV1Yes => 'Back up and restore';

  @override
  String get clKeymapV1Off =>
      'Cannot verify window support. Disable key mapping and restore, or open emulator window and retry.';

  @override
  String get clKeymapV1OffYes => 'Disable and restore';

  @override
  String get clKeymapV1Done => 'Restored pre-upgrade profiles';

  @override
  String get clKeymapV1DoneOff =>
      'Restored pre-upgrade profiles; key mapping disabled';

  @override
  String get clKeymapMoved => 'Profiles changed elsewhere and reloaded. Retry.';

  @override
  String get clKeymapUnmoved => 'Profiles changed elsewhere; cannot undo';

  @override
  String get clKeymapBad => 'Could not read key mapping profiles';

  @override
  String get clVendorLd => 'LDPlayer';

  @override
  String clVendorSource(String brand, String name) {
    return '$brand · $name';
  }

  @override
  String clVendorNr(int n) {
    return 'Instance $n';
  }

  @override
  String get clVendorFrom => 'Import source';

  @override
  String get clVendorAgain => 'Refresh';

  @override
  String get clVendorReading => 'Loading import sources';

  @override
  String get clVendorFile => 'Choose profile file…';

  @override
  String get clVendorFileTip => 'Preview appears below after choosing a file';

  @override
  String get clVendorNoSrc =>
      'No MuMu or LDPlayer detected; choose a profile file directly';

  @override
  String get clVendorWhich => 'Profile to import';

  @override
  String get clVendorDef => 'Default';

  @override
  String get clVendorNoScheme => 'No profiles found in this source';

  @override
  String get clVendorLooking => 'Reading profile';

  @override
  String get clVendorMumu =>
      'MuMu profile import is not supported yet; preview only';

  @override
  String clVendorOk(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'keys',
      one: 'key',
    );
    return '$n $_temp0 ready to import';
  }

  @override
  String get clVendorNone => 'No importable keys in this profile';

  @override
  String clVendorSkip(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'keys',
      one: 'key',
    );
    return '$n unsupported $_temp0 will be skipped';
  }

  @override
  String get clVendorQwerty => 'Use US QWERTY layout';

  @override
  String get clVendorQwertyNote =>
      'Enable when both source and this PC use US QWERTY to import letter and digit keys';

  @override
  String clVendorBadT(int n) {
    return 'Unsupported keys ($n)';
  }

  @override
  String get clVendorWhyNone => 'Not supported yet';

  @override
  String get clVendorDetail => 'Conversion details';

  @override
  String get clVendorDetailNote =>
      'Review items, rewrite actions, or inspect LDPlayer macro text';

  @override
  String get clVendorDetailOnly => 'Inspect conversion results';

  @override
  String get clVendorFoot =>
      'Added as a new profile; active profile stays unchanged';

  @override
  String clVendorYes(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'keys',
      one: 'key',
    );
    return 'Import $n $_temp0';
  }

  @override
  String clVendorDone(String name) {
    return 'Imported as “$name”';
  }

  @override
  String get clVendorChanged =>
      'Profile file or emulator window changed and reloaded. Confirm and import again.';

  @override
  String get clMacroNone => 'No macros';

  @override
  String clMacroInfo(int n, String s) {
    return '$n steps, ${s}s';
  }

  @override
  String clMacroMs(int n) {
    return '$n ms';
  }

  @override
  String get clMacroBind => 'Bind key';

  @override
  String get clMacroRec => 'Press a key';

  @override
  String clMacroKeyOf(String name, String key) {
    return 'Trigger for “$name”: $key';
  }

  @override
  String get clMacroTap => 'Tap';

  @override
  String get clMacroWait => 'Wait';

  @override
  String get clMacroHold => 'Hold';

  @override
  String get clMacroSwipe => 'Swipe';

  @override
  String get clMacroTouchDown => 'Touch down';

  @override
  String get clMacroTouchMove => 'Touch move';

  @override
  String get clMacroTouchUp => 'Touch up';

  @override
  String get clMacroReleaseAll => 'Release all';

  @override
  String clMacroFinger(int n) {
    return 'Slot $n';
  }

  @override
  String get clMacroOnPress => 'On key press';

  @override
  String get clMacroOnRelease => 'On key release';

  @override
  String get clMacroDrop => 'Remove step';

  @override
  String clMacroDropped(int n) {
    return 'Removed step $n';
  }

  @override
  String get clMacroAddStep => 'Add step';

  @override
  String get clMacroEditor => 'Macro editor';

  @override
  String get clMacroEditorNote =>
      'Edit step positions, preview, scrub timeline, or recover from backup';

  @override
  String get clMacroEditIn => 'Edit steps';

  @override
  String get clMacroUnbind => 'Clear key';

  @override
  String clMacroUnbound(String name) {
    return 'Cleared trigger key for “$name”';
  }

  @override
  String clMacroBound(String name, String key) {
    return 'Set trigger key for “$name” to $key';
  }

  @override
  String get clMacroAdd => 'New macro';

  @override
  String get clMacroBlank => 'Blank macro';

  @override
  String clMacroNewName(int n) {
    return 'Macro $n';
  }

  @override
  String clMacroMade(String name) {
    return 'Created macro “$name”';
  }

  @override
  String get clMacroAdded => 'Macro imported; assign a trigger key';

  @override
  String get clMacroFull => 'Macro limit reached (128)';

  @override
  String clMacroUsed(String key) {
    return '$key is already used by another macro';
  }

  @override
  String clMacroUsedKey(String key) {
    return '$key is already used in this profile';
  }

  @override
  String get clMacroReserved => 'This shortcut is reserved by Windows';

  @override
  String get clMacroBadKey =>
      'Cannot use this key; choose letter, digit, arrow, or space';

  @override
  String get clMacroNoScheme =>
      'Select an active profile in Key Mapping before assigning a trigger';

  @override
  String clMacroOtherView(String name) {
    return 'Macro viewport differs from profile “$name”';
  }

  @override
  String get clMacroFullKeys => 'This profile already has 256 keys';

  @override
  String clMacroAlso(String names) {
    return 'Changes affect other profiles using this macro: $names';
  }

  @override
  String get clMacroNeedWin => 'Open emulator window to modify macros';

  @override
  String get clMacroOldWin =>
      'Current window does not support editing macros. Update ModAVD and reopen window.';

  @override
  String get clMacroTip => 'Press one key to run a sequence of touch steps';

  @override
  String clMacroTipOf(String name) {
    return 'Press one key to run a sequence of steps. Trigger is saved in “$name” and must be reassigned if you switch profiles.';
  }

  @override
  String clAppIng(String name) {
    return 'Installing “$name”';
  }

  @override
  String get clAppOwn => 'Installed apps';

  @override
  String clAppCount(int n) {
    return '$n';
  }

  @override
  String get clAppPin => 'Show on card';

  @override
  String get clAppUnpin => 'Remove from card';

  @override
  String get clAppNone =>
      'No installed apps. Install an APK or import games from MuMu or LDPlayer.';

  @override
  String get clAppNoneHere => 'No installed apps';

  @override
  String get clAppLater => 'Start instance to view installed apps';

  @override
  String get clAppReading => 'Loading app list';

  @override
  String get clAppBad => 'Could not load app list';

  @override
  String get clAppSys => 'System apps';

  @override
  String get clAppByPkg => 'Open by package name';

  @override
  String get clAppPkg => 'Package name';

  @override
  String get clAppPkgBad =>
      'Invalid package format; expected like com.example.game';

  @override
  String get clAppBootTip =>
      'Clicking Open on a stopped instance will start it first';

  @override
  String get clImpChooseFolder => 'Choose folder';

  @override
  String get clImpManual => 'Find emulator manually';

  @override
  String get clImpFolderNote =>
      'Supports MuMu and LDPlayer only. Choose a trusted installation folder; the manager runs its controller. Raw game folders or backups are not supported.';

  @override
  String get clImpAdb => 'Connect via ADB';

  @override
  String get clImpPort => 'Device debug port';

  @override
  String get clImpConnect => 'Connect device';

  @override
  String get clImpConnecting => 'Connecting';

  @override
  String get clImpPortHelp =>
      'Start source device with ADB debugging enabled, then enter its local port. Primary Android user apps only.';

  @override
  String get clImpAdbData =>
      'Game data is copied as-is. Incompatible formats may require re-downloading resources or lose saves. Back up first.';

  @override
  String get clImpPortRange => 'Enter a port from 1 to 65535 (excluding 5037)';

  @override
  String get clImpConnectFailed => 'Could not connect to source device';

  @override
  String get clImpCheckFailed =>
      'Could not read game data; check source device permissions';

  @override
  String get clImpFrom => 'Import source';

  @override
  String get clImpRefresh => 'Refresh';

  @override
  String get clImpOn => 'Running';

  @override
  String get clImpOff => 'Stopped; will auto-start when selected';

  @override
  String get clImpNo =>
      'Cannot read; enable ADB debugging in source emulator settings and click Refresh';

  @override
  String get clImpOwn => 'ModAVD instance';

  @override
  String get clImpLd => 'LDPlayer';

  @override
  String get clImpReading => 'Loading import sources';

  @override
  String get clImpNoFrom =>
      'No sources detected automatically. Connect a running device via ADB.';

  @override
  String get clImpBadFrom => 'Could not load import sources';

  @override
  String get clImpGames => 'Games';

  @override
  String get clImpNoGame => 'No importable games found in this source';

  @override
  String clImpSizeOf(String size) {
    return 'APK and data $size';
  }

  @override
  String get clImpDirs => 'Data to import';

  @override
  String get clImpFiles => 'Game resources (files)';

  @override
  String get clImpCache => 'Cache (cache)';

  @override
  String get clImpNoDir => 'Skip data';

  @override
  String get clImpReadingDir => 'Loading folder';

  @override
  String get clImpBadDir => 'Could not read folder';

  @override
  String get clImpEmptyDir => 'No files';

  @override
  String clImpUnfold(String name) {
    return 'Expand “$name”';
  }

  @override
  String get clImpOver => 'Overwrite installed games';

  @override
  String get clImpOverNote =>
      'Same-named files for this game in the instance will be replaced and cannot be undone';

  @override
  String get clImpTip =>
      'Exit the game in both source and target first. Sign-in sessions are not imported.';

  @override
  String get clImpCounting => 'Calculating size';

  @override
  String clImpFootSec(String size, int n) {
    return '$size, about ${n}s';
  }

  @override
  String clImpFootMin(String size, int n) {
    return '$size, about ${n}m';
  }

  @override
  String get clImpGo => 'Import';

  @override
  String clImpIng(String name) {
    return 'Importing from “$name”';
  }

  @override
  String get clImpBg =>
      'You can continue using other features; progress shows at top';

  @override
  String get clImpOk => 'Game imported';

  @override
  String get clImpOkNote =>
      'Sign-in session not imported; sign in again after opening';

  @override
  String get clImpSkipped => 'Some files could not be read and were skipped';

  @override
  String get clImpBad => 'Import failed';

  @override
  String get clImpDiffers =>
      'A different version or files already exist. Enable Overwrite installed games and retry.';

  @override
  String get clImpOpen => 'Open game';

  @override
  String get clImpAgain => 'Import more games';

  @override
  String get clImpFull => 'Insufficient disk space';

  @override
  String clProxyOn(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'apps',
      one: 'app',
    );
    return '$n $_temp0 using proxy';
  }

  @override
  String clProxyLater(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'apps',
      one: 'app',
    );
    return 'Selected $n $_temp0; applies after start';
  }

  @override
  String clProxyPicked(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'apps',
      one: 'app',
    );
    return 'Selected $n $_temp0';
  }

  @override
  String get clProxyOff => 'Off; all apps connect directly';

  @override
  String get clProxyNoApp => 'No apps selected';

  @override
  String get clProxyNoAppNote => 'Select apps below to route through proxy';

  @override
  String get clProxyBad => 'Proxy unreachable';

  @override
  String clProxyBadNote(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'apps',
      one: 'app',
    );
    return '$n $_temp0 cannot connect; check proxy';
  }

  @override
  String get clProxyOdd => 'App proxy not working properly';

  @override
  String get clProxySw => 'Enable proxy';

  @override
  String get clProxyAddr => 'Proxy address';

  @override
  String get clProxySys => 'Use system proxy';

  @override
  String get clProxyNoSys => 'System proxy unavailable; enter address manually';

  @override
  String get clProxyTest => 'Test connection';

  @override
  String get clProxyTesting => 'Testing';

  @override
  String get clProxyAddrTip =>
      'SOCKS5 or mixed port recommended. 127.0.0.1 refers to this PC.';

  @override
  String get clProxyGood => 'Proxy works with UDP support';

  @override
  String get clProxyNoUdp =>
      'Proxy works without UDP; some games may not connect';

  @override
  String get clProxyAddrBad =>
      'Invalid proxy format; expected like socks5://127.0.0.1:7890';

  @override
  String get clProxyTestBad =>
      'Could not connect; check address and ensure proxy is running';

  @override
  String get clProxyAuth => 'Authenticated proxies are not supported';

  @override
  String clProxyWhich(int n) {
    return 'Proxied apps ($n selected)';
  }

  @override
  String get clProxyNotIn => 'Not installed; applies once installed';

  @override
  String get clProxyGms =>
      'Games using Google sign-in also need “Google Play Services” selected';

  @override
  String get clProxyGmsYes => 'Select';

  @override
  String get clProxyPkg => 'Enter package name';

  @override
  String get clProxyMax => 'Maximum 64 apps';

  @override
  String get clProxyNoList =>
      'Could not load apps; enter package name manually';

  @override
  String get clProxyTip =>
      'When proxy disconnects, selected apps cannot connect and will not fall back to direct';

  @override
  String get clProxyReading => 'Loading proxy settings';

  @override
  String clProxyChangedNext(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'changes',
      one: 'change',
    );
    return '$n unsaved $_temp0; applies on next start';
  }

  @override
  String clProxyChangedNow(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'changes',
      one: 'change',
    );
    return '$n unsaved $_temp0; applies immediately';
  }

  @override
  String get clProxyOkNow => 'Saved and applied';

  @override
  String get clProxyOkBoot => 'Saved; applies after start';

  @override
  String get clProxyOkBad => 'Saved, but failed to apply';

  @override
  String clProxySummary(int apps, String server) {
    return '$apps apps → $server, applies on next start';
  }

  @override
  String get clProxyBusy => 'Instance starting or shutting down';

  @override
  String get clProxyReadingState => 'Reading status';

  @override
  String get clBossPress => 'Click here, then press shortcut';

  @override
  String get clBossNow => 'Press shortcut now';

  @override
  String get clBossNote =>
      'Press once to hide window, again to show. Multiple instances can share a shortcut.';

  @override
  String get clBossBad => 'Shortcut must include Ctrl, Alt, or Shift';

  @override
  String get clBossWin => 'Win key is reserved by system; choose another';

  @override
  String get clBossKey =>
      'Key unsupported; use digits, letters, F1–F24, or numpad digits';

  @override
  String get clBossUsed => 'Shortcut already taken by another program';

  @override
  String clBossSameOne(String name) {
    return 'Shared with “$name”; windows will hide or show together';
  }

  @override
  String clBossSameMany(String name, int n) {
    return 'Shared with “$name” and $n instances; windows will hide or show together';
  }

  @override
  String get clBossBare => 'Running headless with no window; boss key inactive';

  @override
  String get clBossCleared => 'Boss key cleared';

  @override
  String get clModelSocMfg => 'SoC manufacturer';

  @override
  String get clModelSocModel => 'CPU model (SoC)';

  @override
  String get clModelGlVendor => 'GPU vendor';

  @override
  String get clModelGlRenderer => 'GPU name (OpenGL ES)';

  @override
  String get clModelOriginal => 'Use image default';

  @override
  String get clModelFill => 'Fill selected model names';

  @override
  String get clModelClear => 'Clear names';

  @override
  String get clModelNamesNote =>
      'Changes names read by apps only; blank restores image default on cold start.';

  @override
  String get clModelSys => 'System default';

  @override
  String get clModelFind => 'Search models';

  @override
  String get clModelMiss => 'No matching models';

  @override
  String get clModelNote =>
      'Device model seen by apps and games. Changing may treat this instance as a new device.';

  @override
  String get clModelBad => 'Could not load models; retry later';

  @override
  String get clModelNone =>
      'Current system image does not support changing models';

  @override
  String clDiskLeft(String drive, String size) {
    return '$size free on $drive:';
  }

  @override
  String clDiskLeftAny(String size) {
    return '$size free on disk';
  }

  @override
  String get clDiskSize => 'Storage capacity';

  @override
  String get clDiskMax => 'Limit';

  @override
  String get clDiskEnc => 'Data encryption';

  @override
  String get clDiskEncNote => 'Set at creation; cannot be changed';

  @override
  String get clDiskAuto => 'Auto-expand';

  @override
  String get clDiskAutoTip => 'Uses actual disk space up to 256 GB';

  @override
  String get clDiskFix => 'Set limit';

  @override
  String get clDiskMaxAria => 'Storage limit in GB';

  @override
  String clDiskBad(int min) {
    return 'Enter $min–512';
  }

  @override
  String get clDiskGrowOnly => 'Can only increase';

  @override
  String get clDiskOff => 'Shut down to modify';

  @override
  String get clDiskTidy => 'Free space';

  @override
  String get clDiskTidyNote =>
      'Reclaim space from deleted files inside instance';

  @override
  String get clDiskTidyAsk =>
      'Requires shutting down (takes a few minutes) and restarts automatically. Save game progress first.';

  @override
  String get clDiskTidyYes => 'Shut down and free space';

  @override
  String clDiskFreed(String size) {
    return 'Freed $size';
  }

  @override
  String get clDiskFreedNone => 'No space available to free';

  @override
  String get clInfoRun => 'Status';

  @override
  String get clInfoState => 'State';

  @override
  String clInfoUp(String time) {
    return 'Running for $time';
  }

  @override
  String clInfoUpBare(String time) {
    return 'Running headless for $time';
  }

  @override
  String get clInfoNow => 'Less than 1 minute';

  @override
  String clInfoMin(int n) {
    return '$n min';
  }

  @override
  String clInfoHour(int h, int m) {
    return '${h}h ${m}m';
  }

  @override
  String get clInfoPid => 'Process';

  @override
  String get clInfoNo => 'Slot';

  @override
  String get clInfoLink => 'Connection';

  @override
  String get clInfoAdb => 'ADB address';

  @override
  String get clInfoSerial => 'Serial';

  @override
  String get clInfoPort => 'Ports';

  @override
  String clInfoPorts(String console, String grpc) {
    return 'Console $console, gRPC $grpc';
  }

  @override
  String get clInfoServer => 'ADB server port';

  @override
  String get clInfoOs => 'Android version';

  @override
  String clInfoScreen(int w, int h, int dpi) {
    return '$w × $h, DPI $dpi';
  }

  @override
  String get clInfoGpu => 'Graphics renderer';

  @override
  String get clInfoLater => 'Available after starting';

  @override
  String get clInfoUnknown => 'Unknown';

  @override
  String get clInfoStale => 'Re-checked on next start';

  @override
  String get clInfoSoft => 'Configured to run without GPU acceleration';

  @override
  String get clInfoShm => 'Shared memory capture';

  @override
  String get clInfoYes => 'Available';

  @override
  String get clInfoLaterHas => 'Available after starting';

  @override
  String get clInfoWhere => 'Storage location';

  @override
  String get clInfoUsed => 'Used space';

  @override
  String get clInfoSize => 'Logical size';

  @override
  String get clInfoReal => 'Actual size';

  @override
  String get clInfoSparse => 'Sparse file';

  @override
  String get clInfoBacking => 'Backing file';

  @override
  String get clInfoIsYes => 'Yes';

  @override
  String get clInfoIsNo => 'No';

  @override
  String get clInfoPath => 'File path';

  @override
  String get clInfoCopyAdb => 'Copy ADB address';

  @override
  String get clInfoCopySerial => 'Copy serial';

  @override
  String get clInfoCopyPath => 'Copy file path';

  @override
  String get clInfoFilesBad => 'Could not read storage info; retry later';

  @override
  String get clInfoRegional => 'Invalid language and time zone config';

  @override
  String get clInfoRegionalDo =>
      'Fix regional settings in mas-avd.json and restart';

  @override
  String get clCloneOff => 'Shut down before cloning';

  @override
  String get clCloneName => 'New instance name';

  @override
  String clCloneIng(String name) {
    return 'Cloning as “$name”';
  }

  @override
  String get clCloneFull => 'Delete unneeded instances before cloning';

  @override
  String clCloneNote(String size) {
    return 'Copies games, logins, and settings ($size needed). Do not sign in to the same account simultaneously.';
  }

  @override
  String clCardCfg(String cpu, String mem, String fps) {
    return '$cpu cores · $mem GB · $fps FPS';
  }

  @override
  String clCardLine(String state, String cpu, String mem) {
    return '$state · $cpu cores $mem GB';
  }

  @override
  String clCardDisk(String size) {
    return 'Used $size';
  }

  @override
  String clCardLimit(String gb) {
    return 'Storage limit $gb GB';
  }

  @override
  String get clCardProxy => 'Using app proxy';

  @override
  String clCardProxyOf(String state) {
    return 'App proxy: $state';
  }

  @override
  String get clCardA14 => 'Android 14';

  @override
  String get clCardEngine => 'Unrecognized Android version for this instance';

  @override
  String get clCardKsu => 'KernelSU enabled';

  @override
  String get clCardBare => 'Running headless without window';

  @override
  String get clCardBareBoot => 'Starting headless';

  @override
  String get clCardBareWhy => 'Start without showing emulator window';

  @override
  String clCardAdb(String address) {
    return 'Copy ADB address $address for scripts and tools';
  }

  @override
  String clCardBootOf(String name) {
    return 'Start “$name”';
  }

  @override
  String clCardViewOf(String name) {
    return 'View screen of “$name”';
  }

  @override
  String clCardSwap(String name, String state) {
    return 'Switch to “$name”, $state';
  }

  @override
  String clCardMoreOf(String name) {
    return 'Settings for “$name”';
  }

  @override
  String get clCardMoreOff => 'Settings available after creation completes';

  @override
  String get clCardViewOff => 'Start instance to view screen';

  @override
  String get clCardFirst => 'First start initializes Android (~1–2 minutes)';

  @override
  String get clCardOld =>
      'From an early preview build and no longer supported or migratable. Create a new instance; open folder to back up files before deleting.';

  @override
  String get clCardCant => 'Unsupported in this version';

  @override
  String get clCardHalf =>
      'Creation interrupted on first start. Continue creating or delete this instance.';

  @override
  String clCardLog(String path) {
    return 'Log: $path';
  }

  @override
  String get clCardUnknown => 'Unknown reason';

  @override
  String get clCardDiag => 'Diagnostics mode';

  @override
  String get clCardSoft =>
      'GPU acceleration unavailable; games may stutter. Update GPU driver and restart.';

  @override
  String get clCardSoftSet =>
      'Configured without GPU acceleration; games may stutter';

  @override
  String get clCardApps => 'Show on card';

  @override
  String clCardAppMax(int n) {
    return 'Up to $n';
  }

  @override
  String get clCardAppOut => 'Not shown';

  @override
  String get clCardAppFull =>
      'Card slots full. Uncheck other apps or resize card larger.';

  @override
  String clCardAppOpen(String name, String app) {
    return 'Opened “$app” in “$name”';
  }

  @override
  String clCardAppBoot(String app) {
    return 'Starting; will open “$app” when ready';
  }

  @override
  String get clCardApkOff => 'Start instance before installing apps';

  @override
  String get clStagePreviewFps => 'Preview FPS limit';

  @override
  String get clStagePreviewFpsNote =>
      'Preview FPS cap (actual rate depends on resolution and hardware; background uses 5 FPS)';

  @override
  String clStageFpsCap(int n) {
    return 'Cap $n FPS';
  }

  @override
  String get clStageHome => 'Home';

  @override
  String get clStageWaitingRotation =>
      'Confirming screen orientation; try again shortly';

  @override
  String get clStageRecents => 'Recents';

  @override
  String get clStageShot => 'Screenshot';

  @override
  String get clStageKeyboard => 'On-screen keyboard';

  @override
  String get clStageTyping => 'Type text to Android';

  @override
  String get clStageNoField => 'Tap an input field on screen first';

  @override
  String get clStageUnsent =>
      'Last text may not have been sent; check screen before continuing';

  @override
  String clStagePicture(String name) {
    return '“$name” screen';
  }

  @override
  String clStageWinTo(String name) {
    return 'Switched to “$name” window';
  }

  @override
  String clStageWinOpen(String name) {
    return 'Opened “$name” window';
  }

  @override
  String clStageWinOff(String name) {
    return '“$name” moved to background';
  }

  @override
  String get clStageWinOffWhy =>
      'Close emulator window while instance keeps running';

  @override
  String get clStageWinOnWhy => 'Show emulator window without restarting';

  @override
  String get clStageShotOk => 'Screenshot saved to Pictures folder';

  @override
  String get clEmptyNone => 'Create first instance';

  @override
  String get clEmptyWhat =>
      'Each instance works like a separate Android phone for its own apps and games';

  @override
  String get clEmptyBad => 'Could not load instances';

  @override
  String get clEmptyBadNote =>
      'ModAVD background service did not respond; retry';

  @override
  String get clStepBoot1 => 'Start emulator';

  @override
  String get clStepBoot2 => 'Boot Android';

  @override
  String get clStepBoot3 => 'Finish system setup';

  @override
  String get clStepWait => 'Queued to create';

  @override
  String get clStepNew1 => 'Prepare storage';

  @override
  String get clStepNew2 => 'First start';

  @override
  String get clStepNew3 => 'Initialize system';

  @override
  String get clStepNew4 => 'Finish and shut down';

  @override
  String get clStepSend => 'Transfer file';

  @override
  String get clStepSetup => 'Install';

  @override
  String get clStepPrep => 'Prepare import';

  @override
  String get clStepCopy => 'Copy game data';

  @override
  String get clStepInstall => 'Install app';

  @override
  String get clStepData => 'Copy data';

  @override
  String get clStepRebuild => 'Rebuild disk';

  @override
  String get clStepTrim => 'Reclaim space';

  @override
  String get clStepPack => 'Compact storage';

  @override
  String get clStepLast => 'Finalize';

  @override
  String get clStepGet => 'Download';

  @override
  String get clStepVerify => 'Verify files';

  @override
  String get clStepUnzip => 'Extract';

  @override
  String get clStepReplace => 'Update app';

  @override
  String get clArchiveOff => 'Available when stopped';

  @override
  String get clArchiveCancel => 'Cancel import';

  @override
  String clArchiveExported(String who) {
    return 'Exported $who';
  }

  @override
  String clArchivePath(String path) {
    return 'Backup file: $path';
  }

  @override
  String clArchiveImported(String name) {
    return 'Imported as “$name”';
  }

  @override
  String get clArchiveNote =>
      'New instance stays stopped; start to verify games and logins';

  @override
  String clArchiveTitleExport(String who) {
    return 'Export $who';
  }

  @override
  String get clArchiveWarnShare =>
      'Backup contains games and guest data (including logins); do not share publicly.';

  @override
  String get clArchiveWarnTrusted =>
      'Only import trusted backups. Creates a new instance in a free slot without overwriting existing ones.';

  @override
  String get clArchiveImageNote =>
      'Requires the same base system image; new instance stays stopped.';

  @override
  String get clArchiveNewName => 'New instance name (optional)';

  @override
  String get clArchivePathLabel => 'Local .modavd path';

  @override
  String get clArchiveSaveAs => 'Save as…';

  @override
  String get clArchiveChooseFile => 'Choose backup file…';

  @override
  String clJobOf(String name, String job) {
    return '$name: $job';
  }

  @override
  String get clJobExportInstance => 'Export instance';

  @override
  String get clJobImportInstance => 'Import instance';

  @override
  String get clJobImportGame => 'Import game';

  @override
  String get clJobInstall => 'Install APK';

  @override
  String get clJobClone => 'Clone instance';

  @override
  String get clJobStart => 'Start';

  @override
  String get clJobStop => 'Shut down';

  @override
  String get clJobCreate => 'Create';

  @override
  String get clJobDiskCompact => 'Free space';

  @override
  String get clJobDiskReclaim => 'Free space';

  @override
  String get clJobAppRoot => 'Change app root access';

  @override
  String get clJobPlayInstall => 'Install Play Store';

  @override
  String get clJobPlayUninstall => 'Uninstall Play Store';

  @override
  String get clJobPlayImport => 'Import Play Store files';

  @override
  String get clJobKsuInstall => 'Enable KernelSU';

  @override
  String get clJobKsuUninstall => 'Disable KernelSU';

  @override
  String get clJobKsuImport => 'Import KernelSU files';

  @override
  String get clJobFramegenFetch => 'Download frame generation';

  @override
  String get clJobKsuModInstall => 'Install modules';

  @override
  String get clJobKsuModRemove => 'Uninstall module';

  @override
  String get clJobBridgeRestore => 'Restore execution bridge';

  @override
  String get clJobBridgeOff => 'Disable execution bridge';

  @override
  String get clJobGles32 => 'Change OpenGL ES version';

  @override
  String get clJobComponents => 'Download components';

  @override
  String get clJobCollectInfo => 'Export logs';

  @override
  String get clJobUpdate => 'Update ModAVD';

  @override
  String get clDoingExportInstance => 'Exporting instance';

  @override
  String get clDoingImportInstance => 'Importing instance';

  @override
  String get clDoingImportGame => 'Importing game';

  @override
  String get clDoingInstall => 'Installing APK';

  @override
  String get clDoingClone => 'Cloning instance';

  @override
  String get clDoingDisk => 'Freeing space';

  @override
  String get clDoingAppRoot => 'Changing app root access';

  @override
  String get clDoingPlayInstall => 'Installing Play Store';

  @override
  String get clDoingPlayUninstall => 'Uninstalling Play Store';

  @override
  String get clDoingKsuInstall => 'Enabling KernelSU';

  @override
  String get clDoingKsuUninstall => 'Disabling KernelSU';

  @override
  String get clDoingKsuModInstall => 'Installing modules';

  @override
  String get clDoingKsuModRemove => 'Uninstalling module';

  @override
  String get clDoingBridgeRestore => 'Restoring execution bridge';

  @override
  String get clDoingBridgeOff => 'Disabling execution bridge';

  @override
  String get clDoingLog => 'Exporting logs';

  @override
  String get clDoingLogOther => 'Exporting other logs; retry when finished';

  @override
  String get clDoingGles32 => 'Changing OpenGL ES version';

  @override
  String get clPalTitle => 'Color';

  @override
  String get clPalMore => 'More colors';

  @override
  String get clPalCoral => 'Coral';

  @override
  String get clPalAmber => 'Amber';

  @override
  String get clPalPine => 'Pine';

  @override
  String get clPalLake => 'Lake';

  @override
  String get clPalSea => 'Sea';

  @override
  String get clPalWist => 'Wisteria';

  @override
  String get clPalSakura => 'Sakura';

  @override
  String get clPalGraphite => 'Graphite';

  @override
  String get clPalOwn => 'Custom';

  @override
  String clPalVivid(int n) {
    return 'Vivid #$n';
  }

  @override
  String clPalSoft(int n) {
    return 'Soft #$n';
  }

  @override
  String clPalPlain(int n) {
    return 'Muted #$n';
  }

  @override
  String get clPalCode => 'Hex code';

  @override
  String get clStripLinking => 'Reconnecting';

  @override
  String get clStripDead => 'ModAVD background service unresponsive';

  @override
  String get clStripLost => 'Connection lost';

  @override
  String get clStripLostDo => 'Close window and reopen ModAVD';

  @override
  String get clStripStale => 'Showing screen and status from before disconnect';

  @override
  String get clStripStaleOff =>
      'Lost connection to ModAVD background service; showing prior state';

  @override
  String get clStripComp => 'Missing components';

  @override
  String get clStripCompCant => 'Cannot create or start instances';

  @override
  String get clStripCompWhy => 'Download to create and start instances';

  @override
  String get clStripCompImage =>
      'Download system image (2.2 GB) to create and start';

  @override
  String get clStripCompVirt =>
      'Hardware virtualization is also off; see Components for steps';

  @override
  String get clStripNoVirt => 'Hardware virtualization is off';

  @override
  String get clStripVirtWhy =>
      'Enable virtualization first; see Components for steps';

  @override
  String get clStripNotReady => 'Cannot start right now';

  @override
  String get clStripCant => 'Cannot start';

  @override
  String get clStripCantTail => ', cannot start';

  @override
  String get clStripBridge =>
      'Execution bridge update failed. Restore previous version to start; apps and data are safe.';

  @override
  String get clStripBridgeNext =>
      'Execution bridge update failed. Disable to use built-in version; apps and data are safe. Reinstalling requires command line.';

  @override
  String get clStripMemTail => ', low memory';

  @override
  String get clStripMemWhy =>
      'Not enough free host memory. Close other apps or lower memory in settings.';

  @override
  String get clStripSlowUp =>
      'Android boot timed out while emulator is still running. Retry or shut down and restart.';

  @override
  String clStripDriverWithHave(String gpu, String have, String need) {
    return 'GPU driver outdated ($have); requires $need+. Update $gpu driver and reboot PC.';
  }

  @override
  String clStripDriverNoHave(String gpu, String need) {
    return 'GPU driver outdated; requires $need+. Update $gpu driver and reboot PC.';
  }

  @override
  String clStripCard(String gpu) {
    return 'GPU $gpu is too old. Upgrade GPU or switch to software rendering (see FAQ).';
  }

  @override
  String get clStripDenied =>
      'Windows denied VM start (often due to anti-cheat games). Close that game or check security software.';

  @override
  String get clStripLogTip =>
      'Ensure free disk space and retry; export logs if it persists';

  @override
  String get clStripHalfMem =>
      'Insufficient memory during first start. Close other apps and continue creation.';

  @override
  String get clStripGetBad => 'Download incomplete';

  @override
  String get clStripGetOn => 'Continue download';

  @override
  String get clStripApkBad => 'Install failed';

  @override
  String get clStripBad => 'Operation failed';

  @override
  String get clStripNoInst => 'Create failed';

  @override
  String get clStripStuck => 'May be unresponsive';

  @override
  String get clStripStuckWhy =>
      'Android stopped responding. Keep waiting, or force stop (may lose recent seconds).';

  @override
  String get clStripStuckWait => 'Android stopped responding; keep waiting';

  @override
  String get clStripWait => 'Keep waiting';

  @override
  String get clStripSoft => 'No GPU acceleration';

  @override
  String get clStripSoftTail => ', games may stutter';

  @override
  String get clStripSoftWhy =>
      'GPU acceleration unavailable. Update GPU driver and restart instance.';

  @override
  String get clStripUsage => 'Check usage';

  @override
  String clStripDriveUp(String drive) {
    return '$drive: drive is full; operation stopped. Free space on $drive: and retry.';
  }

  @override
  String get clStripDiskUp =>
      'Disk is full; operation stopped. Free disk space and retry.';

  @override
  String clStripGroupStarting(int n) {
    return '$n starting';
  }

  @override
  String clStripGroupCreating(int n) {
    return '$n creating';
  }

  @override
  String clStripGroupStopping(int n) {
    return '$n shutting down';
  }

  @override
  String clStripSoon(int n) {
    return '$n shutting down soon';
  }

  @override
  String get clStripVerbStarting => 'Starting';

  @override
  String get clStripVerbCreating => 'Creating';

  @override
  String get clStripVerbStopping => 'Shutting down';

  @override
  String clStripRunning(int n) {
    return '$n running';
  }

  @override
  String get clStripAllOff => 'All stopped';

  @override
  String clStripRam(String used, String total) {
    return 'Memory $used / $total GB';
  }

  @override
  String clStripRest(int n) {
    return '$n more';
  }

  @override
  String clStripRestBad(int n) {
    return '$n more to review';
  }

  @override
  String get clAdviceLogsSlow =>
      'Android boot timed out. Start again; if it fails, export logs and report feedback.';

  @override
  String get clAdviceLogsQuit =>
      'Emulator exited unexpectedly. Start again; if it fails, export logs and report feedback.';

  @override
  String get clAdviceLogsHalfSlow =>
      'Android boot timed out. Continue create; if it fails, export logs and report feedback.';

  @override
  String get clAdviceLogsHalfQuit =>
      'Emulator exited unexpectedly. Continue create; if it fails, export logs and report feedback.';

  @override
  String get clAdviceLogsUnknown =>
      'Retry; if it still fails, export logs and report feedback';

  @override
  String get clAdviceNoneSlow =>
      'Android boot timed out. Start again; if it fails, report feedback.';

  @override
  String get clAdviceNoneQuit =>
      'Emulator exited unexpectedly. Start again; if it fails, report feedback.';

  @override
  String get clAdviceNoneHalfSlow =>
      'Android boot timed out. Continue create; if it fails, report feedback.';

  @override
  String get clAdviceNoneHalfQuit =>
      'Emulator exited unexpectedly. Continue create; if it fails, report feedback.';

  @override
  String get clAdviceNoneUnknown => 'Retry; if it still fails, report feedback';

  @override
  String get clBatchCreateKeeps =>
      'Completed instances are kept; queued ones will not start';

  @override
  String get clBatchCreateStopping => 'Canceling';

  @override
  String get clBatchCreateReading => 'Loading batch details';

  @override
  String get clBatchCreateUnread => 'Could not load batch details';

  @override
  String get clBatchCreateOver => 'Batch creation finished';

  @override
  String clBatchCreateDone(int n) {
    return '$n completed';
  }

  @override
  String clBatchCreateCanceled(int n) {
    return '$n canceled';
  }

  @override
  String clBatchCreateSkipped(int n) {
    return '$n not started';
  }

  @override
  String clBatchCreateFailed(int n) {
    return '$n failed';
  }

  @override
  String get clApkSigned =>
      'Incompatible signature with installed app. Uninstall the app inside the instance first (its data will be deleted), then install again.';

  @override
  String get clApkOlder =>
      'A newer version is already installed. Uninstall it inside the instance first (its data will be deleted), then install again.';

  @override
  String get clApkBroken =>
      'APK file is incomplete or corrupted. Download again and retry.';

  @override
  String clApkAndroid(int v) {
    return 'This app does not support Android $v; choose another version.';
  }

  @override
  String get clApkRoom =>
      'Insufficient storage in this instance. Uninstall unneeded apps and retry.';

  @override
  String get clRefusedUnknownFile =>
      'Select official Google image zip x86_64-34_r14.zip or the 5 extracted files';

  @override
  String get clRefusedMismatch =>
      'Files do not match Google\'s release (incomplete or modified). Redownload and retry.';

  @override
  String get clRefusedIncomplete =>
      'Select all 5 files together or just the image zip archive';

  @override
  String clLowOwn(String n) {
    return 'Only $n GB storage left';
  }

  @override
  String get clLowSoon => 'Storage capacity will auto-expand on next start';

  @override
  String get clLowMore =>
      'Once full, apps cannot save data. Increase limit in settings or remove unused apps.';

  @override
  String get clLowFull =>
      'Once full, apps cannot save data. Remove unused apps and games.';

  @override
  String clLowDrive(String drive, String n) {
    return 'Only $n GB free on $drive:';
  }

  @override
  String clLowDriveWhy(String drive) {
    return 'When $drive: is full, instances cannot save data. Free space on $drive:.';
  }

  @override
  String clLowDisk(String n) {
    return 'Only $n GB free on disk';
  }

  @override
  String get clLowDiskWhy =>
      'When disk is full, instances cannot save data. Free disk space.';

  @override
  String get clCompChecking => 'Checking';

  @override
  String get clCompOk => 'Components ready';

  @override
  String get clCompCant => 'Cannot start right now';

  @override
  String get clCompBad => 'Check failed';

  @override
  String clCompMissing(String names) {
    return 'Missing $names';
  }

  @override
  String clCompFailed(String name) {
    return '“$name” check failed';
  }

  @override
  String get clCompHow => 'How to fix';

  @override
  String get clCompWay1 =>
      'Open Windows Features, check “Windows Hypervisor Platform”, and click OK';

  @override
  String get clCompWay2 => 'Restart PC, then click Recheck';

  @override
  String get clCompBios =>
      'If it still fails, enable virtualization (Intel VT-x or AMD SVM) in BIOS/UEFI.';

  @override
  String get clCompOpened => 'Opened Windows Features';

  @override
  String clCompGet(String size) {
    return 'Total $size; accept license before downloading';
  }

  @override
  String get clCompMirror => 'Change download source';

  @override
  String clCompPass(int n) {
    return 'All $n checks passed';
  }

  @override
  String clCompRest(int n) {
    return 'Remaining $n checks passed';
  }

  @override
  String get clCompItemPath => 'Install folder';

  @override
  String get clCompItemComponents => 'Components';

  @override
  String get clCompItemEmulator => 'Emulator';

  @override
  String get clCompItemAcceleration => 'Hardware virtualization';

  @override
  String get clCompItemVulkan => 'Graphics';

  @override
  String get clCompItemDisk => 'Disk';

  @override
  String get clCompItemClock => 'System clock';

  @override
  String get clCompCan => 'Available';

  @override
  String get clCompFull => 'Complete';

  @override
  String clCompLeft(String drive, String n) {
    return '$n GB free on $drive:';
  }

  @override
  String get clCompNeed => 'Required components';

  @override
  String get clCompPartTools => 'ADB tools';

  @override
  String get clCompPartEmulator => 'Emulator';

  @override
  String get clCompPartImage => 'System image';

  @override
  String get clCompPartClassicImage => 'Android 14 system image';

  @override
  String get clCompGetting => 'Downloading';

  @override
  String get clCompNo => 'Not downloaded';

  @override
  String get clCompLater => 'Required for new instances';

  @override
  String get clCompOpt => 'Optional components';

  @override
  String get clCompOptBad => 'Could not load optional components';

  @override
  String get clCompOwnLauncherName => 'Light launcher';

  @override
  String get clCompOwnLauncherDesc => 'Lower-overhead home screen';

  @override
  String get clCompOwnImeName => 'PC input method';

  @override
  String get clCompOwnImeDesc => 'Type into Android using your PC IME';

  @override
  String get clCompOwnInstallerName => 'App installer';

  @override
  String get clCompOwnInstallerDesc =>
      'Install and uninstall apps using InstallerX';

  @override
  String clCompUsed(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'instances',
      one: 'instance',
    );
    return 'Used by $n $_temp0';
  }

  @override
  String get clCompUnused => 'Not used by any instance';

  @override
  String get clCompA14 => 'Android 14 instances only';

  @override
  String get clCompFramesFsr => 'For frame generation (Beta)';

  @override
  String get clCompFramesXess => 'For frame generation (Beta)';

  @override
  String get clCompFramesDlss =>
      'For frame generation (Beta); requires NVIDIA RTX 40 series or newer';

  @override
  String clCompFramesFrom(String size) {
    return 'Total $size, downloaded from official vendor release';
  }

  @override
  String clCompFramesDrop(String name) {
    return 'After uninstalling, instances set to $name stop frame generation. You can redownload anytime.';
  }

  @override
  String clCompFramesGone(String name) {
    return 'Uninstalled $name';
  }

  @override
  String get clCompFile => 'Choose files…';

  @override
  String get clCompDown => 'Download';

  @override
  String get clCompFiles => 'Required files';

  @override
  String clCompPack(String file) {
    return 'Select image archive $file or the extracted files below';
  }

  @override
  String clCompKernel(String version) {
    return 'KernelSU module must match kernel $version';
  }

  @override
  String get clCompOfficial => 'Kernel module matches official release';

  @override
  String get clCompTrusted =>
      'Kernel module verified against local checksum only';

  @override
  String get clCompUnreleased => 'KernelSU component not released yet';

  @override
  String clCompSending(int n, String size) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'files',
      one: 'file',
    );
    return 'Transferring $n $_temp0 ($size)';
  }

  @override
  String get clCompWait =>
      'Downloading or importing components; retry when done';

  @override
  String clCompTooMany(int n) {
    return 'Select at most $n files at once';
  }

  @override
  String clCompEmpty(String name) {
    return '“$name” is empty; choose another file';
  }

  @override
  String get clCompAgain => 'Recheck';

  @override
  String get clLicSrc => 'Download source';

  @override
  String get clLicAuto => 'Auto';

  @override
  String get clLicCn => 'Google China';

  @override
  String get clLicTx => 'Tencent';

  @override
  String get clLicOwn => 'Custom';

  @override
  String get clLicUrl => 'Download URL';

  @override
  String get clLicMany => 'Multiple URLs can be separated by commas';

  @override
  String get clLicWait => 'License text will appear after entering a URL';

  @override
  String clLicIng(String name) {
    return 'Loading license from “$name”';
  }

  @override
  String get clLicIngAuto => 'Loading license';

  @override
  String get clLicBad => 'Could not load license';

  @override
  String get clLicBadNote => 'Switch download source or retry later';

  @override
  String clLicFrom(String source) {
    return 'From “$source”';
  }

  @override
  String get clLicText => 'Full license text';

  @override
  String get clLicShop => 'Also download Play Store files';

  @override
  String get clLicNo => 'Decline';

  @override
  String get clLicYes => 'Agree and download';

  @override
  String get clLicRefused => 'Could not start download';

  @override
  String get clLicVendor => 'Check network or retry later';

  @override
  String get clFeedCollect => 'Collect logs';

  @override
  String get clFeedBefore =>
      'Logs stay on this PC and are never uploaded automatically';

  @override
  String get clFeedLocal =>
      'Saved to Desktop (never uploaded automatically). Attach to feedback and review personal info before sharing publicly.';

  @override
  String clFeedLocalAt(String folder) {
    return 'Saved to “$folder” (never uploaded automatically). Attach to feedback and review personal info first.';
  }

  @override
  String get clFeedBig =>
      'Exceeds GitHub 25 MB limit. Uncheck some instances under Included instances and export again.';

  @override
  String get clFeedBad => 'Export failed';

  @override
  String get clFeedAgain => 'Export again';

  @override
  String get clFeedInside => 'Contents and privacy note';

  @override
  String clFeedLeft(int n) {
    return '$n items could not be collected; see summary.txt inside';
  }

  @override
  String get clFeedNoMas =>
      'AUTO-MAS not found. If used, attach logs from its debug folder separately.';

  @override
  String get clFeedWhich => 'Included instances';

  @override
  String get clFeedAll => 'All';

  @override
  String get clFeedNone => 'No instances';

  @override
  String get clFeedNoList =>
      'Could not load instance list; export will omit instances';

  @override
  String get clFeedFull => 'Full system report';

  @override
  String get clFeedFullNote => 'Larger file containing more diagnostic info';

  @override
  String get clFeedFullNeed => 'Available when at least 1 instance is running';

  @override
  String get clFeedFullPick => 'Include at least 1 running instance to enable';

  @override
  String get clFeedCfg => 'Copy config info';

  @override
  String get clFeedDir => 'Open log folder';

  @override
  String get clFeedCopied => 'Copied';

  @override
  String get clFeedUncopied =>
      'Could not copy automatically; select text below to copy';

  @override
  String get clFeedHow => 'Feedback guide';

  @override
  String get clFeedHis => 'Activity history';

  @override
  String get clFeedEmpty => 'No records';

  @override
  String get clFeedMore => 'Details';

  @override
  String get clFeedNow => 'Just now';

  @override
  String get clFeedYesterday => 'Yesterday';

  @override
  String clFeedSec(int sec) {
    return '${sec}s';
  }

  @override
  String get clFeedNoMem =>
      'Insufficient host memory; instance could not start';

  @override
  String get clFeedMemTip =>
      'Close other apps and start again, or lower memory in settings';

  @override
  String get clFeedLessMem => 'Reduce memory';

  @override
  String get clFeedHalf => 'Interrupted on first start';

  @override
  String get clFeedHalfMem =>
      'Insufficient host memory; interrupted on first start';

  @override
  String get clFeedHalfMemTip => 'Close other apps, then continue create';

  @override
  String get clFeedUndone => 'Creation canceled';

  @override
  String get clFeedBadWhy =>
      'Operation failed; export logs and report feedback';

  @override
  String clFeedFreed(String size) {
    return 'Freed $size';
  }

  @override
  String get clFeedCanceled => 'Canceled';

  @override
  String get clFeedTotal => 'Total time';

  @override
  String get clFeedWasOn =>
      'Instance was already running; only reapplied system settings';

  @override
  String get clFeedUnwait => 'Stop waiting';

  @override
  String get clFeedUnwaitNote =>
      'Stop waiting for startup; instance continues booting';

  @override
  String clFeedGameOk(String size) {
    return 'Imported $size';
  }

  @override
  String get clFeedGameBad => 'Import failed';

  @override
  String get clFeedGamePart => 'Import incomplete';

  @override
  String get clFeedGameOther => 'APK differs from source';

  @override
  String clFeedGameFiles(int n) {
    return 'Skipped $n unreadable files';
  }

  @override
  String clFeedGameDirs(String list) {
    return 'Skipped unreadable folders: $list';
  }

  @override
  String clFeedGameGot(String list) {
    return 'Imported data: $list';
  }

  @override
  String clFeedGameLeft(String list) {
    return 'Not imported: $list';
  }

  @override
  String get clFeedGameAgain => 'Retry directly; imported APK is kept';

  @override
  String get clFeedGameOver =>
      'Enable Overwrite installed games before retrying; different APK exists';

  @override
  String get clFeedMsg => 'Messages';

  @override
  String get clFeedNoMsg => 'No messages';

  @override
  String get clUpdTitle => 'Updates';

  @override
  String get clUpdChecking => 'Checking for updates';

  @override
  String clUpdCur(String version) {
    return 'Current version $version';
  }

  @override
  String clUpdAhead(String version) {
    return 'GitHub released $version; MirrorChyan not synced yet';
  }

  @override
  String clUpdCurSize(String version, String size) {
    return 'Current $version, update size $size';
  }

  @override
  String clUpdSize(String size) {
    return 'Update size $size';
  }

  @override
  String clUpdHas(String version) {
    return 'Update available: $version';
  }

  @override
  String clUpdTo(String version) {
    return 'Update to $version';
  }

  @override
  String get clUpdLatest => 'Up to date';

  @override
  String clUpdDone(String version) {
    return 'Updated to $version';
  }

  @override
  String get clUpdCheck => 'Check for updates';

  @override
  String clUpdMin(String version) {
    return 'Update to $version first';
  }

  @override
  String clUpdMinNote(String version) {
    return 'Afterward you can update to $version';
  }

  @override
  String get clUpdPage => 'Open download page';

  @override
  String get clUpdCannot =>
      'This manager does not support auto-update; update via CLI';

  @override
  String get clUpdManual => 'Manual update required on this platform';

  @override
  String get clUpdManualRoot => 'Manual update required for this installation';

  @override
  String get clUpdUnchecked => 'Could not check for updates';

  @override
  String get clUpdBad => 'Could not reach update source';

  @override
  String get clUpdBadGh =>
      'Check network or set an update proxy. Public downloads need no GitHub token.';

  @override
  String get clUpdBadMir =>
      'Check network and CDK, or switch update source to GitHub';

  @override
  String clUpdAsk(int n) {
    return 'Updating requires shutting down $n running instances first (save game progress). Takes a few minutes and restarts manager.';
  }

  @override
  String get clUpdYes => 'Shut down and update';

  @override
  String get clUpdLeave => 'Reopening manager';

  @override
  String get clUpdFail => 'Update failed';

  @override
  String clUpdFailNote(String version) {
    return 'Still on $version; instance data unaffected';
  }

  @override
  String get clUpdSrc => 'Update source';

  @override
  String get clUpdChannel => 'Update channel';

  @override
  String get clUpdChannelStable => 'Stable';

  @override
  String get clUpdChannelBeta => 'Preview';

  @override
  String get clUpdChannelBetaNote =>
      'Preview builds release early and may not be fully tested; back up data first. Switching back waits for a newer stable release.';

  @override
  String clUpdChannelBack(String version) {
    return 'Still on preview $version; will update when a newer stable releases';
  }

  @override
  String get clUpdProxy => 'Update proxy';

  @override
  String get clUpdAddressAuto => 'Auto';

  @override
  String get clUpdProxySet => 'Custom';

  @override
  String get clUpdProxySave => 'Save proxy';

  @override
  String get clUpdAddressReset => 'Restore auto';

  @override
  String get clUpdProxyNote =>
      'Used only for checking and downloading updates; does not affect instances. Supports HTTP, HTTPS, SOCKS5 without auth.';

  @override
  String get clUpdAddressWait =>
      'Wait for current update check to finish before saving';

  @override
  String get clUpdProxyCheck =>
      'Check proxy address or restore automatic proxy';

  @override
  String get clUpdGithubMirror => 'GitHub download mirror';

  @override
  String get clUpdMirrorOff => 'Official only';

  @override
  String get clUpdMirrorCustom => 'Custom first';

  @override
  String get clUpdMirrorSave => 'Save prefix';

  @override
  String get clUpdMirrorNotice =>
      'Full GitHub update downloads try official first, then built-in mirrors. Third-party mirrors see download URL and IP, never credentials.';

  @override
  String get clUpdMirrorNote =>
      'Saving an HTTPS prefix tries your custom mirror before official and built-in mirrors.';

  @override
  String get clUpdMirror => 'MirrorChyan';

  @override
  String get clUpdCdk => 'MirrorChyan CDK';

  @override
  String get clUpdToken => 'GitHub token (optional for public downloads)';

  @override
  String get clUpdCleared => 'Cleared';

  @override
  String get clGenTitle => 'General';

  @override
  String get clGenLang => 'Language';

  @override
  String clGenAuto(String name) {
    return 'Follow system ($name)';
  }

  @override
  String get clGenRoot => 'Install folder';

  @override
  String get clGenOpenRoot => 'Open install folder';

  @override
  String get clGenStat => 'Send usage stats';

  @override
  String get clGenStatNote =>
      'Includes environment and a fixed random ID. Turning off clears the local ID.';

  @override
  String get clGenPrivacy => 'Privacy note';

  @override
  String clGenAbout(String version) {
    return 'ModAVD Manager $version';
  }

  @override
  String get clGenHome => 'GitHub homepage';

  @override
  String get clUsageIng => 'Scanning';

  @override
  String get clUsageAgain => 'Rescan';

  @override
  String get clUsageUsed => 'Used';

  @override
  String clUsageLeft(String n) {
    return '$n GB free';
  }

  @override
  String get clUsageInst => 'Instances';

  @override
  String get clUsageProg => 'Programs & components';

  @override
  String get clUsageCache => 'Downloads & cache';

  @override
  String get clUsageLog => 'Logs';

  @override
  String get clUsageOther => 'Other';

  @override
  String clUsageParts(String data, String system, String other) {
    return 'Data $data, system $system, other $other';
  }

  @override
  String clUsageUnread(int n) {
    return '$n unreadable items excluded';
  }

  @override
  String clUsageLinks(int n) {
    return 'Skipped $n links';
  }

  @override
  String get clUsageTip =>
      'To free space, delete unneeded instances or click Free space under an instance\'s Storage';

  @override
  String clDoneStartOne(String name) {
    return '“$name” started';
  }

  @override
  String clDoneStartMany(int n) {
    return '$n instances started';
  }

  @override
  String clDoneCreateOne(String name) {
    return '“$name” created';
  }

  @override
  String clDoneCreateMany(int n) {
    return '$n instances created';
  }

  @override
  String clDoneForced(String name) {
    return '“$name” force stopped';
  }

  @override
  String get clDoneForcedSaved =>
      'Android did not shut down normally; data was saved';

  @override
  String get clDoneForcedLost =>
      'Android did not shut down normally; last few seconds may be lost';

  @override
  String clDoneStopped(String name) {
    return '“$name” shut down';
  }

  @override
  String get clDoneStoppedCrashed =>
      'Android crashed during shutdown; latest changes may be unsaved';

  @override
  String clDoneSetupLeft(int n) {
    return '$n system setup items incomplete';
  }

  @override
  String clDoneNotes(int n) {
    return '$n notices';
  }

  @override
  String clDoneStartApp(String name, String app) {
    return '“$name” started; opening “$app”';
  }

  @override
  String clDoneAppBad(String name) {
    return '“$name” started, but app failed to open';
  }

  @override
  String clDoneAppNotInstalled(String app) {
    return '“$app” is not installed in this instance. Install and retry.';
  }

  @override
  String clDoneAppLaunchFailed(String app) {
    return '“$app” failed to launch. Check screen or reinstall app.';
  }

  @override
  String clDoneAppTimeout(String app) {
    return '“$app” may still be starting or waiting for permissions/updates. Check screen.';
  }

  @override
  String clDoneGame(String name) {
    return '“$name” launched game';
  }

  @override
  String clDoneGameEnd(String name) {
    return '“$name” game session interrupted';
  }

  @override
  String get clDoneGameWhyRebooted => 'Android rebooted';

  @override
  String get clDoneGameWhyStopped => 'Emulator exited';

  @override
  String get clDoneGameWhyDisconnected => 'Disconnected from instance';

  @override
  String get clDoneGameWhyCanceled => 'Canceled';

  @override
  String clDoneGameWait(String name) {
    return '“$name” opened app; screen not drawn yet';
  }

  @override
  String get clDoneGameLook => 'Check in the emulator window';

  @override
  String clDoneGoesOn(String name) {
    return 'Stopped waiting; “$name” continues starting';
  }

  @override
  String clDoneBridge(String name) {
    return '“$name” restored bridge and started';
  }

  @override
  String get clDoneBridgeNote =>
      'Skipped this update; will auto-update on next release';

  @override
  String clDoneBridgeOff(String name) {
    return '“$name” disabled bridge and started';
  }

  @override
  String get clDoneComp => 'Components downloaded';

  @override
  String clDoneLog(String size) {
    return 'Logs exported ($size)';
  }

  @override
  String clDoneDeleted(String name) {
    return 'Deleted “$name”';
  }

  @override
  String clDoneImported(String name) {
    return 'Games imported to “$name”; sign in again after opening';
  }

  @override
  String clDoneImportPart(int ok, int failed) {
    return 'Imported $ok, $failed failed';
  }

  @override
  String clDoneImportSkip(String name) {
    return 'Games imported to “$name”; some files unreadable';
  }

  @override
  String clDoneApp(String app, String name) {
    return 'Installed “$app” to “$name”';
  }

  @override
  String clDoneFreed(String name, String size) {
    return '“$name” freed $size';
  }

  @override
  String clDoneFreedNone(String name) {
    return '“$name” has no space to free';
  }

  @override
  String clDoneFreedNot(String name) {
    return '“$name” could not reclaim deleted file space';
  }

  @override
  String get clDoneFreedRoot =>
      'Instance lacks root access; compacted storage only. Enable KernelSU and restart to reclaim.';

  @override
  String get clDoneFreedLater => 'Reclaim incomplete; try again later';

  @override
  String clDoneClone(String name) {
    return 'Cloned as “$name”';
  }

  @override
  String get clDoneCloneNote =>
      'Cloned and original instances share device identity; do not sign in to the same account simultaneously';

  @override
  String clDoneRoot(String name) {
    return '“$name” allowed app root requests';
  }

  @override
  String get clDoneRootNote =>
      'Choose authorized apps in KernelSU inside the instance';

  @override
  String clDoneRootOff(String name) {
    return '“$name” revoked root access';
  }

  @override
  String clDoneRootLater(String name) {
    return '“$name” will revoke root access on next start';
  }

  @override
  String clDoneRootLeft(String name) {
    return '“$name” root access not yet revoked';
  }

  @override
  String clDoneShop(String name) {
    return '“$name” installed Play Store';
  }

  @override
  String get clDoneShopNote =>
      'If sign-in says Device not certified, open Play Store in instance settings and copy GSF ID';

  @override
  String clDoneShopPart(String name) {
    return '“$name” Play Store install incomplete';
  }

  @override
  String get clDoneShopPartNote => 'Reinstall or uninstall';

  @override
  String clDoneShopGone(String name) {
    return '“$name” uninstalled Play Store';
  }

  @override
  String clDoneShopLeft(String name) {
    return '“$name” Play Store uninstall incomplete';
  }

  @override
  String get clDoneFiles => 'Component files imported';

  @override
  String get clDoneFilesSame =>
      'Component files already complete; no changes made';

  @override
  String clDoneKsu(String name) {
    return '“$name” enabled KernelSU';
  }

  @override
  String clDoneKsuPart(String name) {
    return '“$name” KernelSU partially enabled';
  }

  @override
  String clDoneKsuOff(String name) {
    return '“$name” disabled KernelSU';
  }

  @override
  String clDoneMods(String name, int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'modules',
      one: 'module',
    );
    return '“$name” installed $n $_temp0';
  }

  @override
  String clDoneModGone(String name) {
    return '“$name” uninstalled module';
  }

  @override
  String clDoneGles(String name, String v) {
    return '“$name” OpenGL ES version set to $v';
  }

  @override
  String clDoneGlesNot(String name) {
    return '“$name” OpenGL ES version could not be changed';
  }

  @override
  String get clDoneAgain => 'Retry';

  @override
  String get clDoneLinked => 'Reconnected';

  @override
  String get clUiDismiss => 'Dismiss';

  @override
  String get clUiTimeout => 'ModAVD background service timed out';

  @override
  String get clUiRetryLater => 'Retry later';

  @override
  String get clUiCopied => 'Copied';

  @override
  String get clUiCopyFailed => 'Could not copy';

  @override
  String get clUiFrameIncomplete => 'Incomplete screen pixel data';

  @override
  String get clUiStep => 'Step';

  @override
  String get clUiAction => 'Action';

  @override
  String get clUiSlot => 'Slot';

  @override
  String get clUiPositionPct => 'Position (%)';

  @override
  String get clUiMillis => 'ms';

  @override
  String get clUiAdjust => 'Adjust';

  @override
  String get clUiPreview => 'Preview';

  @override
  String get clUiPausePreview => 'Pause';

  @override
  String get clUiRedo => 'Redo';

  @override
  String get clUiEditCommands => 'Edit commands…';

  @override
  String get clUiSaveToInstance => 'Save to instance';

  @override
  String get clUiExportSelectedMacro => 'Export selected macro';

  @override
  String get clUiExportAllDraft => 'Export all drafts';

  @override
  String get clUiImportMacro => 'Import macro…';

  @override
  String get clUiRecoverBackup => 'From backup…';

  @override
  String get clUiExtractSeq => 'Extract sequences…';

  @override
  String get clUiCopyMacro => 'Duplicate macro';

  @override
  String get clUiDeleteMacro => 'Delete macro…';

  @override
  String get clUiBind => 'Bind';

  @override
  String get clUiUnbind => 'Unbind';

  @override
  String get clUiAddReleasePhase => 'Add release phase';

  @override
  String get clUiRemoveReleasePhase => 'Remove release phase…';

  @override
  String get clUiPreviewConversion => 'Preview conversion';

  @override
  String get clUiCheckMacro => 'Check macro';

  @override
  String get clUiImportProfile => 'Import profile';

  @override
  String get clUiSaveRewrittenProfile => 'Save rewritten profile';

  @override
  String get clUiSaveRewrittenMacros => 'Save rewritten macros';

  @override
  String get clUiExportReport => 'Export report';

  @override
  String get clUiInspectPositions => 'View convertible points…';

  @override
  String get clUiSpace => 'Space';

  @override
  String get clUiMouseLeft => 'Left click';

  @override
  String get clUiMouseRight => 'Right click';

  @override
  String get clUiMouseMiddle => 'Middle click';

  @override
  String get clUiMouseBack => 'Mouse back';

  @override
  String get clUiMouseForward => 'Mouse forward';

  @override
  String get clRecTitle => 'Recordings';

  @override
  String get clRecEmpty =>
      'No recordings yet. Import a file or record in the emulator window.';

  @override
  String get clRecUndo => 'Undo';

  @override
  String get clRecRedo => 'Redo';

  @override
  String get clRecTarget => 'Target instance';

  @override
  String get clRecCopyTo => 'Copy to instance';

  @override
  String get clRecDone => 'Copied to target instance';

  @override
  String get clRecMerge => 'Append recording';

  @override
  String get clRecSource => 'Recording to append';

  @override
  String get clRecName => 'Recording name';

  @override
  String get clRecDelay => 'Delay (ms)';

  @override
  String get clRecAt => 'Time (ms)';

  @override
  String get clRecOp => 'Event';

  @override
  String get clRecFinger => 'Finger';

  @override
  String get clRecCutBefore => 'Trim before';

  @override
  String get clRecCutAfter => 'Trim after';

  @override
  String get clRecRemove => 'Delete event';

  @override
  String get clRecConfirmDiscard => 'Discard unsaved recording changes?';

  @override
  String get clRecGesture => 'Delete gesture';

  @override
  String get clRecCut => 'Keep each touch down and release together.';

  @override
  String get clRecLast => 'Keep at least one event.';

  @override
  String get clRecConvert => 'Export as single-run macro';

  @override
  String get clRecNormal =>
      'Uses original timing without speed or loop settings';

  @override
  String get clRecFull => 'Each instance can store up to 128 recordings.';

  @override
  String get clRecPrev => 'Previous';

  @override
  String get clRecNext => 'Next';

  @override
  String get clRecTouchDown => 'Press';

  @override
  String get clRecTouchMove => 'Move';

  @override
  String get clRecTouchUp => 'Release';

  @override
  String get clRecChanged => 'Unsaved changes';

  @override
  String get clRecSaved => 'Saved';

  @override
  String get clRecSave => 'Save library';

  @override
  String get clRecAll => 'Export all';

  @override
  String get clRecReload => 'Reload';

  @override
  String get clRecLarge =>
      'Each recording can have up to 60,000 events and last up to one hour.';

  @override
  String get clRecBlank => 'Select a file containing recordings.';

  @override
  String get clRecDelete => 'Delete this recording?';

  @override
  String get clRecSpeed => 'Speed';

  @override
  String get clRecLimit => 'Loop count';

  @override
  String get clRecGap => 'Loop interval (ms)';

  @override
  String get clRecDuration => 'Loop duration (ms)';

  @override
  String get clRecManual => 'Stop manually';

  @override
  String get clRecCount => 'By count';

  @override
  String get clRecDurationMode => 'By duration';

  @override
  String get clRecMode => 'Loop mode';

  @override
  String get workspaceLayout => 'Workspace layout';

  @override
  String get navigationLayout => 'Navigation';

  @override
  String get cardPanelLayout => 'Cards and panels';

  @override
  String get workspaceLayoutHint =>
      'Use the sidebar for client tools or cards and panels for arranging and controlling instances.';

  @override
  String get clMacroRunMode => 'Run mode';

  @override
  String get clMacroOnce => 'Once';

  @override
  String get clMacroHoldLoop => 'Loop while held';

  @override
  String get clMacroToggleLoop => 'Toggle loop';

  @override
  String get clMacroReentry => 'Press again while running';

  @override
  String get clMacroIgnore => 'Ignore';

  @override
  String get clMacroRestart => 'Restart';

  @override
  String get clMacroUnlimited => 'Unlimited';

  @override
  String get clMacroNeedControls =>
      'Preview and export are available offline. To save, open a Next window with macro control support.';

  @override
  String get clMacroWheelUp => 'Wheel up';

  @override
  String get clMacroWheelDown => 'Wheel down';

  @override
  String get clMacroHoldKey =>
      'Use a key that can be held for hold loops or two-phase macros.';

  @override
  String get clMacroUsedTrigger =>
      'Key already bound. Choose another key or unbind it first.';

  @override
  String get clMacroReservedF11 =>
      'F11 toggles full screen. Combine it with Ctrl, Shift or Alt.';
}
