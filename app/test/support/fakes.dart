import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wishlo/features/search/data/search_repository.dart';
import 'package:wishlo/app.dart';
import 'package:wishlo/core/analytics/analytics.dart';
import 'package:wishlo/core/analytics/consent_sync.dart';
import 'package:wishlo/core/errors/app_failure.dart';
import 'package:wishlo/core/storage/preferences.dart';
import 'package:wishlo/features/auth/data/auth_repository.dart';
import 'package:wishlo/features/chat/data/chat_media_picker.dart';
import 'package:wishlo/features/chat/data/chat_repository.dart';
import 'package:wishlo/features/creator/data/creator_repository.dart';
import 'package:wishlo/features/feed/data/comments_repository.dart';
import 'package:wishlo/features/feed/data/feed_repository.dart';
import 'package:wishlo/features/feed/presentation/video/feed_video.dart';
import 'package:wishlo/features/gift_group/data/gift_group_repository.dart';
import 'package:wishlo/features/gift_group/data/receipt_picker.dart';
import 'package:wishlo/features/payments/data/payments_repository.dart';
import 'package:wishlo/features/prices/data/prices_repository.dart';
import 'package:wishlo/features/profile/data/friends_repository.dart';
import 'package:wishlo/features/profile/data/profile_repository.dart';
import 'package:wishlo/features/profile/domain/birthday.dart';
import 'package:wishlo/features/profile/domain/friend.dart';
import 'package:wishlo/features/profile/domain/person_occasion.dart';
import 'package:wishlo/features/profile/domain/profile.dart';
import 'package:wishlo/features/settings/data/account_repository.dart';
import 'package:wishlo/features/settings/data/export_sharer.dart';
import 'package:wishlo/features/upload/data/media_picker.dart';
import 'package:wishlo/features/upload/data/upload_repository.dart';
import 'package:wishlo/features/wishlist/data/wishlist_repository.dart';

import 'account_fakes.dart';
import 'search_fakes.dart';
import 'chat_fakes.dart';
import 'creator_fakes.dart';
import 'feed_fakes.dart';
import 'group_fakes.dart';
import 'prices_fakes.dart';
import 'upload_fakes.dart';

import 'wishlist_fakes.dart';

/// Einwilligungs-Stände, die die App an den Server gemeldet hat.
final consentSyncCalls = <bool>[];

const testCategories = [
  'tech',
  'home',
  'kitchen',
  'books',
  'toys',
  'outdoor',
  'music',
];

Profile mainProfile({bool onboarded = true, String name = 'Anna'}) => Profile(
  id: 'p-anna',
  accountId: 'acc-anna',
  type: ProfileType.main,
  name: name,
  handle: onboarded ? 'anna' : null,
  visibility: ProfileVisibility.friends,
  birthday: onboarded ? const Birthday(day: 14, month: 1) : null,
  onboardedAt: onboarded ? DateTime(2026) : null,
);

Profile childProfile({String id = 'p-ben', String name = 'Ben'}) => Profile(
  id: id,
  accountId: 'acc-anna',
  type: ProfileType.child,
  name: name,
  visibility: ProfileVisibility.link,
  avatarPreset: 'rocket',
  birthday: const Birthday(day: 5, month: 3, year: 2019),
  onboardedAt: DateTime(2026),
);

class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository({this._signedIn = false});

  final _changes = StreamController<void>.broadcast();
  bool _signedIn;
  String? lastCodeSentTo;
  static const validCode = '123456';

  @override
  Stream<void> get changes => _changes.stream;

  @override
  bool get isSignedIn => _signedIn;

  @override
  bool get appleAvailable => false;

  @override
  bool get googleAvailable => false;

  @override
  Future<void> sendEmailCode(String email) async => lastCodeSentTo = email;

  @override
  Future<void> verifyEmailCode({
    required String email,
    required String code,
  }) async {
    if (code != validCode) throw const AppFailure.invalidCode();
    _signedIn = true;
    _changes.add(null);
  }

  @override
  Future<void> signInWithApple() => throw const AppFailure.notConfigured();

  @override
  Future<void> signInWithGoogle() => throw const AppFailure.notConfigured();

  @override
  Future<void> signOut() async {
    _signedIn = false;
    _changes.add(null);
  }
}

class FakeProfileRepository implements ProfileRepository {
  FakeProfileRepository(this.profiles);

  MyProfiles profiles;
  final interests = <String, Set<String>>{};
  Profile? lastUpdate;

  @override
  Future<MyProfiles> fetchMyProfiles() async => profiles;

  @override
  Future<List<String>> fetchCategories() async => testCategories;

  @override
  Future<Set<String>> fetchInterests(String profileId) async =>
      interests[profileId] ?? {};

