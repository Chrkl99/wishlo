// Beispieldaten für die Demo-Version (ohne Backend). Nur für die Vorschau im
// Browser gedacht; die echte App nutzt Supabase.
import 'package:wishlo/features/profile/domain/traits.dart';
import 'package:wishlo/features/feed/domain/feed_item.dart';
import 'package:wishlo/features/profile/domain/age_group.dart';
import 'package:wishlo/features/profile/domain/birthday.dart';
import 'package:wishlo/features/profile/domain/friend.dart';
import 'package:wishlo/features/profile/domain/profile.dart';
import 'package:wishlo/features/search/domain/search_models.dart';
import 'package:wishlo/features/upload/domain/tagging.dart';
import 'package:wishlo/features/wishlist/domain/wish.dart';

import '../test/support/wishlist_fakes.dart';

const meId = 'p-anna';
const benId = 'p-ben';

class DemoProduct {
  const DemoProduct(
    this.id,
    this.title,
    this.brand,
    this.category,
    this.price, {
    this.kids = false,
  });

  final String id;
  final String title;
  final String brand;
  final String category;
  final int price;
  final bool kids;
}

const catalog = [
  DemoProduct(
    'prod-1',
    'Siebträger-Espressomaschine',
    'Barista Co.',
    'kitchen',
    12994,
  ),
  DemoProduct('prod-2', 'Kabellose Kopfhörer', 'Klangwerk', 'music', 7999),
  DemoProduct('prod-3', 'Wanderrucksack 30 l', 'Gipfelgut', 'outdoor', 8995),
  DemoProduct('prod-4', 'Sofortbildkamera', 'Lumio', 'tech', 8490),
  DemoProduct('prod-5', 'Waffeleisen Herzform', 'Backstube', 'kitchen', 3999),
  DemoProduct(
    'prod-6',
    'Weltkarten-Puzzle 1000 Teile',
    'Rätselreich',
    'games',
    2499,
  ),
  DemoProduct(
    'prod-7',
    'Raketen-Bausatz aus Holz',
    'Sternwerk',
    'toys',
    3499,
    kids: true,
  ),
  DemoProduct(
    'prod-8',
    'Kochbuch „Pasta jeden Tag"',
    'Tischlein',
    'books',
    2800,
  ),
  DemoProduct('prod-9', 'Yogamatte aus Kork', 'Flowzeit', 'sports', 4990),
  DemoProduct('prod-10', 'Kräutergarten-Set', 'Grünling', 'home', 2990),
  DemoProduct('prod-11', 'Plattenspieler', 'Klangwerk', 'music', 14900),
  DemoProduct(
    'prod-12',
    'Holzeisenbahn Starterset',
    'Sternwerk',
    'toys',
    5990,
    kids: true,
  ),
  DemoProduct('prod-13', 'Smartwatch Sport', 'Pulsar', 'tech', 19900),
  DemoProduct(
    'prod-14',
    'E-Reader mit Leselicht',
    'Seitenweise',
    'tech',
    11900,
  ),
  DemoProduct('prod-15', 'Bluetooth-Lautsprecher', 'Klangwerk', 'tech', 5900),
  DemoProduct('prod-16', 'Gusseisen-Pfanne', 'Feuerküche', 'kitchen', 6490),
  DemoProduct(
    'prod-17',
    'Damast-Küchenmesser',
    'Schneidwerk',
    'kitchen',
    14900,
  ),
  DemoProduct('prod-18', 'Stirnlampe', 'Gipfelgut', 'outdoor', 3490),
];

DemoProduct product(String id) => catalog.firstWhere((p) => p.id == id);

/// Selbst eingetragene Dinge ("custom-…") stehen nicht im Katalog.
DemoProduct? productOrNull(String id) =>
    catalog.where((p) => p.id == id).firstOrNull;

