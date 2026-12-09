/// Beziehung aus meiner Sicht (aus der Datenbank: `app.relation_to`).
enum FriendRelation {
  friend,
  outgoing,
  incoming,
  none;

  static FriendRelation fromDb(String? v) =>
      values.firstWhere((e) => e.name == v, orElse: () => none);
}

/// Öffentliche Basisdaten einer Person in Freundeslisten und Suche.
class FriendSummary {
  const FriendSummary({
    required this.profileId,
    required this.name,
    required this.relation,
    this.handle,
    this.avatarUrl,
    this.avatarPreset,
  });

  final String profileId;
  final String name;
  final String? handle;
  final String? avatarUrl;
  final String? avatarPreset;
  final FriendRelation relation;

  FriendSummary withRelation(FriendRelation r) => FriendSummary(
    profileId: profileId,
    name: name,
    handle: handle,
    avatarUrl: avatarUrl,
    avatarPreset: avatarPreset,
    relation: r,
  );
}

class FriendOverview {
  const FriendOverview({
    this.friends = const [],
    this.incoming = const [],
    this.outgoing = const [],
  });

  final List<FriendSummary> friends;
  final List<FriendSummary> incoming;
  final List<FriendSummary> outgoing;
}