  @override
  Future<void> setInterests(String profileId, Set<String> value) async =>
      interests[profileId] = value;

  @override
  Future<void> completeOnboarding({
    required String name,
    required Birthday birthday,
    required Set<String> interests,
  }) async {
    if (interests.length < 3 || interests.length > 5) {
      throw const AppFailure.invalidInput();
    }
    this.interests[profiles.main.id] = interests;
    profiles = MyProfiles(
      main: profiles.main.copyWith(
        name: name,
        birthday: birthday,
        handle: name.toLowerCase(),
        onboardedAt: DateTime(2026),
      ),
      children: profiles.children,
    );
  }

  @override
  Future<bool> isHandleAvailable(String handle) async => handle != 'carla';

  @override
  Future<void> updateProfile(Profile profile) async {
    lastUpdate = profile;
    profiles = MyProfiles(main: profile, children: profiles.children);
  }

  @override
  Future<String> uploadAvatar(
    Uint8List bytes, {
    required String extension,
  }) async => 'https://example.com/a.$extension';

  @override
  Future<ProfileDetails?> fetchDetails(String profileId) async => null;

  @override
  Future<void> saveDetails(String profileId, ProfileDetails details) async {}

  @override
  Future<Address?> fetchAddress(String profileId) async => null;

  @override
  Future<void> saveAddress(String profileId, Address? address) async {}

  @override
  Future<Profile> createChild({
    required String name,
    required Birthday birthday,
    required String avatarPreset,
    required Set<String> interests,
  }) async {
    final child = childProfile(id: 'p-${name.toLowerCase()}', name: name);
    profiles = MyProfiles(
      main: profiles.main,
      children: [...profiles.children, child],
      contacts: profiles.contacts,
    );
    return child;
  }

  @override
  Future<Profile> createContact({required String name}) async {
    final c = Profile(
      id: 'c-${name.toLowerCase()}',
      accountId: profiles.main.accountId,
      type: ProfileType.contact,
      name: name,
      visibility: ProfileVisibility.link,
    );
    profiles = MyProfiles(
      main: profiles.main,
      children: profiles.children,
      contacts: [...profiles.contacts, c],
    );
    return c;
  }

  @override
  Future<String> contactInviteLink(String profileId) async =>
      'https://wishlo.test/m/$profileId';

  @override
  Future<String> acceptManageInvite(String token) async => token;

  final traits = <String, Set<String>>{};

  @override
  Future<Set<String>> fetchTraits(String profileId) async => {
    ...?traits[profileId],
  };

  @override
  Future<void> saveTraits(String profileId, Set<String> t) async =>
      traits[profileId] = {...t};
}

class FakeFriendsRepository implements FriendsRepository {
  FakeFriendsRepository({List<FriendSummary> people = const []})
    : people = [...people];

  final List<FriendSummary> people;

  void _set(String id, FriendRelation r) {
    final i = people.indexWhere((p) => p.profileId == id);
    people[i] = people[i].withRelation(r);
  }

  @override
  Future<FriendOverview> fetchOverview(String myProfileId) async =>
      FriendOverview(
        friends: people
            .where((p) => p.relation == FriendRelation.friend)
            .toList(),
        incoming: people
            .where((p) => p.relation == FriendRelation.incoming)
            .toList(),
        outgoing: people
            .where((p) => p.relation == FriendRelation.outgoing)
            .toList(),
      );

  @override
  Future<List<FriendSummary>> search(String query) async => people
      .where(
        (p) => p.name.toLowerCase().contains(
          query.replaceFirst('@', '').toLowerCase(),
        ),
      )
      .toList();

  @override
  Future<FriendRelation> sendRequest(String profileId) async {
    _set(profileId, FriendRelation.outgoing);
    return FriendRelation.outgoing;
  }

  @override
  Future<void> respond(String profileId, {required bool accept}) async =>
      _set(profileId, accept ? FriendRelation.friend : FriendRelation.none);

  @override
  Future<void> remove(String profileId) async =>
      _set(profileId, FriendRelation.none);

  final occasionList = <PersonOccasion>[];
  var _occasionCounter = 0;

  @override
  Future<List<PersonOccasion>> occasions(String myProfileId) async =>
      List.of(occasionList);

  @override
  Future<void> addOccasion({
    required String name,
    required String title,
    required Birthday date,
    String? profileId,
    bool yearly = true,
    int? year,
  }) async => occasionList.add(
    PersonOccasion(
      id: 'o-${++_occasionCounter}',
      name: name,
      title: title,
      date: date,
      profileId: profileId,
      isCustom: true,
      yearly: yearly,
      year: year,
    ),
  );