class DemoPerson {
  const DemoPerson(
    this.id,
    this.name,
    this.handle,
    this.relation, {
    this.avatar,
    this.interests = const {},
    this.bio,
    this.isPublic = false,
    this.friends = 0,
    this.followers = 0,
    this.following = 0,
  });

  final String id;
  final String name;
  final String handle;
  final FriendRelation relation;
  final String? avatar;
  final Set<String> interests;
  final String? bio;
  final bool isPublic;
  final int friends;
  final int followers;
  final int following;
}

const people = [
  DemoPerson(
    'p-carla',
    'Carla',
    'carla',
    FriendRelation.friend,
    avatar: 'bunny',
    interests: {'games', 'music', 'books'},
    bio: 'Puzzle, Platten und gute Bücher.',
    friends: 4,
    followers: 31,
    following: 52,
  ),
  DemoPerson(
    'p-david',
    'David',
    'david',
    FriendRelation.friend,
    interests: {'kitchen', 'outdoor', 'tech'},
    bio: 'Kaffee am Morgen, Berge am Wochenende.',
    friends: 3,
    followers: 27,
    following: 40,
  ),
  DemoPerson(
    'p-eva',
    'Eva',
    'eva',
    FriendRelation.incoming,
    avatar: 'leaf',
    interests: {'home', 'sports'},
    friends: 6,
    followers: 64,
    following: 81,
  ),
  DemoPerson(
    'p-jonas',
    'Jonas',
    'jonas',
    FriendRelation.none,
    avatar: 'ball',
    interests: {'sports', 'tech'},
    isPublic: true,
    friends: 9,
    followers: 812,
    following: 130,
  ),
  DemoPerson(
    'p-lena',
    'Lena kocht',
    'lenakocht',
    FriendRelation.none,
    avatar: 'fox',
    interests: {'kitchen', 'books'},
    bio: 'Einfach kochen, jeden Tag. Neue Rezepte jeden Sonntag.',
    isPublic: true,
    followers: 48213,
    following: 12,
  ),
];

DemoPerson? person(String id) => people.where((p) => p.id == id).firstOrNull;

/// Profile ohne App, die Anna pflegt (Mama zusammen mit ihrer Schwester).
final mama = Profile(
  id: 'c-mama',
  accountId: 'acc-anna',
  type: ProfileType.contact,
  name: 'Mama',
  visibility: ProfileVisibility.link,
  avatarPreset: 'leaf',
  birthday: const Birthday(day: 2, month: 1),
);

final omaOpa = Profile(
  id: 'c-oma',
  accountId: 'acc-anna',
  type: ProfileType.contact,
  name: 'Oma & Opa',
  visibility: ProfileVisibility.link,
  avatarPreset: 'bunny',
);

/// Beispiel: gemeinsame Hochzeitsliste (einmaliger Anlass mit Datum).
final _carlaWedding = Wishlist(
  id: 'list-carla-wedding',
  kind: WishlistKind.custom,
  title: 'Hochzeit',
  occasion: Occasion.wedding,
  eventDate: DateTime(2027, 6, 12),
  partners: const [ListPartner(profileId: 'p-jonas', name: 'Jonas')],
);

/// Name für die Einschätzung "Könnte das passen?".
String nameOf(String id) => switch (id) {
  benId => 'Ben',
  'c-mama' => 'Mama',
  'c-oma' => 'Oma & Opa',
  _ => person(id)?.name ?? 'Anna',
};

final anna = Profile(
  id: meId,
  accountId: 'acc-anna',
  type: ProfileType.main,
  name: 'Anna',
  handle: 'anna',
  avatarPreset: 'fox',
  bio: 'Ich liebe Kaffee und Wandern.',
  visibility: ProfileVisibility.friends,
  birthday: const Birthday(day: 14, month: 1),
  onboardedAt: DateTime(2026),
);

final ben = Profile(
  id: benId,
  accountId: 'acc-anna',
  type: ProfileType.child,
  name: 'Ben',
  visibility: ProfileVisibility.link,
  avatarPreset: 'rocket',
  birthday: const Birthday(day: 5, month: 3, year: 2019),
  ageGroup: AgeGroup.age6to9,
  onboardedAt: DateTime(2026),
);

