// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'TroSky Fleet';

  @override
  String get brand => 'TroSky';

  @override
  String get consoleLabel => 'Fleet console';

  @override
  String get loading => 'Loading';

  @override
  String get dash => '—';

  @override
  String get optional => 'Optional';

  @override
  String get cancel => 'Cancel';

  @override
  String get save => 'Save';

  @override
  String get retry => 'Try again';

  @override
  String get refresh => 'Refresh';

  @override
  String get signOut => 'Sign out';

  @override
  String priceCedis(String amount) {
    return '₵$amount';
  }

  @override
  String todayAt(String time) {
    return 'Today, $time';
  }

  @override
  String dayAt(String day, String time) {
    return '$day, $time';
  }

  @override
  String sizeMb(String size) {
    return '$size MB';
  }

  @override
  String sizeKb(int size) {
    return '$size KB';
  }

  @override
  String get errorOffline =>
      'Can\'t reach TroSky. Check your connection and try again.';

  @override
  String get errorRateLimited => 'Too many tries. Wait a minute and try again.';

  @override
  String get errorForbidden => 'This account can\'t do that.';

  @override
  String get errorNotFound =>
      'We couldn\'t find that. It may have been removed.';

  @override
  String get errorVehicleTaken =>
      'A vehicle with this registration number is already on TroSky.';

  @override
  String get errorSeatsOverCapacity =>
      'There are more seats than the vehicle carries. Take some out, or change its capacity.';

  @override
  String get errorConflict =>
      'That has changed since you opened it. Reload and try again.';

  @override
  String get errorValidation =>
      'Some details aren\'t right. Check them and try again.';

  @override
  String get errorGeneric => 'Something went wrong. Try again.';

  @override
  String get signInTitle => 'Fleet Console';

  @override
  String get signInSubtitle => 'Sign in to manage your vehicles and drivers';

  @override
  String get signInIdentifier => 'Phone number or email';

  @override
  String get signInIdentifierHint => '024 123 4567';

  @override
  String get signInPassword => 'Password';

  @override
  String get signInShowPassword => 'Show';

  @override
  String get signInHidePassword => 'Hide';

  @override
  String get signInButton => 'Sign in';

  @override
  String get signInMissing =>
      'Enter your phone number or email, and your password.';

  @override
  String get signInWrong =>
      'That phone number or email and password don\'t match.';

  @override
  String get signInLocked =>
      'Too many wrong tries. This account is locked for a while.';

  @override
  String get signInSuspended =>
      'This account is suspended. Contact TroSky support.';

  @override
  String get signInNoAccount =>
      'New to TroSky? Create your account in the TroSky app, then sign in here.';

  @override
  String get companyTitle => 'Set up your company';

  @override
  String get companySubtitle =>
      'Your business name is shown to TroSky when we check your vehicles';

  @override
  String get companyName => 'Business name';

  @override
  String get companyNameHint => 'Asante Transport Ltd';

  @override
  String get companyNameInvalid =>
      'Enter your business name (2 to 200 characters).';

  @override
  String get companyRegistration => 'Registration number';

  @override
  String get companyRegistrationHint => 'CS123456789';

  @override
  String get companyRegistrationInvalid =>
      'The registration number can be up to 50 characters.';

  @override
  String get companyButton => 'Continue';

  @override
  String get navOverview => 'Overview';

  @override
  String get navVehicles => 'Vehicles';

  @override
  String get navDrivers => 'Drivers';

  @override
  String get fleetLabel => 'Fleet';

  @override
  String get fleetNone => 'No fleet yet';

  @override
  String get fleetPickerHint => 'Switch fleet';

  @override
  String get fleetNew => 'New fleet';

  @override
  String get fleetNewTitle => 'New fleet';

  @override
  String get fleetName => 'Fleet name';

  @override
  String get fleetNameHint => 'Madina – Circle Express';

  @override
  String get fleetNameInvalid => 'Enter a fleet name (2 to 200 characters).';

  @override
  String get fleetDescription => 'Description';

  @override
  String get fleetDescriptionHint => 'The routes or area it serves';

  @override
  String get fleetCreate => 'Create fleet';

  @override
  String get fleetFirstTitle => 'Welcome to TroSky Fleet';

  @override
  String get fleetFirstBody =>
      'Create your first fleet to add vehicles and drivers.';

  @override
  String get kpiVehicles => 'Vehicles';

  @override
  String kpiTrips(String total) {
    return 'Trips completed of $total';
  }

  @override
  String get kpiRevenue => 'Passenger fares, all time';

  @override
  String kpiRating(String count) {
    return 'Average rating, $count ratings';
  }

  @override
  String get kpiNoRating => 'No ratings yet';

  @override
  String get liveTitle => 'On the road now';

  @override
  String get liveEmpty => 'No trips on the road';

  @override
  String get liveEmptyBody =>
      'Trips show here while they are boarding or driving.';

  @override
  String get noDriver => 'No driver';

  @override
  String get tripScheduled => 'Scheduled';

  @override
  String get tripBoarding => 'Boarding';

  @override
  String get tripOnTheRoad => 'On the road';

  @override
  String get tripPaused => 'Paused';

  @override
  String get tripCompleted => 'Completed';

  @override
  String get tripCancelled => 'Cancelled';

  @override
  String get tripNoSignal => 'No signal';

  @override
  String get colVehicle => 'Vehicle';

  @override
  String get colDriver => 'Driver';

  @override
  String get colRoute => 'Route';

  @override
  String get colStatus => 'Status';

  @override
  String get colLastSeen => 'Last seen';

  @override
  String get colRegistration => 'Registration';

  @override
  String get colType => 'Type';

  @override
  String get colMakeModel => 'Make and model';

  @override
  String get colSeats => 'Seats';

  @override
  String get colDocument => 'Document';

  @override
  String get colExpires => 'Expires';

  @override
  String get colUploaded => 'Uploaded';

  @override
  String get colPhone => 'Phone';

  @override
  String get colVehicles => 'Vehicles';

  @override
  String get statusPending => 'Pending';

  @override
  String get statusUnderReview => 'Under review';

  @override
  String get statusApproved => 'Approved';

  @override
  String get statusRejected => 'Rejected';

  @override
  String get statusSuspended => 'Suspended';

  @override
  String get statusExpired => 'Expired';

  @override
  String vehiclesCount(int all, int approved) {
    String _temp0 = intl.Intl.pluralLogic(
      all,
      locale: localeName,
      other: '$all vehicles',
      one: '1 vehicle',
    );
    return '$_temp0 · $approved approved';
  }

  @override
  String get vehiclesEmpty => 'No vehicles yet';

  @override
  String get vehiclesEmptyBody =>
      'Add a vehicle. TroSky checks it and its documents before it can run trips.';

  @override
  String vehicleRowLabel(String registration, String status) {
    return '$registration, $status. Open';
  }

  @override
  String get vehicleAdd => 'Add vehicle';

  @override
  String get vehicleAddTitle => 'Add a vehicle';

  @override
  String get vehicleRegistration => 'Registration number';

  @override
  String get vehicleRegistrationHint => 'GR 4821-22';

  @override
  String get vehicleRegistrationInvalid =>
      'Enter the registration number (3 to 20 characters).';

  @override
  String get vehicleType => 'Type';

  @override
  String get vehicleCapacity => 'Passenger seats';

  @override
  String get vehicleCapacityHint => '14';

  @override
  String get vehicleCapacityInvalid =>
      'Enter the number of passenger seats (1 to 200).';

  @override
  String get vehicleMake => 'Make';

  @override
  String get vehicleMakeHint => 'Toyota';

  @override
  String get vehicleModel => 'Model';

  @override
  String get vehicleModelHint => 'Hiace';

  @override
  String get vehicleYear => 'Year';

  @override
  String get vehicleYearHint => '2019';

  @override
  String get vehicleYearInvalid => 'Enter a year from 1970.';

  @override
  String get vehicleAdded => 'Added';

  @override
  String get vehicleDetails => 'Details';

  @override
  String vehicleSubtitle(String type, String makeModel) {
    return '$type · $makeModel';
  }

  @override
  String get vehicleNotApproved =>
      'TroSky checks this vehicle and its documents before it can run trips. Upload its registration, insurance and roadworthiness certificate below.';

  @override
  String get vehicleNoDrivers => 'No drivers on this vehicle';

  @override
  String get vehicleNoDriversPending =>
      'You can assign drivers now; they can drive it once it\'s approved.';

  @override
  String get backToVehicles => 'Back to vehicles';

  @override
  String get vehicleTypeBus => 'Bus';

  @override
  String get vehicleTypeMinibus => 'Minibus (trotro)';

  @override
  String get vehicleTypeShuttle => 'Shuttle';

  @override
  String get vehicleTypeSedan => 'Car';

  @override
  String get vehicleTypeOther => 'Other';

  @override
  String get docTitle => 'Documents';

  @override
  String get docEmpty => 'No documents yet';

  @override
  String get docEmptyBody =>
      'Upload the registration, insurance and roadworthiness certificate.';

  @override
  String docRowLabel(String type, String status) {
    return '$type, $status. Open';
  }

  @override
  String get docUpload => 'Upload';

  @override
  String get docUploadTitle => 'Upload a document';

  @override
  String get docType => 'Document';

  @override
  String get docExpiry => 'Expires on';

  @override
  String get docExpiryChoose => 'Choose date';

  @override
  String get docNoExpiry => 'No expiry date';

  @override
  String get docFile => 'File';

  @override
  String get docFileHint =>
      'PDF, JPG or PNG, up to 5 MB. Bigger photos are made smaller for you.';

  @override
  String get docFileChoose => 'Choose file';

  @override
  String docFileChosen(String name, String size) {
    return '$name ($size)';
  }

  @override
  String get docChooseFirst => 'Choose the file to upload.';

  @override
  String get docWrongType => 'Upload a PDF, JPG or PNG.';

  @override
  String get docTooLarge => 'The file must be 5 MB or smaller.';

  @override
  String get docPreparing => 'Getting your photo ready…';

  @override
  String get docUnreadable => 'We couldn\'t read that file. Choose it again.';

  @override
  String get docOpenFailed => 'The document couldn\'t be opened. Try again.';

  @override
  String get docInsurance => 'Insurance';

  @override
  String get docRegistration => 'Vehicle registration';

  @override
  String get docRoadworthy => 'Roadworthiness certificate';

  @override
  String get docDriverLicense => 'Driver\'s licence';

  @override
  String get docProfilePhoto => 'Profile photo';

  @override
  String get docGhanaCard => 'Ghana Card';

  @override
  String get docPoliceReport => 'Police report';

  @override
  String get docOther => 'Other';

  @override
  String get seatsTitle => 'Seat layout';

  @override
  String get seatsEmpty => 'No seat layout yet';

  @override
  String get seatsEmptyBody =>
      'Passengers pick their seat from it when they book.';

  @override
  String get seatsSetUp => 'Set up';

  @override
  String get seatsEdit => 'Edit';

  @override
  String seatsEditTitle(String registration) {
    return 'Seats in $registration';
  }

  @override
  String seatsSummary(int seats, int rows, int columns, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      seats,
      locale: localeName,
      other: '$seats seats',
      one: '1 seat',
    );
    String _temp1 = intl.Intl.selectLogic(name, {
      'other': ' · $name',
      'empty': '',
    });
    return '$_temp0 in $rows rows of $columns$_temp1';
  }

  @override
  String get seatsName => 'Layout name';

  @override
  String get seatsNameHint => 'Hiace 14';

  @override
  String get seatsRows => 'Rows';

  @override
  String get seatsColumns => 'Seats across';

  @override
  String get seatsBrush => 'Tap a place to make it';

  @override
  String seatsCount(int count, int capacity) {
    return '$count of $capacity seats';
  }

  @override
  String get seatsNone => 'Add at least one seat.';

  @override
  String get seatNone => 'No seat';

  @override
  String get seatStandard => 'Seat';

  @override
  String get seatWindow => 'Window';

  @override
  String get seatAisle => 'Aisle';

  @override
  String get seatVip => 'VIP';

  @override
  String placeEmpty(int row, int column) {
    return 'Row $row, place $column: no seat';
  }

  @override
  String placeSeat(String number, String type, int row, int column) {
    return 'Seat $number, $type, row $row, place $column';
  }

  @override
  String get driversTitle => 'Drivers';

  @override
  String get driversEmpty => 'No drivers yet';

  @override
  String get driversEmptyBody =>
      'Assign a driver to a vehicle by their phone number.';

  @override
  String get driversEmptyNoVehicles =>
      'Add a vehicle first, then assign drivers to it.';

  @override
  String get driverAssign => 'Assign driver';

  @override
  String get driverAssignTitle => 'Assign a driver';

  @override
  String driverAssignTo(String registration) {
    return 'Assign a driver to $registration';
  }

  @override
  String get driverPhone => 'Driver\'s phone number';

  @override
  String get driverPhoneHint => '020 123 4567';

  @override
  String get driverPhoneHelp => 'The number they signed up to TroSky with';

  @override
  String get driverPhoneInvalid =>
      'Enter a Ghana phone number, like 020 123 4567.';

  @override
  String get driverFind => 'Find driver';

  @override
  String get driverNotFound => 'No approved TroSky driver uses this number.';

  @override
  String get driverVehicle => 'Vehicle';

  @override
  String get driverNoVehicle => 'Choose a vehicle.';

  @override
  String get driverNoName => 'Driver';

  @override
  String get driverAlreadyAssigned => 'This driver is already on this vehicle.';

  @override
  String get unassign => 'Remove';

  @override
  String unassignLabel(String name) {
    return 'Remove $name from this vehicle';
  }

  @override
  String get unassignTitle => 'Remove driver?';

  @override
  String unassignBody(String name, String registration) {
    return '$name won\'t drive $registration any more. You can assign them again later.';
  }

  @override
  String get navEarnings => 'Earnings';

  @override
  String get navAlerts => 'Alerts';

  @override
  String get navAccount => 'Account';

  @override
  String get earningsTitle => 'Fleet earnings';

  @override
  String get earningsSubtitle => 'Passenger fares, all your fleets combined';

  @override
  String get earningsEmpty => 'No fleets yet, so nothing earned yet.';

  @override
  String get earningsTotal => 'Total passenger fares';

  @override
  String get earningsAllTime =>
      'All time, from completed bookings. This is what passengers paid, before the driver\'s share, and not your payout. TroSky\'s booking fee isn\'t included.';

  @override
  String get earningsTrips => 'Trips completed';

  @override
  String get earningsPerTrip => 'Fares per completed trip';

  @override
  String get earningsByFleet => 'Fares by fleet';

  @override
  String earningsFleetTrips(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString trips completed',
      one: '1 trip completed',
    );
    return '$_temp0';
  }

  @override
  String get earningsMoreSoon => 'Daily and per-vehicle earnings are coming';

  @override
  String get earningsMoreSoonBody =>
      'TroSky reports each fleet\'s totals today. Charts by day and by vehicle will show here once it reports those.';

  @override
  String get alertsTitle => 'Maintenance and alerts';

  @override
  String alertsUrgent(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count urgent items need attention',
      one: '1 urgent item needs attention',
    );
    return '$_temp0';
  }

  @override
  String get alertsNoneUrgent => 'Nothing urgent';

  @override
  String get alertsPapers => 'Vehicle papers';

  @override
  String get alertsEmpty => 'All papers are in order';

  @override
  String get alertsEmptyBody =>
      'Every vehicle has its registration, insurance and roadworthy certificate, approved and in date.';

  @override
  String get alertsLevelHigh => 'Urgent';

  @override
  String get alertsLevelMedium => 'Soon';

  @override
  String get alertsLevelLow => 'In review';

  @override
  String get alertsMissingTitle => 'Papers missing';

  @override
  String alertsMissing(String types) {
    return 'Upload: $types';
  }

  @override
  String alertsExpired(String date) {
    return 'Expired on $date. Upload the renewed paper.';
  }

  @override
  String get alertsExpiredNoDate => 'Expired. Upload the renewed paper.';

  @override
  String alertsRejected(String reason) {
    return 'Rejected: $reason';
  }

  @override
  String get alertsRejectedNoReason => 'Rejected. Upload a new copy.';

  @override
  String alertsExpiresSoon(String date) {
    return 'Expires on $date. Renew it before then.';
  }

  @override
  String get alertsInReview => 'Waiting for TroSky to check it.';

  @override
  String get alertsOpen => 'Open';

  @override
  String get alertsMoreSoon => 'Service and mileage alerts are coming';

  @override
  String get alertsMoreSoonBody =>
      'Once vehicles report mileage and service dates, due services will show here too.';

  @override
  String get accountTitle => 'Account';

  @override
  String accountSince(String date) {
    return 'Partner since $date';
  }

  @override
  String get accountYou => 'Signed in as';

  @override
  String get accountName => 'Name';

  @override
  String get accountPhone => 'Phone';

  @override
  String get accountEmail => 'Email';

  @override
  String get accountSummary => 'Fleet summary';

  @override
  String get accountFleets => 'Fleets';

  @override
  String alertsRowTitle(String plate, String title) {
    return '$plate · $title';
  }

  @override
  String get alertsUnavailableTitle => 'Papers not loaded';

  @override
  String get alertsUnavailable =>
      'Couldn\'t load this vehicle\'s papers. Refresh to try again.';

  @override
  String accountRegistrationSince(String number, String date) {
    return 'Reg. $number · Partner since $date';
  }

  @override
  String get signInWithCode => 'Sign in with a code';

  @override
  String get signInForgot => 'Forgot password?';

  @override
  String get signInBack => 'Back to sign in';

  @override
  String signInIdle(int minutes) {
    return 'You were signed out because this page wasn\'t used for $minutes minutes.';
  }

  @override
  String get codeTitle => 'Sign in with a code';

  @override
  String get codeSubtitle =>
      'We\'ll send a 6-digit code to the phone or email on your account.';

  @override
  String get codeSend => 'Send code';

  @override
  String codeSent(String target) {
    return 'If $target has a TroSky account, a 6-digit code is on its way to its phone or email.';
  }

  @override
  String get codeLabel => '6-digit code';

  @override
  String get codeResend => 'Send a new code';

  @override
  String get codeIdentifierMissing => 'Enter your phone number or email.';

  @override
  String get codeMissing => 'Enter the 6-digit code.';

  @override
  String get codeWrong =>
      'That code is wrong or has expired. Check it, or send a new one.';

  @override
  String get forgotTitle => 'Reset your password';

  @override
  String get forgotSave => 'Save new password';

  @override
  String get forgotDone => 'Your password is changed';

  @override
  String get forgotDoneBody =>
      'Every device was signed out. Sign in with your new password.';

  @override
  String get passwordNew => 'New password';

  @override
  String get passwordCurrent => 'Current password';

  @override
  String get passwordConfirm => 'Repeat the new password';

  @override
  String get passwordRule =>
      'At least 8 characters, with a capital letter, a small letter and a number.';

  @override
  String get passwordWeak =>
      'Use at least 8 characters, with a capital letter, a small letter and a number.';

  @override
  String get passwordMismatch => 'The two new passwords don\'t match.';

  @override
  String get passwordSame =>
      'Choose a password that\'s different from the current one.';

  @override
  String get passwordCurrentWrong => 'That isn\'t your current password.';

  @override
  String get passwordChangeUnsure =>
      'We lost the connection, so the password may already have changed. If Save says your current password is wrong, try the new one.';

  @override
  String get passwordCurrentMissing => 'Enter your current password.';

  @override
  String get passwordChange => 'Change password';

  @override
  String get passwordChanged =>
      'Password changed. Your other devices were signed out.';

  @override
  String get securityTitle => 'Security';

  @override
  String get devicesTitle => 'Where you\'re signed in';

  @override
  String get devicesThis => 'This browser';

  @override
  String get devicesActive => 'Active now';

  @override
  String devicesLast(String date) {
    return 'Last active $date';
  }

  @override
  String get devicesUnknown => 'Unknown device';

  @override
  String get devicesBrowser => 'Web browser';

  @override
  String devicesSignOutLabel(String device) {
    return 'Sign out $device';
  }

  @override
  String get devicesSignOutOthers => 'Sign out other devices';

  @override
  String devicesSignOutOneTitle(String device) {
    return 'Sign out $device?';
  }

  @override
  String get devicesSignOutOneBody =>
      'It will need your password or a code to sign in again.';

  @override
  String get devicesSignOutOthersTitle => 'Sign out all other devices?';

  @override
  String get devicesSignOutOthersBody =>
      'Phones and browsers using this account, the TroSky app included, will need to sign in again. This browser stays signed in.';

  @override
  String devicesSignedOut(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count devices signed out',
      one: '1 device signed out',
    );
    return '$_temp0';
  }

  @override
  String devicesShowAll(int count) {
    return 'Show all $count';
  }

  @override
  String get idleTitle => 'Are you still there?';

  @override
  String idleBody(int minutes) {
    return 'To protect your company\'s data, you\'ll be signed out in less than $minutes minutes.';
  }

  @override
  String get idleStay => 'Stay signed in';

  @override
  String get edit => 'Edit';

  @override
  String get fleetEditTitle => 'Edit fleet';

  @override
  String fleetEditLabel(String name) {
    return 'Edit $name';
  }

  @override
  String vehicleEditTitle(String plate) {
    return 'Edit $plate';
  }

  @override
  String get vehicleEditNote =>
      'The registration number and type can\'t be changed here. If one is wrong, contact TroSky.';

  @override
  String get vehicleKeepValue =>
      'The make, model and year can be changed but not left empty.';

  @override
  String vehicleCapacityBelowSeats(int seats) {
    return 'The seat layout has $seats seats. Take seats out of the layout first.';
  }

  @override
  String get seatsEditNote =>
      'Once passengers have booked seats in this vehicle, TroSky may refuse a new layout.';

  @override
  String get seatsEditRefused =>
      'TroSky couldn\'t change this layout. A vehicle with bookings keeps the layout it has.';

  @override
  String get searchVehicles => 'Search registration, make or model';

  @override
  String get searchDrivers => 'Search name, phone or registration';

  @override
  String get filterStatus => 'Status';

  @override
  String get filterAll => 'All statuses';

  @override
  String get searchNone => 'Nothing matches';

  @override
  String get searchClear => 'Clear search';

  @override
  String showMore(int count) {
    return 'Show more ($count left)';
  }

  @override
  String get exportCsv => 'Export CSV';

  @override
  String get exportFailed => 'The file couldn\'t be saved. Try again.';

  @override
  String get exportFares => 'Fares (GHS)';

  @override
  String get exportFleet => 'Fleet';

  @override
  String get exportRating => 'Average rating';

  @override
  String mapPin(String plate, String status, String time) {
    return '$plate, $status, last seen $time';
  }

  @override
  String get mapZoomIn => 'Zoom in';

  @override
  String get mapZoomOut => 'Zoom out';

  @override
  String get mapShowAll => 'Show all';

  @override
  String get liveOutOfDate => 'Couldn\'t refresh. This may be out of date.';

  @override
  String mapSomeMissing(int shown, int total) {
    return '$shown of $total vehicles sent a position. The rest are in the list.';
  }
}
