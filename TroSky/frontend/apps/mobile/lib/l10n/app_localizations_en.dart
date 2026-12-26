// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get splashTagline => 'Your Journey. On Time.';

  @override
  String get splashSubtitle => 'Ghana\'s Shared Transport Platform';

  @override
  String get splashLoading => 'Loading';

  @override
  String get onboardingSkip => 'Skip';

  @override
  String get onboardingNext => 'Next';

  @override
  String get onboardingGetStarted => 'Get Started';

  @override
  String onboardingPageOf(int page, int count) {
    return 'Page $page of $count';
  }

  @override
  String get onboarding1Title => 'Book a Seat,\nNot a Whole Car';

  @override
  String get onboarding1Body =>
      'Find a shared vehicle going your way, book a single seat, and split the fare with fellow riders.';

  @override
  String get onboarding2Title => 'Share the Ride,\nSplit the Fare';

  @override
  String get onboarding2Body =>
      'As more passengers board, the cost splits between you, so you pay a fraction of what a private ride would cost.';

  @override
  String get onboarding3Title => 'Subscribe Your\nDaily Commute';

  @override
  String get onboarding3Body =>
      'Set up a recurring commute, your vehicle, guaranteed, every morning and evening.';

  @override
  String get welcomeTitle => 'Welcome to TroSky';

  @override
  String get welcomeSubtitle => 'Your journey. On time. Every time.';

  @override
  String get phoneLabel => 'PHONE NUMBER';

  @override
  String get phoneHint => 'XX XXX XXXX';

  @override
  String get phoneCountry => 'Country: Ghana, +233';

  @override
  String get countrySheetTitle => 'Country';

  @override
  String get countryGhana => 'Ghana (+233)';

  @override
  String get countryOnlyGhana => 'TroSky is only in Ghana for now.';

  @override
  String get welcomeContinue => 'Continue';

  @override
  String get welcomeOrContinueWith => 'or continue with';

  @override
  String get welcomeContinueWithEmail => 'Continue with Email';

  @override
  String get welcomeGhanaCardBefore => 'Optionally verify your ';

  @override
  String get welcomeGhanaCardHighlight => 'Ghana Card';

  @override
  String get welcomeGhanaCardAfter =>
      ' for extra trust and higher wallet limits.';

  @override
  String get welcomeHaveAccount => 'Already have an account?';

  @override
  String get welcomeSignIn => 'Sign in';

  @override
  String get welcomeDriverPrompt => 'Driving for TroSky?';

  @override
  String get welcomeDriverAction => 'Sign up as a driver';

  @override
  String get welcomeDriverModePrompt => 'Signing up as a driver.';

  @override
  String get welcomeDriverModeAction => 'Sign up as a passenger instead';

  @override
  String get detailsTitle => 'Your details';

  @override
  String get detailsSubtitle => 'A few more details to create your account.';

  @override
  String get detailsSubtitleDriver =>
      'A few more details to create your driver account.';

  @override
  String get nameLabel => 'FULL NAME';

  @override
  String get nameHint => 'e.g. Ama Mensah';

  @override
  String get emailLabel => 'EMAIL';

  @override
  String get emailHint => 'you@gmail.com';

  @override
  String get emailHelper => 'Use your Gmail address';

  @override
  String get passwordLabel => 'PASSWORD';

  @override
  String get passwordHint => 'At least 8 characters';

  @override
  String get passwordShow => 'Show';

  @override
  String get passwordHide => 'Hide';

  @override
  String get passwordRuleLength => 'At least 8 characters';

  @override
  String get passwordRuleUpper => 'An upper-case letter';

  @override
  String get passwordRuleLower => 'A lower-case letter';

  @override
  String get passwordRuleDigit => 'A number';

  @override
  String get detailsCreateAccount => 'Create account';

  @override
  String get detailsLocationTitle => 'Confirm you\'re in Ghana';

  @override
  String get detailsLocationBody =>
      'TroSky is only available in Ghana for now. To create your account, we check your location once. It isn\'t saved.';

  @override
  String get detailsLocationNeeded =>
      'TroSky needs your location once to confirm you\'re in Ghana.';

  @override
  String get detailsLocationBlocked =>
      'TroSky needs your location once to confirm you\'re in Ghana. Location is blocked for TroSky: allow it in Settings.';

  @override
  String get detailsLocationServiceOff =>
      'TroSky needs your location once to confirm you\'re in Ghana. Turn on your phone\'s location, then try again.';

  @override
  String get detailsLocationNotFound =>
      'TroSky couldn\'t find your location to confirm you\'re in Ghana. Try again in a moment.';

  @override
  String get detailsLocationNotServed =>
      'TroSky is only available in Ghana for now.';

  @override
  String get detailsTryAgain => 'Try again';

  @override
  String get detailsOpenSettings => 'Open settings';

  @override
  String get codeTitle => 'Enter the code';

  @override
  String codeSentByText(String target) {
    return 'Code sent by text to $target';
  }

  @override
  String codeSentByEmail(String target) {
    return 'Code sent by email to $target';
  }

  @override
  String get codeSentToAccountEmail =>
      'Code sent to the email address on your account';

  @override
  String get codeFieldLabel => '6-digit code';

  @override
  String get codeVerify => 'Verify';

  @override
  String get codeResend => 'Resend code';

  @override
  String get codeResendPrompt => 'Didn\'t get it?';

  @override
  String codeResendIn(int seconds) {
    return 'Resend code in $seconds s';
  }

  @override
  String get codeResent => 'A new code is on its way.';

  @override
  String get codeNoAccountHint =>
      'No code? Check this number has a TroSky account.';

  @override
  String get signInTitle => 'Welcome back';

  @override
  String get signInSubtitle => 'Sign in to continue your journey.';

  @override
  String get signInUseEmail => 'Use email instead';

  @override
  String get signInUsePhone => 'Use phone instead';

  @override
  String get signInButton => 'Sign in';

  @override
  String get signInForgotPrompt => 'Forgot password?';

  @override
  String get signInWithCode => 'Sign in with a code';

  @override
  String get signInNewPrompt => 'New to TroSky?';

  @override
  String get signInCreateAccount => 'Create account';

  @override
  String get signInCodeTitle => 'Sign in with a code';

  @override
  String get signInCodeSubtitle => 'We\'ll send you a code.';

  @override
  String get signInSendCode => 'Send code';

  @override
  String get signInUsePassword => 'Use my password instead';

  @override
  String get backLabel => 'Back';

  @override
  String get errorPhoneInvalid => 'Enter a valid Ghana phone number.';

  @override
  String get errorNameRequired => 'Enter your full name.';

  @override
  String get errorEmailInvalid => 'Enter a valid email address.';

  @override
  String errorEmailDomain(String domains) {
    return 'Use your Gmail address ($domains).';
  }

  @override
  String get errorEmailTaken => 'This email already has a TroSky account.';

  @override
  String get errorPhoneTaken => 'This number already has a TroSky account.';

  @override
  String get errorPasswordRules => 'Your password needs all four of these.';

  @override
  String get errorPasswordRequired => 'Enter your password.';

  @override
  String get errorInvalidCredentials =>
      'That phone number, email or password isn\'t right.';

  @override
  String errorAccountLocked(String time) {
    return 'Too many wrong passwords. Try again after $time.';
  }

  @override
  String get errorAccountSuspended =>
      'This account is suspended. Contact TroSky support.';

  @override
  String errorRateLimited(int seconds) {
    return 'Too many tries. Wait $seconds s and try again.';
  }

  @override
  String get errorRateLimitedNoTime =>
      'Too many tries. Wait a moment and try again.';

  @override
  String errorRateLimitedMinutes(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: 'Too many tries. Wait $minutes minutes and try again.',
      one: 'Too many tries. Wait a minute and try again.',
    );
    return '$_temp0';
  }

  @override
  String errorRateLimitedHours(int hours) {
    String _temp0 = intl.Intl.pluralLogic(
      hours,
      locale: localeName,
      other: 'Too many tries. Wait $hours hours and try again.',
      one: 'Too many tries. Wait an hour and try again.',
    );
    return '$_temp0';
  }

  @override
  String get errorNetwork =>
      'No connection. Check your internet and try again.';

  @override
  String get errorTimeout => 'The network is slow right now. Try again.';

  @override
  String get errorGeneric => 'Something went wrong. Try again.';

  @override
  String get errorCodeInvalid =>
      'That code isn\'t right. Check it and try again.';

  @override
  String get errorCodeExpired => 'Code expired — resend';

  @override
  String get errorCodeAttempts => 'Too many wrong codes. Resend a new code.';

  @override
  String get errorCodeMissing =>
      'This code is no longer valid. Resend a new one.';

  @override
  String get errorNoAccount => 'No account for this number';

  @override
  String get roleNotDriverTitle => 'This account isn\'t a driver account yet';

  @override
  String get roleNotDriverBody =>
      'Become a driver to start driving with TroSky, or carry on as a passenger.';

  @override
  String get roleBecomeDriver => 'Become a driver';

  @override
  String get roleContinuePassenger => 'Continue as passenger';

  @override
  String get roleDriverAccountTitle => 'This is a driver account';

  @override
  String get roleDriverAccountBody => 'Switch to driver mode to continue.';

  @override
  String get roleSwitchToDriver => 'Switch to driver mode';

  @override
  String get roleUseAnotherAccount => 'Use another account';

  @override
  String get offlineBanner =>
      'You\'re offline. Showing your last saved details.';

  @override
  String get serverUnreachableBanner =>
      'The server isn\'t answering. Showing your last saved details.';

  @override
  String get serverWaking => 'Waking up the server… usually under a minute';

  @override
  String get offlineRetry => 'Retry';

  @override
  String get signOut => 'Sign out';

  @override
  String get tabHome => 'Home';

  @override
  String get tabTrips => 'Trips';

  @override
  String get tabWallet => 'Wallet';

  @override
  String get tabProfile => 'Profile';

  @override
  String get homeGreetingMorning => 'Good morning';

  @override
  String get homeGreetingAfternoon => 'Good afternoon';

  @override
  String get homeGreetingEvening => 'Good evening';

  @override
  String homeName(String name) {
    return '$name 👋';
  }

  @override
  String get homeNameFallback => 'Welcome 👋';

  @override
  String get homeLocationFallback => 'Accra';

  @override
  String homeLocationLabel(String place) {
    return 'Your area: $place';
  }

  @override
  String get homeLocationLoading => 'Finding your area';

  @override
  String get homeNotifications => 'Notifications';

  @override
  String get homeSearchHint => 'Where are you going?';

  @override
  String get homeSearchNow => 'Now';

  @override
  String get homeMyLocation => 'My location';

  @override
  String get mapFaceNorth => 'Turn the map to face north';

  @override
  String get homeSos => 'SOS';

  @override
  String get homeSosLabel => 'SOS, emergency help';

  @override
  String get homeYouAreHere => 'You are here';

  @override
  String homeVehicle(String route, int seats) {
    String _temp0 = intl.Intl.pluralLogic(
      seats,
      locale: localeName,
      other: '$seats seats free',
      one: '1 seat free',
    );
    return '$route, $_temp0';
  }

  @override
  String get homeVehiclesError => 'Couldn\'t load vehicles';

  @override
  String get homeMapLoading => 'Loading map';

  @override
  String get homeFavouriteRoutes => 'Favourite Routes';

  @override
  String get homeSeeAll => 'See all';

  @override
  String homeRoute(String origin, String destination) {
    return '$origin → $destination';
  }

  @override
  String get homeFavouritesEmpty => 'No favourite routes yet.';

  @override
  String get homeFavouritesError => 'Couldn\'t load your favourite routes.';

  @override
  String get homeFavouritesLoading => 'Loading favourite routes';

  @override
  String get homePromoEyebrow => 'TROSKY COMMUTE';

  @override
  String get homePromoTitle => 'Subscribe your commute';

  @override
  String get homePromoBody => 'A guaranteed seat on your daily route';

  @override
  String get homePromoAction => 'See plans';

  @override
  String get homeLocationPromptTitle => 'See rides near you';

  @override
  String get homeLocationPromptBody =>
      'TroSky uses your location to show the nearest stop and the vehicles around you. You can still search for trips without it.';

  @override
  String get homeLocationAllow => 'Allow location';

  @override
  String get homeLocationNotNow => 'Not now';

  @override
  String get homeLocationBlocked =>
      'Location is off for TroSky. Turn it on in Settings.';

  @override
  String get homeLocationServiceOff => 'Your phone\'s location is off.';

  @override
  String get homeLocationNotFound => 'Couldn\'t find your location.';

  @override
  String get homeOpenSettings => 'Settings';

  @override
  String get placeholderNotifications => 'Notifications';

  @override
  String get placeholderFavouriteRoutes => 'Favourite Routes';

  @override
  String get placeholderSos => 'SOS';

  @override
  String get placeholderSoon => 'This screen is coming soon.';

  @override
  String priceCedis(String amount) {
    return '₵$amount';
  }

  @override
  String distanceMetres(int metres) {
    return '$metres m';
  }

  @override
  String distanceKilometres(String kilometres) {
    return '$kilometres km';
  }

  @override
  String get vehicleBus => 'Bus';

  @override
  String get vehicleMinibus => 'Minibus';

  @override
  String get vehicleShuttle => 'Shuttle';

  @override
  String get vehicleSedan => 'Saloon Car';

  @override
  String get vehicleOther => 'Vehicle';

  @override
  String get searchLabel => 'Search';

  @override
  String get searchTitle => 'Where are you going?';

  @override
  String get searchFromLabel => 'From';

  @override
  String get searchToLabel => 'To';

  @override
  String get searchCurrentLocation => 'Current location';

  @override
  String get searchCurrentLocationHint => 'Board at the nearest stop';

  @override
  String get searchFromHint => 'Choose a pickup stop';

  @override
  String get searchToHint => 'Where to?';

  @override
  String get searchLocationOff => 'Location is off. Choose a pickup stop.';

  @override
  String get searchWhenNow => 'Now';

  @override
  String get searchWhenSchedule => 'Schedule';

  @override
  String get searchStopsHeading => 'Stops';

  @override
  String searchNoStops(String query) {
    return 'No stops match \"$query\".';
  }

  @override
  String searchPlaceNearestStops(String place) {
    return 'TroSky doesn\'t stop at $place yet. Nearest stops:';
  }

  @override
  String searchPlaceNoStopsNear(String place) {
    return 'TroSky doesn\'t stop at or near $place yet.';
  }

  @override
  String searchStopDistanceFrom(String distance, String place) {
    return '$distance from $place';
  }

  @override
  String get searchStopsError => 'Couldn\'t search stops.';

  @override
  String get searchTypeMore => 'Type 2 letters or more to search stops.';

  @override
  String get searchNearbyHeading => 'Nearby stops';

  @override
  String get searchRecentHeading => 'Recent searches';

  @override
  String get searchFavouritesHeading => 'Favourite routes';

  @override
  String get searchCurrentLocationShort => 'Current location';

  @override
  String get searchButton => 'Search';

  @override
  String searchStopDistance(String distance) {
    return '$distance away';
  }

  @override
  String get resultsRouteLabel => 'Route';

  @override
  String resultsJourney(String origin, String destination) {
    return '$origin → $destination';
  }

  @override
  String get resultsApproaching =>
      'Showing vehicles still approaching your stop';

  @override
  String get resultsShowAll => 'Show all';

  @override
  String get resultsHidePassed => 'Hide passed';

  @override
  String get filterNow => 'Now';

  @override
  String get filterSchedule => 'Schedule';

  @override
  String get filterCheapest => 'Cheapest';

  @override
  String get filterFastest => 'Fastest';

  @override
  String get filterMinibus => 'Minibus';

  @override
  String get resultsBestMatch => 'BEST MATCH';

  @override
  String resultsTimes(String departs, String eta) {
    return 'Departs $departs · ETA $eta';
  }

  @override
  String resultsDeparts(String departs) {
    return 'Departs $departs';
  }

  @override
  String resultsSeats(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count seats',
      one: '1 seat',
    );
    return '$_temp0';
  }

  @override
  String get resultsFull => 'Full';

  @override
  String get resultsPassed => 'Passed';

  @override
  String resultsApproachingBadge(int minutes) {
    return '~$minutes min away · approaching your stop';
  }

  @override
  String resultsBoardAt(String stop, String distance) {
    return 'Board at $stop · $distance away';
  }

  @override
  String resultsReachesStop(String stop, String time, String distance) {
    return 'Reaches $stop ~$time · $distance from you';
  }

  @override
  String resultsReachesStopNoDistance(String stop, String time) {
    return 'Reaches $stop ~$time';
  }

  @override
  String get filterSoonest => 'Soonest';

  @override
  String resultsBoardAtStop(String stop) {
    return 'Board at $stop';
  }

  @override
  String resultsSave(int percent) {
    return 'Save $percent%';
  }

  @override
  String get resultsPassedNote => 'Already passed your stop — unavailable';

  @override
  String resultsShowPassed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Show $count vehicles that already passed your stop',
      one: 'Show 1 vehicle that already passed your stop',
    );
    return '$_temp0';
  }

  @override
  String get resultsEmpty => 'No vehicles on this route right now';

  @override
  String get resultsTryAnotherTime => 'Try another time';

  @override
  String get resultsNoMoreToday => 'No more trips today';

  @override
  String get resultsNoMoreTodaySubline =>
      'Showing tomorrow\'s first trips instead';

  @override
  String resultsTomorrowChip(String date) {
    return 'Tomorrow · $date';
  }

  @override
  String resultsTomorrowSemantics(String date) {
    return 'Tomorrow\'s trips, $date';
  }

  @override
  String get resultsNoMinibus => 'No minibuses among these trips.';

  @override
  String get resultsShowAllVehicles => 'Show all vehicles';

  @override
  String get resultsLoadMoreError => 'Couldn\'t load more trips.';

  @override
  String get resultsNoPickup =>
      'No pickup stop is within walking distance of you.';

  @override
  String get resultsNoLocation => 'We couldn\'t find your location.';

  @override
  String get resultsChoosePickup => 'Choose a pickup stop';

  @override
  String get resultsSaveRoute => 'Save this route';

  @override
  String get resultsRouteSavedLabel => 'Saved to your favourite routes';

  @override
  String get resultsRouteSaved => 'Saved to your favourite routes.';

  @override
  String get resultsRouteExists => 'This route is already in your favourites.';

  @override
  String get resultsRouteLimit =>
      'You can save up to 20 routes. Remove one first.';

  @override
  String resultsTripLabel(
    String vehicle,
    String plate,
    String times,
    String seats,
  ) {
    return '$vehicle $plate. $times. $seats.';
  }

  @override
  String resultsWas(String price) {
    return 'was $price';
  }

  @override
  String get resultsLoading => 'Loading trips';

  @override
  String get seatsTitle => 'Choose Your Seat';

  @override
  String seatsSubtitle(
    String origin,
    String destination,
    String plate,
    String departs,
  ) {
    return '$origin → $destination · $plate · Departs $departs';
  }

  @override
  String seatsBookedSuffix(int total) {
    return '/$total booked';
  }

  @override
  String seatsBookedLabel(int booked, int total) {
    return '$booked of $total seats booked';
  }

  @override
  String get seatsLegendAvailable => 'Available';

  @override
  String get seatsLegendTaken => 'Taken';

  @override
  String get seatsLegendSelected => 'Selected';

  @override
  String seatLabel(String number) {
    return 'Seat $number';
  }

  @override
  String seatLabelTaken(String number) {
    return 'Seat $number, taken';
  }

  @override
  String seatLabelSelected(String number) {
    return 'Seat $number, selected';
  }

  @override
  String get seatsOneSelected => '1 seat selected';

  @override
  String seatsManySelected(int count) {
    return '$count seats selected (group booking)';
  }

  @override
  String seatsList(String seats) {
    return 'Seats: $seats';
  }

  @override
  String get seatsClear => 'Clear';

  @override
  String get seatsYouPayNow => 'You pay now';

  @override
  String seatsPriceTimes(String price, int count) {
    return '$price × $count seats';
  }

  @override
  String seatsDropsTo(String price) {
    return '↓ Drops to $price';
  }

  @override
  String get seatsAsMoreJoin => 'as more riders join';

  @override
  String seatsWas(String price) {
    return 'was $price';
  }

  @override
  String get seatsSelectToContinue => 'Select Seats to Continue';

  @override
  String seatsReserveOne(String number) {
    return 'Reserve Seat $number';
  }

  @override
  String seatsReserveMany(int count, String total) {
    return 'Reserve $count Seats · $total';
  }

  @override
  String seatsMax(int max) {
    return 'You can book up to $max seats at once.';
  }

  @override
  String seatsJustTaken(int count, String seats) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Seats $seats were just taken. Choose other seats.',
      one: 'Seat $seats was just taken. Choose another seat.',
    );
    return '$_temp0';
  }

  @override
  String get seatsTripClosed =>
      'This trip can no longer be booked. Choose another one.';

  @override
  String get seatsPickupPassed =>
      'This vehicle has already passed your pickup. Choose another one.';

  @override
  String get seatsStopsChanged =>
      'This trip no longer stops where you chose. Choose another one.';

  @override
  String get seatsBackToResults => 'Back to results';

  @override
  String get seatsLoading => 'Loading seats';

  @override
  String get seatsLoadError => 'Couldn\'t load the seats.';

  @override
  String get seatsNoVehicle =>
      'This trip has no vehicle yet, so its seats can\'t be chosen.';

  @override
  String get bookingPassengerFallback => 'TroSky passenger';

  @override
  String bookingGuestName(String firstName, int number) {
    return '$firstName\'s guest $number';
  }

  @override
  String bookingGuestFallback(int number) {
    return 'Guest $number';
  }

  @override
  String get paymentTitle => 'Payment';

  @override
  String get paymentSubtitle => 'Review and confirm your booking';

  @override
  String get paymentToday => 'Today';

  @override
  String get paymentTomorrow => 'Tomorrow';

  @override
  String get paymentVehicle => 'Vehicle';

  @override
  String paymentSeatsAnd(String seats, String last) {
    return '$seats & $last';
  }

  @override
  String get paymentWaitingTitle => 'Waiting for the driver to accept';

  @override
  String get paymentWaitingBody =>
      'Your seats are held. You\'ll pay only after the driver accepts.';

  @override
  String paymentAnswerWindow(int minutes) {
    return '$minutes-minute response window';
  }

  @override
  String paymentAnswerTimeLeft(String time) {
    return '$time left for the driver to answer';
  }

  @override
  String get paymentCancelRequest => 'Cancel request';

  @override
  String get paymentMovedUnanswered =>
      'The driver didn\'t respond, so we moved you to another vehicle.';

  @override
  String get paymentMovedDeclined =>
      'The driver couldn\'t take your booking, so we moved you to another vehicle.';

  @override
  String get paymentNewVehicle => 'New vehicle assigned';

  @override
  String get paymentNewDriverTitle => 'Waiting for the new driver to accept';

  @override
  String get paymentNewDriverBody =>
      'Your seats are held while the new driver reviews your booking.';

  @override
  String get paymentAccepted => 'Driver accepted your booking';

  @override
  String get paymentPayWithin => 'Pay within';

  @override
  String get paymentNotAcceptedTitle => 'No driver accepted your booking';

  @override
  String get paymentNotAcceptedBody =>
      'You haven\'t been charged. Your seats have been released.';

  @override
  String get paymentSearchAgain => 'Search again';

  @override
  String get paymentBackHome => 'Back to Home';

  @override
  String get paymentOffline => 'No connection. We\'ll keep checking.';

  @override
  String get paymentSeats => 'Seats';

  @override
  String get paymentTotal => 'Total';

  @override
  String get paymentCancel => 'Cancel booking';

  @override
  String get paymentCancelled =>
      'Booking cancelled. Your seats are free again.';

  @override
  String get paymentReleaseConfirm => 'Release seats';

  @override
  String get paymentReleased => 'Seats released. Choose again.';

  @override
  String get paymentExpired =>
      'Your seat hold has expired. Choose your seats again.';

  @override
  String get paymentExpiredHome => 'Your seat hold has expired.';

  @override
  String get tripsTitle => 'Trip History';

  @override
  String get tripsSpentThisMonth => 'Total Spent This Month';

  @override
  String get tripsStatTrips => 'Trips';

  @override
  String get tripsStatAvgFare => 'Avg Fare';

  @override
  String get tripsStatSaved => 'Saved';

  @override
  String get tripsTabUpcoming => 'Upcoming';

  @override
  String get tripsTabPast => 'Past';

  @override
  String get tripsYesterday => 'Yesterday';

  @override
  String tripsWhen(String day, String time) {
    return '$day, $time';
  }

  @override
  String get tripsLoading => 'Loading your trips';

  @override
  String get tripsEmptyUpcoming =>
      'No upcoming trips. Book a seat and it shows up here.';

  @override
  String get tripsEmptyPast => 'No past trips yet.';

  @override
  String get tripsFindRide => 'Find a ride';

  @override
  String get tripsLoadMoreError => 'Couldn\'t load more trips.';

  @override
  String get tripsOpenLabel => 'Opens the booking details';

  @override
  String get bookingStatusWaiting => 'Waiting for driver';

  @override
  String get bookingStatusPendingPayment => 'Pending payment';

  @override
  String get bookingStatusPaidUpcoming => 'Paid · Upcoming';

  @override
  String get bookingStatusPaidUnderWay => 'Paid · On the way';

  @override
  String get bookingStatusCompleted => 'Completed';

  @override
  String get bookingStatusCancelled => 'Cancelled';

  @override
  String get bookingStatusExpired => 'Expired';

  @override
  String get bookingDetailsTitle => 'Booking details';

  @override
  String get bookingCopyReference => 'Copy booking reference';

  @override
  String get bookingReferenceCopied => 'Booking reference copied';

  @override
  String bookingAboutMinutes(int minutes) {
    return 'About $minutes min';
  }

  @override
  String bookingArrival(String time) {
    return '~$time';
  }

  @override
  String get bookingVehicleDriver => 'Vehicle & driver';

  @override
  String get bookingSeats => 'Seats';

  @override
  String bookingPassengers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count passengers',
      one: '1 passenger',
    );
    return '$_temp0';
  }

  @override
  String bookingDriverRated(String rating) {
    return 'Rated $rating out of 5';
  }

  @override
  String get bookingFareBreakdown => 'Fare breakdown';

  @override
  String bookingFareLine(int count, String fare) {
    return '$count × $fare';
  }

  @override
  String get bookingServiceFee => 'Service fee';

  @override
  String get bookingPayNow => 'Pay now';

  @override
  String get bookingViewStatus => 'View status';

  @override
  String bookingRefunded(String amount) {
    return '$amount refunded';
  }

  @override
  String bookingRefundRequested(String amount) {
    return 'Refund of $amount requested';
  }

  @override
  String get bookingLoadError => 'Couldn\'t load this booking.';

  @override
  String get cancelSheetTitle => 'Cancel this booking?';

  @override
  String get cancelSheetSubtitle => 'Please tell us why you\'re cancelling.';

  @override
  String get cancelReasonPlans => 'Change of plans';

  @override
  String get cancelReasonAnotherRide => 'Found another ride';

  @override
  String get cancelReasonTime => 'Departure time doesn\'t suit me';

  @override
  String get cancelReasonOther => 'Other';

  @override
  String get bookingCancelledByYou => 'Cancelled by you';

  @override
  String get bookingCancelledByTroSky => 'Cancelled by TroSky';

  @override
  String bookingCancelledLine(String by, String reason) {
    return '$by · $reason';
  }

  @override
  String get bookingExpiredLine => 'Expired · Not paid in time';

  @override
  String cancelRefundTitle(String amount) {
    return 'Refund: $amount';
  }

  @override
  String get cancelRefundBody =>
      'TroSky approves the refund, then it goes back the way you paid.';

  @override
  String get cancelReviewTitle => 'Your trip has started';

  @override
  String get cancelReviewBody =>
      'TroSky reviews cancellations once a trip is under way.';

  @override
  String get cancelConfirm => 'Cancel booking';

  @override
  String get cancelKeep => 'Keep booking';

  @override
  String get cancelledTitle => 'Booking cancelled';

  @override
  String get cancelledBody => 'Your seats have been released.';

  @override
  String get cancelledBackToTrips => 'Back to trips';

  @override
  String get cancelRequestedTitle => 'Cancellation requested';

  @override
  String get cancelRequestedBody =>
      'Your trip has already started, so TroSky reviews it. Your booking stays as it is until then.';

  @override
  String get paymentLeaveTitle => 'Leave payment?';

  @override
  String paymentLeaveBody(String time) {
    return 'Your seats stay held for $time. You can pay from Trips.';
  }

  @override
  String get paymentLeaveKeep => 'Keep seats & leave';

  @override
  String homeHeldSeats(String time) {
    return 'Seats held · $time left';
  }

  @override
  String get payWithLabel => 'Pay with';

  @override
  String get payWallet => 'TroSky Wallet';

  @override
  String payWalletBalance(String amount) {
    return 'Balance $amount';
  }

  @override
  String get payWalletBalanceUnknown => 'Balance unavailable';

  @override
  String payWalletNotEnough(String amount) {
    return 'Balance $amount · not enough';
  }

  @override
  String get payMomo => 'MTN MoMo';

  @override
  String get payChange => 'Change';

  @override
  String payButton(String amount) {
    return 'Pay $amount';
  }

  @override
  String get payMethodSheetTitle => 'Pay with';

  @override
  String payMethodSheetSubtitle(String amount) {
    return 'Choose how to pay $amount.';
  }

  @override
  String payMethodNotEnough(String amount) {
    return 'Not enough for $amount';
  }

  @override
  String get payAddNumber => '+ Add an MTN MoMo number';

  @override
  String get payAddNumberSave => 'Use this number';

  @override
  String get payNumberInvalid =>
      'Enter a valid MTN MoMo number, like 024 123 4567.';

  @override
  String get payApproveTitle => 'Approve on your phone';

  @override
  String payApproveBody(String amount, String number) {
    return 'We sent a request for $amount to $number. Enter your MoMo PIN in the prompt to pay.';
  }

  @override
  String payApproveBodyNoNumber(String amount) {
    return 'We sent a request for $amount to your MTN MoMo number. Enter your MoMo PIN in the prompt to pay.';
  }

  @override
  String get payApproveCaption => 'left to approve';

  @override
  String payApproveTimeLeft(String time) {
    return '$time left to approve the payment';
  }

  @override
  String get payNoPrompt => 'I didn\'t get a prompt';

  @override
  String get payNoPromptTitle => 'No prompt yet?';

  @override
  String get payNoPromptBody =>
      'MTN can take a minute to send it. Check that your phone is on and has signal. You can also dial *170#, then My Wallet, then My Approvals. If no prompt comes, the payment fails on its own, and then you can try again or pay another way.';

  @override
  String get payCheckAgain => 'Check again';

  @override
  String get payKeepWaiting => 'Keep waiting';

  @override
  String get paySuccessTitle => 'Payment successful';

  @override
  String paySuccessWallet(String amount) {
    return '$amount paid from your TroSky Wallet. Your seats are booked.';
  }

  @override
  String paySuccessMomo(String amount) {
    return '$amount paid with MTN MoMo. Your seats are booked.';
  }

  @override
  String get payReferenceLabel => 'Booking reference';

  @override
  String get payGoToTrips => 'Go to Trips';

  @override
  String get payFailedTitle => 'Payment failed';

  @override
  String get payFailedDeclined => 'The payment was declined on your phone.';

  @override
  String payFailedWallet(String amount) {
    return 'Your TroSky Wallet doesn\'t hold $amount.';
  }

  @override
  String get payFailedGeneric => 'The payment didn\'t go through.';

  @override
  String payFailedHeld(String time) {
    return 'You haven\'t been charged. Your seats are held for $time.';
  }

  @override
  String get payTryAgain => 'Try again';

  @override
  String get payChangeMethod => 'Change method';

  @override
  String get payTimedOutTitle => 'Time ran out';

  @override
  String get payTimedOutBody =>
      'Your seats were released because the payment wasn\'t approved in time. If it still goes through, TroSky refunds it.';

  @override
  String payLateBody(String amount) {
    return 'The payment came through after your seats were released, so TroSky refunds $amount.';
  }

  @override
  String get cancelRefundBodyWallet =>
      'Once TroSky approves the refund, it goes back to your TroSky Wallet.';

  @override
  String get cancelRefundBodyMomo =>
      'Once TroSky approves the refund, our team sends it back to your MTN MoMo number or your TroSky Wallet.';

  @override
  String get payFailedExpired => 'The prompt on your phone timed out.';

  @override
  String get payFailedMomoFunds => 'Your MTN MoMo balance was too low.';

  @override
  String get testerMenuTitle => 'Tester menu';

  @override
  String get testerMenuTriggerNote => 'Triggered from Home · tap greeting 7×';

  @override
  String get testerMenuBuildInfo => 'Build info';

  @override
  String get testerMenuCommit => 'Commit';

  @override
  String get testerMenuBuilt => 'Built';

  @override
  String get testerMenuApiBase => 'API';

  @override
  String get testerMenuMode => 'Mode';

  @override
  String get testerMenuAppVersion => 'App version';

  @override
  String get testerMenuModeMock => 'mock';

  @override
  String get testerMenuModeLive => 'staging';

  @override
  String get testerMenuNotSet => 'unset';

  @override
  String get testerMenuWakeServer => 'Wake server';

  @override
  String get testerMenuWakeOk => 'Server is awake';

  @override
  String get testerMenuWakeFail => 'Server didn\'t answer';

  @override
  String get testerMenuWakeMockMode =>
      'This is a mock build; no server to wake';

  @override
  String get testerMenuTopUp => 'Top up my wallet ₵100';

  @override
  String testerMenuTopUpOk(String balance) {
    return 'Wallet topped up. New balance: ₵$balance';
  }

  @override
  String get testerMenuTopUpMissing =>
      'Wallet top-up not supported by this backend (PR #53 not deployed).';

  @override
  String testerMenuTopUpError(String message) {
    return 'Top-up failed: $message';
  }

  @override
  String get testerMenuTopUpSignIn => 'Sign in first to top up your wallet';

  @override
  String get testerMenuShowOnboarding => 'Show onboarding again';

  @override
  String get testerMenuSignOut => 'Sign out & clear data';

  @override
  String get testerMenuCrashTest => 'Test the crash screen';

  @override
  String get ticketBoardingPass => 'BOARDING PASS';

  @override
  String ticketRouteHeadline(String from, String to) {
    return '$from → $to';
  }

  @override
  String get ticketScanSubline => 'Scan this code when boarding';

  @override
  String get ticketPillNotYetValid => 'Not yet valid';

  @override
  String get ticketPillReadyToBoard => 'Ready to Board';

  @override
  String ticketPillUsed(String time) {
    return 'Used · $time';
  }

  @override
  String get ticketPillExpired => 'Expired';

  @override
  String get ticketPillNotValid => 'Not valid';

  @override
  String get ticketSeat => 'Seat';

  @override
  String get ticketDeparts => 'Departs';

  @override
  String get ticketFare => 'Fare';

  @override
  String get ticketPaid => 'PAID';

  @override
  String get ticketVerifiedGhanaCard => 'Verified · Ghana Card';

  @override
  String get ticketCantScan => 'Can\'t scan? Show code';

  @override
  String ticketCountOf(int current, int total) {
    return '$current / $total';
  }

  @override
  String ticketSemanticLabel(String route, String time, String seat) {
    return 'Boarding QR for $route at $time, seat $seat';
  }

  @override
  String ticketPageDotsLabel(int current, int total) {
    return 'Ticket $current of $total';
  }

  @override
  String get ticketRetry => 'Retry';

  @override
  String get ticketSave => 'Save to Photos';

  @override
  String get ticketShare => 'Share';

  @override
  String get ticketOfflineTitle => 'Can\'t load ticket';

  @override
  String get ticketOfflineSubline => 'Reconnect to sync';

  @override
  String get ticketOfflineBanner => 'Showing last synced ticket';

  @override
  String get ticketError => 'Can\'t load your ticket. Pull down to retry.';

  @override
  String get ticketEmpty =>
      'No ticket yet. It appears after the booking is confirmed.';

  @override
  String get bookingShowTicket => 'Show ticket';

  @override
  String get bookingViewTripDetails => 'View trip details';

  @override
  String get tripDetailsTitle => 'Trip details';

  @override
  String get tripDetailsStatusUpcoming => 'Upcoming';

  @override
  String get tripDetailsStatusOnTheWay => 'On the way';

  @override
  String get tripDetailsStatusArrived => 'Arrived';

  @override
  String get tripDetailsStatusCancelled => 'Cancelled';

  @override
  String get tripDetailsSchedule => 'Schedule';

  @override
  String get tripDetailsStops => 'Stops';

  @override
  String get tripDetailsVehicle => 'Vehicle';

  @override
  String get tripDetailsDriver => 'Driver';

  @override
  String get tripDetailsYourSeats => 'Your seats';

  @override
  String get tripDetailsDeparts => 'Departs';

  @override
  String get tripDetailsArrives => 'Arrives';

  @override
  String get tripDetailsDuration => 'Duration';

  @override
  String get tripDetailsPlate => 'Plate';

  @override
  String tripDetailsDriverRating(String rating, int count) {
    return '$rating ($count)';
  }

  @override
  String get tripDetailsDriverUnrated => 'Not rated yet';

  @override
  String get tripDetailsDriverContactUnavailable =>
      'Driver contact unavailable';

  @override
  String get tripDetailsCallDriver => 'Call driver';

  @override
  String get tripDetailsTrackTrip => 'Track trip';

  @override
  String get tripDetailsTrackComingSoon =>
      'Live tracking coming in the next release';

  @override
  String get tripDetailsCancelBooking => 'Cancel booking';

  @override
  String get tripDetailsNotFound => 'This booking wasn\'t found.';

  @override
  String get tripDetailsOffline => 'Can\'t load trip details — reconnect';

  @override
  String get tripDetailsServerError =>
      'Something went wrong. Please try again.';

  @override
  String tripDetailsSeatRow(String seat, String name) {
    return 'Seat $seat · $name';
  }

  @override
  String get tripDetailsStopBoardingTag => 'Boarding here';

  @override
  String get tripDetailsStopAlightingTag => 'Getting off';

  @override
  String get tripDetailsDriverVerified => 'Verified';

  @override
  String get tripDetailsDriverVerificationPending => 'Verification pending';

  @override
  String get tripDetailsDriverVerifiedSemantics =>
      'Driver verification status: Verified';

  @override
  String get tripDetailsDriverVerificationPendingSemantics =>
      'Driver verification pending';

  @override
  String tripDetailsStopSemantics(
    int current,
    int total,
    String name,
    String kind,
  ) {
    return 'Stop $current of $total, $name, $kind';
  }

  @override
  String get tripDetailsStopBoardingSemantic => 'boarding';

  @override
  String get tripDetailsStopRegularSemantic => 'regular';

  @override
  String get trackTripStatusBoardingAtOrigin => 'Boarding at origin';

  @override
  String trackTripStatusArrivingIn(int minutes) {
    return 'Arriving in ~$minutes min';
  }

  @override
  String get trackTripStatusAtYourStop => 'At your stop';

  @override
  String get trackTripStatusOnTheWay => 'On the way';

  @override
  String get trackTripStatusOnTheWayToPickup => 'On the way to you';

  @override
  String trackTripStatusPickupIn(int minutes) {
    return 'At your pickup in ~$minutes min';
  }

  @override
  String get trackTripStatusAtPickup => 'At your pickup stop';

  @override
  String get trackTripStatusPaused => 'Trip paused';

  @override
  String get trackTripStatusCancelled => 'Trip cancelled';

  @override
  String get trackTripNoPosition => 'Waiting for the bus to share its location';

  @override
  String get trackTripNoAnswer =>
      'Can\'t get the bus\'s location right now. Trying again.';

  @override
  String get trackTripPositionOld => 'The bus\'s location is a little old';

  @override
  String trackTripLastSeen(int minutes) {
    return 'Bus last seen $minutes min ago';
  }

  @override
  String trackTripPickupPin(String stop) {
    return 'Your pickup, $stop';
  }

  @override
  String trackTripDropOffPin(String stop) {
    return 'Your stop, $stop';
  }

  @override
  String get trackTripRate => 'Rate your trip';

  @override
  String get trackTripDone => 'Done';

  @override
  String get trackTripShareSheetBody =>
      'Family or friends can follow your trip live from the link. Stop sharing at any time.';

  @override
  String get trackTripStatusCompleted => 'Trip completed';

  @override
  String trackTripEta(String time) {
    return 'ETA $time';
  }

  @override
  String get trackTripDestination => 'DESTINATION';

  @override
  String get trackTripLiveFare => 'Live fare';

  @override
  String get trackTripRiders => 'Riders';

  @override
  String get trackTripSeat => 'Seat';

  @override
  String get trackTripShare => 'Share Trip';

  @override
  String get trackTripSos => 'SOS';

  @override
  String get trackTripRecenter => 'Recentre map';

  @override
  String trackTripRidersOf(int current, int total) {
    return '$current / $total';
  }

  @override
  String trackTripSeatValue(String seat) {
    return '#$seat';
  }

  @override
  String trackTripShareText(
    String route,
    String time,
    String seat,
    String plate,
  ) {
    String _temp0 = intl.Intl.selectLogic(seat, {
      'none': '',
      'other': ' · Seat $seat',
    });
    return 'Tracking my trotro: $route · ETA $time$_temp0 · $plate';
  }

  @override
  String get trackTripFallbackBanner =>
      'Slow connection. Checking every few seconds';

  @override
  String get trackTripSosTitle => 'Emergency';

  @override
  String get trackTripSosBody =>
      'If you are in danger, call 191 (Ghana Police) now.';

  @override
  String get trackTripSosCall => 'Call 191';

  @override
  String trackTripSemanticsMap(String status) {
    return 'Live tracking map. $status';
  }

  @override
  String get walletTitle => 'Wallet';

  @override
  String get walletPaymentMethodsTitle => 'Payment Methods';

  @override
  String get walletRecentTransactions => 'Recent Transactions';

  @override
  String get walletSeeAll => 'See all';

  @override
  String get walletSeeLess => 'See less';

  @override
  String get walletAddMethod => '+ Add method';

  @override
  String get walletAddMethodTitle => 'Add a payment method';

  @override
  String get walletDefault => 'Default';

  @override
  String get walletSetAsDefault => 'Set as default';

  @override
  String get walletRemoveMethod => 'Remove';

  @override
  String get walletComingSoon => 'Coming soon';

  @override
  String get walletBrandMtnMomo => 'MTN MoMo';

  @override
  String get walletBrandTelecelCash => 'Telecel Cash';

  @override
  String get walletBrandAirteltigo => 'AirtelTigo Money';

  @override
  String get walletBrandVisa => 'Visa Debit';

  @override
  String get walletBrandWallet => 'Wallet';

  @override
  String get walletNoPaymentMethods => 'You have no saved payment methods.';

  @override
  String get walletTransactionsEmpty =>
      'No transactions yet. Top up to get started.';

  @override
  String get walletFilterAll => 'All';

  @override
  String get walletFilterTopUps => 'Top-ups';

  @override
  String get walletFilterTrips => 'Trips';

  @override
  String get walletFilterRefunds => 'Refunds';

  @override
  String get walletNoMatches => 'No transactions match this filter.';

  @override
  String get walletErrorLoad => 'Couldn\'t load.';

  @override
  String get walletRetry => 'Retry';

  @override
  String walletEndingIn(String last4) {
    return 'ending in $last4';
  }

  @override
  String get walletMomoFormTitle => 'Enter your MoMo number';

  @override
  String get walletMomoFormPhoneLabel => 'Phone number';

  @override
  String get walletMomoFormInvalid =>
      'Enter a valid Ghana mobile number, like 024 123 4567.';

  @override
  String walletMomoFormOtherNetwork(String network) {
    return 'This looks like a $network number, not MTN MoMo. Check the number, or add it anyway if you moved it to MTN.';
  }

  @override
  String get walletAddAnyway => 'Add anyway';

  @override
  String get walletKindTopUp => 'Top up';

  @override
  String get walletKindTrip => 'Trip';

  @override
  String get walletKindRefund => 'Refund';

  @override
  String get walletKindEarning => 'Earning';

  @override
  String get walletKindWithdrawal => 'Withdrawal';

  @override
  String get walletKindAdjustment => 'Adjustment';

  @override
  String get walletTxnReference => 'Reference';

  @override
  String get walletViewTrip => 'View trip';

  @override
  String get walletTopUpTitle => 'Top up';

  @override
  String get walletTopUpAmount => 'Amount';

  @override
  String get walletTopUpCustomAmount => 'Custom amount';

  @override
  String get walletTopUpAmountError => 'Enter an amount between ₵1 and ₵1,000.';

  @override
  String get walletTopUpAmountLocked =>
      'Retry sends the same amount, so you can\'t be charged twice.';

  @override
  String get walletTopUpAmountFallback => '₵0.00';

  @override
  String walletTopUpCta(String amount) {
    return 'Top up $amount';
  }

  @override
  String get walletTopUpWaiting => 'Waiting for MoMo confirmation…';

  @override
  String walletTopUpSuccess(String amount) {
    return 'Top up of $amount succeeded.';
  }

  @override
  String get walletTopUpFailure => 'Top up failed. Try again.';

  @override
  String get walletTopUpRetry => 'Retry';

  @override
  String get walletTopUpStillWaiting =>
      'Still waiting for MoMo approval. Approve the prompt on your phone; your balance updates once it goes through. No need to pay again.';

  @override
  String get walletTopUpDone => 'Done';

  @override
  String get walletBalanceLabel => 'Wallet balance';

  @override
  String get walletBalanceError => 'Couldn\'t load your balance.';

  @override
  String get walletBalanceLoading => 'Loading your balance';

  @override
  String walletBalanceSemantics(String amount) {
    return 'Wallet balance, $amount';
  }

  @override
  String get walletRemoveConfirmTitle => 'Remove this number?';

  @override
  String walletRemoveConfirmBody(String number) {
    return '$number will be removed from your wallet. You can add it again later.';
  }

  @override
  String get walletRemoveKeep => 'Keep it';

  @override
  String get walletViewTripMissing =>
      'We couldn\'t find the trip for this payment.';

  @override
  String get searchSwap => 'Swap From and To';

  @override
  String get searchSavedPlacesHeading => 'Saved places';

  @override
  String get favouritesLoadFailed =>
      'Couldn\'t load these. Check your connection.';

  @override
  String favouritePlaceSemantics(String label, String stop) {
    return 'Place, $label, $stop';
  }

  @override
  String get favouritePlaceSearchHint => 'Find trips there';

  @override
  String get sosTitle => 'Emergency';

  @override
  String get sosClose => 'Close';

  @override
  String get sosHoldSemantics => 'Hold to send SOS, 3 second hold';

  @override
  String get sosHoldInstruction => 'Hold for 3 seconds';

  @override
  String get sosSending => 'Sending alert…';

  @override
  String get sosSendFailed => 'Couldn\'t send the alert.';

  @override
  String get sosSendWaiting =>
      'Couldn\'t send the alert yet. We\'ll keep trying for 10 minutes while the app is open.';

  @override
  String get sosRetry => 'Retry';

  @override
  String get sosReasonLabel => 'What\'s happening?';

  @override
  String get sosReasonDriverDanger => 'Driver danger';

  @override
  String get sosReasonAccident => 'Accident';

  @override
  String get sosReasonMedical => 'Medical';

  @override
  String get sosReasonOther => 'Other';

  @override
  String get sosCallAny => 'Any';

  @override
  String get sosCallPolice => 'Police';

  @override
  String get sosCallFire => 'Fire';

  @override
  String get sosCallAmbulance => 'Ambulance';

  @override
  String sosCallSemantics(String number, String service) {
    return 'Call $number, $service';
  }

  @override
  String get sosTextInstead => 'Send a text instead';

  @override
  String get sosTextBody => 'I need help. Please call me now.';

  @override
  String sosTextBodyWithOldPlace(String time, String link) {
    return 'I need help. Please call me now. I was here at $time: $link';
  }

  @override
  String sosTextBodyWithPlace(String link) {
    return 'I need help. Please call me now. I am here: $link';
  }

  @override
  String get sosConfirmationTitle => 'Help is on the way';

  @override
  String get sosConfirmationBody =>
      'Your emergency contacts have been notified.';

  @override
  String get sosLocationNotShared => 'Location not shared';

  @override
  String get sosMarkSafe => 'I\'m safe now';

  @override
  String get sosSafeTelling => 'Telling our team…';

  @override
  String get sosSafeTitle => 'You\'re marked as safe';

  @override
  String get sosSafeBody =>
      'Our team knows you\'re safe and your alert is closed. If we texted your emergency contacts, we\'ve told them too.';

  @override
  String get sosSafeQueued =>
      'We couldn\'t reach our team, so your alert is still open. We\'ll keep trying to tell them you\'re safe.';

  @override
  String get sosSafeRefused =>
      'We couldn\'t close your alert, so our team may still contact you. Try again.';

  @override
  String get sosSafeRetry => 'Tell them again';

  @override
  String get sosSafeDone => 'Done';

  @override
  String get reportTitle => 'Report an issue';

  @override
  String reportBookingContext(String reference) {
    return 'About booking $reference';
  }

  @override
  String get reportCategoryLabel => 'What\'s the issue?';

  @override
  String get reportCategoryAccident => 'Accident';

  @override
  String get reportCategoryBreakdown => 'Breakdown';

  @override
  String get reportCategoryDelay => 'Delay';

  @override
  String get reportCategorySafety => 'Safety concern';

  @override
  String get reportCategoryPassenger => 'Passenger issue';

  @override
  String get reportCategoryRoadHazard => 'Road hazard';

  @override
  String get reportCategoryOther => 'Other';

  @override
  String get reportDescriptionLabel => 'Describe what happened';

  @override
  String get reportDescriptionHint =>
      'Tell us what happened (at least 10 characters).';

  @override
  String get reportSubmit => 'Submit report';

  @override
  String get reportSubmitFailure => 'Couldn\'t submit. Please try again.';

  @override
  String get reportSuccess =>
      'Report submitted. We\'ll review within 48 hours.';

  @override
  String get tripHelpTitle => 'Get help with this trip';

  @override
  String get tripHelpTopicLabel => 'What do you need help with?';

  @override
  String get tripHelpLostItem => 'Lost item';

  @override
  String get tripHelpDriver => 'Driver';

  @override
  String get tripHelpVehicle => 'Vehicle';

  @override
  String get tripHelpSafety => 'Safety';

  @override
  String get tripHelpPayment => 'Payment or refund';

  @override
  String get tripHelpOther => 'Something else';

  @override
  String get tripHelpLostItemBody =>
      'Tell us what you left behind and where you were sitting. We\'ll ask the driver.';

  @override
  String get tripHelpLostItemHint =>
      'What did you lose, what does it look like, and where were you sitting?';

  @override
  String get tripHelpSafetyBody =>
      'If you are in danger now, call 112 or use the SOS button.';

  @override
  String get tripHelpSend => 'Send to TroSky support';

  @override
  String get tripHelpSent =>
      'Sent. We\'ll reply here and in your notifications.';

  @override
  String get myReportsTitle => 'My reports';

  @override
  String get myReportsEmptyTitle => 'No reports yet';

  @override
  String get myReportsEmptyBody =>
      'To report a problem with a trip, open it in Trips and tap Get help with this trip.';

  @override
  String get myReportsLoadError => 'We couldn\'t load this';

  @override
  String get myReportsMore => 'Show more';

  @override
  String get myReportsMoreError => 'We couldn\'t load more. Try again.';

  @override
  String get reportStatusOpen => 'Sent';

  @override
  String get reportStatusInReview => 'In review';

  @override
  String get reportStatusResolved => 'Resolved';

  @override
  String get reportStatusClosed => 'Closed';

  @override
  String get reportDetailsTitle => 'Report';

  @override
  String get reportDetailsReplies => 'TROSKY SUPPORT';

  @override
  String get reportDetailsNoReplies =>
      'No reply yet. We\'ll notify you when we answer.';

  @override
  String get reportDetailsClosedNoReply => 'This report is closed.';

  @override
  String get reportDetailsRepliesError =>
      'We couldn\'t load the replies. Pull down to try again.';

  @override
  String get reportReplyYou => 'You';

  @override
  String get reportReplySupport => 'TroSky support';

  @override
  String get reportReplyLabel => 'Reply to support';

  @override
  String get reportReplyHint => 'Add a detail or answer our question';

  @override
  String get reportReplyReopens =>
      'Not solved yet? Write back and we\'ll open this report again.';

  @override
  String get reportReplySend => 'Send reply';

  @override
  String get reportReplyFailed => 'We couldn\'t send your reply. Try again.';

  @override
  String get reportReplyClosed =>
      'This report is closed, so it takes no more replies. For something new, send a new report.';

  @override
  String get rateAlready => 'You\'ve already rated this trip.';

  @override
  String get rateDetailsLabel => 'Rate the details (optional)';

  @override
  String get rateDetailSafety => 'Safety';

  @override
  String get rateDetailCleanliness => 'Cleanliness';

  @override
  String get rateDetailDriver => 'Driver';

  @override
  String get rateDetailOnTime => 'On time';

  @override
  String get bookingMoreTitle => 'MORE';

  @override
  String get bookingBookAgain => 'Book this trip again';

  @override
  String get bookingShareReceipt => 'Share receipt';

  @override
  String get receiptFooter => 'Summary from the TroSky app. Not a tax invoice.';

  @override
  String get receiptCard => 'Card';

  @override
  String receiptHeading(String reference) {
    return 'TroSky receipt $reference';
  }

  @override
  String receiptVehicle(String plate) {
    return 'Vehicle: $plate';
  }

  @override
  String receiptFare(int seats, String amount) {
    String _temp0 = intl.Intl.pluralLogic(
      seats,
      locale: localeName,
      other: 'Fare, $seats seats: $amount',
      one: 'Fare, 1 seat: $amount',
    );
    return '$_temp0';
  }

  @override
  String receiptFee(String amount) {
    return 'Service fee: $amount';
  }

  @override
  String receiptTotal(String amount) {
    return 'Total: $amount';
  }

  @override
  String receiptPaid(String method, String when) {
    return 'Paid with $method, $when';
  }

  @override
  String get rateTitle => 'Rate your trip';

  @override
  String get rateDriverFallback => 'Your driver';

  @override
  String get rateRouteFallback => 'Your trip';

  @override
  String rateStarsSemantic(int stars) {
    return '$stars of 5 stars';
  }

  @override
  String rateStarTooltip(int star) {
    return '$star stars';
  }

  @override
  String get rateCommentHint => 'Add a comment (optional)';

  @override
  String get rateSubmit => 'Submit rating';

  @override
  String get rateSubmitFailure => 'Couldn\'t submit. Please try again.';

  @override
  String get rateThanks => 'Thanks for rating your trip.';

  @override
  String get rateBannerTitle => 'Rate your last trip';

  @override
  String get rateBannerAction => 'Rate';

  @override
  String get testerMenuEmergency => 'Open P-12 Emergency';

  @override
  String get profileAnonymousName => 'Passenger';

  @override
  String get profileVerified => 'Verified';

  @override
  String get profileUnverified => 'Unverified';

  @override
  String get profileSectionAccount => 'ACCOUNT';

  @override
  String get profileSectionPreferences => 'PREFERENCES';

  @override
  String get profileSectionPayments => 'PAYMENTS';

  @override
  String get profileSectionSupport => 'SUPPORT';

  @override
  String get profileRowPersonalInfo => 'Personal information';

  @override
  String get profileRowChangePassword => 'Change password';

  @override
  String get profileRowChangeEmail => 'Change email';

  @override
  String get profileRowNotifications => 'Notifications';

  @override
  String get profileRowFavourites => 'Favourite routes';

  @override
  String get profileRowLanguage => 'Language';

  @override
  String get profileRowPaymentMethods => 'Payment methods';

  @override
  String get profileRowTransactions => 'Transactions';

  @override
  String get profileRowHelpCentre => 'Help centre';

  @override
  String get profileRowReportProblem => 'Report a problem';

  @override
  String get profileRowAbout => 'About TroSky';

  @override
  String get profileComingSoon => 'Coming soon';

  @override
  String get profileNextBackendRelease =>
      'Coming with the next backend release';

  @override
  String get changePasswordTitle => 'Change password';

  @override
  String get changePasswordIntro =>
      'Enter your current password, then choose a new one.';

  @override
  String get changePasswordCurrentLabel => 'Current password';

  @override
  String get changePasswordNewLabel => 'New password';

  @override
  String get changePasswordConfirmLabel => 'Confirm new password';

  @override
  String get changePasswordRevealShow => 'Show password';

  @override
  String get changePasswordRevealHide => 'Hide password';

  @override
  String get changePasswordObscuredSemantics => 'Password, hidden';

  @override
  String get changePasswordStrengthWeak => 'Weak';

  @override
  String get changePasswordStrengthFair => 'Fair';

  @override
  String get changePasswordStrengthGood => 'Good';

  @override
  String get changePasswordStrengthStrong => 'Strong';

  @override
  String get changePasswordRule =>
      'At least 8 characters, with letters and digits.';

  @override
  String get changePasswordMismatch => 'The two passwords don\'t match.';

  @override
  String get changePasswordWrongCurrent =>
      'That password doesn\'t match our records.';

  @override
  String get changePasswordSameAsCurrent =>
      'New password must differ from your current one.';

  @override
  String get changePasswordTooWeak =>
      'That password doesn\'t meet the policy. Try a longer one with letters and digits.';

  @override
  String get changePasswordRateLimited =>
      'Too many attempts. Try again in a minute.';

  @override
  String changePasswordRateLimitedWithSeconds(int seconds) {
    return 'Too many attempts. Try again in ${seconds}s.';
  }

  @override
  String get changePasswordServerError =>
      'We couldn\'t change your password. Please try again.';

  @override
  String get changePasswordOffline =>
      'You\'re offline. Reconnect to change your password.';

  @override
  String get changePasswordCta => 'Change password';

  @override
  String get changePasswordSuccess => 'Password changed';

  @override
  String get changeEmailRequestTitle => 'Change email';

  @override
  String get changeEmailCurrentLabel => 'Current email';

  @override
  String get changeEmailCurrentNone => 'No email on file';

  @override
  String get changeEmailNewLabel => 'New email';

  @override
  String get changeEmailPasswordLabel => 'Current password';

  @override
  String get changeEmailInvalid => 'Enter a valid email address.';

  @override
  String get changeEmailSameAsCurrent =>
      'New email must differ from your current one.';

  @override
  String get changeEmailAlreadyInUse =>
      'This email is already linked to another TroSky account.';

  @override
  String get changeEmailDomainNotAllowed =>
      'Emails from that provider aren\'t supported yet.';

  @override
  String get changeEmailWrongPassword =>
      'That password doesn\'t match our records.';

  @override
  String get changeEmailRateLimited =>
      'Too many attempts. Try again in a minute.';

  @override
  String changeEmailRateLimitedWithSeconds(int seconds) {
    return 'Too many attempts. Try again in ${seconds}s.';
  }

  @override
  String get changeEmailServerError =>
      'We couldn\'t start the email change. Please try again.';

  @override
  String get changeEmailOffline =>
      'You\'re offline. Reconnect to change your email.';

  @override
  String get changeEmailRequestCta => 'Send verification code';

  @override
  String get changeEmailRequestIntro =>
      'We\'ll email a 6-digit code to your new address to confirm it\'s yours.';

  @override
  String get changeEmailVerifyTitle => 'Verify your new email';

  @override
  String changeEmailVerifySentTo(String masked) {
    return 'We sent a 6-digit code to $masked.';
  }

  @override
  String get changeEmailVerifyPasteHint =>
      'You can paste the code from your email.';

  @override
  String get changeEmailVerifyCodeLabel => '6-digit code';

  @override
  String changeEmailVerifyCodeSemantics(int position) {
    return '6 digit code, digit $position of 6';
  }

  @override
  String get changeEmailVerifyResend => 'Resend code';

  @override
  String changeEmailVerifyResendIn(int seconds) {
    return 'Resend in ${seconds}s';
  }

  @override
  String get changeEmailVerifyCta => 'Confirm new email';

  @override
  String get changeEmailVerifyWrongCode =>
      'That code doesn\'t match. Check your email and try again.';

  @override
  String get changeEmailVerifyExpired => 'That code expired. Tap Resend.';

  @override
  String get changeEmailVerifyTooManyAttempts =>
      'Too many wrong codes. Resend a new one in a minute.';

  @override
  String get changeEmailVerifyServerError =>
      'We couldn\'t confirm the change. Please try again.';

  @override
  String get changeEmailVerifyOffline =>
      'You\'re offline. Reconnect to confirm your email.';

  @override
  String get changeEmailVerifySuccess => 'Email updated';

  @override
  String piiEmailPending(String masked) {
    return 'Change to $masked is pending verification.';
  }

  @override
  String get piiEmailPendingMenu => 'Pending email change';

  @override
  String get piiEmailPendingContinue => 'Continue verification';

  @override
  String get piiEmailPendingCancel => 'Cancel email change';

  @override
  String get piiEmailPendingCleared =>
      'Pending change cleared from this device. You can start a new change at any time.';

  @override
  String get appearanceTitle => 'Appearance';

  @override
  String get appearanceSystem => 'Same as my phone';

  @override
  String get appearanceLight => 'Light';

  @override
  String get appearanceDark => 'Dark';

  @override
  String favouriteRouteSemantics(String route) {
    return 'Favourite route, $route';
  }

  @override
  String get languageTitle => 'Language';

  @override
  String get languageEnglishName => 'English';

  @override
  String get languageEnglishCode => 'en_GH';

  @override
  String get languageCurrentPill => 'Current';

  @override
  String get languageMoreComingSoon => 'More languages coming soon.';

  @override
  String get languageCurrentSemantics => 'Current language: English';

  @override
  String get aboutTitle => 'About TroSky';

  @override
  String get aboutTagline => 'Ghanaian shared transport, one tap away.';

  @override
  String get aboutVersionLabel => 'App version';

  @override
  String get aboutTerms => 'Terms of service';

  @override
  String get aboutPrivacy => 'Privacy policy';

  @override
  String get aboutLicenses => 'Open-source licenses';

  @override
  String get favouritesEmptyAddCta => 'Add a favourite route';

  @override
  String get profileSignOut => 'Sign out';

  @override
  String get profileSignOutCancel => 'Cancel';

  @override
  String get profileSignOutConfirmTitle => 'Sign out of TroSky?';

  @override
  String get profileSignOutConfirmBody =>
      'You can sign back in any time with your phone or email.';

  @override
  String get profileDeleteAccount => 'Delete account';

  @override
  String get piiTitle => 'Personal information';

  @override
  String get piiNameLabel => 'Full name';

  @override
  String get piiEmailLabel => 'Email';

  @override
  String get piiPhoneLabel => 'Phone';

  @override
  String get piiAvatarLabel => 'Avatar';

  @override
  String get piiNotSet => 'Not set';

  @override
  String get piiSave => 'Save changes';

  @override
  String get piiEditSaved => 'Saved.';

  @override
  String get piiEditFailure => 'Couldn\'t save. Please try again.';

  @override
  String get deleteAccountTitle => 'Delete account';

  @override
  String get deleteAccountWarning => 'Deleting your account is permanent.';

  @override
  String get deleteAccountBody =>
      'This signs you out everywhere and removes your profile from TroSky. Data-retention rules may keep anonymised trip records for accounting.';

  @override
  String deleteAccountBalanceNote(String amount) {
    return 'Your wallet still has $amount. Spend it or ask support for it first: you can\'t reach it once your account is deleted.';
  }

  @override
  String deleteAccountTripsNote(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'You have $count trips coming up. Cancel them first if you won\'t take them.',
      one: 'You have a trip coming up. Cancel it first if you won\'t take it.',
    );
    return '$_temp0';
  }

  @override
  String get onboardingHaveAccount => 'Already have an account? Sign in';

  @override
  String get signUpLegalIntro =>
      'By creating an account, you agree to TroSky\'s terms and privacy policy.';

  @override
  String get pagedShowMore => 'Show more';

  @override
  String get pagedMoreFailed => 'Couldn\'t load more.';

  @override
  String get deleteAccountScopeTitle => 'What gets deleted:';

  @override
  String get deleteAccountScopeBullets =>
      '• Your profile, name and contact details.\n• Saved payment methods.\n• Favourite routes and preferences.\n• Local tickets and cached data.';

  @override
  String get deleteAccountConfirmInstruction =>
      'To confirm, type DELETE below and enter your password.';

  @override
  String get deleteAccountConfirmLabel => 'Type DELETE';

  @override
  String get deleteAccountPasswordLabel => 'Current password';

  @override
  String get deleteAccountCta => 'Delete my account';

  @override
  String get deleteAccountDriverBalance =>
      'You still have driver earnings, or a withdrawal on its way. Withdraw them first, or ask the TroSky team.';

  @override
  String get deleteAccountDriverTrip =>
      'You\'re on a trip, or have accepted one. Finish it and check that every passenger has got off, or ask the TroSky team to give it to another driver.';

  @override
  String get deleteAccountFailure => 'Couldn\'t delete. Please try again.';

  @override
  String get resetRequestTitle => 'Reset password';

  @override
  String get resetRequestInstruction =>
      'Enter your phone number or email. If an account exists, we\'ll send a 6-digit code.';

  @override
  String get resetIdentifierLabel => 'Phone or email';

  @override
  String get resetRequestCta => 'Send code';

  @override
  String get resetRequestNeutralConfirmation =>
      'If an account exists for this, we\'ve sent a code with instructions.';

  @override
  String get resetIHaveACode => 'I have a code →';

  @override
  String get resetNewTitle => 'New password';

  @override
  String get resetCodeLabel => '6-digit code';

  @override
  String get resetNewPasswordLabel => 'New password';

  @override
  String get resetConfirmPasswordLabel => 'Confirm new password';

  @override
  String get resetNewCta => 'Set new password';

  @override
  String get resetFailure => 'Couldn\'t reset. Check the code and try again.';

  @override
  String get resetSuccess => 'Password changed. Please sign in again.';

  @override
  String get signInResetPassword => 'Reset password';

  @override
  String get notifTitle => 'Notifications';

  @override
  String get notifTabInbox => 'Inbox';

  @override
  String get notifTabPrefs => 'Preferences';

  @override
  String get notifEmpty => 'No notifications yet.';

  @override
  String get notifMarkAllRead => 'Mark all read';

  @override
  String get notifOpeningToast => 'Opening…';

  @override
  String get notifCategoryTransactional => 'Bookings & payments';

  @override
  String get notifCategorySafety => 'Safety';

  @override
  String get notifCategoryPromotional => 'Promotions';

  @override
  String get notifPrefsBannerChannelOnly =>
      'Per-category toggles are coming. For now, choose which channels we use.';

  @override
  String get notifOffTitle => 'This phone is blocking our notifications';

  @override
  String get notifOffBody =>
      'Turn them on to hear when your driver answers and when your trip changes.';

  @override
  String get notifOffSettingsBody =>
      'To turn them on, open your phone\'s settings for TroSky, then Notifications.';

  @override
  String get notifOffTurnOn => 'Turn on notifications';

  @override
  String get notifOffOpenSettings => 'Open phone settings';

  @override
  String get notifPrefsChannelsHeader => 'CHANNELS';

  @override
  String get notifPrefsCategoriesHeader => 'CATEGORIES';

  @override
  String get notifPrefsPushEnabledDesc => 'Lock-screen and heads-up alerts.';

  @override
  String get notifPrefsSmsEnabledDesc => 'Text messages to your phone number.';

  @override
  String get notifPrefsEmailEnabledDesc => 'Messages to your email address.';

  @override
  String get notifPrefsBookingUpdates => 'Bookings & trips';

  @override
  String get notifPrefsBookingUpdatesDesc =>
      'Updates about your bookings and trips.';

  @override
  String get notifPrefsPayment => 'Payments';

  @override
  String get notifPrefsPaymentDesc => 'Payments, refunds, top-ups and payouts.';

  @override
  String get notifPrefsPromotions => 'Promotions';

  @override
  String get notifPrefsPromotionsDesc =>
      'Offers and news. Off until you turn it on.';

  @override
  String get notifPrefsSafety => 'Safety';

  @override
  String get notifPrefsSafetyAlwaysOn => 'SOS and trip emergencies. Always on.';

  @override
  String get notifPrefsAccount => 'Account';

  @override
  String get notifPrefsAccountAlwaysOn =>
      'Password or email changes, documents, support replies. Always on.';

  @override
  String notifPrefsAlwaysOnSemantics(String label) {
    return '$label, on, cannot be turned off';
  }

  @override
  String notifPrefsOnSemantics(String label) {
    return '$label, enabled';
  }

  @override
  String notifPrefsOffSemantics(String label) {
    return '$label, disabled';
  }

  @override
  String get notifPrefsPushEnabled => 'Push notifications';

  @override
  String get notifPrefsSmsEnabled => 'SMS notifications';

  @override
  String get notifPrefsEmailEnabled => 'Email notifications';

  @override
  String get notifPrefsSaveFailed => 'Couldn\'t save. Reverted.';

  @override
  String get notifTimeJustNow => 'Just now';

  @override
  String notifTimeMinutes(int minutes) {
    return '${minutes}m ago';
  }

  @override
  String notifTimeHours(int hours) {
    return '${hours}h ago';
  }

  @override
  String get notifTimeYesterday => 'Yesterday';

  @override
  String get favouritesTitle => 'Favourites';

  @override
  String get favouritesEmpty =>
      'Save routes you take often. Add one from Search.';

  @override
  String get favouritesHowToAdd =>
      'To add: open Search → pick a route → tap the heart.';

  @override
  String favouriteRow(String origin, String destination) {
    return '$origin → $destination';
  }

  @override
  String get favouriteDelete => 'Delete';

  @override
  String get favouriteDeleteConfirmTitle => 'Remove this favourite?';

  @override
  String get favouriteDeleteConfirmBody => 'You can add it again from Search.';

  @override
  String get favouriteDeleteFailed => 'Couldn\'t remove.';

  @override
  String get favouritesPlacesHeader => 'PLACES';

  @override
  String get favouritesRoutesHeader => 'SAVED ROUTES';

  @override
  String get favouritePlaceHome => 'Home';

  @override
  String get favouritePlaceWork => 'Work';

  @override
  String get favouritePlaceAddHome => 'Add Home';

  @override
  String get favouritePlaceAddWork => 'Add Work';

  @override
  String get favouritePlaceAddFabTooltip => 'Add a place';

  @override
  String get favouritePlaceAddTitle => 'Add a place';

  @override
  String get favouritePlaceEditTitle => 'Edit place';

  @override
  String get favouritePlaceKindLabel => 'Type';

  @override
  String get favouritePlaceKindCustom => 'Custom';

  @override
  String get favouritePlaceLabelLabel => 'Label';

  @override
  String get favouritePlaceStopLabel => 'Destination stop';

  @override
  String favouritePlaceStopNoMatch(String query) {
    return 'No TroSky stop matches \"$query\". Try another name, such as Madina or Circle.';
  }

  @override
  String get favouritePlaceStopSearching => 'Searching stops…';

  @override
  String get favouritePlaceStopPick => 'Tap a stop in the list to choose it.';

  @override
  String get favouritePlaceStopSearchFailed =>
      'Couldn\'t search stops. Check your connection and type again.';

  @override
  String get favouritePlaceSaveCta => 'Save place';

  @override
  String get favouritePlaceEditLabelAction => 'Edit label';

  @override
  String get favouritePlaceDeleteAction => 'Delete';

  @override
  String get favouritePlaceDeleteConfirmTitle => 'Remove this place?';

  @override
  String get favouritePlaceDeleteConfirmBody => 'You can add it again later.';

  @override
  String get favouritePlaceSaveFailed => 'Couldn\'t save. Please try again.';

  @override
  String get favouritePlaceDeleteFailed =>
      'Couldn\'t remove. Please try again.';

  @override
  String get trackTripShareSheetTitle => 'Share this trip';

  @override
  String get trackTripShareMintCta => 'Share live link';

  @override
  String trackTripShareReuseHint(String remaining) {
    return 'Using a link that expires $remaining.';
  }

  @override
  String get trackTripShareStopAction => 'Stop sharing';

  @override
  String get trackTripShareStoppedToast =>
      'Sharing stopped. Old links no longer work.';

  @override
  String get trackTripShareFailedToast => 'Couldn\'t share. Please try again.';

  @override
  String homeBellSemantics(int unread) {
    return 'Notifications, $unread unread';
  }

  @override
  String rateBannerTitleWithDriver(String driver) {
    return 'Rate your trip with $driver';
  }

  @override
  String get rateBannerDismiss => 'Dismiss';

  @override
  String searchFavouriteChipSemantics(String label) {
    return 'Favourite, $label';
  }

  @override
  String get updateRequiredTitle => 'Update TroSky';

  @override
  String get updateRequiredBody =>
      'This version of TroSky is no longer supported. Update to keep booking and riding.';

  @override
  String get updateRequiredNoLink =>
      'This version of TroSky is no longer supported. Get the new version from your app store.';

  @override
  String get updateRequiredAction => 'Update';

  @override
  String get crashTitle => 'Something went wrong';

  @override
  String get crashSubline =>
      'Sorry about that. Try again, and if it keeps happening, close TroSky and open it again.';

  @override
  String get crashTryAgain => 'Try again';

  @override
  String get driverDashboard => 'Driver Dashboard';

  @override
  String get driverFallbackName => 'Driver';

  @override
  String get driverOnline => 'Online';

  @override
  String get driverOffline => 'Offline';

  @override
  String get driverGoOnline => 'Go Online';

  @override
  String get driverGoOffline => 'Go Offline';

  @override
  String get driverDropOffFirst => 'Drop off passengers first';

  @override
  String get driverOfflineRefused =>
      'You can\'t go offline while passengers are aboard or a trip is under way. Drop everyone off and complete the trip first.';

  @override
  String get driverNotApprovedYet =>
      'Your driver account hasn\'t been approved yet.';

  @override
  String get driverBlocked =>
      'Your driver account is blocked. Contact TroSky support.';

  @override
  String get driverGoOnlineForCode => 'Go online to show your boarding QR.';

  @override
  String get driverActionNotNow =>
      'That can\'t be done at this point of the trip.';

  @override
  String get driverNotYourTrip => 'This trip isn\'t assigned to you.';

  @override
  String get driverLoading => 'Loading';

  @override
  String get driverStatTrips => 'Today\'s Trips';

  @override
  String get driverStatEarnings => 'Earnings';

  @override
  String get driverStatRating => 'Rating';

  @override
  String get driverRatingNone => 'New';

  @override
  String get driverNoTripToday => 'No trips assigned to you today.';

  @override
  String get driverGoOnlineHint =>
      'Go online to show your boarding QR and take passengers.';

  @override
  String driverRouteArrow(String from, String to) {
    return '$from → $to';
  }

  @override
  String driverNextTripLine(String time, String route) {
    return 'Next trip $time · $route';
  }

  @override
  String driverOnBoardLine(int count, String route) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count passengers on board',
      one: '1 passenger on board',
    );
    return '$_temp0 · $route';
  }

  @override
  String get driverOpenTrip => 'Open';

  @override
  String get driverQrBoardingActive => 'QR Boarding Active';

  @override
  String get driverQrBoardingHint =>
      'New passengers scan your QR code to board';

  @override
  String get driverYourBoardingQr => 'Your Boarding QR';

  @override
  String driverOnBoardCount(int boarded, int capacity) {
    return '$boarded of $capacity on board';
  }

  @override
  String get driverOnBoardCaps => 'ON BOARD';

  @override
  String get driverShowToPassengers => 'SHOW THIS TO BOARDING PASSENGERS';

  @override
  String get driverQrSemantics => 'Boarding QR code for passengers to scan';

  @override
  String get driverCodeChanges => 'Code changes every 30 seconds';

  @override
  String get driverScanToBoardHint =>
      'Passengers scan this with the TroSky app to confirm boarding';

  @override
  String get driverBoarded => 'Boarded';

  @override
  String get driverWaiting => 'Waiting';

  @override
  String get driverCapacity => 'Capacity';

  @override
  String get driverRecentlyBoarded => 'RECENTLY BOARDED';

  @override
  String get driverNobodyBoardedYet => 'Nobody has boarded yet.';

  @override
  String driverNameSeat(String name, String seat) {
    return '$name · Seat $seat';
  }

  @override
  String driverBoardedAt(String time) {
    return 'Boarded $time';
  }

  @override
  String get driverTypeTicket => 'Type a ticket';

  @override
  String get driverTicketReference => 'Ticket reference';

  @override
  String get driverBoardTicket => 'Board';

  @override
  String get driverTicketBoarded => 'Passenger boarded.';

  @override
  String get driverTicketNotValid => 'That ticket isn\'t valid for this trip.';

  @override
  String driverStartTripBoarded(int count) {
    return 'Start trip ($count aboard)';
  }

  @override
  String get driverActiveRoute => 'Active Route';

  @override
  String driverRouteAndAboard(String route, int count) {
    return '$route · $count aboard';
  }

  @override
  String get driverShowQr => 'Show QR';

  @override
  String get driverManifest => 'Passenger Manifest';

  @override
  String get driverManifestEmpty => 'No passengers booked on this trip yet.';

  @override
  String driverSeatJourney(String seat, String from, String to) {
    return 'Seat $seat · $from → $to';
  }

  @override
  String get driverDropOff => 'Drop Off';

  @override
  String driverDropOffNamed(String name) {
    return 'Drop off $name';
  }

  @override
  String get driverDroppedOff => 'Dropped off';

  @override
  String get driverChipBoarded => 'Boarded';

  @override
  String get driverChipWaiting => 'Waiting';

  @override
  String get driverStartTrip => 'Start Trip';

  @override
  String get driverPauseTrip => 'Pause';

  @override
  String get driverResumeTrip => 'Resume Trip';

  @override
  String get driverCompleteTrip => 'Complete Trip';

  @override
  String get driverCompleteTripTitle => 'Complete this trip?';

  @override
  String get driverCompleteTripBody =>
      'Anyone still aboard is dropped off at the last stop.';

  @override
  String get driverTripCompleted => 'Trip completed.';

  @override
  String get driverEarnings => 'Earnings';

  @override
  String get driverTabEarnings => 'Earnings';

  @override
  String get driverThisWeek => 'This Week';

  @override
  String driverWeekTrips(int count, String range) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count trips',
      one: '1 trip',
    );
    return '$_temp0 · $range';
  }

  @override
  String get driverToday => 'Today';

  @override
  String driverTodayTrips(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count trips',
      one: '1 trip',
    );
    return 'Today · $_temp0';
  }

  @override
  String get driverNoEarningsToday => 'No earnings yet today.';

  @override
  String driverTimePassengers(String time, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count passengers',
      one: '1 passenger',
    );
    return '$time · $_temp0';
  }

  @override
  String get driverTodaysTrips => 'Today\'s Trips';

  @override
  String driverTimeSeats(String time, int booked, int total) {
    return '$time · $booked of $total seats booked';
  }

  @override
  String get driverTripDone => 'Done';

  @override
  String get driverTripCancelled => 'Cancelled';

  @override
  String get driverTripScheduled => 'Scheduled';

  @override
  String get driverTripUnderWay => 'Under way';

  @override
  String get driverOnboardingTitle => 'Become a driver';

  @override
  String get driverOnboardingSubtitle => 'Your licence details, for approval';

  @override
  String get driverLicenceNumber => 'Licence number';

  @override
  String get driverLicenceNumberError => 'Enter your licence number.';

  @override
  String get driverLicenceExpiry => 'Licence expiry';

  @override
  String get driverLicenceExpiryPick => 'Pick a date';

  @override
  String get driverLicenceExpiryError => 'Pick your licence\'s expiry date.';

  @override
  String get driverLicenceClass => 'Licence class (optional)';

  @override
  String get driverYearsDriving => 'Years driving (optional)';

  @override
  String get driverOnboardingSubmit => 'Send for approval';

  @override
  String get driverAwaitingTitle => 'Waiting for approval';

  @override
  String get driverAwaitingBody =>
      'TroSky checks your licence before you can drive. This usually takes a day. We\'ll let you know when you\'re approved.';

  @override
  String get driverRejectedTitle => 'Not approved';

  @override
  String get driverRejectedBody =>
      'Your driver application wasn\'t approved. Contact TroSky support to find out why.';

  @override
  String get driverSuspendedTitle => 'Account on hold';

  @override
  String get driverSuspendedBody =>
      'Your driver account is on hold. Contact TroSky support to drive again.';

  @override
  String get driverCheckAgain => 'Check again';

  @override
  String get driverLicenceTaken =>
      'That licence number is already registered to another driver. Check it, or contact TroSky support.';

  @override
  String get driverTicketHint => 'TKT-';

  @override
  String get driverLicenceNumberHint => 'GHA-DL-0000000';

  @override
  String get driverLicenceClassHint => 'C';

  @override
  String get driverTripNotToday =>
      'This trip isn\'t in today\'s list. Open it from the Trips tab, or pull down to refresh.';

  @override
  String get driverGpsNotificationTitle => 'TroSky trip in progress';

  @override
  String get driverGpsNotificationText =>
      'Sharing your bus\'s location with passengers.';

  @override
  String get driverGpsOff => 'Turn on location so passengers can see your bus.';

  @override
  String get driverGpsDenied =>
      'Allow location so passengers can see your bus.';

  @override
  String get driverGpsFix => 'Turn on';

  @override
  String driverActionWaiting(String action) {
    return 'No connection. \"$action\" will be sent when you\'re back online.';
  }

  @override
  String driverActionsWaiting(int count) {
    return 'No connection. $count updates will be sent when you\'re back online.';
  }

  @override
  String get driverActionTryNow => 'Try now';

  @override
  String driverActionRefused(String action, String reason) {
    return '\"$action\" didn\'t go through: $reason';
  }

  @override
  String driverManifestSaved(String time) {
    return 'Offline. List saved at $time.';
  }

  @override
  String get sosReasonThreat => 'I\'m being threatened';

  @override
  String get sosDriverSentTitle => 'Alert sent';

  @override
  String get sosDriverSentBody =>
      'TroSky\'s operations team has your alert. If you\'re in danger now, call 191.';

  @override
  String get driverPhotoRemove => 'Remove';

  @override
  String get driverIncidentPhoto => 'Photo of the scene (optional)';

  @override
  String get driverIncidentWaiting =>
      'We couldn\'t send it yet. Your report is saved on this phone and will go by itself.';

  @override
  String get driverIncidentPhotoLeftTitle => 'Report sent';

  @override
  String get driverIncidentPhotoSending =>
      'Operations have your report. Sending the photo…';

  @override
  String get driverIncidentPhotoLeftBody =>
      'Operations have your report, but the photo didn\'t go through.';

  @override
  String get driverIncidentPhotoRetry => 'Send photo again';

  @override
  String get driverIncidentPhotoWaiting =>
      'Report sent. The photo is saved on this phone and will go by itself.';

  @override
  String get driverIncidentPhotoRefused =>
      'Operations have your report, but they can\'t use this photo. Choose another one, or finish without it.';

  @override
  String get driverIncidentPhotoReplace => 'Choose another photo';

  @override
  String get driverIncidentPhotoSkip => 'Finish without photo';

  @override
  String get driverTripsTitle => 'Trips';

  @override
  String get driverTripsToday => 'Today';

  @override
  String get driverNoUpcomingTrips => 'No trips assigned to you after today.';

  @override
  String get driverNoPastTrips => 'Your finished trips will show here.';

  @override
  String get driverTripsMore => 'Show more';

  @override
  String get driverTripsMoreFailed => 'Couldn\'t load more trips.';

  @override
  String driverDateTime(String date, String time) {
    return '$date · $time';
  }

  @override
  String get driverRangeWeek => 'Week';

  @override
  String get driverRangeMonth => 'Month';

  @override
  String get driverRangePrevious => 'Earlier';

  @override
  String get driverRangeNext => 'Later';

  @override
  String driverRangeTrips(int count) {
    return 'Trips · $count';
  }

  @override
  String get driverRangeTripsTitle => 'Trips';

  @override
  String get driverNoEarningsRange => 'No earnings in this period.';

  @override
  String get driverStatementShare => 'Share statement';

  @override
  String get driverStatementFailed =>
      'Couldn\'t make the statement. Try again.';

  @override
  String driverStatementSubject(String range) {
    return 'TroSky earnings $range';
  }

  @override
  String get driverDocsInsuranceHint =>
      'Photograph the certificate for the vehicle you drive, and enter the date it expires.';

  @override
  String get driverAwaitingPapers => 'Your documents';

  @override
  String get driverRejectedPapersBody =>
      'Your driver application wasn\'t approved. The documents sent back are below, each with the reason. Upload them again, then contact TroSky support to be checked again.';

  @override
  String get driverInsuranceBlockedTitle => 'Renew your insurance';

  @override
  String driverInsuranceBlockedBody(String date) {
    return 'Your insurance expired on $date, so you can\'t take trips. Upload the new certificate. You can drive again as soon as TroSky confirms it.';
  }

  @override
  String get driverInsuranceBlockedBodyNoDate =>
      'Your insurance has expired, so you can\'t take trips. Upload the new certificate. You can drive again as soon as TroSky confirms it.';

  @override
  String get driverInsuranceInReview =>
      'TroSky is checking your new insurance certificate.';

  @override
  String get driverInsuranceUpload => 'Upload insurance';

  @override
  String driverPaperExpires(String paper, String date) {
    return '$paper expires on $date. Upload the new one before then to keep driving.';
  }

  @override
  String driverPaperExpired(String paper, String date) {
    return '$paper expired on $date. Upload the new one.';
  }

  @override
  String driverInsuranceRenewBy(String date, String renewBy) {
    return 'Your insurance expired on $date. Renew it by $renewBy, or you won\'t be able to take trips.';
  }

  @override
  String driverPaperSentBack(String paper) {
    return 'TroSky sent back a document: $paper. Upload it again.';
  }

  @override
  String get driverPaperUpload => 'Upload';

  @override
  String driverWithdrawProve(String amount) {
    return 'Confirm it\'s you to withdraw $amount';
  }

  @override
  String get driverGpsFake =>
      'This phone is sending a made-up location. Turn off the fake location app so passengers can see the bus.';

  @override
  String get driverGoalTitle => 'Weekly goal';

  @override
  String get driverGoalEmpty =>
      'Set what you want to earn each week and watch your progress.';

  @override
  String get driverGoalSet => 'Set a goal';

  @override
  String get driverGoalChange => 'Change';

  @override
  String driverGoalProgress(String earned, String goal) {
    return '$earned of $goal';
  }

  @override
  String driverGoalReached(String earned, String goal) {
    return 'Goal reached: $earned of $goal';
  }

  @override
  String get driverGoalAmount => 'Amount in cedis';

  @override
  String get driverGoalInvalid => 'Enter an amount above zero.';

  @override
  String get driverGoalSave => 'Save';

  @override
  String get driverGoalRemove => 'Remove goal';

  @override
  String get bookingScanToBoard => 'Scan to board';

  @override
  String get boardTitle => 'Scan to board';

  @override
  String get boardCameraSemantics =>
      'Camera. Point it at the QR code on the driver\'s phone.';

  @override
  String get boardPointCamera => 'Point at the driver\'s QR';

  @override
  String get boardPointCameraHint =>
      'Ask the driver to show the boarding QR, then hold your phone steady over it.';

  @override
  String get boardBoarding => 'Boarding you…';

  @override
  String get boardBoardingHint =>
      'Checking your ticket and that you\'re at the vehicle.';

  @override
  String get boardBoarded => 'You\'re on board';

  @override
  String get boardBoardedHint =>
      'Have a good trip. Your ticket now shows as used.';

  @override
  String get boardFailedTitle => 'Couldn\'t board';

  @override
  String get boardNotACode =>
      'That isn\'t a TroSky boarding QR. Scan the code on the driver\'s phone.';

  @override
  String get boardWrongTrip =>
      'That QR is for another trip. Check you\'re at the right vehicle.';

  @override
  String get boardCodeInvalid =>
      'That code isn\'t valid any more. Scan the code on the driver\'s phone again: it changes every 30 seconds.';

  @override
  String get boardTooFar =>
      'You need to be at the vehicle to board. Move closer and scan again.';

  @override
  String get boardNotNow =>
      'This booking can\'t board now: boarding isn\'t open, or it has already boarded.';

  @override
  String get boardLocationNeeded =>
      'Boarding needs your location, to check you\'re at the vehicle. Allow it and scan again.';

  @override
  String get boardNoPosition =>
      'We couldn\'t find where you are. Turn on location and scan again.';

  @override
  String get boardCameraRefused => 'The camera is off for TroSky';

  @override
  String get boardCameraHint =>
      'Allow the camera in your phone\'s settings to scan the driver\'s QR, or show the driver your ticket.';

  @override
  String get boardScanAgain => 'Scan again';

  @override
  String get boardOpenSettings => 'Open settings';

  @override
  String get boardDone => 'Done';

  @override
  String get boardCameraUnavailable => 'The camera isn\'t working';

  @override
  String get boardCameraUnavailableHint =>
      'Try again, or show the driver your ticket instead.';

  @override
  String get driverProfileVerified => 'Verified driver';

  @override
  String get driverProfileRatings => 'Driver ratings';

  @override
  String get driverProfileOverall => 'Overall';

  @override
  String driverProfileRatingCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ratings',
      one: '1 rating',
    );
    return '$_temp0';
  }

  @override
  String get driverProfileNoRatings =>
      'No ratings yet. Passengers rate you after a trip.';

  @override
  String get driverProfileSafety => 'Safety';

  @override
  String get driverProfileCleanliness => 'Cleanliness';

  @override
  String get driverProfileProfessionalism => 'Professionalism';

  @override
  String get driverProfileTimeliness => 'Timeliness';

  @override
  String driverProfileRatingBar(String aspect, String score) {
    return '$aspect: $score out of 5';
  }

  @override
  String get driverProfileLicence => 'Licence';

  @override
  String get driverProfileDocuments => 'Documents';

  @override
  String get driverProfileNoDocuments => 'No documents uploaded yet.';

  @override
  String get driverDocLicence => 'Driver\'s licence';

  @override
  String get driverDocPhoto => 'Profile photo';

  @override
  String get driverDocGhanaCard => 'Ghana Card';

  @override
  String get driverDocPolice => 'Police clearance';

  @override
  String get driverDocInsurance => 'Insurance certificate';

  @override
  String get driverDocRegistration => 'Vehicle registration';

  @override
  String get driverDocRoadworthy => 'Roadworthiness certificate';

  @override
  String get driverDocOther => 'Other document';

  @override
  String get driverDocApproved => 'Approved';

  @override
  String get driverDocPending => 'Pending';

  @override
  String get driverDocRejected => 'Rejected';

  @override
  String get driverDocExpired => 'Expired';

  @override
  String get driverDocsTitle => 'Documents';

  @override
  String get driverDocsIntro =>
      'Upload clear photos of your papers. A TroSky admin checks your licence with DVLA and your Ghana Card with NIA before you can drive.';

  @override
  String driverDocsProgress(int approved, int total) {
    return '$approved of $total required documents approved';
  }

  @override
  String get driverDocsPrivacy =>
      'Only TroSky\'s verification team can see your documents. They are stored securely and never shown to passengers.';

  @override
  String get driverDocsRequired => 'Required';

  @override
  String get driverDocsOptional => 'Optional';

  @override
  String get driverDocsNotUploaded => 'Not uploaded';

  @override
  String get driverDocsInReview => 'In review';

  @override
  String driverDocsRejectedReason(String reason) {
    return 'Please upload it again: $reason';
  }

  @override
  String get driverDocsUpload => 'Upload';

  @override
  String get driverDocsUploadAgain => 'Upload again';

  @override
  String get driverDocsReplace => 'Replace';

  @override
  String get driverDocsLicenceHint =>
      'Take a photo of the front and back of your DVLA driver\'s licence. Make sure every word is sharp and nothing is cut off.';

  @override
  String get driverDocsGhanaCardHint =>
      'Take a photo of the front and back of your Ghana Card. Make sure the card number and your photo are clear.';

  @override
  String get driverDocsPhotoHint =>
      'Take a clear photo of your face in good light, with no hat or sunglasses. We use it to confirm it\'s you.';

  @override
  String get driverDocsPoliceHint =>
      'If you have a police clearance report, photograph its first page.';

  @override
  String get driverDocsSideFront => 'Front';

  @override
  String get driverDocsSideBack => 'Back';

  @override
  String get driverDocsSidePhoto => 'Your photo';

  @override
  String get driverDocsSidePage => 'First page';

  @override
  String get driverDocsExpiry => 'Expiry date';

  @override
  String get driverDocsSubmit => 'Send for review';

  @override
  String get driverDocsUploadFailed =>
      'We couldn\'t send your document. Check your connection and try again.';

  @override
  String get driverDocsFileRejected =>
      'We couldn\'t use that photo. Retake it in good light and try again.';

  @override
  String get driverDocsDatePassed =>
      'That expiry date has passed. Upload a document that\'s still valid.';

  @override
  String get driverDocsSent => 'Sent. We\'ll let you know once it\'s checked.';

  @override
  String get driverProfileManageDocuments => 'Upload or update documents';

  @override
  String get driverAwaitingUploadDocs => 'Upload your documents';

  @override
  String get driverAwaitingDocsMissing =>
      'Upload your licence, Ghana Card and photo so we can check them.';

  @override
  String get driverProfileVehicle => 'Vehicle';

  @override
  String get driverProfileNoVehicle =>
      'No vehicle assigned yet. Your fleet owner assigns one.';

  @override
  String get driverProfilePlate => 'Plate';

  @override
  String get driverProfileCapacity => 'Capacity';

  @override
  String driverProfileCapacityValue(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count passengers',
      one: '1 passenger',
    );
    return '$_temp0';
  }

  @override
  String get driverProfileStatus => 'Status';

  @override
  String get driverVehicleBus => 'Bus';

  @override
  String get driverVehicleMinibus => 'Minibus';

  @override
  String get driverVehicleShuttle => 'Shuttle';

  @override
  String get driverVehicleSedan => 'Saloon car';

  @override
  String get driverVehicleOther => 'Vehicle';

  @override
  String get driverVehicleSuspended => 'Suspended';

  @override
  String get driverProfileLicenceClass => 'Licence class';

  @override
  String get subscribePlacesError =>
      'Couldn\'t load your Home and Work places.';

  @override
  String get subscribeRetry => 'Retry';

  @override
  String get subscribeTitle => 'Subscribe Commute';

  @override
  String get subscribeSubtitle => 'Guaranteed vehicle, every day';

  @override
  String get subscribeBack => 'Back';

  @override
  String get subscribeRouteLabel => 'ROUTE';

  @override
  String get subscribeDaysLabel => 'COMMUTE DAYS';

  @override
  String get subscribeSlotsLabel => 'TIME SLOTS';

  @override
  String get subscribePlanLabel => 'PLAN';

  @override
  String get subscribePlaceNotSet => 'Not set yet';

  @override
  String get subscribePlaceLoading => 'Loading…';

  @override
  String get subscribePlaceSet => 'Set';

  @override
  String get subscribeDayMon => 'Mon';

  @override
  String get subscribeDayTue => 'Tue';

  @override
  String get subscribeDayWed => 'Wed';

  @override
  String get subscribeDayThu => 'Thu';

  @override
  String get subscribeDayFri => 'Fri';

  @override
  String get subscribeDaySat => 'Sat';

  @override
  String get subscribeMorning => 'Morning Departure';

  @override
  String get subscribeEvening => 'Evening Return';

  @override
  String get subscribePlanWeekly => 'Weekly';

  @override
  String get subscribePlanMonthly => 'Monthly';

  @override
  String get subscribeBestValue => 'BEST VALUE';

  @override
  String get subscribePriceSoon => 'Price soon';

  @override
  String get subscribeSavingsVs => 'vs booking each trip individually';

  @override
  String get subscribeComingSoon => 'Subscriptions coming soon';

  @override
  String get subscribeComingSoonNote =>
      'Pick your days and times now. You can subscribe as soon as plans open.';

  @override
  String get subscribePickADay => 'Pick at least one commute day.';

  @override
  String get subscribeDemoDone =>
      'Demo build: no plan was bought and nothing was paid.';

  @override
  String subscribePlanTrips(int days, int trips) {
    return '$days days × $trips trips';
  }

  @override
  String subscribePlanSave(String amount) {
    return 'Save $amount';
  }

  @override
  String subscribeSavingsWeek(String amount) {
    return 'You save $amount this week';
  }

  @override
  String subscribeSavingsMonth(String amount) {
    return 'You save $amount this month';
  }

  @override
  String subscribeCtaWeekly(String price) {
    return 'Subscribe — $price/week';
  }

  @override
  String subscribeCtaMonthly(String price) {
    return 'Subscribe — $price/month';
  }

  @override
  String get driverAcceptRequest => 'Accept';

  @override
  String get driverAcceptTrip => 'Accept Trip';

  @override
  String get driverAvailableBalance => 'Available Balance';

  @override
  String get driverBackHome => 'Back to Home';

  @override
  String get driverChannelAirtelTigo => 'AirtelTigo Money';

  @override
  String get driverChannelCard => 'Debit Card';

  @override
  String get driverChannelTelecel => 'Telecel Cash';

  @override
  String get driverChannelWallet => 'TroSky Wallet';

  @override
  String get driverDecline => 'Decline';

  @override
  String get driverWithdrawUnconfirmed =>
      'We couldn\'t confirm your request. Check Recent withdrawals before asking again.';

  @override
  String get driverDeclineCantReach => 'Can\'t reach the pickup';

  @override
  String get driverDeclineConfirm => 'Decline';

  @override
  String get driverDeclineOther => 'Another reason';

  @override
  String get driverDeclineRequestTitle => 'Decline this booking?';

  @override
  String get driverDeclineRunningLate => 'Running late';

  @override
  String get driverDeclineTripTitle => 'Decline this trip?';

  @override
  String get driverDeclineVehicleFull => 'Vehicle is full';

  @override
  String get driverDeclineWhy =>
      'Tell operations why. The passenger is offered another vehicle.';

  @override
  String driverDepartsAt(String time) {
    return 'Departs $time';
  }

  @override
  String driverDistanceKm(String km) {
    return '$km km';
  }

  @override
  String driverDurationMin(int minutes) {
    return 'Est. $minutes min';
  }

  @override
  String get driverEstimatedEarning => 'Estimated earning';

  @override
  String driverIncidentAboard(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count passengers on board',
      one: '1 passenger on board',
    );
    return '$_temp0';
  }

  @override
  String get driverIncidentAboardHint =>
      'Operations will see this with your report';

  @override
  String get driverIncidentAccident => 'Accident';

  @override
  String get driverIncidentBreakdown => 'Breakdown';

  @override
  String get driverIncidentDescribeMore =>
      'Describe what happened in a few words (at least 10 characters).';

  @override
  String get driverIncidentDescription => 'Description';

  @override
  String get driverIncidentDescriptionHint =>
      'What happened? Are the passengers safe?';

  @override
  String get driverIncidentGps => 'GPS auto-detected';

  @override
  String get driverIncidentLocating => 'Finding your location…';

  @override
  String get driverIncidentLocationAttached =>
      'Your current location is attached';

  @override
  String get driverIncidentNoLocation => 'Location not available';

  @override
  String get driverIncidentNoLocationHint => 'The report is sent without it';

  @override
  String get driverIncidentPassenger => 'Passenger Issue';

  @override
  String get driverIncidentPickType => 'Choose what happened.';

  @override
  String get driverIncidentRoadHazard => 'Road Hazard';

  @override
  String get driverIncidentSent =>
      'Report sent. TroSky operations have been notified.';

  @override
  String get driverIncidentSubmit => 'Submit Report';

  @override
  String get driverIncidentSubtitle => 'Notify TroSky operations instantly';

  @override
  String get driverIncidentType => 'Incident type';

  @override
  String get driverIncomingRequest => 'Incoming Request';

  @override
  String driverMoreRequests(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count more requests waiting',
      one: '1 more request waiting',
    );
    return '$_temp0';
  }

  @override
  String get driverNewTripAssigned => 'New trip assigned';

  @override
  String get driverNoRequestsBody =>
      'New booking requests appear here while you\'re online.';

  @override
  String get driverNoRequestsTitle => 'No requests waiting';

  @override
  String get driverNoWithdrawals => 'No withdrawals yet.';

  @override
  String driverPassengerCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count passengers',
      one: '1 passenger',
    );
    return '$_temp0';
  }

  @override
  String get driverPassengerReceipts => 'Passenger receipts';

  @override
  String get driverPaymentMethods => 'Payment methods';

  @override
  String get driverPaymentReceipts => 'Payment Receipts';

  @override
  String get driverReceiptsEmpty => 'No payments on this trip yet.';

  @override
  String get driverRecentWithdrawals => 'Recent withdrawals';

  @override
  String get driverReportIncident => 'Report Incident';

  @override
  String get driverRequestAccepted =>
      'Booking accepted. The passenger has been asked to pay.';

  @override
  String get driverRequestDeclined =>
      'Booking declined. It goes to another vehicle.';

  @override
  String get driverRequestMoved => 'Moved from another vehicle';

  @override
  String driverRequestSeats(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count seats requested',
      one: '1 seat requested',
    );
    return '$_temp0';
  }

  @override
  String driverRequestSeatsFor(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count seats',
      one: '1 seat',
    );
    return '$_temp0 for $name';
  }

  @override
  String driverRequestSecondsLeft(int seconds) {
    String _temp0 = intl.Intl.pluralLogic(
      seconds,
      locale: localeName,
      other: '$seconds seconds left to answer',
      one: '1 second left to answer',
    );
    return '$_temp0';
  }

  @override
  String get driverRequestGone =>
      'This request has already been answered or has expired.';

  @override
  String driverRequestsWaiting(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count booking requests',
      one: 'New booking request',
    );
    return '$_temp0';
  }

  @override
  String get driverRequestAlertBody =>
      'Accept or decline before it goes to another vehicle.';

  @override
  String get driverRespond => 'Respond';

  @override
  String get driverRoute => 'Route';

  @override
  String get driverRouteEnd => 'Last stop';

  @override
  String get driverRouteStart => 'First stop';

  @override
  String driverSeatLabel(String seat) {
    return 'Seat $seat';
  }

  @override
  String driverSeatsOf(int booked, int total) {
    return '$booked / $total';
  }

  @override
  String get driverStatPassengers => 'Passengers';

  @override
  String get driverStatPerSeat => 'Per Seat';

  @override
  String get driverTodaysEarnings => 'Today\'s Earnings';

  @override
  String get driverTripAccepted => 'Trip accepted.';

  @override
  String get driverTripCollected => 'This Trip Collected';

  @override
  String get driverTripDeclined =>
      'Trip declined. Operations will assign another driver.';

  @override
  String get driverWithdraw => 'Withdraw';

  @override
  String get driverWithdrawAboveBalance =>
      'That is more than your available balance.';

  @override
  String get driverWithdrawAmount => 'Withdrawal amount';

  @override
  String driverWithdrawAmountCta(String amount) {
    return 'Withdraw $amount';
  }

  @override
  String get driverWithdrawAmountInvalid =>
      'Enter an amount like 150 or 150.50.';

  @override
  String get driverWithdrawConfirm => 'Withdraw';

  @override
  String driverWithdrawConfirmBody(String network, String number) {
    return 'We will send it to $network $number once TroSky approves the payout. Check the number: payouts to a wrong number cannot be reversed.';
  }

  @override
  String driverWithdrawConfirmTitle(String amount) {
    return 'Withdraw $amount?';
  }

  @override
  String get driverWithdrawFrozen =>
      'Your wallet is on hold. Please contact TroSky support.';

  @override
  String get driverWithdrawMax => 'Max';

  @override
  String driverWithdrawMinimum(String amount) {
    return 'The minimum withdrawal is $amount.';
  }

  @override
  String get driverWithdrawNote =>
      'Processing fee: ₵0.00 · Paid out after TroSky approves it, usually within a day.';

  @override
  String get driverWithdrawNumber => 'Mobile money number';

  @override
  String get driverWithdrawPhoneLabel => 'Number to pay';

  @override
  String get driverWithdrawPhoneInvalid => 'Enter a valid Ghana mobile number.';

  @override
  String get driverWithdrawSent =>
      'Withdrawal requested. You will be paid once it is approved.';

  @override
  String get driverWithdrawSubtitle => 'Transfer to Mobile Money';

  @override
  String get driverWithdrawTitle => 'Withdraw Earnings';

  @override
  String get driverWithdrawToMomo => 'Withdraw to MoMo';

  @override
  String get driverWithdrawalApproved => 'Approved';

  @override
  String get driverWithdrawalCompleted => 'Completed';

  @override
  String get driverWithdrawalFailed => 'Failed';

  @override
  String get driverWithdrawalPending => 'Pending review';

  @override
  String get driverWithdrawalRejected => 'Rejected';

  @override
  String get driverIncidentLocation => 'Location';

  @override
  String get profileGhanaCardUnverified => 'Ghana Card Unverified';

  @override
  String get profileGhanaCardPending => 'Ghana Card under review';

  @override
  String get profileGhanaCardVerified => 'Ghana Card Verified';

  @override
  String get profileGhanaCardRejected => 'Ghana Card not verified';

  @override
  String get profileAvatarVerified => 'Verified';

  @override
  String get profileVerifyCardTitle => 'Verify Ghana Card';

  @override
  String get profileVerifyCardBody => 'Higher limits · Extra trust badge';

  @override
  String get profileVerifyCardAction => 'Verify';

  @override
  String get profileVerifyCardPendingBody =>
      'We’ll let you know when it’s checked';

  @override
  String get profileVerifyCardRejectedBody =>
      'Tap to see why and send it again';

  @override
  String get profileVerifyCardRetry => 'Try again';

  @override
  String get profileRowSavedAddresses => 'Saved addresses';

  @override
  String get profileRowTrustedContacts => 'Trusted contacts';

  @override
  String get profileRowPrivacySecurity => 'Privacy & security';

  @override
  String get ghanaCardTitle => 'Verify your Ghana Card';

  @override
  String get ghanaCardIntro =>
      'Optional. A verified card adds a trust badge to your profile and higher limits.';

  @override
  String get ghanaCardPrivacy =>
      'Only TroSky’s verification team sees these photos. If your card isn’t accepted, they’re deleted.';

  @override
  String get ghanaCardNumberLabel => 'Ghana Card number';

  @override
  String get ghanaCardNumberHint => 'GHA-123456789-0';

  @override
  String get ghanaCardNumberInvalid =>
      'Enter the number as it is on your card, like GHA-123456789-0.';

  @override
  String get ghanaCardFrontTitle => 'Front of your card';

  @override
  String get ghanaCardFrontHint =>
      'Lay it flat in good light, with all four corners in the photo.';

  @override
  String get ghanaCardSelfieTitle => 'A selfie';

  @override
  String get ghanaCardSelfieHint =>
      'Face the camera with no hat or sunglasses. We compare it with your card photo.';

  @override
  String get ghanaCardTakePhoto => 'Take photo';

  @override
  String get ghanaCardChooseGallery => 'Choose from gallery';

  @override
  String get ghanaCardRetake => 'Retake';

  @override
  String get ghanaCardPhotoAdded => 'Photo added';

  @override
  String get ghanaCardSubmit => 'Send for checking';

  @override
  String get ghanaCardCameraDenied =>
      'TroSky can’t use the camera. Allow it in Settings, or choose a photo from your gallery.';

  @override
  String get ghanaCardPhotoFailed =>
      'That photo couldn’t be used. Try another one.';

  @override
  String get ghanaCardNotAvailable =>
      'Ghana Card verification isn’t available yet. Please try again soon.';

  @override
  String get ghanaCardSubmitFailed =>
      'We couldn’t send your card. Check your connection and try again.';

  @override
  String get ghanaCardPendingTitle => 'We’re checking your card';

  @override
  String get ghanaCardPendingBody =>
      'This usually takes up to a day. We’ll send you a notification when it’s done.';

  @override
  String get ghanaCardVerifiedTitle => 'Your Ghana Card is verified';

  @override
  String get ghanaCardVerifiedBody => 'Your profile shows the verified badge.';

  @override
  String get ghanaCardRejectedTitle => 'We couldn’t verify your card';

  @override
  String ghanaCardRejectedReason(String reason) {
    return 'Reason: $reason';
  }

  @override
  String get ghanaCardSendAgain => 'Send it again';

  @override
  String ghanaCardNumberOnFile(String number) {
    return 'Card $number';
  }

  @override
  String get ghanaCardLoadFailed => 'Couldn’t load your verification status.';

  @override
  String get ghanaCardRetry => 'Retry';

  @override
  String get trustedContactsTitle => 'Trusted contacts';

  @override
  String get trustedContactsIntro =>
      'If you send an SOS, TroSky texts these people so they know you need help.';

  @override
  String get trustedContactsEmptyTitle => 'No trusted contacts yet';

  @override
  String get trustedContactsEmptyBody =>
      'Add someone you trust, like a family member, so they hear from us if you send an SOS.';

  @override
  String get trustedContactsAdd => 'Add contact';

  @override
  String get trustedContactsNameLabel => 'Name';

  @override
  String get trustedContactsPhoneLabel => 'Phone number';

  @override
  String get trustedContactsRelationLabel => 'Relationship (optional)';

  @override
  String get trustedContactsSave => 'Save';

  @override
  String get trustedContactsPrimary => 'Primary';

  @override
  String get trustedContactsRemove => 'Remove';

  @override
  String trustedContactsRemoveTitle(String name) {
    return 'Remove $name?';
  }

  @override
  String get trustedContactsRemoveBody =>
      'They won’t be texted if you send an SOS.';

  @override
  String get trustedContactsCancel => 'Cancel';

  @override
  String get trustedContactsNameInvalid => 'Enter their name.';

  @override
  String get trustedContactsSaveFailed =>
      'Couldn’t save this contact. Try again.';

  @override
  String get trustedContactsRemoveFailed =>
      'Couldn’t remove this contact. Try again.';

  @override
  String get trustedContactsLoadFailed =>
      'Couldn’t load your trusted contacts.';

  @override
  String get devicesTitle => 'Devices & sessions';

  @override
  String get devicesIntro =>
      'Phones and browsers signed in to your account. If you don\'t recognise one, or lost a phone, sign it out.';

  @override
  String get devicesThisPhone => 'This phone';

  @override
  String get devicesActiveNow => 'Active now';

  @override
  String devicesLastActive(String when) {
    return 'Last active $when';
  }

  @override
  String get devicesSignOut => 'Sign out';

  @override
  String devicesSignOutSemantics(String device) {
    return 'Sign out $device';
  }

  @override
  String get devicesSignOutOthers => 'Sign out of all other devices';

  @override
  String devicesSignOutOneTitle(String device) {
    return 'Sign out $device?';
  }

  @override
  String get devicesSignOutOneBody =>
      'It will need your password or a code to sign in again.';

  @override
  String get devicesSignOutOthersTitle => 'Sign out of all other devices?';

  @override
  String get devicesSignOutOthersBody =>
      'Every device except this phone will need your password or a code to sign in again.';

  @override
  String devicesSignedOut(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Signed out of $count devices.',
      one: 'Signed out of 1 device.',
    );
    return '$_temp0';
  }

  @override
  String get devicesLoadFailed =>
      'Couldn\'t load your devices. Check your connection.';

  @override
  String get devicesAndroid => 'Android phone';

  @override
  String get devicesIphone => 'iPhone';

  @override
  String get devicesBrowser => 'Web browser';

  @override
  String get devicesUnknown => 'Unknown device';

  @override
  String get appLockTitle => 'TroSky is locked';

  @override
  String get appLockSubline =>
      'Use your fingerprint, face or phone PIN to open TroSky.';

  @override
  String get appLockUnlock => 'Unlock';

  @override
  String get appLockSignOut => 'Sign out';

  @override
  String get appLockSos => 'SOS: get help now';

  @override
  String get appLockPromptUnlock => 'Unlock TroSky';

  @override
  String get appLockPromptEnable => 'Confirm it\'s you to turn on app lock';

  @override
  String get appLockPromptDisable => 'Confirm it\'s you to turn off app lock';

  @override
  String get appLockSetting => 'App lock';

  @override
  String get appLockDescription =>
      'Ask for your fingerprint, face or phone PIN when TroSky opens';

  @override
  String get appLockUnsupported => 'Set a screen lock on your phone first';

  @override
  String get appLockTurnedOn => 'App lock is on';

  @override
  String get appLockTurnedOff => 'App lock is off';

  @override
  String get appLockUnavailable =>
      'Couldn\'t ask for your fingerprint, face or PIN. Try again.';

  @override
  String get driverProfileSignOutBody =>
      'You won\'t get booking requests until you sign back in with your phone or email.';

  @override
  String get deleteAccountScopeBulletsDriver =>
      '• Your profile, name and contact details.\n• Your driver profile, so this account can\'t take trips any more.\n• Preferences and cached data on this phone.';

  @override
  String get deleteAccountDriverEarningsNote =>
      'Withdraw your earnings, and wait until they\'re paid, before you delete your account.';

  @override
  String deleteAccountDriverBalanceNote(String amount) {
    return 'You still have $amount in earnings. Withdraw it, and wait until it\'s paid, before you delete your account.';
  }

  @override
  String deleteAccountDriverSmallBalanceNote(String amount, String minimum) {
    return 'You still have $amount, less than the smallest withdrawal of $minimum. Ask the TroSky team to pay it out before you delete your account.';
  }

  @override
  String get deleteAccountDriverPending =>
      'Your withdrawal hasn\'t been paid yet. You can delete your account once it has.';

  @override
  String deleteAccountDriverTripsNote(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'You\'ve booked seats on $count trips as a passenger. Cancel them first if you won\'t take them.',
      one:
          'You\'ve booked a seat on a trip as a passenger. Cancel it first if you won\'t take it.',
    );
    return '$_temp0';
  }

  @override
  String get notifPrefsBookingUpdatesDescDriver =>
      'Booking requests and trip changes. Turn this off and you won\'t be told about new requests.';

  @override
  String get driverNavigate => 'Navigate in Google Maps';

  @override
  String get driverNavigateFailed =>
      'Couldn\'t open Google Maps. Install it or try again.';

  @override
  String get pushPrimerTitle => 'Know when your driver answers';

  @override
  String get pushPrimerBody =>
      'Turn on notifications and we\'ll tell you when your driver accepts, and if your trip changes.';

  @override
  String get pushPrimerAllow => 'Turn on notifications';

  @override
  String get pushPrimerLater => 'Not now';

  @override
  String searchPassengers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count passengers',
      one: '1 passenger',
    );
    return '$_temp0';
  }

  @override
  String get searchTimePassed => 'That time has passed. Choose a later one.';

  @override
  String get passengersTitle => 'How many passengers?';

  @override
  String passengersBody(int max) {
    return 'Fares are shown for your group. Up to $max seats in one booking.';
  }

  @override
  String get seatsUnanswered =>
      'We don\'t know yet if your seats were reserved. Tap Reserve again to find out.';

  @override
  String seatsTooFew(int count, int group) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count seats are',
      one: '1 seat is',
    );
    return 'Only $_temp0 free for your group of $group.';
  }

  @override
  String get rateNotYet =>
      'This trip hasn\'t been closed yet. Try again in a few minutes.';

  @override
  String seatsPickForMe(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Pick $count seats for us',
      one: 'Pick a seat for me',
    );
    return '$_temp0';
  }

  @override
  String get seatsZoneFront =>
      'This is a short ride, so your seats are at the front, near the door.';

  @override
  String get seatsZoneBack =>
      'This is a long ride, so your seats are at the back. The front is for people getting off sooner.';

  @override
  String get seatsOtherRides =>
      'This seat is kept for another length of ride. Choose one of the bright seats.';

  @override
  String seatLabelOtherRides(String number) {
    return 'Seat $number, kept for other rides';
  }

  @override
  String seatsPlusFee(String fee) {
    return '+ $fee service fee';
  }

  @override
  String get seatsRiders => 'Riders';

  @override
  String get seatsRidersLabel => 'Riders: say who is travelling';

  @override
  String get ridersTitle => 'Who is travelling?';

  @override
  String get ridersBody =>
      'The driver sees these names. Leave a name empty to keep the one shown.';

  @override
  String ridersSeat(String number) {
    return 'SEAT $number';
  }

  @override
  String ridersNameLabel(String number) {
    return 'Name, seat $number';
  }

  @override
  String get ridersNameHint => 'Full name';

  @override
  String get ridersNameError => 'Enter a name with at least 2 letters.';

  @override
  String ridersPhoneLabel(String number) {
    return 'Phone, seat $number, optional';
  }

  @override
  String get ridersPhoneHint => 'Phone number (optional)';

  @override
  String get ridersSave => 'Save';

  @override
  String paymentFareChanged(String before, String after) {
    return 'The fare changed from $before to $after while you were booking.';
  }

  @override
  String driverHeldTitle(String amount) {
    return '$amount on hold';
  }

  @override
  String driverHeldBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'The tickets of $count passengers weren\'t scanned.',
      one: 'The ticket of 1 passenger wasn\'t scanned.',
    );
    return '$_temp0 The TroSky team checks the trip before this is paid. Scan every ticket to be paid at once.';
  }

  @override
  String get driverHeldOtherCash =>
      'Another driver took the cash of some passengers before you had the trip. The TroSky team checks it before this is paid.';

  @override
  String get payoutCodeTitle => 'Confirm this number';

  @override
  String payoutCodeBody(String number) {
    return 'We send money only to a number you have confirmed. Enter the code we texted to $number.';
  }

  @override
  String payoutCodeSending(String number) {
    return 'Sending a code to $number…';
  }

  @override
  String get payoutCodeConfirm => 'Confirm and withdraw';

  @override
  String get errorTooManyUnpaidBookings =>
      'You already have bookings waiting to be paid. Pay for one or cancel it, then book again.';

  @override
  String get trustedContactsLimit =>
      'You can\'t save any more contacts. Remove one first.';

  @override
  String get deleteAccountOpenBookings =>
      'You have a trip that isn\'t over, or a refund on its way. Take the trip or cancel it, and wait for any refund, before you delete your account.';

  @override
  String deleteAccountWalletBalance(String amount) {
    return 'You still have $amount in your wallet. Spend it on a trip, or ask the TroSky team to return it, before you delete your account.';
  }

  @override
  String get deleteAccountDriverHeld =>
      'The TroSky team is still checking some of your pay. You can delete your account once that is settled.';

  @override
  String get driverNoShow => 'Not here';

  @override
  String driverNoShowNamed(String name) {
    return '$name isn\'t here';
  }

  @override
  String driverNoShowTitle(String name) {
    return '$name isn\'t here?';
  }

  @override
  String driverNoShowBody(String stop) {
    return 'Only if you came to $stop and waited. Their seat is free from now on. TroSky puts them on the next vehicle, with no refund. If they have no moves left, their booking ends, and if they paid in the app you get a small part of it.';
  }

  @override
  String get driverNoShowDone => 'Marked as not here. Their seat is free.';

  @override
  String get driverNoShowBeforeTime =>
      'They still have until the departure time to be here.';

  @override
  String get driverNoShowTooEarly => 'You haven\'t reached their stop yet.';

  @override
  String get driverNoShowBoarded => 'This passenger has already boarded.';

  @override
  String get driverRatePassenger => 'Rate';

  @override
  String driverRatePassengerNamed(String name) {
    return 'Rate $name';
  }

  @override
  String get driverRatePassengerBody =>
      'Other drivers see the average on booking requests. The passenger isn\'t told.';

  @override
  String get driverRatePassengerHint => 'Anything to add? (optional)';

  @override
  String get driverRatePassengerSend => 'Send rating';

  @override
  String get driverRatePassengerNotYet =>
      'You can rate them once their ride is over.';

  @override
  String get driverRatePassengerDone => 'Thanks, your rating is saved.';

  @override
  String driverRequestRating(String score, int count) {
    return '★ $score ($count)';
  }

  @override
  String driverRequestRatingLabel(String score, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count drivers',
      one: '1 driver',
    );
    return 'Rated $score out of 5 by $_temp0';
  }

  @override
  String get driverPerformanceTitle => 'Last 30 days';

  @override
  String get driverPerformanceNone =>
      'Your acceptance and cancellation rates show here once you answer requests.';

  @override
  String driverPerformancePercent(int percent) {
    return '$percent%';
  }

  @override
  String get driverPerformanceAccepted => 'Requests accepted';

  @override
  String driverPerformanceAcceptedOf(int accepted, int total) {
    return '$accepted of $total';
  }

  @override
  String get driverPerformanceCancelled => 'Trips given back';

  @override
  String driverPerformanceCancelledOf(int cancelled, int total) {
    return '$cancelled of $total';
  }

  @override
  String get driverHistoryAll => 'All';

  @override
  String get driverHistoryAnyDate => 'Any date';

  @override
  String driverHistoryDates(String from, String to) {
    return '$from – $to';
  }

  @override
  String get driverHistoryClearDates => 'Show every date';

  @override
  String get driverHistoryNoMatch => 'No trips match these filters.';

  @override
  String get bookingStatusNextVehicle => 'Next vehicle soon';

  @override
  String get bookingMissedWaiting =>
      'You weren\'t there when your vehicle came. We\'ll put you on the next one with a free seat and tell you which. There\'s nothing more to pay.';

  @override
  String get bookingMissedWaitingCash =>
      'You weren\'t there when your vehicle came. We\'ll put you on the next one with a free seat and tell you which. You pay its driver.';

  @override
  String bookingMissedLast(String time, String refund, String paid) {
    return 'You missed the last vehicle we could move you to. Cancel by $time, or we\'ll cancel the booking for you. Either way, $refund of the $paid you paid comes back.';
  }

  @override
  String bookingMissedLastCash(String time) {
    return 'You missed the last vehicle we could move you to. Cancel by $time, or we\'ll cancel the booking for you. There\'s nothing to pay.';
  }

  @override
  String get bookingStatusMissed => 'Missed';

  @override
  String bookingMissedMovedTo(String plate) {
    return 'You weren\'t there when your vehicle came, so we moved you to $plate. Your ticket works on this one.';
  }

  @override
  String get bookingMissedMoved =>
      'You weren\'t there when your vehicle came, so we moved you to this one. Your ticket works on it.';

  @override
  String get bookingMissedEnded =>
      'You weren\'t there when your vehicle came, so there is no refund.';

  @override
  String bookingMissedDeciding(String refund, String paid) {
    return 'You missed the last vehicle we could move you to. Our team is looking at your request to cancel, and $refund of the $paid you paid comes back.';
  }

  @override
  String get bookingMissedPartBack =>
      'You missed the last vehicle we could move you to, so the booking ended and part of what you paid comes back.';

  @override
  String get bookingMissedEndedCash =>
      'You weren\'t there when your vehicle came. There\'s nothing to pay.';

  @override
  String get cancelNoRefundTitle => 'No refund';

  @override
  String get cancelNoRefundBody =>
      'You already missed a vehicle on this ticket. If you cancel, the ticket ends and nothing comes back.';

  @override
  String get waitingOfferTitle => 'No seat? Join the waiting list';

  @override
  String waitingOfferBody(int seats) {
    String _temp0 = intl.Intl.pluralLogic(
      seats,
      locale: localeName,
      other:
          'If $seats seats come free that day, we\'ll tell you in turn. We can\'t hold them, so book quickly.',
      one:
          'If a seat comes free that day, we\'ll tell you in turn. We can\'t hold it, so book quickly.',
    );
    return '$_temp0';
  }

  @override
  String get waitingNeedsPickup =>
      'Choose the stop you\'ll board at to join the waiting list.';

  @override
  String get waitingJoin => 'Join the waiting list';

  @override
  String get waitingSeatsFree =>
      'A vehicle has free seats. Search again to see it.';

  @override
  String get waitingLimit =>
      'You\'re on as many waiting lists as you can be. Leave one in Trips first.';

  @override
  String get waitingNoRouteTitle => 'TroSky doesn\'t run this ride yet';

  @override
  String get waitingNoRouteBody =>
      'Tell us you want it. We add routes where people ask for them.';

  @override
  String get waitingChip => 'Waiting';

  @override
  String get waitingChipOffered => 'Seat free';

  @override
  String waitingWhen(String day, int seats) {
    String _temp0 = intl.Intl.pluralLogic(
      seats,
      locale: localeName,
      other: '$day · $seats seats',
      one: '$day · 1 seat',
    );
    return '$_temp0';
  }

  @override
  String waitingAhead(int people) {
    String _temp0 = intl.Intl.pluralLogic(
      people,
      locale: localeName,
      other: '$people people are ahead of you.',
      one: '1 person is ahead of you.',
      zero: 'You\'re next. We\'ll tell you when a seat comes free.',
    );
    return '$_temp0';
  }

  @override
  String waitingOffered(int seats, String time) {
    String _temp0 = intl.Intl.pluralLogic(
      seats,
      locale: localeName,
      other:
          '$seats seats are free. It\'s your turn until $time, but we can\'t hold them.',
      one:
          'A seat is free. It\'s your turn until $time, but we can\'t hold it.',
    );
    return '$_temp0';
  }

  @override
  String get waitingBook => 'Book now';

  @override
  String get waitingLeave => 'Leave the list';

  @override
  String get waitingStay => 'Keep my place';

  @override
  String get waitingLeaveTitle => 'Leave the waiting list?';

  @override
  String get waitingLeaveBody =>
      'You\'ll lose your place. If you join again, you start at the back.';

  @override
  String get routeRequestAsk => 'Ask for this route';

  @override
  String get routeRequestTitle => 'Ask for a route';

  @override
  String get routeRequestIntro =>
      'Where would you ride if TroSky went there? We\'ll tell you when it does.';

  @override
  String get routeRequestNoteLabel => 'When, or anything else (optional)';

  @override
  String get routeRequestNameNeeded => 'Enter the name of the place.';

  @override
  String get routeRequestSamePlace => 'Choose two different places.';

  @override
  String get routeRequestSend => 'Send request';

  @override
  String get routeRequestSent => 'Thank you. We\'ve got your request.';

  @override
  String get routeRequestMine => 'YOUR REQUESTS';

  @override
  String get routeRequestLoadFailed => 'We couldn\'t load your requests.';

  @override
  String get routeRequestOpen => 'Asked';

  @override
  String get routeRequestPlanned => 'Planned';

  @override
  String get routeRequestAdded => 'Running now';

  @override
  String get routeRequestDeclined => 'Not for now';

  @override
  String get changePhoneTitle => 'Change phone number';

  @override
  String get changePhoneIntro =>
      'You sign in with this number. We\'ll send a 6-digit code to confirm the new one.';

  @override
  String get changePhoneCurrentLabel => 'Current number';

  @override
  String get changePhoneNewLabel => 'New phone number';

  @override
  String get changePhoneSame => 'That is already your number.';

  @override
  String get changePhoneTaken =>
      'This number is already linked to another TroSky account.';

  @override
  String get changePhoneEmailNeeded =>
      'Add an email address to your account first. The code is sent there.';

  @override
  String get changePhoneVerifyTitle => 'Confirm your new number';

  @override
  String get changePhoneConfirm => 'Confirm new number';

  @override
  String get changePhoneDone =>
      'Phone number changed. Sign in with it from now on.';

  @override
  String get piiPhoneNote => 'You sign in with this number.';

  @override
  String get piiPhoneChange => 'Change';

  @override
  String get payCash => 'Cash';

  @override
  String payCashDetail(String amount) {
    return '$amount to the driver on the trip';
  }

  @override
  String payOptionSaving(String amount, String saving) {
    return '$amount, you save $saving';
  }

  @override
  String payYouSave(String saving) {
    return 'You save $saving';
  }

  @override
  String payCashSaveHint(String saving) {
    return 'Pay in the app to save $saving';
  }

  @override
  String payMethodSheetSaving(String saving) {
    return 'Pay with MoMo or your wallet and save $saving on the cash price.';
  }

  @override
  String payCashButton(String amount) {
    return 'Book, pay $amount in cash';
  }

  @override
  String get payCashBookedTitle => 'Your seats are booked';

  @override
  String payCashBookedBody(String amount) {
    return 'Pay the driver $amount in cash on the trip. Have the exact amount ready if you can.';
  }

  @override
  String get payCashRefused => 'Cash isn\'t available for this booking.';

  @override
  String get payCashOff => 'Cash isn\'t available right now.';

  @override
  String get payCashTooManySeats => 'This is too many seats to pay in cash.';

  @override
  String get payCashAlreadyOpen => 'Your other cash trip isn\'t finished yet.';

  @override
  String get payCashUnpaidBefore =>
      'Cash is off for you for now: drivers reported cash trips you missed or didn\'t pay for.';

  @override
  String get payCashNotTaken => 'This trip doesn\'t take cash.';

  @override
  String get payCashTripOver => 'This trip is over.';

  @override
  String get bookingStatusCashUpcoming => 'Cash · Upcoming';

  @override
  String get bookingStatusCashUnderWay => 'Cash · On the way';

  @override
  String get bookingAppDiscount => 'Discount for paying in the app';

  @override
  String bookingAmountOff(String amount) {
    return '-$amount';
  }

  @override
  String get bookingPaidWith => 'Paid with';

  @override
  String bookingCashDue(String amount) {
    return 'Pay the driver $amount in cash on the trip.';
  }

  @override
  String get bookingCashNotPaid =>
      'The driver said the cash wasn\'t paid. If you did pay, contact support.';

  @override
  String get cancelCashTitle => 'Nothing to refund';

  @override
  String get cancelCashBody =>
      'You were going to pay the driver in cash, so you haven\'t been charged.';

  @override
  String receiptDiscount(String amount) {
    return 'Discount for paying in the app: -$amount';
  }

  @override
  String get walletKindCashCollected => 'Cash you collected';

  @override
  String driverCashCollect(String amount, int seats) {
    String _temp0 = intl.Intl.pluralLogic(
      seats,
      locale: localeName,
      other: 'Collect $amount in cash for $seats seats',
      one: 'Collect $amount in cash',
    );
    return '$_temp0';
  }

  @override
  String get driverCashReceived => 'Received';

  @override
  String get driverCashNotPaid => 'Not paid';

  @override
  String driverCashReceivedAmount(String amount) {
    return 'Cash received: $amount';
  }

  @override
  String driverCashNotPaidAmount(String amount) {
    return 'Cash not paid: $amount';
  }

  @override
  String driverCashAnswerNamed(String answer, String amount, String name) {
    return '$answer: $amount from $name';
  }

  @override
  String driverCashNotPaidTitle(String amount) {
    return 'Not paid $amount?';
  }

  @override
  String get driverCashNotPaidBody =>
      'You earn nothing for this booking, and we tell the passenger. You can change it until the trip ends.';

  @override
  String driverCompleteTripCash(String amount) {
    return '$amount in cash has no answer yet and will count as received. If someone didn\'t pay, go back and tap Not paid first.';
  }

  @override
  String get bookingNotThere => 'Passengers not there';

  @override
  String receiptNotThere(String amount) {
    return 'Passengers not there: -$amount';
  }

  @override
  String get driverCashAlreadyReceived =>
      'You said you received this booking\'s cash, so someone was there. If nobody paid you, choose Not paid first.';

  @override
  String get driverCashNextDriver =>
      'They missed your vehicle, so the driver of their next one collects this cash.';

  @override
  String get driverCashSettled =>
      'This ride is over, so its cash can\'t be changed here. Contact the TroSky team.';

  @override
  String get driverCashNotYet =>
      'You can confirm cash once boarding has started.';

  @override
  String get driverCashNotCash => 'This booking isn\'t paid in cash.';

  @override
  String get driverCashNotAnswered =>
      'First say whether you received the cash from the passengers aboard.';

  @override
  String get driverCashOtherDriver =>
      'Another driver took this cash before you had the trip.';

  @override
  String get driverOwedLabel => 'You owe TroSky';

  @override
  String driverOwedBody(String amount) {
    return 'You kept cash fares, so TroSky\'s part comes out of your balance. The $amount is paid from your next MoMo and wallet trips, or you can pay it now.';
  }

  @override
  String get driverOwedTopUp => 'Pay with MTN MoMo';

  @override
  String deleteAccountOwes(String amount) {
    return 'You owe TroSky $amount from cash trips. Pay it before you delete your account.';
  }

  @override
  String get callIncoming => 'Incoming call';

  @override
  String get callCalling => 'Calling…';

  @override
  String get callRinging => 'Ringing…';

  @override
  String get callConnecting => 'Connecting…';

  @override
  String get callReconnecting => 'Connection lost. Reconnecting…';

  @override
  String get callYourDriver => 'Your driver';

  @override
  String get callYourPassenger => 'Your passenger';

  @override
  String get callNumbersHidden => 'Your phone numbers stay private.';

  @override
  String get callAnswer => 'Answer';

  @override
  String get callDecline => 'Decline';

  @override
  String get callHangUp => 'End call';

  @override
  String get callMute => 'Mute';

  @override
  String get callSpeaker => 'Speaker';

  @override
  String get callMinimise => 'Use the app';

  @override
  String get callAgain => 'Call again';

  @override
  String get callClose => 'Close';

  @override
  String get callOpenSettings => 'Open settings';

  @override
  String get callEnded => 'Call ended';

  @override
  String get callDeclined => 'They can\'t talk right now.';

  @override
  String get callNoAnswer => 'No answer.';

  @override
  String get callGaveUp => 'They hung up.';

  @override
  String get callElsewhere => 'Answered on your other phone.';

  @override
  String get callBusy => 'They\'re on another call. Try again shortly.';

  @override
  String get callClosed =>
      'You can call each other from shortly before departure until the trip ends.';

  @override
  String get callUnavailable => 'Calls aren\'t available yet.';

  @override
  String get callNoMicrophone =>
      'TroSky needs the microphone for calls. Allow it in your phone\'s settings, then try again.';

  @override
  String get callOffline => 'No connection. Check your internet and try again.';

  @override
  String get callTooMany =>
      'Too many calls in a short time. Try again in a few minutes.';

  @override
  String get callLost => 'The call was cut off.';

  @override
  String get callFailed => 'The call didn\'t go through. Try again.';

  @override
  String get callNotifyDriver => 'Your driver is calling';

  @override
  String get callNotifyPassenger => 'Your passenger is calling';

  @override
  String get callNotifyBody => 'Tap to answer in TroSky.';

  @override
  String get callNotifyOngoing => 'Call in progress';

  @override
  String get callNotifyReturn => 'Tap to return to it.';

  @override
  String callReturn(String name) {
    return 'On a call with $name. Tap to return.';
  }

  @override
  String callReturnIncoming(String name) {
    return '$name is calling. Tap to answer.';
  }

  @override
  String driverCallNamed(String name) {
    return 'Call $name';
  }
}
