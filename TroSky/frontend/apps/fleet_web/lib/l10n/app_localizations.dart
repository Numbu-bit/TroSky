import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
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
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[Locale('en')];

  /// Browser tab title.
  ///
  /// In en, this message translates to:
  /// **'TroSky Fleet'**
  String get appTitle;

  /// The brand name next to the logo.
  ///
  /// In en, this message translates to:
  /// **'TroSky'**
  String get brand;

  /// Small label under the brand in the sidebar.
  ///
  /// In en, this message translates to:
  /// **'Fleet console'**
  String get consoleLabel;

  /// Read out while a page loads.
  ///
  /// In en, this message translates to:
  /// **'Loading'**
  String get loading;

  /// Shown when a value is missing.
  ///
  /// In en, this message translates to:
  /// **'—'**
  String get dash;

  /// Helper under an optional field.
  ///
  /// In en, this message translates to:
  /// **'Optional'**
  String get optional;

  /// Closes a dialog without saving.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// Saves a form.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// Loads a part of a page again after an error.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get retry;

  /// Loads the trips on the road again.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get refresh;

  /// Signs the owner out.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get signOut;

  /// An amount in Ghana cedis.
  ///
  /// In en, this message translates to:
  /// **'₵{amount}'**
  String priceCedis(String amount);

  /// A time today.
  ///
  /// In en, this message translates to:
  /// **'Today, {time}'**
  String todayAt(String time);

  /// A time on another day.
  ///
  /// In en, this message translates to:
  /// **'{day}, {time}'**
  String dayAt(String day, String time);

  /// A file size in megabytes.
  ///
  /// In en, this message translates to:
  /// **'{size} MB'**
  String sizeMb(String size);

  /// A file size in kilobytes.
  ///
  /// In en, this message translates to:
  /// **'{size} KB'**
  String sizeKb(int size);

  /// No network or a timeout.
  ///
  /// In en, this message translates to:
  /// **'Can\'t reach TroSky. Check your connection and try again.'**
  String get errorOffline;

  /// The backend rate-limited the request.
  ///
  /// In en, this message translates to:
  /// **'Too many tries. Wait a minute and try again.'**
  String get errorRateLimited;

  /// A 403.
  ///
  /// In en, this message translates to:
  /// **'This account can\'t do that.'**
  String get errorForbidden;

  /// A 404.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t find that. It may have been removed.'**
  String get errorNotFound;

  /// VEHICLE_ALREADY_REGISTERED.
  ///
  /// In en, this message translates to:
  /// **'A vehicle with this registration number is already on TroSky.'**
  String get errorVehicleTaken;

  /// SEAT_LAYOUT_EXCEEDS_CAPACITY.
  ///
  /// In en, this message translates to:
  /// **'There are more seats than the vehicle carries. Take some out, or change its capacity.'**
  String get errorSeatsOverCapacity;

  /// Another 409.
  ///
  /// In en, this message translates to:
  /// **'That has changed since you opened it. Reload and try again.'**
  String get errorConflict;

  /// A 422.
  ///
  /// In en, this message translates to:
  /// **'Some details aren\'t right. Check them and try again.'**
  String get errorValidation;

  /// Any other failure.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Try again.'**
  String get errorGeneric;

  /// F-01 title.
  ///
  /// In en, this message translates to:
  /// **'Fleet Console'**
  String get signInTitle;

  /// F-01 line under the title.
  ///
  /// In en, this message translates to:
  /// **'Sign in to manage your vehicles and drivers'**
  String get signInSubtitle;

  /// F-01 field.
  ///
  /// In en, this message translates to:
  /// **'Phone number or email'**
  String get signInIdentifier;

  /// F-01 field hint.
  ///
  /// In en, this message translates to:
  /// **'024 123 4567'**
  String get signInIdentifierHint;

  /// F-01 field.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get signInPassword;

  /// Shows the password.
  ///
  /// In en, this message translates to:
  /// **'Show'**
  String get signInShowPassword;

  /// Hides the password.
  ///
  /// In en, this message translates to:
  /// **'Hide'**
  String get signInHidePassword;

  /// F-01 button.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get signInButton;

  /// F-01 with a field empty.
  ///
  /// In en, this message translates to:
  /// **'Enter your phone number or email, and your password.'**
  String get signInMissing;

  /// F-01 wrong details; never says which was wrong.
  ///
  /// In en, this message translates to:
  /// **'That phone number or email and password don\'t match.'**
  String get signInWrong;

  /// F-01 locked account.
  ///
  /// In en, this message translates to:
  /// **'Too many wrong tries. This account is locked for a while.'**
  String get signInLocked;

  /// F-01 suspended account.
  ///
  /// In en, this message translates to:
  /// **'This account is suspended. Contact TroSky support.'**
  String get signInSuspended;

  /// F-01 note under the card.
  ///
  /// In en, this message translates to:
  /// **'New to TroSky? Create your account in the TroSky app, then sign in here.'**
  String get signInNoAccount;

  /// F-02 title.
  ///
  /// In en, this message translates to:
  /// **'Set up your company'**
  String get companyTitle;

  /// F-02 line under the title.
  ///
  /// In en, this message translates to:
  /// **'Your business name is shown to TroSky when we check your vehicles'**
  String get companySubtitle;

  /// F-02 field.
  ///
  /// In en, this message translates to:
  /// **'Business name'**
  String get companyName;

  /// F-02 field hint.
  ///
  /// In en, this message translates to:
  /// **'Asante Transport Ltd'**
  String get companyNameHint;

  /// F-02 invalid name.
  ///
  /// In en, this message translates to:
  /// **'Enter your business name (2 to 200 characters).'**
  String get companyNameInvalid;

  /// F-02 field (Registrar-General).
  ///
  /// In en, this message translates to:
  /// **'Registration number'**
  String get companyRegistration;

  /// F-02 field hint.
  ///
  /// In en, this message translates to:
  /// **'CS123456789'**
  String get companyRegistrationHint;

  /// F-02 invalid number.
  ///
  /// In en, this message translates to:
  /// **'The registration number can be up to 50 characters.'**
  String get companyRegistrationInvalid;

  /// F-02 button.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get companyButton;

  /// Sidebar page.
  ///
  /// In en, this message translates to:
  /// **'Overview'**
  String get navOverview;

  /// Sidebar page.
  ///
  /// In en, this message translates to:
  /// **'Vehicles'**
  String get navVehicles;

  /// Sidebar page.
  ///
  /// In en, this message translates to:
  /// **'Drivers'**
  String get navDrivers;

  /// Label over the fleet picker.
  ///
  /// In en, this message translates to:
  /// **'Fleet'**
  String get fleetLabel;

  /// The fleet picker before there is a fleet.
  ///
  /// In en, this message translates to:
  /// **'No fleet yet'**
  String get fleetNone;

  /// Tooltip of the fleet picker.
  ///
  /// In en, this message translates to:
  /// **'Switch fleet'**
  String get fleetPickerHint;

  /// Opens the new fleet dialog.
  ///
  /// In en, this message translates to:
  /// **'New fleet'**
  String get fleetNew;

  /// F-03 dialog title.
  ///
  /// In en, this message translates to:
  /// **'New fleet'**
  String get fleetNewTitle;

  /// F-03 field.
  ///
  /// In en, this message translates to:
  /// **'Fleet name'**
  String get fleetName;

  /// F-03 field hint.
  ///
  /// In en, this message translates to:
  /// **'Madina – Circle Express'**
  String get fleetNameHint;

  /// F-03 invalid name.
  ///
  /// In en, this message translates to:
  /// **'Enter a fleet name (2 to 200 characters).'**
  String get fleetNameInvalid;

  /// F-03 field.
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get fleetDescription;

  /// F-03 field hint.
  ///
  /// In en, this message translates to:
  /// **'The routes or area it serves'**
  String get fleetDescriptionHint;

  /// F-03 button.
  ///
  /// In en, this message translates to:
  /// **'Create fleet'**
  String get fleetCreate;

  /// Page title with no fleet yet.
  ///
  /// In en, this message translates to:
  /// **'Welcome to TroSky Fleet'**
  String get fleetFirstTitle;

  /// Empty state with no fleet yet.
  ///
  /// In en, this message translates to:
  /// **'Create your first fleet to add vehicles and drivers.'**
  String get fleetFirstBody;

  /// F-04 card.
  ///
  /// In en, this message translates to:
  /// **'Vehicles'**
  String get kpiVehicles;

  /// F-04 card.
  ///
  /// In en, this message translates to:
  /// **'Trips completed of {total}'**
  String kpiTrips(String total);

  /// Overview and Account: the fares passengers paid.
  ///
  /// In en, this message translates to:
  /// **'Passenger fares, all time'**
  String get kpiRevenue;

  /// F-04 card.
  ///
  /// In en, this message translates to:
  /// **'Average rating, {count} ratings'**
  String kpiRating(String count);

  /// F-04 rating card with no rating.
  ///
  /// In en, this message translates to:
  /// **'No ratings yet'**
  String get kpiNoRating;

  /// F-09 card title.
  ///
  /// In en, this message translates to:
  /// **'On the road now'**
  String get liveTitle;

  /// F-09 empty.
  ///
  /// In en, this message translates to:
  /// **'No trips on the road'**
  String get liveEmpty;

  /// F-09 empty line.
  ///
  /// In en, this message translates to:
  /// **'Trips show here while they are boarding or driving.'**
  String get liveEmptyBody;

  /// A trip without a driver.
  ///
  /// In en, this message translates to:
  /// **'No driver'**
  String get noDriver;

  /// Trip status.
  ///
  /// In en, this message translates to:
  /// **'Scheduled'**
  String get tripScheduled;

  /// Trip status.
  ///
  /// In en, this message translates to:
  /// **'Boarding'**
  String get tripBoarding;

  /// Trip status in progress.
  ///
  /// In en, this message translates to:
  /// **'On the road'**
  String get tripOnTheRoad;

  /// Trip status.
  ///
  /// In en, this message translates to:
  /// **'Paused'**
  String get tripPaused;

  /// Trip status.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get tripCompleted;

  /// Trip status.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get tripCancelled;

  /// No position for a minute or more.
  ///
  /// In en, this message translates to:
  /// **'No signal'**
  String get tripNoSignal;

  /// Table column.
  ///
  /// In en, this message translates to:
  /// **'Vehicle'**
  String get colVehicle;

  /// Table column.
  ///
  /// In en, this message translates to:
  /// **'Driver'**
  String get colDriver;

  /// Table column.
  ///
  /// In en, this message translates to:
  /// **'Route'**
  String get colRoute;

  /// Table column.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get colStatus;

  /// Table column.
  ///
  /// In en, this message translates to:
  /// **'Last seen'**
  String get colLastSeen;

  /// Table column.
  ///
  /// In en, this message translates to:
  /// **'Registration'**
  String get colRegistration;

  /// Table column.
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get colType;

  /// Table column.
  ///
  /// In en, this message translates to:
  /// **'Make and model'**
  String get colMakeModel;

  /// Table column.
  ///
  /// In en, this message translates to:
  /// **'Seats'**
  String get colSeats;

  /// Table column.
  ///
  /// In en, this message translates to:
  /// **'Document'**
  String get colDocument;

  /// Table column.
  ///
  /// In en, this message translates to:
  /// **'Expires'**
  String get colExpires;

  /// Table column.
  ///
  /// In en, this message translates to:
  /// **'Uploaded'**
  String get colUploaded;

  /// Table column.
  ///
  /// In en, this message translates to:
  /// **'Phone'**
  String get colPhone;

  /// Table column.
  ///
  /// In en, this message translates to:
  /// **'Vehicles'**
  String get colVehicles;

  /// Approval or document status.
  ///
  /// In en, this message translates to:
  /// **'Pending'**
  String get statusPending;

  /// Approval or document status.
  ///
  /// In en, this message translates to:
  /// **'Under review'**
  String get statusUnderReview;

  /// Approval or document status.
  ///
  /// In en, this message translates to:
  /// **'Approved'**
  String get statusApproved;

  /// Approval or document status.
  ///
  /// In en, this message translates to:
  /// **'Rejected'**
  String get statusRejected;

  /// Approval or document status.
  ///
  /// In en, this message translates to:
  /// **'Suspended'**
  String get statusSuspended;

  /// Approval or document status.
  ///
  /// In en, this message translates to:
  /// **'Expired'**
  String get statusExpired;

  /// F-05 line under the title.
  ///
  /// In en, this message translates to:
  /// **'{all, plural, =1{1 vehicle} other{{all} vehicles}} · {approved} approved'**
  String vehiclesCount(int all, int approved);

  /// F-05 empty.
  ///
  /// In en, this message translates to:
  /// **'No vehicles yet'**
  String get vehiclesEmpty;

  /// F-05 empty line.
  ///
  /// In en, this message translates to:
  /// **'Add a vehicle. TroSky checks it and its documents before it can run trips.'**
  String get vehiclesEmptyBody;

  /// A vehicle row read out.
  ///
  /// In en, this message translates to:
  /// **'{registration}, {status}. Open'**
  String vehicleRowLabel(String registration, String status);

  /// F-05 button.
  ///
  /// In en, this message translates to:
  /// **'Add vehicle'**
  String get vehicleAdd;

  /// F-05 dialog title.
  ///
  /// In en, this message translates to:
  /// **'Add a vehicle'**
  String get vehicleAddTitle;

  /// F-05 field.
  ///
  /// In en, this message translates to:
  /// **'Registration number'**
  String get vehicleRegistration;

  /// F-05 field hint.
  ///
  /// In en, this message translates to:
  /// **'GR 4821-22'**
  String get vehicleRegistrationHint;

  /// F-05 invalid.
  ///
  /// In en, this message translates to:
  /// **'Enter the registration number (3 to 20 characters).'**
  String get vehicleRegistrationInvalid;

  /// F-05 field.
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get vehicleType;

  /// F-05 field.
  ///
  /// In en, this message translates to:
  /// **'Passenger seats'**
  String get vehicleCapacity;

  /// F-05 field hint.
  ///
  /// In en, this message translates to:
  /// **'14'**
  String get vehicleCapacityHint;

  /// F-05 invalid.
  ///
  /// In en, this message translates to:
  /// **'Enter the number of passenger seats (1 to 200).'**
  String get vehicleCapacityInvalid;

  /// F-05 field.
  ///
  /// In en, this message translates to:
  /// **'Make'**
  String get vehicleMake;

  /// F-05 field hint.
  ///
  /// In en, this message translates to:
  /// **'Toyota'**
  String get vehicleMakeHint;

  /// F-05 field.
  ///
  /// In en, this message translates to:
  /// **'Model'**
  String get vehicleModel;

  /// F-05 field hint.
  ///
  /// In en, this message translates to:
  /// **'Hiace'**
  String get vehicleModelHint;

  /// F-05 field.
  ///
  /// In en, this message translates to:
  /// **'Year'**
  String get vehicleYear;

  /// F-05 field hint.
  ///
  /// In en, this message translates to:
  /// **'2019'**
  String get vehicleYearHint;

  /// F-05 invalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a year from 1970.'**
  String get vehicleYearInvalid;

  /// Vehicle detail: when it was added.
  ///
  /// In en, this message translates to:
  /// **'Added'**
  String get vehicleAdded;

  /// Vehicle detail card title.
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get vehicleDetails;

  /// Vehicle detail line under the title.
  ///
  /// In en, this message translates to:
  /// **'{type} · {makeModel}'**
  String vehicleSubtitle(String type, String makeModel);

  /// Vehicle detail note until approved.
  ///
  /// In en, this message translates to:
  /// **'TroSky checks this vehicle and its documents before it can run trips. Upload its registration, insurance and roadworthiness certificate below.'**
  String get vehicleNotApproved;

  /// Vehicle detail drivers empty.
  ///
  /// In en, this message translates to:
  /// **'No drivers on this vehicle'**
  String get vehicleNoDrivers;

  /// Vehicle detail drivers empty, vehicle not approved.
  ///
  /// In en, this message translates to:
  /// **'You can assign drivers now; they can drive it once it\'s approved.'**
  String get vehicleNoDriversPending;

  /// Back link on a vehicle.
  ///
  /// In en, this message translates to:
  /// **'Back to vehicles'**
  String get backToVehicles;

  /// Vehicle type.
  ///
  /// In en, this message translates to:
  /// **'Bus'**
  String get vehicleTypeBus;

  /// Vehicle type.
  ///
  /// In en, this message translates to:
  /// **'Minibus (trotro)'**
  String get vehicleTypeMinibus;

  /// Vehicle type.
  ///
  /// In en, this message translates to:
  /// **'Shuttle'**
  String get vehicleTypeShuttle;

  /// Vehicle type.
  ///
  /// In en, this message translates to:
  /// **'Car'**
  String get vehicleTypeSedan;

  /// Vehicle type.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get vehicleTypeOther;

  /// F-06 card title.
  ///
  /// In en, this message translates to:
  /// **'Documents'**
  String get docTitle;

  /// F-06 empty.
  ///
  /// In en, this message translates to:
  /// **'No documents yet'**
  String get docEmpty;

  /// F-06 empty line.
  ///
  /// In en, this message translates to:
  /// **'Upload the registration, insurance and roadworthiness certificate.'**
  String get docEmptyBody;

  /// A document row read out.
  ///
  /// In en, this message translates to:
  /// **'{type}, {status}. Open'**
  String docRowLabel(String type, String status);

  /// F-06 button.
  ///
  /// In en, this message translates to:
  /// **'Upload'**
  String get docUpload;

  /// F-06 dialog title.
  ///
  /// In en, this message translates to:
  /// **'Upload a document'**
  String get docUploadTitle;

  /// F-06 field.
  ///
  /// In en, this message translates to:
  /// **'Document'**
  String get docType;

  /// F-06 field.
  ///
  /// In en, this message translates to:
  /// **'Expires on'**
  String get docExpiry;

  /// F-06 picks the expiry date.
  ///
  /// In en, this message translates to:
  /// **'Choose date'**
  String get docExpiryChoose;

  /// F-06 with no date.
  ///
  /// In en, this message translates to:
  /// **'No expiry date'**
  String get docNoExpiry;

  /// F-06 field.
  ///
  /// In en, this message translates to:
  /// **'File'**
  String get docFile;

  /// Under the file chooser.
  ///
  /// In en, this message translates to:
  /// **'PDF, JPG or PNG, up to 5 MB. Bigger photos are made smaller for you.'**
  String get docFileHint;

  /// F-06 opens the file chooser.
  ///
  /// In en, this message translates to:
  /// **'Choose file'**
  String get docFileChoose;

  /// F-06 the chosen file.
  ///
  /// In en, this message translates to:
  /// **'{name} ({size})'**
  String docFileChosen(String name, String size);

  /// F-06 with no file.
  ///
  /// In en, this message translates to:
  /// **'Choose the file to upload.'**
  String get docChooseFirst;

  /// F-06 wrong file type.
  ///
  /// In en, this message translates to:
  /// **'Upload a PDF, JPG or PNG.'**
  String get docWrongType;

  /// Error.
  ///
  /// In en, this message translates to:
  /// **'The file must be 5 MB or smaller.'**
  String get docTooLarge;

  /// F-06, while a big photo is made smaller.
  ///
  /// In en, this message translates to:
  /// **'Getting your photo ready…'**
  String get docPreparing;

  /// F-06 file couldn't be read.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t read that file. Choose it again.'**
  String get docUnreadable;

  /// F-06 view failed.
  ///
  /// In en, this message translates to:
  /// **'The document couldn\'t be opened. Try again.'**
  String get docOpenFailed;

  /// Document type.
  ///
  /// In en, this message translates to:
  /// **'Insurance'**
  String get docInsurance;

  /// Document type.
  ///
  /// In en, this message translates to:
  /// **'Vehicle registration'**
  String get docRegistration;

  /// Document type.
  ///
  /// In en, this message translates to:
  /// **'Roadworthiness certificate'**
  String get docRoadworthy;

  /// Document type.
  ///
  /// In en, this message translates to:
  /// **'Driver\'s licence'**
  String get docDriverLicense;

  /// Document type.
  ///
  /// In en, this message translates to:
  /// **'Profile photo'**
  String get docProfilePhoto;

  /// Document type.
  ///
  /// In en, this message translates to:
  /// **'Ghana Card'**
  String get docGhanaCard;

  /// Document type.
  ///
  /// In en, this message translates to:
  /// **'Police report'**
  String get docPoliceReport;

  /// Document type.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get docOther;

  /// F-07 card title.
  ///
  /// In en, this message translates to:
  /// **'Seat layout'**
  String get seatsTitle;

  /// F-07 empty.
  ///
  /// In en, this message translates to:
  /// **'No seat layout yet'**
  String get seatsEmpty;

  /// F-07 empty line.
  ///
  /// In en, this message translates to:
  /// **'Passengers pick their seat from it when they book.'**
  String get seatsEmptyBody;

  /// F-07 opens the editor with no layout.
  ///
  /// In en, this message translates to:
  /// **'Set up'**
  String get seatsSetUp;

  /// F-07 opens the editor.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get seatsEdit;

  /// F-07 dialog title.
  ///
  /// In en, this message translates to:
  /// **'Seats in {registration}'**
  String seatsEditTitle(String registration);

  /// F-07 summary.
  ///
  /// In en, this message translates to:
  /// **'{seats, plural, =1{1 seat} other{{seats} seats}} in {rows} rows of {columns}{name, select, other{ · {name}} empty{}}'**
  String seatsSummary(int seats, int rows, int columns, String name);

  /// F-07 field.
  ///
  /// In en, this message translates to:
  /// **'Layout name'**
  String get seatsName;

  /// F-07 field hint.
  ///
  /// In en, this message translates to:
  /// **'Hiace 14'**
  String get seatsNameHint;

  /// F-07 field.
  ///
  /// In en, this message translates to:
  /// **'Rows'**
  String get seatsRows;

  /// F-07 field.
  ///
  /// In en, this message translates to:
  /// **'Seats across'**
  String get seatsColumns;

  /// F-07 label over the seat kinds.
  ///
  /// In en, this message translates to:
  /// **'Tap a place to make it'**
  String get seatsBrush;

  /// F-07 count.
  ///
  /// In en, this message translates to:
  /// **'{count} of {capacity} seats'**
  String seatsCount(int count, int capacity);

  /// F-07 with no seat.
  ///
  /// In en, this message translates to:
  /// **'Add at least one seat.'**
  String get seatsNone;

  /// F-07 kind that takes a seat out.
  ///
  /// In en, this message translates to:
  /// **'No seat'**
  String get seatNone;

  /// Seat kind.
  ///
  /// In en, this message translates to:
  /// **'Seat'**
  String get seatStandard;

  /// Seat kind.
  ///
  /// In en, this message translates to:
  /// **'Window'**
  String get seatWindow;

  /// Seat kind.
  ///
  /// In en, this message translates to:
  /// **'Aisle'**
  String get seatAisle;

  /// Seat kind.
  ///
  /// In en, this message translates to:
  /// **'VIP'**
  String get seatVip;

  /// F-07 empty place read out.
  ///
  /// In en, this message translates to:
  /// **'Row {row}, place {column}: no seat'**
  String placeEmpty(int row, int column);

  /// F-07 seat read out.
  ///
  /// In en, this message translates to:
  /// **'Seat {number}, {type}, row {row}, place {column}'**
  String placeSeat(String number, String type, int row, int column);

  /// F-08 card title.
  ///
  /// In en, this message translates to:
  /// **'Drivers'**
  String get driversTitle;

  /// F-08 empty.
  ///
  /// In en, this message translates to:
  /// **'No drivers yet'**
  String get driversEmpty;

  /// F-08 empty line.
  ///
  /// In en, this message translates to:
  /// **'Assign a driver to a vehicle by their phone number.'**
  String get driversEmptyBody;

  /// F-08 empty with no vehicle.
  ///
  /// In en, this message translates to:
  /// **'Add a vehicle first, then assign drivers to it.'**
  String get driversEmptyNoVehicles;

  /// F-08 button.
  ///
  /// In en, this message translates to:
  /// **'Assign driver'**
  String get driverAssign;

  /// F-08 dialog title.
  ///
  /// In en, this message translates to:
  /// **'Assign a driver'**
  String get driverAssignTitle;

  /// F-08 dialog title for one vehicle.
  ///
  /// In en, this message translates to:
  /// **'Assign a driver to {registration}'**
  String driverAssignTo(String registration);

  /// F-08 field.
  ///
  /// In en, this message translates to:
  /// **'Driver\'s phone number'**
  String get driverPhone;

  /// F-08 field hint.
  ///
  /// In en, this message translates to:
  /// **'020 123 4567'**
  String get driverPhoneHint;

  /// F-08 field helper.
  ///
  /// In en, this message translates to:
  /// **'The number they signed up to TroSky with'**
  String get driverPhoneHelp;

  /// F-08 invalid phone.
  ///
  /// In en, this message translates to:
  /// **'Enter a Ghana phone number, like 020 123 4567.'**
  String get driverPhoneInvalid;

  /// F-08 searches.
  ///
  /// In en, this message translates to:
  /// **'Find driver'**
  String get driverFind;

  /// F-08 not found.
  ///
  /// In en, this message translates to:
  /// **'No approved TroSky driver uses this number.'**
  String get driverNotFound;

  /// F-08 field.
  ///
  /// In en, this message translates to:
  /// **'Vehicle'**
  String get driverVehicle;

  /// F-08 with no vehicle.
  ///
  /// In en, this message translates to:
  /// **'Choose a vehicle.'**
  String get driverNoVehicle;

  /// A driver with no name.
  ///
  /// In en, this message translates to:
  /// **'Driver'**
  String get driverNoName;

  /// F-08 conflict.
  ///
  /// In en, this message translates to:
  /// **'This driver is already on this vehicle.'**
  String get driverAlreadyAssigned;

  /// Takes a driver off a vehicle.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get unassign;

  /// Remove read out.
  ///
  /// In en, this message translates to:
  /// **'Remove {name} from this vehicle'**
  String unassignLabel(String name);

  /// Confirm title.
  ///
  /// In en, this message translates to:
  /// **'Remove driver?'**
  String get unassignTitle;

  /// Confirm text.
  ///
  /// In en, this message translates to:
  /// **'{name} won\'t drive {registration} any more. You can assign them again later.'**
  String unassignBody(String name, String registration);

  /// Sidebar and tab bar: the Earnings page (V4).
  ///
  /// In en, this message translates to:
  /// **'Earnings'**
  String get navEarnings;

  /// Sidebar and tab bar: the Alerts page (V6).
  ///
  /// In en, this message translates to:
  /// **'Alerts'**
  String get navAlerts;

  /// Opens the Account page (V7).
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get navAccount;

  /// V4 page title.
  ///
  /// In en, this message translates to:
  /// **'Fleet earnings'**
  String get earningsTitle;

  /// Under Earnings' title.
  ///
  /// In en, this message translates to:
  /// **'Passenger fares, all your fleets combined'**
  String get earningsSubtitle;

  /// V4 when the owner has no fleet.
  ///
  /// In en, this message translates to:
  /// **'No fleets yet, so nothing earned yet.'**
  String get earningsEmpty;

  /// V4: above the big number.
  ///
  /// In en, this message translates to:
  /// **'Total passenger fares'**
  String get earningsTotal;

  /// V4: under the big number.
  ///
  /// In en, this message translates to:
  /// **'All time, from completed bookings. This is what passengers paid, before the driver\'s share, and not your payout. TroSky\'s booking fee isn\'t included.'**
  String get earningsAllTime;

  /// V4 and V7: completed trips.
  ///
  /// In en, this message translates to:
  /// **'Trips completed'**
  String get earningsTrips;

  /// V4: average fares per completed trip.
  ///
  /// In en, this message translates to:
  /// **'Fares per completed trip'**
  String get earningsPerTrip;

  /// V4: the split by fleet.
  ///
  /// In en, this message translates to:
  /// **'Fares by fleet'**
  String get earningsByFleet;

  /// V4 row: one fleet's completed trips.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 trip completed} other{{count} trips completed}}'**
  String earningsFleetTrips(int count);

  /// V4 note: what is not shown yet.
  ///
  /// In en, this message translates to:
  /// **'Daily and per-vehicle earnings are coming'**
  String get earningsMoreSoon;

  /// V4 note body.
  ///
  /// In en, this message translates to:
  /// **'TroSky reports each fleet\'s totals today. Charts by day and by vehicle will show here once it reports those.'**
  String get earningsMoreSoonBody;

  /// V6 page title.
  ///
  /// In en, this message translates to:
  /// **'Maintenance and alerts'**
  String get alertsTitle;

  /// V6 subtitle with urgent alerts.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 urgent item needs attention} other{{count} urgent items need attention}}'**
  String alertsUrgent(int count);

  /// V6 subtitle with no urgent alerts.
  ///
  /// In en, this message translates to:
  /// **'Nothing urgent'**
  String get alertsNoneUrgent;

  /// V6 card title.
  ///
  /// In en, this message translates to:
  /// **'Vehicle papers'**
  String get alertsPapers;

  /// V6 when nothing needs attention.
  ///
  /// In en, this message translates to:
  /// **'All papers are in order'**
  String get alertsEmpty;

  /// V6 empty body.
  ///
  /// In en, this message translates to:
  /// **'Every vehicle has its registration, insurance and roadworthy certificate, approved and in date.'**
  String get alertsEmptyBody;

  /// V6 severity chip: missing, expired or rejected.
  ///
  /// In en, this message translates to:
  /// **'Urgent'**
  String get alertsLevelHigh;

  /// V6 severity chip: expires soon.
  ///
  /// In en, this message translates to:
  /// **'Soon'**
  String get alertsLevelMedium;

  /// V6 severity chip: waiting for TroSky.
  ///
  /// In en, this message translates to:
  /// **'In review'**
  String get alertsLevelLow;

  /// V6 alert title: required papers not uploaded.
  ///
  /// In en, this message translates to:
  /// **'Papers missing'**
  String get alertsMissingTitle;

  /// V6 alert detail: which papers are missing.
  ///
  /// In en, this message translates to:
  /// **'Upload: {types}'**
  String alertsMissing(String types);

  /// V6 alert detail.
  ///
  /// In en, this message translates to:
  /// **'Expired on {date}. Upload the renewed paper.'**
  String alertsExpired(String date);

  /// V6 alert detail with no date.
  ///
  /// In en, this message translates to:
  /// **'Expired. Upload the renewed paper.'**
  String get alertsExpiredNoDate;

  /// V6 alert detail with TroSky's reason.
  ///
  /// In en, this message translates to:
  /// **'Rejected: {reason}'**
  String alertsRejected(String reason);

  /// V6 alert detail with no reason.
  ///
  /// In en, this message translates to:
  /// **'Rejected. Upload a new copy.'**
  String get alertsRejectedNoReason;

  /// V6 alert detail.
  ///
  /// In en, this message translates to:
  /// **'Expires on {date}. Renew it before then.'**
  String alertsExpiresSoon(String date);

  /// V6 alert detail.
  ///
  /// In en, this message translates to:
  /// **'Waiting for TroSky to check it.'**
  String get alertsInReview;

  /// V6 row link to the vehicle page.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get alertsOpen;

  /// V6 note: what is not shown yet.
  ///
  /// In en, this message translates to:
  /// **'Service and mileage alerts are coming'**
  String get alertsMoreSoon;

  /// V6 note body.
  ///
  /// In en, this message translates to:
  /// **'Once vehicles report mileage and service dates, due services will show here too.'**
  String get alertsMoreSoonBody;

  /// V7 page title.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get accountTitle;

  /// V7: when the company joined.
  ///
  /// In en, this message translates to:
  /// **'Partner since {date}'**
  String accountSince(String date);

  /// V7 card title: the person.
  ///
  /// In en, this message translates to:
  /// **'Signed in as'**
  String get accountYou;

  /// V7 row label.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get accountName;

  /// V7 row label.
  ///
  /// In en, this message translates to:
  /// **'Phone'**
  String get accountPhone;

  /// V7 row label.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get accountEmail;

  /// V7 card title.
  ///
  /// In en, this message translates to:
  /// **'Fleet summary'**
  String get accountSummary;

  /// V7 row label.
  ///
  /// In en, this message translates to:
  /// **'Fleets'**
  String get accountFleets;

  /// V6 row: the vehicle and what the alert is about.
  ///
  /// In en, this message translates to:
  /// **'{plate} · {title}'**
  String alertsRowTitle(String plate, String title);

  /// V6 alert when one vehicle's papers failed to load.
  ///
  /// In en, this message translates to:
  /// **'Papers not loaded'**
  String get alertsUnavailableTitle;

  /// V6 alert detail.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load this vehicle\'s papers. Refresh to try again.'**
  String get alertsUnavailable;

  /// V7 under the company name, with a registration number.
  ///
  /// In en, this message translates to:
  /// **'Reg. {number} · Partner since {date}'**
  String accountRegistrationSince(String number, String date);

  /// Link on F-01 to the code sign-in.
  ///
  /// In en, this message translates to:
  /// **'Sign in with a code'**
  String get signInWithCode;

  /// Link on F-01 to the password reset.
  ///
  /// In en, this message translates to:
  /// **'Forgot password?'**
  String get signInForgot;

  /// Link back to F-01.
  ///
  /// In en, this message translates to:
  /// **'Back to sign in'**
  String get signInBack;

  /// On F-01 after an idle sign-out.
  ///
  /// In en, this message translates to:
  /// **'You were signed out because this page wasn\'t used for {minutes} minutes.'**
  String signInIdle(int minutes);

  /// Title of the code sign-in.
  ///
  /// In en, this message translates to:
  /// **'Sign in with a code'**
  String get codeTitle;

  /// Under the title of the code sign-in.
  ///
  /// In en, this message translates to:
  /// **'We\'ll send a 6-digit code to the phone or email on your account.'**
  String get codeSubtitle;

  /// Asks for a code.
  ///
  /// In en, this message translates to:
  /// **'Send code'**
  String get codeSend;

  /// After asking for a code; the same whether or not there is an account.
  ///
  /// In en, this message translates to:
  /// **'If {target} has a TroSky account, a 6-digit code is on its way to its phone or email.'**
  String codeSent(String target);

  /// The code field.
  ///
  /// In en, this message translates to:
  /// **'6-digit code'**
  String get codeLabel;

  /// Asks for another code.
  ///
  /// In en, this message translates to:
  /// **'Send a new code'**
  String get codeResend;

  /// Error: nothing typed.
  ///
  /// In en, this message translates to:
  /// **'Enter your phone number or email.'**
  String get codeIdentifierMissing;

  /// Error: the code is not 6 digits.
  ///
  /// In en, this message translates to:
  /// **'Enter the 6-digit code.'**
  String get codeMissing;

  /// Error: the code was refused, for whatever reason: wrong, expired, too many tries, or no account.
  ///
  /// In en, this message translates to:
  /// **'That code is wrong or has expired. Check it, or send a new one.'**
  String get codeWrong;

  /// Title of the password reset.
  ///
  /// In en, this message translates to:
  /// **'Reset your password'**
  String get forgotTitle;

  /// Sets the new password.
  ///
  /// In en, this message translates to:
  /// **'Save new password'**
  String get forgotSave;

  /// After a reset.
  ///
  /// In en, this message translates to:
  /// **'Your password is changed'**
  String get forgotDone;

  /// After a reset.
  ///
  /// In en, this message translates to:
  /// **'Every device was signed out. Sign in with your new password.'**
  String get forgotDoneBody;

  /// The new password field.
  ///
  /// In en, this message translates to:
  /// **'New password'**
  String get passwordNew;

  /// The current password field.
  ///
  /// In en, this message translates to:
  /// **'Current password'**
  String get passwordCurrent;

  /// The confirmation field.
  ///
  /// In en, this message translates to:
  /// **'Repeat the new password'**
  String get passwordConfirm;

  /// The password rule, under the field.
  ///
  /// In en, this message translates to:
  /// **'At least 8 characters, with a capital letter, a small letter and a number.'**
  String get passwordRule;

  /// Error: the password breaks the rule.
  ///
  /// In en, this message translates to:
  /// **'Use at least 8 characters, with a capital letter, a small letter and a number.'**
  String get passwordWeak;

  /// Error.
  ///
  /// In en, this message translates to:
  /// **'The two new passwords don\'t match.'**
  String get passwordMismatch;

  /// Error.
  ///
  /// In en, this message translates to:
  /// **'Choose a password that\'s different from the current one.'**
  String get passwordSame;

  /// Error.
  ///
  /// In en, this message translates to:
  /// **'That isn\'t your current password.'**
  String get passwordCurrentWrong;

  /// Error: no answer came back to a password change.
  ///
  /// In en, this message translates to:
  /// **'We lost the connection, so the password may already have changed. If Save says your current password is wrong, try the new one.'**
  String get passwordChangeUnsure;

  /// Error.
  ///
  /// In en, this message translates to:
  /// **'Enter your current password.'**
  String get passwordCurrentMissing;

  /// Opens the change password form, and its title.
  ///
  /// In en, this message translates to:
  /// **'Change password'**
  String get passwordChange;

  /// After a change.
  ///
  /// In en, this message translates to:
  /// **'Password changed. Your other devices were signed out.'**
  String get passwordChanged;

  /// The security card on Account.
  ///
  /// In en, this message translates to:
  /// **'Security'**
  String get securityTitle;

  /// The sessions list on Account.
  ///
  /// In en, this message translates to:
  /// **'Where you\'re signed in'**
  String get devicesTitle;

  /// Chip on the session in use.
  ///
  /// In en, this message translates to:
  /// **'This browser'**
  String get devicesThis;

  /// Under the session in use.
  ///
  /// In en, this message translates to:
  /// **'Active now'**
  String get devicesActive;

  /// Under another session.
  ///
  /// In en, this message translates to:
  /// **'Last active {date}'**
  String devicesLast(String date);

  /// A session without a device name.
  ///
  /// In en, this message translates to:
  /// **'Unknown device'**
  String get devicesUnknown;

  /// A session from a browser.
  ///
  /// In en, this message translates to:
  /// **'Web browser'**
  String get devicesBrowser;

  /// What a screen reader says for a session's Sign out.
  ///
  /// In en, this message translates to:
  /// **'Sign out {device}'**
  String devicesSignOutLabel(String device);

  /// Signs out every other session.
  ///
  /// In en, this message translates to:
  /// **'Sign out other devices'**
  String get devicesSignOutOthers;

  /// Confirm title.
  ///
  /// In en, this message translates to:
  /// **'Sign out {device}?'**
  String devicesSignOutOneTitle(String device);

  /// Confirm body.
  ///
  /// In en, this message translates to:
  /// **'It will need your password or a code to sign in again.'**
  String get devicesSignOutOneBody;

  /// Confirm title.
  ///
  /// In en, this message translates to:
  /// **'Sign out all other devices?'**
  String get devicesSignOutOthersTitle;

  /// Confirm body.
  ///
  /// In en, this message translates to:
  /// **'Phones and browsers using this account, the TroSky app included, will need to sign in again. This browser stays signed in.'**
  String get devicesSignOutOthersBody;

  /// Snackbar.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 device signed out} other{{count} devices signed out}}'**
  String devicesSignedOut(int count);

  /// Shows the whole sessions list.
  ///
  /// In en, this message translates to:
  /// **'Show all {count}'**
  String devicesShowAll(int count);

  /// The idle warning.
  ///
  /// In en, this message translates to:
  /// **'Are you still there?'**
  String get idleTitle;

  /// The idle warning.
  ///
  /// In en, this message translates to:
  /// **'To protect your company\'s data, you\'ll be signed out in less than {minutes} minutes.'**
  String idleBody(int minutes);

  /// Keeps the session.
  ///
  /// In en, this message translates to:
  /// **'Stay signed in'**
  String get idleStay;

  /// Opens a form to change something.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get edit;

  /// Title of the edit form for a fleet.
  ///
  /// In en, this message translates to:
  /// **'Edit fleet'**
  String get fleetEditTitle;

  /// What a screen reader says for a fleet's Edit.
  ///
  /// In en, this message translates to:
  /// **'Edit {name}'**
  String fleetEditLabel(String name);

  /// Title of the edit form for a vehicle.
  ///
  /// In en, this message translates to:
  /// **'Edit {plate}'**
  String vehicleEditTitle(String plate);

  /// In the edit form for a vehicle.
  ///
  /// In en, this message translates to:
  /// **'The registration number and type can\'t be changed here. If one is wrong, contact TroSky.'**
  String get vehicleEditNote;

  /// Error: a saved value was removed.
  ///
  /// In en, this message translates to:
  /// **'The make, model and year can be changed but not left empty.'**
  String get vehicleKeepValue;

  /// Error: fewer passengers than seats.
  ///
  /// In en, this message translates to:
  /// **'The seat layout has {seats} seats. Take seats out of the layout first.'**
  String vehicleCapacityBelowSeats(int seats);

  /// In the seat layout editor, when a layout exists.
  ///
  /// In en, this message translates to:
  /// **'Once passengers have booked seats in this vehicle, TroSky may refuse a new layout.'**
  String get seatsEditNote;

  /// Error: the server failed on a layout that already existed.
  ///
  /// In en, this message translates to:
  /// **'TroSky couldn\'t change this layout. A vehicle with bookings keeps the layout it has.'**
  String get seatsEditRefused;

  /// The search field on Vehicles.
  ///
  /// In en, this message translates to:
  /// **'Search registration, make or model'**
  String get searchVehicles;

  /// The search field on Drivers.
  ///
  /// In en, this message translates to:
  /// **'Search name, phone or registration'**
  String get searchDrivers;

  /// What a screen reader says for the status filter.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get filterStatus;

  /// The status filter's first choice.
  ///
  /// In en, this message translates to:
  /// **'All statuses'**
  String get filterAll;

  /// A search or filter with no results.
  ///
  /// In en, this message translates to:
  /// **'Nothing matches'**
  String get searchNone;

  /// Shows every row again.
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get searchClear;

  /// Shows more rows of a long table.
  ///
  /// In en, this message translates to:
  /// **'Show more ({count} left)'**
  String showMore(int count);

  /// Downloads the list as a spreadsheet file.
  ///
  /// In en, this message translates to:
  /// **'Export CSV'**
  String get exportCsv;

  /// The browser refused the download.
  ///
  /// In en, this message translates to:
  /// **'The file couldn\'t be saved. Try again.'**
  String get exportFailed;

  /// CSV column.
  ///
  /// In en, this message translates to:
  /// **'Fares (GHS)'**
  String get exportFares;

  /// CSV column.
  ///
  /// In en, this message translates to:
  /// **'Fleet'**
  String get exportFleet;

  /// CSV column.
  ///
  /// In en, this message translates to:
  /// **'Average rating'**
  String get exportRating;

  /// What a screen reader says for a vehicle on the map.
  ///
  /// In en, this message translates to:
  /// **'{plate}, {status}, last seen {time}'**
  String mapPin(String plate, String status, String time);

  /// Map button.
  ///
  /// In en, this message translates to:
  /// **'Zoom in'**
  String get mapZoomIn;

  /// Map button.
  ///
  /// In en, this message translates to:
  /// **'Zoom out'**
  String get mapZoomOut;

  /// Map button: every vehicle in view again.
  ///
  /// In en, this message translates to:
  /// **'Show all'**
  String get mapShowAll;

  /// F-04, over the map and list when the last refresh failed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t refresh. This may be out of date.'**
  String get liveOutOfDate;

  /// Under the map.
  ///
  /// In en, this message translates to:
  /// **'{shown} of {total} vehicles sent a position. The rest are in the list.'**
  String mapSomeMissing(int shown, int total);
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
      <String>['en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
