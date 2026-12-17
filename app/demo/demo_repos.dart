// Repositories der Demo-Version: alles im Speicher, nichts verlässt den Browser.
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wishlo/core/errors/app_failure.dart';
import 'package:wishlo/features/auth/data/auth_repository.dart';
import 'package:wishlo/features/feed/data/feed_repository.dart';
import 'package:wishlo/features/feed/domain/feed_item.dart';
import 'package:wishlo/features/feed/domain/price_band.dart';
import 'package:wishlo/features/feed/presentation/video/feed_video.dart';
import 'package:wishlo/features/feed/presentation/widgets/category_visual.dart';
import 'package:wishlo/features/profile/data/friends_repository.dart';
import 'package:wishlo/features/profile/data/profile_repository.dart';
import 'package:wishlo/features/profile/domain/birthday.dart';
import 'package:wishlo/features/profile/domain/friend.dart';
import 'package:wishlo/features/profile/domain/person_occasion.dart';
import 'package:wishlo/features/profile/domain/profile.dart';
import 'package:wishlo/features/search/domain/search_models.dart';
import 'package:wishlo/features/upload/domain/my_video.dart';
import 'package:wishlo/features/upload/domain/shop_link.dart';
import 'package:wishlo/features/upload/domain/upload_draft.dart';
import 'package:wishlo/features/wishlist/domain/wish.dart';

import '../test/support/search_fakes.dart';
import 'demo_world.dart';

class DemoAuthRepository implements AuthRepository {
  final _changes = StreamController<void>.broadcast();
  bool _signedIn = true;

  @override
  Stream<void> get changes => _changes.stream;
  @override
  bool get isSignedIn => _signedIn;
  @override
  bool get appleAvailable => false;
  @override
  bool get googleAvailable => false;

  /// In der Demo passt jeder sechsstellige Code.
  @override
  Future<void> sendEmailCode(String email) async {}