/// Gemeinsamer Zustand, damit Likes im Feed auch im Wunschprofil, auf der
/// Produktseite und in der Einschätzung auftauchen.
class DemoWorld {
  DemoWorld() {
    _seedWishes();
  }

  final interests = <String, Set<String>>{
    meId: {'kitchen', 'outdoor', 'tech'},
    benId: {'toys', 'books'},
    'c-mama': {'home', 'kitchen', 'books'},
    'c-oma': {'home', 'outdoor'},
    for (final p in people) p.id: {...p.interests},
  };

  /// Steckbriefe der Profile ohne App (Oma & Opa schon ausgefüllt).
  final traits = <String, Set<String>>{
    'c-oma': {
      'age:65_plus',
      'leisure:cozy',
      'style:classic',
      'social:quiet',
      'gift:useful',
      'topic:garden',
      'topic:cooking',
    },
  };

  /// Wie viele (simulierte) Leute mit gleichem Steckbrief sich [p] wünschen.
  int traitPeople(DemoProduct p, String forId) {
    final t = traits[forId] ?? const <String>{};
    if (t.length < minTraits) return 0;
    final hits = t.where(
      (k) => traitCategories[k]?.contains(p.category) ?? false,
    );
    return hits.length < 2 ? 0 : hits.length + 1;
  }

  GiftFit traitFit(DemoProduct p, String forId) {
    final name = nameOf(forId);
    if (wants(forId, p.id)) {
      return GiftFit(verdict: FitVerdict.wished, name: name);
    }
    if ((traits[forId]?.length ?? 0) < minTraits) {
      return GiftFit(verdict: FitVerdict.needsTraits, name: name);
    }
    // Simuliert: was Leuten mit diesem Steckbrief nicht gefallen hat
    final t = traits[forId]!;
    final bad = t.where((k) => traitDislikes[k]?.contains(p.category) ?? false);
    if (bad.length >= 2) {
      return GiftFit(
        verdict: FitVerdict.unlikely,
        name: name,
        reasons: [
          FitReason(code: 'similar_people_unhappy', count: bad.length + 1),
        ],
      );
    }
    final n = traitPeople(p, forId);
    return n == 0
        ? GiftFit(verdict: FitVerdict.noMatch, name: name)
        : GiftFit(
            verdict: FitVerdict.good,
            name: name,
            reasons: [FitReason(code: 'similar_people', count: n)],
          );
  }

