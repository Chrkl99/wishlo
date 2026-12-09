// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Wishlo';

  @override
  String get navFeed => 'Discover';

  @override
  String get navProfile => 'Profile';

  @override
  String get navSettings => 'Settings';

  @override
  String get feedTabForYou => 'For you';

  @override
  String get feedTabFriends => 'Friends';

  @override
  String get feedEmpty => 'Gift ideas will appear here soon.';

  @override
  String get profileEmpty => 'Your wish profile grows from your likes.';

  @override
  String get settingsEmpty => 'Settings are coming.';

  @override
  String get loginTitle => 'Welcome to Wishlo';

  @override
  String get loginSubtitle => 'Never guess what someone wants again.';

  @override
  String get onboardingTitle => 'Tell us a bit about you';

  @override
  String kidModeLabel(String name) {
    return 'You\'re liking for $name';
  }

  @override
  String get errorGeneric => 'Something went wrong. Please try again.';

  @override
  String get errorNetwork => 'No connection. Check your internet.';

  @override
  String get errorNotAllowed => 'You don\'t have permission for that.';

  @override
  String get errorNotSignedIn => 'Please sign in.';
}
