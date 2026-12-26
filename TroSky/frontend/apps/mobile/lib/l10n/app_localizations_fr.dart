// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for French (`fr`).
class AppLocalizationsFr extends AppLocalizations {
  AppLocalizationsFr([String locale = 'fr']) : super(locale);

  @override
  String get splashTagline => 'Votre trajet. À l’heure.';

  @override
  String get splashSubtitle => 'La plateforme de transport partagé du Ghana';

  @override
  String get splashLoading => 'Chargement';

  @override
  String get onboardingSkip => 'Passer';

  @override
  String get onboardingNext => 'Suivant';

  @override
  String get onboardingGetStarted => 'Commencer';

  @override
  String onboardingPageOf(int page, int count) {
    return 'Page $page sur $count';
  }

  @override
  String get onboarding1Title => 'Réservez une place,\npas toute la voiture';

  @override
  String get onboarding1Body =>
      'Trouvez un véhicule partagé qui va dans votre direction, réservez une seule place et partagez le prix avec les autres passagers.';

  @override
  String get onboarding2Title => 'Partagez le trajet,\npartagez le prix';

  @override
  String get onboarding2Body =>
      'Plus il y a de passagers à bord, plus le coût est partagé : vous payez une fraction du prix d’une course privée.';

  @override
  String get onboarding3Title => 'Abonnez-vous pour\nvos trajets quotidiens';

  @override
  String get onboarding3Body =>
      'Programmez vos trajets réguliers : votre véhicule, garanti, chaque matin et chaque soir.';

  @override
  String get welcomeTitle => 'Bienvenue sur TroSky';

  @override
  String get welcomeSubtitle => 'Votre trajet. À l’heure. À chaque fois.';

  @override
  String get phoneLabel => 'NUMÉRO DE TÉLÉPHONE';

  @override
  String get phoneHint => 'XX XXX XXXX';

  @override
  String get phoneCountry => 'Pays : Ghana, +233';

  @override
  String get countrySheetTitle => 'Pays';

  @override
  String get countryGhana => 'Ghana (+233)';

  @override
  String get countryOnlyGhana =>
      'TroSky n’est disponible qu’au Ghana pour le moment.';

  @override
  String get welcomeContinue => 'Continuer';

  @override
  String get welcomeOrContinueWith => 'ou continuer avec';

  @override
  String get welcomeContinueWithEmail => 'Continuer avec l’e-mail';

  @override
  String get welcomeGhanaCardBefore => 'Vous pouvez vérifier votre ';

  @override
  String get welcomeGhanaCardHighlight => 'Ghana Card';

  @override
  String get welcomeGhanaCardAfter =>
      ' pour plus de confiance et des plafonds de portefeuille plus élevés.';

  @override
  String get welcomeHaveAccount => 'Vous avez déjà un compte ?';

  @override
  String get welcomeSignIn => 'Se connecter';

  @override
  String get welcomeDriverPrompt => 'Vous conduisez pour TroSky ?';

  @override
  String get welcomeDriverAction => 'S’inscrire comme chauffeur';

  @override
  String get welcomeDriverModePrompt => 'Inscription comme chauffeur.';

  @override
  String get welcomeDriverModeAction => 'S’inscrire plutôt comme passager';

  @override
  String get detailsTitle => 'Vos informations';

  @override
  String get detailsSubtitle =>
      'Encore quelques informations pour créer votre compte.';

  @override
  String get detailsSubtitleDriver =>
      'Encore quelques informations pour créer votre compte chauffeur.';

  @override
  String get nameLabel => 'NOM COMPLET';

  @override
  String get nameHint => 'ex. Ama Mensah';

  @override
  String get emailLabel => 'E-MAIL';

  @override
  String get emailHint => 'vous@gmail.com';

  @override
  String get emailHelper => 'Utilisez votre adresse Gmail';

  @override
  String get passwordLabel => 'MOT DE PASSE';

  @override
  String get passwordHint => 'Au moins 8 caractères';

  @override
  String get passwordShow => 'Afficher';

  @override
  String get passwordHide => 'Masquer';

  @override
  String get passwordRuleLength => 'Au moins 8 caractères';

  @override
  String get passwordRuleUpper => 'Une lettre majuscule';

  @override
  String get passwordRuleLower => 'Une lettre minuscule';

  @override
  String get passwordRuleDigit => 'Un chiffre';

  @override
  String get detailsCreateAccount => 'Créer un compte';

  @override
  String get detailsLocationTitle => 'Confirmez que vous êtes au Ghana';

  @override
  String get detailsLocationBody =>
      'TroSky n’est disponible qu’au Ghana pour le moment. Pour créer votre compte, nous vérifions votre position une seule fois. Elle n’est pas enregistrée.';

  @override
  String get detailsLocationNeeded =>
      'TroSky a besoin de votre position une seule fois pour confirmer que vous êtes au Ghana.';

  @override
  String get detailsLocationBlocked =>
      'TroSky a besoin de votre position une seule fois pour confirmer que vous êtes au Ghana. La localisation est bloquée pour TroSky : autorisez-la dans les Paramètres.';

  @override
  String get detailsLocationServiceOff =>
      'TroSky a besoin de votre position une seule fois pour confirmer que vous êtes au Ghana. Activez la localisation de votre téléphone, puis réessayez.';

  @override
  String get detailsLocationNotFound =>
      'TroSky n’a pas pu trouver votre position pour confirmer que vous êtes au Ghana. Réessayez dans un instant.';

  @override
  String get detailsLocationNotServed =>
      'TroSky n’est disponible qu’au Ghana pour le moment.';

  @override
  String get detailsTryAgain => 'Réessayer';

  @override
  String get detailsOpenSettings => 'Ouvrir les paramètres';

  @override
  String get codeTitle => 'Saisissez le code';

  @override
  String codeSentByText(String target) {
    return 'Code envoyé par SMS au $target';
  }

  @override
  String codeSentByEmail(String target) {
    return 'Code envoyé par e-mail à $target';
  }

  @override
  String get codeSentToAccountEmail =>
      'Code envoyé à l’adresse e-mail de votre compte';

  @override
  String get codeFieldLabel => 'Code à 6 chiffres';

  @override
  String get codeVerify => 'Vérifier';

  @override
  String get codeResend => 'Renvoyer le code';

  @override
  String get codeResendPrompt => 'Vous ne l’avez pas reçu ?';

  @override
  String codeResendIn(int seconds) {
    return 'Renvoyer le code dans $seconds s';
  }

  @override
  String get codeResent => 'Un nouveau code est en route.';

  @override
  String get codeNoAccountHint =>
      'Pas de code ? Vérifiez que ce numéro a un compte TroSky.';

  @override
  String get signInTitle => 'Bon retour';

  @override
  String get signInSubtitle => 'Connectez-vous pour continuer votre trajet.';

  @override
  String get signInUseEmail => 'Utiliser plutôt l’e-mail';

  @override
  String get signInUsePhone => 'Utiliser plutôt le téléphone';

  @override
  String get signInButton => 'Se connecter';

  @override
  String get signInForgotPrompt => 'Mot de passe oublié ?';

  @override
  String get signInWithCode => 'Se connecter avec un code';

  @override
  String get signInNewPrompt => 'Nouveau sur TroSky ?';

  @override
  String get signInCreateAccount => 'Créer un compte';

  @override
  String get signInCodeTitle => 'Se connecter avec un code';

  @override
  String get signInCodeSubtitle => 'Nous vous enverrons un code.';

  @override
  String get signInSendCode => 'Envoyer le code';

  @override
  String get signInUsePassword => 'Utiliser plutôt mon mot de passe';

  @override
  String get backLabel => 'Retour';

  @override
  String get errorPhoneInvalid =>
      'Saisissez un numéro de téléphone ghanéen valide.';

  @override
  String get errorNameRequired => 'Saisissez votre nom complet.';

  @override
  String get errorEmailInvalid => 'Saisissez une adresse e-mail valide.';

  @override
  String errorEmailDomain(String domains) {
    return 'Utilisez votre adresse Gmail ($domains).';
  }

  @override
  String get errorEmailTaken => 'Cet e-mail a déjà un compte TroSky.';

  @override
  String get errorPhoneTaken => 'Ce numéro a déjà un compte TroSky.';

  @override
  String get errorPasswordRules =>
      'Votre mot de passe doit respecter ces quatre règles.';

  @override
  String get errorPasswordRequired => 'Saisissez votre mot de passe.';

  @override
  String get errorInvalidCredentials =>
      'Ce numéro de téléphone, cet e-mail ou ce mot de passe n’est pas correct.';

  @override
  String errorAccountLocked(String time) {
    return 'Trop de mots de passe incorrects. Réessayez après $time.';
  }

  @override
  String get errorAccountSuspended =>
      'Ce compte est suspendu. Contactez l’assistance TroSky.';

  @override
  String errorRateLimited(int seconds) {
    return 'Trop de tentatives. Attendez $seconds s et réessayez.';
  }

  @override
  String get errorRateLimitedNoTime =>
      'Trop de tentatives. Attendez un instant et réessayez.';

