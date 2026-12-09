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
  String get settingsEmpty => 'More settings are coming.';

  @override
  String get settingsSignOut => 'Sign out';

  @override
  String get actionContinue => 'Continue';

  @override
  String get actionBack => 'Back';

  @override
  String get actionSave => 'Save';

  @override
  String get actionCancel => 'Cancel';

  @override
  String get actionRetry => 'Try again';

  @override
  String get saved => 'Saved.';

  @override
  String get loginTitle => 'Welcome to Wishlo';

  @override
  String get loginSubtitle => 'Never guess what someone wants again.';

  @override
  String get loginEmailLabel => 'Email address';

  @override
  String get loginEmailInvalid => 'Please enter a valid email address.';

  @override
  String get loginSendCode => 'Email me a code';

  @override
  String get loginOr => 'or';

  @override
  String get loginWithApple => 'Sign in with Apple';

  @override
  String get loginWithGoogle => 'Sign in with Google';

  @override
  String get loginProviderUnavailable => 'Not available yet';

  @override
  String get verifyTitle => 'Enter code';

  @override
  String verifySubtitle(String email) {
    return 'We sent a 6-digit code to $email.';
  }

  @override
  String get verifyCodeLabel => 'Code';

  @override
  String get verifyResend => 'Resend code';

  @override
  String get verifyResent => 'A new code is on its way.';

  @override
  String get verifyChangeEmail => 'Use a different email';

  @override
  String onboardingStep(int current, int total) {
    return 'Step $current of $total';
  }

  @override
  String get onboardingNameTitle => 'What\'s your name?';

  @override
  String get onboardingNameLabel => 'First name or nickname';

  @override
  String get onboardingBirthdayTitle => 'When is your birthday?';

  @override
  String get onboardingBirthdayHint =>
      'So your friends think of you in time. The year is optional.';

  @override
  String get onboardingInterestsTitle => 'What do you like?';

  @override
  String get onboardingInterestsHint => 'Pick 3 to 5 interests for your feed.';

  @override
  String onboardingInterestsCount(int count) {
    return '$count of 5 selected';
  }

  @override
  String get onboardingFinish => 'Let\'s go';

  @override
  String get birthdayDay => 'Day';

  @override
  String get birthdayMonth => 'Month';

  @override
  String get birthdayYear => 'Year';

  @override
  String get birthdayYearOptional => 'Year (optional)';

  @override
  String get birthdayInvalid => 'This date doesn\'t exist.';

  @override
  String get birthdayToday => 'Birthday today!';

  @override
  String birthdayIn(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Birthday in $days days',
      one: 'Birthday tomorrow',
    );
    return '$_temp0';
  }

  @override
  String get categoryTech => 'Tech';

  @override
  String get categoryHome => 'Home';

  @override
  String get categoryKitchen => 'Kitchen';

  @override
  String get categoryFashion => 'Fashion';

  @override
  String get categoryBeauty => 'Beauty';

  @override
  String get categorySports => 'Sports';

  @override
  String get categoryOutdoor => 'Outdoors';

  @override
  String get categoryBooks => 'Books';

  @override
  String get categoryGames => 'Games';

  @override
  String get categoryToys => 'Toys';

  @override
  String get categoryMusic => 'Music';

  @override
  String get categoryTravel => 'Travel';

  @override
  String get categoryFoodDrink => 'Food & drink';

  @override
  String get categoryDiy => 'DIY';

  @override
  String get categoryPets => 'Pets';

  @override
  String get categoryExperiences => 'Experiences';

  @override
  String get ageGroup0to2 => '0–2 years';

  @override
  String get ageGroup3to5 => '3–5 years';

  @override
  String get ageGroup6to9 => '6–9 years';

  @override
  String get ageGroup10to13 => '10–13 years';

  @override
  String get ageGroup14to17 => '14–17 years';

  @override
  String get profileEdit => 'Edit profile';

  @override
  String get profileFriends => 'Friends';

  @override
  String get profileChildren => 'Children';

  @override
  String get profileAddChild => 'Add child';

  @override
  String get profileNoChildren =>
      'Create a profile for your child and like gift ideas on their behalf.';

  @override
  String get profileWishesComing => 'Your wish profile grows from your likes.';

  @override
  String get editName => 'Name';

  @override
  String get editHandle => 'Username';

  @override
  String get editHandleHelp => '3–30 characters: a–z, 0–9, dot, underscore';

  @override
  String get editHandleTaken => 'This username is taken or invalid.';

  @override
  String get editBio => 'About me';

  @override
  String get editBirthday => 'Birthday';

  @override
  String get editVisibility => 'Who can see your profile?';

  @override
  String get visibilityPublic => 'Everyone';

  @override
  String get visibilityFriends => 'Friends';

  @override
  String get visibilityLink => 'Link only';

  @override
  String get editPhoto => 'Change photo';

  @override
  String get editInterests => 'Interests';

  @override
  String get editSizes => 'Sizes and preferences';

  @override
  String get sizeClothing => 'Clothing size';

  @override
  String get sizeShoe => 'Shoe size';

  @override
  String get sizeRing => 'Ring size';

  @override
  String get favoriteColors => 'Favourite colours';

  @override
  String get dislikes => 'Not for me';

  @override
  String get commaSeparatedHint => 'Separate several with commas';

  @override
  String get editAddress => 'Delivery address';

  @override
  String get addressHint => 'Only visible to groups collecting for you.';

  @override
  String get addressRecipient => 'Name';

  @override
  String get addressStreet => 'Street and number';

  @override
  String get addressPostalCode => 'Postcode';

  @override
  String get addressCity => 'City';

  @override
  String get fieldRequired => 'Required';

  @override
  String get childCreateTitle => 'Add child';

  @override
  String get childNameLabel => 'Child\'s name';

  @override
  String get childAvatar => 'Avatar';

  @override
  String get childAvatarHint => 'Children get avatars instead of photos.';

  @override
  String get childInterests => 'Interests (optional)';

  @override
  String childAgeGroupPreview(String group) {
    return 'The feed shows ideas for $group.';
  }

  @override
  String get childTooOld => 'Child profiles are for ages 0 to 17.';

  @override
  String get childCreate => 'Create profile';

  @override
  String get switcherTitle => 'Who are you liking for?';

  @override
  String get switcherMe => 'Me';

  @override
  String get switcherOpen => 'Switch profile';

  @override
  String kidModeLabel(String name) {
    return 'You\'re liking for $name';
  }

  @override
  String get friendsTitle => 'Friends';

  @override
  String get friendsTabFriends => 'Friends';

  @override
  String get friendsTabRequests => 'Requests';

  @override
  String get friendsTabSearch => 'Search';

  @override
  String get friendsEmpty => 'No friends yet. Search by name or @username.';

  @override
  String get requestsEmpty => 'No open requests.';

  @override
  String get requestsIncoming => 'Received';

  @override
  String get requestsOutgoing => 'Sent';

  @override
  String get friendAccept => 'Accept';

  @override
  String get friendDecline => 'Decline';

  @override
  String get friendAdd => 'Add';

  @override
  String get friendPending => 'Requested';

  @override
  String get friendRemove => 'Remove';

  @override
  String get friendWithdraw => 'Withdraw';

  @override
  String get friendIsFriend => 'Friends';

  @override
  String friendRemoveConfirm(String name) {
    return 'Remove $name as a friend?';
  }

  @override
  String get searchHint => 'Name or @username';

  @override
  String get searchNoResults => 'No one found.';

  @override
  String get errorGeneric => 'Something went wrong. Please try again.';

  @override
  String get errorNetwork => 'No connection. Check your internet.';

  @override
  String get errorNotAllowed => 'You don\'t have permission for that.';

  @override
  String get errorNotSignedIn => 'Please sign in.';

  @override
  String get errorInvalidCode => 'The code is wrong or has expired.';

  @override
  String get errorRateLimited => 'Too many attempts. Please wait a moment.';

  @override
  String get errorNotFound => 'Not found.';

  @override
  String get errorInvalidInput => 'Please check your input.';

  @override
  String get errorConflict => 'That already exists.';
}