  late final wishes = FakeWishlistRepository(
    overviews: {
      meId: const ProfileOverview(
        id: meId,
        name: 'Anna',
        handle: 'anna',
        avatarPreset: 'fox',
        bio: 'Ich liebe Kaffee und Wandern.',
        isChild: false,
        isMe: true,
        isManager: true,
        birthday: Birthday(day: 14, month: 1),
        views30d: 23,
        friendCount: 2,
        followerCount: 18,
        followingCount: 24,
      ),
      benId: const ProfileOverview(
        id: benId,
        name: 'Ben',
        avatarPreset: 'rocket',
        isChild: true,
        isManager: true,
        ageGroup: AgeGroup.age6to9,
        birthday: Birthday(day: 5, month: 3, year: 2019),
        views30d: 7,
      ),
      'c-mama': const ProfileOverview(
        id: 'c-mama',
        name: 'Mama',
        avatarPreset: 'leaf',
        isChild: false,
        isContact: true,
        isManager: true,
        birthday: Birthday(day: 2, month: 1),
        managerNames: ['Anna', 'Julia'],
      ),
      'c-oma': const ProfileOverview(
        id: 'c-oma',
        name: 'Oma & Opa',
        avatarPreset: 'bunny',
        isChild: false,
        isContact: true,
        isManager: true,
        managerNames: ['Anna'],
      ),
      for (final p in people)
        p.id: ProfileOverview(
          id: p.id,
          name: p.name,
          handle: p.handle,
          avatarPreset: p.avatar,
          bio: p.bio,
          isChild: false,
          isFriend: p.relation == FriendRelation.friend,
          isPublic: p.isPublic,
          friendCount: p.friends,
          followerCount: p.followers,
          followingCount: p.following,
          birthday: p.relation != FriendRelation.friend
              ? null
              : p.id == 'p-david'
              ? const Birthday(day: 28, month: 12)
              : const Birthday(day: 3, month: 6),
        ),
    },
    lists: {
      meId: const [Wishlist(id: 'list-anna', kind: WishlistKind.standard)],
      benId: const [
        Wishlist(id: 'list-ben', kind: WishlistKind.standard),
        Wishlist(
          id: 'list-ben-bday',
          kind: WishlistKind.custom,
          title: 'Geburtstag 7',
          occasion: Occasion.birthday,
          budgetCents: 6000,
        ),
      ],
      'p-carla': [
        const Wishlist(id: 'list-carla', kind: WishlistKind.standard),
        _carlaWedding,
      ],
      'p-david': const [
        Wishlist(id: 'list-david', kind: WishlistKind.standard),
      ],
      'p-eva': const [Wishlist(id: 'list-eva', kind: WishlistKind.standard)],
      'p-jonas': [
        const Wishlist(id: 'list-jonas', kind: WishlistKind.standard),
        _carlaWedding,
      ],
      'p-lena': const [Wishlist(id: 'list-lena', kind: WishlistKind.standard)],
      'c-mama': const [
        Wishlist(id: 'list-c-mama', kind: WishlistKind.standard),
      ],
      'c-oma': const [Wishlist(id: 'list-c-oma', kind: WishlistKind.standard)],
    },
    owned: {
      meId: [
        _owned(
          'prod-3',
          Satisfaction.happy,
          'Super bequem, auch bei 20 km am Stück.',
        ),
      ],
      'p-carla': [
        _owned(
          'prod-6',
          Satisfaction.happy,
          'Hat uns einen ganzen Winter beschäftigt!',
        ),
        _owned(
          'prod-2',
          Satisfaction.okay,
          'Klang top, drückt aber nach zwei Stunden.',
        ),
      ],
      'p-david': [
        _owned(
          'prod-9',
          Satisfaction.unhappy,
          'Rutscht und riecht stark – nutze ich nie.',
        ),
      ],
      'c-mama': [
        _owned('prod-5', Satisfaction.happy),
        const OwnedProduct(productId: 'custom-m1', title: 'Kaffeevollautomat'),
      ],
    },
    saved: {
      meId: const [
        SavedVideo(
          videoId: 'v-8',
          productTitle: 'Plattenspieler',
          caption: 'Vinyl-Abend zu Hause',
        ),
      ],
    },
  );

  /// Ideen ("Für wen?"), nur für Anna sichtbar.
  final earmarks = <MyEarmark>[
    const MyEarmark(
      id: 'e-1',
      productId: 'prod-14',
      productTitle: 'E-Reader mit Leselicht',
      productBrand: 'Seitenweise',
      priceFromCents: 11900,
      videoId: 'v-14',
      forProfileId: 'c-mama',
      forName: 'Mama',
      forAvatarPreset: 'leaf',
    ),
    const MyEarmark(
      id: 'e-2',
      productId: 'prod-18',
      productTitle: 'Stirnlampe',
      productBrand: 'Gipfelgut',
      priceFromCents: 3490,
      videoId: 'v-16',
      forProfileId: 'p-david',
      forName: 'David',
    ),
    const MyEarmark(
      id: 'e-3',
      productId: 'prod-15',
      productTitle: 'Bluetooth-Lautsprecher',
      productBrand: 'Klangwerk',
      priceFromCents: 5900,
      forProfileId: 'p-carla',
      forName: 'Carla',
      forAvatarPreset: 'bunny',
    ),
  ];
  final ratings = <String, Map<String, Satisfaction>>{};

