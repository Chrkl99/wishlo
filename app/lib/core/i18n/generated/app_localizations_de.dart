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
  String get profileEmpty => 'Dein Wunschprofil entsteht aus deinen Likes.';

  @override
  String get settingsEmpty => 'Einstellungen folgen.';

  @override
  String get loginTitle => 'Willkommen bei Wishlo';

  @override
  String get loginSubtitle => 'Nie wieder raten, was jemand will.';

  @override
  String get onboardingTitle => 'Erzähl uns kurz von dir';

  @override
  String kidModeLabel(String name) {
    return 'Du likst gerade für $name';
  }

  @override
  String get errorGeneric =>
      'Da ist etwas schiefgelaufen. Bitte versuch es noch einmal.';

  @override
  String get errorNetwork => 'Keine Verbindung. Prüf dein Internet.';

  @override
  String get errorNotAllowed => 'Dafür fehlt dir die Berechtigung.';

  @override
  String get errorNotSignedIn => 'Bitte melde dich an.';
}
