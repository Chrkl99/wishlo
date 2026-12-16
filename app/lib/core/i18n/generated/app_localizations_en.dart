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
    return '$name likes this';
  }

  @override
  String feedPriceFrom(String price) {
    return 'from $price';
  }

  @override
  String get feedPriceUnknown => 'Price in shop';

  @override
  String get feedMute => 'Mute';

  @override
  String get feedUnmute => 'Unmute';

  @override
  String get feedVideoUnavailable => 'Video currently unavailable';

  @override
  String get actionLike => 'Like';

  @override
  String get actionOwned => 'Got it';

  @override
  String get actionSaveVideo => 'Save';

  @override
  String get actionEarmark => 'Save idea';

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
  String get offersTitle => 'Compare prices';

  @override
  String get offersEmpty =>
      'No current prices right now. Sold-out or unreadable shops are shown without a price.';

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
  String get earmarkTitle => 'Idea for…';

  @override
  String get earmarkPrivateHint => 'Only you see your ideas.';

  @override
  String get earmarkForLabel => 'Idea for… (e.g. Mum)';

  @override
  String get earmarkExisting => 'Already saved as idea for';

  @override
  String earmarkDone(String name) {
    return 'Saved as idea for $name';
  }

  @override
  String get earmarkRemove => 'Remove idea';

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
  String get actionEarmarkShort => 'Idea for…';

  @override
  String get navUpload => 'Share';

  @override
  String get uploadTitle => 'Share a gift idea';

  @override
  String get uploadStepSource => 'Video or photos';

  @override
  String get uploadStepEdit => 'Edit';

  @override
  String get uploadStepDetails => 'Details';

  @override
  String get uploadStepPublish => 'Done';

  @override
  String uploadStepOf(int current, int total) {
    return 'Step $current of $total';
  }

  @override
  String get uploadNext => 'Next';

  @override
  String get uploadBack => 'Back';

  @override
  String get uploadKidsBlocked =>
      'Child profiles can’t upload videos. Switch to your own profile to share one.';

  @override
  String get uploadSwitchToMain => 'Switch to my profile';

  @override
  String get uploadSourceIntro =>
      'Show a gift idea in a short video: 10 to 60 seconds, portrait, at least 720p.';

  @override
  String get uploadRecord => 'Record';

  @override
  String get uploadFromGallery => 'Video from gallery';

  @override
  String get uploadSourceLandscape =>
      'This video is landscape. Please record it in portrait.';

  @override
  String get uploadSourceTooShort => 'This video is shorter than 10 seconds.';

  @override
  String get uploadSourceTooLong =>
      'This video is longer than 10 minutes. Please choose a shorter one.';

  @override
  String uploadSourceInfo(String length) {
    return '$length · portrait';
  }

  @override
  String get uploadSourceChange => 'Choose another';

  @override
  String get uploadTrimTitle => 'Clip';

  @override
  String get uploadTrimHint =>
      'Up to 60 seconds. Trimming happens after upload; your original stays untouched.';

  @override
  String uploadClipLength(String length) {
    return 'Length $length';
  }

  @override
  String get uploadCoverTitle => 'Cover';

  @override
  String get uploadCoverHint => 'This frame shows before the video starts.';

  @override
  String get uploadOverlayLabel => 'Text on video';

  @override
  String get uploadOverlayHint => 'e.g. “Perfect for coffee lovers”';

  @override
  String get uploadCaptionLabel => 'Description';

  @override
  String get uploadCategoryLabel => 'Category';

  @override
  String get uploadOccasionsLabel => 'Occasion';

  @override
  String get uploadAgeGroupsLabel => 'Suitable for children';

  @override
  String get uploadAgeGroupsHint =>
      'Only pick this if the gift is meant for children.';

  @override
  String get uploadTagsLabel => 'Tags';

  @override
  String get uploadTagsHint => '#coffee #kitchen';

  @override
  String uploadTagsCount(int count) {
    return '$count of 10 tags';
  }

  @override
  String get occasionBirthday => 'Birthday';

  @override
  String get occasionChristmas => 'Christmas';

  @override
  String get occasionEaster => 'Easter';

  @override
  String get occasionCommunion => 'Communion & confirmation';

  @override
  String get occasionWedding => 'Wedding';

  @override
  String get occasionOther => 'Other';

  @override
  String get priceRangeUnder25 => 'under €25';

  @override
  String get priceRange25to50 => '€25–50';

  @override
  String get priceRange50to100 => '€50–100';

  @override
  String get priceRange100to250 => '€100–250';

  @override
  String get priceRangeFrom250 => '€250+';

  @override
  String get uploadSummaryTitle => 'All set';

  @override
  String get uploadSummaryHint =>
      'After upload the Wishlo team reviews your video. Only then does it appear in the feed.';

  @override
  String get uploadPublish => 'Publish';

  @override
  String uploadUploading(int percent) {
    return 'Uploading … $percent%';
  }

  @override
  String get uploadRetry => 'Try again';

  @override
  String get uploadResultLive => 'Your video is live!';

  @override
  String get uploadResultReview =>
      'Thanks! Your video is waiting for review and will then appear in the feed.';

  @override
  String get uploadResultProcessing =>
      'Uploaded. Your video is being processed and will be checked next.';

  @override
  String get uploadToMyVideos => 'Go to my videos';

  @override
  String get uploadAnother => 'Another video';

  @override
  String get myVideosTitle => 'My videos';

  @override
  String get myVideosEmpty => 'You haven’t shared any videos yet.';

  @override
  String get myVideosUpload => 'Share a video';

  @override
  String get myVideosDelete => 'Delete';

  @override
  String get myVideosDeleteTitle => 'Delete video?';

  @override
  String get myVideosDeleteBody =>
      'The video disappears from the feed. This can’t be undone.';

  @override
  String get myVideosDeleted => 'Video deleted';

  @override
  String get videoStatusProcessing => 'Processing';

  @override
  String get videoStatusReview => 'Waiting for review';

  @override
  String get videoStatusLive => 'Live';

  @override
  String get videoStatusRemoved => 'Removed';

  @override
  String get moderationEdited =>
      'We’re checking the video again after your edit.';

  @override
  String get moderationNotPortrait => 'The video isn’t in portrait format.';

  @override
  String get moderationTooLong => 'The video is longer than 60 seconds.';

  @override
  String get moderationContent =>
      'Our team is taking a closer look at the content.';

  @override
  String get moderationRemoved =>
      'The video breaks our rules and was not published.';

  @override
  String get moderationFailed =>
      'The video could not be processed. Please upload it again.';

  @override
  String get profileMyVideos => 'My videos';

  @override
  String get wishTabWishes => 'Wishes';

  @override
  String get wishTabOwned => 'Already have';

  @override
  String get wishTabMyVideos => 'My videos';

  @override
  String get wishTabVideos => 'Videos';

  @override
  String get wishTabSaved => 'Saved';

  @override
  String get wishDefaultListTitle => 'Wishes';

  @override
  String get wishEmptyOwn =>
      'No wishes yet. What you like in the feed shows up here.';

  @override
  String wishEmptyOther(String name) {
    return '$name has no wishes here yet.';
  }

  @override
  String get wishEmptyFiltered => 'No wishes match this filter.';

  @override
  String get wishTopLabel => 'Really want this';

  @override
  String get wishStatusFree => 'Available';

  @override
  String wishStatusReservedBy(String name) {
    return 'Reserved by $name';
  }

  @override
  String get wishStatusReserved => 'Reserved';

  @override
  String get wishStatusMine => 'Reserved by you';

  @override
  String get wishGive => 'I will give this – reserve';

  @override
  String get wishCancelReservation => 'Cancel reservation';

  @override
  String get wishStartGroup => 'Start a group';

  @override
  String get wishReservedDone =>
      'Reserved. Other givers can see you’re buying it.';

  @override
  String get wishReservationCancelled => 'Reservation cancelled';

  @override
  String get wishAlreadyReserved => 'Someone else just reserved this.';

  @override
  String get wishHiddenBadge => 'Hidden';

  @override
  String get wishEditTitle => 'Edit wish';

  @override
  String get wishNoteLabel => 'Note';

  @override
  String get wishNoteHint => 'e.g. in blue, size M';

  @override
  String get wishOccasionLabel => 'Occasion';

  @override
  String get occasionAny => 'Any';

  @override
  String get wishHideLabel => 'Hide';

  @override
  String get wishHideHint => 'Visitors won’t see this wish.';

  @override
  String get wishSave => 'Save';

  @override
  String get wishRemove => 'Delete';

  @override
  String get wishRemoveTitle => 'Delete wish?';

  @override
  String get wishRemoveBody => 'This also removes the like.';

  @override
  String get wishRemoveFromListBody =>
      'The wish is only removed from this list.';

  @override
  String get wishRemoved => 'Wish deleted';

  @override
  String get wishSort => 'Reorder';

  @override
  String get wishSortDone => 'Done';

  @override
  String get wishFilter => 'Filter';

  @override
  String get wishFilterReset => 'Reset';

  @override
  String get wishFilterApply => 'Show';

  @override
  String get wishFilterAll => 'All';

  @override
  String get wishFilterPrice => 'Price';

  @override
  String get wishFilterCategory => 'Category';

  @override
  String get wishFilterOccasion => 'Occasion';

  @override
  String wishBudget(String amount) {
    return 'Budget up to $amount';
  }

  @override
  String wishViews(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count visits in the last 30 days',
      one: '1 visit in the last 30 days',
      zero: 'No visits in the last 30 days',
    );
    return '$_temp0';
  }

  @override
  String get wishParentsHint => 'As a parent you can see who reserved what.';

  @override
  String get listNew => 'New list';

  @override
  String get listEdit => 'Edit list';

  @override
  String get listTitleLabel => 'List name';

  @override
  String get listTitleHint => 'e.g. Christmas';

  @override
  String get listBudgetLabel => 'Budget in € (optional)';

  @override
  String get listBudgetHint => 'e.g. 30';

  @override
  String get listSave => 'Save';

  @override
  String get listDelete => 'Delete list';

  @override
  String get listDeleteTitle => 'Delete list?';

  @override
  String get listDeleteBody => 'Wishes stay in your other lists.';

  @override
  String get listDeleted => 'List deleted';

  @override
  String get listAddWishes => 'Add wishes';

  @override
  String get listAddWishesTitle => 'Pick from wishes';

  @override
  String get listAddNone => 'All wishes are already on this list.';

  @override
  String listAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count wishes added',
      one: '1 wish added',
      zero: 'Nothing new added',
    );
    return '$_temp0';
  }

  @override
  String get listAddConfirm => 'Add';

  @override
  String get listShare => 'Share';

  @override
  String get listShareTitle => 'Share list';

  @override
  String get listShareHint =>
      'Anyone with the link can see the list without the app and reserve wishes.';

  @override
  String get listShareNoExpiry => 'No expiry';

  @override
  String get listShare30 => '30 days';

  @override
  String get listShare90 => '90 days';

  @override
  String get listShareCreate => 'Create link';

  @override
  String get listShareSend => 'Send link';

  @override
  String get listShareRevoke => 'Revoke link';

  @override
  String get listShareRevoked => 'Link revoked. The old link no longer works.';

  @override
  String get listShareActive => 'Link active';

  @override
  String listShareActiveUntil(String date) {
    return 'Link active until $date';
  }

  @override
  String listShareMessage(String name, String link) {
    return '$name’s wish list: $link';
  }

  @override
  String listShareSubject(String name) {
    return '$name’s wish list';
  }

  @override
  String get ownedEmptyOwn =>
      'Things you already have show up here. Tap “Already have” in the feed.';

  @override
  String get ownedEmptyOther => 'Nothing here yet.';

  @override
  String get savedEmpty =>
      'Only you can see saved videos. Tap “Save” in the feed.';

  @override
  String get savedAll => 'All';

  @override
  String get savedRemove => 'Remove';

  @override
  String get creatorVideosEmpty => 'No videos yet.';

  @override
  String childWishesTitle(String name) {
    return '$name’s wishes';
  }

  @override
  String get friendsViewProfile => 'View profile';

  @override
  String get offersAdLabel => 'Ad';

  @override
  String get offersStale =>
      'These prices are not from today. They are refreshed every night.';

  @override
  String get offersLastKnown =>
      'Current prices can’t be loaded right now. You’re seeing the last known prices.';

  @override
  String get offersUpdating =>
      'Prices are being updated. Check back in a moment.';

  @override
  String get offersUnavailable =>
      'No prices available right now. Please try again later.';

  @override
  String get offersChanged =>
      'The offers have changed. The list is up to date now.';

  @override
  String get offersUpdatedJustNow => 'Prices just updated';

  @override
  String offersUpdatedMinutes(int count) {
    return 'As of $count min ago';
  }

  @override
  String offersUpdatedHours(int count) {
    return 'As of $count h ago';
  }

  @override
  String offersUpdatedDate(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return 'As of $dateString';
  }

  @override
  String get shareMyList => 'Share wishlist';

  @override
  String sharedListTitle(String name) {
    return '$name’s wishes';
  }

  @override
  String get sharedListGone =>
      'This list no longer exists or the link has expired.';

  @override
  String get sharedListToFeed => 'To feed';

  @override
  String get sharedListOwnHint =>
      'This is your own list. What’s reserved stays a surprise.';

  @override
  String get loginForSharedList =>
      'Someone sent you a wishlist. Sign in quickly to see all details and reserve a gift.';

  @override
  String get navGroups => 'Groups';

  @override
  String get groupsTitle => 'Gift groups';

  @override
  String get groupsEmpty => 'No gift group yet. Tap + at the top to start one.';

  @override
  String get groupsActive => 'Active';

  @override
  String get groupsDone => 'Finished';

  @override
  String get groupsNotices => 'Updates';

  @override
  String get groupsNoticesRead => 'Mark all read';

  @override
  String groupFor(String name) {
    return 'For $name';
  }

  @override
  String groupGiftFor(String name) {
    return 'Gift for $name';
  }

  @override
  String groupProgress(String collected, String target) {
    return '$collected of $target';
  }

  @override
  String groupPaidCount(int paid, int total) {
    return '$paid of $total have paid';
  }

  @override
  String groupDaysLeft(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days left',
      one: '1 day left',
      zero: 'Deadline is today',
    );
    return '$_temp0';
  }

  @override
  String groupDeadlineOn(String date) {
    return 'Deadline: $date';
  }

  @override
  String get groupStatusOpen => 'Collecting';

  @override
  String get groupStatusFunded => 'Goal reached';

  @override
  String get groupStatusPaidOut => 'Paid out';

  @override
  String get groupStatusCompleted => 'Bought';

  @override
  String get groupStatusRefunded => 'Refunded';

  @override
  String get groupStatusCancelled => 'Cancelled';

  @override
  String get groupBreakdownTitle => 'How the goal adds up';

  @override
  String get groupBreakdownGift => 'Gift';

  @override
  String get groupBreakdownBuffer => 'Buffer';

  @override
  String get groupBreakdownPayoutFee => 'Payout costs (Stripe)';

  @override
  String get groupBreakdownTarget => 'Goal';

  @override
  String get groupBreakdownHint =>
      'Payout costs arise when the money goes to the organizer. Anything left over is refunded proportionally.';

  @override
  String get groupMyShare => 'Your share';

  @override
  String get groupMyShareOpen => 'Your share isn’t set yet.';

  @override
  String get groupPay => 'Pay my share';

  @override
  String get groupPaid => 'Paid';

  @override
  String get groupProcessing => 'Direct debit pending';

  @override
  String groupRefundedMine(String amount) {
    return '$amount refunded to you';
  }

  @override
  String get groupMembers => 'Members';

  @override
  String get groupMemberGuest => 'Guest';

  @override
  String get groupMemberOrganizer => 'Organizer';

  @override
  String get groupMemberMe => 'You';

  @override
  String get groupInvite => 'Invite';

  @override
  String get groupInviteLink => 'Share link';

  @override
  String get groupInviteFriends => 'Add friends';

  @override
  String groupInviteText(String name, String link) {
    return 'We’re chipping in for a gift for $name. Join here: $link';
  }

  @override
  String groupInviteHint(String name) {
    return 'Don’t send the link to $name – it’s meant to be a surprise.';
  }

  @override
  String get groupFriendsTitle => 'Add friends';

  @override
  String get groupFriendsEmpty => 'All your friends are already in.';

  @override
  String groupFriendsAdd(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Add $count people',
      one: 'Add 1 person',
    );
    return '$_temp0';
  }

  @override
  String groupFriendsAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Added $count people.',
      one: 'Added 1 person.',
      zero: 'Nobody new added.',
    );
    return '$_temp0';
  }

  @override
  String get groupOrganizerTools => 'For you as organizer';

  @override
  String get groupEdit => 'Change goal and deadline';

  @override
  String get groupEditHint =>
      'You can lower the goal and buy with what’s been collected. Shares already paid stay as they are.';

  @override
  String get groupSplit => 'Split';

  @override
  String get groupSplitEqual => 'Evenly';

  @override
  String get groupSplitCustom => 'Custom';

  @override
  String groupSplitSum(String sum, String target) {
    return 'Total $sum · goal $target';
  }

  @override
  String get groupSplitMismatch =>
      'The shares must add up to exactly the goal.';

  @override
  String get groupNudge => 'Send reminder';

  @override
  String groupNudged(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Reminded $count people.',
      one: 'Reminded 1 person.',
      zero: 'Reminded recently – try again later.',
    );
    return '$_temp0';
  }

  @override
  String get groupTransfer => 'Hand over organizer role';

  @override
  String groupTransferConfirm(String name) {
    return '$name becomes organizer and receives the payout. Continue?';
  }

  @override
  String groupTransferDone(String name) {
    return '$name is now the organizer.';
  }

  @override
  String get groupCancel => 'Cancel group';

  @override
  String get groupCancelConfirm =>
      'The group ends and everyone gets their money back. Really cancel?';

  @override
  String get groupCancelled => 'Group cancelled. Money is being refunded.';

  @override
  String get groupLeave => 'Leave group';

  @override
  String get groupLeaveConfirm =>
      'You’ll leave the group. The other shares are recalculated.';

  @override
  String get groupLeft => 'You left the group.';

  @override
  String get groupPayoutTitle => 'Payout';

  @override
  String get groupPayoutAccountNone =>
      'To get the payout you need a payout account. Stripe verifies your identity once.';

  @override
  String get groupPayoutAccountPending => 'Stripe is checking your details.';

  @override
  String get groupPayoutAccountRestricted =>
      'Stripe needs more information from you.';

  @override
  String get groupPayoutAccountVerified => 'Payout account verified.';

  @override
  String get groupConnect => 'Set up payout account';

  @override
  String get groupConnectContinue => 'Complete details';

  @override
  String get groupPayout => 'Pay out money';

  @override
  String get groupPayoutWaiting =>
      'The payout happens once the goal is reached or you lower it to the amount collected.';

  @override
  String get groupPayoutKeepTitle => 'What happens to the buffer?';

  @override
  String get groupPayoutKeepBuffer => 'Pay out the buffer too';

  @override
  String get groupPayoutRefundBuffer => 'Refund the buffer';

  @override
  String get groupPayoutKeepHint =>
      'Refunds go proportionally to everyone who paid.';

  @override
  String get groupPayoutDone =>
      'Payout started. The money arrives in 1–3 business days.';

  @override
  String get groupPayoutPending => 'Payout in progress.';

  @override
  String get groupReceipt => 'Upload receipt';

  @override
  String get groupReceiptHint =>
      'Upload the receipt so everyone can see the gift has been bought.';

  @override
  String get groupReceiptCamera => 'Take photo';

  @override
  String get groupReceiptGallery => 'From gallery';

  @override
  String get groupReceiptDone => 'Receipt saved. Thanks!';

  @override
  String get groupReceiptShow => 'View receipt';

  @override
  String get groupClosedRefunded =>
      'The goal wasn’t reached by the deadline. Everyone gets their money back.';

  @override
  String get groupClosedCancelled =>
      'The group was cancelled. Everyone gets their money back.';

  @override
  String get groupClosedCompleted => 'The gift has been bought.';

  @override
  String groupClosedPaidOut(String name) {
    return 'The money has been paid out to $name. Only the receipt is missing now.';
  }

  @override
  String groupFundedHint(String name) {
    return 'Goal reached! $name can now pay out and buy.';
  }

  @override
  String get startGroupTitle => 'Start a gift group';

  @override
  String startGroupIntro(String title) {
    return 'You’re chipping in for “$title”. You’re the organizer: the money comes to you and you buy the gift.';
  }

  @override
  String get startGroupGiftLabel => 'Gift price';

  @override
  String get startGroupBufferLabel => 'Buffer (optional)';

  @override
  String get startGroupBufferHint =>
      'For shipping or price changes. Anything left over is refunded.';

  @override
  String get startGroupDeadline => 'Deadline';

  @override
  String get startGroupAmountInvalid => 'Please enter an amount, e.g. 49.99.';

  @override
  String startGroupPerPerson(String target, String per) {
    return 'Goal $target · $per alone, less with every member';
  }

  @override
  String get startGroupCreate => 'Start group';

  @override
  String get startGroupCreated => 'Group started. Now invite others.';

  @override
  String get payTitle => 'Pay your share';

  @override
  String get payShare => 'Share';

  @override
  String get payFee => 'Service fee';

  @override
  String get payTotal => 'Total';

  @override
  String get payFeeHint =>
      'The service fee is exactly what Stripe charges for the payment method. Wishlo earns nothing from it.';

  @override
  String get payMethodCard => 'Card, Apple Pay, Google Pay';

  @override
  String get payMethodSepa => 'SEPA direct debit';

  @override
  String get payMethodSepaHint => 'Takes a few days for the money to arrive.';

  @override
  String get payContinue => 'Continue to Stripe';

  @override
  String get payOpened => 'Payment opened. Progress updates automatically.';

  @override
  String get joinGroupTitle => 'Invitation';

  @override
  String joinGroupIntro(String organizer, String name) {
    return '$organizer is collecting for a gift for $name.';
  }

  @override
  String joinGroupMembers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count people have joined',
      one: '1 person has joined',
    );
    return '$_temp0';
  }

  @override
  String get joinGroupJoin => 'Join';

  @override
  String get joinGroupOpen => 'Open group';

  @override
  String get joinGroupGone => 'This invitation is no longer valid.';

  @override
  String get joinGroupClosed => 'This group is no longer collecting.';

  @override
  String get joinGroupFull => 'This group is full.';

  @override
  String get loginForGroup =>
      'You’ve been invited to a gift group. Sign in quickly to join.';

  @override
  String get wishStatusGroup => 'Group collecting';

  @override
  String get wishGroupJoin => 'Join the group';

  @override
  String get wishGroupOpen => 'Open group';

  @override
  String noticeInvite(String by, String title) {
    return '$by invited you to “$title”.';
  }

  @override
  String noticeReminder(String title) {
    return 'Your share for “$title” is still open.';
  }

  @override
  String noticeNudge(String by, String title) {
    return '$by reminds you about your share for “$title”.';
  }

  @override
  String noticeDeadline(String title) {
    return 'The deadline for “$title” ends tomorrow.';
  }

  @override
  String noticeFunded(String title) {
    return '“$title” reached its goal.';
  }

  @override
  String noticeOrganizer(String title) {
    return 'You’re now organizer of “$title”.';
  }

  @override
  String noticePaidOut(String title) {
    return 'The money for “$title” has been paid out.';
  }

  @override
  String noticeCompleted(String title) {
    return '“$title” has been bought.';
  }

  @override
  String noticeClosed(String title) {
    return '“$title” has ended; your money is being refunded.';
  }

  @override
  String noticeGeneric(String title) {
    return 'News about “$title”';
  }

  @override
  String get noticeUntitled => 'your group';

  @override
  String get navChats => 'Chats';

  @override
  String get chatsTitle => 'Chats';

  @override
  String get chatsEmpty =>
      'No chats yet. Message a friend – or plan a gift together.';

  @override
  String get chatsRequests => 'Message requests';

  @override
  String get chatsNew => 'New chat';

  @override
  String get chatKidsNoChat =>
      'Kids’ profiles don’t have chat. Switch to your own profile at the top to send messages.';

  @override
  String get chatGroupFallback => 'Group chat';

  @override
  String chatGiftFor(String name) {
    return 'Gift for $name';
  }

  @override
  String chatMembers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count people',
      one: '1 person',
    );
    return '$_temp0';
  }

  @override
  String chatTyping(String name) {
    return '$name is typing …';
  }

  @override
  String get chatTypingMany => 'Several people are typing …';

  @override
  String get chatYou => 'You';

  @override
  String get chatPreviewImage => '📷 Photo';

  @override
  String get chatPreviewVideo => '🎬 Video';

  @override
  String get chatPreviewSharedVideo => '🎞️ Video from the feed';

  @override
  String get chatPreviewSharedProduct => '🎁 Product';

  @override
  String get chatPreviewDeleted => 'Message deleted';

  @override
  String chatPreviewSender(String name, String text) {
    return '$name: $text';
  }

  @override
  String get chatNoMessages => 'No messages yet. Say hello!';

  @override
  String get chatInputHint => 'Message';

  @override
  String get chatSend => 'Send';

  @override
  String get chatAttach => 'Attach';

  @override
  String get chatAttachPhoto => 'Photo from gallery';

  @override
  String get chatAttachVideo => 'Video from gallery (max. 2 min)';

  @override
  String get chatAttachCamera => 'Take a photo';

  @override
  String get chatVideoTooLong =>
      'The video is longer than 2 minutes. Please trim it first.';

  @override
  String get chatFileTooLarge => 'The file is too large.';

  @override
  String get chatRead => 'Read';

  @override
  String chatReadBy(int count) {
    return 'Read by $count';
  }

  @override
  String get chatSending => 'Sending …';

  @override
  String get chatFailed => 'Not sent – tap to retry';

  @override
  String get chatRetry => 'Send again';

  @override
  String get chatDiscard => 'Discard';

  @override
  String get chatDeleted => 'This message was deleted.';

  @override
  String get chatCopy => 'Copy';

  @override
  String get chatCopied => 'Copied';

  @override
  String get chatDelete => 'Delete for everyone';

  @override
  String get chatDeleteConfirm => 'The message will be deleted for everyone.';

  @override
  String get chatDeleteTooLate =>
      'Messages can only be deleted within the first hour.';

  @override
  String get chatReportMessage => 'Report message';

  @override
  String get chatReportProfile => 'Report person';

  @override
  String get chatReportThanks => 'Thanks! We’ll take a look.';

  @override
  String get chatMute => 'Mute';

  @override
  String get chatUnmute => 'Unmute';

  @override
  String get chatMuted => 'Muted';

  @override
  String get chatBlock => 'Block';

  @override
  String chatBlockConfirm(String name) {
    return 'Block $name? You will no longer be friends and can’t message each other.';
  }

  @override
  String chatBlockedDone(String name) {
    return '$name is blocked.';
  }

  @override
  String get chatUnblock => 'Unblock';

  @override
  String chatBlockedByMe(String name) {
    return 'You blocked $name.';
  }

  @override
  String get chatBlockedOther =>
      'You can’t send messages in this chat anymore.';

  @override
  String get chatRename => 'Rename';

  @override
  String get chatRenameTitle => 'Chat name';

  @override
  String get chatAddMembers => 'Add people';

  @override
  String chatMembersAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count people added',
      one: '1 person added',
      zero: 'Nobody added',
    );
    return '$_temp0';
  }

  @override
  String get chatShowMembers => 'Members';

  @override
  String get chatLeave => 'Leave chat';

  @override
  String get chatLeaveDirect => 'Hide chat';

  @override
  String get chatLeaveConfirm => 'You won’t see this chat afterwards.';

  @override
  String get chatOpenGroup => 'Open group';

  @override
  String chatGiftSecret(String name) {
    return 'Secret: $name can’t see this chat.';
  }

  @override
  String chatRequestIncoming(String name) {
    return '$name wants to message you. $name won’t see whether you read it until you accept.';
  }

  @override
  String get chatRequestAccept => 'Accept';

  @override
  String get chatRequestDecline => 'Decline';

  @override
  String chatRequestOutgoing(String name, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count more messages',
      one: '1 more message',
      zero: 'no more messages',
    );
    return 'Request sent. Until $name replies you can send $_temp0.';
  }

  @override
  String get chatRequestBadge => 'Request';

  @override
  String get chatGone => 'This chat no longer exists.';

  @override
  String get chatNewTitle => 'New chat';

  @override
  String get chatNewHint =>
      'Pick one person for a direct chat or several for a group.';

  @override
  String get chatNewNoFriends =>
      'You don’t have friends on Wishlo yet. Add friends first.';

  @override
  String get chatNewGroupName => 'Group name';

  @override
  String get chatNewStart => 'Start chat';

  @override
  String get chatNewStartGroup => 'Create group';

  @override
  String get chatMessageButton => 'Message';

  @override
  String get chatShareTitle => 'Send to a chat';

  @override
  String chatShareSent(String name) {
    return 'Sent to $name';
  }

  @override
  String get chatShareNone => 'No chats to send to yet.';

  @override
  String get shareChooseTitle => 'Share';

  @override
  String get shareToChat => 'Send to a chat';

  @override
  String get shareElsewhere => 'Share elsewhere';

  @override
  String chatProductPriceFrom(String price) {
    return 'from $price';
  }

  @override
  String get chatCompare => 'Compare prices';

  @override
  String get chatWatchVideo => 'Watch';

  @override
  String get chatVideoUnavailable => 'This video is no longer available.';

  @override
  String get chatMediaError => 'Couldn’t be loaded';

  @override
  String get groupChat => 'Chat';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get settingsBlocked => 'Blocked people';

  @override
  String get settingsBlockedEmpty => 'You haven’t blocked anyone.';

  @override
  String get settingsPrivacySection => 'Data and privacy';

  @override
  String get settingsAccountSection => 'Account';

  @override
  String get settingsAnalytics => 'Anonymous usage statistics';

  @override
  String get settingsAnalyticsHint =>
      'Helps us understand what works in Wishlo. No names or content.';

  @override
  String get settingsExport => 'Export my data';

  @override
  String get settingsExportHint => 'Everything you created, as a file (JSON).';

  @override
  String get settingsExportSubject => 'My Wishlo data';

  @override
  String get settingsModeration => 'Moderation notices';

  @override
  String get settingsDeleteAccount => 'Delete account';

  @override
  String get analyticsConsentTitle => 'May we count along?';

  @override
  String get analyticsConsentBody =>
      'We’d like to count anonymously which features get used – for example how often videos are liked or lists are shared. No names, no content. You can change this any time in Settings.';

  @override
  String get analyticsConsentYes => 'Yes, sure';

  @override
  String get analyticsConsentNo => 'No, thanks';

  @override
  String get deleteTitle => 'Delete account';

  @override
  String get deleteIntro => 'This will be deleted for good:';

  @override
  String get deleteItemProfile => 'Your profile, friendships and wish lists';

  @override
  String get deleteItemKids =>
      'Kids’ profiles – unless a second parent co-manages them, who then takes over';

  @override
  String get deleteItemContent =>
      'Your videos, comments, reactions and saved videos';

  @override
  String get deleteItemChats =>
      'Your chat messages (cleared for everyone) including photos and videos';

  @override
  String get deleteKept =>
      'Payments in gift groups are kept for accounting, without a link to your account.';

  @override
  String get deleteExportFirst => 'Tip: export your data first.';

  @override
  String get deleteConfirmWord => 'DELETE';

  @override
  String deleteConfirmLabel(String word) {
    return 'Type $word to confirm';
  }

  @override
  String get deleteButton => 'Delete account for good';

  @override
  String get deleteBlockedTitle => 'Finish these groups first';

  @override
  String get deleteBlockedBody =>
      'You organize gift groups that already hold money. Hand the organizer role to someone else or cancel the group – everyone then gets their money back. After that you can delete your account.';

  @override
  String deleteBlockerMoney(String amount) {
    return '$amount collected';
  }

  @override
  String get deleteBlockerPayout =>
      'Payout in progress – please wait until it’s done';

  @override
  String get deleteBlockerUntitled => 'Gift group';

  @override
  String get deleteReauthTitle => 'Please confirm it’s you';

  @override
  String deleteReauthBody(String email) {
    return 'We’ll send a code to $email.';
  }

  @override
  String get deleteReauthSend => 'Send code';

  @override
  String get deleteReauthCode => 'Code from the email';

  @override
  String get deleteReauthConfirm => 'Confirm and delete';

  @override
  String get deleteReauthApple => 'Confirm with Apple';

  @override
  String get deleteReauthGoogle => 'Confirm with Google';

  @override
  String get deleteDone => 'Your account was deleted.';

  @override
  String get moderationTitle => 'Moderation notices';

  @override
  String get moderationEmpty => 'No notices – all good.';

  @override
  String get moderationActionHide => 'Hidden';

  @override
  String get moderationActionDelete => 'Deleted';

  @override
  String get moderationActionBan => 'Account banned';

  @override
  String get moderationTargetVideo => 'Video';

  @override
  String get moderationTargetComment => 'Comment';

  @override
  String get moderationTargetMessage => 'Message';

  @override
  String get moderationTargetProfile => 'Profile';

  @override
  String moderationReason(String reason) {
    return 'Reason: $reason';
  }

  @override
  String get moderationAppeal => 'Appeal';

  @override
  String get moderationAppealHint =>
      'Why was the decision wrong? A person will review it again.';

  @override
  String get moderationAppealSend => 'Send appeal';

  @override
  String get moderationAppealSent => 'Appeal received. We’ll get back to you.';

  @override
  String get moderationAppealOpen => 'Appeal under review';

  @override
  String get moderationAppealUpheld => 'Appeal rejected – the decision stands';

  @override
  String get moderationAppealReverted => 'Appeal successful – undone';

  @override
  String get moderationAppealExpired =>
      'The deadline for an appeal has passed.';

  @override
  String moderationAppealNote(String note) {
    return 'Reply: $note';
  }

  @override
  String get searchTooltip => 'Search';

  @override
  String get searchFieldHint => 'People, gifts, videos …';

  @override
  String get searchTabPeople => 'People';

  @override
  String get searchTabGifts => 'Gifts';

  @override
  String get searchTabVideos => 'Videos';

  @override
  String get searchRecent => 'Recent searches';

  @override
  String get searchClearRecent => 'Clear history';

  @override
  String get searchStart => 'Search for friends, gift ideas or videos.';

  @override
  String get searchTypeMore => 'Please type at least 2 characters.';

  @override
  String get searchNoPeople => 'Nobody found.';

  @override
  String get searchNoGifts => 'No gifts found.';

  @override
  String get searchNoVideos => 'No videos found.';

  @override
  String get searchFriends => 'Your friends';

  @override
  String get searchRelationFriend => 'Friends';

  @override
  String get searchRelationChild => 'Your child';

  @override
  String get searchRelationOutgoing => 'Request sent';

  @override
  String get searchRelationIncoming => 'Wants to be friends';

  @override
  String searchVideoCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count videos',
      one: '1 video',
      zero: 'No video yet',
    );
    return '$_temp0';
  }

  @override
  String get productTitle => 'Gift';

  @override
  String get productWish => 'I wish for this';

  @override
  String get productWished => 'On my wish list';

  @override
  String productWishFor(String name) {
    return 'Wish for $name';
  }

  @override
  String get productOwned => 'Got it';

  @override
  String get productForWhom => 'Idea for…';

  @override
  String get productVideos => 'Videos';

  @override
  String get productNoVideos => 'No videos for this gift yet.';

  @override
  String productSatisfaction(int percent, int total) {
    return '$percent% of $total owners are happy';
  }

  @override
  String get productMyRating => 'Your rating';

  @override
  String get productRateNow => 'Rate';

  @override
  String get satisfactionQuestion => 'How many stars do you give it?';

  @override
  String get satisfactionHint =>
      'Your friends see this under “Got it”. It helps them choose gifts.';

  @override
  String get satisfactionHappy => 'Happy';

  @override
  String get satisfactionOkay => 'It’s okay';

  @override
  String get satisfactionUnhappy => 'Not happy';

  @override
  String get satisfactionSkip => 'Skip';

  @override
  String get satisfactionThanks => 'Thanks for rating!';

  @override
  String fitWished(String name) {
    return '$name wishes for exactly this!';
  }

  @override
  String fitOwned(String name) {
    return '$name already has this.';
  }

  @override
  String fitGood(String name) {
    return '$name would probably like this';
  }

  @override
  String fitMaybe(String name) {
    return '$name might like this';
  }

  @override
  String fitUnlikely(String name) {
    return 'Probably not $name’s thing';
  }

  @override
  String fitUnknown(String name) {
    return '$name hasn’t liked enough yet for an estimate.';
  }

  @override
  String fitReasonInterest(String category) {
    return '$category is one of their interests';
  }

  @override
  String fitReasonSimilar(int count, String category) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Already likes $count things from $category',
      one: 'Already likes 1 thing from $category',
    );
    return '$_temp0';
  }

  @override
  String fitReasonBrand(String brand) {
    return 'Already likes something from $brand';
  }

  @override
  String get fitReasonAge => 'Doesn’t fit the age group';

  @override
  String fitReasonOwnersHappy(int percent) {
    return '$percent% of owners are happy';
  }

  @override
  String fitReasonOwnersUnhappy(int percent) {
    return 'Only $percent% of owners are happy';
  }

  @override
  String fitHint(String name) {
    return 'Estimated from likes, “Got it” and interests. $name won’t know.';
  }

  @override
  String earmarkFor(String name) {
    return 'Save as idea for $name';
  }

  @override
  String get earmarkOtherPerson => 'Someone else';

  @override
  String get earmarkSearchHint => 'Search someone (name or @handle)';

  @override
  String get earmarkOrName => 'Not on the app? Just type a name:';

  @override
  String get earmarksTitle => 'My ideas';

  @override
  String get earmarksEmpty => 'No ideas yet. Tap \"Idea for…\" in the feed.';

  @override
  String get earmarksLink => 'Link to profile';

  @override
  String earmarksLinked(String name) {
    return 'Linked to $name';
  }

  @override
  String earmarksLinkTitle(String label) {
    return 'Link “$label” to a profile';
  }

  @override
  String earmarksForPerson(String name) {
    return 'Your ideas for $name';
  }

  @override
  String get earmarksOnlyYou => 'Only you can see this.';

  @override
  String get earmarksTooltip => 'Ideas';

  @override
  String get feedFriendsAll => 'All';

  @override
  String feedFriendProfile(String name) {
    return '$name’s wish profile';
  }

  @override
  String feedFriendEmpty(String name) {
    return '$name hasn’t liked anything yet.';
  }

  @override
  String get actionWish => 'I wish for this';

  @override
  String get actionOwnedLong => 'Got it already';

  @override
  String get actionMore => 'More';

  @override
  String feedFriendWished(String name) {
    return '$name wants this';
  }

  @override
  String get feedPickFriend => 'Choose a friend';

  @override
  String get feedPickFriendHint => 'Search friends';

  @override
  String get feedFriendAllHint => 'Everything from your friends';

  @override
  String get feedFriendNone => 'No friend found.';

  @override
  String get feedWishedSnack => 'On your wish list';

  @override
  String feedWishedFor(String name) {
    return 'On $name\'s wish list';
  }

  @override
  String get wishTabSuggestions => 'Ideas';

  @override
  String suggestionsIntro(String name) {
    return 'Might suit $name – not on the wish list. Based on likes, wishes and what $name already owns and enjoys.';
  }

  @override
  String get suggestionsEmpty => 'Not enough likes and wishes for ideas yet.';

  @override
  String earmarkStartGroup(String name) {
    return 'Start a group for $name';
  }

  @override
  String get earmarkStartGroupTooltip => 'Start a gift group';

  @override
  String get wishTabEarmarks => 'Ideas';

  @override
  String feedFriendMaySuit(String name) {
    return '$name might like this';
  }

  @override
  String get followFollow => 'Follow';

  @override
  String get followFollowing => 'Following';

  @override
  String get profileCountFriends => 'Friends';

  @override
  String get profileCountFollowers => 'Followers';

  @override
  String get profileCountFollowing => 'Following';

  @override
  String get profilePublicTitle => 'Public profile';

  @override
  String get profilePublicOn => 'Everyone can see your profile and follow you.';

  @override
  String get profilePublicOff => 'Only friends can see your profile.';

  @override
  String get profilePublicBadge => 'Public';

  @override
  String get profilePrivateBadge => 'Private';

  @override
  String get followListEmpty => 'Nobody yet.';

  @override
  String get wishAddCustom => 'Own wish';

  @override
  String get wishCustomTitle => 'Add your own wish';

  @override
  String get wishCustomHint =>
      'Not everything exists here as a product. Just write down what you wish for.';

  @override
  String get wishCustomName => 'What do you wish for?';

  @override
  String get wishCustomNameHint =>
      'e.g. cooking class, concert tickets, red wool hat';

  @override
  String get wishCustomNote => 'Details: size, colour, shop or link (optional)';

  @override
  String get wishCustomPrice => 'Approximate price in € (optional)';

  @override
  String get wishCustomSave => 'Add to list';

  @override
  String get wishCustomAdded => 'Added to the list.';

  @override
  String get wishCustomBadge => 'Own wish';

  @override
  String get profileSectionMe => 'For me';

  @override
  String get profileSectionFriends => 'Friends';

  @override
  String get occasionsTab => 'Occasions';

  @override
  String get occasionsIntro =>
      'Whoever is next comes first. Your friends\' birthdays are added automatically.';

  @override
  String get occasionsEmpty => 'No occasions yet.';

  @override
  String get occasionAdd => 'Add occasion';

  @override
  String occasionInDays(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'in $days days',
      one: 'Tomorrow',
      zero: 'Today',
    );
    return '$_temp0';
  }

  @override
  String occasionLine(String title, String date) {
    return '$title · $date';
  }

  @override
  String get occasionForLabel => 'For whom?';

  @override
  String get occasionForHint => 'Name, e.g. Mum';

  @override
  String get occasionTitleLabel => 'Occasion';

  @override
  String get occasionTitleHint => 'e.g. wedding anniversary';

  @override
  String get occasionPresetWeddingDay => 'Wedding anniversary';

  @override
  String get occasionPresetAnniversary => 'Anniversary';

  @override
  String get occasionPresetNameDay => 'Name day';

  @override
  String get occasionPickDate => 'Pick date';

  @override
  String get occasionYearly => 'Repeats every year.';

  @override
  String get occasionSave => 'Save';

  @override
  String get occasionDelete => 'Remove';

  @override
  String get occasionAdded => 'Occasion saved.';

  @override
  String get settingsProfileSection => 'Profile';

  @override
  String get childrenTooltip => 'Child profiles';

  @override
  String feedModeWishes(String name) {
    return '$name wishes for this';
  }

  @override
  String feedModeMightLike(String name) {
    return '$name might like this';
  }

  @override
  String feedToProfile(String name) {
    return 'Go to $name\'s profile';
  }

  @override
  String feedFriendMightEmpty(String name) {
    return 'No ideas for $name right now. Check back later.';
  }

  @override
  String offersRedirect(String shop, String price) {
    return 'Going to $shop · $price';
  }

  @override
  String get offersOtherShops => 'Other shops';

  @override
  String ideasCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ideas',
      one: '1 idea',
      zero: 'No ideas yet',
    );
    return '$_temp0';
  }

  @override
  String ideasEmptyFor(String name) {
    return 'No ideas for $name yet. Tap “Idea for…” in the feed or discover for $name.';
  }

  @override
  String get contactBadge => 'Profile without app';

  @override
  String contactManagedBy(String names) {
    return 'Maintained by $names';
  }

  @override
  String contactDiscover(String name) {
    return 'Discover for $name';
  }

  @override
  String get contactInvite => 'Invite to help';

  @override
  String contactInviteTitle(String name) {
    return 'Maintain $name together';
  }

  @override
  String contactInviteBody(String name) {
    return 'Send the link e.g. to your sister. Anyone who opens it can add what $name likes and already has.';
  }

  @override
  String get contactInviteCopy => 'Copy link';

  @override
  String get contactInviteCopied =>
      'Link copied – now send it e.g. via WhatsApp.';

  @override
  String contactTabLikes(String name) {
    return '$name likes';
  }

  @override
  String contactTabOwned(String name) {
    return '$name already has';
  }

  @override
  String contactLikesEmpty(String name) {
    return 'Nothing yet. Add something or discover for $name in the feed.';
  }

  @override
  String get contactAddOwned => 'Add';

  @override
  String contactOwnedTitle(String name) {
    return 'What $name already has';
  }

  @override
  String get contactOwnedName => 'What is it?';

  @override
  String get contactOwnedHint => 'e.g. coffee machine, garden shears';

  @override
  String switcherFor(String name) {
    return 'For $name';
  }

  @override
  String switcherForHint(String name) {
    return 'What you like goes to $name\'s profile.';
  }

  @override
  String feedForContact(String name) {
    return 'Likes go to $name';
  }

  @override
  String get startGroupMembersTitle => 'Who is chipping in?';

  @override
  String get startGroupMembersHint =>
      'Pick who should join right away. You can invite more later.';

  @override
  String startGroupPerPersonN(String target, String per, int count) {
    return 'Target $target · $per each for $count people';
  }

  @override
  String get newGroupTitle => 'New gift group';

  @override
  String get newGroupWho => 'Who are you giving a gift to?';

  @override
  String newGroupGiftFor(String name) {
    return 'Gift for $name';
  }

  @override
  String newGroupWishes(String name) {
    return '$name wishes for';
  }

  @override
  String get newGroupIdeas => 'Your ideas';

  @override
  String newGroupNoWishes(String name) {
    return '$name has no wishes yet.';
  }

  @override
  String newGroupNoIdeas(String name) {
    return 'No ideas for $name yet. Collect them in the feed via \"Idea for…\".';
  }

  @override
  String get newGroupHasGroup => 'Group already running';

  @override
  String get ownedCommentLabel => 'A sentence about it (optional)';

  @override
  String get ownedCommentHint => 'e.g. Really quiet, I use it every day';

  @override
  String get ownedNegativeSnack =>
      'Thanks! We will show you and your friends fewer similar things.';

  @override
  String get productReviews => 'Reviews';

  @override
  String get productNoReviews => 'No reviews yet.';

  @override
  String get reviewFriend => 'Friend';

  @override
  String get wishAddCustomTooltip => 'Add your own wish';

  @override
  String fitReasonBadExperience(String category) {
    return 'Bad experience with something similar ($category)';
  }

  @override
  String startGroupCreatedWith(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Group started – $count people invited.',
      one: 'Group started – 1 person invited.',
    );
    return '$_temp0';
  }

  @override
  String get feedGiftMenu => 'Gift';

  @override
  String get feedGiftOwnedHint => 'So nobody gives it to you twice.';

  @override
  String get feedMenuUnsave => 'Remove from saved';

  @override
  String get feedUpload => 'Upload video';

  @override
  String get feedSendToFriends => 'Send to friends';

  @override
  String get feedMenuShareLink => 'Share link';

  @override
  String get feedMenuShareLinkHint => 'Outside the app, e.g. via WhatsApp';

  @override
  String get feedLikedBurst => 'Liked';

  @override
  String get settingsEditProfileHint => 'Name, picture, bio and birthday';

  @override
  String get wishGiveHint =>
      'Nothing is bought here: it is only reserved for you so nobody gives it twice. You buy it afterwards in any shop you like.';

  @override
  String get listDatePick => 'Date (optional)';

  @override
  String get listDateClear => 'Remove date';

  @override
  String get listDateHint =>
      'With a date the occasion shows up for your friends, e.g. your wedding.';

  @override
  String get listPartnersLabel => 'Together with';

  @override
  String get listPartnersHint =>
      'For a wedding or joint party: the list belongs to both of you.';

  @override
  String listTogetherWith(String names) {
    return 'together with $names';
  }

  @override
  String get occasionPresetWedding => 'Wedding';

  @override
  String get occasionYearlyLabel => 'Every year';

  @override
  String get occasionOnce =>
      'Just once, e.g. a wedding. Afterwards it disappears.';

  @override
  String get wishTargetTitle => 'Which wish list?';

  @override
  String get wishTargetDefaultHint => 'All your wishes';

  @override
  String wishTargetListHint(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count wishes',
      one: '1 wish',
      zero: 'Still empty',
    );
    return '$_temp0 · also goes into “Wishes”';
  }

  @override
  String get wishTargetNew => 'New list for an occasion';

  @override
  String get wishTargetNewHint => 'e.g. birthday, wedding, Christmas';

  @override
  String wishAddedToList(String title) {
    return 'Added to “$title”';
  }

  @override
  String get listEmptyCustom =>
      'This list is still empty. Add wishes whenever you like: with ＋ or from your wishes.';

  @override
  String get stars1 => 'Not satisfied at all';

  @override
  String get stars2 => 'Rather unsatisfied';

  @override
  String get stars3 => 'It’s okay';

  @override
  String get stars4 => 'Satisfied';

  @override
  String get stars5 => 'Love it';

  @override
  String get starsTapHint => 'Tap the stars';

  @override
  String starsSemantics(String value) {
    return '$value out of 5 stars';
  }

  @override
  String productStars(String average, int total) {
    return '$average out of 5 · $total ratings';
  }

  @override
  String get uploadSourceIntroMedia =>
      'Show a gift idea in a short video (up to 60 seconds, portrait) or with several photos to swipe through.';

  @override
  String uploadPhotos(int max) {
    return 'Choose photos (up to $max)';
  }

  @override
  String uploadPhotosInfo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count photos selected',
      one: '1 photo selected',
    );
    return '$_temp0';
  }

  @override
  String uploadPhotosTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count photos',
      one: '1 photo',
    );
    return '$_temp0';
  }

  @override
  String get uploadPhotosHint =>
      'Press and drag to reorder. The first photo is the cover.';

  @override
  String get uploadStepPhotos => 'Photos';

  @override
  String get uploadOverlayLabelPhoto => 'Text on the photo';

  @override
  String get feedComparePrices => 'Compare prices';

  @override
  String get wishComparePrices => 'Compare prices';

  @override
  String get priceToday => 'Price from today';

  @override
  String get priceShippingExtra => 'plus shipping';

  @override
  String get uploadStepLinks => 'Links';

  @override
  String get uploadSourceLowResolution =>
      'The resolution is too low. Please record in at least 720p.';

  @override
  String get uploadKindTitle => 'What kind of video is this?';

  @override
  String get uploadKindWishlo => 'Wishlo video';

  @override
  String get uploadKindWishloHint =>
      'No brand deal. 1–3 shop links, we show the current price.';

  @override
  String get uploadKindSponsored => 'Sponsored';

  @override
  String get uploadKindSponsoredHint =>
      'Brand deal. Your link stays unchanged, labelled “Ad”, no price comparison.';

  @override
  String get uploadBrandLabel => 'Brand';

  @override
  String get uploadLinksTitle => 'Shop links';

  @override
  String get uploadLinksHint =>
      'No need to enter a price – we read it from the link.';

  @override
  String get uploadSponsoredLinkTitle => 'Your link to the brand';

  @override
  String get uploadSponsoredLinkHint =>
      'We keep the link exactly as you enter it.';

  @override
  String get uploadLinkFirst => 'Your link';

  @override
  String get uploadSponsoredLinkLabel => 'Link to the brand';

  @override
  String uploadLinkMore(int number) {
    return 'Another shop $number (optional)';
  }

  @override
  String get uploadLinkRemove => 'Remove link';

  @override
  String get uploadLinkAdd => 'Add another shop';

  @override
  String get uploadDiscountCodeLabel => 'Discount code (optional)';

  @override
  String get uploadSponsoredLabelNote =>
      'The video is automatically labelled “Ad”.';

  @override
  String get uploadLinksCheck => 'Check links';

  @override
  String get uploadLinksNoneReadable =>
      'At least one link must be readable and show a price.';

  @override
  String uploadLinkFound(String title, String price, String shop) {
    return '$title · $price at $shop';
  }

  @override
  String uploadLinkRecognized(String title) {
    return 'Recognised: $title';
  }

  @override
  String get uploadLinkUnavailable =>
      'Currently unavailable – we won\'t show a price for it.';

  @override
  String get uploadLinkInvalid => 'Please enter a complete link (https://…).';

  @override
  String get uploadLinkNoPrice =>
      'We couldn\'t find a price on that page. Try the direct product link.';

  @override
  String get uploadLinkAmazonNotReady =>
      'Amazon prices aren\'t enabled yet. Please use another shop for now.';

  @override
  String get uploadLinkAmazonUnknown => 'We can\'t find this Amazon item.';

  @override
  String get uploadLinkTimeout =>
      'The shop took too long. Please try again in a moment.';

  @override
  String get uploadLinkUnreadable =>
      'We couldn\'t read that page. Try the direct product link.';

  @override
  String get uploadLinkSponsoredUnreadable =>
      'No preview possible – the link is still kept unchanged.';

  @override
  String uploadSummarySponsored(String brand) {
    return 'Sponsored · $brand';
  }

  @override
  String uploadSummaryCode(String code) {
    return 'Discount code: $code';
  }

  @override
  String get reviewReasonTooDark => 'Rejected: the video is too dark.';

  @override
  String get reviewReasonProductUnclear =>
      'Rejected: the product is hard to recognise.';

  @override
  String get reviewReasonLinkMismatch =>
      'Rejected: the link doesn\'t match the product in the video.';

  @override
  String get reviewReasonMissingLabel => 'Rejected: the ad label is missing.';

  @override
  String get reviewReasonOther => 'Rejected';

  @override
  String get creatorCardTitle => 'Wishlo creator';

  @override
  String get creatorApplyButton => 'Apply as a creator';

  @override
  String get creatorStatusPending =>
      'We\'re reviewing your application and will get back to you soon.';

  @override
  String creatorAppliedOn(String date) {
    return 'Applied on $date';
  }

  @override
  String get creatorStatusAccepted =>
      'You\'re a Wishlo creator and can upload videos.';

  @override
  String creatorCommission(String percent) {
    return 'Your commission share: $percent %';
  }

  @override
  String get creatorStatusRejected =>
      'Unfortunately, your application was declined.';

  @override
  String creatorRejectReason(String reason) {
    return 'Reason: $reason';
  }

  @override
  String get creatorApplyAgain => 'Apply again';

  @override
  String get creatorAdminBadge =>
      'Wishlo team: your videos go live without review.';

  @override
  String get creatorApplyTitle => 'Apply as a creator';

  @override
  String get creatorApplyIntro =>
      'Tell us briefly who you are. We review every application personally.';

  @override
  String get creatorFieldDisplayName => 'Display name';

  @override
  String get creatorFieldDisplayNameHint => 'How you appear on your videos';

  @override
  String get creatorFieldSocial => 'Instagram or TikTok profile';

  @override
  String get creatorFieldSocialHint => 'instagram.com/yourname';

  @override
  String get creatorFieldFollowers => 'Followers';

  @override
  String get creatorFieldDescription => 'Short description';

  @override
  String get creatorFieldDescriptionHint =>
      'What kind of gift ideas do you show, and for whom?';

  @override
  String get creatorErrorDisplayName => 'Please use 2 to 50 characters.';

  @override
  String get creatorErrorSocial =>
      'Please enter a link to your Instagram or TikTok profile.';

  @override
  String get creatorErrorFollowers => 'Please enter a whole number.';

  @override
  String get creatorErrorDescription => 'Please use 10 to 500 characters.';

  @override
  String get creatorAcceptGuidelines => 'I accept the creator guidelines.';

  @override
  String get creatorAcceptTerms =>
      'I accept the creator terms, including the licence for Wishlo to use my videos in the app and for advertising.';

  @override
  String get creatorReadGuidelines => 'Read guidelines';

  @override
  String get creatorReadTerms => 'Read terms';

  @override
  String get creatorConsentRequired => 'Please agree to both.';

  @override
  String get creatorSubmit => 'Send application';

  @override
  String get creatorSubmitted => 'Thanks! We\'ve received your application.';

  @override
  String get creatorAlreadyPending =>
      'You\'ve already applied. We\'re reviewing it.';

  @override
  String get creatorGuidelinesTitle => 'Creator guidelines';

  @override
  String get creatorGuidelinesText =>
      '• Show real products you would recommend yourself.\n• Portrait format, 10 to 60 seconds, well lit, the product is clearly visible.\n• Shop links lead exactly to the product shown.\n• Always upload paid partnerships as “Sponsored”. Wishlo labels them as ads.\n• Don\'t put prices in the video – Wishlo shows current prices itself.\n• Only use music, images and brands you have the rights to.\n• No violence, no hate, no dangerous products, no children without their parents\' consent.\n• Every video is reviewed before it goes live. Violations can lead to videos being removed or the partnership ending.';

  @override
  String get creatorTermsTitle => 'Creator terms';

  @override
  String get creatorTermsText =>
      '1. Licence: You grant Wishlo the non-exclusive, royalty-free, worldwide right to show your uploaded videos in the app, adapt them technically (e.g. format, thumbnail) and use them to advertise Wishlo, including on social media and in ads. If you delete a video, its use in the app ends; advertising already running may continue until it ends.\n2. Rights: You confirm that you hold all rights to your videos and that people shown have agreed.\n3. Commission: You receive your agreed share (70 % by default) of the commission Wishlo earns from purchases made through your videos once the shop has confirmed the purchase. Payouts are monthly from €25. Amazon purchases cannot be attributed to a video and are not shared.\n4. Taxes: You are responsible for paying tax on your earnings.\n5. Review: Wishlo reviews every video and may reject or remove videos and end the partnership with 14 days\' notice, or immediately in case of violations.';

  @override
  String get uploadCreatorsOnly =>
      'On Wishlo, only creators upload videos. Apply now – we review every application personally.';

  @override
  String get uploadCreatorPending =>
      'Your creator application is still being reviewed. After that, you can upload videos here.';

  @override
  String feedPriceFromAt(String price, String shop) {
    return 'from $price at $shop';
  }

  @override
  String get priceStandToday => 'As of today';

  @override
  String get feedToShop => 'To the shop';

  @override
  String get feedMoreShops => 'More shops';

  @override
  String get feedAffiliateNote => 'Ad · Commission link';

  @override
  String get feedBought => 'I bought it';

  @override
  String get feedBoughtDone => 'Got it';

  @override
  String get feedBoughtSnack => 'Now under \"Got it\"';

  @override
  String get actionUndo => 'Undo';

  @override
  String get feedDiscountCode => 'Discount code';

  @override
  String get feedCopyCode => 'Copy';

  @override
  String get feedCodeCopied => 'Code copied';

  @override
  String get shopsTitle => 'More shops';

  @override
  String get shopsEmpty => 'There are no shop links for this video right now.';

  @override
  String get shopsUnavailable => 'Currently unavailable';

  @override
  String get shopsAffiliateHint =>
      'Commission links: if you buy through them, Wishlo may earn a commission. Your price stays the same. Prices exclude shipping, sorted by price.';

  @override
  String get feedBudget => 'Budget';

  @override
  String get feedBudgetHint =>
      'Only shows videos with a current price in this range.';

  @override
  String get feedBudgetAll => 'All prices';

  @override
  String get budgetUnder25 => 'under €25';

  @override
  String get budget25to50 => '€25–50';

  @override
  String get budget50to100 => '€50–100';

  @override
  String get budgetOver100 => 'over €100';

  @override
  String get feedBudgetEmpty => 'No videos in this budget.';

  @override
  String get feedBudgetReset => 'Reset filter';

  @override
  String get creatorEarningsButton => 'Earnings';

  @override
  String get earningsTitle => 'Your earnings';

  @override
  String earningsShare(String percent) {
    return 'You get $percent% of the commission Wishlo earns on purchases through your videos.';
  }

  @override
  String get earningsClicks => 'Clicks';

  @override
  String get earningsPurchases => 'Purchases';

  @override
  String get earningsOpen => 'Open';

  @override
  String get earningsOpenHint => 'Not yet confirmed by the shop';

  @override
  String get earningsConfirmed => 'Confirmed';

  @override
  String get earningsPayable => 'Payable';

  @override
  String get earningsPaid => 'Paid out';

  @override
  String earningsRules(int days, String min) {
    return 'Only confirmed commission is paid out, after the return period ($days days), once a month from $min.';
  }

  @override
  String get earningsAmazonNote =>
      'Amazon: we can\'t match purchases via Amazon links to a video because Amazon doesn\'t allow an ID per click. They don\'t show up here and aren\'t paid out to creators.';

  @override
  String get earningsSponsoredNote =>
      'Sponsored videos: we only count clicks. You\'re paid through your deal with the brand.';

  @override
  String get earningsVideos => 'Per video';

  @override
  String earningsVideoStats(int clicks, int purchases) {
    return '$clicks clicks · $purchases purchases';
  }

  @override
  String earningsVideoMoney(String open, String confirmed) {
    return 'open $open · confirmed $confirmed';
  }

  @override
  String get earningsSponsoredTag => 'Sponsored';

  @override
  String get earningsNoVideos => 'No videos yet.';

  @override
  String get earningsPayouts => 'Payouts';

  @override
  String get earningsPayoutPaid => 'transferred';

  @override
  String get earningsPayoutPending => 'processing';

  @override
  String get earningsPayoutFailed => 'failed – we\'ll retry next month';

  @override
  String get earningsAccountTitle => 'Payout account';

  @override
  String get earningsAccountMissing =>
      'To transfer money to you, set up your payout account once with our payment provider Stripe.';

  @override
  String get earningsAccountPending => 'Stripe is still checking your details.';

  @override
  String get earningsAccountRestricted => 'Stripe needs more details from you.';

  @override
  String get earningsAccountVerified => 'Your payout account is set up.';

  @override
  String get earningsAccountSetup => 'Set up account';

  @override
  String get earningsAccountContinue => 'Complete details';

  @override
  String get reportReasonMisleading => 'Price, link or product is wrong';

  @override
  String get reportReasonUndisclosedAd => 'Undisclosed advertising';

  @override
  String get reportDetailsOptional => 'What exactly? (optional)';

  @override
  String get reportDetailsRequired => 'What exactly?';

  @override
  String get reportDetailsHint => 'Briefly describe what\'s wrong';

  @override
  String get reportVideoInfo =>
      'We review every report. If several people report a video, we take it offline until it\'s reviewed.';

  @override
  String get reportSubmit => 'Report';

  @override
  String get moderationReported =>
      'Reported – under review. Several people reported this video; it\'s offline until reviewed.';

  @override
  String get settingsMyReports => 'My reports';

  @override
  String get settingsMyReportsHint => 'Status and decision of your reports';

  @override
  String get myReportsTitle => 'My reports';

  @override
  String get myReportsEmpty => 'You haven\'t reported anything yet.';

  @override
  String get myReportsOpen => 'Received – waiting for review';

  @override
  String get myReportsInReview =>
      'Under review – the content is offline meanwhile';

  @override
  String get myReportsResolved => 'Decided: we took action';

  @override
  String get myReportsRejected => 'Decided: no violation found';

  @override
  String myReportsReceived(String when) {
    return 'Reported $when';
  }

  @override
  String myReportsDecided(String when) {
    return 'Decided $when';
  }

  @override
  String myReportsDetails(String text) {
    return 'Your description: “$text”';
  }

  @override
  String feedCodeShort(String code) {
    return 'Code $code';
  }

  @override
  String get feedWhereCheapest => 'Where is it cheapest?';

  @override
  String get manageInviteTitle => 'Help manage a profile';

  @override
  String get manageInviteText =>
      'You\'ve been invited to help manage a profile. You\'ll see its wishes and can edit them too.';

  @override
  String get manageInviteAccept => 'Help manage';

  @override
  String fitNeedsTraits(String name) {
    return 'There\'s no profile sheet for $name yet.';
  }

  @override
  String fitNoMatch(String name) {
    return 'People like $name haven\'t wished for this so far.';
  }

  @override
  String fitReasonSimilarPeople(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count people with the same profile sheet wish for this',
      one: '1 person with the same profile sheet wishes for this',
    );
    return '$_temp0';
  }

  @override
  String fitHintTraits(String name) {
    return 'Estimated from the profile sheet: what people with the same traits wish for. $name won\'t find out.';
  }

  @override
  String get traitsFill => 'Fill in profile sheet';

  @override
  String get traitsEdit => 'Edit profile sheet';

  @override
  String traitsTitle(String name) {
    return '$name\'s profile sheet';
  }

  @override
  String get traitsTitleOwn => 'My profile sheet';

  @override
  String traitsIntro(String name) {
    return '$name doesn\'t use Wishlo and can\'t like anything. Describe $name briefly – Discover then shows what people with the same traits wish for.';
  }

  @override
  String get traitsIntroOwn =>
      'Optional. Nobody sees your answers; they only help, anonymously, to suggest ideas for people without the app.';

  @override
  String traitsUpTo(int count) {
    return 'up to $count';
  }

  @override
  String get traitsSaved => 'Profile sheet saved';

  @override
  String traitsMinHint(int count) {
    return 'At least $count answers are needed for suggestions.';
  }

  @override
  String get traitQAge => 'Age';

  @override
  String get traitQLeisure => 'Favourite way to spend free time';

  @override
  String get traitQStyle => 'Style';

  @override
  String get traitQSocial => 'More …';

  @override
  String get traitQGift => 'Happiest about';

  @override
  String get traitQTopic => 'Interests';

  @override
  String get traitAge18_29 => '18–29';

  @override
  String get traitAge30_49 => '30–49';

  @override
  String get traitAge50_64 => '50–64';

  @override
  String get traitAge65Plus => '65+';

  @override
  String get traitLeisureCozy => 'Cosy at home';

  @override
  String get traitLeisureActive => 'Active & outdoors';

  @override
  String get traitLeisureTravel => 'Out & travelling';

  @override
  String get traitLeisureCreative => 'Creative & crafty';

  @override
  String get traitStylePractical => 'Simple & practical';

  @override
  String get traitStyleClassic => 'Classic';

  @override
  String get traitStyleModern => 'Modern';

  @override
  String get traitStyleQuirky => 'Unusual';

  @override
  String get traitSocialQuiet => 'Quiet';

  @override
  String get traitSocialOutgoing => 'Sociable';

  @override
  String get traitGiftExperience => 'Experiences';

  @override
  String get traitGiftUseful => 'Useful things';

  @override
  String get traitGiftPersonal => 'Personal things';

  @override
  String get traitGiftTreat => 'Treats';

  @override
  String get traitTopicCooking => 'Cooking & baking';

  @override
  String get traitTopicGarden => 'Garden & plants';

  @override
  String get traitTopicTech => 'Tech';

  @override
  String get traitTopicBooks => 'Books';

  @override
  String get traitTopicSport => 'Sport';

  @override
  String get traitTopicBeauty => 'Beauty & wellness';

  @override
  String get traitTopicMusic => 'Music';

  @override
  String get traitTopicHome => 'Home & decor';

  @override
  String get contactTabTraits => 'Profile sheet';

  @override
  String contactTraitsEmpty(String name) {
    return 'No profile sheet yet. Fill it in – Discover then shows ideas that people like $name wish for.';
  }

  @override
  String contactDiscoverIdeas(String name) {
    return 'Discover ideas for $name';
  }

  @override
  String get contactDiscoverHint =>
      'In Discover you swipe through what people with the same profile sheet wish for.';

  @override
  String get feedPickContacts => 'Without the app';

  @override
  String feedContactNoTraits(String name) {
    return 'Fill in $name\'s profile sheet first, then you\'ll see matching ideas here.';
  }

  @override
  String feedContactEmpty(String name) {
    return 'No ideas for $name yet. As soon as people with the same profile sheet wish for something, it shows up here.';
  }

  @override
  String feedContactSuggested(String name) {
    return 'People like $name wish for this';
  }

  @override
  String fitReasonSimilarPeopleUnhappy(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count people with the same profile sheet didn\'t like it',
      one: '1 person with the same profile sheet didn\'t like it',
    );
    return '$_temp0';
  }

  @override
  String feedContactOnList(String name) {
    return 'On $name\'s list';
  }

  @override
  String get ideaGiven => 'Given';

  @override
  String get ideaStartGroup => 'Start a group';

  @override
  String ideaGivenAsk(String name) {
    return '$name will be asked how they like it.';
  }

  @override
  String giftFeedbackTitleMe(String product) {
    return 'How do you like $product?';
  }

  @override
  String giftFeedbackFrom(String name) {
    return 'Gift from $name';
  }

  @override
  String giftFeedbackTitleFor(String product, String name) {
    return 'How did $name like $product?';
  }

  @override
  String get giftFeedbackHint =>
      'Your answer helps others choose gifts – anonymously.';

  @override
  String get giftFeedbackRate => 'Rate';

  @override
  String get giftFeedbackThanks => 'Thanks! This goes into recommendations.';

  @override
  String get contactWishesTab => 'Wishes';

  @override
  String contactTraitsBanner(String name) {
    return 'Fill in $name\'s profile sheet – Discover then shows matching ideas, and each idea shows whether it fits.';
  }

  @override
  String giftFeedbackFromGroup(String name) {
    return 'Group gift, organised by $name';
  }

  @override
  String get wishSourceTitle => 'How do you know?';

  @override
  String wishSourceSaid(String name) {
    return '$name told me';
  }

  @override
  String get wishSourceNoticed => 'I noticed it myself';

  @override
  String get wishSourceOther => 'Someone else told me';

  @override
  String get wishSourceOtherName => 'Who told you?';

  @override
  String get wishSourceLater => 'Later';

  @override
  String get wishSourceSave => 'Save';

  @override
  String get wishSourceLabel => 'Where from';

  @override
  String get wishSourceMissing => 'Where from? Tap';

  @override
  String wishSourceToYou(String name) {
    return '$name told you';
  }

  @override
  String wishSourceToOther(String name, String by) {
    return '$name told $by';
  }

  @override
  String get wishSourceNoticedYou => 'You noticed it';

  @override
  String wishSourceNoticedOther(String by) {
    return '$by noticed it';
  }

  @override
  String wishSourceAddedBy(String by) {
    return 'Added by $by';
  }

  @override
  String get wishSourceHint =>
      'So you remember later where the idea came from.';

  @override
  String wishCustomTitleFor(String name) {
    return 'Add a wish for $name';
  }

  @override
  String wishCustomHintFor(String name) {
    return 'Write down what $name wants – even if it isn\'t a product here.';
  }

  @override
  String wishCustomNameFor(String name) {
    return 'What does $name want?';
  }

  @override
  String get feedLikeHint =>
      'You like it – your feed learns from it. It only goes on your wish list with “I want this”.';

  @override
  String feedLikeHintEarmark(String name) {
    return 'Save for $name';
  }

  @override
  String feedBrowsingAt(String name) {
    return 'Browsing $name\'s picks · your likes count for you';
  }

  @override
  String get feedLikesForYou => 'Your likes count for you';

  @override
  String get giftFeedbackDontKnow => 'I don\'t know';

  @override
  String get giftFeedbackNoRating => 'Rather not rate';
}