  void _seedWishes() {
    _add('list-anna', 'prod-4', priority: 2, note: 'Am liebsten in Mint');
    _add('list-anna', 'prod-11');
    _add('list-anna', 'prod-8');
    _add('list-ben', 'prod-7', priority: 2);
    _add('list-ben', 'prod-12');
    _add('list-ben-bday', 'prod-7');
    _add('list-carla', 'prod-11', priority: 1, note: 'Gern in Holzoptik');
    // Gemeinsame Hochzeitsliste von Carla und Jonas
    _add('list-carla-wedding', 'prod-16', priority: 2);
    _add('list-carla-wedding', 'prod-5');
    _add('list-carla-wedding', 'prod-10');
    _add('list-carla', 'prod-8');
    _add('list-carla', 'prod-10', status: WishStatus.reservedByMe);
    _add('list-david', 'prod-1', priority: 2, status: WishStatus.group);
    _add('list-david', 'prod-2');
    _add(
      'list-david',
      'prod-3',
      status: WishStatus.reserved,
      reservedBy: 'Carla',
    );
    _add('list-eva', 'prod-9');
    _add('list-eva', 'prod-10');
    _add('list-jonas', 'prod-4');
    _add(
      'list-c-mama',
      'prod-10',
      note: 'Hat sie im Laden bewundert',
      source: WishSource.noticed,
    );
    _add(
      'list-c-mama',
      'prod-8',
      source: WishSource.other,
      sourceName: 'Sybille',
    );
  }

  bool isKid(String profileId) => profileId == benId;

  static OwnedProduct _owned(String id, Satisfaction s, [String? comment]) {
    final p = product(id);
    return OwnedProduct(
      productId: id,
      title: p.title,
      brand: p.brand,
      categorySlug: p.category,
      satisfaction: s.dbValue,
      comment: comment,
    );
  }

  /// Negative "Hab ich schon": "nicht zufrieden" oder ein negativer Satz.
  /// Fließt in Feed-Reihenfolge, Einschätzung und Vorschläge ein.
  List<DemoProduct> negatives(String profileId) => [
    for (final o in wishes.ownedByProfile[profileId] ?? const <OwnedProduct>[])
      if (!o.productId.startsWith('custom-') &&
          OwnedFeedback(
            rating: Satisfaction.fromDb(o.satisfaction),
            comment: o.comment,
          ).isNegative)
        product(o.productId),
  ];

  /// Abzug für ein Produkt: gleiche Kategorie wie eine schlechte Erfahrung
  /// -2, gleiche Marke zusätzlich -1.
  int penalty(String profileId, String productId) {
    final p = product(productId);
    var minus = 0;
    for (final n in negatives(profileId)) {
      if (n.id == p.id) continue;
      if (n.category == p.category) minus += 2;
      if (n.brand == p.brand) minus += 1;
    }
    return minus;
  }

  String? commentOf(String profileId, String productId) =>
      (wishes.ownedByProfile[profileId] ?? const [])
          .where((o) => o.productId == productId)
          .firstOrNull
          ?.comment;

  String listOf(String profileId) => wishes.listsByProfile[profileId]!.first.id;

  void _add(
    String listId,
    String productId, {
    int priority = 0,
    String? note,
    WishStatus? status,
    String? reservedBy,
    WishSource? source,
    String? sourceName,
  }) {
    final p = product(productId);
    final mine = listId == 'list-anna' || listId.startsWith('list-ben');
    (wishes.itemsByList[listId] ??= []).add(
      Wish(
        itemId: 'i-$listId-$productId',
        productId: productId,
        title: p.title,
        brand: p.brand,
        createdAt: DateTime(2026, 12, 1),
        priceFromCents: p.price,
        priority: priority,
        note: note,
        categorySlug: p.category,
        status: mine ? null : (status ?? WishStatus.free),
        reservedByName: reservedBy,
        source: source,
        sourceName: sourceName,
        addedByMe: listId.startsWith('list-c-'),
      ),
    );
  }