  @override
  Future<void> removeOccasion(String id) async =>
      occasionList.removeWhere((o) => o.id == id);
}

/// Startet die komplette App mit Fakes statt Supabase.
Future<void> pumpWishlo(
  WidgetTester tester, {
  FakeAuthRepository? auth,
  FakeProfileRepository? profiles,
  FakeFriendsRepository? friends,
  FakeFeedRepository? feed,
  FakeCommentsRepository? comments,
  FakeVideoFactory? videos,
  FakeUploadRepository? uploads,
  FakeMediaPicker? picker,
  FakeWishlistRepository? wishes,
  FakePricesRepository? prices,
  FakeLinkOpener? links,
  FakeGiftGroupRepository? groups,
  FakePaymentsRepository? payments,
  FakeReceiptPicker? receipts,
  FakeChatRepository? chats,
  FakeChatMediaPicker? chatMedia,
  FakeAccountRepository? account,
  FakeExportSharer? exporter,
  MockAnalytics? analytics,
  FakeSearchRepository? search,
  FakeCreatorRepository? creator,
  Locale locale = const Locale('de'),
  Map<String, Object> prefs = const {},

  /// false: Einwilligung zur Analyse gilt als schon beantwortet (Nein).
  bool askConsent = false,
}) async {
  tester.platformDispatcher.localesTestValue = [locale];
  addTearDown(tester.platformDispatcher.clearLocalesTestValue);
  tester.view.physicalSize = const Size(1080, 2340);
  tester.view.devicePixelRatio = 2.75;
  addTearDown(tester.view.reset);

  consentSyncCalls.clear();
  SharedPreferences.setMockInitialValues({
    if (!askConsent) 'analytics_consent': false,
    ...prefs,
  });
  final sharedPrefs = await SharedPreferences.getInstance();

  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [
        sharedPreferencesProvider.overrideWithValue(sharedPrefs),
        consentSyncProvider.overrideWithValue(
          (g) async => consentSyncCalls.add(g),
        ),
        authRepositoryProvider.overrideWithValue(
          auth ?? FakeAuthRepository(signedIn: true),
        ),
        profileRepositoryProvider.overrideWithValue(
          profiles ?? FakeProfileRepository(MyProfiles(main: mainProfile())),
        ),
        friendsRepositoryProvider.overrideWithValue(
          friends ?? FakeFriendsRepository(),
        ),
        feedRepositoryProvider.overrideWithValue(feed ?? FakeFeedRepository()),
        commentsRepositoryProvider.overrideWithValue(
          comments ?? FakeCommentsRepository(),
        ),
        feedVideoFactoryProvider.overrideWithValue(
          (videos ?? FakeVideoFactory()).call,
        ),
        uploadRepositoryProvider.overrideWithValue(
          uploads ?? FakeUploadRepository(),
        ),
        mediaPickerProvider.overrideWithValue(picker ?? FakeMediaPicker()),
        wishlistRepositoryProvider.overrideWithValue(
          wishes ?? FakeWishlistRepository(),
        ),
        pricesRepositoryProvider.overrideWithValue(
          prices ?? FakePricesRepository(),
        ),
        linkOpenerProvider.overrideWithValue((links ?? FakeLinkOpener()).call),
        giftGroupRepositoryProvider.overrideWithValue(
          groups ?? FakeGiftGroupRepository(),
        ),
        paymentsRepositoryProvider.overrideWithValue(
          payments ?? FakePaymentsRepository(),
        ),
        receiptPickerProvider.overrideWithValue(
          receipts ?? FakeReceiptPicker(),
        ),
        chatRepositoryProvider.overrideWithValue(chats ?? FakeChatRepository()),
        chatMediaPickerProvider.overrideWithValue(
          chatMedia ?? FakeChatMediaPicker(),
        ),
        accountRepositoryProvider.overrideWithValue(
          account ?? FakeAccountRepository(),
        ),
        exportSharerProvider.overrideWithValue(
          (exporter ?? FakeExportSharer()).call,
        ),
        analyticsSinkProvider.overrideWithValue(analytics ?? MockAnalytics()),
        searchRepositoryProvider.overrideWithValue(
          search ?? FakeSearchRepository(),
        ),
        creatorRepositoryProvider.overrideWithValue(
          creator ?? FakeCreatorRepository(),
        ),
      ],
      child: const WishloApp(),
    ),
  );
  await tester.pumpAndSettle();
}

/// Wählt in einem DropdownButtonFormField einen Eintrag.
Future<void> pickDropdown(WidgetTester tester, Key key, String item) async {
  await tester.tap(find.byKey(key));
  await tester.pumpAndSettle();
  await tester.tap(find.text(item).last);
  await tester.pumpAndSettle();
}
