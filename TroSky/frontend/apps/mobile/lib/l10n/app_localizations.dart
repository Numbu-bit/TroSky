import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_fr.dart';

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
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('fr'),
  ];

  /// Heading under the logo on the splash screen (S-01).
  ///
  /// In en, this message translates to:
  /// **'Your Journey. On Time.'**
  String get splashTagline;

  /// Line under the splash heading (S-01).
  ///
  /// In en, this message translates to:
  /// **'Ghana\'s Shared Transport Platform'**
  String get splashSubtitle;

  /// Screen reader label for the animated loading dots on the splash screen.
  ///
  /// In en, this message translates to:
  /// **'Loading'**
  String get splashLoading;

  /// Top-right link on every onboarding page (S-02); skips to Sign Up.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get onboardingSkip;

  /// Button on onboarding pages 1 and 2 (S-02).
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get onboardingNext;

  /// Button on the last onboarding page (S-02); goes to Sign Up.
  ///
  /// In en, this message translates to:
  /// **'Get Started'**
  String get onboardingGetStarted;

  /// Screen reader label for the onboarding page dots (S-02).
  ///
  /// In en, this message translates to:
  /// **'Page {page} of {count}'**
  String onboardingPageOf(int page, int count);

  /// Onboarding page 1 heading (S-02). The line break is part of the design.
  ///
  /// In en, this message translates to:
  /// **'Book a Seat,\nNot a Whole Car'**
  String get onboarding1Title;

  /// Onboarding page 1 text (S-02).
  ///
  /// In en, this message translates to:
  /// **'Find a shared vehicle going your way, book a single seat, and split the fare with fellow riders.'**
  String get onboarding1Body;

  /// Onboarding page 2 heading (S-02). The line break is part of the design.
  ///
  /// In en, this message translates to:
  /// **'Share the Ride,\nSplit the Fare'**
  String get onboarding2Title;

  /// Onboarding page 2 text (S-02).
  ///
  /// In en, this message translates to:
  /// **'As more passengers board, the cost splits between you, so you pay a fraction of what a private ride would cost.'**
  String get onboarding2Body;

  /// Onboarding page 3 heading (S-02). The line break is part of the design.
  ///
  /// In en, this message translates to:
  /// **'Subscribe Your\nDaily Commute'**
  String get onboarding3Title;

  /// Onboarding page 3 text (S-02).
  ///
  /// In en, this message translates to:
  /// **'Set up a recurring commute, your vehicle, guaranteed, every morning and evening.'**
  String get onboarding3Body;

  /// Welcome screen (S-04, P4_SignUp) heading, as designed.
  ///
  /// In en, this message translates to:
  /// **'Welcome to TroSky'**
  String get welcomeTitle;

  /// Welcome screen (S-04, P4_SignUp) subtitle, as designed.
  ///
  /// In en, this message translates to:
  /// **'Your journey. On time. Every time.'**
  String get welcomeSubtitle;

  /// Label above the phone field, in capitals as designed.
  ///
  /// In en, this message translates to:
  /// **'PHONE NUMBER'**
  String get phoneLabel;

  /// Placeholder in the phone field, as designed.
  ///
  /// In en, this message translates to:
  /// **'XX XXX XXXX'**
  String get phoneHint;

  /// Screen reader label for the country prefix.
  ///
  /// In en, this message translates to:
  /// **'Country: Ghana, +233'**
  String get phoneCountry;

  /// Title of the one-item country sheet.
  ///
  /// In en, this message translates to:
  /// **'Country'**
  String get countrySheetTitle;

  /// The only country in the sheet.
  ///
  /// In en, this message translates to:
  /// **'Ghana (+233)'**
  String get countryGhana;

  /// Note under the country list.
  ///
  /// In en, this message translates to:
  /// **'TroSky is only in Ghana for now.'**
  String get countryOnlyGhana;

  /// Welcome screen (S-04, P4_SignUp) button. 'Continue' instead of the design's 'Send OTP' (decision 11).
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get welcomeContinue;

  /// Welcome screen (S-04, P4_SignUp) divider, as designed.
  ///
  /// In en, this message translates to:
  /// **'or continue with'**
  String get welcomeOrContinueWith;

  /// Welcome screen (S-04, P4_SignUp) email button, as designed.
  ///
  /// In en, this message translates to:
  /// **'Continue with Email'**
  String get welcomeContinueWithEmail;

  /// Ghana Card note, before the green words.
  ///
  /// In en, this message translates to:
  /// **'Optionally verify your '**
  String get welcomeGhanaCardBefore;

  /// Ghana Card note, the green bold words.
  ///
  /// In en, this message translates to:
  /// **'Ghana Card'**
  String get welcomeGhanaCardHighlight;

  /// Ghana Card note, after the green words.
  ///
  /// In en, this message translates to:
  /// **' for extra trust and higher wallet limits.'**
  String get welcomeGhanaCardAfter;

  /// Welcome screen (S-04, P4_SignUp) link prompt (not in Figma).
  ///
  /// In en, this message translates to:
  /// **'Already have an account?'**
  String get welcomeHaveAccount;

  /// Welcome screen (S-04, P4_SignUp) link action.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get welcomeSignIn;

  /// Welcome screen (S-04, P4_SignUp) driver link prompt (decision 7).
  ///
  /// In en, this message translates to:
  /// **'Driving for TroSky?'**
  String get welcomeDriverPrompt;

  /// Welcome screen (S-04, P4_SignUp) driver link action; switches to driver mode.
  ///
  /// In en, this message translates to:
  /// **'Sign up as a driver'**
  String get welcomeDriverAction;

  /// Welcome screen (S-04, P4_SignUp) shown in driver mode.
  ///
  /// In en, this message translates to:
  /// **'Signing up as a driver.'**
  String get welcomeDriverModePrompt;

  /// Welcome screen (S-04, P4_SignUp) switches back to passenger mode.
  ///
  /// In en, this message translates to:
  /// **'Sign up as a passenger instead'**
  String get welcomeDriverModeAction;

  /// Your details screen (S-06, not in Figma) heading.
  ///
  /// In en, this message translates to:
  /// **'Your details'**
  String get detailsTitle;

  /// Your details screen (S-06, not in Figma) subtitle.
  ///
  /// In en, this message translates to:
  /// **'A few more details to create your account.'**
  String get detailsSubtitle;

  /// Your details screen (S-06, not in Figma) subtitle in driver mode.
  ///
  /// In en, this message translates to:
  /// **'A few more details to create your driver account.'**
  String get detailsSubtitleDriver;

  /// Label above the name field.
  ///
  /// In en, this message translates to:
  /// **'FULL NAME'**
  String get nameLabel;

  /// Placeholder in the name field.
  ///
  /// In en, this message translates to:
  /// **'e.g. Ama Mensah'**
  String get nameHint;

  /// Label above the email field.
  ///
  /// In en, this message translates to:
  /// **'EMAIL'**
  String get emailLabel;

  /// Placeholder in the email field.
  ///
  /// In en, this message translates to:
  /// **'you@gmail.com'**
  String get emailHint;

  /// Your details screen (S-06, not in Figma) helper under the email field.
  ///
  /// In en, this message translates to:
  /// **'Use your Gmail address'**
  String get emailHelper;

  /// Label above the password field.
  ///
  /// In en, this message translates to:
  /// **'PASSWORD'**
  String get passwordLabel;

  /// Placeholder in the password field.
  ///
  /// In en, this message translates to:
  /// **'At least 8 characters'**
  String get passwordHint;

  /// Button that shows the password.
  ///
  /// In en, this message translates to:
  /// **'Show'**
  String get passwordShow;

  /// Button that hides the password.
  ///
  /// In en, this message translates to:
  /// **'Hide'**
  String get passwordHide;

  /// Password rule.
  ///
  /// In en, this message translates to:
  /// **'At least 8 characters'**
  String get passwordRuleLength;

  /// Password rule.
  ///
  /// In en, this message translates to:
  /// **'An upper-case letter'**
  String get passwordRuleUpper;

  /// Password rule.
  ///
  /// In en, this message translates to:
  /// **'A lower-case letter'**
  String get passwordRuleLower;

  /// Password rule.
  ///
  /// In en, this message translates to:
  /// **'A number'**
  String get passwordRuleDigit;

  /// Your details screen (S-06, not in Figma) button.
  ///
  /// In en, this message translates to:
  /// **'Create account'**
  String get detailsCreateAccount;

  /// Title of the sheet on Your details (S-06) before asking for location; the Home location sheet with sign-up copy.
  ///
  /// In en, this message translates to:
  /// **'Confirm you\'re in Ghana'**
  String get detailsLocationTitle;

  /// Body of the sign-up location sheet.
  ///
  /// In en, this message translates to:
  /// **'TroSky is only available in Ghana for now. To create your account, we check your location once. It isn\'t saved.'**
  String get detailsLocationBody;

  /// S-06, under the form: location was refused (or the server said LOCATION_REQUIRED). Shown with Try again.
  ///
  /// In en, this message translates to:
  /// **'TroSky needs your location once to confirm you\'re in Ghana.'**
  String get detailsLocationNeeded;

  /// S-06: location refused for good. Shown with Try again and Open settings.
  ///
  /// In en, this message translates to:
  /// **'TroSky needs your location once to confirm you\'re in Ghana. Location is blocked for TroSky: allow it in Settings.'**
  String get detailsLocationBlocked;

  /// S-06: the phone's location is switched off. Shown with Try again.
  ///
  /// In en, this message translates to:
  /// **'TroSky needs your location once to confirm you\'re in Ghana. Turn on your phone\'s location, then try again.'**
  String get detailsLocationServiceOff;

  /// S-06: no position came within 10 seconds. Shown with Try again.
  ///
  /// In en, this message translates to:
  /// **'TroSky couldn\'t find your location to confirm you\'re in Ghana. Try again in a moment.'**
  String get detailsLocationNotFound;

  /// S-06: the server said LOCATION_NOT_SERVED (the phone is outside Ghana).
  ///
  /// In en, this message translates to:
  /// **'TroSky is only available in Ghana for now.'**
  String get detailsLocationNotServed;

  /// S-06: link under a location message; asks for the location again and creates the account.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get detailsTryAgain;

  /// S-06: link under the blocked-location message; opens TroSky's page in the phone's settings.
  ///
  /// In en, this message translates to:
  /// **'Open settings'**
  String get detailsOpenSettings;

  /// Code verification screen (S-07, not in Figma) heading.
  ///
  /// In en, this message translates to:
  /// **'Enter the code'**
  String get codeTitle;

  /// Code verification screen (S-07, not in Figma) subtitle; target is masked.
  ///
  /// In en, this message translates to:
  /// **'Code sent by text to {target}'**
  String codeSentByText(String target);

  /// Code verification screen (S-07, not in Figma) subtitle; target is masked.
  ///
  /// In en, this message translates to:
  /// **'Code sent by email to {target}'**
  String codeSentByEmail(String target);

  /// Code screen subtitle when a phone number's code went by email (the server sends codes by email)
  ///
  /// In en, this message translates to:
  /// **'Code sent to the email address on your account'**
  String get codeSentToAccountEmail;

  /// Screen reader label for the code boxes.
  ///
  /// In en, this message translates to:
  /// **'6-digit code'**
  String get codeFieldLabel;

  /// Code verification screen (S-07, not in Figma) button.
  ///
  /// In en, this message translates to:
  /// **'Verify'**
  String get codeVerify;

  /// Code verification screen (S-07, not in Figma) resend link.
  ///
  /// In en, this message translates to:
  /// **'Resend code'**
  String get codeResend;

  /// Code verification screen (S-07, not in Figma) before the resend link.
  ///
  /// In en, this message translates to:
  /// **'Didn\'t get it?'**
  String get codeResendPrompt;

  /// Code verification screen (S-07, not in Figma) while the resend cooldown runs.
  ///
  /// In en, this message translates to:
  /// **'Resend code in {seconds} s'**
  String codeResendIn(int seconds);

  /// Code verification screen (S-07, not in Figma) after resending.
  ///
  /// In en, this message translates to:
  /// **'A new code is on its way.'**
  String get codeResent;

  /// Code verification screen (S-07, not in Figma) after the cooldown, for sign-in codes (decision 10).
  ///
  /// In en, this message translates to:
  /// **'No code? Check this number has a TroSky account.'**
  String get codeNoAccountHint;

  /// Sign in screen (S-05, not in Figma) heading.
  ///
  /// In en, this message translates to:
  /// **'Welcome back'**
  String get signInTitle;

  /// Sign in screen (S-05, not in Figma) subtitle.
  ///
  /// In en, this message translates to:
  /// **'Sign in to continue your journey.'**
  String get signInSubtitle;

  /// Sign in screen (S-05, not in Figma) switches to email.
  ///
  /// In en, this message translates to:
  /// **'Use email instead'**
  String get signInUseEmail;

  /// Sign in screen (S-05, not in Figma) switches to phone.
  ///
  /// In en, this message translates to:
  /// **'Use phone instead'**
  String get signInUsePhone;

  /// Sign in screen (S-05, not in Figma) button.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get signInButton;

  /// Sign in screen (S-05, not in Figma) before the code link.
  ///
  /// In en, this message translates to:
  /// **'Forgot password?'**
  String get signInForgotPrompt;

  /// Sign in screen (S-05, not in Figma) code link (decision 10).
  ///
  /// In en, this message translates to:
  /// **'Sign in with a code'**
  String get signInWithCode;

  /// Sign in screen (S-05, not in Figma) before the create-account link.
  ///
  /// In en, this message translates to:
  /// **'New to TroSky?'**
  String get signInNewPrompt;

  /// Sign in screen (S-05, not in Figma) create-account link.
  ///
  /// In en, this message translates to:
  /// **'Create account'**
  String get signInCreateAccount;

  /// Sign in screen (S-05, not in Figma) heading in code mode.
  ///
  /// In en, this message translates to:
  /// **'Sign in with a code'**
  String get signInCodeTitle;

  /// Sign in screen (S-05, not in Figma) subtitle in code mode.
  ///
  /// In en, this message translates to:
  /// **'We\'ll send you a code.'**
  String get signInCodeSubtitle;

  /// Sign in screen (S-05, not in Figma) button in code mode.
  ///
  /// In en, this message translates to:
  /// **'Send code'**
  String get signInSendCode;

  /// Sign in screen (S-05, not in Figma) leaves code mode.
  ///
  /// In en, this message translates to:
  /// **'Use my password instead'**
  String get signInUsePassword;

  /// Screen reader label for back buttons.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get backLabel;

  /// Error message
  ///
  /// In en, this message translates to:
  /// **'Enter a valid Ghana phone number.'**
  String get errorPhoneInvalid;

  /// Error message
  ///
  /// In en, this message translates to:
  /// **'Enter your full name.'**
  String get errorNameRequired;

  /// Error message
  ///
  /// In en, this message translates to:
  /// **'Enter a valid email address.'**
  String get errorEmailInvalid;

  /// Error message
  ///
  /// In en, this message translates to:
  /// **'Use your Gmail address ({domains}).'**
  String errorEmailDomain(String domains);

  /// Error message
  ///
  /// In en, this message translates to:
  /// **'This email already has a TroSky account.'**
  String get errorEmailTaken;

  /// Error message
  ///
  /// In en, this message translates to:
  /// **'This number already has a TroSky account.'**
  String get errorPhoneTaken;

  /// Error message
  ///
  /// In en, this message translates to:
  /// **'Your password needs all four of these.'**
  String get errorPasswordRules;

  /// Error message
  ///
  /// In en, this message translates to:
  /// **'Enter your password.'**
  String get errorPasswordRequired;

  /// Error message
  ///
  /// In en, this message translates to:
  /// **'That phone number, email or password isn\'t right.'**
  String get errorInvalidCredentials;

  /// Error message
  ///
  /// In en, this message translates to:
  /// **'Too many wrong passwords. Try again after {time}.'**
  String errorAccountLocked(String time);

  /// Error message
  ///
  /// In en, this message translates to:
  /// **'This account is suspended. Contact TroSky support.'**
  String get errorAccountSuspended;

  /// Error message
  ///
  /// In en, this message translates to:
  /// **'Too many tries. Wait {seconds} s and try again.'**
  String errorRateLimited(int seconds);

  /// Error message
  ///
  /// In en, this message translates to:
  /// **'Too many tries. Wait a moment and try again.'**
  String get errorRateLimitedNoTime;

  /// Error message when the wait is a minute or more (rounded up to whole minutes)
  ///
  /// In en, this message translates to:
  /// **'{minutes, plural, =1{Too many tries. Wait a minute and try again.} other{Too many tries. Wait {minutes} minutes and try again.}}'**
  String errorRateLimitedMinutes(int minutes);

  /// Error message when the wait is an hour or more (rounded up to whole hours)
  ///
  /// In en, this message translates to:
  /// **'{hours, plural, =1{Too many tries. Wait an hour and try again.} other{Too many tries. Wait {hours} hours and try again.}}'**
  String errorRateLimitedHours(int hours);

  /// Error message
  ///
  /// In en, this message translates to:
  /// **'No connection. Check your internet and try again.'**
  String get errorNetwork;

  /// Error message
  ///
  /// In en, this message translates to:
  /// **'The network is slow right now. Try again.'**
  String get errorTimeout;

  /// Error message
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Try again.'**
  String get errorGeneric;

  /// Error message
  ///
  /// In en, this message translates to:
  /// **'That code isn\'t right. Check it and try again.'**
  String get errorCodeInvalid;

  /// Error message (wording from the Step 7 brief).
  ///
  /// In en, this message translates to:
  /// **'Code expired — resend'**
  String get errorCodeExpired;

  /// Error message
  ///
  /// In en, this message translates to:
  /// **'Too many wrong codes. Resend a new code.'**
  String get errorCodeAttempts;

  /// Error message
  ///
  /// In en, this message translates to:
  /// **'This code is no longer valid. Resend a new one.'**
  String get errorCodeMissing;

  /// Error message after OTP sign-in 404.
  ///
  /// In en, this message translates to:
  /// **'No account for this number'**
  String get errorNoAccount;

  /// Post-sign-in sheet (S-10).
  ///
  /// In en, this message translates to:
  /// **'This account isn\'t a driver account yet'**
  String get roleNotDriverTitle;

  /// Post-sign-in sheet (S-10).
  ///
  /// In en, this message translates to:
  /// **'Become a driver to start driving with TroSky, or carry on as a passenger.'**
  String get roleNotDriverBody;

  /// Post-sign-in sheet (S-10) primary button.
  ///
  /// In en, this message translates to:
  /// **'Become a driver'**
  String get roleBecomeDriver;

  /// Post-sign-in sheet (S-10) second button.
  ///
  /// In en, this message translates to:
  /// **'Continue as passenger'**
  String get roleContinuePassenger;

  /// Post-sign-in sheet for a driver-only account in passenger mode.
  ///
  /// In en, this message translates to:
  /// **'This is a driver account'**
  String get roleDriverAccountTitle;

  /// Post-sign-in sheet
  ///
  /// In en, this message translates to:
  /// **'Switch to driver mode to continue.'**
  String get roleDriverAccountBody;

  /// Post-sign-in sheet button.
  ///
  /// In en, this message translates to:
  /// **'Switch to driver mode'**
  String get roleSwitchToDriver;

  /// Post-sign-in sheet second button: signs out.
  ///
  /// In en, this message translates to:
  /// **'Use another account'**
  String get roleUseAnotherAccount;

  /// Banner on Home after an offline start (decision 9).
  ///
  /// In en, this message translates to:
  /// **'You\'re offline. Showing your last saved details.'**
  String get offlineBanner;

  /// Instead of offlineBanner when the phone has internet but the server didn't answer within 2 minutes (decision 29).
  ///
  /// In en, this message translates to:
  /// **'The server isn\'t answering. Showing your last saved details.'**
  String get serverUnreachableBanner;

  /// Bar across the top of every screen while the app waits for the server to answer: the test server sleeps when unused (decision 29).
  ///
  /// In en, this message translates to:
  /// **'Waking up the server… usually under a minute'**
  String get serverWaking;

  /// Banner button that checks the session again.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get offlineRetry;

  /// Sign out button on the Profile tab and the driver placeholder screens.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get signOut;

  /// Passenger tab bar: Home tab.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get tabHome;

  /// Passenger tab bar: Trips tab.
  ///
  /// In en, this message translates to:
  /// **'Trips'**
  String get tabTrips;

  /// Passenger tab bar: Wallet tab.
  ///
  /// In en, this message translates to:
  /// **'Wallet'**
  String get tabWallet;

  /// Passenger tab bar: Profile tab.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get tabProfile;

  /// Home header greeting before noon.
  ///
  /// In en, this message translates to:
  /// **'Good morning'**
  String get homeGreetingMorning;

  /// Home header greeting from noon to 5 pm.
  ///
  /// In en, this message translates to:
  /// **'Good afternoon'**
  String get homeGreetingAfternoon;

  /// Home header greeting from 5 pm to 5 am.
  ///
  /// In en, this message translates to:
  /// **'Good evening'**
  String get homeGreetingEvening;

  /// Home header: the passenger's full name and a waving hand, as designed.
  ///
  /// In en, this message translates to:
  /// **'{name} 👋'**
  String homeName(String name);

  /// Home header when the account has no name yet.
  ///
  /// In en, this message translates to:
  /// **'Welcome 👋'**
  String get homeNameFallback;

  /// Home location chip when location is off or no stop is near.
  ///
  /// In en, this message translates to:
  /// **'Accra'**
  String get homeLocationFallback;

  /// Screen reader label for the Home location chip.
  ///
  /// In en, this message translates to:
  /// **'Your area: {place}'**
  String homeLocationLabel(String place);

  /// Screen reader label for the Home location chip while it loads.
  ///
  /// In en, this message translates to:
  /// **'Finding your area'**
  String get homeLocationLoading;

  /// Screen reader label for the bell on Home.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get homeNotifications;

  /// Home search bar prompt.
  ///
  /// In en, this message translates to:
  /// **'Where are you going?'**
  String get homeSearchHint;

  /// Home search bar: travel time, now.
  ///
  /// In en, this message translates to:
  /// **'Now'**
  String get homeSearchNow;

  /// Screen reader label for the my-location map button.
  ///
  /// In en, this message translates to:
  /// **'My location'**
  String get homeMyLocation;

  /// Screen reader label for the compass shown on a turned map.
  ///
  /// In en, this message translates to:
  /// **'Turn the map to face north'**
  String get mapFaceNorth;

  /// Text on the red SOS map button.
  ///
  /// In en, this message translates to:
  /// **'SOS'**
  String get homeSos;

  /// Screen reader label for the SOS map button.
  ///
  /// In en, this message translates to:
  /// **'SOS, emergency help'**
  String get homeSosLabel;

  /// Screen reader label for the passenger's dot on the map.
  ///
  /// In en, this message translates to:
  /// **'You are here'**
  String get homeYouAreHere;

  /// Screen reader label for a vehicle on the Home map.
  ///
  /// In en, this message translates to:
  /// **'{route}, {seats, plural, =1{1 seat free} other{{seats} seats free}}'**
  String homeVehicle(String route, int seats);

  /// Small note on the map when vehicles failed to load; next to Retry.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load vehicles'**
  String get homeVehiclesError;

  /// Screen reader label for the map while it loads.
  ///
  /// In en, this message translates to:
  /// **'Loading map'**
  String get homeMapLoading;

  /// Home sheet heading.
  ///
  /// In en, this message translates to:
  /// **'Favourite Routes'**
  String get homeFavouriteRoutes;

  /// Home sheet link to all favourite routes.
  ///
  /// In en, this message translates to:
  /// **'See all'**
  String get homeSeeAll;

  /// A favourite route chip on Home.
  ///
  /// In en, this message translates to:
  /// **'{origin} → {destination}'**
  String homeRoute(String origin, String destination);

  /// Home sheet line when the passenger has no favourite routes (decision 15).
  ///
  /// In en, this message translates to:
  /// **'No favourite routes yet.'**
  String get homeFavouritesEmpty;

  /// Home sheet line when favourites failed to load; next to Retry.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load your favourite routes.'**
  String get homeFavouritesError;

  /// Screen reader label for the favourites skeleton.
  ///
  /// In en, this message translates to:
  /// **'Loading favourite routes'**
  String get homeFavouritesLoading;

  /// Small label on the Home subscribe banner.
  ///
  /// In en, this message translates to:
  /// **'TROSKY COMMUTE'**
  String get homePromoEyebrow;

  /// Home subscribe banner title (decision 16).
  ///
  /// In en, this message translates to:
  /// **'Subscribe your commute'**
  String get homePromoTitle;

  /// Home subscribe banner line.
  ///
  /// In en, this message translates to:
  /// **'A guaranteed seat on your daily route'**
  String get homePromoBody;

  /// Home subscribe banner button.
  ///
  /// In en, this message translates to:
  /// **'See plans'**
  String get homePromoAction;

  /// Title of the sheet asking for location, shown once on Home.
  ///
  /// In en, this message translates to:
  /// **'See rides near you'**
  String get homeLocationPromptTitle;

  /// Body of the location sheet on Home.
  ///
  /// In en, this message translates to:
  /// **'TroSky uses your location to show the nearest stop and the vehicles around you. You can still search for trips without it.'**
  String get homeLocationPromptBody;

  /// Location sheet button; then the phone asks for permission.
  ///
  /// In en, this message translates to:
  /// **'Allow location'**
  String get homeLocationAllow;

  /// Location sheet button; Home centres on Accra.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get homeLocationNotNow;

  /// Message when the passenger taps my-location after refusing location for good.
  ///
  /// In en, this message translates to:
  /// **'Location is off for TroSky. Turn it on in Settings.'**
  String get homeLocationBlocked;

  /// Message when the phone's location service is off.
  ///
  /// In en, this message translates to:
  /// **'Your phone\'s location is off.'**
  String get homeLocationServiceOff;

  /// Message when the phone gives no position in time.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t find your location.'**
  String get homeLocationNotFound;

  /// Action that opens the phone settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get homeOpenSettings;

  /// Title of the Notifications placeholder.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get placeholderNotifications;

  /// Title of the Favourite Routes placeholder (P-14).
  ///
  /// In en, this message translates to:
  /// **'Favourite Routes'**
  String get placeholderFavouriteRoutes;

  /// Title of the SOS placeholder (P-15).
  ///
  /// In en, this message translates to:
  /// **'SOS'**
  String get placeholderSos;

  /// Line on every placeholder screen.
  ///
  /// In en, this message translates to:
  /// **'This screen is coming soon.'**
  String get placeholderSoon;

  /// A price in Ghana cedis.
  ///
  /// In en, this message translates to:
  /// **'₵{amount}'**
  String priceCedis(String amount);

  /// A walking distance under 1 km.
  ///
  /// In en, this message translates to:
  /// **'{metres} m'**
  String distanceMetres(int metres);

  /// A distance of 1 km or more, one decimal.
  ///
  /// In en, this message translates to:
  /// **'{kilometres} km'**
  String distanceKilometres(String kilometres);

  /// Vehicle type on a trip card.
  ///
  /// In en, this message translates to:
  /// **'Bus'**
  String get vehicleBus;

  /// Vehicle type on a trip card (P6).
  ///
  /// In en, this message translates to:
  /// **'Minibus'**
  String get vehicleMinibus;

  /// Vehicle type on a trip card.
  ///
  /// In en, this message translates to:
  /// **'Shuttle'**
  String get vehicleShuttle;

  /// Vehicle type on a trip card (P6 "Saloon Car").
  ///
  /// In en, this message translates to:
  /// **'Saloon Car'**
  String get vehicleSedan;

  /// Vehicle type on a trip card when the type is unknown.
  ///
  /// In en, this message translates to:
  /// **'Vehicle'**
  String get vehicleOther;

  /// Small label above the title of the Search screen (P-02).
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get searchLabel;

  /// Title of the Search screen (P-02).
  ///
  /// In en, this message translates to:
  /// **'Where are you going?'**
  String get searchTitle;

  /// Screen reader label of the From field.
  ///
  /// In en, this message translates to:
  /// **'From'**
  String get searchFromLabel;

  /// Screen reader label of the To field.
  ///
  /// In en, this message translates to:
  /// **'To'**
  String get searchToLabel;

  /// From value meaning the phone position (decision 19).
  ///
  /// In en, this message translates to:
  /// **'Current location'**
  String get searchCurrentLocation;

  /// Line under "Current location" in the stop list.
  ///
  /// In en, this message translates to:
  /// **'Board at the nearest stop'**
  String get searchCurrentLocationHint;

  /// From field hint when no pickup is chosen.
  ///
  /// In en, this message translates to:
  /// **'Choose a pickup stop'**
  String get searchFromHint;

  /// To field hint.
  ///
  /// In en, this message translates to:
  /// **'Where to?'**
  String get searchToHint;

  /// Line in the stop list when location can't be used.
  ///
  /// In en, this message translates to:
  /// **'Location is off. Choose a pickup stop.'**
  String get searchLocationOff;

  /// When pill: travel now.
  ///
  /// In en, this message translates to:
  /// **'Now'**
  String get searchWhenNow;

  /// When pill: pick a date and time.
  ///
  /// In en, this message translates to:
  /// **'Schedule'**
  String get searchWhenSchedule;

  /// Heading over stop name search results.
  ///
  /// In en, this message translates to:
  /// **'Stops'**
  String get searchStopsHeading;

  /// Stop search with no results.
  ///
  /// In en, this message translates to:
  /// **'No stops match \"{query}\".'**
  String searchNoStops(String query);

  /// Stop search: no stop has this name, but the app knows the place. The closest stops follow. Also under the stop field of the Add-place sheet.
  ///
  /// In en, this message translates to:
  /// **'TroSky doesn\'t stop at {place} yet. Nearest stops:'**
  String searchPlaceNearestStops(String place);

  /// Stop search: the app knows the place, but no stop is within 20 km of it.
  ///
  /// In en, this message translates to:
  /// **'TroSky doesn\'t stop at or near {place} yet.'**
  String searchPlaceNoStopsNear(String place);

  /// How far a stop is from the place that was searched for, in a straight line.
  ///
  /// In en, this message translates to:
  /// **'{distance} from {place}'**
  String searchStopDistanceFrom(String distance, String place);

  /// Stop search failed; next to Retry.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t search stops.'**
  String get searchStopsError;

  /// Hint while the stop query is 1 character.
  ///
  /// In en, this message translates to:
  /// **'Type 2 letters or more to search stops.'**
  String get searchTypeMore;

  /// Heading over stops near the passenger.
  ///
  /// In en, this message translates to:
  /// **'Nearby stops'**
  String get searchNearbyHeading;

  /// Heading over the last searches.
  ///
  /// In en, this message translates to:
  /// **'Recent searches'**
  String get searchRecentHeading;

  /// Heading over favourite route chips on Search.
  ///
  /// In en, this message translates to:
  /// **'Favourite routes'**
  String get searchFavouritesHeading;

  /// Origin name of a recent search made from the current location.
  ///
  /// In en, this message translates to:
  /// **'Current location'**
  String get searchCurrentLocationShort;

  /// Search screen main button.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get searchButton;

  /// How far a nearby stop is.
  ///
  /// In en, this message translates to:
  /// **'{distance} away'**
  String searchStopDistance(String distance);

  /// Small label above the journey on Search Results (P6).
  ///
  /// In en, this message translates to:
  /// **'Route'**
  String get resultsRouteLabel;

  /// The searched journey on Search Results.
  ///
  /// In en, this message translates to:
  /// **'{origin} → {destination}'**
  String resultsJourney(String origin, String destination);

  /// Banner on Search Results when the API reports approaching vehicles (decision 21).
  ///
  /// In en, this message translates to:
  /// **'Showing vehicles still approaching your stop'**
  String get resultsApproaching;

  /// Banner action: also show vehicles that passed the stop.
  ///
  /// In en, this message translates to:
  /// **'Show all'**
  String get resultsShowAll;

  /// Banner action: hide vehicles that passed the stop.
  ///
  /// In en, this message translates to:
  /// **'Hide passed'**
  String get resultsHidePassed;

  /// Filter pill: departures from now (decision 22).
  ///
  /// In en, this message translates to:
  /// **'Now'**
  String get filterNow;

  /// Filter pill: pick a date and time (decision 22).
  ///
  /// In en, this message translates to:
  /// **'Schedule'**
  String get filterSchedule;

  /// Filter pill: sort by price (decision 22).
  ///
  /// In en, this message translates to:
  /// **'Cheapest'**
  String get filterCheapest;

  /// Filter pill: sort by arrival time (decision 22).
  ///
  /// In en, this message translates to:
  /// **'Fastest'**
  String get filterFastest;

  /// Filter pill: minibuses only (decision 22).
  ///
  /// In en, this message translates to:
  /// **'Minibus'**
  String get filterMinibus;

  /// Tag on the first bookable card after sorting (decision 22).
  ///
  /// In en, this message translates to:
  /// **'BEST MATCH'**
  String get resultsBestMatch;

  /// Times line on a trip card.
  ///
  /// In en, this message translates to:
  /// **'Departs {departs} · ETA {eta}'**
  String resultsTimes(String departs, String eta);

  /// Times line on a trip card without an arrival time.
  ///
  /// In en, this message translates to:
  /// **'Departs {departs}'**
  String resultsDeparts(String departs);

  /// Free seats chip on a trip card.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 seat} other{{count} seats}}'**
  String resultsSeats(int count);

  /// Chip on a trip card with no free seats.
  ///
  /// In en, this message translates to:
  /// **'Full'**
  String get resultsFull;

  /// Chip on a trip card whose vehicle passed the stop.
  ///
  /// In en, this message translates to:
  /// **'Passed'**
  String get resultsPassed;

  /// Badge on a trip card when the API reports the vehicle's ETA to the stop (decision 21).
  ///
  /// In en, this message translates to:
  /// **'~{minutes} min away · approaching your stop'**
  String resultsApproachingBadge(int minutes);

  /// Badge on a trip card in live mode (decision 21).
  ///
  /// In en, this message translates to:
  /// **'Board at {stop} · {distance} away'**
  String resultsBoardAt(String stop, String distance);

  /// Badge on a trip card for a vehicle that hasn't set off: when it should reach the passenger's stop (departure plus the scheduled minutes to the stop) and how far the stop is from them.
  ///
  /// In en, this message translates to:
  /// **'Reaches {stop} ~{time} · {distance} from you'**
  String resultsReachesStop(String stop, String time, String distance);

  /// As resultsReachesStop, without a walking distance.
  ///
  /// In en, this message translates to:
  /// **'Reaches {stop} ~{time}'**
  String resultsReachesStopNoDistance(String stop, String time);

  /// Filter pill: the vehicle that reaches the passenger's stop first at the top.
  ///
  /// In en, this message translates to:
  /// **'Soonest'**
  String get filterSoonest;

  /// Badge on a trip card without a walking distance.
  ///
  /// In en, this message translates to:
  /// **'Board at {stop}'**
  String resultsBoardAtStop(String stop);

  /// Saving pill on a trip card when the API gives a solo fare (decision 20).
  ///
  /// In en, this message translates to:
  /// **'Save {percent}%'**
  String resultsSave(int percent);

  /// Strip on a card whose vehicle passed the stop.
  ///
  /// In en, this message translates to:
  /// **'Already passed your stop — unavailable'**
  String get resultsPassedNote;

  /// Dashed button at the end of Search Results.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Show 1 vehicle that already passed your stop} other{Show {count} vehicles that already passed your stop}}'**
  String resultsShowPassed(int count);

  /// Search Results with nothing found.
  ///
  /// In en, this message translates to:
  /// **'No vehicles on this route right now'**
  String get resultsEmpty;

  /// Button under the empty results: pick a date and time.
  ///
  /// In en, this message translates to:
  /// **'Try another time'**
  String get resultsTryAnotherTime;

  /// Search Results late in the day: today's trips are all past, tomorrow's load underneath.
  ///
  /// In en, this message translates to:
  /// **'No more trips today'**
  String get resultsNoMoreToday;

  /// Subline under the 'No more trips today' headline.
  ///
  /// In en, this message translates to:
  /// **'Showing tomorrow\'s first trips instead'**
  String get resultsNoMoreTodaySubline;

  /// Chip above tomorrow's first trips when today has none left. 'date' is a short weekday + day + month in the device locale.
  ///
  /// In en, this message translates to:
  /// **'Tomorrow · {date}'**
  String resultsTomorrowChip(String date);

  /// Screen-reader label for the Tomorrow date chip.
  ///
  /// In en, this message translates to:
  /// **'Tomorrow\'s trips, {date}'**
  String resultsTomorrowSemantics(String date);

  /// Minibus filter left nothing.
  ///
  /// In en, this message translates to:
  /// **'No minibuses among these trips.'**
  String get resultsNoMinibus;

  /// Button that turns the Minibus filter off.
  ///
  /// In en, this message translates to:
  /// **'Show all vehicles'**
  String get resultsShowAllVehicles;

  /// Loading the next page failed; next to Retry.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load more trips.'**
  String get resultsLoadMoreError;

  /// NO_PICKUP_NEARBY on Search Results.
  ///
  /// In en, this message translates to:
  /// **'No pickup stop is within walking distance of you.'**
  String get resultsNoPickup;

  /// No position for a Current location search.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t find your location.'**
  String get resultsNoLocation;

  /// Button back to Search with From to fill in.
  ///
  /// In en, this message translates to:
  /// **'Choose a pickup stop'**
  String get resultsChoosePickup;

  /// Screen reader label of the star in the results header.
  ///
  /// In en, this message translates to:
  /// **'Save this route'**
  String get resultsSaveRoute;

  /// Screen reader label of the filled star.
  ///
  /// In en, this message translates to:
  /// **'Saved to your favourite routes'**
  String get resultsRouteSavedLabel;

  /// Snackbar after saving the route.
  ///
  /// In en, this message translates to:
  /// **'Saved to your favourite routes.'**
  String get resultsRouteSaved;

  /// FAVOURITE_ROUTE_EXISTS, or the star is already filled.
  ///
  /// In en, this message translates to:
  /// **'This route is already in your favourites.'**
  String get resultsRouteExists;

  /// FAVOURITE_ROUTES_LIMIT.
  ///
  /// In en, this message translates to:
  /// **'You can save up to 20 routes. Remove one first.'**
  String get resultsRouteLimit;

  /// Screen reader label of a trip card, before the badge and fare.
  ///
  /// In en, this message translates to:
  /// **'{vehicle} {plate}. {times}. {seats}.'**
  String resultsTripLabel(
    String vehicle,
    String plate,
    String times,
    String seats,
  );

  /// Screen reader: the crossed-out solo price.
  ///
  /// In en, this message translates to:
  /// **'was {price}'**
  String resultsWas(String price);

  /// Screen reader label of the skeleton cards.
  ///
  /// In en, this message translates to:
  /// **'Loading trips'**
  String get resultsLoading;

  /// Seat Selection header title (P7).
  ///
  /// In en, this message translates to:
  /// **'Choose Your Seat'**
  String get seatsTitle;

  /// Seat Selection header line (P7).
  ///
  /// In en, this message translates to:
  /// **'{origin} → {destination} · {plate} · Departs {departs}'**
  String seatsSubtitle(
    String origin,
    String destination,
    String plate,
    String departs,
  );

  /// After the booked count on the counter card (P7), e.g. "5/14 booked".
  ///
  /// In en, this message translates to:
  /// **'/{total} booked'**
  String seatsBookedSuffix(int total);

  /// Screen reader label of the booked counter.
  ///
  /// In en, this message translates to:
  /// **'{booked} of {total} seats booked'**
  String seatsBookedLabel(int booked, int total);

  /// Seat map legend.
  ///
  /// In en, this message translates to:
  /// **'Available'**
  String get seatsLegendAvailable;

  /// Seat map legend.
  ///
  /// In en, this message translates to:
  /// **'Taken'**
  String get seatsLegendTaken;

  /// Seat map legend.
  ///
  /// In en, this message translates to:
  /// **'Selected'**
  String get seatsLegendSelected;

  /// Screen reader label of a free seat.
  ///
  /// In en, this message translates to:
  /// **'Seat {number}'**
  String seatLabel(String number);

  /// Screen reader label of a taken seat.
  ///
  /// In en, this message translates to:
  /// **'Seat {number}, taken'**
  String seatLabelTaken(String number);

  /// Screen reader label of a selected seat.
  ///
  /// In en, this message translates to:
  /// **'Seat {number}, selected'**
  String seatLabelSelected(String number);

  /// Group strip on the fare panel (P7).
  ///
  /// In en, this message translates to:
  /// **'1 seat selected'**
  String get seatsOneSelected;

  /// Group strip on the fare panel (P7).
  ///
  /// In en, this message translates to:
  /// **'{count} seats selected (group booking)'**
  String seatsManySelected(int count);

  /// Group strip: the chosen seat numbers.
  ///
  /// In en, this message translates to:
  /// **'Seats: {seats}'**
  String seatsList(String seats);

  /// Group strip: unselect every seat.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get seatsClear;

  /// Fare panel label for one seat (P7).
  ///
  /// In en, this message translates to:
  /// **'You pay now'**
  String get seatsYouPayNow;

  /// Fare panel label for several seats (P7).
  ///
  /// In en, this message translates to:
  /// **'{price} × {count} seats'**
  String seatsPriceTimes(String price, int count);

  /// Fare panel pill (P7, mock mode until G20).
  ///
  /// In en, this message translates to:
  /// **'↓ Drops to {price}'**
  String seatsDropsTo(String price);

  /// Under the "Drops to" pill (P7).
  ///
  /// In en, this message translates to:
  /// **'as more riders join'**
  String get seatsAsMoreJoin;

  /// Screen reader: the crossed-out solo price.
  ///
  /// In en, this message translates to:
  /// **'was {price}'**
  String seatsWas(String price);

  /// Seat Selection button with no seat chosen (P7).
  ///
  /// In en, this message translates to:
  /// **'Select Seats to Continue'**
  String get seatsSelectToContinue;

  /// Seat Selection button for one seat (P7).
  ///
  /// In en, this message translates to:
  /// **'Reserve Seat {number}'**
  String seatsReserveOne(String number);

  /// Seat Selection button for several seats (P7).
  ///
  /// In en, this message translates to:
  /// **'Reserve {count} Seats · {total}'**
  String seatsReserveMany(int count, String total);

  /// Trying to pick more seats than a booking allows.
  ///
  /// In en, this message translates to:
  /// **'You can book up to {max} seats at once.'**
  String seatsMax(int max);

  /// A selected seat was booked by someone else (refresh or SEAT_NOT_AVAILABLE).
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Seat {seats} was just taken. Choose another seat.} other{Seats {seats} were just taken. Choose other seats.}}'**
  String seatsJustTaken(int count, String seats);

  /// TRIP_NOT_BOOKABLE.
  ///
  /// In en, this message translates to:
  /// **'This trip can no longer be booked. Choose another one.'**
  String get seatsTripClosed;

  /// Reserving failed with PICKUP_ALREADY_PASSED: the vehicle is on the road and past the boarding stop.
  ///
  /// In en, this message translates to:
  /// **'This vehicle has already passed your pickup. Choose another one.'**
  String get seatsPickupPassed;

  /// Reserving failed with STOP_NOT_ON_ROUTE: the route changed since the search.
  ///
  /// In en, this message translates to:
  /// **'This trip no longer stops where you chose. Choose another one.'**
  String get seatsStopsChanged;

  /// Action after TRIP_NOT_BOOKABLE.
  ///
  /// In en, this message translates to:
  /// **'Back to results'**
  String get seatsBackToResults;

  /// Screen reader label while the seat map loads.
  ///
  /// In en, this message translates to:
  /// **'Loading seats'**
  String get seatsLoading;

  /// The seat map failed to load; next to Retry.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load the seats.'**
  String get seatsLoadError;

  /// GET /trips/{id}/seats: no vehicle or layout.
  ///
  /// In en, this message translates to:
  /// **'This trip has no vehicle yet, so its seats can\'t be chosen.'**
  String get seatsNoVehicle;

  /// Passenger 1 name when the account has no name (decision 23).
  ///
  /// In en, this message translates to:
  /// **'TroSky passenger'**
  String get bookingPassengerFallback;

  /// Name of each extra passenger (decision 23).
  ///
  /// In en, this message translates to:
  /// **'{firstName}\'s guest {number}'**
  String bookingGuestName(String firstName, int number);

  /// Extra passenger name when the account has no name.
  ///
  /// In en, this message translates to:
  /// **'Guest {number}'**
  String bookingGuestFallback(int number);

  /// Title of Payment (P-07).
  ///
  /// In en, this message translates to:
  /// **'Payment'**
  String get paymentTitle;

  /// Subtitle under the Payment title (P-07).
  ///
  /// In en, this message translates to:
  /// **'Review and confirm your booking'**
  String get paymentSubtitle;

  /// Departure day on the Payment trip card.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get paymentToday;

  /// Departure day on the Payment trip card.
  ///
  /// In en, this message translates to:
  /// **'Tomorrow'**
  String get paymentTomorrow;

  /// Label of the vehicle registration on the Payment trip card.
  ///
  /// In en, this message translates to:
  /// **'Vehicle'**
  String get paymentVehicle;

  /// Joins the last seat number to the others: "B3 & B4", "B3, B4 & B5".
  ///
  /// In en, this message translates to:
  /// **'{seats} & {last}'**
  String paymentSeatsAnd(String seats, String last);

  /// P-07, while the trip's driver hasn't answered the booking.
  ///
  /// In en, this message translates to:
  /// **'Waiting for the driver to accept'**
  String get paymentWaitingTitle;

  /// P-07, under the waiting title.
  ///
  /// In en, this message translates to:
  /// **'Your seats are held. You\'ll pay only after the driver accepts.'**
  String get paymentWaitingBody;

  /// Under the countdown: how long a driver has to answer.
  ///
  /// In en, this message translates to:
  /// **'{minutes}-minute response window'**
  String paymentAnswerWindow(int minutes);

  /// What a screen reader says for the waiting countdown.
  ///
  /// In en, this message translates to:
  /// **'{time} left for the driver to answer'**
  String paymentAnswerTimeLeft(String time);

  /// Cancels the booking while the driver hasn't answered.
  ///
  /// In en, this message translates to:
  /// **'Cancel request'**
  String get paymentCancelRequest;

  /// Banner after the booking moved because its driver didn't answer in time.
  ///
  /// In en, this message translates to:
  /// **'The driver didn\'t respond, so we moved you to another vehicle.'**
  String get paymentMovedUnanswered;

  /// Banner after the booking moved because its driver declined it.
  ///
  /// In en, this message translates to:
  /// **'The driver couldn\'t take your booking, so we moved you to another vehicle.'**
  String get paymentMovedDeclined;

  /// Tag on the trip card after a move (shown in capitals).
  ///
  /// In en, this message translates to:
  /// **'New vehicle assigned'**
  String get paymentNewVehicle;

  /// P-07, after a move, while the new driver hasn't answered.
  ///
  /// In en, this message translates to:
  /// **'Waiting for the new driver to accept'**
  String get paymentNewDriverTitle;

  /// P-07, under the new-driver title.
  ///
  /// In en, this message translates to:
  /// **'Your seats are held while the new driver reviews your booking.'**
  String get paymentNewDriverBody;

  /// Banner once the driver accepted the booking.
  ///
  /// In en, this message translates to:
  /// **'Driver accepted your booking'**
  String get paymentAccepted;

  /// Before the time left to pay, once the driver accepted.
  ///
  /// In en, this message translates to:
  /// **'Pay within'**
  String get paymentPayWithin;

  /// P-07 when the booking ended without a driver accepting it.
  ///
  /// In en, this message translates to:
  /// **'No driver accepted your booking'**
  String get paymentNotAcceptedTitle;

  /// Under the not-accepted title.
  ///
  /// In en, this message translates to:
  /// **'You haven\'t been charged. Your seats have been released.'**
  String get paymentNotAcceptedBody;

  /// Opens Search with the same stops, after no driver accepted.
  ///
  /// In en, this message translates to:
  /// **'Search again'**
  String get paymentSearchAgain;

  /// Goes to Home, after no driver accepted.
  ///
  /// In en, this message translates to:
  /// **'Back to Home'**
  String get paymentBackHome;

  /// On Payment when it can't reach the server while waiting for the driver.
  ///
  /// In en, this message translates to:
  /// **'No connection. We\'ll keep checking.'**
  String get paymentOffline;

  /// Row label on Payment.
  ///
  /// In en, this message translates to:
  /// **'Seats'**
  String get paymentSeats;

  /// Row label on Payment.
  ///
  /// In en, this message translates to:
  /// **'Total'**
  String get paymentTotal;

  /// Cancels the booking and frees the seats (P-07: moved, and accepted).
  ///
  /// In en, this message translates to:
  /// **'Cancel booking'**
  String get paymentCancel;

  /// After cancelling.
  ///
  /// In en, this message translates to:
  /// **'Booking cancelled. Your seats are free again.'**
  String get paymentCancelled;

  /// Leave-payment sheet: releases the held seats and goes back to choose again.
  ///
  /// In en, this message translates to:
  /// **'Release seats'**
  String get paymentReleaseConfirm;

  /// After the held seats were released by going back.
  ///
  /// In en, this message translates to:
  /// **'Seats released. Choose again.'**
  String get paymentReleased;

  /// When the time to pay runs out.
  ///
  /// In en, this message translates to:
  /// **'Your seat hold has expired. Choose your seats again.'**
  String get paymentExpired;

  /// When a reopened booking's time to pay runs out.
  ///
  /// In en, this message translates to:
  /// **'Your seat hold has expired.'**
  String get paymentExpiredHome;

  /// Trip History header (P-15, Figma P13).
  ///
  /// In en, this message translates to:
  /// **'Trip History'**
  String get tripsTitle;

  /// Trip History summary card title, as designed (P13).
  ///
  /// In en, this message translates to:
  /// **'Total Spent This Month'**
  String get tripsSpentThisMonth;

  /// Trip History summary card: paid trips this month.
  ///
  /// In en, this message translates to:
  /// **'Trips'**
  String get tripsStatTrips;

  /// Trip History summary card: average fare this month.
  ///
  /// In en, this message translates to:
  /// **'Avg Fare'**
  String get tripsStatAvgFare;

  /// Trip History summary card: what sharing saved this month.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get tripsStatSaved;

  /// Trip History tab: bookings still to ride (instead of the design's All / This Month / Last Month).
  ///
  /// In en, this message translates to:
  /// **'Upcoming'**
  String get tripsTabUpcoming;

  /// Trip History tab: bookings that ended.
  ///
  /// In en, this message translates to:
  /// **'Past'**
  String get tripsTabPast;

  /// Day of a past booking on a Trip History row.
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get tripsYesterday;

  /// When a Trip History row's trip departs: "Today, 08:30", "Mon, 07:45".
  ///
  /// In en, this message translates to:
  /// **'{day}, {time}'**
  String tripsWhen(String day, String time);

  /// Screen reader label for Trip History while it loads.
  ///
  /// In en, this message translates to:
  /// **'Loading your trips'**
  String get tripsLoading;

  /// Trip History, Upcoming tab, with no bookings.
  ///
  /// In en, this message translates to:
  /// **'No upcoming trips. Book a seat and it shows up here.'**
  String get tripsEmptyUpcoming;

  /// Trip History, Past tab, with no bookings.
  ///
  /// In en, this message translates to:
  /// **'No past trips yet.'**
  String get tripsEmptyPast;

  /// Button under an empty Trip History tab: opens Search.
  ///
  /// In en, this message translates to:
  /// **'Find a ride'**
  String get tripsFindRide;

  /// Under the Trip History list when the next page fails.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load more trips.'**
  String get tripsLoadMoreError;

  /// Screen reader hint on a Trip History row.
  ///
  /// In en, this message translates to:
  /// **'Opens the booking details'**
  String get tripsOpenLabel;

  /// Booking status: awaiting_acceptance.
  ///
  /// In en, this message translates to:
  /// **'Waiting for driver'**
  String get bookingStatusWaiting;

  /// Booking status: pending or payment_pending.
  ///
  /// In en, this message translates to:
  /// **'Pending payment'**
  String get bookingStatusPendingPayment;

  /// Booking status: confirmed, the trip not started.
  ///
  /// In en, this message translates to:
  /// **'Paid · Upcoming'**
  String get bookingStatusPaidUpcoming;

  /// Booking status: confirmed, the trip boarding or under way (not in the design).
  ///
  /// In en, this message translates to:
  /// **'Paid · On the way'**
  String get bookingStatusPaidUnderWay;

  /// Booking status: completed.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get bookingStatusCompleted;

  /// Booking status: cancelled, refund_pending or refunded.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get bookingStatusCancelled;

  /// Booking status: expired.
  ///
  /// In en, this message translates to:
  /// **'Expired'**
  String get bookingStatusExpired;

  /// Booking details header (P-16).
  ///
  /// In en, this message translates to:
  /// **'Booking details'**
  String get bookingDetailsTitle;

  /// Screen reader label for the copy button by the booking reference.
  ///
  /// In en, this message translates to:
  /// **'Copy booking reference'**
  String get bookingCopyReference;

  /// After the booking reference was copied.
  ///
  /// In en, this message translates to:
  /// **'Booking reference copied'**
  String get bookingReferenceCopied;

  /// How long the ride takes, on the trip card.
  ///
  /// In en, this message translates to:
  /// **'About {minutes} min'**
  String bookingAboutMinutes(int minutes);

  /// Estimated arrival time on the trip card.
  ///
  /// In en, this message translates to:
  /// **'~{time}'**
  String bookingArrival(String time);

  /// Booking details card title.
  ///
  /// In en, this message translates to:
  /// **'Vehicle & driver'**
  String get bookingVehicleDriver;

  /// Booking details: the booked seats.
  ///
  /// In en, this message translates to:
  /// **'Seats'**
  String get bookingSeats;

  /// Booking details: how many seats.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 passenger} other{{count} passengers}}'**
  String bookingPassengers(int count);

  /// Screen reader label for the driver's rating.
  ///
  /// In en, this message translates to:
  /// **'Rated {rating} out of 5'**
  String bookingDriverRated(String rating);

  /// Booking details card title.
  ///
  /// In en, this message translates to:
  /// **'Fare breakdown'**
  String get bookingFareBreakdown;

  /// Fare breakdown: seats times the fare of one.
  ///
  /// In en, this message translates to:
  /// **'{count} × {fare}'**
  String bookingFareLine(int count, String fare);

  /// Fare breakdown: a fee charged on top of the fare; only when there was one.
  ///
  /// In en, this message translates to:
  /// **'Service fee'**
  String get bookingServiceFee;

  /// Booking details action for a booking to pay: opens Payment.
  ///
  /// In en, this message translates to:
  /// **'Pay now'**
  String get bookingPayNow;

  /// Booking details action while the driver hasn't answered: opens Payment.
  ///
  /// In en, this message translates to:
  /// **'View status'**
  String get bookingViewStatus;

  /// Booking details: a refund paid out (back the way it was paid).
  ///
  /// In en, this message translates to:
  /// **'{amount} refunded'**
  String bookingRefunded(String amount);

  /// Booking details: a refund waiting for TroSky's approval.
  ///
  /// In en, this message translates to:
  /// **'Refund of {amount} requested'**
  String bookingRefundRequested(String amount);

  /// Booking details when it fails to load.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load this booking.'**
  String get bookingLoadError;

  /// Cancel sheet title.
  ///
  /// In en, this message translates to:
  /// **'Cancel this booking?'**
  String get cancelSheetTitle;

  /// Cancel sheet subtitle.
  ///
  /// In en, this message translates to:
  /// **'Please tell us why you\'re cancelling.'**
  String get cancelSheetSubtitle;

  /// Cancel reason.
  ///
  /// In en, this message translates to:
  /// **'Change of plans'**
  String get cancelReasonPlans;

  /// Cancel reason.
  ///
  /// In en, this message translates to:
  /// **'Found another ride'**
  String get cancelReasonAnotherRide;

  /// Cancel reason.
  ///
  /// In en, this message translates to:
  /// **'Departure time doesn\'t suit me'**
  String get cancelReasonTime;

  /// Cancel reason.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get cancelReasonOther;

  /// Booking details, status line before the reason.
  ///
  /// In en, this message translates to:
  /// **'Cancelled by you'**
  String get bookingCancelledByYou;

  /// Booking details, status line before the reason when TroSky cancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled by TroSky'**
  String get bookingCancelledByTroSky;

  /// Booking details status line with a reason, e.g. 'Cancelled by you · Change of plans'.
  ///
  /// In en, this message translates to:
  /// **'{by} · {reason}'**
  String bookingCancelledLine(String by, String reason);

  /// Booking details line for an expired (unpaid) booking.
  ///
  /// In en, this message translates to:
  /// **'Expired · Not paid in time'**
  String get bookingExpiredLine;

  /// Cancel sheet refund box for a paid booking (the design names the wallet; the backend refunds the way it was paid).
  ///
  /// In en, this message translates to:
  /// **'Refund: {amount}'**
  String cancelRefundTitle(String amount);

  /// Cancel sheet refund box: how refunds work.
  ///
  /// In en, this message translates to:
  /// **'TroSky approves the refund, then it goes back the way you paid.'**
  String get cancelRefundBody;

  /// Cancel sheet note when the trip is under way.
  ///
  /// In en, this message translates to:
  /// **'Your trip has started'**
  String get cancelReviewTitle;

  /// Cancel sheet note when the trip is under way.
  ///
  /// In en, this message translates to:
  /// **'TroSky reviews cancellations once a trip is under way.'**
  String get cancelReviewBody;

  /// Cancel sheet: the red button.
  ///
  /// In en, this message translates to:
  /// **'Cancel booking'**
  String get cancelConfirm;

  /// Cancel sheet: closes it.
  ///
  /// In en, this message translates to:
  /// **'Keep booking'**
  String get cancelKeep;

  /// Title after cancelling.
  ///
  /// In en, this message translates to:
  /// **'Booking cancelled'**
  String get cancelledTitle;

  /// Line after cancelling.
  ///
  /// In en, this message translates to:
  /// **'Your seats have been released.'**
  String get cancelledBody;

  /// Button after cancelling: back to Trip History.
  ///
  /// In en, this message translates to:
  /// **'Back to trips'**
  String get cancelledBackToTrips;

  /// Title when the cancel waits for TroSky (the trip had started; not in the design).
  ///
  /// In en, this message translates to:
  /// **'Cancellation requested'**
  String get cancelRequestedTitle;

  /// Line when the cancel waits for TroSky.
  ///
  /// In en, this message translates to:
  /// **'Your trip has already started, so TroSky reviews it. Your booking stays as it is until then.'**
  String get cancelRequestedBody;

  /// Sheet when leaving Payment while seats are held (decision 31).
  ///
  /// In en, this message translates to:
  /// **'Leave payment?'**
  String get paymentLeaveTitle;

  /// Leave-payment sheet: how long the seats stay held (minutes:seconds).
  ///
  /// In en, this message translates to:
  /// **'Your seats stay held for {time}. You can pay from Trips.'**
  String paymentLeaveBody(String time);

  /// Leave-payment sheet: goes to Home; the seats stay held.
  ///
  /// In en, this message translates to:
  /// **'Keep seats & leave'**
  String get paymentLeaveKeep;

  /// Home card for a booking to pay: the time left to pay (minutes:seconds).
  ///
  /// In en, this message translates to:
  /// **'Seats held · {time} left'**
  String homeHeldSeats(String time);

  /// Payment (P-07): label over the chosen payment method; shown in capitals.
  ///
  /// In en, this message translates to:
  /// **'Pay with'**
  String get payWithLabel;

  /// The TroSky Wallet as a way to pay.
  ///
  /// In en, this message translates to:
  /// **'TroSky Wallet'**
  String get payWallet;

  /// The wallet's balance under its name.
  ///
  /// In en, this message translates to:
  /// **'Balance {amount}'**
  String payWalletBalance(String amount);

  /// The wallet's balance couldn't be read (the server still checks it when paying).
  ///
  /// In en, this message translates to:
  /// **'Balance unavailable'**
  String get payWalletBalanceUnknown;

  /// Payment card: the chosen wallet holds less than the booking's total.
  ///
  /// In en, this message translates to:
  /// **'Balance {amount} · not enough'**
  String payWalletNotEnough(String amount);

  /// MTN Mobile Money as a way to pay.
  ///
  /// In en, this message translates to:
  /// **'MTN MoMo'**
  String get payMomo;

  /// Payment card: opens the list of ways to pay.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get payChange;

  /// Payment's main button.
  ///
  /// In en, this message translates to:
  /// **'Pay {amount}'**
  String payButton(String amount);

  /// Title of the sheet for choosing how to pay.
  ///
  /// In en, this message translates to:
  /// **'Pay with'**
  String get payMethodSheetTitle;

  /// Under the title of the payment method sheet.
  ///
  /// In en, this message translates to:
  /// **'Choose how to pay {amount}.'**
  String payMethodSheetSubtitle(String amount);

  /// Payment method sheet: why the wallet can't be chosen.
  ///
  /// In en, this message translates to:
  /// **'Not enough for {amount}'**
  String payMethodNotEnough(String amount);

  /// Payment method sheet: shows the field for a new mobile money number.
  ///
  /// In en, this message translates to:
  /// **'+ Add an MTN MoMo number'**
  String get payAddNumber;

  /// Payment method sheet: saves the number typed and pays with it.
  ///
  /// In en, this message translates to:
  /// **'Use this number'**
  String get payAddNumberSave;

  /// Payment method sheet: the number typed isn't a valid Ghana mobile number.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid MTN MoMo number, like 024 123 4567.'**
  String get payNumberInvalid;

  /// Approve on your phone (P-08): title while MTN MoMo waits for the payer.
  ///
  /// In en, this message translates to:
  /// **'Approve on your phone'**
  String get payApproveTitle;

  /// Approve on your phone (P-08).
  ///
  /// In en, this message translates to:
  /// **'We sent a request for {amount} to {number}. Enter your MoMo PIN in the prompt to pay.'**
  String payApproveBody(String amount, String number);

  /// Approve on your phone (P-08), reopened later: the number isn't known.
  ///
  /// In en, this message translates to:
  /// **'We sent a request for {amount} to your MTN MoMo number. Enter your MoMo PIN in the prompt to pay.'**
  String payApproveBodyNoNumber(String amount);

  /// Approve on your phone (P-08): under the countdown to the end of the seat hold.
  ///
  /// In en, this message translates to:
  /// **'left to approve'**
  String get payApproveCaption;

  /// Approve on your phone (P-08): the countdown for screen readers.
  ///
  /// In en, this message translates to:
  /// **'{time} left to approve the payment'**
  String payApproveTimeLeft(String time);

  /// Approve on your phone (P-08): opens help when no MoMo prompt came.
  ///
  /// In en, this message translates to:
  /// **'I didn\'t get a prompt'**
  String get payNoPrompt;

  /// Sheet from "I didn't get a prompt".
  ///
  /// In en, this message translates to:
  /// **'No prompt yet?'**
  String get payNoPromptTitle;

  /// Sheet from "I didn't get a prompt". The payment can't be stopped while MTN waits (backend gap G36).
  ///
  /// In en, this message translates to:
  /// **'MTN can take a minute to send it. Check that your phone is on and has signal. You can also dial *170#, then My Wallet, then My Approvals. If no prompt comes, the payment fails on its own, and then you can try again or pay another way.'**
  String get payNoPromptBody;

  /// Asks now whether the MoMo payment went through.
  ///
  /// In en, this message translates to:
  /// **'Check again'**
  String get payCheckAgain;

  /// Closes the no-prompt sheet.
  ///
  /// In en, this message translates to:
  /// **'Keep waiting'**
  String get payKeepWaiting;

  /// Payment result (P-09): paid.
  ///
  /// In en, this message translates to:
  /// **'Payment successful'**
  String get paySuccessTitle;

  /// Payment result (P-09): paid from the wallet.
  ///
  /// In en, this message translates to:
  /// **'{amount} paid from your TroSky Wallet. Your seats are booked.'**
  String paySuccessWallet(String amount);

  /// Payment result (P-09): paid by mobile money.
  ///
  /// In en, this message translates to:
  /// **'{amount} paid with MTN MoMo. Your seats are booked.'**
  String paySuccessMomo(String amount);

  /// Payment result (P-09): label over the booking reference.
  ///
  /// In en, this message translates to:
  /// **'Booking reference'**
  String get payReferenceLabel;

  /// Payment result (P-09): opens the Trips tab.
  ///
  /// In en, this message translates to:
  /// **'Go to Trips'**
  String get payGoToTrips;

  /// Payment result (P-09): not paid.
  ///
  /// In en, this message translates to:
  /// **'Payment failed'**
  String get payFailedTitle;

  /// Payment result (P-09): MTN reports the payer declined.
  ///
  /// In en, this message translates to:
  /// **'The payment was declined on your phone.'**
  String get payFailedDeclined;

  /// Payment result (P-09): the wallet balance was too low.
  ///
  /// In en, this message translates to:
  /// **'Your TroSky Wallet doesn\'t hold {amount}.'**
  String payFailedWallet(String amount);

  /// Payment result (P-09): any other failure.
  ///
  /// In en, this message translates to:
  /// **'The payment didn\'t go through.'**
  String get payFailedGeneric;

  /// Payment result (P-09): after a failure, while the hold lasts.
  ///
  /// In en, this message translates to:
  /// **'You haven\'t been charged. Your seats are held for {time}.'**
  String payFailedHeld(String time);

  /// Payment result (P-09): pays again the same way.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get payTryAgain;

  /// Payment result (P-09): back to Payment to choose another way to pay.
  ///
  /// In en, this message translates to:
  /// **'Change method'**
  String get payChangeMethod;

  /// Payment result (P-09): the seat hold ended before the payment was approved.
  ///
  /// In en, this message translates to:
  /// **'Time ran out'**
  String get payTimedOutTitle;

  /// Payment result (P-09): hold over, payment unanswered.
  ///
  /// In en, this message translates to:
  /// **'Your seats were released because the payment wasn\'t approved in time. If it still goes through, TroSky refunds it.'**
  String get payTimedOutBody;

  /// Payment result (P-09): approved after the hold ended.
  ///
  /// In en, this message translates to:
  /// **'The payment came through after your seats were released, so TroSky refunds {amount}.'**
  String payLateBody(String amount);

  /// Cancel sheet (P-16): refund of a booking paid from the wallet.
  ///
  /// In en, this message translates to:
  /// **'Once TroSky approves the refund, it goes back to your TroSky Wallet.'**
  String get cancelRefundBodyWallet;

  /// Cancel sheet (P-16): refund of a booking paid by MTN MoMo (MTN has no refund API; the team pays it out).
  ///
  /// In en, this message translates to:
  /// **'Once TroSky approves the refund, our team sends it back to your MTN MoMo number or your TroSky Wallet.'**
  String get cancelRefundBodyMomo;

  /// Payment result (P-09): MTN reports the prompt expired unanswered.
  ///
  /// In en, this message translates to:
  /// **'The prompt on your phone timed out.'**
  String get payFailedExpired;

  /// Payment result (P-09): MTN reports not enough funds.
  ///
  /// In en, this message translates to:
  /// **'Your MTN MoMo balance was too low.'**
  String get payFailedMomoFunds;

  /// Hidden tester menu title (staging and demo builds).
  ///
  /// In en, this message translates to:
  /// **'Tester menu'**
  String get testerMenuTitle;

  /// Subline in the tester menu header, describing where the 7-tap trigger lives.
  ///
  /// In en, this message translates to:
  /// **'Triggered from Home · tap greeting 7×'**
  String get testerMenuTriggerNote;

  /// Tester menu section header for the read-only build info block.
  ///
  /// In en, this message translates to:
  /// **'Build info'**
  String get testerMenuBuildInfo;

  /// Tester menu build-info row label.
  ///
  /// In en, this message translates to:
  /// **'Commit'**
  String get testerMenuCommit;

  /// Tester menu build-info row label.
  ///
  /// In en, this message translates to:
  /// **'Built'**
  String get testerMenuBuilt;

  /// Tester menu build-info row label.
  ///
  /// In en, this message translates to:
  /// **'API'**
  String get testerMenuApiBase;

  /// Tester menu build-info row label.
  ///
  /// In en, this message translates to:
  /// **'Mode'**
  String get testerMenuMode;

  /// Tester menu build-info row label.
  ///
  /// In en, this message translates to:
  /// **'App version'**
  String get testerMenuAppVersion;

  /// Tester menu build-info mode value.
  ///
  /// In en, this message translates to:
  /// **'mock'**
  String get testerMenuModeMock;

  /// Tester menu build-info mode value for live API (always staging in the hidden menu).
  ///
  /// In en, this message translates to:
  /// **'staging'**
  String get testerMenuModeLive;

  /// Tester menu build-info value when GIT_COMMIT or BUILD_DATE weren't passed at build time.
  ///
  /// In en, this message translates to:
  /// **'unset'**
  String get testerMenuNotSet;

  /// Tester menu action button.
  ///
  /// In en, this message translates to:
  /// **'Wake server'**
  String get testerMenuWakeServer;

  /// Toast after a successful Wake server tap.
  ///
  /// In en, this message translates to:
  /// **'Server is awake'**
  String get testerMenuWakeOk;

  /// Toast after a failed Wake server tap.
  ///
  /// In en, this message translates to:
  /// **'Server didn\'t answer'**
  String get testerMenuWakeFail;

  /// Toast when Wake server runs in a mock-mode build.
  ///
  /// In en, this message translates to:
  /// **'This is a mock build; no server to wake'**
  String get testerMenuWakeMockMode;

  /// Tester menu action button.
  ///
  /// In en, this message translates to:
  /// **'Top up my wallet ₵100'**
  String get testerMenuTopUp;

  /// Toast after a successful wallet top-up.
  ///
  /// In en, this message translates to:
  /// **'Wallet topped up. New balance: ₵{balance}'**
  String testerMenuTopUpOk(String balance);

  /// Toast when the wallet-top-up endpoint returns 404.
  ///
  /// In en, this message translates to:
  /// **'Wallet top-up not supported by this backend (PR #53 not deployed).'**
  String get testerMenuTopUpMissing;

  /// Toast when the wallet-top-up endpoint errored.
  ///
  /// In en, this message translates to:
  /// **'Top-up failed: {message}'**
  String testerMenuTopUpError(String message);

  /// Toast when Top up is tapped without a signed-in session.
  ///
  /// In en, this message translates to:
  /// **'Sign in first to top up your wallet'**
  String get testerMenuTopUpSignIn;

  /// Tester menu action button.
  ///
  /// In en, this message translates to:
  /// **'Show onboarding again'**
  String get testerMenuShowOnboarding;

  /// Tester menu action button (destructive).
  ///
  /// In en, this message translates to:
  /// **'Sign out & clear data'**
  String get testerMenuSignOut;

  /// Tester menu action: opens a screen that fails to build, to check the crash screen and crash reporting.
  ///
  /// In en, this message translates to:
  /// **'Test the crash screen'**
  String get testerMenuCrashTest;

  /// Overline above the route headline on the Ticket screen.
  ///
  /// In en, this message translates to:
  /// **'BOARDING PASS'**
  String get ticketBoardingPass;

  /// Route headline on the Ticket screen (P-10).
  ///
  /// In en, this message translates to:
  /// **'{from} → {to}'**
  String ticketRouteHeadline(String from, String to);

  /// Subline under the QR.
  ///
  /// In en, this message translates to:
  /// **'Scan this code when boarding'**
  String get ticketScanSubline;

  /// Ticket status pill label.
  ///
  /// In en, this message translates to:
  /// **'Not yet valid'**
  String get ticketPillNotYetValid;

  /// Ticket status pill label.
  ///
  /// In en, this message translates to:
  /// **'Ready to Board'**
  String get ticketPillReadyToBoard;

  /// Ticket status pill once validated.
  ///
  /// In en, this message translates to:
  /// **'Used · {time}'**
  String ticketPillUsed(String time);

  /// Ticket status pill label.
  ///
  /// In en, this message translates to:
  /// **'Expired'**
  String get ticketPillExpired;

  /// Ticket status pill label for revoked tickets.
  ///
  /// In en, this message translates to:
  /// **'Not valid'**
  String get ticketPillNotValid;

  /// Three-column strip label.
  ///
  /// In en, this message translates to:
  /// **'Seat'**
  String get ticketSeat;

  /// Three-column strip label.
  ///
  /// In en, this message translates to:
  /// **'Departs'**
  String get ticketDeparts;

  /// Three-column strip label.
  ///
  /// In en, this message translates to:
  /// **'Fare'**
  String get ticketFare;

  /// Payment pill on the passenger card.
  ///
  /// In en, this message translates to:
  /// **'PAID'**
  String get ticketPaid;

  /// Passenger verification sub-line (P-10).
  ///
  /// In en, this message translates to:
  /// **'Verified · Ghana Card'**
  String get ticketVerifiedGhanaCard;

  /// Expander button under the QR.
  ///
  /// In en, this message translates to:
  /// **'Can\'t scan? Show code'**
  String get ticketCantScan;

  /// Ticket page indicator for bookings with more than 3 seats.
  ///
  /// In en, this message translates to:
  /// **'{current} / {total}'**
  String ticketCountOf(int current, int total);

  /// Semantics label on the QR image.
  ///
  /// In en, this message translates to:
  /// **'Boarding QR for {route} at {time}, seat {seat}'**
  String ticketSemanticLabel(String route, String time, String seat);

  /// Semantics label on the ticket page dots.
  ///
  /// In en, this message translates to:
  /// **'Ticket {current} of {total}'**
  String ticketPageDotsLabel(int current, int total);

  /// Retry button on the ticket error state.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get ticketRetry;

  /// Save-to-photos button on the Ticket screen.
  ///
  /// In en, this message translates to:
  /// **'Save to Photos'**
  String get ticketSave;

  /// Share button on the Ticket screen.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get ticketShare;

  /// Full-screen offline state title: no cache, no network.
  ///
  /// In en, this message translates to:
  /// **'Can\'t load ticket'**
  String get ticketOfflineTitle;

  /// Full-screen offline state subline.
  ///
  /// In en, this message translates to:
  /// **'Reconnect to sync'**
  String get ticketOfflineSubline;

  /// Top banner when the ticket is loaded from cache after a failed refresh.
  ///
  /// In en, this message translates to:
  /// **'Showing last synced ticket'**
  String get ticketOfflineBanner;

  /// Error state when the tickets fetch failed.
  ///
  /// In en, this message translates to:
  /// **'Can\'t load your ticket. Pull down to retry.'**
  String get ticketError;

  /// State for bookings with no tickets issued yet (e.g. awaiting acceptance).
  ///
  /// In en, this message translates to:
  /// **'No ticket yet. It appears after the booking is confirmed.'**
  String get ticketEmpty;

  /// Primary action on booking details that opens the Ticket screen.
  ///
  /// In en, this message translates to:
  /// **'Show ticket'**
  String get bookingShowTicket;

  /// Link on booking details that opens the P-04 Trip Details screen.
  ///
  /// In en, this message translates to:
  /// **'View trip details'**
  String get bookingViewTripDetails;

  /// App-bar title on P-04.
  ///
  /// In en, this message translates to:
  /// **'Trip details'**
  String get tripDetailsTitle;

  /// Trip status pill.
  ///
  /// In en, this message translates to:
  /// **'Upcoming'**
  String get tripDetailsStatusUpcoming;

  /// Trip status pill.
  ///
  /// In en, this message translates to:
  /// **'On the way'**
  String get tripDetailsStatusOnTheWay;

  /// Trip status pill.
  ///
  /// In en, this message translates to:
  /// **'Arrived'**
  String get tripDetailsStatusArrived;

  /// Trip status pill.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get tripDetailsStatusCancelled;

  /// Section header on P-04.
  ///
  /// In en, this message translates to:
  /// **'Schedule'**
  String get tripDetailsSchedule;

  /// Section header on P-04.
  ///
  /// In en, this message translates to:
  /// **'Stops'**
  String get tripDetailsStops;

  /// Section header on P-04.
  ///
  /// In en, this message translates to:
  /// **'Vehicle'**
  String get tripDetailsVehicle;

  /// Section header on P-04.
  ///
  /// In en, this message translates to:
  /// **'Driver'**
  String get tripDetailsDriver;

  /// Section header on P-04.
  ///
  /// In en, this message translates to:
  /// **'Your seats'**
  String get tripDetailsYourSeats;

  /// Schedule row label.
  ///
  /// In en, this message translates to:
  /// **'Departs'**
  String get tripDetailsDeparts;

  /// Schedule row label.
  ///
  /// In en, this message translates to:
  /// **'Arrives'**
  String get tripDetailsArrives;

  /// Schedule row label.
  ///
  /// In en, this message translates to:
  /// **'Duration'**
  String get tripDetailsDuration;

  /// Vehicle row label.
  ///
  /// In en, this message translates to:
  /// **'Plate'**
  String get tripDetailsPlate;

  /// Driver rating with count, e.g. '4.8 (112)'.
  ///
  /// In en, this message translates to:
  /// **'{rating} ({count})'**
  String tripDetailsDriverRating(String rating, int count);

  /// Driver row when average_rating is null.
  ///
  /// In en, this message translates to:
  /// **'Not rated yet'**
  String get tripDetailsDriverUnrated;

  /// Shown in place of the call button while the driver can't be called.
  ///
  /// In en, this message translates to:
  /// **'Driver contact unavailable'**
  String get tripDetailsDriverContactUnavailable;

  /// Semantics label on the call icon button.
  ///
  /// In en, this message translates to:
  /// **'Call driver'**
  String get tripDetailsCallDriver;

  /// Primary CTA; step17/B wires the real screen.
  ///
  /// In en, this message translates to:
  /// **'Track trip'**
  String get tripDetailsTrackTrip;

  /// Snackbar for the Track trip stub.
  ///
  /// In en, this message translates to:
  /// **'Live tracking coming in the next release'**
  String get tripDetailsTrackComingSoon;

  /// Secondary ghost CTA on P-04.
  ///
  /// In en, this message translates to:
  /// **'Cancel booking'**
  String get tripDetailsCancelBooking;

  /// Shown when the trip id 404s.
  ///
  /// In en, this message translates to:
  /// **'This booking wasn\'t found.'**
  String get tripDetailsNotFound;

  /// Shown when offline with no cached booking to fall back on.
  ///
  /// In en, this message translates to:
  /// **'Can\'t load trip details — reconnect'**
  String get tripDetailsOffline;

  /// Generic error state.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Please try again.'**
  String get tripDetailsServerError;

  /// One row of the Your seats card.
  ///
  /// In en, this message translates to:
  /// **'Seat {seat} · {name}'**
  String tripDetailsSeatRow(String seat, String name);

  /// Chip next to the passenger's boarding stop in the Stops card.
  ///
  /// In en, this message translates to:
  /// **'Boarding here'**
  String get tripDetailsStopBoardingTag;

  /// Chip next to the passenger's alighting stop in the Stops card.
  ///
  /// In en, this message translates to:
  /// **'Getting off'**
  String get tripDetailsStopAlightingTag;

  /// Pill under the driver's name when verification_status == verified.
  ///
  /// In en, this message translates to:
  /// **'Verified'**
  String get tripDetailsDriverVerified;

  /// Pill under the driver's name when verification_status == pending.
  ///
  /// In en, this message translates to:
  /// **'Verification pending'**
  String get tripDetailsDriverVerificationPending;

  /// Screen-reader label for the Verified pill.
  ///
  /// In en, this message translates to:
  /// **'Driver verification status: Verified'**
  String get tripDetailsDriverVerifiedSemantics;

  /// Screen-reader label for the Verification-pending pill.
  ///
  /// In en, this message translates to:
  /// **'Driver verification pending'**
  String get tripDetailsDriverVerificationPendingSemantics;

  /// Screen-reader label on each stop row of the Stops card.
  ///
  /// In en, this message translates to:
  /// **'Stop {current} of {total}, {name}, {kind}'**
  String tripDetailsStopSemantics(
    int current,
    int total,
    String name,
    String kind,
  );

  /// Stop kind announced by the screen reader.
  ///
  /// In en, this message translates to:
  /// **'boarding'**
  String get tripDetailsStopBoardingSemantic;

  /// Stop kind announced by the screen reader.
  ///
  /// In en, this message translates to:
  /// **'regular'**
  String get tripDetailsStopRegularSemantic;

  /// P-11 amber chip when the trip hasn't started.
  ///
  /// In en, this message translates to:
  /// **'Boarding at origin'**
  String get trackTripStatusBoardingAtOrigin;

  /// P-11 amber chip when the trip is on the way.
  ///
  /// In en, this message translates to:
  /// **'Arriving in ~{minutes} min'**
  String trackTripStatusArrivingIn(int minutes);

  /// P-11 amber chip when within 100 m.
  ///
  /// In en, this message translates to:
  /// **'At your stop'**
  String get trackTripStatusAtYourStop;

  /// P-11 amber chip on the road, while the arrival time isn't known.
  ///
  /// In en, this message translates to:
  /// **'On the way'**
  String get trackTripStatusOnTheWay;

  /// P-11 amber chip: the bus is heading for the rider's pickup, arrival time unknown.
  ///
  /// In en, this message translates to:
  /// **'On the way to you'**
  String get trackTripStatusOnTheWayToPickup;

  /// P-11 amber chip: minutes until the bus reaches the rider's pickup stop.
  ///
  /// In en, this message translates to:
  /// **'At your pickup in ~{minutes} min'**
  String trackTripStatusPickupIn(int minutes);

  /// P-11 amber chip when the bus is within 100 m of the rider's pickup.
  ///
  /// In en, this message translates to:
  /// **'At your pickup stop'**
  String get trackTripStatusAtPickup;

  /// P-11 amber chip while the driver has paused the trip.
  ///
  /// In en, this message translates to:
  /// **'Trip paused'**
  String get trackTripStatusPaused;

  /// P-11 amber chip when the trip or the booking was cancelled.
  ///
  /// In en, this message translates to:
  /// **'Trip cancelled'**
  String get trackTripStatusCancelled;

  /// P-11 banner until the first position arrives.
  ///
  /// In en, this message translates to:
  /// **'Waiting for the bus to share its location'**
  String get trackTripNoPosition;

  /// P-11 banner when asking for the first position failed (no connection or a server error).
  ///
  /// In en, this message translates to:
  /// **'Can\'t get the bus\'s location right now. Trying again.'**
  String get trackTripNoAnswer;

  /// P-11 banner when the backend says the position is stale but it is under a minute old.
  ///
  /// In en, this message translates to:
  /// **'The bus\'s location is a little old'**
  String get trackTripPositionOld;

  /// P-11 banner when the position is old.
  ///
  /// In en, this message translates to:
  /// **'Bus last seen {minutes} min ago'**
  String trackTripLastSeen(int minutes);

  /// Screen reader label of the pickup pin on P-11.
  ///
  /// In en, this message translates to:
  /// **'Your pickup, {stop}'**
  String trackTripPickupPin(String stop);

  /// Screen reader label of the drop-off pin on P-11.
  ///
  /// In en, this message translates to:
  /// **'Your stop, {stop}'**
  String trackTripDropOffPin(String stop);

  /// P-11 button once the trip is completed.
  ///
  /// In en, this message translates to:
  /// **'Rate your trip'**
  String get trackTripRate;

  /// P-11 button that leaves the screen once the trip is over.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get trackTripDone;

  /// Live tracking share sheet: what the link does.
  ///
  /// In en, this message translates to:
  /// **'Family or friends can follow your trip live from the link. Stop sharing at any time.'**
  String get trackTripShareSheetBody;

  /// P-11 amber chip once the trip finishes.
  ///
  /// In en, this message translates to:
  /// **'Trip completed'**
  String get trackTripStatusCompleted;

  /// Clock-time half of the amber chip.
  ///
  /// In en, this message translates to:
  /// **'ETA {time}'**
  String trackTripEta(String time);

  /// Pin label on the destination stop.
  ///
  /// In en, this message translates to:
  /// **'DESTINATION'**
  String get trackTripDestination;

  /// P-11 info tile label.
  ///
  /// In en, this message translates to:
  /// **'Live fare'**
  String get trackTripLiveFare;

  /// P-11 info tile label.
  ///
  /// In en, this message translates to:
  /// **'Riders'**
  String get trackTripRiders;

  /// P-11 info tile label.
  ///
  /// In en, this message translates to:
  /// **'Seat'**
  String get trackTripSeat;

  /// Ghost CTA at the bottom of P-11.
  ///
  /// In en, this message translates to:
  /// **'Share Trip'**
  String get trackTripShare;

  /// Red CTA at the bottom of P-11.
  ///
  /// In en, this message translates to:
  /// **'SOS'**
  String get trackTripSos;

  /// Semantics label on the recentre FAB.
  ///
  /// In en, this message translates to:
  /// **'Recentre map'**
  String get trackTripRecenter;

  /// Riders tile value.
  ///
  /// In en, this message translates to:
  /// **'{current} / {total}'**
  String trackTripRidersOf(int current, int total);

  /// Seat tile value.
  ///
  /// In en, this message translates to:
  /// **'#{seat}'**
  String trackTripSeatValue(String seat);

  /// Text template for Share Trip (no coords, no token).
  ///
  /// In en, this message translates to:
  /// **'Tracking my trotro: {route} · ETA {time}{seat, select, none{} other{ · Seat {seat}}} · {plate}'**
  String trackTripShareText(
    String route,
    String time,
    String seat,
    String plate,
  );

  /// Thin banner when the WS dropped and the service fell back to polling.
  ///
  /// In en, this message translates to:
  /// **'Slow connection. Checking every few seconds'**
  String get trackTripFallbackBanner;

  /// Title of the SOS placeholder sheet.
  ///
  /// In en, this message translates to:
  /// **'Emergency'**
  String get trackTripSosTitle;

  /// Body copy of the SOS placeholder sheet.
  ///
  /// In en, this message translates to:
  /// **'If you are in danger, call 191 (Ghana Police) now.'**
  String get trackTripSosBody;

  /// Call-191 tertiary button in the SOS sheet.
  ///
  /// In en, this message translates to:
  /// **'Call 191'**
  String get trackTripSosCall;

  /// Semantics summary for the map: the status chip's text.
  ///
  /// In en, this message translates to:
  /// **'Live tracking map. {status}'**
  String trackTripSemanticsMap(String status);

  /// P-17 header.
  ///
  /// In en, this message translates to:
  /// **'Wallet'**
  String get walletTitle;

  /// P-17 card title.
  ///
  /// In en, this message translates to:
  /// **'Payment Methods'**
  String get walletPaymentMethodsTitle;

  /// P-17 card title.
  ///
  /// In en, this message translates to:
  /// **'Recent Transactions'**
  String get walletRecentTransactions;

  /// P-17 expand link.
  ///
  /// In en, this message translates to:
  /// **'See all'**
  String get walletSeeAll;

  /// P-17 collapse link.
  ///
  /// In en, this message translates to:
  /// **'See less'**
  String get walletSeeLess;

  /// P-17 add link.
  ///
  /// In en, this message translates to:
  /// **'+ Add method'**
  String get walletAddMethod;

  /// Add-method sheet title.
  ///
  /// In en, this message translates to:
  /// **'Add a payment method'**
  String get walletAddMethodTitle;

  /// Default-method pill.
  ///
  /// In en, this message translates to:
  /// **'Default'**
  String get walletDefault;

  /// Method sheet action.
  ///
  /// In en, this message translates to:
  /// **'Set as default'**
  String get walletSetAsDefault;

  /// Method sheet destructive action.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get walletRemoveMethod;

  /// Disabled picker row hint.
  ///
  /// In en, this message translates to:
  /// **'Coming soon'**
  String get walletComingSoon;

  /// Brand name.
  ///
  /// In en, this message translates to:
  /// **'MTN MoMo'**
  String get walletBrandMtnMomo;

  /// Brand name.
  ///
  /// In en, this message translates to:
  /// **'Telecel Cash'**
  String get walletBrandTelecelCash;

  /// Brand name.
  ///
  /// In en, this message translates to:
  /// **'AirtelTigo Money'**
  String get walletBrandAirteltigo;

  /// Brand name.
  ///
  /// In en, this message translates to:
  /// **'Visa Debit'**
  String get walletBrandVisa;

  /// Brand name (in-app wallet).
  ///
  /// In en, this message translates to:
  /// **'Wallet'**
  String get walletBrandWallet;

  /// Empty methods state.
  ///
  /// In en, this message translates to:
  /// **'You have no saved payment methods.'**
  String get walletNoPaymentMethods;

  /// First-time user transactions empty state.
  ///
  /// In en, this message translates to:
  /// **'No transactions yet. Top up to get started.'**
  String get walletTransactionsEmpty;

  /// Filter chip.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get walletFilterAll;

  /// Filter chip.
  ///
  /// In en, this message translates to:
  /// **'Top-ups'**
  String get walletFilterTopUps;

  /// Filter chip.
  ///
  /// In en, this message translates to:
  /// **'Trips'**
  String get walletFilterTrips;

  /// Filter chip.
  ///
  /// In en, this message translates to:
  /// **'Refunds'**
  String get walletFilterRefunds;

  /// Filter empty state.
  ///
  /// In en, this message translates to:
  /// **'No transactions match this filter.'**
  String get walletNoMatches;

  /// Card error message.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load.'**
  String get walletErrorLoad;

  /// Retry action.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get walletRetry;

  /// Accessibility fragment for a payment method.
  ///
  /// In en, this message translates to:
  /// **'ending in {last4}'**
  String walletEndingIn(String last4);

  /// Add MoMo form title.
  ///
  /// In en, this message translates to:
  /// **'Enter your MoMo number'**
  String get walletMomoFormTitle;

  /// Phone field label.
  ///
  /// In en, this message translates to:
  /// **'Phone number'**
  String get walletMomoFormPhoneLabel;

  /// Add MoMo form: the number isn't a valid Ghana mobile number.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid Ghana mobile number, like 024 123 4567.'**
  String get walletMomoFormInvalid;

  /// Add MoMo form: the number's prefix belongs to another network.
  ///
  /// In en, this message translates to:
  /// **'This looks like a {network} number, not MTN MoMo. Check the number, or add it anyway if you moved it to MTN.'**
  String walletMomoFormOtherNetwork(String network);

  /// Add MoMo form button after the other-network warning.
  ///
  /// In en, this message translates to:
  /// **'Add anyway'**
  String get walletAddAnyway;

  /// Transaction kind label.
  ///
  /// In en, this message translates to:
  /// **'Top up'**
  String get walletKindTopUp;

  /// Transaction kind label.
  ///
  /// In en, this message translates to:
  /// **'Trip'**
  String get walletKindTrip;

  /// Transaction kind label.
  ///
  /// In en, this message translates to:
  /// **'Refund'**
  String get walletKindRefund;

  /// Transaction kind label.
  ///
  /// In en, this message translates to:
  /// **'Earning'**
  String get walletKindEarning;

  /// Transaction kind label.
  ///
  /// In en, this message translates to:
  /// **'Withdrawal'**
  String get walletKindWithdrawal;

  /// Transaction kind label.
  ///
  /// In en, this message translates to:
  /// **'Adjustment'**
  String get walletKindAdjustment;

  /// Reference id label on the detail sheet.
  ///
  /// In en, this message translates to:
  /// **'Reference'**
  String get walletTxnReference;

  /// Link into trip details.
  ///
  /// In en, this message translates to:
  /// **'View trip'**
  String get walletViewTrip;

  /// P-18 AppBar title.
  ///
  /// In en, this message translates to:
  /// **'Top up'**
  String get walletTopUpTitle;

  /// P-18 section title.
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get walletTopUpAmount;

  /// P-18 custom amount field label.
  ///
  /// In en, this message translates to:
  /// **'Custom amount'**
  String get walletTopUpCustomAmount;

  /// Invalid amount error.
  ///
  /// In en, this message translates to:
  /// **'Enter an amount between ₵1 and ₵1,000.'**
  String get walletTopUpAmountError;

  /// Helper under the top-up amount after a failure the server may have received: the amount and presets are locked until the user leaves the screen.
  ///
  /// In en, this message translates to:
  /// **'Retry sends the same amount, so you can\'t be charged twice.'**
  String get walletTopUpAmountLocked;

  /// Fallback amount text on the CTA label while the input is empty.
  ///
  /// In en, this message translates to:
  /// **'₵0.00'**
  String get walletTopUpAmountFallback;

  /// P-18 primary button.
  ///
  /// In en, this message translates to:
  /// **'Top up {amount}'**
  String walletTopUpCta(String amount);

  /// P-18 pending status row.
  ///
  /// In en, this message translates to:
  /// **'Waiting for MoMo confirmation…'**
  String get walletTopUpWaiting;

  /// P-18 success snackbar.
  ///
  /// In en, this message translates to:
  /// **'Top up of {amount} succeeded.'**
  String walletTopUpSuccess(String amount);

  /// P-18 inline failure message.
  ///
  /// In en, this message translates to:
  /// **'Top up failed. Try again.'**
  String get walletTopUpFailure;

  /// P-18 retry CTA.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get walletTopUpRetry;

  /// P-18: the MoMo prompt wasn't approved before the app stopped checking. Not a failure: the payment may still succeed.
  ///
  /// In en, this message translates to:
  /// **'Still waiting for MoMo approval. Approve the prompt on your phone; your balance updates once it goes through. No need to pay again.'**
  String get walletTopUpStillWaiting;

  /// P-18 button after 'still waiting': back to the wallet.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get walletTopUpDone;

  /// P-17 balance card label.
  ///
  /// In en, this message translates to:
  /// **'Wallet balance'**
  String get walletBalanceLabel;

  /// P-17 balance card when GET /wallet failed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load your balance.'**
  String get walletBalanceError;

  /// Screen reader label while the balance loads.
  ///
  /// In en, this message translates to:
  /// **'Loading your balance'**
  String get walletBalanceLoading;

  /// Screen reader label for the balance.
  ///
  /// In en, this message translates to:
  /// **'Wallet balance, {amount}'**
  String walletBalanceSemantics(String amount);

  /// P-17 confirm sheet before removing a payment method.
  ///
  /// In en, this message translates to:
  /// **'Remove this number?'**
  String get walletRemoveConfirmTitle;

  /// P-17 confirm sheet body.
  ///
  /// In en, this message translates to:
  /// **'{number} will be removed from your wallet. You can add it again later.'**
  String walletRemoveConfirmBody(String number);

  /// P-17 confirm sheet: cancel the removal.
  ///
  /// In en, this message translates to:
  /// **'Keep it'**
  String get walletRemoveKeep;

  /// P-17 transaction sheet: the payment has no booking.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t find the trip for this payment.'**
  String get walletViewTripMissing;

  /// P-02 header button that swaps the two stops (screen reader label).
  ///
  /// In en, this message translates to:
  /// **'Swap From and To'**
  String get searchSwap;

  /// P-02 heading over Home, Work and other saved places.
  ///
  /// In en, this message translates to:
  /// **'Saved places'**
  String get searchSavedPlacesHeading;

  /// P-26 section that failed to load.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load these. Check your connection.'**
  String get favouritesLoadFailed;

  /// P-26 screen reader label for a saved place.
  ///
  /// In en, this message translates to:
  /// **'Place, {label}, {stop}'**
  String favouritePlaceSemantics(String label, String stop);

  /// P-26 screen reader hint: tapping a saved place searches for trips to it.
  ///
  /// In en, this message translates to:
  /// **'Find trips there'**
  String get favouritePlaceSearchHint;

  /// P-12 header.
  ///
  /// In en, this message translates to:
  /// **'Emergency'**
  String get sosTitle;

  /// Semantics label on the close (X) button in the SOS screen header.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get sosClose;

  /// Semantics label on the SOS hold button.
  ///
  /// In en, this message translates to:
  /// **'Hold to send SOS, 3 second hold'**
  String get sosHoldSemantics;

  /// Instruction under the hold button.
  ///
  /// In en, this message translates to:
  /// **'Hold for 3 seconds'**
  String get sosHoldInstruction;

  /// Status while the SOS request is in flight.
  ///
  /// In en, this message translates to:
  /// **'Sending alert…'**
  String get sosSending;

  /// Failure line on the SOS screen.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t send the alert.'**
  String get sosSendFailed;

  /// P-12: the alert failed for lack of connection and is sent again by itself.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t send the alert yet. We\'ll keep trying for 10 minutes while the app is open.'**
  String get sosSendWaiting;

  /// Retry action after a failed SOS send.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get sosRetry;

  /// Label above the reason chips.
  ///
  /// In en, this message translates to:
  /// **'What\'s happening?'**
  String get sosReasonLabel;

  /// SOS reason chip.
  ///
  /// In en, this message translates to:
  /// **'Driver danger'**
  String get sosReasonDriverDanger;

  /// SOS reason chip.
  ///
  /// In en, this message translates to:
  /// **'Accident'**
  String get sosReasonAccident;

  /// SOS reason chip.
  ///
  /// In en, this message translates to:
  /// **'Medical'**
  String get sosReasonMedical;

  /// SOS reason chip; default.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get sosReasonOther;

  /// P-12: under 112, the number for every emergency service.
  ///
  /// In en, this message translates to:
  /// **'Any'**
  String get sosCallAny;

  /// P-12: under 191.
  ///
  /// In en, this message translates to:
  /// **'Police'**
  String get sosCallPolice;

  /// P-12: under 192.
  ///
  /// In en, this message translates to:
  /// **'Fire'**
  String get sosCallFire;

  /// P-12: under 193.
  ///
  /// In en, this message translates to:
  /// **'Ambulance'**
  String get sosCallAmbulance;

  /// P-12: screen reader label of an emergency number.
  ///
  /// In en, this message translates to:
  /// **'Call {number}, {service}'**
  String sosCallSemantics(String number, String service);

  /// P-12: after a failed alert, opens the phone's messages app with a text.
  ///
  /// In en, this message translates to:
  /// **'Send a text instead'**
  String get sosTextInstead;

  /// Text message written for the person, without a location.
  ///
  /// In en, this message translates to:
  /// **'I need help. Please call me now.'**
  String get sosTextBody;

  /// Text message written for the person, with a map link to where they last were, because the phone can't tell where they are now.
  ///
  /// In en, this message translates to:
  /// **'I need help. Please call me now. I was here at {time}: {link}'**
  String sosTextBodyWithOldPlace(String time, String link);

  /// Text message written for the person, with a map link.
  ///
  /// In en, this message translates to:
  /// **'I need help. Please call me now. I am here: {link}'**
  String sosTextBodyWithPlace(String link);

  /// P-12 confirmation title.
  ///
  /// In en, this message translates to:
  /// **'Help is on the way'**
  String get sosConfirmationTitle;

  /// P-12 confirmation body.
  ///
  /// In en, this message translates to:
  /// **'Your emergency contacts have been notified.'**
  String get sosConfirmationBody;

  /// Note on confirmation when coords weren't attached.
  ///
  /// In en, this message translates to:
  /// **'Location not shared'**
  String get sosLocationNotShared;

  /// Ghost button to close the SOS confirmation.
  ///
  /// In en, this message translates to:
  /// **'I\'m safe now'**
  String get sosMarkSafe;

  /// P-12: the I'm safe now button while the app tells the server.
  ///
  /// In en, this message translates to:
  /// **'Telling our team…'**
  String get sosSafeTelling;

  /// P-12: title once the server has closed the alert.
  ///
  /// In en, this message translates to:
  /// **'You\'re marked as safe'**
  String get sosSafeTitle;

  /// P-12: body once the server has closed the alert.
  ///
  /// In en, this message translates to:
  /// **'Our team knows you\'re safe and your alert is closed. If we texted your emergency contacts, we\'ve told them too.'**
  String get sosSafeBody;

  /// P-12: I'm safe now failed for lack of connection; it is queued.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t reach our team, so your alert is still open. We\'ll keep trying to tell them you\'re safe.'**
  String get sosSafeQueued;

  /// P-12: the server refused I'm safe now.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t close your alert, so our team may still contact you. Try again.'**
  String get sosSafeRefused;

  /// P-12: sends I'm safe now again.
  ///
  /// In en, this message translates to:
  /// **'Tell them again'**
  String get sosSafeRetry;

  /// P-12: leaves the screen once the alert is closed.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get sosSafeDone;

  /// P-13 header.
  ///
  /// In en, this message translates to:
  /// **'Report an issue'**
  String get reportTitle;

  /// Small label above the category list, showing which booking.
  ///
  /// In en, this message translates to:
  /// **'About booking {reference}'**
  String reportBookingContext(String reference);

  /// Label above the category chips.
  ///
  /// In en, this message translates to:
  /// **'What\'s the issue?'**
  String get reportCategoryLabel;

  /// Report category chip.
  ///
  /// In en, this message translates to:
  /// **'Accident'**
  String get reportCategoryAccident;

  /// Report category chip.
  ///
  /// In en, this message translates to:
  /// **'Breakdown'**
  String get reportCategoryBreakdown;

  /// Report category chip.
  ///
  /// In en, this message translates to:
  /// **'Delay'**
  String get reportCategoryDelay;

  /// Report category chip.
  ///
  /// In en, this message translates to:
  /// **'Safety concern'**
  String get reportCategorySafety;

  /// Report category chip.
  ///
  /// In en, this message translates to:
  /// **'Passenger issue'**
  String get reportCategoryPassenger;

  /// Report category chip.
  ///
  /// In en, this message translates to:
  /// **'Road hazard'**
  String get reportCategoryRoadHazard;

  /// Report category chip; default.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get reportCategoryOther;

  /// Label above the description text field.
  ///
  /// In en, this message translates to:
  /// **'Describe what happened'**
  String get reportDescriptionLabel;

  /// Hint in the description field.
  ///
  /// In en, this message translates to:
  /// **'Tell us what happened (at least 10 characters).'**
  String get reportDescriptionHint;

  /// P-13 primary button.
  ///
  /// In en, this message translates to:
  /// **'Submit report'**
  String get reportSubmit;

  /// P-13 inline failure line.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t submit. Please try again.'**
  String get reportSubmitFailure;

  /// Snackbar after a successful report.
  ///
  /// In en, this message translates to:
  /// **'Report submitted. We\'ll review within 48 hours.'**
  String get reportSuccess;

  /// Title of the trip help screen and its row on Booking details.
  ///
  /// In en, this message translates to:
  /// **'Get help with this trip'**
  String get tripHelpTitle;

  /// Trip help: above the topics.
  ///
  /// In en, this message translates to:
  /// **'What do you need help with?'**
  String get tripHelpTopicLabel;

  /// Trip help topic.
  ///
  /// In en, this message translates to:
  /// **'Lost item'**
  String get tripHelpLostItem;

  /// Trip help topic: how the driver behaved.
  ///
  /// In en, this message translates to:
  /// **'Driver'**
  String get tripHelpDriver;

  /// Trip help topic: the vehicle's condition.
  ///
  /// In en, this message translates to:
  /// **'Vehicle'**
  String get tripHelpVehicle;

  /// Trip help topic.
  ///
  /// In en, this message translates to:
  /// **'Safety'**
  String get tripHelpSafety;

  /// Trip help topic.
  ///
  /// In en, this message translates to:
  /// **'Payment or refund'**
  String get tripHelpPayment;

  /// Trip help topic.
  ///
  /// In en, this message translates to:
  /// **'Something else'**
  String get tripHelpOther;

  /// Trip help, lost item.
  ///
  /// In en, this message translates to:
  /// **'Tell us what you left behind and where you were sitting. We\'ll ask the driver.'**
  String get tripHelpLostItemBody;

  /// Trip help: hint of the description for a lost item.
  ///
  /// In en, this message translates to:
  /// **'What did you lose, what does it look like, and where were you sitting?'**
  String get tripHelpLostItemHint;

  /// Trip help: note on the safety topic.
  ///
  /// In en, this message translates to:
  /// **'If you are in danger now, call 112 or use the SOS button.'**
  String get tripHelpSafetyBody;

  /// Trip help: submit button.
  ///
  /// In en, this message translates to:
  /// **'Send to TroSky support'**
  String get tripHelpSend;

  /// Trip help: confirmation, shown over My reports.
  ///
  /// In en, this message translates to:
  /// **'Sent. We\'ll reply here and in your notifications.'**
  String get tripHelpSent;

  /// Title of the list of reports, and its Profile row.
  ///
  /// In en, this message translates to:
  /// **'My reports'**
  String get myReportsTitle;

  /// My reports, empty.
  ///
  /// In en, this message translates to:
  /// **'No reports yet'**
  String get myReportsEmptyTitle;

  /// My reports, empty.
  ///
  /// In en, this message translates to:
  /// **'To report a problem with a trip, open it in Trips and tap Get help with this trip.'**
  String get myReportsEmptyBody;

  /// My reports and one report: loading failed.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t load this'**
  String get myReportsLoadError;

  /// My reports: loads the next page.
  ///
  /// In en, this message translates to:
  /// **'Show more'**
  String get myReportsMore;

  /// My reports: the next page failed.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t load more. Try again.'**
  String get myReportsMoreError;

  /// Status of a report support hasn't opened yet.
  ///
  /// In en, this message translates to:
  /// **'Sent'**
  String get reportStatusOpen;

  /// Status of a report support is working on.
  ///
  /// In en, this message translates to:
  /// **'In review'**
  String get reportStatusInReview;

  /// Status of a report support resolved.
  ///
  /// In en, this message translates to:
  /// **'Resolved'**
  String get reportStatusResolved;

  /// Status of a report support closed without action.
  ///
  /// In en, this message translates to:
  /// **'Closed'**
  String get reportStatusClosed;

  /// Title of one report.
  ///
  /// In en, this message translates to:
  /// **'Report'**
  String get reportDetailsTitle;

  /// One report: the card with support's messages.
  ///
  /// In en, this message translates to:
  /// **'TROSKY SUPPORT'**
  String get reportDetailsReplies;

  /// One report: support hasn't written yet.
  ///
  /// In en, this message translates to:
  /// **'No reply yet. We\'ll notify you when we answer.'**
  String get reportDetailsNoReplies;

  /// One report: closed without a message.
  ///
  /// In en, this message translates to:
  /// **'This report is closed.'**
  String get reportDetailsClosedNoReply;

  /// One report: its messages failed to load.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t load the replies. Pull down to try again.'**
  String get reportDetailsRepliesError;

  /// One report: heads a message the person wrote.
  ///
  /// In en, this message translates to:
  /// **'You'**
  String get reportReplyYou;

  /// One report: heads a message support wrote.
  ///
  /// In en, this message translates to:
  /// **'TroSky support'**
  String get reportReplySupport;

  /// One report: label of the reply box.
  ///
  /// In en, this message translates to:
  /// **'Reply to support'**
  String get reportReplyLabel;

  /// One report: hint in the reply box.
  ///
  /// In en, this message translates to:
  /// **'Add a detail or answer our question'**
  String get reportReplyHint;

  /// One report: above the reply box of a resolved report.
  ///
  /// In en, this message translates to:
  /// **'Not solved yet? Write back and we\'ll open this report again.'**
  String get reportReplyReopens;

  /// One report: sends the reply.
  ///
  /// In en, this message translates to:
  /// **'Send reply'**
  String get reportReplySend;

  /// One report: the reply failed to send.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t send your reply. Try again.'**
  String get reportReplyFailed;

  /// One report: support closed it meanwhile, or it was dismissed.
  ///
  /// In en, this message translates to:
  /// **'This report is closed, so it takes no more replies. For something new, send a new report.'**
  String get reportReplyClosed;

  /// Rate: the backend already has a rating.
  ///
  /// In en, this message translates to:
  /// **'You\'ve already rated this trip.'**
  String get rateAlready;

  /// Rate: above the four detail rows.
  ///
  /// In en, this message translates to:
  /// **'Rate the details (optional)'**
  String get rateDetailsLabel;

  /// Rate detail.
  ///
  /// In en, this message translates to:
  /// **'Safety'**
  String get rateDetailSafety;

  /// Rate detail.
  ///
  /// In en, this message translates to:
  /// **'Cleanliness'**
  String get rateDetailCleanliness;

  /// Rate detail: professionalism.
  ///
  /// In en, this message translates to:
  /// **'Driver'**
  String get rateDetailDriver;

  /// Rate detail.
  ///
  /// In en, this message translates to:
  /// **'On time'**
  String get rateDetailOnTime;

  /// Booking details: card with Book again, Share receipt and help.
  ///
  /// In en, this message translates to:
  /// **'MORE'**
  String get bookingMoreTitle;

  /// Booking details: searches the same journey.
  ///
  /// In en, this message translates to:
  /// **'Book this trip again'**
  String get bookingBookAgain;

  /// Booking details: shares the booking as text.
  ///
  /// In en, this message translates to:
  /// **'Share receipt'**
  String get bookingShareReceipt;

  /// Last line of a shared receipt.
  ///
  /// In en, this message translates to:
  /// **'Summary from the TroSky app. Not a tax invoice.'**
  String get receiptFooter;

  /// How a booking was paid, on a shared receipt.
  ///
  /// In en, this message translates to:
  /// **'Card'**
  String get receiptCard;

  /// First line of a shared receipt.
  ///
  /// In en, this message translates to:
  /// **'TroSky receipt {reference}'**
  String receiptHeading(String reference);

  /// Shared receipt.
  ///
  /// In en, this message translates to:
  /// **'Vehicle: {plate}'**
  String receiptVehicle(String plate);

  /// Shared receipt.
  ///
  /// In en, this message translates to:
  /// **'{seats, plural, one{Fare, 1 seat: {amount}} other{Fare, {seats} seats: {amount}}}'**
  String receiptFare(int seats, String amount);

  /// Shared receipt.
  ///
  /// In en, this message translates to:
  /// **'Service fee: {amount}'**
  String receiptFee(String amount);

  /// Shared receipt.
  ///
  /// In en, this message translates to:
  /// **'Total: {amount}'**
  String receiptTotal(String amount);

  /// Shared receipt.
  ///
  /// In en, this message translates to:
  /// **'Paid with {method}, {when}'**
  String receiptPaid(String method, String when);

  /// P-14 header.
  ///
  /// In en, this message translates to:
  /// **'Rate your trip'**
  String get rateTitle;

  /// Fallback when the driver's name isn't known.
  ///
  /// In en, this message translates to:
  /// **'Your driver'**
  String get rateDriverFallback;

  /// Fallback for the route line.
  ///
  /// In en, this message translates to:
  /// **'Your trip'**
  String get rateRouteFallback;

  /// Accessibility label for the current star count.
  ///
  /// In en, this message translates to:
  /// **'{stars} of 5 stars'**
  String rateStarsSemantic(int stars);

  /// Tooltip on each star in the picker.
  ///
  /// In en, this message translates to:
  /// **'{star} stars'**
  String rateStarTooltip(int star);

  /// P-14 comment field hint.
  ///
  /// In en, this message translates to:
  /// **'Add a comment (optional)'**
  String get rateCommentHint;

  /// P-14 primary button.
  ///
  /// In en, this message translates to:
  /// **'Submit rating'**
  String get rateSubmit;

  /// P-14 inline failure line.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t submit. Please try again.'**
  String get rateSubmitFailure;

  /// Snackbar after a successful rating.
  ///
  /// In en, this message translates to:
  /// **'Thanks for rating your trip.'**
  String get rateThanks;

  /// Trips tab banner title for an unrated completed booking.
  ///
  /// In en, this message translates to:
  /// **'Rate your last trip'**
  String get rateBannerTitle;

  /// Trips tab banner CTA.
  ///
  /// In en, this message translates to:
  /// **'Rate'**
  String get rateBannerAction;

  /// Tester menu action to open the SOS screen off-trip.
  ///
  /// In en, this message translates to:
  /// **'Open P-12 Emergency'**
  String get testerMenuEmergency;

  /// P-21 header fallback when the user has no name.
  ///
  /// In en, this message translates to:
  /// **'Passenger'**
  String get profileAnonymousName;

  /// Pill on a verified email or phone.
  ///
  /// In en, this message translates to:
  /// **'Verified'**
  String get profileVerified;

  /// Pill on an unverified email or phone.
  ///
  /// In en, this message translates to:
  /// **'Unverified'**
  String get profileUnverified;

  /// P-21 section header.
  ///
  /// In en, this message translates to:
  /// **'ACCOUNT'**
  String get profileSectionAccount;

  /// P-21 section header.
  ///
  /// In en, this message translates to:
  /// **'PREFERENCES'**
  String get profileSectionPreferences;

  /// P-21 section header.
  ///
  /// In en, this message translates to:
  /// **'PAYMENTS'**
  String get profileSectionPayments;

  /// P-21 section header.
  ///
  /// In en, this message translates to:
  /// **'SUPPORT'**
  String get profileSectionSupport;

  /// P-21 row to P-22.
  ///
  /// In en, this message translates to:
  /// **'Personal information'**
  String get profileRowPersonalInfo;

  /// P-21 row to P-23 (coming soon).
  ///
  /// In en, this message translates to:
  /// **'Change password'**
  String get profileRowChangePassword;

  /// P-21 row to P-24 (coming soon).
  ///
  /// In en, this message translates to:
  /// **'Change email'**
  String get profileRowChangeEmail;

  /// P-21 row.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get profileRowNotifications;

  /// P-21 row.
  ///
  /// In en, this message translates to:
  /// **'Favourite routes'**
  String get profileRowFavourites;

  /// P-21 row.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get profileRowLanguage;

  /// P-21 row (deep-links to Wallet).
  ///
  /// In en, this message translates to:
  /// **'Payment methods'**
  String get profileRowPaymentMethods;

  /// P-21 row (deep-links to Wallet).
  ///
  /// In en, this message translates to:
  /// **'Transactions'**
  String get profileRowTransactions;

  /// P-21 row.
  ///
  /// In en, this message translates to:
  /// **'Help centre'**
  String get profileRowHelpCentre;

  /// P-21 row.
  ///
  /// In en, this message translates to:
  /// **'Report a problem'**
  String get profileRowReportProblem;

  /// P-21 row.
  ///
  /// In en, this message translates to:
  /// **'About TroSky'**
  String get profileRowAbout;

  /// Subtitle on unwired P-21 rows (retained for compatibility; all passenger-side uses retired in step 21/B2).
  ///
  /// In en, this message translates to:
  /// **'Coming soon'**
  String get profileComingSoon;

  /// Subtitle on P-21 rows whose backend endpoint isn't shipped yet. Retained for compatibility; passenger-side uses removed in step 21/B4 when change-password + change-email went live.
  ///
  /// In en, this message translates to:
  /// **'Coming with the next backend release'**
  String get profileNextBackendRelease;

  /// P-23 AppBar title.
  ///
  /// In en, this message translates to:
  /// **'Change password'**
  String get changePasswordTitle;

  /// P-23 lead.
  ///
  /// In en, this message translates to:
  /// **'Enter your current password, then choose a new one.'**
  String get changePasswordIntro;

  /// P-23 field label.
  ///
  /// In en, this message translates to:
  /// **'Current password'**
  String get changePasswordCurrentLabel;

  /// P-23 field label.
  ///
  /// In en, this message translates to:
  /// **'New password'**
  String get changePasswordNewLabel;

  /// P-23 field label.
  ///
  /// In en, this message translates to:
  /// **'Confirm new password'**
  String get changePasswordConfirmLabel;

  /// P-23 — label on the obscured/show-password toggle.
  ///
  /// In en, this message translates to:
  /// **'Show password'**
  String get changePasswordRevealShow;

  /// P-23 — label on the revealed/hide-password toggle.
  ///
  /// In en, this message translates to:
  /// **'Hide password'**
  String get changePasswordRevealHide;

  /// P-23 — Semantics label announced for an obscured password field.
  ///
  /// In en, this message translates to:
  /// **'Password, hidden'**
  String get changePasswordObscuredSemantics;

  /// P-23 strength label.
  ///
  /// In en, this message translates to:
  /// **'Weak'**
  String get changePasswordStrengthWeak;

  /// P-23 strength label.
  ///
  /// In en, this message translates to:
  /// **'Fair'**
  String get changePasswordStrengthFair;

  /// P-23 strength label.
  ///
  /// In en, this message translates to:
  /// **'Good'**
  String get changePasswordStrengthGood;

  /// P-23 strength label.
  ///
  /// In en, this message translates to:
  /// **'Strong'**
  String get changePasswordStrengthStrong;

  /// P-23 helper under the New field.
  ///
  /// In en, this message translates to:
  /// **'At least 8 characters, with letters and digits.'**
  String get changePasswordRule;

  /// P-23 inline error when Confirm != New.
  ///
  /// In en, this message translates to:
  /// **'The two passwords don\'t match.'**
  String get changePasswordMismatch;

  /// P-23 inline error on Current for 401 INVALID_CREDENTIALS.
  ///
  /// In en, this message translates to:
  /// **'That password doesn\'t match our records.'**
  String get changePasswordWrongCurrent;

  /// P-23 inline error on New for 409 PASSWORD_UNCHANGED (and client pre-check).
  ///
  /// In en, this message translates to:
  /// **'New password must differ from your current one.'**
  String get changePasswordSameAsCurrent;

  /// P-23 inline error for 409 PASSWORD_POLICY_VIOLATION.
  ///
  /// In en, this message translates to:
  /// **'That password doesn\'t meet the policy. Try a longer one with letters and digits.'**
  String get changePasswordTooWeak;

  /// P-23 banner for 429.
  ///
  /// In en, this message translates to:
  /// **'Too many attempts. Try again in a minute.'**
  String get changePasswordRateLimited;

  /// P-23 banner for 429 when Retry-After was given.
  ///
  /// In en, this message translates to:
  /// **'Too many attempts. Try again in {seconds}s.'**
  String changePasswordRateLimitedWithSeconds(int seconds);

  /// P-23 banner for 5xx / unexpected.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t change your password. Please try again.'**
  String get changePasswordServerError;

  /// P-23 banner for network failure.
  ///
  /// In en, this message translates to:
  /// **'You\'re offline. Reconnect to change your password.'**
  String get changePasswordOffline;

  /// P-23 primary button.
  ///
  /// In en, this message translates to:
  /// **'Change password'**
  String get changePasswordCta;

  /// P-23 success toast.
  ///
  /// In en, this message translates to:
  /// **'Password changed'**
  String get changePasswordSuccess;

  /// P-24a AppBar title.
  ///
  /// In en, this message translates to:
  /// **'Change email'**
  String get changeEmailRequestTitle;

  /// P-24a read-only current email label.
  ///
  /// In en, this message translates to:
  /// **'Current email'**
  String get changeEmailCurrentLabel;

  /// P-24a — shown when the account has no email yet.
  ///
  /// In en, this message translates to:
  /// **'No email on file'**
  String get changeEmailCurrentNone;

  /// P-24a new email field label.
  ///
  /// In en, this message translates to:
  /// **'New email'**
  String get changeEmailNewLabel;

  /// P-24a confirm-with-password field label.
  ///
  /// In en, this message translates to:
  /// **'Current password'**
  String get changeEmailPasswordLabel;

  /// P-24a inline error for invalid email.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid email address.'**
  String get changeEmailInvalid;

  /// P-24a inline error for 409 EMAIL_UNCHANGED (and client pre-check).
  ///
  /// In en, this message translates to:
  /// **'New email must differ from your current one.'**
  String get changeEmailSameAsCurrent;

  /// P-24a inline error for 409 EMAIL_ALREADY_REGISTERED.
  ///
  /// In en, this message translates to:
  /// **'This email is already linked to another TroSky account.'**
  String get changeEmailAlreadyInUse;

  /// P-24a inline error for 422 EMAIL_DOMAIN_NOT_ALLOWED.
  ///
  /// In en, this message translates to:
  /// **'Emails from that provider aren\'t supported yet.'**
  String get changeEmailDomainNotAllowed;

  /// P-24a inline error for 401 INVALID_CREDENTIALS.
  ///
  /// In en, this message translates to:
  /// **'That password doesn\'t match our records.'**
  String get changeEmailWrongPassword;

  /// P-24a/b banner for 429.
  ///
  /// In en, this message translates to:
  /// **'Too many attempts. Try again in a minute.'**
  String get changeEmailRateLimited;

  /// P-24a/b banner for 429 with Retry-After.
  ///
  /// In en, this message translates to:
  /// **'Too many attempts. Try again in {seconds}s.'**
  String changeEmailRateLimitedWithSeconds(int seconds);

  /// P-24a banner for 5xx / unexpected.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t start the email change. Please try again.'**
  String get changeEmailServerError;

  /// P-24a banner for network failure.
  ///
  /// In en, this message translates to:
  /// **'You\'re offline. Reconnect to change your email.'**
  String get changeEmailOffline;

  /// P-24a primary button.
  ///
  /// In en, this message translates to:
  /// **'Send verification code'**
  String get changeEmailRequestCta;

  /// P-24a lead.
  ///
  /// In en, this message translates to:
  /// **'We\'ll email a 6-digit code to your new address to confirm it\'s yours.'**
  String get changeEmailRequestIntro;

  /// P-24b AppBar title.
  ///
  /// In en, this message translates to:
  /// **'Verify your new email'**
  String get changeEmailVerifyTitle;

  /// P-24b sub-head, with the masked new email.
  ///
  /// In en, this message translates to:
  /// **'We sent a 6-digit code to {masked}.'**
  String changeEmailVerifySentTo(String masked);

  /// P-24b helper under the code field.
  ///
  /// In en, this message translates to:
  /// **'You can paste the code from your email.'**
  String get changeEmailVerifyPasteHint;

  /// P-24b code field label.
  ///
  /// In en, this message translates to:
  /// **'6-digit code'**
  String get changeEmailVerifyCodeLabel;

  /// P-24b — Semantics label for one digit slot in the code field.
  ///
  /// In en, this message translates to:
  /// **'6 digit code, digit {position} of 6'**
  String changeEmailVerifyCodeSemantics(int position);

  /// P-24b resend button.
  ///
  /// In en, this message translates to:
  /// **'Resend code'**
  String get changeEmailVerifyResend;

  /// P-24b resend cooldown label.
  ///
  /// In en, this message translates to:
  /// **'Resend in {seconds}s'**
  String changeEmailVerifyResendIn(int seconds);

  /// P-24b primary button.
  ///
  /// In en, this message translates to:
  /// **'Confirm new email'**
  String get changeEmailVerifyCta;

  /// P-24b inline error for 400/401 wrong code.
  ///
  /// In en, this message translates to:
  /// **'That code doesn\'t match. Check your email and try again.'**
  String get changeEmailVerifyWrongCode;

  /// P-24b inline error for 410 / expired-OTP.
  ///
  /// In en, this message translates to:
  /// **'That code expired. Tap Resend.'**
  String get changeEmailVerifyExpired;

  /// P-24b banner for OTP_ATTEMPTS_EXCEEDED.
  ///
  /// In en, this message translates to:
  /// **'Too many wrong codes. Resend a new one in a minute.'**
  String get changeEmailVerifyTooManyAttempts;

  /// P-24b banner for 5xx / unexpected.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t confirm the change. Please try again.'**
  String get changeEmailVerifyServerError;

  /// P-24b banner for network failure.
  ///
  /// In en, this message translates to:
  /// **'You\'re offline. Reconnect to confirm your email.'**
  String get changeEmailVerifyOffline;

  /// P-24b success toast (shown on P-22).
  ///
  /// In en, this message translates to:
  /// **'Email updated'**
  String get changeEmailVerifySuccess;

  /// P-22 — muted sub-line under the current email when a change is awaiting confirmation on THIS device. Server-side pending state isn't surfaced yet (no pending_email on /users/me), so this only reflects a change started here.
  ///
  /// In en, this message translates to:
  /// **'Change to {masked} is pending verification.'**
  String piiEmailPending(String masked);

  /// P-22 — overflow menu header on the email pending sub-line.
  ///
  /// In en, this message translates to:
  /// **'Pending email change'**
  String get piiEmailPendingMenu;

  /// P-22 — overflow option to jump back to P-24b.
  ///
  /// In en, this message translates to:
  /// **'Continue verification'**
  String get piiEmailPendingContinue;

  /// P-22 — overflow option to drop the pending state.
  ///
  /// In en, this message translates to:
  /// **'Cancel email change'**
  String get piiEmailPendingCancel;

  /// P-22 — snackbar after cancelling a pending change locally.
  ///
  /// In en, this message translates to:
  /// **'Pending change cleared from this device. You can start a new change at any time.'**
  String get piiEmailPendingCleared;

  /// Profile row and sheet title: light or dark (decision 85).
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get appearanceTitle;

  /// Appearance sheet: follow the phone's light or dark setting.
  ///
  /// In en, this message translates to:
  /// **'Same as my phone'**
  String get appearanceSystem;

  /// Appearance sheet: always light.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get appearanceLight;

  /// Appearance sheet: always dark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get appearanceDark;

  /// Screen reader label for a favourite route; route is its name or 'A → B'.
  ///
  /// In en, this message translates to:
  /// **'Favourite route, {route}'**
  String favouriteRouteSemantics(String route);

  /// P-28 Language screen app-bar title.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get languageTitle;

  /// P-28 — current locale name.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get languageEnglishName;

  /// P-28 — current locale code.
  ///
  /// In en, this message translates to:
  /// **'en_GH'**
  String get languageEnglishCode;

  /// P-28 — pill on the active row.
  ///
  /// In en, this message translates to:
  /// **'Current'**
  String get languageCurrentPill;

  /// P-28 — muted line under the current-language row.
  ///
  /// In en, this message translates to:
  /// **'More languages coming soon.'**
  String get languageMoreComingSoon;

  /// P-28 — Semantics label on the active-language row.
  ///
  /// In en, this message translates to:
  /// **'Current language: English'**
  String get languageCurrentSemantics;

  /// P-29 About screen app-bar title.
  ///
  /// In en, this message translates to:
  /// **'About TroSky'**
  String get aboutTitle;

  /// P-29 — short tagline.
  ///
  /// In en, this message translates to:
  /// **'Ghanaian shared transport, one tap away.'**
  String get aboutTagline;

  /// P-29 — label next to the version number.
  ///
  /// In en, this message translates to:
  /// **'App version'**
  String get aboutVersionLabel;

  /// P-29 — row label.
  ///
  /// In en, this message translates to:
  /// **'Terms of service'**
  String get aboutTerms;

  /// P-29 — row label.
  ///
  /// In en, this message translates to:
  /// **'Privacy policy'**
  String get aboutPrivacy;

  /// P-29 — row label.
  ///
  /// In en, this message translates to:
  /// **'Open-source licenses'**
  String get aboutLicenses;

  /// P-26 empty-state primary button; opens Search.
  ///
  /// In en, this message translates to:
  /// **'Add a favourite route'**
  String get favouritesEmptyAddCta;

  /// P-21 danger-zone sign-out button.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get profileSignOut;

  /// Sign-out confirmation cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get profileSignOutCancel;

  /// Sign-out confirmation title.
  ///
  /// In en, this message translates to:
  /// **'Sign out of TroSky?'**
  String get profileSignOutConfirmTitle;

  /// Sign-out confirmation body.
  ///
  /// In en, this message translates to:
  /// **'You can sign back in any time with your phone or email.'**
  String get profileSignOutConfirmBody;

  /// P-21 danger-zone delete button.
  ///
  /// In en, this message translates to:
  /// **'Delete account'**
  String get profileDeleteAccount;

  /// P-22 AppBar title.
  ///
  /// In en, this message translates to:
  /// **'Personal information'**
  String get piiTitle;

  /// P-22 name field label.
  ///
  /// In en, this message translates to:
  /// **'Full name'**
  String get piiNameLabel;

  /// P-22 email read-only label.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get piiEmailLabel;

  /// P-22 phone read-only label.
  ///
  /// In en, this message translates to:
  /// **'Phone'**
  String get piiPhoneLabel;

  /// P-22 avatar read-only label.
  ///
  /// In en, this message translates to:
  /// **'Avatar'**
  String get piiAvatarLabel;

  /// P-22 empty-field value.
  ///
  /// In en, this message translates to:
  /// **'Not set'**
  String get piiNotSet;

  /// P-22 primary button.
  ///
  /// In en, this message translates to:
  /// **'Save changes'**
  String get piiSave;

  /// P-22 success snackbar.
  ///
  /// In en, this message translates to:
  /// **'Saved.'**
  String get piiEditSaved;

  /// P-22 inline failure.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t save. Please try again.'**
  String get piiEditFailure;

  /// P-25 AppBar title.
  ///
  /// In en, this message translates to:
  /// **'Delete account'**
  String get deleteAccountTitle;

  /// P-25 big red headline.
  ///
  /// In en, this message translates to:
  /// **'Deleting your account is permanent.'**
  String get deleteAccountWarning;

  /// P-25 explainer.
  ///
  /// In en, this message translates to:
  /// **'This signs you out everywhere and removes your profile from TroSky. Data-retention rules may keep anonymised trip records for accounting.'**
  String get deleteAccountBody;

  /// P-25: warning when the wallet isn't empty.
  ///
  /// In en, this message translates to:
  /// **'Your wallet still has {amount}. Spend it or ask support for it first: you can\'t reach it once your account is deleted.'**
  String deleteAccountBalanceNote(String amount);

  /// P-25: warning when bookings are still open.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{You have a trip coming up. Cancel it first if you won\'t take it.} other{You have {count} trips coming up. Cancel them first if you won\'t take them.}}'**
  String deleteAccountTripsNote(int count);

  /// S-02: link under the button, to Sign in.
  ///
  /// In en, this message translates to:
  /// **'Already have an account? Sign in'**
  String get onboardingHaveAccount;

  /// Under Create account, above the links to both pages.
  ///
  /// In en, this message translates to:
  /// **'By creating an account, you agree to TroSky\'s terms and privacy policy.'**
  String get signUpLegalIntro;

  /// Loads the next page of notifications or wallet transactions.
  ///
  /// In en, this message translates to:
  /// **'Show more'**
  String get pagedShowMore;

  /// The next page of a list failed to load.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load more.'**
  String get pagedMoreFailed;

  /// P-25 scope section title.
  ///
  /// In en, this message translates to:
  /// **'What gets deleted:'**
  String get deleteAccountScopeTitle;

  /// P-25 bullet list of deleted data.
  ///
  /// In en, this message translates to:
  /// **'• Your profile, name and contact details.\n• Saved payment methods.\n• Favourite routes and preferences.\n• Local tickets and cached data.'**
  String get deleteAccountScopeBullets;

  /// P-25 instruction.
  ///
  /// In en, this message translates to:
  /// **'To confirm, type DELETE below and enter your password.'**
  String get deleteAccountConfirmInstruction;

  /// P-25 type-to-confirm label.
  ///
  /// In en, this message translates to:
  /// **'Type DELETE'**
  String get deleteAccountConfirmLabel;

  /// P-25 password label.
  ///
  /// In en, this message translates to:
  /// **'Current password'**
  String get deleteAccountPasswordLabel;

  /// P-25 destructive CTA.
  ///
  /// In en, this message translates to:
  /// **'Delete my account'**
  String get deleteAccountCta;

  /// P-25: the server refused because the driver's wallet isn't empty.
  ///
  /// In en, this message translates to:
  /// **'You still have driver earnings, or a withdrawal on its way. Withdraw them first, or ask the TroSky team.'**
  String get deleteAccountDriverBalance;

  /// P-25: the server refused because the driver has a trip in hand.
  ///
  /// In en, this message translates to:
  /// **'You\'re on a trip, or have accepted one. Finish it and check that every passenger has got off, or ask the TroSky team to give it to another driver.'**
  String get deleteAccountDriverTrip;

  /// P-25 inline failure.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t delete. Please try again.'**
  String get deleteAccountFailure;

  /// S-09a title.
  ///
  /// In en, this message translates to:
  /// **'Reset password'**
  String get resetRequestTitle;

  /// S-09a instruction.
  ///
  /// In en, this message translates to:
  /// **'Enter your phone number or email. If an account exists, we\'ll send a 6-digit code.'**
  String get resetRequestInstruction;

  /// S-09a identifier field label.
  ///
  /// In en, this message translates to:
  /// **'Phone or email'**
  String get resetIdentifierLabel;

  /// S-09a primary button.
  ///
  /// In en, this message translates to:
  /// **'Send code'**
  String get resetRequestCta;

  /// S-09a neutral confirmation (same text for known + unknown).
  ///
  /// In en, this message translates to:
  /// **'If an account exists for this, we\'ve sent a code with instructions.'**
  String get resetRequestNeutralConfirmation;

  /// S-09a link to S-09b.
  ///
  /// In en, this message translates to:
  /// **'I have a code →'**
  String get resetIHaveACode;

  /// S-09b title.
  ///
  /// In en, this message translates to:
  /// **'New password'**
  String get resetNewTitle;

  /// S-09b code field label.
  ///
  /// In en, this message translates to:
  /// **'6-digit code'**
  String get resetCodeLabel;

  /// S-09b new password field label.
  ///
  /// In en, this message translates to:
  /// **'New password'**
  String get resetNewPasswordLabel;

  /// S-09b confirm password field label.
  ///
  /// In en, this message translates to:
  /// **'Confirm new password'**
  String get resetConfirmPasswordLabel;

  /// S-09b primary button.
  ///
  /// In en, this message translates to:
  /// **'Set new password'**
  String get resetNewCta;

  /// S-09b inline failure.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t reset. Check the code and try again.'**
  String get resetFailure;

  /// S-09b success snackbar.
  ///
  /// In en, this message translates to:
  /// **'Password changed. Please sign in again.'**
  String get resetSuccess;

  /// Sign-in link to S-09a.
  ///
  /// In en, this message translates to:
  /// **'Reset password'**
  String get signInResetPassword;

  /// P-20 AppBar title.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get notifTitle;

  /// P-20 tab.
  ///
  /// In en, this message translates to:
  /// **'Inbox'**
  String get notifTabInbox;

  /// P-20 tab.
  ///
  /// In en, this message translates to:
  /// **'Preferences'**
  String get notifTabPrefs;

  /// P-20 empty state.
  ///
  /// In en, this message translates to:
  /// **'No notifications yet.'**
  String get notifEmpty;

  /// P-20 AppBar action.
  ///
  /// In en, this message translates to:
  /// **'Mark all read'**
  String get notifMarkAllRead;

  /// Toast when a notification has no matching route.
  ///
  /// In en, this message translates to:
  /// **'Opening…'**
  String get notifOpeningToast;

  /// Notification category label.
  ///
  /// In en, this message translates to:
  /// **'Bookings & payments'**
  String get notifCategoryTransactional;

  /// Notification category label.
  ///
  /// In en, this message translates to:
  /// **'Safety'**
  String get notifCategorySafety;

  /// Notification category label.
  ///
  /// In en, this message translates to:
  /// **'Promotions'**
  String get notifCategoryPromotional;

  /// Preferences banner explaining the channel-level shape. Retained for backward compatibility; removed from the Preferences tab in step 21/close-stubs-C once category toggles landed.
  ///
  /// In en, this message translates to:
  /// **'Per-category toggles are coming. For now, choose which channels we use.'**
  String get notifPrefsBannerChannelOnly;

  /// Notifications > Preferences: card shown when the phone's permission is off.
  ///
  /// In en, this message translates to:
  /// **'This phone is blocking our notifications'**
  String get notifOffTitle;

  /// Body of the notifications-off card, before asking.
  ///
  /// In en, this message translates to:
  /// **'Turn them on to hear when your driver answers and when your trip changes.'**
  String get notifOffBody;

  /// Body of the notifications-off card once the phone refused.
  ///
  /// In en, this message translates to:
  /// **'To turn them on, open your phone\'s settings for TroSky, then Notifications.'**
  String get notifOffSettingsBody;

  /// Button that shows the system prompt.
  ///
  /// In en, this message translates to:
  /// **'Turn on notifications'**
  String get notifOffTurnOn;

  /// Button that opens the phone's settings for the app.
  ///
  /// In en, this message translates to:
  /// **'Open phone settings'**
  String get notifOffOpenSettings;

  /// Preferences — section header for push/SMS/email/promos.
  ///
  /// In en, this message translates to:
  /// **'CHANNELS'**
  String get notifPrefsChannelsHeader;

  /// Preferences — section header for topic toggles.
  ///
  /// In en, this message translates to:
  /// **'CATEGORIES'**
  String get notifPrefsCategoriesHeader;

  /// Prefs channel description.
  ///
  /// In en, this message translates to:
  /// **'Lock-screen and heads-up alerts.'**
  String get notifPrefsPushEnabledDesc;

  /// Prefs channel description.
  ///
  /// In en, this message translates to:
  /// **'Text messages to your phone number.'**
  String get notifPrefsSmsEnabledDesc;

  /// Prefs channel description.
  ///
  /// In en, this message translates to:
  /// **'Messages to your email address.'**
  String get notifPrefsEmailEnabledDesc;

  /// Category toggle label.
  ///
  /// In en, this message translates to:
  /// **'Bookings & trips'**
  String get notifPrefsBookingUpdates;

  /// Category toggle description.
  ///
  /// In en, this message translates to:
  /// **'Updates about your bookings and trips.'**
  String get notifPrefsBookingUpdatesDesc;

  /// Category toggle label.
  ///
  /// In en, this message translates to:
  /// **'Payments'**
  String get notifPrefsPayment;

  /// Category toggle description.
  ///
  /// In en, this message translates to:
  /// **'Payments, refunds, top-ups and payouts.'**
  String get notifPrefsPaymentDesc;

  /// Category toggle label.
  ///
  /// In en, this message translates to:
  /// **'Promotions'**
  String get notifPrefsPromotions;

  /// Category toggle description.
  ///
  /// In en, this message translates to:
  /// **'Offers and news. Off until you turn it on.'**
  String get notifPrefsPromotionsDesc;

  /// Always-on category label.
  ///
  /// In en, this message translates to:
  /// **'Safety'**
  String get notifPrefsSafety;

  /// Always-on description under Safety.
  ///
  /// In en, this message translates to:
  /// **'SOS and trip emergencies. Always on.'**
  String get notifPrefsSafetyAlwaysOn;

  /// Always-on category label.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get notifPrefsAccount;

  /// Always-on description under Account.
  ///
  /// In en, this message translates to:
  /// **'Password or email changes, documents, support replies. Always on.'**
  String get notifPrefsAccountAlwaysOn;

  /// Screen reader: a notification category that is always on.
  ///
  /// In en, this message translates to:
  /// **'{label}, on, cannot be turned off'**
  String notifPrefsAlwaysOnSemantics(String label);

  /// Screen reader: a notification category that is switched on.
  ///
  /// In en, this message translates to:
  /// **'{label}, enabled'**
  String notifPrefsOnSemantics(String label);

  /// Screen reader: a notification category that is switched off.
  ///
  /// In en, this message translates to:
  /// **'{label}, disabled'**
  String notifPrefsOffSemantics(String label);

  /// Preference toggle.
  ///
  /// In en, this message translates to:
  /// **'Push notifications'**
  String get notifPrefsPushEnabled;

  /// Preference toggle.
  ///
  /// In en, this message translates to:
  /// **'SMS notifications'**
  String get notifPrefsSmsEnabled;

  /// Preference toggle.
  ///
  /// In en, this message translates to:
  /// **'Email notifications'**
  String get notifPrefsEmailEnabled;

  /// Toast when the toggle revert fires.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t save. Reverted.'**
  String get notifPrefsSaveFailed;

  /// Relative time: < 1 minute.
  ///
  /// In en, this message translates to:
  /// **'Just now'**
  String get notifTimeJustNow;

  /// Relative time: minutes.
  ///
  /// In en, this message translates to:
  /// **'{minutes}m ago'**
  String notifTimeMinutes(int minutes);

  /// Relative time: hours.
  ///
  /// In en, this message translates to:
  /// **'{hours}h ago'**
  String notifTimeHours(int hours);

  /// Relative time: yesterday.
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get notifTimeYesterday;

  /// P-26 AppBar title.
  ///
  /// In en, this message translates to:
  /// **'Favourites'**
  String get favouritesTitle;

  /// P-26 empty state.
  ///
  /// In en, this message translates to:
  /// **'Save routes you take often. Add one from Search.'**
  String get favouritesEmpty;

  /// P-26 helper line when empty.
  ///
  /// In en, this message translates to:
  /// **'To add: open Search → pick a route → tap the heart.'**
  String get favouritesHowToAdd;

  /// Each favourite-route row's main text.
  ///
  /// In en, this message translates to:
  /// **'{origin} → {destination}'**
  String favouriteRow(String origin, String destination);

  /// P-26 delete action.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get favouriteDelete;

  /// P-26 confirm sheet.
  ///
  /// In en, this message translates to:
  /// **'Remove this favourite?'**
  String get favouriteDeleteConfirmTitle;

  /// P-26 confirm sheet body.
  ///
  /// In en, this message translates to:
  /// **'You can add it again from Search.'**
  String get favouriteDeleteConfirmBody;

  /// P-26 failure.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t remove.'**
  String get favouriteDeleteFailed;

  /// P-26 — section header for Home/Work/Custom places.
  ///
  /// In en, this message translates to:
  /// **'PLACES'**
  String get favouritesPlacesHeader;

  /// P-26 — section header for the older favourite-routes list.
  ///
  /// In en, this message translates to:
  /// **'SAVED ROUTES'**
  String get favouritesRoutesHeader;

  /// Default label for the Home place.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get favouritePlaceHome;

  /// Default label for the Work place.
  ///
  /// In en, this message translates to:
  /// **'Work'**
  String get favouritePlaceWork;

  /// P-26 — affordance when the user hasn't set Home.
  ///
  /// In en, this message translates to:
  /// **'Add Home'**
  String get favouritePlaceAddHome;

  /// P-26 — affordance when the user hasn't set Work.
  ///
  /// In en, this message translates to:
  /// **'Add Work'**
  String get favouritePlaceAddWork;

  /// P-26 — FAB tooltip.
  ///
  /// In en, this message translates to:
  /// **'Add a place'**
  String get favouritePlaceAddFabTooltip;

  /// Add-place sheet title.
  ///
  /// In en, this message translates to:
  /// **'Add a place'**
  String get favouritePlaceAddTitle;

  /// Edit-place sheet title.
  ///
  /// In en, this message translates to:
  /// **'Edit place'**
  String get favouritePlaceEditTitle;

  /// Picker label for kind (home/work/custom).
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get favouritePlaceKindLabel;

  /// Kind value.
  ///
  /// In en, this message translates to:
  /// **'Custom'**
  String get favouritePlaceKindCustom;

  /// Picker field label for the place's name.
  ///
  /// In en, this message translates to:
  /// **'Label'**
  String get favouritePlaceLabelLabel;

  /// Picker field label for the destination stop.
  ///
  /// In en, this message translates to:
  /// **'Destination stop'**
  String get favouritePlaceStopLabel;

  /// Add-place sheet: the stop search found nothing. Places must be one of TroSky's stops.
  ///
  /// In en, this message translates to:
  /// **'No TroSky stop matches \"{query}\". Try another name, such as Madina or Circle.'**
  String favouritePlaceStopNoMatch(String query);

  /// Add-place sheet: a stop search is running.
  ///
  /// In en, this message translates to:
  /// **'Searching stops…'**
  String get favouritePlaceStopSearching;

  /// Add-place sheet: matches are shown but none is chosen yet, so Save is off.
  ///
  /// In en, this message translates to:
  /// **'Tap a stop in the list to choose it.'**
  String get favouritePlaceStopPick;

  /// Add-place sheet: the stop search failed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t search stops. Check your connection and type again.'**
  String get favouritePlaceStopSearchFailed;

  /// Add-place sheet primary button.
  ///
  /// In en, this message translates to:
  /// **'Save place'**
  String get favouritePlaceSaveCta;

  /// Overflow action on custom places.
  ///
  /// In en, this message translates to:
  /// **'Edit label'**
  String get favouritePlaceEditLabelAction;

  /// Overflow action on places.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get favouritePlaceDeleteAction;

  /// Place delete confirm title.
  ///
  /// In en, this message translates to:
  /// **'Remove this place?'**
  String get favouritePlaceDeleteConfirmTitle;

  /// Place delete confirm body.
  ///
  /// In en, this message translates to:
  /// **'You can add it again later.'**
  String get favouritePlaceDeleteConfirmBody;

  /// Place save failure.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t save. Please try again.'**
  String get favouritePlaceSaveFailed;

  /// Place delete failure.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t remove. Please try again.'**
  String get favouritePlaceDeleteFailed;

  /// Live tracking — share sheet title.
  ///
  /// In en, this message translates to:
  /// **'Share this trip'**
  String get trackTripShareSheetTitle;

  /// Live tracking — share sheet primary action.
  ///
  /// In en, this message translates to:
  /// **'Share live link'**
  String get trackTripShareMintCta;

  /// Live tracking — reused cached share link helper.
  ///
  /// In en, this message translates to:
  /// **'Using a link that expires {remaining}.'**
  String trackTripShareReuseHint(String remaining);

  /// Live tracking — revoke all active share links.
  ///
  /// In en, this message translates to:
  /// **'Stop sharing'**
  String get trackTripShareStopAction;

  /// Live tracking — revoke success toast.
  ///
  /// In en, this message translates to:
  /// **'Sharing stopped. Old links no longer work.'**
  String get trackTripShareStoppedToast;

  /// Live tracking — mint/revoke failure toast.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t share. Please try again.'**
  String get trackTripShareFailedToast;

  /// Semantics label on the Home bell button.
  ///
  /// In en, this message translates to:
  /// **'Notifications, {unread} unread'**
  String homeBellSemantics(int unread);

  /// Trips tab banner for an unrated completed booking.
  ///
  /// In en, this message translates to:
  /// **'Rate your trip with {driver}'**
  String rateBannerTitleWithDriver(String driver);

  /// Trips banner dismiss button semantics.
  ///
  /// In en, this message translates to:
  /// **'Dismiss'**
  String get rateBannerDismiss;

  /// Semantics for a favourite chip on Search.
  ///
  /// In en, this message translates to:
  /// **'Favourite, {label}'**
  String searchFavouriteChipSemantics(String label);

  /// Forced update screen title: this app version is no longer supported.
  ///
  /// In en, this message translates to:
  /// **'Update TroSky'**
  String get updateRequiredTitle;

  /// Forced update screen text, with an Update button below.
  ///
  /// In en, this message translates to:
  /// **'This version of TroSky is no longer supported. Update to keep booking and riding.'**
  String get updateRequiredBody;

  /// Forced update screen text when there is no store link.
  ///
  /// In en, this message translates to:
  /// **'This version of TroSky is no longer supported. Get the new version from your app store.'**
  String get updateRequiredNoLink;

  /// Forced update screen button: opens the store page.
  ///
  /// In en, this message translates to:
  /// **'Update'**
  String get updateRequiredAction;

  /// Crash screen title, shown when a screen fails to build or the app fails to start.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong'**
  String get crashTitle;

  /// Crash screen text under the title.
  ///
  /// In en, this message translates to:
  /// **'Sorry about that. Try again, and if it keeps happening, close TroSky and open it again.'**
  String get crashSubline;

  /// Crash screen button: starts the app again from the beginning.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get crashTryAgain;

  /// Driver screens.
  ///
  /// In en, this message translates to:
  /// **'Driver Dashboard'**
  String get driverDashboard;

  /// Driver screens.
  ///
  /// In en, this message translates to:
  /// **'Driver'**
  String get driverFallbackName;

  /// Driver screens.
  ///
  /// In en, this message translates to:
  /// **'Online'**
  String get driverOnline;

  /// Driver screens.
  ///
  /// In en, this message translates to:
  /// **'Offline'**
  String get driverOffline;

  /// Driver screens.
  ///
  /// In en, this message translates to:
  /// **'Go Online'**
  String get driverGoOnline;

  /// Driver screens.
  ///
  /// In en, this message translates to:
  /// **'Go Offline'**
  String get driverGoOffline;

  /// Driver screens.
  ///
  /// In en, this message translates to:
  /// **'Drop off passengers first'**
  String get driverDropOffFirst;

  /// Driver screens.
  ///
  /// In en, this message translates to:
  /// **'You can\'t go offline while passengers are aboard or a trip is under way. Drop everyone off and complete the trip first.'**
  String get driverOfflineRefused;

  /// Driver screens.
  ///
  /// In en, this message translates to:
  /// **'Your driver account hasn\'t been approved yet.'**
  String get driverNotApprovedYet;

  /// Driver screens.
  ///
  /// In en, this message translates to:
  /// **'Your driver account is blocked. Contact TroSky support.'**
  String get driverBlocked;

  /// Driver screens.
  ///
  /// In en, this message translates to:
  /// **'Go online to show your boarding QR.'**
  String get driverGoOnlineForCode;

  /// Driver screens.
  ///
  /// In en, this message translates to:
  /// **'That can\'t be done at this point of the trip.'**
  String get driverActionNotNow;

  /// Driver screens.
  ///
  /// In en, this message translates to:
  /// **'This trip isn\'t assigned to you.'**
  String get driverNotYourTrip;

  /// Driver screens.
  ///
  /// In en, this message translates to:
  /// **'Loading'**
  String get driverLoading;

  /// Driver screens.
  ///
  /// In en, this message translates to:
  /// **'Today\'s Trips'**
  String get driverStatTrips;

  /// Driver screens.
  ///
  /// In en, this message translates to:
  /// **'Earnings'**
  String get driverStatEarnings;

  /// Driver screens.
  ///
  /// In en, this message translates to:
  /// **'Rating'**
  String get driverStatRating;

  /// Driver screens.
  ///
  /// In en, this message translates to:
  /// **'New'**
  String get driverRatingNone;

  /// Driver screens.
  ///
  /// In en, this message translates to:
  /// **'No trips assigned to you today.'**
  String get driverNoTripToday;

  /// Driver screens.
  ///
  /// In en, this message translates to:
  /// **'Go online to show your boarding QR and take passengers.'**
  String get driverGoOnlineHint;

  /// Driver screens.
  ///
  /// In en, this message translates to:
  /// **'{from} → {to}'**
  String driverRouteArrow(String from, String to);

  /// Driver screens.
  ///
  /// In en, this message translates to:
  /// **'Next trip {time} · {route}'**
  String driverNextTripLine(String time, String route);

  /// Driver screens.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 passenger on board} other{{count} passengers on board}} · {route}'**
  String driverOnBoardLine(int count, String route);

  /// Driver screens.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get driverOpenTrip;

  /// Driver screens.
  ///
  /// In en, this message translates to:
  /// **'QR Boarding Active'**
  String get driverQrBoardingActive;

  /// Driver screens.
  ///
  /// In en, this message translates to:
  /// **'New passengers scan your QR code to board'**
  String get driverQrBoardingHint;

  /// Driver screens.
  ///
  /// In en, this message translates to:
  /// **'Your Boarding QR'**
  String get driverYourBoardingQr;

  /// Driver screens.
  ///
  /// In en, this message translates to:
  /// **'{boarded} of {capacity} on board'**
  String driverOnBoardCount(int boarded, int capacity);

  /// Driver screens.
  ///
  /// In en, this message translates to:
  /// **'ON BOARD'**
  String get driverOnBoardCaps;

  /// Driver screens.
  ///
  /// In en, this message translates to:
  /// **'SHOW THIS TO BOARDING PASSENGERS'**
  String get driverShowToPassengers;

  /// Driver screens.
  ///
  /// In en, this message translates to:
  /// **'Boarding QR code for passengers to scan'**
  String get driverQrSemantics;

  /// Driver screens.
  ///
  /// In en, this message translates to:
  /// **'Code changes every 30 seconds'**
  String get driverCodeChanges;

  /// Driver screens.
  ///
  /// In en, this message translates to:
  /// **'Passengers scan this with the TroSky app to confirm boarding'**
  String get driverScanToBoardHint;

  /// Driver screens.
  ///
  /// In en, this message translates to:
  /// **'Boarded'**
  String get driverBoarded;

  /// Driver screens.
  ///
  /// In en, this message translates to:
  /// **'Waiting'**
  String get driverWaiting;

  /// Driver screens.
  ///
  /// In en, this message translates to:
  /// **'Capacity'**
  String get driverCapacity;

  /// Driver screens.
  ///
  /// In en, this message translates to:
  /// **'RECENTLY BOARDED'**
  String get driverRecentlyBoarded;

  /// Driver screens.
  ///
  /// In en, this message translates to:
  /// **'Nobody has boarded yet.'**
  String get driverNobodyBoardedYet;

  /// Driver screens.
  ///
  /// In en, this message translates to:
  /// **'{name} · Seat {seat}'**
  String driverNameSeat(String name, String seat);

  /// Driver screens.
  ///
  /// In en, this message translates to:
  /// **'Boarded {time}'**
  String driverBoardedAt(String time);

  /// Driver screens.
  ///
  /// In en, this message translates to:
  /// **'Type a ticket'**
  String get driverTypeTicket;

  /// Driver screens.
  ///
  /// In en, this message translates to:
  /// **'Ticket reference'**
  String get driverTicketReference;

  /// Driver screens.
  ///
  /// In en, this message translates to:
  /// **'Board'**
  String get driverBoardTicket;

  /// Driver screens.
  ///
  /// In en, this message translates to:
  /// **'Passenger boarded.'**
  String get driverTicketBoarded;

  /// Driver screens.
  ///
  /// In en, this message translates to:
  /// **'That ticket isn\'t valid for this trip.'**
  String get driverTicketNotValid;

  /// Driver screens.
  ///
  /// In en, this message translates to:
  /// **'Start trip ({count} aboard)'**
  String driverStartTripBoarded(int count);

  /// Driver screens.
  ///
  /// In en, this message translates to:
  /// **'Active Route'**
  String get driverActiveRoute;

  /// Driver screens.
  ///
  /// In en, this message translates to:
  /// **'{route} · {count} aboard'**
  String driverRouteAndAboard(String route, int count);

  /// Driver screens.
  ///
  /// In en, this message translates to:
  /// **'Show QR'**
  String get driverShowQr;

  /// Driver screens.
  ///
  /// In en, this message translates to:
  /// **'Passenger Manifest'**
  String get driverManifest;

  /// Driver screens.
  ///
  /// In en, this message translates to:
  /// **'No passengers booked on this trip yet.'**
  String get driverManifestEmpty;

  /// Driver screens.
  ///
  /// In en, this message translates to:
  /// **'Seat {seat} · {from} → {to}'**
  String driverSeatJourney(String seat, String from, String to);

  /// Driver screens.
  ///
  /// In en, this message translates to:
  /// **'Drop Off'**
  String get driverDropOff;

  /// Driver screens.
  ///
  /// In en, this message translates to:
  /// **'Drop off {name}'**
  String driverDropOffNamed(String name);

  /// Driver screens.
  ///
  /// In en, this message translates to:
  /// **'Dropped off'**
  String get driverDroppedOff;

  /// Driver screens.
  ///
  /// In en, this message translates to:
  /// **'Boarded'**
  String get driverChipBoarded;

  /// Driver screens.
  ///
  /// In en, this message translates to:
  /// **'Waiting'**
  String get driverChipWaiting;

  /// Driver screens.
  ///
  /// In en, this message translates to:
  /// **'Start Trip'**
  String get driverStartTrip;

  /// Driver screens.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get driverPauseTrip;

  /// Driver screens.
  ///
  /// In en, this message translates to:
  /// **'Resume Trip'**
  String get driverResumeTrip;

  /// Driver screens.
  ///
  /// In en, this message translates to:
  /// **'Complete Trip'**
  String get driverCompleteTrip;

  /// Driver screens.
  ///
  /// In en, this message translates to:
  /// **'Complete this trip?'**
  String get driverCompleteTripTitle;

  /// Driver screens.
  ///
  /// In en, this message translates to:
  /// **'Anyone still aboard is dropped off at the last stop.'**
  String get driverCompleteTripBody;

  /// Driver screens.
  ///
  /// In en, this message translates to:
  /// **'Trip completed.'**
  String get driverTripCompleted;

  /// Driver screens.
  ///
  /// In en, this message translates to:
  /// **'Earnings'**
  String get driverEarnings;

  /// Driver screens.
  ///
  /// In en, this message translates to:
  /// **'Earnings'**
  String get driverTabEarnings;

  /// Driver screens.
  ///
  /// In en, this message translates to:
  /// **'This Week'**
  String get driverThisWeek;

  /// Driver screens.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 trip} other{{count} trips}} · {range}'**
  String driverWeekTrips(int count, String range);

  /// Driver screens.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get driverToday;

  /// Driver screens.
  ///
  /// In en, this message translates to:
  /// **'Today · {count, plural, =1{1 trip} other{{count} trips}}'**
  String driverTodayTrips(int count);

  /// Driver screens.
  ///
  /// In en, this message translates to:
  /// **'No earnings yet today.'**
  String get driverNoEarningsToday;

  /// Driver screens.
  ///
  /// In en, this message translates to:
  /// **'{time} · {count, plural, =1{1 passenger} other{{count} passengers}}'**
  String driverTimePassengers(String time, int count);

  /// Driver screens.
  ///
  /// In en, this message translates to:
  /// **'Today\'s Trips'**
  String get driverTodaysTrips;

  /// Driver screens.
  ///
  /// In en, this message translates to:
  /// **'{time} · {booked} of {total} seats booked'**
  String driverTimeSeats(String time, int booked, int total);

  /// Driver screens.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get driverTripDone;

  /// Driver screens.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get driverTripCancelled;

  /// Driver screens.
  ///
  /// In en, this message translates to:
  /// **'Scheduled'**
  String get driverTripScheduled;

  /// Driver screens.
  ///
  /// In en, this message translates to:
  /// **'Under way'**
  String get driverTripUnderWay;

  /// Driver screens.
  ///
  /// In en, this message translates to:
  /// **'Become a driver'**
  String get driverOnboardingTitle;

  /// Driver screens.
  ///
  /// In en, this message translates to:
  /// **'Your licence details, for approval'**
  String get driverOnboardingSubtitle;

  /// Driver screens.
  ///
  /// In en, this message translates to:
  /// **'Licence number'**
  String get driverLicenceNumber;

  /// Driver screens.
  ///
  /// In en, this message translates to:
  /// **'Enter your licence number.'**
  String get driverLicenceNumberError;

  /// Driver screens.
  ///
  /// In en, this message translates to:
  /// **'Licence expiry'**
  String get driverLicenceExpiry;

  /// Driver screens.
  ///
  /// In en, this message translates to:
  /// **'Pick a date'**
  String get driverLicenceExpiryPick;

  /// Driver screens.
  ///
  /// In en, this message translates to:
  /// **'Pick your licence\'s expiry date.'**
  String get driverLicenceExpiryError;

  /// Driver screens.
  ///
  /// In en, this message translates to:
  /// **'Licence class (optional)'**
  String get driverLicenceClass;

  /// Driver screens.
  ///
  /// In en, this message translates to:
  /// **'Years driving (optional)'**
  String get driverYearsDriving;

  /// Driver screens.
  ///
  /// In en, this message translates to:
  /// **'Send for approval'**
  String get driverOnboardingSubmit;

  /// Driver screens.
  ///
  /// In en, this message translates to:
  /// **'Waiting for approval'**
  String get driverAwaitingTitle;

  /// Driver screens.
  ///
  /// In en, this message translates to:
  /// **'TroSky checks your licence before you can drive. This usually takes a day. We\'ll let you know when you\'re approved.'**
  String get driverAwaitingBody;

  /// Driver screens.
  ///
  /// In en, this message translates to:
  /// **'Not approved'**
  String get driverRejectedTitle;

  /// Driver screens.
  ///
  /// In en, this message translates to:
  /// **'Your driver application wasn\'t approved. Contact TroSky support to find out why.'**
  String get driverRejectedBody;

  /// Driver screens.
  ///
  /// In en, this message translates to:
  /// **'Account on hold'**
  String get driverSuspendedTitle;

  /// Driver screens.
  ///
  /// In en, this message translates to:
  /// **'Your driver account is on hold. Contact TroSky support to drive again.'**
  String get driverSuspendedBody;

  /// Driver screens.
  ///
  /// In en, this message translates to:
  /// **'Check again'**
  String get driverCheckAgain;

  /// Driver screens.
  ///
  /// In en, this message translates to:
  /// **'That licence number is already registered to another driver. Check it, or contact TroSky support.'**
  String get driverLicenceTaken;

  /// Driver screens: the start of a ticket reference, as a hint.
  ///
  /// In en, this message translates to:
  /// **'TKT-'**
  String get driverTicketHint;

  /// Driver screens: the format of a Ghana licence number, as a hint.
  ///
  /// In en, this message translates to:
  /// **'GHA-DL-0000000'**
  String get driverLicenceNumberHint;

  /// Driver screens: an example licence class, as a hint.
  ///
  /// In en, this message translates to:
  /// **'C'**
  String get driverLicenceClassHint;

  /// Driver screens: the trip screen can't find the trip among today's.
  ///
  /// In en, this message translates to:
  /// **'This trip isn\'t in today\'s list. Open it from the Trips tab, or pull down to refresh.'**
  String get driverTripNotToday;

  /// Driver app: title of Android's ongoing notification while the trip's location is shared.
  ///
  /// In en, this message translates to:
  /// **'TroSky trip in progress'**
  String get driverGpsNotificationTitle;

  /// Driver app: text of Android's ongoing notification while the trip's location is shared.
  ///
  /// In en, this message translates to:
  /// **'Sharing your bus\'s location with passengers.'**
  String get driverGpsNotificationText;

  /// Driver trip screen: the phone's location is switched off during a trip.
  ///
  /// In en, this message translates to:
  /// **'Turn on location so passengers can see your bus.'**
  String get driverGpsOff;

  /// Driver trip screen: the app may not read the location during a trip.
  ///
  /// In en, this message translates to:
  /// **'Allow location so passengers can see your bus.'**
  String get driverGpsDenied;

  /// Driver trip screen: opens the setting that fixes location sharing.
  ///
  /// In en, this message translates to:
  /// **'Turn on'**
  String get driverGpsFix;

  /// Driver notice: one trip action made offline still has to be sent.
  ///
  /// In en, this message translates to:
  /// **'No connection. \"{action}\" will be sent when you\'re back online.'**
  String driverActionWaiting(String action);

  /// Driver notice: several trip actions made offline still have to be sent.
  ///
  /// In en, this message translates to:
  /// **'No connection. {count} updates will be sent when you\'re back online.'**
  String driverActionsWaiting(int count);

  /// Driver notice: sends the waiting trip actions now.
  ///
  /// In en, this message translates to:
  /// **'Try now'**
  String get driverActionTryNow;

  /// Driver notice: the server refused a trip action that was made offline.
  ///
  /// In en, this message translates to:
  /// **'\"{action}\" didn\'t go through: {reason}'**
  String driverActionRefused(String action, String reason);

  /// Passenger manifest shown from the last copy, without a connection.
  ///
  /// In en, this message translates to:
  /// **'Offline. List saved at {time}.'**
  String driverManifestSaved(String time);

  /// SOS reason chip in the driver app: someone threatens the driver.
  ///
  /// In en, this message translates to:
  /// **'I\'m being threatened'**
  String get sosReasonThreat;

  /// SOS confirmation title in the driver app.
  ///
  /// In en, this message translates to:
  /// **'Alert sent'**
  String get sosDriverSentTitle;

  /// SOS confirmation body in the driver app.
  ///
  /// In en, this message translates to:
  /// **'TroSky\'s operations team has your alert. If you\'re in danger now, call 191.'**
  String get sosDriverSentBody;

  /// Takes an optional photo off the form.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get driverPhotoRemove;

  /// Driver incident report: title of the photo slot.
  ///
  /// In en, this message translates to:
  /// **'Photo of the scene (optional)'**
  String get driverIncidentPhoto;

  /// Driver incident report that could not be sent yet (no connection, or the server is busy).
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t send it yet. Your report is saved on this phone and will go by itself.'**
  String get driverIncidentWaiting;

  /// Driver incident report: filed, only its photo is left.
  ///
  /// In en, this message translates to:
  /// **'Report sent'**
  String get driverIncidentPhotoLeftTitle;

  /// Driver incident report: the photo is being sent.
  ///
  /// In en, this message translates to:
  /// **'Operations have your report. Sending the photo…'**
  String get driverIncidentPhotoSending;

  /// Driver incident report: the photo failed after the report was filed.
  ///
  /// In en, this message translates to:
  /// **'Operations have your report, but the photo didn\'t go through.'**
  String get driverIncidentPhotoLeftBody;

  /// Driver incident report: retries the photo.
  ///
  /// In en, this message translates to:
  /// **'Send photo again'**
  String get driverIncidentPhotoRetry;

  /// Driver incident report: filed, and its photo waits for a connection.
  ///
  /// In en, this message translates to:
  /// **'Report sent. The photo is saved on this phone and will go by itself.'**
  String get driverIncidentPhotoWaiting;

  /// Driver incident report: the server refused the photo.
  ///
  /// In en, this message translates to:
  /// **'Operations have your report, but they can\'t use this photo. Choose another one, or finish without it.'**
  String get driverIncidentPhotoRefused;

  /// Driver incident report: picks another photo after a refusal.
  ///
  /// In en, this message translates to:
  /// **'Choose another photo'**
  String get driverIncidentPhotoReplace;

  /// Driver incident report: leaves without the photo.
  ///
  /// In en, this message translates to:
  /// **'Finish without photo'**
  String get driverIncidentPhotoSkip;

  /// Driver Trips tab: the screen title.
  ///
  /// In en, this message translates to:
  /// **'Trips'**
  String get driverTripsTitle;

  /// Driver Trips tab: today's trips.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get driverTripsToday;

  /// Driver Trips tab, Upcoming: empty.
  ///
  /// In en, this message translates to:
  /// **'No trips assigned to you after today.'**
  String get driverNoUpcomingTrips;

  /// Driver Trips tab, Past: empty.
  ///
  /// In en, this message translates to:
  /// **'Your finished trips will show here.'**
  String get driverNoPastTrips;

  /// Driver lists: loads the next trips.
  ///
  /// In en, this message translates to:
  /// **'Show more'**
  String get driverTripsMore;

  /// Driver lists: loading the next trips failed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load more trips.'**
  String get driverTripsMoreFailed;

  /// Driver lists: a trip's day and time.
  ///
  /// In en, this message translates to:
  /// **'{date} · {time}'**
  String driverDateTime(String date, String time);

  /// Driver Earnings: shows one week.
  ///
  /// In en, this message translates to:
  /// **'Week'**
  String get driverRangeWeek;

  /// Driver Earnings: shows one month.
  ///
  /// In en, this message translates to:
  /// **'Month'**
  String get driverRangeMonth;

  /// Driver Earnings: accessible name of the arrow to the week or month before.
  ///
  /// In en, this message translates to:
  /// **'Earlier'**
  String get driverRangePrevious;

  /// Driver Earnings: accessible name of the arrow to the week or month after.
  ///
  /// In en, this message translates to:
  /// **'Later'**
  String get driverRangeNext;

  /// Driver Earnings: title of the list of trips in the chosen week or month.
  ///
  /// In en, this message translates to:
  /// **'Trips · {count}'**
  String driverRangeTrips(int count);

  /// Driver Earnings: title of the trips list while it loads.
  ///
  /// In en, this message translates to:
  /// **'Trips'**
  String get driverRangeTripsTitle;

  /// Driver Earnings: the chosen week or month has none.
  ///
  /// In en, this message translates to:
  /// **'No earnings in this period.'**
  String get driverNoEarningsRange;

  /// Driver Earnings: shares the chosen week or month as a CSV file.
  ///
  /// In en, this message translates to:
  /// **'Share statement'**
  String get driverStatementShare;

  /// Driver Earnings: the statement couldn't be made or shared.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t make the statement. Try again.'**
  String get driverStatementFailed;

  /// Driver Earnings: subject line of the shared statement.
  ///
  /// In en, this message translates to:
  /// **'TroSky earnings {range}'**
  String driverStatementSubject(String range);

  /// Driver document upload (D-02): insurance certificate.
  ///
  /// In en, this message translates to:
  /// **'Photograph the certificate for the vehicle you drive, and enter the date it expires.'**
  String get driverDocsInsuranceHint;

  /// Awaiting approval (D-03): title of the list of papers and where each stands.
  ///
  /// In en, this message translates to:
  /// **'Your documents'**
  String get driverAwaitingPapers;

  /// Awaiting approval (D-03): the application was refused and some papers were sent back.
  ///
  /// In en, this message translates to:
  /// **'Your driver application wasn\'t approved. The documents sent back are below, each with the reason. Upload them again, then contact TroSky support to be checked again.'**
  String get driverRejectedPapersBody;

  /// Awaiting approval (D-03): the account is on hold because the insurance expired.
  ///
  /// In en, this message translates to:
  /// **'Renew your insurance'**
  String get driverInsuranceBlockedTitle;

  /// Awaiting approval (D-03): the account is on hold because the insurance expired.
  ///
  /// In en, this message translates to:
  /// **'Your insurance expired on {date}, so you can\'t take trips. Upload the new certificate. You can drive again as soon as TroSky confirms it.'**
  String driverInsuranceBlockedBody(String date);

  /// Awaiting approval (D-03): the account is on hold because the insurance expired; no date known.
  ///
  /// In en, this message translates to:
  /// **'Your insurance has expired, so you can\'t take trips. Upload the new certificate. You can drive again as soon as TroSky confirms it.'**
  String get driverInsuranceBlockedBodyNoDate;

  /// Awaiting approval (D-03): the renewed insurance was uploaded and waits for review.
  ///
  /// In en, this message translates to:
  /// **'TroSky is checking your new insurance certificate.'**
  String get driverInsuranceInReview;

  /// Button to the insurance upload.
  ///
  /// In en, this message translates to:
  /// **'Upload insurance'**
  String get driverInsuranceUpload;

  /// Driver Home notice: a paper expires soon.
  ///
  /// In en, this message translates to:
  /// **'{paper} expires on {date}. Upload the new one before then to keep driving.'**
  String driverPaperExpires(String paper, String date);

  /// Driver Home notice: a paper has expired.
  ///
  /// In en, this message translates to:
  /// **'{paper} expired on {date}. Upload the new one.'**
  String driverPaperExpired(String paper, String date);

  /// Driver Home notice: insurance expired, still in the days allowed to renew it.
  ///
  /// In en, this message translates to:
  /// **'Your insurance expired on {date}. Renew it by {renewBy}, or you won\'t be able to take trips.'**
  String driverInsuranceRenewBy(String date, String renewBy);

  /// Driver Home notice: an admin refused a paper.
  ///
  /// In en, this message translates to:
  /// **'TroSky sent back a document: {paper}. Upload it again.'**
  String driverPaperSentBack(String paper);

  /// Driver Home notice: button to upload the paper.
  ///
  /// In en, this message translates to:
  /// **'Upload'**
  String get driverPaperUpload;

  /// Reason in the phone's fingerprint, face or PIN prompt before a withdrawal.
  ///
  /// In en, this message translates to:
  /// **'Confirm it\'s you to withdraw {amount}'**
  String driverWithdrawProve(String amount);

  /// Trip screen notice: the position comes from a mock-location app.
  ///
  /// In en, this message translates to:
  /// **'This phone is sending a made-up location. Turn off the fake location app so passengers can see the bus.'**
  String get driverGpsFake;

  /// Driver Earnings: the driver's own earnings goal for a week.
  ///
  /// In en, this message translates to:
  /// **'Weekly goal'**
  String get driverGoalTitle;

  /// Driver Earnings: no weekly goal yet.
  ///
  /// In en, this message translates to:
  /// **'Set what you want to earn each week and watch your progress.'**
  String get driverGoalEmpty;

  /// Driver Earnings: opens the weekly goal dialog.
  ///
  /// In en, this message translates to:
  /// **'Set a goal'**
  String get driverGoalSet;

  /// Driver Earnings: opens the weekly goal dialog to change it.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get driverGoalChange;

  /// Driver Earnings: progress to the weekly goal.
  ///
  /// In en, this message translates to:
  /// **'{earned} of {goal}'**
  String driverGoalProgress(String earned, String goal);

  /// Driver Earnings: the weekly goal is met.
  ///
  /// In en, this message translates to:
  /// **'Goal reached: {earned} of {goal}'**
  String driverGoalReached(String earned, String goal);

  /// Weekly goal dialog: the field's label.
  ///
  /// In en, this message translates to:
  /// **'Amount in cedis'**
  String get driverGoalAmount;

  /// Weekly goal dialog: the amount isn't valid.
  ///
  /// In en, this message translates to:
  /// **'Enter an amount above zero.'**
  String get driverGoalInvalid;

  /// Weekly goal dialog: saves it.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get driverGoalSave;

  /// Weekly goal dialog: removes it.
  ///
  /// In en, this message translates to:
  /// **'Remove goal'**
  String get driverGoalRemove;

  /// Booking details: opens the camera to scan the driver's boarding QR.
  ///
  /// In en, this message translates to:
  /// **'Scan to board'**
  String get bookingScanToBoard;

  /// Board by scan: screen title.
  ///
  /// In en, this message translates to:
  /// **'Scan to board'**
  String get boardTitle;

  /// Board by scan: screen reader label of the camera view.
  ///
  /// In en, this message translates to:
  /// **'Camera. Point it at the QR code on the driver\'s phone.'**
  String get boardCameraSemantics;

  /// Board by scan: while the camera looks for the code.
  ///
  /// In en, this message translates to:
  /// **'Point at the driver\'s QR'**
  String get boardPointCamera;

  /// Board by scan: hint under the camera.
  ///
  /// In en, this message translates to:
  /// **'Ask the driver to show the boarding QR, then hold your phone steady over it.'**
  String get boardPointCameraHint;

  /// Board by scan: while the app sends the code.
  ///
  /// In en, this message translates to:
  /// **'Boarding you…'**
  String get boardBoarding;

  /// Board by scan: under 'Boarding you'.
  ///
  /// In en, this message translates to:
  /// **'Checking your ticket and that you\'re at the vehicle.'**
  String get boardBoardingHint;

  /// Board by scan: success.
  ///
  /// In en, this message translates to:
  /// **'You\'re on board'**
  String get boardBoarded;

  /// Board by scan: under the success title.
  ///
  /// In en, this message translates to:
  /// **'Have a good trip. Your ticket now shows as used.'**
  String get boardBoardedHint;

  /// Board by scan: failure title.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t board'**
  String get boardFailedTitle;

  /// Board by scan: the QR isn't a boarding code.
  ///
  /// In en, this message translates to:
  /// **'That isn\'t a TroSky boarding QR. Scan the code on the driver\'s phone.'**
  String get boardNotACode;

  /// Board by scan: the code is for a different trip.
  ///
  /// In en, this message translates to:
  /// **'That QR is for another trip. Check you\'re at the right vehicle.'**
  String get boardWrongTrip;

  /// Board by scan: the server refused the code (expired or not valid).
  ///
  /// In en, this message translates to:
  /// **'That code isn\'t valid any more. Scan the code on the driver\'s phone again: it changes every 30 seconds.'**
  String get boardCodeInvalid;

  /// Board by scan: the phone is too far from the vehicle.
  ///
  /// In en, this message translates to:
  /// **'You need to be at the vehicle to board. Move closer and scan again.'**
  String get boardTooFar;

  /// Board by scan: wrong booking or trip state.
  ///
  /// In en, this message translates to:
  /// **'This booking can\'t board now: boarding isn\'t open, or it has already boarded.'**
  String get boardNotNow;

  /// Board by scan: location permission refused.
  ///
  /// In en, this message translates to:
  /// **'Boarding needs your location, to check you\'re at the vehicle. Allow it and scan again.'**
  String get boardLocationNeeded;

  /// Board by scan: no position fix.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t find where you are. Turn on location and scan again.'**
  String get boardNoPosition;

  /// Board by scan: camera permission refused.
  ///
  /// In en, this message translates to:
  /// **'The camera is off for TroSky'**
  String get boardCameraRefused;

  /// Board by scan: under 'The camera is off'.
  ///
  /// In en, this message translates to:
  /// **'Allow the camera in your phone\'s settings to scan the driver\'s QR, or show the driver your ticket.'**
  String get boardCameraHint;

  /// Board by scan: retry button.
  ///
  /// In en, this message translates to:
  /// **'Scan again'**
  String get boardScanAgain;

  /// Board by scan: opens the app's settings.
  ///
  /// In en, this message translates to:
  /// **'Open settings'**
  String get boardOpenSettings;

  /// Board by scan: closes the screen after boarding.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get boardDone;

  /// Board by scan: the camera failed to start or there is none.
  ///
  /// In en, this message translates to:
  /// **'The camera isn\'t working'**
  String get boardCameraUnavailable;

  /// Board by scan: under 'The camera isn't working'.
  ///
  /// In en, this message translates to:
  /// **'Try again, or show the driver your ticket instead.'**
  String get boardCameraUnavailableHint;

  /// Driver profile (D5): chip under the name once approved.
  ///
  /// In en, this message translates to:
  /// **'Verified driver'**
  String get driverProfileVerified;

  /// Driver profile (D5): ratings card title.
  ///
  /// In en, this message translates to:
  /// **'Driver ratings'**
  String get driverProfileRatings;

  /// Driver profile (D5): under the big average.
  ///
  /// In en, this message translates to:
  /// **'Overall'**
  String get driverProfileOverall;

  /// Driver profile (D5): how many passengers rated.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 rating} other{{count} ratings}}'**
  String driverProfileRatingCount(int count);

  /// Driver profile (D5): ratings card before the first rating.
  ///
  /// In en, this message translates to:
  /// **'No ratings yet. Passengers rate you after a trip.'**
  String get driverProfileNoRatings;

  /// Driver profile (D5): rating aspect.
  ///
  /// In en, this message translates to:
  /// **'Safety'**
  String get driverProfileSafety;

  /// Driver profile (D5): rating aspect.
  ///
  /// In en, this message translates to:
  /// **'Cleanliness'**
  String get driverProfileCleanliness;

  /// Driver profile (D5): rating aspect.
  ///
  /// In en, this message translates to:
  /// **'Professionalism'**
  String get driverProfileProfessionalism;

  /// Driver profile (D5): rating aspect.
  ///
  /// In en, this message translates to:
  /// **'Timeliness'**
  String get driverProfileTimeliness;

  /// Driver profile (D5): screen reader label for one rating bar.
  ///
  /// In en, this message translates to:
  /// **'{aspect}: {score} out of 5'**
  String driverProfileRatingBar(String aspect, String score);

  /// Driver profile (D5): licence card title.
  ///
  /// In en, this message translates to:
  /// **'Licence'**
  String get driverProfileLicence;

  /// Driver profile (D5): documents card title.
  ///
  /// In en, this message translates to:
  /// **'Documents'**
  String get driverProfileDocuments;

  /// Driver profile (D5): documents card when empty.
  ///
  /// In en, this message translates to:
  /// **'No documents uploaded yet.'**
  String get driverProfileNoDocuments;

  /// Driver document type.
  ///
  /// In en, this message translates to:
  /// **'Driver\'s licence'**
  String get driverDocLicence;

  /// Driver document type.
  ///
  /// In en, this message translates to:
  /// **'Profile photo'**
  String get driverDocPhoto;

  /// Driver document type.
  ///
  /// In en, this message translates to:
  /// **'Ghana Card'**
  String get driverDocGhanaCard;

  /// Driver document type.
  ///
  /// In en, this message translates to:
  /// **'Police clearance'**
  String get driverDocPolice;

  /// Driver document type.
  ///
  /// In en, this message translates to:
  /// **'Insurance certificate'**
  String get driverDocInsurance;

  /// Driver document type.
  ///
  /// In en, this message translates to:
  /// **'Vehicle registration'**
  String get driverDocRegistration;

  /// Driver document type.
  ///
  /// In en, this message translates to:
  /// **'Roadworthiness certificate'**
  String get driverDocRoadworthy;

  /// Driver document type.
  ///
  /// In en, this message translates to:
  /// **'Other document'**
  String get driverDocOther;

  /// Driver document status chip.
  ///
  /// In en, this message translates to:
  /// **'Approved'**
  String get driverDocApproved;

  /// Driver document status chip (pending or under review).
  ///
  /// In en, this message translates to:
  /// **'Pending'**
  String get driverDocPending;

  /// Driver document status chip.
  ///
  /// In en, this message translates to:
  /// **'Rejected'**
  String get driverDocRejected;

  /// Driver document status chip.
  ///
  /// In en, this message translates to:
  /// **'Expired'**
  String get driverDocExpired;

  /// Driver documents (D-02): app bar title.
  ///
  /// In en, this message translates to:
  /// **'Documents'**
  String get driverDocsTitle;

  /// Driver documents (D-02): intro.
  ///
  /// In en, this message translates to:
  /// **'Upload clear photos of your papers. A TroSky admin checks your licence with DVLA and your Ghana Card with NIA before you can drive.'**
  String get driverDocsIntro;

  /// Driver documents (D-02): progress line.
  ///
  /// In en, this message translates to:
  /// **'{approved} of {total} required documents approved'**
  String driverDocsProgress(int approved, int total);

  /// Driver documents (D-02): privacy note.
  ///
  /// In en, this message translates to:
  /// **'Only TroSky\'s verification team can see your documents. They are stored securely and never shown to passengers.'**
  String get driverDocsPrivacy;

  /// Driver documents (D-02): a document the driver must upload.
  ///
  /// In en, this message translates to:
  /// **'Required'**
  String get driverDocsRequired;

  /// Driver documents (D-02): a document the driver may upload.
  ///
  /// In en, this message translates to:
  /// **'Optional'**
  String get driverDocsOptional;

  /// Driver documents (D-02): status chip.
  ///
  /// In en, this message translates to:
  /// **'Not uploaded'**
  String get driverDocsNotUploaded;

  /// Driver documents (D-02): status chip (pending or under review).
  ///
  /// In en, this message translates to:
  /// **'In review'**
  String get driverDocsInReview;

  /// Driver documents (D-02): why the admin sent it back.
  ///
  /// In en, this message translates to:
  /// **'Please upload it again: {reason}'**
  String driverDocsRejectedReason(String reason);

  /// Driver documents (D-02): button for a missing document.
  ///
  /// In en, this message translates to:
  /// **'Upload'**
  String get driverDocsUpload;

  /// Driver documents (D-02): button for a rejected or expired document.
  ///
  /// In en, this message translates to:
  /// **'Upload again'**
  String get driverDocsUploadAgain;

  /// Driver documents (D-02): button for a document in review or approved.
  ///
  /// In en, this message translates to:
  /// **'Replace'**
  String get driverDocsReplace;

  /// Driver document upload (D-02): licence.
  ///
  /// In en, this message translates to:
  /// **'Take a photo of the front and back of your DVLA driver\'s licence. Make sure every word is sharp and nothing is cut off.'**
  String get driverDocsLicenceHint;

  /// Driver document upload (D-02): Ghana Card.
  ///
  /// In en, this message translates to:
  /// **'Take a photo of the front and back of your Ghana Card. Make sure the card number and your photo are clear.'**
  String get driverDocsGhanaCardHint;

  /// Driver document upload (D-02): profile photo.
  ///
  /// In en, this message translates to:
  /// **'Take a clear photo of your face in good light, with no hat or sunglasses. We use it to confirm it\'s you.'**
  String get driverDocsPhotoHint;

  /// Driver document upload (D-02): police report.
  ///
  /// In en, this message translates to:
  /// **'If you have a police clearance report, photograph its first page.'**
  String get driverDocsPoliceHint;

  /// Driver document upload (D-02): photo slot.
  ///
  /// In en, this message translates to:
  /// **'Front'**
  String get driverDocsSideFront;

  /// Driver document upload (D-02): photo slot.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get driverDocsSideBack;

  /// Driver document upload (D-02): photo slot for the selfie.
  ///
  /// In en, this message translates to:
  /// **'Your photo'**
  String get driverDocsSidePhoto;

  /// Driver document upload (D-02): photo slot for a one-page document.
  ///
  /// In en, this message translates to:
  /// **'First page'**
  String get driverDocsSidePage;

  /// Driver document upload (D-02): label above the date picker.
  ///
  /// In en, this message translates to:
  /// **'Expiry date'**
  String get driverDocsExpiry;

  /// Driver document upload (D-02): submit button.
  ///
  /// In en, this message translates to:
  /// **'Send for review'**
  String get driverDocsSubmit;

  /// Driver document upload (D-02): generic error.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t send your document. Check your connection and try again.'**
  String get driverDocsUploadFailed;

  /// Driver document upload (D-02): the server refused the file.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t use that photo. Retake it in good light and try again.'**
  String get driverDocsFileRejected;

  /// Driver document upload (D-02): expiry date in the past.
  ///
  /// In en, this message translates to:
  /// **'That expiry date has passed. Upload a document that\'s still valid.'**
  String get driverDocsDatePassed;

  /// Driver document upload (D-02): snackbar after sending.
  ///
  /// In en, this message translates to:
  /// **'Sent. We\'ll let you know once it\'s checked.'**
  String get driverDocsSent;

  /// Driver profile (D5): button under the documents card.
  ///
  /// In en, this message translates to:
  /// **'Upload or update documents'**
  String get driverProfileManageDocuments;

  /// Awaiting approval (D-03): button to the documents screen.
  ///
  /// In en, this message translates to:
  /// **'Upload your documents'**
  String get driverAwaitingUploadDocs;

  /// Awaiting approval (D-03): shown while a required document is missing or sent back.
  ///
  /// In en, this message translates to:
  /// **'Upload your licence, Ghana Card and photo so we can check them.'**
  String get driverAwaitingDocsMissing;

  /// Driver profile (D5): vehicle card title, and its first row's label.
  ///
  /// In en, this message translates to:
  /// **'Vehicle'**
  String get driverProfileVehicle;

  /// Driver profile (D5): vehicle card when empty.
  ///
  /// In en, this message translates to:
  /// **'No vehicle assigned yet. Your fleet owner assigns one.'**
  String get driverProfileNoVehicle;

  /// Driver profile (D5): vehicle row.
  ///
  /// In en, this message translates to:
  /// **'Plate'**
  String get driverProfilePlate;

  /// Driver profile (D5): vehicle row.
  ///
  /// In en, this message translates to:
  /// **'Capacity'**
  String get driverProfileCapacity;

  /// Driver profile (D5): vehicle capacity.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 passenger} other{{count} passengers}}'**
  String driverProfileCapacityValue(int count);

  /// Driver profile (D5): vehicle row.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get driverProfileStatus;

  /// Vehicle type.
  ///
  /// In en, this message translates to:
  /// **'Bus'**
  String get driverVehicleBus;

  /// Vehicle type.
  ///
  /// In en, this message translates to:
  /// **'Minibus'**
  String get driverVehicleMinibus;

  /// Vehicle type.
  ///
  /// In en, this message translates to:
  /// **'Shuttle'**
  String get driverVehicleShuttle;

  /// Vehicle type.
  ///
  /// In en, this message translates to:
  /// **'Saloon car'**
  String get driverVehicleSedan;

  /// Vehicle type.
  ///
  /// In en, this message translates to:
  /// **'Vehicle'**
  String get driverVehicleOther;

  /// Driver profile (D5): vehicle status chip.
  ///
  /// In en, this message translates to:
  /// **'Suspended'**
  String get driverVehicleSuspended;

  /// Driver profile (D5): licence card row.
  ///
  /// In en, this message translates to:
  /// **'Licence class'**
  String get driverProfileLicenceClass;

  /// Subscribe route card when the places fail to load.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load your Home and Work places.'**
  String get subscribePlacesError;

  /// Retry loading the places on Subscribe.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get subscribeRetry;

  /// Subscribe (P10) header title.
  ///
  /// In en, this message translates to:
  /// **'Subscribe Commute'**
  String get subscribeTitle;

  /// Subscribe header subtitle.
  ///
  /// In en, this message translates to:
  /// **'Guaranteed vehicle, every day'**
  String get subscribeSubtitle;

  /// Screen-reader label of the Subscribe back button.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get subscribeBack;

  /// Subscribe section label, in capitals as drawn.
  ///
  /// In en, this message translates to:
  /// **'ROUTE'**
  String get subscribeRouteLabel;

  /// Subscribe section label, in capitals as drawn.
  ///
  /// In en, this message translates to:
  /// **'COMMUTE DAYS'**
  String get subscribeDaysLabel;

  /// Subscribe section label, in capitals as drawn.
  ///
  /// In en, this message translates to:
  /// **'TIME SLOTS'**
  String get subscribeSlotsLabel;

  /// Subscribe section label, in capitals as drawn.
  ///
  /// In en, this message translates to:
  /// **'PLAN'**
  String get subscribePlanLabel;

  /// Subscribe route row when the passenger has no Home or Work place.
  ///
  /// In en, this message translates to:
  /// **'Not set yet'**
  String get subscribePlaceNotSet;

  /// Subscribe route row while the places load.
  ///
  /// In en, this message translates to:
  /// **'Loading…'**
  String get subscribePlaceLoading;

  /// Link on a Subscribe route row with no place: opens Favourites.
  ///
  /// In en, this message translates to:
  /// **'Set'**
  String get subscribePlaceSet;

  /// Commute day chip.
  ///
  /// In en, this message translates to:
  /// **'Mon'**
  String get subscribeDayMon;

  /// Commute day chip.
  ///
  /// In en, this message translates to:
  /// **'Tue'**
  String get subscribeDayTue;

  /// Commute day chip.
  ///
  /// In en, this message translates to:
  /// **'Wed'**
  String get subscribeDayWed;

  /// Commute day chip.
  ///
  /// In en, this message translates to:
  /// **'Thu'**
  String get subscribeDayThu;

  /// Commute day chip.
  ///
  /// In en, this message translates to:
  /// **'Fri'**
  String get subscribeDayFri;

  /// Commute day chip.
  ///
  /// In en, this message translates to:
  /// **'Sat'**
  String get subscribeDaySat;

  /// Subscribe time slot group.
  ///
  /// In en, this message translates to:
  /// **'Morning Departure'**
  String get subscribeMorning;

  /// Subscribe time slot group.
  ///
  /// In en, this message translates to:
  /// **'Evening Return'**
  String get subscribeEvening;

  /// Subscribe plan name.
  ///
  /// In en, this message translates to:
  /// **'Weekly'**
  String get subscribePlanWeekly;

  /// Subscribe plan name.
  ///
  /// In en, this message translates to:
  /// **'Monthly'**
  String get subscribePlanMonthly;

  /// Badge on the monthly plan, in capitals as drawn.
  ///
  /// In en, this message translates to:
  /// **'BEST VALUE'**
  String get subscribeBestValue;

  /// Plan price while subscriptions aren't open (live builds, gap G14).
  ///
  /// In en, this message translates to:
  /// **'Price soon'**
  String get subscribePriceSoon;

  /// Line under the Subscribe savings title.
  ///
  /// In en, this message translates to:
  /// **'vs booking each trip individually'**
  String get subscribeSavingsVs;

  /// Subscribe button while subscriptions aren't open.
  ///
  /// In en, this message translates to:
  /// **'Subscriptions coming soon'**
  String get subscribeComingSoon;

  /// Note above the Subscribe button while subscriptions aren't open.
  ///
  /// In en, this message translates to:
  /// **'Pick your days and times now. You can subscribe as soon as plans open.'**
  String get subscribeComingSoonNote;

  /// Note when no commute day is chosen.
  ///
  /// In en, this message translates to:
  /// **'Pick at least one commute day.'**
  String get subscribePickADay;

  /// Snackbar after Subscribe in a mock (demo) build.
  ///
  /// In en, this message translates to:
  /// **'Demo build: no plan was bought and nothing was paid.'**
  String get subscribeDemoDone;

  /// Plan detail line.
  ///
  /// In en, this message translates to:
  /// **'{days} days × {trips} trips'**
  String subscribePlanTrips(int days, int trips);

  /// Saving under a plan price.
  ///
  /// In en, this message translates to:
  /// **'Save {amount}'**
  String subscribePlanSave(String amount);

  /// Savings card title, weekly plan.
  ///
  /// In en, this message translates to:
  /// **'You save {amount} this week'**
  String subscribeSavingsWeek(String amount);

  /// Savings card title, monthly plan.
  ///
  /// In en, this message translates to:
  /// **'You save {amount} this month'**
  String subscribeSavingsMonth(String amount);

  /// Subscribe button, weekly plan.
  ///
  /// In en, this message translates to:
  /// **'Subscribe — {price}/week'**
  String subscribeCtaWeekly(String price);

  /// Subscribe button, monthly plan.
  ///
  /// In en, this message translates to:
  /// **'Subscribe — {price}/month'**
  String subscribeCtaMonthly(String price);

  /// Driver screens (D2, D7, D8, D9).
  ///
  /// In en, this message translates to:
  /// **'Accept'**
  String get driverAcceptRequest;

  /// Driver screens (D2, D7, D8, D9).
  ///
  /// In en, this message translates to:
  /// **'Accept Trip'**
  String get driverAcceptTrip;

  /// Driver screens (D2, D7, D8, D9).
  ///
  /// In en, this message translates to:
  /// **'Available Balance'**
  String get driverAvailableBalance;

  /// Driver screens (D2, D7, D8, D9).
  ///
  /// In en, this message translates to:
  /// **'Back to Home'**
  String get driverBackHome;

  /// Driver screens (D2, D7, D8, D9).
  ///
  /// In en, this message translates to:
  /// **'AirtelTigo Money'**
  String get driverChannelAirtelTigo;

  /// Driver screens (D2, D7, D8, D9).
  ///
  /// In en, this message translates to:
  /// **'Debit Card'**
  String get driverChannelCard;

  /// Driver screens (D2, D7, D8, D9).
  ///
  /// In en, this message translates to:
  /// **'Telecel Cash'**
  String get driverChannelTelecel;

  /// Driver screens (D2, D7, D8, D9).
  ///
  /// In en, this message translates to:
  /// **'TroSky Wallet'**
  String get driverChannelWallet;

  /// Driver screens (D2, D7, D8, D9).
  ///
  /// In en, this message translates to:
  /// **'Decline'**
  String get driverDecline;

  /// Driver screens (D2, D7, D8, D9).
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t confirm your request. Check Recent withdrawals before asking again.'**
  String get driverWithdrawUnconfirmed;

  /// Driver screens (D2, D7, D8, D9).
  ///
  /// In en, this message translates to:
  /// **'Can\'t reach the pickup'**
  String get driverDeclineCantReach;

  /// Driver screens (D2, D7, D8, D9).
  ///
  /// In en, this message translates to:
  /// **'Decline'**
  String get driverDeclineConfirm;

  /// Driver screens (D2, D7, D8, D9).
  ///
  /// In en, this message translates to:
  /// **'Another reason'**
  String get driverDeclineOther;

  /// Driver screens (D2, D7, D8, D9).
  ///
  /// In en, this message translates to:
  /// **'Decline this booking?'**
  String get driverDeclineRequestTitle;

  /// Driver screens (D2, D7, D8, D9).
  ///
  /// In en, this message translates to:
  /// **'Running late'**
  String get driverDeclineRunningLate;

  /// Driver screens (D2, D7, D8, D9).
  ///
  /// In en, this message translates to:
  /// **'Decline this trip?'**
  String get driverDeclineTripTitle;

  /// Driver screens (D2, D7, D8, D9).
  ///
  /// In en, this message translates to:
  /// **'Vehicle is full'**
  String get driverDeclineVehicleFull;

  /// Driver screens (D2, D7, D8, D9).
  ///
  /// In en, this message translates to:
  /// **'Tell operations why. The passenger is offered another vehicle.'**
  String get driverDeclineWhy;

  /// Driver screens (D2, D7, D8, D9).
  ///
  /// In en, this message translates to:
  /// **'Departs {time}'**
  String driverDepartsAt(String time);

  /// Driver screens (D2, D7, D8, D9).
  ///
  /// In en, this message translates to:
  /// **'{km} km'**
  String driverDistanceKm(String km);

  /// Driver screens (D2, D7, D8, D9).
  ///
  /// In en, this message translates to:
  /// **'Est. {minutes} min'**
  String driverDurationMin(int minutes);

  /// Driver screens (D2, D7, D8, D9).
  ///
  /// In en, this message translates to:
  /// **'Estimated earning'**
  String get driverEstimatedEarning;

  /// Driver screens (D2, D7, D8, D9).
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 passenger on board} other{{count} passengers on board}}'**
  String driverIncidentAboard(int count);

  /// Driver screens (D2, D7, D8, D9).
  ///
  /// In en, this message translates to:
  /// **'Operations will see this with your report'**
  String get driverIncidentAboardHint;

  /// Driver screens (D2, D7, D8, D9).
  ///
  /// In en, this message translates to:
  /// **'Accident'**
  String get driverIncidentAccident;

  /// Driver screens (D2, D7, D8, D9).
  ///
  /// In en, this message translates to:
  /// **'Breakdown'**
  String get driverIncidentBreakdown;

  /// Driver screens (D2, D7, D8, D9).
  ///
  /// In en, this message translates to:
  /// **'Describe what happened in a few words (at least 10 characters).'**
  String get driverIncidentDescribeMore;

  /// Driver screens (D2, D7, D8, D9).
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get driverIncidentDescription;

  /// Driver screens (D2, D7, D8, D9).
  ///
  /// In en, this message translates to:
  /// **'What happened? Are the passengers safe?'**
  String get driverIncidentDescriptionHint;

  /// Driver screens (D2, D7, D8, D9).
  ///
  /// In en, this message translates to:
  /// **'GPS auto-detected'**
  String get driverIncidentGps;

  /// Driver screens (D2, D7, D8, D9).
  ///
  /// In en, this message translates to:
  /// **'Finding your location…'**
  String get driverIncidentLocating;

  /// Driver screens (D2, D7, D8, D9).
  ///
  /// In en, this message translates to:
  /// **'Your current location is attached'**
  String get driverIncidentLocationAttached;

  /// Driver screens (D2, D7, D8, D9).
  ///
  /// In en, this message translates to:
  /// **'Location not available'**
  String get driverIncidentNoLocation;

  /// Driver screens (D2, D7, D8, D9).
  ///
  /// In en, this message translates to:
  /// **'The report is sent without it'**
  String get driverIncidentNoLocationHint;

  /// Driver screens (D2, D7, D8, D9).
  ///
  /// In en, this message translates to:
  /// **'Passenger Issue'**
  String get driverIncidentPassenger;

  /// Driver screens (D2, D7, D8, D9).
  ///
  /// In en, this message translates to:
  /// **'Choose what happened.'**
  String get driverIncidentPickType;

  /// Driver screens (D2, D7, D8, D9).
  ///
  /// In en, this message translates to:
  /// **'Road Hazard'**
  String get driverIncidentRoadHazard;

  /// Driver screens (D2, D7, D8, D9).
  ///
  /// In en, this message translates to:
  /// **'Report sent. TroSky operations have been notified.'**
  String get driverIncidentSent;

  /// Driver screens (D2, D7, D8, D9).
  ///
  /// In en, this message translates to:
  /// **'Submit Report'**
  String get driverIncidentSubmit;

  /// Driver screens (D2, D7, D8, D9).
  ///
  /// In en, this message translates to:
  /// **'Notify TroSky operations instantly'**
  String get driverIncidentSubtitle;

  /// Driver screens (D2, D7, D8, D9).
  ///
  /// In en, this message translates to:
  /// **'Incident type'**
  String get driverIncidentType;

  /// Driver screens (D2, D7, D8, D9).
  ///
  /// In en, this message translates to:
  /// **'Incoming Request'**
  String get driverIncomingRequest;

  /// Driver screens (D2, D7, D8, D9).
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 more request waiting} other{{count} more requests waiting}}'**
  String driverMoreRequests(int count);

  /// Driver screens (D2, D7, D8, D9).
  ///
  /// In en, this message translates to:
  /// **'New trip assigned'**
  String get driverNewTripAssigned;

  /// Driver screens (D2, D7, D8, D9).
  ///
  /// In en, this message translates to:
  /// **'New booking requests appear here while you\'re online.'**
  String get driverNoRequestsBody;

  /// Driver screens (D2, D7, D8, D9).
  ///
  /// In en, this message translates to:
  /// **'No requests waiting'**
  String get driverNoRequestsTitle;

  /// Driver screens (D2, D7, D8, D9).
  ///
  /// In en, this message translates to:
  /// **'No withdrawals yet.'**
  String get driverNoWithdrawals;

  /// Driver screens (D2, D7, D8, D9).
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 passenger} other{{count} passengers}}'**
  String driverPassengerCount(int count);

  /// Driver screens (D2, D7, D8, D9).
  ///
  /// In en, this message translates to:
  /// **'Passenger receipts'**
  String get driverPassengerReceipts;

  /// Driver screens (D2, D7, D8, D9).
  ///
  /// In en, this message translates to:
  /// **'Payment methods'**
  String get driverPaymentMethods;

  /// Driver screens (D2, D7, D8, D9).
  ///
  /// In en, this message translates to:
  /// **'Payment Receipts'**
  String get driverPaymentReceipts;

  /// Driver screens (D2, D7, D8, D9).
  ///
  /// In en, this message translates to:
  /// **'No payments on this trip yet.'**
  String get driverReceiptsEmpty;

  /// Driver screens (D2, D7, D8, D9).
  ///
  /// In en, this message translates to:
  /// **'Recent withdrawals'**
  String get driverRecentWithdrawals;

  /// Driver screens (D2, D7, D8, D9).
  ///
  /// In en, this message translates to:
  /// **'Report Incident'**
  String get driverReportIncident;

  /// Driver screens (D2, D7, D8, D9).
  ///
  /// In en, this message translates to:
  /// **'Booking accepted. The passenger has been asked to pay.'**
  String get driverRequestAccepted;

  /// Driver screens (D2, D7, D8, D9).
  ///
  /// In en, this message translates to:
  /// **'Booking declined. It goes to another vehicle.'**
  String get driverRequestDeclined;

  /// Driver screens (D2, D7, D8, D9).
  ///
  /// In en, this message translates to:
  /// **'Moved from another vehicle'**
  String get driverRequestMoved;

  /// Driver screens (D2, D7, D8, D9).
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 seat requested} other{{count} seats requested}}'**
  String driverRequestSeats(int count);

  /// Driver screens (D2, D7, D8, D9).
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 seat} other{{count} seats}} for {name}'**
  String driverRequestSeatsFor(int count, String name);

  /// Driver screens (D2, D7, D8, D9).
  ///
  /// In en, this message translates to:
  /// **'{seconds, plural, =1{1 second left to answer} other{{seconds} seconds left to answer}}'**
  String driverRequestSecondsLeft(int seconds);

  /// Driver screens (D2, D7, D8, D9).
  ///
  /// In en, this message translates to:
  /// **'This request has already been answered or has expired.'**
  String get driverRequestGone;

  /// Driver screens (D2, D7, D8, D9).
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{New booking request} other{{count} booking requests}}'**
  String driverRequestsWaiting(int count);

  /// Body of the ringing notification for a new booking request (decision 46).
  ///
  /// In en, this message translates to:
  /// **'Accept or decline before it goes to another vehicle.'**
  String get driverRequestAlertBody;

  /// Driver screens (D2, D7, D8, D9).
  ///
  /// In en, this message translates to:
  /// **'Respond'**
  String get driverRespond;

  /// Driver screens (D2, D7, D8, D9).
  ///
  /// In en, this message translates to:
  /// **'Route'**
  String get driverRoute;

  /// Driver screens (D2, D7, D8, D9).
  ///
  /// In en, this message translates to:
  /// **'Last stop'**
  String get driverRouteEnd;

  /// Driver screens (D2, D7, D8, D9).
  ///
  /// In en, this message translates to:
  /// **'First stop'**
  String get driverRouteStart;

  /// Driver screens (D2, D7, D8, D9).
  ///
  /// In en, this message translates to:
  /// **'Seat {seat}'**
  String driverSeatLabel(String seat);

  /// Driver screens (D2, D7, D8, D9).
  ///
  /// In en, this message translates to:
  /// **'{booked} / {total}'**
  String driverSeatsOf(int booked, int total);

  /// Driver screens (D2, D7, D8, D9).
  ///
  /// In en, this message translates to:
  /// **'Passengers'**
  String get driverStatPassengers;

  /// Driver screens (D2, D7, D8, D9).
  ///
  /// In en, this message translates to:
  /// **'Per Seat'**
  String get driverStatPerSeat;

  /// Driver screens (D2, D7, D8, D9).
  ///
  /// In en, this message translates to:
  /// **'Today\'s Earnings'**
  String get driverTodaysEarnings;

  /// Driver screens (D2, D7, D8, D9).
  ///
  /// In en, this message translates to:
  /// **'Trip accepted.'**
  String get driverTripAccepted;

  /// Driver screens (D2, D7, D8, D9).
  ///
  /// In en, this message translates to:
  /// **'This Trip Collected'**
  String get driverTripCollected;

  /// Driver screens (D2, D7, D8, D9).
  ///
  /// In en, this message translates to:
  /// **'Trip declined. Operations will assign another driver.'**
  String get driverTripDeclined;

  /// Driver screens (D2, D7, D8, D9).
  ///
  /// In en, this message translates to:
  /// **'Withdraw'**
  String get driverWithdraw;

  /// Driver screens (D2, D7, D8, D9).
  ///
  /// In en, this message translates to:
  /// **'That is more than your available balance.'**
  String get driverWithdrawAboveBalance;

  /// Driver screens (D2, D7, D8, D9).
  ///
  /// In en, this message translates to:
  /// **'Withdrawal amount'**
  String get driverWithdrawAmount;

  /// Driver screens (D2, D7, D8, D9).
  ///
  /// In en, this message translates to:
  /// **'Withdraw {amount}'**
  String driverWithdrawAmountCta(String amount);

  /// Driver screens (D2, D7, D8, D9).
  ///
  /// In en, this message translates to:
  /// **'Enter an amount like 150 or 150.50.'**
  String get driverWithdrawAmountInvalid;

  /// Driver screens (D2, D7, D8, D9).
  ///
  /// In en, this message translates to:
  /// **'Withdraw'**
  String get driverWithdrawConfirm;

  /// Driver screens (D2, D7, D8, D9).
  ///
  /// In en, this message translates to:
  /// **'We will send it to {network} {number} once TroSky approves the payout. Check the number: payouts to a wrong number cannot be reversed.'**
  String driverWithdrawConfirmBody(String network, String number);

  /// Driver screens (D2, D7, D8, D9).
  ///
  /// In en, this message translates to:
  /// **'Withdraw {amount}?'**
  String driverWithdrawConfirmTitle(String amount);

  /// Driver screens (D2, D7, D8, D9).
  ///
  /// In en, this message translates to:
  /// **'Your wallet is on hold. Please contact TroSky support.'**
  String get driverWithdrawFrozen;

  /// Driver screens (D2, D7, D8, D9).
  ///
  /// In en, this message translates to:
  /// **'Max'**
  String get driverWithdrawMax;

  /// Driver screens (D2, D7, D8, D9).
  ///
  /// In en, this message translates to:
  /// **'The minimum withdrawal is {amount}.'**
  String driverWithdrawMinimum(String amount);

  /// Driver screens (D2, D7, D8, D9).
  ///
  /// In en, this message translates to:
  /// **'Processing fee: ₵0.00 · Paid out after TroSky approves it, usually within a day.'**
  String get driverWithdrawNote;

  /// Driver screens (D2, D7, D8, D9).
  ///
  /// In en, this message translates to:
  /// **'Mobile money number'**
  String get driverWithdrawNumber;

  /// Driver screens (D2, D7, D8, D9).
  ///
  /// In en, this message translates to:
  /// **'Number to pay'**
  String get driverWithdrawPhoneLabel;

  /// Driver screens (D2, D7, D8, D9).
  ///
  /// In en, this message translates to:
  /// **'Enter a valid Ghana mobile number.'**
  String get driverWithdrawPhoneInvalid;

  /// Driver screens (D2, D7, D8, D9).
  ///
  /// In en, this message translates to:
  /// **'Withdrawal requested. You will be paid once it is approved.'**
  String get driverWithdrawSent;

  /// Driver screens (D2, D7, D8, D9).
  ///
  /// In en, this message translates to:
  /// **'Transfer to Mobile Money'**
  String get driverWithdrawSubtitle;

  /// Driver screens (D2, D7, D8, D9).
  ///
  /// In en, this message translates to:
  /// **'Withdraw Earnings'**
  String get driverWithdrawTitle;

  /// Driver screens (D2, D7, D8, D9).
  ///
  /// In en, this message translates to:
  /// **'Withdraw to MoMo'**
  String get driverWithdrawToMomo;

  /// Driver screens (D2, D7, D8, D9).
  ///
  /// In en, this message translates to:
  /// **'Approved'**
  String get driverWithdrawalApproved;

  /// Driver screens (D2, D7, D8, D9).
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get driverWithdrawalCompleted;

  /// Driver screens (D2, D7, D8, D9).
  ///
  /// In en, this message translates to:
  /// **'Failed'**
  String get driverWithdrawalFailed;

  /// Driver screens (D2, D7, D8, D9).
  ///
  /// In en, this message translates to:
  /// **'Pending review'**
  String get driverWithdrawalPending;

  /// Driver screens (D2, D7, D8, D9).
  ///
  /// In en, this message translates to:
  /// **'Rejected'**
  String get driverWithdrawalRejected;

  /// Driver screens (D8).
  ///
  /// In en, this message translates to:
  /// **'Location'**
  String get driverIncidentLocation;

  /// P-21 Profile (Figma P11). Header pill: no card sent.
  ///
  /// In en, this message translates to:
  /// **'Ghana Card Unverified'**
  String get profileGhanaCardUnverified;

  /// P-21 Profile (Figma P11). Header pill: waiting for an admin.
  ///
  /// In en, this message translates to:
  /// **'Ghana Card under review'**
  String get profileGhanaCardPending;

  /// P-21 Profile (Figma P11). Header pill: approved.
  ///
  /// In en, this message translates to:
  /// **'Ghana Card Verified'**
  String get profileGhanaCardVerified;

  /// P-21 Profile (Figma P11). Header pill: last one turned down.
  ///
  /// In en, this message translates to:
  /// **'Ghana Card not verified'**
  String get profileGhanaCardRejected;

  /// P-21 Profile (Figma P11). Screen reader label for the tick on the avatar.
  ///
  /// In en, this message translates to:
  /// **'Verified'**
  String get profileAvatarVerified;

  /// P-21 Profile (Figma P11). Verify card title.
  ///
  /// In en, this message translates to:
  /// **'Verify Ghana Card'**
  String get profileVerifyCardTitle;

  /// P-21 Profile (Figma P11). Verify card subtitle.
  ///
  /// In en, this message translates to:
  /// **'Higher limits · Extra trust badge'**
  String get profileVerifyCardBody;

  /// P-21 Profile (Figma P11). Verify card button.
  ///
  /// In en, this message translates to:
  /// **'Verify'**
  String get profileVerifyCardAction;

  /// P-21 Profile (Figma P11). Verify card subtitle while under review.
  ///
  /// In en, this message translates to:
  /// **'We’ll let you know when it’s checked'**
  String get profileVerifyCardPendingBody;

  /// P-21 Profile (Figma P11). Verify card subtitle after a rejection.
  ///
  /// In en, this message translates to:
  /// **'Tap to see why and send it again'**
  String get profileVerifyCardRejectedBody;

  /// P-21 Profile (Figma P11). Verify card button after a rejection.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get profileVerifyCardRetry;

  /// P-21 Profile (Figma P11). Account row: saved places.
  ///
  /// In en, this message translates to:
  /// **'Saved addresses'**
  String get profileRowSavedAddresses;

  /// P-21 Profile (Figma P11). Account row: SOS contacts.
  ///
  /// In en, this message translates to:
  /// **'Trusted contacts'**
  String get profileRowTrustedContacts;

  /// P-21 Profile (Figma P11). Preferences row: opens password, email and delete account.
  ///
  /// In en, this message translates to:
  /// **'Privacy & security'**
  String get profileRowPrivacySecurity;

  /// P-21b Ghana Card verification (derived). Title.
  ///
  /// In en, this message translates to:
  /// **'Verify your Ghana Card'**
  String get ghanaCardTitle;

  /// P-21b Ghana Card verification (derived). Intro.
  ///
  /// In en, this message translates to:
  /// **'Optional. A verified card adds a trust badge to your profile and higher limits.'**
  String get ghanaCardIntro;

  /// P-21b Ghana Card verification (derived). Privacy note.
  ///
  /// In en, this message translates to:
  /// **'Only TroSky’s verification team sees these photos. If your card isn’t accepted, they’re deleted.'**
  String get ghanaCardPrivacy;

  /// P-21b Ghana Card verification (derived). Field label.
  ///
  /// In en, this message translates to:
  /// **'Ghana Card number'**
  String get ghanaCardNumberLabel;

  /// P-21b Ghana Card verification (derived). Field hint.
  ///
  /// In en, this message translates to:
  /// **'GHA-123456789-0'**
  String get ghanaCardNumberHint;

  /// P-21b Ghana Card verification (derived). Field error.
  ///
  /// In en, this message translates to:
  /// **'Enter the number as it is on your card, like GHA-123456789-0.'**
  String get ghanaCardNumberInvalid;

  /// P-21b Ghana Card verification (derived). Photo slot title.
  ///
  /// In en, this message translates to:
  /// **'Front of your card'**
  String get ghanaCardFrontTitle;

  /// P-21b Ghana Card verification (derived). Photo slot hint.
  ///
  /// In en, this message translates to:
  /// **'Lay it flat in good light, with all four corners in the photo.'**
  String get ghanaCardFrontHint;

  /// P-21b Ghana Card verification (derived). Photo slot title.
  ///
  /// In en, this message translates to:
  /// **'A selfie'**
  String get ghanaCardSelfieTitle;

  /// P-21b Ghana Card verification (derived). Photo slot hint.
  ///
  /// In en, this message translates to:
  /// **'Face the camera with no hat or sunglasses. We compare it with your card photo.'**
  String get ghanaCardSelfieHint;

  /// P-21b Ghana Card verification (derived). Button: open the camera.
  ///
  /// In en, this message translates to:
  /// **'Take photo'**
  String get ghanaCardTakePhoto;

  /// P-21b Ghana Card verification (derived). Button: pick an existing photo.
  ///
  /// In en, this message translates to:
  /// **'Choose from gallery'**
  String get ghanaCardChooseGallery;

  /// P-21b Ghana Card verification (derived). Button: replace a photo.
  ///
  /// In en, this message translates to:
  /// **'Retake'**
  String get ghanaCardRetake;

  /// P-21b Ghana Card verification (derived). Screen reader label for a filled photo slot.
  ///
  /// In en, this message translates to:
  /// **'Photo added'**
  String get ghanaCardPhotoAdded;

  /// P-21b Ghana Card verification (derived). Submit button.
  ///
  /// In en, this message translates to:
  /// **'Send for checking'**
  String get ghanaCardSubmit;

  /// P-21b Ghana Card verification (derived). Camera permission refused.
  ///
  /// In en, this message translates to:
  /// **'TroSky can’t use the camera. Allow it in Settings, or choose a photo from your gallery.'**
  String get ghanaCardCameraDenied;

  /// P-21b Ghana Card verification (derived). Picker failed.
  ///
  /// In en, this message translates to:
  /// **'That photo couldn’t be used. Try another one.'**
  String get ghanaCardPhotoFailed;

  /// P-21b Ghana Card verification (derived). Backend lacks the endpoint.
  ///
  /// In en, this message translates to:
  /// **'Ghana Card verification isn’t available yet. Please try again soon.'**
  String get ghanaCardNotAvailable;

  /// P-21b Ghana Card verification (derived). Generic send failure.
  ///
  /// In en, this message translates to:
  /// **'We couldn’t send your card. Check your connection and try again.'**
  String get ghanaCardSubmitFailed;

  /// P-21b Ghana Card verification (derived). Pending state title.
  ///
  /// In en, this message translates to:
  /// **'We’re checking your card'**
  String get ghanaCardPendingTitle;

  /// P-21b Ghana Card verification (derived). Pending state body.
  ///
  /// In en, this message translates to:
  /// **'This usually takes up to a day. We’ll send you a notification when it’s done.'**
  String get ghanaCardPendingBody;

  /// P-21b Ghana Card verification (derived). Verified state title.
  ///
  /// In en, this message translates to:
  /// **'Your Ghana Card is verified'**
  String get ghanaCardVerifiedTitle;

  /// P-21b Ghana Card verification (derived). Verified state body.
  ///
  /// In en, this message translates to:
  /// **'Your profile shows the verified badge.'**
  String get ghanaCardVerifiedBody;

  /// P-21b Ghana Card verification (derived). Rejected state title.
  ///
  /// In en, this message translates to:
  /// **'We couldn’t verify your card'**
  String get ghanaCardRejectedTitle;

  /// P-21b Ghana Card verification (derived). Rejected state: the admin's reason.
  ///
  /// In en, this message translates to:
  /// **'Reason: {reason}'**
  String ghanaCardRejectedReason(String reason);

  /// P-21b Ghana Card verification (derived). Rejected state button.
  ///
  /// In en, this message translates to:
  /// **'Send it again'**
  String get ghanaCardSendAgain;

  /// P-21b Ghana Card verification (derived). The masked card number.
  ///
  /// In en, this message translates to:
  /// **'Card {number}'**
  String ghanaCardNumberOnFile(String number);

  /// P-21b Ghana Card verification (derived). Load error.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t load your verification status.'**
  String get ghanaCardLoadFailed;

  /// P-21b Ghana Card verification (derived). Retry button.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get ghanaCardRetry;

  /// P-21c Trusted contacts (derived). Title.
  ///
  /// In en, this message translates to:
  /// **'Trusted contacts'**
  String get trustedContactsTitle;

  /// P-21c Trusted contacts (derived). Intro.
  ///
  /// In en, this message translates to:
  /// **'If you send an SOS, TroSky texts these people so they know you need help.'**
  String get trustedContactsIntro;

  /// P-21c Trusted contacts (derived). Empty state title.
  ///
  /// In en, this message translates to:
  /// **'No trusted contacts yet'**
  String get trustedContactsEmptyTitle;

  /// P-21c Trusted contacts (derived). Empty state body.
  ///
  /// In en, this message translates to:
  /// **'Add someone you trust, like a family member, so they hear from us if you send an SOS.'**
  String get trustedContactsEmptyBody;

  /// P-21c Trusted contacts (derived). Add button.
  ///
  /// In en, this message translates to:
  /// **'Add contact'**
  String get trustedContactsAdd;

  /// P-21c Trusted contacts (derived). Field label.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get trustedContactsNameLabel;

  /// P-21c Trusted contacts (derived). Field label.
  ///
  /// In en, this message translates to:
  /// **'Phone number'**
  String get trustedContactsPhoneLabel;

  /// P-21c Trusted contacts (derived). Field label.
  ///
  /// In en, this message translates to:
  /// **'Relationship (optional)'**
  String get trustedContactsRelationLabel;

  /// P-21c Trusted contacts (derived). Save button.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get trustedContactsSave;

  /// P-21c Trusted contacts (derived). Chip on the primary contact.
  ///
  /// In en, this message translates to:
  /// **'Primary'**
  String get trustedContactsPrimary;

  /// P-21c Trusted contacts (derived). Remove button.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get trustedContactsRemove;

  /// P-21c Trusted contacts (derived). Confirm title.
  ///
  /// In en, this message translates to:
  /// **'Remove {name}?'**
  String trustedContactsRemoveTitle(String name);

  /// P-21c Trusted contacts (derived). Confirm body.
  ///
  /// In en, this message translates to:
  /// **'They won’t be texted if you send an SOS.'**
  String get trustedContactsRemoveBody;

  /// P-21c Trusted contacts (derived). Cancel button.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get trustedContactsCancel;

  /// P-21c Trusted contacts (derived). Field error.
  ///
  /// In en, this message translates to:
  /// **'Enter their name.'**
  String get trustedContactsNameInvalid;

  /// P-21c Trusted contacts (derived). Save failure.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t save this contact. Try again.'**
  String get trustedContactsSaveFailed;

  /// P-21c Trusted contacts (derived). Remove failure.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t remove this contact. Try again.'**
  String get trustedContactsRemoveFailed;

  /// P-21c Trusted contacts (derived). Load error.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t load your trusted contacts.'**
  String get trustedContactsLoadFailed;

  /// P-21d title and its row in Privacy & security.
  ///
  /// In en, this message translates to:
  /// **'Devices & sessions'**
  String get devicesTitle;

  /// P-21d text above the list.
  ///
  /// In en, this message translates to:
  /// **'Phones and browsers signed in to your account. If you don\'t recognise one, or lost a phone, sign it out.'**
  String get devicesIntro;

  /// P-21d chip on the session this app is using.
  ///
  /// In en, this message translates to:
  /// **'This phone'**
  String get devicesThisPhone;

  /// P-21d detail line for this phone.
  ///
  /// In en, this message translates to:
  /// **'Active now'**
  String get devicesActiveNow;

  /// P-21d detail line for another device.
  ///
  /// In en, this message translates to:
  /// **'Last active {when}'**
  String devicesLastActive(String when);

  /// P-21d button on another device's row, and the confirm button.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get devicesSignOut;

  /// Screen reader label for a row's Sign out.
  ///
  /// In en, this message translates to:
  /// **'Sign out {device}'**
  String devicesSignOutSemantics(String device);

  /// P-21d button under the list (two or more other devices).
  ///
  /// In en, this message translates to:
  /// **'Sign out of all other devices'**
  String get devicesSignOutOthers;

  /// P-21d confirm sheet title.
  ///
  /// In en, this message translates to:
  /// **'Sign out {device}?'**
  String devicesSignOutOneTitle(String device);

  /// P-21d confirm sheet body.
  ///
  /// In en, this message translates to:
  /// **'It will need your password or a code to sign in again.'**
  String get devicesSignOutOneBody;

  /// P-21d confirm sheet title.
  ///
  /// In en, this message translates to:
  /// **'Sign out of all other devices?'**
  String get devicesSignOutOthersTitle;

  /// P-21d confirm sheet body.
  ///
  /// In en, this message translates to:
  /// **'Every device except this phone will need your password or a code to sign in again.'**
  String get devicesSignOutOthersBody;

  /// P-21d snackbar after signing devices out.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Signed out of 1 device.} other{Signed out of {count} devices.}}'**
  String devicesSignedOut(int count);

  /// P-21d load error.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load your devices. Check your connection.'**
  String get devicesLoadFailed;

  /// P-21d label for a device with no name, by its browser/app string.
  ///
  /// In en, this message translates to:
  /// **'Android phone'**
  String get devicesAndroid;

  /// P-21d device label.
  ///
  /// In en, this message translates to:
  /// **'iPhone'**
  String get devicesIphone;

  /// P-21d device label.
  ///
  /// In en, this message translates to:
  /// **'Web browser'**
  String get devicesBrowser;

  /// P-21d device label when nothing identifies it.
  ///
  /// In en, this message translates to:
  /// **'Unknown device'**
  String get devicesUnknown;

  /// Decision 53 lock screen title.
  ///
  /// In en, this message translates to:
  /// **'TroSky is locked'**
  String get appLockTitle;

  /// Lock screen subline.
  ///
  /// In en, this message translates to:
  /// **'Use your fingerprint, face or phone PIN to open TroSky.'**
  String get appLockSubline;

  /// Lock screen primary button; asks for the fingerprint, face or PIN.
  ///
  /// In en, this message translates to:
  /// **'Unlock'**
  String get appLockUnlock;

  /// Lock screen escape: signs out (password needed to come back).
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get appLockSignOut;

  /// Lock screen danger button; opens the SOS screen without unlocking.
  ///
  /// In en, this message translates to:
  /// **'SOS: get help now'**
  String get appLockSos;

  /// Reason shown in the phone's fingerprint/PIN prompt when unlocking.
  ///
  /// In en, this message translates to:
  /// **'Unlock TroSky'**
  String get appLockPromptUnlock;

  /// Reason in the phone's prompt when turning the lock on.
  ///
  /// In en, this message translates to:
  /// **'Confirm it\'s you to turn on app lock'**
  String get appLockPromptEnable;

  /// Reason in the phone's prompt when turning the lock off.
  ///
  /// In en, this message translates to:
  /// **'Confirm it\'s you to turn off app lock'**
  String get appLockPromptDisable;

  /// Setting row title (Profile privacy sheet, driver Profile).
  ///
  /// In en, this message translates to:
  /// **'App lock'**
  String get appLockSetting;

  /// Setting row description.
  ///
  /// In en, this message translates to:
  /// **'Ask for your fingerprint, face or phone PIN when TroSky opens'**
  String get appLockDescription;

  /// Setting row description when the phone has no screen lock; the switch is greyed out.
  ///
  /// In en, this message translates to:
  /// **'Set a screen lock on your phone first'**
  String get appLockUnsupported;

  /// Snackbar after turning the lock on.
  ///
  /// In en, this message translates to:
  /// **'App lock is on'**
  String get appLockTurnedOn;

  /// Snackbar after turning the lock off.
  ///
  /// In en, this message translates to:
  /// **'App lock is off'**
  String get appLockTurnedOff;

  /// Snackbar when the phone couldn't show the app lock check (not a cancel).
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t ask for your fingerprint, face or PIN. Try again.'**
  String get appLockUnavailable;

  /// Driver Profile: the line in the Sign out confirmation.
  ///
  /// In en, this message translates to:
  /// **'You won\'t get booking requests until you sign back in with your phone or email.'**
  String get driverProfileSignOutBody;

  /// P-25 for a driver: bullet list of deleted data.
  ///
  /// In en, this message translates to:
  /// **'• Your profile, name and contact details.\n• Your driver profile, so this account can\'t take trips any more.\n• Preferences and cached data on this phone.'**
  String get deleteAccountScopeBulletsDriver;

  /// P-25 for a driver: amber note above the scope list.
  ///
  /// In en, this message translates to:
  /// **'Withdraw your earnings, and wait until they\'re paid, before you delete your account.'**
  String get deleteAccountDriverEarningsNote;

  /// P-25 for a driver: the wallet has enough to withdraw.
  ///
  /// In en, this message translates to:
  /// **'You still have {amount} in earnings. Withdraw it, and wait until it\'s paid, before you delete your account.'**
  String deleteAccountDriverBalanceNote(String amount);

  /// P-25 for a driver: the wallet has too little to withdraw, and the account can't be deleted until it's empty.
  ///
  /// In en, this message translates to:
  /// **'You still have {amount}, less than the smallest withdrawal of {minimum}. Ask the TroSky team to pay it out before you delete your account.'**
  String deleteAccountDriverSmallBalanceNote(String amount, String minimum);

  /// P-25: the server refused because a driver's withdrawal is still on its way.
  ///
  /// In en, this message translates to:
  /// **'Your withdrawal hasn\'t been paid yet. You can delete your account once it has.'**
  String get deleteAccountDriverPending;

  /// P-25 for a driver: warning when their own passenger bookings are still open.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{You\'ve booked a seat on a trip as a passenger. Cancel it first if you won\'t take it.} other{You\'ve booked seats on {count} trips as a passenger. Cancel them first if you won\'t take them.}}'**
  String deleteAccountDriverTripsNote(int count);

  /// P-20 Preferences in the driver app: what the Bookings & trips switch does for a driver.
  ///
  /// In en, this message translates to:
  /// **'Booking requests and trip changes. Turn this off and you won\'t be told about new requests.'**
  String get notifPrefsBookingUpdatesDescDriver;

  /// D3 active trip: opens Google Maps with the stops still ahead (decision 55).
  ///
  /// In en, this message translates to:
  /// **'Navigate in Google Maps'**
  String get driverNavigate;

  /// Snackbar when no app or browser could open the navigation link.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t open Google Maps. Install it or try again.'**
  String get driverNavigateFailed;

  /// Notification primer sheet title, shown once after the first seat request, before Android's notification prompt.
  ///
  /// In en, this message translates to:
  /// **'Know when your driver answers'**
  String get pushPrimerTitle;

  /// Notification primer sheet body: what notifications are for.
  ///
  /// In en, this message translates to:
  /// **'Turn on notifications and we\'ll tell you when your driver accepts, and if your trip changes.'**
  String get pushPrimerBody;

  /// Notification primer: primary button, shows the system prompt.
  ///
  /// In en, this message translates to:
  /// **'Turn on notifications'**
  String get pushPrimerAllow;

  /// Notification primer: closes the sheet without asking.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get pushPrimerLater;

  /// Pill on Search and Search Results: how many are travelling.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 passenger} other{{count} passengers}}'**
  String searchPassengers(int count);

  /// SnackBar after a departure time earlier today was picked.
  ///
  /// In en, this message translates to:
  /// **'That time has passed. Choose a later one.'**
  String get searchTimePassed;

  /// Title of the passenger count sheet.
  ///
  /// In en, this message translates to:
  /// **'How many passengers?'**
  String get passengersTitle;

  /// Under the passenger count sheet's title.
  ///
  /// In en, this message translates to:
  /// **'Fares are shown for your group. Up to {max} seats in one booking.'**
  String passengersBody(int max);

  /// Over the Reserve button when the seats are changed after reserving got no answer from the server.
  ///
  /// In en, this message translates to:
  /// **'We don\'t know yet if your seats were reserved. Tap Reserve again to find out.'**
  String get seatsUnanswered;

  /// Snack bar when 'Pick seats for us' finds fewer than the group needs.
  ///
  /// In en, this message translates to:
  /// **'Only {count, plural, =1{1 seat is} other{{count} seats are}} free for your group of {group}.'**
  String seatsTooFew(int count, int group);

  /// P-14: the server doesn't take a rating before the trip is completed.
  ///
  /// In en, this message translates to:
  /// **'This trip hasn\'t been closed yet. Try again in a few minutes.'**
  String get rateNotYet;

  /// Link under the seat map: chooses seats, together if possible.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Pick a seat for me} other{Pick {count} seats for us}}'**
  String seatsPickForMe(int count);

  /// Under the seat map, and when a seat kept for long rides is tapped.
  ///
  /// In en, this message translates to:
  /// **'This is a short ride, so your seats are at the front, near the door.'**
  String get seatsZoneFront;

  /// Under the seat map, and when a seat kept for short rides is tapped.
  ///
  /// In en, this message translates to:
  /// **'This is a long ride, so your seats are at the back. The front is for people getting off sooner.'**
  String get seatsZoneBack;

  /// When a seat outside the ride's part of the vehicle is tapped.
  ///
  /// In en, this message translates to:
  /// **'This seat is kept for another length of ride. Choose one of the bright seats.'**
  String get seatsOtherRides;

  /// Screen reader label of a faded seat.
  ///
  /// In en, this message translates to:
  /// **'Seat {number}, kept for other rides'**
  String seatLabelOtherRides(String number);

  /// Under the price on Seat Selection.
  ///
  /// In en, this message translates to:
  /// **'+ {fee} service fee'**
  String seatsPlusFee(String fee);

  /// Action beside Clear: say who rides on each seat.
  ///
  /// In en, this message translates to:
  /// **'Riders'**
  String get seatsRiders;

  /// Screen reader label of the Riders action.
  ///
  /// In en, this message translates to:
  /// **'Riders: say who is travelling'**
  String get seatsRidersLabel;

  /// Title of the riders sheet.
  ///
  /// In en, this message translates to:
  /// **'Who is travelling?'**
  String get ridersTitle;

  /// Under the riders sheet's title.
  ///
  /// In en, this message translates to:
  /// **'The driver sees these names. Leave a name empty to keep the one shown.'**
  String get ridersBody;

  /// Label above one seat's fields.
  ///
  /// In en, this message translates to:
  /// **'SEAT {number}'**
  String ridersSeat(String number);

  /// Screen reader label of a name field.
  ///
  /// In en, this message translates to:
  /// **'Name, seat {number}'**
  String ridersNameLabel(String number);

  /// Hint in an emptied name field.
  ///
  /// In en, this message translates to:
  /// **'Full name'**
  String get ridersNameHint;

  /// Error under a rider's name.
  ///
  /// In en, this message translates to:
  /// **'Enter a name with at least 2 letters.'**
  String get ridersNameError;

  /// Screen reader label of a phone field.
  ///
  /// In en, this message translates to:
  /// **'Phone, seat {number}, optional'**
  String ridersPhoneLabel(String number);

  /// Hint in a rider's phone field.
  ///
  /// In en, this message translates to:
  /// **'Phone number (optional)'**
  String get ridersPhoneHint;

  /// Saves the riders sheet.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get ridersSave;

  /// Banner on Payment when the booking costs something else than Seat Selection said.
  ///
  /// In en, this message translates to:
  /// **'The fare changed from {before} to {after} while you were booking.'**
  String paymentFareChanged(String before, String after);

  /// Driver Withdraw (D9): pay held because a ticket wasn't scanned.
  ///
  /// In en, this message translates to:
  /// **'{amount} on hold'**
  String driverHeldTitle(String amount);

  /// Driver Withdraw (D9): why pay is held and how to avoid it.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{The ticket of 1 passenger wasn\'t scanned.} other{The tickets of {count} passengers weren\'t scanned.}} The TroSky team checks the trip before this is paid. Scan every ticket to be paid at once.'**
  String driverHeldBody(int count);

  /// Driver Withdraw (D9): pay held as the cash is with the driver before (decision 99).
  ///
  /// In en, this message translates to:
  /// **'Another driver took the cash of some passengers before you had the trip. The TroSky team checks it before this is paid.'**
  String get driverHeldOtherCash;

  /// Driver Withdraw: title of the sheet that proves the payout number.
  ///
  /// In en, this message translates to:
  /// **'Confirm this number'**
  String get payoutCodeTitle;

  /// Driver Withdraw: under the title, once the code is sent.
  ///
  /// In en, this message translates to:
  /// **'We send money only to a number you have confirmed. Enter the code we texted to {number}.'**
  String payoutCodeBody(String number);

  /// Driver Withdraw: while the code is being sent.
  ///
  /// In en, this message translates to:
  /// **'Sending a code to {number}…'**
  String payoutCodeSending(String number);

  /// Driver Withdraw: button that checks the code, then asks for the payout.
  ///
  /// In en, this message translates to:
  /// **'Confirm and withdraw'**
  String get payoutCodeConfirm;

  /// Seat selection: the server refuses more unpaid bookings.
  ///
  /// In en, this message translates to:
  /// **'You already have bookings waiting to be paid. Pay for one or cancel it, then book again.'**
  String get errorTooManyUnpaidBookings;

  /// Trusted contacts: the server's limit is reached.
  ///
  /// In en, this message translates to:
  /// **'You can\'t save any more contacts. Remove one first.'**
  String get trustedContactsLimit;

  /// P-25: the server refused because of open bookings.
  ///
  /// In en, this message translates to:
  /// **'You have a trip that isn\'t over, or a refund on its way. Take the trip or cancel it, and wait for any refund, before you delete your account.'**
  String get deleteAccountOpenBookings;

  /// P-25: the server refused because the wallet isn't empty.
  ///
  /// In en, this message translates to:
  /// **'You still have {amount} in your wallet. Spend it on a trip, or ask the TroSky team to return it, before you delete your account.'**
  String deleteAccountWalletBalance(String amount);

  /// P-25: the server refused because some driver pay is on hold.
  ///
  /// In en, this message translates to:
  /// **'The TroSky team is still checking some of your pay. You can delete your account once that is settled.'**
  String get deleteAccountDriverHeld;

  /// Decision 97 (no-shows, rating passengers, driver rates, history filters).
  ///
  /// In en, this message translates to:
  /// **'Not here'**
  String get driverNoShow;

  /// Decision 97 (no-shows, rating passengers, driver rates, history filters).
  ///
  /// In en, this message translates to:
  /// **'{name} isn\'t here'**
  String driverNoShowNamed(String name);

  /// Decision 97 (no-shows, rating passengers, driver rates, history filters).
  ///
  /// In en, this message translates to:
  /// **'{name} isn\'t here?'**
  String driverNoShowTitle(String name);

  /// Decision 97 (no-shows, rating passengers, driver rates, history filters).
  ///
  /// In en, this message translates to:
  /// **'Only if you came to {stop} and waited. Their seat is free from now on. TroSky puts them on the next vehicle, with no refund. If they have no moves left, their booking ends, and if they paid in the app you get a small part of it.'**
  String driverNoShowBody(String stop);

  /// Decision 97 (no-shows, rating passengers, driver rates, history filters).
  ///
  /// In en, this message translates to:
  /// **'Marked as not here. Their seat is free.'**
  String get driverNoShowDone;

  /// 409 NOT_DEPARTURE_TIME_YET: 'Not here' tapped at the first stop before the trip's time.
  ///
  /// In en, this message translates to:
  /// **'They still have until the departure time to be here.'**
  String get driverNoShowBeforeTime;

  /// Decision 97 (no-shows, rating passengers, driver rates, history filters).
  ///
  /// In en, this message translates to:
  /// **'You haven\'t reached their stop yet.'**
  String get driverNoShowTooEarly;

  /// Decision 97 (no-shows, rating passengers, driver rates, history filters).
  ///
  /// In en, this message translates to:
  /// **'This passenger has already boarded.'**
  String get driverNoShowBoarded;

  /// Decision 97 (no-shows, rating passengers, driver rates, history filters).
  ///
  /// In en, this message translates to:
  /// **'Rate'**
  String get driverRatePassenger;

  /// Decision 97 (no-shows, rating passengers, driver rates, history filters).
  ///
  /// In en, this message translates to:
  /// **'Rate {name}'**
  String driverRatePassengerNamed(String name);

  /// Decision 97 (no-shows, rating passengers, driver rates, history filters).
  ///
  /// In en, this message translates to:
  /// **'Other drivers see the average on booking requests. The passenger isn\'t told.'**
  String get driverRatePassengerBody;

  /// Decision 97 (no-shows, rating passengers, driver rates, history filters).
  ///
  /// In en, this message translates to:
  /// **'Anything to add? (optional)'**
  String get driverRatePassengerHint;

  /// Decision 97 (no-shows, rating passengers, driver rates, history filters).
  ///
  /// In en, this message translates to:
  /// **'Send rating'**
  String get driverRatePassengerSend;

  /// Decision 97 (no-shows, rating passengers, driver rates, history filters).
  ///
  /// In en, this message translates to:
  /// **'You can rate them once their ride is over.'**
  String get driverRatePassengerNotYet;

  /// Decision 97 (no-shows, rating passengers, driver rates, history filters).
  ///
  /// In en, this message translates to:
  /// **'Thanks, your rating is saved.'**
  String get driverRatePassengerDone;

  /// Decision 97 (no-shows, rating passengers, driver rates, history filters).
  ///
  /// In en, this message translates to:
  /// **'★ {score} ({count})'**
  String driverRequestRating(String score, int count);

  /// Decision 97 (no-shows, rating passengers, driver rates, history filters).
  ///
  /// In en, this message translates to:
  /// **'Rated {score} out of 5 by {count, plural, =1{1 driver} other{{count} drivers}}'**
  String driverRequestRatingLabel(String score, int count);

  /// Decision 97 (no-shows, rating passengers, driver rates, history filters).
  ///
  /// In en, this message translates to:
  /// **'Last 30 days'**
  String get driverPerformanceTitle;

  /// Decision 97 (no-shows, rating passengers, driver rates, history filters).
  ///
  /// In en, this message translates to:
  /// **'Your acceptance and cancellation rates show here once you answer requests.'**
  String get driverPerformanceNone;

  /// Decision 97 (no-shows, rating passengers, driver rates, history filters).
  ///
  /// In en, this message translates to:
  /// **'{percent}%'**
  String driverPerformancePercent(int percent);

  /// Decision 97 (no-shows, rating passengers, driver rates, history filters).
  ///
  /// In en, this message translates to:
  /// **'Requests accepted'**
  String get driverPerformanceAccepted;

  /// Decision 97 (no-shows, rating passengers, driver rates, history filters).
  ///
  /// In en, this message translates to:
  /// **'{accepted} of {total}'**
  String driverPerformanceAcceptedOf(int accepted, int total);

  /// Decision 97 (no-shows, rating passengers, driver rates, history filters).
  ///
  /// In en, this message translates to:
  /// **'Trips given back'**
  String get driverPerformanceCancelled;

  /// Decision 97 (no-shows, rating passengers, driver rates, history filters).
  ///
  /// In en, this message translates to:
  /// **'{cancelled} of {total}'**
  String driverPerformanceCancelledOf(int cancelled, int total);

  /// Decision 97 (no-shows, rating passengers, driver rates, history filters).
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get driverHistoryAll;

  /// Decision 97 (no-shows, rating passengers, driver rates, history filters).
  ///
  /// In en, this message translates to:
  /// **'Any date'**
  String get driverHistoryAnyDate;

  /// Decision 97 (no-shows, rating passengers, driver rates, history filters).
  ///
  /// In en, this message translates to:
  /// **'{from} – {to}'**
  String driverHistoryDates(String from, String to);

  /// Decision 97 (no-shows, rating passengers, driver rates, history filters).
  ///
  /// In en, this message translates to:
  /// **'Show every date'**
  String get driverHistoryClearDates;

  /// Decision 97 (no-shows, rating passengers, driver rates, history filters).
  ///
  /// In en, this message translates to:
  /// **'No trips match these filters.'**
  String get driverHistoryNoMatch;

  /// Decision 97 (no-shows, rating passengers, driver rates, history filters).
  ///
  /// In en, this message translates to:
  /// **'Next vehicle soon'**
  String get bookingStatusNextVehicle;

  /// Decision 97 (no-shows, rating passengers, driver rates, history filters).
  ///
  /// In en, this message translates to:
  /// **'You weren\'t there when your vehicle came. We\'ll put you on the next one with a free seat and tell you which. There\'s nothing more to pay.'**
  String get bookingMissedWaiting;

  /// The same for a booking to be paid in cash (decisions 97 and 99).
  ///
  /// In en, this message translates to:
  /// **'You weren\'t there when your vehicle came. We\'ll put you on the next one with a free seat and tell you which. You pay its driver.'**
  String get bookingMissedWaitingCash;

  /// Decisions 100 and 102: no moves left, a few minutes to cancel, and part of the money comes back.
  ///
  /// In en, this message translates to:
  /// **'You missed the last vehicle we could move you to. Cancel by {time}, or we\'ll cancel the booking for you. Either way, {refund} of the {paid} you paid comes back.'**
  String bookingMissedLast(String time, String refund, String paid);

  /// The same for a booking to be paid in cash (decisions 97 and 99).
  ///
  /// In en, this message translates to:
  /// **'You missed the last vehicle we could move you to. Cancel by {time}, or we\'ll cancel the booking for you. There\'s nothing to pay.'**
  String bookingMissedLastCash(String time);

  /// Chip on a booking with no moves left (decision 97).
  ///
  /// In en, this message translates to:
  /// **'Missed'**
  String get bookingStatusMissed;

  /// Decision 97 (no-shows, rating passengers, driver rates, history filters).
  ///
  /// In en, this message translates to:
  /// **'You weren\'t there when your vehicle came, so we moved you to {plate}. Your ticket works on this one.'**
  String bookingMissedMovedTo(String plate);

  /// Decision 97 (no-shows, rating passengers, driver rates, history filters).
  ///
  /// In en, this message translates to:
  /// **'You weren\'t there when your vehicle came, so we moved you to this one. Your ticket works on it.'**
  String get bookingMissedMoved;

  /// Decision 97 (no-shows, rating passengers, driver rates, history filters).
  ///
  /// In en, this message translates to:
  /// **'You weren\'t there when your vehicle came, so there is no refund.'**
  String get bookingMissedEnded;

  /// Decision 102: they had asked to cancel before the last miss.
  ///
  /// In en, this message translates to:
  /// **'You missed the last vehicle we could move you to. Our team is looking at your request to cancel, and {refund} of the {paid} you paid comes back.'**
  String bookingMissedDeciding(String refund, String paid);

  /// Decision 102: the refund line below says how much.
  ///
  /// In en, this message translates to:
  /// **'You missed the last vehicle we could move you to, so the booking ended and part of what you paid comes back.'**
  String get bookingMissedPartBack;

  /// The same for a booking to be paid in cash (decisions 97 and 99).
  ///
  /// In en, this message translates to:
  /// **'You weren\'t there when your vehicle came. There\'s nothing to pay.'**
  String get bookingMissedEndedCash;

  /// Decision 97 (no-shows, rating passengers, driver rates, history filters).
  ///
  /// In en, this message translates to:
  /// **'No refund'**
  String get cancelNoRefundTitle;

  /// Decision 97 (no-shows, rating passengers, driver rates, history filters).
  ///
  /// In en, this message translates to:
  /// **'You already missed a vehicle on this ticket. If you cancel, the ticket ends and nothing comes back.'**
  String get cancelNoRefundBody;

  /// Title of the waiting list card under results with no seat.
  ///
  /// In en, this message translates to:
  /// **'No seat? Join the waiting list'**
  String get waitingOfferTitle;

  /// What joining the waiting list does.
  ///
  /// In en, this message translates to:
  /// **'{seats, plural, =1{If a seat comes free that day, we\'ll tell you in turn. We can\'t hold it, so book quickly.} other{If {seats} seats come free that day, we\'ll tell you in turn. We can\'t hold them, so book quickly.}}'**
  String waitingOfferBody(int seats);

  /// Waiting list card when the search started from the current location.
  ///
  /// In en, this message translates to:
  /// **'Choose the stop you\'ll board at to join the waiting list.'**
  String get waitingNeedsPickup;

  /// Button.
  ///
  /// In en, this message translates to:
  /// **'Join the waiting list'**
  String get waitingJoin;

  /// Joining refused: seats are available (409 SEATS_AVAILABLE).
  ///
  /// In en, this message translates to:
  /// **'A vehicle has free seats. Search again to see it.'**
  String get waitingSeatsFree;

  /// 409 WAITING_LIST_LIMIT.
  ///
  /// In en, this message translates to:
  /// **'You\'re on as many waiting lists as you can be. Leave one in Trips first.'**
  String get waitingLimit;

  /// 409 NO_ROUTE, title.
  ///
  /// In en, this message translates to:
  /// **'TroSky doesn\'t run this ride yet'**
  String get waitingNoRouteTitle;

  /// 409 NO_ROUTE, body.
  ///
  /// In en, this message translates to:
  /// **'Tell us you want it. We add routes where people ask for them.'**
  String get waitingNoRouteBody;

  /// Status chip of a place on the waiting list.
  ///
  /// In en, this message translates to:
  /// **'Waiting'**
  String get waitingChip;

  /// Status chip when a seat came free for them.
  ///
  /// In en, this message translates to:
  /// **'Seat free'**
  String get waitingChipOffered;

  /// The day and seats waited for.
  ///
  /// In en, this message translates to:
  /// **'{seats, plural, =1{{day} · 1 seat} other{{day} · {seats} seats}}'**
  String waitingWhen(String day, int seats);

  /// Place in the queue.
  ///
  /// In en, this message translates to:
  /// **'{people, plural, =0{You\'re next. We\'ll tell you when a seat comes free.} =1{1 person is ahead of you.} other{{people} people are ahead of you.}}'**
  String waitingAhead(int people);

  /// A seat came free for them.
  ///
  /// In en, this message translates to:
  /// **'{seats, plural, =1{A seat is free. It\'s your turn until {time}, but we can\'t hold it.} other{{seats} seats are free. It\'s your turn until {time}, but we can\'t hold them.}}'**
  String waitingOffered(int seats, String time);

  /// Button when a seat is free.
  ///
  /// In en, this message translates to:
  /// **'Book now'**
  String get waitingBook;

  /// Button to stop waiting.
  ///
  /// In en, this message translates to:
  /// **'Leave the list'**
  String get waitingLeave;

  /// Cancel leaving the waiting list.
  ///
  /// In en, this message translates to:
  /// **'Keep my place'**
  String get waitingStay;

  /// Confirmation title.
  ///
  /// In en, this message translates to:
  /// **'Leave the waiting list?'**
  String get waitingLeaveTitle;

  /// Confirmation body.
  ///
  /// In en, this message translates to:
  /// **'You\'ll lose your place. If you join again, you start at the back.'**
  String get waitingLeaveBody;

  /// Link and button that open Ask for a route.
  ///
  /// In en, this message translates to:
  /// **'Ask for this route'**
  String get routeRequestAsk;

  /// App bar title.
  ///
  /// In en, this message translates to:
  /// **'Ask for a route'**
  String get routeRequestTitle;

  /// Lead.
  ///
  /// In en, this message translates to:
  /// **'Where would you ride if TroSky went there? We\'ll tell you when it does.'**
  String get routeRequestIntro;

  /// Label of the note field.
  ///
  /// In en, this message translates to:
  /// **'When, or anything else (optional)'**
  String get routeRequestNoteLabel;

  /// Field error.
  ///
  /// In en, this message translates to:
  /// **'Enter the name of the place.'**
  String get routeRequestNameNeeded;

  /// 422 SAME_PLACE.
  ///
  /// In en, this message translates to:
  /// **'Choose two different places.'**
  String get routeRequestSamePlace;

  /// Primary button.
  ///
  /// In en, this message translates to:
  /// **'Send request'**
  String get routeRequestSend;

  /// Shown after sending.
  ///
  /// In en, this message translates to:
  /// **'Thank you. We\'ve got your request.'**
  String get routeRequestSent;

  /// Label of the list of earlier requests.
  ///
  /// In en, this message translates to:
  /// **'YOUR REQUESTS'**
  String get routeRequestMine;

  /// Load error.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t load your requests.'**
  String get routeRequestLoadFailed;

  /// Status chip: not decided yet.
  ///
  /// In en, this message translates to:
  /// **'Asked'**
  String get routeRequestOpen;

  /// Status chip.
  ///
  /// In en, this message translates to:
  /// **'Planned'**
  String get routeRequestPlanned;

  /// Status chip.
  ///
  /// In en, this message translates to:
  /// **'Running now'**
  String get routeRequestAdded;

  /// Status chip.
  ///
  /// In en, this message translates to:
  /// **'Not for now'**
  String get routeRequestDeclined;

  /// Title and Privacy & security row.
  ///
  /// In en, this message translates to:
  /// **'Change phone number'**
  String get changePhoneTitle;

  /// Lead.
  ///
  /// In en, this message translates to:
  /// **'You sign in with this number. We\'ll send a 6-digit code to confirm the new one.'**
  String get changePhoneIntro;

  /// Read-only field.
  ///
  /// In en, this message translates to:
  /// **'Current number'**
  String get changePhoneCurrentLabel;

  /// Field label.
  ///
  /// In en, this message translates to:
  /// **'New phone number'**
  String get changePhoneNewLabel;

  /// 409 PHONE_UNCHANGED.
  ///
  /// In en, this message translates to:
  /// **'That is already your number.'**
  String get changePhoneSame;

  /// 409 PHONE_ALREADY_REGISTERED.
  ///
  /// In en, this message translates to:
  /// **'This number is already linked to another TroSky account.'**
  String get changePhoneTaken;

  /// 409 EMAIL_REQUIRED.
  ///
  /// In en, this message translates to:
  /// **'Add an email address to your account first. The code is sent there.'**
  String get changePhoneEmailNeeded;

  /// Title of the code step.
  ///
  /// In en, this message translates to:
  /// **'Confirm your new number'**
  String get changePhoneVerifyTitle;

  /// Primary button of the code step.
  ///
  /// In en, this message translates to:
  /// **'Confirm new number'**
  String get changePhoneConfirm;

  /// Toast after the change.
  ///
  /// In en, this message translates to:
  /// **'Phone number changed. Sign in with it from now on.'**
  String get changePhoneDone;

  /// Note under the phone number in Personal information.
  ///
  /// In en, this message translates to:
  /// **'You sign in with this number.'**
  String get piiPhoneNote;

  /// Button beside the phone number in Personal information.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get piiPhoneChange;

  /// Way to pay: cash to the driver.
  ///
  /// In en, this message translates to:
  /// **'Cash'**
  String get payCash;

  /// Under Cash on Payment.
  ///
  /// In en, this message translates to:
  /// **'{amount} to the driver on the trip'**
  String payCashDetail(String amount);

  /// Price of a way to pay in the app, under it in the method sheet.
  ///
  /// In en, this message translates to:
  /// **'{amount}, you save {saving}'**
  String payOptionSaving(String amount, String saving);

  /// Under the chosen way to pay in the app.
  ///
  /// In en, this message translates to:
  /// **'You save {saving}'**
  String payYouSave(String saving);

  /// Under Cash when it is chosen.
  ///
  /// In en, this message translates to:
  /// **'Pay in the app to save {saving}'**
  String payCashSaveHint(String saving);

  /// Method sheet subtitle when paying in the app costs less.
  ///
  /// In en, this message translates to:
  /// **'Pay with MoMo or your wallet and save {saving} on the cash price.'**
  String payMethodSheetSaving(String saving);

  /// Payment button for cash.
  ///
  /// In en, this message translates to:
  /// **'Book, pay {amount} in cash'**
  String payCashButton(String amount);

  /// Payment outcome for cash.
  ///
  /// In en, this message translates to:
  /// **'Your seats are booked'**
  String get payCashBookedTitle;

  /// Payment outcome for cash.
  ///
  /// In en, this message translates to:
  /// **'Pay the driver {amount} in cash on the trip. Have the exact amount ready if you can.'**
  String payCashBookedBody(String amount);

  /// Cash refused, reason unknown.
  ///
  /// In en, this message translates to:
  /// **'Cash isn\'t available for this booking.'**
  String get payCashRefused;

  /// Cash switched off.
  ///
  /// In en, this message translates to:
  /// **'Cash isn\'t available right now.'**
  String get payCashOff;

  /// Cash refused: many seats.
  ///
  /// In en, this message translates to:
  /// **'This is too many seats to pay in cash.'**
  String get payCashTooManySeats;

  /// Cash refused: one cash booking at a time, until its trip ends.
  ///
  /// In en, this message translates to:
  /// **'Your other cash trip isn\'t finished yet.'**
  String get payCashAlreadyOpen;

  /// Cash refused: reported unpaid.
  ///
  /// In en, this message translates to:
  /// **'Cash is off for you for now: drivers reported cash trips you missed or didn\'t pay for.'**
  String get payCashUnpaidBefore;

  /// Cash refused: the driver can't take it.
  ///
  /// In en, this message translates to:
  /// **'This trip doesn\'t take cash.'**
  String get payCashNotTaken;

  /// Cash refused: the trip has ended.
  ///
  /// In en, this message translates to:
  /// **'This trip is over.'**
  String get payCashTripOver;

  /// Booking chip: to be paid to the driver.
  ///
  /// In en, this message translates to:
  /// **'Cash · Upcoming'**
  String get bookingStatusCashUpcoming;

  /// Booking chip: to be paid to the driver, trip under way.
  ///
  /// In en, this message translates to:
  /// **'Cash · On the way'**
  String get bookingStatusCashUnderWay;

  /// Fare breakdown line.
  ///
  /// In en, this message translates to:
  /// **'Discount for paying in the app'**
  String get bookingAppDiscount;

  /// An amount taken off.
  ///
  /// In en, this message translates to:
  /// **'-{amount}'**
  String bookingAmountOff(String amount);

  /// Fare breakdown: how it was paid.
  ///
  /// In en, this message translates to:
  /// **'Paid with'**
  String get bookingPaidWith;

  /// Booking details and ticket.
  ///
  /// In en, this message translates to:
  /// **'Pay the driver {amount} in cash on the trip.'**
  String bookingCashDue(String amount);

  /// Booking details and ticket.
  ///
  /// In en, this message translates to:
  /// **'The driver said the cash wasn\'t paid. If you did pay, contact support.'**
  String get bookingCashNotPaid;

  /// Cancel sheet for an unpaid cash booking.
  ///
  /// In en, this message translates to:
  /// **'Nothing to refund'**
  String get cancelCashTitle;

  /// Cancel sheet for an unpaid cash booking.
  ///
  /// In en, this message translates to:
  /// **'You were going to pay the driver in cash, so you haven\'t been charged.'**
  String get cancelCashBody;

  /// Shared receipt line.
  ///
  /// In en, this message translates to:
  /// **'Discount for paying in the app: -{amount}'**
  String receiptDiscount(String amount);

  /// Wallet entry: cash a driver kept, taken off the balance.
  ///
  /// In en, this message translates to:
  /// **'Cash you collected'**
  String get walletKindCashCollected;

  /// Driver manifest.
  ///
  /// In en, this message translates to:
  /// **'{seats, plural, one{Collect {amount} in cash} other{Collect {amount} in cash for {seats} seats}}'**
  String driverCashCollect(String amount, int seats);

  /// Driver manifest: the cash came.
  ///
  /// In en, this message translates to:
  /// **'Received'**
  String get driverCashReceived;

  /// Driver manifest: the cash didn't come.
  ///
  /// In en, this message translates to:
  /// **'Not paid'**
  String get driverCashNotPaid;

  /// Driver manifest.
  ///
  /// In en, this message translates to:
  /// **'Cash received: {amount}'**
  String driverCashReceivedAmount(String amount);

  /// Driver manifest.
  ///
  /// In en, this message translates to:
  /// **'Cash not paid: {amount}'**
  String driverCashNotPaidAmount(String amount);

  /// Screen reader label of a cash answer.
  ///
  /// In en, this message translates to:
  /// **'{answer}: {amount} from {name}'**
  String driverCashAnswerNamed(String answer, String amount, String name);

  /// Confirms Not paid.
  ///
  /// In en, this message translates to:
  /// **'Not paid {amount}?'**
  String driverCashNotPaidTitle(String amount);

  /// Confirms Not paid.
  ///
  /// In en, this message translates to:
  /// **'You earn nothing for this booking, and we tell the passenger. You can change it until the trip ends.'**
  String get driverCashNotPaidBody;

  /// Complete trip dialog.
  ///
  /// In en, this message translates to:
  /// **'{amount} in cash has no answer yet and will count as received. If someone didn\'t pay, go back and tap Not paid first.'**
  String driverCompleteTripCash(String amount);

  /// Cash and missed vehicles (decisions 97 and 99).
  ///
  /// In en, this message translates to:
  /// **'Passengers not there'**
  String get bookingNotThere;

  /// Cash and missed vehicles (decisions 97 and 99).
  ///
  /// In en, this message translates to:
  /// **'Passengers not there: -{amount}'**
  String receiptNotThere(String amount);

  /// Cash and missed vehicles (decisions 97 and 99).
  ///
  /// In en, this message translates to:
  /// **'You said you received this booking\'s cash, so someone was there. If nobody paid you, choose Not paid first.'**
  String get driverCashAlreadyReceived;

  /// Cash and missed vehicles (decisions 97 and 99).
  ///
  /// In en, this message translates to:
  /// **'They missed your vehicle, so the driver of their next one collects this cash.'**
  String get driverCashNextDriver;

  /// Cash answer refused.
  ///
  /// In en, this message translates to:
  /// **'This ride is over, so its cash can\'t be changed here. Contact the TroSky team.'**
  String get driverCashSettled;

  /// Cash answer refused.
  ///
  /// In en, this message translates to:
  /// **'You can confirm cash once boarding has started.'**
  String get driverCashNotYet;

  /// Cash answer refused.
  ///
  /// In en, this message translates to:
  /// **'This booking isn\'t paid in cash.'**
  String get driverCashNotCash;

  /// Declining a trip refused.
  ///
  /// In en, this message translates to:
  /// **'First say whether you received the cash from the passengers aboard.'**
  String get driverCashNotAnswered;

  /// Cash answer refused.
  ///
  /// In en, this message translates to:
  /// **'Another driver took this cash before you had the trip.'**
  String get driverCashOtherDriver;

  /// Withdraw screen: the balance is below zero.
  ///
  /// In en, this message translates to:
  /// **'You owe TroSky'**
  String get driverOwedLabel;

  /// Withdraw screen: the balance is below zero.
  ///
  /// In en, this message translates to:
  /// **'You kept cash fares, so TroSky\'s part comes out of your balance. The {amount} is paid from your next MoMo and wallet trips, or you can pay it now.'**
  String driverOwedBody(String amount);

  /// Withdraw screen: pays what is owed.
  ///
  /// In en, this message translates to:
  /// **'Pay with MTN MoMo'**
  String get driverOwedTopUp;

  /// Delete account, a driver who owes money.
  ///
  /// In en, this message translates to:
  /// **'You owe TroSky {amount} from cash trips. Pay it before you delete your account.'**
  String deleteAccountOwes(String amount);

  /// Call screen, while this phone rings.
  ///
  /// In en, this message translates to:
  /// **'Incoming call'**
  String get callIncoming;

  /// Call screen, before their phone rings.
  ///
  /// In en, this message translates to:
  /// **'Calling…'**
  String get callCalling;

  /// Call screen, while their phone rings.
  ///
  /// In en, this message translates to:
  /// **'Ringing…'**
  String get callRinging;

  /// Call screen, picked up but no sound yet.
  ///
  /// In en, this message translates to:
  /// **'Connecting…'**
  String get callConnecting;

  /// Call screen, one of the two is offline for the moment.
  ///
  /// In en, this message translates to:
  /// **'Connection lost. Reconnecting…'**
  String get callReconnecting;

  /// Call screen, who the other person is.
  ///
  /// In en, this message translates to:
  /// **'Your driver'**
  String get callYourDriver;

  /// Call screen, who the other person is.
  ///
  /// In en, this message translates to:
  /// **'Your passenger'**
  String get callYourPassenger;

  /// Call screen, small text under the state.
  ///
  /// In en, this message translates to:
  /// **'Your phone numbers stay private.'**
  String get callNumbersHidden;

  /// Call screen button.
  ///
  /// In en, this message translates to:
  /// **'Answer'**
  String get callAnswer;

  /// Call screen button.
  ///
  /// In en, this message translates to:
  /// **'Decline'**
  String get callDecline;

  /// Call screen button.
  ///
  /// In en, this message translates to:
  /// **'End call'**
  String get callHangUp;

  /// Call screen toggle for the microphone.
  ///
  /// In en, this message translates to:
  /// **'Mute'**
  String get callMute;

  /// Call screen toggle for the loudspeaker.
  ///
  /// In en, this message translates to:
  /// **'Speaker'**
  String get callSpeaker;

  /// Call screen button that keeps the call going behind the app.
  ///
  /// In en, this message translates to:
  /// **'Use the app'**
  String get callMinimise;

  /// Call screen button after an unanswered or failed call.
  ///
  /// In en, this message translates to:
  /// **'Call again'**
  String get callAgain;

  /// Call screen button after a call.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get callClose;

  /// Call screen button when the microphone is blocked.
  ///
  /// In en, this message translates to:
  /// **'Open settings'**
  String get callOpenSettings;

  /// Call screen.
  ///
  /// In en, this message translates to:
  /// **'Call ended'**
  String get callEnded;

  /// Call screen, the other person declined.
  ///
  /// In en, this message translates to:
  /// **'They can\'t talk right now.'**
  String get callDeclined;

  /// Call screen.
  ///
  /// In en, this message translates to:
  /// **'No answer.'**
  String get callNoAnswer;

  /// Call screen, the caller stopped ringing.
  ///
  /// In en, this message translates to:
  /// **'They hung up.'**
  String get callGaveUp;

  /// Call screen.
  ///
  /// In en, this message translates to:
  /// **'Answered on your other phone.'**
  String get callElsewhere;

  /// Call screen.
  ///
  /// In en, this message translates to:
  /// **'They\'re on another call. Try again shortly.'**
  String get callBusy;

  /// Call screen, too early or too late.
  ///
  /// In en, this message translates to:
  /// **'You can call each other from shortly before departure until the trip ends.'**
  String get callClosed;

  /// Call screen, the server has no call service.
  ///
  /// In en, this message translates to:
  /// **'Calls aren\'t available yet.'**
  String get callUnavailable;

  /// Call screen, microphone refused.
  ///
  /// In en, this message translates to:
  /// **'TroSky needs the microphone for calls. Allow it in your phone\'s settings, then try again.'**
  String get callNoMicrophone;

  /// Call screen.
  ///
  /// In en, this message translates to:
  /// **'No connection. Check your internet and try again.'**
  String get callOffline;

  /// Call screen, rate limited.
  ///
  /// In en, this message translates to:
  /// **'Too many calls in a short time. Try again in a few minutes.'**
  String get callTooMany;

  /// Call screen, the connection went.
  ///
  /// In en, this message translates to:
  /// **'The call was cut off.'**
  String get callLost;

  /// Call screen.
  ///
  /// In en, this message translates to:
  /// **'The call didn\'t go through. Try again.'**
  String get callFailed;

  /// Notification title. No names: it shows on a locked phone.
  ///
  /// In en, this message translates to:
  /// **'Your driver is calling'**
  String get callNotifyDriver;

  /// Notification title. No names: it shows on a locked phone.
  ///
  /// In en, this message translates to:
  /// **'Your passenger is calling'**
  String get callNotifyPassenger;

  /// Notification body for an incoming call.
  ///
  /// In en, this message translates to:
  /// **'Tap to answer in TroSky.'**
  String get callNotifyBody;

  /// Notification title during a call.
  ///
  /// In en, this message translates to:
  /// **'Call in progress'**
  String get callNotifyOngoing;

  /// Notification body during a call.
  ///
  /// In en, this message translates to:
  /// **'Tap to return to it.'**
  String get callNotifyReturn;

  /// Bar at the top while a call goes on behind the app.
  ///
  /// In en, this message translates to:
  /// **'On a call with {name}. Tap to return.'**
  String callReturn(String name);

  /// Bar at the top while this phone rings behind the app.
  ///
  /// In en, this message translates to:
  /// **'{name} is calling. Tap to answer.'**
  String callReturnIncoming(String name);

  /// Screen reader label of the phone icon by a passenger.
  ///
  /// In en, this message translates to:
  /// **'Call {name}'**
  String driverCallNamed(String name);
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
      <String>['en', 'fr'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'fr':
      return AppLocalizationsFr();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