  bool wants(String profileId, String productId) =>
      (wishes.itemsByList[listOf(profileId)] ?? const []).any(
        (w) => w.productId == productId,
      );

  bool owns(String profileId, String productId) =>
      (wishes.ownedByProfile[profileId] ?? const []).any(
        (o) => o.productId == productId,
      );

  Satisfaction? ratingOf(String profileId, String productId) =>
      Satisfaction.fromDb(
        (wishes.ownedByProfile[profileId] ?? const [])
            .where((o) => o.productId == productId)
            .firstOrNull
            ?.satisfaction,
      );

  /// Reaktion wie im Backend: Like und "Hab ich" schließen sich aus.
  /// Likes ("Gefällt mir") – getrennt vom Wunschprofil.
  final likes = <String, Set<String>>{
    meId: {'prod-1', 'prod-6'},
    benId: {'prod-12'},
    'p-carla': {'prod-1', 'prod-5', 'prod-9', 'prod-4'},
    'p-david': {'prod-4', 'prod-11', 'prod-5'},
    'p-eva': {'prod-5'},
    'p-jonas': {'prod-2'},
    'c-mama': {'prod-16'},
  };

  bool likesIt(String profileId, String productId) =>
      likes[profileId]?.contains(productId) ?? false;

  /// Reaktion: Like steht für sich; Wunsch und "Hab ich" schließen sich aus;
  /// "Nicht mein Ding" nimmt Like und Wunsch zurück.
  void react(String profileId, String productId, Reaction r, bool on) {
    final list = listOf(profileId);
    void unwish() =>
        wishes.itemsByList[list]?.removeWhere((w) => w.productId == productId);
    void unown() => wishes.ownedByProfile[profileId] = [
      ...?wishes.ownedByProfile[profileId]?.where(
        (o) => o.productId != productId,
      ),
    ];
    switch (r) {
      case Reaction.like:
        on
            ? (likes[profileId] ??= {}).add(productId)
            : likes[profileId]?.remove(productId);
      case Reaction.notInterested:
        if (on) {
          likes[profileId]?.remove(productId);
          unwish();
        }
      case Reaction.wish:
        unwish();
        if (on) {
          unown();
          _add(list, productId);
        }
      case Reaction.owned:
        unown();
        if (on) {
          unwish();
          final p = product(productId);
          wishes.ownedByProfile[profileId] = [
            OwnedProduct(
              productId: productId,
              title: p.title,
              brand: p.brand,
              categorySlug: p.category,
            ),
            ...?wishes.ownedByProfile[profileId],
          ];
        }
    }
  }

  void rate(
    String profileId,
    String productId,
    Satisfaction? s, {
    String? comment,
  }) {
    final owned = wishes.ownedByProfile[profileId];
    if (owned == null) return;
    for (final (i, o) in owned.indexed) {
      if (o.productId == productId) {
        owned[i] = OwnedProduct(
          productId: o.productId,
          title: o.title,
          brand: o.brand,
          categorySlug: o.categorySlug,
          satisfaction: s?.dbValue,
          comment: comment,
        );
      }
    }
  }

