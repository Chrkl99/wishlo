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

  @override
  String get feedEmptyForYou =>
      'Du hast alles gesehen. Schau später wieder rein!';

  @override
  String get feedEmptyFriends =>
      'Hier erscheinen Videos und Likes deiner Freunde.';

  @override
  String get feedFindFriends => 'Freunde finden';

  @override
  String get feedLoadError => 'Der Feed konnte nicht geladen werden.';

  @override
  String get feedAdLabel => 'Werbung';

  @override
  String feedFriendCreated(String name) {
    return '$name hat das gepostet';
  }

  @override
  String feedFriendLiked(String name) {
    return '$name gefällt das';
  }

  @override
  String feedPriceFrom(String price) {
    return 'ab $price';
  }

  @override
  String get feedPriceUnknown => 'Preis im Shop';

  @override
  String get feedMute => 'Ton aus';

  @override
  String get feedUnmute => 'Ton an';

  @override
  String get feedVideoUnavailable => 'Video gerade nicht verfügbar';

  @override
  String get actionLike => 'Gefällt mir';

  @override
  String get actionOwned => 'Hab ich';

  @override
  String get actionSaveVideo => 'Merken';

  @override
  String get actionEarmark => 'Idee merken';

  @override
  String get actionComments => 'Kommentare';

  @override
  String get actionShare => 'Teilen';

  @override
  String get feedLikedForMe => 'Auf deiner Wunschliste';

  @override
  String feedLikedFor(String name) {
    return 'Auf der Wunschliste von $name';
  }

  @override
  String get feedOwnedSnack =>
      'Als „Hab ich schon“ markiert – niemand schenkt es doppelt.';

  @override
  String get feedNotInterestedSnack => 'Verstanden – du siehst weniger davon.';

  @override
  String get feedSavedSnack => 'Gespeichert';

  @override
  String get feedUnsavedSnack => 'Nicht mehr gespeichert';

  @override
  String get feedChooseFolder => 'Ordner wählen';

  @override
  String get feedMenuNotInterested => 'Nicht mein Ding';

  @override
  String get feedMenuOwned => 'Hab ich schon';

  @override
  String get feedMenuNotOwned => '„Hab ich schon“ zurücknehmen';

  @override
  String get feedMenuReport => 'Video melden';

  @override
  String shareText(String title, String url) {
    return 'Schau mal: $title – gefunden auf Wishlo $url';
  }

  @override
  String get offersTitle => 'Preise vergleichen';

  @override
  String get offersEmpty =>
      'Gerade keine aktuellen Preise. Ausverkaufte oder nicht lesbare Shops zeigen wir ohne Preis.';

  @override
  String get offersAffiliateHint =>
      'Affiliate-Links: Kaufst du darüber, erhält Wishlo eventuell eine Provision. Dein Preis ändert sich nicht.';

  @override
  String get offersOpenFailed => 'Der Link konnte nicht geöffnet werden.';

  @override
  String get foldersTitle => 'Speichern in …';

  @override
  String get foldersNone => 'Ohne Ordner';

  @override
  String get foldersNewHint => 'Neuer Ordner, z. B. Ideen für Papa';

  @override
  String get foldersCreate => 'Anlegen';

  @override
  String foldersSavedIn(String name) {
    return 'In „$name“ gespeichert';
  }

  @override
  String get earmarkTitle => 'Als Idee für…';

  @override
  String get earmarkPrivateHint => 'Nur du siehst deine Ideen.';

  @override
  String get earmarkForLabel => 'Als Idee für… (z. B. Mama)';

  @override
  String get earmarkExisting => 'Schon als Idee gemerkt für';

  @override
  String earmarkDone(String name) {
    return 'Als Idee für $name gemerkt';
  }

  @override
  String get earmarkRemove => 'Idee entfernen';

  @override
  String get commentsTitle => 'Kommentare';

  @override
  String get commentsEmpty => 'Noch keine Kommentare. Schreib den ersten!';

  @override
  String get commentsHint => 'Kommentar schreiben …';

  @override
  String commentsReplyTo(String name) {
    return 'Antwort an $name';
  }

  @override
  String get commentsReply => 'Antworten';

  @override
  String get commentsSend => 'Senden';

  @override
  String get commentsCreator => 'Creator';

  @override
  String get commentsDelete => 'Löschen';

  @override
  String get commentsReport => 'Melden';

  @override
  String get commentsDeleted => 'Kommentar gelöscht';

  @override
  String get commentsLike => 'Kommentar liken';

  @override
  String get reportTitle => 'Warum meldest du das?';

  @override
  String get reportReasonSpam => 'Spam oder Betrug';

  @override
  String get reportReasonOffensive => 'Beleidigend oder hasserfüllt';

  @override
  String get reportReasonInappropriate => 'Unangemessen oder nicht jugendfrei';

  @override
  String get reportReasonDangerous => 'Gefährlich oder illegal';

  @override
  String get reportReasonOther => 'Etwas anderes';

  @override
  String get reportSend => 'Melden';

  @override
  String get reportThanks =>
      'Danke! Wir sehen uns das an und blenden es für dich aus.';

  @override
  String get timeJustNow => 'gerade eben';

  @override
  String timeMinutesAgo(int count) {
    return 'vor $count Min.';
  }

  @override
  String timeHoursAgo(int count) {
    return 'vor $count Std.';
  }

  @override
  String timeDaysAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'vor $count Tagen',
      one: 'vor 1 Tag',
    );
    return '$_temp0';
  }

  @override
  String timeWeeksAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'vor $count Wochen',
      one: 'vor 1 Woche',
    );
    return '$_temp0';
  }

  @override
  String get actionEarmarkShort => 'Als Idee für…';

  @override
  String get navUpload => 'Teilen';

  @override
  String get uploadTitle => 'Geschenkidee teilen';

  @override
  String get uploadStepSource => 'Video oder Fotos';

  @override
  String get uploadStepEdit => 'Schnitt';

  @override
  String get uploadStepDetails => 'Details';

  @override
  String get uploadStepPublish => 'Fertig';

  @override
  String uploadStepOf(int current, int total) {
    return 'Schritt $current von $total';
  }

  @override
  String get uploadNext => 'Weiter';

  @override
  String get uploadBack => 'Zurück';

  @override
  String get uploadKidsBlocked =>
      'Mit einem Kinderprofil kann man keine Videos hochladen. Wechsle dafür zu deinem eigenen Profil.';

  @override
  String get uploadSwitchToMain => 'Zu meinem Profil wechseln';

  @override
  String get uploadSourceIntro =>
      'Zeig eine Geschenkidee in einem kurzen Video: 10 bis 60 Sekunden, Hochformat, mindestens 720p.';

  @override
  String get uploadRecord => 'Aufnehmen';

  @override
  String get uploadFromGallery => 'Video aus der Galerie';

  @override
  String get uploadSourceLandscape =>
      'Das Video ist im Querformat. Bitte nimm es im Hochformat auf.';

  @override
  String get uploadSourceTooShort => 'Das Video ist kürzer als 10 Sekunden.';

  @override
  String get uploadSourceTooLong =>
      'Das Video ist länger als 10 Minuten. Bitte wähle ein kürzeres.';

  @override
  String uploadSourceInfo(String length) {
    return '$length · Hochformat';
  }

  @override
  String get uploadSourceChange => 'Anderes Video';

  @override
  String get uploadTrimTitle => 'Ausschnitt';

  @override
  String get uploadTrimHint =>
      'Höchstens 60 Sekunden. Gekürzt wird nach dem Hochladen, dein Original bleibt unverändert.';

  @override
  String uploadClipLength(String length) {
    return 'Länge $length';
  }

  @override
  String get uploadCoverTitle => 'Cover';

  @override
  String get uploadCoverHint =>
      'Dieses Bild sieht man, bevor das Video startet.';

  @override
  String get uploadOverlayLabel => 'Text im Video';

  @override
  String get uploadOverlayHint => 'z. B. „Perfekt für Kaffeefans“';

  @override
  String get uploadCaptionLabel => 'Beschreibung';

  @override
  String get uploadCategoryLabel => 'Kategorie';

  @override
  String get uploadOccasionsLabel => 'Anlass';

  @override
  String get uploadAgeGroupsLabel => 'Passend für Kinder';

  @override
  String get uploadAgeGroupsHint =>
      'Nur wählen, wenn das Geschenk für Kinder gedacht ist.';

  @override
  String get uploadTagsLabel => 'Tags';

  @override
  String get uploadTagsHint => '#kaffee #küche';

  @override
  String uploadTagsCount(int count) {
    return '$count von 10 Tags';
  }

  @override
  String get occasionBirthday => 'Geburtstag';

  @override
  String get occasionChristmas => 'Weihnachten';

  @override
  String get occasionEaster => 'Ostern';

  @override
  String get occasionCommunion => 'Kommunion & Konfirmation';

  @override
  String get occasionWedding => 'Hochzeit';

  @override
  String get occasionOther => 'Sonstiges';

  @override
  String get priceRangeUnder25 => 'unter 25 €';

  @override
  String get priceRange25to50 => '25–50 €';

  @override
  String get priceRange50to100 => '50–100 €';

  @override
  String get priceRange100to250 => '100–250 €';

  @override
  String get priceRangeFrom250 => 'ab 250 €';

  @override
  String get uploadSummaryTitle => 'Alles bereit';

  @override
  String get uploadSummaryHint =>
      'Nach dem Hochladen prüft das Wishlo-Team dein Video. Erst danach erscheint es im Feed.';

  @override
  String get uploadPublish => 'Veröffentlichen';

  @override
  String uploadUploading(int percent) {
    return 'Wird hochgeladen … $percent %';
  }

  @override
  String get uploadRetry => 'Erneut versuchen';

  @override
  String get uploadResultLive => 'Dein Video ist live!';

  @override
  String get uploadResultReview =>
      'Danke! Dein Video wartet auf Prüfung und erscheint danach im Feed.';

  @override
  String get uploadResultProcessing =>
      'Hochgeladen. Dein Video wird jetzt verarbeitet und danach geprüft.';

  @override
  String get uploadToMyVideos => 'Zu meinen Videos';

  @override
  String get uploadAnother => 'Noch ein Video';

  @override
  String get myVideosTitle => 'Meine Videos';

  @override
  String get myVideosEmpty => 'Du hast noch keine Videos geteilt.';

  @override
  String get myVideosUpload => 'Video teilen';

  @override
  String get myVideosDelete => 'Löschen';

  @override
  String get myVideosDeleteTitle => 'Video löschen?';

  @override
  String get myVideosDeleteBody =>
      'Das Video verschwindet aus dem Feed. Das lässt sich nicht rückgängig machen.';

  @override
  String get myVideosDeleted => 'Video gelöscht';

  @override
  String get videoStatusProcessing => 'Wird verarbeitet';

  @override
  String get videoStatusReview => 'Wartet auf Prüfung';

  @override
  String get videoStatusLive => 'Live';

  @override
  String get videoStatusRemoved => 'Entfernt';

  @override
  String get moderationEdited =>
      'Nach deiner Änderung prüfen wir das Video erneut.';

  @override
  String get moderationNotPortrait => 'Das Video ist nicht im Hochformat.';

  @override
  String get moderationTooLong => 'Das Video ist länger als 60 Sekunden.';

  @override
  String get moderationContent => 'Unser Team schaut sich den Inhalt noch an.';

  @override
  String get moderationRemoved =>
      'Das Video verstößt gegen unsere Regeln und wurde nicht veröffentlicht.';

  @override
  String get moderationFailed =>
      'Das Video konnte nicht verarbeitet werden. Bitte lade es erneut hoch.';

  @override
  String get profileMyVideos => 'Meine Videos';

  @override
  String get wishTabWishes => 'Wünsche';

  @override
  String get wishTabOwned => 'Hab ich schon';

  @override
  String get wishTabMyVideos => 'Meine Videos';

  @override
  String get wishTabVideos => 'Videos';

  @override
  String get wishTabSaved => 'Gespeichert';

  @override
  String get wishDefaultListTitle => 'Wünsche';

  @override
  String get wishEmptyOwn =>
      'Noch keine Wünsche. Was du im Feed likst, landet hier.';

  @override
  String wishEmptyOther(String name) {
    return '$name hat hier noch keine Wünsche.';
  }

  @override
  String get wishEmptyFiltered => 'Keine Wünsche für diesen Filter.';

  @override
  String get wishTopLabel => 'Wünsche ich mir sehr';

  @override
  String get wishStatusFree => 'Frei';

  @override
  String wishStatusReservedBy(String name) {
    return 'Reserviert von $name';
  }

  @override
  String get wishStatusReserved => 'Reserviert';

  @override
  String get wishStatusMine => 'Von dir reserviert';

  @override
  String get wishGive => 'Ich schenke das – reservieren';

  @override
  String get wishCancelReservation => 'Reservierung zurücknehmen';

  @override
  String get wishStartGroup => 'Gruppe starten';

  @override
  String get wishReservedDone =>
      'Reserviert. Andere Schenkende sehen, dass du es kaufst.';

  @override
  String get wishReservationCancelled => 'Reservierung zurückgenommen';

  @override
  String get wishAlreadyReserved => 'Das hat gerade jemand anderes reserviert.';

  @override
  String get wishHiddenBadge => 'Ausgeblendet';

  @override
  String get wishEditTitle => 'Wunsch bearbeiten';

  @override
  String get wishNoteLabel => 'Notiz';

  @override
  String get wishNoteHint => 'z. B. in Blau, Größe M';

  @override
  String get wishOccasionLabel => 'Anlass';

  @override
  String get occasionAny => 'Egal';

  @override
  String get wishHideLabel => 'Ausblenden';

  @override
  String get wishHideHint => 'Besucher sehen den Wunsch dann nicht.';

  @override
  String get wishSave => 'Speichern';

  @override
  String get wishRemove => 'Löschen';

  @override
  String get wishRemoveTitle => 'Wunsch löschen?';

  @override
  String get wishRemoveBody => 'Das Like wird dabei ebenfalls zurückgenommen.';

  @override
  String get wishRemoveFromListBody =>
      'Der Wunsch wird nur aus dieser Liste entfernt.';

  @override
  String get wishRemoved => 'Wunsch gelöscht';

  @override
  String get wishSort => 'Sortieren';

  @override
  String get wishSortDone => 'Fertig';

  @override
  String get wishFilter => 'Filter';

  @override
  String get wishFilterReset => 'Zurücksetzen';

  @override
  String get wishFilterApply => 'Anzeigen';

  @override
  String get wishFilterAll => 'Alle';

  @override
  String get wishFilterPrice => 'Preis';

  @override
  String get wishFilterCategory => 'Kategorie';

  @override
  String get wishFilterOccasion => 'Anlass';

  @override
  String wishBudget(String amount) {
    return 'Budget bis $amount';
  }

  @override
  String wishViews(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'In den letzten 30 Tagen $count Aufrufe',
      one: 'In den letzten 30 Tagen 1 Aufruf',
      zero: 'In den letzten 30 Tagen hat noch niemand hineingeschaut',
    );
    return '$_temp0';
  }

  @override
  String get wishParentsHint =>
      'Als Elternteil siehst du, wer was reserviert hat.';

  @override
  String get listNew => 'Neue Liste';

  @override
  String get listEdit => 'Liste bearbeiten';

  @override
  String get listTitleLabel => 'Name der Liste';

  @override
  String get listTitleHint => 'z. B. Weihnachten';

  @override
  String get listBudgetLabel => 'Budget in € (optional)';

  @override
  String get listBudgetHint => 'z. B. 30';

  @override
  String get listSave => 'Speichern';

  @override
  String get listDelete => 'Liste löschen';

  @override
  String get listDeleteTitle => 'Liste löschen?';

  @override
  String get listDeleteBody =>
      'Die Wünsche bleiben in den anderen Listen erhalten.';

  @override
  String get listDeleted => 'Liste gelöscht';

  @override
  String get listAddWishes => 'Wünsche hinzufügen';

  @override
  String get listAddWishesTitle => 'Aus den Wünschen übernehmen';

  @override
  String get listAddNone => 'Alle Wünsche sind schon in dieser Liste.';

  @override
  String listAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Wünsche hinzugefügt',
      one: '1 Wunsch hinzugefügt',
      zero: 'Nichts Neues hinzugefügt',
    );
    return '$_temp0';
  }

  @override
  String get listAddConfirm => 'Hinzufügen';

  @override
  String get listShare => 'Teilen';

  @override
  String get listShareTitle => 'Liste teilen';

  @override
  String get listShareHint =>
      'Wer den Link hat, sieht die Liste ohne App und kann Wünsche reservieren.';

  @override
  String get listShareNoExpiry => 'Ohne Ablauf';

  @override
  String get listShare30 => '30 Tage';

  @override
  String get listShare90 => '90 Tage';

  @override
  String get listShareCreate => 'Link erstellen';

  @override
  String get listShareSend => 'Link senden';

  @override
  String get listShareRevoke => 'Link widerrufen';

  @override
  String get listShareRevoked =>
      'Link widerrufen. Der alte Link funktioniert nicht mehr.';

  @override
  String get listShareActive => 'Link aktiv';

  @override
  String listShareActiveUntil(String date) {
    return 'Link aktiv bis $date';
  }

  @override
  String listShareMessage(String name, String link) {
    return 'Wunschliste von $name: $link';
  }

  @override
  String listShareSubject(String name) {
    return 'Wunschliste von $name';
  }

  @override
  String get ownedEmptyOwn =>
      'Hier steht, was du schon hast. Tipp im Feed auf „Hab ich schon“.';

  @override
  String get ownedEmptyOther => 'Noch nichts eingetragen.';

  @override
  String get savedEmpty =>
      'Gespeicherte Videos siehst nur du. Tipp im Feed auf „Merken“.';

  @override
  String get savedAll => 'Alle';

  @override
  String get savedRemove => 'Nicht mehr merken';

  @override
  String get creatorVideosEmpty => 'Noch keine Videos.';

  @override
  String childWishesTitle(String name) {
    return 'Wünsche von $name';
  }

  @override
  String get friendsViewProfile => 'Profil ansehen';

  @override
  String get offersAdLabel => 'Anzeige';

  @override
  String get offersStale =>
      'Diese Preise sind nicht von heute. Sie werden jede Nacht neu abgerufen.';

  @override
  String get offersLastKnown =>
      'Aktuelle Preise sind gerade nicht abrufbar. Du siehst den letzten bekannten Stand.';

  @override
  String get offersUpdating =>
      'Die Preise werden gerade aktualisiert. Schau gleich noch mal rein.';

  @override
  String get offersUnavailable =>
      'Gerade keine Preise abrufbar. Versuch es später noch einmal.';

  @override
  String get offersChanged =>
      'Die Angebote haben sich geändert. Die Liste ist jetzt aktuell.';

  @override
  String get offersUpdatedJustNow => 'Preise gerade aktualisiert';

  @override
  String offersUpdatedMinutes(int count) {
    return 'Stand: vor $count Min.';
  }

  @override
  String offersUpdatedHours(int count) {
    return 'Stand: vor $count Std.';
  }

  @override
  String offersUpdatedDate(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return 'Stand: $dateString';
  }

  @override
  String get shareMyList => 'Wunschliste teilen';

  @override
  String sharedListTitle(String name) {
    return 'Wünsche von $name';
  }

  @override
  String get sharedListGone =>
      'Diese Liste gibt es nicht mehr, oder der Link ist abgelaufen.';

  @override
  String get sharedListToFeed => 'Zum Feed';

  @override
  String get sharedListOwnHint =>
      'Das ist deine eigene Liste. Was reserviert ist, bleibt eine Überraschung.';

  @override
  String get loginForSharedList =>
      'Jemand hat dir eine Wunschliste geschickt. Melde dich kurz an, dann siehst du alle Details und kannst etwas reservieren.';

  @override
  String get navGroups => 'Gruppen';

  @override
  String get groupsTitle => 'Geschenkgruppen';

  @override
  String get groupsEmpty =>
      'Noch keine Geschenkgruppe. Tippe oben auf +, um eine zu starten.';

  @override
  String get groupsActive => 'Laufend';

  @override
  String get groupsDone => 'Abgeschlossen';

  @override
  String get groupsNotices => 'Neuigkeiten';

  @override
  String get groupsNoticesRead => 'Alle gelesen';

  @override
  String groupFor(String name) {
    return 'Für $name';
  }

  @override
  String groupGiftFor(String name) {
    return 'Geschenk für $name';
  }

  @override
  String groupProgress(String collected, String target) {
    return '$collected von $target';
  }

  @override
  String groupPaidCount(int paid, int total) {
    return '$paid von $total haben bezahlt';
  }

  @override
  String groupDaysLeft(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Noch $days Tage',
      one: 'Noch 1 Tag',
      zero: 'Frist endet heute',
    );
    return '$_temp0';
  }

  @override
  String groupDeadlineOn(String date) {
    return 'Frist: $date';
  }

  @override
  String get groupStatusOpen => 'Sammelt';

  @override
  String get groupStatusFunded => 'Ziel erreicht';

  @override
  String get groupStatusPaidOut => 'Ausgezahlt';

  @override
  String get groupStatusCompleted => 'Gekauft';

  @override
  String get groupStatusRefunded => 'Erstattet';

  @override
  String get groupStatusCancelled => 'Abgebrochen';

  @override
  String get groupBreakdownTitle => 'So setzt sich das Ziel zusammen';

  @override
  String get groupBreakdownGift => 'Geschenk';

  @override
  String get groupBreakdownBuffer => 'Puffer';

  @override
  String get groupBreakdownPayoutFee => 'Auszahlungskosten (Stripe)';

  @override
  String get groupBreakdownTarget => 'Zielbetrag';

  @override
  String get groupBreakdownHint =>
      'Die Auszahlungskosten fallen an, wenn das Geld an den Organisator geht. Was übrig bleibt, wird anteilig erstattet.';

  @override
  String get groupMyShare => 'Dein Anteil';

  @override
  String get groupMyShareOpen => 'Dein Anteil steht noch nicht fest.';

  @override
  String get groupPay => 'Anteil bezahlen';

  @override
  String get groupPaid => 'Bezahlt';

  @override
  String get groupProcessing => 'Lastschrift läuft';

  @override
  String groupRefundedMine(String amount) {
    return '$amount an dich erstattet';
  }

  @override
  String get groupMembers => 'Mitglieder';

  @override
  String get groupMemberGuest => 'Gast';

  @override
  String get groupMemberOrganizer => 'Organisator';

  @override
  String get groupMemberMe => 'Du';

  @override
  String get groupInvite => 'Einladen';

  @override
  String get groupInviteLink => 'Link teilen';

  @override
  String get groupInviteFriends => 'Freunde hinzufügen';

  @override
  String groupInviteText(String name, String link) {
    return 'Wir legen zusammen für ein Geschenk für $name. Mach mit: $link';
  }

  @override
  String groupInviteHint(String name) {
    return 'Schick den Link nicht an $name – es soll eine Überraschung bleiben.';
  }

  @override
  String get groupFriendsTitle => 'Freunde hinzufügen';

  @override
  String get groupFriendsEmpty => 'Alle deine Freunde sind schon dabei.';

  @override
  String groupFriendsAdd(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Personen hinzufügen',
      one: '1 Person hinzufügen',
    );
    return '$_temp0';
  }

  @override
  String groupFriendsAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Personen hinzugefügt.',
      one: '1 Person hinzugefügt.',
      zero: 'Niemand neu hinzugefügt.',
    );
    return '$_temp0';
  }

  @override
  String get groupOrganizerTools => 'Für dich als Organisator';

  @override
  String get groupEdit => 'Ziel und Frist ändern';

  @override
  String get groupEditHint =>
      'Du kannst das Ziel senken und mit dem gesammelten Geld kaufen. Bereits gezahlte Anteile bleiben, wie sie sind.';

  @override
  String get groupSplit => 'Aufteilung';

  @override
  String get groupSplitEqual => 'Gleichmäßig';

  @override
  String get groupSplitCustom => 'Frei festlegen';

  @override
  String groupSplitSum(String sum, String target) {
    return 'Summe $sum · Ziel $target';
  }

  @override
  String get groupSplitMismatch =>
      'Die Anteile müssen zusammen genau das Ziel ergeben.';

  @override
  String get groupNudge => 'Erinnern';

  @override
  String groupNudged(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Personen erinnert.',
      one: '1 Person erinnert.',
      zero: 'Gerade erst erinnert – versuch es später nochmal.',
    );
    return '$_temp0';
  }

  @override
  String get groupTransfer => 'Organisator übergeben';

  @override
  String groupTransferConfirm(String name) {
    return '$name wird Organisator und bekommt die Auszahlung. Fortfahren?';
  }

  @override
  String groupTransferDone(String name) {
    return '$name ist jetzt Organisator.';
  }

  @override
  String get groupCancel => 'Gruppe abbrechen';

  @override
  String get groupCancelConfirm =>
      'Die Gruppe wird beendet und alle bekommen ihr Geld zurück. Wirklich abbrechen?';

  @override
  String get groupCancelled => 'Gruppe abgebrochen. Das Geld wird erstattet.';

  @override
  String get groupLeave => 'Gruppe verlassen';

  @override
  String get groupLeaveConfirm =>
      'Du verlässt die Gruppe. Die anderen Anteile werden neu verteilt.';

  @override
  String get groupLeft => 'Du hast die Gruppe verlassen.';

  @override
  String get groupPayoutTitle => 'Auszahlung';

  @override
  String get groupPayoutAccountNone =>
      'Für die Auszahlung brauchst du ein Auszahlungskonto. Stripe prüft dafür einmal deine Identität.';

  @override
  String get groupPayoutAccountPending => 'Stripe prüft gerade deine Angaben.';

  @override
  String get groupPayoutAccountRestricted =>
      'Stripe braucht noch Angaben von dir.';

  @override
  String get groupPayoutAccountVerified => 'Auszahlungskonto geprüft.';

  @override
  String get groupConnect => 'Auszahlungskonto einrichten';

  @override
  String get groupConnectContinue => 'Angaben vervollständigen';

  @override
  String get groupPayout => 'Geld auszahlen';

  @override
  String get groupPayoutWaiting =>
      'Ausgezahlt wird, sobald das Ziel erreicht ist oder du es auf den gesammelten Betrag senkst.';

  @override
  String get groupPayoutKeepTitle => 'Was passiert mit dem Puffer?';

  @override
  String get groupPayoutKeepBuffer => 'Puffer mit auszahlen';

  @override
  String get groupPayoutRefundBuffer => 'Puffer erstatten';

  @override
  String get groupPayoutKeepHint =>
      'Erstattet wird anteilig an alle, die gezahlt haben.';

  @override
  String get groupPayoutDone =>
      'Auszahlung angestoßen. Das Geld ist in 1–3 Werktagen auf deinem Konto.';

  @override
  String get groupPayoutPending => 'Auszahlung läuft.';

  @override
  String get groupReceipt => 'Beleg hochladen';

  @override
  String get groupReceiptHint =>
      'Lade den Kaufbeleg hoch, damit alle sehen, dass das Geschenk gekauft ist.';

  @override
  String get groupReceiptCamera => 'Foto machen';

  @override
  String get groupReceiptGallery => 'Aus der Galerie';

  @override
  String get groupReceiptDone => 'Beleg gespeichert. Danke!';

  @override
  String get groupReceiptShow => 'Beleg ansehen';

  @override
  String get groupClosedRefunded =>
      'Das Ziel wurde bis zur Frist nicht erreicht. Alle bekommen ihr Geld zurück.';

  @override
  String get groupClosedCancelled =>
      'Die Gruppe wurde abgebrochen. Alle bekommen ihr Geld zurück.';

  @override
  String get groupClosedCompleted => 'Das Geschenk ist gekauft.';

  @override
  String groupClosedPaidOut(String name) {
    return 'Das Geld ist an $name ausgezahlt. Jetzt fehlt nur noch der Beleg.';
  }

  @override
  String groupFundedHint(String name) {
    return 'Ziel erreicht! $name kann jetzt auszahlen und kaufen.';
  }

  @override
  String get startGroupTitle => 'Geschenkgruppe starten';

  @override
  String startGroupIntro(String title) {
    return 'Ihr legt zusammen für „$title“. Du bist Organisator: Das Geld geht am Ende an dich, du kaufst das Geschenk.';
  }

  @override
  String get startGroupGiftLabel => 'Preis des Geschenks';

  @override
  String get startGroupBufferLabel => 'Puffer (optional)';

  @override
  String get startGroupBufferHint =>
      'Für Versand oder Preisschwankungen. Was übrig bleibt, wird erstattet.';

  @override
  String get startGroupDeadline => 'Frist';

  @override
  String get startGroupAmountInvalid =>
      'Bitte gib einen Betrag ein, z. B. 49,99.';

  @override
  String startGroupPerPerson(String target, String per) {
    return 'Ziel $target · allein $per, wird mit jedem Mitglied weniger';
  }

  @override
  String get startGroupCreate => 'Gruppe starten';

  @override
  String get startGroupCreated => 'Gruppe gestartet. Lade jetzt andere ein.';

  @override
  String get payTitle => 'Anteil bezahlen';

  @override
  String get payShare => 'Anteil';

  @override
  String get payFee => 'Servicegebühr';

  @override
  String get payTotal => 'Gesamt';

  @override
  String get payFeeHint =>
      'Die Servicegebühr ist genau das, was Stripe für die Zahlungsart berechnet. Wishlo verdient daran nichts.';

  @override
  String get payMethodCard => 'Karte, Apple Pay, Google Pay';

  @override
  String get payMethodSepa => 'SEPA-Lastschrift';

  @override
  String get payMethodSepaHint => 'Dauert ein paar Tage, bis das Geld da ist.';

  @override
  String get payContinue => 'Weiter zu Stripe';

  @override
  String get payOpened =>
      'Zahlung geöffnet. Der Fortschritt aktualisiert sich von selbst.';

  @override
  String get joinGroupTitle => 'Einladung';

  @override
  String joinGroupIntro(String organizer, String name) {
    return '$organizer sammelt für ein Geschenk für $name.';
  }

  @override
  String joinGroupMembers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Personen sind dabei',
      one: '1 Person ist dabei',
    );
    return '$_temp0';
  }

  @override
  String get joinGroupJoin => 'Mitmachen';

  @override
  String get joinGroupOpen => 'Zur Gruppe';

  @override
  String get joinGroupGone => 'Diese Einladung gilt nicht mehr.';

  @override
  String get joinGroupClosed => 'Die Gruppe sammelt nicht mehr.';

  @override
  String get joinGroupFull => 'Die Gruppe ist voll.';

  @override
  String get loginForGroup =>
      'Du wurdest zu einer Geschenkgruppe eingeladen. Melde dich kurz an, dann kannst du mitmachen.';

  @override
  String get wishStatusGroup => 'Gruppe sammelt';

  @override
  String get wishGroupJoin => 'Bei der Gruppe mitmachen';

  @override
  String get wishGroupOpen => 'Zur Gruppe';

  @override
  String noticeInvite(String by, String title) {
    return '$by hat dich zu „$title“ eingeladen.';
  }

  @override
  String noticeReminder(String title) {
    return 'Dein Anteil für „$title“ ist noch offen.';
  }

  @override
  String noticeNudge(String by, String title) {
    return '$by erinnert dich an deinen Anteil für „$title“.';
  }

  @override
  String noticeDeadline(String title) {
    return 'Morgen endet die Frist für „$title“.';
  }

  @override
  String noticeFunded(String title) {
    return '„$title“ hat das Ziel erreicht.';
  }

  @override
  String noticeOrganizer(String title) {
    return 'Du bist jetzt Organisator von „$title“.';
  }

  @override
  String noticePaidOut(String title) {
    return 'Das Geld für „$title“ ist ausgezahlt.';
  }

  @override
  String noticeCompleted(String title) {
    return '„$title“ ist gekauft.';
  }

  @override
  String noticeClosed(String title) {
    return '„$title“ ist beendet, dein Geld wird erstattet.';
  }

  @override
  String noticeGeneric(String title) {
    return 'Neues zu „$title“';
  }

  @override
  String get noticeUntitled => 'eure Gruppe';

  @override
  String get navChats => 'Chats';

  @override
  String get chatsTitle => 'Chats';

  @override
  String get chatsEmpty =>
      'Noch keine Chats. Schreib einer Freundin oder einem Freund – oder plant zusammen ein Geschenk.';

  @override
  String get chatsRequests => 'Nachrichtenanfragen';

  @override
  String get chatsNew => 'Neuer Chat';

  @override
  String get chatKidsNoChat =>
      'Kinderprofile haben keinen Chat. Wechsle oben zu deinem Profil, um zu schreiben.';

  @override
  String get chatGroupFallback => 'Gruppenchat';

  @override
  String chatGiftFor(String name) {
    return 'Geschenk für $name';
  }

  @override
  String chatMembers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Personen',
      one: '1 Person',
    );
    return '$_temp0';
  }

  @override
  String chatTyping(String name) {
    return '$name schreibt …';
  }

  @override
  String get chatTypingMany => 'Mehrere schreiben …';

  @override
  String get chatYou => 'Du';

  @override
  String get chatPreviewImage => '📷 Foto';

  @override
  String get chatPreviewVideo => '🎬 Video';

  @override
  String get chatPreviewSharedVideo => '🎞️ Video aus dem Feed';

  @override
  String get chatPreviewSharedProduct => '🎁 Produkt';

  @override
  String get chatPreviewDeleted => 'Nachricht gelöscht';

  @override
  String chatPreviewSender(String name, String text) {
    return '$name: $text';
  }

  @override
  String get chatNoMessages => 'Noch keine Nachrichten. Sag hallo!';

  @override
  String get chatInputHint => 'Nachricht';

  @override
  String get chatSend => 'Senden';

  @override
  String get chatAttach => 'Anhängen';

  @override
  String get chatAttachPhoto => 'Foto aus der Galerie';

  @override
  String get chatAttachVideo => 'Video aus der Galerie (max. 2 Min.)';

  @override
  String get chatAttachCamera => 'Foto aufnehmen';

  @override
  String get chatVideoTooLong =>
      'Das Video ist länger als 2 Minuten. Kürze es bitte vorher.';

  @override
  String get chatFileTooLarge => 'Die Datei ist zu groß.';

  @override
  String get chatRead => 'Gelesen';

  @override
  String chatReadBy(int count) {
    return 'Gelesen von $count';
  }

  @override
  String get chatSending => 'Wird gesendet …';

  @override
  String get chatFailed => 'Nicht gesendet – tippen zum Wiederholen';

  @override
  String get chatRetry => 'Erneut senden';

  @override
  String get chatDiscard => 'Verwerfen';

  @override
  String get chatDeleted => 'Diese Nachricht wurde gelöscht.';

  @override
  String get chatCopy => 'Kopieren';

  @override
  String get chatCopied => 'Kopiert';

  @override
  String get chatDelete => 'Für alle löschen';

  @override
  String get chatDeleteConfirm => 'Die Nachricht wird für alle gelöscht.';

  @override
  String get chatDeleteTooLate =>
      'Nachrichten lassen sich nur in der ersten Stunde löschen.';

  @override
  String get chatReportMessage => 'Nachricht melden';

  @override
  String get chatReportProfile => 'Person melden';

  @override
  String get chatReportThanks => 'Danke! Wir sehen uns das an.';

  @override
  String get chatMute => 'Stummschalten';

  @override
  String get chatUnmute => 'Stummschaltung aufheben';

  @override
  String get chatMuted => 'Stummgeschaltet';

  @override
  String get chatBlock => 'Blockieren';

  @override
  String chatBlockConfirm(String name) {
    return '$name blockieren? Ihr seid dann keine Freunde mehr und könnt euch nicht mehr schreiben.';
  }

  @override
  String chatBlockedDone(String name) {
    return '$name ist blockiert.';
  }

  @override
  String get chatUnblock => 'Blockierung aufheben';

  @override
  String chatBlockedByMe(String name) {
    return 'Du hast $name blockiert.';
  }

  @override
  String get chatBlockedOther =>
      'Du kannst in diesem Chat nicht mehr schreiben.';

  @override
  String get chatRename => 'Umbenennen';

  @override
  String get chatRenameTitle => 'Name des Chats';

  @override
  String get chatAddMembers => 'Leute hinzufügen';

  @override
  String chatMembersAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Personen hinzugefügt',
      one: '1 Person hinzugefügt',
      zero: 'Niemand hinzugefügt',
    );
    return '$_temp0';
  }

  @override
  String get chatShowMembers => 'Mitglieder';

  @override
  String get chatLeave => 'Chat verlassen';

  @override
  String get chatLeaveDirect => 'Chat ausblenden';

  @override
  String get chatLeaveConfirm => 'Du siehst diesen Chat danach nicht mehr.';

  @override
  String get chatOpenGroup => 'Zur Gruppe';

  @override
  String chatGiftSecret(String name) {
    return 'Geheim: $name sieht diesen Chat nicht.';
  }

  @override
  String chatRequestIncoming(String name) {
    return '$name möchte dir schreiben. $name sieht erst, ob du gelesen hast, wenn du annimmst.';
  }

  @override
  String get chatRequestAccept => 'Annehmen';

  @override
  String get chatRequestDecline => 'Ablehnen';

  @override
  String chatRequestOutgoing(String name, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'noch $count Nachrichten',
      one: 'noch 1 Nachricht',
      zero: 'keine Nachricht',
    );
    return 'Anfrage gesendet. Bis $name antwortet, kannst du $_temp0 schicken.';
  }

  @override
  String get chatRequestBadge => 'Anfrage';

  @override
  String get chatGone => 'Diesen Chat gibt es nicht mehr.';

  @override
  String get chatNewTitle => 'Neuer Chat';

  @override
  String get chatNewHint =>
      'Wähle eine Person für einen Einzelchat oder mehrere für eine Gruppe.';

  @override
  String get chatNewNoFriends =>
      'Du hast noch keine Freunde in Wishlo. Füge zuerst Freunde hinzu.';

  @override
  String get chatNewGroupName => 'Name der Gruppe';

  @override
  String get chatNewStart => 'Chat starten';

  @override
  String get chatNewStartGroup => 'Gruppe erstellen';

  @override
  String get chatMessageButton => 'Nachricht';

  @override
  String get chatShareTitle => 'In einen Chat senden';

  @override
  String chatShareSent(String name) {
    return 'An $name gesendet';
  }

  @override
  String get chatShareNone => 'Noch keine Chats zum Senden.';

  @override
  String get shareChooseTitle => 'Teilen';

  @override
  String get shareToChat => 'In einen Chat senden';

  @override
  String get shareElsewhere => 'Woanders teilen';

  @override
  String chatProductPriceFrom(String price) {
    return 'ab $price';
  }

  @override
  String get chatCompare => 'Preise vergleichen';

  @override
  String get chatWatchVideo => 'Ansehen';

  @override
  String get chatVideoUnavailable => 'Dieses Video ist nicht mehr verfügbar.';

  @override
  String get chatMediaError => 'Konnte nicht geladen werden';

  @override
  String get groupChat => 'Chat';

  @override
  String get settingsTitle => 'Einstellungen';

  @override
  String get settingsBlocked => 'Blockierte Personen';

  @override
  String get settingsBlockedEmpty => 'Du hast niemanden blockiert.';

  @override
  String get settingsPrivacySection => 'Daten und Privatsphäre';

  @override
  String get settingsAccountSection => 'Konto';

  @override
  String get settingsAnalytics => 'Nutzung anonym auswerten';

  @override
  String get settingsAnalyticsHint =>
      'Hilft uns zu verstehen, was in Wishlo gut funktioniert. Ohne Namen oder Inhalte.';

  @override
  String get settingsExport => 'Meine Daten exportieren';

  @override
  String get settingsExportHint =>
      'Alles, was du angelegt hast, als Datei (JSON).';

  @override
  String get settingsExportSubject => 'Meine Wishlo-Daten';

  @override
  String get settingsModeration => 'Hinweise der Moderation';

  @override
  String get settingsDeleteAccount => 'Konto löschen';

  @override
  String get analyticsConsentTitle => 'Dürfen wir mitzählen?';

  @override
  String get analyticsConsentBody =>
      'Wir möchten anonym zählen, welche Funktionen genutzt werden – zum Beispiel wie oft Videos geliked oder Listen geteilt werden. Keine Namen, keine Inhalte. Du kannst das jederzeit in den Einstellungen ändern.';

  @override
  String get analyticsConsentYes => 'Ja, gern';

  @override
  String get analyticsConsentNo => 'Nein, danke';

  @override
  String get deleteTitle => 'Konto löschen';

  @override
  String get deleteIntro => 'Das wird endgültig gelöscht:';

  @override
  String get deleteItemProfile =>
      'Dein Profil, deine Freundschaften und Wunschlisten';

  @override
  String get deleteItemKids =>
      'Kinderprofile – außer ein zweites Elternteil verwaltet sie mit, dann übernimmt es';

  @override
  String get deleteItemContent =>
      'Deine Videos, Kommentare, Reaktionen und gespeicherten Videos';

  @override
  String get deleteItemChats =>
      'Deine Chat-Nachrichten (für alle geleert) samt Fotos und Videos';

  @override
  String get deleteKept =>
      'Zahlungen in Geschenkgruppen bleiben für die Abrechnung erhalten, ohne Bezug zu deinem Konto.';

  @override
  String get deleteExportFirst => 'Tipp: Exportiere vorher deine Daten.';

  @override
  String get deleteConfirmWord => 'LÖSCHEN';

  @override
  String deleteConfirmLabel(String word) {
    return 'Zur Bestätigung $word eingeben';
  }

  @override
  String get deleteButton => 'Konto endgültig löschen';

  @override
  String get deleteBlockedTitle => 'Erst diese Gruppen abschließen';

  @override
  String get deleteBlockedBody =>
      'Du organisierst Geschenkgruppen, in denen schon Geld liegt. Übertrage die Organisation an jemand anderen oder brich die Gruppe ab – dann bekommen alle ihr Geld zurück. Danach kannst du dein Konto löschen.';

  @override
  String deleteBlockerMoney(String amount) {
    return '$amount gesammelt';
  }

  @override
  String get deleteBlockerPayout =>
      'Auszahlung läuft – bitte warten, bis sie abgeschlossen ist';

  @override
  String get deleteBlockerUntitled => 'Geschenkgruppe';

  @override
  String get deleteReauthTitle => 'Bitte bestätige, dass du es bist';

  @override
  String deleteReauthBody(String email) {
    return 'Wir schicken dir einen Code an $email.';
  }

  @override
  String get deleteReauthSend => 'Code senden';

  @override
  String get deleteReauthCode => 'Code aus der E-Mail';

  @override
  String get deleteReauthConfirm => 'Bestätigen und löschen';

  @override
  String get deleteReauthApple => 'Mit Apple bestätigen';

  @override
  String get deleteReauthGoogle => 'Mit Google bestätigen';

  @override
  String get deleteDone => 'Dein Konto wurde gelöscht.';

  @override
  String get moderationTitle => 'Hinweise der Moderation';

  @override
  String get moderationEmpty => 'Keine Hinweise – alles in Ordnung.';

  @override
  String get moderationActionHide => 'Ausgeblendet';

  @override
  String get moderationActionDelete => 'Gelöscht';

  @override
  String get moderationActionBan => 'Konto gesperrt';

  @override
  String get moderationTargetVideo => 'Video';

  @override
  String get moderationTargetComment => 'Kommentar';

  @override
  String get moderationTargetMessage => 'Nachricht';

  @override
  String get moderationTargetProfile => 'Profil';

  @override
  String moderationReason(String reason) {
    return 'Begründung: $reason';
  }

  @override
  String get moderationAppeal => 'Widerspruch einlegen';

  @override
  String get moderationAppealHint =>
      'Warum war die Entscheidung falsch? Ein Mensch prüft sie erneut.';

  @override
  String get moderationAppealSend => 'Widerspruch senden';

  @override
  String get moderationAppealSent => 'Widerspruch eingegangen. Wir melden uns.';

  @override
  String get moderationAppealOpen => 'Widerspruch wird geprüft';

  @override
  String get moderationAppealUpheld =>
      'Widerspruch abgelehnt – die Entscheidung bleibt';

  @override
  String get moderationAppealReverted =>
      'Widerspruch erfolgreich – rückgängig gemacht';

  @override
  String get moderationAppealExpired =>
      'Die Frist für einen Widerspruch ist abgelaufen.';

  @override
  String moderationAppealNote(String note) {
    return 'Antwort: $note';
  }

  @override
  String get searchTooltip => 'Suchen';

  @override
  String get searchFieldHint => 'Personen, Geschenke, Videos …';

  @override
  String get searchTabPeople => 'Personen';

  @override
  String get searchTabGifts => 'Geschenke';

  @override
  String get searchTabVideos => 'Videos';

  @override
  String get searchRecent => 'Zuletzt gesucht';

  @override
  String get searchClearRecent => 'Verlauf löschen';

  @override
  String get searchStart => 'Such nach Freunden, Geschenkideen oder Videos.';

  @override
  String get searchTypeMore => 'Bitte mindestens 2 Zeichen eingeben.';

  @override
  String get searchNoPeople => 'Niemand gefunden.';

  @override
  String get searchNoGifts => 'Keine Geschenke gefunden.';

  @override
  String get searchNoVideos => 'Keine Videos gefunden.';

  @override
  String get searchFriends => 'Deine Freunde';

  @override
  String get searchRelationFriend => 'Befreundet';

  @override
  String get searchRelationChild => 'Dein Kind';

  @override
  String get searchRelationOutgoing => 'Anfrage gesendet';

  @override
  String get searchRelationIncoming => 'Möchte mit dir befreundet sein';

  @override
  String searchVideoCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Videos',
      one: '1 Video',
      zero: 'Noch kein Video',
    );
    return '$_temp0';
  }

  @override
  String get productTitle => 'Geschenk';

  @override
  String get productWish => 'Wünsche ich mir';

  @override
  String get productWished => 'Auf meiner Wunschliste';

  @override
  String productWishFor(String name) {
    return 'Für $name wünschen';
  }

  @override
  String get productOwned => 'Hab ich';

  @override
  String get productForWhom => 'Als Idee für…';

  @override
  String get productVideos => 'Videos dazu';

  @override
  String get productNoVideos => 'Noch keine Videos zu diesem Geschenk.';

  @override
  String productSatisfaction(int percent, int total) {
    return '$percent % von $total Besitzern sind zufrieden';
  }

  @override
  String get productMyRating => 'Deine Bewertung';

  @override
  String get productRateNow => 'Bewerten';

  @override
  String get satisfactionQuestion => 'Wie viele Sterne gibst du?';

  @override
  String get satisfactionHint =>
      'Deine Freunde sehen das unter „Hab ich schon“. Das hilft ihnen beim Schenken.';

  @override
  String get satisfactionHappy => 'Zufrieden';

  @override
  String get satisfactionOkay => 'Geht so';

  @override
  String get satisfactionUnhappy => 'Nicht zufrieden';

  @override
  String get satisfactionSkip => 'Überspringen';

  @override
  String get satisfactionThanks => 'Danke für deine Bewertung!';

  @override
  String fitWished(String name) {
    return '$name wünscht sich genau das!';
  }

  @override
  String fitOwned(String name) {
    return '$name hat das schon.';
  }

  @override
  String fitGood(String name) {
    return 'Könnte $name gut gefallen';
  }

  @override
  String fitMaybe(String name) {
    return 'Könnte $name gefallen';
  }

  @override
  String fitUnlikely(String name) {
    return 'Passt eher nicht zu $name';
  }

  @override
  String fitUnknown(String name) {
    return 'Für eine Einschätzung hat $name noch zu wenig gelikt.';
  }

  @override
  String fitReasonInterest(String category) {
    return '$category gehört zu den Interessen';
  }

  @override
  String fitReasonSimilar(int count, String category) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Mag schon $count Sachen aus $category',
      one: 'Mag schon 1 Sache aus $category',
    );
    return '$_temp0';
  }

  @override
  String fitReasonBrand(String brand) {
    return 'Mag schon etwas von $brand';
  }

  @override
  String get fitReasonAge => 'Passt nicht zur Altersgruppe';

  @override
  String fitReasonOwnersHappy(int percent) {
    return '$percent % der Besitzer sind zufrieden';
  }

  @override
  String fitReasonOwnersUnhappy(int percent) {
    return 'Nur $percent % der Besitzer sind zufrieden';
  }

  @override
  String fitHint(String name) {
    return 'Geschätzt aus Likes, „Hab ich“ und Interessen. $name erfährt davon nichts.';
  }

  @override
  String earmarkFor(String name) {
    return 'Als Idee für $name merken';
  }

  @override
  String get earmarkOtherPerson => 'Andere Person';

  @override
  String get earmarkSearchHint => 'Person suchen (Name oder @handle)';

  @override
  String get earmarkOrName => 'Nicht in der App? Einfach einen Namen eingeben:';

  @override
  String get earmarksTitle => 'Meine Ideen';

  @override
  String get earmarksEmpty =>
      'Noch keine Ideen. Tipp im Feed auf „Als Idee für…“.';

  @override
  String get earmarksLink => 'Mit Profil verknüpfen';

  @override
  String earmarksLinked(String name) {
    return 'Mit $name verknüpft';
  }

  @override
  String earmarksLinkTitle(String label) {
    return '„$label“ mit einem Profil verknüpfen';
  }

  @override
  String earmarksForPerson(String name) {
    return 'Deine Ideen für $name';
  }

  @override
  String get earmarksOnlyYou => 'Nur du siehst das.';

  @override
  String get earmarksTooltip => 'Ideen';

  @override
  String get feedFriendsAll => 'Alle';

  @override
  String feedFriendProfile(String name) {
    return 'Wunschprofil von $name';
  }

  @override
  String feedFriendEmpty(String name) {
    return '$name hat noch nichts gelikt.';
  }

  @override
  String get actionWish => 'Wünsche ich mir';

  @override
  String get actionOwnedLong => 'Hab ich schon';

  @override
  String get actionMore => 'Mehr';

  @override
  String feedFriendWished(String name) {
    return '$name wünscht sich das';
  }

  @override
  String get feedPickFriend => 'Freund auswählen';

  @override
  String get feedPickFriendHint => 'Freund suchen';

  @override
  String get feedFriendAllHint => 'Alles von deinen Freunden';

  @override
  String get feedFriendNone => 'Kein Freund gefunden.';

  @override
  String get feedWishedSnack => 'Auf deiner Wunschliste';

  @override
  String feedWishedFor(String name) {
    return 'Auf der Wunschliste von $name';
  }

  @override
  String get wishTabSuggestions => 'Vorschläge';

  @override
  String suggestionsIntro(String name) {
    return 'Passt vielleicht zu $name – steht aber nicht auf der Wunschliste. Grundlage: Likes, Wünsche und was $name schon hat und mag.';
  }

  @override
  String get suggestionsEmpty =>
      'Noch zu wenig Likes und Wünsche für Vorschläge.';

  @override
  String earmarkStartGroup(String name) {
    return 'Gruppe für $name starten';
  }

  @override
  String get earmarkStartGroupTooltip => 'Geschenkgruppe starten';

  @override
  String get wishTabEarmarks => 'Ideen';

  @override
  String feedFriendMaySuit(String name) {
    return 'Könnte $name gefallen';
  }

  @override
  String get followFollow => 'Folgen';

  @override
  String get followFollowing => 'Gefolgt';

  @override
  String get profileCountFriends => 'Freunde';

  @override
  String get profileCountFollowers => 'Follower';

  @override
  String get profileCountFollowing => 'Folge ich';

  @override
  String get profilePublicTitle => 'Öffentliches Profil';

  @override
  String get profilePublicOn => 'Alle können dein Profil sehen und dir folgen.';

  @override
  String get profilePublicOff => 'Nur Freunde sehen dein Profil.';

  @override
  String get profilePublicBadge => 'Öffentlich';

  @override
  String get profilePrivateBadge => 'Privat';

  @override
  String get followListEmpty => 'Noch niemand.';

  @override
  String get wishAddCustom => 'Eigener Wunsch';

  @override
  String get wishCustomTitle => 'Eigenen Wunsch eintragen';

  @override
  String get wishCustomHint =>
      'Nicht alles gibt es hier als Produkt. Schreib einfach auf, was du dir wünschst.';

  @override
  String get wishCustomName => 'Was wünschst du dir?';

  @override
  String get wishCustomNameHint =>
      'z. B. Kochkurs, Konzertkarten, rote Wollmütze';

  @override
  String get wishCustomNote =>
      'Details: Größe, Farbe, Laden oder Link (optional)';

  @override
  String get wishCustomPrice => 'Ungefährer Preis in € (optional)';

  @override
  String get wishCustomSave => 'Auf die Liste';

  @override
  String get wishCustomAdded => 'Steht jetzt auf der Liste.';

  @override
  String get wishCustomBadge => 'Eigener Wunsch';

  @override
  String get profileSectionMe => 'Für mich';

  @override
  String get profileSectionFriends => 'Freunde';

  @override
  String get occasionsTab => 'Anlässe';

  @override
  String get occasionsIntro =>
      'Wer als Nächstes dran ist, steht oben. Geburtstage deiner Freunde kommen automatisch dazu.';

  @override
  String get occasionsEmpty => 'Noch keine Anlässe.';

  @override
  String get occasionAdd => 'Anlass hinzufügen';

  @override
  String occasionInDays(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'in $days Tagen',
      one: 'Morgen',
      zero: 'Heute',
    );
    return '$_temp0';
  }

  @override
  String occasionLine(String title, String date) {
    return '$title · $date';
  }

  @override
  String get occasionForLabel => 'Für wen?';

  @override
  String get occasionForHint => 'Name, z. B. Mama';

  @override
  String get occasionTitleLabel => 'Anlass';

  @override
  String get occasionTitleHint => 'z. B. Hochzeitstag';

  @override
  String get occasionPresetWeddingDay => 'Hochzeitstag';

  @override
  String get occasionPresetAnniversary => 'Jahrestag';

  @override
  String get occasionPresetNameDay => 'Namenstag';

  @override
  String get occasionPickDate => 'Datum wählen';

  @override
  String get occasionYearly => 'Kommt jedes Jahr wieder.';

  @override
  String get occasionSave => 'Speichern';

  @override
  String get occasionDelete => 'Entfernen';

  @override
  String get occasionAdded => 'Anlass gespeichert.';

  @override
  String get settingsProfileSection => 'Profil';

  @override
  String get childrenTooltip => 'Kinderprofile';

  @override
  String feedModeWishes(String name) {
    return 'Das wünscht sich $name';
  }

  @override
  String feedModeMightLike(String name) {
    return 'Das könnte $name gefallen';
  }

  @override
  String feedToProfile(String name) {
    return 'Zum Profil von $name';
  }

  @override
  String feedFriendMightEmpty(String name) {
    return 'Gerade keine Ideen für $name. Schau später wieder vorbei.';
  }

  @override
  String offersRedirect(String shop, String price) {
    return 'Weiter zu $shop · $price';
  }

  @override
  String get offersOtherShops => 'Andere Shops';

  @override
  String ideasCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Ideen',
      one: '1 Idee',
      zero: 'Noch keine Ideen',
    );
    return '$_temp0';
  }

  @override
  String ideasEmptyFor(String name) {
    return 'Noch keine Ideen für $name. Tipp im Feed auf „Als Idee für…“ oder entdecke für $name.';
  }

  @override
  String get contactBadge => 'Profil ohne App';

  @override
  String contactManagedBy(String names) {
    return 'Gepflegt von $names';
  }

  @override
  String contactDiscover(String name) {
    return 'Für $name entdecken';
  }

  @override
  String get contactInvite => 'Mitpflegen einladen';

  @override
  String contactInviteTitle(String name) {
    return '$name gemeinsam pflegen';
  }

  @override
  String contactInviteBody(String name) {
    return 'Schick den Link z. B. an deine Schwester. Wer ihn öffnet, kann eintragen, was $name gefällt und was $name schon hat.';
  }

  @override
  String get contactInviteCopy => 'Link kopieren';

  @override
  String get contactInviteCopied =>
      'Link kopiert – jetzt z. B. per WhatsApp schicken.';

  @override
  String contactTabLikes(String name) {
    return 'Gefällt $name';
  }

  @override
  String contactTabOwned(String name) {
    return 'Hat $name schon';
  }

  @override
  String contactLikesEmpty(String name) {
    return 'Noch nichts eingetragen. Trag selbst etwas ein oder entdecke für $name im Feed.';
  }

  @override
  String get contactAddOwned => 'Eintragen';

  @override
  String contactOwnedTitle(String name) {
    return 'Was $name schon hat';
  }

  @override
  String get contactOwnedName => 'Was ist es?';

  @override
  String get contactOwnedHint => 'z. B. Kaffeevollautomat, Gartenschere';

  @override
  String switcherFor(String name) {
    return 'Für $name';
  }

  @override
  String switcherForHint(String name) {
    return 'Was du likst, landet in ${name}s Profil.';
  }

  @override
  String feedForContact(String name) {
    return 'Likes landen bei $name';
  }

  @override
  String get startGroupMembersTitle => 'Wer schenkt mit?';

  @override
  String get startGroupMembersHint =>
      'Wähle direkt aus, wer dabei sein soll. Weitere kannst du später einladen.';

  @override
  String startGroupPerPersonN(String target, String per, int count) {
    return 'Ziel $target · $per pro Person bei $count Personen';
  }

  @override
  String get newGroupTitle => 'Neue Geschenkgruppe';

  @override
  String get newGroupWho => 'Wen wollt ihr beschenken?';

  @override
  String newGroupGiftFor(String name) {
    return 'Geschenk für $name';
  }

  @override
  String newGroupWishes(String name) {
    return 'Das wünscht sich $name';
  }

  @override
  String get newGroupIdeas => 'Deine Ideen';

  @override
  String newGroupNoWishes(String name) {
    return '$name hat noch keine Wünsche.';
  }

  @override
  String newGroupNoIdeas(String name) {
    return 'Noch keine Ideen für $name. Im Feed über „Als Idee für…“ sammeln.';
  }

  @override
  String get newGroupHasGroup => 'Gruppe läuft schon';

  @override
  String get ownedCommentLabel => 'Ein Satz dazu (freiwillig)';

  @override
  String get ownedCommentHint => 'z. B. Super leise, nutze ich jeden Tag';

  @override
  String get ownedNegativeSnack =>
      'Danke! Wir zeigen dir und deinen Freunden weniger Ähnliches.';

  @override
  String get productReviews => 'Bewertungen';

  @override
  String get productNoReviews => 'Noch keine Bewertungen.';

  @override
  String get reviewFriend => 'Freund*in';

  @override
  String get wishAddCustomTooltip => 'Eigenen Wunsch hinzufügen';

  @override
  String fitReasonBadExperience(String category) {
    return 'Schlechte Erfahrung mit Ähnlichem ($category)';
  }

  @override
  String startGroupCreatedWith(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Gruppe gestartet – $count Personen sind eingeladen.',
      one: 'Gruppe gestartet – 1 Person ist eingeladen.',
    );
    return '$_temp0';
  }

  @override
  String get feedGiftMenu => 'Geschenk';

  @override
  String get feedGiftOwnedHint => 'Dann schenkt es dir niemand doppelt.';

  @override
  String get feedMenuUnsave => 'Aus „Gemerkt“ entfernen';

  @override
  String get feedUpload => 'Video hochladen';

  @override
  String get feedSendToFriends => 'An Freunde senden';

  @override
  String get feedMenuShareLink => 'Link teilen';

  @override
  String get feedMenuShareLinkHint => 'Außerhalb der App, z. B. per WhatsApp';

  @override
  String get feedLikedBurst => 'Gefällt mir';

  @override
  String get settingsEditProfileHint => 'Name, Bild, Bio und Geburtstag';

  @override
  String get wishGiveHint =>
      'Kein Kauf hier: Es wird nur für dich reserviert, damit es niemand doppelt schenkt. Kaufen kannst du es danach im Shop deiner Wahl.';

  @override
  String get listDatePick => 'Datum (optional)';

  @override
  String get listDateClear => 'Datum entfernen';

  @override
  String get listDateHint =>
      'Mit Datum erscheint der Anlass bei deinen Freunden, z. B. eure Hochzeit.';

  @override
  String get listPartnersLabel => 'Gemeinsam mit';

  @override
  String get listPartnersHint =>
      'Für Hochzeit oder gemeinsame Feier: Die Liste gehört euch beiden.';

  @override
  String listTogetherWith(String names) {
    return 'gemeinsam mit $names';
  }

  @override
  String get occasionPresetWedding => 'Hochzeit';

  @override
  String get occasionYearlyLabel => 'Jedes Jahr';

  @override
  String get occasionOnce =>
      'Nur einmal, z. B. eine Hochzeit. Danach verschwindet der Anlass.';

  @override
  String get wishTargetTitle => 'Auf welche Wunschliste?';

  @override
  String get wishTargetDefaultHint => 'Alle deine Wünsche';

  @override
  String wishTargetListHint(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Wünsche',
      one: '1 Wunsch',
      zero: 'Noch leer',
    );
    return '$_temp0 · landet auch in „Wünsche“';
  }

  @override
  String get wishTargetNew => 'Neue Liste für einen Anlass';

  @override
  String get wishTargetNewHint => 'z. B. Geburtstag, Hochzeit, Weihnachten';

  @override
  String wishAddedToList(String title) {
    return 'Auf „$title“ gelegt';
  }

  @override
  String get listEmptyCustom =>
      'Die Liste ist noch leer. Füge Wünsche hinzu, wann du willst: über ＋ oder aus deinen Wünschen.';

  @override
  String get stars1 => 'Gar nicht zufrieden';

  @override
  String get stars2 => 'Eher nicht zufrieden';

  @override
  String get stars3 => 'Geht so';

  @override
  String get stars4 => 'Zufrieden';

  @override
  String get stars5 => 'Begeistert';

  @override
  String get starsTapHint => 'Tippe auf die Sterne';

  @override
  String starsSemantics(String value) {
    return '$value von 5 Sternen';
  }

  @override
  String productStars(String average, int total) {
    return '$average von 5 · $total Bewertungen';
  }

  @override
  String get uploadSourceIntroMedia =>
      'Zeig eine Geschenkidee in einem kurzen Video (höchstens 60 Sekunden, Hochformat) oder mit mehreren Fotos zum Durchwischen.';

  @override
  String uploadPhotos(int max) {
    return 'Fotos wählen (bis zu $max)';
  }

  @override
  String uploadPhotosInfo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Fotos ausgewählt',
      one: '1 Foto ausgewählt',
    );
    return '$_temp0';
  }

  @override
  String uploadPhotosTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Fotos',
      one: '1 Foto',
    );
    return '$_temp0';
  }

  @override
  String get uploadPhotosHint =>
      'Gedrückt halten und ziehen, um die Reihenfolge zu ändern. Das erste Foto ist das Titelbild.';

  @override
  String get uploadStepPhotos => 'Fotos';

  @override
  String get uploadOverlayLabelPhoto => 'Text auf dem Bild';

  @override
  String get feedComparePrices => 'Preise vergleichen';

  @override
  String get wishComparePrices => 'Preise vergleichen';

  @override
  String get priceToday => 'Preis von heute';

  @override
  String get priceShippingExtra => 'zzgl. Versand';

  @override
  String get uploadStepLinks => 'Links';

  @override
  String get uploadSourceLowResolution =>
      'Die Auflösung ist zu gering. Bitte nimm mindestens in 720p auf.';

  @override
  String get uploadKindTitle => 'Was für ein Video ist das?';

  @override
  String get uploadKindWishlo => 'Wishlo-Video';

  @override
  String get uploadKindWishloHint =>
      'Ohne Marken-Deal. 1–3 Shop-Links, wir zeigen den aktuellen Preis.';

  @override
  String get uploadKindSponsored => 'Gesponsert';

  @override
  String get uploadKindSponsoredHint =>
      'Mit Marken-Deal. Dein Link bleibt unverändert, Label „Werbung“, kein Preisvergleich.';

  @override
  String get uploadBrandLabel => 'Marke';

  @override
  String get uploadLinksTitle => 'Shop-Links';

  @override
  String get uploadLinksHint =>
      'Den Preis musst du nicht eingeben – wir lesen ihn aus dem Link.';

  @override
  String get uploadSponsoredLinkTitle => 'Dein Link zur Marke';

  @override
  String get uploadSponsoredLinkHint =>
      'Wir übernehmen den Link genau so, wie du ihn eingibst.';

  @override
  String get uploadLinkFirst => 'Dein Link';

  @override
  String get uploadSponsoredLinkLabel => 'Link zur Marke';

  @override
  String uploadLinkMore(int number) {
    return 'Weiterer Shop $number (optional)';
  }

  @override
  String get uploadLinkRemove => 'Link entfernen';

  @override
  String get uploadLinkAdd => 'Weiteren Shop hinzufügen';

  @override
  String get uploadDiscountCodeLabel => 'Rabattcode (optional)';

  @override
  String get uploadSponsoredLabelNote =>
      'Das Video wird automatisch als „Werbung“ gekennzeichnet.';

  @override
  String get uploadLinksCheck => 'Links prüfen';

  @override
  String get uploadLinksNoneReadable =>
      'Mindestens ein Link muss lesbar sein und einen Preis haben.';

  @override
  String uploadLinkFound(String title, String price, String shop) {
    return '$title · $price bei $shop';
  }

  @override
  String uploadLinkRecognized(String title) {
    return 'Erkannt: $title';
  }

  @override
  String get uploadLinkUnavailable =>
      'Gerade nicht lieferbar – wir zeigen dafür keinen Preis.';

  @override
  String get uploadLinkInvalid =>
      'Bitte gib einen vollständigen Link ein (https://…).';

  @override
  String get uploadLinkNoPrice =>
      'Auf der Seite haben wir keinen Preis gefunden. Versuch den direkten Link zum Produkt.';

  @override
  String get uploadLinkAmazonNotReady =>
      'Amazon-Preise sind noch nicht freigeschaltet. Nimm vorerst einen anderen Shop.';

  @override
  String get uploadLinkAmazonUnknown =>
      'Diesen Amazon-Artikel finden wir nicht.';

  @override
  String get uploadLinkTimeout =>
      'Der Shop hat zu lange gebraucht. Versuch es gleich noch einmal.';

  @override
  String get uploadLinkUnreadable =>
      'Die Seite konnte nicht gelesen werden. Versuch es mit dem direkten Link zum Produkt.';

  @override
  String get uploadLinkSponsoredUnreadable =>
      'Keine Vorschau möglich – der Link wird trotzdem unverändert übernommen.';

  @override
  String uploadSummarySponsored(String brand) {
    return 'Gesponsert · $brand';
  }

  @override
  String uploadSummaryCode(String code) {
    return 'Rabattcode: $code';
  }

  @override
  String get reviewReasonTooDark => 'Abgelehnt: Das Video ist zu dunkel.';

  @override
  String get reviewReasonProductUnclear =>
      'Abgelehnt: Das Produkt ist nicht gut zu erkennen.';

  @override
  String get reviewReasonLinkMismatch =>
      'Abgelehnt: Der Link passt nicht zum Produkt im Video.';

  @override
  String get reviewReasonMissingLabel =>
      'Abgelehnt: Die Werbe-Kennzeichnung fehlt.';

  @override
  String get reviewReasonOther => 'Abgelehnt';

  @override
  String get creatorCardTitle => 'Wishlo-Creator';

  @override
  String get creatorApplyButton => 'Als Creator bewerben';

  @override
  String get creatorStatusPending =>
      'Deine Bewerbung wird geprüft. Wir melden uns bald.';

  @override
  String creatorAppliedOn(String date) {
    return 'Beworben am $date';
  }

  @override
  String get creatorStatusAccepted =>
      'Du bist Wishlo-Creator und kannst Videos hochladen.';

  @override
  String creatorCommission(String percent) {
    return 'Dein Provisionsanteil: $percent %';
  }

  @override
  String get creatorStatusRejected => 'Deine Bewerbung wurde leider abgelehnt.';

  @override
  String creatorRejectReason(String reason) {
    return 'Grund: $reason';
  }

  @override
  String get creatorApplyAgain => 'Erneut bewerben';

  @override
  String get creatorAdminBadge =>
      'Wishlo-Team: Deine Videos gehen ohne Prüfung live.';

  @override
  String get creatorApplyTitle => 'Als Creator bewerben';

  @override
  String get creatorApplyIntro =>
      'Erzähl uns kurz, wer du bist. Wir prüfen jede Bewerbung persönlich.';

  @override
  String get creatorFieldDisplayName => 'Anzeigename';

  @override
  String get creatorFieldDisplayNameHint => 'So erscheinst du an deinen Videos';

  @override
  String get creatorFieldSocial => 'Instagram- oder TikTok-Profil';

  @override
  String get creatorFieldSocialHint => 'instagram.com/deinname';

  @override
  String get creatorFieldFollowers => 'Follower';

  @override
  String get creatorFieldDescription => 'Kurze Beschreibung';

  @override
  String get creatorFieldDescriptionHint =>
      'Welche Geschenkideen zeigst du, und für wen?';

  @override
  String get creatorErrorDisplayName => 'Bitte 2 bis 50 Zeichen.';

  @override
  String get creatorErrorSocial =>
      'Bitte einen Link zu deinem Instagram- oder TikTok-Profil.';

  @override
  String get creatorErrorFollowers => 'Bitte eine ganze Zahl eingeben.';

  @override
  String get creatorErrorDescription => 'Bitte 10 bis 500 Zeichen.';

  @override
  String get creatorAcceptGuidelines =>
      'Ich akzeptiere die Creator-Richtlinien.';

  @override
  String get creatorAcceptTerms =>
      'Ich akzeptiere die Nutzungsbedingungen für Creator, einschließlich der Lizenz für Wishlo, meine Videos in der App und für Werbung zu nutzen.';

  @override
  String get creatorReadGuidelines => 'Richtlinien lesen';

  @override
  String get creatorReadTerms => 'Bedingungen lesen';

  @override
  String get creatorConsentRequired => 'Bitte stimme beiden Punkten zu.';

  @override
  String get creatorSubmit => 'Bewerbung absenden';

  @override
  String get creatorSubmitted => 'Danke! Deine Bewerbung ist eingegangen.';

  @override
  String get creatorAlreadyPending =>
      'Du hast dich schon beworben. Wir prüfen gerade.';

  @override
  String get creatorGuidelinesTitle => 'Creator-Richtlinien';

  @override
  String get creatorGuidelinesText =>
      '• Zeig echte Produkte, die du selbst empfehlen würdest.\n• Hochformat, 10 bis 60 Sekunden, gut beleuchtet, das Produkt ist klar zu erkennen.\n• Shop-Links führen genau zum gezeigten Produkt.\n• Bezahlte Kooperationen lädst du immer als „Gesponsert“ hoch. Wishlo kennzeichnet sie als Werbung.\n• Keine Preise ins Video schreiben – Wishlo zeigt aktuelle Preise selbst an.\n• Musik, Bilder und Marken nur, wenn du die Rechte daran hast.\n• Keine Gewalt, kein Hass, keine gefährlichen Produkte, keine Kinder ohne Einwilligung der Eltern.\n• Jedes Video wird vor der Veröffentlichung geprüft. Verstöße können zur Löschung von Videos oder zum Ende der Zusammenarbeit führen.';

  @override
  String get creatorTermsTitle => 'Nutzungsbedingungen für Creator';

  @override
  String get creatorTermsText =>
      '1. Lizenz: Du räumst Wishlo das einfache, unentgeltliche, räumlich unbeschränkte Recht ein, deine hochgeladenen Videos in der App zu zeigen, technisch anzupassen (z. B. Format, Vorschaubild) und für Werbung für Wishlo zu nutzen, auch in sozialen Medien und Anzeigen. Löschst du ein Video, endet die Nutzung in der App; bereits laufende Werbung darf bis zu ihrem Ende weiterlaufen.\n2. Rechte: Du versicherst, dass du alle Rechte an deinen Videos hast und dass gezeigte Personen einverstanden sind.\n3. Provision: Du erhältst deinen vereinbarten Anteil (Standard 70 %) an der Provision, die Wishlo für Käufe über deine Videos erhält, sobald der Shop den Kauf bestätigt hat. Ausgezahlt wird monatlich ab 25 €. Käufe bei Amazon lassen sich keinem Video zuordnen und werden nicht beteiligt.\n4. Steuern: Für die Versteuerung deiner Einnahmen bist du selbst verantwortlich.\n5. Prüfung: Wishlo prüft jedes Video und darf Videos ablehnen oder entfernen sowie die Zusammenarbeit mit einer Frist von 14 Tagen, bei Verstößen sofort, beenden.';

  @override
  String get uploadCreatorsOnly =>
      'Videos laden bei Wishlo nur Creator hoch. Bewirb dich – wir prüfen jede Bewerbung persönlich.';

  @override
  String get uploadCreatorPending =>
      'Deine Creator-Bewerbung wird noch geprüft. Danach kannst du hier Videos hochladen.';

  @override
  String feedPriceFromAt(String price, String shop) {
    return 'ab $price bei $shop';
  }

  @override
  String get priceStandToday => 'Stand: heute';

  @override
  String get feedToShop => 'Zum Shop';

  @override
  String get feedMoreShops => 'Weitere Shops';

  @override
  String get feedAffiliateNote => 'Anzeige · Provisionslink';

  @override
  String get feedBought => 'Ich hab\'s gekauft';

  @override
  String get feedBoughtDone => 'Besorgt';

  @override
  String get feedBoughtSnack => 'Jetzt unter „Hab ich schon“';

  @override
  String get actionUndo => 'Rückgängig';

  @override
  String get feedDiscountCode => 'Rabattcode';

  @override
  String get feedCopyCode => 'Kopieren';

  @override
  String get feedCodeCopied => 'Code kopiert';

  @override
  String get shopsTitle => 'Weitere Shops';

  @override
  String get shopsEmpty => 'Für dieses Video gibt es gerade keine Shop-Links.';

  @override
  String get shopsUnavailable => 'Gerade nicht lieferbar';

  @override
  String get shopsAffiliateHint =>
      'Provisionslinks: Kaufst du darüber, erhält Wishlo eventuell eine Provision. Dein Preis ändert sich nicht. Preise ohne Versand, Reihenfolge nach Preis.';

  @override
  String get feedBudget => 'Budget';

  @override
  String get feedBudgetHint =>
      'Zeigt nur Videos mit aktuellem Preis in diesem Bereich.';

  @override
  String get feedBudgetAll => 'Alle Preise';

  @override
  String get budgetUnder25 => 'unter 25 €';

  @override
  String get budget25to50 => '25–50 €';

  @override
  String get budget50to100 => '50–100 €';

  @override
  String get budgetOver100 => 'über 100 €';

  @override
  String get feedBudgetEmpty => 'Keine Videos in diesem Budget.';

  @override
  String get feedBudgetReset => 'Filter zurücksetzen';

  @override
  String get creatorEarningsButton => 'Einnahmen';

  @override
  String get earningsTitle => 'Deine Einnahmen';

  @override
  String earningsShare(String percent) {
    return 'Du bekommst $percent % der Provision, die Wishlo für Käufe über deine Videos erhält.';
  }

  @override
  String get earningsClicks => 'Klicks';

  @override
  String get earningsPurchases => 'Käufe';

  @override
  String get earningsOpen => 'Offen';

  @override
  String get earningsOpenHint => 'Vom Shop noch nicht bestätigt';

  @override
  String get earningsConfirmed => 'Bestätigt';

  @override
  String get earningsPayable => 'Auszahlbar';

  @override
  String get earningsPaid => 'Ausgezahlt';

  @override
  String earningsRules(int days, String min) {
    return 'Ausgezahlt wird nur bestätigte Provision nach Ablauf der Rückgabefrist ($days Tage), einmal im Monat ab $min.';
  }

  @override
  String get earningsAmazonNote =>
      'Amazon: Käufe über Amazon-Links können wir keinem Video zuordnen, weil Amazon keine Kennung je Klick erlaubt. Sie erscheinen hier deshalb nicht und werden nicht an Creator ausgezahlt.';

  @override
  String get earningsSponsoredNote =>
      'Gesponserte Videos: Wir zählen nur die Klicks. Deine Vergütung läuft über deinen Deal mit der Marke.';

  @override
  String get earningsVideos => 'Je Video';

  @override
  String earningsVideoStats(int clicks, int purchases) {
    return '$clicks Klicks · $purchases Käufe';
  }

  @override
  String earningsVideoMoney(String open, String confirmed) {
    return 'offen $open · bestätigt $confirmed';
  }

  @override
  String get earningsSponsoredTag => 'Gesponsert';

  @override
  String get earningsNoVideos => 'Noch keine Videos.';

  @override
  String get earningsPayouts => 'Auszahlungen';

  @override
  String get earningsPayoutPaid => 'überwiesen';

  @override
  String get earningsPayoutPending => 'in Bearbeitung';

  @override
  String get earningsPayoutFailed =>
      'fehlgeschlagen – neuer Versuch im nächsten Monat';

  @override
  String get earningsAccountTitle => 'Auszahlungskonto';

  @override
  String get earningsAccountMissing =>
      'Damit wir dir Geld überweisen können, richte einmalig dein Auszahlungskonto bei unserem Zahlungsdienstleister Stripe ein.';

  @override
  String get earningsAccountPending => 'Stripe prüft noch deine Angaben.';

  @override
  String get earningsAccountRestricted =>
      'Stripe braucht noch Angaben von dir.';

  @override
  String get earningsAccountVerified => 'Auszahlungskonto ist eingerichtet.';

  @override
  String get earningsAccountSetup => 'Konto einrichten';

  @override
  String get earningsAccountContinue => 'Angaben vervollständigen';

  @override
  String get reportReasonMisleading => 'Preis, Link oder Produkt stimmt nicht';

  @override
  String get reportReasonUndisclosedAd => 'Werbung nicht gekennzeichnet';

  @override
  String get reportDetailsOptional => 'Was genau? (optional)';

  @override
  String get reportDetailsRequired => 'Was genau?';

  @override
  String get reportDetailsHint => 'Beschreib kurz, was nicht stimmt';

  @override
  String get reportVideoInfo =>
      'Wir prüfen jede Meldung. Melden mehrere Personen ein Video, nehmen wir es bis zur Prüfung offline.';

  @override
  String get reportSubmit => 'Melden';

  @override
  String get moderationReported =>
      'Gemeldet – wird geprüft. Mehrere Personen haben das Video gemeldet; es ist bis zur Prüfung offline.';

  @override
  String get settingsMyReports => 'Meine Meldungen';

  @override
  String get settingsMyReportsHint =>
      'Stand und Entscheidung zu deinen Meldungen';

  @override
  String get myReportsTitle => 'Meine Meldungen';

  @override
  String get myReportsEmpty => 'Du hast noch nichts gemeldet.';

  @override
  String get myReportsOpen => 'Eingegangen – wartet auf Prüfung';

  @override
  String get myReportsInReview =>
      'In Prüfung – der Inhalt ist bis dahin offline';

  @override
  String get myReportsResolved => 'Entschieden: Wir haben Maßnahmen ergriffen';

  @override
  String get myReportsRejected => 'Entschieden: kein Verstoß festgestellt';

  @override
  String myReportsReceived(String when) {
    return 'Gemeldet $when';
  }

  @override
  String myReportsDecided(String when) {
    return 'Entschieden $when';
  }

  @override
  String myReportsDetails(String text) {
    return 'Deine Beschreibung: „$text“';
  }

  @override
  String feedCodeShort(String code) {
    return 'Code $code';
  }

  @override
  String get feedWhereCheapest => 'Wo am günstigsten?';

  @override
  String get manageInviteTitle => 'Profil mitpflegen';

  @override
  String get manageInviteText =>
      'Du wurdest eingeladen, ein Profil mitzupflegen. Danach siehst du seine Wünsche und kannst sie mit bearbeiten.';

  @override
  String get manageInviteAccept => 'Mitpflegen';

  @override
  String fitNeedsTraits(String name) {
    return 'Für $name gibt es noch keinen Steckbrief.';
  }

  @override
  String fitNoMatch(String name) {
    return 'Leute wie $name wünschen sich das bisher nicht.';
  }

  @override
  String fitReasonSimilarPeople(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Leute mit gleichem Steckbrief wünschen sich das',
      one: '1 Person mit gleichem Steckbrief wünscht sich das',
    );
    return '$_temp0';
  }

  @override
  String fitHintTraits(String name) {
    return 'Geschätzt aus dem Steckbrief: was sich Leute mit den gleichen Eigenschaften wünschen. $name erfährt davon nichts.';
  }

  @override
  String get traitsFill => 'Steckbrief ausfüllen';

  @override
  String get traitsEdit => 'Steckbrief bearbeiten';

  @override
  String traitsTitle(String name) {
    return 'Steckbrief von $name';
  }

  @override
  String get traitsTitleOwn => 'Mein Steckbrief';

  @override
  String traitsIntro(String name) {
    return '$name hat kein Wishlo und kann nichts liken. Beschreib $name kurz – in Entdecken siehst du dann, was sich Leute mit den gleichen Eigenschaften wünschen.';
  }

  @override
  String get traitsIntroOwn =>
      'Freiwillig. Deine Antworten sieht niemand; sie helfen nur anonym dabei, Leuten ohne App passende Ideen vorzuschlagen.';

  @override
  String traitsUpTo(int count) {
    return 'bis zu $count';
  }

  @override
  String get traitsSaved => 'Steckbrief gespeichert';

  @override
  String traitsMinHint(int count) {
    return 'Mindestens $count Antworten, damit es Vorschläge gibt.';
  }

  @override
  String get traitQAge => 'Alter';

  @override
  String get traitQLeisure => 'Freizeit am liebsten';

  @override
  String get traitQStyle => 'Stil';

  @override
  String get traitQSocial => 'Eher …';

  @override
  String get traitQGift => 'Freut sich am meisten über';

  @override
  String get traitQTopic => 'Interessen';

  @override
  String get traitAge18_29 => '18–29';

  @override
  String get traitAge30_49 => '30–49';

  @override
  String get traitAge50_64 => '50–64';

  @override
  String get traitAge65Plus => '65+';

  @override
  String get traitLeisureCozy => 'Gemütlich zu Hause';

  @override
  String get traitLeisureActive => 'Sportlich & draußen';

  @override
  String get traitLeisureTravel => 'Unterwegs & reisen';

  @override
  String get traitLeisureCreative => 'Kreativ & handwerklich';

  @override
  String get traitStylePractical => 'Schlicht & praktisch';

  @override
  String get traitStyleClassic => 'Klassisch';

  @override
  String get traitStyleModern => 'Modern';

  @override
  String get traitStyleQuirky => 'Ausgefallen';

  @override
  String get traitSocialQuiet => 'Ruhig';

  @override
  String get traitSocialOutgoing => 'Gesellig';

  @override
  String get traitGiftExperience => 'Erlebnisse';

  @override
  String get traitGiftUseful => 'Nützliches';

  @override
  String get traitGiftPersonal => 'Persönliches';

  @override
  String get traitGiftTreat => 'Genuss';

  @override
  String get traitTopicCooking => 'Kochen & Backen';

  @override
  String get traitTopicGarden => 'Garten & Pflanzen';

  @override
  String get traitTopicTech => 'Technik';

  @override
  String get traitTopicBooks => 'Bücher';

  @override
  String get traitTopicSport => 'Sport';

  @override
  String get traitTopicBeauty => 'Pflege & Wellness';

  @override
  String get traitTopicMusic => 'Musik';

  @override
  String get traitTopicHome => 'Wohnen & Deko';

  @override
  String get contactTabTraits => 'Steckbrief';

  @override
  String contactTraitsEmpty(String name) {
    return 'Noch kein Steckbrief. Füll ihn aus – dann zeigt dir Entdecken Ideen, die sich Leute wie $name wünschen.';
  }

  @override
  String contactDiscoverIdeas(String name) {
    return 'Ideen für $name entdecken';
  }

  @override
  String get contactDiscoverHint =>
      'In Entdecken wischst du durch das, was sich Leute mit dem gleichen Steckbrief wünschen.';

  @override
  String get feedPickContacts => 'Ohne App';

  @override
  String feedContactNoTraits(String name) {
    return 'Füll zuerst den Steckbrief für $name aus, dann siehst du hier passende Ideen.';
  }

  @override
  String feedContactEmpty(String name) {
    return 'Noch keine Ideen für $name. Sobald sich Leute mit dem gleichen Steckbrief etwas wünschen, erscheint es hier.';
  }

  @override
  String feedContactSuggested(String name) {
    return 'Wünschen sich Leute wie $name';
  }

  @override
  String fitReasonSimilarPeopleUnhappy(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Leuten mit gleichem Steckbrief hat es nicht gefallen',
      one: '1 Person mit gleichem Steckbrief hat es nicht gefallen',
    );
    return '$_temp0';
  }

  @override
  String feedContactOnList(String name) {
    return 'Steht auf ${name}s Liste';
  }

  @override
  String get ideaGiven => 'Verschenkt';

  @override
  String get ideaStartGroup => 'Gruppe starten';

  @override
  String ideaGivenAsk(String name) {
    return '$name wird gefragt, wie es gefällt.';
  }

  @override
  String giftFeedbackTitleMe(String product) {
    return 'Wie gefällt dir $product?';
  }

  @override
  String giftFeedbackFrom(String name) {
    return 'Geschenk von $name';
  }

  @override
  String giftFeedbackTitleFor(String product, String name) {
    return 'Wie kam $product bei $name an?';
  }

  @override
  String get giftFeedbackHint =>
      'Deine Antwort hilft anderen beim Schenken – anonym.';

  @override
  String get giftFeedbackRate => 'Bewerten';

  @override
  String get giftFeedbackThanks => 'Danke! Das fließt in Empfehlungen ein.';

  @override
  String get contactWishesTab => 'Wünsche';

  @override
  String contactTraitsBanner(String name) {
    return 'Füll den Steckbrief für $name aus – dann siehst du in Entdecken passende Ideen und bei jeder Idee, ob sie passt.';
  }

  @override
  String giftFeedbackFromGroup(String name) {
    return 'Gemeinsames Geschenk, organisiert von $name';
  }

  @override
  String get wishSourceTitle => 'Woher weißt du das?';

  @override
  String wishSourceSaid(String name) {
    return '$name hat es mir gesagt';
  }

  @override
  String get wishSourceNoticed => 'Hab ich selbst mitbekommen';

  @override
  String get wishSourceOther => 'Jemand anderes hat es mir gesagt';

  @override
  String get wishSourceOtherName => 'Wer hat es dir gesagt?';

  @override
  String get wishSourceLater => 'Später';

  @override
  String get wishSourceSave => 'Speichern';

  @override
  String get wishSourceLabel => 'Woher';

  @override
  String get wishSourceMissing => 'Woher? Antippen';

  @override
  String wishSourceToYou(String name) {
    return '$name hat es dir gesagt';
  }

  @override
  String wishSourceToOther(String name, String by) {
    return '$name hat es $by gesagt';
  }

  @override
  String get wishSourceNoticedYou => 'Du hast es mitbekommen';

  @override
  String wishSourceNoticedOther(String by) {
    return '$by hat es mitbekommen';
  }

  @override
  String wishSourceAddedBy(String by) {
    return 'Eingetragen von $by';
  }

  @override
  String get wishSourceHint =>
      'Damit du später noch weißt, woher die Idee kommt.';

  @override
  String wishCustomTitleFor(String name) {
    return 'Wunsch für $name eintragen';
  }

  @override
  String wishCustomHintFor(String name) {
    return 'Schreib auf, was sich $name wünscht – auch wenn es das hier nicht als Produkt gibt.';
  }

  @override
  String wishCustomNameFor(String name) {
    return 'Was wünscht sich $name?';
  }

  @override
  String get feedLikeHint =>
      'Gefällt dir – dein Feed lernt daraus. Auf deine Wunschliste kommt es nur mit „Wünsch ich mir“.';

  @override
  String feedLikeHintEarmark(String name) {
    return 'Für $name merken';
  }

  @override
  String feedBrowsingAt(String name) {
    return 'Du stöberst bei $name · deine Likes zählen für dich';
  }

  @override
  String get feedLikesForYou => 'Deine Likes zählen für dich';

  @override
  String get giftFeedbackDontKnow => 'Weiß ich nicht';

  @override
  String get giftFeedbackNoRating => 'Lieber nicht bewerten';
}
