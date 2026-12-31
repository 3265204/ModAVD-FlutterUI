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
  /// **'Advanced'**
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

  /// No description provided for @displayWidth.
  ///
  /// In en, this message translates to:
  /// **'Width'**
  String get displayWidth;

  /// No description provided for @displayHeight.
  ///
  /// In en, this message translates to:
  /// **'Height'**
  String get displayHeight;

  /// No description provided for @displaySizeHint.
  ///
  /// In en, this message translates to:
  /// **'Use even values from 160 to 4096. Width must be at least height. For portrait, change the orientation.'**
  String get displaySizeHint;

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
  /// **'View the last 2,000 logcat lines while the instance is running or an existing archive after shutdown.'**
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
  /// **'Choose a trusted ModAVD workspace containing the sdk folder. Start and connect launches the workspace’s {executable} service.'**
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
  /// **'Connects only to a local ModAVDManager HTTP API v1 service. Session credentials are not saved after disconnecting.'**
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

  /// No description provided for @refreshTarget.
  ///
  /// In en, this message translates to:
  /// **'Target refresh rate'**
  String get refreshTarget;

  /// No description provided for @layerTitle.
  ///
  /// In en, this message translates to:
  /// **'Foreground layer'**
  String get layerTitle;

  /// No description provided for @layerHint.
  ///
  /// In en, this message translates to:
  /// **'Keep one game full screen for about 3 seconds.'**
  String get layerHint;

  /// No description provided for @layerMeasure.
  ///
  /// In en, this message translates to:
  /// **'Measure FPS'**
  String get layerMeasure;

  /// No description provided for @layerSampling.
  ///
  /// In en, this message translates to:
  /// **'Measuring…'**
  String get layerSampling;

  /// No description provided for @layerReadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not read layer timing data. Check that the instance is running and try again.'**
  String get layerReadFailed;

  /// No description provided for @layerUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Could not get a continuous sample. Keep the same game full screen and try again.'**
  String get layerUnavailable;

  /// No description provided for @layerRate.
  ///
  /// In en, this message translates to:
  /// **'Presented at {fps} FPS'**
  String layerRate(String fps);

  /// No description provided for @layerTiming.
  ///
  /// In en, this message translates to:
  /// **'{count} frames · {seconds} s · P95 interval {gap} ms'**
  String layerTiming(String count, String seconds, String gap);

  /// No description provided for @layerDisplay.
  ///
  /// In en, this message translates to:
  /// **'Display {display} Hz · System render rate {render} Hz'**
  String layerDisplay(String display, String render);

  /// No description provided for @layerCaveat.
  ///
  /// In en, this message translates to:
  /// **'This measures layer presentations. It cannot determine the game simulation rate.'**
  String get layerCaveat;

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

  /// No description provided for @aboutTitle.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get aboutTitle;

  /// No description provided for @aboutDescription.
  ///
  /// In en, this message translates to:
  /// **'This software is the community UI edition of ModAVD. Manage Android emulators, configure instances, install apps and customize key mappings.'**
  String get aboutDescription;

  /// No description provided for @aboutSummary.
  ///
  /// In en, this message translates to:
  /// **'Versions, trademarks and open source licenses'**
  String get aboutSummary;

  /// No description provided for @aboutFlutterNotice.
  ///
  /// In en, this message translates to:
  /// **'This application is built with the Flutter™ SDK. Flutter and the related logos are trademarks of Google LLC. This software is not endorsed by or affiliated with Google LLC.'**
  String get aboutFlutterNotice;

  /// No description provided for @aboutLicenses.
  ///
  /// In en, this message translates to:
  /// **'Open source licenses'**
  String get aboutLicenses;

  /// No description provided for @aboutProjectLicense.
  ///
  /// In en, this message translates to:
  /// **'Project license'**
  String get aboutProjectLicense;

  /// No description provided for @aboutNotices.
  ///
  /// In en, this message translates to:
  /// **'Copyright and third-party notices'**
  String get aboutNotices;

  /// No description provided for @aboutDependencies.
  ///
  /// In en, this message translates to:
  /// **'Dependencies and fonts'**
  String get aboutDependencies;

  /// No description provided for @aboutSearch.
  ///
  /// In en, this message translates to:
  /// **'Search packages or fonts'**
  String get aboutSearch;

  /// No description provided for @aboutNoResults.
  ///
  /// In en, this message translates to:
  /// **'No matching packages or fonts.'**
  String get aboutNoResults;

  /// No description provided for @aboutTrademarks.
  ///
  /// In en, this message translates to:
  /// **'Trademarks'**
  String get aboutTrademarks;

  /// No description provided for @aboutClient.
  ///
  /// In en, this message translates to:
  /// **'PrismUI client'**
  String get aboutClient;

  /// No description provided for @aboutManager.
  ///
  /// In en, this message translates to:
  /// **'Local manager'**
  String get aboutManager;

  /// No description provided for @aboutPackage.
  ///
  /// In en, this message translates to:
  /// **'ModAVD package'**
  String get aboutPackage;

  /// No description provided for @aboutApi.
  ///
  /// In en, this message translates to:
  /// **'Local API'**
  String get aboutApi;

  /// No description provided for @aboutCopyVersions.
  ///
  /// In en, this message translates to:
  /// **'Copy version info'**
  String get aboutCopyVersions;

  /// No description provided for @aboutCopied.
  ///
  /// In en, this message translates to:
  /// **'Copied'**
  String get aboutCopied;

  /// No description provided for @aboutCopyFailed.
  ///
  /// In en, this message translates to:
  /// **'Copy failed'**
  String get aboutCopyFailed;

  /// No description provided for @managerUpdate.
  ///
  /// In en, this message translates to:
  /// **'ModAVD package update'**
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
  /// **'{root}    ·    API v{protocol}'**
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

  /// No description provided for @themeStyle.
  ///
  /// In en, this message translates to:
  /// **'Interface style'**
  String get themeStyle;

  /// No description provided for @themeStyleHint.
  ///
  /// In en, this message translates to:
  /// **'Switch between the default Fluent style and the original ModAVDManager warm theme.'**
  String get themeStyleHint;

  /// No description provided for @themeStyleFluent.
  ///
  /// In en, this message translates to:
  /// **'Fluent (Default)'**
  String get themeStyleFluent;

  /// No description provided for @themeStyleClassic.
  ///
  /// In en, this message translates to:
  /// **'ModAVDManager Classic'**
  String get themeStyleClassic;

  /// No description provided for @classicInstances.
  ///
  /// In en, this message translates to:
  /// **'Instances'**
  String get classicInstances;

  /// No description provided for @classicNewInstance.
  ///
  /// In en, this message translates to:
  /// **'New instance'**
  String get classicNewInstance;

  /// No description provided for @classicNewFirstInstance.
  ///
  /// In en, this message translates to:
  /// **'Create first instance'**
  String get classicNewFirstInstance;

  /// No description provided for @classicEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No instances yet'**
  String get classicEmptyTitle;

  /// No description provided for @classicEmptyDesc.
  ///
  /// In en, this message translates to:
  /// **'Each instance is an independent Android emulator that can sign in to its own game account.'**
  String get classicEmptyDesc;

  /// No description provided for @classicEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'Creating an instance boots and initializes it in the background, which usually takes a few minutes.'**
  String get classicEmptyHint;

  /// No description provided for @classicFeedback.
  ///
  /// In en, this message translates to:
  /// **'Feedback'**
  String get classicFeedback;

  /// No description provided for @classicSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get classicSettings;

  /// No description provided for @classicShow.
  ///
  /// In en, this message translates to:
  /// **'Show'**
  String get classicShow;

  /// No description provided for @classicCardView.
  ///
  /// In en, this message translates to:
  /// **'Cards'**
  String get classicCardView;

  /// No description provided for @classicListView.
  ///
  /// In en, this message translates to:
  /// **'List'**
  String get classicListView;

  /// No description provided for @classicCopyAdb.
  ///
  /// In en, this message translates to:
  /// **'Copy ADB address'**
  String get classicCopyAdb;

  /// No description provided for @classicNotBooted.
  ///
  /// In en, this message translates to:
  /// **'Not started'**
  String get classicNotBooted;

  /// No description provided for @classicBoot.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get classicBoot;

  /// No description provided for @classicShutDown.
  ///
  /// In en, this message translates to:
  /// **'Shut down'**
  String get classicShutDown;

  /// No description provided for @classicBooting.
  ///
  /// In en, this message translates to:
  /// **'Starting'**
  String get classicBooting;

  /// No description provided for @classicCreating.
  ///
  /// In en, this message translates to:
  /// **'Creating'**
  String get classicCreating;

  /// No description provided for @classicCreateFailed.
  ///
  /// In en, this message translates to:
  /// **'Create failed'**
  String get classicCreateFailed;

  /// No description provided for @classicBootFailed.
  ///
  /// In en, this message translates to:
  /// **'Start failed'**
  String get classicBootFailed;

  /// No description provided for @classicCores.
  ///
  /// In en, this message translates to:
  /// **'{count} cores'**
  String classicCores(int count);

  /// No description provided for @classicDiskShort.
  ///
  /// In en, this message translates to:
  /// **'Disk {gb} GB'**
  String classicDiskShort(String gb);

  /// No description provided for @classicDiskFull.
  ///
  /// In en, this message translates to:
  /// **'Data disk {gb} GB'**
  String classicDiskFull(String gb);

  /// No description provided for @classicUsedShort.
  ///
  /// In en, this message translates to:
  /// **'Used {size}'**
  String classicUsedShort(String size);

  /// No description provided for @classicUsedFull.
  ///
  /// In en, this message translates to:
  /// **'Disk usage {size}'**
  String classicUsedFull(String size);

  /// No description provided for @classicCfgFull.
  ///
  /// In en, this message translates to:
  /// **'{cpu} CPU cores · Memory {mem} · {fps} Hz'**
  String classicCfgFull(String cpu, String mem, String fps);

  /// No description provided for @classicViewLogs.
  ///
  /// In en, this message translates to:
  /// **'View logs'**
  String get classicViewLogs;

  /// No description provided for @classicSettingsEllipsis.
  ///
  /// In en, this message translates to:
  /// **'Settings…'**
  String get classicSettingsEllipsis;

  /// No description provided for @classicProxyEllipsis.
  ///
  /// In en, this message translates to:
  /// **'App proxy…'**
  String get classicProxyEllipsis;

  /// No description provided for @classicKeymapEllipsis.
  ///
  /// In en, this message translates to:
  /// **'Key mappings…'**
  String get classicKeymapEllipsis;

  /// No description provided for @classicHeadlessTip.
  ///
  /// In en, this message translates to:
  /// **'Headless: started from CLI with no window; can be shut down here'**
  String get classicHeadlessTip;

  /// No description provided for @classicKernelSUTip.
  ///
  /// In en, this message translates to:
  /// **'KernelSU configured'**
  String get classicKernelSUTip;

  /// No description provided for @classicAndroidNewEngine.
  ///
  /// In en, this message translates to:
  /// **'Android {version} · New engine (preview)'**
  String classicAndroidNewEngine(int version);

  /// No description provided for @classicEngineUnknown.
  ///
  /// In en, this message translates to:
  /// **'Unknown engine'**
  String get classicEngineUnknown;

  /// No description provided for @classicOpenViewerTip.
  ///
  /// In en, this message translates to:
  /// **'Live screen; click to interact'**
  String get classicOpenViewerTip;

  /// No description provided for @classicStartToViewTip.
  ///
  /// In en, this message translates to:
  /// **'Start the instance to view its screen'**
  String get classicStartToViewTip;

  /// No description provided for @classicFetchingFrame.
  ///
  /// In en, this message translates to:
  /// **'Fetching screen…'**
  String get classicFetchingFrame;

  /// No description provided for @classicSoftwareRenderer.
  ///
  /// In en, this message translates to:
  /// **'Software rendering: GPU driver unavailable, games may stutter'**
  String get classicSoftwareRenderer;

  /// No description provided for @classicSoftwareRendererSetting.
  ///
  /// In en, this message translates to:
  /// **'Software rendering: games may stutter'**
  String get classicSoftwareRendererSetting;

  /// No description provided for @classicDiagnosticsMode.
  ///
  /// In en, this message translates to:
  /// **'Diagnostics mode'**
  String get classicDiagnosticsMode;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @activeLanguage.
  ///
  /// In en, this message translates to:
  /// **'Current language: '**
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

  /// No description provided for @linuxPackage.
  ///
  /// In en, this message translates to:
  /// **'Linux x64 package'**
  String get linuxPackage;

  /// No description provided for @linuxPackageHint.
  ///
  /// In en, this message translates to:
  /// **'Download ModAVD from GitHub. The manager restarts after installation. Your SDK, instances and settings are kept.'**
  String get linuxPackageHint;

  /// No description provided for @linuxPreviewHint.
  ///
  /// In en, this message translates to:
  /// **'Install the Linux x64 package from the ModAVD releases page first.'**
  String get linuxPreviewHint;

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

  /// No description provided for @ccdAffinity.
  ///
  /// In en, this message translates to:
  /// **'Single CCD'**
  String get ccdAffinity;

  /// No description provided for @ccdOffHint.
  ///
  /// In en, this message translates to:
  /// **'Let the operating system schedule vCPUs. Only threads still managed by ModAVD are restored.'**
  String get ccdOffHint;

  /// No description provided for @ccdOff.
  ///
  /// In en, this message translates to:
  /// **'Off · System scheduling'**
  String get ccdOff;

  /// No description provided for @ccdAuto.
  ///
  /// In en, this message translates to:
  /// **'Balanced · follow load'**
  String get ccdAuto;

  /// No description provided for @ccdChoice.
  ///
  /// In en, this message translates to:
  /// **'CCD {id} · {cores} physical cores'**
  String ccdChoice(int id, int cores);

  /// No description provided for @ccdHint.
  ///
  /// In en, this message translates to:
  /// **'Manual and balanced modes affect only vCPU threads. Switching to or from the default requires a cold boot.'**
  String get ccdHint;

  /// No description provided for @ccdAutoHint.
  ///
  /// In en, this message translates to:
  /// **'Switches between L3 groups only after a sustained load imbalance, at least 30 seconds apart.'**
  String get ccdAutoHint;

  /// No description provided for @ccdCpus.
  ///
  /// In en, this message translates to:
  /// **'Logical processors {cpus}.'**
  String ccdCpus(String cpus);

  /// No description provided for @ccdUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Saved group unavailable. Choose Default to clear this setting.'**
  String get ccdUnavailable;

  /// No description provided for @ccdUnconfirmed.
  ///
  /// In en, this message translates to:
  /// **'Binding unconfirmed. Wait a moment after saving, then refresh.'**
  String get ccdUnconfirmed;

  /// No description provided for @ccdActive.
  ///
  /// In en, this message translates to:
  /// **'Bound to CCD {id} · {count} vCPU threads'**
  String ccdActive(int id, int count);

  /// No description provided for @ccdDefault.
  ///
  /// In en, this message translates to:
  /// **'Default · boot policy'**
  String get ccdDefault;

  /// No description provided for @ccdDefaultHint.
  ///
  /// In en, this message translates to:
  /// **'Keep the scheduling policy selected at boot. Shut down and start again when switching to or from this option.'**
  String get ccdDefaultHint;

  /// No description provided for @ccdCacheChoice.
  ///
  /// In en, this message translates to:
  /// **'CCD {id} · {cores} cores · {cache} MiB L3'**
  String ccdCacheChoice(int id, int cores, int cache);

  /// No description provided for @graphicsBackend.
  ///
  /// In en, this message translates to:
  /// **'Graphics backend'**
  String get graphicsBackend;

  /// No description provided for @graphicsBackendHint.
  ///
  /// In en, this message translates to:
  /// **'Vulkan is the default. OpenGL loads KernelSU on the next cold boot, giving the Android ADB shell root access. Saved GPU names apply only with Vulkan.'**
  String get graphicsBackendHint;

  /// No description provided for @openGLUnavailable.
  ///
  /// In en, this message translates to:
  /// **'OpenGL requires verified KernelSU components. Check the components and whether KernelSU is disabled.'**
  String get openGLUnavailable;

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

  /// No description provided for @flutterUiClient.
  ///
  /// In en, this message translates to:
  /// **'PrismUI'**
  String get flutterUiClient;

  /// No description provided for @flutterUiVersion.
  ///
  /// In en, this message translates to:
  /// **'PrismUI client v{version}'**
  String flutterUiVersion(String version);

  /// No description provided for @flutterUiUpdateHint.
  ///
  /// In en, this message translates to:
  /// **'Independent frontend client. Check GitHub Releases for PrismUI updates.'**
  String get flutterUiUpdateHint;

  /// No description provided for @flutterUiUpdateAvailable.
  ///
  /// In en, this message translates to:
  /// **'New PrismUI release available: {tag}'**
  String flutterUiUpdateAvailable(String tag);

  /// No description provided for @flutterUiUpToDate.
  ///
  /// In en, this message translates to:
  /// **'PrismUI is up to date.'**
  String get flutterUiUpToDate;

  /// No description provided for @openDownloadPage.
  ///
  /// In en, this message translates to:
  /// **'Open download page'**
  String get openDownloadPage;

  /// No description provided for @updateReleaseChannel.
  ///
  /// In en, this message translates to:
  /// **'Release channel'**
  String get updateReleaseChannel;

  /// No description provided for @updateReleaseChannelHint.
  ///
  /// In en, this message translates to:
  /// **'Switch between stable releases and early preview builds.'**
  String get updateReleaseChannelHint;

  /// No description provided for @releaseChannelStable.
  ///
  /// In en, this message translates to:
  /// **'Stable'**
  String get releaseChannelStable;

  /// No description provided for @releaseChannelBeta.
  ///
  /// In en, this message translates to:
  /// **'Preview'**
  String get releaseChannelBeta;

  /// No description provided for @updateProxy.
  ///
  /// In en, this message translates to:
  /// **'Update proxy'**
  String get updateProxy;

  /// No description provided for @updateProxyHint.
  ///
  /// In en, this message translates to:
  /// **'Optional proxy URL for ModAVD updates. Leave empty to use automatic detection.'**
  String get updateProxyHint;

  /// No description provided for @githubMirror.
  ///
  /// In en, this message translates to:
  /// **'GitHub mirror'**
  String get githubMirror;

  /// No description provided for @githubMirrorHint.
  ///
  /// In en, this message translates to:
  /// **'Optional GitHub mirror URL for ModAVD updates. Leave empty for automatic selection.'**
  String get githubMirrorHint;

  /// No description provided for @restoreAutomatic.
  ///
  /// In en, this message translates to:
  /// **'Restore automatic'**
  String get restoreAutomatic;

  /// No description provided for @usageStatistics.
  ///
  /// In en, this message translates to:
  /// **'Usage statistics'**
  String get usageStatistics;

  /// No description provided for @usageStatisticsHint.
  ///
  /// In en, this message translates to:
  /// **'Report anonymous boot counts to help improve ModAVD compatibility.'**
  String get usageStatisticsHint;

  /// No description provided for @hostGpu.
  ///
  /// In en, this message translates to:
  /// **'Host GPU'**
  String get hostGpu;

  /// No description provided for @nextTranslator.
  ///
  /// In en, this message translates to:
  /// **'ARM translator'**
  String get nextTranslator;

  /// No description provided for @frameGeneration.
  ///
  /// In en, this message translates to:
  /// **'Frame generation (experimental)'**
  String get frameGeneration;

  /// No description provided for @frameMultiplier.
  ///
  /// In en, this message translates to:
  /// **'Frame multiplier'**
  String get frameMultiplier;

  /// No description provided for @superResolution.
  ///
  /// In en, this message translates to:
  /// **'Super resolution (experimental)'**
  String get superResolution;

  /// No description provided for @frameGenerationComponents.
  ///
  /// In en, this message translates to:
  /// **'Frame generation runtimes (experimental)'**
  String get frameGenerationComponents;

  /// No description provided for @uninstall.
  ///
  /// In en, this message translates to:
  /// **'Uninstall'**
  String get uninstall;

  /// No description provided for @removed.
  ///
  /// In en, this message translates to:
  /// **'Removed'**
  String get removed;

  /// No description provided for @frameGenLicenseTitle.
  ///
  /// In en, this message translates to:
  /// **'{name} license'**
  String frameGenLicenseTitle(String name);

  /// No description provided for @removeFrameGenTitle.
  ///
  /// In en, this message translates to:
  /// **'Uninstall {name}'**
  String removeFrameGenTitle(String name);

  /// No description provided for @removeFrameGenWarning.
  ///
  /// In en, this message translates to:
  /// **'Remove the downloaded {name} runtime files? Close any emulator window using it first.'**
  String removeFrameGenWarning(String name);

  /// No description provided for @nextMacWelcomeAppearance.
  ///
  /// In en, this message translates to:
  /// **'These choices apply to the welcome screen. Once connected, the workspace controls the theme and language.'**
  String get nextMacWelcomeAppearance;

  /// No description provided for @nextMacChooseWorkspace.
  ///
  /// In en, this message translates to:
  /// **'Choose workspace'**
  String get nextMacChooseWorkspace;

  /// No description provided for @nextMacUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Choose a trusted workspace with a readable mas-avd.json file.'**
  String get nextMacUnavailable;

  /// No description provided for @nextMacPorts.
  ///
  /// In en, this message translates to:
  /// **'Check the port settings for this workspace.'**
  String get nextMacPorts;

  /// No description provided for @nextMacTimeout.
  ///
  /// In en, this message translates to:
  /// **'The operation may still be running. Refresh before retrying.'**
  String get nextMacTimeout;

  /// No description provided for @nextMacSettingsError.
  ///
  /// In en, this message translates to:
  /// **'Could not open Android Settings. Check the instance.'**
  String get nextMacSettingsError;

  /// No description provided for @nextMacGameError.
  ///
  /// In en, this message translates to:
  /// **'Could not launch the game. Check the Android package, activity and installation.'**
  String get nextMacGameError;

  /// No description provided for @nextMacWrongPackage.
  ///
  /// In en, this message translates to:
  /// **'The APK package did not match the game. Nothing was installed.'**
  String get nextMacWrongPackage;

  /// No description provided for @nextMacExistsPackage.
  ///
  /// In en, this message translates to:
  /// **'The game is already installed. Reopen it without replacing it.'**
  String get nextMacExistsPackage;

  /// No description provided for @nextMacApkError.
  ///
  /// In en, this message translates to:
  /// **'Choose a single local APK up to 4 GiB. Symbolic links are not supported.'**
  String get nextMacApkError;

  /// No description provided for @nextMacQuery.
  ///
  /// In en, this message translates to:
  /// **'Could not check the installed package. Check the instance before retrying.'**
  String get nextMacQuery;

  /// No description provided for @nextMacNeedsInstall.
  ///
  /// In en, this message translates to:
  /// **'No installation was found. Add the game again and select its official Android APK.'**
  String get nextMacNeedsInstall;

  /// No description provided for @nextMacUnsupported.
  ///
  /// In en, this message translates to:
  /// **'This instance or Manager does not support the action.'**
  String get nextMacUnsupported;

  /// No description provided for @nextMacExportError.
  ///
  /// In en, this message translates to:
  /// **'Export failed. Check the running instance and choose a writable folder without spaces or special characters.'**
  String get nextMacExportError;

  /// No description provided for @nextMacExists.
  ///
  /// In en, this message translates to:
  /// **'A connection with this name exists. Choose a different folder.'**
  String get nextMacExists;

  /// No description provided for @nextMacPreferences.
  ///
  /// In en, this message translates to:
  /// **'Could not read or save local preferences or shortcuts. Check Application Support permissions.'**
  String get nextMacPreferences;

  /// No description provided for @nextMacFailed.
  ///
  /// In en, this message translates to:
  /// **'The operation did not finish. Refresh and check the instance.'**
  String get nextMacFailed;

  /// No description provided for @nextMacHeadless.
  ///
  /// In en, this message translates to:
  /// **'Start headless'**
  String get nextMacHeadless;

  /// No description provided for @nextMacOpenWindow.
  ///
  /// In en, this message translates to:
  /// **'Open window'**
  String get nextMacOpenWindow;

  /// No description provided for @nextMacShow.
  ///
  /// In en, this message translates to:
  /// **'Show window'**
  String get nextMacShow;

  /// No description provided for @nextMacHide.
  ///
  /// In en, this message translates to:
  /// **'Hide window'**
  String get nextMacHide;

  /// No description provided for @nextMacDetach.
  ///
  /// In en, this message translates to:
  /// **'Detach window'**
  String get nextMacDetach;

  /// No description provided for @nextMacAndroid.
  ///
  /// In en, this message translates to:
  /// **'Android Settings'**
  String get nextMacAndroid;

  /// No description provided for @nextMacNewWindow.
  ///
  /// In en, this message translates to:
  /// **'Start with window'**
  String get nextMacNewWindow;

  /// No description provided for @nextMacInstallWarning.
  ///
  /// In en, this message translates to:
  /// **'A regular install may replace an existing app. Verify the file source and instance. For PlayCover, use Add game.'**
  String get nextMacInstallWarning;

  /// No description provided for @nextMacGames.
  ///
  /// In en, this message translates to:
  /// **'Games'**
  String get nextMacGames;

  /// No description provided for @nextMacAddGame.
  ///
  /// In en, this message translates to:
  /// **'Add game'**
  String get nextMacAddGame;

  /// No description provided for @nextMacStartingGame.
  ///
  /// In en, this message translates to:
  /// **'Checking and launching the game…'**
  String get nextMacStartingGame;

  /// No description provided for @nextMacLegacy.
  ///
  /// In en, this message translates to:
  /// **'An instance was removed or recreated. Its shortcuts will not follow a reused slot.'**
  String get nextMacLegacy;

  /// No description provided for @nextMacRemoveGame.
  ///
  /// In en, this message translates to:
  /// **'Remove shortcut'**
  String get nextMacRemoveGame;

  /// No description provided for @nextMacInstalled.
  ///
  /// In en, this message translates to:
  /// **'Installed Android game'**
  String get nextMacInstalled;

  /// No description provided for @nextMacPackage.
  ///
  /// In en, this message translates to:
  /// **'Package or package/activity'**
  String get nextMacPackage;

  /// No description provided for @nextMacGameName.
  ///
  /// In en, this message translates to:
  /// **'Game name'**
  String get nextMacGameName;

  /// No description provided for @nextMacNoPlayCover.
  ///
  /// In en, this message translates to:
  /// **'No supported PlayCover games found. You can still add an installed Android game.'**
  String get nextMacNoPlayCover;

  /// No description provided for @nextMacArknights.
  ///
  /// In en, this message translates to:
  /// **'Arknights'**
  String get nextMacArknights;

  /// No description provided for @nextMacEndfield.
  ///
  /// In en, this message translates to:
  /// **'Arknights: Endfield'**
  String get nextMacEndfield;

  /// No description provided for @nextMacReverse.
  ///
  /// In en, this message translates to:
  /// **'Reverse: 1999'**
  String get nextMacReverse;

  /// No description provided for @nextMacKeepSession.
  ///
  /// In en, this message translates to:
  /// **'Keep the current PlayCover session'**
  String get nextMacKeepSession;

  /// No description provided for @nextMacSessionHint.
  ///
  /// In en, this message translates to:
  /// **'No official sign-in transfer has been verified. Your session and local saves stay in PlayCover. ModAVD does not read or copy them.'**
  String get nextMacSessionHint;

  /// No description provided for @nextMacConsent.
  ///
  /// In en, this message translates to:
  /// **'Use a separate Android client and sign in again'**
  String get nextMacConsent;

  /// No description provided for @nextMacCheckGame.
  ///
  /// In en, this message translates to:
  /// **'Installed games open directly. For a missing game, only a first install of the selected APK with the expected package is allowed. Get it from the publisher. Package names do not prove authenticity.'**
  String get nextMacCheckGame;

  /// No description provided for @nextMacOfficial.
  ///
  /// In en, this message translates to:
  /// **'Publisher website'**
  String get nextMacOfficial;

  /// No description provided for @nextMacApk.
  ///
  /// In en, this message translates to:
  /// **'Choose local APK'**
  String get nextMacApk;

  /// No description provided for @nextMacClearApk.
  ///
  /// In en, this message translates to:
  /// **'Clear selection'**
  String get nextMacClearApk;

  /// No description provided for @nextMacPlay.
  ///
  /// In en, this message translates to:
  /// **'Add and launch'**
  String get nextMacPlay;

  /// No description provided for @nextMacMaa.
  ///
  /// In en, this message translates to:
  /// **'Maa connection'**
  String get nextMacMaa;

  /// No description provided for @nextMacExport.
  ///
  /// In en, this message translates to:
  /// **'Export connection'**
  String get nextMacExport;

  /// No description provided for @nextMacMaaTip.
  ///
  /// In en, this message translates to:
  /// **'Export a local connection for maa-cli, MaaEnd and M9A. Give ADB access only to trusted tools.'**
  String get nextMacMaaTip;

  /// No description provided for @nextMacCopyAdb.
  ///
  /// In en, this message translates to:
  /// **'Copy ADB path'**
  String get nextMacCopyAdb;

  /// No description provided for @nextMacCopySerial.
  ///
  /// In en, this message translates to:
  /// **'Copy serial'**
  String get nextMacCopySerial;

  /// No description provided for @nextMacMaaHelp.
  ///
  /// In en, this message translates to:
  /// **'Place the matching JSON file in the maa-cli profiles folder. In MaaEnd and M9A create an ADB controller with both values below. MaaFramework.json is for reference only.'**
  String get nextMacMaaHelp;

  /// No description provided for @nextMacInstance.
  ///
  /// In en, this message translates to:
  /// **'Target instance is {name}'**
  String nextMacInstance(String name);

  /// No description provided for @clUnitSets.
  ///
  /// In en, this message translates to:
  /// **'{n}'**
  String clUnitSets(int n);

  /// No description provided for @clUnitSetsCount.
  ///
  /// In en, this message translates to:
  /// **'{n} {n, plural, one{instance} other{instances}}'**
  String clUnitSetsCount(int n);

  /// No description provided for @clUnitApps.
  ///
  /// In en, this message translates to:
  /// **'{n} {n, plural, one{app} other{apps}}'**
  String clUnitApps(int n);

  /// No description provided for @clUnitCore.
  ///
  /// In en, this message translates to:
  /// **'{n} {n, plural, one{core} other{cores}}'**
  String clUnitCore(int n);

  /// No description provided for @clUnitFps.
  ///
  /// In en, this message translates to:
  /// **'{n} FPS'**
  String clUnitFps(int n);

  /// No description provided for @clUnitDef.
  ///
  /// In en, this message translates to:
  /// **'Default'**
  String get clUnitDef;

  /// No description provided for @clUnitMemLow.
  ///
  /// In en, this message translates to:
  /// **'Below 4 GB (may affect games)'**
  String get clUnitMemLow;

  /// No description provided for @clUnitMemStd.
  ///
  /// In en, this message translates to:
  /// **'4 GB and above'**
  String get clUnitMemStd;

  /// No description provided for @clUnitStd.
  ///
  /// In en, this message translates to:
  /// **'Standard'**
  String get clUnitStd;

  /// No description provided for @clUnitHigh.
  ///
  /// In en, this message translates to:
  /// **'High frame rate'**
  String get clUnitHigh;

  /// No description provided for @clTimeSec.
  ///
  /// In en, this message translates to:
  /// **'About {n}s left'**
  String clTimeSec(int n);

  /// No description provided for @clTimeMin.
  ///
  /// In en, this message translates to:
  /// **'About {n}m left'**
  String clTimeMin(int n);

  /// No description provided for @clTimeNeedSec.
  ///
  /// In en, this message translates to:
  /// **'About {n}s'**
  String clTimeNeedSec(int n);

  /// No description provided for @clTimeNeedMin.
  ///
  /// In en, this message translates to:
  /// **'About {n}m'**
  String clTimeNeedMin(int n);

  /// No description provided for @clDurSec.
  ///
  /// In en, this message translates to:
  /// **'{sec} s'**
  String clDurSec(int sec);

  /// No description provided for @clDurMinSec.
  ///
  /// In en, this message translates to:
  /// **'{m}m {s}s'**
  String clDurMinSec(int m, int s);

  /// No description provided for @clDurMin.
  ///
  /// In en, this message translates to:
  /// **'{m} min'**
  String clDurMin(int m);

  /// No description provided for @clDurHourMin.
  ///
  /// In en, this message translates to:
  /// **'{h}h {m}m'**
  String clDurHourMin(int h, int m);

  /// No description provided for @clActBoot.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get clActBoot;

  /// No description provided for @clActStop.
  ///
  /// In en, this message translates to:
  /// **'Shut down'**
  String get clActStop;

  /// No description provided for @clActReboot.
  ///
  /// In en, this message translates to:
  /// **'Start again'**
  String get clActReboot;

  /// No description provided for @clActBare.
  ///
  /// In en, this message translates to:
  /// **'Start headless'**
  String get clActBare;

  /// No description provided for @clActCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get clActCancel;

  /// No description provided for @clActCancelBoot.
  ///
  /// In en, this message translates to:
  /// **'Cancel start'**
  String get clActCancelBoot;

  /// No description provided for @clActCancelNew.
  ///
  /// In en, this message translates to:
  /// **'Cancel create'**
  String get clActCancelNew;

  /// No description provided for @clActView.
  ///
  /// In en, this message translates to:
  /// **'View screen'**
  String get clActView;

  /// No description provided for @clActResume.
  ///
  /// In en, this message translates to:
  /// **'Continue create'**
  String get clActResume;

  /// No description provided for @clActMend.
  ///
  /// In en, this message translates to:
  /// **'Restore and start'**
  String get clActMend;

  /// No description provided for @clActUnbridge.
  ///
  /// In en, this message translates to:
  /// **'Disable and start'**
  String get clActUnbridge;

  /// No description provided for @clActDel.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get clActDel;

  /// No description provided for @clActFolder.
  ///
  /// In en, this message translates to:
  /// **'Open folder'**
  String get clActFolder;

  /// No description provided for @clActLog.
  ///
  /// In en, this message translates to:
  /// **'Export logs'**
  String get clActLog;

  /// No description provided for @clActGetComp.
  ///
  /// In en, this message translates to:
  /// **'Download components'**
  String get clActGetComp;

  /// No description provided for @clActHow.
  ///
  /// In en, this message translates to:
  /// **'View help'**
  String get clActHow;

  /// No description provided for @clActWhy.
  ///
  /// In en, this message translates to:
  /// **'View reason'**
  String get clActWhy;

  /// No description provided for @clActRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get clActRetry;

  /// No description provided for @clActRelink.
  ///
  /// In en, this message translates to:
  /// **'Reconnect'**
  String get clActRelink;

  /// No description provided for @clActMore.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get clActMore;

  /// No description provided for @clActForce.
  ///
  /// In en, this message translates to:
  /// **'Force stop'**
  String get clActForce;

  /// No description provided for @clActDetail.
  ///
  /// In en, this message translates to:
  /// **'View details'**
  String get clActDetail;

  /// No description provided for @clActGot.
  ///
  /// In en, this message translates to:
  /// **'Dismiss'**
  String get clActGot;

  /// No description provided for @clActUndo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get clActUndo;

  /// No description provided for @clActDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get clActDone;

  /// No description provided for @clActSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get clActSave;

  /// No description provided for @clActDiscard.
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get clActDiscard;

  /// No description provided for @clActBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get clActBack;

  /// No description provided for @clActFold.
  ///
  /// In en, this message translates to:
  /// **'Collapse'**
  String get clActFold;

  /// No description provided for @clActWin.
  ///
  /// In en, this message translates to:
  /// **'Open window'**
  String get clActWin;

  /// No description provided for @clActWinOff.
  ///
  /// In en, this message translates to:
  /// **'Run in background'**
  String get clActWinOff;

  /// No description provided for @clActAdd.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get clActAdd;

  /// No description provided for @clActOpen.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get clActOpen;

  /// No description provided for @clActRename.
  ///
  /// In en, this message translates to:
  /// **'Rename'**
  String get clActRename;

  /// No description provided for @clActClear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get clActClear;

  /// No description provided for @clActCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get clActCopy;

  /// No description provided for @clActStopBoot.
  ///
  /// In en, this message translates to:
  /// **'Stop starting'**
  String get clActStopBoot;

  /// No description provided for @clValOn.
  ///
  /// In en, this message translates to:
  /// **'On'**
  String get clValOn;

  /// No description provided for @clValOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get clValOff;

  /// No description provided for @clValEnabled.
  ///
  /// In en, this message translates to:
  /// **'Enabled'**
  String get clValEnabled;

  /// No description provided for @clValDisabled.
  ///
  /// In en, this message translates to:
  /// **'Disabled'**
  String get clValDisabled;

  /// No description provided for @clValYes.
  ///
  /// In en, this message translates to:
  /// **'Installed'**
  String get clValYes;

  /// No description provided for @clValPart.
  ///
  /// In en, this message translates to:
  /// **'Incomplete'**
  String get clValPart;

  /// No description provided for @clValNo.
  ///
  /// In en, this message translates to:
  /// **'Not installed'**
  String get clValNo;

  /// No description provided for @clValBroken.
  ///
  /// In en, this message translates to:
  /// **'Unreachable'**
  String get clValBroken;

  /// No description provided for @clValFailed.
  ///
  /// In en, this message translates to:
  /// **'Update failed'**
  String get clValFailed;

  /// No description provided for @clValUnused.
  ///
  /// In en, this message translates to:
  /// **'Disabled'**
  String get clValUnused;

  /// No description provided for @clValNoKey.
  ///
  /// In en, this message translates to:
  /// **'Not set'**
  String get clValNoKey;

  /// No description provided for @clStOn.
  ///
  /// In en, this message translates to:
  /// **'Running'**
  String get clStOn;

  /// No description provided for @clStOff.
  ///
  /// In en, this message translates to:
  /// **'Stopped'**
  String get clStOff;

  /// No description provided for @clStBoot.
  ///
  /// In en, this message translates to:
  /// **'Starting'**
  String get clStBoot;

  /// No description provided for @clStStop.
  ///
  /// In en, this message translates to:
  /// **'Shutting down'**
  String get clStStop;

  /// No description provided for @clStGrace.
  ///
  /// In en, this message translates to:
  /// **'Shutting down in 3s'**
  String get clStGrace;

  /// No description provided for @clStCreate.
  ///
  /// In en, this message translates to:
  /// **'Creating'**
  String get clStCreate;

  /// No description provided for @clStCreateN.
  ///
  /// In en, this message translates to:
  /// **'Create incomplete'**
  String get clStCreateN;

  /// No description provided for @clStFail.
  ///
  /// In en, this message translates to:
  /// **'Start failed'**
  String get clStFail;

  /// No description provided for @clStBootPart.
  ///
  /// In en, this message translates to:
  /// **'Start incomplete'**
  String get clStBootPart;

  /// No description provided for @clStOld.
  ///
  /// In en, this message translates to:
  /// **'Outdated version'**
  String get clStOld;

  /// No description provided for @clStBridge.
  ///
  /// In en, this message translates to:
  /// **'Bridge update failed'**
  String get clStBridge;

  /// No description provided for @clStBusy.
  ///
  /// In en, this message translates to:
  /// **'Processing'**
  String get clStBusy;

  /// No description provided for @clStLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading screen'**
  String get clStLoading;

  /// No description provided for @clStLoadBad.
  ///
  /// In en, this message translates to:
  /// **'Screen failed to load'**
  String get clStLoadBad;

  /// No description provided for @clPageComp.
  ///
  /// In en, this message translates to:
  /// **'Components'**
  String get clPageComp;

  /// No description provided for @clPageLic.
  ///
  /// In en, this message translates to:
  /// **'License'**
  String get clPageLic;

  /// No description provided for @clPageFeed.
  ///
  /// In en, this message translates to:
  /// **'Feedback'**
  String get clPageFeed;

  /// No description provided for @clPageSet.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get clPageSet;

  /// No description provided for @clPageCreate.
  ///
  /// In en, this message translates to:
  /// **'New instance'**
  String get clPageCreate;

  /// No description provided for @clPageBatch.
  ///
  /// In en, this message translates to:
  /// **'Batch settings'**
  String get clPageBatch;

  /// No description provided for @clPageApps.
  ///
  /// In en, this message translates to:
  /// **'Apps'**
  String get clPageApps;

  /// No description provided for @clPageImport.
  ///
  /// In en, this message translates to:
  /// **'Import games'**
  String get clPageImport;

  /// No description provided for @clPageKeymap.
  ///
  /// In en, this message translates to:
  /// **'Key mapping'**
  String get clPageKeymap;

  /// No description provided for @clPageProxy.
  ///
  /// In en, this message translates to:
  /// **'App proxy'**
  String get clPageProxy;

  /// No description provided for @clPageDisk.
  ///
  /// In en, this message translates to:
  /// **'Storage'**
  String get clPageDisk;

  /// No description provided for @clPageBoss.
  ///
  /// In en, this message translates to:
  /// **'Boss key'**
  String get clPageBoss;

  /// No description provided for @clPageModel.
  ///
  /// In en, this message translates to:
  /// **'Device model'**
  String get clPageModel;

  /// No description provided for @clPageClone.
  ///
  /// In en, this message translates to:
  /// **'Clone instance'**
  String get clPageClone;

  /// No description provided for @clPageRoot.
  ///
  /// In en, this message translates to:
  /// **'App root access'**
  String get clPageRoot;

  /// No description provided for @clPageKsu.
  ///
  /// In en, this message translates to:
  /// **'KernelSU'**
  String get clPageKsu;

  /// No description provided for @clPagePlay.
  ///
  /// In en, this message translates to:
  /// **'Play Store'**
  String get clPagePlay;

  /// No description provided for @clPageGles.
  ///
  /// In en, this message translates to:
  /// **'OpenGL ES version'**
  String get clPageGles;

  /// No description provided for @clPageBridge.
  ///
  /// In en, this message translates to:
  /// **'Execution bridge'**
  String get clPageBridge;

  /// No description provided for @clPageTranslator.
  ///
  /// In en, this message translates to:
  /// **'ARM64 translator'**
  String get clPageTranslator;

  /// No description provided for @clPageInstaller.
  ///
  /// In en, this message translates to:
  /// **'App installer'**
  String get clPageInstaller;

  /// No description provided for @clPageInfo.
  ///
  /// In en, this message translates to:
  /// **'Instance info'**
  String get clPageInfo;

  /// No description provided for @clPageVendor.
  ///
  /// In en, this message translates to:
  /// **'Import from emulator'**
  String get clPageVendor;

  /// No description provided for @componentManager.
  ///
  /// In en, this message translates to:
  /// **'Manage components'**
  String get componentManager;

  /// No description provided for @moreManagerSettings.
  ///
  /// In en, this message translates to:
  /// **'More settings'**
  String get moreManagerSettings;

  /// No description provided for @recordingsDescription.
  ///
  /// In en, this message translates to:
  /// **'Review, edit and export recorded actions.'**
  String get recordingsDescription;

  /// No description provided for @profileFiles.
  ///
  /// In en, this message translates to:
  /// **'Profile files and supported actions'**
  String get profileFiles;

  /// No description provided for @keymapAutomation.
  ///
  /// In en, this message translates to:
  /// **'Automation'**
  String get keymapAutomation;

  /// No description provided for @keymapProfiles.
  ///
  /// In en, this message translates to:
  /// **'Key mapping profiles'**
  String get keymapProfiles;

  /// No description provided for @profileConversion.
  ///
  /// In en, this message translates to:
  /// **'Preview and convert profiles'**
  String get profileConversion;

  /// No description provided for @keymapManageProfiles.
  ///
  /// In en, this message translates to:
  /// **'Manage profiles'**
  String get keymapManageProfiles;

  /// No description provided for @clPageMacro.
  ///
  /// In en, this message translates to:
  /// **'Macros'**
  String get clPageMacro;

  /// No description provided for @clTopUpdate.
  ///
  /// In en, this message translates to:
  /// **'Update ready'**
  String get clTopUpdate;

  /// No description provided for @clTopNewer.
  ///
  /// In en, this message translates to:
  /// **'ModAVD {version} available'**
  String clTopNewer(String version);

  /// No description provided for @clTopLook.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get clTopLook;

  /// No description provided for @clTopSys.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get clTopSys;

  /// No description provided for @clTopLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get clTopLight;

  /// No description provided for @clTopDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get clTopDark;

  /// No description provided for @clTopWindow.
  ///
  /// In en, this message translates to:
  /// **'Window controls'**
  String get clTopWindow;

  /// No description provided for @clTopMin.
  ///
  /// In en, this message translates to:
  /// **'Minimize'**
  String get clTopMin;

  /// No description provided for @clTopMax.
  ///
  /// In en, this message translates to:
  /// **'Maximize'**
  String get clTopMax;

  /// No description provided for @clTopRestore.
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get clTopRestore;

  /// No description provided for @clTopClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get clTopClose;

  /// No description provided for @clTopHome.
  ///
  /// In en, this message translates to:
  /// **'Open project homepage in browser'**
  String get clTopHome;

  /// No description provided for @clTopInst.
  ///
  /// In en, this message translates to:
  /// **'Instances'**
  String get clTopInst;

  /// No description provided for @clTopLayout.
  ///
  /// In en, this message translates to:
  /// **'Layout'**
  String get clTopLayout;

  /// No description provided for @clTopArrange.
  ///
  /// In en, this message translates to:
  /// **'Arrange windows'**
  String get clTopArrange;

  /// No description provided for @clTopPick.
  ///
  /// In en, this message translates to:
  /// **'Select'**
  String get clTopPick;

  /// No description provided for @clTopFull.
  ///
  /// In en, this message translates to:
  /// **'Instance limit reached (9)'**
  String get clTopFull;

  /// No description provided for @clTopFullWhy.
  ///
  /// In en, this message translates to:
  /// **'Instance limit reached (9). Delete an unneeded instance first.'**
  String get clTopFullWhy;

  /// No description provided for @clLayoutAuto.
  ///
  /// In en, this message translates to:
  /// **'Auto layout'**
  String get clLayoutAuto;

  /// No description provided for @clLayoutAutoNote.
  ///
  /// In en, this message translates to:
  /// **'Automatically adjust card sizes'**
  String get clLayoutAutoNote;

  /// No description provided for @clLayoutFree.
  ///
  /// In en, this message translates to:
  /// **'Custom layout'**
  String get clLayoutFree;

  /// No description provided for @clLayoutFreeNote.
  ///
  /// In en, this message translates to:
  /// **'Drag cards to reorder and resize'**
  String get clLayoutFreeNote;

  /// No description provided for @clLayoutList.
  ///
  /// In en, this message translates to:
  /// **'List'**
  String get clLayoutList;

  /// No description provided for @clLayoutListNote.
  ///
  /// In en, this message translates to:
  /// **'One instance per row'**
  String get clLayoutListNote;

  /// No description provided for @clLayoutAll.
  ///
  /// In en, this message translates to:
  /// **'Set all card sizes'**
  String get clLayoutAll;

  /// No description provided for @clLayoutGrip.
  ///
  /// In en, this message translates to:
  /// **'Drag to resize'**
  String get clLayoutGrip;

  /// No description provided for @clLayoutSized.
  ///
  /// In en, this message translates to:
  /// **'“{name}” card size changed to “{size}”'**
  String clLayoutSized(String name, String size);

  /// No description provided for @clLayoutMoved.
  ///
  /// In en, this message translates to:
  /// **'“{name}” moved to position {n}'**
  String clLayoutMoved(String name, int n);

  /// No description provided for @clLayoutAllSized.
  ///
  /// In en, this message translates to:
  /// **'All card sizes changed to “{size}”'**
  String clLayoutAllSized(String size);

  /// No description provided for @clLayoutWindows.
  ///
  /// In en, this message translates to:
  /// **'Arranged {n} {n, plural, one{window} other{windows}}'**
  String clLayoutWindows(int n);

  /// No description provided for @clLayoutWindows2.
  ///
  /// In en, this message translates to:
  /// **'Open at least 2 windows on the same monitor to arrange them'**
  String get clLayoutWindows2;

  /// No description provided for @clSizeTitle.
  ///
  /// In en, this message translates to:
  /// **'Card size'**
  String get clSizeTitle;

  /// No description provided for @clSizeS.
  ///
  /// In en, this message translates to:
  /// **'Small'**
  String get clSizeS;

  /// No description provided for @clSizeM.
  ///
  /// In en, this message translates to:
  /// **'Medium'**
  String get clSizeM;

  /// No description provided for @clSizeL.
  ///
  /// In en, this message translates to:
  /// **'Large'**
  String get clSizeL;

  /// No description provided for @clSizeX.
  ///
  /// In en, this message translates to:
  /// **'Extra large'**
  String get clSizeX;

  /// No description provided for @clMultiPicked.
  ///
  /// In en, this message translates to:
  /// **'{n} selected'**
  String clMultiPicked(int n);

  /// No description provided for @clMultiAll.
  ///
  /// In en, this message translates to:
  /// **'Select all'**
  String get clMultiAll;

  /// No description provided for @clMultiNone.
  ///
  /// In en, this message translates to:
  /// **'Deselect all'**
  String get clMultiNone;

  /// No description provided for @clMultiDelOn.
  ///
  /// In en, this message translates to:
  /// **'Shut down before deleting'**
  String get clMultiDelOn;

  /// No description provided for @clMultiDelBusy.
  ///
  /// In en, this message translates to:
  /// **'Wait for current operation to finish'**
  String get clMultiDelBusy;

  /// No description provided for @clMultiUnsaved.
  ///
  /// In en, this message translates to:
  /// **'Unsaved changes'**
  String get clMultiUnsaved;

  /// No description provided for @clMultiAskOne.
  ///
  /// In en, this message translates to:
  /// **'Delete “{name}”?'**
  String clMultiAskOne(String name);

  /// No description provided for @clMultiAskTwo.
  ///
  /// In en, this message translates to:
  /// **'Delete “{a}” and “{b}”?'**
  String clMultiAskTwo(String a, String b);

  /// No description provided for @clMultiAskMany.
  ///
  /// In en, this message translates to:
  /// **'Delete “{name}” and {n} instances?'**
  String clMultiAskMany(String name, int n);

  /// No description provided for @clMultiAsk.
  ///
  /// In en, this message translates to:
  /// **'All data in the instance will be deleted and cannot be recovered'**
  String get clMultiAsk;

  /// No description provided for @clMultiAskLive.
  ///
  /// In en, this message translates to:
  /// **'All data will be deleted and cannot be recovered. {n} running will be skipped.'**
  String clMultiAskLive(int n);

  /// No description provided for @clMultiAskBusy.
  ///
  /// In en, this message translates to:
  /// **'All data will be deleted and cannot be recovered. {n} busy will be skipped.'**
  String clMultiAskBusy(int n);

  /// No description provided for @clMultiAskBoth.
  ///
  /// In en, this message translates to:
  /// **'All data will be deleted and cannot be recovered. {n} unavailable will be skipped.'**
  String clMultiAskBoth(int n);

  /// No description provided for @clMultiDeleting.
  ///
  /// In en, this message translates to:
  /// **'Deleting'**
  String get clMultiDeleting;

  /// No description provided for @clMultiDeleted.
  ///
  /// In en, this message translates to:
  /// **'Deleted {n} {n, plural, one{instance} other{instances}}'**
  String clMultiDeleted(int n);

  /// No description provided for @clMultiFailedOne.
  ///
  /// In en, this message translates to:
  /// **'Could not delete “{name}”'**
  String clMultiFailedOne(String name);

  /// No description provided for @clMultiFailedMany.
  ///
  /// In en, this message translates to:
  /// **'Could not delete {n} instances'**
  String clMultiFailedMany(int n);

  /// No description provided for @clMultiAllOn.
  ///
  /// In en, this message translates to:
  /// **'All selected instances are already running'**
  String get clMultiAllOn;

  /// No description provided for @clMultiAllOff.
  ///
  /// In en, this message translates to:
  /// **'All selected instances are already stopped'**
  String get clMultiAllOff;

  /// No description provided for @clMultiCantOn.
  ///
  /// In en, this message translates to:
  /// **'Selected instances cannot start right now; check each status'**
  String get clMultiCantOn;

  /// No description provided for @clMultiCantOff.
  ///
  /// In en, this message translates to:
  /// **'Selected instances cannot shut down right now; check each status'**
  String get clMultiCantOff;

  /// No description provided for @clMultiOnSame.
  ///
  /// In en, this message translates to:
  /// **'{n} starting; {rest} already running'**
  String clMultiOnSame(int n, int rest);

  /// No description provided for @clMultiOnSkip.
  ///
  /// In en, this message translates to:
  /// **'{n} starting; {rest} skipped'**
  String clMultiOnSkip(int n, int rest);

  /// No description provided for @clMultiOffSame.
  ///
  /// In en, this message translates to:
  /// **'{n} shutting down; {rest} already stopped'**
  String clMultiOffSame(int n, int rest);

  /// No description provided for @clMultiOffSkip.
  ///
  /// In en, this message translates to:
  /// **'{n} shutting down; {rest} skipped'**
  String clMultiOffSkip(int n, int rest);

  /// No description provided for @clGateAny.
  ///
  /// In en, this message translates to:
  /// **'Cannot start right now; check Components for details'**
  String get clGateAny;

  /// No description provided for @clGateGet.
  ///
  /// In en, this message translates to:
  /// **'Required components missing; download first'**
  String get clGateGet;

  /// No description provided for @clGateImage.
  ///
  /// In en, this message translates to:
  /// **'Android 14 system image missing and no longer available for download'**
  String get clGateImage;

  /// No description provided for @clGateEngine.
  ///
  /// In en, this message translates to:
  /// **'Emulator files incomplete; reinstall or update ModAVD'**
  String get clGateEngine;

  /// No description provided for @clGateEngineT.
  ///
  /// In en, this message translates to:
  /// **'Emulator files incomplete'**
  String get clGateEngineT;

  /// No description provided for @clGateEngineX.
  ///
  /// In en, this message translates to:
  /// **'Reinstall or update ModAVD; downloading components alone will not fix this'**
  String get clGateEngineX;

  /// No description provided for @clSetName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get clSetName;

  /// No description provided for @clSetPerf.
  ///
  /// In en, this message translates to:
  /// **'Performance'**
  String get clSetPerf;

  /// No description provided for @clSetMem.
  ///
  /// In en, this message translates to:
  /// **'Memory'**
  String get clSetMem;

  /// No description provided for @clSetCpu.
  ///
  /// In en, this message translates to:
  /// **'Processor'**
  String get clSetCpu;

  /// No description provided for @clSetFps.
  ///
  /// In en, this message translates to:
  /// **'Frame rate'**
  String get clSetFps;

  /// No description provided for @clSetFpsBad.
  ///
  /// In en, this message translates to:
  /// **'Saved frame rate is invalid; choose another'**
  String get clSetFpsBad;

  /// No description provided for @clSetGpu.
  ///
  /// In en, this message translates to:
  /// **'GPU'**
  String get clSetGpu;

  /// No description provided for @clSetGpuLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading GPU list'**
  String get clSetGpuLoading;

  /// No description provided for @clSetGpuLoadingItem.
  ///
  /// In en, this message translates to:
  /// **'Saved GPU (checking)'**
  String get clSetGpuLoadingItem;

  /// No description provided for @clSetGpuMissingItem.
  ///
  /// In en, this message translates to:
  /// **'Saved GPU (unavailable)'**
  String get clSetGpuMissingItem;

  /// No description provided for @clSetGpuMissing.
  ///
  /// In en, this message translates to:
  /// **'Saved GPU is unavailable; next start will use Auto. Switch to Auto or choose another.'**
  String get clSetGpuMissing;

  /// No description provided for @clSetGpuNone.
  ///
  /// In en, this message translates to:
  /// **'No physical GPU found; next start will use Auto'**
  String get clSetGpuNone;

  /// No description provided for @clSetGpuReadFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to read GPU list; next start will use Auto'**
  String get clSetGpuReadFailed;

  /// No description provided for @clSetGpuReadFailedDetail.
  ///
  /// In en, this message translates to:
  /// **'{error}. Next start will use Auto.'**
  String clSetGpuReadFailedDetail(String error);

  /// No description provided for @clSetDisp.
  ///
  /// In en, this message translates to:
  /// **'Display'**
  String get clSetDisp;

  /// No description provided for @clSetRes.
  ///
  /// In en, this message translates to:
  /// **'Resolution'**
  String get clSetRes;

  /// No description provided for @clSetCustom.
  ///
  /// In en, this message translates to:
  /// **'Custom'**
  String get clSetCustom;

  /// No description provided for @clSetWidth.
  ///
  /// In en, this message translates to:
  /// **'Width'**
  String get clSetWidth;

  /// No description provided for @clSetHeight.
  ///
  /// In en, this message translates to:
  /// **'Height'**
  String get clSetHeight;

  /// No description provided for @clSetDimensions.
  ///
  /// In en, this message translates to:
  /// **'Width × Height'**
  String get clSetDimensions;

  /// No description provided for @clSetBadDimensions.
  ///
  /// In en, this message translates to:
  /// **'Width and height must be even integers from 160 to 4096, width >= height'**
  String get clSetBadDimensions;

  /// No description provided for @clSetResTip.
  ///
  /// In en, this message translates to:
  /// **'If using automation tools, set the same resolution in those tools'**
  String get clSetResTip;

  /// No description provided for @clSetDpi.
  ///
  /// In en, this message translates to:
  /// **'Display size (DPI)'**
  String get clSetDpi;

  /// No description provided for @clSetDir.
  ///
  /// In en, this message translates to:
  /// **'Orientation'**
  String get clSetDir;

  /// No description provided for @clSetLand.
  ///
  /// In en, this message translates to:
  /// **'Landscape'**
  String get clSetLand;

  /// No description provided for @clSetPort.
  ///
  /// In en, this message translates to:
  /// **'Portrait'**
  String get clSetPort;

  /// No description provided for @clSetSnd.
  ///
  /// In en, this message translates to:
  /// **'Sound'**
  String get clSetSnd;

  /// No description provided for @clSetSndOn.
  ///
  /// In en, this message translates to:
  /// **'Always on'**
  String get clSetSndOn;

  /// No description provided for @clSetSndWin.
  ///
  /// In en, this message translates to:
  /// **'When window is open'**
  String get clSetSndWin;

  /// No description provided for @clSetSndOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get clSetSndOff;

  /// No description provided for @clSetSndTip.
  ///
  /// In en, this message translates to:
  /// **'No audio when running headless'**
  String get clSetSndTip;

  /// No description provided for @clSetRun.
  ///
  /// In en, this message translates to:
  /// **'Runtime'**
  String get clSetRun;

  /// No description provided for @clSetKeep.
  ///
  /// In en, this message translates to:
  /// **'Keep apps running'**
  String get clSetKeep;

  /// No description provided for @clSetKeepNote.
  ///
  /// In en, this message translates to:
  /// **'Previous apps stay running instead of closing 1 minute after switching away'**
  String get clSetKeepNote;

  /// No description provided for @clSetSmart.
  ///
  /// In en, this message translates to:
  /// **'Smart memory optimization'**
  String get clSetSmart;

  /// No description provided for @clSetSmartNote.
  ///
  /// In en, this message translates to:
  /// **'Reduces memory usage, but games may stutter'**
  String get clSetSmartNote;

  /// No description provided for @clSetShowFps.
  ///
  /// In en, this message translates to:
  /// **'Show frame rate'**
  String get clSetShowFps;

  /// No description provided for @clSetPicture.
  ///
  /// In en, this message translates to:
  /// **'Window picture'**
  String get clSetPicture;

  /// No description provided for @clSetFrames.
  ///
  /// In en, this message translates to:
  /// **'Frame generation (Beta)'**
  String get clSetFrames;

  /// No description provided for @clSetFramesNote.
  ///
  /// In en, this message translates to:
  /// **'Frame generation smooths motion; super resolution upscales display. Affects window only, not Android FPS, screenshots, or scripts.'**
  String get clSetFramesNote;

  /// No description provided for @clSetFramesDlss.
  ///
  /// In en, this message translates to:
  /// **'DLSS uses ~1.4 GB extra memory and only generates frames while the window is active'**
  String get clSetFramesDlss;

  /// No description provided for @clSetFramesMiss.
  ///
  /// In en, this message translates to:
  /// **'Download {name} component first'**
  String clSetFramesMiss(String name);

  /// No description provided for @clSetFramesCant.
  ///
  /// In en, this message translates to:
  /// **'This GPU does not support {name}'**
  String clSetFramesCant(String name);

  /// No description provided for @clSetTimes.
  ///
  /// In en, this message translates to:
  /// **'Frame multiplier'**
  String get clSetTimes;

  /// No description provided for @clSetTimesOf.
  ///
  /// In en, this message translates to:
  /// **'{n}×'**
  String clSetTimesOf(int n);

  /// No description provided for @clSetLarger.
  ///
  /// In en, this message translates to:
  /// **'Super resolution (Beta)'**
  String get clSetLarger;

  /// No description provided for @clSetDiag.
  ///
  /// In en, this message translates to:
  /// **'Diagnostics mode'**
  String get clSetDiag;

  /// No description provided for @clSetDiagNote.
  ///
  /// In en, this message translates to:
  /// **'Records detailed logs that may contain account info'**
  String get clSetDiagNote;

  /// No description provided for @clSetDiagAsk.
  ///
  /// In en, this message translates to:
  /// **'Turning off will clean {n} log files ({size}) and cannot be undone'**
  String clSetDiagAsk(int n, String size);

  /// No description provided for @clSetDiagYes.
  ///
  /// In en, this message translates to:
  /// **'Turn off and clean'**
  String get clSetDiagYes;

  /// No description provided for @clSetDiagDone.
  ///
  /// In en, this message translates to:
  /// **'Diagnostics off; cleaned {size} of logs'**
  String clSetDiagDone(String size);

  /// No description provided for @clSetDiagOff.
  ///
  /// In en, this message translates to:
  /// **'Diagnostics off'**
  String get clSetDiagOff;

  /// No description provided for @clSetDiagBad.
  ///
  /// In en, this message translates to:
  /// **'Could not read logs to clean; try again later'**
  String get clSetDiagBad;

  /// No description provided for @clSetSys.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get clSetSys;

  /// No description provided for @clSetGfx.
  ///
  /// In en, this message translates to:
  /// **'Graphics backend'**
  String get clSetGfx;

  /// No description provided for @clSetGfxNote.
  ///
  /// In en, this message translates to:
  /// **'Choosing OpenGL loads KernelSU and grants adb shell root access'**
  String get clSetGfxNote;

  /// No description provided for @clSetAuto.
  ///
  /// In en, this message translates to:
  /// **'Auto'**
  String get clSetAuto;

  /// No description provided for @clSetForceOff.
  ///
  /// In en, this message translates to:
  /// **'Available after starting'**
  String get clSetForceOff;

  /// No description provided for @clSetForceAsk.
  ///
  /// In en, this message translates to:
  /// **'Force stop ends the instance immediately and may lose recent seconds of data. Use only if unresponsive.'**
  String get clSetForceAsk;

  /// No description provided for @clSetDelAsk.
  ///
  /// In en, this message translates to:
  /// **'“{name}” and all its games, logins, and data will be deleted and cannot be recovered'**
  String clSetDelAsk(String name);

  /// No description provided for @clSetDelBoot.
  ///
  /// In en, this message translates to:
  /// **'This instance is starting; stop starting before deleting'**
  String get clSetDelBoot;

  /// No description provided for @clSaveChanged.
  ///
  /// In en, this message translates to:
  /// **'{n} unsaved {n, plural, one{change} other{changes}}'**
  String clSaveChanged(int n);

  /// No description provided for @clSaveOk.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get clSaveOk;

  /// No description provided for @clSaveNext.
  ///
  /// In en, this message translates to:
  /// **'Saved; applies on next start'**
  String get clSaveNext;

  /// No description provided for @clSaveTagNext.
  ///
  /// In en, this message translates to:
  /// **'Applies on next start'**
  String get clSaveTagNext;

  /// No description provided for @clSaveTagWin.
  ///
  /// In en, this message translates to:
  /// **'Applies on next window open'**
  String get clSaveTagWin;

  /// No description provided for @clInstallerOwn.
  ///
  /// In en, this message translates to:
  /// **'Android built-in'**
  String get clInstallerOwn;

  /// No description provided for @clInstallerOn.
  ///
  /// In en, this message translates to:
  /// **'Will install on next start; first boot restarts once extra'**
  String get clInstallerOn;

  /// No description provided for @clInstallerOff.
  ///
  /// In en, this message translates to:
  /// **'Will uninstall InstallerX and its settings on next start; installed apps stay'**
  String get clInstallerOff;

  /// No description provided for @clInstallerLater.
  ///
  /// In en, this message translates to:
  /// **'Will install on next start'**
  String get clInstallerLater;

  /// No description provided for @clInstallerBack.
  ///
  /// In en, this message translates to:
  /// **'Will uninstall InstallerX on next start'**
  String get clInstallerBack;

  /// No description provided for @clInstallerBoot.
  ///
  /// In en, this message translates to:
  /// **'Failed to start with InstallerX last time; reverted to built-in installer. Select InstallerX again to retry.'**
  String get clInstallerBoot;

  /// No description provided for @clInstallerBad.
  ///
  /// In en, this message translates to:
  /// **'InstallerX install failed; using built-in installer. Select InstallerX again to retry.'**
  String get clInstallerBad;

  /// No description provided for @clInstallerWhyKsuOff.
  ///
  /// In en, this message translates to:
  /// **'Requires KernelSU; using built-in installer'**
  String get clInstallerWhyKsuOff;

  /// No description provided for @clInstallerWhyMissing.
  ///
  /// In en, this message translates to:
  /// **'InstallerX component missing; using built-in installer'**
  String get clInstallerWhyMissing;

  /// No description provided for @clInstallerWhyInvalid.
  ///
  /// In en, this message translates to:
  /// **'InstallerX component failed verification; using built-in installer'**
  String get clInstallerWhyInvalid;

  /// No description provided for @clInstallerWhyDisabled.
  ///
  /// In en, this message translates to:
  /// **'InstallerX module disabled in KernelSU; select InstallerX again to re-enable'**
  String get clInstallerWhyDisabled;

  /// No description provided for @clInstallerWhyBootUnfinished.
  ///
  /// In en, this message translates to:
  /// **'Repeated incomplete starts; using built-in installer this boot and retrying InstallerX next start'**
  String get clInstallerWhyBootUnfinished;

  /// No description provided for @clInstallerWhyConflict.
  ///
  /// In en, this message translates to:
  /// **'InstallerX conflicts with another KernelSU module; using built-in installer'**
  String get clInstallerWhyConflict;

  /// No description provided for @clMenuApk.
  ///
  /// In en, this message translates to:
  /// **'Install APK…'**
  String get clMenuApk;

  /// No description provided for @clMenuWait.
  ///
  /// In en, this message translates to:
  /// **'Available after start or shutdown completes'**
  String get clMenuWait;

  /// No description provided for @clMenuTaken.
  ///
  /// In en, this message translates to:
  /// **'Available after current operation finishes'**
  String get clMenuTaken;

  /// No description provided for @clMenuMended.
  ///
  /// In en, this message translates to:
  /// **'Available after restoring execution bridge'**
  String get clMenuMended;

  /// No description provided for @clMenuKsu.
  ///
  /// In en, this message translates to:
  /// **'Requires KernelSU enabled'**
  String get clMenuKsu;

  /// No description provided for @clMenuImportOff.
  ///
  /// In en, this message translates to:
  /// **'Start instance before importing'**
  String get clMenuImportOff;

  /// No description provided for @clPartWait.
  ///
  /// In en, this message translates to:
  /// **'Starting; available once ready'**
  String get clPartWait;

  /// No description provided for @clPartSaving.
  ///
  /// In en, this message translates to:
  /// **'Saving data and shutting down'**
  String get clPartSaving;

  /// No description provided for @clPartCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get clPartCancel;

  /// No description provided for @clPartClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get clPartClose;

  /// No description provided for @clPartRoom.
  ///
  /// In en, this message translates to:
  /// **'Insufficient disk space'**
  String get clPartRoom;

  /// No description provided for @clPartRoomOn.
  ///
  /// In en, this message translates to:
  /// **'Needs {need}, only {left} left on {drive}:. Free space on {drive}: and retry.'**
  String clPartRoomOn(String need, String left, String drive);

  /// No description provided for @clPartRoomAny.
  ///
  /// In en, this message translates to:
  /// **'Needs {need}, only {left} left on disk. Free disk space and retry.'**
  String clPartRoomAny(String need, String left);

  /// No description provided for @clDraftTitle.
  ///
  /// In en, this message translates to:
  /// **'New instance'**
  String get clDraftTitle;

  /// No description provided for @clDraftAll.
  ///
  /// In en, this message translates to:
  /// **'All options'**
  String get clDraftAll;

  /// No description provided for @clDraftName.
  ///
  /// In en, this message translates to:
  /// **'Enter name'**
  String get clDraftName;

  /// No description provided for @clDraftMake.
  ///
  /// In en, this message translates to:
  /// **'Create'**
  String get clDraftMake;

  /// No description provided for @clDraftMakeN.
  ///
  /// In en, this message translates to:
  /// **'Create {n}'**
  String clDraftMakeN(int n);

  /// No description provided for @clDraftAuto.
  ///
  /// In en, this message translates to:
  /// **'Default name: {name}'**
  String clDraftAuto(String name);

  /// No description provided for @clDraftLimit.
  ///
  /// In en, this message translates to:
  /// **'Limit {n} GB'**
  String clDraftLimit(int n);

  /// No description provided for @clDraftEnc.
  ///
  /// In en, this message translates to:
  /// **'Encrypted'**
  String get clDraftEnc;

  /// No description provided for @clStorageName.
  ///
  /// In en, this message translates to:
  /// **'Instance location'**
  String get clStorageName;

  /// No description provided for @clStoragePlaceholder.
  ///
  /// In en, this message translates to:
  /// **'Leave blank for default location'**
  String get clStoragePlaceholder;

  /// No description provided for @clStorageTip.
  ///
  /// In en, this message translates to:
  /// **'Full path to an existing folder on a local NTFS or ReFS drive outside the ModAVD folder. Each instance uses its own subfolder.'**
  String get clStorageTip;

  /// No description provided for @clStorageKeys.
  ///
  /// In en, this message translates to:
  /// **'On Windows, instances stored outside the installation folder cannot use or edit key mappings yet'**
  String get clStorageKeys;

  /// No description provided for @clStorageMoved.
  ///
  /// In en, this message translates to:
  /// **'Installation location changed'**
  String get clStorageMoved;

  /// No description provided for @clStorageOriginal.
  ///
  /// In en, this message translates to:
  /// **'Open ModAVD from the original installation folder'**
  String get clStorageOriginal;

  /// No description provided for @clStorageUnfinished.
  ///
  /// In en, this message translates to:
  /// **'Delete incomplete'**
  String get clStorageUnfinished;

  /// No description provided for @clStorageResume.
  ///
  /// In en, this message translates to:
  /// **'Continue delete'**
  String get clStorageResume;

  /// No description provided for @clStorageRetry.
  ///
  /// In en, this message translates to:
  /// **'Close programs using the instance folder and retry'**
  String get clStorageRetry;

  /// No description provided for @clStorageResumeAsk.
  ///
  /// In en, this message translates to:
  /// **'Will delete “{name}” folder and free its slot; cannot be recovered'**
  String clStorageResumeAsk(String name);

  /// No description provided for @clStorageForget.
  ///
  /// In en, this message translates to:
  /// **'Remove entry'**
  String get clStorageForget;

  /// No description provided for @clStorageAsk.
  ///
  /// In en, this message translates to:
  /// **'Removes “{name}” entry on this PC and frees its slot without touching external files. Cannot auto-restore.'**
  String clStorageAsk(String name);

  /// No description provided for @clStorageForgetting.
  ///
  /// In en, this message translates to:
  /// **'Removing entry'**
  String get clStorageForgetting;

  /// No description provided for @clStorageForgotten.
  ///
  /// In en, this message translates to:
  /// **'Removed “{name}” entry'**
  String clStorageForgotten(String name);

  /// No description provided for @clStorageOff.
  ///
  /// In en, this message translates to:
  /// **'Cannot access instance folder'**
  String get clStorageOff;

  /// No description provided for @clStorageCheck.
  ///
  /// In en, this message translates to:
  /// **'Check the disk and restore the instance folder to its original location'**
  String get clStorageCheck;

  /// No description provided for @clStorageTotal.
  ///
  /// In en, this message translates to:
  /// **'Used space includes external instances; free space is for the installation drive only'**
  String get clStorageTotal;

  /// No description provided for @clCreateCant.
  ///
  /// In en, this message translates to:
  /// **'Cannot create right now'**
  String get clCreateCant;

  /// No description provided for @clCreateImage.
  ///
  /// In en, this message translates to:
  /// **'Download the system image (2.2 GB) before creating'**
  String get clCreateImage;

  /// No description provided for @clCreateVirt.
  ///
  /// In en, this message translates to:
  /// **'Enable virtualization before creating'**
  String get clCreateVirt;

  /// No description provided for @clCreateFull.
  ///
  /// In en, this message translates to:
  /// **'Delete unneeded instances before creating'**
  String get clCreateFull;

  /// No description provided for @clCreateCount.
  ///
  /// In en, this message translates to:
  /// **'Count'**
  String get clCreateCount;

  /// No description provided for @clCreateLess.
  ///
  /// In en, this message translates to:
  /// **'Decrease by 1'**
  String get clCreateLess;

  /// No description provided for @clCreatePlus.
  ///
  /// In en, this message translates to:
  /// **'Increase by 1'**
  String get clCreatePlus;

  /// No description provided for @clCreateSeveral.
  ///
  /// In en, this message translates to:
  /// **'Created sequentially with numbers appended to the name'**
  String get clCreateSeveral;

  /// No description provided for @clCreateMax.
  ///
  /// In en, this message translates to:
  /// **'Limit'**
  String get clCreateMax;

  /// No description provided for @clCreateGrow.
  ///
  /// In en, this message translates to:
  /// **'Can only increase after creation'**
  String get clCreateGrow;

  /// No description provided for @clCreateFixed.
  ///
  /// In en, this message translates to:
  /// **'Cannot be changed after creation'**
  String get clCreateFixed;

  /// No description provided for @clCreateEnc.
  ///
  /// In en, this message translates to:
  /// **'Data encryption'**
  String get clCreateEnc;

  /// No description provided for @clCreateEncNote.
  ///
  /// In en, this message translates to:
  /// **'Encrypt instance data; cannot be changed after creation'**
  String get clCreateEncNote;

  /// No description provided for @clCreateTip.
  ///
  /// In en, this message translates to:
  /// **'Performance and display settings can be changed later. Closing the manager window does not interrupt creation.'**
  String get clCreateTip;

  /// No description provided for @clBatchEmpty.
  ///
  /// In en, this message translates to:
  /// **'Select instances on the left first'**
  String get clBatchEmpty;

  /// No description provided for @clBatchCant.
  ///
  /// In en, this message translates to:
  /// **'Selected instances cannot be edited right now; check each status'**
  String get clBatchCant;

  /// No description provided for @clBatchMixed.
  ///
  /// In en, this message translates to:
  /// **'Multiple values'**
  String get clBatchMixed;

  /// No description provided for @clBatchLost.
  ///
  /// In en, this message translates to:
  /// **'Choose again'**
  String get clBatchLost;

  /// No description provided for @clBatchLostWhy.
  ///
  /// In en, this message translates to:
  /// **'Some selected instances do not support the chosen values; choose again: {names}'**
  String clBatchLostWhy(String names);

  /// No description provided for @clBatchUndo.
  ///
  /// In en, this message translates to:
  /// **'Undo changes to “{name}”'**
  String clBatchUndo(String name);

  /// No description provided for @clBatchNotOld.
  ///
  /// In en, this message translates to:
  /// **'Not available for Android 14 instances'**
  String get clBatchNotOld;

  /// No description provided for @clBatchSum.
  ///
  /// In en, this message translates to:
  /// **'{n} {n, plural, one{instance} other{instances}}: {said}'**
  String clBatchSum(int n, String said);

  /// No description provided for @clBatchMem.
  ///
  /// In en, this message translates to:
  /// **'Memory {n} GB'**
  String clBatchMem(String n);

  /// No description provided for @clBatchCpu.
  ///
  /// In en, this message translates to:
  /// **'Processor {n} cores'**
  String clBatchCpu(int n);

  /// No description provided for @clBatchFps.
  ///
  /// In en, this message translates to:
  /// **'Frame rate {n} FPS'**
  String clBatchFps(int n);

  /// No description provided for @clBatchRes.
  ///
  /// In en, this message translates to:
  /// **'Resolution {n}p'**
  String clBatchRes(int n);

  /// No description provided for @clBatchDpi.
  ///
  /// In en, this message translates to:
  /// **'Display size {n}'**
  String clBatchDpi(int n);

  /// No description provided for @clBatchLater.
  ///
  /// In en, this message translates to:
  /// **'{n} running; applies on next start'**
  String clBatchLater(int n);

  /// No description provided for @clBatchDone.
  ///
  /// In en, this message translates to:
  /// **'Updated {n} {n, plural, one{instance} other{instances}}'**
  String clBatchDone(int n);

  /// No description provided for @clBatchDoneOn.
  ///
  /// In en, this message translates to:
  /// **'Updated {n}, {on} apply after restart'**
  String clBatchDoneOn(int n, int on);

  /// No description provided for @clBatchFailedOne.
  ///
  /// In en, this message translates to:
  /// **'Could not save settings for “{name}”'**
  String clBatchFailedOne(String name);

  /// No description provided for @clBatchFailedMany.
  ///
  /// In en, this message translates to:
  /// **'Could not save settings for {n} instances'**
  String clBatchFailedMany(int n);

  /// No description provided for @clBatchSized.
  ///
  /// In en, this message translates to:
  /// **'{n} cards resized to “{size}”'**
  String clBatchSized(int n, String size);

  /// No description provided for @clBatchAgain.
  ///
  /// In en, this message translates to:
  /// **'Restart now'**
  String get clBatchAgain;

  /// No description provided for @clBatchAsk.
  ///
  /// In en, this message translates to:
  /// **'Restart {n} {n, plural, one{instance} other{instances}}'**
  String clBatchAsk(int n);

  /// No description provided for @clBatchAskSave.
  ///
  /// In en, this message translates to:
  /// **'Save game progress first'**
  String get clBatchAskSave;

  /// No description provided for @clBatchAskTime.
  ///
  /// In en, this message translates to:
  /// **'Takes a few minutes'**
  String get clBatchAskTime;

  /// No description provided for @clBatchYes.
  ///
  /// In en, this message translates to:
  /// **'Restart'**
  String get clBatchYes;

  /// No description provided for @clBatchRestartUnknown.
  ///
  /// In en, this message translates to:
  /// **'Could not confirm shutdown for “{name}”'**
  String clBatchRestartUnknown(String name);

  /// No description provided for @clBatchRestartByHand.
  ///
  /// In en, this message translates to:
  /// **'Did not auto-start. Check status and start manually once stopped.'**
  String get clBatchRestartByHand;

  /// No description provided for @clRootOn.
  ///
  /// In en, this message translates to:
  /// **'Apps can request root access'**
  String get clRootOn;

  /// No description provided for @clRootOnNote.
  ///
  /// In en, this message translates to:
  /// **'Choose authorized apps in the KernelSU app inside the instance'**
  String get clRootOnNote;

  /// No description provided for @clRootOff.
  ///
  /// In en, this message translates to:
  /// **'Apps cannot obtain root access'**
  String get clRootOff;

  /// No description provided for @clRootSw.
  ///
  /// In en, this message translates to:
  /// **'Allow apps to request root access'**
  String get clRootSw;

  /// No description provided for @clRootWarn.
  ///
  /// In en, this message translates to:
  /// **'Apps with root access can read and modify all data in this instance'**
  String get clRootWarn;

  /// No description provided for @clRootAskOn.
  ///
  /// In en, this message translates to:
  /// **'Will revoke all granted root permissions and restart this instance (takes a few minutes). Save game progress first.'**
  String get clRootAskOn;

  /// No description provided for @clRootAskOff.
  ///
  /// In en, this message translates to:
  /// **'Will revoke all granted root permissions'**
  String get clRootAskOff;

  /// No description provided for @clRootYesOn.
  ///
  /// In en, this message translates to:
  /// **'Revoke and restart'**
  String get clRootYesOn;

  /// No description provided for @clRootYesOff.
  ///
  /// In en, this message translates to:
  /// **'Revoke'**
  String get clRootYesOff;

  /// No description provided for @clRootApp.
  ///
  /// In en, this message translates to:
  /// **'KernelSU app'**
  String get clRootApp;

  /// No description provided for @clRootAppNote.
  ///
  /// In en, this message translates to:
  /// **'Used to manage root permissions inside the instance'**
  String get clRootAppNote;

  /// No description provided for @clRootAppBad.
  ///
  /// In en, this message translates to:
  /// **'Unable to verify'**
  String get clRootAppBad;

  /// No description provided for @clRootUnread.
  ///
  /// In en, this message translates to:
  /// **'Could not read config file; current permissions unchanged'**
  String get clRootUnread;

  /// No description provided for @clRootWrong.
  ///
  /// In en, this message translates to:
  /// **'Invalid config; current permissions unchanged'**
  String get clRootWrong;

  /// No description provided for @clRootWrongLeft.
  ///
  /// In en, this message translates to:
  /// **'Invalid config; cannot auto-revoke permissions'**
  String get clRootWrongLeft;

  /// No description provided for @clRootFix.
  ///
  /// In en, this message translates to:
  /// **'Check next_app_root under [guest] in modavd.toml'**
  String get clRootFix;

  /// No description provided for @clRootLeft.
  ///
  /// In en, this message translates to:
  /// **'Root permissions not yet revoked'**
  String get clRootLeft;

  /// No description provided for @clRootLeftNote.
  ///
  /// In en, this message translates to:
  /// **'Will be revoked on next start'**
  String get clRootLeftNote;

  /// No description provided for @clRootAgain.
  ///
  /// In en, this message translates to:
  /// **'Revoke root access'**
  String get clRootAgain;

  /// No description provided for @clRootBlocked.
  ///
  /// In en, this message translates to:
  /// **'Requires KernelSU. Set next_kernelsu to on or auto in modavd.toml and restart.'**
  String get clRootBlocked;

  /// No description provided for @clKsuWarn.
  ///
  /// In en, this message translates to:
  /// **'Some games detect root and may fail to run or ban accounts. Enabling slightly reduces performance.'**
  String get clKsuWarn;

  /// No description provided for @clKsuYes.
  ///
  /// In en, this message translates to:
  /// **'Enable'**
  String get clKsuYes;

  /// No description provided for @clKsuNote.
  ///
  /// In en, this message translates to:
  /// **'Requires 2 restarts, takes a few minutes'**
  String get clKsuNote;

  /// No description provided for @clKsuAsk.
  ///
  /// In en, this message translates to:
  /// **'Requires shutting down and 2 restarts, takes a few minutes. Save game progress first.'**
  String get clKsuAsk;

  /// No description provided for @clKsuAskYes.
  ///
  /// In en, this message translates to:
  /// **'Shut down and enable'**
  String get clKsuAskYes;

  /// No description provided for @clKsuAfter.
  ///
  /// In en, this message translates to:
  /// **'When done, this instance will return to its previous state'**
  String get clKsuAfter;

  /// No description provided for @clKsuFail.
  ///
  /// In en, this message translates to:
  /// **'Enable failed'**
  String get clKsuFail;

  /// No description provided for @clKsuFailNote.
  ///
  /// In en, this message translates to:
  /// **'Reverted to previous state; data unaffected'**
  String get clKsuFailNote;

  /// No description provided for @clKsuNeed.
  ///
  /// In en, this message translates to:
  /// **'KernelSU component not downloaded'**
  String get clKsuNeed;

  /// No description provided for @clKsuLeft.
  ///
  /// In en, this message translates to:
  /// **'KernelSU app and authorization records remain in this instance'**
  String get clKsuLeft;

  /// No description provided for @clKsuMods.
  ///
  /// In en, this message translates to:
  /// **'Modules'**
  String get clKsuMods;

  /// No description provided for @clKsuModNone.
  ///
  /// In en, this message translates to:
  /// **'No modules'**
  String get clKsuModNone;

  /// No description provided for @clKsuModLater.
  ///
  /// In en, this message translates to:
  /// **'Start instance to view installed modules'**
  String get clKsuModLater;

  /// No description provided for @clKsuModRead.
  ///
  /// In en, this message translates to:
  /// **'Loading modules'**
  String get clKsuModRead;

  /// No description provided for @clKsuModBad.
  ///
  /// In en, this message translates to:
  /// **'Could not load installed modules'**
  String get clKsuModBad;

  /// No description provided for @clKsuModAdd.
  ///
  /// In en, this message translates to:
  /// **'Install modules…'**
  String get clKsuModAdd;

  /// No description provided for @clKsuModTip.
  ///
  /// In en, this message translates to:
  /// **'Supports multiple .zip files; requires 1 restart. Modules have root access; only install trusted ones.'**
  String get clKsuModTip;

  /// No description provided for @clKsuModAddOn.
  ///
  /// In en, this message translates to:
  /// **'Will install {n} {n, plural, one{module} other{modules}} and restart once (takes a few minutes). Save game progress first.'**
  String clKsuModAddOn(int n);

  /// No description provided for @clKsuModAddOff.
  ///
  /// In en, this message translates to:
  /// **'Will install {n} {n, plural, one{module} other{modules}} in headless mode and shut down automatically (takes a few minutes).'**
  String clKsuModAddOff(int n);

  /// No description provided for @clKsuModAddYes.
  ///
  /// In en, this message translates to:
  /// **'Install and restart'**
  String get clKsuModAddYes;

  /// No description provided for @clKsuModDel.
  ///
  /// In en, this message translates to:
  /// **'Uninstall {name}'**
  String clKsuModDel(String name);

  /// No description provided for @clKsuModAsk.
  ///
  /// In en, this message translates to:
  /// **'Requires 1 restart after uninstall (takes a few minutes). Save game progress first.'**
  String get clKsuModAsk;

  /// No description provided for @clKsuModYes.
  ///
  /// In en, this message translates to:
  /// **'Uninstall and restart'**
  String get clKsuModYes;

  /// No description provided for @clKsuStop.
  ///
  /// In en, this message translates to:
  /// **'Disable KernelSU'**
  String get clKsuStop;

  /// No description provided for @clKsuOffOn.
  ///
  /// In en, this message translates to:
  /// **'Requires 1 restart (takes a few minutes); apps and data are kept. Save game progress first.'**
  String get clKsuOffOn;

  /// No description provided for @clKsuOffOff.
  ///
  /// In en, this message translates to:
  /// **'Apps and data are kept after disabling'**
  String get clKsuOffOff;

  /// No description provided for @clKsuOffClean.
  ///
  /// In en, this message translates to:
  /// **'Will run headless and shut down automatically (takes a few minutes). Apps and data are kept.'**
  String get clKsuOffClean;

  /// No description provided for @clKsuOffYes.
  ///
  /// In en, this message translates to:
  /// **'Disable'**
  String get clKsuOffYes;

  /// No description provided for @clKsuClean.
  ///
  /// In en, this message translates to:
  /// **'Also delete KernelSU app and authorization records (cannot be undone); modules stay'**
  String get clKsuClean;

  /// No description provided for @clKsuWipe.
  ///
  /// In en, this message translates to:
  /// **'Delete retained data'**
  String get clKsuWipe;

  /// No description provided for @clKsuWipeOn.
  ///
  /// In en, this message translates to:
  /// **'Will delete KernelSU app and records (cannot be undone). Requires 1 restart (takes a few minutes). Save game progress first.'**
  String get clKsuWipeOn;

  /// No description provided for @clKsuWipeOff.
  ///
  /// In en, this message translates to:
  /// **'Will delete KernelSU app and records in headless mode and shut down (takes a few minutes).'**
  String get clKsuWipeOff;

  /// No description provided for @clPlayNeed.
  ///
  /// In en, this message translates to:
  /// **'Play Store component not downloaded'**
  String get clPlayNeed;

  /// No description provided for @clPlayGet.
  ///
  /// In en, this message translates to:
  /// **'Go to Components to download'**
  String get clPlayGet;

  /// No description provided for @clPlayNeedOwn.
  ///
  /// In en, this message translates to:
  /// **'Play Store component not imported'**
  String get clPlayNeedOwn;

  /// No description provided for @clPlayOwn.
  ///
  /// In en, this message translates to:
  /// **'Go to Components to import'**
  String get clPlayOwn;

  /// No description provided for @clPlayInstall.
  ///
  /// In en, this message translates to:
  /// **'Install'**
  String get clPlayInstall;

  /// No description provided for @clPlayAgain.
  ///
  /// In en, this message translates to:
  /// **'Reinstall'**
  String get clPlayAgain;

  /// No description provided for @clPlayRemove.
  ///
  /// In en, this message translates to:
  /// **'Uninstall'**
  String get clPlayRemove;

  /// No description provided for @clPlayPartNote.
  ///
  /// In en, this message translates to:
  /// **'Reinstall or uninstall'**
  String get clPlayPartNote;

  /// No description provided for @clPlayAskOn.
  ///
  /// In en, this message translates to:
  /// **'Requires 1 restart (takes a few minutes); instance unavailable meanwhile. Save game progress first.'**
  String get clPlayAskOn;

  /// No description provided for @clPlayAskOff.
  ///
  /// In en, this message translates to:
  /// **'Will run headless and shut down automatically (takes a few minutes)'**
  String get clPlayAskOff;

  /// No description provided for @clPlayGoneOn.
  ///
  /// In en, this message translates to:
  /// **'Will uninstall Play Store, Play Services and updates; dependent apps may stop working. Requires 1 restart. Save game progress first.'**
  String get clPlayGoneOn;

  /// No description provided for @clPlayGoneOff.
  ///
  /// In en, this message translates to:
  /// **'Will uninstall Play Store, Play Services and updates in headless mode and shut down (takes a few minutes).'**
  String get clPlayGoneOff;

  /// No description provided for @clGsfTitle.
  ///
  /// In en, this message translates to:
  /// **'“Device is not certified” on sign-in'**
  String get clGsfTitle;

  /// No description provided for @clGsfNeed.
  ///
  /// In en, this message translates to:
  /// **'Start instance to get device ID'**
  String get clGsfNeed;

  /// No description provided for @clGsfWay1.
  ///
  /// In en, this message translates to:
  /// **'Copy this instance\'s device ID (GSF ID)'**
  String get clGsfWay1;

  /// No description provided for @clGsfWay2.
  ///
  /// In en, this message translates to:
  /// **'Open Google registration page and submit this ID with your account'**
  String get clGsfWay2;

  /// No description provided for @clGsfWay3.
  ///
  /// In en, this message translates to:
  /// **'Wait a few minutes, restart this instance, then sign in'**
  String get clGsfWay3;

  /// No description provided for @clGsfTip.
  ///
  /// In en, this message translates to:
  /// **'Each instance has a unique ID and must be registered separately'**
  String get clGsfTip;

  /// No description provided for @clGsfCopied.
  ///
  /// In en, this message translates to:
  /// **'Copied'**
  String get clGsfCopied;

  /// No description provided for @clGsfDec.
  ///
  /// In en, this message translates to:
  /// **'Decimal'**
  String get clGsfDec;

  /// No description provided for @clGsfHex.
  ///
  /// In en, this message translates to:
  /// **'Hexadecimal'**
  String get clGsfHex;

  /// No description provided for @clGsfHexCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy hex ID'**
  String get clGsfHexCopy;

  /// No description provided for @clGsfNone.
  ///
  /// In en, this message translates to:
  /// **'Device ID not obtained yet. Keep network connected and retry in 1–2 minutes.'**
  String get clGsfNone;

  /// No description provided for @clGsfByHand.
  ///
  /// In en, this message translates to:
  /// **'Could not write to clipboard; copy the ID below manually'**
  String get clGsfByHand;

  /// No description provided for @clGsfOpened.
  ///
  /// In en, this message translates to:
  /// **'Registration page opened in browser'**
  String get clGsfOpened;

  /// No description provided for @clGlesNow.
  ///
  /// In en, this message translates to:
  /// **'Current version {v}'**
  String clGlesNow(String v);

  /// No description provided for @clGlesTip31.
  ///
  /// In en, this message translates to:
  /// **'Only switch to 3.2 if Play Store says a game is incompatible. Rendering still uses 3.1: Vulkan games work, while strict 3.2 games may not launch.'**
  String get clGlesTip31;

  /// No description provided for @clGlesTip32.
  ///
  /// In en, this message translates to:
  /// **'If Play Store still shows incompatible, clear storage under Settings > Apps > Google Play Store > Storage & cache inside the instance (won\'t sign out).'**
  String get clGlesTip32;

  /// No description provided for @clGlesAskOn.
  ///
  /// In en, this message translates to:
  /// **'Requires 1 restart (takes a few minutes). Save game progress first.'**
  String get clGlesAskOn;

  /// No description provided for @clGlesAskOff.
  ///
  /// In en, this message translates to:
  /// **'Will apply headless and shut down automatically (takes a few minutes)'**
  String get clGlesAskOff;

  /// No description provided for @clGlesTo32.
  ///
  /// In en, this message translates to:
  /// **'Change to 3.2'**
  String get clGlesTo32;

  /// No description provided for @clGlesTo31.
  ///
  /// In en, this message translates to:
  /// **'Restore to 3.1'**
  String get clGlesTo31;

  /// No description provided for @clBridgeOffNote.
  ///
  /// In en, this message translates to:
  /// **'Using built-in system version'**
  String get clBridgeOffNote;

  /// No description provided for @clBridgeOffTip.
  ///
  /// In en, this message translates to:
  /// **'To reinstall, run modavd bridge from command line'**
  String get clBridgeOffTip;

  /// No description provided for @clBridgeFirst.
  ///
  /// In en, this message translates to:
  /// **'Execution bridge required; run modavd bridge from command line'**
  String get clBridgeFirst;

  /// No description provided for @clBridgeBad.
  ///
  /// In en, this message translates to:
  /// **'Update failed; this instance cannot start'**
  String get clBridgeBad;

  /// No description provided for @clBridgeBadNote.
  ///
  /// In en, this message translates to:
  /// **'Restore previous version to start; apps and data are unaffected'**
  String get clBridgeBadNote;

  /// No description provided for @clBridgeBadNext.
  ///
  /// In en, this message translates to:
  /// **'Disable and switch to built-in version to start; apps and data are unaffected'**
  String get clBridgeBadNext;

  /// No description provided for @clBridgeBadRetry.
  ///
  /// In en, this message translates to:
  /// **'Restart to retry update, or restore previous version. Apps and data are unaffected.'**
  String get clBridgeBadRetry;

  /// No description provided for @clBridgeTip.
  ///
  /// In en, this message translates to:
  /// **'Execution bridge runs mobile apps on PC. If games fail to launch or crash often, disable to use built-in version.'**
  String get clBridgeTip;

  /// No description provided for @clBridgeNeed.
  ///
  /// In en, this message translates to:
  /// **'Shut down before disabling'**
  String get clBridgeNeed;

  /// No description provided for @clBridgeNeedMend.
  ///
  /// In en, this message translates to:
  /// **'Shut down before restoring'**
  String get clBridgeNeedMend;

  /// No description provided for @clBridgeAsk.
  ///
  /// In en, this message translates to:
  /// **'Once disabled, reinstalling requires command line'**
  String get clBridgeAsk;

  /// No description provided for @clKeymapNone.
  ///
  /// In en, this message translates to:
  /// **'Disabled'**
  String get clKeymapNone;

  /// No description provided for @clKeymapOff.
  ///
  /// In en, this message translates to:
  /// **'Disabled'**
  String get clKeymapOff;

  /// No description provided for @clKeymapUsing.
  ///
  /// In en, this message translates to:
  /// **'Using “{name}”'**
  String clKeymapUsing(String name);

  /// No description provided for @clKeymapKeys.
  ///
  /// In en, this message translates to:
  /// **'{n} {n, plural, one{key} other{keys}}'**
  String clKeymapKeys(int n);

  /// No description provided for @clKeymapBoot.
  ///
  /// In en, this message translates to:
  /// **'Applies after start'**
  String get clKeymapBoot;

  /// No description provided for @clKeymapWinLater.
  ///
  /// In en, this message translates to:
  /// **'Applies when window opens'**
  String get clKeymapWinLater;

  /// No description provided for @clKeymapNeed.
  ///
  /// In en, this message translates to:
  /// **'Start instance to edit keys in emulator window'**
  String get clKeymapNeed;

  /// No description provided for @clKeymapBareOld.
  ///
  /// In en, this message translates to:
  /// **'Running headless. Shut down and click Start to show window.'**
  String get clKeymapBareOld;

  /// No description provided for @clKeymapEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit keys in window'**
  String get clKeymapEdit;

  /// No description provided for @clKeymapEditing.
  ///
  /// In en, this message translates to:
  /// **'Switched to emulator window; drag keys on screen'**
  String get clKeymapEditing;

  /// No description provided for @clKeymapMapOf.
  ///
  /// In en, this message translates to:
  /// **'Positions of {n} keys on screen'**
  String clKeymapMapOf(int n);

  /// No description provided for @clKeymapStill.
  ///
  /// In en, this message translates to:
  /// **'Window still uses “{name}”; reopen window to switch'**
  String clKeymapStill(String name);

  /// No description provided for @clKeymapLater.
  ///
  /// In en, this message translates to:
  /// **'Window still uses previous profile; reopen window to update'**
  String get clKeymapLater;

  /// No description provided for @clKeymapUnsure.
  ///
  /// In en, this message translates to:
  /// **'Check Key Mapping inside the emulator window to verify'**
  String get clKeymapUnsure;

  /// No description provided for @clKeymapOldWin.
  ///
  /// In en, this message translates to:
  /// **'Current window does not support this profile. Update ModAVD and reopen window.'**
  String get clKeymapOldWin;

  /// No description provided for @clKeymapRunLoading.
  ///
  /// In en, this message translates to:
  /// **'Window is loading profile'**
  String get clKeymapRunLoading;

  /// No description provided for @clKeymapRunDisabled.
  ///
  /// In en, this message translates to:
  /// **'Window has not enabled this profile yet'**
  String get clKeymapRunDisabled;

  /// No description provided for @clKeymapRunPaused.
  ///
  /// In en, this message translates to:
  /// **'Mapping paused; resume in emulator window'**
  String get clKeymapRunPaused;

  /// No description provided for @clKeymapRunGuestStopped.
  ///
  /// In en, this message translates to:
  /// **'Emulator paused or disconnected'**
  String get clKeymapRunGuestStopped;

  /// No description provided for @clKeymapRunEditing.
  ///
  /// In en, this message translates to:
  /// **'Editing keys in emulator window'**
  String get clKeymapRunEditing;

  /// No description provided for @clKeymapRunText.
  ///
  /// In en, this message translates to:
  /// **'Typing text; mapping resumes when done'**
  String get clKeymapRunText;

  /// No description provided for @clKeymapRunIncompatible.
  ///
  /// In en, this message translates to:
  /// **'Profile viewport differs from instance; click Adapt to Screen in window editor'**
  String get clKeymapRunIncompatible;

  /// No description provided for @clKeymapRunUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Window could not read profile; reopen window'**
  String get clKeymapRunUnavailable;

  /// No description provided for @clKeymapWhich.
  ///
  /// In en, this message translates to:
  /// **'Active profile'**
  String get clKeymapWhich;

  /// No description provided for @clKeymapName.
  ///
  /// In en, this message translates to:
  /// **'Profile name'**
  String get clKeymapName;

  /// No description provided for @clKeymapReplace.
  ///
  /// In en, this message translates to:
  /// **'Replace from file…'**
  String get clKeymapReplace;

  /// No description provided for @clKeymapUnreplace.
  ///
  /// In en, this message translates to:
  /// **'Undo replace'**
  String get clKeymapUnreplace;

  /// No description provided for @clKeymapPoints.
  ///
  /// In en, this message translates to:
  /// **'View points'**
  String get clKeymapPoints;

  /// No description provided for @clKeymapFrame.
  ///
  /// In en, this message translates to:
  /// **'Reference viewport'**
  String get clKeymapFrame;

  /// No description provided for @clKeymapWidth.
  ///
  /// In en, this message translates to:
  /// **'Reference width'**
  String get clKeymapWidth;

  /// No description provided for @clKeymapHeight.
  ///
  /// In en, this message translates to:
  /// **'Reference height'**
  String get clKeymapHeight;

  /// No description provided for @clKeymapTurn.
  ///
  /// In en, this message translates to:
  /// **'Reference rotation'**
  String get clKeymapTurn;

  /// No description provided for @clKeymapFrameBad.
  ///
  /// In en, this message translates to:
  /// **'Width and height must be integers from 1 to 16384'**
  String get clKeymapFrameBad;

  /// No description provided for @clKeymapExp.
  ///
  /// In en, this message translates to:
  /// **'Export'**
  String get clKeymapExp;

  /// No description provided for @clKeymapAdd.
  ///
  /// In en, this message translates to:
  /// **'New profile'**
  String get clKeymapAdd;

  /// No description provided for @clKeymapBlank.
  ///
  /// In en, this message translates to:
  /// **'Blank profile'**
  String get clKeymapBlank;

  /// No description provided for @clKeymapFile.
  ///
  /// In en, this message translates to:
  /// **'Import from file…'**
  String get clKeymapFile;

  /// No description provided for @clKeymapCopyFrom.
  ///
  /// In en, this message translates to:
  /// **'Copy from instance'**
  String get clKeymapCopyFrom;

  /// No description provided for @clKeymapSource.
  ///
  /// In en, this message translates to:
  /// **'Source instance'**
  String get clKeymapSource;

  /// No description provided for @clKeymapScheme.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get clKeymapScheme;

  /// No description provided for @clKeymapNoScheme.
  ///
  /// In en, this message translates to:
  /// **'No profiles on source instance'**
  String get clKeymapNoScheme;

  /// No description provided for @clKeymapDup.
  ///
  /// In en, this message translates to:
  /// **'A profile with this name already exists'**
  String get clKeymapDup;

  /// No description provided for @clKeymapEmpty.
  ///
  /// In en, this message translates to:
  /// **'Name cannot be empty'**
  String get clKeymapEmpty;

  /// No description provided for @clKeymapFull.
  ///
  /// In en, this message translates to:
  /// **'Profile limit reached (128)'**
  String get clKeymapFull;

  /// No description provided for @clKeymapOff1.
  ///
  /// In en, this message translates to:
  /// **'Key mapping disabled'**
  String get clKeymapOff1;

  /// No description provided for @clKeymapSwitched.
  ///
  /// In en, this message translates to:
  /// **'Switched to “{name}”'**
  String clKeymapSwitched(String name);

  /// No description provided for @clKeymapAdded.
  ///
  /// In en, this message translates to:
  /// **'Created profile “{name}”'**
  String clKeymapAdded(String name);

  /// No description provided for @clKeymapHas.
  ///
  /// In en, this message translates to:
  /// **'This profile already exists'**
  String get clKeymapHas;

  /// No description provided for @clKeymapReplaced.
  ///
  /// In en, this message translates to:
  /// **'Replaced “{name}” from file'**
  String clKeymapReplaced(String name);

  /// No description provided for @clKeymapReplacedUse.
  ///
  /// In en, this message translates to:
  /// **'Replaced “{name}” and disabled key mapping'**
  String clKeymapReplacedUse(String name);

  /// No description provided for @clKeymapReplaceBack.
  ///
  /// In en, this message translates to:
  /// **'Restored previous “{name}”'**
  String clKeymapReplaceBack(String name);

  /// No description provided for @clKeymapDeletedUse.
  ///
  /// In en, this message translates to:
  /// **'Deleted “{name}” and disabled key mapping'**
  String clKeymapDeletedUse(String name);

  /// No description provided for @clKeymapExported.
  ///
  /// In en, this message translates to:
  /// **'Exported “{name}”'**
  String clKeymapExported(String name);

  /// No description provided for @clKeymapNewName.
  ///
  /// In en, this message translates to:
  /// **'New profile'**
  String get clKeymapNewName;

  /// No description provided for @clKeymapBack.
  ///
  /// In en, this message translates to:
  /// **'Escape action in this profile performs Back on Android 17'**
  String get clKeymapBack;

  /// No description provided for @clKeymapCursorSwipe.
  ///
  /// In en, this message translates to:
  /// **'Swipe to cursor'**
  String get clKeymapCursorSwipe;

  /// No description provided for @clKeymapCursorHint.
  ///
  /// In en, this message translates to:
  /// **'Swipes from the start point to the cursor position on key press'**
  String get clKeymapCursorHint;

  /// No description provided for @clKeymapFit.
  ///
  /// In en, this message translates to:
  /// **'Profile viewport differs from this instance; check key positions in window'**
  String get clKeymapFit;

  /// No description provided for @clKeymapOmitted.
  ///
  /// In en, this message translates to:
  /// **'Skipped {n} keys when importing from another emulator'**
  String clKeymapOmitted(int n);

  /// No description provided for @clKeymapLocked.
  ///
  /// In en, this message translates to:
  /// **'Open emulator window to enable or change'**
  String get clKeymapLocked;

  /// No description provided for @clKeymapLockedOld.
  ///
  /// In en, this message translates to:
  /// **'Current emulator version does not support this profile'**
  String get clKeymapLockedOld;

  /// No description provided for @clKeymapClearWhy.
  ///
  /// In en, this message translates to:
  /// **'Older window may not read the last profile. Clear selection and reopen window; profiles are kept.'**
  String get clKeymapClearWhy;

  /// No description provided for @clKeymapClear.
  ///
  /// In en, this message translates to:
  /// **'Clear selection'**
  String get clKeymapClear;

  /// No description provided for @clKeymapDelAsk.
  ///
  /// In en, this message translates to:
  /// **'“{name}” will be deleted and cannot be recovered'**
  String clKeymapDelAsk(String name);

  /// No description provided for @clKeymapDelAskUse.
  ///
  /// In en, this message translates to:
  /// **'“{name}” will be deleted and key mapping disabled; cannot be recovered'**
  String clKeymapDelAskUse(String name);

  /// No description provided for @clKeymapCheckNew.
  ///
  /// In en, this message translates to:
  /// **'File contents'**
  String get clKeymapCheckNew;

  /// No description provided for @clKeymapCheckOver.
  ///
  /// In en, this message translates to:
  /// **'Profile to replace “{name}”'**
  String clKeymapCheckOver(String name);

  /// No description provided for @clKeymapCheckUse.
  ///
  /// In en, this message translates to:
  /// **'Replacing will disable key mapping; reselect to enable'**
  String get clKeymapCheckUse;

  /// No description provided for @clKeymapSize.
  ///
  /// In en, this message translates to:
  /// **'{n} keys, {w} × {h}'**
  String clKeymapSize(int n, int w, int h);

  /// No description provided for @clKeymapUpgrade.
  ///
  /// In en, this message translates to:
  /// **'Using macros requires upgrading the profile file; existing profiles are backed up. Older ModAVD cannot read upgraded files.'**
  String get clKeymapUpgrade;

  /// No description provided for @clKeymapUpgradeYes.
  ///
  /// In en, this message translates to:
  /// **'Back up and upgrade'**
  String get clKeymapUpgradeYes;

  /// No description provided for @clKeymapOpenMacro.
  ///
  /// In en, this message translates to:
  /// **'Contains macros; open emulator window to import'**
  String get clKeymapOpenMacro;

  /// No description provided for @clKeymapOpenBack.
  ///
  /// In en, this message translates to:
  /// **'Contains Back action; open emulator window to import'**
  String get clKeymapOpenBack;

  /// No description provided for @clKeymapOpenCursor.
  ///
  /// In en, this message translates to:
  /// **'Contains Swipe to cursor; open emulator window to import'**
  String get clKeymapOpenCursor;

  /// No description provided for @clKeymapNoMacro.
  ///
  /// In en, this message translates to:
  /// **'Android 14 instances do not support macros'**
  String get clKeymapNoMacro;

  /// No description provided for @clKeymapTake.
  ///
  /// In en, this message translates to:
  /// **'Import'**
  String get clKeymapTake;

  /// No description provided for @clKeymapOver.
  ///
  /// In en, this message translates to:
  /// **'Replace'**
  String get clKeymapOver;

  /// No description provided for @clKeymapBig.
  ///
  /// In en, this message translates to:
  /// **'Profile file cannot exceed 8 MB'**
  String get clKeymapBig;

  /// No description provided for @clKeymapOneOnly.
  ///
  /// In en, this message translates to:
  /// **'Replacement file must contain exactly 1 profile'**
  String get clKeymapOneOnly;

  /// No description provided for @clKeymapImported.
  ///
  /// In en, this message translates to:
  /// **'Imported {n} {n, plural, one{profile} other{profiles}}'**
  String clKeymapImported(int n);

  /// No description provided for @clKeymapMacrosCount.
  ///
  /// In en, this message translates to:
  /// **'{n}'**
  String clKeymapMacrosCount(int n);

  /// No description provided for @clKeymapV1.
  ///
  /// In en, this message translates to:
  /// **'Restore pre-upgrade profiles'**
  String get clKeymapV1;

  /// No description provided for @clKeymapV1Ask.
  ///
  /// In en, this message translates to:
  /// **'Restores profiles from before first macro use. Current profiles and macros are backed up.'**
  String get clKeymapV1Ask;

  /// No description provided for @clKeymapV1Yes.
  ///
  /// In en, this message translates to:
  /// **'Back up and restore'**
  String get clKeymapV1Yes;

  /// No description provided for @clKeymapV1Off.
  ///
  /// In en, this message translates to:
  /// **'Cannot verify window support. Disable key mapping and restore, or open emulator window and retry.'**
  String get clKeymapV1Off;

  /// No description provided for @clKeymapV1OffYes.
  ///
  /// In en, this message translates to:
  /// **'Disable and restore'**
  String get clKeymapV1OffYes;

  /// No description provided for @clKeymapV1Done.
  ///
  /// In en, this message translates to:
  /// **'Restored pre-upgrade profiles'**
  String get clKeymapV1Done;

  /// No description provided for @clKeymapV1DoneOff.
  ///
  /// In en, this message translates to:
  /// **'Restored pre-upgrade profiles; key mapping disabled'**
  String get clKeymapV1DoneOff;

  /// No description provided for @clKeymapMoved.
  ///
  /// In en, this message translates to:
  /// **'Profiles changed elsewhere and reloaded. Retry.'**
  String get clKeymapMoved;

  /// No description provided for @clKeymapUnmoved.
  ///
  /// In en, this message translates to:
  /// **'Profiles changed elsewhere; cannot undo'**
  String get clKeymapUnmoved;

  /// No description provided for @clKeymapBad.
  ///
  /// In en, this message translates to:
  /// **'Could not read key mapping profiles'**
  String get clKeymapBad;

  /// No description provided for @clVendorLd.
  ///
  /// In en, this message translates to:
  /// **'LDPlayer'**
  String get clVendorLd;

  /// No description provided for @clVendorSource.
  ///
  /// In en, this message translates to:
  /// **'{brand} · {name}'**
  String clVendorSource(String brand, String name);

  /// No description provided for @clVendorNr.
  ///
  /// In en, this message translates to:
  /// **'Instance {n}'**
  String clVendorNr(int n);

  /// No description provided for @clVendorFrom.
  ///
  /// In en, this message translates to:
  /// **'Import source'**
  String get clVendorFrom;

  /// No description provided for @clVendorAgain.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get clVendorAgain;

  /// No description provided for @clVendorReading.
  ///
  /// In en, this message translates to:
  /// **'Loading import sources'**
  String get clVendorReading;

  /// No description provided for @clVendorFile.
  ///
  /// In en, this message translates to:
  /// **'Choose profile file…'**
  String get clVendorFile;

  /// No description provided for @clVendorFileTip.
  ///
  /// In en, this message translates to:
  /// **'Preview appears below after choosing a file'**
  String get clVendorFileTip;

  /// No description provided for @clVendorNoSrc.
  ///
  /// In en, this message translates to:
  /// **'No MuMu or LDPlayer detected; choose a profile file directly'**
  String get clVendorNoSrc;

  /// No description provided for @clVendorWhich.
  ///
  /// In en, this message translates to:
  /// **'Profile to import'**
  String get clVendorWhich;

  /// No description provided for @clVendorDef.
  ///
  /// In en, this message translates to:
  /// **'Default'**
  String get clVendorDef;

  /// No description provided for @clVendorNoScheme.
  ///
  /// In en, this message translates to:
  /// **'No profiles found in this source'**
  String get clVendorNoScheme;

  /// No description provided for @clVendorLooking.
  ///
  /// In en, this message translates to:
  /// **'Reading profile'**
  String get clVendorLooking;

  /// No description provided for @clVendorMumu.
  ///
  /// In en, this message translates to:
  /// **'MuMu profile import is not supported yet; preview only'**
  String get clVendorMumu;

  /// No description provided for @clVendorOk.
  ///
  /// In en, this message translates to:
  /// **'{n} {n, plural, one{key} other{keys}} ready to import'**
  String clVendorOk(int n);

  /// No description provided for @clVendorNone.
  ///
  /// In en, this message translates to:
  /// **'No importable keys in this profile'**
  String get clVendorNone;

  /// No description provided for @clVendorSkip.
  ///
  /// In en, this message translates to:
  /// **'{n} unsupported {n, plural, one{key} other{keys}} will be skipped'**
  String clVendorSkip(int n);

  /// No description provided for @clVendorQwerty.
  ///
  /// In en, this message translates to:
  /// **'Use US QWERTY layout'**
  String get clVendorQwerty;

  /// No description provided for @clVendorQwertyNote.
  ///
  /// In en, this message translates to:
  /// **'Enable when both source and this PC use US QWERTY to import letter and digit keys'**
  String get clVendorQwertyNote;

  /// No description provided for @clVendorBadT.
  ///
  /// In en, this message translates to:
  /// **'Unsupported keys ({n})'**
  String clVendorBadT(int n);

  /// No description provided for @clVendorWhyNone.
  ///
  /// In en, this message translates to:
  /// **'Not supported yet'**
  String get clVendorWhyNone;

  /// No description provided for @clVendorDetail.
  ///
  /// In en, this message translates to:
  /// **'Conversion details'**
  String get clVendorDetail;

  /// No description provided for @clVendorDetailNote.
  ///
  /// In en, this message translates to:
  /// **'Review items, rewrite actions, or inspect LDPlayer macro text'**
  String get clVendorDetailNote;

  /// No description provided for @clVendorDetailOnly.
  ///
  /// In en, this message translates to:
  /// **'Inspect conversion results'**
  String get clVendorDetailOnly;

  /// No description provided for @clVendorFoot.
  ///
  /// In en, this message translates to:
  /// **'Added as a new profile; active profile stays unchanged'**
  String get clVendorFoot;

  /// No description provided for @clVendorYes.
  ///
  /// In en, this message translates to:
  /// **'Import {n} {n, plural, one{key} other{keys}}'**
  String clVendorYes(int n);

  /// No description provided for @clVendorDone.
  ///
  /// In en, this message translates to:
  /// **'Imported as “{name}”'**
  String clVendorDone(String name);

  /// No description provided for @clVendorChanged.
  ///
  /// In en, this message translates to:
  /// **'Profile file or emulator window changed and reloaded. Confirm and import again.'**
  String get clVendorChanged;

  /// No description provided for @clMacroNone.
  ///
  /// In en, this message translates to:
  /// **'No macros'**
  String get clMacroNone;

  /// No description provided for @clMacroInfo.
  ///
  /// In en, this message translates to:
  /// **'{n} steps, {s}s'**
  String clMacroInfo(int n, String s);

  /// No description provided for @clMacroMs.
  ///
  /// In en, this message translates to:
  /// **'{n} ms'**
  String clMacroMs(int n);

  /// No description provided for @clMacroBind.
  ///
  /// In en, this message translates to:
  /// **'Bind key'**
  String get clMacroBind;

  /// No description provided for @clMacroRec.
  ///
  /// In en, this message translates to:
  /// **'Press a key'**
  String get clMacroRec;

  /// No description provided for @clMacroKeyOf.
  ///
  /// In en, this message translates to:
  /// **'Trigger for “{name}”: {key}'**
  String clMacroKeyOf(String name, String key);

  /// No description provided for @clMacroTap.
  ///
  /// In en, this message translates to:
  /// **'Tap'**
  String get clMacroTap;

  /// No description provided for @clMacroWait.
  ///
  /// In en, this message translates to:
  /// **'Wait'**
  String get clMacroWait;

  /// No description provided for @clMacroHold.
  ///
  /// In en, this message translates to:
  /// **'Hold'**
  String get clMacroHold;

  /// No description provided for @clMacroSwipe.
  ///
  /// In en, this message translates to:
  /// **'Swipe'**
  String get clMacroSwipe;

  /// No description provided for @clMacroTouchDown.
  ///
  /// In en, this message translates to:
  /// **'Touch down'**
  String get clMacroTouchDown;

  /// No description provided for @clMacroTouchMove.
  ///
  /// In en, this message translates to:
  /// **'Touch move'**
  String get clMacroTouchMove;

  /// No description provided for @clMacroTouchUp.
  ///
  /// In en, this message translates to:
  /// **'Touch up'**
  String get clMacroTouchUp;

  /// No description provided for @clMacroReleaseAll.
  ///
  /// In en, this message translates to:
  /// **'Release all'**
  String get clMacroReleaseAll;

  /// No description provided for @clMacroFinger.
  ///
  /// In en, this message translates to:
  /// **'Slot {n}'**
  String clMacroFinger(int n);

  /// No description provided for @clMacroOnPress.
  ///
  /// In en, this message translates to:
  /// **'On key press'**
  String get clMacroOnPress;

  /// No description provided for @clMacroOnRelease.
  ///
  /// In en, this message translates to:
  /// **'On key release'**
  String get clMacroOnRelease;

  /// No description provided for @clMacroDrop.
  ///
  /// In en, this message translates to:
  /// **'Remove step'**
  String get clMacroDrop;

  /// No description provided for @clMacroDropped.
  ///
  /// In en, this message translates to:
  /// **'Removed step {n}'**
  String clMacroDropped(int n);

  /// No description provided for @clMacroAddStep.
  ///
  /// In en, this message translates to:
  /// **'Add step'**
  String get clMacroAddStep;

  /// No description provided for @clMacroEditor.
  ///
  /// In en, this message translates to:
  /// **'Macro editor'**
  String get clMacroEditor;

  /// No description provided for @clMacroEditorNote.
  ///
  /// In en, this message translates to:
  /// **'Edit step positions, preview, scrub timeline, or recover from backup'**
  String get clMacroEditorNote;

  /// No description provided for @clMacroEditIn.
  ///
  /// In en, this message translates to:
  /// **'Edit steps'**
  String get clMacroEditIn;

  /// No description provided for @clMacroUnbind.
  ///
  /// In en, this message translates to:
  /// **'Clear key'**
  String get clMacroUnbind;

  /// No description provided for @clMacroUnbound.
  ///
  /// In en, this message translates to:
  /// **'Cleared trigger key for “{name}”'**
  String clMacroUnbound(String name);

  /// No description provided for @clMacroBound.
  ///
  /// In en, this message translates to:
  /// **'Set trigger key for “{name}” to {key}'**
  String clMacroBound(String name, String key);

  /// No description provided for @clMacroAdd.
  ///
  /// In en, this message translates to:
  /// **'New macro'**
  String get clMacroAdd;

  /// No description provided for @clMacroBlank.
  ///
  /// In en, this message translates to:
  /// **'Blank macro'**
  String get clMacroBlank;

  /// No description provided for @clMacroNewName.
  ///
  /// In en, this message translates to:
  /// **'Macro {n}'**
  String clMacroNewName(int n);

  /// No description provided for @clMacroMade.
  ///
  /// In en, this message translates to:
  /// **'Created macro “{name}”'**
  String clMacroMade(String name);

  /// No description provided for @clMacroAdded.
  ///
  /// In en, this message translates to:
  /// **'Macro imported; assign a trigger key'**
  String get clMacroAdded;

  /// No description provided for @clMacroFull.
  ///
  /// In en, this message translates to:
  /// **'Macro limit reached (128)'**
  String get clMacroFull;

  /// No description provided for @clMacroUsed.
  ///
  /// In en, this message translates to:
  /// **'{key} is already used by another macro'**
  String clMacroUsed(String key);

  /// No description provided for @clMacroUsedKey.
  ///
  /// In en, this message translates to:
  /// **'{key} is already used in this profile'**
  String clMacroUsedKey(String key);

  /// No description provided for @clMacroReserved.
  ///
  /// In en, this message translates to:
  /// **'This shortcut is reserved by Windows'**
  String get clMacroReserved;

  /// No description provided for @clMacroBadKey.
  ///
  /// In en, this message translates to:
  /// **'Cannot use this key; choose letter, digit, arrow, or space'**
  String get clMacroBadKey;

  /// No description provided for @clMacroNoScheme.
  ///
  /// In en, this message translates to:
  /// **'Select an active profile in Key Mapping before assigning a trigger'**
  String get clMacroNoScheme;

  /// No description provided for @clMacroOtherView.
  ///
  /// In en, this message translates to:
  /// **'Macro viewport differs from profile “{name}”'**
  String clMacroOtherView(String name);

  /// No description provided for @clMacroFullKeys.
  ///
  /// In en, this message translates to:
  /// **'This profile already has 256 keys'**
  String get clMacroFullKeys;

  /// No description provided for @clMacroAlso.
  ///
  /// In en, this message translates to:
  /// **'Changes affect other profiles using this macro: {names}'**
  String clMacroAlso(String names);

  /// No description provided for @clMacroNeedWin.
  ///
  /// In en, this message translates to:
  /// **'Open emulator window to modify macros'**
  String get clMacroNeedWin;

  /// No description provided for @clMacroOldWin.
  ///
  /// In en, this message translates to:
  /// **'Current window does not support editing macros. Update ModAVD and reopen window.'**
  String get clMacroOldWin;

  /// No description provided for @clMacroTip.
  ///
  /// In en, this message translates to:
  /// **'Press one key to run a sequence of touch steps'**
  String get clMacroTip;

  /// No description provided for @clMacroTipOf.
  ///
  /// In en, this message translates to:
  /// **'Press one key to run a sequence of steps. Trigger is saved in “{name}” and must be reassigned if you switch profiles.'**
  String clMacroTipOf(String name);

  /// No description provided for @clAppIng.
  ///
  /// In en, this message translates to:
  /// **'Installing “{name}”'**
  String clAppIng(String name);

  /// No description provided for @clAppOwn.
  ///
  /// In en, this message translates to:
  /// **'Installed apps'**
  String get clAppOwn;

  /// No description provided for @clAppCount.
  ///
  /// In en, this message translates to:
  /// **'{n}'**
  String clAppCount(int n);

  /// No description provided for @clAppPin.
  ///
  /// In en, this message translates to:
  /// **'Show on card'**
  String get clAppPin;

  /// No description provided for @clAppUnpin.
  ///
  /// In en, this message translates to:
  /// **'Remove from card'**
  String get clAppUnpin;

  /// No description provided for @clAppNone.
  ///
  /// In en, this message translates to:
  /// **'No installed apps. Install an APK or import games from MuMu or LDPlayer.'**
  String get clAppNone;

  /// No description provided for @clAppNoneHere.
  ///
  /// In en, this message translates to:
  /// **'No installed apps'**
  String get clAppNoneHere;

  /// No description provided for @clAppLater.
  ///
  /// In en, this message translates to:
  /// **'Start instance to view installed apps'**
  String get clAppLater;

  /// No description provided for @clAppReading.
  ///
  /// In en, this message translates to:
  /// **'Loading app list'**
  String get clAppReading;

  /// No description provided for @clAppBad.
  ///
  /// In en, this message translates to:
  /// **'Could not load app list'**
  String get clAppBad;

  /// No description provided for @clAppSys.
  ///
  /// In en, this message translates to:
  /// **'System apps'**
  String get clAppSys;

  /// No description provided for @clAppByPkg.
  ///
  /// In en, this message translates to:
  /// **'Open by package name'**
  String get clAppByPkg;

  /// No description provided for @clAppPkg.
  ///
  /// In en, this message translates to:
  /// **'Package name'**
  String get clAppPkg;

  /// No description provided for @clAppPkgBad.
  ///
  /// In en, this message translates to:
  /// **'Invalid package format; expected like com.example.game'**
  String get clAppPkgBad;

  /// No description provided for @clAppBootTip.
  ///
  /// In en, this message translates to:
  /// **'Clicking Open on a stopped instance will start it first'**
  String get clAppBootTip;

  /// No description provided for @clImpChooseFolder.
  ///
  /// In en, this message translates to:
  /// **'Choose folder'**
  String get clImpChooseFolder;

  /// No description provided for @clImpManual.
  ///
  /// In en, this message translates to:
  /// **'Find emulator manually'**
  String get clImpManual;

  /// No description provided for @clImpFolderNote.
  ///
  /// In en, this message translates to:
  /// **'Supports MuMu and LDPlayer only. Choose a trusted installation folder; the manager runs its controller. Raw game folders or backups are not supported.'**
  String get clImpFolderNote;

  /// No description provided for @clImpAdb.
  ///
  /// In en, this message translates to:
  /// **'Connect via ADB'**
  String get clImpAdb;

  /// No description provided for @clImpPort.
  ///
  /// In en, this message translates to:
  /// **'Device debug port'**
  String get clImpPort;

  /// No description provided for @clImpConnect.
  ///
  /// In en, this message translates to:
  /// **'Connect device'**
  String get clImpConnect;

  /// No description provided for @clImpConnecting.
  ///
  /// In en, this message translates to:
  /// **'Connecting'**
  String get clImpConnecting;

  /// No description provided for @clImpPortHelp.
  ///
  /// In en, this message translates to:
  /// **'Start source device with ADB debugging enabled, then enter its local port. Primary Android user apps only.'**
  String get clImpPortHelp;

  /// No description provided for @clImpAdbData.
  ///
  /// In en, this message translates to:
  /// **'Game data is copied as-is. Incompatible formats may require re-downloading resources or lose saves. Back up first.'**
  String get clImpAdbData;

  /// No description provided for @clImpPortRange.
  ///
  /// In en, this message translates to:
  /// **'Enter a port from 1 to 65535 (excluding 5037)'**
  String get clImpPortRange;

  /// No description provided for @clImpConnectFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not connect to source device'**
  String get clImpConnectFailed;

  /// No description provided for @clImpCheckFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not read game data; check source device permissions'**
  String get clImpCheckFailed;

  /// No description provided for @clImpFrom.
  ///
  /// In en, this message translates to:
  /// **'Import source'**
  String get clImpFrom;

  /// No description provided for @clImpRefresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get clImpRefresh;

  /// No description provided for @clImpOn.
  ///
  /// In en, this message translates to:
  /// **'Running'**
  String get clImpOn;

  /// No description provided for @clImpOff.
  ///
  /// In en, this message translates to:
  /// **'Stopped; will auto-start when selected'**
  String get clImpOff;

  /// No description provided for @clImpNo.
  ///
  /// In en, this message translates to:
  /// **'Cannot read; enable ADB debugging in source emulator settings and click Refresh'**
  String get clImpNo;

  /// No description provided for @clImpOwn.
  ///
  /// In en, this message translates to:
  /// **'ModAVD instance'**
  String get clImpOwn;

  /// No description provided for @clImpLd.
  ///
  /// In en, this message translates to:
  /// **'LDPlayer'**
  String get clImpLd;

  /// No description provided for @clImpReading.
  ///
  /// In en, this message translates to:
  /// **'Loading import sources'**
  String get clImpReading;

  /// No description provided for @clImpNoFrom.
  ///
  /// In en, this message translates to:
  /// **'No sources detected automatically. Connect a running device via ADB.'**
  String get clImpNoFrom;

  /// No description provided for @clImpBadFrom.
  ///
  /// In en, this message translates to:
  /// **'Could not load import sources'**
  String get clImpBadFrom;

  /// No description provided for @clImpGames.
  ///
  /// In en, this message translates to:
  /// **'Games'**
  String get clImpGames;

  /// No description provided for @clImpNoGame.
  ///
  /// In en, this message translates to:
  /// **'No importable games found in this source'**
  String get clImpNoGame;

  /// No description provided for @clImpSizeOf.
  ///
  /// In en, this message translates to:
  /// **'APK and data {size}'**
  String clImpSizeOf(String size);

  /// No description provided for @clImpDirs.
  ///
  /// In en, this message translates to:
  /// **'Data to import'**
  String get clImpDirs;

  /// No description provided for @clImpFiles.
  ///
  /// In en, this message translates to:
  /// **'Game resources (files)'**
  String get clImpFiles;

  /// No description provided for @clImpCache.
  ///
  /// In en, this message translates to:
  /// **'Cache (cache)'**
  String get clImpCache;

  /// No description provided for @clImpNoDir.
  ///
  /// In en, this message translates to:
  /// **'Skip data'**
  String get clImpNoDir;

  /// No description provided for @clImpReadingDir.
  ///
  /// In en, this message translates to:
  /// **'Loading folder'**
  String get clImpReadingDir;

  /// No description provided for @clImpBadDir.
  ///
  /// In en, this message translates to:
  /// **'Could not read folder'**
  String get clImpBadDir;

  /// No description provided for @clImpEmptyDir.
  ///
  /// In en, this message translates to:
  /// **'No files'**
  String get clImpEmptyDir;

  /// No description provided for @clImpUnfold.
  ///
  /// In en, this message translates to:
  /// **'Expand “{name}”'**
  String clImpUnfold(String name);

  /// No description provided for @clImpOver.
  ///
  /// In en, this message translates to:
  /// **'Overwrite installed games'**
  String get clImpOver;

  /// No description provided for @clImpOverNote.
  ///
  /// In en, this message translates to:
  /// **'Same-named files for this game in the instance will be replaced and cannot be undone'**
  String get clImpOverNote;

  /// No description provided for @clImpTip.
  ///
  /// In en, this message translates to:
  /// **'Exit the game in both source and target first. Sign-in sessions are not imported.'**
  String get clImpTip;

  /// No description provided for @clImpCounting.
  ///
  /// In en, this message translates to:
  /// **'Calculating size'**
  String get clImpCounting;

  /// No description provided for @clImpFootSec.
  ///
  /// In en, this message translates to:
  /// **'{size}, about {n}s'**
  String clImpFootSec(String size, int n);

  /// No description provided for @clImpFootMin.
  ///
  /// In en, this message translates to:
  /// **'{size}, about {n}m'**
  String clImpFootMin(String size, int n);

  /// No description provided for @clImpGo.
  ///
  /// In en, this message translates to:
  /// **'Import'**
  String get clImpGo;

  /// No description provided for @clImpIng.
  ///
  /// In en, this message translates to:
  /// **'Importing from “{name}”'**
  String clImpIng(String name);

  /// No description provided for @clImpBg.
  ///
  /// In en, this message translates to:
  /// **'You can continue using other features; progress shows at top'**
  String get clImpBg;

  /// No description provided for @clImpOk.
  ///
  /// In en, this message translates to:
  /// **'Game imported'**
  String get clImpOk;

  /// No description provided for @clImpOkNote.
  ///
  /// In en, this message translates to:
  /// **'Sign-in session not imported; sign in again after opening'**
  String get clImpOkNote;

  /// No description provided for @clImpSkipped.
  ///
  /// In en, this message translates to:
  /// **'Some files could not be read and were skipped'**
  String get clImpSkipped;

  /// No description provided for @clImpBad.
  ///
  /// In en, this message translates to:
  /// **'Import failed'**
  String get clImpBad;

  /// No description provided for @clImpDiffers.
  ///
  /// In en, this message translates to:
  /// **'A different version or files already exist. Enable Overwrite installed games and retry.'**
  String get clImpDiffers;

  /// No description provided for @clImpOpen.
  ///
  /// In en, this message translates to:
  /// **'Open game'**
  String get clImpOpen;

  /// No description provided for @clImpAgain.
  ///
  /// In en, this message translates to:
  /// **'Import more games'**
  String get clImpAgain;

  /// No description provided for @clImpFull.
  ///
  /// In en, this message translates to:
  /// **'Insufficient disk space'**
  String get clImpFull;

  /// No description provided for @clProxyOn.
  ///
  /// In en, this message translates to:
  /// **'{n} {n, plural, one{app} other{apps}} using proxy'**
  String clProxyOn(int n);

  /// No description provided for @clProxyLater.
  ///
  /// In en, this message translates to:
  /// **'Selected {n} {n, plural, one{app} other{apps}}; applies after start'**
  String clProxyLater(int n);

  /// No description provided for @clProxyPicked.
  ///
  /// In en, this message translates to:
  /// **'Selected {n} {n, plural, one{app} other{apps}}'**
  String clProxyPicked(int n);

  /// No description provided for @clProxyOff.
  ///
  /// In en, this message translates to:
  /// **'Off; all apps connect directly'**
  String get clProxyOff;

  /// No description provided for @clProxyNoApp.
  ///
  /// In en, this message translates to:
  /// **'No apps selected'**
  String get clProxyNoApp;

  /// No description provided for @clProxyNoAppNote.
  ///
  /// In en, this message translates to:
  /// **'Select apps below to route through proxy'**
  String get clProxyNoAppNote;

  /// No description provided for @clProxyBad.
  ///
  /// In en, this message translates to:
  /// **'Proxy unreachable'**
  String get clProxyBad;

  /// No description provided for @clProxyBadNote.
  ///
  /// In en, this message translates to:
  /// **'{n} {n, plural, one{app} other{apps}} cannot connect; check proxy'**
  String clProxyBadNote(int n);

  /// No description provided for @clProxyOdd.
  ///
  /// In en, this message translates to:
  /// **'App proxy not working properly'**
  String get clProxyOdd;

  /// No description provided for @clProxySw.
  ///
  /// In en, this message translates to:
  /// **'Enable proxy'**
  String get clProxySw;

  /// No description provided for @clProxyAddr.
  ///
  /// In en, this message translates to:
  /// **'Proxy address'**
  String get clProxyAddr;

  /// No description provided for @clProxySys.
  ///
  /// In en, this message translates to:
  /// **'Use system proxy'**
  String get clProxySys;

  /// No description provided for @clProxyNoSys.
  ///
  /// In en, this message translates to:
  /// **'System proxy unavailable; enter address manually'**
  String get clProxyNoSys;

  /// No description provided for @clProxyTest.
  ///
  /// In en, this message translates to:
  /// **'Test connection'**
  String get clProxyTest;

  /// No description provided for @clProxyTesting.
  ///
  /// In en, this message translates to:
  /// **'Testing'**
  String get clProxyTesting;

  /// No description provided for @clProxyAddrTip.
  ///
  /// In en, this message translates to:
  /// **'SOCKS5 or mixed port recommended. 127.0.0.1 refers to this PC.'**
  String get clProxyAddrTip;

  /// No description provided for @clProxyGood.
  ///
  /// In en, this message translates to:
  /// **'Proxy works with UDP support'**
  String get clProxyGood;

  /// No description provided for @clProxyNoUdp.
  ///
  /// In en, this message translates to:
  /// **'Proxy works without UDP; some games may not connect'**
  String get clProxyNoUdp;

  /// No description provided for @clProxyAddrBad.
  ///
  /// In en, this message translates to:
  /// **'Invalid proxy format; expected like socks5://127.0.0.1:7890'**
  String get clProxyAddrBad;

  /// No description provided for @clProxyTestBad.
  ///
  /// In en, this message translates to:
  /// **'Could not connect; check address and ensure proxy is running'**
  String get clProxyTestBad;

  /// No description provided for @clProxyAuth.
  ///
  /// In en, this message translates to:
  /// **'Authenticated proxies are not supported'**
  String get clProxyAuth;

  /// No description provided for @clProxyWhich.
  ///
  /// In en, this message translates to:
  /// **'Proxied apps ({n} selected)'**
  String clProxyWhich(int n);

  /// No description provided for @clProxyNotIn.
  ///
  /// In en, this message translates to:
  /// **'Not installed; applies once installed'**
  String get clProxyNotIn;

  /// No description provided for @clProxyGms.
  ///
  /// In en, this message translates to:
  /// **'Games using Google sign-in also need “Google Play Services” selected'**
  String get clProxyGms;

  /// No description provided for @clProxyGmsYes.
  ///
  /// In en, this message translates to:
  /// **'Select'**
  String get clProxyGmsYes;

  /// No description provided for @clProxyPkg.
  ///
  /// In en, this message translates to:
  /// **'Enter package name'**
  String get clProxyPkg;

  /// No description provided for @clProxyMax.
  ///
  /// In en, this message translates to:
  /// **'Maximum 64 apps'**
  String get clProxyMax;

  /// No description provided for @clProxyNoList.
  ///
  /// In en, this message translates to:
  /// **'Could not load apps; enter package name manually'**
  String get clProxyNoList;

  /// No description provided for @clProxyTip.
  ///
  /// In en, this message translates to:
  /// **'When proxy disconnects, selected apps cannot connect and will not fall back to direct'**
  String get clProxyTip;

  /// No description provided for @clProxyReading.
  ///
  /// In en, this message translates to:
  /// **'Loading proxy settings'**
  String get clProxyReading;

  /// No description provided for @clProxyChangedNext.
  ///
  /// In en, this message translates to:
  /// **'{n} unsaved {n, plural, one{change} other{changes}}; applies on next start'**
  String clProxyChangedNext(int n);

  /// No description provided for @clProxyChangedNow.
  ///
  /// In en, this message translates to:
  /// **'{n} unsaved {n, plural, one{change} other{changes}}; applies immediately'**
  String clProxyChangedNow(int n);

  /// No description provided for @clProxyOkNow.
  ///
  /// In en, this message translates to:
  /// **'Saved and applied'**
  String get clProxyOkNow;

  /// No description provided for @clProxyOkBoot.
  ///
  /// In en, this message translates to:
  /// **'Saved; applies after start'**
  String get clProxyOkBoot;

  /// No description provided for @clProxyOkBad.
  ///
  /// In en, this message translates to:
  /// **'Saved, but failed to apply'**
  String get clProxyOkBad;

  /// No description provided for @clProxySummary.
  ///
  /// In en, this message translates to:
  /// **'{apps} apps → {server}, applies on next start'**
  String clProxySummary(int apps, String server);

  /// No description provided for @clProxyBusy.
  ///
  /// In en, this message translates to:
  /// **'Instance starting or shutting down'**
  String get clProxyBusy;

  /// No description provided for @clProxyReadingState.
  ///
  /// In en, this message translates to:
  /// **'Reading status'**
  String get clProxyReadingState;

  /// No description provided for @clBossPress.
  ///
  /// In en, this message translates to:
  /// **'Click here, then press shortcut'**
  String get clBossPress;

  /// No description provided for @clBossNow.
  ///
  /// In en, this message translates to:
  /// **'Press shortcut now'**
  String get clBossNow;

  /// No description provided for @clBossNote.
  ///
  /// In en, this message translates to:
  /// **'Press once to hide window, again to show. Multiple instances can share a shortcut.'**
  String get clBossNote;

  /// No description provided for @clBossBad.
  ///
  /// In en, this message translates to:
  /// **'Shortcut must include Ctrl, Alt, or Shift'**
  String get clBossBad;

  /// No description provided for @clBossWin.
  ///
  /// In en, this message translates to:
  /// **'Win key is reserved by system; choose another'**
  String get clBossWin;

  /// No description provided for @clBossKey.
  ///
  /// In en, this message translates to:
  /// **'Key unsupported; use digits, letters, F1–F24, or numpad digits'**
  String get clBossKey;

  /// No description provided for @clBossUsed.
  ///
  /// In en, this message translates to:
  /// **'Shortcut already taken by another program'**
  String get clBossUsed;

  /// No description provided for @clBossSameOne.
  ///
  /// In en, this message translates to:
  /// **'Shared with “{name}”; windows will hide or show together'**
  String clBossSameOne(String name);

  /// No description provided for @clBossSameMany.
  ///
  /// In en, this message translates to:
  /// **'Shared with “{name}” and {n} instances; windows will hide or show together'**
  String clBossSameMany(String name, int n);

  /// No description provided for @clBossBare.
  ///
  /// In en, this message translates to:
  /// **'Running headless with no window; boss key inactive'**
  String get clBossBare;

  /// No description provided for @clBossCleared.
  ///
  /// In en, this message translates to:
  /// **'Boss key cleared'**
  String get clBossCleared;

  /// No description provided for @clModelSocMfg.
  ///
  /// In en, this message translates to:
  /// **'SoC manufacturer'**
  String get clModelSocMfg;

  /// No description provided for @clModelSocModel.
  ///
  /// In en, this message translates to:
  /// **'CPU model (SoC)'**
  String get clModelSocModel;

  /// No description provided for @clModelGlVendor.
  ///
  /// In en, this message translates to:
  /// **'GPU vendor'**
  String get clModelGlVendor;

  /// No description provided for @clModelGlRenderer.
  ///
  /// In en, this message translates to:
  /// **'GPU name (OpenGL ES)'**
  String get clModelGlRenderer;

  /// No description provided for @clModelOriginal.
  ///
  /// In en, this message translates to:
  /// **'Use image default'**
  String get clModelOriginal;

  /// No description provided for @clModelFill.
  ///
  /// In en, this message translates to:
  /// **'Fill selected model names'**
  String get clModelFill;

  /// No description provided for @clModelClear.
  ///
  /// In en, this message translates to:
  /// **'Clear names'**
  String get clModelClear;

  /// No description provided for @clModelNamesNote.
  ///
  /// In en, this message translates to:
  /// **'Changes names read by apps only; blank restores image default on cold start.'**
  String get clModelNamesNote;

  /// No description provided for @clModelSys.
  ///
  /// In en, this message translates to:
  /// **'System default'**
  String get clModelSys;

  /// No description provided for @clModelFind.
  ///
  /// In en, this message translates to:
  /// **'Search models'**
  String get clModelFind;

  /// No description provided for @clModelMiss.
  ///
  /// In en, this message translates to:
  /// **'No matching models'**
  String get clModelMiss;

  /// No description provided for @clModelNote.
  ///
  /// In en, this message translates to:
  /// **'Device model seen by apps and games. Changing may treat this instance as a new device.'**
  String get clModelNote;

  /// No description provided for @clModelBad.
  ///
  /// In en, this message translates to:
  /// **'Could not load models; retry later'**
  String get clModelBad;

  /// No description provided for @clModelNone.
  ///
  /// In en, this message translates to:
  /// **'Current system image does not support changing models'**
  String get clModelNone;

  /// No description provided for @clDiskLeft.
  ///
  /// In en, this message translates to:
  /// **'{size} free on {drive}:'**
  String clDiskLeft(String drive, String size);

  /// No description provided for @clDiskLeftAny.
  ///
  /// In en, this message translates to:
  /// **'{size} free on disk'**
  String clDiskLeftAny(String size);

  /// No description provided for @clDiskSize.
  ///
  /// In en, this message translates to:
  /// **'Storage capacity'**
  String get clDiskSize;

  /// No description provided for @clDiskMax.
  ///
  /// In en, this message translates to:
  /// **'Limit'**
  String get clDiskMax;

  /// No description provided for @clDiskEnc.
  ///
  /// In en, this message translates to:
  /// **'Data encryption'**
  String get clDiskEnc;

  /// No description provided for @clDiskEncNote.
  ///
  /// In en, this message translates to:
  /// **'Set at creation; cannot be changed'**
  String get clDiskEncNote;

  /// No description provided for @clDiskAuto.
  ///
  /// In en, this message translates to:
  /// **'Auto-expand'**
  String get clDiskAuto;

  /// No description provided for @clDiskAutoTip.
  ///
  /// In en, this message translates to:
  /// **'Uses actual disk space up to 256 GB'**
  String get clDiskAutoTip;

  /// No description provided for @clDiskFix.
  ///
  /// In en, this message translates to:
  /// **'Set limit'**
  String get clDiskFix;

  /// No description provided for @clDiskMaxAria.
  ///
  /// In en, this message translates to:
  /// **'Storage limit in GB'**
  String get clDiskMaxAria;

  /// No description provided for @clDiskBad.
  ///
  /// In en, this message translates to:
  /// **'Enter {min}–512'**
  String clDiskBad(int min);

  /// No description provided for @clDiskGrowOnly.
  ///
  /// In en, this message translates to:
  /// **'Can only increase'**
  String get clDiskGrowOnly;

  /// No description provided for @clDiskOff.
  ///
  /// In en, this message translates to:
  /// **'Shut down to modify'**
  String get clDiskOff;

  /// No description provided for @clDiskTidy.
  ///
  /// In en, this message translates to:
  /// **'Free space'**
  String get clDiskTidy;

  /// No description provided for @clDiskTidyNote.
  ///
  /// In en, this message translates to:
  /// **'Reclaim space from deleted files inside instance'**
  String get clDiskTidyNote;

  /// No description provided for @clDiskTidyAsk.
  ///
  /// In en, this message translates to:
  /// **'Requires shutting down (takes a few minutes) and restarts automatically. Save game progress first.'**
  String get clDiskTidyAsk;

  /// No description provided for @clDiskTidyYes.
  ///
  /// In en, this message translates to:
  /// **'Shut down and free space'**
  String get clDiskTidyYes;

  /// No description provided for @clDiskFreed.
  ///
  /// In en, this message translates to:
  /// **'Freed {size}'**
  String clDiskFreed(String size);

  /// No description provided for @clDiskFreedNone.
  ///
  /// In en, this message translates to:
  /// **'No space available to free'**
  String get clDiskFreedNone;

  /// No description provided for @clInfoRun.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get clInfoRun;

  /// No description provided for @clInfoState.
  ///
  /// In en, this message translates to:
  /// **'State'**
  String get clInfoState;

  /// No description provided for @clInfoUp.
  ///
  /// In en, this message translates to:
  /// **'Running for {time}'**
  String clInfoUp(String time);

  /// No description provided for @clInfoUpBare.
  ///
  /// In en, this message translates to:
  /// **'Running headless for {time}'**
  String clInfoUpBare(String time);

  /// No description provided for @clInfoNow.
  ///
  /// In en, this message translates to:
  /// **'Less than 1 minute'**
  String get clInfoNow;

  /// No description provided for @clInfoMin.
  ///
  /// In en, this message translates to:
  /// **'{n} min'**
  String clInfoMin(int n);

  /// No description provided for @clInfoHour.
  ///
  /// In en, this message translates to:
  /// **'{h}h {m}m'**
  String clInfoHour(int h, int m);

  /// No description provided for @clInfoPid.
  ///
  /// In en, this message translates to:
  /// **'Process'**
  String get clInfoPid;

  /// No description provided for @clInfoNo.
  ///
  /// In en, this message translates to:
  /// **'Slot'**
  String get clInfoNo;

  /// No description provided for @clInfoLink.
  ///
  /// In en, this message translates to:
  /// **'Connection'**
  String get clInfoLink;

  /// No description provided for @clInfoAdb.
  ///
  /// In en, this message translates to:
  /// **'ADB address'**
  String get clInfoAdb;

  /// No description provided for @clInfoSerial.
  ///
  /// In en, this message translates to:
  /// **'Serial'**
  String get clInfoSerial;

  /// No description provided for @clInfoPort.
  ///
  /// In en, this message translates to:
  /// **'Ports'**
  String get clInfoPort;

  /// No description provided for @clInfoPorts.
  ///
  /// In en, this message translates to:
  /// **'Console {console}, gRPC {grpc}'**
  String clInfoPorts(String console, String grpc);

  /// No description provided for @clInfoServer.
  ///
  /// In en, this message translates to:
  /// **'ADB server port'**
  String get clInfoServer;

  /// No description provided for @clInfoOs.
  ///
  /// In en, this message translates to:
  /// **'Android version'**
  String get clInfoOs;

  /// No description provided for @clInfoScreen.
  ///
  /// In en, this message translates to:
  /// **'{w} × {h}, DPI {dpi}'**
  String clInfoScreen(int w, int h, int dpi);

  /// No description provided for @clInfoGpu.
  ///
  /// In en, this message translates to:
  /// **'Graphics renderer'**
  String get clInfoGpu;

  /// No description provided for @clInfoLater.
  ///
  /// In en, this message translates to:
  /// **'Available after starting'**
  String get clInfoLater;

  /// No description provided for @clInfoUnknown.
  ///
  /// In en, this message translates to:
  /// **'Unknown'**
  String get clInfoUnknown;

  /// No description provided for @clInfoStale.
  ///
  /// In en, this message translates to:
  /// **'Re-checked on next start'**
  String get clInfoStale;

  /// No description provided for @clInfoSoft.
  ///
  /// In en, this message translates to:
  /// **'Configured to run without GPU acceleration'**
  String get clInfoSoft;

  /// No description provided for @clInfoShm.
  ///
  /// In en, this message translates to:
  /// **'Shared memory capture'**
  String get clInfoShm;

  /// No description provided for @clInfoYes.
  ///
  /// In en, this message translates to:
  /// **'Available'**
  String get clInfoYes;

  /// No description provided for @clInfoLaterHas.
  ///
  /// In en, this message translates to:
  /// **'Available after starting'**
  String get clInfoLaterHas;

  /// No description provided for @clInfoWhere.
  ///
  /// In en, this message translates to:
  /// **'Storage location'**
  String get clInfoWhere;

  /// No description provided for @clInfoUsed.
  ///
  /// In en, this message translates to:
  /// **'Used space'**
  String get clInfoUsed;

  /// No description provided for @clInfoSize.
  ///
  /// In en, this message translates to:
  /// **'Logical size'**
  String get clInfoSize;

  /// No description provided for @clInfoReal.
  ///
  /// In en, this message translates to:
  /// **'Actual size'**
  String get clInfoReal;

  /// No description provided for @clInfoSparse.
  ///
  /// In en, this message translates to:
  /// **'Sparse file'**
  String get clInfoSparse;

  /// No description provided for @clInfoBacking.
  ///
  /// In en, this message translates to:
  /// **'Backing file'**
  String get clInfoBacking;

  /// No description provided for @clInfoIsYes.
  ///
  /// In en, this message translates to:
  /// **'Yes'**
  String get clInfoIsYes;

  /// No description provided for @clInfoIsNo.
  ///
  /// In en, this message translates to:
  /// **'No'**
  String get clInfoIsNo;

  /// No description provided for @clInfoPath.
  ///
  /// In en, this message translates to:
  /// **'File path'**
  String get clInfoPath;

  /// No description provided for @clInfoCopyAdb.
  ///
  /// In en, this message translates to:
  /// **'Copy ADB address'**
  String get clInfoCopyAdb;

  /// No description provided for @clInfoCopySerial.
  ///
  /// In en, this message translates to:
  /// **'Copy serial'**
  String get clInfoCopySerial;

  /// No description provided for @clInfoCopyPath.
  ///
  /// In en, this message translates to:
  /// **'Copy file path'**
  String get clInfoCopyPath;

  /// No description provided for @clInfoFilesBad.
  ///
  /// In en, this message translates to:
  /// **'Could not read storage info; retry later'**
  String get clInfoFilesBad;

  /// No description provided for @clInfoRegional.
  ///
  /// In en, this message translates to:
  /// **'Invalid language and time zone config'**
  String get clInfoRegional;

  /// No description provided for @clInfoRegionalDo.
  ///
  /// In en, this message translates to:
  /// **'Fix regional settings in mas-avd.json and restart'**
  String get clInfoRegionalDo;

  /// No description provided for @clCloneOff.
  ///
  /// In en, this message translates to:
  /// **'Shut down before cloning'**
  String get clCloneOff;

  /// No description provided for @clCloneName.
  ///
  /// In en, this message translates to:
  /// **'New instance name'**
  String get clCloneName;

  /// No description provided for @clCloneIng.
  ///
  /// In en, this message translates to:
  /// **'Cloning as “{name}”'**
  String clCloneIng(String name);

  /// No description provided for @clCloneFull.
  ///
  /// In en, this message translates to:
  /// **'Delete unneeded instances before cloning'**
  String get clCloneFull;

  /// No description provided for @clCloneNote.
  ///
  /// In en, this message translates to:
  /// **'Copies games, logins, and settings ({size} needed). Do not sign in to the same account simultaneously.'**
  String clCloneNote(String size);

  /// No description provided for @clCardCfg.
  ///
  /// In en, this message translates to:
  /// **'{cpu} cores · {mem} GB · {fps} FPS'**
  String clCardCfg(String cpu, String mem, String fps);

  /// No description provided for @clCardLine.
  ///
  /// In en, this message translates to:
  /// **'{state} · {cpu} cores {mem} GB'**
  String clCardLine(String state, String cpu, String mem);

  /// No description provided for @clCardDisk.
  ///
  /// In en, this message translates to:
  /// **'Used {size}'**
  String clCardDisk(String size);

  /// No description provided for @clCardLimit.
  ///
  /// In en, this message translates to:
  /// **'Storage limit {gb} GB'**
  String clCardLimit(String gb);

  /// No description provided for @clCardProxy.
  ///
  /// In en, this message translates to:
  /// **'Using app proxy'**
  String get clCardProxy;

  /// No description provided for @clCardProxyOf.
  ///
  /// In en, this message translates to:
  /// **'App proxy: {state}'**
  String clCardProxyOf(String state);

  /// No description provided for @clCardA14.
  ///
  /// In en, this message translates to:
  /// **'Android 14'**
  String get clCardA14;

  /// No description provided for @clCardEngine.
  ///
  /// In en, this message translates to:
  /// **'Unrecognized Android version for this instance'**
  String get clCardEngine;

  /// No description provided for @clCardKsu.
  ///
  /// In en, this message translates to:
  /// **'KernelSU enabled'**
  String get clCardKsu;

  /// No description provided for @clCardBare.
  ///
  /// In en, this message translates to:
  /// **'Running headless without window'**
  String get clCardBare;

  /// No description provided for @clCardBareBoot.
  ///
  /// In en, this message translates to:
  /// **'Starting headless'**
  String get clCardBareBoot;

  /// No description provided for @clCardBareWhy.
  ///
  /// In en, this message translates to:
  /// **'Start without showing emulator window'**
  String get clCardBareWhy;

  /// No description provided for @clCardAdb.
  ///
  /// In en, this message translates to:
  /// **'Copy ADB address {address} for scripts and tools'**
  String clCardAdb(String address);

  /// No description provided for @clCardBootOf.
  ///
  /// In en, this message translates to:
  /// **'Start “{name}”'**
  String clCardBootOf(String name);

  /// No description provided for @clCardViewOf.
  ///
  /// In en, this message translates to:
  /// **'View screen of “{name}”'**
  String clCardViewOf(String name);

  /// No description provided for @clCardSwap.
  ///
  /// In en, this message translates to:
  /// **'Switch to “{name}”, {state}'**
  String clCardSwap(String name, String state);

  /// No description provided for @clCardMoreOf.
  ///
  /// In en, this message translates to:
  /// **'Settings for “{name}”'**
  String clCardMoreOf(String name);

  /// No description provided for @clCardMoreOff.
  ///
  /// In en, this message translates to:
  /// **'Settings available after creation completes'**
  String get clCardMoreOff;

  /// No description provided for @clCardViewOff.
  ///
  /// In en, this message translates to:
  /// **'Start instance to view screen'**
  String get clCardViewOff;

  /// No description provided for @clCardFirst.
  ///
  /// In en, this message translates to:
  /// **'First start initializes Android (~1–2 minutes)'**
  String get clCardFirst;

  /// No description provided for @clCardOld.
  ///
  /// In en, this message translates to:
  /// **'From an early preview build and no longer supported or migratable. Create a new instance; open folder to back up files before deleting.'**
  String get clCardOld;

  /// No description provided for @clCardCant.
  ///
  /// In en, this message translates to:
  /// **'Unsupported in this version'**
  String get clCardCant;

  /// No description provided for @clCardHalf.
  ///
  /// In en, this message translates to:
  /// **'Creation interrupted on first start. Continue creating or delete this instance.'**
  String get clCardHalf;

  /// No description provided for @clCardLog.
  ///
  /// In en, this message translates to:
  /// **'Log: {path}'**
  String clCardLog(String path);

  /// No description provided for @clCardUnknown.
  ///
  /// In en, this message translates to:
  /// **'Unknown reason'**
  String get clCardUnknown;

  /// No description provided for @clCardDiag.
  ///
  /// In en, this message translates to:
  /// **'Diagnostics mode'**
  String get clCardDiag;

  /// No description provided for @clCardSoft.
  ///
  /// In en, this message translates to:
  /// **'GPU acceleration unavailable; games may stutter. Update GPU driver and restart.'**
  String get clCardSoft;

  /// No description provided for @clCardSoftSet.
  ///
  /// In en, this message translates to:
  /// **'Configured without GPU acceleration; games may stutter'**
  String get clCardSoftSet;

  /// No description provided for @clCardApps.
  ///
  /// In en, this message translates to:
  /// **'Show on card'**
  String get clCardApps;

  /// No description provided for @clCardAppMax.
  ///
  /// In en, this message translates to:
  /// **'Up to {n}'**
  String clCardAppMax(int n);

  /// No description provided for @clCardAppOut.
  ///
  /// In en, this message translates to:
  /// **'Not shown'**
  String get clCardAppOut;

  /// No description provided for @clCardAppFull.
  ///
  /// In en, this message translates to:
  /// **'Card slots full. Uncheck other apps or resize card larger.'**
  String get clCardAppFull;

  /// No description provided for @clCardAppOpen.
  ///
  /// In en, this message translates to:
  /// **'Opened “{app}” in “{name}”'**
  String clCardAppOpen(String name, String app);

  /// No description provided for @clCardAppBoot.
  ///
  /// In en, this message translates to:
  /// **'Starting; will open “{app}” when ready'**
  String clCardAppBoot(String app);

  /// No description provided for @clCardApkOff.
  ///
  /// In en, this message translates to:
  /// **'Start instance before installing apps'**
  String get clCardApkOff;

  /// No description provided for @clStagePreviewFps.
  ///
  /// In en, this message translates to:
  /// **'Preview FPS limit'**
  String get clStagePreviewFps;

  /// No description provided for @clStagePreviewFpsNote.
  ///
  /// In en, this message translates to:
  /// **'Preview FPS cap (actual rate depends on resolution and hardware; background uses 5 FPS)'**
  String get clStagePreviewFpsNote;

  /// No description provided for @clStageFpsCap.
  ///
  /// In en, this message translates to:
  /// **'Cap {n} FPS'**
  String clStageFpsCap(int n);

  /// No description provided for @clStageHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get clStageHome;

  /// No description provided for @clStageWaitingRotation.
  ///
  /// In en, this message translates to:
  /// **'Confirming screen orientation; try again shortly'**
  String get clStageWaitingRotation;

  /// No description provided for @clStageRecents.
  ///
  /// In en, this message translates to:
  /// **'Recents'**
  String get clStageRecents;

  /// No description provided for @clStageShot.
  ///
  /// In en, this message translates to:
  /// **'Screenshot'**
  String get clStageShot;

  /// No description provided for @clStageKeyboard.
  ///
  /// In en, this message translates to:
  /// **'On-screen keyboard'**
  String get clStageKeyboard;

  /// No description provided for @clStageTyping.
  ///
  /// In en, this message translates to:
  /// **'Type text to Android'**
  String get clStageTyping;

  /// No description provided for @clStageNoField.
  ///
  /// In en, this message translates to:
  /// **'Tap an input field on screen first'**
  String get clStageNoField;

  /// No description provided for @clStageUnsent.
  ///
  /// In en, this message translates to:
  /// **'Last text may not have been sent; check screen before continuing'**
  String get clStageUnsent;

  /// No description provided for @clStagePicture.
  ///
  /// In en, this message translates to:
  /// **'“{name}” screen'**
  String clStagePicture(String name);

  /// No description provided for @clStageWinTo.
  ///
  /// In en, this message translates to:
  /// **'Switched to “{name}” window'**
  String clStageWinTo(String name);

  /// No description provided for @clStageWinOpen.
  ///
  /// In en, this message translates to:
  /// **'Opened “{name}” window'**
  String clStageWinOpen(String name);

  /// No description provided for @clStageWinOff.
  ///
  /// In en, this message translates to:
  /// **'“{name}” moved to background'**
  String clStageWinOff(String name);

  /// No description provided for @clStageWinOffWhy.
  ///
  /// In en, this message translates to:
  /// **'Close emulator window while instance keeps running'**
  String get clStageWinOffWhy;

  /// No description provided for @clStageWinOnWhy.
  ///
  /// In en, this message translates to:
  /// **'Show emulator window without restarting'**
  String get clStageWinOnWhy;

  /// No description provided for @clStageShotOk.
  ///
  /// In en, this message translates to:
  /// **'Screenshot saved to Pictures folder'**
  String get clStageShotOk;

  /// No description provided for @clEmptyNone.
  ///
  /// In en, this message translates to:
  /// **'Create first instance'**
  String get clEmptyNone;

  /// No description provided for @clEmptyWhat.
  ///
  /// In en, this message translates to:
  /// **'Each instance works like a separate Android phone for its own apps and games'**
  String get clEmptyWhat;

  /// No description provided for @clEmptyBad.
  ///
  /// In en, this message translates to:
  /// **'Could not load instances'**
  String get clEmptyBad;

  /// No description provided for @clEmptyBadNote.
  ///
  /// In en, this message translates to:
  /// **'ModAVD background service did not respond; retry'**
  String get clEmptyBadNote;

  /// No description provided for @clStepBoot1.
  ///
  /// In en, this message translates to:
  /// **'Start emulator'**
  String get clStepBoot1;

  /// No description provided for @clStepBoot2.
  ///
  /// In en, this message translates to:
  /// **'Boot Android'**
  String get clStepBoot2;

  /// No description provided for @clStepBoot3.
  ///
  /// In en, this message translates to:
  /// **'Finish system setup'**
  String get clStepBoot3;

  /// No description provided for @clStepWait.
  ///
  /// In en, this message translates to:
  /// **'Queued to create'**
  String get clStepWait;

  /// No description provided for @clStepNew1.
  ///
  /// In en, this message translates to:
  /// **'Prepare storage'**
  String get clStepNew1;

  /// No description provided for @clStepNew2.
  ///
  /// In en, this message translates to:
  /// **'First start'**
  String get clStepNew2;

  /// No description provided for @clStepNew3.
  ///
  /// In en, this message translates to:
  /// **'Initialize system'**
  String get clStepNew3;

  /// No description provided for @clStepNew4.
  ///
  /// In en, this message translates to:
  /// **'Finish and shut down'**
  String get clStepNew4;

  /// No description provided for @clStepSend.
  ///
  /// In en, this message translates to:
  /// **'Transfer file'**
  String get clStepSend;

  /// No description provided for @clStepSetup.
  ///
  /// In en, this message translates to:
  /// **'Install'**
  String get clStepSetup;

  /// No description provided for @clStepPrep.
  ///
  /// In en, this message translates to:
  /// **'Prepare import'**
  String get clStepPrep;

  /// No description provided for @clStepCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy game data'**
  String get clStepCopy;

  /// No description provided for @clStepInstall.
  ///
  /// In en, this message translates to:
  /// **'Install app'**
  String get clStepInstall;

  /// No description provided for @clStepData.
  ///
  /// In en, this message translates to:
  /// **'Copy data'**
  String get clStepData;

  /// No description provided for @clStepRebuild.
  ///
  /// In en, this message translates to:
  /// **'Rebuild disk'**
  String get clStepRebuild;

  /// No description provided for @clStepTrim.
  ///
  /// In en, this message translates to:
  /// **'Reclaim space'**
  String get clStepTrim;

  /// No description provided for @clStepPack.
  ///
  /// In en, this message translates to:
  /// **'Compact storage'**
  String get clStepPack;

  /// No description provided for @clStepLast.
  ///
  /// In en, this message translates to:
  /// **'Finalize'**
  String get clStepLast;

  /// No description provided for @clStepGet.
  ///
  /// In en, this message translates to:
  /// **'Download'**
  String get clStepGet;

  /// No description provided for @clStepVerify.
  ///
  /// In en, this message translates to:
  /// **'Verify files'**
  String get clStepVerify;

  /// No description provided for @clStepUnzip.
  ///
  /// In en, this message translates to:
  /// **'Extract'**
  String get clStepUnzip;

  /// No description provided for @clStepReplace.
  ///
  /// In en, this message translates to:
  /// **'Update app'**
  String get clStepReplace;

  /// No description provided for @clArchiveOff.
  ///
  /// In en, this message translates to:
  /// **'Available when stopped'**
  String get clArchiveOff;

  /// No description provided for @clArchiveCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel import'**
  String get clArchiveCancel;

  /// No description provided for @clArchiveExported.
  ///
  /// In en, this message translates to:
  /// **'Exported {who}'**
  String clArchiveExported(String who);

  /// No description provided for @clArchivePath.
  ///
  /// In en, this message translates to:
  /// **'Backup file: {path}'**
  String clArchivePath(String path);

  /// No description provided for @clArchiveImported.
  ///
  /// In en, this message translates to:
  /// **'Imported as “{name}”'**
  String clArchiveImported(String name);

  /// No description provided for @clArchiveNote.
  ///
  /// In en, this message translates to:
  /// **'New instance stays stopped; start to verify games and logins'**
  String get clArchiveNote;

  /// No description provided for @clArchiveTitleExport.
  ///
  /// In en, this message translates to:
  /// **'Export {who}'**
  String clArchiveTitleExport(String who);

  /// No description provided for @clArchiveWarnShare.
  ///
  /// In en, this message translates to:
  /// **'Backup contains games and guest data (including logins); do not share publicly.'**
  String get clArchiveWarnShare;

  /// No description provided for @clArchiveWarnTrusted.
  ///
  /// In en, this message translates to:
  /// **'Only import trusted backups. Creates a new instance in a free slot without overwriting existing ones.'**
  String get clArchiveWarnTrusted;

  /// No description provided for @clArchiveImageNote.
  ///
  /// In en, this message translates to:
  /// **'Requires the same base system image; new instance stays stopped.'**
  String get clArchiveImageNote;

  /// No description provided for @clArchiveNewName.
  ///
  /// In en, this message translates to:
  /// **'New instance name (optional)'**
  String get clArchiveNewName;

  /// No description provided for @clArchivePathLabel.
  ///
  /// In en, this message translates to:
  /// **'Local .modavd path'**
  String get clArchivePathLabel;

  /// No description provided for @clArchiveSaveAs.
  ///
  /// In en, this message translates to:
  /// **'Save as…'**
  String get clArchiveSaveAs;

  /// No description provided for @clArchiveChooseFile.
  ///
  /// In en, this message translates to:
  /// **'Choose backup file…'**
  String get clArchiveChooseFile;

  /// No description provided for @clJobOf.
  ///
  /// In en, this message translates to:
  /// **'{name}: {job}'**
  String clJobOf(String name, String job);

  /// No description provided for @clJobExportInstance.
  ///
  /// In en, this message translates to:
  /// **'Export instance'**
  String get clJobExportInstance;

  /// No description provided for @clJobImportInstance.
  ///
  /// In en, this message translates to:
  /// **'Import instance'**
  String get clJobImportInstance;

  /// No description provided for @clJobImportGame.
  ///
  /// In en, this message translates to:
  /// **'Import game'**
  String get clJobImportGame;

  /// No description provided for @clJobInstall.
  ///
  /// In en, this message translates to:
  /// **'Install APK'**
  String get clJobInstall;

  /// No description provided for @clJobClone.
  ///
  /// In en, this message translates to:
  /// **'Clone instance'**
  String get clJobClone;

  /// No description provided for @clJobStart.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get clJobStart;

  /// No description provided for @clJobStop.
  ///
  /// In en, this message translates to:
  /// **'Shut down'**
  String get clJobStop;

  /// No description provided for @clJobCreate.
  ///
  /// In en, this message translates to:
  /// **'Create'**
  String get clJobCreate;

  /// No description provided for @clJobDiskCompact.
  ///
  /// In en, this message translates to:
  /// **'Free space'**
  String get clJobDiskCompact;

  /// No description provided for @clJobDiskReclaim.
  ///
  /// In en, this message translates to:
  /// **'Free space'**
  String get clJobDiskReclaim;

  /// No description provided for @clJobAppRoot.
  ///
  /// In en, this message translates to:
  /// **'Change app root access'**
  String get clJobAppRoot;

  /// No description provided for @clJobPlayInstall.
  ///
  /// In en, this message translates to:
  /// **'Install Play Store'**
  String get clJobPlayInstall;

  /// No description provided for @clJobPlayUninstall.
  ///
  /// In en, this message translates to:
  /// **'Uninstall Play Store'**
  String get clJobPlayUninstall;

  /// No description provided for @clJobPlayImport.
  ///
  /// In en, this message translates to:
  /// **'Import Play Store files'**
  String get clJobPlayImport;

  /// No description provided for @clJobKsuInstall.
  ///
  /// In en, this message translates to:
  /// **'Enable KernelSU'**
  String get clJobKsuInstall;

  /// No description provided for @clJobKsuUninstall.
  ///
  /// In en, this message translates to:
  /// **'Disable KernelSU'**
  String get clJobKsuUninstall;

  /// No description provided for @clJobKsuImport.
  ///
  /// In en, this message translates to:
  /// **'Import KernelSU files'**
  String get clJobKsuImport;

  /// No description provided for @clJobFramegenFetch.
  ///
  /// In en, this message translates to:
  /// **'Download frame generation'**
  String get clJobFramegenFetch;

  /// No description provided for @clJobKsuModInstall.
  ///
  /// In en, this message translates to:
  /// **'Install modules'**
  String get clJobKsuModInstall;

  /// No description provided for @clJobKsuModRemove.
  ///
  /// In en, this message translates to:
  /// **'Uninstall module'**
  String get clJobKsuModRemove;

  /// No description provided for @clJobBridgeRestore.
  ///
  /// In en, this message translates to:
  /// **'Restore execution bridge'**
  String get clJobBridgeRestore;

  /// No description provided for @clJobBridgeOff.
  ///
  /// In en, this message translates to:
  /// **'Disable execution bridge'**
  String get clJobBridgeOff;

  /// No description provided for @clJobGles32.
  ///
  /// In en, this message translates to:
  /// **'Change OpenGL ES version'**
  String get clJobGles32;

  /// No description provided for @clJobComponents.
  ///
  /// In en, this message translates to:
  /// **'Download components'**
  String get clJobComponents;

  /// No description provided for @clJobCollectInfo.
  ///
  /// In en, this message translates to:
  /// **'Export logs'**
  String get clJobCollectInfo;

  /// No description provided for @clJobUpdate.
  ///
  /// In en, this message translates to:
  /// **'Update ModAVD'**
  String get clJobUpdate;

  /// No description provided for @clDoingExportInstance.
  ///
  /// In en, this message translates to:
  /// **'Exporting instance'**
  String get clDoingExportInstance;

  /// No description provided for @clDoingImportInstance.
  ///
  /// In en, this message translates to:
  /// **'Importing instance'**
  String get clDoingImportInstance;

  /// No description provided for @clDoingImportGame.
  ///
  /// In en, this message translates to:
  /// **'Importing game'**
  String get clDoingImportGame;

  /// No description provided for @clDoingInstall.
  ///
  /// In en, this message translates to:
  /// **'Installing APK'**
  String get clDoingInstall;

  /// No description provided for @clDoingClone.
  ///
  /// In en, this message translates to:
  /// **'Cloning instance'**
  String get clDoingClone;

  /// No description provided for @clDoingDisk.
  ///
  /// In en, this message translates to:
  /// **'Freeing space'**
  String get clDoingDisk;

  /// No description provided for @clDoingAppRoot.
  ///
  /// In en, this message translates to:
  /// **'Changing app root access'**
  String get clDoingAppRoot;

  /// No description provided for @clDoingPlayInstall.
  ///
  /// In en, this message translates to:
  /// **'Installing Play Store'**
  String get clDoingPlayInstall;

  /// No description provided for @clDoingPlayUninstall.
  ///
  /// In en, this message translates to:
  /// **'Uninstalling Play Store'**
  String get clDoingPlayUninstall;

  /// No description provided for @clDoingKsuInstall.
  ///
  /// In en, this message translates to:
  /// **'Enabling KernelSU'**
  String get clDoingKsuInstall;

  /// No description provided for @clDoingKsuUninstall.
  ///
  /// In en, this message translates to:
  /// **'Disabling KernelSU'**
  String get clDoingKsuUninstall;

  /// No description provided for @clDoingKsuModInstall.
  ///
  /// In en, this message translates to:
  /// **'Installing modules'**
  String get clDoingKsuModInstall;

  /// No description provided for @clDoingKsuModRemove.
  ///
  /// In en, this message translates to:
  /// **'Uninstalling module'**
  String get clDoingKsuModRemove;

  /// No description provided for @clDoingBridgeRestore.
  ///
  /// In en, this message translates to:
  /// **'Restoring execution bridge'**
  String get clDoingBridgeRestore;

  /// No description provided for @clDoingBridgeOff.
  ///
  /// In en, this message translates to:
  /// **'Disabling execution bridge'**
  String get clDoingBridgeOff;

  /// No description provided for @clDoingLog.
  ///
  /// In en, this message translates to:
  /// **'Exporting logs'**
  String get clDoingLog;

  /// No description provided for @clDoingLogOther.
  ///
  /// In en, this message translates to:
  /// **'Exporting other logs; retry when finished'**
  String get clDoingLogOther;

  /// No description provided for @clDoingGles32.
  ///
  /// In en, this message translates to:
  /// **'Changing OpenGL ES version'**
  String get clDoingGles32;

  /// No description provided for @clPalTitle.
  ///
  /// In en, this message translates to:
  /// **'Color'**
  String get clPalTitle;

  /// No description provided for @clPalMore.
  ///
  /// In en, this message translates to:
  /// **'More colors'**
  String get clPalMore;

  /// No description provided for @clPalCoral.
  ///
  /// In en, this message translates to:
  /// **'Coral'**
  String get clPalCoral;

  /// No description provided for @clPalAmber.
  ///
  /// In en, this message translates to:
  /// **'Amber'**
  String get clPalAmber;

  /// No description provided for @clPalPine.
  ///
  /// In en, this message translates to:
  /// **'Pine'**
  String get clPalPine;

  /// No description provided for @clPalLake.
  ///
  /// In en, this message translates to:
  /// **'Lake'**
  String get clPalLake;

  /// No description provided for @clPalSea.
  ///
  /// In en, this message translates to:
  /// **'Sea'**
  String get clPalSea;

  /// No description provided for @clPalWist.
  ///
  /// In en, this message translates to:
  /// **'Wisteria'**
  String get clPalWist;

  /// No description provided for @clPalSakura.
  ///
  /// In en, this message translates to:
  /// **'Sakura'**
  String get clPalSakura;

  /// No description provided for @clPalGraphite.
  ///
  /// In en, this message translates to:
  /// **'Graphite'**
  String get clPalGraphite;

  /// No description provided for @clPalOwn.
  ///
  /// In en, this message translates to:
  /// **'Custom'**
  String get clPalOwn;

  /// No description provided for @clPalVivid.
  ///
  /// In en, this message translates to:
  /// **'Vivid #{n}'**
  String clPalVivid(int n);

  /// No description provided for @clPalSoft.
  ///
  /// In en, this message translates to:
  /// **'Soft #{n}'**
  String clPalSoft(int n);

  /// No description provided for @clPalPlain.
  ///
  /// In en, this message translates to:
  /// **'Muted #{n}'**
  String clPalPlain(int n);

  /// No description provided for @clPalCode.
  ///
  /// In en, this message translates to:
  /// **'Hex code'**
  String get clPalCode;

  /// No description provided for @clStripLinking.
  ///
  /// In en, this message translates to:
  /// **'Reconnecting'**
  String get clStripLinking;

  /// No description provided for @clStripDead.
  ///
  /// In en, this message translates to:
  /// **'ModAVD background service unresponsive'**
  String get clStripDead;

  /// No description provided for @clStripLost.
  ///
  /// In en, this message translates to:
  /// **'Connection lost'**
  String get clStripLost;

  /// No description provided for @clStripLostDo.
  ///
  /// In en, this message translates to:
  /// **'Close window and reopen ModAVD'**
  String get clStripLostDo;

  /// No description provided for @clStripStale.
  ///
  /// In en, this message translates to:
  /// **'Showing screen and status from before disconnect'**
  String get clStripStale;

  /// No description provided for @clStripStaleOff.
  ///
  /// In en, this message translates to:
  /// **'Lost connection to ModAVD background service; showing prior state'**
  String get clStripStaleOff;

  /// No description provided for @clStripComp.
  ///
  /// In en, this message translates to:
  /// **'Missing components'**
  String get clStripComp;

  /// No description provided for @clStripCompCant.
  ///
  /// In en, this message translates to:
  /// **'Cannot create or start instances'**
  String get clStripCompCant;

  /// No description provided for @clStripCompWhy.
  ///
  /// In en, this message translates to:
  /// **'Download to create and start instances'**
  String get clStripCompWhy;

  /// No description provided for @clStripCompImage.
  ///
  /// In en, this message translates to:
  /// **'Download system image (2.2 GB) to create and start'**
  String get clStripCompImage;

  /// No description provided for @clStripCompVirt.
  ///
  /// In en, this message translates to:
  /// **'Hardware virtualization is also off; see Components for steps'**
  String get clStripCompVirt;

  /// No description provided for @clStripNoVirt.
  ///
  /// In en, this message translates to:
  /// **'Hardware virtualization is off'**
  String get clStripNoVirt;

  /// No description provided for @clStripVirtWhy.
  ///
  /// In en, this message translates to:
  /// **'Enable virtualization first; see Components for steps'**
  String get clStripVirtWhy;

  /// No description provided for @clStripNotReady.
  ///
  /// In en, this message translates to:
  /// **'Cannot start right now'**
  String get clStripNotReady;

  /// No description provided for @clStripCant.
  ///
  /// In en, this message translates to:
  /// **'Cannot start'**
  String get clStripCant;

  /// No description provided for @clStripCantTail.
  ///
  /// In en, this message translates to:
  /// **', cannot start'**
  String get clStripCantTail;

  /// No description provided for @clStripBridge.
  ///
  /// In en, this message translates to:
  /// **'Execution bridge update failed. Restore previous version to start; apps and data are safe.'**
  String get clStripBridge;

  /// No description provided for @clStripBridgeNext.
  ///
  /// In en, this message translates to:
  /// **'Execution bridge update failed. Disable to use built-in version; apps and data are safe. Reinstalling requires command line.'**
  String get clStripBridgeNext;

  /// No description provided for @clStripMemTail.
  ///
  /// In en, this message translates to:
  /// **', low memory'**
  String get clStripMemTail;

  /// No description provided for @clStripMemWhy.
  ///
  /// In en, this message translates to:
  /// **'Not enough free host memory. Close other apps or lower memory in settings.'**
  String get clStripMemWhy;

  /// No description provided for @clStripSlowUp.
  ///
  /// In en, this message translates to:
  /// **'Android boot timed out while emulator is still running. Retry or shut down and restart.'**
  String get clStripSlowUp;

  /// No description provided for @clStripDriverWithHave.
  ///
  /// In en, this message translates to:
  /// **'GPU driver outdated ({have}); requires {need}+. Update {gpu} driver and reboot PC.'**
  String clStripDriverWithHave(String gpu, String have, String need);

  /// No description provided for @clStripDriverNoHave.
  ///
  /// In en, this message translates to:
  /// **'GPU driver outdated; requires {need}+. Update {gpu} driver and reboot PC.'**
  String clStripDriverNoHave(String gpu, String need);

  /// No description provided for @clStripCard.
  ///
  /// In en, this message translates to:
  /// **'GPU {gpu} is too old. Upgrade GPU or switch to software rendering (see FAQ).'**
  String clStripCard(String gpu);

  /// No description provided for @clStripDenied.
  ///
  /// In en, this message translates to:
  /// **'Windows denied VM start (often due to anti-cheat games). Close that game or check security software.'**
  String get clStripDenied;

  /// No description provided for @clStripLogTip.
  ///
  /// In en, this message translates to:
  /// **'Ensure free disk space and retry; export logs if it persists'**
  String get clStripLogTip;

  /// No description provided for @clStripHalfMem.
  ///
  /// In en, this message translates to:
  /// **'Insufficient memory during first start. Close other apps and continue creation.'**
  String get clStripHalfMem;

  /// No description provided for @clStripGetBad.
  ///
  /// In en, this message translates to:
  /// **'Download incomplete'**
  String get clStripGetBad;

  /// No description provided for @clStripGetOn.
  ///
  /// In en, this message translates to:
  /// **'Continue download'**
  String get clStripGetOn;

  /// No description provided for @clStripApkBad.
  ///
  /// In en, this message translates to:
  /// **'Install failed'**
  String get clStripApkBad;

  /// No description provided for @clStripBad.
  ///
  /// In en, this message translates to:
  /// **'Operation failed'**
  String get clStripBad;

  /// No description provided for @clStripNoInst.
  ///
  /// In en, this message translates to:
  /// **'Create failed'**
  String get clStripNoInst;

  /// No description provided for @clStripStuck.
  ///
  /// In en, this message translates to:
  /// **'May be unresponsive'**
  String get clStripStuck;

  /// No description provided for @clStripStuckWhy.
  ///
  /// In en, this message translates to:
  /// **'Android stopped responding. Keep waiting, or force stop (may lose recent seconds).'**
  String get clStripStuckWhy;

  /// No description provided for @clStripStuckWait.
  ///
  /// In en, this message translates to:
  /// **'Android stopped responding; keep waiting'**
  String get clStripStuckWait;

  /// No description provided for @clStripWait.
  ///
  /// In en, this message translates to:
  /// **'Keep waiting'**
  String get clStripWait;

  /// No description provided for @clStripSoft.
  ///
  /// In en, this message translates to:
  /// **'No GPU acceleration'**
  String get clStripSoft;

  /// No description provided for @clStripSoftTail.
  ///
  /// In en, this message translates to:
  /// **', games may stutter'**
  String get clStripSoftTail;

  /// No description provided for @clStripSoftWhy.
  ///
  /// In en, this message translates to:
  /// **'GPU acceleration unavailable. Update GPU driver and restart instance.'**
  String get clStripSoftWhy;

  /// No description provided for @clStripUsage.
  ///
  /// In en, this message translates to:
  /// **'Check usage'**
  String get clStripUsage;

  /// No description provided for @clStripDriveUp.
  ///
  /// In en, this message translates to:
  /// **'{drive}: drive is full; operation stopped. Free space on {drive}: and retry.'**
  String clStripDriveUp(String drive);

  /// No description provided for @clStripDiskUp.
  ///
  /// In en, this message translates to:
  /// **'Disk is full; operation stopped. Free disk space and retry.'**
  String get clStripDiskUp;

  /// No description provided for @clStripGroupStarting.
  ///
  /// In en, this message translates to:
  /// **'{n} starting'**
  String clStripGroupStarting(int n);

  /// No description provided for @clStripGroupCreating.
  ///
  /// In en, this message translates to:
  /// **'{n} creating'**
  String clStripGroupCreating(int n);

  /// No description provided for @clStripGroupStopping.
  ///
  /// In en, this message translates to:
  /// **'{n} shutting down'**
  String clStripGroupStopping(int n);

  /// No description provided for @clStripSoon.
  ///
  /// In en, this message translates to:
  /// **'{n} shutting down soon'**
  String clStripSoon(int n);

  /// No description provided for @clStripVerbStarting.
  ///
  /// In en, this message translates to:
  /// **'Starting'**
  String get clStripVerbStarting;

  /// No description provided for @clStripVerbCreating.
  ///
  /// In en, this message translates to:
  /// **'Creating'**
  String get clStripVerbCreating;

  /// No description provided for @clStripVerbStopping.
  ///
  /// In en, this message translates to:
  /// **'Shutting down'**
  String get clStripVerbStopping;

  /// No description provided for @clStripRunning.
  ///
  /// In en, this message translates to:
  /// **'{n} running'**
  String clStripRunning(int n);

  /// No description provided for @clStripAllOff.
  ///
  /// In en, this message translates to:
  /// **'All stopped'**
  String get clStripAllOff;

  /// No description provided for @clStripRam.
  ///
  /// In en, this message translates to:
  /// **'Memory {used} / {total} GB'**
  String clStripRam(String used, String total);

  /// No description provided for @clStripRest.
  ///
  /// In en, this message translates to:
  /// **'{n} more'**
  String clStripRest(int n);

  /// No description provided for @clStripRestBad.
  ///
  /// In en, this message translates to:
  /// **'{n} more to review'**
  String clStripRestBad(int n);

  /// No description provided for @clAdviceLogsSlow.
  ///
  /// In en, this message translates to:
  /// **'Android boot timed out. Start again; if it fails, export logs and report feedback.'**
  String get clAdviceLogsSlow;

  /// No description provided for @clAdviceLogsQuit.
  ///
  /// In en, this message translates to:
  /// **'Emulator exited unexpectedly. Start again; if it fails, export logs and report feedback.'**
  String get clAdviceLogsQuit;

  /// No description provided for @clAdviceLogsHalfSlow.
  ///
  /// In en, this message translates to:
  /// **'Android boot timed out. Continue create; if it fails, export logs and report feedback.'**
  String get clAdviceLogsHalfSlow;

  /// No description provided for @clAdviceLogsHalfQuit.
  ///
  /// In en, this message translates to:
  /// **'Emulator exited unexpectedly. Continue create; if it fails, export logs and report feedback.'**
  String get clAdviceLogsHalfQuit;

  /// No description provided for @clAdviceLogsUnknown.
  ///
  /// In en, this message translates to:
  /// **'Retry; if it still fails, export logs and report feedback'**
  String get clAdviceLogsUnknown;

  /// No description provided for @clAdviceNoneSlow.
  ///
  /// In en, this message translates to:
  /// **'Android boot timed out. Start again; if it fails, report feedback.'**
  String get clAdviceNoneSlow;

  /// No description provided for @clAdviceNoneQuit.
  ///
  /// In en, this message translates to:
  /// **'Emulator exited unexpectedly. Start again; if it fails, report feedback.'**
  String get clAdviceNoneQuit;

  /// No description provided for @clAdviceNoneHalfSlow.
  ///
  /// In en, this message translates to:
  /// **'Android boot timed out. Continue create; if it fails, report feedback.'**
  String get clAdviceNoneHalfSlow;

  /// No description provided for @clAdviceNoneHalfQuit.
  ///
  /// In en, this message translates to:
  /// **'Emulator exited unexpectedly. Continue create; if it fails, report feedback.'**
  String get clAdviceNoneHalfQuit;

  /// No description provided for @clAdviceNoneUnknown.
  ///
  /// In en, this message translates to:
  /// **'Retry; if it still fails, report feedback'**
  String get clAdviceNoneUnknown;

  /// No description provided for @clBatchCreateKeeps.
  ///
  /// In en, this message translates to:
  /// **'Completed instances are kept; queued ones will not start'**
  String get clBatchCreateKeeps;

  /// No description provided for @clBatchCreateStopping.
  ///
  /// In en, this message translates to:
  /// **'Canceling'**
  String get clBatchCreateStopping;

  /// No description provided for @clBatchCreateReading.
  ///
  /// In en, this message translates to:
  /// **'Loading batch details'**
  String get clBatchCreateReading;

  /// No description provided for @clBatchCreateUnread.
  ///
  /// In en, this message translates to:
  /// **'Could not load batch details'**
  String get clBatchCreateUnread;

  /// No description provided for @clBatchCreateOver.
  ///
  /// In en, this message translates to:
  /// **'Batch creation finished'**
  String get clBatchCreateOver;

  /// No description provided for @clBatchCreateDone.
  ///
  /// In en, this message translates to:
  /// **'{n} completed'**
  String clBatchCreateDone(int n);

  /// No description provided for @clBatchCreateCanceled.
  ///
  /// In en, this message translates to:
  /// **'{n} canceled'**
  String clBatchCreateCanceled(int n);

  /// No description provided for @clBatchCreateSkipped.
  ///
  /// In en, this message translates to:
  /// **'{n} not started'**
  String clBatchCreateSkipped(int n);

  /// No description provided for @clBatchCreateFailed.
  ///
  /// In en, this message translates to:
  /// **'{n} failed'**
  String clBatchCreateFailed(int n);

  /// No description provided for @clApkSigned.
  ///
  /// In en, this message translates to:
  /// **'Incompatible signature with installed app. Uninstall the app inside the instance first (its data will be deleted), then install again.'**
  String get clApkSigned;

  /// No description provided for @clApkOlder.
  ///
  /// In en, this message translates to:
  /// **'A newer version is already installed. Uninstall it inside the instance first (its data will be deleted), then install again.'**
  String get clApkOlder;

  /// No description provided for @clApkBroken.
  ///
  /// In en, this message translates to:
  /// **'APK file is incomplete or corrupted. Download again and retry.'**
  String get clApkBroken;

  /// No description provided for @clApkAndroid.
  ///
  /// In en, this message translates to:
  /// **'This app does not support Android {v}; choose another version.'**
  String clApkAndroid(int v);

  /// No description provided for @clApkRoom.
  ///
  /// In en, this message translates to:
  /// **'Insufficient storage in this instance. Uninstall unneeded apps and retry.'**
  String get clApkRoom;

  /// No description provided for @clRefusedUnknownFile.
  ///
  /// In en, this message translates to:
  /// **'Select official Google image zip x86_64-34_r14.zip or the 5 extracted files'**
  String get clRefusedUnknownFile;

  /// No description provided for @clRefusedMismatch.
  ///
  /// In en, this message translates to:
  /// **'Files do not match Google\'s release (incomplete or modified). Redownload and retry.'**
  String get clRefusedMismatch;

  /// No description provided for @clRefusedIncomplete.
  ///
  /// In en, this message translates to:
  /// **'Select all 5 files together or just the image zip archive'**
  String get clRefusedIncomplete;

  /// No description provided for @clLowOwn.
  ///
  /// In en, this message translates to:
  /// **'Only {n} GB storage left'**
  String clLowOwn(String n);

  /// No description provided for @clLowSoon.
  ///
  /// In en, this message translates to:
  /// **'Storage capacity will auto-expand on next start'**
  String get clLowSoon;

  /// No description provided for @clLowMore.
  ///
  /// In en, this message translates to:
  /// **'Once full, apps cannot save data. Increase limit in settings or remove unused apps.'**
  String get clLowMore;

  /// No description provided for @clLowFull.
  ///
  /// In en, this message translates to:
  /// **'Once full, apps cannot save data. Remove unused apps and games.'**
  String get clLowFull;

  /// No description provided for @clLowDrive.
  ///
  /// In en, this message translates to:
  /// **'Only {n} GB free on {drive}:'**
  String clLowDrive(String drive, String n);

  /// No description provided for @clLowDriveWhy.
  ///
  /// In en, this message translates to:
  /// **'When {drive}: is full, instances cannot save data. Free space on {drive}:.'**
  String clLowDriveWhy(String drive);

  /// No description provided for @clLowDisk.
  ///
  /// In en, this message translates to:
  /// **'Only {n} GB free on disk'**
  String clLowDisk(String n);

  /// No description provided for @clLowDiskWhy.
  ///
  /// In en, this message translates to:
  /// **'When disk is full, instances cannot save data. Free disk space.'**
  String get clLowDiskWhy;

  /// No description provided for @clCompChecking.
  ///
  /// In en, this message translates to:
  /// **'Checking'**
  String get clCompChecking;

  /// No description provided for @clCompOk.
  ///
  /// In en, this message translates to:
  /// **'Components ready'**
  String get clCompOk;

  /// No description provided for @clCompCant.
  ///
  /// In en, this message translates to:
  /// **'Cannot start right now'**
  String get clCompCant;

  /// No description provided for @clCompBad.
  ///
  /// In en, this message translates to:
  /// **'Check failed'**
  String get clCompBad;

  /// No description provided for @clCompMissing.
  ///
  /// In en, this message translates to:
  /// **'Missing {names}'**
  String clCompMissing(String names);

  /// No description provided for @clCompFailed.
  ///
  /// In en, this message translates to:
  /// **'“{name}” check failed'**
  String clCompFailed(String name);

  /// No description provided for @clCompHow.
  ///
  /// In en, this message translates to:
  /// **'How to fix'**
  String get clCompHow;

  /// No description provided for @clCompWay1.
  ///
  /// In en, this message translates to:
  /// **'Open Windows Features, check “Windows Hypervisor Platform”, and click OK'**
  String get clCompWay1;

  /// No description provided for @clCompWay2.
  ///
  /// In en, this message translates to:
  /// **'Restart PC, then click Recheck'**
  String get clCompWay2;

  /// No description provided for @clCompBios.
  ///
  /// In en, this message translates to:
  /// **'If it still fails, enable virtualization (Intel VT-x or AMD SVM) in BIOS/UEFI.'**
  String get clCompBios;

  /// No description provided for @clCompOpened.
  ///
  /// In en, this message translates to:
  /// **'Opened Windows Features'**
  String get clCompOpened;

  /// No description provided for @clCompGet.
  ///
  /// In en, this message translates to:
  /// **'Total {size}; accept license before downloading'**
  String clCompGet(String size);

  /// No description provided for @clCompMirror.
  ///
  /// In en, this message translates to:
  /// **'Change download source'**
  String get clCompMirror;

  /// No description provided for @clCompPass.
  ///
  /// In en, this message translates to:
  /// **'All {n} checks passed'**
  String clCompPass(int n);

  /// No description provided for @clCompRest.
  ///
  /// In en, this message translates to:
  /// **'Remaining {n} checks passed'**
  String clCompRest(int n);

  /// No description provided for @clCompItemPath.
  ///
  /// In en, this message translates to:
  /// **'Install folder'**
  String get clCompItemPath;

  /// No description provided for @clCompItemComponents.
  ///
  /// In en, this message translates to:
  /// **'Components'**
  String get clCompItemComponents;

  /// No description provided for @clCompItemEmulator.
  ///
  /// In en, this message translates to:
  /// **'Emulator'**
  String get clCompItemEmulator;

  /// No description provided for @clCompItemAcceleration.
  ///
  /// In en, this message translates to:
  /// **'Hardware virtualization'**
  String get clCompItemAcceleration;

  /// No description provided for @clCompItemVulkan.
  ///
  /// In en, this message translates to:
  /// **'Graphics'**
  String get clCompItemVulkan;

  /// No description provided for @clCompItemDisk.
  ///
  /// In en, this message translates to:
  /// **'Disk'**
  String get clCompItemDisk;

  /// No description provided for @clCompItemClock.
  ///
  /// In en, this message translates to:
  /// **'System clock'**
  String get clCompItemClock;

  /// No description provided for @clCompCan.
  ///
  /// In en, this message translates to:
  /// **'Available'**
  String get clCompCan;

  /// No description provided for @clCompFull.
  ///
  /// In en, this message translates to:
  /// **'Complete'**
  String get clCompFull;

  /// No description provided for @clCompLeft.
  ///
  /// In en, this message translates to:
  /// **'{n} GB free on {drive}:'**
  String clCompLeft(String drive, String n);

  /// No description provided for @clCompNeed.
  ///
  /// In en, this message translates to:
  /// **'Required components'**
  String get clCompNeed;

  /// No description provided for @clCompPartTools.
  ///
  /// In en, this message translates to:
  /// **'ADB tools'**
  String get clCompPartTools;

  /// No description provided for @clCompPartEmulator.
  ///
  /// In en, this message translates to:
  /// **'Emulator'**
  String get clCompPartEmulator;

  /// No description provided for @clCompPartImage.
  ///
  /// In en, this message translates to:
  /// **'System image'**
  String get clCompPartImage;

  /// No description provided for @clCompPartClassicImage.
  ///
  /// In en, this message translates to:
  /// **'Android 14 system image'**
  String get clCompPartClassicImage;

  /// No description provided for @clCompGetting.
  ///
  /// In en, this message translates to:
  /// **'Downloading'**
  String get clCompGetting;

  /// No description provided for @clCompNo.
  ///
  /// In en, this message translates to:
  /// **'Not downloaded'**
  String get clCompNo;

  /// No description provided for @clCompLater.
  ///
  /// In en, this message translates to:
  /// **'Required for new instances'**
  String get clCompLater;

  /// No description provided for @clCompOpt.
  ///
  /// In en, this message translates to:
  /// **'Optional components'**
  String get clCompOpt;

  /// No description provided for @clCompOptBad.
  ///
  /// In en, this message translates to:
  /// **'Could not load optional components'**
  String get clCompOptBad;

  /// No description provided for @clCompOwnLauncherName.
  ///
  /// In en, this message translates to:
  /// **'Light launcher'**
  String get clCompOwnLauncherName;

  /// No description provided for @clCompOwnLauncherDesc.
  ///
  /// In en, this message translates to:
  /// **'Lower-overhead home screen'**
  String get clCompOwnLauncherDesc;

  /// No description provided for @clCompOwnImeName.
  ///
  /// In en, this message translates to:
  /// **'PC input method'**
  String get clCompOwnImeName;

  /// No description provided for @clCompOwnImeDesc.
  ///
  /// In en, this message translates to:
  /// **'Type into Android using your PC IME'**
  String get clCompOwnImeDesc;

  /// No description provided for @clCompOwnInstallerName.
  ///
  /// In en, this message translates to:
  /// **'App installer'**
  String get clCompOwnInstallerName;

  /// No description provided for @clCompOwnInstallerDesc.
  ///
  /// In en, this message translates to:
  /// **'Install and uninstall apps using InstallerX'**
  String get clCompOwnInstallerDesc;

  /// No description provided for @clCompUsed.
  ///
  /// In en, this message translates to:
  /// **'Used by {n} {n, plural, one{instance} other{instances}}'**
  String clCompUsed(int n);

  /// No description provided for @clCompUnused.
  ///
  /// In en, this message translates to:
  /// **'Not used by any instance'**
  String get clCompUnused;

  /// No description provided for @clCompA14.
  ///
  /// In en, this message translates to:
  /// **'Android 14 instances only'**
  String get clCompA14;

  /// No description provided for @clCompFramesFsr.
  ///
  /// In en, this message translates to:
  /// **'For frame generation (Beta)'**
  String get clCompFramesFsr;

  /// No description provided for @clCompFramesXess.
  ///
  /// In en, this message translates to:
  /// **'For frame generation (Beta)'**
  String get clCompFramesXess;

  /// No description provided for @clCompFramesDlss.
  ///
  /// In en, this message translates to:
  /// **'For frame generation (Beta); requires NVIDIA RTX 40 series or newer'**
  String get clCompFramesDlss;

  /// No description provided for @clCompFramesFrom.
  ///
  /// In en, this message translates to:
  /// **'Total {size}, downloaded from official vendor release'**
  String clCompFramesFrom(String size);

  /// No description provided for @clCompFramesDrop.
  ///
  /// In en, this message translates to:
  /// **'After uninstalling, instances set to {name} stop frame generation. You can redownload anytime.'**
  String clCompFramesDrop(String name);

  /// No description provided for @clCompFramesGone.
  ///
  /// In en, this message translates to:
  /// **'Uninstalled {name}'**
  String clCompFramesGone(String name);

  /// No description provided for @clCompFile.
  ///
  /// In en, this message translates to:
  /// **'Choose files…'**
  String get clCompFile;

  /// No description provided for @clCompDown.
  ///
  /// In en, this message translates to:
  /// **'Download'**
  String get clCompDown;

  /// No description provided for @clCompFiles.
  ///
  /// In en, this message translates to:
  /// **'Required files'**
  String get clCompFiles;

  /// No description provided for @clCompPack.
  ///
  /// In en, this message translates to:
  /// **'Select image archive {file} or the extracted files below'**
  String clCompPack(String file);

  /// No description provided for @clCompKernel.
  ///
  /// In en, this message translates to:
  /// **'KernelSU module must match kernel {version}'**
  String clCompKernel(String version);

  /// No description provided for @clCompOfficial.
  ///
  /// In en, this message translates to:
  /// **'Kernel module matches official release'**
  String get clCompOfficial;

  /// No description provided for @clCompTrusted.
  ///
  /// In en, this message translates to:
  /// **'Kernel module verified against local checksum only'**
  String get clCompTrusted;

  /// No description provided for @clCompUnreleased.
  ///
  /// In en, this message translates to:
  /// **'KernelSU component not released yet'**
  String get clCompUnreleased;

  /// No description provided for @clCompSending.
  ///
  /// In en, this message translates to:
  /// **'Transferring {n} {n, plural, one{file} other{files}} ({size})'**
  String clCompSending(int n, String size);

  /// No description provided for @clCompWait.
  ///
  /// In en, this message translates to:
  /// **'Downloading or importing components; retry when done'**
  String get clCompWait;

  /// No description provided for @clCompTooMany.
  ///
  /// In en, this message translates to:
  /// **'Select at most {n} files at once'**
  String clCompTooMany(int n);

  /// No description provided for @clCompEmpty.
  ///
  /// In en, this message translates to:
  /// **'“{name}” is empty; choose another file'**
  String clCompEmpty(String name);

  /// No description provided for @clCompAgain.
  ///
  /// In en, this message translates to:
  /// **'Recheck'**
  String get clCompAgain;

  /// No description provided for @clLicSrc.
  ///
  /// In en, this message translates to:
  /// **'Download source'**
  String get clLicSrc;

  /// No description provided for @clLicAuto.
  ///
  /// In en, this message translates to:
  /// **'Auto'**
  String get clLicAuto;

  /// No description provided for @clLicCn.
  ///
  /// In en, this message translates to:
  /// **'Google China'**
  String get clLicCn;

  /// No description provided for @clLicTx.
  ///
  /// In en, this message translates to:
  /// **'Tencent'**
  String get clLicTx;

  /// No description provided for @clLicOwn.
  ///
  /// In en, this message translates to:
  /// **'Custom'**
  String get clLicOwn;

  /// No description provided for @clLicUrl.
  ///
  /// In en, this message translates to:
  /// **'Download URL'**
  String get clLicUrl;

  /// No description provided for @clLicMany.
  ///
  /// In en, this message translates to:
  /// **'Multiple URLs can be separated by commas'**
  String get clLicMany;

  /// No description provided for @clLicWait.
  ///
  /// In en, this message translates to:
  /// **'License text will appear after entering a URL'**
  String get clLicWait;

  /// No description provided for @clLicIng.
  ///
  /// In en, this message translates to:
  /// **'Loading license from “{name}”'**
  String clLicIng(String name);

  /// No description provided for @clLicIngAuto.
  ///
  /// In en, this message translates to:
  /// **'Loading license'**
  String get clLicIngAuto;

  /// No description provided for @clLicBad.
  ///
  /// In en, this message translates to:
  /// **'Could not load license'**
  String get clLicBad;

  /// No description provided for @clLicBadNote.
  ///
  /// In en, this message translates to:
  /// **'Switch download source or retry later'**
  String get clLicBadNote;

  /// No description provided for @clLicFrom.
  ///
  /// In en, this message translates to:
  /// **'From “{source}”'**
  String clLicFrom(String source);

  /// No description provided for @clLicText.
  ///
  /// In en, this message translates to:
  /// **'Full license text'**
  String get clLicText;

  /// No description provided for @clLicShop.
  ///
  /// In en, this message translates to:
  /// **'Also download Play Store files'**
  String get clLicShop;

  /// No description provided for @clLicNo.
  ///
  /// In en, this message translates to:
  /// **'Decline'**
  String get clLicNo;

  /// No description provided for @clLicYes.
  ///
  /// In en, this message translates to:
  /// **'Agree and download'**
  String get clLicYes;

  /// No description provided for @clLicRefused.
  ///
  /// In en, this message translates to:
  /// **'Could not start download'**
  String get clLicRefused;

  /// No description provided for @clLicVendor.
  ///
  /// In en, this message translates to:
  /// **'Check network or retry later'**
  String get clLicVendor;

  /// No description provided for @clFeedCollect.
  ///
  /// In en, this message translates to:
  /// **'Collect logs'**
  String get clFeedCollect;

  /// No description provided for @clFeedBefore.
  ///
  /// In en, this message translates to:
  /// **'Logs stay on this PC and are never uploaded automatically'**
  String get clFeedBefore;

  /// No description provided for @clFeedLocal.
  ///
  /// In en, this message translates to:
  /// **'Saved to Desktop (never uploaded automatically). Attach to feedback and review personal info before sharing publicly.'**
  String get clFeedLocal;

  /// No description provided for @clFeedLocalAt.
  ///
  /// In en, this message translates to:
  /// **'Saved to “{folder}” (never uploaded automatically). Attach to feedback and review personal info first.'**
  String clFeedLocalAt(String folder);

  /// No description provided for @clFeedBig.
  ///
  /// In en, this message translates to:
  /// **'Exceeds GitHub 25 MB limit. Uncheck some instances under Included instances and export again.'**
  String get clFeedBig;

  /// No description provided for @clFeedBad.
  ///
  /// In en, this message translates to:
  /// **'Export failed'**
  String get clFeedBad;

  /// No description provided for @clFeedAgain.
  ///
  /// In en, this message translates to:
  /// **'Export again'**
  String get clFeedAgain;

  /// No description provided for @clFeedInside.
  ///
  /// In en, this message translates to:
  /// **'Contents and privacy note'**
  String get clFeedInside;

  /// No description provided for @clFeedLeft.
  ///
  /// In en, this message translates to:
  /// **'{n} items could not be collected; see summary.txt inside'**
  String clFeedLeft(int n);

  /// No description provided for @clFeedNoMas.
  ///
  /// In en, this message translates to:
  /// **'AUTO-MAS not found. If used, attach logs from its debug folder separately.'**
  String get clFeedNoMas;

  /// No description provided for @clFeedWhich.
  ///
  /// In en, this message translates to:
  /// **'Included instances'**
  String get clFeedWhich;

  /// No description provided for @clFeedAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get clFeedAll;

  /// No description provided for @clFeedNone.
  ///
  /// In en, this message translates to:
  /// **'No instances'**
  String get clFeedNone;

  /// No description provided for @clFeedNoList.
  ///
  /// In en, this message translates to:
  /// **'Could not load instance list; export will omit instances'**
  String get clFeedNoList;

  /// No description provided for @clFeedFull.
  ///
  /// In en, this message translates to:
  /// **'Full system report'**
  String get clFeedFull;

  /// No description provided for @clFeedFullNote.
  ///
  /// In en, this message translates to:
  /// **'Larger file containing more diagnostic info'**
  String get clFeedFullNote;

  /// No description provided for @clFeedFullNeed.
  ///
  /// In en, this message translates to:
  /// **'Available when at least 1 instance is running'**
  String get clFeedFullNeed;

  /// No description provided for @clFeedFullPick.
  ///
  /// In en, this message translates to:
  /// **'Include at least 1 running instance to enable'**
  String get clFeedFullPick;

  /// No description provided for @clFeedCfg.
  ///
  /// In en, this message translates to:
  /// **'Copy config info'**
  String get clFeedCfg;

  /// No description provided for @clFeedDir.
  ///
  /// In en, this message translates to:
  /// **'Open log folder'**
  String get clFeedDir;

  /// No description provided for @clFeedCopied.
  ///
  /// In en, this message translates to:
  /// **'Copied'**
  String get clFeedCopied;

  /// No description provided for @clFeedUncopied.
  ///
  /// In en, this message translates to:
  /// **'Could not copy automatically; select text below to copy'**
  String get clFeedUncopied;

  /// No description provided for @clFeedHow.
  ///
  /// In en, this message translates to:
  /// **'Feedback guide'**
  String get clFeedHow;

  /// No description provided for @clFeedHis.
  ///
  /// In en, this message translates to:
  /// **'Activity history'**
  String get clFeedHis;

  /// No description provided for @clFeedEmpty.
  ///
  /// In en, this message translates to:
  /// **'No records'**
  String get clFeedEmpty;

  /// No description provided for @clFeedMore.
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get clFeedMore;

  /// No description provided for @clFeedNow.
  ///
  /// In en, this message translates to:
  /// **'Just now'**
  String get clFeedNow;

  /// No description provided for @clFeedYesterday.
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get clFeedYesterday;

  /// No description provided for @clFeedSec.
  ///
  /// In en, this message translates to:
  /// **'{sec}s'**
  String clFeedSec(int sec);

  /// No description provided for @clFeedNoMem.
  ///
  /// In en, this message translates to:
  /// **'Insufficient host memory; instance could not start'**
  String get clFeedNoMem;

  /// No description provided for @clFeedMemTip.
  ///
  /// In en, this message translates to:
  /// **'Close other apps and start again, or lower memory in settings'**
  String get clFeedMemTip;

  /// No description provided for @clFeedLessMem.
  ///
  /// In en, this message translates to:
  /// **'Reduce memory'**
  String get clFeedLessMem;

  /// No description provided for @clFeedHalf.
  ///
  /// In en, this message translates to:
  /// **'Interrupted on first start'**
  String get clFeedHalf;

  /// No description provided for @clFeedHalfMem.
  ///
  /// In en, this message translates to:
  /// **'Insufficient host memory; interrupted on first start'**
  String get clFeedHalfMem;

  /// No description provided for @clFeedHalfMemTip.
  ///
  /// In en, this message translates to:
  /// **'Close other apps, then continue create'**
  String get clFeedHalfMemTip;

  /// No description provided for @clFeedUndone.
  ///
  /// In en, this message translates to:
  /// **'Creation canceled'**
  String get clFeedUndone;

  /// No description provided for @clFeedBadWhy.
  ///
  /// In en, this message translates to:
  /// **'Operation failed; export logs and report feedback'**
  String get clFeedBadWhy;

  /// No description provided for @clFeedFreed.
  ///
  /// In en, this message translates to:
  /// **'Freed {size}'**
  String clFeedFreed(String size);

  /// No description provided for @clFeedCanceled.
  ///
  /// In en, this message translates to:
  /// **'Canceled'**
  String get clFeedCanceled;

  /// No description provided for @clFeedTotal.
  ///
  /// In en, this message translates to:
  /// **'Total time'**
  String get clFeedTotal;

  /// No description provided for @clFeedWasOn.
  ///
  /// In en, this message translates to:
  /// **'Instance was already running; only reapplied system settings'**
  String get clFeedWasOn;

  /// No description provided for @clFeedUnwait.
  ///
  /// In en, this message translates to:
  /// **'Stop waiting'**
  String get clFeedUnwait;

  /// No description provided for @clFeedUnwaitNote.
  ///
  /// In en, this message translates to:
  /// **'Stop waiting for startup; instance continues booting'**
  String get clFeedUnwaitNote;

  /// No description provided for @clFeedGameOk.
  ///
  /// In en, this message translates to:
  /// **'Imported {size}'**
  String clFeedGameOk(String size);

  /// No description provided for @clFeedGameBad.
  ///
  /// In en, this message translates to:
  /// **'Import failed'**
  String get clFeedGameBad;

  /// No description provided for @clFeedGamePart.
  ///
  /// In en, this message translates to:
  /// **'Import incomplete'**
  String get clFeedGamePart;

  /// No description provided for @clFeedGameOther.
  ///
  /// In en, this message translates to:
  /// **'APK differs from source'**
  String get clFeedGameOther;

  /// No description provided for @clFeedGameFiles.
  ///
  /// In en, this message translates to:
  /// **'Skipped {n} unreadable files'**
  String clFeedGameFiles(int n);

  /// No description provided for @clFeedGameDirs.
  ///
  /// In en, this message translates to:
  /// **'Skipped unreadable folders: {list}'**
  String clFeedGameDirs(String list);

  /// No description provided for @clFeedGameGot.
  ///
  /// In en, this message translates to:
  /// **'Imported data: {list}'**
  String clFeedGameGot(String list);

  /// No description provided for @clFeedGameLeft.
  ///
  /// In en, this message translates to:
  /// **'Not imported: {list}'**
  String clFeedGameLeft(String list);

  /// No description provided for @clFeedGameAgain.
  ///
  /// In en, this message translates to:
  /// **'Retry directly; imported APK is kept'**
  String get clFeedGameAgain;

  /// No description provided for @clFeedGameOver.
  ///
  /// In en, this message translates to:
  /// **'Enable Overwrite installed games before retrying; different APK exists'**
  String get clFeedGameOver;

  /// No description provided for @clFeedMsg.
  ///
  /// In en, this message translates to:
  /// **'Messages'**
  String get clFeedMsg;

  /// No description provided for @clFeedNoMsg.
  ///
  /// In en, this message translates to:
  /// **'No messages'**
  String get clFeedNoMsg;

  /// No description provided for @clUpdTitle.
  ///
  /// In en, this message translates to:
  /// **'Updates'**
  String get clUpdTitle;

  /// No description provided for @clUpdChecking.
  ///
  /// In en, this message translates to:
  /// **'Checking for updates'**
  String get clUpdChecking;

  /// No description provided for @clUpdCur.
  ///
  /// In en, this message translates to:
  /// **'Current version {version}'**
  String clUpdCur(String version);

  /// No description provided for @clUpdAhead.
  ///
  /// In en, this message translates to:
  /// **'GitHub released {version}; MirrorChyan not synced yet'**
  String clUpdAhead(String version);

  /// No description provided for @clUpdCurSize.
  ///
  /// In en, this message translates to:
  /// **'Current {version}, update size {size}'**
  String clUpdCurSize(String version, String size);

  /// No description provided for @clUpdSize.
  ///
  /// In en, this message translates to:
  /// **'Update size {size}'**
  String clUpdSize(String size);

  /// No description provided for @clUpdHas.
  ///
  /// In en, this message translates to:
  /// **'Update available: {version}'**
  String clUpdHas(String version);

  /// No description provided for @clUpdTo.
  ///
  /// In en, this message translates to:
  /// **'Update to {version}'**
  String clUpdTo(String version);

  /// No description provided for @clUpdLatest.
  ///
  /// In en, this message translates to:
  /// **'Up to date'**
  String get clUpdLatest;

  /// No description provided for @clUpdDone.
  ///
  /// In en, this message translates to:
  /// **'Updated to {version}'**
  String clUpdDone(String version);

  /// No description provided for @clUpdCheck.
  ///
  /// In en, this message translates to:
  /// **'Check for updates'**
  String get clUpdCheck;

  /// No description provided for @clUpdMin.
  ///
  /// In en, this message translates to:
  /// **'Update to {version} first'**
  String clUpdMin(String version);

  /// No description provided for @clUpdMinNote.
  ///
  /// In en, this message translates to:
  /// **'Afterward you can update to {version}'**
  String clUpdMinNote(String version);

  /// No description provided for @clUpdPage.
  ///
  /// In en, this message translates to:
  /// **'Open download page'**
  String get clUpdPage;

  /// No description provided for @clUpdCannot.
  ///
  /// In en, this message translates to:
  /// **'This manager does not support auto-update; update via CLI'**
  String get clUpdCannot;

  /// No description provided for @clUpdManual.
  ///
  /// In en, this message translates to:
  /// **'Manual update required on this platform'**
  String get clUpdManual;

  /// No description provided for @clUpdManualRoot.
  ///
  /// In en, this message translates to:
  /// **'Manual update required for this installation'**
  String get clUpdManualRoot;

  /// No description provided for @clUpdUnchecked.
  ///
  /// In en, this message translates to:
  /// **'Could not check for updates'**
  String get clUpdUnchecked;

  /// No description provided for @clUpdBad.
  ///
  /// In en, this message translates to:
  /// **'Could not reach update source'**
  String get clUpdBad;

  /// No description provided for @clUpdBadGh.
  ///
  /// In en, this message translates to:
  /// **'Check network or set an update proxy. Public downloads need no GitHub token.'**
  String get clUpdBadGh;

  /// No description provided for @clUpdBadMir.
  ///
  /// In en, this message translates to:
  /// **'Check network and CDK, or switch update source to GitHub'**
  String get clUpdBadMir;

  /// No description provided for @clUpdAsk.
  ///
  /// In en, this message translates to:
  /// **'Updating requires shutting down {n} running instances first (save game progress). Takes a few minutes and restarts manager.'**
  String clUpdAsk(int n);

  /// No description provided for @clUpdYes.
  ///
  /// In en, this message translates to:
  /// **'Shut down and update'**
  String get clUpdYes;

  /// No description provided for @clUpdLeave.
  ///
  /// In en, this message translates to:
  /// **'Reopening manager'**
  String get clUpdLeave;

  /// No description provided for @clUpdFail.
  ///
  /// In en, this message translates to:
  /// **'Update failed'**
  String get clUpdFail;

  /// No description provided for @clUpdFailNote.
  ///
  /// In en, this message translates to:
  /// **'Still on {version}; instance data unaffected'**
  String clUpdFailNote(String version);

  /// No description provided for @clUpdSrc.
  ///
  /// In en, this message translates to:
  /// **'Update source'**
  String get clUpdSrc;

  /// No description provided for @clUpdChannel.
  ///
  /// In en, this message translates to:
  /// **'Update channel'**
  String get clUpdChannel;

  /// No description provided for @clUpdChannelStable.
  ///
  /// In en, this message translates to:
  /// **'Stable'**
  String get clUpdChannelStable;

  /// No description provided for @clUpdChannelBeta.
  ///
  /// In en, this message translates to:
  /// **'Preview'**
  String get clUpdChannelBeta;

  /// No description provided for @clUpdChannelBetaNote.
  ///
  /// In en, this message translates to:
  /// **'Preview builds release early and may not be fully tested; back up data first. Switching back waits for a newer stable release.'**
  String get clUpdChannelBetaNote;

  /// No description provided for @clUpdChannelBack.
  ///
  /// In en, this message translates to:
  /// **'Still on preview {version}; will update when a newer stable releases'**
  String clUpdChannelBack(String version);

  /// No description provided for @clUpdProxy.
  ///
  /// In en, this message translates to:
  /// **'Update proxy'**
  String get clUpdProxy;

  /// No description provided for @clUpdAddressAuto.
  ///
  /// In en, this message translates to:
  /// **'Auto'**
  String get clUpdAddressAuto;

  /// No description provided for @clUpdProxySet.
  ///
  /// In en, this message translates to:
  /// **'Custom'**
  String get clUpdProxySet;

  /// No description provided for @clUpdProxySave.
  ///
  /// In en, this message translates to:
  /// **'Save proxy'**
  String get clUpdProxySave;

  /// No description provided for @clUpdAddressReset.
  ///
  /// In en, this message translates to:
  /// **'Restore auto'**
  String get clUpdAddressReset;

  /// No description provided for @clUpdProxyNote.
  ///
  /// In en, this message translates to:
  /// **'Used only for checking and downloading updates; does not affect instances. Supports HTTP, HTTPS, SOCKS5 without auth.'**
  String get clUpdProxyNote;

  /// No description provided for @clUpdAddressWait.
  ///
  /// In en, this message translates to:
  /// **'Wait for current update check to finish before saving'**
  String get clUpdAddressWait;

  /// No description provided for @clUpdProxyCheck.
  ///
  /// In en, this message translates to:
  /// **'Check proxy address or restore automatic proxy'**
  String get clUpdProxyCheck;

  /// No description provided for @clUpdGithubMirror.
  ///
  /// In en, this message translates to:
  /// **'GitHub download mirror'**
  String get clUpdGithubMirror;

  /// No description provided for @clUpdMirrorOff.
  ///
  /// In en, this message translates to:
  /// **'Official only'**
  String get clUpdMirrorOff;

  /// No description provided for @clUpdMirrorCustom.
  ///
  /// In en, this message translates to:
  /// **'Custom first'**
  String get clUpdMirrorCustom;

  /// No description provided for @clUpdMirrorSave.
  ///
  /// In en, this message translates to:
  /// **'Save prefix'**
  String get clUpdMirrorSave;

  /// No description provided for @clUpdMirrorNotice.
  ///
  /// In en, this message translates to:
  /// **'Full GitHub update downloads try official first, then built-in mirrors. Third-party mirrors see download URL and IP, never credentials.'**
  String get clUpdMirrorNotice;

  /// No description provided for @clUpdMirrorNote.
  ///
  /// In en, this message translates to:
  /// **'Saving an HTTPS prefix tries your custom mirror before official and built-in mirrors.'**
  String get clUpdMirrorNote;

  /// No description provided for @clUpdMirror.
  ///
  /// In en, this message translates to:
  /// **'MirrorChyan'**
  String get clUpdMirror;

  /// No description provided for @clUpdCdk.
  ///
  /// In en, this message translates to:
  /// **'MirrorChyan CDK'**
  String get clUpdCdk;

  /// No description provided for @clUpdToken.
  ///
  /// In en, this message translates to:
  /// **'GitHub token (optional for public downloads)'**
  String get clUpdToken;

  /// No description provided for @clUpdCleared.
  ///
  /// In en, this message translates to:
  /// **'Cleared'**
  String get clUpdCleared;

  /// No description provided for @clGenTitle.
  ///
  /// In en, this message translates to:
  /// **'General'**
  String get clGenTitle;

  /// No description provided for @clGenLang.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get clGenLang;

  /// No description provided for @clGenAuto.
  ///
  /// In en, this message translates to:
  /// **'Follow system ({name})'**
  String clGenAuto(String name);

  /// No description provided for @clGenRoot.
  ///
  /// In en, this message translates to:
  /// **'Install folder'**
  String get clGenRoot;

  /// No description provided for @clGenOpenRoot.
  ///
  /// In en, this message translates to:
  /// **'Open install folder'**
  String get clGenOpenRoot;

  /// No description provided for @clGenStat.
  ///
  /// In en, this message translates to:
  /// **'Send usage stats'**
  String get clGenStat;

  /// No description provided for @clGenStatNote.
  ///
  /// In en, this message translates to:
  /// **'Includes environment and a fixed random ID. Turning off clears the local ID.'**
  String get clGenStatNote;

  /// No description provided for @clGenPrivacy.
  ///
  /// In en, this message translates to:
  /// **'Privacy note'**
  String get clGenPrivacy;

  /// No description provided for @clGenAbout.
  ///
  /// In en, this message translates to:
  /// **'ModAVD Manager {version}'**
  String clGenAbout(String version);

  /// No description provided for @clGenHome.
  ///
  /// In en, this message translates to:
  /// **'GitHub homepage'**
  String get clGenHome;

  /// No description provided for @clUsageIng.
  ///
  /// In en, this message translates to:
  /// **'Scanning'**
  String get clUsageIng;

  /// No description provided for @clUsageAgain.
  ///
  /// In en, this message translates to:
  /// **'Rescan'**
  String get clUsageAgain;

  /// No description provided for @clUsageUsed.
  ///
  /// In en, this message translates to:
  /// **'Used'**
  String get clUsageUsed;

  /// No description provided for @clUsageLeft.
  ///
  /// In en, this message translates to:
  /// **'{n} GB free'**
  String clUsageLeft(String n);

  /// No description provided for @clUsageInst.
  ///
  /// In en, this message translates to:
  /// **'Instances'**
  String get clUsageInst;

  /// No description provided for @clUsageProg.
  ///
  /// In en, this message translates to:
  /// **'Programs & components'**
  String get clUsageProg;

  /// No description provided for @clUsageCache.
  ///
  /// In en, this message translates to:
  /// **'Downloads & cache'**
  String get clUsageCache;

  /// No description provided for @clUsageLog.
  ///
  /// In en, this message translates to:
  /// **'Logs'**
  String get clUsageLog;

  /// No description provided for @clUsageOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get clUsageOther;

  /// No description provided for @clUsageParts.
  ///
  /// In en, this message translates to:
  /// **'Data {data}, system {system}, other {other}'**
  String clUsageParts(String data, String system, String other);

  /// No description provided for @clUsageUnread.
  ///
  /// In en, this message translates to:
  /// **'{n} unreadable items excluded'**
  String clUsageUnread(int n);

  /// No description provided for @clUsageLinks.
  ///
  /// In en, this message translates to:
  /// **'Skipped {n} links'**
  String clUsageLinks(int n);

  /// No description provided for @clUsageTip.
  ///
  /// In en, this message translates to:
  /// **'To free space, delete unneeded instances or click Free space under an instance\'s Storage'**
  String get clUsageTip;

  /// No description provided for @clDoneStartOne.
  ///
  /// In en, this message translates to:
  /// **'“{name}” started'**
  String clDoneStartOne(String name);

  /// No description provided for @clDoneStartMany.
  ///
  /// In en, this message translates to:
  /// **'{n} instances started'**
  String clDoneStartMany(int n);

  /// No description provided for @clDoneCreateOne.
  ///
  /// In en, this message translates to:
  /// **'“{name}” created'**
  String clDoneCreateOne(String name);

  /// No description provided for @clDoneCreateMany.
  ///
  /// In en, this message translates to:
  /// **'{n} instances created'**
  String clDoneCreateMany(int n);

  /// No description provided for @clDoneForced.
  ///
  /// In en, this message translates to:
  /// **'“{name}” force stopped'**
  String clDoneForced(String name);

  /// No description provided for @clDoneForcedSaved.
  ///
  /// In en, this message translates to:
  /// **'Android did not shut down normally; data was saved'**
  String get clDoneForcedSaved;

  /// No description provided for @clDoneForcedLost.
  ///
  /// In en, this message translates to:
  /// **'Android did not shut down normally; last few seconds may be lost'**
  String get clDoneForcedLost;

  /// No description provided for @clDoneStopped.
  ///
  /// In en, this message translates to:
  /// **'“{name}” shut down'**
  String clDoneStopped(String name);

  /// No description provided for @clDoneStoppedCrashed.
  ///
  /// In en, this message translates to:
  /// **'Android crashed during shutdown; latest changes may be unsaved'**
  String get clDoneStoppedCrashed;

  /// No description provided for @clDoneSetupLeft.
  ///
  /// In en, this message translates to:
  /// **'{n} system setup items incomplete'**
  String clDoneSetupLeft(int n);

  /// No description provided for @clDoneNotes.
  ///
  /// In en, this message translates to:
  /// **'{n} notices'**
  String clDoneNotes(int n);

  /// No description provided for @clDoneStartApp.
  ///
  /// In en, this message translates to:
  /// **'“{name}” started; opening “{app}”'**
  String clDoneStartApp(String name, String app);

  /// No description provided for @clDoneAppBad.
  ///
  /// In en, this message translates to:
  /// **'“{name}” started, but app failed to open'**
  String clDoneAppBad(String name);

  /// No description provided for @clDoneAppNotInstalled.
  ///
  /// In en, this message translates to:
  /// **'“{app}” is not installed in this instance. Install and retry.'**
  String clDoneAppNotInstalled(String app);

  /// No description provided for @clDoneAppLaunchFailed.
  ///
  /// In en, this message translates to:
  /// **'“{app}” failed to launch. Check screen or reinstall app.'**
  String clDoneAppLaunchFailed(String app);

  /// No description provided for @clDoneAppTimeout.
  ///
  /// In en, this message translates to:
  /// **'“{app}” may still be starting or waiting for permissions/updates. Check screen.'**
  String clDoneAppTimeout(String app);

  /// No description provided for @clDoneGame.
  ///
  /// In en, this message translates to:
  /// **'“{name}” launched game'**
  String clDoneGame(String name);

  /// No description provided for @clDoneGameEnd.
  ///
  /// In en, this message translates to:
  /// **'“{name}” game session interrupted'**
  String clDoneGameEnd(String name);

  /// No description provided for @clDoneGameWhyRebooted.
  ///
  /// In en, this message translates to:
  /// **'Android rebooted'**
  String get clDoneGameWhyRebooted;

  /// No description provided for @clDoneGameWhyStopped.
  ///
  /// In en, this message translates to:
  /// **'Emulator exited'**
  String get clDoneGameWhyStopped;

  /// No description provided for @clDoneGameWhyDisconnected.
  ///
  /// In en, this message translates to:
  /// **'Disconnected from instance'**
  String get clDoneGameWhyDisconnected;

  /// No description provided for @clDoneGameWhyCanceled.
  ///
  /// In en, this message translates to:
  /// **'Canceled'**
  String get clDoneGameWhyCanceled;

  /// No description provided for @clDoneGameWait.
  ///
  /// In en, this message translates to:
  /// **'“{name}” opened app; screen not drawn yet'**
  String clDoneGameWait(String name);

  /// No description provided for @clDoneGameLook.
  ///
  /// In en, this message translates to:
  /// **'Check in the emulator window'**
  String get clDoneGameLook;

  /// No description provided for @clDoneGoesOn.
  ///
  /// In en, this message translates to:
  /// **'Stopped waiting; “{name}” continues starting'**
  String clDoneGoesOn(String name);

  /// No description provided for @clDoneBridge.
  ///
  /// In en, this message translates to:
  /// **'“{name}” restored bridge and started'**
  String clDoneBridge(String name);

  /// No description provided for @clDoneBridgeNote.
  ///
  /// In en, this message translates to:
  /// **'Skipped this update; will auto-update on next release'**
  String get clDoneBridgeNote;

  /// No description provided for @clDoneBridgeOff.
  ///
  /// In en, this message translates to:
  /// **'“{name}” disabled bridge and started'**
  String clDoneBridgeOff(String name);

  /// No description provided for @clDoneComp.
  ///
  /// In en, this message translates to:
  /// **'Components downloaded'**
  String get clDoneComp;

  /// No description provided for @clDoneLog.
  ///
  /// In en, this message translates to:
  /// **'Logs exported ({size})'**
  String clDoneLog(String size);

  /// No description provided for @clDoneDeleted.
  ///
  /// In en, this message translates to:
  /// **'Deleted “{name}”'**
  String clDoneDeleted(String name);

  /// No description provided for @clDoneImported.
  ///
  /// In en, this message translates to:
  /// **'Games imported to “{name}”; sign in again after opening'**
  String clDoneImported(String name);

  /// No description provided for @clDoneImportPart.
  ///
  /// In en, this message translates to:
  /// **'Imported {ok}, {failed} failed'**
  String clDoneImportPart(int ok, int failed);

  /// No description provided for @clDoneImportSkip.
  ///
  /// In en, this message translates to:
  /// **'Games imported to “{name}”; some files unreadable'**
  String clDoneImportSkip(String name);

  /// No description provided for @clDoneApp.
  ///
  /// In en, this message translates to:
  /// **'Installed “{app}” to “{name}”'**
  String clDoneApp(String app, String name);

  /// No description provided for @clDoneFreed.
  ///
  /// In en, this message translates to:
  /// **'“{name}” freed {size}'**
  String clDoneFreed(String name, String size);

  /// No description provided for @clDoneFreedNone.
  ///
  /// In en, this message translates to:
  /// **'“{name}” has no space to free'**
  String clDoneFreedNone(String name);

  /// No description provided for @clDoneFreedNot.
  ///
  /// In en, this message translates to:
  /// **'“{name}” could not reclaim deleted file space'**
  String clDoneFreedNot(String name);

  /// No description provided for @clDoneFreedRoot.
  ///
  /// In en, this message translates to:
  /// **'Instance lacks root access; compacted storage only. Enable KernelSU and restart to reclaim.'**
  String get clDoneFreedRoot;

  /// No description provided for @clDoneFreedLater.
  ///
  /// In en, this message translates to:
  /// **'Reclaim incomplete; try again later'**
  String get clDoneFreedLater;

  /// No description provided for @clDoneClone.
  ///
  /// In en, this message translates to:
  /// **'Cloned as “{name}”'**
  String clDoneClone(String name);

  /// No description provided for @clDoneCloneNote.
  ///
  /// In en, this message translates to:
  /// **'Cloned and original instances share device identity; do not sign in to the same account simultaneously'**
  String get clDoneCloneNote;

  /// No description provided for @clDoneRoot.
  ///
  /// In en, this message translates to:
  /// **'“{name}” allowed app root requests'**
  String clDoneRoot(String name);

  /// No description provided for @clDoneRootNote.
  ///
  /// In en, this message translates to:
  /// **'Choose authorized apps in KernelSU inside the instance'**
  String get clDoneRootNote;

  /// No description provided for @clDoneRootOff.
  ///
  /// In en, this message translates to:
  /// **'“{name}” revoked root access'**
  String clDoneRootOff(String name);

  /// No description provided for @clDoneRootLater.
  ///
  /// In en, this message translates to:
  /// **'“{name}” will revoke root access on next start'**
  String clDoneRootLater(String name);

  /// No description provided for @clDoneRootLeft.
  ///
  /// In en, this message translates to:
  /// **'“{name}” root access not yet revoked'**
  String clDoneRootLeft(String name);

  /// No description provided for @clDoneShop.
  ///
  /// In en, this message translates to:
  /// **'“{name}” installed Play Store'**
  String clDoneShop(String name);

  /// No description provided for @clDoneShopNote.
  ///
  /// In en, this message translates to:
  /// **'If sign-in says Device not certified, open Play Store in instance settings and copy GSF ID'**
  String get clDoneShopNote;

  /// No description provided for @clDoneShopPart.
  ///
  /// In en, this message translates to:
  /// **'“{name}” Play Store install incomplete'**
  String clDoneShopPart(String name);

  /// No description provided for @clDoneShopPartNote.
  ///
  /// In en, this message translates to:
  /// **'Reinstall or uninstall'**
  String get clDoneShopPartNote;

  /// No description provided for @clDoneShopGone.
  ///
  /// In en, this message translates to:
  /// **'“{name}” uninstalled Play Store'**
  String clDoneShopGone(String name);

  /// No description provided for @clDoneShopLeft.
  ///
  /// In en, this message translates to:
  /// **'“{name}” Play Store uninstall incomplete'**
  String clDoneShopLeft(String name);

  /// No description provided for @clDoneFiles.
  ///
  /// In en, this message translates to:
  /// **'Component files imported'**
  String get clDoneFiles;

  /// No description provided for @clDoneFilesSame.
  ///
  /// In en, this message translates to:
  /// **'Component files already complete; no changes made'**
  String get clDoneFilesSame;

  /// No description provided for @clDoneKsu.
  ///
  /// In en, this message translates to:
  /// **'“{name}” enabled KernelSU'**
  String clDoneKsu(String name);

  /// No description provided for @clDoneKsuPart.
  ///
  /// In en, this message translates to:
  /// **'“{name}” KernelSU partially enabled'**
  String clDoneKsuPart(String name);

  /// No description provided for @clDoneKsuOff.
  ///
  /// In en, this message translates to:
  /// **'“{name}” disabled KernelSU'**
  String clDoneKsuOff(String name);

  /// No description provided for @clDoneMods.
  ///
  /// In en, this message translates to:
  /// **'“{name}” installed {n} {n, plural, one{module} other{modules}}'**
  String clDoneMods(String name, int n);

  /// No description provided for @clDoneModGone.
  ///
  /// In en, this message translates to:
  /// **'“{name}” uninstalled module'**
  String clDoneModGone(String name);

  /// No description provided for @clDoneGles.
  ///
  /// In en, this message translates to:
  /// **'“{name}” OpenGL ES version set to {v}'**
  String clDoneGles(String name, String v);

  /// No description provided for @clDoneGlesNot.
  ///
  /// In en, this message translates to:
  /// **'“{name}” OpenGL ES version could not be changed'**
  String clDoneGlesNot(String name);

  /// No description provided for @clDoneAgain.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get clDoneAgain;

  /// No description provided for @clDoneLinked.
  ///
  /// In en, this message translates to:
  /// **'Reconnected'**
  String get clDoneLinked;

  /// No description provided for @clUiDismiss.
  ///
  /// In en, this message translates to:
  /// **'Dismiss'**
  String get clUiDismiss;

  /// No description provided for @clUiTimeout.
  ///
  /// In en, this message translates to:
  /// **'ModAVD background service timed out'**
  String get clUiTimeout;

  /// No description provided for @clUiRetryLater.
  ///
  /// In en, this message translates to:
  /// **'Retry later'**
  String get clUiRetryLater;

  /// No description provided for @clUiCopied.
  ///
  /// In en, this message translates to:
  /// **'Copied'**
  String get clUiCopied;

  /// No description provided for @clUiCopyFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not copy'**
  String get clUiCopyFailed;

  /// No description provided for @clUiFrameIncomplete.
  ///
  /// In en, this message translates to:
  /// **'Incomplete screen pixel data'**
  String get clUiFrameIncomplete;

  /// No description provided for @clUiStep.
  ///
  /// In en, this message translates to:
  /// **'Step'**
  String get clUiStep;

  /// No description provided for @clUiAction.
  ///
  /// In en, this message translates to:
  /// **'Action'**
  String get clUiAction;

  /// No description provided for @clUiSlot.
  ///
  /// In en, this message translates to:
  /// **'Slot'**
  String get clUiSlot;

  /// No description provided for @clUiPositionPct.
  ///
  /// In en, this message translates to:
  /// **'Position (%)'**
  String get clUiPositionPct;

  /// No description provided for @clUiMillis.
  ///
  /// In en, this message translates to:
  /// **'ms'**
  String get clUiMillis;

  /// No description provided for @clUiAdjust.
  ///
  /// In en, this message translates to:
  /// **'Adjust'**
  String get clUiAdjust;

  /// No description provided for @clUiPreview.
  ///
  /// In en, this message translates to:
  /// **'Preview'**
  String get clUiPreview;

  /// No description provided for @clUiPausePreview.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get clUiPausePreview;

  /// No description provided for @clUiRedo.
  ///
  /// In en, this message translates to:
  /// **'Redo'**
  String get clUiRedo;

  /// No description provided for @clUiEditCommands.
  ///
  /// In en, this message translates to:
  /// **'Edit commands…'**
  String get clUiEditCommands;

  /// No description provided for @clUiSaveToInstance.
  ///
  /// In en, this message translates to:
  /// **'Save to instance'**
  String get clUiSaveToInstance;

  /// No description provided for @clUiExportSelectedMacro.
  ///
  /// In en, this message translates to:
  /// **'Export selected macro'**
  String get clUiExportSelectedMacro;

  /// No description provided for @clUiExportAllDraft.
  ///
  /// In en, this message translates to:
  /// **'Export all drafts'**
  String get clUiExportAllDraft;

  /// No description provided for @clUiImportMacro.
  ///
  /// In en, this message translates to:
  /// **'Import macro…'**
  String get clUiImportMacro;

  /// No description provided for @clUiRecoverBackup.
  ///
  /// In en, this message translates to:
  /// **'From backup…'**
  String get clUiRecoverBackup;

  /// No description provided for @clUiExtractSeq.
  ///
  /// In en, this message translates to:
  /// **'Extract sequences…'**
  String get clUiExtractSeq;

  /// No description provided for @clUiCopyMacro.
  ///
  /// In en, this message translates to:
  /// **'Duplicate macro'**
  String get clUiCopyMacro;

  /// No description provided for @clUiDeleteMacro.
  ///
  /// In en, this message translates to:
  /// **'Delete macro…'**
  String get clUiDeleteMacro;

  /// No description provided for @clUiBind.
  ///
  /// In en, this message translates to:
  /// **'Bind'**
  String get clUiBind;

  /// No description provided for @clUiUnbind.
  ///
  /// In en, this message translates to:
  /// **'Unbind'**
  String get clUiUnbind;

  /// No description provided for @clUiAddReleasePhase.
  ///
  /// In en, this message translates to:
  /// **'Add release phase'**
  String get clUiAddReleasePhase;

  /// No description provided for @clUiRemoveReleasePhase.
  ///
  /// In en, this message translates to:
  /// **'Remove release phase…'**
  String get clUiRemoveReleasePhase;

  /// No description provided for @clUiPreviewConversion.
  ///
  /// In en, this message translates to:
  /// **'Preview conversion'**
  String get clUiPreviewConversion;

  /// No description provided for @clUiCheckMacro.
  ///
  /// In en, this message translates to:
  /// **'Check macro'**
  String get clUiCheckMacro;

  /// No description provided for @clUiImportProfile.
  ///
  /// In en, this message translates to:
  /// **'Import profile'**
  String get clUiImportProfile;

  /// No description provided for @clUiSaveRewrittenProfile.
  ///
  /// In en, this message translates to:
  /// **'Save rewritten profile'**
  String get clUiSaveRewrittenProfile;

  /// No description provided for @clUiSaveRewrittenMacros.
  ///
  /// In en, this message translates to:
  /// **'Save rewritten macros'**
  String get clUiSaveRewrittenMacros;

  /// No description provided for @clUiExportReport.
  ///
  /// In en, this message translates to:
  /// **'Export report'**
  String get clUiExportReport;

  /// No description provided for @clUiInspectPositions.
  ///
  /// In en, this message translates to:
  /// **'View convertible points…'**
  String get clUiInspectPositions;

  /// No description provided for @clUiSpace.
  ///
  /// In en, this message translates to:
  /// **'Space'**
  String get clUiSpace;

  /// No description provided for @clUiMouseLeft.
  ///
  /// In en, this message translates to:
  /// **'Left click'**
  String get clUiMouseLeft;

  /// No description provided for @clUiMouseRight.
  ///
  /// In en, this message translates to:
  /// **'Right click'**
  String get clUiMouseRight;

  /// No description provided for @clUiMouseMiddle.
  ///
  /// In en, this message translates to:
  /// **'Middle click'**
  String get clUiMouseMiddle;

  /// No description provided for @clUiMouseBack.
  ///
  /// In en, this message translates to:
  /// **'Mouse back'**
  String get clUiMouseBack;

  /// No description provided for @clUiMouseForward.
  ///
  /// In en, this message translates to:
  /// **'Mouse forward'**
  String get clUiMouseForward;

  /// No description provided for @clRecTitle.
  ///
  /// In en, this message translates to:
  /// **'Recordings'**
  String get clRecTitle;

  /// No description provided for @clRecEmpty.
  ///
  /// In en, this message translates to:
  /// **'No recordings yet. Import a file or record in the emulator window.'**
  String get clRecEmpty;

  /// No description provided for @clRecUndo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get clRecUndo;

  /// No description provided for @clRecRedo.
  ///
  /// In en, this message translates to:
  /// **'Redo'**
  String get clRecRedo;

  /// No description provided for @clRecTarget.
  ///
  /// In en, this message translates to:
  /// **'Target instance'**
  String get clRecTarget;

  /// No description provided for @clRecCopyTo.
  ///
  /// In en, this message translates to:
  /// **'Copy to instance'**
  String get clRecCopyTo;

  /// No description provided for @clRecDone.
  ///
  /// In en, this message translates to:
  /// **'Copied to target instance'**
  String get clRecDone;

  /// No description provided for @clRecMerge.
  ///
  /// In en, this message translates to:
  /// **'Append recording'**
  String get clRecMerge;

  /// No description provided for @clRecSource.
  ///
  /// In en, this message translates to:
  /// **'Recording to append'**
  String get clRecSource;

  /// No description provided for @clRecName.
  ///
  /// In en, this message translates to:
  /// **'Recording name'**
  String get clRecName;

  /// No description provided for @clRecDelay.
  ///
  /// In en, this message translates to:
  /// **'Delay (ms)'**
  String get clRecDelay;

  /// No description provided for @clRecAt.
  ///
  /// In en, this message translates to:
  /// **'Time (ms)'**
  String get clRecAt;

  /// No description provided for @clRecOp.
  ///
  /// In en, this message translates to:
  /// **'Event'**
  String get clRecOp;

  /// No description provided for @clRecFinger.
  ///
  /// In en, this message translates to:
  /// **'Finger'**
  String get clRecFinger;

  /// No description provided for @clRecCutBefore.
  ///
  /// In en, this message translates to:
  /// **'Trim before'**
  String get clRecCutBefore;

  /// No description provided for @clRecCutAfter.
  ///
  /// In en, this message translates to:
  /// **'Trim after'**
  String get clRecCutAfter;

  /// No description provided for @clRecRemove.
  ///
  /// In en, this message translates to:
  /// **'Delete event'**
  String get clRecRemove;

  /// No description provided for @clRecConfirmDiscard.
  ///
  /// In en, this message translates to:
  /// **'Discard unsaved recording changes?'**
  String get clRecConfirmDiscard;

  /// No description provided for @clRecGesture.
  ///
  /// In en, this message translates to:
  /// **'Delete gesture'**
  String get clRecGesture;

  /// No description provided for @clRecCut.
  ///
  /// In en, this message translates to:
  /// **'Keep each touch down and release together.'**
  String get clRecCut;

  /// No description provided for @clRecLast.
  ///
  /// In en, this message translates to:
  /// **'Keep at least one event.'**
  String get clRecLast;

  /// No description provided for @clRecConvert.
  ///
  /// In en, this message translates to:
  /// **'Export as single-run macro'**
  String get clRecConvert;

  /// No description provided for @clRecNormal.
  ///
  /// In en, this message translates to:
  /// **'Uses original timing without speed or loop settings'**
  String get clRecNormal;

  /// No description provided for @clRecFull.
  ///
  /// In en, this message translates to:
  /// **'Each instance can store up to 128 recordings.'**
  String get clRecFull;

  /// No description provided for @clRecPrev.
  ///
  /// In en, this message translates to:
  /// **'Previous'**
  String get clRecPrev;

  /// No description provided for @clRecNext.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get clRecNext;

  /// No description provided for @clRecTouchDown.
  ///
  /// In en, this message translates to:
  /// **'Press'**
  String get clRecTouchDown;

  /// No description provided for @clRecTouchMove.
  ///
  /// In en, this message translates to:
  /// **'Move'**
  String get clRecTouchMove;

  /// No description provided for @clRecTouchUp.
  ///
  /// In en, this message translates to:
  /// **'Release'**
  String get clRecTouchUp;

  /// No description provided for @clRecChanged.
  ///
  /// In en, this message translates to:
  /// **'Unsaved changes'**
  String get clRecChanged;

  /// No description provided for @clRecSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get clRecSaved;

  /// No description provided for @clRecSave.
  ///
  /// In en, this message translates to:
  /// **'Save library'**
  String get clRecSave;

  /// No description provided for @clRecAll.
  ///
  /// In en, this message translates to:
  /// **'Export all'**
  String get clRecAll;

  /// No description provided for @clRecReload.
  ///
  /// In en, this message translates to:
  /// **'Reload'**
  String get clRecReload;

  /// No description provided for @clRecLarge.
  ///
  /// In en, this message translates to:
  /// **'Each recording can have up to 60,000 events and last up to one hour.'**
  String get clRecLarge;

  /// No description provided for @clRecBlank.
  ///
  /// In en, this message translates to:
  /// **'Select a file containing recordings.'**
  String get clRecBlank;

  /// No description provided for @clRecDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete this recording?'**
  String get clRecDelete;

  /// No description provided for @clRecSpeed.
  ///
  /// In en, this message translates to:
  /// **'Speed'**
  String get clRecSpeed;

  /// No description provided for @clRecLimit.
  ///
  /// In en, this message translates to:
  /// **'Loop count'**
  String get clRecLimit;

  /// No description provided for @clRecGap.
  ///
  /// In en, this message translates to:
  /// **'Loop interval (ms)'**
  String get clRecGap;

  /// No description provided for @clRecDuration.
  ///
  /// In en, this message translates to:
  /// **'Loop duration (ms)'**
  String get clRecDuration;

  /// No description provided for @clRecManual.
  ///
  /// In en, this message translates to:
  /// **'Stop manually'**
  String get clRecManual;

  /// No description provided for @clRecCount.
  ///
  /// In en, this message translates to:
  /// **'By count'**
  String get clRecCount;

  /// No description provided for @clRecDurationMode.
  ///
  /// In en, this message translates to:
  /// **'By duration'**
  String get clRecDurationMode;

  /// No description provided for @clRecMode.
  ///
  /// In en, this message translates to:
  /// **'Loop mode'**
  String get clRecMode;

  /// No description provided for @workspaceLayout.
  ///
  /// In en, this message translates to:
  /// **'Workspace layout'**
  String get workspaceLayout;

  /// No description provided for @navigationLayout.
  ///
  /// In en, this message translates to:
  /// **'Navigation'**
  String get navigationLayout;

  /// No description provided for @cardPanelLayout.
  ///
  /// In en, this message translates to:
  /// **'Cards and panels'**
  String get cardPanelLayout;

  /// No description provided for @workspaceLayoutHint.
  ///
  /// In en, this message translates to:
  /// **'Use the sidebar for client tools or cards and panels for arranging and controlling instances.'**
  String get workspaceLayoutHint;

  /// No description provided for @clMacroRunMode.
  ///
  /// In en, this message translates to:
  /// **'Run mode'**
  String get clMacroRunMode;

  /// No description provided for @clMacroOnce.
  ///
  /// In en, this message translates to:
  /// **'Once'**
  String get clMacroOnce;

  /// No description provided for @clMacroHoldLoop.
  ///
  /// In en, this message translates to:
  /// **'Loop while held'**
  String get clMacroHoldLoop;

  /// No description provided for @clMacroToggleLoop.
  ///
  /// In en, this message translates to:
  /// **'Toggle loop'**
  String get clMacroToggleLoop;

  /// No description provided for @clMacroReentry.
  ///
  /// In en, this message translates to:
  /// **'Press again while running'**
  String get clMacroReentry;

  /// No description provided for @clMacroIgnore.
  ///
  /// In en, this message translates to:
  /// **'Ignore'**
  String get clMacroIgnore;

  /// No description provided for @clMacroRestart.
  ///
  /// In en, this message translates to:
  /// **'Restart'**
  String get clMacroRestart;

  /// No description provided for @clMacroUnlimited.
  ///
  /// In en, this message translates to:
  /// **'Unlimited'**
  String get clMacroUnlimited;

  /// No description provided for @clMacroNeedControls.
  ///
  /// In en, this message translates to:
  /// **'Preview and export are available offline. To save, open a Next window with macro control support.'**
  String get clMacroNeedControls;

  /// No description provided for @clMacroWheelUp.
  ///
  /// In en, this message translates to:
  /// **'Wheel up'**
  String get clMacroWheelUp;

  /// No description provided for @clMacroWheelDown.
  ///
  /// In en, this message translates to:
  /// **'Wheel down'**
  String get clMacroWheelDown;

  /// No description provided for @clMacroHoldKey.
  ///
  /// In en, this message translates to:
  /// **'Use a key that can be held for hold loops or two-phase macros.'**
  String get clMacroHoldKey;

  /// No description provided for @clMacroUsedTrigger.
  ///
  /// In en, this message translates to:
  /// **'Key already bound. Choose another key or unbind it first.'**
  String get clMacroUsedTrigger;

  /// No description provided for @clMacroReservedF11.
  ///
  /// In en, this message translates to:
  /// **'F11 toggles full screen. Combine it with Ctrl, Shift or Alt.'**
  String get clMacroReservedF11;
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