  /// Vereinfachte Fassung von `get_gift_fit` aus dem Backend.
  GiftFit fit(String productId, String forId) {
    final p = product(productId);
    final name = nameOf(forId);
    if (owns(forId, productId)) {
      return GiftFit(verdict: FitVerdict.owned, name: name);
    }
    final contact = forId.startsWith('c-');
    if (contact) return traitFit(p, forId);
    if (wants(forId, productId)) {
      return GiftFit(verdict: FitVerdict.wished, name: name);
    }
    var score = 0;
    final reasons = <FitReason>[];
    if (interests[forId]?.contains(p.category) ?? false) {
      score += 2;
      reasons.add(FitReason(code: 'interest', category: p.category));
    }
    // Profile ohne App (c-…): keine Likes/Wünsche, dafür meine Ideen
    final liked = [
      if (!contact) ...?likes[forId]?.map(product),
      for (final e in earmarks)
        if (e.forProfileId == forId) product(e.productId),
      if (!contact)
        ...?wishes.itemsByList[listOf(forId)]?.map((w) => product(w.productId)),
      for (final o in wishes.ownedByProfile[forId] ?? const <OwnedProduct>[])
        if (Satisfaction.fromDb(o.satisfaction)?.isNegative != true)
          ?productOrNull(o.productId),
    ];
    final similar = liked.where((x) => x.category == p.category).length;
    if (similar > 0) {
      score += similar.clamp(0, 3);
      reasons.add(
        FitReason(code: 'similar_likes', category: p.category, count: similar),
      );
    }
    if (liked.any((x) => x.brand == p.brand)) {
      score += 1;
      reasons.add(FitReason(code: 'brand', brand: p.brand));
    }
    if (forId == benId && !p.kids) {
      score -= 3;
      reasons.add(const FitReason(code: 'age_mismatch'));
    }
    // Schlechte Erfahrung mit etwas Ähnlichem ("Hab ich schon", negativ)
    final minus = penalty(forId, productId);
    if (minus > 0) {
      score -= minus;
      final bad = negatives(forId)
          .firstWhere((n) => n.category == p.category || n.brand == p.brand);
      reasons.insert(
        0,
        FitReason(code: 'bad_experience', category: bad.category),
      );
    }
    if (liked.length < 2 && score < 3 && minus == 0) {
      return GiftFit(verdict: FitVerdict.unknown, name: name);
    }
    return GiftFit(
      verdict: score >= 3
          ? FitVerdict.good
          : score >= 1
          ? FitVerdict.maybe
          : FitVerdict.unlikely,
      name: name,
      reasons: reasons,
    );
  }
}

List<FriendSummary> friendSummaries() => [
  for (final p in people)
    FriendSummary(
      profileId: p.id,
      name: p.name,
      handle: p.handle,
      avatarPreset: p.avatar,
      relation: p.relation,
    ),
];

/// Ideen für jemanden: nicht gewünscht, nicht vorhanden, aber passend zu
/// Likes, Wünschen und zufriedenen "Hab ich schon". Beste zuerst.
List<(DemoProduct, GiftFit)> suggestionsFor(DemoWorld w, String forId) {
  if (forId.startsWith('c-')) {
    final out =
        <(DemoProduct, GiftFit)>[
          for (final p in catalog)
            if (!w.wants(forId, p.id) && !w.owns(forId, p.id))
              if (w.traitFit(p, forId) case final f
                  when f.verdict == FitVerdict.good)
                (p, f),
        ]..sort(
          (a, b) =>
              b.$2.reasons.first.count!.compareTo(a.$2.reasons.first.count!),
        );
    return out.take(8).toList();
  }
  const rank = {FitVerdict.good: 0, FitVerdict.maybe: 1};
  final out = <(DemoProduct, GiftFit)>[
    for (final p in catalog)
      if (!w.wants(forId, p.id) &&
          !w.owns(forId, p.id) &&
          !w.likesIt(forId, p.id) &&
          !w.earmarks.any(
            (e) => e.forProfileId == forId && e.productId == p.id,
          ))
        if (w.fit(p.id, forId) case final f when rank.containsKey(f.verdict))
          (p, f),
  ];
  out.sort((a, b) {
    final r = rank[a.$2.verdict]!.compareTo(rank[b.$2.verdict]!);
    return r != 0 ? r : b.$2.reasons.length.compareTo(a.$2.reasons.length);
  });
  return out.take(8).toList();
}

