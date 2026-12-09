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

  @override
  String get feedEmptyForYou => 'You\'re all caught up. Check back later!';

  @override
  String get feedEmptyFriends =>
      'Videos and likes from your friends show up here.';

  @override
  String get feedFindFriends => 'Find friends';

  @override
  String get feedLoadError => 'The feed couldn\'t be loaded.';

  @override
  String get feedAdLabel => 'Ad';

  @override
  String feedFriendCreated(String name) {
    return '$name posted this';
  }

  @override
  String feedFriendLiked(String name) {
    return '$name wants this';
  }

  @override
  String feedPriceFrom(String price) {
    return 'from $price';
  }

  @override
  String get feedPriceUnknown => 'Compare prices';

  @override
  String get feedWhereCheapest => 'Where is it cheapest?';

  @override
  String get feedMute => 'Mute';

  @override
  String get feedUnmute => 'Unmute';

  @override
  String get feedVideoUnavailable => 'Video currently unavailable';

  @override
  String get actionLike => 'Wish';

  @override
  String get actionOwned => 'Got it';

  @override
  String get actionSaveVideo => 'Save';

  @override
  String get actionEarmark => 'Earmark';

  @override
  String get actionComments => 'Comments';

  @override
  String get actionShare => 'Share';

  @override
  String get feedLikedForMe => 'Added to your wishlist';

  @override
  String feedLikedFor(String name) {
    return 'Added to $name\'s wishlist';
  }

  @override
  String get feedOwnedSnack =>
      'Marked as \"Got it\" – nobody will gift it twice.';

  @override
  String get feedNotInterestedSnack => 'Got it – you\'ll see less like this.';

  @override
  String get feedSavedSnack => 'Saved';

  @override
  String get feedUnsavedSnack => 'Removed from saved';

  @override
  String get feedChooseFolder => 'Choose folder';

  @override
  String get feedMenuNotInterested => 'Not for me';

  @override
  String get feedMenuOwned => 'I already have it';

  @override
  String get feedMenuNotOwned => 'Undo \"I already have it\"';

  @override
  String get feedMenuReport => 'Report video';

  @override
  String shareText(String title, String url) {
    return 'Look: $title – found on Wishlo $url';
  }

  @override
  String get offersTitle => 'Where is it cheapest?';

  @override
  String get offersEmpty => 'No current offers right now.';

  @override
  String offersShipping(String price) {
    return '+ $price shipping';
  }

  @override
  String get offersFreeShipping => 'Free shipping';

  @override
  String get offersCheapest => 'Cheapest';

  @override
  String get offersAffiliateHint =>
      'Affiliate links: if you buy through them, Wishlo may earn a commission. Your price doesn\'t change.';

  @override
  String get offersOpenFailed => 'The link couldn\'t be opened.';

  @override
  String get foldersTitle => 'Save to …';

  @override
  String get foldersNone => 'No folder';

  @override
  String get foldersNewHint => 'New folder, e.g. Ideas for Dad';

  @override
  String get foldersCreate => 'Create';

  @override
  String foldersSavedIn(String name) {
    return 'Saved to \"$name\"';
  }

  @override
  String get earmarkTitle => 'Earmark for someone';

  @override
  String get earmarkPrivateHint => 'Only you can see your earmarks.';

  @override
  String get earmarkForLabel => 'For whom? (e.g. Mom)';

  @override
  String get earmarkExisting => 'Already earmarked for';

  @override
  String earmarkDone(String name) {
    return 'Earmarked for $name';
  }

  @override
  String get earmarkRemove => 'Remove earmark';

  @override
  String get commentsTitle => 'Comments';

  @override
  String get commentsEmpty => 'No comments yet. Be the first!';

  @override
  String get commentsHint => 'Write a comment …';

  @override
  String commentsReplyTo(String name) {
    return 'Reply to $name';
  }

  @override
  String get commentsReply => 'Reply';

  @override
  String get commentsSend => 'Send';

  @override
  String get commentsCreator => 'Creator';

  @override
  String get commentsDelete => 'Delete';

  @override
  String get commentsReport => 'Report';

  @override
  String get commentsDeleted => 'Comment deleted';

  @override
  String get commentsLike => 'Like comment';

  @override
  String get reportTitle => 'Why are you reporting this?';

  @override
  String get reportReasonSpam => 'Spam or scam';

  @override
  String get reportReasonOffensive => 'Offensive or hateful';

  @override
  String get reportReasonInappropriate => 'Inappropriate or adult content';

  @override
  String get reportReasonDangerous => 'Dangerous or illegal';

  @override
  String get reportReasonOther => 'Something else';

  @override
  String get reportSend => 'Report';

  @override
  String get reportThanks => 'Thanks! We\'ll review it and hide it for you.';

  @override
  String get timeJustNow => 'just now';

  @override
  String timeMinutesAgo(int count) {
    return '$count min ago';
  }

  @override
  String timeHoursAgo(int count) {
    return '$count h ago';
  }

  @override
  String timeDaysAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days ago',
      one: '1 day ago',
    );
    return '$_temp0';
  }

  @override
  String timeWeeksAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count weeks ago',
      one: '1 week ago',
    );
    return '$_temp0';
  }

  @override
  String get actionEarmarkShort => 'For whom?';
}
