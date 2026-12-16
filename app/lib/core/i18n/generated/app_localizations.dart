import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'app_localizations_de.dart';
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
    Locale('de'),
    Locale('en'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In de, this message translates to:
  /// **'Wishlo'**
  String get appTitle;

  /// No description provided for @navFeed.
  ///
  /// In de, this message translates to:
  /// **'Entdecken'**
  String get navFeed;

  /// No description provided for @navProfile.
  ///
  /// In de, this message translates to:
  /// **'Profil'**
  String get navProfile;

  /// No description provided for @navSettings.
  ///
  /// In de, this message translates to:
  /// **'Einstellungen'**
  String get navSettings;

  /// No description provided for @feedTabForYou.
  ///
  /// In de, this message translates to:
  /// **'Für dich'**
  String get feedTabForYou;

  /// No description provided for @feedTabFriends.
  ///
  /// In de, this message translates to:
  /// **'Freunde'**
  String get feedTabFriends;

  /// No description provided for @feedEmpty.
  ///
  /// In de, this message translates to:
  /// **'Hier erscheinen bald Geschenkideen.'**
  String get feedEmpty;

  /// No description provided for @settingsSignOut.
  ///
  /// In de, this message translates to:
  /// **'Abmelden'**
  String get settingsSignOut;

  /// No description provided for @actionContinue.
  ///
  /// In de, this message translates to:
  /// **'Weiter'**
  String get actionContinue;

  /// No description provided for @actionBack.
  ///
  /// In de, this message translates to:
  /// **'Zurück'**
  String get actionBack;

  /// No description provided for @actionSave.
  ///
  /// In de, this message translates to:
  /// **'Speichern'**
  String get actionSave;

  /// No description provided for @actionCancel.
  ///
  /// In de, this message translates to:
  /// **'Abbrechen'**
  String get actionCancel;

  /// No description provided for @actionRetry.
  ///
  /// In de, this message translates to:
  /// **'Nochmal versuchen'**
  String get actionRetry;

  /// No description provided for @saved.
  ///
  /// In de, this message translates to:
  /// **'Gespeichert.'**
  String get saved;

  /// No description provided for @loginTitle.
  ///
  /// In de, this message translates to:
  /// **'Willkommen bei Wishlo'**
  String get loginTitle;

  /// No description provided for @loginSubtitle.
  ///
  /// In de, this message translates to:
  /// **'Nie wieder raten, was jemand will.'**
  String get loginSubtitle;

  /// No description provided for @loginEmailLabel.
  ///
  /// In de, this message translates to:
  /// **'E-Mail-Adresse'**
  String get loginEmailLabel;

  /// No description provided for @loginEmailInvalid.
  ///
  /// In de, this message translates to:
  /// **'Bitte gib eine gültige E-Mail-Adresse ein.'**
  String get loginEmailInvalid;

  /// No description provided for @loginSendCode.
  ///
  /// In de, this message translates to:
  /// **'Code per E-Mail senden'**
  String get loginSendCode;

  /// No description provided for @loginOr.
  ///
  /// In de, this message translates to:
  /// **'oder'**
  String get loginOr;

  /// No description provided for @loginWithApple.
  ///
  /// In de, this message translates to:
  /// **'Mit Apple anmelden'**
  String get loginWithApple;

  /// No description provided for @loginWithGoogle.
  ///
  /// In de, this message translates to:
  /// **'Mit Google anmelden'**
  String get loginWithGoogle;

  /// No description provided for @loginProviderUnavailable.
  ///
  /// In de, this message translates to:
  /// **'Noch nicht verfügbar'**
  String get loginProviderUnavailable;

  /// No description provided for @verifyTitle.
  ///
  /// In de, this message translates to:
  /// **'Code eingeben'**
  String get verifyTitle;

  /// No description provided for @verifySubtitle.
  ///
  /// In de, this message translates to:
  /// **'Wir haben dir einen 6-stelligen Code an {email} geschickt.'**
  String verifySubtitle(String email);

  /// No description provided for @verifyCodeLabel.
  ///
  /// In de, this message translates to:
  /// **'Code'**
  String get verifyCodeLabel;

  /// No description provided for @verifyResend.
  ///
  /// In de, this message translates to:
  /// **'Code erneut senden'**
  String get verifyResend;

  /// No description provided for @verifyResent.
  ///
  /// In de, this message translates to:
  /// **'Ein neuer Code ist unterwegs.'**
  String get verifyResent;

  /// No description provided for @verifyChangeEmail.
  ///
  /// In de, this message translates to:
  /// **'Andere E-Mail-Adresse'**
  String get verifyChangeEmail;

  /// No description provided for @onboardingStep.
  ///
  /// In de, this message translates to:
  /// **'Schritt {current} von {total}'**
  String onboardingStep(int current, int total);

  /// No description provided for @onboardingNameTitle.
  ///
  /// In de, this message translates to:
  /// **'Wie heißt du?'**
  String get onboardingNameTitle;

  /// No description provided for @onboardingNameLabel.
  ///
  /// In de, this message translates to:
  /// **'Vorname oder Spitzname'**
  String get onboardingNameLabel;

  /// No description provided for @onboardingBirthdayTitle.
  ///
  /// In de, this message translates to:
  /// **'Wann hast du Geburtstag?'**
  String get onboardingBirthdayTitle;

  /// No description provided for @onboardingBirthdayHint.
  ///
  /// In de, this message translates to:
  /// **'Damit deine Freunde rechtzeitig an dich denken. Das Jahr ist optional.'**
  String get onboardingBirthdayHint;

  /// No description provided for @onboardingInterestsTitle.
  ///
  /// In de, this message translates to:
  /// **'Was magst du?'**
  String get onboardingInterestsTitle;

  /// No description provided for @onboardingInterestsHint.
  ///
  /// In de, this message translates to:
  /// **'Wähle 3 bis 5 Interessen für deinen Feed.'**
  String get onboardingInterestsHint;

  /// No description provided for @onboardingInterestsCount.
  ///
  /// In de, this message translates to:
  /// **'{count} von 5 gewählt'**
  String onboardingInterestsCount(int count);

  /// No description provided for @onboardingFinish.
  ///
  /// In de, this message translates to:
  /// **'Los geht\'s'**
  String get onboardingFinish;

  /// No description provided for @birthdayDay.
  ///
  /// In de, this message translates to:
  /// **'Tag'**
  String get birthdayDay;

  /// No description provided for @birthdayMonth.
  ///
  /// In de, this message translates to:
  /// **'Monat'**
  String get birthdayMonth;

  /// No description provided for @birthdayYear.
  ///
  /// In de, this message translates to:
  /// **'Jahr'**
  String get birthdayYear;

  /// No description provided for @birthdayYearOptional.
  ///
  /// In de, this message translates to:
  /// **'Jahr (optional)'**
  String get birthdayYearOptional;

  /// No description provided for @birthdayInvalid.
  ///
  /// In de, this message translates to:
  /// **'Dieses Datum gibt es nicht.'**
  String get birthdayInvalid;

  /// No description provided for @birthdayToday.
  ///
  /// In de, this message translates to:
  /// **'Hat heute Geburtstag!'**
  String get birthdayToday;

  /// No description provided for @birthdayIn.
  ///
  /// In de, this message translates to:
  /// **'{days, plural, =1{Geburtstag morgen} other{Geburtstag in {days} Tagen}}'**
  String birthdayIn(int days);

  /// No description provided for @categoryTech.
  ///
  /// In de, this message translates to:
  /// **'Technik'**
  String get categoryTech;

  /// No description provided for @categoryHome.
  ///
  /// In de, this message translates to:
  /// **'Wohnen'**
  String get categoryHome;

  /// No description provided for @categoryKitchen.
  ///
  /// In de, this message translates to:
  /// **'Küche'**
  String get categoryKitchen;

  /// No description provided for @categoryFashion.
  ///
  /// In de, this message translates to:
  /// **'Mode'**
  String get categoryFashion;

  /// No description provided for @categoryBeauty.
  ///
  /// In de, this message translates to:
  /// **'Beauty'**
  String get categoryBeauty;

  /// No description provided for @categorySports.
  ///
  /// In de, this message translates to:
  /// **'Sport'**
  String get categorySports;

  /// No description provided for @categoryOutdoor.
  ///
  /// In de, this message translates to:
  /// **'Draußen'**
  String get categoryOutdoor;

  /// No description provided for @categoryBooks.
  ///
  /// In de, this message translates to:
  /// **'Bücher'**
  String get categoryBooks;

  /// No description provided for @categoryGames.
  ///
  /// In de, this message translates to:
  /// **'Spiele'**
  String get categoryGames;

  /// No description provided for @categoryToys.
  ///
  /// In de, this message translates to:
  /// **'Spielzeug'**
  String get categoryToys;

  /// No description provided for @categoryMusic.
  ///
  /// In de, this message translates to:
  /// **'Musik'**
  String get categoryMusic;

  /// No description provided for @categoryTravel.
  ///
  /// In de, this message translates to:
  /// **'Reisen'**
  String get categoryTravel;

  /// No description provided for @categoryFoodDrink.
  ///
  /// In de, this message translates to:
  /// **'Essen & Trinken'**
  String get categoryFoodDrink;

  /// No description provided for @categoryDiy.
  ///
  /// In de, this message translates to:
  /// **'Selbermachen'**
  String get categoryDiy;

  /// No description provided for @categoryPets.
  ///
  /// In de, this message translates to:
  /// **'Haustiere'**
  String get categoryPets;

  /// No description provided for @categoryExperiences.
  ///
  /// In de, this message translates to:
  /// **'Erlebnisse'**
  String get categoryExperiences;

  /// No description provided for @ageGroup0to2.
  ///
  /// In de, this message translates to:
  /// **'0–2 Jahre'**
  String get ageGroup0to2;

  /// No description provided for @ageGroup3to5.
  ///
  /// In de, this message translates to:
  /// **'3–5 Jahre'**
  String get ageGroup3to5;

  /// No description provided for @ageGroup6to9.
  ///
  /// In de, this message translates to:
  /// **'6–9 Jahre'**
  String get ageGroup6to9;

  /// No description provided for @ageGroup10to13.
  ///
  /// In de, this message translates to:
  /// **'10–13 Jahre'**
  String get ageGroup10to13;

  /// No description provided for @ageGroup14to17.
  ///
  /// In de, this message translates to:
  /// **'14–17 Jahre'**
  String get ageGroup14to17;

  /// No description provided for @profileEdit.
  ///
  /// In de, this message translates to:
  /// **'Profil bearbeiten'**
  String get profileEdit;

  /// No description provided for @profileFriends.
  ///
  /// In de, this message translates to:
  /// **'Freunde'**
  String get profileFriends;

  /// No description provided for @profileChildren.
  ///
  /// In de, this message translates to:
  /// **'Kinder'**
  String get profileChildren;

  /// No description provided for @profileAddChild.
  ///
  /// In de, this message translates to:
  /// **'Kind hinzufügen'**
  String get profileAddChild;

  /// No description provided for @profileNoChildren.
  ///
  /// In de, this message translates to:
  /// **'Lege ein Profil für dein Kind an und like Geschenkideen stellvertretend.'**
  String get profileNoChildren;

  /// No description provided for @profileWishesComing.
  ///
  /// In de, this message translates to:
  /// **'Dein Wunschprofil entsteht aus deinen Likes.'**
  String get profileWishesComing;

  /// No description provided for @editName.
  ///
  /// In de, this message translates to:
  /// **'Name'**
  String get editName;

  /// No description provided for @editHandle.
  ///
  /// In de, this message translates to:
  /// **'Benutzername'**
  String get editHandle;

  /// No description provided for @editHandleHelp.
  ///
  /// In de, this message translates to:
  /// **'3–30 Zeichen: a–z, 0–9, Punkt, Unterstrich'**
  String get editHandleHelp;

  /// No description provided for @editHandleTaken.
  ///
  /// In de, this message translates to:
  /// **'Dieser Benutzername ist vergeben oder ungültig.'**
  String get editHandleTaken;

  /// No description provided for @editBio.
  ///
  /// In de, this message translates to:
  /// **'Über mich'**
  String get editBio;

  /// No description provided for @editBirthday.
  ///
  /// In de, this message translates to:
  /// **'Geburtstag'**
  String get editBirthday;

  /// No description provided for @editVisibility.
  ///
  /// In de, this message translates to:
  /// **'Wer sieht dein Profil?'**
  String get editVisibility;

  /// No description provided for @visibilityPublic.
  ///
  /// In de, this message translates to:
  /// **'Alle'**
  String get visibilityPublic;

  /// No description provided for @visibilityFriends.
  ///
  /// In de, this message translates to:
  /// **'Freunde'**
  String get visibilityFriends;

  /// No description provided for @visibilityLink.
  ///
  /// In de, this message translates to:
  /// **'Nur per Link'**
  String get visibilityLink;

  /// No description provided for @editPhoto.
  ///
  /// In de, this message translates to:
  /// **'Foto ändern'**
  String get editPhoto;

  /// No description provided for @editInterests.
  ///
  /// In de, this message translates to:
  /// **'Interessen'**
  String get editInterests;

  /// No description provided for @editSizes.
  ///
  /// In de, this message translates to:
  /// **'Größen und Vorlieben'**
  String get editSizes;

  /// No description provided for @sizeClothing.
  ///
  /// In de, this message translates to:
  /// **'Kleidergröße'**
  String get sizeClothing;

  /// No description provided for @sizeShoe.
  ///
  /// In de, this message translates to:
  /// **'Schuhgröße'**
  String get sizeShoe;

  /// No description provided for @sizeRing.
  ///
  /// In de, this message translates to:
  /// **'Ringgröße'**
  String get sizeRing;

  /// No description provided for @favoriteColors.
  ///
  /// In de, this message translates to:
  /// **'Lieblingsfarben'**
  String get favoriteColors;

  /// No description provided for @dislikes.
  ///
  /// In de, this message translates to:
  /// **'Mag ich nicht'**
  String get dislikes;

  /// No description provided for @commaSeparatedHint.
  ///
  /// In de, this message translates to:
  /// **'Mehrere mit Komma trennen'**
  String get commaSeparatedHint;

  /// No description provided for @editAddress.
  ///
  /// In de, this message translates to:
  /// **'Lieferadresse'**
  String get editAddress;

  /// No description provided for @addressHint.
  ///
  /// In de, this message translates to:
  /// **'Nur sichtbar für Gruppen, die für dich sammeln.'**
  String get addressHint;

  /// No description provided for @addressRecipient.
  ///
  /// In de, this message translates to:
  /// **'Name'**
  String get addressRecipient;

  /// No description provided for @addressStreet.
  ///
  /// In de, this message translates to:
  /// **'Straße und Hausnummer'**
  String get addressStreet;

  /// No description provided for @addressPostalCode.
  ///
  /// In de, this message translates to:
  /// **'PLZ'**
  String get addressPostalCode;

  /// No description provided for @addressCity.
  ///
  /// In de, this message translates to:
  /// **'Ort'**
  String get addressCity;

  /// No description provided for @fieldRequired.
  ///
  /// In de, this message translates to:
  /// **'Pflichtfeld'**
  String get fieldRequired;

  /// No description provided for @childCreateTitle.
  ///
  /// In de, this message translates to:
  /// **'Kind hinzufügen'**
  String get childCreateTitle;

  /// No description provided for @childNameLabel.
  ///
  /// In de, this message translates to:
  /// **'Name des Kindes'**
  String get childNameLabel;

  /// No description provided for @childAvatar.
  ///
  /// In de, this message translates to:
  /// **'Avatar'**
  String get childAvatar;

  /// No description provided for @childAvatarHint.
  ///
  /// In de, this message translates to:
  /// **'Für Kinder gibt es Avatare statt Fotos.'**
  String get childAvatarHint;

  /// No description provided for @childInterests.
  ///
  /// In de, this message translates to:
  /// **'Interessen (optional)'**
  String get childInterests;

  /// No description provided for @childAgeGroupPreview.
  ///
  /// In de, this message translates to:
  /// **'Der Feed zeigt Ideen für {group}.'**
  String childAgeGroupPreview(String group);

  /// No description provided for @childTooOld.
  ///
  /// In de, this message translates to:
  /// **'Kinderprofile gibt es für 0 bis 17 Jahre.'**
  String get childTooOld;

  /// No description provided for @childCreate.
  ///
  /// In de, this message translates to:
  /// **'Profil anlegen'**
  String get childCreate;

  /// No description provided for @switcherTitle.
  ///
  /// In de, this message translates to:
  /// **'Für wen likst du?'**
  String get switcherTitle;

  /// No description provided for @switcherMe.
  ///
  /// In de, this message translates to:
  /// **'Ich'**
  String get switcherMe;

  /// No description provided for @switcherOpen.
  ///
  /// In de, this message translates to:
  /// **'Profil wechseln'**
  String get switcherOpen;

  /// No description provided for @kidModeLabel.
  ///
  /// In de, this message translates to:
  /// **'Du likst gerade für {name}'**
  String kidModeLabel(String name);

  /// No description provided for @friendsTitle.
  ///
  /// In de, this message translates to:
  /// **'Freunde'**
  String get friendsTitle;

  /// No description provided for @friendsTabFriends.
  ///
  /// In de, this message translates to:
  /// **'Freunde'**
  String get friendsTabFriends;

  /// No description provided for @friendsTabRequests.
  ///
  /// In de, this message translates to:
  /// **'Anfragen'**
  String get friendsTabRequests;

  /// No description provided for @friendsTabSearch.
  ///
  /// In de, this message translates to:
  /// **'Suchen'**
  String get friendsTabSearch;

  /// No description provided for @friendsEmpty.
  ///
  /// In de, this message translates to:
  /// **'Noch keine Freunde. Such nach Name oder @Benutzername.'**
  String get friendsEmpty;

  /// No description provided for @requestsEmpty.
  ///
  /// In de, this message translates to:
  /// **'Keine offenen Anfragen.'**
  String get requestsEmpty;

  /// No description provided for @requestsIncoming.
  ///
  /// In de, this message translates to:
  /// **'Erhalten'**
  String get requestsIncoming;

  /// No description provided for @requestsOutgoing.
  ///
  /// In de, this message translates to:
  /// **'Gesendet'**
  String get requestsOutgoing;

  /// No description provided for @friendAccept.
  ///
  /// In de, this message translates to:
  /// **'Annehmen'**
  String get friendAccept;

  /// No description provided for @friendDecline.
  ///
  /// In de, this message translates to:
  /// **'Ablehnen'**
  String get friendDecline;

  /// No description provided for @friendAdd.
  ///
  /// In de, this message translates to:
  /// **'Hinzufügen'**
  String get friendAdd;

  /// No description provided for @friendPending.
  ///
  /// In de, this message translates to:
  /// **'Angefragt'**
  String get friendPending;

  /// No description provided for @friendRemove.
  ///
  /// In de, this message translates to:
  /// **'Entfernen'**
  String get friendRemove;

  /// No description provided for @friendWithdraw.
  ///
  /// In de, this message translates to:
  /// **'Zurückziehen'**
  String get friendWithdraw;

  /// No description provided for @friendIsFriend.
  ///
  /// In de, this message translates to:
  /// **'Befreundet'**
  String get friendIsFriend;

  /// No description provided for @friendRemoveConfirm.
  ///
  /// In de, this message translates to:
  /// **'{name} als Freund entfernen?'**
  String friendRemoveConfirm(String name);

  /// No description provided for @searchHint.
  ///
  /// In de, this message translates to:
  /// **'Name oder @Benutzername'**
  String get searchHint;

  /// No description provided for @searchNoResults.
  ///
  /// In de, this message translates to:
  /// **'Niemand gefunden.'**
  String get searchNoResults;

  /// No description provided for @errorGeneric.
  ///
  /// In de, this message translates to:
  /// **'Da ist etwas schiefgelaufen. Bitte versuch es noch einmal.'**
  String get errorGeneric;

  /// No description provided for @errorNetwork.
  ///
  /// In de, this message translates to:
  /// **'Keine Verbindung. Prüf dein Internet.'**
  String get errorNetwork;

  /// No description provided for @errorNotAllowed.
  ///
  /// In de, this message translates to:
  /// **'Dafür fehlt dir die Berechtigung.'**
  String get errorNotAllowed;

  /// No description provided for @errorNotSignedIn.
  ///
  /// In de, this message translates to:
  /// **'Bitte melde dich an.'**
  String get errorNotSignedIn;

  /// No description provided for @errorInvalidCode.
  ///
  /// In de, this message translates to:
  /// **'Der Code stimmt nicht oder ist abgelaufen.'**
  String get errorInvalidCode;

  /// No description provided for @errorRateLimited.
  ///
  /// In de, this message translates to:
  /// **'Zu viele Versuche. Bitte warte kurz.'**
  String get errorRateLimited;

  /// No description provided for @errorNotFound.
  ///
  /// In de, this message translates to:
  /// **'Nicht gefunden.'**
  String get errorNotFound;

  /// No description provided for @errorInvalidInput.
  ///
  /// In de, this message translates to:
  /// **'Bitte prüf deine Eingaben.'**
  String get errorInvalidInput;

  /// No description provided for @errorConflict.
  ///
  /// In de, this message translates to:
  /// **'Das gibt es schon.'**
  String get errorConflict;

  /// No description provided for @feedEmptyForYou.
  ///
  /// In de, this message translates to:
  /// **'Du hast alles gesehen. Schau später wieder rein!'**
  String get feedEmptyForYou;

  /// No description provided for @feedEmptyFriends.
  ///
  /// In de, this message translates to:
  /// **'Hier erscheinen Videos und Likes deiner Freunde.'**
  String get feedEmptyFriends;

  /// No description provided for @feedFindFriends.
  ///
  /// In de, this message translates to:
  /// **'Freunde finden'**
  String get feedFindFriends;

  /// No description provided for @feedLoadError.
  ///
  /// In de, this message translates to:
  /// **'Der Feed konnte nicht geladen werden.'**
  String get feedLoadError;

  /// No description provided for @feedAdLabel.
  ///
  /// In de, this message translates to:
  /// **'Werbung'**
  String get feedAdLabel;

  /// No description provided for @feedFriendCreated.
  ///
  /// In de, this message translates to:
  /// **'{name} hat das gepostet'**
  String feedFriendCreated(String name);

  /// No description provided for @feedFriendLiked.
  ///
  /// In de, this message translates to:
  /// **'{name} gefällt das'**
  String feedFriendLiked(String name);

  /// No description provided for @feedPriceFrom.
  ///
  /// In de, this message translates to:
  /// **'ab {price}'**
  String feedPriceFrom(String price);

  /// No description provided for @feedPriceUnknown.
  ///
  /// In de, this message translates to:
  /// **'Preis im Shop'**
  String get feedPriceUnknown;

  /// No description provided for @feedMute.
  ///
  /// In de, this message translates to:
  /// **'Ton aus'**
  String get feedMute;

  /// No description provided for @feedUnmute.
  ///
  /// In de, this message translates to:
  /// **'Ton an'**
  String get feedUnmute;

  /// No description provided for @feedVideoUnavailable.
  ///
  /// In de, this message translates to:
  /// **'Video gerade nicht verfügbar'**
  String get feedVideoUnavailable;

  /// No description provided for @actionLike.
  ///
  /// In de, this message translates to:
  /// **'Gefällt mir'**
  String get actionLike;

  /// No description provided for @actionOwned.
  ///
  /// In de, this message translates to:
  /// **'Hab ich'**
  String get actionOwned;

  /// No description provided for @actionSaveVideo.
  ///
  /// In de, this message translates to:
  /// **'Merken'**
  String get actionSaveVideo;

  /// No description provided for @actionEarmark.
  ///
  /// In de, this message translates to:
  /// **'Idee merken'**
  String get actionEarmark;

  /// No description provided for @actionComments.
  ///
  /// In de, this message translates to:
  /// **'Kommentare'**
  String get actionComments;

  /// No description provided for @actionShare.
  ///
  /// In de, this message translates to:
  /// **'Teilen'**
  String get actionShare;

  /// No description provided for @feedLikedForMe.
  ///
  /// In de, this message translates to:
  /// **'Auf deiner Wunschliste'**
  String get feedLikedForMe;

  /// No description provided for @feedLikedFor.
  ///
  /// In de, this message translates to:
  /// **'Auf der Wunschliste von {name}'**
  String feedLikedFor(String name);

  /// No description provided for @feedOwnedSnack.
  ///
  /// In de, this message translates to:
  /// **'Als „Hab ich schon“ markiert – niemand schenkt es doppelt.'**
  String get feedOwnedSnack;

  /// No description provided for @feedNotInterestedSnack.
  ///
  /// In de, this message translates to:
  /// **'Verstanden – du siehst weniger davon.'**
  String get feedNotInterestedSnack;

  /// No description provided for @feedSavedSnack.
  ///
  /// In de, this message translates to:
  /// **'Gespeichert'**
  String get feedSavedSnack;

  /// No description provided for @feedUnsavedSnack.
  ///
  /// In de, this message translates to:
  /// **'Nicht mehr gespeichert'**
  String get feedUnsavedSnack;

  /// No description provided for @feedChooseFolder.
  ///
  /// In de, this message translates to:
  /// **'Ordner wählen'**
  String get feedChooseFolder;

  /// No description provided for @feedMenuNotInterested.
  ///
  /// In de, this message translates to:
  /// **'Nicht mein Ding'**
  String get feedMenuNotInterested;

  /// No description provided for @feedMenuOwned.
  ///
  /// In de, this message translates to:
  /// **'Hab ich schon'**
  String get feedMenuOwned;

  /// No description provided for @feedMenuNotOwned.
  ///
  /// In de, this message translates to:
  /// **'„Hab ich schon“ zurücknehmen'**
  String get feedMenuNotOwned;

  /// No description provided for @feedMenuReport.
  ///
  /// In de, this message translates to:
  /// **'Video melden'**
  String get feedMenuReport;

  /// No description provided for @shareText.
  ///
  /// In de, this message translates to:
  /// **'Schau mal: {title} – gefunden auf Wishlo {url}'**
  String shareText(String title, String url);

  /// No description provided for @offersTitle.
  ///
  /// In de, this message translates to:
  /// **'Preise vergleichen'**
  String get offersTitle;

  /// No description provided for @offersEmpty.
  ///
  /// In de, this message translates to:
  /// **'Gerade keine aktuellen Preise. Ausverkaufte oder nicht lesbare Shops zeigen wir ohne Preis.'**
  String get offersEmpty;

  /// No description provided for @offersAffiliateHint.
  ///
  /// In de, this message translates to:
  /// **'Affiliate-Links: Kaufst du darüber, erhält Wishlo eventuell eine Provision. Dein Preis ändert sich nicht.'**
  String get offersAffiliateHint;

  /// No description provided for @offersOpenFailed.
  ///
  /// In de, this message translates to:
  /// **'Der Link konnte nicht geöffnet werden.'**
  String get offersOpenFailed;

  /// No description provided for @foldersTitle.
  ///
  /// In de, this message translates to:
  /// **'Speichern in …'**
  String get foldersTitle;

  /// No description provided for @foldersNone.
  ///
  /// In de, this message translates to:
  /// **'Ohne Ordner'**
  String get foldersNone;

  /// No description provided for @foldersNewHint.
  ///
  /// In de, this message translates to:
  /// **'Neuer Ordner, z. B. Ideen für Papa'**
  String get foldersNewHint;

  /// No description provided for @foldersCreate.
  ///
  /// In de, this message translates to:
  /// **'Anlegen'**
  String get foldersCreate;

  /// No description provided for @foldersSavedIn.
  ///
  /// In de, this message translates to:
  /// **'In „{name}“ gespeichert'**
  String foldersSavedIn(String name);

  /// No description provided for @earmarkTitle.
  ///
  /// In de, this message translates to:
  /// **'Als Idee für…'**
  String get earmarkTitle;

  /// No description provided for @earmarkPrivateHint.
  ///
  /// In de, this message translates to:
  /// **'Nur du siehst deine Ideen.'**
  String get earmarkPrivateHint;

  /// No description provided for @earmarkForLabel.
  ///
  /// In de, this message translates to:
  /// **'Als Idee für… (z. B. Mama)'**
  String get earmarkForLabel;

  /// No description provided for @earmarkExisting.
  ///
  /// In de, this message translates to:
  /// **'Schon als Idee gemerkt für'**
  String get earmarkExisting;

  /// No description provided for @earmarkDone.
  ///
  /// In de, this message translates to:
  /// **'Als Idee für {name} gemerkt'**
  String earmarkDone(String name);

  /// No description provided for @earmarkRemove.
  ///
  /// In de, this message translates to:
  /// **'Idee entfernen'**
  String get earmarkRemove;

  /// No description provided for @commentsTitle.
  ///
  /// In de, this message translates to:
  /// **'Kommentare'**
  String get commentsTitle;

  /// No description provided for @commentsEmpty.
  ///
  /// In de, this message translates to:
  /// **'Noch keine Kommentare. Schreib den ersten!'**
  String get commentsEmpty;

  /// No description provided for @commentsHint.
  ///
  /// In de, this message translates to:
  /// **'Kommentar schreiben …'**
  String get commentsHint;

  /// No description provided for @commentsReplyTo.
  ///
  /// In de, this message translates to:
  /// **'Antwort an {name}'**
  String commentsReplyTo(String name);

  /// No description provided for @commentsReply.
  ///
  /// In de, this message translates to:
  /// **'Antworten'**
  String get commentsReply;

  /// No description provided for @commentsSend.
  ///
  /// In de, this message translates to:
  /// **'Senden'**
  String get commentsSend;

  /// No description provided for @commentsCreator.
  ///
  /// In de, this message translates to:
  /// **'Creator'**
  String get commentsCreator;

  /// No description provided for @commentsDelete.
  ///
  /// In de, this message translates to:
  /// **'Löschen'**
  String get commentsDelete;

  /// No description provided for @commentsReport.
  ///
  /// In de, this message translates to:
  /// **'Melden'**
  String get commentsReport;

  /// No description provided for @commentsDeleted.
  ///
  /// In de, this message translates to:
  /// **'Kommentar gelöscht'**
  String get commentsDeleted;

  /// No description provided for @commentsLike.
  ///
  /// In de, this message translates to:
  /// **'Kommentar liken'**
  String get commentsLike;

  /// No description provided for @reportTitle.
  ///
  /// In de, this message translates to:
  /// **'Warum meldest du das?'**
  String get reportTitle;

  /// No description provided for @reportReasonSpam.
  ///
  /// In de, this message translates to:
  /// **'Spam oder Betrug'**
  String get reportReasonSpam;

  /// No description provided for @reportReasonOffensive.
  ///
  /// In de, this message translates to:
  /// **'Beleidigend oder hasserfüllt'**
  String get reportReasonOffensive;

  /// No description provided for @reportReasonInappropriate.
  ///
  /// In de, this message translates to:
  /// **'Unangemessen oder nicht jugendfrei'**
  String get reportReasonInappropriate;

  /// No description provided for @reportReasonDangerous.
  ///
  /// In de, this message translates to:
  /// **'Gefährlich oder illegal'**
  String get reportReasonDangerous;

  /// No description provided for @reportReasonOther.
  ///
  /// In de, this message translates to:
  /// **'Etwas anderes'**
  String get reportReasonOther;

  /// No description provided for @reportSend.
  ///
  /// In de, this message translates to:
  /// **'Melden'**
  String get reportSend;

  /// No description provided for @reportThanks.
  ///
  /// In de, this message translates to:
  /// **'Danke! Wir sehen uns das an und blenden es für dich aus.'**
  String get reportThanks;

  /// No description provided for @timeJustNow.
  ///
  /// In de, this message translates to:
  /// **'gerade eben'**
  String get timeJustNow;

  /// No description provided for @timeMinutesAgo.
  ///
  /// In de, this message translates to:
  /// **'vor {count} Min.'**
  String timeMinutesAgo(int count);

  /// No description provided for @timeHoursAgo.
  ///
  /// In de, this message translates to:
  /// **'vor {count} Std.'**
  String timeHoursAgo(int count);

  /// No description provided for @timeDaysAgo.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{vor 1 Tag} other{vor {count} Tagen}}'**
  String timeDaysAgo(int count);

  /// No description provided for @timeWeeksAgo.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{vor 1 Woche} other{vor {count} Wochen}}'**
  String timeWeeksAgo(int count);

  /// No description provided for @actionEarmarkShort.
  ///
  /// In de, this message translates to:
  /// **'Als Idee für…'**
  String get actionEarmarkShort;

  /// No description provided for @navUpload.
  ///
  /// In de, this message translates to:
  /// **'Teilen'**
  String get navUpload;

  /// No description provided for @uploadTitle.
  ///
  /// In de, this message translates to:
  /// **'Geschenkidee teilen'**
  String get uploadTitle;

  /// No description provided for @uploadStepSource.
  ///
  /// In de, this message translates to:
  /// **'Video oder Fotos'**
  String get uploadStepSource;

  /// No description provided for @uploadStepEdit.
  ///
  /// In de, this message translates to:
  /// **'Schnitt'**
  String get uploadStepEdit;

  /// No description provided for @uploadStepDetails.
  ///
  /// In de, this message translates to:
  /// **'Details'**
  String get uploadStepDetails;

  /// No description provided for @uploadStepPublish.
  ///
  /// In de, this message translates to:
  /// **'Fertig'**
  String get uploadStepPublish;

  /// No description provided for @uploadStepOf.
  ///
  /// In de, this message translates to:
  /// **'Schritt {current} von {total}'**
  String uploadStepOf(int current, int total);

  /// No description provided for @uploadNext.
  ///
  /// In de, this message translates to:
  /// **'Weiter'**
  String get uploadNext;

  /// No description provided for @uploadBack.
  ///
  /// In de, this message translates to:
  /// **'Zurück'**
  String get uploadBack;

  /// No description provided for @uploadKidsBlocked.
  ///
  /// In de, this message translates to:
  /// **'Mit einem Kinderprofil kann man keine Videos hochladen. Wechsle dafür zu deinem eigenen Profil.'**
  String get uploadKidsBlocked;

  /// No description provided for @uploadSwitchToMain.
  ///
  /// In de, this message translates to:
  /// **'Zu meinem Profil wechseln'**
  String get uploadSwitchToMain;

  /// No description provided for @uploadSourceIntro.
  ///
  /// In de, this message translates to:
  /// **'Zeig eine Geschenkidee in einem kurzen Video: 10 bis 60 Sekunden, Hochformat, mindestens 720p.'**
  String get uploadSourceIntro;

  /// No description provided for @uploadRecord.
  ///
  /// In de, this message translates to:
  /// **'Aufnehmen'**
  String get uploadRecord;

  /// No description provided for @uploadFromGallery.
  ///
  /// In de, this message translates to:
  /// **'Video aus der Galerie'**
  String get uploadFromGallery;

  /// No description provided for @uploadSourceLandscape.
  ///
  /// In de, this message translates to:
  /// **'Das Video ist im Querformat. Bitte nimm es im Hochformat auf.'**
  String get uploadSourceLandscape;

  /// No description provided for @uploadSourceTooShort.
  ///
  /// In de, this message translates to:
  /// **'Das Video ist kürzer als 10 Sekunden.'**
  String get uploadSourceTooShort;

  /// No description provided for @uploadSourceTooLong.
  ///
  /// In de, this message translates to:
  /// **'Das Video ist länger als 10 Minuten. Bitte wähle ein kürzeres.'**
  String get uploadSourceTooLong;

  /// No description provided for @uploadSourceInfo.
  ///
  /// In de, this message translates to:
  /// **'{length} · Hochformat'**
  String uploadSourceInfo(String length);

  /// No description provided for @uploadSourceChange.
  ///
  /// In de, this message translates to:
  /// **'Anderes Video'**
  String get uploadSourceChange;

  /// No description provided for @uploadTrimTitle.
  ///
  /// In de, this message translates to:
  /// **'Ausschnitt'**
  String get uploadTrimTitle;

  /// No description provided for @uploadTrimHint.
  ///
  /// In de, this message translates to:
  /// **'Höchstens 60 Sekunden. Gekürzt wird nach dem Hochladen, dein Original bleibt unverändert.'**
  String get uploadTrimHint;

  /// No description provided for @uploadClipLength.
  ///
  /// In de, this message translates to:
  /// **'Länge {length}'**
  String uploadClipLength(String length);

  /// No description provided for @uploadCoverTitle.
  ///
  /// In de, this message translates to:
  /// **'Cover'**
  String get uploadCoverTitle;

  /// No description provided for @uploadCoverHint.
  ///
  /// In de, this message translates to:
  /// **'Dieses Bild sieht man, bevor das Video startet.'**
  String get uploadCoverHint;

  /// No description provided for @uploadOverlayLabel.
  ///
  /// In de, this message translates to:
  /// **'Text im Video'**
  String get uploadOverlayLabel;

  /// No description provided for @uploadOverlayHint.
  ///
  /// In de, this message translates to:
  /// **'z. B. „Perfekt für Kaffeefans“'**
  String get uploadOverlayHint;

  /// No description provided for @uploadCaptionLabel.
  ///
  /// In de, this message translates to:
  /// **'Beschreibung'**
  String get uploadCaptionLabel;

  /// No description provided for @uploadCategoryLabel.
  ///
  /// In de, this message translates to:
  /// **'Kategorie'**
  String get uploadCategoryLabel;

  /// No description provided for @uploadOccasionsLabel.
  ///
  /// In de, this message translates to:
  /// **'Anlass'**
  String get uploadOccasionsLabel;

  /// No description provided for @uploadAgeGroupsLabel.
  ///
  /// In de, this message translates to:
  /// **'Passend für Kinder'**
  String get uploadAgeGroupsLabel;

  /// No description provided for @uploadAgeGroupsHint.
  ///
  /// In de, this message translates to:
  /// **'Nur wählen, wenn das Geschenk für Kinder gedacht ist.'**
  String get uploadAgeGroupsHint;

  /// No description provided for @uploadTagsLabel.
  ///
  /// In de, this message translates to:
  /// **'Tags'**
  String get uploadTagsLabel;

  /// No description provided for @uploadTagsHint.
  ///
  /// In de, this message translates to:
  /// **'#kaffee #küche'**
  String get uploadTagsHint;

  /// No description provided for @uploadTagsCount.
  ///
  /// In de, this message translates to:
  /// **'{count} von 10 Tags'**
  String uploadTagsCount(int count);

  /// No description provided for @occasionBirthday.
  ///
  /// In de, this message translates to:
  /// **'Geburtstag'**
  String get occasionBirthday;

  /// No description provided for @occasionChristmas.
  ///
  /// In de, this message translates to:
  /// **'Weihnachten'**
  String get occasionChristmas;

  /// No description provided for @occasionEaster.
  ///
  /// In de, this message translates to:
  /// **'Ostern'**
  String get occasionEaster;

  /// No description provided for @occasionCommunion.
  ///
  /// In de, this message translates to:
  /// **'Kommunion & Konfirmation'**
  String get occasionCommunion;

  /// No description provided for @occasionWedding.
  ///
  /// In de, this message translates to:
  /// **'Hochzeit'**
  String get occasionWedding;

  /// No description provided for @occasionOther.
  ///
  /// In de, this message translates to:
  /// **'Sonstiges'**
  String get occasionOther;

  /// No description provided for @priceRangeUnder25.
  ///
  /// In de, this message translates to:
  /// **'unter 25 €'**
  String get priceRangeUnder25;

  /// No description provided for @priceRange25to50.
  ///
  /// In de, this message translates to:
  /// **'25–50 €'**
  String get priceRange25to50;

  /// No description provided for @priceRange50to100.
  ///
  /// In de, this message translates to:
  /// **'50–100 €'**
  String get priceRange50to100;

  /// No description provided for @priceRange100to250.
  ///
  /// In de, this message translates to:
  /// **'100–250 €'**
  String get priceRange100to250;

  /// No description provided for @priceRangeFrom250.
  ///
  /// In de, this message translates to:
  /// **'ab 250 €'**
  String get priceRangeFrom250;

  /// No description provided for @uploadSummaryTitle.
  ///
  /// In de, this message translates to:
  /// **'Alles bereit'**
  String get uploadSummaryTitle;

  /// No description provided for @uploadSummaryHint.
  ///
  /// In de, this message translates to:
  /// **'Nach dem Hochladen prüft das Wishlo-Team dein Video. Erst danach erscheint es im Feed.'**
  String get uploadSummaryHint;

  /// No description provided for @uploadPublish.
  ///
  /// In de, this message translates to:
  /// **'Veröffentlichen'**
  String get uploadPublish;

  /// No description provided for @uploadUploading.
  ///
  /// In de, this message translates to:
  /// **'Wird hochgeladen … {percent} %'**
  String uploadUploading(int percent);

  /// No description provided for @uploadRetry.
  ///
  /// In de, this message translates to:
  /// **'Erneut versuchen'**
  String get uploadRetry;

  /// No description provided for @uploadResultLive.
  ///
  /// In de, this message translates to:
  /// **'Dein Video ist live!'**
  String get uploadResultLive;

  /// No description provided for @uploadResultReview.
  ///
  /// In de, this message translates to:
  /// **'Danke! Dein Video wartet auf Prüfung und erscheint danach im Feed.'**
  String get uploadResultReview;

  /// No description provided for @uploadResultProcessing.
  ///
  /// In de, this message translates to:
  /// **'Hochgeladen. Dein Video wird jetzt verarbeitet und danach geprüft.'**
  String get uploadResultProcessing;

  /// No description provided for @uploadToMyVideos.
  ///
  /// In de, this message translates to:
  /// **'Zu meinen Videos'**
  String get uploadToMyVideos;

  /// No description provided for @uploadAnother.
  ///
  /// In de, this message translates to:
  /// **'Noch ein Video'**
  String get uploadAnother;

  /// No description provided for @myVideosTitle.
  ///
  /// In de, this message translates to:
  /// **'Meine Videos'**
  String get myVideosTitle;

  /// No description provided for @myVideosEmpty.
  ///
  /// In de, this message translates to:
  /// **'Du hast noch keine Videos geteilt.'**
  String get myVideosEmpty;

  /// No description provided for @myVideosUpload.
  ///
  /// In de, this message translates to:
  /// **'Video teilen'**
  String get myVideosUpload;

  /// No description provided for @myVideosDelete.
  ///
  /// In de, this message translates to:
  /// **'Löschen'**
  String get myVideosDelete;

  /// No description provided for @myVideosDeleteTitle.
  ///
  /// In de, this message translates to:
  /// **'Video löschen?'**
  String get myVideosDeleteTitle;

  /// No description provided for @myVideosDeleteBody.
  ///
  /// In de, this message translates to:
  /// **'Das Video verschwindet aus dem Feed. Das lässt sich nicht rückgängig machen.'**
  String get myVideosDeleteBody;

  /// No description provided for @myVideosDeleted.
  ///
  /// In de, this message translates to:
  /// **'Video gelöscht'**
  String get myVideosDeleted;

  /// No description provided for @videoStatusProcessing.
  ///
  /// In de, this message translates to:
  /// **'Wird verarbeitet'**
  String get videoStatusProcessing;

  /// No description provided for @videoStatusReview.
  ///
  /// In de, this message translates to:
  /// **'Wartet auf Prüfung'**
  String get videoStatusReview;

  /// No description provided for @videoStatusLive.
  ///
  /// In de, this message translates to:
  /// **'Live'**
  String get videoStatusLive;

  /// No description provided for @videoStatusRemoved.
  ///
  /// In de, this message translates to:
  /// **'Entfernt'**
  String get videoStatusRemoved;

  /// No description provided for @moderationEdited.
  ///
  /// In de, this message translates to:
  /// **'Nach deiner Änderung prüfen wir das Video erneut.'**
  String get moderationEdited;

  /// No description provided for @moderationNotPortrait.
  ///
  /// In de, this message translates to:
  /// **'Das Video ist nicht im Hochformat.'**
  String get moderationNotPortrait;

  /// No description provided for @moderationTooLong.
  ///
  /// In de, this message translates to:
  /// **'Das Video ist länger als 60 Sekunden.'**
  String get moderationTooLong;

  /// No description provided for @moderationContent.
  ///
  /// In de, this message translates to:
  /// **'Unser Team schaut sich den Inhalt noch an.'**
  String get moderationContent;

  /// No description provided for @moderationRemoved.
  ///
  /// In de, this message translates to:
  /// **'Das Video verstößt gegen unsere Regeln und wurde nicht veröffentlicht.'**
  String get moderationRemoved;

  /// No description provided for @moderationFailed.
  ///
  /// In de, this message translates to:
  /// **'Das Video konnte nicht verarbeitet werden. Bitte lade es erneut hoch.'**
  String get moderationFailed;

  /// No description provided for @profileMyVideos.
  ///
  /// In de, this message translates to:
  /// **'Meine Videos'**
  String get profileMyVideos;

  /// No description provided for @wishTabWishes.
  ///
  /// In de, this message translates to:
  /// **'Wünsche'**
  String get wishTabWishes;

  /// No description provided for @wishTabOwned.
  ///
  /// In de, this message translates to:
  /// **'Hab ich schon'**
  String get wishTabOwned;

  /// No description provided for @wishTabMyVideos.
  ///
  /// In de, this message translates to:
  /// **'Meine Videos'**
  String get wishTabMyVideos;

  /// No description provided for @wishTabVideos.
  ///
  /// In de, this message translates to:
  /// **'Videos'**
  String get wishTabVideos;

  /// No description provided for @wishTabSaved.
  ///
  /// In de, this message translates to:
  /// **'Gespeichert'**
  String get wishTabSaved;

  /// No description provided for @wishDefaultListTitle.
  ///
  /// In de, this message translates to:
  /// **'Wünsche'**
  String get wishDefaultListTitle;

  /// No description provided for @wishEmptyOwn.
  ///
  /// In de, this message translates to:
  /// **'Noch keine Wünsche. Was du im Feed likst, landet hier.'**
  String get wishEmptyOwn;

  /// No description provided for @wishEmptyOther.
  ///
  /// In de, this message translates to:
  /// **'{name} hat hier noch keine Wünsche.'**
  String wishEmptyOther(String name);

  /// No description provided for @wishEmptyFiltered.
  ///
  /// In de, this message translates to:
  /// **'Keine Wünsche für diesen Filter.'**
  String get wishEmptyFiltered;

  /// No description provided for @wishTopLabel.
  ///
  /// In de, this message translates to:
  /// **'Wünsche ich mir sehr'**
  String get wishTopLabel;

  /// No description provided for @wishStatusFree.
  ///
  /// In de, this message translates to:
  /// **'Frei'**
  String get wishStatusFree;

  /// No description provided for @wishStatusReservedBy.
  ///
  /// In de, this message translates to:
  /// **'Reserviert von {name}'**
  String wishStatusReservedBy(String name);

  /// No description provided for @wishStatusReserved.
  ///
  /// In de, this message translates to:
  /// **'Reserviert'**
  String get wishStatusReserved;

  /// No description provided for @wishStatusMine.
  ///
  /// In de, this message translates to:
  /// **'Von dir reserviert'**
  String get wishStatusMine;

  /// No description provided for @wishGive.
  ///
  /// In de, this message translates to:
  /// **'Ich schenke das – reservieren'**
  String get wishGive;

  /// No description provided for @wishCancelReservation.
  ///
  /// In de, this message translates to:
  /// **'Reservierung zurücknehmen'**
  String get wishCancelReservation;

  /// No description provided for @wishStartGroup.
  ///
  /// In de, this message translates to:
  /// **'Gruppe starten'**
  String get wishStartGroup;

  /// No description provided for @wishReservedDone.
  ///
  /// In de, this message translates to:
  /// **'Reserviert. Andere Schenkende sehen, dass du es kaufst.'**
  String get wishReservedDone;

  /// No description provided for @wishReservationCancelled.
  ///
  /// In de, this message translates to:
  /// **'Reservierung zurückgenommen'**
  String get wishReservationCancelled;

  /// No description provided for @wishAlreadyReserved.
  ///
  /// In de, this message translates to:
  /// **'Das hat gerade jemand anderes reserviert.'**
  String get wishAlreadyReserved;

  /// No description provided for @wishHiddenBadge.
  ///
  /// In de, this message translates to:
  /// **'Ausgeblendet'**
  String get wishHiddenBadge;

  /// No description provided for @wishEditTitle.
  ///
  /// In de, this message translates to:
  /// **'Wunsch bearbeiten'**
  String get wishEditTitle;

  /// No description provided for @wishNoteLabel.
  ///
  /// In de, this message translates to:
  /// **'Notiz'**
  String get wishNoteLabel;

  /// No description provided for @wishNoteHint.
  ///
  /// In de, this message translates to:
  /// **'z. B. in Blau, Größe M'**
  String get wishNoteHint;

  /// No description provided for @wishOccasionLabel.
  ///
  /// In de, this message translates to:
  /// **'Anlass'**
  String get wishOccasionLabel;

  /// No description provided for @occasionAny.
  ///
  /// In de, this message translates to:
  /// **'Egal'**
  String get occasionAny;

  /// No description provided for @wishHideLabel.
  ///
  /// In de, this message translates to:
  /// **'Ausblenden'**
  String get wishHideLabel;

  /// No description provided for @wishHideHint.
  ///
  /// In de, this message translates to:
  /// **'Besucher sehen den Wunsch dann nicht.'**
  String get wishHideHint;

  /// No description provided for @wishSave.
  ///
  /// In de, this message translates to:
  /// **'Speichern'**
  String get wishSave;

  /// No description provided for @wishRemove.
  ///
  /// In de, this message translates to:
  /// **'Löschen'**
  String get wishRemove;

  /// No description provided for @wishRemoveTitle.
  ///
  /// In de, this message translates to:
  /// **'Wunsch löschen?'**
  String get wishRemoveTitle;

  /// No description provided for @wishRemoveBody.
  ///
  /// In de, this message translates to:
  /// **'Das Like wird dabei ebenfalls zurückgenommen.'**
  String get wishRemoveBody;

  /// No description provided for @wishRemoveFromListBody.
  ///
  /// In de, this message translates to:
  /// **'Der Wunsch wird nur aus dieser Liste entfernt.'**
  String get wishRemoveFromListBody;

  /// No description provided for @wishRemoved.
  ///
  /// In de, this message translates to:
  /// **'Wunsch gelöscht'**
  String get wishRemoved;

  /// No description provided for @wishSort.
  ///
  /// In de, this message translates to:
  /// **'Sortieren'**
  String get wishSort;

  /// No description provided for @wishSortDone.
  ///
  /// In de, this message translates to:
  /// **'Fertig'**
  String get wishSortDone;

  /// No description provided for @wishFilter.
  ///
  /// In de, this message translates to:
  /// **'Filter'**
  String get wishFilter;

  /// No description provided for @wishFilterReset.
  ///
  /// In de, this message translates to:
  /// **'Zurücksetzen'**
  String get wishFilterReset;

  /// No description provided for @wishFilterApply.
  ///
  /// In de, this message translates to:
  /// **'Anzeigen'**
  String get wishFilterApply;

  /// No description provided for @wishFilterAll.
  ///
  /// In de, this message translates to:
  /// **'Alle'**
  String get wishFilterAll;

  /// No description provided for @wishFilterPrice.
  ///
  /// In de, this message translates to:
  /// **'Preis'**
  String get wishFilterPrice;

  /// No description provided for @wishFilterCategory.
  ///
  /// In de, this message translates to:
  /// **'Kategorie'**
  String get wishFilterCategory;

  /// No description provided for @wishFilterOccasion.
  ///
  /// In de, this message translates to:
  /// **'Anlass'**
  String get wishFilterOccasion;

  /// No description provided for @wishBudget.
  ///
  /// In de, this message translates to:
  /// **'Budget bis {amount}'**
  String wishBudget(String amount);

  /// No description provided for @wishViews.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =0{In den letzten 30 Tagen hat noch niemand hineingeschaut} =1{In den letzten 30 Tagen 1 Aufruf} other{In den letzten 30 Tagen {count} Aufrufe}}'**
  String wishViews(int count);

  /// No description provided for @wishParentsHint.
  ///
  /// In de, this message translates to:
  /// **'Als Elternteil siehst du, wer was reserviert hat.'**
  String get wishParentsHint;

  /// No description provided for @listNew.
  ///
  /// In de, this message translates to:
  /// **'Neue Liste'**
  String get listNew;

  /// No description provided for @listEdit.
  ///
  /// In de, this message translates to:
  /// **'Liste bearbeiten'**
  String get listEdit;

  /// No description provided for @listTitleLabel.
  ///
  /// In de, this message translates to:
  /// **'Name der Liste'**
  String get listTitleLabel;

  /// No description provided for @listTitleHint.
  ///
  /// In de, this message translates to:
  /// **'z. B. Weihnachten'**
  String get listTitleHint;

  /// No description provided for @listBudgetLabel.
  ///
  /// In de, this message translates to:
  /// **'Budget in € (optional)'**
  String get listBudgetLabel;

  /// No description provided for @listBudgetHint.
  ///
  /// In de, this message translates to:
  /// **'z. B. 30'**
  String get listBudgetHint;

  /// No description provided for @listSave.
  ///
  /// In de, this message translates to:
  /// **'Speichern'**
  String get listSave;

  /// No description provided for @listDelete.
  ///
  /// In de, this message translates to:
  /// **'Liste löschen'**
  String get listDelete;

  /// No description provided for @listDeleteTitle.
  ///
  /// In de, this message translates to:
  /// **'Liste löschen?'**
  String get listDeleteTitle;

  /// No description provided for @listDeleteBody.
  ///
  /// In de, this message translates to:
  /// **'Die Wünsche bleiben in den anderen Listen erhalten.'**
  String get listDeleteBody;

  /// No description provided for @listDeleted.
  ///
  /// In de, this message translates to:
  /// **'Liste gelöscht'**
  String get listDeleted;

  /// No description provided for @listAddWishes.
  ///
  /// In de, this message translates to:
  /// **'Wünsche hinzufügen'**
  String get listAddWishes;

  /// No description provided for @listAddWishesTitle.
  ///
  /// In de, this message translates to:
  /// **'Aus den Wünschen übernehmen'**
  String get listAddWishesTitle;

  /// No description provided for @listAddNone.
  ///
  /// In de, this message translates to:
  /// **'Alle Wünsche sind schon in dieser Liste.'**
  String get listAddNone;

  /// No description provided for @listAdded.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =0{Nichts Neues hinzugefügt} =1{1 Wunsch hinzugefügt} other{{count} Wünsche hinzugefügt}}'**
  String listAdded(int count);

  /// No description provided for @listAddConfirm.
  ///
  /// In de, this message translates to:
  /// **'Hinzufügen'**
  String get listAddConfirm;

  /// No description provided for @listShare.
  ///
  /// In de, this message translates to:
  /// **'Teilen'**
  String get listShare;

  /// No description provided for @listShareTitle.
  ///
  /// In de, this message translates to:
  /// **'Liste teilen'**
  String get listShareTitle;

  /// No description provided for @listShareHint.
  ///
  /// In de, this message translates to:
  /// **'Wer den Link hat, sieht die Liste ohne App und kann Wünsche reservieren.'**
  String get listShareHint;

  /// No description provided for @listShareNoExpiry.
  ///
  /// In de, this message translates to:
  /// **'Ohne Ablauf'**
  String get listShareNoExpiry;

  /// No description provided for @listShare30.
  ///
  /// In de, this message translates to:
  /// **'30 Tage'**
  String get listShare30;

  /// No description provided for @listShare90.
  ///
  /// In de, this message translates to:
  /// **'90 Tage'**
  String get listShare90;

  /// No description provided for @listShareCreate.
  ///
  /// In de, this message translates to:
  /// **'Link erstellen'**
  String get listShareCreate;

  /// No description provided for @listShareSend.
  ///
  /// In de, this message translates to:
  /// **'Link senden'**
  String get listShareSend;

  /// No description provided for @listShareRevoke.
  ///
  /// In de, this message translates to:
  /// **'Link widerrufen'**
  String get listShareRevoke;

  /// No description provided for @listShareRevoked.
  ///
  /// In de, this message translates to:
  /// **'Link widerrufen. Der alte Link funktioniert nicht mehr.'**
  String get listShareRevoked;

  /// No description provided for @listShareActive.
  ///
  /// In de, this message translates to:
  /// **'Link aktiv'**
  String get listShareActive;

  /// No description provided for @listShareActiveUntil.
  ///
  /// In de, this message translates to:
  /// **'Link aktiv bis {date}'**
  String listShareActiveUntil(String date);

  /// No description provided for @listShareMessage.
  ///
  /// In de, this message translates to:
  /// **'Wunschliste von {name}: {link}'**
  String listShareMessage(String name, String link);

  /// No description provided for @listShareSubject.
  ///
  /// In de, this message translates to:
  /// **'Wunschliste von {name}'**
  String listShareSubject(String name);

  /// No description provided for @ownedEmptyOwn.
  ///
  /// In de, this message translates to:
  /// **'Hier steht, was du schon hast. Tipp im Feed auf „Hab ich schon“.'**
  String get ownedEmptyOwn;

  /// No description provided for @ownedEmptyOther.
  ///
  /// In de, this message translates to:
  /// **'Noch nichts eingetragen.'**
  String get ownedEmptyOther;

  /// No description provided for @savedEmpty.
  ///
  /// In de, this message translates to:
  /// **'Gespeicherte Videos siehst nur du. Tipp im Feed auf „Merken“.'**
  String get savedEmpty;

  /// No description provided for @savedAll.
  ///
  /// In de, this message translates to:
  /// **'Alle'**
  String get savedAll;

  /// No description provided for @savedRemove.
  ///
  /// In de, this message translates to:
  /// **'Nicht mehr merken'**
  String get savedRemove;

  /// No description provided for @creatorVideosEmpty.
  ///
  /// In de, this message translates to:
  /// **'Noch keine Videos.'**
  String get creatorVideosEmpty;

  /// No description provided for @childWishesTitle.
  ///
  /// In de, this message translates to:
  /// **'Wünsche von {name}'**
  String childWishesTitle(String name);

  /// No description provided for @friendsViewProfile.
  ///
  /// In de, this message translates to:
  /// **'Profil ansehen'**
  String get friendsViewProfile;

  /// No description provided for @offersAdLabel.
  ///
  /// In de, this message translates to:
  /// **'Anzeige'**
  String get offersAdLabel;

  /// No description provided for @offersStale.
  ///
  /// In de, this message translates to:
  /// **'Diese Preise sind nicht von heute. Sie werden jede Nacht neu abgerufen.'**
  String get offersStale;

  /// No description provided for @offersLastKnown.
  ///
  /// In de, this message translates to:
  /// **'Aktuelle Preise sind gerade nicht abrufbar. Du siehst den letzten bekannten Stand.'**
  String get offersLastKnown;

  /// No description provided for @offersUpdating.
  ///
  /// In de, this message translates to:
  /// **'Die Preise werden gerade aktualisiert. Schau gleich noch mal rein.'**
  String get offersUpdating;

  /// No description provided for @offersUnavailable.
  ///
  /// In de, this message translates to:
  /// **'Gerade keine Preise abrufbar. Versuch es später noch einmal.'**
  String get offersUnavailable;

  /// No description provided for @offersChanged.
  ///
  /// In de, this message translates to:
  /// **'Die Angebote haben sich geändert. Die Liste ist jetzt aktuell.'**
  String get offersChanged;

  /// No description provided for @offersUpdatedJustNow.
  ///
  /// In de, this message translates to:
  /// **'Preise gerade aktualisiert'**
  String get offersUpdatedJustNow;

  /// No description provided for @offersUpdatedMinutes.
  ///
  /// In de, this message translates to:
  /// **'Stand: vor {count} Min.'**
  String offersUpdatedMinutes(int count);

  /// No description provided for @offersUpdatedHours.
  ///
  /// In de, this message translates to:
  /// **'Stand: vor {count} Std.'**
  String offersUpdatedHours(int count);

  /// No description provided for @offersUpdatedDate.
  ///
  /// In de, this message translates to:
  /// **'Stand: {date}'**
  String offersUpdatedDate(DateTime date);

  /// No description provided for @shareMyList.
  ///
  /// In de, this message translates to:
  /// **'Wunschliste teilen'**
  String get shareMyList;

  /// No description provided for @sharedListTitle.
  ///
  /// In de, this message translates to:
  /// **'Wünsche von {name}'**
  String sharedListTitle(String name);

  /// No description provided for @sharedListGone.
  ///
  /// In de, this message translates to:
  /// **'Diese Liste gibt es nicht mehr, oder der Link ist abgelaufen.'**
  String get sharedListGone;

  /// No description provided for @sharedListToFeed.
  ///
  /// In de, this message translates to:
  /// **'Zum Feed'**
  String get sharedListToFeed;

  /// No description provided for @sharedListOwnHint.
  ///
  /// In de, this message translates to:
  /// **'Das ist deine eigene Liste. Was reserviert ist, bleibt eine Überraschung.'**
  String get sharedListOwnHint;

  /// No description provided for @loginForSharedList.
  ///
  /// In de, this message translates to:
  /// **'Jemand hat dir eine Wunschliste geschickt. Melde dich kurz an, dann siehst du alle Details und kannst etwas reservieren.'**
  String get loginForSharedList;

  /// No description provided for @navGroups.
  ///
  /// In de, this message translates to:
  /// **'Gruppen'**
  String get navGroups;

  /// No description provided for @groupsTitle.
  ///
  /// In de, this message translates to:
  /// **'Geschenkgruppen'**
  String get groupsTitle;

  /// No description provided for @groupsEmpty.
  ///
  /// In de, this message translates to:
  /// **'Noch keine Geschenkgruppe. Tippe oben auf +, um eine zu starten.'**
  String get groupsEmpty;

  /// No description provided for @groupsActive.
  ///
  /// In de, this message translates to:
  /// **'Laufend'**
  String get groupsActive;

  /// No description provided for @groupsDone.
  ///
  /// In de, this message translates to:
  /// **'Abgeschlossen'**
  String get groupsDone;

  /// No description provided for @groupsNotices.
  ///
  /// In de, this message translates to:
  /// **'Neuigkeiten'**
  String get groupsNotices;

  /// No description provided for @groupsNoticesRead.
  ///
  /// In de, this message translates to:
  /// **'Alle gelesen'**
  String get groupsNoticesRead;

  /// No description provided for @groupFor.
  ///
  /// In de, this message translates to:
  /// **'Für {name}'**
  String groupFor(String name);

  /// No description provided for @groupGiftFor.
  ///
  /// In de, this message translates to:
  /// **'Geschenk für {name}'**
  String groupGiftFor(String name);

  /// No description provided for @groupProgress.
  ///
  /// In de, this message translates to:
  /// **'{collected} von {target}'**
  String groupProgress(String collected, String target);

  /// No description provided for @groupPaidCount.
  ///
  /// In de, this message translates to:
  /// **'{paid} von {total} haben bezahlt'**
  String groupPaidCount(int paid, int total);

  /// No description provided for @groupDaysLeft.
  ///
  /// In de, this message translates to:
  /// **'{days, plural, =0{Frist endet heute} =1{Noch 1 Tag} other{Noch {days} Tage}}'**
  String groupDaysLeft(int days);

  /// No description provided for @groupDeadlineOn.
  ///
  /// In de, this message translates to:
  /// **'Frist: {date}'**
  String groupDeadlineOn(String date);

  /// No description provided for @groupStatusOpen.
  ///
  /// In de, this message translates to:
  /// **'Sammelt'**
  String get groupStatusOpen;

  /// No description provided for @groupStatusFunded.
  ///
  /// In de, this message translates to:
  /// **'Ziel erreicht'**
  String get groupStatusFunded;

  /// No description provided for @groupStatusPaidOut.
  ///
  /// In de, this message translates to:
  /// **'Ausgezahlt'**
  String get groupStatusPaidOut;

  /// No description provided for @groupStatusCompleted.
  ///
  /// In de, this message translates to:
  /// **'Gekauft'**
  String get groupStatusCompleted;

  /// No description provided for @groupStatusRefunded.
  ///
  /// In de, this message translates to:
  /// **'Erstattet'**
  String get groupStatusRefunded;

  /// No description provided for @groupStatusCancelled.
  ///
  /// In de, this message translates to:
  /// **'Abgebrochen'**
  String get groupStatusCancelled;

  /// No description provided for @groupBreakdownTitle.
  ///
  /// In de, this message translates to:
  /// **'So setzt sich das Ziel zusammen'**
  String get groupBreakdownTitle;

  /// No description provided for @groupBreakdownGift.
  ///
  /// In de, this message translates to:
  /// **'Geschenk'**
  String get groupBreakdownGift;

  /// No description provided for @groupBreakdownBuffer.
  ///
  /// In de, this message translates to:
  /// **'Puffer'**
  String get groupBreakdownBuffer;

  /// No description provided for @groupBreakdownPayoutFee.
  ///
  /// In de, this message translates to:
  /// **'Auszahlungskosten (Stripe)'**
  String get groupBreakdownPayoutFee;

  /// No description provided for @groupBreakdownTarget.
  ///
  /// In de, this message translates to:
  /// **'Zielbetrag'**
  String get groupBreakdownTarget;

  /// No description provided for @groupBreakdownHint.
  ///
  /// In de, this message translates to:
  /// **'Die Auszahlungskosten fallen an, wenn das Geld an den Organisator geht. Was übrig bleibt, wird anteilig erstattet.'**
  String get groupBreakdownHint;

  /// No description provided for @groupMyShare.
  ///
  /// In de, this message translates to:
  /// **'Dein Anteil'**
  String get groupMyShare;

  /// No description provided for @groupMyShareOpen.
  ///
  /// In de, this message translates to:
  /// **'Dein Anteil steht noch nicht fest.'**
  String get groupMyShareOpen;

  /// No description provided for @groupPay.
  ///
  /// In de, this message translates to:
  /// **'Anteil bezahlen'**
  String get groupPay;

  /// No description provided for @groupPaid.
  ///
  /// In de, this message translates to:
  /// **'Bezahlt'**
  String get groupPaid;

  /// No description provided for @groupProcessing.
  ///
  /// In de, this message translates to:
  /// **'Lastschrift läuft'**
  String get groupProcessing;

  /// No description provided for @groupRefundedMine.
  ///
  /// In de, this message translates to:
  /// **'{amount} an dich erstattet'**
  String groupRefundedMine(String amount);

  /// No description provided for @groupMembers.
  ///
  /// In de, this message translates to:
  /// **'Mitglieder'**
  String get groupMembers;

  /// No description provided for @groupMemberGuest.
  ///
  /// In de, this message translates to:
  /// **'Gast'**
  String get groupMemberGuest;

  /// No description provided for @groupMemberOrganizer.
  ///
  /// In de, this message translates to:
  /// **'Organisator'**
  String get groupMemberOrganizer;

  /// No description provided for @groupMemberMe.
  ///
  /// In de, this message translates to:
  /// **'Du'**
  String get groupMemberMe;

  /// No description provided for @groupInvite.
  ///
  /// In de, this message translates to:
  /// **'Einladen'**
  String get groupInvite;

  /// No description provided for @groupInviteLink.
  ///
  /// In de, this message translates to:
  /// **'Link teilen'**
  String get groupInviteLink;

  /// No description provided for @groupInviteFriends.
  ///
  /// In de, this message translates to:
  /// **'Freunde hinzufügen'**
  String get groupInviteFriends;

  /// No description provided for @groupInviteText.
  ///
  /// In de, this message translates to:
  /// **'Wir legen zusammen für ein Geschenk für {name}. Mach mit: {link}'**
  String groupInviteText(String name, String link);

  /// No description provided for @groupInviteHint.
  ///
  /// In de, this message translates to:
  /// **'Schick den Link nicht an {name} – es soll eine Überraschung bleiben.'**
  String groupInviteHint(String name);

  /// No description provided for @groupFriendsTitle.
  ///
  /// In de, this message translates to:
  /// **'Freunde hinzufügen'**
  String get groupFriendsTitle;

  /// No description provided for @groupFriendsEmpty.
  ///
  /// In de, this message translates to:
  /// **'Alle deine Freunde sind schon dabei.'**
  String get groupFriendsEmpty;

  /// No description provided for @groupFriendsAdd.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Person hinzufügen} other{{count} Personen hinzufügen}}'**
  String groupFriendsAdd(int count);

  /// No description provided for @groupFriendsAdded.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =0{Niemand neu hinzugefügt.} =1{1 Person hinzugefügt.} other{{count} Personen hinzugefügt.}}'**
  String groupFriendsAdded(int count);

  /// No description provided for @groupOrganizerTools.
  ///
  /// In de, this message translates to:
  /// **'Für dich als Organisator'**
  String get groupOrganizerTools;

  /// No description provided for @groupEdit.
  ///
  /// In de, this message translates to:
  /// **'Ziel und Frist ändern'**
  String get groupEdit;

  /// No description provided for @groupEditHint.
  ///
  /// In de, this message translates to:
  /// **'Du kannst das Ziel senken und mit dem gesammelten Geld kaufen. Bereits gezahlte Anteile bleiben, wie sie sind.'**
  String get groupEditHint;

  /// No description provided for @groupSplit.
  ///
  /// In de, this message translates to:
  /// **'Aufteilung'**
  String get groupSplit;

  /// No description provided for @groupSplitEqual.
  ///
  /// In de, this message translates to:
  /// **'Gleichmäßig'**
  String get groupSplitEqual;

  /// No description provided for @groupSplitCustom.
  ///
  /// In de, this message translates to:
  /// **'Frei festlegen'**
  String get groupSplitCustom;

  /// No description provided for @groupSplitSum.
  ///
  /// In de, this message translates to:
  /// **'Summe {sum} · Ziel {target}'**
  String groupSplitSum(String sum, String target);

  /// No description provided for @groupSplitMismatch.
  ///
  /// In de, this message translates to:
  /// **'Die Anteile müssen zusammen genau das Ziel ergeben.'**
  String get groupSplitMismatch;

  /// No description provided for @groupNudge.
  ///
  /// In de, this message translates to:
  /// **'Erinnern'**
  String get groupNudge;

  /// No description provided for @groupNudged.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =0{Gerade erst erinnert – versuch es später nochmal.} =1{1 Person erinnert.} other{{count} Personen erinnert.}}'**
  String groupNudged(int count);

  /// No description provided for @groupTransfer.
  ///
  /// In de, this message translates to:
  /// **'Organisator übergeben'**
  String get groupTransfer;

  /// No description provided for @groupTransferConfirm.
  ///
  /// In de, this message translates to:
  /// **'{name} wird Organisator und bekommt die Auszahlung. Fortfahren?'**
  String groupTransferConfirm(String name);

  /// No description provided for @groupTransferDone.
  ///
  /// In de, this message translates to:
  /// **'{name} ist jetzt Organisator.'**
  String groupTransferDone(String name);

  /// No description provided for @groupCancel.
  ///
  /// In de, this message translates to:
  /// **'Gruppe abbrechen'**
  String get groupCancel;

  /// No description provided for @groupCancelConfirm.
  ///
  /// In de, this message translates to:
  /// **'Die Gruppe wird beendet und alle bekommen ihr Geld zurück. Wirklich abbrechen?'**
  String get groupCancelConfirm;

  /// No description provided for @groupCancelled.
  ///
  /// In de, this message translates to:
  /// **'Gruppe abgebrochen. Das Geld wird erstattet.'**
  String get groupCancelled;

  /// No description provided for @groupLeave.
  ///
  /// In de, this message translates to:
  /// **'Gruppe verlassen'**
  String get groupLeave;

  /// No description provided for @groupLeaveConfirm.
  ///
  /// In de, this message translates to:
  /// **'Du verlässt die Gruppe. Die anderen Anteile werden neu verteilt.'**
  String get groupLeaveConfirm;

  /// No description provided for @groupLeft.
  ///
  /// In de, this message translates to:
  /// **'Du hast die Gruppe verlassen.'**
  String get groupLeft;

  /// No description provided for @groupPayoutTitle.
  ///
  /// In de, this message translates to:
  /// **'Auszahlung'**
  String get groupPayoutTitle;

  /// No description provided for @groupPayoutAccountNone.
  ///
  /// In de, this message translates to:
  /// **'Für die Auszahlung brauchst du ein Auszahlungskonto. Stripe prüft dafür einmal deine Identität.'**
  String get groupPayoutAccountNone;

  /// No description provided for @groupPayoutAccountPending.
  ///
  /// In de, this message translates to:
  /// **'Stripe prüft gerade deine Angaben.'**
  String get groupPayoutAccountPending;

  /// No description provided for @groupPayoutAccountRestricted.
  ///
  /// In de, this message translates to:
  /// **'Stripe braucht noch Angaben von dir.'**
  String get groupPayoutAccountRestricted;

  /// No description provided for @groupPayoutAccountVerified.
  ///
  /// In de, this message translates to:
  /// **'Auszahlungskonto geprüft.'**
  String get groupPayoutAccountVerified;

  /// No description provided for @groupConnect.
  ///
  /// In de, this message translates to:
  /// **'Auszahlungskonto einrichten'**
  String get groupConnect;

  /// No description provided for @groupConnectContinue.
  ///
  /// In de, this message translates to:
  /// **'Angaben vervollständigen'**
  String get groupConnectContinue;

  /// No description provided for @groupPayout.
  ///
  /// In de, this message translates to:
  /// **'Geld auszahlen'**
  String get groupPayout;

  /// No description provided for @groupPayoutWaiting.
  ///
  /// In de, this message translates to:
  /// **'Ausgezahlt wird, sobald das Ziel erreicht ist oder du es auf den gesammelten Betrag senkst.'**
  String get groupPayoutWaiting;

  /// No description provided for @groupPayoutKeepTitle.
  ///
  /// In de, this message translates to:
  /// **'Was passiert mit dem Puffer?'**
  String get groupPayoutKeepTitle;

  /// No description provided for @groupPayoutKeepBuffer.
  ///
  /// In de, this message translates to:
  /// **'Puffer mit auszahlen'**
  String get groupPayoutKeepBuffer;

  /// No description provided for @groupPayoutRefundBuffer.
  ///
  /// In de, this message translates to:
  /// **'Puffer erstatten'**
  String get groupPayoutRefundBuffer;

  /// No description provided for @groupPayoutKeepHint.
  ///
  /// In de, this message translates to:
  /// **'Erstattet wird anteilig an alle, die gezahlt haben.'**
  String get groupPayoutKeepHint;

  /// No description provided for @groupPayoutDone.
  ///
  /// In de, this message translates to:
  /// **'Auszahlung angestoßen. Das Geld ist in 1–3 Werktagen auf deinem Konto.'**
  String get groupPayoutDone;

  /// No description provided for @groupPayoutPending.
  ///
  /// In de, this message translates to:
  /// **'Auszahlung läuft.'**
  String get groupPayoutPending;

  /// No description provided for @groupReceipt.
  ///
  /// In de, this message translates to:
  /// **'Beleg hochladen'**
  String get groupReceipt;

  /// No description provided for @groupReceiptHint.
  ///
  /// In de, this message translates to:
  /// **'Lade den Kaufbeleg hoch, damit alle sehen, dass das Geschenk gekauft ist.'**
  String get groupReceiptHint;

  /// No description provided for @groupReceiptCamera.
  ///
  /// In de, this message translates to:
  /// **'Foto machen'**
  String get groupReceiptCamera;

  /// No description provided for @groupReceiptGallery.
  ///
  /// In de, this message translates to:
  /// **'Aus der Galerie'**
  String get groupReceiptGallery;

  /// No description provided for @groupReceiptDone.
  ///
  /// In de, this message translates to:
  /// **'Beleg gespeichert. Danke!'**
  String get groupReceiptDone;

  /// No description provided for @groupReceiptShow.
  ///
  /// In de, this message translates to:
  /// **'Beleg ansehen'**
  String get groupReceiptShow;

  /// No description provided for @groupClosedRefunded.
  ///
  /// In de, this message translates to:
  /// **'Das Ziel wurde bis zur Frist nicht erreicht. Alle bekommen ihr Geld zurück.'**
  String get groupClosedRefunded;

  /// No description provided for @groupClosedCancelled.
  ///
  /// In de, this message translates to:
  /// **'Die Gruppe wurde abgebrochen. Alle bekommen ihr Geld zurück.'**
  String get groupClosedCancelled;

  /// No description provided for @groupClosedCompleted.
  ///
  /// In de, this message translates to:
  /// **'Das Geschenk ist gekauft.'**
  String get groupClosedCompleted;

  /// No description provided for @groupClosedPaidOut.
  ///
  /// In de, this message translates to:
  /// **'Das Geld ist an {name} ausgezahlt. Jetzt fehlt nur noch der Beleg.'**
  String groupClosedPaidOut(String name);

  /// No description provided for @groupFundedHint.
  ///
  /// In de, this message translates to:
  /// **'Ziel erreicht! {name} kann jetzt auszahlen und kaufen.'**
  String groupFundedHint(String name);

  /// No description provided for @startGroupTitle.
  ///
  /// In de, this message translates to:
  /// **'Geschenkgruppe starten'**
  String get startGroupTitle;

  /// No description provided for @startGroupIntro.
  ///
  /// In de, this message translates to:
  /// **'Ihr legt zusammen für „{title}“. Du bist Organisator: Das Geld geht am Ende an dich, du kaufst das Geschenk.'**
  String startGroupIntro(String title);

  /// No description provided for @startGroupGiftLabel.
  ///
  /// In de, this message translates to:
  /// **'Preis des Geschenks'**
  String get startGroupGiftLabel;

  /// No description provided for @startGroupBufferLabel.
  ///
  /// In de, this message translates to:
  /// **'Puffer (optional)'**
  String get startGroupBufferLabel;

  /// No description provided for @startGroupBufferHint.
  ///
  /// In de, this message translates to:
  /// **'Für Versand oder Preisschwankungen. Was übrig bleibt, wird erstattet.'**
  String get startGroupBufferHint;

  /// No description provided for @startGroupDeadline.
  ///
  /// In de, this message translates to:
  /// **'Frist'**
  String get startGroupDeadline;

  /// No description provided for @startGroupAmountInvalid.
  ///
  /// In de, this message translates to:
  /// **'Bitte gib einen Betrag ein, z. B. 49,99.'**
  String get startGroupAmountInvalid;

  /// No description provided for @startGroupPerPerson.
  ///
  /// In de, this message translates to:
  /// **'Ziel {target} · allein {per}, wird mit jedem Mitglied weniger'**
  String startGroupPerPerson(String target, String per);

  /// No description provided for @startGroupCreate.
  ///
  /// In de, this message translates to:
  /// **'Gruppe starten'**
  String get startGroupCreate;

  /// No description provided for @startGroupCreated.
  ///
  /// In de, this message translates to:
  /// **'Gruppe gestartet. Lade jetzt andere ein.'**
  String get startGroupCreated;

  /// No description provided for @payTitle.
  ///
  /// In de, this message translates to:
  /// **'Anteil bezahlen'**
  String get payTitle;

  /// No description provided for @payShare.
  ///
  /// In de, this message translates to:
  /// **'Anteil'**
  String get payShare;

  /// No description provided for @payFee.
  ///
  /// In de, this message translates to:
  /// **'Servicegebühr'**
  String get payFee;

  /// No description provided for @payTotal.
  ///
  /// In de, this message translates to:
  /// **'Gesamt'**
  String get payTotal;

  /// No description provided for @payFeeHint.
  ///
  /// In de, this message translates to:
  /// **'Die Servicegebühr ist genau das, was Stripe für die Zahlungsart berechnet. Wishlo verdient daran nichts.'**
  String get payFeeHint;

  /// No description provided for @payMethodCard.
  ///
  /// In de, this message translates to:
  /// **'Karte, Apple Pay, Google Pay'**
  String get payMethodCard;

  /// No description provided for @payMethodSepa.
  ///
  /// In de, this message translates to:
  /// **'SEPA-Lastschrift'**
  String get payMethodSepa;

  /// No description provided for @payMethodSepaHint.
  ///
  /// In de, this message translates to:
  /// **'Dauert ein paar Tage, bis das Geld da ist.'**
  String get payMethodSepaHint;

  /// No description provided for @payContinue.
  ///
  /// In de, this message translates to:
  /// **'Weiter zu Stripe'**
  String get payContinue;

  /// No description provided for @payOpened.
  ///
  /// In de, this message translates to:
  /// **'Zahlung geöffnet. Der Fortschritt aktualisiert sich von selbst.'**
  String get payOpened;

  /// No description provided for @joinGroupTitle.
  ///
  /// In de, this message translates to:
  /// **'Einladung'**
  String get joinGroupTitle;

  /// No description provided for @joinGroupIntro.
  ///
  /// In de, this message translates to:
  /// **'{organizer} sammelt für ein Geschenk für {name}.'**
  String joinGroupIntro(String organizer, String name);

  /// No description provided for @joinGroupMembers.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Person ist dabei} other{{count} Personen sind dabei}}'**
  String joinGroupMembers(int count);

  /// No description provided for @joinGroupJoin.
  ///
  /// In de, this message translates to:
  /// **'Mitmachen'**
  String get joinGroupJoin;

  /// No description provided for @joinGroupOpen.
  ///
  /// In de, this message translates to:
  /// **'Zur Gruppe'**
  String get joinGroupOpen;

  /// No description provided for @joinGroupGone.
  ///
  /// In de, this message translates to:
  /// **'Diese Einladung gilt nicht mehr.'**
  String get joinGroupGone;

  /// No description provided for @joinGroupClosed.
  ///
  /// In de, this message translates to:
  /// **'Die Gruppe sammelt nicht mehr.'**
  String get joinGroupClosed;

  /// No description provided for @joinGroupFull.
  ///
  /// In de, this message translates to:
  /// **'Die Gruppe ist voll.'**
  String get joinGroupFull;

  /// No description provided for @loginForGroup.
  ///
  /// In de, this message translates to:
  /// **'Du wurdest zu einer Geschenkgruppe eingeladen. Melde dich kurz an, dann kannst du mitmachen.'**
  String get loginForGroup;

  /// No description provided for @wishStatusGroup.
  ///
  /// In de, this message translates to:
  /// **'Gruppe sammelt'**
  String get wishStatusGroup;

  /// No description provided for @wishGroupJoin.
  ///
  /// In de, this message translates to:
  /// **'Bei der Gruppe mitmachen'**
  String get wishGroupJoin;

  /// No description provided for @wishGroupOpen.
  ///
  /// In de, this message translates to:
  /// **'Zur Gruppe'**
  String get wishGroupOpen;

  /// No description provided for @noticeInvite.
  ///
  /// In de, this message translates to:
  /// **'{by} hat dich zu „{title}“ eingeladen.'**
  String noticeInvite(String by, String title);

  /// No description provided for @noticeReminder.
  ///
  /// In de, this message translates to:
  /// **'Dein Anteil für „{title}“ ist noch offen.'**
  String noticeReminder(String title);

  /// No description provided for @noticeNudge.
  ///
  /// In de, this message translates to:
  /// **'{by} erinnert dich an deinen Anteil für „{title}“.'**
  String noticeNudge(String by, String title);

  /// No description provided for @noticeDeadline.
  ///
  /// In de, this message translates to:
  /// **'Morgen endet die Frist für „{title}“.'**
  String noticeDeadline(String title);

  /// No description provided for @noticeFunded.
  ///
  /// In de, this message translates to:
  /// **'„{title}“ hat das Ziel erreicht.'**
  String noticeFunded(String title);

  /// No description provided for @noticeOrganizer.
  ///
  /// In de, this message translates to:
  /// **'Du bist jetzt Organisator von „{title}“.'**
  String noticeOrganizer(String title);

  /// No description provided for @noticePaidOut.
  ///
  /// In de, this message translates to:
  /// **'Das Geld für „{title}“ ist ausgezahlt.'**
  String noticePaidOut(String title);

  /// No description provided for @noticeCompleted.
  ///
  /// In de, this message translates to:
  /// **'„{title}“ ist gekauft.'**
  String noticeCompleted(String title);

  /// No description provided for @noticeClosed.
  ///
  /// In de, this message translates to:
  /// **'„{title}“ ist beendet, dein Geld wird erstattet.'**
  String noticeClosed(String title);

  /// No description provided for @noticeGeneric.
  ///
  /// In de, this message translates to:
  /// **'Neues zu „{title}“'**
  String noticeGeneric(String title);

  /// No description provided for @noticeUntitled.
  ///
  /// In de, this message translates to:
  /// **'eure Gruppe'**
  String get noticeUntitled;

  /// No description provided for @navChats.
  ///
  /// In de, this message translates to:
  /// **'Chats'**
  String get navChats;

  /// No description provided for @chatsTitle.
  ///
  /// In de, this message translates to:
  /// **'Chats'**
  String get chatsTitle;

  /// No description provided for @chatsEmpty.
  ///
  /// In de, this message translates to:
  /// **'Noch keine Chats. Schreib einer Freundin oder einem Freund – oder plant zusammen ein Geschenk.'**
  String get chatsEmpty;

  /// No description provided for @chatsRequests.
  ///
  /// In de, this message translates to:
  /// **'Nachrichtenanfragen'**
  String get chatsRequests;

  /// No description provided for @chatsNew.
  ///
  /// In de, this message translates to:
  /// **'Neuer Chat'**
  String get chatsNew;

  /// No description provided for @chatKidsNoChat.
  ///
  /// In de, this message translates to:
  /// **'Kinderprofile haben keinen Chat. Wechsle oben zu deinem Profil, um zu schreiben.'**
  String get chatKidsNoChat;

  /// No description provided for @chatGroupFallback.
  ///
  /// In de, this message translates to:
  /// **'Gruppenchat'**
  String get chatGroupFallback;

  /// No description provided for @chatGiftFor.
  ///
  /// In de, this message translates to:
  /// **'Geschenk für {name}'**
  String chatGiftFor(String name);

  /// No description provided for @chatMembers.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Person} other{{count} Personen}}'**
  String chatMembers(int count);

  /// No description provided for @chatTyping.
  ///
  /// In de, this message translates to:
  /// **'{name} schreibt …'**
  String chatTyping(String name);

  /// No description provided for @chatTypingMany.
  ///
  /// In de, this message translates to:
  /// **'Mehrere schreiben …'**
  String get chatTypingMany;

  /// No description provided for @chatYou.
  ///
  /// In de, this message translates to:
  /// **'Du'**
  String get chatYou;

  /// No description provided for @chatPreviewImage.
  ///
  /// In de, this message translates to:
  /// **'📷 Foto'**
  String get chatPreviewImage;

  /// No description provided for @chatPreviewVideo.
  ///
  /// In de, this message translates to:
  /// **'🎬 Video'**
  String get chatPreviewVideo;

  /// No description provided for @chatPreviewSharedVideo.
  ///
  /// In de, this message translates to:
  /// **'🎞️ Video aus dem Feed'**
  String get chatPreviewSharedVideo;

  /// No description provided for @chatPreviewSharedProduct.
  ///
  /// In de, this message translates to:
  /// **'🎁 Produkt'**
  String get chatPreviewSharedProduct;

  /// No description provided for @chatPreviewDeleted.
  ///
  /// In de, this message translates to:
  /// **'Nachricht gelöscht'**
  String get chatPreviewDeleted;

  /// No description provided for @chatPreviewSender.
  ///
  /// In de, this message translates to:
  /// **'{name}: {text}'**
  String chatPreviewSender(String name, String text);

  /// No description provided for @chatNoMessages.
  ///
  /// In de, this message translates to:
  /// **'Noch keine Nachrichten. Sag hallo!'**
  String get chatNoMessages;

  /// No description provided for @chatInputHint.
  ///
  /// In de, this message translates to:
  /// **'Nachricht'**
  String get chatInputHint;

  /// No description provided for @chatSend.
  ///
  /// In de, this message translates to:
  /// **'Senden'**
  String get chatSend;

  /// No description provided for @chatAttach.
  ///
  /// In de, this message translates to:
  /// **'Anhängen'**
  String get chatAttach;

  /// No description provided for @chatAttachPhoto.
  ///
  /// In de, this message translates to:
  /// **'Foto aus der Galerie'**
  String get chatAttachPhoto;

  /// No description provided for @chatAttachVideo.
  ///
  /// In de, this message translates to:
  /// **'Video aus der Galerie (max. 2 Min.)'**
  String get chatAttachVideo;

  /// No description provided for @chatAttachCamera.
  ///
  /// In de, this message translates to:
  /// **'Foto aufnehmen'**
  String get chatAttachCamera;

  /// No description provided for @chatVideoTooLong.
  ///
  /// In de, this message translates to:
  /// **'Das Video ist länger als 2 Minuten. Kürze es bitte vorher.'**
  String get chatVideoTooLong;

  /// No description provided for @chatFileTooLarge.
  ///
  /// In de, this message translates to:
  /// **'Die Datei ist zu groß.'**
  String get chatFileTooLarge;

  /// No description provided for @chatRead.
  ///
  /// In de, this message translates to:
  /// **'Gelesen'**
  String get chatRead;

  /// No description provided for @chatReadBy.
  ///
  /// In de, this message translates to:
  /// **'Gelesen von {count}'**
  String chatReadBy(int count);

  /// No description provided for @chatSending.
  ///
  /// In de, this message translates to:
  /// **'Wird gesendet …'**
  String get chatSending;

  /// No description provided for @chatFailed.
  ///
  /// In de, this message translates to:
  /// **'Nicht gesendet – tippen zum Wiederholen'**
  String get chatFailed;

  /// No description provided for @chatRetry.
  ///
  /// In de, this message translates to:
  /// **'Erneut senden'**
  String get chatRetry;

  /// No description provided for @chatDiscard.
  ///
  /// In de, this message translates to:
  /// **'Verwerfen'**
  String get chatDiscard;

  /// No description provided for @chatDeleted.
  ///
  /// In de, this message translates to:
  /// **'Diese Nachricht wurde gelöscht.'**
  String get chatDeleted;

  /// No description provided for @chatCopy.
  ///
  /// In de, this message translates to:
  /// **'Kopieren'**
  String get chatCopy;

  /// No description provided for @chatCopied.
  ///
  /// In de, this message translates to:
  /// **'Kopiert'**
  String get chatCopied;

  /// No description provided for @chatDelete.
  ///
  /// In de, this message translates to:
  /// **'Für alle löschen'**
  String get chatDelete;

  /// No description provided for @chatDeleteConfirm.
  ///
  /// In de, this message translates to:
  /// **'Die Nachricht wird für alle gelöscht.'**
  String get chatDeleteConfirm;

  /// No description provided for @chatDeleteTooLate.
  ///
  /// In de, this message translates to:
  /// **'Nachrichten lassen sich nur in der ersten Stunde löschen.'**
  String get chatDeleteTooLate;

  /// No description provided for @chatReportMessage.
  ///
  /// In de, this message translates to:
  /// **'Nachricht melden'**
  String get chatReportMessage;

  /// No description provided for @chatReportProfile.
  ///
  /// In de, this message translates to:
  /// **'Person melden'**
  String get chatReportProfile;

  /// No description provided for @chatReportThanks.
  ///
  /// In de, this message translates to:
  /// **'Danke! Wir sehen uns das an.'**
  String get chatReportThanks;

  /// No description provided for @chatMute.
  ///
  /// In de, this message translates to:
  /// **'Stummschalten'**
  String get chatMute;

  /// No description provided for @chatUnmute.
  ///
  /// In de, this message translates to:
  /// **'Stummschaltung aufheben'**
  String get chatUnmute;

  /// No description provided for @chatMuted.
  ///
  /// In de, this message translates to:
  /// **'Stummgeschaltet'**
  String get chatMuted;

  /// No description provided for @chatBlock.
  ///
  /// In de, this message translates to:
  /// **'Blockieren'**
  String get chatBlock;

  /// No description provided for @chatBlockConfirm.
  ///
  /// In de, this message translates to:
  /// **'{name} blockieren? Ihr seid dann keine Freunde mehr und könnt euch nicht mehr schreiben.'**
  String chatBlockConfirm(String name);

  /// No description provided for @chatBlockedDone.
  ///
  /// In de, this message translates to:
  /// **'{name} ist blockiert.'**
  String chatBlockedDone(String name);

  /// No description provided for @chatUnblock.
  ///
  /// In de, this message translates to:
  /// **'Blockierung aufheben'**
  String get chatUnblock;

  /// No description provided for @chatBlockedByMe.
  ///
  /// In de, this message translates to:
  /// **'Du hast {name} blockiert.'**
  String chatBlockedByMe(String name);

  /// No description provided for @chatBlockedOther.
  ///
  /// In de, this message translates to:
  /// **'Du kannst in diesem Chat nicht mehr schreiben.'**
  String get chatBlockedOther;

  /// No description provided for @chatRename.
  ///
  /// In de, this message translates to:
  /// **'Umbenennen'**
  String get chatRename;

  /// No description provided for @chatRenameTitle.
  ///
  /// In de, this message translates to:
  /// **'Name des Chats'**
  String get chatRenameTitle;

  /// No description provided for @chatAddMembers.
  ///
  /// In de, this message translates to:
  /// **'Leute hinzufügen'**
  String get chatAddMembers;

  /// No description provided for @chatMembersAdded.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =0{Niemand hinzugefügt} =1{1 Person hinzugefügt} other{{count} Personen hinzugefügt}}'**
  String chatMembersAdded(int count);

  /// No description provided for @chatShowMembers.
  ///
  /// In de, this message translates to:
  /// **'Mitglieder'**
  String get chatShowMembers;

  /// No description provided for @chatLeave.
  ///
  /// In de, this message translates to:
  /// **'Chat verlassen'**
  String get chatLeave;

  /// No description provided for @chatLeaveDirect.
  ///
  /// In de, this message translates to:
  /// **'Chat ausblenden'**
  String get chatLeaveDirect;

  /// No description provided for @chatLeaveConfirm.
  ///
  /// In de, this message translates to:
  /// **'Du siehst diesen Chat danach nicht mehr.'**
  String get chatLeaveConfirm;

  /// No description provided for @chatOpenGroup.
  ///
  /// In de, this message translates to:
  /// **'Zur Gruppe'**
  String get chatOpenGroup;

  /// No description provided for @chatGiftSecret.
  ///
  /// In de, this message translates to:
  /// **'Geheim: {name} sieht diesen Chat nicht.'**
  String chatGiftSecret(String name);

  /// No description provided for @chatRequestIncoming.
  ///
  /// In de, this message translates to:
  /// **'{name} möchte dir schreiben. {name} sieht erst, ob du gelesen hast, wenn du annimmst.'**
  String chatRequestIncoming(String name);

  /// No description provided for @chatRequestAccept.
  ///
  /// In de, this message translates to:
  /// **'Annehmen'**
  String get chatRequestAccept;

  /// No description provided for @chatRequestDecline.
  ///
  /// In de, this message translates to:
  /// **'Ablehnen'**
  String get chatRequestDecline;

  /// No description provided for @chatRequestOutgoing.
  ///
  /// In de, this message translates to:
  /// **'Anfrage gesendet. Bis {name} antwortet, kannst du {count, plural, =0{keine Nachricht} =1{noch 1 Nachricht} other{noch {count} Nachrichten}} schicken.'**
  String chatRequestOutgoing(String name, int count);

  /// No description provided for @chatRequestBadge.
  ///
  /// In de, this message translates to:
  /// **'Anfrage'**
  String get chatRequestBadge;

  /// No description provided for @chatGone.
  ///
  /// In de, this message translates to:
  /// **'Diesen Chat gibt es nicht mehr.'**
  String get chatGone;

  /// No description provided for @chatNewTitle.
  ///
  /// In de, this message translates to:
  /// **'Neuer Chat'**
  String get chatNewTitle;

  /// No description provided for @chatNewHint.
  ///
  /// In de, this message translates to:
  /// **'Wähle eine Person für einen Einzelchat oder mehrere für eine Gruppe.'**
  String get chatNewHint;

  /// No description provided for @chatNewNoFriends.
  ///
  /// In de, this message translates to:
  /// **'Du hast noch keine Freunde in Wishlo. Füge zuerst Freunde hinzu.'**
  String get chatNewNoFriends;

  /// No description provided for @chatNewGroupName.
  ///
  /// In de, this message translates to:
  /// **'Name der Gruppe'**
  String get chatNewGroupName;

  /// No description provided for @chatNewStart.
  ///
  /// In de, this message translates to:
  /// **'Chat starten'**
  String get chatNewStart;

  /// No description provided for @chatNewStartGroup.
  ///
  /// In de, this message translates to:
  /// **'Gruppe erstellen'**
  String get chatNewStartGroup;

  /// No description provided for @chatMessageButton.
  ///
  /// In de, this message translates to:
  /// **'Nachricht'**
  String get chatMessageButton;

  /// No description provided for @chatShareTitle.
  ///
  /// In de, this message translates to:
  /// **'In einen Chat senden'**
  String get chatShareTitle;

  /// No description provided for @chatShareSent.
  ///
  /// In de, this message translates to:
  /// **'An {name} gesendet'**
  String chatShareSent(String name);

  /// No description provided for @chatShareNone.
  ///
  /// In de, this message translates to:
  /// **'Noch keine Chats zum Senden.'**
  String get chatShareNone;

  /// No description provided for @shareChooseTitle.
  ///
  /// In de, this message translates to:
  /// **'Teilen'**
  String get shareChooseTitle;

  /// No description provided for @shareToChat.
  ///
  /// In de, this message translates to:
  /// **'In einen Chat senden'**
  String get shareToChat;

  /// No description provided for @shareElsewhere.
  ///
  /// In de, this message translates to:
  /// **'Woanders teilen'**
  String get shareElsewhere;

  /// No description provided for @chatProductPriceFrom.
  ///
  /// In de, this message translates to:
  /// **'ab {price}'**
  String chatProductPriceFrom(String price);

  /// No description provided for @chatCompare.
  ///
  /// In de, this message translates to:
  /// **'Preise vergleichen'**
  String get chatCompare;

  /// No description provided for @chatWatchVideo.
  ///
  /// In de, this message translates to:
  /// **'Ansehen'**
  String get chatWatchVideo;

  /// No description provided for @chatVideoUnavailable.
  ///
  /// In de, this message translates to:
  /// **'Dieses Video ist nicht mehr verfügbar.'**
  String get chatVideoUnavailable;

  /// No description provided for @chatMediaError.
  ///
  /// In de, this message translates to:
  /// **'Konnte nicht geladen werden'**
  String get chatMediaError;

  /// No description provided for @groupChat.
  ///
  /// In de, this message translates to:
  /// **'Chat'**
  String get groupChat;

  /// No description provided for @settingsTitle.
  ///
  /// In de, this message translates to:
  /// **'Einstellungen'**
  String get settingsTitle;

  /// No description provided for @settingsBlocked.
  ///
  /// In de, this message translates to:
  /// **'Blockierte Personen'**
  String get settingsBlocked;

  /// No description provided for @settingsBlockedEmpty.
  ///
  /// In de, this message translates to:
  /// **'Du hast niemanden blockiert.'**
  String get settingsBlockedEmpty;

  /// No description provided for @settingsPrivacySection.
  ///
  /// In de, this message translates to:
  /// **'Daten und Privatsphäre'**
  String get settingsPrivacySection;

  /// No description provided for @settingsAccountSection.
  ///
  /// In de, this message translates to:
  /// **'Konto'**
  String get settingsAccountSection;

  /// No description provided for @settingsAnalytics.
  ///
  /// In de, this message translates to:
  /// **'Nutzung anonym auswerten'**
  String get settingsAnalytics;

  /// No description provided for @settingsAnalyticsHint.
  ///
  /// In de, this message translates to:
  /// **'Hilft uns zu verstehen, was in Wishlo gut funktioniert. Ohne Namen oder Inhalte.'**
  String get settingsAnalyticsHint;

  /// No description provided for @settingsExport.
  ///
  /// In de, this message translates to:
  /// **'Meine Daten exportieren'**
  String get settingsExport;

  /// No description provided for @settingsExportHint.
  ///
  /// In de, this message translates to:
  /// **'Alles, was du angelegt hast, als Datei (JSON).'**
  String get settingsExportHint;

  /// No description provided for @settingsExportSubject.
  ///
  /// In de, this message translates to:
  /// **'Meine Wishlo-Daten'**
  String get settingsExportSubject;

  /// No description provided for @settingsModeration.
  ///
  /// In de, this message translates to:
  /// **'Hinweise der Moderation'**
  String get settingsModeration;

  /// No description provided for @settingsDeleteAccount.
  ///
  /// In de, this message translates to:
  /// **'Konto löschen'**
  String get settingsDeleteAccount;

  /// No description provided for @analyticsConsentTitle.
  ///
  /// In de, this message translates to:
  /// **'Dürfen wir mitzählen?'**
  String get analyticsConsentTitle;

  /// No description provided for @analyticsConsentBody.
  ///
  /// In de, this message translates to:
  /// **'Wir möchten anonym zählen, welche Funktionen genutzt werden – zum Beispiel wie oft Videos geliked oder Listen geteilt werden. Keine Namen, keine Inhalte. Du kannst das jederzeit in den Einstellungen ändern.'**
  String get analyticsConsentBody;

  /// No description provided for @analyticsConsentYes.
  ///
  /// In de, this message translates to:
  /// **'Ja, gern'**
  String get analyticsConsentYes;

  /// No description provided for @analyticsConsentNo.
  ///
  /// In de, this message translates to:
  /// **'Nein, danke'**
  String get analyticsConsentNo;

  /// No description provided for @deleteTitle.
  ///
  /// In de, this message translates to:
  /// **'Konto löschen'**
  String get deleteTitle;

  /// No description provided for @deleteIntro.
  ///
  /// In de, this message translates to:
  /// **'Das wird endgültig gelöscht:'**
  String get deleteIntro;

  /// No description provided for @deleteItemProfile.
  ///
  /// In de, this message translates to:
  /// **'Dein Profil, deine Freundschaften und Wunschlisten'**
  String get deleteItemProfile;

  /// No description provided for @deleteItemKids.
  ///
  /// In de, this message translates to:
  /// **'Kinderprofile – außer ein zweites Elternteil verwaltet sie mit, dann übernimmt es'**
  String get deleteItemKids;

  /// No description provided for @deleteItemContent.
  ///
  /// In de, this message translates to:
  /// **'Deine Videos, Kommentare, Reaktionen und gespeicherten Videos'**
  String get deleteItemContent;

  /// No description provided for @deleteItemChats.
  ///
  /// In de, this message translates to:
  /// **'Deine Chat-Nachrichten (für alle geleert) samt Fotos und Videos'**
  String get deleteItemChats;

  /// No description provided for @deleteKept.
  ///
  /// In de, this message translates to:
  /// **'Zahlungen in Geschenkgruppen bleiben für die Abrechnung erhalten, ohne Bezug zu deinem Konto.'**
  String get deleteKept;

  /// No description provided for @deleteExportFirst.
  ///
  /// In de, this message translates to:
  /// **'Tipp: Exportiere vorher deine Daten.'**
  String get deleteExportFirst;

  /// No description provided for @deleteConfirmWord.
  ///
  /// In de, this message translates to:
  /// **'LÖSCHEN'**
  String get deleteConfirmWord;

  /// No description provided for @deleteConfirmLabel.
  ///
  /// In de, this message translates to:
  /// **'Zur Bestätigung {word} eingeben'**
  String deleteConfirmLabel(String word);

  /// No description provided for @deleteButton.
  ///
  /// In de, this message translates to:
  /// **'Konto endgültig löschen'**
  String get deleteButton;

  /// No description provided for @deleteBlockedTitle.
  ///
  /// In de, this message translates to:
  /// **'Erst diese Gruppen abschließen'**
  String get deleteBlockedTitle;

  /// No description provided for @deleteBlockedBody.
  ///
  /// In de, this message translates to:
  /// **'Du organisierst Geschenkgruppen, in denen schon Geld liegt. Übertrage die Organisation an jemand anderen oder brich die Gruppe ab – dann bekommen alle ihr Geld zurück. Danach kannst du dein Konto löschen.'**
  String get deleteBlockedBody;

  /// No description provided for @deleteBlockerMoney.
  ///
  /// In de, this message translates to:
  /// **'{amount} gesammelt'**
  String deleteBlockerMoney(String amount);

  /// No description provided for @deleteBlockerPayout.
  ///
  /// In de, this message translates to:
  /// **'Auszahlung läuft – bitte warten, bis sie abgeschlossen ist'**
  String get deleteBlockerPayout;

  /// No description provided for @deleteBlockerUntitled.
  ///
  /// In de, this message translates to:
  /// **'Geschenkgruppe'**
  String get deleteBlockerUntitled;

  /// No description provided for @deleteReauthTitle.
  ///
  /// In de, this message translates to:
  /// **'Bitte bestätige, dass du es bist'**
  String get deleteReauthTitle;

  /// No description provided for @deleteReauthBody.
  ///
  /// In de, this message translates to:
  /// **'Wir schicken dir einen Code an {email}.'**
  String deleteReauthBody(String email);

  /// No description provided for @deleteReauthSend.
  ///
  /// In de, this message translates to:
  /// **'Code senden'**
  String get deleteReauthSend;

  /// No description provided for @deleteReauthCode.
  ///
  /// In de, this message translates to:
  /// **'Code aus der E-Mail'**
  String get deleteReauthCode;

  /// No description provided for @deleteReauthConfirm.
  ///
  /// In de, this message translates to:
  /// **'Bestätigen und löschen'**
  String get deleteReauthConfirm;

  /// No description provided for @deleteReauthApple.
  ///
  /// In de, this message translates to:
  /// **'Mit Apple bestätigen'**
  String get deleteReauthApple;

  /// No description provided for @deleteReauthGoogle.
  ///
  /// In de, this message translates to:
  /// **'Mit Google bestätigen'**
  String get deleteReauthGoogle;

  /// No description provided for @deleteDone.
  ///
  /// In de, this message translates to:
  /// **'Dein Konto wurde gelöscht.'**
  String get deleteDone;

  /// No description provided for @moderationTitle.
  ///
  /// In de, this message translates to:
  /// **'Hinweise der Moderation'**
  String get moderationTitle;

  /// No description provided for @moderationEmpty.
  ///
  /// In de, this message translates to:
  /// **'Keine Hinweise – alles in Ordnung.'**
  String get moderationEmpty;

  /// No description provided for @moderationActionHide.
  ///
  /// In de, this message translates to:
  /// **'Ausgeblendet'**
  String get moderationActionHide;

  /// No description provided for @moderationActionDelete.
  ///
  /// In de, this message translates to:
  /// **'Gelöscht'**
  String get moderationActionDelete;

  /// No description provided for @moderationActionBan.
  ///
  /// In de, this message translates to:
  /// **'Konto gesperrt'**
  String get moderationActionBan;

  /// No description provided for @moderationTargetVideo.
  ///
  /// In de, this message translates to:
  /// **'Video'**
  String get moderationTargetVideo;

  /// No description provided for @moderationTargetComment.
  ///
  /// In de, this message translates to:
  /// **'Kommentar'**
  String get moderationTargetComment;

  /// No description provided for @moderationTargetMessage.
  ///
  /// In de, this message translates to:
  /// **'Nachricht'**
  String get moderationTargetMessage;

  /// No description provided for @moderationTargetProfile.
  ///
  /// In de, this message translates to:
  /// **'Profil'**
  String get moderationTargetProfile;

  /// No description provided for @moderationReason.
  ///
  /// In de, this message translates to:
  /// **'Begründung: {reason}'**
  String moderationReason(String reason);

  /// No description provided for @moderationAppeal.
  ///
  /// In de, this message translates to:
  /// **'Widerspruch einlegen'**
  String get moderationAppeal;

  /// No description provided for @moderationAppealHint.
  ///
  /// In de, this message translates to:
  /// **'Warum war die Entscheidung falsch? Ein Mensch prüft sie erneut.'**
  String get moderationAppealHint;

  /// No description provided for @moderationAppealSend.
  ///
  /// In de, this message translates to:
  /// **'Widerspruch senden'**
  String get moderationAppealSend;

  /// No description provided for @moderationAppealSent.
  ///
  /// In de, this message translates to:
  /// **'Widerspruch eingegangen. Wir melden uns.'**
  String get moderationAppealSent;

  /// No description provided for @moderationAppealOpen.
  ///
  /// In de, this message translates to:
  /// **'Widerspruch wird geprüft'**
  String get moderationAppealOpen;

  /// No description provided for @moderationAppealUpheld.
  ///
  /// In de, this message translates to:
  /// **'Widerspruch abgelehnt – die Entscheidung bleibt'**
  String get moderationAppealUpheld;

  /// No description provided for @moderationAppealReverted.
  ///
  /// In de, this message translates to:
  /// **'Widerspruch erfolgreich – rückgängig gemacht'**
  String get moderationAppealReverted;

  /// No description provided for @moderationAppealExpired.
  ///
  /// In de, this message translates to:
  /// **'Die Frist für einen Widerspruch ist abgelaufen.'**
  String get moderationAppealExpired;

  /// No description provided for @moderationAppealNote.
  ///
  /// In de, this message translates to:
  /// **'Antwort: {note}'**
  String moderationAppealNote(String note);

  /// No description provided for @searchTooltip.
  ///
  /// In de, this message translates to:
  /// **'Suchen'**
  String get searchTooltip;

  /// No description provided for @searchFieldHint.
  ///
  /// In de, this message translates to:
  /// **'Personen, Geschenke, Videos …'**
  String get searchFieldHint;

  /// No description provided for @searchTabPeople.
  ///
  /// In de, this message translates to:
  /// **'Personen'**
  String get searchTabPeople;

  /// No description provided for @searchTabGifts.
  ///
  /// In de, this message translates to:
  /// **'Geschenke'**
  String get searchTabGifts;

  /// No description provided for @searchTabVideos.
  ///
  /// In de, this message translates to:
  /// **'Videos'**
  String get searchTabVideos;

  /// No description provided for @searchRecent.
  ///
  /// In de, this message translates to:
  /// **'Zuletzt gesucht'**
  String get searchRecent;

  /// No description provided for @searchClearRecent.
  ///
  /// In de, this message translates to:
  /// **'Verlauf löschen'**
  String get searchClearRecent;

  /// No description provided for @searchStart.
  ///
  /// In de, this message translates to:
  /// **'Such nach Freunden, Geschenkideen oder Videos.'**
  String get searchStart;

  /// No description provided for @searchTypeMore.
  ///
  /// In de, this message translates to:
  /// **'Bitte mindestens 2 Zeichen eingeben.'**
  String get searchTypeMore;

  /// No description provided for @searchNoPeople.
  ///
  /// In de, this message translates to:
  /// **'Niemand gefunden.'**
  String get searchNoPeople;

  /// No description provided for @searchNoGifts.
  ///
  /// In de, this message translates to:
  /// **'Keine Geschenke gefunden.'**
  String get searchNoGifts;

  /// No description provided for @searchNoVideos.
  ///
  /// In de, this message translates to:
  /// **'Keine Videos gefunden.'**
  String get searchNoVideos;

  /// No description provided for @searchFriends.
  ///
  /// In de, this message translates to:
  /// **'Deine Freunde'**
  String get searchFriends;

  /// No description provided for @searchRelationFriend.
  ///
  /// In de, this message translates to:
  /// **'Befreundet'**
  String get searchRelationFriend;

  /// No description provided for @searchRelationChild.
  ///
  /// In de, this message translates to:
  /// **'Dein Kind'**
  String get searchRelationChild;

  /// No description provided for @searchRelationOutgoing.
  ///
  /// In de, this message translates to:
  /// **'Anfrage gesendet'**
  String get searchRelationOutgoing;

  /// No description provided for @searchRelationIncoming.
  ///
  /// In de, this message translates to:
  /// **'Möchte mit dir befreundet sein'**
  String get searchRelationIncoming;

  /// No description provided for @searchVideoCount.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =0{Noch kein Video} =1{1 Video} other{{count} Videos}}'**
  String searchVideoCount(int count);

  /// No description provided for @productTitle.
  ///
  /// In de, this message translates to:
  /// **'Geschenk'**
  String get productTitle;

  /// No description provided for @productWish.
  ///
  /// In de, this message translates to:
  /// **'Wünsche ich mir'**
  String get productWish;

  /// No description provided for @productWished.
  ///
  /// In de, this message translates to:
  /// **'Auf meiner Wunschliste'**
  String get productWished;

  /// No description provided for @productWishFor.
  ///
  /// In de, this message translates to:
  /// **'Für {name} wünschen'**
  String productWishFor(String name);

  /// No description provided for @productOwned.
  ///
  /// In de, this message translates to:
  /// **'Hab ich'**
  String get productOwned;

  /// No description provided for @productForWhom.
  ///
  /// In de, this message translates to:
  /// **'Als Idee für…'**
  String get productForWhom;

  /// No description provided for @productVideos.
  ///
  /// In de, this message translates to:
  /// **'Videos dazu'**
  String get productVideos;

  /// No description provided for @productNoVideos.
  ///
  /// In de, this message translates to:
  /// **'Noch keine Videos zu diesem Geschenk.'**
  String get productNoVideos;

  /// No description provided for @productSatisfaction.
  ///
  /// In de, this message translates to:
  /// **'{percent} % von {total} Besitzern sind zufrieden'**
  String productSatisfaction(int percent, int total);

  /// No description provided for @productMyRating.
  ///
  /// In de, this message translates to:
  /// **'Deine Bewertung'**
  String get productMyRating;

  /// No description provided for @productRateNow.
  ///
  /// In de, this message translates to:
  /// **'Bewerten'**
  String get productRateNow;

  /// No description provided for @satisfactionQuestion.
  ///
  /// In de, this message translates to:
  /// **'Wie viele Sterne gibst du?'**
  String get satisfactionQuestion;

  /// No description provided for @satisfactionHint.
  ///
  /// In de, this message translates to:
  /// **'Deine Freunde sehen das unter „Hab ich schon“. Das hilft ihnen beim Schenken.'**
  String get satisfactionHint;

  /// No description provided for @satisfactionHappy.
  ///
  /// In de, this message translates to:
  /// **'Zufrieden'**
  String get satisfactionHappy;

  /// No description provided for @satisfactionOkay.
  ///
  /// In de, this message translates to:
  /// **'Geht so'**
  String get satisfactionOkay;

  /// No description provided for @satisfactionUnhappy.
  ///
  /// In de, this message translates to:
  /// **'Nicht zufrieden'**
  String get satisfactionUnhappy;

  /// No description provided for @satisfactionSkip.
  ///
  /// In de, this message translates to:
  /// **'Überspringen'**
  String get satisfactionSkip;

  /// No description provided for @satisfactionThanks.
  ///
  /// In de, this message translates to:
  /// **'Danke für deine Bewertung!'**
  String get satisfactionThanks;

  /// No description provided for @fitWished.
  ///
  /// In de, this message translates to:
  /// **'{name} wünscht sich genau das!'**
  String fitWished(String name);

  /// No description provided for @fitOwned.
  ///
  /// In de, this message translates to:
  /// **'{name} hat das schon.'**
  String fitOwned(String name);

  /// No description provided for @fitGood.
  ///
  /// In de, this message translates to:
  /// **'Könnte {name} gut gefallen'**
  String fitGood(String name);

  /// No description provided for @fitMaybe.
  ///
  /// In de, this message translates to:
  /// **'Könnte {name} gefallen'**
  String fitMaybe(String name);

  /// No description provided for @fitUnlikely.
  ///
  /// In de, this message translates to:
  /// **'Passt eher nicht zu {name}'**
  String fitUnlikely(String name);

  /// No description provided for @fitUnknown.
  ///
  /// In de, this message translates to:
  /// **'Für eine Einschätzung hat {name} noch zu wenig gelikt.'**
  String fitUnknown(String name);

  /// No description provided for @fitReasonInterest.
  ///
  /// In de, this message translates to:
  /// **'{category} gehört zu den Interessen'**
  String fitReasonInterest(String category);

  /// No description provided for @fitReasonSimilar.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{Mag schon 1 Sache aus {category}} other{Mag schon {count} Sachen aus {category}}}'**
  String fitReasonSimilar(int count, String category);

  /// No description provided for @fitReasonBrand.
  ///
  /// In de, this message translates to:
  /// **'Mag schon etwas von {brand}'**
  String fitReasonBrand(String brand);

  /// No description provided for @fitReasonAge.
  ///
  /// In de, this message translates to:
  /// **'Passt nicht zur Altersgruppe'**
  String get fitReasonAge;

  /// No description provided for @fitReasonOwnersHappy.
  ///
  /// In de, this message translates to:
  /// **'{percent} % der Besitzer sind zufrieden'**
  String fitReasonOwnersHappy(int percent);

  /// No description provided for @fitReasonOwnersUnhappy.
  ///
  /// In de, this message translates to:
  /// **'Nur {percent} % der Besitzer sind zufrieden'**
  String fitReasonOwnersUnhappy(int percent);

  /// No description provided for @fitHint.
  ///
  /// In de, this message translates to:
  /// **'Geschätzt aus Likes, „Hab ich“ und Interessen. {name} erfährt davon nichts.'**
  String fitHint(String name);

  /// No description provided for @earmarkFor.
  ///
  /// In de, this message translates to:
  /// **'Als Idee für {name} merken'**
  String earmarkFor(String name);

  /// No description provided for @earmarkOtherPerson.
  ///
  /// In de, this message translates to:
  /// **'Andere Person'**
  String get earmarkOtherPerson;

  /// No description provided for @earmarkSearchHint.
  ///
  /// In de, this message translates to:
  /// **'Person suchen (Name oder @handle)'**
  String get earmarkSearchHint;

  /// No description provided for @earmarkOrName.
  ///
  /// In de, this message translates to:
  /// **'Nicht in der App? Einfach einen Namen eingeben:'**
  String get earmarkOrName;

  /// No description provided for @earmarksTitle.
  ///
  /// In de, this message translates to:
  /// **'Meine Ideen'**
  String get earmarksTitle;

  /// No description provided for @earmarksEmpty.
  ///
  /// In de, this message translates to:
  /// **'Noch keine Ideen. Tipp im Feed auf „Als Idee für…“.'**
  String get earmarksEmpty;

  /// No description provided for @earmarksLink.
  ///
  /// In de, this message translates to:
  /// **'Mit Profil verknüpfen'**
  String get earmarksLink;

  /// No description provided for @earmarksLinked.
  ///
  /// In de, this message translates to:
  /// **'Mit {name} verknüpft'**
  String earmarksLinked(String name);

  /// No description provided for @earmarksLinkTitle.
  ///
  /// In de, this message translates to:
  /// **'„{label}“ mit einem Profil verknüpfen'**
  String earmarksLinkTitle(String label);

  /// No description provided for @earmarksForPerson.
  ///
  /// In de, this message translates to:
  /// **'Deine Ideen für {name}'**
  String earmarksForPerson(String name);

  /// No description provided for @earmarksOnlyYou.
  ///
  /// In de, this message translates to:
  /// **'Nur du siehst das.'**
  String get earmarksOnlyYou;

  /// No description provided for @earmarksTooltip.
  ///
  /// In de, this message translates to:
  /// **'Ideen'**
  String get earmarksTooltip;

  /// No description provided for @feedFriendsAll.
  ///
  /// In de, this message translates to:
  /// **'Alle'**
  String get feedFriendsAll;

  /// No description provided for @feedFriendProfile.
  ///
  /// In de, this message translates to:
  /// **'Wunschprofil von {name}'**
  String feedFriendProfile(String name);

  /// No description provided for @feedFriendEmpty.
  ///
  /// In de, this message translates to:
  /// **'{name} hat noch nichts gelikt.'**
  String feedFriendEmpty(String name);

  /// No description provided for @actionWish.
  ///
  /// In de, this message translates to:
  /// **'Wünsche ich mir'**
  String get actionWish;

  /// No description provided for @actionOwnedLong.
  ///
  /// In de, this message translates to:
  /// **'Hab ich schon'**
  String get actionOwnedLong;

  /// No description provided for @actionMore.
  ///
  /// In de, this message translates to:
  /// **'Mehr'**
  String get actionMore;

  /// No description provided for @feedFriendWished.
  ///
  /// In de, this message translates to:
  /// **'{name} wünscht sich das'**
  String feedFriendWished(String name);

  /// No description provided for @feedPickFriend.
  ///
  /// In de, this message translates to:
  /// **'Freund auswählen'**
  String get feedPickFriend;

  /// No description provided for @feedPickFriendHint.
  ///
  /// In de, this message translates to:
  /// **'Freund suchen'**
  String get feedPickFriendHint;

  /// No description provided for @feedFriendAllHint.
  ///
  /// In de, this message translates to:
  /// **'Alles von deinen Freunden'**
  String get feedFriendAllHint;

  /// No description provided for @feedFriendNone.
  ///
  /// In de, this message translates to:
  /// **'Kein Freund gefunden.'**
  String get feedFriendNone;

  /// No description provided for @feedWishedSnack.
  ///
  /// In de, this message translates to:
  /// **'Auf deiner Wunschliste'**
  String get feedWishedSnack;

  /// No description provided for @feedWishedFor.
  ///
  /// In de, this message translates to:
  /// **'Auf der Wunschliste von {name}'**
  String feedWishedFor(String name);

  /// No description provided for @wishTabSuggestions.
  ///
  /// In de, this message translates to:
  /// **'Vorschläge'**
  String get wishTabSuggestions;

  /// No description provided for @suggestionsIntro.
  ///
  /// In de, this message translates to:
  /// **'Passt vielleicht zu {name} – steht aber nicht auf der Wunschliste. Grundlage: Likes, Wünsche und was {name} schon hat und mag.'**
  String suggestionsIntro(String name);

  /// No description provided for @suggestionsEmpty.
  ///
  /// In de, this message translates to:
  /// **'Noch zu wenig Likes und Wünsche für Vorschläge.'**
  String get suggestionsEmpty;

  /// No description provided for @earmarkStartGroup.
  ///
  /// In de, this message translates to:
  /// **'Gruppe für {name} starten'**
  String earmarkStartGroup(String name);

  /// No description provided for @earmarkStartGroupTooltip.
  ///
  /// In de, this message translates to:
  /// **'Geschenkgruppe starten'**
  String get earmarkStartGroupTooltip;

  /// No description provided for @wishTabEarmarks.
  ///
  /// In de, this message translates to:
  /// **'Ideen'**
  String get wishTabEarmarks;

  /// No description provided for @feedFriendMaySuit.
  ///
  /// In de, this message translates to:
  /// **'Könnte {name} gefallen'**
  String feedFriendMaySuit(String name);

  /// No description provided for @followFollow.
  ///
  /// In de, this message translates to:
  /// **'Folgen'**
  String get followFollow;

  /// No description provided for @followFollowing.
  ///
  /// In de, this message translates to:
  /// **'Gefolgt'**
  String get followFollowing;

  /// No description provided for @profileCountFriends.
  ///
  /// In de, this message translates to:
  /// **'Freunde'**
  String get profileCountFriends;

  /// No description provided for @profileCountFollowers.
  ///
  /// In de, this message translates to:
  /// **'Follower'**
  String get profileCountFollowers;

  /// No description provided for @profileCountFollowing.
  ///
  /// In de, this message translates to:
  /// **'Folge ich'**
  String get profileCountFollowing;

  /// No description provided for @profilePublicTitle.
  ///
  /// In de, this message translates to:
  /// **'Öffentliches Profil'**
  String get profilePublicTitle;

  /// No description provided for @profilePublicOn.
  ///
  /// In de, this message translates to:
  /// **'Alle können dein Profil sehen und dir folgen.'**
  String get profilePublicOn;

  /// No description provided for @profilePublicOff.
  ///
  /// In de, this message translates to:
  /// **'Nur Freunde sehen dein Profil.'**
  String get profilePublicOff;

  /// No description provided for @profilePublicBadge.
  ///
  /// In de, this message translates to:
  /// **'Öffentlich'**
  String get profilePublicBadge;

  /// No description provided for @profilePrivateBadge.
  ///
  /// In de, this message translates to:
  /// **'Privat'**
  String get profilePrivateBadge;

  /// No description provided for @followListEmpty.
  ///
  /// In de, this message translates to:
  /// **'Noch niemand.'**
  String get followListEmpty;

  /// No description provided for @wishAddCustom.
  ///
  /// In de, this message translates to:
  /// **'Eigener Wunsch'**
  String get wishAddCustom;

  /// No description provided for @wishCustomTitle.
  ///
  /// In de, this message translates to:
  /// **'Eigenen Wunsch eintragen'**
  String get wishCustomTitle;

  /// No description provided for @wishCustomHint.
  ///
  /// In de, this message translates to:
  /// **'Nicht alles gibt es hier als Produkt. Schreib einfach auf, was du dir wünschst.'**
  String get wishCustomHint;

  /// No description provided for @wishCustomName.
  ///
  /// In de, this message translates to:
  /// **'Was wünschst du dir?'**
  String get wishCustomName;

  /// No description provided for @wishCustomNameHint.
  ///
  /// In de, this message translates to:
  /// **'z. B. Kochkurs, Konzertkarten, rote Wollmütze'**
  String get wishCustomNameHint;

  /// No description provided for @wishCustomNote.
  ///
  /// In de, this message translates to:
  /// **'Details: Größe, Farbe, Laden oder Link (optional)'**
  String get wishCustomNote;

  /// No description provided for @wishCustomPrice.
  ///
  /// In de, this message translates to:
  /// **'Ungefährer Preis in € (optional)'**
  String get wishCustomPrice;

  /// No description provided for @wishCustomSave.
  ///
  /// In de, this message translates to:
  /// **'Auf die Liste'**
  String get wishCustomSave;

  /// No description provided for @wishCustomAdded.
  ///
  /// In de, this message translates to:
  /// **'Steht jetzt auf der Liste.'**
  String get wishCustomAdded;

  /// No description provided for @wishCustomBadge.
  ///
  /// In de, this message translates to:
  /// **'Eigener Wunsch'**
  String get wishCustomBadge;

  /// No description provided for @profileSectionMe.
  ///
  /// In de, this message translates to:
  /// **'Für mich'**
  String get profileSectionMe;

  /// No description provided for @profileSectionFriends.
  ///
  /// In de, this message translates to:
  /// **'Freunde'**
  String get profileSectionFriends;

  /// No description provided for @occasionsTab.
  ///
  /// In de, this message translates to:
  /// **'Anlässe'**
  String get occasionsTab;

  /// No description provided for @occasionsIntro.
  ///
  /// In de, this message translates to:
  /// **'Wer als Nächstes dran ist, steht oben. Geburtstage deiner Freunde kommen automatisch dazu.'**
  String get occasionsIntro;

  /// No description provided for @occasionsEmpty.
  ///
  /// In de, this message translates to:
  /// **'Noch keine Anlässe.'**
  String get occasionsEmpty;

  /// No description provided for @occasionAdd.
  ///
  /// In de, this message translates to:
  /// **'Anlass hinzufügen'**
  String get occasionAdd;

  /// No description provided for @occasionInDays.
  ///
  /// In de, this message translates to:
  /// **'{days, plural, =0{Heute} =1{Morgen} other{in {days} Tagen}}'**
  String occasionInDays(int days);

  /// No description provided for @occasionLine.
  ///
  /// In de, this message translates to:
  /// **'{title} · {date}'**
  String occasionLine(String title, String date);

  /// No description provided for @occasionForLabel.
  ///
  /// In de, this message translates to:
  /// **'Für wen?'**
  String get occasionForLabel;

  /// No description provided for @occasionForHint.
  ///
  /// In de, this message translates to:
  /// **'Name, z. B. Mama'**
  String get occasionForHint;

  /// No description provided for @occasionTitleLabel.
  ///
  /// In de, this message translates to:
  /// **'Anlass'**
  String get occasionTitleLabel;

  /// No description provided for @occasionTitleHint.
  ///
  /// In de, this message translates to:
  /// **'z. B. Hochzeitstag'**
  String get occasionTitleHint;

  /// No description provided for @occasionPresetWeddingDay.
  ///
  /// In de, this message translates to:
  /// **'Hochzeitstag'**
  String get occasionPresetWeddingDay;

  /// No description provided for @occasionPresetAnniversary.
  ///
  /// In de, this message translates to:
  /// **'Jahrestag'**
  String get occasionPresetAnniversary;

  /// No description provided for @occasionPresetNameDay.
  ///
  /// In de, this message translates to:
  /// **'Namenstag'**
  String get occasionPresetNameDay;

  /// No description provided for @occasionPickDate.
  ///
  /// In de, this message translates to:
  /// **'Datum wählen'**
  String get occasionPickDate;

  /// No description provided for @occasionYearly.
  ///
  /// In de, this message translates to:
  /// **'Kommt jedes Jahr wieder.'**
  String get occasionYearly;

  /// No description provided for @occasionSave.
  ///
  /// In de, this message translates to:
  /// **'Speichern'**
  String get occasionSave;

  /// No description provided for @occasionDelete.
  ///
  /// In de, this message translates to:
  /// **'Entfernen'**
  String get occasionDelete;

  /// No description provided for @occasionAdded.
  ///
  /// In de, this message translates to:
  /// **'Anlass gespeichert.'**
  String get occasionAdded;

  /// No description provided for @settingsProfileSection.
  ///
  /// In de, this message translates to:
  /// **'Profil'**
  String get settingsProfileSection;

  /// No description provided for @childrenTooltip.
  ///
  /// In de, this message translates to:
  /// **'Kinderprofile'**
  String get childrenTooltip;

  /// No description provided for @feedModeWishes.
  ///
  /// In de, this message translates to:
  /// **'Das wünscht sich {name}'**
  String feedModeWishes(String name);

  /// No description provided for @feedModeMightLike.
  ///
  /// In de, this message translates to:
  /// **'Das könnte {name} gefallen'**
  String feedModeMightLike(String name);

  /// No description provided for @feedToProfile.
  ///
  /// In de, this message translates to:
  /// **'Zum Profil von {name}'**
  String feedToProfile(String name);

  /// No description provided for @feedFriendMightEmpty.
  ///
  /// In de, this message translates to:
  /// **'Gerade keine Ideen für {name}. Schau später wieder vorbei.'**
  String feedFriendMightEmpty(String name);

  /// No description provided for @offersRedirect.
  ///
  /// In de, this message translates to:
  /// **'Weiter zu {shop} · {price}'**
  String offersRedirect(String shop, String price);

  /// No description provided for @offersOtherShops.
  ///
  /// In de, this message translates to:
  /// **'Andere Shops'**
  String get offersOtherShops;

  /// No description provided for @ideasCount.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =0{Noch keine Ideen} =1{1 Idee} other{{count} Ideen}}'**
  String ideasCount(int count);

  /// No description provided for @ideasEmptyFor.
  ///
  /// In de, this message translates to:
  /// **'Noch keine Ideen für {name}. Tipp im Feed auf „Als Idee für…“ oder entdecke für {name}.'**
  String ideasEmptyFor(String name);

  /// No description provided for @contactBadge.
  ///
  /// In de, this message translates to:
  /// **'Profil ohne App'**
  String get contactBadge;

  /// No description provided for @contactManagedBy.
  ///
  /// In de, this message translates to:
  /// **'Gepflegt von {names}'**
  String contactManagedBy(String names);

  /// No description provided for @contactDiscover.
  ///
  /// In de, this message translates to:
  /// **'Für {name} entdecken'**
  String contactDiscover(String name);

  /// No description provided for @contactInvite.
  ///
  /// In de, this message translates to:
  /// **'Mitpflegen einladen'**
  String get contactInvite;

  /// No description provided for @contactInviteTitle.
  ///
  /// In de, this message translates to:
  /// **'{name} gemeinsam pflegen'**
  String contactInviteTitle(String name);

  /// No description provided for @contactInviteBody.
  ///
  /// In de, this message translates to:
  /// **'Schick den Link z. B. an deine Schwester. Wer ihn öffnet, kann eintragen, was {name} gefällt und was {name} schon hat.'**
  String contactInviteBody(String name);

  /// No description provided for @contactInviteCopy.
  ///
  /// In de, this message translates to:
  /// **'Link kopieren'**
  String get contactInviteCopy;

  /// No description provided for @contactInviteCopied.
  ///
  /// In de, this message translates to:
  /// **'Link kopiert – jetzt z. B. per WhatsApp schicken.'**
  String get contactInviteCopied;

  /// No description provided for @contactTabLikes.
  ///
  /// In de, this message translates to:
  /// **'Gefällt {name}'**
  String contactTabLikes(String name);

  /// No description provided for @contactTabOwned.
  ///
  /// In de, this message translates to:
  /// **'Hat {name} schon'**
  String contactTabOwned(String name);

  /// No description provided for @contactLikesEmpty.
  ///
  /// In de, this message translates to:
  /// **'Noch nichts eingetragen. Trag selbst etwas ein oder entdecke für {name} im Feed.'**
  String contactLikesEmpty(String name);

  /// No description provided for @contactAddOwned.
  ///
  /// In de, this message translates to:
  /// **'Eintragen'**
  String get contactAddOwned;

  /// No description provided for @contactOwnedTitle.
  ///
  /// In de, this message translates to:
  /// **'Was {name} schon hat'**
  String contactOwnedTitle(String name);

  /// No description provided for @contactOwnedName.
  ///
  /// In de, this message translates to:
  /// **'Was ist es?'**
  String get contactOwnedName;

  /// No description provided for @contactOwnedHint.
  ///
  /// In de, this message translates to:
  /// **'z. B. Kaffeevollautomat, Gartenschere'**
  String get contactOwnedHint;

  /// No description provided for @switcherFor.
  ///
  /// In de, this message translates to:
  /// **'Für {name}'**
  String switcherFor(String name);

  /// No description provided for @switcherForHint.
  ///
  /// In de, this message translates to:
  /// **'Was du likst, landet in {name}s Profil.'**
  String switcherForHint(String name);

  /// No description provided for @feedForContact.
  ///
  /// In de, this message translates to:
  /// **'Likes landen bei {name}'**
  String feedForContact(String name);

  /// No description provided for @startGroupMembersTitle.
  ///
  /// In de, this message translates to:
  /// **'Wer schenkt mit?'**
  String get startGroupMembersTitle;

  /// No description provided for @startGroupMembersHint.
  ///
  /// In de, this message translates to:
  /// **'Wähle direkt aus, wer dabei sein soll. Weitere kannst du später einladen.'**
  String get startGroupMembersHint;

  /// No description provided for @startGroupPerPersonN.
  ///
  /// In de, this message translates to:
  /// **'Ziel {target} · {per} pro Person bei {count} Personen'**
  String startGroupPerPersonN(String target, String per, int count);

  /// No description provided for @newGroupTitle.
  ///
  /// In de, this message translates to:
  /// **'Neue Geschenkgruppe'**
  String get newGroupTitle;

  /// No description provided for @newGroupWho.
  ///
  /// In de, this message translates to:
  /// **'Wen wollt ihr beschenken?'**
  String get newGroupWho;

  /// No description provided for @newGroupGiftFor.
  ///
  /// In de, this message translates to:
  /// **'Geschenk für {name}'**
  String newGroupGiftFor(String name);

  /// No description provided for @newGroupWishes.
  ///
  /// In de, this message translates to:
  /// **'Das wünscht sich {name}'**
  String newGroupWishes(String name);

  /// No description provided for @newGroupIdeas.
  ///
  /// In de, this message translates to:
  /// **'Deine Ideen'**
  String get newGroupIdeas;

  /// No description provided for @newGroupNoWishes.
  ///
  /// In de, this message translates to:
  /// **'{name} hat noch keine Wünsche.'**
  String newGroupNoWishes(String name);

  /// No description provided for @newGroupNoIdeas.
  ///
  /// In de, this message translates to:
  /// **'Noch keine Ideen für {name}. Im Feed über „Als Idee für…“ sammeln.'**
  String newGroupNoIdeas(String name);

  /// No description provided for @newGroupHasGroup.
  ///
  /// In de, this message translates to:
  /// **'Gruppe läuft schon'**
  String get newGroupHasGroup;

  /// No description provided for @ownedCommentLabel.
  ///
  /// In de, this message translates to:
  /// **'Ein Satz dazu (freiwillig)'**
  String get ownedCommentLabel;

  /// No description provided for @ownedCommentHint.
  ///
  /// In de, this message translates to:
  /// **'z. B. Super leise, nutze ich jeden Tag'**
  String get ownedCommentHint;

  /// No description provided for @ownedNegativeSnack.
  ///
  /// In de, this message translates to:
  /// **'Danke! Wir zeigen dir und deinen Freunden weniger Ähnliches.'**
  String get ownedNegativeSnack;

  /// No description provided for @productReviews.
  ///
  /// In de, this message translates to:
  /// **'Bewertungen'**
  String get productReviews;

  /// No description provided for @productNoReviews.
  ///
  /// In de, this message translates to:
  /// **'Noch keine Bewertungen.'**
  String get productNoReviews;

  /// No description provided for @reviewFriend.
  ///
  /// In de, this message translates to:
  /// **'Freund*in'**
  String get reviewFriend;

  /// No description provided for @wishAddCustomTooltip.
  ///
  /// In de, this message translates to:
  /// **'Eigenen Wunsch hinzufügen'**
  String get wishAddCustomTooltip;

  /// No description provided for @fitReasonBadExperience.
  ///
  /// In de, this message translates to:
  /// **'Schlechte Erfahrung mit Ähnlichem ({category})'**
  String fitReasonBadExperience(String category);

  /// No description provided for @startGroupCreatedWith.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{Gruppe gestartet – 1 Person ist eingeladen.} other{Gruppe gestartet – {count} Personen sind eingeladen.}}'**
  String startGroupCreatedWith(int count);

  /// No description provided for @feedGiftMenu.
  ///
  /// In de, this message translates to:
  /// **'Geschenk'**
  String get feedGiftMenu;

  /// No description provided for @feedGiftOwnedHint.
  ///
  /// In de, this message translates to:
  /// **'Dann schenkt es dir niemand doppelt.'**
  String get feedGiftOwnedHint;

  /// No description provided for @feedMenuUnsave.
  ///
  /// In de, this message translates to:
  /// **'Aus „Gemerkt“ entfernen'**
  String get feedMenuUnsave;

  /// No description provided for @feedUpload.
  ///
  /// In de, this message translates to:
  /// **'Video hochladen'**
  String get feedUpload;

  /// No description provided for @feedSendToFriends.
  ///
  /// In de, this message translates to:
  /// **'An Freunde senden'**
  String get feedSendToFriends;

  /// No description provided for @feedMenuShareLink.
  ///
  /// In de, this message translates to:
  /// **'Link teilen'**
  String get feedMenuShareLink;

  /// No description provided for @feedMenuShareLinkHint.
  ///
  /// In de, this message translates to:
  /// **'Außerhalb der App, z. B. per WhatsApp'**
  String get feedMenuShareLinkHint;

  /// No description provided for @feedLikedBurst.
  ///
  /// In de, this message translates to:
  /// **'Gefällt mir'**
  String get feedLikedBurst;

  /// No description provided for @settingsEditProfileHint.
  ///
  /// In de, this message translates to:
  /// **'Name, Bild, Bio und Geburtstag'**
  String get settingsEditProfileHint;

  /// No description provided for @wishGiveHint.
  ///
  /// In de, this message translates to:
  /// **'Kein Kauf hier: Es wird nur für dich reserviert, damit es niemand doppelt schenkt. Kaufen kannst du es danach im Shop deiner Wahl.'**
  String get wishGiveHint;

  /// No description provided for @listDatePick.
  ///
  /// In de, this message translates to:
  /// **'Datum (optional)'**
  String get listDatePick;

  /// No description provided for @listDateClear.
  ///
  /// In de, this message translates to:
  /// **'Datum entfernen'**
  String get listDateClear;

  /// No description provided for @listDateHint.
  ///
  /// In de, this message translates to:
  /// **'Mit Datum erscheint der Anlass bei deinen Freunden, z. B. eure Hochzeit.'**
  String get listDateHint;

  /// No description provided for @listPartnersLabel.
  ///
  /// In de, this message translates to:
  /// **'Gemeinsam mit'**
  String get listPartnersLabel;

  /// No description provided for @listPartnersHint.
  ///
  /// In de, this message translates to:
  /// **'Für Hochzeit oder gemeinsame Feier: Die Liste gehört euch beiden.'**
  String get listPartnersHint;

  /// No description provided for @listTogetherWith.
  ///
  /// In de, this message translates to:
  /// **'gemeinsam mit {names}'**
  String listTogetherWith(String names);

  /// No description provided for @occasionPresetWedding.
  ///
  /// In de, this message translates to:
  /// **'Hochzeit'**
  String get occasionPresetWedding;

  /// No description provided for @occasionYearlyLabel.
  ///
  /// In de, this message translates to:
  /// **'Jedes Jahr'**
  String get occasionYearlyLabel;

  /// No description provided for @occasionOnce.
  ///
  /// In de, this message translates to:
  /// **'Nur einmal, z. B. eine Hochzeit. Danach verschwindet der Anlass.'**
  String get occasionOnce;

  /// No description provided for @wishTargetTitle.
  ///
  /// In de, this message translates to:
  /// **'Auf welche Wunschliste?'**
  String get wishTargetTitle;

  /// No description provided for @wishTargetDefaultHint.
  ///
  /// In de, this message translates to:
  /// **'Alle deine Wünsche'**
  String get wishTargetDefaultHint;

  /// No description provided for @wishTargetListHint.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =0{Noch leer} =1{1 Wunsch} other{{count} Wünsche}} · landet auch in „Wünsche“'**
  String wishTargetListHint(int count);

  /// No description provided for @wishTargetNew.
  ///
  /// In de, this message translates to:
  /// **'Neue Liste für einen Anlass'**
  String get wishTargetNew;

  /// No description provided for @wishTargetNewHint.
  ///
  /// In de, this message translates to:
  /// **'z. B. Geburtstag, Hochzeit, Weihnachten'**
  String get wishTargetNewHint;

  /// No description provided for @wishAddedToList.
  ///
  /// In de, this message translates to:
  /// **'Auf „{title}“ gelegt'**
  String wishAddedToList(String title);

  /// No description provided for @listEmptyCustom.
  ///
  /// In de, this message translates to:
  /// **'Die Liste ist noch leer. Füge Wünsche hinzu, wann du willst: über ＋ oder aus deinen Wünschen.'**
  String get listEmptyCustom;

  /// No description provided for @stars1.
  ///
  /// In de, this message translates to:
  /// **'Gar nicht zufrieden'**
  String get stars1;

  /// No description provided for @stars2.
  ///
  /// In de, this message translates to:
  /// **'Eher nicht zufrieden'**
  String get stars2;

  /// No description provided for @stars3.
  ///
  /// In de, this message translates to:
  /// **'Geht so'**
  String get stars3;

  /// No description provided for @stars4.
  ///
  /// In de, this message translates to:
  /// **'Zufrieden'**
  String get stars4;

  /// No description provided for @stars5.
  ///
  /// In de, this message translates to:
  /// **'Begeistert'**
  String get stars5;

  /// No description provided for @starsTapHint.
  ///
  /// In de, this message translates to:
  /// **'Tippe auf die Sterne'**
  String get starsTapHint;

  /// No description provided for @starsSemantics.
  ///
  /// In de, this message translates to:
  /// **'{value} von 5 Sternen'**
  String starsSemantics(String value);

  /// No description provided for @productStars.
  ///
  /// In de, this message translates to:
  /// **'{average} von 5 · {total} Bewertungen'**
  String productStars(String average, int total);

  /// No description provided for @uploadSourceIntroMedia.
  ///
  /// In de, this message translates to:
  /// **'Zeig eine Geschenkidee in einem kurzen Video (höchstens 60 Sekunden, Hochformat) oder mit mehreren Fotos zum Durchwischen.'**
  String get uploadSourceIntroMedia;

  /// No description provided for @uploadPhotos.
  ///
  /// In de, this message translates to:
  /// **'Fotos wählen (bis zu {max})'**
  String uploadPhotos(int max);

  /// No description provided for @uploadPhotosInfo.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Foto ausgewählt} other{{count} Fotos ausgewählt}}'**
  String uploadPhotosInfo(int count);

  /// No description provided for @uploadPhotosTitle.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Foto} other{{count} Fotos}}'**
  String uploadPhotosTitle(int count);

  /// No description provided for @uploadPhotosHint.
  ///
  /// In de, this message translates to:
  /// **'Gedrückt halten und ziehen, um die Reihenfolge zu ändern. Das erste Foto ist das Titelbild.'**
  String get uploadPhotosHint;

  /// No description provided for @uploadStepPhotos.
  ///
  /// In de, this message translates to:
  /// **'Fotos'**
  String get uploadStepPhotos;

  /// No description provided for @uploadOverlayLabelPhoto.
  ///
  /// In de, this message translates to:
  /// **'Text auf dem Bild'**
  String get uploadOverlayLabelPhoto;

  /// No description provided for @feedComparePrices.
  ///
  /// In de, this message translates to:
  /// **'Preise vergleichen'**
  String get feedComparePrices;

  /// No description provided for @wishComparePrices.
  ///
  /// In de, this message translates to:
  /// **'Preise vergleichen'**
  String get wishComparePrices;

  /// No description provided for @priceToday.
  ///
  /// In de, this message translates to:
  /// **'Preis von heute'**
  String get priceToday;

  /// No description provided for @priceShippingExtra.
  ///
  /// In de, this message translates to:
  /// **'zzgl. Versand'**
  String get priceShippingExtra;

  /// No description provided for @uploadStepLinks.
  ///
  /// In de, this message translates to:
  /// **'Links'**
  String get uploadStepLinks;

  /// No description provided for @uploadSourceLowResolution.
  ///
  /// In de, this message translates to:
  /// **'Die Auflösung ist zu gering. Bitte nimm mindestens in 720p auf.'**
  String get uploadSourceLowResolution;

  /// No description provided for @uploadKindTitle.
  ///
  /// In de, this message translates to:
  /// **'Was für ein Video ist das?'**
  String get uploadKindTitle;

  /// No description provided for @uploadKindWishlo.
  ///
  /// In de, this message translates to:
  /// **'Wishlo-Video'**
  String get uploadKindWishlo;

  /// No description provided for @uploadKindWishloHint.
  ///
  /// In de, this message translates to:
  /// **'Ohne Marken-Deal. 1–3 Shop-Links, wir zeigen den aktuellen Preis.'**
  String get uploadKindWishloHint;

  /// No description provided for @uploadKindSponsored.
  ///
  /// In de, this message translates to:
  /// **'Gesponsert'**
  String get uploadKindSponsored;

  /// No description provided for @uploadKindSponsoredHint.
  ///
  /// In de, this message translates to:
  /// **'Mit Marken-Deal. Dein Link bleibt unverändert, Label „Werbung“, kein Preisvergleich.'**
  String get uploadKindSponsoredHint;

  /// No description provided for @uploadBrandLabel.
  ///
  /// In de, this message translates to:
  /// **'Marke'**
  String get uploadBrandLabel;

  /// No description provided for @uploadLinksTitle.
  ///
  /// In de, this message translates to:
  /// **'Shop-Links'**
  String get uploadLinksTitle;

  /// No description provided for @uploadLinksHint.
  ///
  /// In de, this message translates to:
  /// **'Den Preis musst du nicht eingeben – wir lesen ihn aus dem Link.'**
  String get uploadLinksHint;

  /// No description provided for @uploadSponsoredLinkTitle.
  ///
  /// In de, this message translates to:
  /// **'Dein Link zur Marke'**
  String get uploadSponsoredLinkTitle;

  /// No description provided for @uploadSponsoredLinkHint.
  ///
  /// In de, this message translates to:
  /// **'Wir übernehmen den Link genau so, wie du ihn eingibst.'**
  String get uploadSponsoredLinkHint;

  /// No description provided for @uploadLinkFirst.
  ///
  /// In de, this message translates to:
  /// **'Dein Link'**
  String get uploadLinkFirst;

  /// No description provided for @uploadSponsoredLinkLabel.
  ///
  /// In de, this message translates to:
  /// **'Link zur Marke'**
  String get uploadSponsoredLinkLabel;

  /// No description provided for @uploadLinkMore.
  ///
  /// In de, this message translates to:
  /// **'Weiterer Shop {number} (optional)'**
  String uploadLinkMore(int number);

  /// No description provided for @uploadLinkRemove.
  ///
  /// In de, this message translates to:
  /// **'Link entfernen'**
  String get uploadLinkRemove;

  /// No description provided for @uploadLinkAdd.
  ///
  /// In de, this message translates to:
  /// **'Weiteren Shop hinzufügen'**
  String get uploadLinkAdd;

  /// No description provided for @uploadDiscountCodeLabel.
  ///
  /// In de, this message translates to:
  /// **'Rabattcode (optional)'**
  String get uploadDiscountCodeLabel;

  /// No description provided for @uploadSponsoredLabelNote.
  ///
  /// In de, this message translates to:
  /// **'Das Video wird automatisch als „Werbung“ gekennzeichnet.'**
  String get uploadSponsoredLabelNote;

  /// No description provided for @uploadLinksCheck.
  ///
  /// In de, this message translates to:
  /// **'Links prüfen'**
  String get uploadLinksCheck;

  /// No description provided for @uploadLinksNoneReadable.
  ///
  /// In de, this message translates to:
  /// **'Mindestens ein Link muss lesbar sein und einen Preis haben.'**
  String get uploadLinksNoneReadable;

  /// No description provided for @uploadLinkFound.
  ///
  /// In de, this message translates to:
  /// **'{title} · {price} bei {shop}'**
  String uploadLinkFound(String title, String price, String shop);

  /// No description provided for @uploadLinkRecognized.
  ///
  /// In de, this message translates to:
  /// **'Erkannt: {title}'**
  String uploadLinkRecognized(String title);

  /// No description provided for @uploadLinkUnavailable.
  ///
  /// In de, this message translates to:
  /// **'Gerade nicht lieferbar – wir zeigen dafür keinen Preis.'**
  String get uploadLinkUnavailable;

  /// No description provided for @uploadLinkInvalid.
  ///
  /// In de, this message translates to:
  /// **'Bitte gib einen vollständigen Link ein (https://…).'**
  String get uploadLinkInvalid;

  /// No description provided for @uploadLinkNoPrice.
  ///
  /// In de, this message translates to:
  /// **'Auf der Seite haben wir keinen Preis gefunden. Versuch den direkten Link zum Produkt.'**
  String get uploadLinkNoPrice;

  /// No description provided for @uploadLinkAmazonNotReady.
  ///
  /// In de, this message translates to:
  /// **'Amazon-Preise sind noch nicht freigeschaltet. Nimm vorerst einen anderen Shop.'**
  String get uploadLinkAmazonNotReady;

  /// No description provided for @uploadLinkAmazonUnknown.
  ///
  /// In de, this message translates to:
  /// **'Diesen Amazon-Artikel finden wir nicht.'**
  String get uploadLinkAmazonUnknown;

  /// No description provided for @uploadLinkTimeout.
  ///
  /// In de, this message translates to:
  /// **'Der Shop hat zu lange gebraucht. Versuch es gleich noch einmal.'**
  String get uploadLinkTimeout;

  /// No description provided for @uploadLinkUnreadable.
  ///
  /// In de, this message translates to:
  /// **'Die Seite konnte nicht gelesen werden. Versuch es mit dem direkten Link zum Produkt.'**
  String get uploadLinkUnreadable;

  /// No description provided for @uploadLinkSponsoredUnreadable.
  ///
  /// In de, this message translates to:
  /// **'Keine Vorschau möglich – der Link wird trotzdem unverändert übernommen.'**
  String get uploadLinkSponsoredUnreadable;

  /// No description provided for @uploadSummarySponsored.
  ///
  /// In de, this message translates to:
  /// **'Gesponsert · {brand}'**
  String uploadSummarySponsored(String brand);

  /// No description provided for @uploadSummaryCode.
  ///
  /// In de, this message translates to:
  /// **'Rabattcode: {code}'**
  String uploadSummaryCode(String code);

  /// No description provided for @reviewReasonTooDark.
  ///
  /// In de, this message translates to:
  /// **'Abgelehnt: Das Video ist zu dunkel.'**
  String get reviewReasonTooDark;

  /// No description provided for @reviewReasonProductUnclear.
  ///
  /// In de, this message translates to:
  /// **'Abgelehnt: Das Produkt ist nicht gut zu erkennen.'**
  String get reviewReasonProductUnclear;

  /// No description provided for @reviewReasonLinkMismatch.
  ///
  /// In de, this message translates to:
  /// **'Abgelehnt: Der Link passt nicht zum Produkt im Video.'**
  String get reviewReasonLinkMismatch;

  /// No description provided for @reviewReasonMissingLabel.
  ///
  /// In de, this message translates to:
  /// **'Abgelehnt: Die Werbe-Kennzeichnung fehlt.'**
  String get reviewReasonMissingLabel;

  /// No description provided for @reviewReasonOther.
  ///
  /// In de, this message translates to:
  /// **'Abgelehnt'**
  String get reviewReasonOther;

  /// No description provided for @creatorCardTitle.
  ///
  /// In de, this message translates to:
  /// **'Wishlo-Creator'**
  String get creatorCardTitle;

  /// No description provided for @creatorApplyButton.
  ///
  /// In de, this message translates to:
  /// **'Als Creator bewerben'**
  String get creatorApplyButton;

  /// No description provided for @creatorStatusPending.
  ///
  /// In de, this message translates to:
  /// **'Deine Bewerbung wird geprüft. Wir melden uns bald.'**
  String get creatorStatusPending;

  /// No description provided for @creatorAppliedOn.
  ///
  /// In de, this message translates to:
  /// **'Beworben am {date}'**
  String creatorAppliedOn(String date);

  /// No description provided for @creatorStatusAccepted.
  ///
  /// In de, this message translates to:
  /// **'Du bist Wishlo-Creator und kannst Videos hochladen.'**
  String get creatorStatusAccepted;

  /// No description provided for @creatorCommission.
  ///
  /// In de, this message translates to:
  /// **'Dein Provisionsanteil: {percent} %'**
  String creatorCommission(String percent);

  /// No description provided for @creatorStatusRejected.
  ///
  /// In de, this message translates to:
  /// **'Deine Bewerbung wurde leider abgelehnt.'**
  String get creatorStatusRejected;

  /// No description provided for @creatorRejectReason.
  ///
  /// In de, this message translates to:
  /// **'Grund: {reason}'**
  String creatorRejectReason(String reason);

  /// No description provided for @creatorApplyAgain.
  ///
  /// In de, this message translates to:
  /// **'Erneut bewerben'**
  String get creatorApplyAgain;

  /// No description provided for @creatorAdminBadge.
  ///
  /// In de, this message translates to:
  /// **'Wishlo-Team: Deine Videos gehen ohne Prüfung live.'**
  String get creatorAdminBadge;

  /// No description provided for @creatorApplyTitle.
  ///
  /// In de, this message translates to:
  /// **'Als Creator bewerben'**
  String get creatorApplyTitle;

  /// No description provided for @creatorApplyIntro.
  ///
  /// In de, this message translates to:
  /// **'Erzähl uns kurz, wer du bist. Wir prüfen jede Bewerbung persönlich.'**
  String get creatorApplyIntro;

  /// No description provided for @creatorFieldDisplayName.
  ///
  /// In de, this message translates to:
  /// **'Anzeigename'**
  String get creatorFieldDisplayName;

  /// No description provided for @creatorFieldDisplayNameHint.
  ///
  /// In de, this message translates to:
  /// **'So erscheinst du an deinen Videos'**
  String get creatorFieldDisplayNameHint;

  /// No description provided for @creatorFieldSocial.
  ///
  /// In de, this message translates to:
  /// **'Instagram- oder TikTok-Profil'**
  String get creatorFieldSocial;

  /// No description provided for @creatorFieldSocialHint.
  ///
  /// In de, this message translates to:
  /// **'instagram.com/deinname'**
  String get creatorFieldSocialHint;

  /// No description provided for @creatorFieldFollowers.
  ///
  /// In de, this message translates to:
  /// **'Follower'**
  String get creatorFieldFollowers;

  /// No description provided for @creatorFieldDescription.
  ///
  /// In de, this message translates to:
  /// **'Kurze Beschreibung'**
  String get creatorFieldDescription;

  /// No description provided for @creatorFieldDescriptionHint.
  ///
  /// In de, this message translates to:
  /// **'Welche Geschenkideen zeigst du, und für wen?'**
  String get creatorFieldDescriptionHint;

  /// No description provided for @creatorErrorDisplayName.
  ///
  /// In de, this message translates to:
  /// **'Bitte 2 bis 50 Zeichen.'**
  String get creatorErrorDisplayName;

  /// No description provided for @creatorErrorSocial.
  ///
  /// In de, this message translates to:
  /// **'Bitte einen Link zu deinem Instagram- oder TikTok-Profil.'**
  String get creatorErrorSocial;

  /// No description provided for @creatorErrorFollowers.
  ///
  /// In de, this message translates to:
  /// **'Bitte eine ganze Zahl eingeben.'**
  String get creatorErrorFollowers;

  /// No description provided for @creatorErrorDescription.
  ///
  /// In de, this message translates to:
  /// **'Bitte 10 bis 500 Zeichen.'**
  String get creatorErrorDescription;

  /// No description provided for @creatorAcceptGuidelines.
  ///
  /// In de, this message translates to:
  /// **'Ich akzeptiere die Creator-Richtlinien.'**
  String get creatorAcceptGuidelines;

  /// No description provided for @creatorAcceptTerms.
  ///
  /// In de, this message translates to:
  /// **'Ich akzeptiere die Nutzungsbedingungen für Creator, einschließlich der Lizenz für Wishlo, meine Videos in der App und für Werbung zu nutzen.'**
  String get creatorAcceptTerms;

  /// No description provided for @creatorReadGuidelines.
  ///
  /// In de, this message translates to:
  /// **'Richtlinien lesen'**
  String get creatorReadGuidelines;

  /// No description provided for @creatorReadTerms.
  ///
  /// In de, this message translates to:
  /// **'Bedingungen lesen'**
  String get creatorReadTerms;

  /// No description provided for @creatorConsentRequired.
  ///
  /// In de, this message translates to:
  /// **'Bitte stimme beiden Punkten zu.'**
  String get creatorConsentRequired;

  /// No description provided for @creatorSubmit.
  ///
  /// In de, this message translates to:
  /// **'Bewerbung absenden'**
  String get creatorSubmit;

  /// No description provided for @creatorSubmitted.
  ///
  /// In de, this message translates to:
  /// **'Danke! Deine Bewerbung ist eingegangen.'**
  String get creatorSubmitted;

  /// No description provided for @creatorAlreadyPending.
  ///
  /// In de, this message translates to:
  /// **'Du hast dich schon beworben. Wir prüfen gerade.'**
  String get creatorAlreadyPending;

  /// No description provided for @creatorGuidelinesTitle.
  ///
  /// In de, this message translates to:
  /// **'Creator-Richtlinien'**
  String get creatorGuidelinesTitle;

  /// No description provided for @creatorGuidelinesText.
  ///
  /// In de, this message translates to:
  /// **'• Zeig echte Produkte, die du selbst empfehlen würdest.\n• Hochformat, 10 bis 60 Sekunden, gut beleuchtet, das Produkt ist klar zu erkennen.\n• Shop-Links führen genau zum gezeigten Produkt.\n• Bezahlte Kooperationen lädst du immer als „Gesponsert“ hoch. Wishlo kennzeichnet sie als Werbung.\n• Keine Preise ins Video schreiben – Wishlo zeigt aktuelle Preise selbst an.\n• Musik, Bilder und Marken nur, wenn du die Rechte daran hast.\n• Keine Gewalt, kein Hass, keine gefährlichen Produkte, keine Kinder ohne Einwilligung der Eltern.\n• Jedes Video wird vor der Veröffentlichung geprüft. Verstöße können zur Löschung von Videos oder zum Ende der Zusammenarbeit führen.'**
  String get creatorGuidelinesText;

  /// No description provided for @creatorTermsTitle.
  ///
  /// In de, this message translates to:
  /// **'Nutzungsbedingungen für Creator'**
  String get creatorTermsTitle;

  /// No description provided for @creatorTermsText.
  ///
  /// In de, this message translates to:
  /// **'1. Lizenz: Du räumst Wishlo das einfache, unentgeltliche, räumlich unbeschränkte Recht ein, deine hochgeladenen Videos in der App zu zeigen, technisch anzupassen (z. B. Format, Vorschaubild) und für Werbung für Wishlo zu nutzen, auch in sozialen Medien und Anzeigen. Löschst du ein Video, endet die Nutzung in der App; bereits laufende Werbung darf bis zu ihrem Ende weiterlaufen.\n2. Rechte: Du versicherst, dass du alle Rechte an deinen Videos hast und dass gezeigte Personen einverstanden sind.\n3. Provision: Du erhältst deinen vereinbarten Anteil (Standard 70 %) an der Provision, die Wishlo für Käufe über deine Videos erhält, sobald der Shop den Kauf bestätigt hat. Ausgezahlt wird monatlich ab 25 €. Käufe bei Amazon lassen sich keinem Video zuordnen und werden nicht beteiligt.\n4. Steuern: Für die Versteuerung deiner Einnahmen bist du selbst verantwortlich.\n5. Prüfung: Wishlo prüft jedes Video und darf Videos ablehnen oder entfernen sowie die Zusammenarbeit mit einer Frist von 14 Tagen, bei Verstößen sofort, beenden.'**
  String get creatorTermsText;

  /// No description provided for @uploadCreatorsOnly.
  ///
  /// In de, this message translates to:
  /// **'Videos laden bei Wishlo nur Creator hoch. Bewirb dich – wir prüfen jede Bewerbung persönlich.'**
  String get uploadCreatorsOnly;

  /// No description provided for @uploadCreatorPending.
  ///
  /// In de, this message translates to:
  /// **'Deine Creator-Bewerbung wird noch geprüft. Danach kannst du hier Videos hochladen.'**
  String get uploadCreatorPending;

  /// No description provided for @feedPriceFromAt.
  ///
  /// In de, this message translates to:
  /// **'ab {price} bei {shop}'**
  String feedPriceFromAt(String price, String shop);

  /// No description provided for @priceStandToday.
  ///
  /// In de, this message translates to:
  /// **'Stand: heute'**
  String get priceStandToday;

  /// No description provided for @feedToShop.
  ///
  /// In de, this message translates to:
  /// **'Zum Shop'**
  String get feedToShop;

  /// No description provided for @feedMoreShops.
  ///
  /// In de, this message translates to:
  /// **'Weitere Shops'**
  String get feedMoreShops;

  /// No description provided for @feedAffiliateNote.
  ///
  /// In de, this message translates to:
  /// **'Anzeige · Provisionslink'**
  String get feedAffiliateNote;

  /// No description provided for @feedBought.
  ///
  /// In de, this message translates to:
  /// **'Ich hab\'s gekauft'**
  String get feedBought;

  /// No description provided for @feedBoughtDone.
  ///
  /// In de, this message translates to:
  /// **'Besorgt'**
  String get feedBoughtDone;

  /// No description provided for @feedBoughtSnack.
  ///
  /// In de, this message translates to:
  /// **'Jetzt unter „Hab ich schon“'**
  String get feedBoughtSnack;

  /// No description provided for @actionUndo.
  ///
  /// In de, this message translates to:
  /// **'Rückgängig'**
  String get actionUndo;

  /// No description provided for @feedDiscountCode.
  ///
  /// In de, this message translates to:
  /// **'Rabattcode'**
  String get feedDiscountCode;

  /// No description provided for @feedCopyCode.
  ///
  /// In de, this message translates to:
  /// **'Kopieren'**
  String get feedCopyCode;

  /// No description provided for @feedCodeCopied.
  ///
  /// In de, this message translates to:
  /// **'Code kopiert'**
  String get feedCodeCopied;

  /// No description provided for @shopsTitle.
  ///
  /// In de, this message translates to:
  /// **'Weitere Shops'**
  String get shopsTitle;

  /// No description provided for @shopsEmpty.
  ///
  /// In de, this message translates to:
  /// **'Für dieses Video gibt es gerade keine Shop-Links.'**
  String get shopsEmpty;

  /// No description provided for @shopsUnavailable.
  ///
  /// In de, this message translates to:
  /// **'Gerade nicht lieferbar'**
  String get shopsUnavailable;

  /// No description provided for @shopsAffiliateHint.
  ///
  /// In de, this message translates to:
  /// **'Provisionslinks: Kaufst du darüber, erhält Wishlo eventuell eine Provision. Dein Preis ändert sich nicht. Preise ohne Versand, Reihenfolge nach Preis.'**
  String get shopsAffiliateHint;

  /// No description provided for @feedBudget.
  ///
  /// In de, this message translates to:
  /// **'Budget'**
  String get feedBudget;

  /// No description provided for @feedBudgetHint.
  ///
  /// In de, this message translates to:
  /// **'Zeigt nur Videos mit aktuellem Preis in diesem Bereich.'**
  String get feedBudgetHint;

  /// No description provided for @feedBudgetAll.
  ///
  /// In de, this message translates to:
  /// **'Alle Preise'**
  String get feedBudgetAll;

  /// No description provided for @budgetUnder25.
  ///
  /// In de, this message translates to:
  /// **'unter 25 €'**
  String get budgetUnder25;

  /// No description provided for @budget25to50.
  ///
  /// In de, this message translates to:
  /// **'25–50 €'**
  String get budget25to50;

  /// No description provided for @budget50to100.
  ///
  /// In de, this message translates to:
  /// **'50–100 €'**
  String get budget50to100;

  /// No description provided for @budgetOver100.
  ///
  /// In de, this message translates to:
  /// **'über 100 €'**
  String get budgetOver100;

  /// No description provided for @feedBudgetEmpty.
  ///
  /// In de, this message translates to:
  /// **'Keine Videos in diesem Budget.'**
  String get feedBudgetEmpty;

  /// No description provided for @feedBudgetReset.
  ///
  /// In de, this message translates to:
  /// **'Filter zurücksetzen'**
  String get feedBudgetReset;

  /// No description provided for @creatorEarningsButton.
  ///
  /// In de, this message translates to:
  /// **'Einnahmen'**
  String get creatorEarningsButton;

  /// No description provided for @earningsTitle.
  ///
  /// In de, this message translates to:
  /// **'Deine Einnahmen'**
  String get earningsTitle;

  /// No description provided for @earningsShare.
  ///
  /// In de, this message translates to:
  /// **'Du bekommst {percent} % der Provision, die Wishlo für Käufe über deine Videos erhält.'**
  String earningsShare(String percent);

  /// No description provided for @earningsClicks.
  ///
  /// In de, this message translates to:
  /// **'Klicks'**
  String get earningsClicks;

  /// No description provided for @earningsPurchases.
  ///
  /// In de, this message translates to:
  /// **'Käufe'**
  String get earningsPurchases;

  /// No description provided for @earningsOpen.
  ///
  /// In de, this message translates to:
  /// **'Offen'**
  String get earningsOpen;

  /// No description provided for @earningsOpenHint.
  ///
  /// In de, this message translates to:
  /// **'Vom Shop noch nicht bestätigt'**
  String get earningsOpenHint;

  /// No description provided for @earningsConfirmed.
  ///
  /// In de, this message translates to:
  /// **'Bestätigt'**
  String get earningsConfirmed;

  /// No description provided for @earningsPayable.
  ///
  /// In de, this message translates to:
  /// **'Auszahlbar'**
  String get earningsPayable;

  /// No description provided for @earningsPaid.
  ///
  /// In de, this message translates to:
  /// **'Ausgezahlt'**
  String get earningsPaid;

  /// No description provided for @earningsRules.
  ///
  /// In de, this message translates to:
  /// **'Ausgezahlt wird nur bestätigte Provision nach Ablauf der Rückgabefrist ({days} Tage), einmal im Monat ab {min}.'**
  String earningsRules(int days, String min);

  /// No description provided for @earningsAmazonNote.
  ///
  /// In de, this message translates to:
  /// **'Amazon: Käufe über Amazon-Links können wir keinem Video zuordnen, weil Amazon keine Kennung je Klick erlaubt. Sie erscheinen hier deshalb nicht und werden nicht an Creator ausgezahlt.'**
  String get earningsAmazonNote;

  /// No description provided for @earningsSponsoredNote.
  ///
  /// In de, this message translates to:
  /// **'Gesponserte Videos: Wir zählen nur die Klicks. Deine Vergütung läuft über deinen Deal mit der Marke.'**
  String get earningsSponsoredNote;

  /// No description provided for @earningsVideos.
  ///
  /// In de, this message translates to:
  /// **'Je Video'**
  String get earningsVideos;

  /// No description provided for @earningsVideoStats.
  ///
  /// In de, this message translates to:
  /// **'{clicks} Klicks · {purchases} Käufe'**
  String earningsVideoStats(int clicks, int purchases);

  /// No description provided for @earningsVideoMoney.
  ///
  /// In de, this message translates to:
  /// **'offen {open} · bestätigt {confirmed}'**
  String earningsVideoMoney(String open, String confirmed);

  /// No description provided for @earningsSponsoredTag.
  ///
  /// In de, this message translates to:
  /// **'Gesponsert'**
  String get earningsSponsoredTag;

  /// No description provided for @earningsNoVideos.
  ///
  /// In de, this message translates to:
  /// **'Noch keine Videos.'**
  String get earningsNoVideos;

  /// No description provided for @earningsPayouts.
  ///
  /// In de, this message translates to:
  /// **'Auszahlungen'**
  String get earningsPayouts;

  /// No description provided for @earningsPayoutPaid.
  ///
  /// In de, this message translates to:
  /// **'überwiesen'**
  String get earningsPayoutPaid;

  /// No description provided for @earningsPayoutPending.
  ///
  /// In de, this message translates to:
  /// **'in Bearbeitung'**
  String get earningsPayoutPending;

  /// No description provided for @earningsPayoutFailed.
  ///
  /// In de, this message translates to:
  /// **'fehlgeschlagen – neuer Versuch im nächsten Monat'**
  String get earningsPayoutFailed;

  /// No description provided for @earningsAccountTitle.
  ///
  /// In de, this message translates to:
  /// **'Auszahlungskonto'**
  String get earningsAccountTitle;

  /// No description provided for @earningsAccountMissing.
  ///
  /// In de, this message translates to:
  /// **'Damit wir dir Geld überweisen können, richte einmalig dein Auszahlungskonto bei unserem Zahlungsdienstleister Stripe ein.'**
  String get earningsAccountMissing;

  /// No description provided for @earningsAccountPending.
  ///
  /// In de, this message translates to:
  /// **'Stripe prüft noch deine Angaben.'**
  String get earningsAccountPending;

  /// No description provided for @earningsAccountRestricted.
  ///
  /// In de, this message translates to:
  /// **'Stripe braucht noch Angaben von dir.'**
  String get earningsAccountRestricted;

  /// No description provided for @earningsAccountVerified.
  ///
  /// In de, this message translates to:
  /// **'Auszahlungskonto ist eingerichtet.'**
  String get earningsAccountVerified;

  /// No description provided for @earningsAccountSetup.
  ///
  /// In de, this message translates to:
  /// **'Konto einrichten'**
  String get earningsAccountSetup;

  /// No description provided for @earningsAccountContinue.
  ///
  /// In de, this message translates to:
  /// **'Angaben vervollständigen'**
  String get earningsAccountContinue;

  /// No description provided for @reportReasonMisleading.
  ///
  /// In de, this message translates to:
  /// **'Preis, Link oder Produkt stimmt nicht'**
  String get reportReasonMisleading;

  /// No description provided for @reportReasonUndisclosedAd.
  ///
  /// In de, this message translates to:
  /// **'Werbung nicht gekennzeichnet'**
  String get reportReasonUndisclosedAd;

  /// No description provided for @reportDetailsOptional.
  ///
  /// In de, this message translates to:
  /// **'Was genau? (optional)'**
  String get reportDetailsOptional;

  /// No description provided for @reportDetailsRequired.
  ///
  /// In de, this message translates to:
  /// **'Was genau?'**
  String get reportDetailsRequired;

  /// No description provided for @reportDetailsHint.
  ///
  /// In de, this message translates to:
  /// **'Beschreib kurz, was nicht stimmt'**
  String get reportDetailsHint;

  /// No description provided for @reportVideoInfo.
  ///
  /// In de, this message translates to:
  /// **'Wir prüfen jede Meldung. Melden mehrere Personen ein Video, nehmen wir es bis zur Prüfung offline.'**
  String get reportVideoInfo;

  /// No description provided for @reportSubmit.
  ///
  /// In de, this message translates to:
  /// **'Melden'**
  String get reportSubmit;

  /// No description provided for @moderationReported.
  ///
  /// In de, this message translates to:
  /// **'Gemeldet – wird geprüft. Mehrere Personen haben das Video gemeldet; es ist bis zur Prüfung offline.'**
  String get moderationReported;

  /// No description provided for @settingsMyReports.
  ///
  /// In de, this message translates to:
  /// **'Meine Meldungen'**
  String get settingsMyReports;

  /// No description provided for @settingsMyReportsHint.
  ///
  /// In de, this message translates to:
  /// **'Stand und Entscheidung zu deinen Meldungen'**
  String get settingsMyReportsHint;

  /// No description provided for @myReportsTitle.
  ///
  /// In de, this message translates to:
  /// **'Meine Meldungen'**
  String get myReportsTitle;

  /// No description provided for @myReportsEmpty.
  ///
  /// In de, this message translates to:
  /// **'Du hast noch nichts gemeldet.'**
  String get myReportsEmpty;

  /// No description provided for @myReportsOpen.
  ///
  /// In de, this message translates to:
  /// **'Eingegangen – wartet auf Prüfung'**
  String get myReportsOpen;

  /// No description provided for @myReportsInReview.
  ///
  /// In de, this message translates to:
  /// **'In Prüfung – der Inhalt ist bis dahin offline'**
  String get myReportsInReview;

  /// No description provided for @myReportsResolved.
  ///
  /// In de, this message translates to:
  /// **'Entschieden: Wir haben Maßnahmen ergriffen'**
  String get myReportsResolved;

  /// No description provided for @myReportsRejected.
  ///
  /// In de, this message translates to:
  /// **'Entschieden: kein Verstoß festgestellt'**
  String get myReportsRejected;

  /// No description provided for @myReportsReceived.
  ///
  /// In de, this message translates to:
  /// **'Gemeldet {when}'**
  String myReportsReceived(String when);

  /// No description provided for @myReportsDecided.
  ///
  /// In de, this message translates to:
  /// **'Entschieden {when}'**
  String myReportsDecided(String when);

  /// No description provided for @myReportsDetails.
  ///
  /// In de, this message translates to:
  /// **'Deine Beschreibung: „{text}“'**
  String myReportsDetails(String text);

  /// No description provided for @feedCodeShort.
  ///
  /// In de, this message translates to:
  /// **'Code {code}'**
  String feedCodeShort(String code);

  /// No description provided for @feedWhereCheapest.
  ///
  /// In de, this message translates to:
  /// **'Wo am günstigsten?'**
  String get feedWhereCheapest;

  /// No description provided for @manageInviteTitle.
  ///
  /// In de, this message translates to:
  /// **'Profil mitpflegen'**
  String get manageInviteTitle;

  /// No description provided for @manageInviteText.
  ///
  /// In de, this message translates to:
  /// **'Du wurdest eingeladen, ein Profil mitzupflegen. Danach siehst du seine Wünsche und kannst sie mit bearbeiten.'**
  String get manageInviteText;

  /// No description provided for @manageInviteAccept.
  ///
  /// In de, this message translates to:
  /// **'Mitpflegen'**
  String get manageInviteAccept;

  /// No description provided for @fitNeedsTraits.
  ///
  /// In de, this message translates to:
  /// **'Für {name} gibt es noch keinen Steckbrief.'**
  String fitNeedsTraits(String name);

  /// No description provided for @fitNoMatch.
  ///
  /// In de, this message translates to:
  /// **'Leute wie {name} wünschen sich das bisher nicht.'**
  String fitNoMatch(String name);

  /// No description provided for @fitReasonSimilarPeople.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Person mit gleichem Steckbrief wünscht sich das} other{{count} Leute mit gleichem Steckbrief wünschen sich das}}'**
  String fitReasonSimilarPeople(int count);

  /// No description provided for @fitHintTraits.
  ///
  /// In de, this message translates to:
  /// **'Geschätzt aus dem Steckbrief: was sich Leute mit den gleichen Eigenschaften wünschen. {name} erfährt davon nichts.'**
  String fitHintTraits(String name);

  /// No description provided for @traitsFill.
  ///
  /// In de, this message translates to:
  /// **'Steckbrief ausfüllen'**
  String get traitsFill;

  /// No description provided for @traitsEdit.
  ///
  /// In de, this message translates to:
  /// **'Steckbrief bearbeiten'**
  String get traitsEdit;

  /// No description provided for @traitsTitle.
  ///
  /// In de, this message translates to:
  /// **'Steckbrief von {name}'**
  String traitsTitle(String name);

  /// No description provided for @traitsTitleOwn.
  ///
  /// In de, this message translates to:
  /// **'Mein Steckbrief'**
  String get traitsTitleOwn;

  /// No description provided for @traitsIntro.
  ///
  /// In de, this message translates to:
  /// **'{name} hat kein Wishlo und kann nichts liken. Beschreib {name} kurz – in Entdecken siehst du dann, was sich Leute mit den gleichen Eigenschaften wünschen.'**
  String traitsIntro(String name);

  /// No description provided for @traitsIntroOwn.
  ///
  /// In de, this message translates to:
  /// **'Freiwillig. Deine Antworten sieht niemand; sie helfen nur anonym dabei, Leuten ohne App passende Ideen vorzuschlagen.'**
  String get traitsIntroOwn;

  /// No description provided for @traitsUpTo.
  ///
  /// In de, this message translates to:
  /// **'bis zu {count}'**
  String traitsUpTo(int count);

  /// No description provided for @traitsSaved.
  ///
  /// In de, this message translates to:
  /// **'Steckbrief gespeichert'**
  String get traitsSaved;

  /// No description provided for @traitsMinHint.
  ///
  /// In de, this message translates to:
  /// **'Mindestens {count} Antworten, damit es Vorschläge gibt.'**
  String traitsMinHint(int count);

  /// No description provided for @traitQAge.
  ///
  /// In de, this message translates to:
  /// **'Alter'**
  String get traitQAge;

  /// No description provided for @traitQLeisure.
  ///
  /// In de, this message translates to:
  /// **'Freizeit am liebsten'**
  String get traitQLeisure;

  /// No description provided for @traitQStyle.
  ///
  /// In de, this message translates to:
  /// **'Stil'**
  String get traitQStyle;

  /// No description provided for @traitQSocial.
  ///
  /// In de, this message translates to:
  /// **'Eher …'**
  String get traitQSocial;

  /// No description provided for @traitQGift.
  ///
  /// In de, this message translates to:
  /// **'Freut sich am meisten über'**
  String get traitQGift;

  /// No description provided for @traitQTopic.
  ///
  /// In de, this message translates to:
  /// **'Interessen'**
  String get traitQTopic;

  /// No description provided for @traitAge18_29.
  ///
  /// In de, this message translates to:
  /// **'18–29'**
  String get traitAge18_29;

  /// No description provided for @traitAge30_49.
  ///
  /// In de, this message translates to:
  /// **'30–49'**
  String get traitAge30_49;

  /// No description provided for @traitAge50_64.
  ///
  /// In de, this message translates to:
  /// **'50–64'**
  String get traitAge50_64;

  /// No description provided for @traitAge65Plus.
  ///
  /// In de, this message translates to:
  /// **'65+'**
  String get traitAge65Plus;

  /// No description provided for @traitLeisureCozy.
  ///
  /// In de, this message translates to:
  /// **'Gemütlich zu Hause'**
  String get traitLeisureCozy;

  /// No description provided for @traitLeisureActive.
  ///
  /// In de, this message translates to:
  /// **'Sportlich & draußen'**
  String get traitLeisureActive;

  /// No description provided for @traitLeisureTravel.
  ///
  /// In de, this message translates to:
  /// **'Unterwegs & reisen'**
  String get traitLeisureTravel;

  /// No description provided for @traitLeisureCreative.
  ///
  /// In de, this message translates to:
  /// **'Kreativ & handwerklich'**
  String get traitLeisureCreative;

  /// No description provided for @traitStylePractical.
  ///
  /// In de, this message translates to:
  /// **'Schlicht & praktisch'**
  String get traitStylePractical;

  /// No description provided for @traitStyleClassic.
  ///
  /// In de, this message translates to:
  /// **'Klassisch'**
  String get traitStyleClassic;

  /// No description provided for @traitStyleModern.
  ///
  /// In de, this message translates to:
  /// **'Modern'**
  String get traitStyleModern;

  /// No description provided for @traitStyleQuirky.
  ///
  /// In de, this message translates to:
  /// **'Ausgefallen'**
  String get traitStyleQuirky;

  /// No description provided for @traitSocialQuiet.
  ///
  /// In de, this message translates to:
  /// **'Ruhig'**
  String get traitSocialQuiet;

  /// No description provided for @traitSocialOutgoing.
  ///
  /// In de, this message translates to:
  /// **'Gesellig'**
  String get traitSocialOutgoing;

  /// No description provided for @traitGiftExperience.
  ///
  /// In de, this message translates to:
  /// **'Erlebnisse'**
  String get traitGiftExperience;

  /// No description provided for @traitGiftUseful.
  ///
  /// In de, this message translates to:
  /// **'Nützliches'**
  String get traitGiftUseful;

  /// No description provided for @traitGiftPersonal.
  ///
  /// In de, this message translates to:
  /// **'Persönliches'**
  String get traitGiftPersonal;

  /// No description provided for @traitGiftTreat.
  ///
  /// In de, this message translates to:
  /// **'Genuss'**
  String get traitGiftTreat;

  /// No description provided for @traitTopicCooking.
  ///
  /// In de, this message translates to:
  /// **'Kochen & Backen'**
  String get traitTopicCooking;

  /// No description provided for @traitTopicGarden.
  ///
  /// In de, this message translates to:
  /// **'Garten & Pflanzen'**
  String get traitTopicGarden;

  /// No description provided for @traitTopicTech.
  ///
  /// In de, this message translates to:
  /// **'Technik'**
  String get traitTopicTech;

  /// No description provided for @traitTopicBooks.
  ///
  /// In de, this message translates to:
  /// **'Bücher'**
  String get traitTopicBooks;

  /// No description provided for @traitTopicSport.
  ///
  /// In de, this message translates to:
  /// **'Sport'**
  String get traitTopicSport;

  /// No description provided for @traitTopicBeauty.
  ///
  /// In de, this message translates to:
  /// **'Pflege & Wellness'**
  String get traitTopicBeauty;

  /// No description provided for @traitTopicMusic.
  ///
  /// In de, this message translates to:
  /// **'Musik'**
  String get traitTopicMusic;

  /// No description provided for @traitTopicHome.
  ///
  /// In de, this message translates to:
  /// **'Wohnen & Deko'**
  String get traitTopicHome;

  /// No description provided for @contactTabTraits.
  ///
  /// In de, this message translates to:
  /// **'Steckbrief'**
  String get contactTabTraits;

  /// No description provided for @contactTraitsEmpty.
  ///
  /// In de, this message translates to:
  /// **'Noch kein Steckbrief. Füll ihn aus – dann zeigt dir Entdecken Ideen, die sich Leute wie {name} wünschen.'**
  String contactTraitsEmpty(String name);

  /// No description provided for @contactDiscoverIdeas.
  ///
  /// In de, this message translates to:
  /// **'Ideen für {name} entdecken'**
  String contactDiscoverIdeas(String name);

  /// No description provided for @contactDiscoverHint.
  ///
  /// In de, this message translates to:
  /// **'In Entdecken wischst du durch das, was sich Leute mit dem gleichen Steckbrief wünschen.'**
  String get contactDiscoverHint;

  /// No description provided for @feedPickContacts.
  ///
  /// In de, this message translates to:
  /// **'Ohne App'**
  String get feedPickContacts;

  /// No description provided for @feedContactNoTraits.
  ///
  /// In de, this message translates to:
  /// **'Füll zuerst den Steckbrief für {name} aus, dann siehst du hier passende Ideen.'**
  String feedContactNoTraits(String name);

  /// No description provided for @feedContactEmpty.
  ///
  /// In de, this message translates to:
  /// **'Noch keine Ideen für {name}. Sobald sich Leute mit dem gleichen Steckbrief etwas wünschen, erscheint es hier.'**
  String feedContactEmpty(String name);

  /// No description provided for @feedContactSuggested.
  ///
  /// In de, this message translates to:
  /// **'Wünschen sich Leute wie {name}'**
  String feedContactSuggested(String name);

  /// No description provided for @fitReasonSimilarPeopleUnhappy.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Person mit gleichem Steckbrief hat es nicht gefallen} other{{count} Leuten mit gleichem Steckbrief hat es nicht gefallen}}'**
  String fitReasonSimilarPeopleUnhappy(int count);

  /// No description provided for @feedContactOnList.
  ///
  /// In de, this message translates to:
  /// **'Steht auf {name}s Liste'**
  String feedContactOnList(String name);

  /// No description provided for @ideaGiven.
  ///
  /// In de, this message translates to:
  /// **'Verschenkt'**
  String get ideaGiven;

  /// No description provided for @ideaStartGroup.
  ///
  /// In de, this message translates to:
  /// **'Gruppe starten'**
  String get ideaStartGroup;

  /// No description provided for @ideaGivenAsk.
  ///
  /// In de, this message translates to:
  /// **'{name} wird gefragt, wie es gefällt.'**
  String ideaGivenAsk(String name);

  /// No description provided for @giftFeedbackTitleMe.
  ///
  /// In de, this message translates to:
  /// **'Wie gefällt dir {product}?'**
  String giftFeedbackTitleMe(String product);

  /// No description provided for @giftFeedbackFrom.
  ///
  /// In de, this message translates to:
  /// **'Geschenk von {name}'**
  String giftFeedbackFrom(String name);

  /// No description provided for @giftFeedbackTitleFor.
  ///
  /// In de, this message translates to:
  /// **'Wie kam {product} bei {name} an?'**
  String giftFeedbackTitleFor(String product, String name);

  /// No description provided for @giftFeedbackHint.
  ///
  /// In de, this message translates to:
  /// **'Deine Antwort hilft anderen beim Schenken – anonym.'**
  String get giftFeedbackHint;

  /// No description provided for @giftFeedbackRate.
  ///
  /// In de, this message translates to:
  /// **'Bewerten'**
  String get giftFeedbackRate;

  /// No description provided for @giftFeedbackThanks.
  ///
  /// In de, this message translates to:
  /// **'Danke! Das fließt in Empfehlungen ein.'**
  String get giftFeedbackThanks;

  /// No description provided for @contactWishesTab.
  ///
  /// In de, this message translates to:
  /// **'Wünsche'**
  String get contactWishesTab;

  /// No description provided for @contactTraitsBanner.
  ///
  /// In de, this message translates to:
  /// **'Füll den Steckbrief für {name} aus – dann siehst du in Entdecken passende Ideen und bei jeder Idee, ob sie passt.'**
  String contactTraitsBanner(String name);

  /// No description provided for @giftFeedbackFromGroup.
  ///
  /// In de, this message translates to:
  /// **'Gemeinsames Geschenk, organisiert von {name}'**
  String giftFeedbackFromGroup(String name);

  /// No description provided for @wishSourceTitle.
  ///
  /// In de, this message translates to:
  /// **'Woher weißt du das?'**
  String get wishSourceTitle;

  /// No description provided for @wishSourceSaid.
  ///
  /// In de, this message translates to:
  /// **'{name} hat es mir gesagt'**
  String wishSourceSaid(String name);

  /// No description provided for @wishSourceNoticed.
  ///
  /// In de, this message translates to:
  /// **'Hab ich selbst mitbekommen'**
  String get wishSourceNoticed;

  /// No description provided for @wishSourceOther.
  ///
  /// In de, this message translates to:
  /// **'Jemand anderes hat es mir gesagt'**
  String get wishSourceOther;

  /// No description provided for @wishSourceOtherName.
  ///
  /// In de, this message translates to:
  /// **'Wer hat es dir gesagt?'**
  String get wishSourceOtherName;

  /// No description provided for @wishSourceLater.
  ///
  /// In de, this message translates to:
  /// **'Später'**
  String get wishSourceLater;

  /// No description provided for @wishSourceSave.
  ///
  /// In de, this message translates to:
  /// **'Speichern'**
  String get wishSourceSave;

  /// No description provided for @wishSourceLabel.
  ///
  /// In de, this message translates to:
  /// **'Woher'**
  String get wishSourceLabel;

  /// No description provided for @wishSourceMissing.
  ///
  /// In de, this message translates to:
  /// **'Woher? Antippen'**
  String get wishSourceMissing;

  /// No description provided for @wishSourceToYou.
  ///
  /// In de, this message translates to:
  /// **'{name} hat es dir gesagt'**
  String wishSourceToYou(String name);

  /// No description provided for @wishSourceToOther.
  ///
  /// In de, this message translates to:
  /// **'{name} hat es {by} gesagt'**
  String wishSourceToOther(String name, String by);

  /// No description provided for @wishSourceNoticedYou.
  ///
  /// In de, this message translates to:
  /// **'Du hast es mitbekommen'**
  String get wishSourceNoticedYou;

  /// No description provided for @wishSourceNoticedOther.
  ///
  /// In de, this message translates to:
  /// **'{by} hat es mitbekommen'**
  String wishSourceNoticedOther(String by);

  /// No description provided for @wishSourceAddedBy.
  ///
  /// In de, this message translates to:
  /// **'Eingetragen von {by}'**
  String wishSourceAddedBy(String by);

  /// No description provided for @wishSourceHint.
  ///
  /// In de, this message translates to:
  /// **'Damit du später noch weißt, woher die Idee kommt.'**
  String get wishSourceHint;

  /// No description provided for @wishCustomTitleFor.
  ///
  /// In de, this message translates to:
  /// **'Wunsch für {name} eintragen'**
  String wishCustomTitleFor(String name);

  /// No description provided for @wishCustomHintFor.
  ///
  /// In de, this message translates to:
  /// **'Schreib auf, was sich {name} wünscht – auch wenn es das hier nicht als Produkt gibt.'**
  String wishCustomHintFor(String name);

  /// No description provided for @wishCustomNameFor.
  ///
  /// In de, this message translates to:
  /// **'Was wünscht sich {name}?'**
  String wishCustomNameFor(String name);

  /// No description provided for @feedLikeHint.
  ///
  /// In de, this message translates to:
  /// **'Gefällt dir – dein Feed lernt daraus. Auf deine Wunschliste kommt es nur mit „Wünsch ich mir“.'**
  String get feedLikeHint;

  /// No description provided for @feedLikeHintEarmark.
  ///
  /// In de, this message translates to:
  /// **'Für {name} merken'**
  String feedLikeHintEarmark(String name);

  /// No description provided for @feedBrowsingAt.
  ///
  /// In de, this message translates to:
  /// **'Du stöberst bei {name} · deine Likes zählen für dich'**
  String feedBrowsingAt(String name);

  /// No description provided for @feedLikesForYou.
  ///
  /// In de, this message translates to:
  /// **'Deine Likes zählen für dich'**
  String get feedLikesForYou;

  /// No description provided for @giftFeedbackDontKnow.
  ///
  /// In de, this message translates to:
  /// **'Weiß ich nicht'**
  String get giftFeedbackDontKnow;

  /// No description provided for @giftFeedbackNoRating.
  ///
  /// In de, this message translates to:
  /// **'Lieber nicht bewerten'**
  String get giftFeedbackNoRating;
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
      <String>['de', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'de':
      return AppLocalizationsDe();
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
