// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for German (`de`).
class AppLocalizationsDe extends AppLocalizations {
  AppLocalizationsDe([String locale = 'de']) : super(locale);

  @override
  String get appTitle => 'Wishlo';

  @override
  String get navFeed => 'Entdecken';

  @override
  String get navProfile => 'Profil';

  @override
  String get navSettings => 'Einstellungen';

  @override
  String get feedTabForYou => 'Für dich';

  @override
  String get feedTabFriends => 'Freunde';

  @override
  String get feedEmpty => 'Hier erscheinen bald Geschenkideen.';

  @override
  String get settingsEmpty => 'Weitere Einstellungen folgen.';

  @override
  String get settingsSignOut => 'Abmelden';

  @override
  String get actionContinue => 'Weiter';

  @override
  String get actionBack => 'Zurück';

  @override
  String get actionSave => 'Speichern';

  @override
  String get actionCancel => 'Abbrechen';

  @override
  String get actionRetry => 'Nochmal versuchen';

  @override
  String get saved => 'Gespeichert.';

  @override
  String get loginTitle => 'Willkommen bei Wishlo';

  @override
  String get loginSubtitle => 'Nie wieder raten, was jemand will.';

  @override
  String get loginEmailLabel => 'E-Mail-Adresse';

  @override
  String get loginEmailInvalid => 'Bitte gib eine gültige E-Mail-Adresse ein.';

  @override
  String get loginSendCode => 'Code per E-Mail senden';

  @override
  String get loginOr => 'oder';

  @override
  String get loginWithApple => 'Mit Apple anmelden';

  @override
  String get loginWithGoogle => 'Mit Google anmelden';

  @override
  String get loginProviderUnavailable => 'Noch nicht verfügbar';

  @override
  String get verifyTitle => 'Code eingeben';

  @override
  String verifySubtitle(String email) {
    return 'Wir haben dir einen 6-stelligen Code an $email geschickt.';
  }

  @override
  String get verifyCodeLabel => 'Code';

  @override
  String get verifyResend => 'Code erneut senden';

  @override
  String get verifyResent => 'Ein neuer Code ist unterwegs.';

  @override
  String get verifyChangeEmail => 'Andere E-Mail-Adresse';

  @override
  String onboardingStep(int current, int total) {
    return 'Schritt $current von $total';
  }

  @override
  String get onboardingNameTitle => 'Wie heißt du?';

  @override
  String get onboardingNameLabel => 'Vorname oder Spitzname';

  @override
  String get onboardingBirthdayTitle => 'Wann hast du Geburtstag?';

  @override
  String get onboardingBirthdayHint =>
      'Damit deine Freunde rechtzeitig an dich denken. Das Jahr ist optional.';

  @override
  String get onboardingInterestsTitle => 'Was magst du?';

  @override
  String get onboardingInterestsHint =>
      'Wähle 3 bis 5 Interessen für deinen Feed.';

  @override
  String onboardingInterestsCount(int count) {
    return '$count von 5 gewählt';
  }

  @override
  String get onboardingFinish => 'Los geht\'s';

  @override
  String get birthdayDay => 'Tag';

  @override
  String get birthdayMonth => 'Monat';

  @override
  String get birthdayYear => 'Jahr';

  @override
  String get birthdayYearOptional => 'Jahr (optional)';

  @override
  String get birthdayInvalid => 'Dieses Datum gibt es nicht.';

  @override
  String get birthdayToday => 'Hat heute Geburtstag!';

