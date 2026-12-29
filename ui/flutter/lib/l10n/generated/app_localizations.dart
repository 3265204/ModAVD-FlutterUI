import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_zh.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('zh'),
  ];

  /// No description provided for @captureUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Preview does not support manual capture for this instance.'**
  String get captureUnavailable;

  /// No description provided for @captureNotVerified.
  ///
  /// In en, this message translates to:
  /// **'Could not verify the instance\'s dedicated ADB connection. No screen was captured.'**
  String get captureNotVerified;

  /// No description provided for @adbOwnerMissing.
  ///
  /// In en, this message translates to:
  /// **'No loopback ADB service was found for this installation.'**
  String get adbOwnerMissing;

  /// No description provided for @captureOwnerChanged.
  ///
  /// In en, this message translates to:
  /// **'The manager or ADB service changed. Capture stopped.'**
  String get captureOwnerChanged;

  /// No description provided for @captureInstanceChanged.
  ///
  /// In en, this message translates to:
  /// **'The instance changed while preparing the capture. No screenshot was shown.'**
  String get captureInstanceChanged;

  /// No description provided for @captureTimeout.
  ///
  /// In en, this message translates to:
  /// **'Manual capture timed out.'**
  String get captureTimeout;

  /// No description provided for @adbStatusInvalid.
  ///
  /// In en, this message translates to:
  /// **'Unexpected ADB device status response.'**
  String get adbStatusInvalid;

  /// No description provided for @adbInstanceAmbiguous.
  ///
  /// In en, this message translates to:
  /// **'The dedicated ADB service did not report one unique online instance.'**
  String get adbInstanceAmbiguous;

  /// No description provided for @adbTransportAmbiguous.
  ///
  /// In en, this message translates to:
  /// **'This ADB device does not have a unique transport ID.'**
  String get adbTransportAmbiguous;

  /// No description provided for @adbImageInvalid.
  ///
  /// In en, this message translates to:
  /// **'ADB did not return a valid PNG image.'**
  String get adbImageInvalid;

  /// No description provided for @adbIncomplete.
  ///
  /// In en, this message translates to:
  /// **'The data returned by ADB is incomplete.'**
  String get adbIncomplete;

  /// No description provided for @adbCaptureRejected.
  ///
  /// In en, this message translates to:
  /// **'The dedicated ADB service rejected the read-only capture.'**
  String get adbCaptureRejected;

  /// No description provided for @adbImageTooLarge.
  ///
  /// In en, this message translates to:
  /// **'The ADB screenshot exceeds the read limit.'**
  String get adbImageTooLarge;

  /// No description provided for @sessionRootMismatch.
  ///
  /// In en, this message translates to:
  /// **'The session does not match the selected installation. Reopen the manager and try again.'**
  String get sessionRootMismatch;

  /// No description provided for @packageEntryOnly.
  ///
  /// In en, this message translates to:
  /// **'Open {executable} in this installation folder. It launches the manager directly, without an advanced connection.'**
  String packageEntryOnly(String executable);

  /// No description provided for @sessionInvalid.
  ///
  /// In en, this message translates to:
  /// **'The bundled session is invalid. Open {executable} in the installation folder again.'**
  String sessionInvalid(String executable);

  /// No description provided for @windowsRequired.
  ///
  /// In en, this message translates to:
  /// **'Local manager launch is not supported on this platform.'**
  String get windowsRequired;

  /// No description provided for @selectLocalDrive.
  ///
  /// In en, this message translates to:
  /// **'Select a valid ModAVD installation folder.'**
  String get selectLocalDrive;

  /// No description provided for @incompleteInstall.
  ///
  /// In en, this message translates to:
  /// **'Select a folder containing both {executable} and the SDK.'**
  String incompleteInstall(String executable);

  /// No description provided for @appDataNotFound.
  ///
  /// In en, this message translates to:
  /// **'Could not find the current user\'s configuration folder.'**
  String get appDataNotFound;

  /// No description provided for @sessionFileInvalid.
  ///
  /// In en, this message translates to:
  /// **'The session file is invalid.'**
  String get sessionFileInvalid;

  /// No description provided for @serviceMissing.
  ///
  /// In en, this message translates to:
  /// **'No manager is running from {executable} in this folder. Open it first or choose Start and connect.'**
  String serviceMissing(String executable);

  /// No description provided for @serviceStartTimeout.
  ///
  /// In en, this message translates to:
  /// **'Timed out waiting for a connection. Check that ModAVD in the selected folder can start on its own.'**
  String get serviceStartTimeout;

  /// No description provided for @routeUnsupported.
  ///
  /// In en, this message translates to:
  /// **'Unsupported manager path.'**
  String get routeUnsupported;

  /// No description provided for @responseTooLarge.
  ///
  /// In en, this message translates to:
  /// **'This data is too large. Browse the original file in its local folder.'**
  String get responseTooLarge;

  /// No description provided for @managerChanged.
  ///
  /// In en, this message translates to:
  /// **'The manager exited or the port owner changed. Reconnect to continue.'**
  String get managerChanged;

  /// No description provided for @sessionExpired.
  ///
  /// In en, this message translates to:
  /// **'The manager session expired. Disconnect and reconnect.'**
  String get sessionExpired;

  /// No description provided for @targetUnavailable.
  ///
  /// In en, this message translates to:
  /// **'The current backend does not support this action or the target no longer exists.'**
  String get targetUnavailable;

  /// No description provided for @managerRequestFailed.
  ///
  /// In en, this message translates to:
  /// **'Manager request failed (HTTP {statusCode}).'**
  String managerRequestFailed(int statusCode);

  /// No description provided for @invalidJsonResponse.
  ///
  /// In en, this message translates to:
  /// **'The manager did not return valid JSON.'**
  String get invalidJsonResponse;

  /// No description provided for @frameUnchanged.
  ///
  /// In en, this message translates to:
  /// **'No new frame is available.'**
  String get frameUnchanged;

  /// No description provided for @invalidInstanceId.
  ///
  /// In en, this message translates to:
  /// **'Invalid instance number.'**
  String get invalidInstanceId;

  /// No description provided for @invalidSnapshot.
  ///
  /// In en, this message translates to:
  /// **'No valid emulator snapshot was received.'**
  String get invalidSnapshot;

  /// No description provided for @oversizedSnapshot.
  ///
  /// In en, this message translates to:
  /// **'The emulator snapshot is too large.'**
  String get oversizedSnapshot;

  /// No description provided for @unsupportedSnapshot.
  ///
  /// In en, this message translates to:
  /// **'Unsupported emulator snapshot format.'**
  String get unsupportedSnapshot;

  /// No description provided for @protocolMismatch.
  ///
  /// In en, this message translates to:
  /// **'The ModAVD version or installation folder does not match. Open ModAVD from the correct installation folder. If the problem persists, reinstall ModAVD.'**
  String get protocolMismatch;

  /// No description provided for @streamUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Status cannot update in real time.'**
  String get streamUnavailable;

  /// No description provided for @projectLogo.
  ///
  /// In en, this message translates to:
  /// **'ModAVD project logo'**
  String get projectLogo;

  /// No description provided for @close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// No description provided for @emulators.
  ///
  /// In en, this message translates to:
  /// **'Emulators'**
  String get emulators;

  /// No description provided for @requestInProgress.
  ///
  /// In en, this message translates to:
  /// **'Wait for the previous request to finish.'**
  String get requestInProgress;

  /// No description provided for @waitForConnection.
  ///
  /// In en, this message translates to:
  /// **'Wait for the local service to reconnect.'**
  String get waitForConnection;

  /// No description provided for @shortcutConflictSaved.
  ///
  /// In en, this message translates to:
  /// **'Settings saved, but the boss key is already in use. Choose a different shortcut.'**
  String get shortcutConflictSaved;

  /// No description provided for @backgroundTask.
  ///
  /// In en, this message translates to:
  /// **'Background task'**
  String get backgroundTask;

  /// No description provided for @taskQueued.
  ///
  /// In en, this message translates to:
  /// **'{task} queued'**
  String taskQueued(String task);

  /// No description provided for @tasksQueued.
  ///
  /// In en, this message translates to:
  /// **'Queued {count} {count, plural, one{task} other{tasks}}'**
  String tasksQueued(int count);

  /// No description provided for @refreshIncomplete.
  ///
  /// In en, this message translates to:
  /// **'Request submitted, but the status could not be refreshed. Do not submit it again.'**
  String get refreshIncomplete;

  /// No description provided for @confirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get confirm;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @unavailable.
  ///
  /// In en, this message translates to:
  /// **'Unable to load'**
  String get unavailable;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @fieldRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter a value for “{fieldName}”.'**
  String fieldRequired(String fieldName);

  /// No description provided for @fieldInteger.
  ///
  /// In en, this message translates to:
  /// **'“{fieldName}” must be a whole number.'**
  String fieldInteger(String fieldName);

  /// No description provided for @advanced.
  ///
  /// In en, this message translates to:
  /// **'Advanced settings'**
  String get advanced;

  /// No description provided for @requirementsUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Could not read the required components.'**
  String get requirementsUnavailable;

  /// No description provided for @nextNotReady.
  ///
  /// In en, this message translates to:
  /// **'The Next emulator program is not ready'**
  String get nextNotReady;

  /// No description provided for @missingClassicProgram.
  ///
  /// In en, this message translates to:
  /// **'The Classic emulator program is missing'**
  String get missingClassicProgram;

  /// No description provided for @nextPackageRequired.
  ///
  /// In en, this message translates to:
  /// **'Get the full package that includes Next, or use Classic for now.'**
  String get nextPackageRequired;

  /// No description provided for @programNotDownloadable.
  ///
  /// In en, this message translates to:
  /// **'Downloading components cannot restore the emulator program.'**
  String get programNotDownloadable;

  /// No description provided for @useClassic.
  ///
  /// In en, this message translates to:
  /// **'Use Classic for now'**
  String get useClassic;

  /// No description provided for @getFullPackage.
  ///
  /// In en, this message translates to:
  /// **'Get the full package'**
  String get getFullPackage;

  /// No description provided for @createEmulator.
  ///
  /// In en, this message translates to:
  /// **'New emulator'**
  String get createEmulator;

  /// No description provided for @name.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get name;

  /// No description provided for @automaticName.
  ///
  /// In en, this message translates to:
  /// **'Name automatically'**
  String get automaticName;

  /// No description provided for @create.
  ///
  /// In en, this message translates to:
  /// **'Create'**
  String get create;

  /// No description provided for @insufficientSlots.
  ///
  /// In en, this message translates to:
  /// **'There are not enough free instance slots.'**
  String get insufficientSlots;

  /// No description provided for @createNotAcknowledged.
  ///
  /// In en, this message translates to:
  /// **'The request was sent, but no tasks were returned. Refresh before trying again.'**
  String get createNotAcknowledged;

  /// No description provided for @partialCreate.
  ///
  /// In en, this message translates to:
  /// **'Only {received} of {expected} creation tasks were returned.'**
  String partialCreate(int received, int expected);

  /// No description provided for @all.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get all;

  /// No description provided for @downloadRequired.
  ///
  /// In en, this message translates to:
  /// **'Download required: {components}'**
  String downloadRequired(String components);

  /// No description provided for @pendingEmulator.
  ///
  /// In en, this message translates to:
  /// **'Simulator ready to create'**
  String get pendingEmulator;

  /// No description provided for @pendingEmulators.
  ///
  /// In en, this message translates to:
  /// **'{count} {count, plural, one{simulator} other{simulators}} ready to create'**
  String pendingEmulators(int count);

  /// No description provided for @createAfterDownload.
  ///
  /// In en, this message translates to:
  /// **'Continue creating after the download'**
  String get createAfterDownload;

  /// No description provided for @createDraftRetained.
  ///
  /// In en, this message translates to:
  /// **'Download incomplete. Your settings are retained.'**
  String get createDraftRetained;

  /// No description provided for @discardCreation.
  ///
  /// In en, this message translates to:
  /// **'Discard creation'**
  String get discardCreation;

  /// No description provided for @waitingForDownload.
  ///
  /// In en, this message translates to:
  /// **'Waiting for download'**
  String get waitingForDownload;

  /// No description provided for @continueCreation.
  ///
  /// In en, this message translates to:
  /// **'Continue creating'**
  String get continueCreation;

  /// No description provided for @creatingEmulator.
  ///
  /// In en, this message translates to:
  /// **'Creating emulator #{index}'**
  String creatingEmulator(String index);

  /// No description provided for @missingNextProgram.
  ///
  /// In en, this message translates to:
  /// **'The Next emulator program is missing'**
  String get missingNextProgram;

  /// No description provided for @componentsMissing.
  ///
  /// In en, this message translates to:
  /// **'Components required'**
  String get componentsMissing;

  /// No description provided for @downloadMissing.
  ///
  /// In en, this message translates to:
  /// **'Download missing components'**
  String get downloadMissing;

  /// No description provided for @noEngine.
  ///
  /// In en, this message translates to:
  /// **'No emulator engine is available.'**
  String get noEngine;

  /// No description provided for @bulkCreate.
  ///
  /// In en, this message translates to:
  /// **'Create in bulk'**
  String get bulkCreate;

  /// No description provided for @createCount.
  ///
  /// In en, this message translates to:
  /// **'Number of instances'**
  String get createCount;

  /// No description provided for @decreaseCreateCount.
  ///
  /// In en, this message translates to:
  /// **'Decrease instance count'**
  String get decreaseCreateCount;

  /// No description provided for @increaseCreateCount.
  ///
  /// In en, this message translates to:
  /// **'Increase instance count'**
  String get increaseCreateCount;

  /// No description provided for @batchCapacity.
  ///
  /// In en, this message translates to:
  /// **'{count} in this batch · Up to {available} free slots based on the list'**
  String batchCapacity(int count, int available);

  /// No description provided for @engine.
  ///
  /// In en, this message translates to:
  /// **'Engine'**
  String get engine;

  /// No description provided for @classicAndroid14.
  ///
  /// In en, this message translates to:
  /// **'Classic · Android 14'**
  String get classicAndroid14;

  /// No description provided for @displayAndStorage.
  ///
  /// In en, this message translates to:
  /// **'Display and storage'**
  String get displayAndStorage;

  /// No description provided for @resolution.
  ///
  /// In en, this message translates to:
  /// **'Resolution'**
  String get resolution;

  /// No description provided for @defaultOption.
  ///
  /// In en, this message translates to:
  /// **'Default'**
  String get defaultOption;

  /// No description provided for @orientation.
  ///
  /// In en, this message translates to:
  /// **'Orientation'**
  String get orientation;

  /// No description provided for @landscape.
  ///
  /// In en, this message translates to:
  /// **'Landscape'**
  String get landscape;

  /// No description provided for @portrait.
  ///
  /// In en, this message translates to:
  /// **'Portrait'**
  String get portrait;

  /// No description provided for @density.
  ///
  /// In en, this message translates to:
  /// **'Display density'**
  String get density;

  /// No description provided for @dataDisk.
  ///
  /// In en, this message translates to:
  /// **'Data disk'**
  String get dataDisk;

  /// No description provided for @useDefault.
  ///
  /// In en, this message translates to:
  /// **'Use default'**
  String get useDefault;

  /// No description provided for @nextDiskAtCreation.
  ///
  /// In en, this message translates to:
  /// **'Next storage size can only be set when creating the emulator.'**
  String get nextDiskAtCreation;

  /// No description provided for @reading.
  ///
  /// In en, this message translates to:
  /// **'Loading…'**
  String get reading;

  /// No description provided for @createEmulators.
  ///
  /// In en, this message translates to:
  /// **'Create {count} {count, plural, one{emulator} other{emulators}}'**
  String createEmulators(int count);

  /// No description provided for @instanceNotFound.
  ///
  /// In en, this message translates to:
  /// **'Instance not found'**
  String get instanceNotFound;

  /// No description provided for @instanceRemoved.
  ///
  /// In en, this message translates to:
  /// **'The instance was removed or the connection just changed.'**
  String get instanceRemoved;

  /// No description provided for @overview.
  ///
  /// In en, this message translates to:
  /// **'Overview'**
  String get overview;

  /// No description provided for @configuration.
  ///
  /// In en, this message translates to:
  /// **'Configuration'**
  String get configuration;

  /// No description provided for @apps.
  ///
  /// In en, this message translates to:
  /// **'Apps'**
  String get apps;

  /// No description provided for @screen.
  ///
  /// In en, this message translates to:
  /// **'Screen'**
  String get screen;

  /// No description provided for @system.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get system;

  /// No description provided for @keyMappings.
  ///
  /// In en, this message translates to:
  /// **'Key mapping'**
  String get keyMappings;

  /// No description provided for @logs.
  ///
  /// In en, this message translates to:
  /// **'Logs'**
  String get logs;

  /// No description provided for @instanceEngine.
  ///
  /// In en, this message translates to:
  /// **'#{index}    ·    {engineName} engine'**
  String instanceEngine(String index, String engineName);

  /// No description provided for @shutDown.
  ///
  /// In en, this message translates to:
  /// **'Shut down'**
  String get shutDown;

  /// No description provided for @start.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get start;

  /// No description provided for @emulatorLog.
  ///
  /// In en, this message translates to:
  /// **'Emulator log'**
  String get emulatorLog;

  /// No description provided for @lastLogLines.
  ///
  /// In en, this message translates to:
  /// **'Shows the last 300 lines.'**
  String get lastLogLines;

  /// No description provided for @view.
  ///
  /// In en, this message translates to:
  /// **'View'**
  String get view;

  /// No description provided for @androidLog.
  ///
  /// In en, this message translates to:
  /// **'Android log'**
  String get androidLog;

  /// No description provided for @recentLogcat.
  ///
  /// In en, this message translates to:
  /// **'Shows recent Logcat output.'**
  String get recentLogcat;

  /// No description provided for @liveLogcatHint.
  ///
  /// In en, this message translates to:
  /// **'Select View to read the last 2,000 logcat lines from the running instance.'**
  String get liveLogcatHint;

  /// No description provided for @androidCrashLog.
  ///
  /// In en, this message translates to:
  /// **'Android crash log'**
  String get androidCrashLog;

  /// No description provided for @androidCrashLogHint.
  ///
  /// In en, this message translates to:
  /// **'Select View to read the Android crash buffer and Unity CRASH logs from the running instance.'**
  String get androidCrashLogHint;

  /// No description provided for @crashLogIsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No recent crash reports found. Check again after an app crashes.'**
  String get crashLogIsEmpty;

  /// No description provided for @logsDirectory.
  ///
  /// In en, this message translates to:
  /// **'Log folder'**
  String get logsDirectory;

  /// No description provided for @openInExplorer.
  ///
  /// In en, this message translates to:
  /// **'Opens in File Explorer.'**
  String get openInExplorer;

  /// No description provided for @open.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get open;

  /// No description provided for @instanceDiagnostics.
  ///
  /// In en, this message translates to:
  /// **'Instance diagnostics'**
  String get instanceDiagnostics;

  /// No description provided for @diagnosticsCleanupHint.
  ///
  /// In en, this message translates to:
  /// **'Checks which files will be removed before turning off diagnostics.'**
  String get diagnosticsCleanupHint;

  /// No description provided for @disableDiagnostics.
  ///
  /// In en, this message translates to:
  /// **'Turn off diagnostics'**
  String get disableDiagnostics;

  /// No description provided for @enableDiagnostics.
  ///
  /// In en, this message translates to:
  /// **'Turn on diagnostics'**
  String get enableDiagnostics;

  /// No description provided for @instanceActions.
  ///
  /// In en, this message translates to:
  /// **'Instance actions'**
  String get instanceActions;

  /// No description provided for @openInstanceFolder.
  ///
  /// In en, this message translates to:
  /// **'Open emulator folder'**
  String get openInstanceFolder;

  /// No description provided for @launchAppMenu.
  ///
  /// In en, this message translates to:
  /// **'Start and open an app…'**
  String get launchAppMenu;

  /// No description provided for @cloneMenu.
  ///
  /// In en, this message translates to:
  /// **'Clone…'**
  String get cloneMenu;

  /// No description provided for @compactDisk.
  ///
  /// In en, this message translates to:
  /// **'Compact disk'**
  String get compactDisk;

  /// No description provided for @compactDiskTitle.
  ///
  /// In en, this message translates to:
  /// **'Compact the data disk for “{instanceName}”?'**
  String compactDiskTitle(String instanceName);

  /// No description provided for @compactDiskWarning.
  ///
  /// In en, this message translates to:
  /// **'Compacts powered-off instances only. Do not start the emulator or shut down the computer during compaction. Compaction is skipped if the expected savings are too small.'**
  String get compactDiskWarning;

  /// No description provided for @restoreBridge.
  ///
  /// In en, this message translates to:
  /// **'Restore translation bridge'**
  String get restoreBridge;

  /// No description provided for @restoreBridgeTitle.
  ///
  /// In en, this message translates to:
  /// **'Restore the translation bridge from backup?'**
  String get restoreBridgeTitle;

  /// No description provided for @restoreBridgeWarning.
  ///
  /// In en, this message translates to:
  /// **'This replaces the translation bridge in this instance. Back it up first.'**
  String get restoreBridgeWarning;

  /// No description provided for @forceShutdownMenu.
  ///
  /// In en, this message translates to:
  /// **'Force stop…'**
  String get forceShutdownMenu;

  /// No description provided for @forceShutdownTitle.
  ///
  /// In en, this message translates to:
  /// **'Force stop the instance?'**
  String get forceShutdownTitle;

  /// No description provided for @forceShutdownWarning.
  ///
  /// In en, this message translates to:
  /// **'This skips normal shutdown and may corrupt data.'**
  String get forceShutdownWarning;

  /// No description provided for @cancelCreationMenu.
  ///
  /// In en, this message translates to:
  /// **'Cancel initialization'**
  String get cancelCreationMenu;

  /// No description provided for @cancelCreationTitle.
  ///
  /// In en, this message translates to:
  /// **'Cancel initialization?'**
  String get cancelCreationTitle;

  /// No description provided for @cancelCreationWarning.
  ///
  /// In en, this message translates to:
  /// **'Initialization will be interrupted.'**
  String get cancelCreationWarning;

  /// No description provided for @removeInstance.
  ///
  /// In en, this message translates to:
  /// **'Remove instance'**
  String get removeInstance;

  /// No description provided for @deleteInstanceMenu.
  ///
  /// In en, this message translates to:
  /// **'Delete “{instanceName}”…'**
  String deleteInstanceMenu(String instanceName);

  /// No description provided for @backupBeforeDelete.
  ///
  /// In en, this message translates to:
  /// **'This removes apps, accounts, and local data. Shut down the instance and back up first.'**
  String get backupBeforeDelete;

  /// No description provided for @deleteMenu.
  ///
  /// In en, this message translates to:
  /// **'Delete…'**
  String get deleteMenu;

  /// No description provided for @loadConfiguration.
  ///
  /// In en, this message translates to:
  /// **'Load settings'**
  String get loadConfiguration;

  /// No description provided for @configuredCapacity.
  ///
  /// In en, this message translates to:
  /// **'Configured capacity: {capacity} GB'**
  String configuredCapacity(String capacity);

  /// No description provided for @storageUsed.
  ///
  /// In en, this message translates to:
  /// **'PC storage used: {size}'**
  String storageUsed(String size);

  /// No description provided for @androidFreeSpace.
  ///
  /// In en, this message translates to:
  /// **'Android free space at last check: {size}'**
  String androidFreeSpace(String size);

  /// No description provided for @processor.
  ///
  /// In en, this message translates to:
  /// **'Processor'**
  String get processor;

  /// No description provided for @coreCount.
  ///
  /// In en, this message translates to:
  /// **'{count} {count, plural, one{core} other{cores}}'**
  String coreCount(int count);

  /// No description provided for @memory.
  ///
  /// In en, this message translates to:
  /// **'Memory'**
  String get memory;

  /// No description provided for @displaySettings.
  ///
  /// In en, this message translates to:
  /// **'Display settings'**
  String get displaySettings;

  /// No description provided for @playStore.
  ///
  /// In en, this message translates to:
  /// **'Google Play Store'**
  String get playStore;

  /// No description provided for @bridge.
  ///
  /// In en, this message translates to:
  /// **'Device bridge'**
  String get bridge;

  /// No description provided for @installedComponents.
  ///
  /// In en, this message translates to:
  /// **'Installed components'**
  String get installedComponents;

  /// No description provided for @adbConnection.
  ///
  /// In en, this message translates to:
  /// **'ADB connection'**
  String get adbConnection;

  /// No description provided for @noConnectionAddress.
  ///
  /// In en, this message translates to:
  /// **'This emulator has not reported a connection address.'**
  String get noConnectionAddress;

  /// No description provided for @startToCopy.
  ///
  /// In en, this message translates to:
  /// **'Start the emulator to copy its connection address.'**
  String get startToCopy;

  /// No description provided for @copyAddress.
  ///
  /// In en, this message translates to:
  /// **'Copy connection address'**
  String get copyAddress;

  /// No description provided for @addressCopied.
  ///
  /// In en, this message translates to:
  /// **'Connection address copied'**
  String get addressCopied;

  /// No description provided for @permanentDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Permanently delete {id} {instanceName}?'**
  String permanentDeleteTitle(String id, String instanceName);

  /// No description provided for @permanentDeleteWarning.
  ///
  /// In en, this message translates to:
  /// **'Apps, game progress, and saved data in this instance cannot be recovered.'**
  String get permanentDeleteWarning;

  /// No description provided for @deletePermanently.
  ///
  /// In en, this message translates to:
  /// **'Permanently delete'**
  String get deletePermanently;

  /// No description provided for @instanceChanged.
  ///
  /// In en, this message translates to:
  /// **'The instance state changed. Refresh and check again.'**
  String get instanceChanged;

  /// No description provided for @instanceDeleted.
  ///
  /// In en, this message translates to:
  /// **'Deleted {id}.'**
  String instanceDeleted(String id);

  /// No description provided for @cloneInstanceTitle.
  ///
  /// In en, this message translates to:
  /// **'Clone “{instanceName}”…'**
  String cloneInstanceTitle(String instanceName);

  /// No description provided for @newName.
  ///
  /// In en, this message translates to:
  /// **'New name'**
  String get newName;

  /// No description provided for @autoNameHint.
  ///
  /// In en, this message translates to:
  /// **'Generate a name automatically'**
  String get autoNameHint;

  /// No description provided for @cloneWarning.
  ///
  /// In en, this message translates to:
  /// **'Copies apps, accounts, and data from the original instance. Make sure there is enough disk space.'**
  String get cloneWarning;

  /// No description provided for @clone.
  ///
  /// In en, this message translates to:
  /// **'Clone'**
  String get clone;

  /// No description provided for @launchApp.
  ///
  /// In en, this message translates to:
  /// **'Launch an Android app'**
  String get launchApp;

  /// No description provided for @packageActivity.
  ///
  /// In en, this message translates to:
  /// **'Package name / Activity'**
  String get packageActivity;

  /// No description provided for @logLevel.
  ///
  /// In en, this message translates to:
  /// **'Severity'**
  String get logLevel;

  /// No description provided for @logVerbose.
  ///
  /// In en, this message translates to:
  /// **'Verbose'**
  String get logVerbose;

  /// No description provided for @logDebug.
  ///
  /// In en, this message translates to:
  /// **'Debug'**
  String get logDebug;

  /// No description provided for @logInformation.
  ///
  /// In en, this message translates to:
  /// **'Info'**
  String get logInformation;

  /// No description provided for @logWarning.
  ///
  /// In en, this message translates to:
  /// **'Warning'**
  String get logWarning;

  /// No description provided for @logError.
  ///
  /// In en, this message translates to:
  /// **'Error'**
  String get logError;

  /// No description provided for @logFatal.
  ///
  /// In en, this message translates to:
  /// **'Fatal'**
  String get logFatal;

  /// No description provided for @logIsEmpty.
  ///
  /// In en, this message translates to:
  /// **'The log is empty.'**
  String get logIsEmpty;

  /// No description provided for @logNoMatchingLines.
  ///
  /// In en, this message translates to:
  /// **'No lines match this severity.'**
  String get logNoMatchingLines;

  /// No description provided for @copyFullLog.
  ///
  /// In en, this message translates to:
  /// **'Copy full log'**
  String get copyFullLog;

  /// No description provided for @logTitle.
  ///
  /// In en, this message translates to:
  /// **'Log · {kind}'**
  String logTitle(String kind);

  /// No description provided for @diagnosticsPrivacy.
  ///
  /// In en, this message translates to:
  /// **'Collects debugging information. Logs may contain private information.'**
  String get diagnosticsPrivacy;

  /// No description provided for @diagnosticsPoolNotice.
  ///
  /// In en, this message translates to:
  /// **'Older logs from other instances in this installation may also be removed to stay within the shared 1 GB limit.'**
  String get diagnosticsPoolNotice;

  /// No description provided for @diagnosticsCleaned.
  ///
  /// In en, this message translates to:
  /// **'Diagnostics off. Removed {count} {count, plural, one{file} other{files}} ({size}).'**
  String diagnosticsCleaned(int count, String size);

  /// No description provided for @diagnosticsEnabled.
  ///
  /// In en, this message translates to:
  /// **'Instance diagnostics are on.'**
  String get diagnosticsEnabled;

  /// No description provided for @diagnosticsOffUncounted.
  ///
  /// In en, this message translates to:
  /// **'Diagnostics are off. The service did not report how many files were removed.'**
  String get diagnosticsOffUncounted;

  /// No description provided for @diagnosticsCleanup.
  ///
  /// In en, this message translates to:
  /// **'About {count} {count, plural, one{diagnostic file} other{diagnostic files}} ({size} total) will be removed. Turn off diagnostics?'**
  String diagnosticsCleanup(int count, String size);

  /// No description provided for @disableDiagnosticsTitle.
  ///
  /// In en, this message translates to:
  /// **'Turn off instance diagnostics?'**
  String get disableDiagnosticsTitle;

  /// No description provided for @enableDiagnosticsTitle.
  ///
  /// In en, this message translates to:
  /// **'Turn on instance diagnostics?'**
  String get enableDiagnosticsTitle;

  /// No description provided for @installApk.
  ///
  /// In en, this message translates to:
  /// **'Install APK'**
  String get installApk;

  /// No description provided for @chooseApkHint.
  ///
  /// In en, this message translates to:
  /// **'Select an Android installer from this computer.'**
  String get chooseApkHint;

  /// No description provided for @startToInstall.
  ///
  /// In en, this message translates to:
  /// **'Start the simulator to install an APK'**
  String get startToInstall;

  /// No description provided for @chooseFile.
  ///
  /// In en, this message translates to:
  /// **'Select file…'**
  String get chooseFile;

  /// No description provided for @importGameFromEmulator.
  ///
  /// In en, this message translates to:
  /// **'Import a game from another emulator'**
  String get importGameFromEmulator;

  /// No description provided for @gameSourceHint.
  ///
  /// In en, this message translates to:
  /// **'Browse supported instances from MuMu, LDPlayer, and other emulators.'**
  String get gameSourceHint;

  /// No description provided for @chooseSource.
  ///
  /// In en, this message translates to:
  /// **'Choose a source…'**
  String get chooseSource;

  /// No description provided for @appProxy.
  ///
  /// In en, this message translates to:
  /// **'App proxy'**
  String get appProxy;

  /// No description provided for @proxyEnabled.
  ///
  /// In en, this message translates to:
  /// **'Proxy on'**
  String get proxyEnabled;

  /// No description provided for @proxyDisabled.
  ///
  /// In en, this message translates to:
  /// **'Proxy off'**
  String get proxyDisabled;

  /// No description provided for @selectedApps.
  ///
  /// In en, this message translates to:
  /// **'Selected {count} {count, plural, one{app} other{apps}}. {error}'**
  String selectedApps(int count, String error);

  /// No description provided for @configureMenu.
  ///
  /// In en, this message translates to:
  /// **'Configure…'**
  String get configureMenu;

  /// No description provided for @readSystemProxy.
  ///
  /// In en, this message translates to:
  /// **'Read system proxy'**
  String get readSystemProxy;

  /// No description provided for @systemProxySuggestion.
  ///
  /// In en, this message translates to:
  /// **'System proxy recommendation'**
  String get systemProxySuggestion;

  /// No description provided for @testAddress.
  ///
  /// In en, this message translates to:
  /// **'Test address…'**
  String get testAddress;

  /// No description provided for @proxyDetails.
  ///
  /// In en, this message translates to:
  /// **'Proxy details'**
  String get proxyDetails;

  /// No description provided for @installedApps.
  ///
  /// In en, this message translates to:
  /// **'Installed apps'**
  String get installedApps;

  /// No description provided for @appList.
  ///
  /// In en, this message translates to:
  /// **'App list'**
  String get appList;

  /// No description provided for @readAppsHint.
  ///
  /// In en, this message translates to:
  /// **'Reads package names, app names, and UIDs only on request.'**
  String get readAppsHint;

  /// No description provided for @startAndroidFirst.
  ///
  /// In en, this message translates to:
  /// **'Start Android first.'**
  String get startAndroidFirst;

  /// No description provided for @installedAppCount.
  ///
  /// In en, this message translates to:
  /// **'Installed apps ({count})'**
  String installedAppCount(int count);

  /// No description provided for @unnamed.
  ///
  /// In en, this message translates to:
  /// **'Unnamed'**
  String get unnamed;

  /// No description provided for @enable.
  ///
  /// In en, this message translates to:
  /// **'Enable'**
  String get enable;

  /// No description provided for @proxyServer.
  ///
  /// In en, this message translates to:
  /// **'Proxy server'**
  String get proxyServer;

  /// No description provided for @proxyServerHint.
  ///
  /// In en, this message translates to:
  /// **'auto or host:port'**
  String get proxyServerHint;

  /// No description provided for @packageList.
  ///
  /// In en, this message translates to:
  /// **'One app package name per line'**
  String get packageList;

  /// No description provided for @proxyWarning.
  ///
  /// In en, this message translates to:
  /// **'Applies immediately to running instances. Use only trusted proxies without usernames or passwords.'**
  String get proxyWarning;

  /// No description provided for @noProxyCredentials.
  ///
  /// In en, this message translates to:
  /// **'Enter a server address without credentials.'**
  String get noProxyCredentials;

  /// No description provided for @testProxy.
  ///
  /// In en, this message translates to:
  /// **'Test proxy'**
  String get testProxy;

  /// No description provided for @managedProxyAddress.
  ///
  /// In en, this message translates to:
  /// **'Proxy address to test'**
  String get managedProxyAddress;

  /// No description provided for @proxyTestHint.
  ///
  /// In en, this message translates to:
  /// **'The backend will connect to this address to test connectivity and DNS.'**
  String get proxyTestHint;

  /// No description provided for @testAction.
  ///
  /// In en, this message translates to:
  /// **'Test'**
  String get testAction;

  /// No description provided for @proxyHostAddress.
  ///
  /// In en, this message translates to:
  /// **'Address on this computer'**
  String get proxyHostAddress;

  /// No description provided for @proxyProtocol.
  ///
  /// In en, this message translates to:
  /// **'Detected protocol'**
  String get proxyProtocol;

  /// No description provided for @proxyProbeScope.
  ///
  /// In en, this message translates to:
  /// **'Tested from this computer. This does not confirm that Android apps are using the proxy.'**
  String get proxyProbeScope;

  /// No description provided for @proxyTest.
  ///
  /// In en, this message translates to:
  /// **'Proxy test result'**
  String get proxyTest;

  /// No description provided for @viewScreen.
  ///
  /// In en, this message translates to:
  /// **'View screen'**
  String get viewScreen;

  /// No description provided for @screenControlHint.
  ///
  /// In en, this message translates to:
  /// **'Click the screen to interact with the emulator.'**
  String get screenControlHint;

  /// No description provided for @saveScreenshot.
  ///
  /// In en, this message translates to:
  /// **'Save screenshot…'**
  String get saveScreenshot;

  /// No description provided for @screenshotSaved.
  ///
  /// In en, this message translates to:
  /// **'Screenshot saved.'**
  String get screenshotSaved;

  /// No description provided for @applying.
  ///
  /// In en, this message translates to:
  /// **'Applying…'**
  String get applying;

  /// No description provided for @bridgeRequired.
  ///
  /// In en, this message translates to:
  /// **'Install the translation bridge first'**
  String get bridgeRequired;

  /// No description provided for @experimentalGles.
  ///
  /// In en, this message translates to:
  /// **'Report GLES 3.2 (experimental)'**
  String get experimentalGles;

  /// No description provided for @changeUnconfirmed.
  ///
  /// In en, this message translates to:
  /// **'The change could not be confirmed.'**
  String get changeUnconfirmed;

  /// No description provided for @applyFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not apply'**
  String get applyFailed;

  /// No description provided for @restartToApply.
  ///
  /// In en, this message translates to:
  /// **'Restart the emulator to apply this change?'**
  String get restartToApply;

  /// No description provided for @restartWarning.
  ///
  /// In en, this message translates to:
  /// **'The emulator will restart once. Save your game progress first.'**
  String get restartWarning;

  /// No description provided for @restartAndApply.
  ///
  /// In en, this message translates to:
  /// **'Restart and apply'**
  String get restartAndApply;

  /// No description provided for @componentsWarning.
  ///
  /// In en, this message translates to:
  /// **'System features may require an Android restart. Back up before making changes.'**
  String get componentsWarning;

  /// No description provided for @incompleteInstallStatus.
  ///
  /// In en, this message translates to:
  /// **'Installation incomplete'**
  String get incompleteInstallStatus;

  /// No description provided for @installed.
  ///
  /// In en, this message translates to:
  /// **'Installed'**
  String get installed;

  /// No description provided for @notInstalled.
  ///
  /// In en, this message translates to:
  /// **'Not installed'**
  String get notInstalled;

  /// No description provided for @removeMenu.
  ///
  /// In en, this message translates to:
  /// **'Remove…'**
  String get removeMenu;

  /// No description provided for @installMenu.
  ///
  /// In en, this message translates to:
  /// **'Install…'**
  String get installMenu;

  /// No description provided for @remove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get remove;

  /// No description provided for @install.
  ///
  /// In en, this message translates to:
  /// **'Install'**
  String get install;

  /// No description provided for @playRemovalWarning.
  ///
  /// In en, this message translates to:
  /// **'Removes the Store and its updates. On Next, this also removes services from the overlay.'**
  String get playRemovalWarning;

  /// No description provided for @playInstallWarning.
  ///
  /// In en, this message translates to:
  /// **'Uses Google components from the installation folder. The instance may restart.'**
  String get playInstallWarning;

  /// No description provided for @viewGsfId.
  ///
  /// In en, this message translates to:
  /// **'View GSF ID for registration'**
  String get viewGsfId;

  /// No description provided for @gsfPrivacy.
  ///
  /// In en, this message translates to:
  /// **'GSF ID · Do not post publicly'**
  String get gsfPrivacy;

  /// No description provided for @graphicsCompatibility.
  ///
  /// In en, this message translates to:
  /// **'Graphics compatibility'**
  String get graphicsCompatibility;

  /// No description provided for @graphicsHint.
  ///
  /// In en, this message translates to:
  /// **'Overrides the reported version; it does not add hardware capabilities.'**
  String get graphicsHint;

  /// No description provided for @rootWarning.
  ///
  /// In en, this message translates to:
  /// **'Not installed. Enabling it changes Android\'s permission boundaries.'**
  String get rootWarning;

  /// No description provided for @uninstallMenu.
  ///
  /// In en, this message translates to:
  /// **'Uninstall…'**
  String get uninstallMenu;

  /// No description provided for @removeKernelSuTitle.
  ///
  /// In en, this message translates to:
  /// **'Uninstall KernelSU?'**
  String get removeKernelSuTitle;

  /// No description provided for @installKernelSuTitle.
  ///
  /// In en, this message translates to:
  /// **'Install KernelSU?'**
  String get installKernelSuTitle;

  /// No description provided for @kernelSuRemovalHint.
  ///
  /// In en, this message translates to:
  /// **'This uninstalls KernelSU and keeps module data.'**
  String get kernelSuRemovalHint;

  /// No description provided for @kernelSuInstallWarning.
  ///
  /// In en, this message translates to:
  /// **'Use only trusted components on your own test instances. This changes the boot image and may affect app compatibility.'**
  String get kernelSuInstallWarning;

  /// No description provided for @moduleList.
  ///
  /// In en, this message translates to:
  /// **'Modules'**
  String get moduleList;

  /// No description provided for @installModuleMenu.
  ///
  /// In en, this message translates to:
  /// **'Install module…'**
  String get installModuleMenu;

  /// No description provided for @installTrustedModule.
  ///
  /// In en, this message translates to:
  /// **'Install a trusted module (root)'**
  String get installTrustedModule;

  /// No description provided for @removeModuleMenu.
  ///
  /// In en, this message translates to:
  /// **'Remove module…'**
  String get removeModuleMenu;

  /// No description provided for @noSystemComponents.
  ///
  /// In en, this message translates to:
  /// **'The current backend does not expose a supported system capability.'**
  String get noSystemComponents;

  /// No description provided for @removeModule.
  ///
  /// In en, this message translates to:
  /// **'Remove module'**
  String get removeModule;

  /// No description provided for @moduleId.
  ///
  /// In en, this message translates to:
  /// **'Module ID'**
  String get moduleId;

  /// No description provided for @continueAction.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get continueAction;

  /// No description provided for @removeModuleTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove this module?'**
  String get removeModuleTitle;

  /// No description provided for @moduleIdValue.
  ///
  /// In en, this message translates to:
  /// **'Module ID: {id}'**
  String moduleIdValue(String id);

  /// No description provided for @discardChangesTitle.
  ///
  /// In en, this message translates to:
  /// **'Discard changes?'**
  String get discardChangesTitle;

  /// No description provided for @discardChangesWarning.
  ///
  /// In en, this message translates to:
  /// **'Unsaved changes will be lost.'**
  String get discardChangesWarning;

  /// No description provided for @discard.
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get discard;

  /// No description provided for @onLabel.
  ///
  /// In en, this message translates to:
  /// **'On'**
  String get onLabel;

  /// No description provided for @online.
  ///
  /// In en, this message translates to:
  /// **'Running'**
  String get online;

  /// No description provided for @offline.
  ///
  /// In en, this message translates to:
  /// **'Powered off'**
  String get offline;

  /// No description provided for @newEmulator.
  ///
  /// In en, this message translates to:
  /// **'New'**
  String get newEmulator;

  /// No description provided for @manage.
  ///
  /// In en, this message translates to:
  /// **'Manage'**
  String get manage;

  /// No description provided for @hideInspector.
  ///
  /// In en, this message translates to:
  /// **'Hide details pane'**
  String get hideInspector;

  /// No description provided for @showInspector.
  ///
  /// In en, this message translates to:
  /// **'Show details pane'**
  String get showInspector;

  /// No description provided for @arrangeWindows.
  ///
  /// In en, this message translates to:
  /// **'Arrange emulator windows'**
  String get arrangeWindows;

  /// No description provided for @windowsArranged.
  ///
  /// In en, this message translates to:
  /// **'Arranged available emulator windows'**
  String get windowsArranged;

  /// No description provided for @openInstallFolder.
  ///
  /// In en, this message translates to:
  /// **'Open installation folder'**
  String get openInstallFolder;

  /// No description provided for @refresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get refresh;

  /// No description provided for @selectEmulator.
  ///
  /// In en, this message translates to:
  /// **'Select a simulator first'**
  String get selectEmulator;

  /// No description provided for @installOn.
  ///
  /// In en, this message translates to:
  /// **'Install on “{instanceName}”'**
  String installOn(String instanceName);

  /// No description provided for @emptyInstances.
  ///
  /// In en, this message translates to:
  /// **'No emulators yet'**
  String get emptyInstances;

  /// No description provided for @noMatches.
  ///
  /// In en, this message translates to:
  /// **'No matching instances'**
  String get noMatches;

  /// No description provided for @creating.
  ///
  /// In en, this message translates to:
  /// **'Creating'**
  String get creating;

  /// No description provided for @clearFilters.
  ///
  /// In en, this message translates to:
  /// **'Clear filters'**
  String get clearFilters;

  /// No description provided for @instanceId.
  ///
  /// In en, this message translates to:
  /// **'ID'**
  String get instanceId;

  /// No description provided for @state.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get state;

  /// No description provided for @vCpu.
  ///
  /// In en, this message translates to:
  /// **'vCPU'**
  String get vCpu;

  /// No description provided for @frameRate.
  ///
  /// In en, this message translates to:
  /// **'Frame rate'**
  String get frameRate;

  /// No description provided for @instanceAccessibility.
  ///
  /// In en, this message translates to:
  /// **'Instance {id} {instanceName}'**
  String instanceAccessibility(String id, String instanceName);

  /// No description provided for @manageInstance.
  ///
  /// In en, this message translates to:
  /// **'Manage instance'**
  String get manageInstance;

  /// No description provided for @emulatorNumber.
  ///
  /// In en, this message translates to:
  /// **'Emulator  #{id}'**
  String emulatorNumber(String id);

  /// No description provided for @reinitializeTitle.
  ///
  /// In en, this message translates to:
  /// **'Reinitialize “{instanceName}”?'**
  String reinitializeTitle(String instanceName);

  /// No description provided for @reinitializeHint.
  ///
  /// In en, this message translates to:
  /// **'Setup will resume for the failed instance. It will shut down when setup finishes.'**
  String get reinitializeHint;

  /// No description provided for @shutdownTitle.
  ///
  /// In en, this message translates to:
  /// **'Shut down “{instanceName}”?'**
  String shutdownTitle(String instanceName);

  /// No description provided for @unsavedAppData.
  ///
  /// In en, this message translates to:
  /// **'Unsaved app data may be lost.'**
  String get unsavedAppData;

  /// No description provided for @instanceSettingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Settings · {instanceName}'**
  String instanceSettingsTitle(String instanceName);

  /// No description provided for @instanceName.
  ///
  /// In en, this message translates to:
  /// **'Instance name'**
  String get instanceName;

  /// No description provided for @automatic.
  ///
  /// In en, this message translates to:
  /// **'Automatic'**
  String get automatic;

  /// No description provided for @diskGb.
  ///
  /// In en, this message translates to:
  /// **'Data disk (GB)'**
  String get diskGb;

  /// No description provided for @leaveUnchanged.
  ///
  /// In en, this message translates to:
  /// **'Leave blank to keep the current value'**
  String get leaveUnchanged;

  /// No description provided for @autoGrow.
  ///
  /// In en, this message translates to:
  /// **'Enable auto-expansion'**
  String get autoGrow;

  /// No description provided for @audio.
  ///
  /// In en, this message translates to:
  /// **'Audio'**
  String get audio;

  /// No description provided for @windowOnly.
  ///
  /// In en, this message translates to:
  /// **'Windowed mode only'**
  String get windowOnly;

  /// No description provided for @alwaysOn.
  ///
  /// In en, this message translates to:
  /// **'Always on'**
  String get alwaysOn;

  /// No description provided for @keepAlive.
  ///
  /// In en, this message translates to:
  /// **'Keep background apps alive'**
  String get keepAlive;

  /// No description provided for @bossKey.
  ///
  /// In en, this message translates to:
  /// **'Boss key'**
  String get bossKey;

  /// No description provided for @androidLanguage.
  ///
  /// In en, this message translates to:
  /// **'Android language'**
  String get androidLanguage;

  /// No description provided for @androidLanguageHint.
  ///
  /// In en, this message translates to:
  /// **'Default, e.g. zh-CN'**
  String get androidLanguageHint;

  /// No description provided for @androidTimezone.
  ///
  /// In en, this message translates to:
  /// **'Android time zone'**
  String get androidTimezone;

  /// No description provided for @androidTimezoneHint.
  ///
  /// In en, this message translates to:
  /// **'Default, e.g. Asia/Shanghai'**
  String get androidTimezoneHint;

  /// No description provided for @reconnectToChange.
  ///
  /// In en, this message translates to:
  /// **'Reconnect to change settings.'**
  String get reconnectToChange;

  /// No description provided for @instanceSaved.
  ///
  /// In en, this message translates to:
  /// **'Instance settings saved'**
  String get instanceSaved;

  /// No description provided for @incompatibleDiskOptions.
  ///
  /// In en, this message translates to:
  /// **'You cannot resize the disk and enable auto-expansion at the same time.'**
  String get incompatibleDiskOptions;

  /// No description provided for @initializingEmulator.
  ///
  /// In en, this message translates to:
  /// **'Initializing the simulator'**
  String get initializingEmulator;

  /// No description provided for @startingAndroid.
  ///
  /// In en, this message translates to:
  /// **'Starting Android'**
  String get startingAndroid;

  /// No description provided for @captureRetry.
  ///
  /// In en, this message translates to:
  /// **'Could not get a frame. Retrying shortly.'**
  String get captureRetry;

  /// No description provided for @loadingScreen.
  ///
  /// In en, this message translates to:
  /// **'Loading preview'**
  String get loadingScreen;

  /// No description provided for @screenAfterBoot.
  ///
  /// In en, this message translates to:
  /// **'The screen will appear after startup'**
  String get screenAfterBoot;

  /// No description provided for @back.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get back;

  /// No description provided for @home.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get home;

  /// No description provided for @recentApps.
  ///
  /// In en, this message translates to:
  /// **'Recent apps'**
  String get recentApps;

  /// No description provided for @targetFps.
  ///
  /// In en, this message translates to:
  /// **'Target: {fps} fps'**
  String targetFps(int fps);

  /// No description provided for @bootstrapMissing.
  ///
  /// In en, this message translates to:
  /// **'No local manager session was received. Close this window and open {executable} in the same installation.'**
  String bootstrapMissing(String executable);

  /// No description provided for @engineComponents.
  ///
  /// In en, this message translates to:
  /// **'Engine components'**
  String get engineComponents;

  /// No description provided for @componentEmulator.
  ///
  /// In en, this message translates to:
  /// **'Emulator'**
  String get componentEmulator;

  /// No description provided for @componentNextEmulator.
  ///
  /// In en, this message translates to:
  /// **'Next emulator'**
  String get componentNextEmulator;

  /// No description provided for @componentNextWindow.
  ///
  /// In en, this message translates to:
  /// **'Next instance window (Fishtank)'**
  String get componentNextWindow;

  /// No description provided for @componentAndroidImage.
  ///
  /// In en, this message translates to:
  /// **'Android system image'**
  String get componentAndroidImage;

  /// No description provided for @componentPlatformTools.
  ///
  /// In en, this message translates to:
  /// **'Platform tools'**
  String get componentPlatformTools;

  /// No description provided for @storageSpace.
  ///
  /// In en, this message translates to:
  /// **'Storage'**
  String get storageSpace;

  /// No description provided for @taskCenter.
  ///
  /// In en, this message translates to:
  /// **'Tasks'**
  String get taskCenter;

  /// No description provided for @diagnosticsAndLogs.
  ///
  /// In en, this message translates to:
  /// **'Diagnostics & logs'**
  String get diagnosticsAndLogs;

  /// No description provided for @appSettings.
  ///
  /// In en, this message translates to:
  /// **'App settings'**
  String get appSettings;

  /// No description provided for @officialPackages.
  ///
  /// In en, this message translates to:
  /// **'Official packages'**
  String get officialPackages;

  /// No description provided for @launchServiceTitle.
  ///
  /// In en, this message translates to:
  /// **'Start the local manager?'**
  String get launchServiceTitle;

  /// No description provided for @launchServiceWarning.
  ///
  /// In en, this message translates to:
  /// **'This runs {executable} (--no-window) from the selected folder. Only choose a trusted installation. Closing this window will not stop the original manager or running instances.\n\n{directory}'**
  String launchServiceWarning(String executable, String directory);

  /// No description provided for @launchAndConnect.
  ///
  /// In en, this message translates to:
  /// **'Start and connect'**
  String get launchAndConnect;

  /// No description provided for @openingModAvd.
  ///
  /// In en, this message translates to:
  /// **'Opening ModAVD'**
  String get openingModAvd;

  /// No description provided for @launchModAvd.
  ///
  /// In en, this message translates to:
  /// **'Start ModAVD'**
  String get launchModAvd;

  /// No description provided for @loadingInstances.
  ///
  /// In en, this message translates to:
  /// **'Reading emulator instances from this installation…'**
  String get loadingInstances;

  /// No description provided for @startupHint.
  ///
  /// In en, this message translates to:
  /// **'For normal use, open {executable} in the full installation folder. Use Advanced connection only to troubleshoot a separately running manager.'**
  String startupHint(String executable);

  /// No description provided for @advancedConnection.
  ///
  /// In en, this message translates to:
  /// **'Advanced connection'**
  String get advancedConnection;

  /// No description provided for @selectInstallHint.
  ///
  /// In en, this message translates to:
  /// **'For diagnostics only. Select an installation that provides a local session file. For a bundled Flutter installation, open {executable} instead.'**
  String selectInstallHint(String executable);

  /// No description provided for @installDirectory.
  ///
  /// In en, this message translates to:
  /// **'Installation folder'**
  String get installDirectory;

  /// No description provided for @installExample.
  ///
  /// In en, this message translates to:
  /// **'For example, {example}'**
  String installExample(String example);

  /// No description provided for @chooseInstallation.
  ///
  /// In en, this message translates to:
  /// **'Select installation folder'**
  String get chooseInstallation;

  /// No description provided for @browse.
  ///
  /// In en, this message translates to:
  /// **'Browse…'**
  String get browse;

  /// No description provided for @connectExisting.
  ///
  /// In en, this message translates to:
  /// **'Connect to running service'**
  String get connectExisting;

  /// No description provided for @localSessionHint.
  ///
  /// In en, this message translates to:
  /// **'Connects only to a local protocol 2 service. Session credentials are not saved after disconnecting.'**
  String get localSessionHint;

  /// No description provided for @collapseSidebar.
  ///
  /// In en, this message translates to:
  /// **'Collapse sidebar'**
  String get collapseSidebar;

  /// No description provided for @expandSidebar.
  ///
  /// In en, this message translates to:
  /// **'Expand sidebar'**
  String get expandSidebar;

  /// No description provided for @searchEmulator.
  ///
  /// In en, this message translates to:
  /// **'Search emulators'**
  String get searchEmulator;

  /// No description provided for @minimize.
  ///
  /// In en, this message translates to:
  /// **'Minimize'**
  String get minimize;

  /// No description provided for @restore.
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get restore;

  /// No description provided for @maximize.
  ///
  /// In en, this message translates to:
  /// **'Maximize'**
  String get maximize;

  /// No description provided for @clearText.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get clearText;

  /// No description provided for @errorDetails.
  ///
  /// In en, this message translates to:
  /// **'View error details'**
  String get errorDetails;

  /// No description provided for @requestIncomplete.
  ///
  /// In en, this message translates to:
  /// **'Request failed'**
  String get requestIncomplete;

  /// No description provided for @dismissNotice.
  ///
  /// In en, this message translates to:
  /// **'Dismiss notification'**
  String get dismissNotice;

  /// No description provided for @disconnect.
  ///
  /// In en, this message translates to:
  /// **'Disconnect'**
  String get disconnect;

  /// No description provided for @notRunning.
  ///
  /// In en, this message translates to:
  /// **'Not running'**
  String get notRunning;

  /// No description provided for @noGameSource.
  ///
  /// In en, this message translates to:
  /// **'No readable sources found.'**
  String get noGameSource;

  /// No description provided for @importFromEmulator.
  ///
  /// In en, this message translates to:
  /// **'Import from an emulator'**
  String get importFromEmulator;

  /// No description provided for @source.
  ///
  /// In en, this message translates to:
  /// **'Source'**
  String get source;

  /// No description provided for @browseSourceWarning.
  ///
  /// In en, this message translates to:
  /// **'The next step may start the selected source instance and read its app list. Import only your own apps and resources.'**
  String get browseSourceWarning;

  /// No description provided for @readApps.
  ///
  /// In en, this message translates to:
  /// **'Read apps'**
  String get readApps;

  /// No description provided for @noImportableApps.
  ///
  /// In en, this message translates to:
  /// **'The source instance has no third-party apps to import.'**
  String get noImportableApps;

  /// No description provided for @selectApps.
  ///
  /// In en, this message translates to:
  /// **'Choose an app'**
  String get selectApps;

  /// No description provided for @importAction.
  ///
  /// In en, this message translates to:
  /// **'Import'**
  String get importAction;

  /// No description provided for @skip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get skip;

  /// No description provided for @overwriteApps.
  ///
  /// In en, this message translates to:
  /// **'Overwrite matching apps and resources'**
  String get overwriteApps;

  /// No description provided for @allowReplace.
  ///
  /// In en, this message translates to:
  /// **'Replace on conflict'**
  String get allowReplace;

  /// No description provided for @keepExisting.
  ///
  /// In en, this message translates to:
  /// **'Keep existing data'**
  String get keepExisting;

  /// No description provided for @localImportHint.
  ///
  /// In en, this message translates to:
  /// **'Migrates Android/data and OBB resources. You may need to sign in again.'**
  String get localImportHint;

  /// No description provided for @externalImportHint.
  ///
  /// In en, this message translates to:
  /// **'Imports the installer and OBB by default. Enable this to include more resources.'**
  String get externalImportHint;

  /// No description provided for @estimateSize.
  ///
  /// In en, this message translates to:
  /// **'Estimate size'**
  String get estimateSize;

  /// No description provided for @selectAtLeastOne.
  ///
  /// In en, this message translates to:
  /// **'Choose an app first.'**
  String get selectAtLeastOne;

  /// No description provided for @publicData.
  ///
  /// In en, this message translates to:
  /// **'{packageName} · Public data'**
  String publicData(String packageName);

  /// No description provided for @include.
  ///
  /// In en, this message translates to:
  /// **'Include'**
  String get include;

  /// No description provided for @wholeDirectoryHint.
  ///
  /// In en, this message translates to:
  /// **'Selecting an entire folder also includes its contents.'**
  String get wholeDirectoryHint;

  /// No description provided for @gameImportTitle.
  ///
  /// In en, this message translates to:
  /// **'Import into #{index} {instanceName}?'**
  String gameImportTitle(int index, String instanceName);

  /// No description provided for @gameImportEstimate.
  ///
  /// In en, this message translates to:
  /// **'Estimated {size}, about {seconds} seconds. {overwrite}\n\n{packages}'**
  String gameImportEstimate(
    String size,
    String seconds,
    String overwrite,
    String packages,
  );

  /// No description provided for @importWillOverwrite.
  ///
  /// In en, this message translates to:
  /// **'Apps and resources with matching names will be overwritten.'**
  String get importWillOverwrite;

  /// No description provided for @importKeepExisting.
  ///
  /// In en, this message translates to:
  /// **'Existing apps will not be overwritten.'**
  String get importKeepExisting;

  /// No description provided for @startImport.
  ///
  /// In en, this message translates to:
  /// **'Start import'**
  String get startImport;

  /// No description provided for @connectionChanged.
  ///
  /// In en, this message translates to:
  /// **'The connection changed.'**
  String get connectionChanged;

  /// No description provided for @browseCloseFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not confirm that browsing ended. Check whether the source emulator is still running.'**
  String get browseCloseFailed;

  /// No description provided for @mappingRevision.
  ///
  /// In en, this message translates to:
  /// **'{count} {count, plural, one{mapping} other{mappings}}    ·    Revision {revision}'**
  String mappingRevision(int count, String revision);

  /// No description provided for @mappingEnabled.
  ///
  /// In en, this message translates to:
  /// **'The mapping is enabled. The emulator window determines the current state.'**
  String get mappingEnabled;

  /// No description provided for @mappingDisabled.
  ///
  /// In en, this message translates to:
  /// **'Key mapping is not enabled.'**
  String get mappingDisabled;

  /// No description provided for @exportMenu.
  ///
  /// In en, this message translates to:
  /// **'Export…'**
  String get exportMenu;

  /// No description provided for @editDocument.
  ///
  /// In en, this message translates to:
  /// **'Edit document'**
  String get editDocument;

  /// No description provided for @importCopyMenu.
  ///
  /// In en, this message translates to:
  /// **'Import copy…'**
  String get importCopyMenu;

  /// No description provided for @exportAll.
  ///
  /// In en, this message translates to:
  /// **'Export all…'**
  String get exportAll;

  /// No description provided for @exportDraft.
  ///
  /// In en, this message translates to:
  /// **'Export draft…'**
  String get exportDraft;

  /// No description provided for @supportedActions.
  ///
  /// In en, this message translates to:
  /// **'Supported actions'**
  String get supportedActions;

  /// No description provided for @noReportedMappingActions.
  ///
  /// In en, this message translates to:
  /// **'None reported'**
  String get noReportedMappingActions;

  /// No description provided for @mappingFromRunningEmulator.
  ///
  /// In en, this message translates to:
  /// **'Reported by the running emulator.'**
  String get mappingFromRunningEmulator;

  /// No description provided for @mappingFromSavedCapabilities.
  ///
  /// In en, this message translates to:
  /// **'Based on saved capabilities. Actual support may change when the emulator starts.'**
  String get mappingFromSavedCapabilities;

  /// No description provided for @mappingCapabilitiesUnsupportedProtocol.
  ///
  /// In en, this message translates to:
  /// **'These details use an unknown protocol. Live support could not be confirmed.'**
  String get mappingCapabilitiesUnsupportedProtocol;

  /// No description provided for @mappingExecuteActions.
  ///
  /// In en, this message translates to:
  /// **'Supported in the emulator'**
  String get mappingExecuteActions;

  /// No description provided for @mappingEditActions.
  ///
  /// In en, this message translates to:
  /// **'Available in the editor'**
  String get mappingEditActions;

  /// No description provided for @mappingGuestKeys.
  ///
  /// In en, this message translates to:
  /// **'Android keys'**
  String get mappingGuestKeys;

  /// No description provided for @mappingEscapeRequiresSupport.
  ///
  /// In en, this message translates to:
  /// **'Using Escape in an import requires support from both the emulator and the editor.'**
  String get mappingEscapeRequiresSupport;

  /// No description provided for @mappingReviewExpired.
  ///
  /// In en, this message translates to:
  /// **'The key mapping changed. Review your file again before importing.'**
  String get mappingReviewExpired;

  /// No description provided for @keySupport.
  ///
  /// In en, this message translates to:
  /// **'Key support'**
  String get keySupport;

  /// No description provided for @otherEmulatorProfiles.
  ///
  /// In en, this message translates to:
  /// **'Import emulator key mapping'**
  String get otherEmulatorProfiles;

  /// No description provided for @keymapCompatibility.
  ///
  /// In en, this message translates to:
  /// **'Each action is checked against the target instance before import. Incompatible actions will not be enabled silently.'**
  String get keymapCompatibility;

  /// No description provided for @previewAndImport.
  ///
  /// In en, this message translates to:
  /// **'Preview and import…'**
  String get previewAndImport;

  /// No description provided for @genericPreviewMenu.
  ///
  /// In en, this message translates to:
  /// **'Compatibility preview'**
  String get genericPreviewMenu;

  /// No description provided for @rewriteSaveAs.
  ///
  /// In en, this message translates to:
  /// **'Edit and save as…'**
  String get rewriteSaveAs;

  /// No description provided for @findLocalSources.
  ///
  /// In en, this message translates to:
  /// **'Find local sources'**
  String get findLocalSources;

  /// No description provided for @localProfileSources.
  ///
  /// In en, this message translates to:
  /// **'Emulator source'**
  String get localProfileSources;

  /// No description provided for @ldPlayer.
  ///
  /// In en, this message translates to:
  /// **'LDPlayer'**
  String get ldPlayer;

  /// No description provided for @installationId.
  ///
  /// In en, this message translates to:
  /// **'Installation ID'**
  String get installationId;

  /// No description provided for @listInstallationsHint.
  ///
  /// In en, this message translates to:
  /// **'Leave blank to list installations'**
  String get listInstallationsHint;

  /// No description provided for @sourceIndex.
  ///
  /// In en, this message translates to:
  /// **'Source instance number'**
  String get sourceIndex;

  /// No description provided for @listInstancesHint.
  ///
  /// In en, this message translates to:
  /// **'Leave blank to list instances'**
  String get listInstancesHint;

  /// No description provided for @listAction.
  ///
  /// In en, this message translates to:
  /// **'List'**
  String get listAction;

  /// No description provided for @profileExported.
  ///
  /// In en, this message translates to:
  /// **'File exported to {filename}.'**
  String profileExported(String filename);

  /// No description provided for @saveDraft.
  ///
  /// In en, this message translates to:
  /// **'Save a draft'**
  String get saveDraft;

  /// No description provided for @editMapping.
  ///
  /// In en, this message translates to:
  /// **'Edit mapping document'**
  String get editMapping;

  /// No description provided for @saveAs.
  ///
  /// In en, this message translates to:
  /// **'Save as…'**
  String get saveAs;

  /// No description provided for @exportDraftHint.
  ///
  /// In en, this message translates to:
  /// **'Validate and save as a local file without changing the instance.'**
  String get exportDraftHint;

  /// No description provided for @editMappingHint.
  ///
  /// In en, this message translates to:
  /// **'Edit the mapping document. Keep its revision and export a draft if versions conflict.'**
  String get editMappingHint;

  /// No description provided for @retainRevision.
  ///
  /// In en, this message translates to:
  /// **'Keep the original document revision.'**
  String get retainRevision;

  /// No description provided for @invalidJson.
  ///
  /// In en, this message translates to:
  /// **'Enter valid JSON.'**
  String get invalidJson;

  /// No description provided for @saveKeymapTitle.
  ///
  /// In en, this message translates to:
  /// **'Save the key mapping?'**
  String get saveKeymapTitle;

  /// No description provided for @saveKeymapWarning.
  ///
  /// In en, this message translates to:
  /// **'Replaces the instance\'s current mapping in full. Changes made in parallel will not be overwritten.'**
  String get saveKeymapWarning;

  /// No description provided for @profileTooLarge.
  ///
  /// In en, this message translates to:
  /// **'The mapping file is too large.'**
  String get profileTooLarge;

  /// No description provided for @nativeFormatRequired.
  ///
  /// In en, this message translates to:
  /// **'Select a native mapping exchange file.'**
  String get nativeFormatRequired;

  /// No description provided for @importProfileTitle.
  ///
  /// In en, this message translates to:
  /// **'Import a copy of the mapping?'**
  String get importProfileTitle;

  /// No description provided for @vendorPreview.
  ///
  /// In en, this message translates to:
  /// **'Preview a third-party key map'**
  String get vendorPreview;

  /// No description provided for @fileFormat.
  ///
  /// In en, this message translates to:
  /// **'Format'**
  String get fileFormat;

  /// No description provided for @sourceRotation.
  ///
  /// In en, this message translates to:
  /// **'Source rotation'**
  String get sourceRotation;

  /// No description provided for @sourceWidth.
  ///
  /// In en, this message translates to:
  /// **'Source width'**
  String get sourceWidth;

  /// No description provided for @sourceHeight.
  ///
  /// In en, this message translates to:
  /// **'Source height'**
  String get sourceHeight;

  /// No description provided for @ldPlayerHint.
  ///
  /// In en, this message translates to:
  /// **'Leave both empty to read the LDPlayer file dimensions. Use US QWERTY.'**
  String get ldPlayerHint;

  /// No description provided for @genericPreviewScope.
  ///
  /// In en, this message translates to:
  /// **'This checks common actions, not a specific emulator. No mappings are changed.'**
  String get genericPreviewScope;

  /// No description provided for @previewCompatible.
  ///
  /// In en, this message translates to:
  /// **'Recognized in this preview'**
  String get previewCompatible;

  /// No description provided for @previewActionCounts.
  ///
  /// In en, this message translates to:
  /// **'Recognized: {supported} · Unsupported: {unsupported} · Not checked: {unchecked}'**
  String previewActionCounts(int supported, int unsupported, int unchecked);

  /// No description provided for @previewCandidatePartial.
  ///
  /// In en, this message translates to:
  /// **'The preview skips actions it cannot convert.'**
  String get previewCandidatePartial;

  /// No description provided for @previewNoActions.
  ///
  /// In en, this message translates to:
  /// **'No mapping actions were reported.'**
  String get previewNoActions;

  /// No description provided for @previewNeedsRuntime.
  ///
  /// In en, this message translates to:
  /// **'This action requires support from the running emulator.'**
  String get previewNeedsRuntime;

  /// No description provided for @genericPreview.
  ///
  /// In en, this message translates to:
  /// **'Compatibility preview'**
  String get genericPreview;

  /// No description provided for @importable.
  ///
  /// In en, this message translates to:
  /// **'Ready to import'**
  String get importable;

  /// No description provided for @unsupported.
  ///
  /// In en, this message translates to:
  /// **'Not supported'**
  String get unsupported;

  /// No description provided for @noRewrites.
  ///
  /// In en, this message translates to:
  /// **'The preview has no editable parameters.'**
  String get noRewrites;

  /// No description provided for @chooseRewrites.
  ///
  /// In en, this message translates to:
  /// **'Choose actions to edit'**
  String get chooseRewrites;

  /// No description provided for @rewrite.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get rewrite;

  /// No description provided for @rewriteHint.
  ///
  /// In en, this message translates to:
  /// **'The edited mapping may behave differently. The result is saved only as a separate file.'**
  String get rewriteHint;

  /// No description provided for @nextStep.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get nextStep;

  /// No description provided for @noRewriteSelected.
  ///
  /// In en, this message translates to:
  /// **'No editable actions selected.'**
  String get noRewriteSelected;

  /// No description provided for @omitRemainingTitle.
  ///
  /// In en, this message translates to:
  /// **'Skip the remaining actions?'**
  String get omitRemainingTitle;

  /// No description provided for @noCandidate.
  ///
  /// In en, this message translates to:
  /// **'No valid import candidate was produced.'**
  String get noCandidate;

  /// No description provided for @skipActionsTitle.
  ///
  /// In en, this message translates to:
  /// **'Skip {count} {count, plural, one{incompatible action} other{incompatible actions}}?'**
  String skipActionsTitle(int count);

  /// No description provided for @importMappingTitle.
  ///
  /// In en, this message translates to:
  /// **'Import this mapping?'**
  String get importMappingTitle;

  /// No description provided for @allowPartialImport.
  ///
  /// In en, this message translates to:
  /// **'Allow partial import'**
  String get allowPartialImport;

  /// No description provided for @importCopy.
  ///
  /// In en, this message translates to:
  /// **'Import a copy'**
  String get importCopy;

  /// No description provided for @operationTimeout.
  ///
  /// In en, this message translates to:
  /// **'The operation timed out. Check the task and instance before submitting it again.'**
  String get operationTimeout;

  /// No description provided for @fallbackInstanceName.
  ///
  /// In en, this message translates to:
  /// **'Instance {index}'**
  String fallbackInstanceName(String index);

  /// No description provided for @creatingStatus.
  ///
  /// In en, this message translates to:
  /// **'Creating'**
  String get creatingStatus;

  /// No description provided for @initializationFailed.
  ///
  /// In en, this message translates to:
  /// **'Initialization failed'**
  String get initializationFailed;

  /// No description provided for @startingStatus.
  ///
  /// In en, this message translates to:
  /// **'Starting'**
  String get startingStatus;

  /// No description provided for @stoppingStatus.
  ///
  /// In en, this message translates to:
  /// **'Shutting down'**
  String get stoppingStatus;

  /// No description provided for @installingBridge.
  ///
  /// In en, this message translates to:
  /// **'Installing execution bridge'**
  String get installingBridge;

  /// No description provided for @runningTask.
  ///
  /// In en, this message translates to:
  /// **'In progress'**
  String get runningTask;

  /// No description provided for @completed.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get completed;

  /// No description provided for @failed.
  ///
  /// In en, this message translates to:
  /// **'Failed'**
  String get failed;

  /// No description provided for @canceled.
  ///
  /// In en, this message translates to:
  /// **'Canceled'**
  String get canceled;

  /// No description provided for @unknown.
  ///
  /// In en, this message translates to:
  /// **'Unknown'**
  String get unknown;

  /// No description provided for @classic.
  ///
  /// In en, this message translates to:
  /// **'Classic'**
  String get classic;

  /// No description provided for @notRead.
  ///
  /// In en, this message translates to:
  /// **'Not loaded'**
  String get notRead;

  /// No description provided for @starting.
  ///
  /// In en, this message translates to:
  /// **'Starting'**
  String get starting;

  /// No description provided for @stopping.
  ///
  /// In en, this message translates to:
  /// **'Shutting down'**
  String get stopping;

  /// No description provided for @startFailed.
  ///
  /// In en, this message translates to:
  /// **'Startup failed'**
  String get startFailed;

  /// No description provided for @initializationCanceled.
  ///
  /// In en, this message translates to:
  /// **'Setup canceled'**
  String get initializationCanceled;

  /// No description provided for @unknownState.
  ///
  /// In en, this message translates to:
  /// **'Status unknown'**
  String get unknownState;

  /// No description provided for @connectFirst.
  ///
  /// In en, this message translates to:
  /// **'Connect to the manager first.'**
  String get connectFirst;

  /// No description provided for @initializationCanceledHint.
  ///
  /// In en, this message translates to:
  /// **'Setup canceled. You can run setup again.'**
  String get initializationCanceledHint;

  /// No description provided for @tryAgain.
  ///
  /// In en, this message translates to:
  /// **'Could not complete. Please retry.'**
  String get tryAgain;

  /// No description provided for @waitingForAndroid.
  ///
  /// In en, this message translates to:
  /// **'Waiting for Android to start'**
  String get waitingForAndroid;

  /// No description provided for @stoppingAndroid.
  ///
  /// In en, this message translates to:
  /// **'Shutting down Android'**
  String get stoppingAndroid;

  /// No description provided for @preparingAndroid.
  ///
  /// In en, this message translates to:
  /// **'Setting up Android'**
  String get preparingAndroid;

  /// No description provided for @invalidInstanceList.
  ///
  /// In en, this message translates to:
  /// **'Incompatible instance list format.'**
  String get invalidInstanceList;

  /// No description provided for @reconnectAfter.
  ///
  /// In en, this message translates to:
  /// **'Connection lost. The list may be out of date. Reconnecting in {seconds} {seconds, plural, one{second} other{seconds}}…'**
  String reconnectAfter(int seconds);

  /// No description provided for @performanceSummary.
  ///
  /// In en, this message translates to:
  /// **'{cores} {cores, plural, one{core} other{cores}}   ·   {memory} GB   ·   {fps} FPS'**
  String performanceSummary(int cores, String memory, int fps);

  /// No description provided for @performance.
  ///
  /// In en, this message translates to:
  /// **'Performance'**
  String get performance;

  /// No description provided for @customizeResources.
  ///
  /// In en, this message translates to:
  /// **'Customize settings'**
  String get customizeResources;

  /// No description provided for @allowExtendedCpu.
  ///
  /// In en, this message translates to:
  /// **'Allow more than {count} CPU cores'**
  String allowExtendedCpu(int count);

  /// No description provided for @cpuReturnToStandard.
  ///
  /// In en, this message translates to:
  /// **'Turning this off selects {count} cores. Save and cold boot to apply.'**
  String cpuReturnToStandard(int count);

  /// No description provided for @cpuColdBoot.
  ///
  /// In en, this message translates to:
  /// **'Unlock the full CPU slider under Custom. The new count applies on the next cold boot. More vCPUs can increase scheduling overhead.'**
  String get cpuColdBoot;

  /// No description provided for @ccdUsingSMT.
  ///
  /// In en, this message translates to:
  /// **'Each group has up to {cores} physical cores. This selection uses hardware threads on the same cores.'**
  String ccdUsingSMT(int cores);

  /// No description provided for @ccdOverLimit.
  ///
  /// In en, this message translates to:
  /// **'One group allows up to {count} logical CPUs. This core count uses system scheduling and retains the single-CCD preference.'**
  String ccdOverLimit(int count);

  /// No description provided for @ccdNotEnough.
  ///
  /// In en, this message translates to:
  /// **'The running vCPU count exceeds one group. System scheduling is active.'**
  String get ccdNotEnough;

  /// No description provided for @guestCoresOnline.
  ///
  /// In en, this message translates to:
  /// **'Android currently has {count} CPUs online'**
  String guestCoresOnline(int count);

  /// No description provided for @ccdAffinity.
  ///
  /// In en, this message translates to:
  /// **'Single CCD'**
  String get ccdAffinity;

  /// No description provided for @ccdOffHint.
  ///
  /// In en, this message translates to:
  /// **'Restore the original CPU masks of the vCPU threads managed here.'**
  String get ccdOffHint;

  /// No description provided for @ccdOff.
  ///
  /// In en, this message translates to:
  /// **'Off · System scheduling'**
  String get ccdOff;

  /// No description provided for @ccdAuto.
  ///
  /// In en, this message translates to:
  /// **'Auto · By load'**
  String get ccdAuto;

  /// No description provided for @ccdChoice.
  ///
  /// In en, this message translates to:
  /// **'CCD {id} · {cores} physical cores'**
  String ccdChoice(int id, int cores);

  /// No description provided for @ccdHint.
  ///
  /// In en, this message translates to:
  /// **'Applies to vCPU threads. Save to switch live.'**
  String get ccdHint;

  /// No description provided for @ccdAutoHint.
  ///
  /// In en, this message translates to:
  /// **'Groups share an L3 cache. Switches require sustained imbalance and a 30-second cooldown. Read FPS to verify.'**
  String get ccdAutoHint;

  /// No description provided for @ccdCpus.
  ///
  /// In en, this message translates to:
  /// **'Logical processors {cpus}.'**
  String ccdCpus(String cpus);

  /// No description provided for @ccdUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Multiple L3 groups are unavailable. Choose Off to clear the saved setting.'**
  String get ccdUnavailable;

  /// No description provided for @ccdUnconfirmed.
  ///
  /// In en, this message translates to:
  /// **'Single CCD unconfirmed. Wait briefly or check available logical CPUs.'**
  String get ccdUnconfirmed;

  /// No description provided for @ccdActive.
  ///
  /// In en, this message translates to:
  /// **'Bound to CCD {id} · {count} vCPU threads'**
  String ccdActive(int id, int count);

  /// No description provided for @graphicsBackend.
  ///
  /// In en, this message translates to:
  /// **'Graphics backend'**
  String get graphicsBackend;

  /// No description provided for @graphicsBackendHint.
  ///
  /// In en, this message translates to:
  /// **'Applies on the next cold boot. Vulkan uses ANGLE for OpenGL ES and applies the preset SoC and GPU names when available. Switch back to OpenGL if graphics break or apps crash.'**
  String get graphicsBackendHint;

  /// No description provided for @runtimePerformance.
  ///
  /// In en, this message translates to:
  /// **'CPU and memory optimization'**
  String get runtimePerformance;

  /// No description provided for @runtimePerformanceHint.
  ///
  /// In en, this message translates to:
  /// **'On the next cold boot, enable FMA, AVX2, BMI1 and BMI2 if the host and KVM support them. If memory allows, cap swap for the emulator at 1 GiB. This may use more RAM. Select Read FPS to verify.'**
  String get runtimePerformanceHint;

  /// No description provided for @runtimeConfirmed.
  ///
  /// In en, this message translates to:
  /// **'verified'**
  String get runtimeConfirmed;

  /// No description provided for @runtimeUnconfirmed.
  ///
  /// In en, this message translates to:
  /// **'unconfirmed'**
  String get runtimeUnconfirmed;

  /// No description provided for @runtimeActive.
  ///
  /// In en, this message translates to:
  /// **'Current session · CPU extensions {cpu} · 1 GiB swap cap {swap}'**
  String runtimeActive(String cpu, String swap);

  /// No description provided for @fixedCpuPerformance.
  ///
  /// In en, this message translates to:
  /// **'Keep virtual CPUs at maximum'**
  String get fixedCpuPerformance;

  /// No description provided for @fixedCpuPerformanceHint.
  ///
  /// In en, this message translates to:
  /// **'On the next cold boot, compatible images show a fixed nominal virtual frequency. The host still controls its own clock.'**
  String get fixedCpuPerformanceHint;

  /// No description provided for @unityRefresh.
  ///
  /// In en, this message translates to:
  /// **'Unity refresh'**
  String get unityRefresh;

  /// No description provided for @unityOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get unityOff;

  /// No description provided for @unityFollow.
  ///
  /// In en, this message translates to:
  /// **'Follow target'**
  String get unityFollow;

  /// No description provided for @unityCompare.
  ///
  /// In en, this message translates to:
  /// **'Compare automatically'**
  String get unityCompare;

  /// No description provided for @unityRefreshHint.
  ///
  /// In en, this message translates to:
  /// **'Targets foreground Unity IL2CPP apps on next boot. Games may still cap FPS.'**
  String get unityRefreshHint;

  /// No description provided for @unityCompareHint.
  ///
  /// In en, this message translates to:
  /// **'On next boot, compare both display policies whenever a supported Unity app gains focus. Restore the original policy if the improvement is small.'**
  String get unityCompareHint;

  /// No description provided for @frameCauseWait.
  ///
  /// In en, this message translates to:
  /// **'The vCPUs spent time waiting to run. Reduce competing host work and compare in the same scene.'**
  String get frameCauseWait;

  /// No description provided for @frameCauseConflict.
  ///
  /// In en, this message translates to:
  /// **'Presentation and system readings disagree. Repeat in the same scene.'**
  String get frameCauseConflict;

  /// No description provided for @frameCauseAlreadyFollowing.
  ///
  /// In en, this message translates to:
  /// **'Follow display is already selected. Check whether this boot applied the choice and recheck Android rendering.'**
  String get frameCauseAlreadyFollowing;

  /// No description provided for @frameHostSpeed.
  ///
  /// In en, this message translates to:
  /// **'Busy host clock P10 / median ≈ {low} / {median} GHz ({count} samples)'**
  String frameHostSpeed(String low, String median, String count);

  /// No description provided for @frameVcpuWait.
  ///
  /// In en, this message translates to:
  /// **'vCPU runnable wait {percent}%'**
  String frameVcpuWait(String percent);

  /// No description provided for @frameFaults.
  ///
  /// In en, this message translates to:
  /// **'Emulator process major faults {count}'**
  String frameFaults(String count);

  /// No description provided for @frameVirtual.
  ///
  /// In en, this message translates to:
  /// **'virtual CPU {state}'**
  String frameVirtual(String state);

  /// No description provided for @framePolicyIncomplete.
  ///
  /// In en, this message translates to:
  /// **'Some system policies are unavailable. Leave settings unchanged for now.'**
  String get framePolicyIncomplete;

  /// No description provided for @frameNoClock.
  ///
  /// In en, this message translates to:
  /// **'Too few busy host clock samples'**
  String get frameNoClock;

  /// No description provided for @frameCauseNoDraft.
  ///
  /// In en, this message translates to:
  /// **'Android rendering is below target. Check thermal and CPU readings first.'**
  String get frameCauseNoDraft;

  /// No description provided for @frameGapCounts.
  ///
  /// In en, this message translates to:
  /// **'P95 {p95} ms · 25–100 ms gaps {short} · Over 100 ms {long}'**
  String frameGapCounts(String p95, String short, String long);

  /// No description provided for @frameDiagnose.
  ///
  /// In en, this message translates to:
  /// **'Diagnose frame drops · 30 s'**
  String get frameDiagnose;

  /// No description provided for @frameWait.
  ///
  /// In en, this message translates to:
  /// **'Keep one app full screen and stay in the same scene.'**
  String get frameWait;

  /// No description provided for @frameFailed.
  ///
  /// In en, this message translates to:
  /// **'No continuous sample. Keep a single game surface in full screen and try again.'**
  String get frameFailed;

  /// No description provided for @frameTarget.
  ///
  /// In en, this message translates to:
  /// **'Game target (FPS, estimate only)'**
  String get frameTarget;

  /// No description provided for @frameTargetHint.
  ///
  /// In en, this message translates to:
  /// **'Defaults to display rate. Enter the game target and press Enter to recalculate without changing the game.'**
  String get frameTargetHint;

  /// No description provided for @frameHeader.
  ///
  /// In en, this message translates to:
  /// **'Display {panel} Hz · Android render rate {render} Hz · Presented {fps} FPS'**
  String frameHeader(String panel, String render, String fps);

  /// No description provided for @frameGaps.
  ///
  /// In en, this message translates to:
  /// **'P95 frame interval {p95} ms · {long} gaps over 100 ms'**
  String frameGaps(String p95, String long);

  /// No description provided for @frameEstimate.
  ///
  /// In en, this message translates to:
  /// **'After excluding {count} gaps over 50 ms, {fps} FPS was {result} the {boundary} FPS reference.'**
  String frameEstimate(
    String count,
    String fps,
    String result,
    String boundary,
  );

  /// No description provided for @frameBelow.
  ///
  /// In en, this message translates to:
  /// **'below'**
  String get frameBelow;

  /// No description provided for @frameAbove.
  ///
  /// In en, this message translates to:
  /// **'at or above'**
  String get frameAbove;

  /// No description provided for @frameNoEstimate.
  ///
  /// In en, this message translates to:
  /// **'Too few valid intervals for an estimate.'**
  String get frameNoEstimate;

  /// No description provided for @frameReference.
  ///
  /// In en, this message translates to:
  /// **'Based on the Naruto battle heuristic. The actual in-game decision is unavailable.'**
  String get frameReference;

  /// No description provided for @frameLimits.
  ///
  /// In en, this message translates to:
  /// **'CPU limits · Visible host policies {host} · Android {guest}'**
  String frameLimits(String host, String guest);

  /// No description provided for @framePolicyOpen.
  ///
  /// In en, this message translates to:
  /// **'no reduction seen'**
  String get framePolicyOpen;

  /// No description provided for @framePolicyLimited.
  ///
  /// In en, this message translates to:
  /// **'repeatedly limited, low {percent}%'**
  String framePolicyLimited(String percent);

  /// No description provided for @framePolicyBrief.
  ///
  /// In en, this message translates to:
  /// **'brief limit, low {percent}%'**
  String framePolicyBrief(String percent);

  /// No description provided for @frameHeat.
  ///
  /// In en, this message translates to:
  /// **'Android thermal status {status} · Host thermal counter {counter}'**
  String frameHeat(String status, String counter);

  /// No description provided for @frameHeatCounted.
  ///
  /// In en, this message translates to:
  /// **'increased'**
  String get frameHeatCounted;

  /// No description provided for @frameHeatQuiet.
  ///
  /// In en, this message translates to:
  /// **'unchanged'**
  String get frameHeatQuiet;

  /// No description provided for @frameHeatUnknown.
  ///
  /// In en, this message translates to:
  /// **'unavailable'**
  String get frameHeatUnknown;

  /// No description provided for @frameCauseHeat.
  ///
  /// In en, this message translates to:
  /// **'Thermal signal detected. Reduce load and keep thermal protection enabled.'**
  String get frameCauseHeat;

  /// No description provided for @frameCausePower.
  ///
  /// In en, this message translates to:
  /// **'Android power saving is on. Check power settings and retry.'**
  String get frameCausePower;

  /// No description provided for @frameCausePolicy.
  ///
  /// In en, this message translates to:
  /// **'A CPU policy limit is lower than its maximum. Check power settings on the affected side.'**
  String get frameCausePolicy;

  /// No description provided for @frameCauseVarying.
  ///
  /// In en, this message translates to:
  /// **'A CPU limit changed. Repeat in the same scene to check persistence.'**
  String get frameCauseVarying;

  /// No description provided for @frameCausePreference.
  ///
  /// In en, this message translates to:
  /// **'The Android refresh preference is below the panel rate. Check manual display settings.'**
  String get frameCausePreference;

  /// No description provided for @frameCauseAndroid.
  ///
  /// In en, this message translates to:
  /// **'Android renders below target. Try following the display and compare actual frame delivery.'**
  String get frameCauseAndroid;

  /// No description provided for @frameCauseChanging.
  ///
  /// In en, this message translates to:
  /// **'The Android render rate varied. Repeat in the same scene.'**
  String get frameCauseChanging;

  /// No description provided for @frameCauseUnknown.
  ///
  /// In en, this message translates to:
  /// **'Insufficient evidence. Keep the current settings.'**
  String get frameCauseUnknown;

  /// No description provided for @frameCauseStalled.
  ///
  /// In en, this message translates to:
  /// **'Pauses account for most of the gap. Compare initial and repeat loads.'**
  String get frameCauseStalled;

  /// No description provided for @frameCausePlateau.
  ///
  /// In en, this message translates to:
  /// **'Delivery is steady near {fps} FPS, below target. Check the scene’s FPS and frame priority options.'**
  String frameCausePlateau(String fps);

  /// No description provided for @frameCauseWorkload.
  ///
  /// In en, this message translates to:
  /// **'Delivery varies. Keep the target and compare with lower effects or resolution.'**
  String get frameCauseWorkload;

  /// No description provided for @frameCauseNear.
  ///
  /// In en, this message translates to:
  /// **'Frame delivery is near or above the target.'**
  String get frameCauseNear;

  /// No description provided for @frameStageFollow.
  ///
  /// In en, this message translates to:
  /// **'Select follow display'**
  String get frameStageFollow;

  /// No description provided for @frameStageHz.
  ///
  /// In en, this message translates to:
  /// **'Try {hz} Hz for even spacing'**
  String frameStageHz(String hz);

  /// No description provided for @frameDivisorHint.
  ///
  /// In en, this message translates to:
  /// **'May improve pacing. Lowers the display ceiling without adding game frames.'**
  String get frameDivisorHint;

  /// No description provided for @frameDraft.
  ///
  /// In en, this message translates to:
  /// **'Staged here. Save and cold boot to apply.'**
  String get frameDraft;

  /// No description provided for @unityRead.
  ///
  /// In en, this message translates to:
  /// **'Read frame rate'**
  String get unityRead;

  /// No description provided for @unityMetrics.
  ///
  /// In en, this message translates to:
  /// **'Last reading · Display {hz} Hz · Recent task rate {fps} FPS'**
  String unityMetrics(String hz, String fps);

  /// No description provided for @unityComparedKept.
  ///
  /// In en, this message translates to:
  /// **'Kept high refresh · Before and after {before} → {after} FPS'**
  String unityComparedKept(String before, String after);

  /// No description provided for @unityComparedBack.
  ///
  /// In en, this message translates to:
  /// **'Restored original policy · Before and after {before} → {after} FPS'**
  String unityComparedBack(String before, String after);

  /// No description provided for @unityNearPanel.
  ///
  /// In en, this message translates to:
  /// **'Already near the display rate. Kept the original policy.'**
  String get unityNearPanel;

  /// No description provided for @unityBasePhase.
  ///
  /// In en, this message translates to:
  /// **'Measuring the original frame rate.'**
  String get unityBasePhase;

  /// No description provided for @unityTrialPhase.
  ///
  /// In en, this message translates to:
  /// **'Trying high refresh. Read again shortly for the result.'**
  String get unityTrialPhase;

  /// No description provided for @unityNoBaseline.
  ///
  /// In en, this message translates to:
  /// **'Waiting for a stable scene to measure.'**
  String get unityNoBaseline;

  /// No description provided for @unityNoTrial.
  ///
  /// In en, this message translates to:
  /// **'No valid comparison was available.'**
  String get unityNoTrial;

  /// No description provided for @unityInactive.
  ///
  /// In en, this message translates to:
  /// **'Unity refresh is currently off.'**
  String get unityInactive;

  /// No description provided for @unityStandby.
  ///
  /// In en, this message translates to:
  /// **'No eligible foreground task, or the system has restricted refresh.'**
  String get unityStandby;

  /// No description provided for @unityCollecting.
  ///
  /// In en, this message translates to:
  /// **'No recent samples. Try again in a few seconds.'**
  String get unityCollecting;

  /// No description provided for @unityReadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not read. Check that the instance is running.'**
  String get unityReadFailed;

  /// No description provided for @refreshTarget.
  ///
  /// In en, this message translates to:
  /// **'Target refresh rate'**
  String get refreshTarget;

  /// No description provided for @resourceRange.
  ///
  /// In en, this message translates to:
  /// **'Enter a whole number between {low} and {high} for {label}.'**
  String resourceRange(String label, int low, int high);

  /// No description provided for @saveResources.
  ///
  /// In en, this message translates to:
  /// **'Low resource use'**
  String get saveResources;

  /// No description provided for @custom.
  ///
  /// In en, this message translates to:
  /// **'Custom'**
  String get custom;

  /// No description provided for @coresUnit.
  ///
  /// In en, this message translates to:
  /// **'cores'**
  String get coresUnit;

  /// No description provided for @shortcutUnavailable.
  ///
  /// In en, this message translates to:
  /// **'This key combination is unavailable. Try another one.'**
  String get shortcutUnavailable;

  /// No description provided for @shortcutModifierHint.
  ///
  /// In en, this message translates to:
  /// **'Hold Ctrl, Alt, or Shift and press another key.'**
  String get shortcutModifierHint;

  /// No description provided for @recordedShortcut.
  ///
  /// In en, this message translates to:
  /// **'Recorded: {keys}'**
  String recordedShortcut(String keys);

  /// No description provided for @recording.
  ///
  /// In en, this message translates to:
  /// **'Recording…'**
  String get recording;

  /// No description provided for @recordAgain.
  ///
  /// In en, this message translates to:
  /// **'Record again'**
  String get recordAgain;

  /// No description provided for @recordShortcut.
  ///
  /// In en, this message translates to:
  /// **'Record shortcut'**
  String get recordShortcut;

  /// No description provided for @clearShortcut.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get clearShortcut;

  /// No description provided for @recordHint.
  ///
  /// In en, this message translates to:
  /// **'Press the key combination now. Esc cancels.'**
  String get recordHint;

  /// No description provided for @shortcutTaken.
  ///
  /// In en, this message translates to:
  /// **'Already in use'**
  String get shortcutTaken;

  /// No description provided for @shortcutAvailable.
  ///
  /// In en, this message translates to:
  /// **'No conflict detected'**
  String get shortcutAvailable;

  /// No description provided for @checking.
  ///
  /// In en, this message translates to:
  /// **'Checking…'**
  String get checking;

  /// No description provided for @missingSharedScreen.
  ///
  /// In en, this message translates to:
  /// **'The screen capture component is missing.'**
  String get missingSharedScreen;

  /// No description provided for @retryInitialization.
  ///
  /// In en, this message translates to:
  /// **'Retry initialization'**
  String get retryInitialization;

  /// No description provided for @shutdownInstance.
  ///
  /// In en, this message translates to:
  /// **'Shut down instance'**
  String get shutdownInstance;

  /// No description provided for @startInstance.
  ///
  /// In en, this message translates to:
  /// **'Start instance'**
  String get startInstance;

  /// No description provided for @refreshScreen.
  ///
  /// In en, this message translates to:
  /// **'Refresh preview'**
  String get refreshScreen;

  /// No description provided for @manualScreenshot.
  ///
  /// In en, this message translates to:
  /// **'Manual screenshot'**
  String get manualScreenshot;

  /// No description provided for @openInitializationLogs.
  ///
  /// In en, this message translates to:
  /// **'Open details to view initialization logs'**
  String get openInitializationLogs;

  /// No description provided for @canReinitialize.
  ///
  /// In en, this message translates to:
  /// **'Run setup again'**
  String get canReinitialize;

  /// No description provided for @openStartupLogs.
  ///
  /// In en, this message translates to:
  /// **'Open details to view startup logs'**
  String get openStartupLogs;

  /// No description provided for @waitingForFirstFrame.
  ///
  /// In en, this message translates to:
  /// **'Waiting for Android’s first frame'**
  String get waitingForFirstFrame;

  /// No description provided for @awaitingSharedFrame.
  ///
  /// In en, this message translates to:
  /// **'Shared preview is not available yet'**
  String get awaitingSharedFrame;

  /// No description provided for @frameReadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load the preview'**
  String get frameReadFailed;

  /// No description provided for @previewUnsupported.
  ///
  /// In en, this message translates to:
  /// **'This instance does not support screen previews'**
  String get previewUnsupported;

  /// No description provided for @awaitingScreen.
  ///
  /// In en, this message translates to:
  /// **'Waiting for the emulator screen'**
  String get awaitingScreen;

  /// No description provided for @viewEngineComponents.
  ///
  /// In en, this message translates to:
  /// **'View engine components'**
  String get viewEngineComponents;

  /// No description provided for @retryCapture.
  ///
  /// In en, this message translates to:
  /// **'Retry preview'**
  String get retryCapture;

  /// No description provided for @capturing.
  ///
  /// In en, this message translates to:
  /// **'Taking a screenshot…'**
  String get capturing;

  /// No description provided for @tileAccessibility.
  ///
  /// In en, this message translates to:
  /// **'Instance #{index} {instanceName}, {status}'**
  String tileAccessibility(int index, String instanceName, String status);

  /// No description provided for @manualNotLive.
  ///
  /// In en, this message translates to:
  /// **'Manual screenshot, not live'**
  String get manualNotLive;

  /// No description provided for @emulatorSnapshot.
  ///
  /// In en, this message translates to:
  /// **'Emulator screenshot'**
  String get emulatorSnapshot;

  /// No description provided for @frameDecodeFailed.
  ///
  /// In en, this message translates to:
  /// **'Unable to decode screenshot'**
  String get frameDecodeFailed;

  /// No description provided for @lastFrameStale.
  ///
  /// In en, this message translates to:
  /// **'Last frame · refresh failed'**
  String get lastFrameStale;

  /// No description provided for @manualSnapshotTime.
  ///
  /// In en, this message translates to:
  /// **'Manual screenshot · {time} · Not live'**
  String manualSnapshotTime(String time);

  /// No description provided for @moreActions.
  ///
  /// In en, this message translates to:
  /// **'More actions'**
  String get moreActions;

  /// No description provided for @tileView.
  ///
  /// In en, this message translates to:
  /// **'Tile view'**
  String get tileView;

  /// No description provided for @listView.
  ///
  /// In en, this message translates to:
  /// **'List view'**
  String get listView;

  /// No description provided for @listLabel.
  ///
  /// In en, this message translates to:
  /// **'List'**
  String get listLabel;

  /// No description provided for @tileLabel.
  ///
  /// In en, this message translates to:
  /// **'Tiles'**
  String get tileLabel;

  /// No description provided for @sort.
  ///
  /// In en, this message translates to:
  /// **'Sort'**
  String get sort;

  /// No description provided for @filter.
  ///
  /// In en, this message translates to:
  /// **'Filter'**
  String get filter;

  /// No description provided for @allInstances.
  ///
  /// In en, this message translates to:
  /// **'All instances'**
  String get allInstances;

  /// No description provided for @errors.
  ///
  /// In en, this message translates to:
  /// **'Issues'**
  String get errors;

  /// No description provided for @startupOrSetupFailed.
  ///
  /// In en, this message translates to:
  /// **'Startup or initialization failed'**
  String get startupOrSetupFailed;

  /// No description provided for @autoSelect.
  ///
  /// In en, this message translates to:
  /// **'Auto-select'**
  String get autoSelect;

  /// No description provided for @googleChinaMirror.
  ///
  /// In en, this message translates to:
  /// **'Google mirror (China)'**
  String get googleChinaMirror;

  /// No description provided for @tencentMirror.
  ///
  /// In en, this message translates to:
  /// **'Tencent Cloud mirror'**
  String get tencentMirror;

  /// No description provided for @customMirror.
  ///
  /// In en, this message translates to:
  /// **'Custom mirror'**
  String get customMirror;

  /// No description provided for @createInstance.
  ///
  /// In en, this message translates to:
  /// **'Create instance'**
  String get createInstance;

  /// No description provided for @downloadComponents.
  ///
  /// In en, this message translates to:
  /// **'Download components'**
  String get downloadComponents;

  /// No description provided for @prepareKernelSu.
  ///
  /// In en, this message translates to:
  /// **'Prepare KernelSU'**
  String get prepareKernelSu;

  /// No description provided for @importPlay.
  ///
  /// In en, this message translates to:
  /// **'Import Google Play'**
  String get importPlay;

  /// No description provided for @exportDiagnostics.
  ///
  /// In en, this message translates to:
  /// **'Export diagnostics'**
  String get exportDiagnostics;

  /// No description provided for @compactStorage.
  ///
  /// In en, this message translates to:
  /// **'Compact disk'**
  String get compactStorage;

  /// No description provided for @cloneInstance.
  ///
  /// In en, this message translates to:
  /// **'Clone instance'**
  String get cloneInstance;

  /// No description provided for @installPlay.
  ///
  /// In en, this message translates to:
  /// **'Install Play Store'**
  String get installPlay;

  /// No description provided for @removePlay.
  ///
  /// In en, this message translates to:
  /// **'Remove Play Store'**
  String get removePlay;

  /// No description provided for @importGame.
  ///
  /// In en, this message translates to:
  /// **'Import game'**
  String get importGame;

  /// No description provided for @managerUpdate.
  ///
  /// In en, this message translates to:
  /// **'Update manager'**
  String get managerUpdate;

  /// No description provided for @android17Image.
  ///
  /// In en, this message translates to:
  /// **'Android 17 system image'**
  String get android17Image;

  /// No description provided for @chooseSingleApk.
  ///
  /// In en, this message translates to:
  /// **'Select one APK file.'**
  String get chooseSingleApk;

  /// No description provided for @apkQueued.
  ///
  /// In en, this message translates to:
  /// **'APK installation is queued.'**
  String get apkQueued;

  /// No description provided for @taskNotAcknowledged.
  ///
  /// In en, this message translates to:
  /// **'Request sent, but no task was returned. Refresh before retrying.'**
  String get taskNotAcknowledged;

  /// No description provided for @trustedFilesWarning.
  ///
  /// In en, this message translates to:
  /// **'Use only trusted files. Installing will change the selected instance or components.\n\n{filenames}'**
  String trustedFilesWarning(String filenames);

  /// No description provided for @downloadSource.
  ///
  /// In en, this message translates to:
  /// **'Download source'**
  String get downloadSource;

  /// No description provided for @refreshComponents.
  ///
  /// In en, this message translates to:
  /// **'Refresh components'**
  String get refreshComponents;

  /// No description provided for @downloading.
  ///
  /// In en, this message translates to:
  /// **'Downloading'**
  String get downloading;

  /// No description provided for @retryDownload.
  ///
  /// In en, this message translates to:
  /// **'Retry download'**
  String get retryDownload;

  /// No description provided for @downloadAndroid17.
  ///
  /// In en, this message translates to:
  /// **'Download the Android 17 image'**
  String get downloadAndroid17;

  /// No description provided for @createNext.
  ///
  /// In en, this message translates to:
  /// **'Create a Next emulator'**
  String get createNext;

  /// No description provided for @requiredComponents.
  ///
  /// In en, this message translates to:
  /// **'Required components'**
  String get requiredComponents;

  /// No description provided for @ready.
  ///
  /// In en, this message translates to:
  /// **'Ready'**
  String get ready;

  /// No description provided for @missing.
  ///
  /// In en, this message translates to:
  /// **'Missing'**
  String get missing;

  /// No description provided for @bundledComponents.
  ///
  /// In en, this message translates to:
  /// **'Included components'**
  String get bundledComponents;

  /// No description provided for @notBundled.
  ///
  /// In en, this message translates to:
  /// **'Not included in this package'**
  String get notBundled;

  /// No description provided for @optionalComponents.
  ///
  /// In en, this message translates to:
  /// **'Optional components'**
  String get optionalComponents;

  /// No description provided for @installInInstance.
  ///
  /// In en, this message translates to:
  /// **'Available to install in an instance.'**
  String get installInInstance;

  /// No description provided for @installProgramFirst.
  ///
  /// In en, this message translates to:
  /// **'Install the complete simulator package first.'**
  String get installProgramFirst;

  /// No description provided for @downloadRequiredHint.
  ///
  /// In en, this message translates to:
  /// **'Also downloads any missing required components.'**
  String get downloadRequiredHint;

  /// No description provided for @optionalInstallHint.
  ///
  /// In en, this message translates to:
  /// **'Download now, then install in an instance when needed.'**
  String get optionalInstallHint;

  /// No description provided for @importPlayFiles.
  ///
  /// In en, this message translates to:
  /// **'Import Google Play files'**
  String get importPlayFiles;

  /// No description provided for @availableOnSupported.
  ///
  /// In en, this message translates to:
  /// **'Available to enable in supported instances.'**
  String get availableOnSupported;

  /// No description provided for @verifyOnlyHint.
  ///
  /// In en, this message translates to:
  /// **'Downloads and verifies files without installing them into an instance.'**
  String get verifyOnlyHint;

  /// No description provided for @importKernelSuFiles.
  ///
  /// In en, this message translates to:
  /// **'Import KernelSU files'**
  String get importKernelSuFiles;

  /// No description provided for @downloadCanceled.
  ///
  /// In en, this message translates to:
  /// **'Download canceled.'**
  String get downloadCanceled;

  /// No description provided for @downloadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not finish. Try again.'**
  String get downloadFailed;

  /// No description provided for @preparingDownload.
  ///
  /// In en, this message translates to:
  /// **'Preparing download…'**
  String get preparingDownload;

  /// No description provided for @download.
  ///
  /// In en, this message translates to:
  /// **'Download'**
  String get download;

  /// No description provided for @moreOptions.
  ///
  /// In en, this message translates to:
  /// **'More options'**
  String get moreOptions;

  /// No description provided for @viewFiles.
  ///
  /// In en, this message translates to:
  /// **'View files'**
  String get viewFiles;

  /// No description provided for @importLocal.
  ///
  /// In en, this message translates to:
  /// **'Import local files…'**
  String get importLocal;

  /// No description provided for @componentSource.
  ///
  /// In en, this message translates to:
  /// **'Component download source'**
  String get componentSource;

  /// No description provided for @mirror.
  ///
  /// In en, this message translates to:
  /// **'Mirror'**
  String get mirror;

  /// No description provided for @customUrls.
  ///
  /// In en, this message translates to:
  /// **'Custom addresses (one per line)'**
  String get customUrls;

  /// No description provided for @enterMirror.
  ///
  /// In en, this message translates to:
  /// **'Enter a mirror address.'**
  String get enterMirror;

  /// No description provided for @licenseMissing.
  ///
  /// In en, this message translates to:
  /// **'Download stopped because the full license could not be retrieved.'**
  String get licenseMissing;

  /// No description provided for @licenseTitle.
  ///
  /// In en, this message translates to:
  /// **'License agreement · {engineName}{suffix}'**
  String licenseTitle(String engineName, String suffix);

  /// No description provided for @licenseMessage.
  ///
  /// In en, this message translates to:
  /// **'Mirror: {source}. The download may require several GB of space.\n\n{license}'**
  String licenseMessage(String source, String license);

  /// No description provided for @acceptAndDownload.
  ///
  /// In en, this message translates to:
  /// **'Accept and download'**
  String get acceptAndDownload;

  /// No description provided for @storage.
  ///
  /// In en, this message translates to:
  /// **'Storage'**
  String get storage;

  /// No description provided for @storageUsageHint.
  ///
  /// In en, this message translates to:
  /// **'Shows actual space used, not the capacity of sparse disks.'**
  String get storageUsageHint;

  /// No description provided for @scanAgain.
  ///
  /// In en, this message translates to:
  /// **'Rescan'**
  String get scanAgain;

  /// No description provided for @instance.
  ///
  /// In en, this message translates to:
  /// **'Instances'**
  String get instance;

  /// No description provided for @components.
  ///
  /// In en, this message translates to:
  /// **'Components'**
  String get components;

  /// No description provided for @cache.
  ///
  /// In en, this message translates to:
  /// **'Cache'**
  String get cache;

  /// No description provided for @other.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get other;

  /// No description provided for @usedSpace.
  ///
  /// In en, this message translates to:
  /// **'Used: {size}'**
  String usedSpace(String size);

  /// No description provided for @availableSpace.
  ///
  /// In en, this message translates to:
  /// **'Available on this drive: {space}'**
  String availableSpace(String space);

  /// No description provided for @usageByInstance.
  ///
  /// In en, this message translates to:
  /// **'Usage by instance'**
  String get usageByInstance;

  /// No description provided for @diskUsage.
  ///
  /// In en, this message translates to:
  /// **'Data disk: {disk}    ·    Overlay: {overlay}'**
  String diskUsage(String disk, String overlay);

  /// No description provided for @scanSkipped.
  ///
  /// In en, this message translates to:
  /// **'Skipped {links} {links, plural, one{link} other{links}} and could not read {entries} {entries, plural, one{entry} other{entries}}.'**
  String scanSkipped(int entries, int links);

  /// No description provided for @tasks.
  ///
  /// In en, this message translates to:
  /// **'Tasks'**
  String get tasks;

  /// No description provided for @runningTasks.
  ///
  /// In en, this message translates to:
  /// **'{count} active    ·    Up to 50 recent tasks, plus any still active'**
  String runningTasks(int count);

  /// No description provided for @refreshTasks.
  ///
  /// In en, this message translates to:
  /// **'Refresh list'**
  String get refreshTasks;

  /// No description provided for @noTasks.
  ///
  /// In en, this message translates to:
  /// **'No tasks'**
  String get noTasks;

  /// No description provided for @taskHint.
  ///
  /// In en, this message translates to:
  /// **'Creation, startup, and installation tasks update here.'**
  String get taskHint;

  /// No description provided for @sessionMessages.
  ///
  /// In en, this message translates to:
  /// **'Messages from this connection'**
  String get sessionMessages;

  /// No description provided for @noMessages.
  ///
  /// In en, this message translates to:
  /// **'No messages yet.'**
  String get noMessages;

  /// No description provided for @waitingCanceled.
  ///
  /// In en, this message translates to:
  /// **'Stopped waiting without shutting down the simulator.'**
  String get waitingCanceled;

  /// No description provided for @appLaunchFailed.
  ///
  /// In en, this message translates to:
  /// **'The simulator started, but the app could not be opened.'**
  String get appLaunchFailed;

  /// No description provided for @cancelTaskTitle.
  ///
  /// In en, this message translates to:
  /// **'Cancel task {id}?'**
  String cancelTaskTitle(String id);

  /// No description provided for @cancelWaitHint.
  ///
  /// In en, this message translates to:
  /// **'Stop waiting, without shutting down the simulator.'**
  String get cancelWaitHint;

  /// No description provided for @cancelTaskHint.
  ///
  /// In en, this message translates to:
  /// **'ModAVD will try to cancel the task safely. Completed steps will not be undone automatically.'**
  String get cancelTaskHint;

  /// No description provided for @openDirectory.
  ///
  /// In en, this message translates to:
  /// **'Open folder'**
  String get openDirectory;

  /// No description provided for @details.
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get details;

  /// No description provided for @taskCreatedAt.
  ///
  /// In en, this message translates to:
  /// **'Created'**
  String get taskCreatedAt;

  /// No description provided for @taskFinishedAt.
  ///
  /// In en, this message translates to:
  /// **'Finished'**
  String get taskFinishedAt;

  /// No description provided for @taskTechnicalDetails.
  ///
  /// In en, this message translates to:
  /// **'Technical details'**
  String get taskTechnicalDetails;

  /// No description provided for @taskProgress.
  ///
  /// In en, this message translates to:
  /// **'Progress'**
  String get taskProgress;

  /// No description provided for @taskTitle.
  ///
  /// In en, this message translates to:
  /// **'Task {id}'**
  String taskTitle(String id);

  /// No description provided for @copyFeedback.
  ///
  /// In en, this message translates to:
  /// **'Copy feedback details'**
  String get copyFeedback;

  /// No description provided for @exportDiagnosticsMenu.
  ///
  /// In en, this message translates to:
  /// **'Export diagnostics…'**
  String get exportDiagnosticsMenu;

  /// No description provided for @openLogs.
  ///
  /// In en, this message translates to:
  /// **'Open logs folder'**
  String get openLogs;

  /// No description provided for @more.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get more;

  /// No description provided for @checkAgain.
  ///
  /// In en, this message translates to:
  /// **'Recheck'**
  String get checkAgain;

  /// No description provided for @noRecentDiagnostics.
  ///
  /// In en, this message translates to:
  /// **'No startup logs or failure reports in the past seven days.'**
  String get noRecentDiagnostics;

  /// No description provided for @recentLogs.
  ///
  /// In en, this message translates to:
  /// **'Recent instance logs'**
  String get recentLogs;

  /// No description provided for @lastSevenDays.
  ///
  /// In en, this message translates to:
  /// **'Past seven days'**
  String get lastSevenDays;

  /// No description provided for @engineReady.
  ///
  /// In en, this message translates to:
  /// **'Ready'**
  String get engineReady;

  /// No description provided for @engineNotReady.
  ///
  /// In en, this message translates to:
  /// **'Not ready'**
  String get engineNotReady;

  /// No description provided for @classicEngine.
  ///
  /// In en, this message translates to:
  /// **'Classic engine'**
  String get classicEngine;

  /// No description provided for @engineStatus.
  ///
  /// In en, this message translates to:
  /// **'{engineName} engine · {status}'**
  String engineStatus(String engineName, String status);

  /// No description provided for @viewComponents.
  ///
  /// In en, this message translates to:
  /// **'View components'**
  String get viewComponents;

  /// No description provided for @environmentCheck.
  ///
  /// In en, this message translates to:
  /// **'Environment checks'**
  String get environmentCheck;

  /// No description provided for @passed.
  ///
  /// In en, this message translates to:
  /// **'Pass'**
  String get passed;

  /// No description provided for @notPassed.
  ///
  /// In en, this message translates to:
  /// **'Fail'**
  String get notPassed;

  /// No description provided for @notChecked.
  ///
  /// In en, this message translates to:
  /// **'Not checked'**
  String get notChecked;

  /// No description provided for @feedbackFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not generate feedback details.'**
  String get feedbackFailed;

  /// No description provided for @feedbackCopied.
  ///
  /// In en, this message translates to:
  /// **'Feedback details copied'**
  String get feedbackCopied;

  /// No description provided for @diagnosticsPrivacyHint.
  ///
  /// In en, this message translates to:
  /// **'With no simulators selected, only host information is collected. The archive may contain paths, app names and logs, and is saved locally.'**
  String get diagnosticsPrivacyHint;

  /// No description provided for @selectAllInstances.
  ///
  /// In en, this message translates to:
  /// **'Select all simulators'**
  String get selectAllInstances;

  /// No description provided for @selectDirectory.
  ///
  /// In en, this message translates to:
  /// **'Select folder'**
  String get selectDirectory;

  /// No description provided for @exportHere.
  ///
  /// In en, this message translates to:
  /// **'Choose an export folder'**
  String get exportHere;

  /// No description provided for @disconnectService.
  ///
  /// In en, this message translates to:
  /// **'Disconnect'**
  String get disconnectService;

  /// No description provided for @managerVersion.
  ///
  /// In en, this message translates to:
  /// **'Local manager {version}'**
  String managerVersion(String version);

  /// No description provided for @managerProtocol.
  ///
  /// In en, this message translates to:
  /// **'{root}    ·    Protocol {protocol}'**
  String managerProtocol(String root, String protocol);

  /// No description provided for @appearanceLanguage.
  ///
  /// In en, this message translates to:
  /// **'Appearance and language'**
  String get appearanceLanguage;

  /// No description provided for @followSystem.
  ///
  /// In en, this message translates to:
  /// **'Follow system'**
  String get followSystem;

  /// No description provided for @light.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get light;

  /// No description provided for @dark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get dark;

  /// No description provided for @simplifiedChinese.
  ///
  /// In en, this message translates to:
  /// **'Simplified Chinese'**
  String get simplifiedChinese;

  /// No description provided for @theme.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get theme;

  /// No description provided for @themeHint.
  ///
  /// In en, this message translates to:
  /// **'Shared with the emulator. Running emulators pick up changes after restart.'**
  String get themeHint;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @activeLanguage.
  ///
  /// In en, this message translates to:
  /// **'Current language:'**
  String get activeLanguage;

  /// No description provided for @languageFallback.
  ///
  /// In en, this message translates to:
  /// **' (English is used here for the currently selected language)'**
  String get languageFallback;

  /// No description provided for @otherLanguage.
  ///
  /// In en, this message translates to:
  /// **'Other language selected in ModAVD'**
  String get otherLanguage;

  /// No description provided for @shortcuts.
  ///
  /// In en, this message translates to:
  /// **'Shortcuts'**
  String get shortcuts;

  /// No description provided for @checkShortcut.
  ///
  /// In en, this message translates to:
  /// **'Check shortcut'**
  String get checkShortcut;

  /// No description provided for @shortcutSupport.
  ///
  /// In en, this message translates to:
  /// **'Shortcut support'**
  String get shortcutSupport;

  /// No description provided for @showReservedKeys.
  ///
  /// In en, this message translates to:
  /// **'View shortcuts in use'**
  String get showReservedKeys;

  /// No description provided for @updateReviewExpired.
  ///
  /// In en, this message translates to:
  /// **'The update or running emulators changed. Check the current list before trying again.'**
  String get updateReviewExpired;

  /// No description provided for @updateUnsupported.
  ///
  /// In en, this message translates to:
  /// **'This build cannot install updates.'**
  String get updateUnsupported;

  /// No description provided for @shutdownUpdateTitle.
  ///
  /// In en, this message translates to:
  /// **'Shut down and update?'**
  String get shutdownUpdateTitle;

  /// No description provided for @shutdownUpdateWarning.
  ///
  /// In en, this message translates to:
  /// **'The update will be downloaded and verified before these emulators shut down: {instances}. Save your progress first.'**
  String shutdownUpdateWarning(String instances);

  /// No description provided for @shutdownAndUpdate.
  ///
  /// In en, this message translates to:
  /// **'Shut down and update'**
  String get shutdownAndUpdate;

  /// No description provided for @mirrorChyanCdk.
  ///
  /// In en, this message translates to:
  /// **'MirrorChyan CDK'**
  String get mirrorChyanCdk;

  /// No description provided for @githubToken.
  ///
  /// In en, this message translates to:
  /// **'GitHub access token'**
  String get githubToken;

  /// No description provided for @updating.
  ///
  /// In en, this message translates to:
  /// **'Updating…'**
  String get updating;

  /// No description provided for @updateDownloaded.
  ///
  /// In en, this message translates to:
  /// **'Downloaded. Ready to install.'**
  String get updateDownloaded;

  /// No description provided for @updateUnchecked.
  ///
  /// In en, this message translates to:
  /// **'No update check yet'**
  String get updateUnchecked;

  /// No description provided for @checkComplete.
  ///
  /// In en, this message translates to:
  /// **'Check complete'**
  String get checkComplete;

  /// No description provided for @currentVersion.
  ///
  /// In en, this message translates to:
  /// **'Current version: {version}{suffix}'**
  String currentVersion(String version, String suffix);

  /// No description provided for @latestVersion.
  ///
  /// In en, this message translates to:
  /// **'    ·    Latest: {version}'**
  String latestVersion(String version);

  /// No description provided for @checkUpdates.
  ///
  /// In en, this message translates to:
  /// **'Check for updates'**
  String get checkUpdates;

  /// No description provided for @updateSource.
  ///
  /// In en, this message translates to:
  /// **'Update source'**
  String get updateSource;

  /// No description provided for @mirrorChyan.
  ///
  /// In en, this message translates to:
  /// **'MirrorChyan'**
  String get mirrorChyan;

  /// No description provided for @downloadCredential.
  ///
  /// In en, this message translates to:
  /// **'Download credentials'**
  String get downloadCredential;

  /// No description provided for @saved.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get saved;

  /// No description provided for @notSet.
  ///
  /// In en, this message translates to:
  /// **'Not set'**
  String get notSet;

  /// No description provided for @installDownloaded.
  ///
  /// In en, this message translates to:
  /// **'Install downloaded update'**
  String get installDownloaded;

  /// No description provided for @downloadInstall.
  ///
  /// In en, this message translates to:
  /// **'Download and install'**
  String get downloadInstall;

  /// No description provided for @checkOnlyBuild.
  ///
  /// In en, this message translates to:
  /// **'This build can check for updates but cannot install them.'**
  String get checkOnlyBuild;

  /// No description provided for @projectHome.
  ///
  /// In en, this message translates to:
  /// **'Project homepage'**
  String get projectHome;

  /// No description provided for @saveCredentialFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save update credentials. Try again.'**
  String get saveCredentialFailed;

  /// No description provided for @replaceCredentialHint.
  ///
  /// In en, this message translates to:
  /// **'Enter a new credential to replace the saved one.'**
  String get replaceCredentialHint;

  /// No description provided for @enterCredentialHint.
  ///
  /// In en, this message translates to:
  /// **'Enter a credential to save it.'**
  String get enterCredentialHint;

  /// No description provided for @clearCredential.
  ///
  /// In en, this message translates to:
  /// **'Clear saved credential'**
  String get clearCredential;

  /// No description provided for @jobCancelRequested.
  ///
  /// In en, this message translates to:
  /// **'Cancellation requested. Waiting for the task to finish.'**
  String get jobCancelRequested;

  /// No description provided for @jobStoppedDuringStart.
  ///
  /// In en, this message translates to:
  /// **'A shutdown interrupted startup. Check the emulator status.'**
  String get jobStoppedDuringStart;

  /// No description provided for @jobQueued.
  ///
  /// In en, this message translates to:
  /// **'Queued'**
  String get jobQueued;

  /// No description provided for @jobAccepted.
  ///
  /// In en, this message translates to:
  /// **'Request accepted. Track progress in Tasks.'**
  String get jobAccepted;

  /// No description provided for @jobMixed.
  ///
  /// In en, this message translates to:
  /// **'Some tasks need attention. Check Tasks for details.'**
  String get jobMixed;

  /// No description provided for @proxyConfigured.
  ///
  /// In en, this message translates to:
  /// **'Proxy configured. Waiting for confirmation from Android.'**
  String get proxyConfigured;

  /// No description provided for @proxyApplied.
  ///
  /// In en, this message translates to:
  /// **'Proxy active'**
  String get proxyApplied;

  /// No description provided for @proxyFailure.
  ///
  /// In en, this message translates to:
  /// **'Proxy failed to apply'**
  String get proxyFailure;

  /// No description provided for @proxyWarningStatus.
  ///
  /// In en, this message translates to:
  /// **'Check the proxy connection'**
  String get proxyWarningStatus;

  /// No description provided for @proxyBooting.
  ///
  /// In en, this message translates to:
  /// **'Proxy will apply when startup finishes'**
  String get proxyBooting;

  /// No description provided for @proxyNextBoot.
  ///
  /// In en, this message translates to:
  /// **'Proxy will apply on the next boot'**
  String get proxyNextBoot;

  /// No description provided for @proxyNoApps.
  ///
  /// In en, this message translates to:
  /// **'No apps selected for this proxy'**
  String get proxyNoApps;

  /// No description provided for @savedNextBoot.
  ///
  /// In en, this message translates to:
  /// **'Settings saved. Changes apply on the next boot.'**
  String get savedNextBoot;

  /// No description provided for @differentSession.
  ///
  /// In en, this message translates to:
  /// **'The manager session changed. Reopen the page and try again.'**
  String get differentSession;

  /// No description provided for @mappingConflict.
  ///
  /// In en, this message translates to:
  /// **'The mappings changed elsewhere. Your draft is still here. Save a copy before reloading.'**
  String get mappingConflict;

  /// No description provided for @smartMemoryOptimization.
  ///
  /// In en, this message translates to:
  /// **'Smart memory optimization'**
  String get smartMemoryOptimization;

  /// No description provided for @smartMemoryOptimizationHint.
  ///
  /// In en, this message translates to:
  /// **'Manages memory while running to reduce memory usage. May affect gameplay smoothness.'**
  String get smartMemoryOptimizationHint;

  /// No description provided for @invalidSavedFps.
  ///
  /// In en, this message translates to:
  /// **'The saved target frame rate is invalid. Select a valid rate and save to repair it.'**
  String get invalidSavedFps;

  /// No description provided for @targetFpsPresetRequired.
  ///
  /// In en, this message translates to:
  /// **'Select a target refresh rate preset.'**
  String get targetFpsPresetRequired;

  /// No description provided for @settingsConflict.
  ///
  /// In en, this message translates to:
  /// **'These settings changed elsewhere. Your edits are still here. Reopen settings to compare before saving.'**
  String get settingsConflict;

  /// No description provided for @hardwareNames.
  ///
  /// In en, this message translates to:
  /// **'CPU and GPU names'**
  String get hardwareNames;

  /// No description provided for @fillModelNames.
  ///
  /// In en, this message translates to:
  /// **'Use model preset'**
  String get fillModelNames;

  /// No description provided for @resetModelNames.
  ///
  /// In en, this message translates to:
  /// **'Clear names'**
  String get resetModelNames;

  /// No description provided for @hardwareNamesHint.
  ///
  /// In en, this message translates to:
  /// **'Leave blank for image defaults. Cold boot to apply. Clocks, thermal controls and Vulkan devices stay unchanged.'**
  String get hardwareNamesHint;

  /// No description provided for @socMaker.
  ///
  /// In en, this message translates to:
  /// **'SoC manufacturer'**
  String get socMaker;

  /// No description provided for @cpuSocName.
  ///
  /// In en, this message translates to:
  /// **'CPU model (SoC)'**
  String get cpuSocName;

  /// No description provided for @glMaker.
  ///
  /// In en, this message translates to:
  /// **'GPU vendor'**
  String get glMaker;

  /// No description provided for @glName.
  ///
  /// In en, this message translates to:
  /// **'GPU name (OpenGL ES)'**
  String get glName;

  /// No description provided for @defaultHardwareName.
  ///
  /// In en, this message translates to:
  /// **'Image default'**
  String get defaultHardwareName;

  /// No description provided for @deviceModel.
  ///
  /// In en, this message translates to:
  /// **'Device model'**
  String get deviceModel;

  /// No description provided for @defaultDeviceModel.
  ///
  /// In en, this message translates to:
  /// **'System default'**
  String get defaultDeviceModel;

  /// No description provided for @unavailableSelection.
  ///
  /// In en, this message translates to:
  /// **'{value} (unavailable)'**
  String unavailableSelection(String value);

  /// No description provided for @deviceOptionsReadError.
  ///
  /// In en, this message translates to:
  /// **'Could not load device models. Reopen settings to retry.'**
  String get deviceOptionsReadError;

  /// No description provided for @stageLaunch.
  ///
  /// In en, this message translates to:
  /// **'Launching the emulator'**
  String get stageLaunch;

  /// No description provided for @stageTune.
  ///
  /// In en, this message translates to:
  /// **'Applying Android settings'**
  String get stageTune;

  /// No description provided for @stageIme.
  ///
  /// In en, this message translates to:
  /// **'Setting up the keyboard'**
  String get stageIme;

  /// No description provided for @stageGraphics.
  ///
  /// In en, this message translates to:
  /// **'Adjusting graphics compatibility'**
  String get stageGraphics;

  /// No description provided for @stageSetup.
  ///
  /// In en, this message translates to:
  /// **'Finishing Android setup'**
  String get stageSetup;

  /// No description provided for @stageShutdown.
  ///
  /// In en, this message translates to:
  /// **'Setup complete. Shutting down the emulator'**
  String get stageShutdown;

  /// No description provided for @showWindowFps.
  ///
  /// In en, this message translates to:
  /// **'Show Android FPS'**
  String get showWindowFps;

  /// No description provided for @showWindowFpsLinuxHint.
  ///
  /// In en, this message translates to:
  /// **'The top-left counter measures the Android display stream. Compatible Linux windows update as soon as you save.'**
  String get showWindowFpsLinuxHint;

  /// No description provided for @showWindowFpsHint.
  ///
  /// In en, this message translates to:
  /// **'Shows the actual Android frame rate in the top-left corner of the emulator window. Takes effect the next time the window opens.'**
  String get showWindowFpsHint;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'zh'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'zh':
      return AppLocalizationsZh();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