  @override
  String errorRateLimitedMinutes(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: 'Trop de tentatives. Attendez $minutes minutes et réessayez.',
      one: 'Trop de tentatives. Attendez une minute et réessayez.',
    );
    return '$_temp0';
  }

  @override
  String errorRateLimitedHours(int hours) {
    String _temp0 = intl.Intl.pluralLogic(
      hours,
      locale: localeName,
      other: 'Trop de tentatives. Attendez $hours heures et réessayez.',
      one: 'Trop de tentatives. Attendez une heure et réessayez.',
    );
    return '$_temp0';
  }

  @override
  String get errorNetwork =>
      'Pas de connexion. Vérifiez votre accès à Internet et réessayez.';

  @override
  String get errorTimeout => 'Le réseau est lent en ce moment. Réessayez.';

  @override
  String get errorGeneric => 'Un problème est survenu. Réessayez.';

  @override
  String get errorCodeInvalid =>
      'Ce code n’est pas correct. Vérifiez-le et réessayez.';

  @override
  String get errorCodeExpired => 'Code expiré : demandez-en un autre';

  @override
  String get errorCodeAttempts =>
      'Trop de codes incorrects. Demandez un nouveau code.';

  @override
  String get errorCodeMissing =>
      'Ce code n’est plus valide. Demandez-en un nouveau.';

  @override
  String get errorNoAccount => 'Aucun compte pour ce numéro';

  @override
  String get roleNotDriverTitle =>
      'Ce compte n’est pas encore un compte chauffeur';

  @override
  String get roleNotDriverBody =>
      'Devenez chauffeur pour conduire avec TroSky, ou continuez comme passager.';

  @override
  String get roleBecomeDriver => 'Devenir chauffeur';

  @override
  String get roleContinuePassenger => 'Continuer comme passager';

  @override
  String get roleDriverAccountTitle => 'Ceci est un compte chauffeur';

  @override
  String get roleDriverAccountBody =>
      'Passez en mode chauffeur pour continuer.';

  @override
  String get roleSwitchToDriver => 'Passer en mode chauffeur';

  @override
  String get roleUseAnotherAccount => 'Utiliser un autre compte';

  @override
  String get offlineBanner =>
      'Vous êtes hors ligne. Voici vos dernières informations enregistrées.';

  @override
  String get serverUnreachableBanner =>
      'Le serveur ne répond pas. Voici vos dernières informations enregistrées.';

  @override
  String get serverWaking =>
      'Démarrage du serveur… généralement moins d’une minute';

  @override
  String get offlineRetry => 'Réessayer';

  @override
  String get signOut => 'Se déconnecter';

  @override
  String get tabHome => 'Accueil';

  @override
  String get tabTrips => 'Trajets';

  @override
  String get tabWallet => 'Portefeuille';

  @override
  String get tabProfile => 'Profil';

  @override
  String get homeGreetingMorning => 'Bonjour';

  @override
  String get homeGreetingAfternoon => 'Bon après-midi';

  @override
  String get homeGreetingEvening => 'Bonsoir';

  @override
  String homeName(String name) {
    return '$name 👋';
  }

  @override
  String get homeNameFallback => 'Bienvenue 👋';

  @override
  String get homeLocationFallback => 'Accra';

  @override
  String homeLocationLabel(String place) {
    return 'Votre zone : $place';
  }

  @override
  String get homeLocationLoading => 'Recherche de votre zone';

  @override
  String get homeNotifications => 'Notifications';

  @override
  String get homeSearchHint => 'Où allez-vous ?';

  @override
  String get homeSearchNow => 'Maintenant';

  @override
  String get homeMyLocation => 'Ma position';

  @override
  String get mapFaceNorth => 'Orienter la carte vers le nord';

  @override
  String get homeSos => 'SOS';

  @override
  String get homeSosLabel => 'SOS, aide d’urgence';

  @override
  String get homeYouAreHere => 'Vous êtes ici';

  @override
  String homeVehicle(String route, int seats) {
    String _temp0 = intl.Intl.pluralLogic(
      seats,
      locale: localeName,
      other: '$seats places libres',
      one: '$seats place libre',
    );
    return '$route, $_temp0';
  }

  @override
  String get homeVehiclesError => 'Impossible de charger les véhicules';

  @override
  String get homeMapLoading => 'Chargement de la carte';

  @override
  String get homeFavouriteRoutes => 'Itinéraires favoris';

  @override
  String get homeSeeAll => 'Tout voir';

  @override
  String homeRoute(String origin, String destination) {
    return '$origin → $destination';
  }

  @override
  String get homeFavouritesEmpty => 'Pas encore d’itinéraires favoris.';

  @override
  String get homeFavouritesError =>
      'Impossible de charger vos itinéraires favoris.';

  @override
  String get homeFavouritesLoading => 'Chargement des itinéraires favoris';

  @override
  String get homePromoEyebrow => 'TROSKY COMMUTE';

  @override
  String get homePromoTitle => 'Abonnez-vous à vos trajets';

  @override
  String get homePromoBody => 'Une place garantie sur votre trajet quotidien';

  @override
  String get homePromoAction => 'Voir les formules';

  @override
  String get homeLocationPromptTitle => 'Voir les trajets près de vous';

  @override
  String get homeLocationPromptBody =>
      'TroSky utilise votre position pour montrer l’arrêt le plus proche et les véhicules autour de vous. Vous pouvez toujours rechercher des trajets sans partager votre position.';

  @override
  String get homeLocationAllow => 'Autoriser la position';

  @override
  String get homeLocationNotNow => 'Pas maintenant';

  @override
  String get homeLocationBlocked =>
      'La localisation est désactivée pour TroSky. Activez-la dans les Paramètres.';

  @override
  String get homeLocationServiceOff =>
      'La localisation de votre téléphone est désactivée.';

  @override
  String get homeLocationNotFound => 'Impossible de trouver votre position.';

  @override
  String get homeOpenSettings => 'Paramètres';

  @override
  String get placeholderNotifications => 'Notifications';

  @override
  String get placeholderFavouriteRoutes => 'Itinéraires favoris';

  @override
  String get placeholderSos => 'SOS';

  @override
  String get placeholderSoon => 'Cet écran arrive bientôt.';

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
  String get vehicleShuttle => 'Navette';

  @override
  String get vehicleSedan => 'Berline';

  @override
  String get vehicleOther => 'Véhicule';

  @override
  String get searchLabel => 'Rechercher';

  @override
  String get searchTitle => 'Où allez-vous ?';

  @override
  String get searchFromLabel => 'De';

  @override
  String get searchToLabel => 'À';

  @override
  String get searchCurrentLocation => 'Position actuelle';

  @override
  String get searchCurrentLocationHint => 'Montée à l’arrêt le plus proche';

  @override
  String get searchFromHint => 'Choisissez un arrêt de départ';

  @override
  String get searchToHint => 'Où allez-vous ?';

  @override
  String get searchLocationOff =>
      'Localisation désactivée. Choisissez un arrêt de départ.';

  @override
  String get searchWhenNow => 'Maintenant';

  @override
  String get searchWhenSchedule => 'Programmer';

  @override
  String get searchStopsHeading => 'Arrêts';

  @override
  String searchNoStops(String query) {
    return 'Aucun arrêt ne correspond à « $query ».';
  }

  @override
  String searchPlaceNearestStops(String place) {
    return 'TroSky ne s’arrête pas encore à $place. Arrêts les plus proches :';
  }

  @override
  String searchPlaceNoStopsNear(String place) {
    return 'TroSky ne s’arrête pas encore à $place ni à proximité.';
  }

  @override
  String searchStopDistanceFrom(String distance, String place) {
    return 'à $distance de $place';
  }

  @override
  String get searchStopsError => 'Impossible de rechercher les arrêts.';

  @override
  String get searchTypeMore =>
      'Saisissez au moins 2 lettres pour chercher un arrêt.';

  @override
  String get searchNearbyHeading => 'Arrêts à proximité';

  @override
  String get searchRecentHeading => 'Recherches récentes';

  @override
  String get searchFavouritesHeading => 'Itinéraires favoris';

  @override
  String get searchCurrentLocationShort => 'Position actuelle';

  @override
  String get searchButton => 'Rechercher';

  @override
  String searchStopDistance(String distance) {
    return 'à $distance';
  }

  @override
  String get resultsRouteLabel => 'Itinéraire';

  @override
  String resultsJourney(String origin, String destination) {
    return '$origin → $destination';
  }

  @override
  String get resultsApproaching =>
      'Véhicules qui approchent encore de votre arrêt';

  @override
  String get resultsShowAll => 'Tout afficher';

  @override
  String get resultsHidePassed => 'Masquer les passés';

  @override
  String get filterNow => 'Maintenant';

  @override
  String get filterSchedule => 'Programmer';

  @override
  String get filterCheapest => 'Moins cher';

  @override
  String get filterFastest => 'Plus rapide';

  @override
  String get filterMinibus => 'Minibus';

  @override
  String get resultsBestMatch => 'MEILLEUR CHOIX';

  @override
  String resultsTimes(String departs, String eta) {
    return 'Départ $departs · Arrivée $eta';
  }

  @override
  String resultsDeparts(String departs) {
    return 'Départ $departs';
  }

  @override
  String resultsSeats(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count places',
      one: '$count place',
    );
    return '$_temp0';
  }

  @override
  String get resultsFull => 'Complet';

  @override
  String get resultsPassed => 'Passé';

  @override
  String resultsApproachingBadge(int minutes) {
    return 'à ~$minutes min · approche de votre arrêt';
  }

  @override
  String resultsBoardAt(String stop, String distance) {
    return 'Montez à $stop · à $distance';
  }

  @override
  String resultsReachesStop(String stop, String time, String distance) {
    return 'À $stop vers $time · à $distance de vous';
  }

  @override
  String resultsReachesStopNoDistance(String stop, String time) {
    return 'À $stop vers $time';
  }

  @override
  String get filterSoonest => 'Arrive en premier';

  @override
  String resultsBoardAtStop(String stop) {
    return 'Montez à $stop';
  }

  @override
  String resultsSave(int percent) {
    return '−$percent %';
  }

  @override
  String get resultsPassedNote => 'A déjà dépassé votre arrêt : indisponible';

  @override
  String resultsShowPassed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Afficher $count véhicules qui ont déjà dépassé votre arrêt',
      one: 'Afficher 1 véhicule qui a déjà dépassé votre arrêt',
    );
    return '$_temp0';
  }

  @override
  String get resultsEmpty => 'Aucun véhicule sur cet itinéraire en ce moment';

  @override
  String get resultsTryAnotherTime => 'Essayer une autre heure';

  @override
  String get resultsNoMoreToday => 'Plus de trajets aujourd’hui';

  @override
  String get resultsNoMoreTodaySubline =>
      'Voici plutôt les premiers trajets de demain';

  @override
  String resultsTomorrowChip(String date) {
    return 'Demain · $date';
  }

  @override
  String resultsTomorrowSemantics(String date) {
    return 'Trajets de demain, $date';
  }

  @override
  String get resultsNoMinibus => 'Aucun minibus parmi ces trajets.';

  @override
  String get resultsShowAllVehicles => 'Afficher tous les véhicules';

  @override
  String get resultsLoadMoreError => 'Impossible de charger plus de trajets.';

  @override
  String get resultsNoPickup =>
      'Aucun arrêt de départ n’est accessible à pied depuis votre position.';

  @override
  String get resultsNoLocation => 'Nous n’avons pas trouvé votre position.';

  @override
  String get resultsChoosePickup => 'Choisir un arrêt de départ';

  @override
  String get resultsSaveRoute => 'Enregistrer cet itinéraire';

  @override
  String get resultsRouteSavedLabel =>
      'Enregistré dans vos itinéraires favoris';

  @override
  String get resultsRouteSaved => 'Enregistré dans vos itinéraires favoris.';

  @override
  String get resultsRouteExists => 'Cet itinéraire est déjà dans vos favoris.';

  @override
  String get resultsRouteLimit =>
      'Vous pouvez enregistrer jusqu’à 20 itinéraires. Supprimez-en un d’abord.';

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
    return 'au lieu de $price';
  }

  @override
  String get resultsLoading => 'Chargement des trajets';

  @override
  String get seatsTitle => 'Choisissez votre place';

  @override
  String seatsSubtitle(
    String origin,
    String destination,
    String plate,
    String departs,
  ) {
    return '$origin → $destination · $plate · Départ $departs';
  }

  @override
  String seatsBookedSuffix(int total) {
    return '/$total réservées';
  }

  @override
  String seatsBookedLabel(int booked, int total) {
    return 'Places réservées : $booked sur $total';
  }

  @override
  String get seatsLegendAvailable => 'Libre';

  @override
  String get seatsLegendTaken => 'Prise';

  @override
  String get seatsLegendSelected => 'Choisie';

  @override
  String seatLabel(String number) {
    return 'Place $number';
  }

  @override
  String seatLabelTaken(String number) {
    return 'Place $number, prise';
  }

  @override
  String seatLabelSelected(String number) {
    return 'Place $number, choisie';
  }

  @override
  String get seatsOneSelected => '1 place choisie';

  @override
  String seatsManySelected(int count) {
    return '$count places choisies (groupe)';
  }

  @override
  String seatsList(String seats) {
    return 'Places : $seats';
  }

  @override
  String get seatsClear => 'Effacer';

  @override
  String get seatsYouPayNow => 'Vous payez maintenant';

  @override
  String seatsPriceTimes(String price, int count) {
    return '$price × $count places';
  }

  @override
  String seatsDropsTo(String price) {
    return '↓ Baisse à $price';
  }

  @override
  String get seatsAsMoreJoin =>
      'à mesure que d’autres passagers se joignent au trajet';

  @override
  String seatsWas(String price) {
    return 'au lieu de $price';
  }

  @override
  String get seatsSelectToContinue => 'Choisissez vos places';

  @override
  String seatsReserveOne(String number) {
    return 'Réserver la place $number';
  }

  @override
  String seatsReserveMany(int count, String total) {
    return 'Réserver $count places · $total';
  }

  @override
  String seatsMax(int max) {
    return 'Vous pouvez réserver jusqu’à $max places à la fois.';
  }

  @override
  String seatsJustTaken(int count, String seats) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Les places $seats viennent d’être prises. Choisissez-en d’autres.',
      one: 'La place $seats vient d’être prise. Choisissez-en une autre.',
    );
    return '$_temp0';
  }

  @override
  String get seatsTripClosed =>
      'Ce trajet ne peut plus être réservé. Choisissez-en un autre.';

  @override
  String get seatsPickupPassed =>
      'Ce véhicule a déjà dépassé votre arrêt de départ. Choisissez-en un autre.';

  @override
  String get seatsStopsChanged =>
      'Ce trajet ne s’arrête plus aux arrêts choisis. Choisissez-en un autre.';

  @override
  String get seatsBackToResults => 'Retour aux résultats';

  @override
  String get seatsLoading => 'Chargement des places';

  @override
  String get seatsLoadError => 'Impossible de charger les places.';

  @override
  String get seatsNoVehicle =>
      'Ce trajet n’a pas encore de véhicule : vous ne pouvez pas choisir de place.';

  @override
  String get bookingPassengerFallback => 'Passager TroSky';

  @override
  String bookingGuestName(String firstName, int number) {
    return 'Invité $number de $firstName';
  }

  @override
  String bookingGuestFallback(int number) {
    return 'Invité $number';
  }

  @override
  String get paymentTitle => 'Paiement';

  @override
  String get paymentSubtitle => 'Vérifiez et confirmez votre réservation';

  @override
  String get paymentToday => 'Aujourd’hui';

  @override
  String get paymentTomorrow => 'Demain';

  @override
  String get paymentVehicle => 'Véhicule';

  @override
  String paymentSeatsAnd(String seats, String last) {
    return '$seats et $last';
  }

  @override
  String get paymentWaitingTitle => 'En attente de l’accord du chauffeur';

  @override
  String get paymentWaitingBody =>
      'Vos places sont retenues. Vous ne payez qu’une fois que le chauffeur a accepté.';

  @override
  String paymentAnswerWindow(int minutes) {
    return '$minutes minutes pour répondre';
  }

  @override
  String paymentAnswerTimeLeft(String time) {
    return 'Le chauffeur a encore $time pour répondre';
  }

  @override
  String get paymentCancelRequest => 'Annuler la demande';

  @override
  String get paymentMovedUnanswered =>
      'Le chauffeur n’a pas répondu, nous vous avons donc placé dans un autre véhicule.';

  @override
  String get paymentMovedDeclined =>
      'Le chauffeur n’a pas pu prendre votre réservation, nous vous avons donc placé dans un autre véhicule.';

  @override
  String get paymentNewVehicle => 'Nouveau véhicule attribué';

  @override
  String get paymentNewDriverTitle =>
      'En attente de l’accord du nouveau chauffeur';

  @override
  String get paymentNewDriverBody =>
      'Vos places sont retenues pendant que le nouveau chauffeur examine votre réservation.';

  @override
  String get paymentAccepted => 'Le chauffeur a accepté votre réservation';

  @override
  String get paymentPayWithin => 'Payez dans les';

  @override
  String get paymentNotAcceptedTitle =>
      'Aucun chauffeur n’a accepté votre réservation';

  @override
  String get paymentNotAcceptedBody =>
      'Vous n’avez pas été débité. Vos places ont été libérées.';

  @override
  String get paymentSearchAgain => 'Nouvelle recherche';

  @override
  String get paymentBackHome => 'Retour à l’accueil';

  @override
  String get paymentOffline => 'Pas de connexion. Nous continuons à vérifier.';

  @override
  String get paymentSeats => 'Places';

  @override
  String get paymentTotal => 'Total';

  @override
  String get paymentCancel => 'Annuler la réservation';

  @override
  String get paymentCancelled =>
      'Réservation annulée. Vos places sont de nouveau libres.';

  @override
  String get paymentReleaseConfirm => 'Libérer les places';

  @override
  String get paymentReleased => 'Places libérées. Choisissez à nouveau.';

  @override
  String get paymentExpired =>
      'Le délai de réservation de vos places a expiré. Sélectionnez-les à nouveau.';

  @override
  String get paymentExpiredHome =>
      'Le délai de réservation de vos places a expiré.';

  @override
  String get tripsTitle => 'Mes trajets';

  @override
  String get tripsSpentThisMonth => 'Total dépensé ce mois-ci';

  @override
  String get tripsStatTrips => 'Trajets';

  @override
  String get tripsStatAvgFare => 'Prix moyen';

  @override
  String get tripsStatSaved => 'Économisé';

  @override
  String get tripsTabUpcoming => 'À venir';

  @override
  String get tripsTabPast => 'Passés';

  @override
  String get tripsYesterday => 'Hier';

  @override
  String tripsWhen(String day, String time) {
    return '$day, $time';
  }

  @override
  String get tripsLoading => 'Chargement de vos trajets';

  @override
  String get tripsEmptyUpcoming =>
      'Aucun trajet à venir. Réservez une place et il s’affichera ici.';

  @override
  String get tripsEmptyPast => 'Pas encore de trajets passés.';

  @override
  String get tripsFindRide => 'Trouver un trajet';

  @override
  String get tripsLoadMoreError => 'Impossible de charger plus de trajets.';

  @override
  String get tripsOpenLabel => 'Ouvre les détails de la réservation';

  @override
  String get bookingStatusWaiting => 'En attente du chauffeur';

  @override
  String get bookingStatusPendingPayment => 'Paiement en attente';

  @override
  String get bookingStatusPaidUpcoming => 'Payé · À venir';

  @override
  String get bookingStatusPaidUnderWay => 'Payé · En route';

  @override
  String get bookingStatusCompleted => 'Terminé';

  @override
  String get bookingStatusCancelled => 'Annulé';

  @override
  String get bookingStatusExpired => 'Expiré';

  @override
  String get bookingDetailsTitle => 'Réservation';

  @override
  String get bookingCopyReference => 'Copier la référence de réservation';

  @override
  String get bookingReferenceCopied => 'Référence de réservation copiée';

  @override
  String bookingAboutMinutes(int minutes) {
    return 'Environ $minutes min';
  }

  @override
  String bookingArrival(String time) {
    return '~$time';
  }

  @override
  String get bookingVehicleDriver => 'Véhicule et chauffeur';

  @override
  String get bookingSeats => 'Places';

  @override
  String bookingPassengers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count passagers',
      one: '$count passager',
    );
    return '$_temp0';
  }

  @override
  String bookingDriverRated(String rating) {
    return 'Note de $rating sur 5';
  }

  @override
  String get bookingFareBreakdown => 'Détail du prix';

  @override
  String bookingFareLine(int count, String fare) {
    return '$count × $fare';
  }

  @override
  String get bookingServiceFee => 'Frais de service';

  @override
  String get bookingPayNow => 'Payer maintenant';

  @override
  String get bookingViewStatus => 'Voir l’état';

  @override
  String bookingRefunded(String amount) {
    return 'Montant remboursé : $amount';
  }

  @override
  String bookingRefundRequested(String amount) {
    return 'Remboursement de $amount demandé';
  }

  @override
  String get bookingLoadError => 'Impossible de charger cette réservation.';

  @override
  String get cancelSheetTitle => 'Annuler cette réservation ?';

  @override
  String get cancelSheetSubtitle => 'Dites-nous pourquoi vous annulez.';

  @override
  String get cancelReasonPlans => 'Changement de programme';

  @override
  String get cancelReasonAnotherRide => 'J’ai trouvé un autre trajet';

  @override
  String get cancelReasonTime => 'L’heure de départ ne me convient pas';

  @override
  String get cancelReasonOther => 'Autre';

  @override
  String get bookingCancelledByYou => 'Annulé par vous';

  @override
  String get bookingCancelledByTroSky => 'Annulé par TroSky';

  @override
  String bookingCancelledLine(String by, String reason) {
    return '$by · $reason';
  }

  @override
  String get bookingExpiredLine =>
      'Réservation expirée · Paiement non effectué à temps';

  @override
  String cancelRefundTitle(String amount) {
    return 'Remboursement : $amount';
  }

  @override
  String get cancelRefundBody =>
      'Une fois approuvé par TroSky, le remboursement est effectué via le mode de paiement initial.';

  @override
  String get cancelReviewTitle => 'Votre trajet a commencé';

  @override
  String get cancelReviewBody =>
      'TroSky examine les annulations une fois le trajet commencé.';

  @override
  String get cancelConfirm => 'Annuler la réservation';

  @override
  String get cancelKeep => 'Garder la réservation';

  @override
  String get cancelledTitle => 'Réservation annulée';

  @override
  String get cancelledBody => 'Vos places ont été libérées.';

  @override
  String get cancelledBackToTrips => 'Retour aux trajets';

  @override
  String get cancelRequestedTitle => 'Annulation demandée';

  @override
  String get cancelRequestedBody =>
      'Votre trajet a déjà commencé, TroSky examine donc votre demande. D’ici là, votre réservation reste inchangée.';

  @override
  String get paymentLeaveTitle => 'Quitter le paiement ?';

  @override
  String paymentLeaveBody(String time) {
    return 'Vos places restent retenues pendant $time. Vous pouvez payer depuis Trajets.';
  }

  @override
  String get paymentLeaveKeep => 'Garder les places et quitter';

  @override
  String homeHeldSeats(String time) {
    return 'Places retenues · encore $time';
  }

  @override
  String get payWithLabel => 'Payer avec';

  @override
  String get payWallet => 'Portefeuille TroSky';

  @override
  String payWalletBalance(String amount) {
    return 'Solde $amount';
  }

  @override
  String get payWalletBalanceUnknown => 'Solde indisponible';

  @override
  String payWalletNotEnough(String amount) {
    return 'Solde $amount · insuffisant';
  }

  @override
  String get payMomo => 'MTN MoMo';

  @override
  String get payChange => 'Changer';

  @override
  String payButton(String amount) {
    return 'Payer $amount';
  }

  @override
  String get payMethodSheetTitle => 'Payer avec';

  @override
  String payMethodSheetSubtitle(String amount) {
    return 'Choisissez comment payer $amount.';
  }

  @override
  String payMethodNotEnough(String amount) {
    return 'Solde insuffisant pour payer $amount';
  }

  @override
  String get payAddNumber => '+ Ajouter un numéro MTN MoMo';

  @override
  String get payAddNumberSave => 'Utiliser ce numéro';

  @override
  String get payNumberInvalid =>
      'Saisissez un numéro MTN MoMo valide, comme 024 123 4567.';

  @override
  String get payApproveTitle => 'Approuvez sur votre téléphone';

  @override
  String payApproveBody(String amount, String number) {
    return 'Nous avons envoyé une demande de $amount au $number. Saisissez votre code PIN MoMo dans la fenêtre qui s’affiche pour payer.';
  }

  @override
  String payApproveBodyNoNumber(String amount) {
    return 'Nous avons envoyé une demande de $amount à votre numéro MTN MoMo. Saisissez votre code PIN MoMo dans la fenêtre qui s’affiche pour payer.';
  }

  @override
  String get payApproveCaption => 'pour approuver';

  @override
  String payApproveTimeLeft(String time) {
    return 'Encore $time pour approuver le paiement';
  }

  @override
  String get payNoPrompt => 'Je n’ai pas reçu de demande';

  @override
  String get payNoPromptTitle => 'Pas encore de demande ?';

  @override
  String get payNoPromptBody =>
      'MTN peut mettre une minute à l’envoyer. Vérifiez que votre téléphone est allumé et a du réseau. Vous pouvez aussi composer le *170#, puis My Wallet, puis My Approvals. Si aucune demande n’arrive, le paiement échoue tout seul ; vous pourrez alors réessayer ou payer autrement.';

  @override
  String get payCheckAgain => 'Vérifier à nouveau';

  @override
  String get payKeepWaiting => 'Continuer à attendre';

  @override
  String get paySuccessTitle => 'Paiement réussi';

  @override
  String paySuccessWallet(String amount) {
    return 'Vous avez payé $amount avec votre portefeuille TroSky. Vos places sont réservées.';
  }

  @override
  String paySuccessMomo(String amount) {
    return 'Vous avez payé $amount avec MTN MoMo. Vos places sont réservées.';
  }

  @override
  String get payReferenceLabel => 'Référence de réservation';

  @override
  String get payGoToTrips => 'Voir mes trajets';

  @override
  String get payFailedTitle => 'Échec du paiement';

  @override
  String get payFailedDeclined =>
      'Le paiement a été refusé sur votre téléphone.';

  @override
  String payFailedWallet(String amount) {
    return 'Le solde de votre portefeuille TroSky est insuffisant pour payer $amount.';
  }

  @override
  String get payFailedGeneric => 'Le paiement n’a pas abouti.';

  @override
  String payFailedHeld(String time) {
    return 'Vous n’avez pas été débité. Vos places sont retenues pendant $time.';
  }

  @override
  String get payTryAgain => 'Réessayer';

  @override
  String get payChangeMethod => 'Changer de mode de paiement';

  @override
  String get payTimedOutTitle => 'Temps écoulé';

  @override
  String get payTimedOutBody =>
      'Vos places ont été libérées car le paiement n’a pas été approuvé à temps. S’il est tout de même débité, TroSky le rembourse.';

  @override
  String payLateBody(String amount) {
    return 'Le paiement est arrivé après la libération de vos places, TroSky vous rembourse donc $amount.';
  }

  @override
  String get cancelRefundBodyWallet =>
      'Une fois approuvé par TroSky, le remboursement revient dans votre portefeuille TroSky.';

  @override
  String get cancelRefundBodyMomo =>
      'Une fois le remboursement approuvé par TroSky, notre équipe l’envoie sur votre numéro MTN MoMo ou dans votre portefeuille TroSky.';

  @override
  String get payFailedExpired => 'La demande sur votre téléphone a expiré.';

  @override
  String get payFailedMomoFunds => 'Votre solde MTN MoMo était trop faible.';

  @override
  String get testerMenuTitle => 'Menu testeur';

  @override
  String get testerMenuTriggerNote =>
      'Ouvert depuis l’accueil · 7 appuis sur le bonjour';

  @override
  String get testerMenuBuildInfo => 'Infos de version';

  @override
  String get testerMenuCommit => 'Commit';

  @override
  String get testerMenuBuilt => 'Compilé';

  @override
  String get testerMenuApiBase => 'API';

  @override
  String get testerMenuMode => 'Mode';

  @override
  String get testerMenuAppVersion => 'Version de l’application';

  @override
  String get testerMenuModeMock => 'simulation';

  @override
  String get testerMenuModeLive => 'préproduction';

  @override
  String get testerMenuNotSet => 'non défini';

  @override
  String get testerMenuWakeServer => 'Réveiller le serveur';

  @override
  String get testerMenuWakeOk => 'Le serveur est réveillé';

  @override
  String get testerMenuWakeFail => 'Le serveur n’a pas répondu';

  @override
  String get testerMenuWakeMockMode =>
      'Version de simulation : aucun serveur à réveiller';

  @override
  String get testerMenuTopUp => 'Recharger mon portefeuille de 100 ₵';

  @override
  String testerMenuTopUpOk(String balance) {
    return 'Portefeuille rechargé. Nouveau solde : $balance ₵';
  }

  @override
  String get testerMenuTopUpMissing =>
      'Recharge non prise en charge par ce serveur (PR #53 non déployée).';

  @override
  String testerMenuTopUpError(String message) {
    return 'Échec de la recharge : $message';
  }

  @override
  String get testerMenuTopUpSignIn =>
      'Connectez-vous d’abord pour recharger votre portefeuille';

  @override
  String get testerMenuShowOnboarding => 'Revoir l’introduction';

  @override
  String get testerMenuSignOut => 'Se déconnecter et effacer les données';

  @override
  String get testerMenuCrashTest => 'Tester l’écran de plantage';

  @override
  String get ticketBoardingPass => 'CARTE D’EMBARQUEMENT';

  @override
  String ticketRouteHeadline(String from, String to) {
    return '$from → $to';
  }

  @override
  String get ticketScanSubline => 'Faites scanner ce code en montant';

  @override
  String get ticketPillNotYetValid => 'Pas encore valable';

  @override
  String get ticketPillReadyToBoard => 'Prêt à embarquer';

  @override
  String ticketPillUsed(String time) {
    return 'Utilisé · $time';
  }

  @override
  String get ticketPillExpired => 'Expiré';

  @override
  String get ticketPillNotValid => 'Non valable';

  @override
  String get ticketSeat => 'Place';

  @override
  String get ticketDeparts => 'Départ';

  @override
  String get ticketFare => 'Prix';

  @override
  String get ticketPaid => 'PAYÉ';

  @override
  String get ticketVerifiedGhanaCard => 'Vérifié · Ghana Card';

  @override
  String get ticketCantScan => 'Scan impossible ? Afficher le code';

  @override
  String ticketCountOf(int current, int total) {
    return '$current / $total';
  }

  @override
  String ticketSemanticLabel(String route, String time, String seat) {
    return 'QR d’embarquement pour $route à $time, place $seat';
  }

  @override
  String ticketPageDotsLabel(int current, int total) {
    return 'Billet $current sur $total';
  }

  @override
  String get ticketRetry => 'Réessayer';

  @override
  String get ticketSave => 'Enregistrer dans Photos';

  @override
  String get ticketShare => 'Partager';

  @override
  String get ticketOfflineTitle => 'Impossible de charger le billet';

  @override
  String get ticketOfflineSubline => 'Reconnectez-vous pour synchroniser';

  @override
  String get ticketOfflineBanner => 'Dernier billet synchronisé';

  @override
  String get ticketError =>
      'Impossible de charger votre billet. Tirez vers le bas pour réessayer.';

  @override
  String get ticketEmpty =>
      'Pas encore de billet. Il s’affiche une fois la réservation confirmée.';

  @override
  String get bookingShowTicket => 'Afficher le billet';

  @override
  String get bookingViewTripDetails => 'Voir les détails du trajet';

  @override
  String get tripDetailsTitle => 'Détails du trajet';

  @override
  String get tripDetailsStatusUpcoming => 'À venir';

  @override
  String get tripDetailsStatusOnTheWay => 'En route';

  @override
  String get tripDetailsStatusArrived => 'Arrivé';

  @override
  String get tripDetailsStatusCancelled => 'Annulé';

  @override
  String get tripDetailsSchedule => 'Horaires';

  @override
  String get tripDetailsStops => 'Arrêts';

  @override
  String get tripDetailsVehicle => 'Véhicule';

  @override
  String get tripDetailsDriver => 'Chauffeur';

  @override
  String get tripDetailsYourSeats => 'Vos places';

  @override
  String get tripDetailsDeparts => 'Départ';

  @override
  String get tripDetailsArrives => 'Arrivée';

  @override
  String get tripDetailsDuration => 'Durée';

  @override
  String get tripDetailsPlate => 'Immatriculation';

  @override
  String tripDetailsDriverRating(String rating, int count) {
    return '$rating ($count)';
  }

  @override
  String get tripDetailsDriverUnrated => 'Pas encore noté';

  @override
  String get tripDetailsDriverContactUnavailable =>
      'Contact du chauffeur indisponible';

  @override
  String get tripDetailsCallDriver => 'Appeler le chauffeur';

  @override
  String get tripDetailsTrackTrip => 'Suivre le trajet';

  @override
  String get tripDetailsTrackComingSoon =>
      'Le suivi en direct arrive dans la prochaine version';

  @override
  String get tripDetailsCancelBooking => 'Annuler la réservation';

  @override
  String get tripDetailsNotFound => 'Cette réservation est introuvable.';

  @override
  String get tripDetailsOffline =>
      'Impossible de charger les détails du trajet : reconnectez-vous';

  @override
  String get tripDetailsServerError =>
      'Un problème est survenu. Veuillez réessayer.';

  @override
  String tripDetailsSeatRow(String seat, String name) {
    return 'Place $seat · $name';
  }

  @override
  String get tripDetailsStopBoardingTag => 'Montée ici';

  @override
  String get tripDetailsStopAlightingTag => 'Descente';

  @override
  String get tripDetailsDriverVerified => 'Vérifié';

  @override
  String get tripDetailsDriverVerificationPending => 'Vérification en cours';

  @override
  String get tripDetailsDriverVerifiedSemantics =>
      'État de vérification du chauffeur : vérifié';

  @override
  String get tripDetailsDriverVerificationPendingSemantics =>
      'Vérification du chauffeur en cours';

  @override
  String tripDetailsStopSemantics(
    int current,
    int total,
    String name,
    String kind,
  ) {
    return 'Arrêt $current sur $total, $name, $kind';
  }

  @override
  String get tripDetailsStopBoardingSemantic => 'montée';

  @override
  String get tripDetailsStopRegularSemantic => 'arrêt ordinaire';

  @override
  String get trackTripStatusBoardingAtOrigin => 'Embarquement au départ';

  @override
  String trackTripStatusArrivingIn(int minutes) {
    return 'Arrivée dans ~$minutes min';
  }

  @override
  String get trackTripStatusAtYourStop => 'À votre arrêt';

  @override
  String get trackTripStatusOnTheWay => 'En route';

  @override
  String get trackTripStatusOnTheWayToPickup => 'En route vers vous';

  @override
  String trackTripStatusPickupIn(int minutes) {
    return 'À votre arrêt dans ~$minutes min';
  }

  @override
  String get trackTripStatusAtPickup => 'À votre arrêt de départ';

  @override
  String get trackTripStatusPaused => 'Trajet en pause';

  @override
  String get trackTripStatusCancelled => 'Trajet annulé';

  @override
  String get trackTripNoPosition => 'En attente de la position du bus';

  @override
  String get trackTripNoAnswer =>
      'Position du bus indisponible pour le moment. Nouvel essai en cours.';

  @override
  String get trackTripPositionOld => 'La position du bus date un peu';

  @override
  String trackTripLastSeen(int minutes) {
    return 'Bus vu il y a $minutes min';
  }

  @override
  String trackTripPickupPin(String stop) {
    return 'Votre départ, $stop';
  }

  @override
  String trackTripDropOffPin(String stop) {
    return 'Votre arrêt, $stop';
  }

  @override
  String get trackTripRate => 'Noter votre trajet';

  @override
  String get trackTripDone => 'Terminé';

  @override
  String get trackTripShareSheetBody =>
      'Vos proches peuvent suivre votre trajet en direct grâce au lien. Vous pouvez arrêter le partage à tout moment.';

  @override
  String get trackTripStatusCompleted => 'Trajet terminé';

  @override
  String trackTripEta(String time) {
    return 'Arrivée $time';
  }

  @override
  String get trackTripDestination => 'DESTINATION';

  @override
  String get trackTripLiveFare => 'Prix actuel';

  @override
  String get trackTripRiders => 'Passagers';

  @override
  String get trackTripSeat => 'Place';

  @override
  String get trackTripShare => 'Partager';

  @override
  String get trackTripSos => 'SOS';

  @override
  String get trackTripRecenter => 'Recentrer la carte';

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
      'other': ' · Place $seat',
    });
    return 'Suivez mon trotro : $route · Arrivée $time$_temp0 · $plate';
  }

  @override
  String get trackTripFallbackBanner =>
      'Connexion lente. Vérification toutes les quelques secondes';

  @override
  String get trackTripSosTitle => 'Urgence';

  @override
  String get trackTripSosBody =>
      'Si vous êtes en danger, appelez le 191 (police du Ghana) maintenant.';

  @override
  String get trackTripSosCall => 'Appeler le 191';

  @override
  String trackTripSemanticsMap(String status) {
    return 'Carte de suivi en direct. $status';
  }

  @override
  String get walletTitle => 'Portefeuille';

  @override
  String get walletPaymentMethodsTitle => 'Modes de paiement';

  @override
  String get walletRecentTransactions => 'Transactions récentes';

  @override
  String get walletSeeAll => 'Tout voir';

  @override
  String get walletSeeLess => 'Voir moins';

  @override
  String get walletAddMethod => '+ Ajouter';

  @override
  String get walletAddMethodTitle => 'Ajouter un mode de paiement';

  @override
  String get walletDefault => 'Par défaut';

  @override
  String get walletSetAsDefault => 'Définir par défaut';

  @override
  String get walletRemoveMethod => 'Supprimer';

  @override
  String get walletComingSoon => 'Bientôt';

  @override
  String get walletBrandMtnMomo => 'MTN MoMo';

  @override
  String get walletBrandTelecelCash => 'Telecel Cash';

  @override
  String get walletBrandAirteltigo => 'AirtelTigo Money';

  @override
  String get walletBrandVisa => 'Visa Debit';

  @override
  String get walletBrandWallet => 'Portefeuille';

  @override
  String get walletNoPaymentMethods =>
      'Vous n’avez aucun mode de paiement enregistré.';

  @override
  String get walletTransactionsEmpty =>
      'Pas encore de transactions. Rechargez pour commencer.';

  @override
  String get walletFilterAll => 'Tout';

  @override
  String get walletFilterTopUps => 'Recharges';

  @override
  String get walletFilterTrips => 'Trajets';

  @override
  String get walletFilterRefunds => 'Remboursements';

  @override
  String get walletNoMatches => 'Aucune transaction ne correspond à ce filtre.';

  @override
  String get walletErrorLoad => 'Chargement impossible.';

  @override
  String get walletRetry => 'Réessayer';

  @override
  String walletEndingIn(String last4) {
    return 'se terminant par $last4';
  }

  @override
  String get walletMomoFormTitle => 'Saisissez votre numéro MoMo';

  @override
  String get walletMomoFormPhoneLabel => 'Numéro de téléphone';

  @override
  String get walletMomoFormInvalid =>
      'Saisissez un numéro mobile ghanéen valide, comme 024 123 4567.';

  @override
  String walletMomoFormOtherNetwork(String network) {
    return 'Ce numéro semble être un numéro $network, pas MTN MoMo. Vérifiez-le, ou ajoutez-le quand même si vous l’avez transféré chez MTN.';
  }

  @override
  String get walletAddAnyway => 'Ajouter quand même';

  @override
  String get walletKindTopUp => 'Recharge';

  @override
  String get walletKindTrip => 'Trajet';

  @override
  String get walletKindRefund => 'Remboursement';

  @override
  String get walletKindEarning => 'Gain';

  @override
  String get walletKindWithdrawal => 'Retrait';

  @override
  String get walletKindAdjustment => 'Ajustement';

  @override
  String get walletTxnReference => 'Référence';

  @override
  String get walletViewTrip => 'Voir le trajet';

  @override
  String get walletTopUpTitle => 'Recharger';

  @override
  String get walletTopUpAmount => 'Montant';

  @override
  String get walletTopUpCustomAmount => 'Autre montant';

  @override
  String get walletTopUpAmountError =>
      'Saisissez un montant compris entre 1 ₵ et 1 000 ₵.';

  @override
  String get walletTopUpAmountLocked =>
      'Si vous réessayez, la demande portera sur le même montant. Vous ne serez pas débité deux fois.';

  @override
  String get walletTopUpAmountFallback => '0,00 ₵';

  @override
  String walletTopUpCta(String amount) {
    return 'Recharger $amount';
  }

  @override
  String get walletTopUpWaiting => 'En attente de la confirmation MoMo…';

  @override
  String walletTopUpSuccess(String amount) {
    return 'Recharge de $amount réussie.';
  }

  @override
  String get walletTopUpFailure => 'Échec de la recharge. Réessayez.';

  @override
  String get walletTopUpRetry => 'Réessayer';

  @override
  String get walletTopUpStillWaiting =>
      'Toujours en attente de l’approbation MoMo. Approuvez la demande sur votre téléphone ; votre solde sera mis à jour ensuite. Inutile de payer à nouveau.';

  @override
  String get walletTopUpDone => 'Terminé';

  @override
  String get walletBalanceLabel => 'Solde du portefeuille';

  @override
  String get walletBalanceError => 'Impossible de charger votre solde.';

  @override
  String get walletBalanceLoading => 'Chargement de votre solde';

  @override
  String walletBalanceSemantics(String amount) {
    return 'Solde du portefeuille, $amount';
  }

  @override
  String get walletRemoveConfirmTitle => 'Supprimer ce numéro ?';

  @override
  String walletRemoveConfirmBody(String number) {
    return 'Le $number sera supprimé de votre portefeuille. Vous pourrez l’ajouter de nouveau plus tard.';
  }

  @override
  String get walletRemoveKeep => 'Garder';

  @override
  String get walletViewTripMissing =>
      'Nous n’avons pas trouvé le trajet lié à ce paiement.';

  @override
  String get searchSwap => 'Inverser le départ et l’arrivée';

  @override
  String get searchSavedPlacesHeading => 'Lieux enregistrés';

  @override
  String get favouritesLoadFailed =>
      'Chargement impossible. Vérifiez votre connexion.';

  @override
  String favouritePlaceSemantics(String label, String stop) {
    return 'Lieu, $label, $stop';
  }

  @override
  String get favouritePlaceSearchHint => 'Trouver des trajets vers ce lieu';

  @override
  String get sosTitle => 'Urgence';

  @override
  String get sosClose => 'Fermer';

  @override
  String get sosHoldSemantics =>
      'Maintenez le bouton enfoncé pendant 3 secondes pour envoyer un SOS';

  @override
  String get sosHoldInstruction =>
      'Maintenez le bouton enfoncé pendant 3 secondes';

  @override
  String get sosSending => 'Envoi de l’alerte…';

  @override
  String get sosSendFailed => 'L’alerte n’a pas pu être envoyée.';

  @override
  String get sosSendWaiting =>
      'L’alerte n’a pas encore pu être envoyée. Nous continuerons d’essayer pendant 10 minutes tant que l’application est ouverte.';

  @override
  String get sosRetry => 'Réessayer';

  @override
  String get sosReasonLabel => 'Que se passe-t-il ?';

  @override
  String get sosReasonDriverDanger => 'Chauffeur dangereux';

  @override
  String get sosReasonAccident => 'Accident';

  @override
  String get sosReasonMedical => 'Urgence médicale';

  @override
  String get sosReasonOther => 'Autre';

  @override
  String get sosCallAny => 'Urgences';

  @override
  String get sosCallPolice => 'Police';

  @override
  String get sosCallFire => 'Pompiers';

  @override
  String get sosCallAmbulance => 'Ambulance';

  @override
  String sosCallSemantics(String number, String service) {
    return 'Appeler le $number, $service';
  }

  @override
  String get sosTextInstead => 'Envoyer plutôt un SMS';

  @override
  String get sosTextBody =>
      'I need help. Please call me now. / J\'ai besoin d\'aide. Appelez-moi maintenant.';

  @override
  String sosTextBodyWithOldPlace(String time, String link) {
    return 'I need help. Please call me now. I was here at $time. / J\'ai besoin d\'aide. Appelez-moi maintenant. J\'étais ici à $time : $link';
  }

  @override
  String sosTextBodyWithPlace(String link) {
    return 'I need help. Please call me now. I am here. / J\'ai besoin d\'aide. Appelez-moi maintenant. Je suis ici : $link';
  }

  @override
  String get sosConfirmationTitle => 'L’aide arrive';

  @override
  String get sosConfirmationBody => 'Vos contacts d’urgence ont été prévenus.';

  @override
  String get sosLocationNotShared => 'Position non partagée';

  @override
  String get sosMarkSafe => 'Je suis maintenant en sécurité';

  @override
  String get sosSafeTelling => 'Nous prévenons notre équipe…';

  @override
  String get sosSafeTitle => 'Vous avez été déclaré en sécurité';

  @override
  String get sosSafeBody =>
      'Notre équipe sait que vous êtes en sécurité et votre alerte est fermée. Si nous avons envoyé un SMS à vos contacts d’urgence, nous les avons prévenus aussi.';

  @override
  String get sosSafeQueued =>
      'Nous n’avons pas pu joindre notre équipe, votre alerte est donc toujours ouverte. Nous continuerons d’essayer de lui dire que vous êtes en sécurité.';

  @override
  String get sosSafeRefused =>
      'Nous n’avons pas pu fermer votre alerte, notre équipe peut donc encore vous contacter. Réessayez.';

  @override
  String get sosSafeRetry => 'Prévenir à nouveau';

  @override
  String get sosSafeDone => 'Terminé';

  @override
  String get reportTitle => 'Signaler un problème';

  @override
  String reportBookingContext(String reference) {
    return 'À propos de la réservation $reference';
  }

  @override
  String get reportCategoryLabel => 'Quel est le problème ?';

  @override
  String get reportCategoryAccident => 'Accident';

  @override
  String get reportCategoryBreakdown => 'Panne';

  @override
  String get reportCategoryDelay => 'Retard';

  @override
  String get reportCategorySafety => 'Problème de sécurité';

  @override
  String get reportCategoryPassenger => 'Problème avec un passager';

  @override
  String get reportCategoryRoadHazard => 'Danger sur la route';

  @override
  String get reportCategoryOther => 'Autre';

  @override
  String get reportDescriptionLabel => 'Décrivez ce qui s’est passé';

  @override
  String get reportDescriptionHint =>
      'Dites-nous ce qui s’est passé (au moins 10 caractères).';

  @override
  String get reportSubmit => 'Envoyer le signalement';

  @override
  String get reportSubmitFailure => 'Envoi impossible. Veuillez réessayer.';

  @override
  String get reportSuccess =>
      'Signalement envoyé. Nous l’examinerons sous 48 heures.';

  @override
  String get tripHelpTitle => 'Obtenir de l’aide pour ce trajet';

  @override
  String get tripHelpTopicLabel => 'Pour quoi avez-vous besoin d’aide ?';

  @override
  String get tripHelpLostItem => 'Objet perdu';

  @override
  String get tripHelpDriver => 'Chauffeur';

  @override
  String get tripHelpVehicle => 'Véhicule';

  @override
  String get tripHelpSafety => 'Sécurité';

  @override
  String get tripHelpPayment => 'Paiement ou remboursement';

  @override
  String get tripHelpOther => 'Autre chose';

  @override
  String get tripHelpLostItemBody =>
      'Dites-nous ce que vous avez oublié et où vous étiez assis. Nous demanderons au chauffeur.';

  @override
  String get tripHelpLostItemHint =>
      'Qu’avez-vous perdu, à quoi cela ressemble-t-il et où étiez-vous assis ?';

  @override
  String get tripHelpSafetyBody =>
      'Si vous êtes en danger maintenant, appelez le 112 ou utilisez le bouton SOS.';

  @override
  String get tripHelpSend => 'Envoyer à l’assistance TroSky';

  @override
  String get tripHelpSent =>
      'Envoyé. Nous répondrons ici et dans vos notifications.';

  @override
  String get myReportsTitle => 'Mes signalements';

  @override
  String get myReportsEmptyTitle => 'Pas encore de signalements';

  @override
  String get myReportsEmptyBody =>
      'Pour signaler un problème avec un trajet, ouvrez-le dans Trajets et touchez Obtenir de l’aide pour ce trajet.';

  @override
  String get myReportsLoadError => 'Nous n’avons pas pu charger ceci';

  @override
  String get myReportsMore => 'Afficher plus';

  @override
  String get myReportsMoreError =>
      'Nous n’avons pas pu en charger plus. Réessayez.';

  @override
  String get reportStatusOpen => 'Envoyé';

  @override
  String get reportStatusInReview => 'En cours d’examen';

  @override
  String get reportStatusResolved => 'Résolu';

  @override
  String get reportStatusClosed => 'Fermé';

  @override
  String get reportDetailsTitle => 'Signalement';

  @override
  String get reportDetailsReplies => 'ASSISTANCE TROSKY';

  @override
  String get reportDetailsNoReplies =>
      'Pas encore de réponse. Nous vous préviendrons quand nous répondrons.';

  @override
  String get reportDetailsClosedNoReply => 'Ce signalement est fermé.';

  @override
  String get reportDetailsRepliesError =>
      'Nous n’avons pas pu charger les réponses. Tirez vers le bas pour réessayer.';

  @override
  String get reportReplyYou => 'Vous';

  @override
  String get reportReplySupport => 'Assistance TroSky';

  @override
  String get reportReplyLabel => 'Répondre à l’assistance';

  @override
  String get reportReplyHint =>
      'Ajoutez un détail ou répondez à notre question';

  @override
  String get reportReplyReopens =>
      'Pas encore résolu ? Écrivez-nous et nous rouvrirons ce signalement.';

  @override
  String get reportReplySend => 'Envoyer la réponse';

  @override
  String get reportReplyFailed =>
      'Nous n’avons pas pu envoyer votre réponse. Réessayez.';

  @override
  String get reportReplyClosed =>
      'Ce signalement est fermé et n’accepte plus de réponses. Pour autre chose, envoyez un nouveau signalement.';

  @override
  String get rateAlready => 'Vous avez déjà noté ce trajet.';

  @override
  String get rateDetailsLabel => 'Notez les détails (facultatif)';

  @override
  String get rateDetailSafety => 'Sécurité';

  @override
  String get rateDetailCleanliness => 'Propreté';

  @override
  String get rateDetailDriver => 'Chauffeur';

  @override
  String get rateDetailOnTime => 'Ponctualité';

  @override
  String get bookingMoreTitle => 'PLUS';

  @override
  String get bookingBookAgain => 'Réserver ce trajet à nouveau';

  @override
  String get bookingShareReceipt => 'Partager le reçu';

  @override
  String get receiptFooter =>
      'Récapitulatif de l’application TroSky. Ceci n’est pas une facture fiscale.';

  @override
  String get receiptCard => 'Carte';

  @override
  String receiptHeading(String reference) {
    return 'Reçu TroSky $reference';
  }

  @override
  String receiptVehicle(String plate) {
    return 'Véhicule : $plate';
  }

  @override
  String receiptFare(int seats, String amount) {
    String _temp0 = intl.Intl.pluralLogic(
      seats,
      locale: localeName,
      other: 'Prix pour $seats places : $amount',
      one: 'Prix pour $seats place : $amount',
    );
    return '$_temp0';
  }

  @override
  String receiptFee(String amount) {
    return 'Frais de service : $amount';
  }

  @override
  String receiptTotal(String amount) {
    return 'Total : $amount';
  }

  @override
  String receiptPaid(String method, String when) {
    return 'Payé avec $method, $when';
  }

  @override
  String get rateTitle => 'Notez votre trajet';

  @override
  String get rateDriverFallback => 'Votre chauffeur';

  @override
  String get rateRouteFallback => 'Votre trajet';

  @override
  String rateStarsSemantic(int stars) {
    return '$stars étoiles sur 5';
  }

  @override
  String rateStarTooltip(int star) {
    return '$star étoiles';
  }

  @override
  String get rateCommentHint => 'Ajouter un commentaire (facultatif)';

  @override
  String get rateSubmit => 'Envoyer la note';

  @override
  String get rateSubmitFailure => 'Envoi impossible. Veuillez réessayer.';

  @override
  String get rateThanks => 'Merci d’avoir noté votre trajet.';

  @override
  String get rateBannerTitle => 'Notez votre dernier trajet';

  @override
  String get rateBannerAction => 'Noter';

  @override
  String get testerMenuEmergency => 'Ouvrir P-12 Urgence';

  @override
  String get profileAnonymousName => 'Passager';

  @override
  String get profileVerified => 'Vérifié';

  @override
  String get profileUnverified => 'Non vérifié';

  @override
  String get profileSectionAccount => 'COMPTE';

  @override
  String get profileSectionPreferences => 'PRÉFÉRENCES';

  @override
  String get profileSectionPayments => 'PAIEMENTS';

  @override
  String get profileSectionSupport => 'ASSISTANCE';

  @override
  String get profileRowPersonalInfo => 'Informations personnelles';

  @override
  String get profileRowChangePassword => 'Changer le mot de passe';

  @override
  String get profileRowChangeEmail => 'Changer l’e-mail';

  @override
  String get profileRowNotifications => 'Notifications';

  @override
  String get profileRowFavourites => 'Itinéraires favoris';

  @override
  String get profileRowLanguage => 'Langue';

  @override
  String get profileRowPaymentMethods => 'Modes de paiement';

  @override
  String get profileRowTransactions => 'Transactions';

  @override
  String get profileRowHelpCentre => 'Centre d’aide';

  @override
  String get profileRowReportProblem => 'Signaler un problème';

  @override
  String get profileRowAbout => 'À propos de TroSky';

  @override
  String get profileComingSoon => 'Bientôt';

  @override
  String get profileNextBackendRelease =>
      'Arrive avec la prochaine version du serveur';

  @override
  String get changePasswordTitle => 'Changer le mot de passe';

  @override
  String get changePasswordIntro =>
      'Saisissez votre mot de passe actuel, puis choisissez-en un nouveau.';

  @override
  String get changePasswordCurrentLabel => 'Mot de passe actuel';

  @override
  String get changePasswordNewLabel => 'Nouveau mot de passe';

  @override
  String get changePasswordConfirmLabel => 'Confirmer le nouveau mot de passe';

  @override
  String get changePasswordRevealShow => 'Afficher le mot de passe';

  @override
  String get changePasswordRevealHide => 'Masquer le mot de passe';

  @override
  String get changePasswordObscuredSemantics => 'Mot de passe, masqué';

  @override
  String get changePasswordStrengthWeak => 'Faible';

  @override
  String get changePasswordStrengthFair => 'Moyen';

  @override
  String get changePasswordStrengthGood => 'Bon';

  @override
  String get changePasswordStrengthStrong => 'Fort';

  @override
  String get changePasswordRule =>
      'Au moins 8 caractères, avec des lettres et des chiffres.';

  @override
  String get changePasswordMismatch =>
      'Les deux mots de passe ne correspondent pas.';

  @override
  String get changePasswordWrongCurrent =>
      'Ce mot de passe ne correspond pas à nos données.';

  @override
  String get changePasswordSameAsCurrent =>
      'Le nouveau mot de passe doit être différent de l’actuel.';

  @override
  String get changePasswordTooWeak =>
      'Ce mot de passe ne respecte pas les règles. Essayez-en un plus long avec des lettres et des chiffres.';

  @override
  String get changePasswordRateLimited =>
      'Trop de tentatives. Réessayez dans une minute.';

  @override
  String changePasswordRateLimitedWithSeconds(int seconds) {
    return 'Trop de tentatives. Réessayez dans $seconds s.';
  }

  @override
  String get changePasswordServerError =>
      'Nous n’avons pas pu changer votre mot de passe. Veuillez réessayer.';

  @override
  String get changePasswordOffline =>
      'Vous êtes hors ligne. Reconnectez-vous pour changer votre mot de passe.';

  @override
  String get changePasswordCta => 'Changer le mot de passe';

  @override
  String get changePasswordSuccess => 'Mot de passe changé';

  @override
  String get changeEmailRequestTitle => 'Changer l’e-mail';

  @override
  String get changeEmailCurrentLabel => 'E-mail actuel';

  @override
  String get changeEmailCurrentNone => 'Aucun e-mail enregistré';

  @override
  String get changeEmailNewLabel => 'Nouvel e-mail';

  @override
  String get changeEmailPasswordLabel => 'Mot de passe actuel';

  @override
  String get changeEmailInvalid => 'Saisissez une adresse e-mail valide.';

  @override
  String get changeEmailSameAsCurrent =>
      'Le nouvel e-mail doit être différent de l’actuel.';

  @override
  String get changeEmailAlreadyInUse =>
      'Cet e-mail est déjà lié à un autre compte TroSky.';

  @override
  String get changeEmailDomainNotAllowed =>
      'Les e-mails de ce fournisseur ne sont pas encore acceptés.';

  @override
  String get changeEmailWrongPassword =>
      'Ce mot de passe ne correspond pas à nos données.';

  @override
  String get changeEmailRateLimited =>
      'Trop de tentatives. Réessayez dans une minute.';

  @override
  String changeEmailRateLimitedWithSeconds(int seconds) {
    return 'Trop de tentatives. Réessayez dans $seconds s.';
  }

  @override
  String get changeEmailServerError =>
      'Nous n’avons pas pu lancer le changement d’e-mail. Veuillez réessayer.';

  @override
  String get changeEmailOffline =>
      'Vous êtes hors ligne. Reconnectez-vous pour changer votre e-mail.';

  @override
  String get changeEmailRequestCta => 'Envoyer le code de vérification';

  @override
  String get changeEmailRequestIntro =>
      'Nous enverrons un code à 6 chiffres à votre nouvelle adresse pour confirmer qu’elle est à vous.';

  @override
  String get changeEmailVerifyTitle => 'Vérifiez votre nouvel e-mail';

  @override
  String changeEmailVerifySentTo(String masked) {
    return 'Nous avons envoyé un code à 6 chiffres à $masked.';
  }

  @override
  String get changeEmailVerifyPasteHint =>
      'Vous pouvez coller le code reçu par e-mail.';

  @override
  String get changeEmailVerifyCodeLabel => 'Code à 6 chiffres';

  @override
  String changeEmailVerifyCodeSemantics(int position) {
    return 'Code à 6 chiffres, chiffre $position sur 6';
  }

  @override
  String get changeEmailVerifyResend => 'Renvoyer le code';

  @override
  String changeEmailVerifyResendIn(int seconds) {
    return 'Renvoyer dans $seconds s';
  }

  @override
  String get changeEmailVerifyCta => 'Confirmer le nouvel e-mail';

  @override
  String get changeEmailVerifyWrongCode =>
      'Ce code ne correspond pas. Vérifiez votre e-mail et réessayez.';

  @override
  String get changeEmailVerifyExpired => 'Ce code a expiré. Touchez Renvoyer.';

  @override
  String get changeEmailVerifyTooManyAttempts =>
      'Trop de codes incorrects. Demandez-en un nouveau dans une minute.';

  @override
  String get changeEmailVerifyServerError =>
      'Nous n’avons pas pu confirmer le changement. Veuillez réessayer.';

  @override
  String get changeEmailVerifyOffline =>
      'Vous êtes hors ligne. Reconnectez-vous pour confirmer votre e-mail.';

  @override
  String get changeEmailVerifySuccess => 'E-mail mis à jour';

  @override
  String piiEmailPending(String masked) {
    return 'Le changement pour $masked est en attente de vérification.';
  }

  @override
  String get piiEmailPendingMenu => 'Changement d’e-mail en attente';

  @override
  String get piiEmailPendingContinue => 'Continuer la vérification';

  @override
  String get piiEmailPendingCancel => 'Annuler le changement d’e-mail';

  @override
  String get piiEmailPendingCleared =>
      'Changement en attente effacé de cet appareil. Vous pouvez en lancer un nouveau à tout moment.';

  @override
  String get appearanceTitle => 'Apparence';

  @override
  String get appearanceSystem => 'Comme mon téléphone';

  @override
  String get appearanceLight => 'Clair';

  @override
  String get appearanceDark => 'Sombre';

  @override
  String favouriteRouteSemantics(String route) {
    return 'Itinéraire favori, $route';
  }

  @override
  String get languageTitle => 'Langue';

  @override
  String get languageEnglishName => 'English';

  @override
  String get languageEnglishCode => 'en_GH';

  @override
  String get languageCurrentPill => 'Actuelle';

  @override
  String get languageMoreComingSoon => 'D’autres langues arrivent bientôt.';

  @override
  String get languageCurrentSemantics => 'Langue actuelle : anglais';

  @override
  String get aboutTitle => 'À propos de TroSky';

  @override
  String get aboutTagline => 'Le transport partagé ghanéen, en un seul geste.';

  @override
  String get aboutVersionLabel => 'Version de l’application';

  @override
  String get aboutTerms => 'Conditions d’utilisation';

  @override
  String get aboutPrivacy => 'Politique de confidentialité';

  @override
  String get aboutLicenses => 'Licences open source';

  @override
  String get favouritesEmptyAddCta => 'Ajouter un itinéraire favori';

  @override
  String get profileSignOut => 'Se déconnecter';

  @override
  String get profileSignOutCancel => 'Annuler';

  @override
  String get profileSignOutConfirmTitle => 'Se déconnecter de TroSky ?';

  @override
  String get profileSignOutConfirmBody =>
      'Vous pouvez vous reconnecter à tout moment avec votre téléphone ou votre e-mail.';

  @override
  String get profileDeleteAccount => 'Supprimer le compte';

  @override
  String get piiTitle => 'Informations personnelles';

  @override
  String get piiNameLabel => 'Nom complet';

  @override
  String get piiEmailLabel => 'E-mail';

  @override
  String get piiPhoneLabel => 'Téléphone';

  @override
  String get piiAvatarLabel => 'Photo de profil';

  @override
  String get piiNotSet => 'Non renseigné';

  @override
  String get piiSave => 'Enregistrer';

  @override
  String get piiEditSaved => 'Enregistré.';

  @override
  String get piiEditFailure => 'Enregistrement impossible. Veuillez réessayer.';

  @override
  String get deleteAccountTitle => 'Supprimer le compte';

  @override
  String get deleteAccountWarning =>
      'La suppression de votre compte est définitive.';

  @override
  String get deleteAccountBody =>
      'Vous serez déconnecté partout et votre profil sera supprimé de TroSky. Les règles de conservation des données peuvent nous obliger à garder des historiques de trajets anonymisés pour la comptabilité.';

  @override
  String deleteAccountBalanceNote(String amount) {
    return 'Votre portefeuille contient encore $amount. Dépensez cette somme ou demandez-la d’abord à l’assistance : vous n’y aurez plus accès une fois votre compte supprimé.';
  }

  @override
  String deleteAccountTripsNote(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Vous avez $count trajets à venir. Annulez-les d’abord si vous ne comptez pas les prendre.',
      one:
          'Vous avez un trajet à venir. Annulez-le d’abord si vous ne comptez pas le prendre.',
    );
    return '$_temp0';
  }

  @override
  String get onboardingHaveAccount => 'Vous avez déjà un compte ? Se connecter';

  @override
  String get signUpLegalIntro =>
      'En créant un compte, vous acceptez les conditions d’utilisation et la politique de confidentialité de TroSky.';

  @override
  String get pagedShowMore => 'Afficher plus';

  @override
  String get pagedMoreFailed => 'Impossible d’en charger plus.';

  @override
  String get deleteAccountScopeTitle => 'Ce qui est supprimé :';

  @override
  String get deleteAccountScopeBullets =>
      '• Votre profil, votre nom et vos coordonnées.\n• Les modes de paiement enregistrés.\n• Les itinéraires favoris et les préférences.\n• Les billets enregistrés sur ce téléphone et les données mises en cache.';

  @override
  String get deleteAccountConfirmInstruction =>
      'Pour confirmer, saisissez DELETE ci-dessous, puis votre mot de passe.';

  @override
  String get deleteAccountConfirmLabel => 'Saisissez DELETE';

  @override
  String get deleteAccountPasswordLabel => 'Mot de passe actuel';

  @override
  String get deleteAccountCta => 'Supprimer mon compte';

  @override
  String get deleteAccountDriverBalance =>
      'Il vous reste des gains de chauffeur, ou un retrait est en cours. Retirez d’abord vos gains ou contactez l’équipe TroSky pour obtenir de l’aide.';

  @override
  String get deleteAccountDriverTrip =>
      'Vous êtes en trajet, ou vous en avez accepté un. Terminez-le et vérifiez que tous les passagers sont descendus, ou demandez à l’équipe TroSky de le confier à un autre chauffeur.';

  @override
  String get deleteAccountFailure =>
      'Suppression impossible. Veuillez réessayer.';

  @override
  String get resetRequestTitle => 'Réinitialiser le mot de passe';

  @override
  String get resetRequestInstruction =>
      'Saisissez votre numéro de téléphone ou votre e-mail. Si un compte existe, nous enverrons un code à 6 chiffres.';

  @override
  String get resetIdentifierLabel => 'Téléphone ou e-mail';

  @override
  String get resetRequestCta => 'Envoyer le code';

  @override
  String get resetRequestNeutralConfirmation =>
      'Si un compte existe, nous avons envoyé un code avec des instructions.';

  @override
  String get resetIHaveACode => 'J’ai un code →';

  @override
  String get resetNewTitle => 'Nouveau mot de passe';

  @override
  String get resetCodeLabel => 'Code à 6 chiffres';

  @override
  String get resetNewPasswordLabel => 'Nouveau mot de passe';

  @override
  String get resetConfirmPasswordLabel => 'Confirmer le nouveau mot de passe';

  @override
  String get resetNewCta => 'Définir le nouveau mot de passe';

  @override
  String get resetFailure =>
      'Réinitialisation impossible. Vérifiez le code et réessayez.';

  @override
  String get resetSuccess => 'Mot de passe changé. Veuillez vous reconnecter.';

  @override
  String get signInResetPassword => 'Réinitialiser le mot de passe';

  @override
  String get notifTitle => 'Notifications';

  @override
  String get notifTabInbox => 'Reçues';

  @override
  String get notifTabPrefs => 'Préférences';

  @override
  String get notifEmpty => 'Pas encore de notifications.';

  @override
  String get notifMarkAllRead => 'Tout marquer comme lu';

  @override
  String get notifOpeningToast => 'Ouverture…';

  @override
  String get notifCategoryTransactional => 'Réservations et paiements';

  @override
  String get notifCategorySafety => 'Sécurité';

  @override
  String get notifCategoryPromotional => 'Promotions';

  @override
  String get notifPrefsBannerChannelOnly =>
      'Les réglages par catégorie arrivent. Pour l’instant, choisissez les canaux que nous utilisons.';

  @override
  String get notifOffTitle => 'Ce téléphone bloque nos notifications';

  @override
  String get notifOffBody =>
      'Activez-les pour savoir quand votre chauffeur répond et quand votre trajet change.';

  @override
  String get notifOffSettingsBody =>
      'Pour les activer, ouvrez les paramètres de TroSky sur votre téléphone, puis Notifications.';

  @override
  String get notifOffTurnOn => 'Activer les notifications';

  @override
  String get notifOffOpenSettings => 'Ouvrir les paramètres du téléphone';

  @override
  String get notifPrefsChannelsHeader => 'CANAUX';

  @override
  String get notifPrefsCategoriesHeader => 'CATÉGORIES';

  @override
  String get notifPrefsPushEnabledDesc =>
      'Alertes sur l’écran verrouillé et en haut de l’écran.';

  @override
  String get notifPrefsSmsEnabledDesc =>
      'SMS envoyés à votre numéro de téléphone.';

  @override
  String get notifPrefsEmailEnabledDesc =>
      'Messages envoyés à votre adresse e-mail.';

  @override
  String get notifPrefsBookingUpdates => 'Réservations et trajets';

  @override
  String get notifPrefsBookingUpdatesDesc =>
      'Nouvelles de vos réservations et de vos trajets.';

  @override
  String get notifPrefsPayment => 'Paiements';

  @override
  String get notifPrefsPaymentDesc =>
      'Paiements, remboursements, recharges et versements.';

  @override
  String get notifPrefsPromotions => 'Promotions';

  @override
  String get notifPrefsPromotionsDesc =>
      'Offres et nouveautés. Désactivé tant que vous ne l’activez pas.';

  @override
  String get notifPrefsSafety => 'Sécurité';

  @override
  String get notifPrefsSafetyAlwaysOn =>
      'SOS et urgences pendant un trajet. Notifications toujours activées.';

  @override
  String get notifPrefsAccount => 'Compte';

  @override
  String get notifPrefsAccountAlwaysOn =>
      'Modifications du mot de passe ou de l’adresse e-mail, documents et réponses de l’assistance. Notifications toujours activées.';

  @override
  String notifPrefsAlwaysOnSemantics(String label) {
    return '$label, activé, ne peut pas être désactivé';
  }

  @override
  String notifPrefsOnSemantics(String label) {
    return '$label, activé';
  }

  @override
  String notifPrefsOffSemantics(String label) {
    return '$label, désactivé';
  }

  @override
  String get notifPrefsPushEnabled => 'Notifications push';

  @override
  String get notifPrefsSmsEnabled => 'Notifications par SMS';

  @override
  String get notifPrefsEmailEnabled => 'Notifications par e-mail';

  @override
  String get notifPrefsSaveFailed =>
      'Enregistrement impossible. Modification annulée.';

  @override
  String get notifTimeJustNow => 'À l’instant';

  @override
  String notifTimeMinutes(int minutes) {
    return 'Il y a $minutes min';
  }

  @override
  String notifTimeHours(int hours) {
    return 'Il y a $hours h';
  }

  @override
  String get notifTimeYesterday => 'Hier';

  @override
  String get favouritesTitle => 'Favoris';

  @override
  String get favouritesEmpty =>
      'Enregistrez les itinéraires que vous prenez souvent. Ajoutez-en un depuis Rechercher.';

  @override
  String get favouritesHowToAdd =>
      'Pour ajouter : ouvrez Rechercher → choisissez un itinéraire → touchez le cœur.';

  @override
  String favouriteRow(String origin, String destination) {
    return '$origin → $destination';
  }

  @override
  String get favouriteDelete => 'Supprimer';

  @override
  String get favouriteDeleteConfirmTitle => 'Supprimer ce favori ?';

  @override
  String get favouriteDeleteConfirmBody =>
      'Vous pourrez l’ajouter de nouveau depuis Rechercher.';

  @override
  String get favouriteDeleteFailed => 'Suppression impossible.';

  @override
  String get favouritesPlacesHeader => 'LIEUX';

  @override
  String get favouritesRoutesHeader => 'ITINÉRAIRES ENREGISTRÉS';

  @override
  String get favouritePlaceHome => 'Maison';

  @override
  String get favouritePlaceWork => 'Travail';

  @override
  String get favouritePlaceAddHome => 'Ajouter la maison';

  @override
  String get favouritePlaceAddWork => 'Ajouter le travail';

  @override
  String get favouritePlaceAddFabTooltip => 'Ajouter un lieu';

  @override
  String get favouritePlaceAddTitle => 'Ajouter un lieu';

  @override
  String get favouritePlaceEditTitle => 'Modifier le lieu';

  @override
  String get favouritePlaceKindLabel => 'Type';

  @override
  String get favouritePlaceKindCustom => 'Autre';

  @override
  String get favouritePlaceLabelLabel => 'Nom';

  @override
  String get favouritePlaceStopLabel => 'Arrêt de destination';

  @override
  String favouritePlaceStopNoMatch(String query) {
    return 'Aucun arrêt TroSky ne correspond à « $query ». Essayez un autre nom, comme Madina ou Circle.';
  }

  @override
  String get favouritePlaceStopSearching => 'Recherche des arrêts…';

  @override
  String get favouritePlaceStopPick =>
      'Touchez un arrêt dans la liste pour le choisir.';

  @override
  String get favouritePlaceStopSearchFailed =>
      'Impossible de rechercher les arrêts. Vérifiez votre connexion et saisissez à nouveau.';

  @override
  String get favouritePlaceSaveCta => 'Enregistrer le lieu';

  @override
  String get favouritePlaceEditLabelAction => 'Modifier le nom';

  @override
  String get favouritePlaceDeleteAction => 'Supprimer';

  @override
  String get favouritePlaceDeleteConfirmTitle => 'Supprimer ce lieu ?';

  @override
  String get favouritePlaceDeleteConfirmBody =>
      'Vous pourrez l’ajouter de nouveau plus tard.';

  @override
  String get favouritePlaceSaveFailed =>
      'Enregistrement impossible. Veuillez réessayer.';

  @override
  String get favouritePlaceDeleteFailed =>
      'Suppression impossible. Veuillez réessayer.';

  @override
  String get trackTripShareSheetTitle => 'Partager ce trajet';

  @override
  String get trackTripShareMintCta => 'Partager le lien en direct';

  @override
  String trackTripShareReuseHint(String remaining) {
    return 'Le lien utilisé expire $remaining.';
  }

  @override
  String get trackTripShareStopAction => 'Arrêter le partage';

  @override
  String get trackTripShareStoppedToast =>
      'Partage arrêté. Les anciens liens ne fonctionnent plus.';

  @override
  String get trackTripShareFailedToast =>
      'Partage impossible. Veuillez réessayer.';

  @override
  String homeBellSemantics(int unread) {
    return 'Notifications, $unread non lues';
  }

  @override
  String rateBannerTitleWithDriver(String driver) {
    return 'Notez votre trajet avec $driver';
  }

  @override
  String get rateBannerDismiss => 'Fermer';

  @override
  String searchFavouriteChipSemantics(String label) {
    return 'Favori, $label';
  }

  @override
  String get updateRequiredTitle => 'Mettez TroSky à jour';

  @override
  String get updateRequiredBody =>
      'Cette version de TroSky n’est plus prise en charge. Mettez-la à jour pour continuer à réserver et à voyager.';

  @override
  String get updateRequiredNoLink =>
      'Cette version de TroSky n’est plus prise en charge. Téléchargez la nouvelle version depuis votre boutique d’applications.';

  @override
  String get updateRequiredAction => 'Mettre à jour';

  @override
  String get crashTitle => 'Un problème est survenu';

  @override
  String get crashSubline =>
      'Désolé. Réessayez ; si cela continue, fermez TroSky puis ouvrez-le à nouveau.';

  @override
  String get crashTryAgain => 'Réessayer';

  @override
  String get driverDashboard => 'Tableau de bord';

  @override
  String get driverFallbackName => 'Chauffeur';

  @override
  String get driverOnline => 'En ligne';

  @override
  String get driverOffline => 'Hors ligne';

  @override
  String get driverGoOnline => 'Passer en ligne';

  @override
  String get driverGoOffline => 'Passer hors ligne';

  @override
  String get driverDropOffFirst => 'Déposez d’abord les passagers';

  @override
  String get driverOfflineRefused =>
      'Vous ne pouvez pas passer hors ligne quand des passagers sont à bord ou qu’un trajet est en cours. Déposez tout le monde et terminez d’abord le trajet.';

  @override
  String get driverNotApprovedYet =>
      'Votre compte chauffeur n’a pas encore été approuvé.';

  @override
  String get driverBlocked =>
      'Votre compte chauffeur est bloqué. Contactez l’assistance TroSky.';

  @override
  String get driverGoOnlineForCode =>
      'Passez en ligne pour afficher votre QR d’embarquement.';

  @override
  String get driverActionNotNow =>
      'Cela n’est pas possible à ce stade du trajet.';

  @override
  String get driverNotYourTrip => 'Ce trajet ne vous est pas attribué.';

  @override
  String get driverLoading => 'Chargement';

  @override
  String get driverStatTrips => 'Trajets du jour';

  @override
  String get driverStatEarnings => 'Gains';

  @override
  String get driverStatRating => 'Note';

  @override
  String get driverRatingNone => 'Nouveau';

  @override
  String get driverNoTripToday =>
      'Aucun trajet ne vous est attribué aujourd’hui.';

  @override
  String get driverGoOnlineHint =>
      'Passez en ligne pour afficher votre QR d’embarquement et prendre des passagers.';

  @override
  String driverRouteArrow(String from, String to) {
    return '$from → $to';
  }

  @override
  String driverNextTripLine(String time, String route) {
    return 'Prochain trajet $time · $route';
  }

  @override
  String driverOnBoardLine(int count, String route) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count passagers à bord',
      one: '$count passager à bord',
    );
    return '$_temp0 · $route';
  }

  @override
  String get driverOpenTrip => 'Ouvrir';

  @override
  String get driverQrBoardingActive => 'Embarquement par QR actif';

  @override
  String get driverQrBoardingHint =>
      'Les nouveaux passagers scannent votre code QR pour monter';

  @override
  String get driverYourBoardingQr => 'Votre QR d’embarquement';

  @override
  String driverOnBoardCount(int boarded, int capacity) {
    return '$boarded sur $capacity à bord';
  }

  @override
  String get driverOnBoardCaps => 'À BORD';

  @override
  String get driverShowToPassengers => 'MONTREZ CECI AUX PASSAGERS QUI MONTENT';

  @override
  String get driverQrSemantics =>
      'Code QR d’embarquement à scanner par les passagers';

  @override
  String get driverCodeChanges => 'Le code change toutes les 30 secondes';

  @override
  String get driverScanToBoardHint =>
      'Les passagers le scannent avec l’application TroSky pour confirmer leur montée';

  @override
  String get driverBoarded => 'Montés';

  @override
  String get driverWaiting => 'En attente';

  @override
  String get driverCapacity => 'Capacité';

  @override
  String get driverRecentlyBoarded => 'MONTÉS RÉCEMMENT';

  @override
  String get driverNobodyBoardedYet => 'Personne n’est encore monté.';

  @override
  String driverNameSeat(String name, String seat) {
    return '$name · Place $seat';
  }

  @override
  String driverBoardedAt(String time) {
    return 'À bord à $time';
  }

  @override
  String get driverTypeTicket => 'Saisir un billet';

  @override
  String get driverTicketReference => 'Référence du billet';

  @override
  String get driverBoardTicket => 'Embarquer';

  @override
  String get driverTicketBoarded => 'Passager à bord.';

  @override
  String get driverTicketNotValid =>
      'Ce billet n’est pas valable pour ce trajet.';

  @override
  String driverStartTripBoarded(int count) {
    return 'Démarrer le trajet ($count à bord)';
  }

  @override
  String get driverActiveRoute => 'En route';

  @override
  String driverRouteAndAboard(String route, int count) {
    return '$route · $count à bord';
  }

  @override
  String get driverShowQr => 'Afficher le QR';

  @override
  String get driverManifest => 'Liste des passagers';

  @override
  String get driverManifestEmpty =>
      'Aucun passager n’a encore réservé ce trajet.';

  @override
  String driverSeatJourney(String seat, String from, String to) {
    return 'Place $seat · $from → $to';
  }

  @override
  String get driverDropOff => 'Déposer';

  @override
  String driverDropOffNamed(String name) {
    return 'Déposer $name';
  }

  @override
  String get driverDroppedOff => 'Déposé';

  @override
  String get driverChipBoarded => 'À bord';

  @override
  String get driverChipWaiting => 'En attente';

  @override
  String get driverStartTrip => 'Démarrer le trajet';

  @override
  String get driverPauseTrip => 'Pause';

  @override
  String get driverResumeTrip => 'Reprendre le trajet';

  @override
  String get driverCompleteTrip => 'Terminer le trajet';

  @override
  String get driverCompleteTripTitle => 'Terminer ce trajet ?';

  @override
  String get driverCompleteTripBody =>
      'Les passagers encore à bord sont comptés comme déposés au dernier arrêt.';

  @override
  String get driverTripCompleted => 'Trajet terminé.';

  @override
  String get driverEarnings => 'Gains';

  @override
  String get driverTabEarnings => 'Gains';

  @override
  String get driverThisWeek => 'Cette semaine';

  @override
  String driverWeekTrips(int count, String range) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count trajets',
      one: '$count trajet',
    );
    return '$_temp0 · $range';
  }

  @override
  String get driverToday => 'Aujourd’hui';

  @override
  String driverTodayTrips(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count trajets',
      one: '$count trajet',
    );
    return 'Aujourd’hui · $_temp0';
  }

  @override
  String get driverNoEarningsToday => 'Pas encore de gains aujourd’hui.';

  @override
  String driverTimePassengers(String time, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count passagers',
      one: '$count passager',
    );
    return '$time · $_temp0';
  }

  @override
  String get driverTodaysTrips => 'Trajets du jour';

  @override
  String driverTimeSeats(String time, int booked, int total) {
    return '$time · Places réservées : $booked sur $total';
  }

  @override
  String get driverTripDone => 'Terminé';

  @override
  String get driverTripCancelled => 'Annulé';

  @override
  String get driverTripScheduled => 'Prévu';

  @override
  String get driverTripUnderWay => 'En cours';

  @override
  String get driverOnboardingTitle => 'Devenir chauffeur';

  @override
  String get driverOnboardingSubtitle =>
      'Les informations de votre permis, pour approbation';

  @override
  String get driverLicenceNumber => 'Numéro de permis';

  @override
  String get driverLicenceNumberError => 'Saisissez votre numéro de permis.';

  @override
  String get driverLicenceExpiry => 'Expiration du permis';

  @override
  String get driverLicenceExpiryPick => 'Choisir une date';

  @override
  String get driverLicenceExpiryError =>
      'Choisissez la date d’expiration de votre permis.';

  @override
  String get driverLicenceClass => 'Catégorie du permis (facultatif)';

  @override
  String get driverYearsDriving => 'Années de conduite (facultatif)';

  @override
  String get driverOnboardingSubmit => 'Envoyer pour approbation';

  @override
  String get driverAwaitingTitle => 'En attente d’approbation';

  @override
  String get driverAwaitingBody =>
      'TroSky vérifie votre permis avant que vous puissiez conduire. Cela prend généralement un jour. Nous vous préviendrons dès que vous serez approuvé.';

  @override
  String get driverRejectedTitle => 'Non approuvé';

  @override
  String get driverRejectedBody =>
      'Votre demande pour devenir chauffeur n’a pas été approuvée. Contactez l’assistance TroSky pour savoir pourquoi.';

  @override
  String get driverSuspendedTitle => 'Compte suspendu';

  @override
  String get driverSuspendedBody =>
      'Votre compte chauffeur est suspendu. Contactez l’assistance TroSky pour reprendre la conduite.';

  @override
  String get driverCheckAgain => 'Vérifier à nouveau';

  @override
  String get driverLicenceTaken =>
      'Ce numéro de permis est déjà enregistré pour un autre chauffeur. Vérifiez-le ou contactez l’assistance TroSky.';

  @override
  String get driverTicketHint => 'TKT-';

  @override
  String get driverLicenceNumberHint => 'GHA-DL-0000000';

  @override
  String get driverLicenceClassHint => 'C';

  @override
  String get driverTripNotToday =>
      'Ce trajet n’est pas dans la liste du jour. Ouvrez-le depuis l’onglet Trajets, ou tirez vers le bas pour actualiser.';

  @override
  String get driverGpsNotificationTitle => 'Trajet TroSky en cours';

  @override
  String get driverGpsNotificationText =>
      'La position de votre bus est partagée avec les passagers.';

  @override
  String get driverGpsOff =>
      'Activez la localisation pour que les passagers voient votre bus.';

  @override
  String get driverGpsDenied =>
      'Autorisez la localisation pour que les passagers voient votre bus.';

  @override
  String get driverGpsFix => 'Activer';

  @override
  String driverActionWaiting(String action) {
    return 'Pas de connexion. « $action » sera envoyé quand vous serez de nouveau en ligne.';
  }

  @override
  String driverActionsWaiting(int count) {
    return 'Pas de connexion. $count mises à jour seront envoyées quand vous serez de nouveau en ligne.';
  }

  @override
  String get driverActionTryNow => 'Essayer';

  @override
  String driverActionRefused(String action, String reason) {
    return '« $action » n’a pas abouti : $reason';
  }

  @override
  String driverManifestSaved(String time) {
    return 'Hors ligne. Liste enregistrée à $time.';
  }

  @override
  String get sosReasonThreat => 'On me menace';

  @override
  String get sosDriverSentTitle => 'Alerte envoyée';

  @override
  String get sosDriverSentBody =>
      'L’équipe des opérations de TroSky a reçu votre alerte. Si vous êtes en danger maintenant, appelez le 191.';

  @override
  String get driverPhotoRemove => 'Supprimer';

  @override
  String get driverIncidentPhoto => 'Photo de la scène (facultatif)';

  @override
  String get driverIncidentWaiting =>
      'Nous n’avons pas encore pu l’envoyer. Votre signalement est enregistré sur ce téléphone et sera envoyé automatiquement.';

  @override
  String get driverIncidentPhotoLeftTitle => 'Signalement envoyé';

  @override
  String get driverIncidentPhotoSending =>
      'L’équipe des opérations a reçu votre signalement. Envoi de la photo…';

  @override
  String get driverIncidentPhotoLeftBody =>
      'L’équipe des opérations a reçu votre signalement, mais la photo n’a pas pu être envoyée.';

  @override
  String get driverIncidentPhotoRetry => 'Renvoyer la photo';

  @override
  String get driverIncidentPhotoWaiting =>
      'Signalement envoyé. La photo est enregistrée sur ce téléphone et sera envoyée automatiquement.';

  @override
  String get driverIncidentPhotoRefused =>
      'L’équipe des opérations a reçu votre signalement, mais elle ne peut pas utiliser cette photo. Choisissez-en une autre ou terminez sans photo.';

  @override
  String get driverIncidentPhotoReplace => 'Choisir une autre photo';

  @override
  String get driverIncidentPhotoSkip => 'Terminer sans photo';

  @override
  String get driverTripsTitle => 'Trajets';

  @override
  String get driverTripsToday => 'Aujourd’hui';

  @override
  String get driverNoUpcomingTrips =>
      'Aucun trajet ne vous est attribué après aujourd’hui.';

  @override
  String get driverNoPastTrips => 'Vos trajets terminés s’afficheront ici.';

  @override
  String get driverTripsMore => 'Afficher plus';

  @override
  String get driverTripsMoreFailed => 'Impossible de charger plus de trajets.';

  @override
  String driverDateTime(String date, String time) {
    return '$date · $time';
  }

  @override
  String get driverRangeWeek => 'Semaine';

  @override
  String get driverRangeMonth => 'Mois';

  @override
  String get driverRangePrevious => 'Avant';

  @override
  String get driverRangeNext => 'Après';

  @override
  String driverRangeTrips(int count) {
    return 'Trajets · $count';
  }

  @override
  String get driverRangeTripsTitle => 'Trajets';

  @override
  String get driverNoEarningsRange => 'Aucun gain sur cette période.';

  @override
  String get driverStatementShare => 'Partager le relevé';

  @override
  String get driverStatementFailed =>
      'Impossible de créer le relevé. Réessayez.';

  @override
  String driverStatementSubject(String range) {
    return 'Gains TroSky $range';
  }

  @override
  String get driverDocsInsuranceHint =>
      'Photographiez l’attestation du véhicule que vous conduisez et saisissez sa date d’expiration.';

  @override
  String get driverAwaitingPapers => 'Vos documents';

  @override
  String get driverRejectedPapersBody =>
      'Votre demande pour devenir chauffeur n’a pas été approuvée. Vous trouverez ci-dessous les documents qui vous ont été renvoyés, ainsi que le motif de chaque renvoi. Envoyez-les de nouveau, puis contactez l’assistance TroSky pour une nouvelle vérification.';

  @override
  String get driverInsuranceBlockedTitle => 'Renouvelez votre assurance';

  @override
  String driverInsuranceBlockedBody(String date) {
    return 'Votre assurance a expiré le $date, vous ne pouvez donc plus prendre de trajets. Envoyez la nouvelle attestation. Vous pourrez conduire à nouveau dès que TroSky l’aura confirmée.';
  }

  @override
  String get driverInsuranceBlockedBodyNoDate =>
      'Votre assurance a expiré, vous ne pouvez donc plus prendre de trajets. Envoyez la nouvelle attestation. Vous pourrez conduire à nouveau dès que TroSky l’aura confirmée.';

  @override
  String get driverInsuranceInReview =>
      'TroSky vérifie votre nouvelle attestation d’assurance.';

  @override
  String get driverInsuranceUpload => 'Envoyer l’assurance';

  @override
  String driverPaperExpires(String paper, String date) {
    return '$paper : expire le $date. Envoyez le nouveau document avant cette date pour continuer à conduire.';
  }

  @override
  String driverPaperExpired(String paper, String date) {
    return '$paper : a expiré le $date. Envoyez le nouveau document.';
  }

  @override
  String driverInsuranceRenewBy(String date, String renewBy) {
    return 'Votre assurance a expiré le $date. Renouvelez-la au plus tard le $renewBy, sinon vous ne pourrez plus prendre de trajets.';
  }

  @override
  String driverPaperSentBack(String paper) {
    return 'TroSky a renvoyé un document : $paper. Envoyez-le de nouveau.';
  }

  @override
  String get driverPaperUpload => 'Envoyer';

  @override
  String driverWithdrawProve(String amount) {
    return 'Confirmez que c’est bien vous pour retirer $amount';
  }

  @override
  String get driverGpsFake =>
      'Ce téléphone envoie une fausse position. Désactivez l’application de fausse localisation pour que les passagers voient le bus.';

  @override
  String get driverGoalTitle => 'Objectif de la semaine';

  @override
  String get driverGoalEmpty =>
      'Fixez ce que vous voulez gagner chaque semaine et suivez vos progrès.';

  @override
  String get driverGoalSet => 'Fixer un objectif';

  @override
  String get driverGoalChange => 'Modifier';

  @override
  String driverGoalProgress(String earned, String goal) {
    return '$earned sur $goal';
  }

  @override
  String driverGoalReached(String earned, String goal) {
    return 'Objectif atteint : $earned sur $goal';
  }

  @override
  String get driverGoalAmount => 'Montant en cedis';

  @override
  String get driverGoalInvalid =>
      'Saisissez un montant supérieur à zéro, comme 150 ou 150.50.';

  @override
  String get driverGoalSave => 'Enregistrer';

  @override
  String get driverGoalRemove => 'Supprimer l’objectif';

  @override
  String get bookingScanToBoard => 'Scanner pour monter';

  @override
  String get boardTitle => 'Scanner pour monter';

  @override
  String get boardCameraSemantics =>
      'Appareil photo. Visez le code QR sur le téléphone du chauffeur.';

  @override
  String get boardPointCamera => 'Visez le QR du chauffeur';

  @override
  String get boardPointCameraHint =>
      'Demandez au chauffeur d’afficher le QR d’embarquement, puis tenez votre téléphone stable au-dessus.';

  @override
  String get boardBoarding => 'Embarquement…';

  @override
  String get boardBoardingHint =>
      'Nous vérifions votre billet et que vous êtes près du véhicule.';

  @override
  String get boardBoarded => 'Vous êtes à bord';

  @override
  String get boardBoardedHint =>
      'Bon trajet. Votre billet est maintenant marqué comme utilisé.';

  @override
  String get boardFailedTitle => 'Embarquement impossible';

  @override
  String get boardNotACode =>
      'Ce n’est pas un QR d’embarquement TroSky. Scannez le code sur le téléphone du chauffeur.';

  @override
  String get boardWrongTrip =>
      'Ce QR est pour un autre trajet. Vérifiez que vous êtes au bon véhicule.';

  @override
  String get boardCodeInvalid =>
      'Ce code n’est plus valable. Scannez à nouveau le code sur le téléphone du chauffeur : il change toutes les 30 secondes.';

  @override
  String get boardTooFar =>
      'Vous devez être près du véhicule pour embarquer. Approchez-vous et scannez à nouveau.';

  @override
  String get boardNotNow =>
      'Cette réservation ne peut pas embarquer maintenant : l’embarquement n’est pas ouvert, ou il a déjà été fait.';

  @override
  String get boardLocationNeeded =>
      'L’embarquement a besoin de votre position, pour vérifier que vous êtes près du véhicule. Autorisez-la et scannez à nouveau.';

  @override
  String get boardNoPosition =>
      'Nous n’avons pas trouvé votre position. Activez la localisation et scannez à nouveau.';

  @override
  String get boardCameraRefused => 'L’appareil photo est désactivé pour TroSky';

  @override
  String get boardCameraHint =>
      'Autorisez l’appareil photo dans les paramètres de votre téléphone pour scanner le QR du chauffeur, ou montrez-lui votre billet.';

  @override
  String get boardScanAgain => 'Scanner à nouveau';

  @override
  String get boardOpenSettings => 'Ouvrir les paramètres';

  @override
  String get boardDone => 'Terminé';

  @override
  String get boardCameraUnavailable => 'L’appareil photo ne fonctionne pas';

  @override
  String get boardCameraUnavailableHint =>
      'Réessayez, ou montrez plutôt votre billet au chauffeur.';

  @override
  String get driverProfileVerified => 'Chauffeur vérifié';

  @override
  String get driverProfileRatings => 'Notes du chauffeur';

  @override
  String get driverProfileOverall => 'Global';

  @override
  String driverProfileRatingCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count notes',
      one: '$count note',
    );
    return '$_temp0';
  }

  @override
  String get driverProfileNoRatings =>
      'Pas encore de notes. Les passagers vous notent après un trajet.';

  @override
  String get driverProfileSafety => 'Sécurité';

  @override
  String get driverProfileCleanliness => 'Propreté';

  @override
  String get driverProfileProfessionalism => 'Sérieux';

  @override
  String get driverProfileTimeliness => 'Ponctualité';

  @override
  String driverProfileRatingBar(String aspect, String score) {
    return '$aspect : $score sur 5';
  }

  @override
  String get driverProfileLicence => 'Permis';

  @override
  String get driverProfileDocuments => 'Documents';

  @override
  String get driverProfileNoDocuments =>
      'Aucun document envoyé pour l’instant.';

  @override
  String get driverDocLicence => 'Permis de conduire';

  @override
  String get driverDocPhoto => 'Photo de profil';

  @override
  String get driverDocGhanaCard => 'Ghana Card';

  @override
  String get driverDocPolice => 'Casier judiciaire';

  @override
  String get driverDocInsurance => 'Attestation d’assurance';

  @override
  String get driverDocRegistration => 'Carte grise';

  @override
  String get driverDocRoadworthy => 'Contrôle technique';

  @override
  String get driverDocOther => 'Autre document';

  @override
  String get driverDocApproved => 'Approuvé';

  @override
  String get driverDocPending => 'En attente';

  @override
  String get driverDocRejected => 'Refusé';

  @override
  String get driverDocExpired => 'Expiré';

  @override
  String get driverDocsTitle => 'Documents';

  @override
  String get driverDocsIntro =>
      'Envoyez des photos nettes de vos papiers. Un administrateur TroSky vérifie votre permis auprès de la DVLA et votre Ghana Card auprès de la NIA avant que vous puissiez conduire.';

  @override
  String driverDocsProgress(int approved, int total) {
    return '$approved documents obligatoires approuvés sur $total';
  }

  @override
  String get driverDocsPrivacy =>
      'Seule l’équipe de vérification de TroSky peut voir vos documents. Ils sont conservés en sécurité et ne sont jamais montrés aux passagers.';

  @override
  String get driverDocsRequired => 'Obligatoire';

  @override
  String get driverDocsOptional => 'Facultatif';

  @override
  String get driverDocsNotUploaded => 'Non envoyé';

  @override
  String get driverDocsInReview => 'En cours d’examen';

  @override
  String driverDocsRejectedReason(String reason) {
    return 'Veuillez l’envoyer de nouveau : $reason';
  }

  @override
  String get driverDocsUpload => 'Envoyer';

  @override
  String get driverDocsUploadAgain => 'Envoyer de nouveau';

  @override
  String get driverDocsReplace => 'Remplacer';

  @override
  String get driverDocsLicenceHint =>
      'Prenez en photo le recto et le verso de votre permis de conduire DVLA. Vérifiez que chaque mot est net et que rien n’est coupé.';

  @override
  String get driverDocsGhanaCardHint =>
      'Prenez en photo le recto et le verso de votre Ghana Card. Vérifiez que le numéro de la carte et votre photo sont nets.';

  @override
  String get driverDocsPhotoHint =>
      'Prenez une photo nette de votre visage, bien éclairé, sans chapeau ni lunettes de soleil. Elle nous sert à confirmer que c’est bien vous.';

  @override
  String get driverDocsPoliceHint =>
      'Si vous avez un extrait de casier judiciaire, photographiez sa première page.';

  @override
  String get driverDocsSideFront => 'Recto';

  @override
  String get driverDocsSideBack => 'Verso';

  @override
  String get driverDocsSidePhoto => 'Votre photo';

  @override
  String get driverDocsSidePage => 'Première page';

  @override
  String get driverDocsExpiry => 'Date d’expiration';

  @override
  String get driverDocsSubmit => 'Envoyer pour examen';

  @override
  String get driverDocsUploadFailed =>
      'Nous n’avons pas pu envoyer votre document. Vérifiez votre connexion et réessayez.';

  @override
  String get driverDocsFileRejected =>
      'Nous n’avons pas pu utiliser cette photo. Reprenez-la avec un bon éclairage et réessayez.';

  @override
  String get driverDocsDatePassed =>
      'Cette date d’expiration est passée. Envoyez un document encore valable.';

  @override
  String get driverDocsSent =>
      'Envoyé. Nous vous préviendrons une fois la vérification faite.';

  @override
  String get driverProfileManageDocuments =>
      'Envoyer ou mettre à jour des documents';

  @override
  String get driverAwaitingUploadDocs => 'Envoyez vos documents';

  @override
  String get driverAwaitingDocsMissing =>
      'Envoyez votre permis, votre Ghana Card et votre photo pour que nous puissions les vérifier.';

  @override
  String get driverProfileVehicle => 'Véhicule';

  @override
  String get driverProfileNoVehicle =>
      'Pas encore de véhicule attribué. Le propriétaire de votre flotte vous en attribue un.';

  @override
  String get driverProfilePlate => 'Immatriculation';

  @override
  String get driverProfileCapacity => 'Capacité';

  @override
  String driverProfileCapacityValue(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count passagers',
      one: '$count passager',
    );
    return '$_temp0';
  }

  @override
  String get driverProfileStatus => 'État';

  @override
  String get driverVehicleBus => 'Bus';

  @override
  String get driverVehicleMinibus => 'Minibus';

  @override
  String get driverVehicleShuttle => 'Navette';

  @override
  String get driverVehicleSedan => 'Berline';

  @override
  String get driverVehicleOther => 'Véhicule';

  @override
  String get driverVehicleSuspended => 'Suspendu';

  @override
  String get driverProfileLicenceClass => 'Catégorie du permis';

  @override
  String get subscribePlacesError =>
      'Impossible de charger vos lieux Maison et Travail.';

  @override
  String get subscribeRetry => 'Réessayer';

  @override
  String get subscribeTitle => 'Abonnement trajets';

  @override
  String get subscribeSubtitle => 'Un véhicule garanti, chaque jour';

  @override
  String get subscribeBack => 'Retour';

  @override
  String get subscribeRouteLabel => 'ITINÉRAIRE';

  @override
  String get subscribeDaysLabel => 'JOURS DE TRAJET';

  @override
  String get subscribeSlotsLabel => 'HORAIRES';

  @override
  String get subscribePlanLabel => 'FORMULE';

  @override
  String get subscribePlaceNotSet => 'Pas encore défini';

  @override
  String get subscribePlaceLoading => 'Chargement…';

  @override
  String get subscribePlaceSet => 'Définir';

  @override
  String get subscribeDayMon => 'Lun';

  @override
  String get subscribeDayTue => 'Mar';

  @override
  String get subscribeDayWed => 'Mer';

  @override
  String get subscribeDayThu => 'Jeu';

  @override
  String get subscribeDayFri => 'Ven';

  @override
  String get subscribeDaySat => 'Sam';

  @override
  String get subscribeMorning => 'Départ du matin';

  @override
  String get subscribeEvening => 'Retour du soir';

  @override
  String get subscribePlanWeekly => 'Semaine';

  @override
  String get subscribePlanMonthly => 'Mois';

  @override
  String get subscribeBestValue => 'MEILLEUR PRIX';

  @override
  String get subscribePriceSoon => 'Prix bientôt';

  @override
  String get subscribeSavingsVs =>
      'par rapport à des trajets réservés un par un';

  @override
  String get subscribeComingSoon => 'Abonnements bientôt disponibles';

  @override
  String get subscribeComingSoonNote =>
      'Choisissez vos jours et vos heures dès maintenant. Vous pourrez vous abonner dès l’ouverture des formules.';

  @override
  String get subscribePickADay => 'Choisissez au moins un jour de trajet.';

  @override
  String get subscribeDemoDone =>
      'Version de démonstration : aucune formule achetée, rien n’a été payé.';

  @override
  String subscribePlanTrips(int days, int trips) {
    return '$days jours × $trips trajets';
  }

  @override
  String subscribePlanSave(String amount) {
    return 'Économisez $amount';
  }

  @override
  String subscribeSavingsWeek(String amount) {
    return 'Vous économisez $amount cette semaine';
  }

  @override
  String subscribeSavingsMonth(String amount) {
    return 'Vous économisez $amount ce mois-ci';
  }

  @override
  String subscribeCtaWeekly(String price) {
    return 'S’abonner : $price/semaine';
  }

  @override
  String subscribeCtaMonthly(String price) {
    return 'S’abonner : $price/mois';
  }

  @override
  String get driverAcceptRequest => 'Accepter';

  @override
  String get driverAcceptTrip => 'Accepter le trajet';

  @override
  String get driverAvailableBalance => 'Solde disponible';

  @override
  String get driverBackHome => 'Retour à l’accueil';

  @override
  String get driverChannelAirtelTigo => 'AirtelTigo Money';

  @override
  String get driverChannelCard => 'Carte de débit';

  @override
  String get driverChannelTelecel => 'Telecel Cash';

  @override
  String get driverChannelWallet => 'Portefeuille TroSky';

  @override
  String get driverDecline => 'Refuser';

  @override
  String get driverWithdrawUnconfirmed =>
      'Nous n’avons pas pu confirmer votre demande. Consultez Retraits récents avant d’en refaire une.';

  @override
  String get driverDeclineCantReach =>
      'Impossible d’atteindre l’arrêt de départ';

  @override
  String get driverDeclineConfirm => 'Refuser';

  @override
  String get driverDeclineOther => 'Une autre raison';

  @override
  String get driverDeclineRequestTitle => 'Refuser cette réservation ?';

  @override
  String get driverDeclineRunningLate => 'Je suis en retard';

  @override
  String get driverDeclineTripTitle => 'Refuser ce trajet ?';

  @override
  String get driverDeclineVehicleFull => 'Le véhicule est plein';

  @override
  String get driverDeclineWhy =>
      'Expliquez pourquoi à l’équipe des opérations. Un autre véhicule est proposé au passager.';

  @override
  String driverDepartsAt(String time) {
    return 'Départ $time';
  }

  @override
  String driverDistanceKm(String km) {
    return '$km km';
  }

  @override
  String driverDurationMin(int minutes) {
    return 'Env. $minutes min';
  }

  @override
  String get driverEstimatedEarning => 'Gain estimé';

  @override
  String driverIncidentAboard(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count passagers à bord',
      one: '$count passager à bord',
    );
    return '$_temp0';
  }

  @override
  String get driverIncidentAboardHint =>
      'L’équipe des opérations le verra avec votre signalement';

  @override
  String get driverIncidentAccident => 'Accident';

  @override
  String get driverIncidentBreakdown => 'Panne';

  @override
  String get driverIncidentDescribeMore =>
      'Décrivez ce qui s’est passé en quelques mots (au moins 10 caractères).';

  @override
  String get driverIncidentDescription => 'Description';

  @override
  String get driverIncidentDescriptionHint =>
      'Que s’est-il passé ? Les passagers sont-ils en sécurité ?';

  @override
  String get driverIncidentGps => 'Détecté par GPS';

  @override
  String get driverIncidentLocating => 'Recherche de votre position…';

  @override
  String get driverIncidentLocationAttached =>
      'Votre position actuelle est jointe';

  @override
  String get driverIncidentNoLocation => 'Position indisponible';

  @override
  String get driverIncidentNoLocationHint =>
      'Le signalement sera envoyé sans votre position';

  @override
  String get driverIncidentPassenger => 'Problème passager';

  @override
  String get driverIncidentPickType => 'Choisissez ce qui s’est passé.';

  @override
  String get driverIncidentRoadHazard => 'Danger sur la route';

  @override
  String get driverIncidentSent =>
      'Signalement envoyé. L’équipe des opérations de TroSky a été prévenue.';

  @override
  String get driverIncidentSubmit => 'Envoyer le signalement';

  @override
  String get driverIncidentSubtitle =>
      'Alerter immédiatement l’équipe des opérations de TroSky';

  @override
  String get driverIncidentType => 'Type d’incident';

  @override
  String get driverIncomingRequest => 'Nouvelle demande';

  @override
  String driverMoreRequests(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count autres demandes en attente',
      one: '$count autre demande en attente',
    );
    return '$_temp0';
  }

  @override
  String get driverNewTripAssigned => 'Nouveau trajet attribué';

  @override
  String get driverNoRequestsBody =>
      'Les nouvelles demandes de réservation s’affichent ici quand vous êtes en ligne.';

  @override
  String get driverNoRequestsTitle => 'Aucune demande en attente';

  @override
  String get driverNoWithdrawals => 'Pas encore de retraits.';

  @override
  String driverPassengerCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count passagers',
      one: '$count passager',
    );
    return '$_temp0';
  }

  @override
  String get driverPassengerReceipts => 'Reçus des passagers';

  @override
  String get driverPaymentMethods => 'Modes de paiement';

  @override
  String get driverPaymentReceipts => 'Reçus de paiement';

  @override
  String get driverReceiptsEmpty => 'Pas encore de paiements pour ce trajet.';

  @override
  String get driverRecentWithdrawals => 'Retraits récents';

  @override
  String get driverReportIncident => 'Signaler un incident';

  @override
  String get driverRequestAccepted =>
      'Réservation acceptée. Le passager est invité à payer.';

  @override
  String get driverRequestDeclined =>
      'Réservation refusée. Elle passe à un autre véhicule.';

  @override
  String get driverRequestMoved => 'Vient d’un autre véhicule';

  @override
  String driverRequestSeats(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count places demandées',
      one: '$count place demandée',
    );
    return '$_temp0';
  }

  @override
  String driverRequestSeatsFor(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count places',
      one: '$count place',
    );
    return '$_temp0 pour $name';
  }

  @override
  String driverRequestSecondsLeft(int seconds) {
    String _temp0 = intl.Intl.pluralLogic(
      seconds,
      locale: localeName,
      other: 'Encore $seconds secondes pour répondre',
      one: 'Encore $seconds seconde pour répondre',
    );
    return '$_temp0';
  }

  @override
  String get driverRequestGone =>
      'Cette demande a déjà reçu une réponse ou a expiré.';

  @override
  String driverRequestsWaiting(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count demandes de réservation',
      one: 'Nouvelle demande de réservation',
    );
    return '$_temp0';
  }

  @override
  String get driverRequestAlertBody =>
      'Acceptez ou refusez avant qu’elle ne passe à un autre véhicule.';

  @override
  String get driverRespond => 'Répondre';

  @override
  String get driverRoute => 'Itinéraire';

  @override
  String get driverRouteEnd => 'Dernier arrêt';

  @override
  String get driverRouteStart => 'Premier arrêt';

  @override
  String driverSeatLabel(String seat) {
    return 'Place $seat';
  }

  @override
  String driverSeatsOf(int booked, int total) {
    return '$booked / $total';
  }

  @override
  String get driverStatPassengers => 'Passagers';

  @override
  String get driverStatPerSeat => 'Par place';

  @override
  String get driverTodaysEarnings => 'Gains du jour';

  @override
  String get driverTripAccepted => 'Trajet accepté.';

  @override
  String get driverTripCollected => 'Encaissé sur ce trajet';

  @override
  String get driverTripDeclined =>
      'Trajet refusé. L’équipe des opérations l’attribuera à un autre chauffeur.';

  @override
  String get driverWithdraw => 'Retirer';

  @override
  String get driverWithdrawAboveBalance =>
      'C’est plus que votre solde disponible.';

  @override
  String get driverWithdrawAmount => 'Montant du retrait';

  @override
  String driverWithdrawAmountCta(String amount) {
    return 'Retirer $amount';
  }

  @override
  String get driverWithdrawAmountInvalid =>
      'Saisissez un montant comme 150 ou 150.50.';

  @override
  String get driverWithdrawConfirm => 'Retirer';

  @override
  String driverWithdrawConfirmBody(String network, String number) {
    return 'Nous l’enverrons sur $network au $number une fois le versement approuvé par TroSky. Vérifiez le numéro : un versement à un mauvais numéro ne peut pas être annulé.';
  }

  @override
  String driverWithdrawConfirmTitle(String amount) {
    return 'Retirer $amount ?';
  }

  @override
  String get driverWithdrawFrozen =>
      'Votre portefeuille est bloqué. Veuillez contacter l’assistance TroSky.';

  @override
  String get driverWithdrawMax => 'Max';

  @override
  String driverWithdrawMinimum(String amount) {
    return 'Le retrait minimum est de $amount.';
  }

  @override
  String get driverWithdrawNote =>
      'Frais de traitement : 0,00 ₵ · Versé après approbation par TroSky, généralement sous un jour.';

  @override
  String get driverWithdrawNumber => 'Numéro de compte Mobile Money';

  @override
  String get driverWithdrawPhoneLabel => 'Numéro à créditer';

  @override
  String get driverWithdrawPhoneInvalid =>
      'Saisissez un numéro mobile ghanéen valide.';

  @override
  String get driverWithdrawSent =>
      'Retrait demandé. Vous serez payé une fois qu’il sera approuvé.';

  @override
  String get driverWithdrawSubtitle => 'Transfert vers Mobile Money';

  @override
  String get driverWithdrawTitle => 'Retirer mes gains';

  @override
  String get driverWithdrawToMomo => 'Retirer vers MoMo';

  @override
  String get driverWithdrawalApproved => 'Approuvé';

  @override
  String get driverWithdrawalCompleted => 'Versé';

  @override
  String get driverWithdrawalFailed => 'Échec';

  @override
  String get driverWithdrawalPending => 'En cours d’examen';

  @override
  String get driverWithdrawalRejected => 'Refusé';

  @override
  String get driverIncidentLocation => 'Position';

  @override
  String get profileGhanaCardUnverified => 'Ghana Card non vérifiée';

  @override
  String get profileGhanaCardPending => 'Ghana Card en cours d’examen';

  @override
  String get profileGhanaCardVerified => 'Ghana Card vérifiée';

  @override
  String get profileGhanaCardRejected => 'Ghana Card refusée';

  @override
  String get profileAvatarVerified => 'Vérifié';

  @override
  String get profileVerifyCardTitle => 'Vérifier la Ghana Card';

  @override
  String get profileVerifyCardBody =>
      'Plafonds plus élevés · Badge de confiance';

  @override
  String get profileVerifyCardAction => 'Vérifier';

  @override
  String get profileVerifyCardPendingBody =>
      'Nous vous préviendrons une fois la vérification faite';

  @override
  String get profileVerifyCardRejectedBody =>
      'Touchez pour voir pourquoi et la renvoyer';

  @override
  String get profileVerifyCardRetry => 'Réessayer';

  @override
  String get profileRowSavedAddresses => 'Adresses enregistrées';

  @override
  String get profileRowTrustedContacts => 'Contacts de confiance';

  @override
  String get profileRowPrivacySecurity => 'Confidentialité et sécurité';

  @override
  String get ghanaCardTitle => 'Vérifiez votre Ghana Card';

  @override
  String get ghanaCardIntro =>
      'Facultatif. Une carte vérifiée ajoute un badge de confiance à votre profil et relève vos plafonds.';

  @override
  String get ghanaCardPrivacy =>
      'Seule l’équipe de vérification de TroSky voit ces photos. Si votre carte n’est pas acceptée, elles sont supprimées.';

  @override
  String get ghanaCardNumberLabel => 'Numéro de Ghana Card';

  @override
  String get ghanaCardNumberHint => 'GHA-123456789-0';

  @override
  String get ghanaCardNumberInvalid =>
      'Saisissez le numéro tel qu’il figure sur votre carte, comme GHA-123456789-0.';

  @override
  String get ghanaCardFrontTitle => 'Recto de votre carte';

  @override
  String get ghanaCardFrontHint =>
      'Posez-la à plat, bien éclairée, avec les quatre coins dans la photo.';

  @override
  String get ghanaCardSelfieTitle => 'Un selfie';

  @override
  String get ghanaCardSelfieHint =>
      'Regardez l’appareil photo, sans chapeau ni lunettes de soleil. Nous comparons votre visage à la photo figurant sur votre carte.';

  @override
  String get ghanaCardTakePhoto => 'Prendre une photo';

  @override
  String get ghanaCardChooseGallery => 'Choisir dans la galerie';

  @override
  String get ghanaCardRetake => 'Reprendre';

  @override
  String get ghanaCardPhotoAdded => 'Photo ajoutée';

  @override
  String get ghanaCardSubmit => 'Envoyer pour vérification';

  @override
  String get ghanaCardCameraDenied =>
      'TroSky ne peut pas utiliser l’appareil photo. Autorisez-le dans les Paramètres, ou choisissez une photo dans votre galerie.';

  @override
  String get ghanaCardPhotoFailed =>
      'Cette photo n’a pas pu être utilisée. Essayez-en une autre.';

  @override
  String get ghanaCardNotAvailable =>
      'La vérification de la Ghana Card n’est pas encore disponible. Veuillez réessayer bientôt.';

  @override
  String get ghanaCardSubmitFailed =>
      'Nous n’avons pas pu envoyer votre carte. Vérifiez votre connexion et réessayez.';

  @override
  String get ghanaCardPendingTitle => 'Nous vérifions votre carte';

  @override
  String get ghanaCardPendingBody =>
      'Cela prend généralement jusqu’à un jour. Nous vous enverrons une notification quand ce sera fait.';

  @override
  String get ghanaCardVerifiedTitle => 'Votre Ghana Card est vérifiée';

  @override
  String get ghanaCardVerifiedBody => 'Votre profil affiche le badge vérifié.';

  @override
  String get ghanaCardRejectedTitle =>
      'Nous n’avons pas pu vérifier votre carte';

  @override
  String ghanaCardRejectedReason(String reason) {
    return 'Raison : $reason';
  }

  @override
  String get ghanaCardSendAgain => 'L’envoyer de nouveau';

  @override
  String ghanaCardNumberOnFile(String number) {
    return 'Carte $number';
  }

  @override
  String get ghanaCardLoadFailed =>
      'Impossible de charger l’état de votre vérification.';

  @override
  String get ghanaCardRetry => 'Réessayer';

  @override
  String get trustedContactsTitle => 'Contacts de confiance';

  @override
  String get trustedContactsIntro =>
      'Si vous envoyez un SOS, TroSky envoie un SMS à ces personnes pour qu’elles sachent que vous avez besoin d’aide.';

  @override
  String get trustedContactsEmptyTitle => 'Pas encore de contacts de confiance';

  @override
  String get trustedContactsEmptyBody =>
      'Ajoutez une personne de confiance, comme un membre de votre famille, pour que nous la prévenions si vous envoyez un SOS.';

  @override
  String get trustedContactsAdd => 'Ajouter un contact';

  @override
  String get trustedContactsNameLabel => 'Nom';

  @override
  String get trustedContactsPhoneLabel => 'Numéro de téléphone';

  @override
  String get trustedContactsRelationLabel => 'Lien avec vous (facultatif)';

  @override
  String get trustedContactsSave => 'Enregistrer';

  @override
  String get trustedContactsPrimary => 'Principal';

  @override
  String get trustedContactsRemove => 'Supprimer';

  @override
  String trustedContactsRemoveTitle(String name) {
    return 'Supprimer $name ?';
  }

  @override
  String get trustedContactsRemoveBody =>
      'Cette personne ne recevra pas de SMS si vous envoyez un SOS.';

  @override
  String get trustedContactsCancel => 'Annuler';

  @override
  String get trustedContactsNameInvalid => 'Saisissez son nom.';

  @override
  String get trustedContactsSaveFailed =>
      'Impossible d’enregistrer ce contact. Réessayez.';

  @override
  String get trustedContactsRemoveFailed =>
      'Impossible de supprimer ce contact. Réessayez.';

  @override
  String get trustedContactsLoadFailed =>
      'Impossible de charger vos contacts de confiance.';

  @override
  String get devicesTitle => 'Appareils et sessions';

  @override
  String get devicesIntro =>
      'Téléphones et navigateurs connectés à votre compte. Si vous n’en reconnaissez pas un, ou si vous avez perdu un téléphone, déconnectez-le.';

  @override
  String get devicesThisPhone => 'Ce téléphone';

  @override
  String get devicesActiveNow => 'Actif maintenant';

  @override
  String devicesLastActive(String when) {
    return 'Dernière activité : $when';
  }

  @override
  String get devicesSignOut => 'Déconnecter';

  @override
  String devicesSignOutSemantics(String device) {
    return 'Déconnecter $device';
  }

  @override
  String get devicesSignOutOthers => 'Déconnecter tous les autres appareils';

  @override
  String devicesSignOutOneTitle(String device) {
    return 'Déconnecter $device ?';
  }

  @override
  String get devicesSignOutOneBody =>
      'Il faudra votre mot de passe ou un code pour s’y reconnecter.';

  @override
  String get devicesSignOutOthersTitle =>
      'Déconnecter tous les autres appareils ?';

  @override
  String get devicesSignOutOthersBody =>
      'Il faudra votre mot de passe ou un code pour se reconnecter sur tous les appareils, sauf ce téléphone.';

  @override
  String devicesSignedOut(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count appareils déconnectés.',
      one: '$count appareil déconnecté.',
    );
    return '$_temp0';
  }

  @override
  String get devicesLoadFailed =>
      'Impossible de charger vos appareils. Vérifiez votre connexion.';

  @override
  String get devicesAndroid => 'Téléphone Android';

  @override
  String get devicesIphone => 'iPhone';

  @override
  String get devicesBrowser => 'Navigateur web';

  @override
  String get devicesUnknown => 'Appareil inconnu';

  @override
  String get appLockTitle => 'TroSky est verrouillé';

  @override
  String get appLockSubline =>
      'Utilisez votre empreinte, votre visage ou le code PIN du téléphone pour ouvrir TroSky.';

  @override
  String get appLockUnlock => 'Déverrouiller';

  @override
  String get appLockSignOut => 'Se déconnecter';

  @override
  String get appLockSos => 'SOS : demander de l’aide immédiatement';

  @override
  String get appLockPromptUnlock => 'Déverrouiller TroSky';

  @override
  String get appLockPromptEnable =>
      'Confirmez que c’est bien vous pour activer le verrouillage';

  @override
  String get appLockPromptDisable =>
      'Confirmez que c’est bien vous pour désactiver le verrouillage';

  @override
  String get appLockSetting => 'Verrouillage de l’application';

  @override
  String get appLockDescription =>
      'Demander votre empreinte, votre visage ou le code PIN du téléphone à l’ouverture de TroSky';

  @override
  String get appLockUnsupported =>
      'Définissez d’abord un verrouillage d’écran sur votre téléphone';

  @override
  String get appLockTurnedOn => 'Le verrouillage est activé';

  @override
  String get appLockTurnedOff => 'Le verrouillage est désactivé';

  @override
  String get appLockUnavailable =>
      'Impossible de demander votre empreinte, votre visage ou votre code PIN. Réessayez.';

  @override
  String get driverProfileSignOutBody =>
      'Vous ne recevrez plus de demandes de réservation tant que vous ne serez pas reconnecté avec votre téléphone ou votre e-mail.';

  @override
  String get deleteAccountScopeBulletsDriver =>
      '• Votre profil, votre nom et vos coordonnées.\n• Votre profil de chauffeur : ce compte ne pourra plus prendre de trajets.\n• Les préférences et les données mises en cache sur ce téléphone.';

  @override
  String get deleteAccountDriverEarningsNote =>
      'Retirez vos gains, et attendez qu’ils soient versés, avant de supprimer votre compte.';

  @override
  String deleteAccountDriverBalanceNote(String amount) {
    return 'Il vous reste $amount de gains. Retirez-les, et attendez qu’ils soient versés, avant de supprimer votre compte.';
  }

  @override
  String deleteAccountDriverSmallBalanceNote(String amount, String minimum) {
    return 'Il vous reste $amount, moins que le retrait minimum de $minimum. Demandez à l’équipe TroSky de vous verser cette somme avant de supprimer votre compte.';
  }

  @override
  String get deleteAccountDriverPending =>
      'Votre retrait n’a pas encore été versé. Vous pourrez supprimer votre compte une fois que ce sera fait.';

  @override
  String deleteAccountDriverTripsNote(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Vous avez réservé des places sur $count trajets comme passager. Annulez-les d’abord si vous ne comptez pas les prendre.',
      one:
          'Vous avez réservé une place sur un trajet comme passager. Annulez-le d’abord si vous ne comptez pas le prendre.',
    );
    return '$_temp0';
  }

  @override
  String get notifPrefsBookingUpdatesDescDriver =>
      'Demandes de réservation et changements de trajet. Si vous désactivez ceci, vous ne serez plus prévenu des nouvelles demandes.';

  @override
  String get driverNavigate => 'Naviguer dans Google Maps';

  @override
  String get driverNavigateFailed =>
      'Impossible d’ouvrir Google Maps. Installez-le ou réessayez.';

  @override
  String get pushPrimerTitle => 'Sachez quand votre chauffeur répond';

  @override
  String get pushPrimerBody =>
      'Activez les notifications et nous vous dirons quand votre chauffeur accepte, et si votre trajet change.';

  @override
  String get pushPrimerAllow => 'Activer les notifications';

  @override
  String get pushPrimerLater => 'Pas maintenant';

  @override
  String searchPassengers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count passagers',
      one: '$count passager',
    );
    return '$_temp0';
  }

  @override
  String get searchTimePassed =>
      'Cette heure est passée. Choisissez une heure plus tardive.';

  @override
  String get passengersTitle => 'Combien de passagers ?';

  @override
  String passengersBody(int max) {
    return 'Les prix sont affichés pour votre groupe. Jusqu’à $max places par réservation.';
  }

  @override
  String get seatsUnanswered =>
      'Nous ne savons pas encore si vos places ont été réservées. Touchez à nouveau Réserver pour le savoir.';

  @override
  String seatsTooFew(int count, int group) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Seulement $count places libres',
      one: 'Seulement $count place libre',
    );
    return '$_temp0 pour votre groupe de $group.';
  }

  @override
  String get rateNotYet =>
      'Ce trajet n’est pas encore clôturé. Réessayez dans quelques minutes.';

  @override
  String seatsPickForMe(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Choisir $count places pour nous',
      one: 'Choisir une place pour moi',
    );
    return '$_temp0';
  }

  @override
  String get seatsZoneFront =>
      'C’est un trajet court : vos places sont à l’avant, près de la porte.';

  @override
  String get seatsZoneBack =>
      'C’est un long trajet : vos places sont à l’arrière. L’avant est pour ceux qui descendent plus tôt.';

  @override
  String get seatsOtherRides =>
      'Cette place est gardée pour une autre longueur de trajet. Choisissez une des places en couleur vive.';

  @override
  String seatLabelOtherRides(String number) {
    return 'Place $number, gardée pour d’autres trajets';
  }

  @override
  String seatsPlusFee(String fee) {
    return '+ $fee de frais de service';
  }

  @override
  String get seatsRiders => 'Passagers';

  @override
  String get seatsRidersLabel => 'Passagers : indiquez qui voyage';

  @override
  String get ridersTitle => 'Qui voyage ?';

  @override
  String get ridersBody =>
      'Le chauffeur voit ces noms. Laissez un nom vide pour garder celui affiché.';

  @override
  String ridersSeat(String number) {
    return 'PLACE $number';
  }

  @override
  String ridersNameLabel(String number) {
    return 'Nom, place $number';
  }

  @override
  String get ridersNameHint => 'Nom complet';

  @override
  String get ridersNameError => 'Saisissez un nom d’au moins 2 lettres.';

  @override
  String ridersPhoneLabel(String number) {
    return 'Téléphone, place $number, facultatif';
  }

  @override
  String get ridersPhoneHint => 'Numéro de téléphone (facultatif)';

  @override
  String get ridersSave => 'Enregistrer';

  @override
  String paymentFareChanged(String before, String after) {
    return 'Le prix est passé de $before à $after pendant votre réservation.';
  }

  @override
  String driverHeldTitle(String amount) {
    return '$amount en attente';
  }

  @override
  String driverHeldBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Les billets de $count passagers n’ont pas été scannés.',
      one: 'Le billet de 1 passager n’a pas été scanné.',
    );
    return '$_temp0 L’équipe TroSky vérifie le trajet avant de payer cette somme. Scannez chaque billet pour être payé tout de suite.';
  }

  @override
  String get driverHeldOtherCash =>
      'Un autre chauffeur a pris les espèces de certains passagers avant que vous ayez le trajet. L’équipe TroSky vérifie avant de payer cette somme.';

  @override
  String get payoutCodeTitle => 'Confirmez ce numéro';

  @override
  String payoutCodeBody(String number) {
    return 'Nous n’envoyons de l’argent qu’à un numéro que vous avez confirmé. Saisissez le code envoyé par SMS au $number.';
  }

  @override
  String payoutCodeSending(String number) {
    return 'Envoi d’un code au $number…';
  }

  @override
  String get payoutCodeConfirm => 'Confirmer et retirer';

  @override
  String get errorTooManyUnpaidBookings =>
      'Vous avez déjà des réservations en attente de paiement. Payez-en une ou annulez-la, puis réservez à nouveau.';

  @override
  String get trustedContactsLimit =>
      'Vous ne pouvez plus enregistrer de contact. Supprimez-en un d’abord.';

  @override
  String get deleteAccountOpenBookings =>
      'Vous avez un trajet qui n’est pas terminé, ou un remboursement en cours. Faites le trajet ou annulez-le, et attendez tout remboursement, avant de supprimer votre compte.';

  @override
  String deleteAccountWalletBalance(String amount) {
    return 'Il vous reste $amount dans votre portefeuille. Utilisez-les pour un trajet, ou demandez à l’équipe TroSky de vous les rendre, avant de supprimer votre compte.';
  }

  @override
  String get deleteAccountDriverHeld =>
      'L’équipe TroSky vérifie encore une partie de vos gains. Vous pourrez supprimer votre compte une fois que ce sera réglé.';

  @override
  String get driverNoShow => 'Absent';

  @override
  String driverNoShowNamed(String name) {
    return '$name est absent';
  }

  @override
  String driverNoShowTitle(String name) {
    return '$name n’est pas là ?';
  }

  @override
  String driverNoShowBody(String stop) {
    return 'Seulement si vous êtes venu à $stop et avez attendu. Leur place est libre dès maintenant. TroSky les met dans le prochain véhicule, sans remboursement. S’ils ont épuisé leurs changements, leur réservation prend fin et, s’ils ont payé dans l’application, vous en recevez une petite partie.';
  }

  @override
  String get driverNoShowDone => 'Noté absent. La place est libre.';

  @override
  String get driverNoShowBeforeTime =>
      'Le passager a encore jusqu’à l’heure de départ pour être là.';

  @override
  String get driverNoShowTooEarly =>
      'Vous n’avez pas encore atteint leur arrêt.';

  @override
  String get driverNoShowBoarded => 'Ce passager est déjà à bord.';

  @override
  String get driverRatePassenger => 'Noter';

  @override
  String driverRatePassengerNamed(String name) {
    return 'Noter $name';
  }

  @override
  String get driverRatePassengerBody =>
      'Les autres chauffeurs voient la moyenne sur les demandes. Le passager n’est pas informé.';

  @override
  String get driverRatePassengerHint =>
      'Quelque chose à ajouter ? (facultatif)';

  @override
  String get driverRatePassengerSend => 'Envoyer la note';

  @override
  String get driverRatePassengerNotYet =>
      'Vous pourrez les noter une fois le trajet terminé.';

  @override
  String get driverRatePassengerDone => 'Merci, votre note est enregistrée.';

  @override
  String driverRequestRating(String score, int count) {
    return '★ $score ($count)';
  }

  @override
  String driverRequestRatingLabel(String score, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count chauffeurs',
      one: '1 chauffeur',
    );
    return 'Noté $score sur 5 par $_temp0';
  }

  @override
  String get driverPerformanceTitle => '30 derniers jours';

  @override
  String get driverPerformanceNone =>
      'Vos taux d’acceptation et d’annulation s’affichent ici dès que vous répondez à des demandes.';

  @override
  String driverPerformancePercent(int percent) {
    return '$percent %';
  }

  @override
  String get driverPerformanceAccepted => 'Demandes acceptées';

  @override
  String driverPerformanceAcceptedOf(int accepted, int total) {
    return '$accepted sur $total';
  }

  @override
  String get driverPerformanceCancelled => 'Trajets rendus';

  @override
  String driverPerformanceCancelledOf(int cancelled, int total) {
    return '$cancelled sur $total';
  }

  @override
  String get driverHistoryAll => 'Tous';

  @override
  String get driverHistoryAnyDate => 'Toutes les dates';

  @override
  String driverHistoryDates(String from, String to) {
    return '$from – $to';
  }

  @override
  String get driverHistoryClearDates => 'Afficher toutes les dates';

  @override
  String get driverHistoryNoMatch =>
      'Aucun trajet ne correspond à ces filtres.';

  @override
  String get bookingStatusNextVehicle => 'Prochain véhicule bientôt';

  @override
  String get bookingMissedWaiting =>
      'Vous n’étiez pas là quand votre véhicule est passé. Nous vous mettrons dans le prochain qui a une place et vous dirons lequel. Rien de plus à payer.';

  @override
  String get bookingMissedWaitingCash =>
      'Vous n’étiez pas là quand votre véhicule est passé. Nous vous mettrons dans le prochain qui a une place et vous dirons lequel. Vous paierez son chauffeur.';

  @override
  String bookingMissedLast(String time, String refund, String paid) {
    return 'Vous avez manqué le dernier véhicule possible. Annulez avant $time, sinon nous annulerons la réservation. Dans les deux cas, $refund sur les $paid payés vous sont remboursés.';
  }

  @override
  String bookingMissedLastCash(String time) {
    return 'Vous avez manqué le dernier véhicule possible. Annulez avant $time, sinon nous annulerons la réservation. Vous n’avez rien à payer.';
  }

  @override
  String get bookingStatusMissed => 'Manqué';

  @override
  String bookingMissedMovedTo(String plate) {
    return 'Vous n’étiez pas là quand votre véhicule est passé : vous êtes maintenant dans $plate. Votre ticket est valable pour celui-ci.';
  }

  @override
  String get bookingMissedMoved =>
      'Vous n’étiez pas là quand votre véhicule est passé : vous êtes maintenant dans celui-ci. Votre ticket y est valable.';

  @override
  String get bookingMissedEnded =>
      'Vous n’étiez pas là quand votre véhicule est passé : il n’y a pas de remboursement.';

  @override
  String bookingMissedDeciding(String refund, String paid) {
    return 'Vous avez manqué le dernier véhicule possible. Notre équipe étudie votre demande d’annulation, et $refund sur les $paid payés vous sont remboursés.';
  }

  @override
  String get bookingMissedPartBack =>
      'Vous avez manqué le dernier véhicule possible : la réservation a pris fin et une partie de ce que vous avez payé vous est remboursée.';

  @override
  String get bookingMissedEndedCash =>
      'Vous n’étiez pas là quand votre véhicule est passé. Vous n’avez rien à payer.';

  @override
  String get cancelNoRefundTitle => 'Pas de remboursement';

  @override
  String get cancelNoRefundBody =>
      'Vous avez déjà manqué un véhicule avec ce ticket. Si vous annulez, il prend fin sans remboursement.';

  @override
  String get waitingOfferTitle => 'Pas de place ? Rejoignez la liste d’attente';

  @override
  String waitingOfferBody(int seats) {
    String _temp0 = intl.Intl.pluralLogic(
      seats,
      locale: localeName,
      other:
          'Si $seats places se libèrent ce jour-là, nous vous préviendrons à votre tour. Nous ne pouvons pas les garder : réservez vite.',
      one:
          'Si une place se libère ce jour-là, nous vous préviendrons à votre tour. Nous ne pouvons pas la garder : réservez vite.',
    );
    return '$_temp0';
  }

  @override
  String get waitingNeedsPickup =>
      'Choisissez votre arrêt de départ pour rejoindre la liste d’attente.';

  @override
  String get waitingJoin => 'Rejoindre la liste d’attente';

  @override
  String get waitingSeatsFree =>
      'Un véhicule a des places libres. Relancez la recherche pour le voir.';

  @override
  String get waitingLimit =>
      'Vous êtes déjà sur le nombre maximal de listes d’attente. Quittez-en une dans Trajets.';

  @override
  String get waitingNoRouteTitle => 'TroSky ne propose pas encore ce trajet';

  @override
  String get waitingNoRouteBody =>
      'Dites-nous que vous le voulez. Nous ajoutons des lignes là où on nous les demande.';

  @override
  String get waitingChip => 'En attente';

  @override
  String get waitingChipOffered => 'Place libre';

  @override
  String waitingWhen(String day, int seats) {
    String _temp0 = intl.Intl.pluralLogic(
      seats,
      locale: localeName,
      other: '$day · $seats places',
      one: '$day · 1 place',
    );
    return '$_temp0';
  }

  @override
  String waitingAhead(int people) {
    String _temp0 = intl.Intl.pluralLogic(
      people,
      locale: localeName,
      other: '$people personnes sont avant vous.',
      one: '1 personne est avant vous.',
      zero:
          'Vous êtes le prochain. Nous vous préviendrons dès qu’une place se libère.',
    );
    return '$_temp0';
  }

  @override
  String waitingOffered(int seats, String time) {
    String _temp0 = intl.Intl.pluralLogic(
      seats,
      locale: localeName,
      other:
          '$seats places sont libres. C’est votre tour jusqu’à $time, mais nous ne pouvons pas les garder.',
      one:
          'Une place est libre. C’est votre tour jusqu’à $time, mais nous ne pouvons pas la garder.',
    );
    return '$_temp0';
  }

  @override
  String get waitingBook => 'Réserver';

  @override
  String get waitingLeave => 'Quitter la liste';

  @override
  String get waitingStay => 'Garder ma place';

  @override
  String get waitingLeaveTitle => 'Quitter la liste d’attente ?';

  @override
  String get waitingLeaveBody =>
      'Vous perdrez votre place. Si vous revenez, vous repartirez de la fin.';

  @override
  String get routeRequestAsk => 'Demander ce trajet';

  @override
  String get routeRequestTitle => 'Demander un trajet';

  @override
  String get routeRequestIntro =>
      'Où iriez-vous si TroSky y allait ? Nous vous préviendrons quand ce sera le cas.';

  @override
  String get routeRequestNoteLabel => 'Quand, ou autre chose (facultatif)';

  @override
  String get routeRequestNameNeeded => 'Saisissez le nom du lieu.';

  @override
  String get routeRequestSamePlace => 'Choisissez deux lieux différents.';

  @override
  String get routeRequestSend => 'Envoyer la demande';

  @override
  String get routeRequestSent => 'Merci. Nous avons reçu votre demande.';

  @override
  String get routeRequestMine => 'VOS DEMANDES';

  @override
  String get routeRequestLoadFailed =>
      'Nous n’avons pas pu charger vos demandes.';

  @override
  String get routeRequestOpen => 'Demandé';

  @override
  String get routeRequestPlanned => 'Prévu';

  @override
  String get routeRequestAdded => 'En service';

  @override
  String get routeRequestDeclined => 'Pas pour l’instant';

  @override
  String get changePhoneTitle => 'Changer de numéro';

  @override
  String get changePhoneIntro =>
      'Vous vous connectez avec ce numéro. Nous enverrons un code à 6 chiffres pour confirmer le nouveau.';

  @override
  String get changePhoneCurrentLabel => 'Numéro actuel';

  @override
  String get changePhoneNewLabel => 'Nouveau numéro';

  @override
  String get changePhoneSame => 'C’est déjà votre numéro.';

  @override
  String get changePhoneTaken =>
      'Ce numéro est déjà lié à un autre compte TroSky.';

  @override
  String get changePhoneEmailNeeded =>
      'Ajoutez d’abord une adresse e-mail à votre compte. Le code y est envoyé.';

  @override
  String get changePhoneVerifyTitle => 'Confirmez votre nouveau numéro';

  @override
  String get changePhoneConfirm => 'Confirmer le nouveau numéro';

  @override
  String get changePhoneDone =>
      'Numéro modifié. Connectez-vous avec celui-ci désormais.';

  @override
  String get piiPhoneNote => 'Vous vous connectez avec ce numéro.';

  @override
  String get piiPhoneChange => 'Modifier';

  @override
  String get payCash => 'Espèces';

  @override
  String payCashDetail(String amount) {
    return '$amount au chauffeur pendant le trajet';
  }

  @override
  String payOptionSaving(String amount, String saving) {
    return '$amount, vous économisez $saving';
  }

  @override
  String payYouSave(String saving) {
    return 'Vous économisez $saving';
  }

  @override
  String payCashSaveHint(String saving) {
    return 'Payez dans l’appli et économisez $saving';
  }

  @override
  String payMethodSheetSaving(String saving) {
    return 'Payez par MoMo ou avec votre portefeuille et économisez $saving sur le prix en espèces.';
  }

  @override
  String payCashButton(String amount) {
    return 'Réserver, payer $amount en espèces';
  }

  @override
  String get payCashBookedTitle => 'Vos places sont réservées';

  @override
  String payCashBookedBody(String amount) {
    return 'Payez $amount en espèces au chauffeur pendant le trajet. Préparez l’appoint si possible.';
  }

  @override
  String get payCashRefused =>
      'Le paiement en espèces n’est pas possible pour cette réservation.';

  @override
  String get payCashOff =>
      'Le paiement en espèces n’est pas disponible pour le moment.';

  @override
  String get payCashTooManySeats => 'Trop de places pour payer en espèces.';

  @override
  String get payCashAlreadyOpen =>
      'Votre autre trajet en espèces n’est pas encore terminé.';

  @override
  String get payCashUnpaidBefore =>
      'Les espèces sont désactivées pour vous pour le moment : des chauffeurs ont signalé des trajets manqués ou non payés.';

  @override
  String get payCashNotTaken => 'Ce trajet n’accepte pas les espèces.';

  @override
  String get payCashTripOver => 'Ce trajet est terminé.';

  @override
  String get bookingStatusCashUpcoming => 'Espèces · À venir';

  @override
  String get bookingStatusCashUnderWay => 'Espèces · En route';

  @override
  String get bookingAppDiscount => 'Remise pour paiement dans l’appli';

  @override
  String bookingAmountOff(String amount) {
    return '-$amount';
  }

  @override
  String get bookingPaidWith => 'Payé avec';

  @override
  String bookingCashDue(String amount) {
    return 'Payez $amount en espèces au chauffeur pendant le trajet.';
  }

  @override
  String get bookingCashNotPaid =>
      'Le chauffeur a indiqué que les espèces n’ont pas été payées. Si vous avez payé, contactez l’assistance.';

  @override
  String get cancelCashTitle => 'Rien à rembourser';

  @override
  String get cancelCashBody =>
      'Vous deviez payer le chauffeur en espèces : rien ne vous a été débité.';

  @override
  String receiptDiscount(String amount) {
    return 'Remise pour paiement dans l’appli : -$amount';
  }

  @override
  String get walletKindCashCollected => 'Espèces encaissées';

  @override
  String driverCashCollect(String amount, int seats) {
    String _temp0 = intl.Intl.pluralLogic(
      seats,
      locale: localeName,
      other: 'Encaissez $amount en espèces pour $seats places',
      one: 'Encaissez $amount en espèces',
    );
    return '$_temp0';
  }

  @override
  String get driverCashReceived => 'Reçu';

  @override
  String get driverCashNotPaid => 'Non payé';

  @override
  String driverCashReceivedAmount(String amount) {
    return 'Espèces reçues : $amount';
  }

  @override
  String driverCashNotPaidAmount(String amount) {
    return 'Espèces non payées : $amount';
  }

  @override
  String driverCashAnswerNamed(String answer, String amount, String name) {
    return '$answer : $amount de $name';
  }

  @override
  String driverCashNotPaidTitle(String amount) {
    return '$amount non payés ?';
  }

  @override
  String get driverCashNotPaidBody =>
      'Vous ne gagnez rien pour cette réservation et nous prévenons le passager. Vous pouvez changer jusqu’à la fin du trajet.';

  @override
  String driverCompleteTripCash(String amount) {
    return '$amount en espèces sont sans réponse et compteront comme reçus. Si quelqu’un n’a pas payé, revenez et touchez d’abord Non payé.';
  }

  @override
  String get bookingNotThere => 'Passagers absents';

  @override
  String receiptNotThere(String amount) {
    return 'Passagers absents : -$amount';
  }

  @override
  String get driverCashAlreadyReceived =>
      'Vous avez indiqué avoir reçu les espèces de cette réservation, donc quelqu’un était là. Si personne ne vous a payé, choisissez d’abord Non payé.';

  @override
  String get driverCashNextDriver =>
      'Ces passagers ont manqué votre véhicule : le chauffeur du suivant encaissera ces espèces.';

  @override
  String get driverCashSettled =>
      'Ce trajet est terminé : ses espèces ne peuvent plus être modifiées ici. Contactez l’équipe TroSky.';

  @override
  String get driverCashNotYet =>
      'Vous pourrez confirmer les espèces une fois l’embarquement commencé.';

  @override
  String get driverCashNotCash =>
      'Cette réservation n’est pas payée en espèces.';

  @override
  String get driverCashNotAnswered =>
      'Indiquez d’abord si vous avez reçu les espèces des passagers à bord.';

  @override
  String get driverCashOtherDriver =>
      'Un autre chauffeur a encaissé ces espèces avant que ce trajet ne vous soit confié.';

  @override
  String get driverOwedLabel => 'Vous devez à TroSky';

  @override
  String driverOwedBody(String amount) {
    return 'Vous avez gardé des trajets payés en espèces : la part de TroSky est retirée de votre solde. Les $amount seront pris sur vos prochains trajets payés par MoMo ou portefeuille, ou vous pouvez les payer maintenant.';
  }

  @override
  String get driverOwedTopUp => 'Payer avec MTN MoMo';

  @override
  String deleteAccountOwes(String amount) {
    return 'Vous devez $amount à TroSky pour des trajets en espèces. Payez-les avant de supprimer votre compte.';
  }

  @override
  String get callIncoming => 'Appel entrant';

  @override
  String get callCalling => 'Appel en cours…';

  @override
  String get callRinging => 'Ça sonne…';

  @override
  String get callConnecting => 'Connexion…';

  @override
  String get callReconnecting => 'Connexion perdue. Reconnexion…';

  @override
  String get callYourDriver => 'Votre chauffeur';

  @override
  String get callYourPassenger => 'Votre passager';

  @override
  String get callNumbersHidden => 'Vos numéros de téléphone restent privés.';

  @override
  String get callAnswer => 'Répondre';

  @override
  String get callDecline => 'Refuser';

  @override
  String get callHangUp => 'Raccrocher';

  @override
  String get callMute => 'Muet';

  @override
  String get callSpeaker => 'Haut-parleur';

  @override
  String get callMinimise => 'Utiliser l’appli';

  @override
  String get callAgain => 'Rappeler';

  @override
  String get callClose => 'Fermer';

  @override
  String get callOpenSettings => 'Ouvrir les réglages';

  @override
  String get callEnded => 'Appel terminé';

  @override
  String get callDeclined => 'Cette personne ne peut pas parler maintenant.';

  @override
  String get callNoAnswer => 'Pas de réponse.';

  @override
  String get callGaveUp => 'Cette personne a raccroché.';

  @override
  String get callElsewhere => 'Appel pris sur votre autre téléphone.';

  @override
  String get callBusy =>
      'Cette personne est déjà en ligne. Réessayez dans un instant.';

  @override
  String get callClosed =>
      'Vous pouvez vous appeler peu avant le départ et jusqu’à la fin du trajet.';

  @override
  String get callUnavailable => 'Les appels ne sont pas encore disponibles.';

  @override
  String get callNoMicrophone =>
      'TroSky a besoin du micro pour les appels. Autorisez-le dans les réglages du téléphone, puis réessayez.';

  @override
  String get callOffline =>
      'Pas de connexion. Vérifiez votre connexion internet et réessayez.';

  @override
  String get callTooMany =>
      'Trop d’appels en peu de temps. Réessayez dans quelques minutes.';

  @override
  String get callLost => 'L’appel a été coupé.';

  @override
  String get callFailed => 'L’appel n’a pas abouti. Réessayez.';

  @override
  String get callNotifyDriver => 'Votre chauffeur vous appelle';

  @override
  String get callNotifyPassenger => 'Votre passager vous appelle';

  @override
  String get callNotifyBody => 'Touchez pour répondre dans TroSky.';

  @override
  String get callNotifyOngoing => 'Appel en cours';

  @override
  String get callNotifyReturn => 'Touchez pour y revenir.';

  @override
  String callReturn(String name) {
    return 'En appel avec $name. Touchez pour revenir.';
  }

  @override
  String callReturnIncoming(String name) {
    return '$name vous appelle. Touchez pour répondre.';
  }

  @override
  String driverCallNamed(String name) {
    return 'Appeler $name';
  }
}