  @override
  String birthdayIn(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Geburtstag in $days Tagen',
      one: 'Geburtstag morgen',
    );
    return '$_temp0';
  }

  @override
  String get categoryTech => 'Technik';

  @override
  String get categoryHome => 'Wohnen';

  @override
  String get categoryKitchen => 'Küche';

  @override
  String get categoryFashion => 'Mode';

  @override
  String get categoryBeauty => 'Beauty';

  @override
  String get categorySports => 'Sport';

  @override
  String get categoryOutdoor => 'Draußen';

  @override
  String get categoryBooks => 'Bücher';

  @override
  String get categoryGames => 'Spiele';

  @override
  String get categoryToys => 'Spielzeug';

  @override
  String get categoryMusic => 'Musik';

  @override
  String get categoryTravel => 'Reisen';

  @override
  String get categoryFoodDrink => 'Essen & Trinken';

  @override
  String get categoryDiy => 'Selbermachen';

  @override
  String get categoryPets => 'Haustiere';

  @override
  String get categoryExperiences => 'Erlebnisse';

  @override
  String get ageGroup0to2 => '0–2 Jahre';

  @override
  String get ageGroup3to5 => '3–5 Jahre';

  @override
  String get ageGroup6to9 => '6–9 Jahre';

  @override
  String get ageGroup10to13 => '10–13 Jahre';

  @override
  String get ageGroup14to17 => '14–17 Jahre';

  @override
  String get profileEdit => 'Profil bearbeiten';

  @override
  String get profileFriends => 'Freunde';

  @override
  String get profileChildren => 'Kinder';

  @override
  String get profileAddChild => 'Kind hinzufügen';

  @override
  String get profileNoChildren =>
      'Lege ein Profil für dein Kind an und like Geschenkideen stellvertretend.';

  @override
  String get profileWishesComing =>
      'Dein Wunschprofil entsteht aus deinen Likes.';

  @override
  String get editName => 'Name';

  @override
  String get editHandle => 'Benutzername';

  @override
  String get editHandleHelp => '3–30 Zeichen: a–z, 0–9, Punkt, Unterstrich';

  @override
  String get editHandleTaken =>
      'Dieser Benutzername ist vergeben oder ungültig.';

  @override
  String get editBio => 'Über mich';

  @override
  String get editBirthday => 'Geburtstag';

  @override
  String get editVisibility => 'Wer sieht dein Profil?';

  @override
  String get visibilityPublic => 'Alle';

  @override
  String get visibilityFriends => 'Freunde';

  @override
  String get visibilityLink => 'Nur per Link';

  @override
  String get editPhoto => 'Foto ändern';

  @override
  String get editInterests => 'Interessen';

  @override
  String get editSizes => 'Größen und Vorlieben';

  @override
  String get sizeClothing => 'Kleidergröße';

  @override
  String get sizeShoe => 'Schuhgröße';

  @override
  String get sizeRing => 'Ringgröße';

  @override
  String get favoriteColors => 'Lieblingsfarben';

  @override
  String get dislikes => 'Mag ich nicht';

  @override
  String get commaSeparatedHint => 'Mehrere mit Komma trennen';

  @override
  String get editAddress => 'Lieferadresse';

  @override
  String get addressHint => 'Nur sichtbar für Gruppen, die für dich sammeln.';

  @override
  String get addressRecipient => 'Name';

  @override
  String get addressStreet => 'Straße und Hausnummer';

  @override
  String get addressPostalCode => 'PLZ';

  @override
  String get addressCity => 'Ort';

  @override
  String get fieldRequired => 'Pflichtfeld';

  @override
  String get childCreateTitle => 'Kind hinzufügen';

  @override
  String get childNameLabel => 'Name des Kindes';

  @override
  String get childAvatar => 'Avatar';

  @override
  String get childAvatarHint => 'Für Kinder gibt es Avatare statt Fotos.';

  @override
  String get childInterests => 'Interessen (optional)';

  @override
  String childAgeGroupPreview(String group) {
    return 'Der Feed zeigt Ideen für $group.';
  }

  @override
  String get childTooOld => 'Kinderprofile gibt es für 0 bis 17 Jahre.';

  @override
  String get childCreate => 'Profil anlegen';

  @override
  String get switcherTitle => 'Für wen likst du?';

  @override
  String get switcherMe => 'Ich';

  @override
  String get switcherOpen => 'Profil wechseln';

  @override
  String kidModeLabel(String name) {
    return 'Du likst gerade für $name';
  }

  @override
  String get friendsTitle => 'Freunde';

  @override
  String get friendsTabFriends => 'Freunde';

  @override
  String get friendsTabRequests => 'Anfragen';

  @override
  String get friendsTabSearch => 'Suchen';

  @override
  String get friendsEmpty =>
      'Noch keine Freunde. Such nach Name oder @Benutzername.';

  @override
  String get requestsEmpty => 'Keine offenen Anfragen.';

  @override
  String get requestsIncoming => 'Erhalten';

  @override
  String get requestsOutgoing => 'Gesendet';

  @override
  String get friendAccept => 'Annehmen';

  @override
  String get friendDecline => 'Ablehnen';

  @override
  String get friendAdd => 'Hinzufügen';

  @override
  String get friendPending => 'Angefragt';

  @override
  String get friendRemove => 'Entfernen';

  @override
  String get friendWithdraw => 'Zurückziehen';

  @override
  String get friendIsFriend => 'Befreundet';

  @override
  String friendRemoveConfirm(String name) {
    return '$name als Freund entfernen?';
  }

  @override
  String get searchHint => 'Name oder @Benutzername';

  @override
  String get searchNoResults => 'Niemand gefunden.';

  @override
  String get errorGeneric =>
      'Da ist etwas schiefgelaufen. Bitte versuch es noch einmal.';

  @override
  String get errorNetwork => 'Keine Verbindung. Prüf dein Internet.';

  @override
  String get errorNotAllowed => 'Dafür fehlt dir die Berechtigung.';

  @override
  String get errorNotSignedIn => 'Bitte melde dich an.';

  @override
  String get errorInvalidCode => 'Der Code stimmt nicht oder ist abgelaufen.';

  @override
  String get errorRateLimited => 'Zu viele Versuche. Bitte warte kurz.';

  @override
  String get errorNotFound => 'Nicht gefunden.';

  @override
  String get errorInvalidInput => 'Bitte prüf deine Eingaben.';

  @override
  String get errorConflict => 'Das gibt es schon.';
}
