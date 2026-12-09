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

  /// Name der App
  ///
  /// In de, this message translates to:
  /// **'Wishlo'**
  String get appTitle;

  /// Tab-Leiste: Video-Feed
  ///
  /// In de, this message translates to:
  /// **'Entdecken'**
  String get navFeed;

  /// Tab-Leiste: eigenes Wunschprofil
  ///
  /// In de, this message translates to:
  /// **'Profil'**
  String get navProfile;

  /// Tab-Leiste: Einstellungen
  ///
  /// In de, this message translates to:
  /// **'Einstellungen'**
  String get navSettings;

  /// Feed-Tab mit Empfehlungen
  ///
  /// In de, this message translates to:
  /// **'Für dich'**
  String get feedTabForYou;

  /// Feed-Tab mit Videos und Likes von Freunden
  ///
  /// In de, this message translates to:
  /// **'Freunde'**
  String get feedTabFriends;

  /// Platzhalter, solange der Feed leer ist
  ///
  /// In de, this message translates to:
  /// **'Hier erscheinen bald Geschenkideen.'**
  String get feedEmpty;

  /// Platzhalter für das leere Wunschprofil
  ///
  /// In de, this message translates to:
  /// **'Dein Wunschprofil entsteht aus deinen Likes.'**
  String get profileEmpty;

  /// Platzhalter für die Einstellungen
  ///
  /// In de, this message translates to:
  /// **'Einstellungen folgen.'**
  String get settingsEmpty;

  /// Überschrift der Anmeldung
  ///
  /// In de, this message translates to:
  /// **'Willkommen bei Wishlo'**
  String get loginTitle;

  /// Untertitel der Anmeldung (Kernversprechen)
  ///
  /// In de, this message translates to:
  /// **'Nie wieder raten, was jemand will.'**
  String get loginSubtitle;

  /// Überschrift des Onboardings
  ///
  /// In de, this message translates to:
  /// **'Erzähl uns kurz von dir'**
  String get onboardingTitle;

  /// Hinweis im Feed, wenn ein Kinderprofil aktiv ist
  ///
  /// In de, this message translates to:
  /// **'Du likst gerade für {name}'**
  String kidModeLabel(String name);

  /// Allgemeine Fehlermeldung
  ///
  /// In de, this message translates to:
  /// **'Da ist etwas schiefgelaufen. Bitte versuch es noch einmal.'**
  String get errorGeneric;

  /// Netzwerkfehler
  ///
  /// In de, this message translates to:
  /// **'Keine Verbindung. Prüf dein Internet.'**
  String get errorNetwork;

  /// Fehlende Berechtigung (RLS)
  ///
  /// In de, this message translates to:
  /// **'Dafür fehlt dir die Berechtigung.'**
  String get errorNotAllowed;

  /// Nicht angemeldet
  ///
  /// In de, this message translates to:
  /// **'Bitte melde dich an.'**
  String get errorNotSignedIn;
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