/// Beispielstimmen anderer Besitzer (Demo), je Kategorie zwei.
List<ProductReview> sampleReviews(DemoProduct p) {
  const byCategory = {
    'kitchen': [
      ('Miriam', Satisfaction.happy, 'Wird bei uns jeden Tag benutzt.'),
      ('Tobias', Satisfaction.four, 'Gut, aber etwas schwer zu reinigen.'),
    ],
    'music': [
      ('Jana', Satisfaction.happy, 'Toller Klang für den Preis.'),
      ('Felix', Satisfaction.four, 'Akku könnte länger halten.'),
    ],
    'outdoor': [
      (
        'Sven',
        Satisfaction.happy,
        'Robust, hat schon drei Touren hinter sich.',
      ),
      ('Leonie', Satisfaction.four, 'Leicht und gut verarbeitet.'),
    ],
    'tech': [
      ('Kai', Satisfaction.happy, 'Einfach einzurichten, macht Spaß.'),
      ('Nora', Satisfaction.two, 'Nach zwei Monaten kaputt gegangen.'),
    ],
    'games': [
      ('Paula', Satisfaction.happy, 'Perfekt für lange Abende.'),
      ('Ben S.', Satisfaction.okay, 'Teile passen manchmal schwer.'),
    ],
    'toys': [
      ('Sarah', Satisfaction.happy, 'Unser Sohn spielt jeden Tag damit.'),
      ('Max', Satisfaction.four, 'Stabil und schön gemacht.'),
    ],
    'books': [
      ('Anja', Satisfaction.happy, 'Einfache Rezepte, alle gelungen.'),
      ('Timo', Satisfaction.okay, 'Schön, aber wenig Neues.'),
    ],
    'sports': [
      ('Lisa', Satisfaction.okay, 'Angenehm, riecht anfangs aber stark.'),
      ('Jonas K.', Satisfaction.unhappy, 'Rutscht bei Schweiß leider.'),
    ],
    'home': [
      ('Eli', Satisfaction.happy, 'Die Kräuter wachsen super.'),
      ('Ralf', Satisfaction.okay, 'Braucht viel Licht.'),
    ],
  };
  return [
    for (final (name, rating, comment)
        in byCategory[p.category] ?? const <(String, Satisfaction, String)>[])
      ProductReview(name: name, rating: rating, comment: comment),
  ];
}

/// Demo statt echter Nutzerdaten: was sich Leute mit dieser Antwort
/// typischerweise wünschen (Kategorien). Im Backend kommt das aus den
/// Wünschen echter Profile mit gleichem Steckbrief.
const traitCategories = <String, List<String>>{
  'leisure:cozy': ['home', 'books', 'kitchen'],
  'leisure:active': ['outdoor', 'sports'],
  'leisure:travel': ['outdoor', 'tech'],
  'leisure:creative': ['home', 'games'],
  'style:practical': ['kitchen', 'tech'],
  'style:classic': ['books', 'home'],
  'style:modern': ['tech', 'music'],
  'style:quirky': ['games', 'music'],
  'social:quiet': ['books', 'home'],
  'social:outgoing': ['games', 'music'],
  'gift:experience': ['outdoor', 'music'],
  'gift:useful': ['kitchen', 'tech'],
  'gift:personal': ['home', 'books'],
  'gift:treat': ['kitchen'],
  'topic:cooking': ['kitchen'],
  'topic:garden': ['home', 'outdoor'],
  'topic:tech': ['tech'],
  'topic:books': ['books'],
  'topic:sport': ['sports', 'outdoor'],
  'topic:beauty': ['home'],
  'topic:music': ['music'],
  'topic:home': ['home'],
};

/// Demo: was Leuten mit dieser Antwort eher nicht gefallen hat.
const traitDislikes = <String, List<String>>{
  'leisure:cozy': ['sports', 'outdoor'],
  'social:quiet': ['games', 'music'],
  'style:classic': ['games', 'tech'],
  'age:65_plus': ['tech', 'games'],
  'age:50_64': ['games'],
  'gift:personal': ['tech'],
};