  @override
  Future<void> verifyEmailCode({
    required String email,
    required String code,
  }) async {
    if (code.trim().length != 6) throw const AppFailure.invalidCode();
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

class DemoProfileRepository implements ProfileRepository {
  DemoProfileRepository(this.world);

  final DemoWorld world;
  MyProfiles profiles = MyProfiles(
    main: anna,
    children: [ben],
    contacts: [mama, omaOpa],
  );

  @override
  Future<MyProfiles> fetchMyProfiles() async => profiles;

  @override
  Future<List<String>> fetchCategories() async => const [
    'tech', 'home', 'kitchen', 'fashion', 'beauty', 'sports', 'outdoor', //
    'books', 'games', 'toys', 'music', 'travel', 'food_drink', 'diy', //
    'pets', 'experiences',
  ];

  @override
  Future<Set<String>> fetchInterests(String profileId) async => {
    ...?world.interests[profileId],
  };

  @override
  Future<void> setInterests(String profileId, Set<String> value) async =>
      world.interests[profileId] = {...value};

  @override
  Future<void> completeOnboarding({
    required String name,
    required Birthday birthday,
    required Set<String> interests,
  }) async {}

  @override
  Future<bool> isHandleAvailable(String handle) async =>
      people.every((p) => p.handle != handle);

  @override
  Future<void> updateProfile(Profile profile) async {
    profiles = MyProfiles(
      main: profile.type == ProfileType.main ? profile : profiles.main,
      children: [
        for (final c in profiles.children) c.id == profile.id ? profile : c,
      ],
      contacts: [
        for (final c in profiles.contacts) c.id == profile.id ? profile : c,
      ],
    );
  }

  @override
  Future<String> uploadAvatar(Uint8List bytes, {required String extension}) =>
      throw const AppFailure.notConfigured();

  final _details = <String, ProfileDetails>{};
  final _addresses = <String, Address?>{};

  @override
  Future<ProfileDetails?> fetchDetails(String profileId) async =>
      _details[profileId];
  @override
  Future<void> saveDetails(String profileId, ProfileDetails details) async =>
      _details[profileId] = details;
  @override
  Future<Address?> fetchAddress(String profileId) async =>
      _addresses[profileId];
  @override
  Future<void> saveAddress(String profileId, Address? address) async =>
      _addresses[profileId] = address;

  @override
  Future<Profile> createChild({
    required String name,
    required Birthday birthday,
    required String avatarPreset,
    required Set<String> interests,
  }) async {
    final child = Profile(
      id: 'p-child-${profiles.children.length}',
      accountId: 'acc-anna',
      type: ProfileType.child,
      name: name,
      visibility: ProfileVisibility.link,
      avatarPreset: avatarPreset,
      birthday: birthday,
      onboardedAt: DateTime.now(),
    );
    world.interests[child.id] = interests;
    profiles = MyProfiles(
      main: profiles.main,
      children: [...profiles.children, child],
      contacts: profiles.contacts,
    );
    return child;
  }

  var _contacts = 0;

  @override
  Future<Profile> createContact({required String name}) async {
    final id = 'c-new-${++_contacts}';
    final c = Profile(
      id: id,
      accountId: 'acc-anna',
      type: ProfileType.contact,
      name: name,
      visibility: ProfileVisibility.link,
    );
    profiles = MyProfiles(
      main: profiles.main,
      children: profiles.children,
      contacts: [...profiles.contacts, c],
    );
    world.wishes.overviews[id] = ProfileOverview(
      id: id,
      name: name,
      isChild: false,
      isContact: true,
      isManager: true,
      managerNames: const ['Anna'],
    );
    world.wishes.listsByProfile[id] = [
      Wishlist(id: 'list-$id', kind: WishlistKind.standard),
    ];
    world.wishes.itemsByList['list-$id'] = [];
    return c;
  }

  @override
  Future<String> contactInviteLink(String profileId) async =>
      'https://wishlo.app/m/$profileId';

  @override
  Future<String> acceptManageInvite(String token) async => token;

  @override
  Future<Set<String>> fetchTraits(String profileId) async => {
    ...?world.traits[profileId],
  };

  @override
  Future<void> saveTraits(String profileId, Set<String> t) async =>
      world.traits[profileId] = {...t};
}

class DemoFriendsRepository implements FriendsRepository {
  DemoFriendsRepository(this.world);

  final DemoWorld world;
  final list = friendSummaries();

  void _set(String id, FriendRelation r) {
    final i = list.indexWhere((p) => p.profileId == id);
    if (i >= 0) list[i] = list[i].withRelation(r);
  }

  @override
  Future<FriendOverview> fetchOverview(String myProfileId) async =>
      FriendOverview(
        friends: [...list.where((p) => p.relation == FriendRelation.friend)],
        incoming: [...list.where((p) => p.relation == FriendRelation.incoming)],
        outgoing: [...list.where((p) => p.relation == FriendRelation.outgoing)],
      );

  @override
  Future<List<FriendSummary>> search(String query) async {
    final q = query.replaceFirst('@', '').toLowerCase();
    return [
      ...list.where(
        (p) => p.name.toLowerCase().contains(q) || (p.handle ?? '').contains(q),
      ),
    ];
  }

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

  /// Geburtstage der Freunde (automatisch) plus eigene Anlässe.
  final occasionList = <PersonOccasion>[
    const PersonOccasion(
      id: 'b-david',
      name: 'David',
      profileId: 'p-david',
      date: Birthday(day: 28, month: 12),
      isBirthday: true,
    ),
    const PersonOccasion(
      id: 'b-carla',
      name: 'Carla',
      profileId: 'p-carla',
      avatarPreset: 'bunny',
      date: Birthday(day: 3, month: 6),
      isBirthday: true,
    ),
    const PersonOccasion(
      id: 'b-ben',
      name: 'Ben',
      profileId: benId,
      avatarPreset: 'rocket',
      date: Birthday(day: 5, month: 3),
      isBirthday: true,
    ),
    const PersonOccasion(
      id: 'o-mama',
      name: 'Mama',
      profileId: 'c-mama',
      avatarPreset: 'leaf',
      title: 'Geburtstag',
      date: Birthday(day: 2, month: 1),
      isCustom: true,
    ),
    const PersonOccasion(
      id: 'o-oma',
      name: 'Oma & Opa',
      profileId: 'c-oma',
      avatarPreset: 'bunny',
      title: 'Hochzeitstag',
      date: Birthday(day: 19, month: 12),
      isCustom: true,
    ),
  ];
  var _occasionCounter = 0;

  @override
  Future<List<PersonOccasion>> occasions(String myProfileId) async => [
    ...occasionList,
    ..._listEvents(myProfileId),
  ];

  /// Listen mit Datum (Hochzeit, gemeinsame Feier) von Freunden erscheinen
  /// als einmaliger Anlass, verknüpft mit der Liste.
  List<PersonOccasion> _listEvents(String me) {
    final owners = <String, List<String>>{};
    final lists = <String, Wishlist>{};
    world.wishes.listsByProfile.forEach((profileId, ls) {
      for (final l in ls) {
        if (l.eventDate == null) continue;
        (owners[l.id] ??= []).add(profileId);
        lists[l.id] = l;
      }
    });
    return [
      for (final MapEntry(key: id, value: who) in owners.entries)
        if (!who.contains(me))
          PersonOccasion(
            id: 'list-$id',
            name: who.map(nameOf).join(' & '),
            profileId: who.first,
            avatarPreset: person(who.first)?.avatar,
            title: lists[id]!.title,
            date: Birthday(
              day: lists[id]!.eventDate!.day,
              month: lists[id]!.eventDate!.month,
            ),
            yearly: false,
            year: lists[id]!.eventDate!.year,
            listId: id,
          ),
    ];
  }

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

FeedItem _item(
  String id,
  String productId,
  String creator,
  String caption, {
  String? overlay,
  int likes = 0,
  int comments = 0,
  String? friendId,
  FriendActivity? activity,
  bool isAd = false,
  int photos = 0,
  String? brand,
  String? discountCode,
}) {
  final p = product(productId);
  final sponsored = brand != null;
  final c = people.where((p) => p.name == creator).firstOrNull;
  return FeedItem(
    videoId: id,
    playbackId: photos > 0 ? null : 'demo-${p.category}',
    images: [for (var n = 0; n < photos; n++) 'demo-photo:${p.category}:$n'],
    caption: caption,
    overlayText: overlay,
    isAd: isAd,
    categorySlug: p.category,
    duration: const Duration(seconds: 24),
    creator: FeedCreator(
      profileId: c?.id ?? 'p-${creator.toLowerCase()}',
      name: creator,
      handle: c?.handle ?? creator.toLowerCase(),
      avatarPreset: c?.avatar,
    ),
    productId: productId,
    productTitle: p.title,
    productBrand: p.brand,
    // Gesponsert: kein Preisvergleich
    priceFromCents: sponsored ? null : p.price,
    priceMerchant: sponsored ? null : 'Kaufhaus Nord',
    priceIsToday: !sponsored,
    priceFetchedAt: sponsored ? null : DateTime.now(),
    priceBand: sponsored ? null : _band(p.price),
    kind: sponsored ? VideoKind.sponsored : VideoKind.wishlo,
    brand: brand,
    discountCode: discountCode,
    likeCount: likes,
    commentCount: comments,
    friendProfileId: friendId,
    friendName: friendId == null ? null : person(friendId)?.name,
    friendActivity: activity,
  );
}

String _band(int cents) => cents < 2500
    ? 'lt_25'
    : cents < 5000
    ? 'r25_50'
    : cents < 10000
    ? 'r50_100'
    : 'gte_100';

/// Feed im Speicher, verknüpft mit [DemoWorld].
class DemoFeedRepository implements FeedRepository {
  DemoFeedRepository(this.world) {
    for (final i in [..._forYou, ..._kids]) {
      _state[i.videoId] = i;
      (world.wishes.creatorVideosByProfile[i.creator.profileId] ??= []).add(
        MyVideo(
          id: i.videoId,
          status: VideoStatus.live,
          createdAt: DateTime(2026, 12),
          productTitle: i.productTitle,
          caption: i.caption,
        ),
      );
    }
  }

  final DemoWorld world;
  final _state = <String, FeedItem>{};
  final _folders = <String, List<SaveFolder>>{};

  static final _forYou = [
    _item(
      'v-1',
      'prod-1',
      'Eva',
      'Perfekter Espresso zu Hause',
      overlay: 'Crema wie im Café',
      likes: 41,
      comments: 3,
    ),
    _item(
      'v-p1',
      'prod-10',
      'Eva',
      'Mein Kräutergarten in 4 Bildern – wisch durch!',
      overlay: 'Vorher → nachher',
      likes: 37,
      comments: 2,
      photos: 4,
    ),
    _item('v-2', 'prod-4', 'Jonas', 'Fotos zum Anfassen', likes: 18),
    _item(
      'v-3',
      'prod-3',
      'David',
      'Mein Begleiter für Mehrtagestouren',
      likes: 25,
      comments: 1,
    ),
    _item(
      'v-4',
      'prod-5',
      'Eva',
      'Sonntagswaffeln in Herzform',
      likes: 33,
      isAd: true,
      brand: 'Herzeisen',
      discountCode: 'WAFFEL15',
    ),
    _item(
      'v-5',
      'prod-6',
      'Carla',
      'Ein Winter, 1000 Teile',
      likes: 12,
      photos: 3,
    ),
    _item('v-6', 'prod-9', 'Jonas', 'Morgenroutine auf Kork', likes: 9),
    _item('v-7', 'prod-10', 'Eva', 'Basilikum vom Fensterbrett', likes: 15),
    _item('v-8', 'prod-11', 'Carla', 'Vinyl-Abend zu Hause', likes: 52),
    _item('v-9', 'prod-2', 'Jonas', 'Ruhe im Zug', likes: 21),
    _item('v-10', 'prod-8', 'Carla', 'Pasta in 15 Minuten', likes: 7),
    _item(
      'v-11',
      'prod-16',
      'Lena kocht',
      'Das perfekte Steak aus der Gusspfanne',
      overlay: 'Nur 3 Zutaten',
      likes: 3120,
      comments: 88,
    ),
    _item('v-12', 'prod-13', 'Jonas', 'Training immer im Blick', likes: 27),
    _item(
      'v-13',
      'prod-17',
      'Lena kocht',
      'Ein Messer für alles',
      likes: 2410,
      comments: 41,
    ),
    _item('v-14', 'prod-14', 'Eva', 'Lesen ohne Blendung', likes: 19),
    _item('v-15', 'prod-15', 'Carla', 'Musik für unterwegs', likes: 23),
    _item('v-16', 'prod-18', 'David', 'Nachts auf dem Gipfel', likes: 16),
    _item(
      'v-17',
      'prod-1',
      'Lena kocht',
      'Mein Espresso-Ritual am Morgen',
      likes: 4105,
      comments: 120,
    ),
  ];

  static final _kids = [
    _item('v-20', 'prod-7', 'Eva', 'Countdown im Kinderzimmer', likes: 14),
    _item('v-21', 'prod-12', 'Jonas', 'Erste Strecke aufgebaut', likes: 11),
  ];

  List<FeedItem> get allItems => [..._state.values];

  /// Alle Demo-Videos (für Preise und Shop-Links in der Demo).
  static List<FeedItem> get videos => [..._forYou, ..._kids];

  /// Eigener Upload: erscheint in der Demo sofort oben in "Für dich".
  void addOwnPost(String id, UploadDraft draft) {
    final link = draft.cleanLinks.isEmpty ? null : draft.cleanLinks.first;
    final check = link == null ? null : draft.checkFor(link);
    final sponsored = draft.kind == VideoKind.sponsored;
    final slug = draft.categorySlug ?? 'home';
    final me = person(meId);
    final price = sponsored ? null : check?.priceCents;
    final item = FeedItem(
      videoId: id,
      playbackId: draft.isPhotoPost ? null : 'demo-$slug',
      images: [for (final i in draft.images) i.path],
      caption: draft.caption.trim().isEmpty ? null : draft.caption.trim(),
      overlayText: draft.overlayText.trim().isEmpty
          ? null
          : draft.overlayText.trim(),
      isAd: sponsored,
      categorySlug: slug,
      duration: draft.isPhotoPost ? null : draft.clipLength,
      creator: FeedCreator(
        profileId: meId,
        name: me?.name ?? 'Anna',
        handle: me?.handle,
        avatarPreset: me?.avatar,
      ),
      productId: 'prod-own-$id',
      productTitle: check?.title ?? draft.brand,
      priceFromCents: price,
      priceMerchant: sponsored ? null : check?.merchant,
      priceIsToday: price != null,
      priceFetchedAt: price == null ? null : DateTime.now(),
      priceBand: price == null ? null : _band(price),
      kind: draft.kind ?? VideoKind.wishlo,
      brand: sponsored ? draft.brand.trim() : null,
      discountCode: sponsored && draft.discountCode.trim().isNotEmpty
          ? draft.discountCode.trim()
          : null,
    );
    _forYou.insert(0, item);
    _state[id] = item;
  }

  @override
  Future<List<FeedItem>> fetch({
    required String profileId,
    required FeedTab tab,
    int limit = 8,
    List<String> exclude = const [],
    String? friendId,
    Set<PriceBand> budget = const {},
    FriendFeedMode? friendMode,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 250));
    final source = world.isKid(profileId)
        ? _kids
        : tab == FeedTab.friends && (friendId?.startsWith('c-') ?? false)
        ? _contactItems(friendId!)
        : tab == FeedTab.friends
        ? _friendItems()
        : _ranked(profileId);
    return [
      for (final i in source)
        if (!exclude.contains(i.videoId) &&
            (friendId == null || i.friendProfileId == friendId) &&
            (budget.isEmpty || budget.any((b) => b.dbValue == i.priceBand)) &&
            (friendMode == null || friendMode.matches(i.friendActivity)))
          _current(i, profileId),
    ].take(limit).toList();
  }

  /// "Für dich" wie im Backend gewichtet: Ähnliches zu schlechten
  /// Erfahrungen ("Hab ich schon", negativ) rutscht nach hinten bzw. fällt
  /// bei starkem Abzug ganz raus. Sonst bleibt die Reihenfolge.
  List<FeedItem> _ranked(String profileId) {
    final scored =
        [
          for (final (n, i) in _forYou.indexed)
            (i, n, world.penalty(profileId, i.productId)),
        ]..sort((a, b) {
          final p = a.$3.compareTo(b.$3);
          return p != 0 ? p : a.$2.compareTo(b.$2);
        });
    return [
      for (final (i, _, minus) in scored)
        if (minus < 3) i,
    ];
  }

  /// Tab "Freunde": was jeder Freund sich wünscht, was zu seinem Geschmack
  /// passt und
  /// welche Videos er selbst gedreht hat – abwechselnd gemischt.
  List<FeedItem> _friendItems() {
    final perFriend = <List<FeedItem>>[];
    for (final person in people.where(
      (p) => p.relation == FriendRelation.friend,
    )) {
      final f = (id: person.id, name: person.name);
      final wished = [
        for (final w in world.wishes.itemsByList[world.listOf(f.id)] ?? [])
          w.productId,
      ];
      // Likes bleiben privat: nur der Geschmack zählt ("Mag schon 2 Sachen
      // aus Küche"), ab 2 Likes in einer Kategorie
      final likedPerCat = <String, int>{};
      for (final id in world.likes[f.id] ?? <String>{}) {
        final cat = product(id).category;
        likedPerCat[cat] = (likedPerCat[cat] ?? 0) + 1;
      }
      final taste = [
        for (final v in _forYou)
          if (!wished.contains(v.productId) &&
              (likedPerCat[product(v.productId).category] ?? 0) >= 2)
            v.productId,
      ];
      perFriend.add(
        _mix([
          [for (final id in wished) ?_friendItem(f, id, FriendActivity.wished)],
          [
            for (final (p, fit) in suggestionsFor(world, f.id).take(4))
              ?_friendItem(
                f,
                p.id,
                FriendActivity.suggested,
                reason: _bestReason(fit.reasons),
              ),
          ],
          [
            for (final id in taste)
              ?_friendItem(
                f,
                id,
                FriendActivity.suggested,
                reason: FitReason(
                  code: 'similar_likes',
                  category: product(id).category,
                  count: likedPerCat[product(id).category],
                ),
              ),
          ],
          [
            for (final v in _forYou)
              if (v.creator.profileId == f.id)
                ?_friendItem(f, v.productId, FriendActivity.created),
          ],
        ]),
      );
    }
    return _mix(perFriend);
  }

  /// Entdecken mit einem Profil ohne App: seine Wünsche und was sich Leute
  /// mit gleichem Steckbrief wünschen. Keine Likes (es kann nicht liken).
  List<FeedItem> _contactItems(String contactId) {
    final f = (id: contactId, name: nameOf(contactId));
    return _mix([
      [
        for (final w in world.wishes.itemsByList[world.listOf(contactId)] ?? [])
          ?_friendItem(f, w.productId, FriendActivity.wished),
      ],
      [
        for (final (p, fit) in suggestionsFor(world, contactId))
          ?_friendItem(
            f,
            p.id,
            FriendActivity.suggested,
            reason: fit.reasons.firstOrNull,
          ),
      ],
    ]);
  }

  /// Abwechselnd aus mehreren Listen.
  static List<FeedItem> _mix(List<List<FeedItem>> lists) => [
    for (var i = 0; lists.any((l) => i < l.length); i++)
      for (final l in lists)
        if (i < l.length) l[i],
  ];

  /// Kürzester sinnvoller Grund für die Leiste im Feed.
  static FitReason? _bestReason(List<FitReason> r) =>
      r
          .where((x) => x.code == 'similar_likes' && (x.count ?? 0) >= 2)
          .firstOrNull ??
      r.where((x) => x.code == 'interest').firstOrNull ??
      r.where((x) => x.code != 'similar_likes').firstOrNull;

  FeedItem? _friendItem(
    ({String id, String name}) f,
    String productId,
    FriendActivity a, {
    FitReason? reason,
  }) {
    final base =
        _forYou.where((v) => v.productId == productId).firstOrNull ??
        _kids.where((v) => v.productId == productId).firstOrNull;
    if (base == null) return null;
    final id = 'f-${f.id}-$productId-${a.name}';
    return _state.putIfAbsent(
      id,
      () => FeedItem(
        videoId: id,
        playbackId: base.playbackId,
        images: base.images,
        caption: base.caption,
        categorySlug: base.categorySlug,
        duration: base.duration,
        creator: base.creator,
        productId: productId,
        productTitle: base.productTitle,
        productBrand: base.productBrand,
        priceFromCents: base.priceFromCents,
        likeCount: base.likeCount,
        commentCount: base.commentCount,
        friendProfileId: f.id,
        friendName: f.name,
        friendActivity: a,
        friendReason: reason,
      ),
    );
  }

  FeedItem _current(FeedItem i, String profileId) =>
      _state[i.videoId]!.copyWith(
        liked: world.likesIt(profileId, i.productId),
        wished: world.wants(profileId, i.productId),
        owned: world.owns(profileId, i.productId),
        earmarked: world.earmarks.any((e) => e.productId == i.productId),
      );

  @override
  Future<void> setReaction({
    required String profileId,
    required FeedItem item,
    required Reaction reaction,
    required bool on,
  }) async {
    world.react(profileId, item.productId, reaction, on);
    for (final e in [..._state.entries]) {
      if (e.value.productId == item.productId) {
        _state[e.key] = e.value.withReaction(reaction, on: on);
      }
    }
  }

  @override
  Future<void> setSaved({
    required String profileId,
    required String videoId,
    required bool on,
    String? folderId,
  }) async {
    final item = _state[videoId];
    if (item == null) return;
    _state[videoId] = item.copyWith(saved: on);
    final saved = world.wishes.savedByProfile[profileId] ??= [];
    saved.removeWhere((v) => v.videoId == videoId);
    if (on) {
      saved.insert(
        0,
        SavedVideo(
          videoId: videoId,
          productTitle: item.productTitle,
          caption: item.caption,
          folderId: folderId,
        ),
      );
    }
  }

  @override
  Future<List<SaveFolder>> folders(String profileId) async => [
    ...?_folders[profileId],
  ];

  @override
  Future<SaveFolder> createFolder(String profileId, String name) async {
    final list = _folders[profileId] ??= [];
    final f = SaveFolder(id: 'f-${list.length + 1}', name: name);
    list.add(f);
    return f;
  }

  @override
  Future<void> recordView({
    required String profileId,
    required String videoId,
    required int watchMs,
    required bool completed,
    bool personal = false,
  }) async {}

  @override
  Future<void> recordShare({
    required String profileId,
    required String videoId,
  }) async {}

  @override
  Future<List<Earmark>> earmarks({
    required String mainProfileId,
    required String productId,
  }) async => [
    for (final e in world.earmarks)
      if (e.productId == productId)
        Earmark(id: e.id, forProfileId: e.forProfileId, forName: e.forName),
  ];

  @override
  Future<void> addEarmark({
    required String mainProfileId,
    required String productId,
    String? videoId,
    String? forProfileId,
    String? forLabel,
  }) async {
    final p = product(productId);
    final who = forProfileId == null
        ? null
        : forProfileId == benId
        ? 'Ben'
        : person(forProfileId)?.name;
    world.earmarks.add(
      MyEarmark(
        id: 'e-${world.earmarks.length + 1}',
        productId: productId,
        productTitle: p.title,
        productBrand: p.brand,
        priceFromCents: p.price,
        videoId: videoId,
        forProfileId: forProfileId,
        forName: who ?? forLabel,
        forAvatarPreset: forProfileId == benId
            ? 'rocket'
            : person(forProfileId ?? '')?.avatar,
      ),
    );
  }

  @override
  Future<void> removeEarmark(String earmarkId) async =>
      world.earmarks.removeWhere((e) => e.id == earmarkId);

  @override
  Future<void> report({
    required String reporterProfileId,
    required ReportTarget target,
    required String targetId,
    required ReportReason reason,
    String? details,
  }) async {}
}

/// Suche, Produktseite und Einschätzung auf Basis von [DemoWorld].
class DemoSearchRepository extends FakeSearchRepository {
  DemoSearchRepository(this.world, this.feed)
    : super(
        peopleHits: [
          const PersonHit(
            profileId: benId,
            name: 'Ben',
            relation: PersonRelation.ownChild,
            isChild: true,
            avatarPreset: 'rocket',
          ),
          for (final p in people)
            PersonHit(
              profileId: p.id,
              name: p.name,
              handle: p.handle,
              avatarPreset: p.avatar,
              relation: PersonRelation.fromDb(switch (p.relation) {
                FriendRelation.friend => 'friend',
                FriendRelation.incoming => 'incoming',
                FriendRelation.outgoing => 'outgoing',
                FriendRelation.none => 'none',
              }),
            ),
        ],
      ) {
    // Anna hat von Carla etwas bekommen: Wishlo fragt, wie es ihr gefällt
    feedback.add(
      const GiftFeedbackRequest(
        id: 'fb-anna-1',
        productId: 'prod-3',
        productTitle: 'Wanderrucksack 30 l',
        recipientProfileId: meId,
        recipientName: 'Anna',
        isMe: true,
        giverName: 'Carla',
      ),
    );
    // Gruppe für Ben, 2 Wochen nach seinem Geburtstag
    feedback.add(
      const GiftFeedbackRequest(
        id: 'fb-ben-1',
        productId: 'prod-12',
        productTitle: 'Holzeisenbahn Starterset',
        recipientProfileId: benId,
        recipientName: 'Ben',
        giverName: 'David',
        fromGroup: true,
      ),
    );
  }

  final DemoWorld world;
  final DemoFeedRepository feed;

  List<VideoHit> _videosFor(String productId) => [
    for (final i in feed.allItems)
      if (productId.isEmpty || i.productId == productId) _hit(i),
  ];

  VideoHit _hit(FeedItem i) => VideoHit(
    videoId: i.videoId,
    playbackId: i.playbackId,
    caption: i.caption,
    creatorName: i.creator.name,
    creatorHandle: i.creator.handle,
    productId: i.productId,
    productTitle: i.productTitle,
    priceFromCents: i.priceFromCents,
    likeCount: i.likeCount,
  );

  @override
  Future<List<GiftHit>> gifts(String query) async {
    final q = query.toLowerCase();
    return [
      for (final p in catalog)
        if ('${p.title} ${p.brand}'.toLowerCase().contains(q))
          GiftHit(
            productId: p.id,
            title: p.title,
            brand: p.brand,
            categorySlug: p.category,
            priceFromCents: p.price,
            videoCount: _videosFor(p.id).length,
          ),
    ];
  }

  @override
  Future<List<VideoHit>> videos(String query) async {
    final q = query.toLowerCase();
    final seen = <String>{};
    return [
      for (final v in _videosFor(''))
        if ('${v.caption} ${v.productTitle}'.toLowerCase().contains(q) &&
            seen.add(v.caption ?? ''))
          v,
    ];
  }

  @override
  Future<ProductPage> productPage({
    required String productId,
    required String profileId,
  }) async {
    final p = product(productId);
    final ratings = [
      for (final owned in world.wishes.ownedByProfile.values)
        for (final o in owned)
          if (o.productId == productId && o.satisfaction != null)
            Satisfaction.fromDb(o.satisfaction)!,
    ];
    // Wie im Backend erst ab 3 Bewertungen; in der Demo mit Beispielwerten.
    final counts = [1, 0, 2, 3, 5];
    for (final r in ratings) {
      counts[r.stars - 1]++;
    }
    return ProductPage(
      id: p.id,
      title: p.title,
      brand: p.brand,
      categorySlug: p.category,
      priceFromCents: p.price,
      liked: world.wants(profileId, productId),
      owned: world.owns(profileId, productId),
      mySatisfaction: world.ratingOf(profileId, productId),
      earmarked: world.earmarks.any((e) => e.productId == productId),
      satisfaction: SatisfactionSummary(counts),
      videos: _videosFor(productId),
      myComment: world.commentOf(profileId, productId),
      reviews: _reviews(p, profileId),
    );
  }

  /// Bewertungen: echte "Hab ich schon" aus der Demo (Freunde zuerst),
  /// dazu Beispielstimmen.
  List<ProductReview> _reviews(DemoProduct p, String me) {
    final own = <ProductReview>[];
    for (final MapEntry(key: who, value: owned)
        in world.wishes.ownedByProfile.entries) {
      for (final o in owned) {
        final rating = Satisfaction.fromDb(o.satisfaction);
        if (o.productId != p.id || rating == null || who == me) continue;
        own.add(
          ProductReview(
            name: nameOf(who),
            rating: rating,
            comment: o.comment,
            avatarPreset: person(who)?.avatar,
            isFriend: person(who)?.relation == FriendRelation.friend,
          ),
        );
      }
    }
    own.sort((a, b) => (b.isFriend ? 1 : 0) - (a.isFriend ? 1 : 0));
    return [...own, ...sampleReviews(p)];
  }

  @override
  Future<void> setProductReaction({
    required String profileId,
    required String productId,
    required Reaction reaction,
    required bool on,
  }) async => world.react(profileId, productId, reaction, on);

  @override
  Future<GiftFit> giftFit({
    required String productId,
    required String forProfileId,
  }) async => world.fit(productId, forProfileId);

  @override
  Future<void> rateOwned({
    required String profileId,
    required String productId,
    Satisfaction? rating,
    String? comment,
  }) async => world.rate(profileId, productId, rating, comment: comment);

  @override
  Future<List<GiftSuggestion>> suggestions(String profileId) async => [
    for (final (p, f) in suggestionsFor(world, profileId))
      GiftSuggestion(
        gift: GiftHit(
          productId: p.id,
          title: p.title,
          brand: p.brand,
          categorySlug: p.category,
          priceFromCents: p.price,
        ),
        verdict: f.verdict,
        reasons: f.reasons,
      ),
  ];

  @override
  Future<List<MyEarmark>> myEarmarks() async => List.of(world.earmarks);

  /// Verschenkt: bei Profilen ohne App fragt die App mich, wie es ankam;
  /// Beschenkte mit App werden selbst gefragt (in der Demo nicht sichtbar).
  @override
  Future<String> markGiven(String earmarkId) async {
    final e = world.earmarks.firstWhere((e) => e.id == earmarkId);
    world.earmarks.remove(e);
    final id = 'fb-${e.id}';
    final forId = e.forProfileId!;
    if (forId.startsWith('c-') || forId == benId) {
      world.react(forId, e.productId, Reaction.owned, true);
      feedback.add(
        GiftFeedbackRequest(
          id: id,
          productId: e.productId,
          productTitle: e.productTitle,
          productImageUrl: e.productImageUrl,
          recipientProfileId: forId,
          recipientName: nameOf(forId),
        ),
      );
    }
    return id;
  }

  @override
  Future<void> answerFeedback(
    String requestId, {
    Satisfaction? rating,
    String? comment,
  }) async {
    final f = feedback.firstWhere((f) => f.id == requestId);
    feedback.remove(f);
    if (rating == null) return;
    world.react(f.recipientProfileId, f.productId, Reaction.owned, true);
    world.rate(f.recipientProfileId, f.productId, rating, comment: comment);
  }

  @override
  Future<void> linkEarmark({
    required String earmarkId,
    required String profileId,
  }) async {
    final i = world.earmarks.indexWhere((e) => e.id == earmarkId);
    if (i < 0) return;
    final e = world.earmarks[i];
    world.earmarks[i] = MyEarmark(
      id: e.id,
      productId: e.productId,
      productTitle: e.productTitle,
      productBrand: e.productBrand,
      priceFromCents: e.priceFromCents,
      videoId: e.videoId,
      forProfileId: profileId,
      forName: person(profileId)?.name ?? e.forName,
      forAvatarPreset: person(profileId)?.avatar,
    );
  }
}

/// "Video" der Demo: Farbfläche mit Symbol der Kategorie statt echtem Clip.
class DemoVideoHandle implements FeedVideoHandle {
  DemoVideoHandle(this.url);

  final Uri url;
  final _phase = ValueNotifier(FeedVideoPhase.loading);
  bool _playing = false;

  String get _category =>
      url.pathSegments.last.replaceFirst('demo-', '').replaceAll('.m3u8', '');

  @override
  ValueListenable<FeedVideoPhase> get phase => _phase;
  @override
  double get aspectRatio => 9 / 16;
  @override
  Duration get duration => const Duration(seconds: 24);
  @override
  Duration get position => Duration.zero;
  @override
  bool get isPlaying => _playing;
  @override
  Future<void> initialize() async => _phase.value = FeedVideoPhase.ready;
  @override
  Future<void> play() async => _playing = true;
  @override
  Future<void> pause() async => _playing = false;
  @override
  Future<void> setMuted(bool value) async {}
  @override
  Future<void> seekTo(Duration value) async {}
  @override
  Widget buildView() => Stack(
    fit: StackFit.expand,
    children: [
      CategoryTile(slug: _category, iconSize: 120, dark: true),
      const Align(
        alignment: Alignment(0, 0.3),
        child: Text(
          'Demo – hier läuft später das Video',
          style: TextStyle(color: Colors.white60, fontSize: 13),
        ),
      ),
    ],
  );
  @override
  Future<void> dispose() async {}
}
