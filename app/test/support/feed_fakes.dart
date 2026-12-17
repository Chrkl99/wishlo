import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wishlo/features/feed/data/comments_repository.dart';
import 'package:wishlo/features/feed/data/feed_repository.dart';
import 'package:wishlo/features/feed/domain/comment.dart';
import 'package:wishlo/features/feed/domain/feed_item.dart';
import 'package:wishlo/features/feed/domain/price_band.dart';
import 'package:wishlo/features/feed/presentation/video/feed_video.dart';
import 'package:wishlo/features/search/domain/search_models.dart';
import 'package:wishlo/features/upload/domain/shop_link.dart';

FeedItem feedItem(
  String id, {
  String title = 'Produkt',
  String creator = 'Eva',
  int? price = 12994,
  bool liked = false,
  bool isAd = false,
  int likes = 0,
  int comments = 0,
  String? friendName,
  String? friendProfileId,
  FriendActivity? friendActivity,
  FitReason? friendReason,
  String? caption,
  String? overlayText,
  VideoKind kind = VideoKind.wishlo,
  String? brand,
  String? discountCode,

  /// Abrufzeitpunkt des Preises (Standard: jetzt, also „heute“).
  DateTime? fetchedAt,
}) => FeedItem(
  videoId: id,
  playbackId: 'mock-$id',
  caption: caption ?? 'Video $id',
  overlayText: overlayText,
  isAd: isAd,
  categorySlug: 'kitchen',
  duration: const Duration(seconds: 20),
  creator: FeedCreator(
    profileId: 'p-$creator',
    name: creator,
    handle: creator.toLowerCase(),
  ),
  productId: 'prod-$id',
  productTitle: title,
  priceFromCents: price,
  priceIsToday: price != null && fetchedAt == null,
  priceFetchedAt: price == null ? null : fetchedAt ?? DateTime.now(),
  priceMerchant: price == null ? null : 'Shop Süd',
  priceBand: price == null
      ? null
      : price < 2500
      ? 'lt_25'
      : price < 5000
      ? 'r25_50'
      : price < 10000
      ? 'r50_100'
      : 'gte_100',
  kind: kind,
  brand: brand,
  discountCode: discountCode,
  liked: liked,
  likeCount: likes,
  commentCount: comments,
  friendProfileId: friendProfileId,
  friendName: friendName,
  friendActivity: friendActivity,
  friendReason: friendReason,
);

/// Feed im Speicher. Nachladen schließt bereits gezeigte Videos aus – wie das Backend.
class FakeFeedRepository implements FeedRepository {
  FakeFeedRepository({
    this._forYou = const [],
    this._friends = const [],
    this._byProfile = const {},
  });

  final List<FeedItem> _forYou;
  final List<FeedItem> _friends;
  final Map<String, List<FeedItem>> _byProfile;

  final fetchCalls =
      <
        ({
          String profileId,
          FeedTab tab,
          List<String> exclude,
          String? friendId,
          Set<PriceBand> budget,
        })
      >[];
  final reactions = <(String productId, Reaction reaction, bool on)>[];
  final saves = <(String videoId, bool on, String? folderId)>[];
  final views = <(String videoId, int ms)>[];
  final personalViews = <bool>[];
  final reports = <(ReportTarget, String)>[];
  final reportReasons = <(ReportReason, String?)>[];
  final earmarkList =
      <(String productId, String? forProfileId, String? label)>[];
  final folderList = <SaveFolder>[];
  Object? failReactionsWith;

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
    fetchCalls.add((
      profileId: profileId,
      tab: tab,
      exclude: exclude,
      friendId: friendId,
      budget: budget,
    ));
    final source =
        _byProfile[profileId] ?? (tab == FeedTab.friends ? _friends : _forYou);
    return source
        .where((i) => !exclude.contains(i.videoId))
        .where((i) => friendId == null || i.friendProfileId == friendId)
        .where(
          (i) => budget.isEmpty || budget.any((b) => b.dbValue == i.priceBand),
        )
        .where(
          (i) => friendMode == null || friendMode.matches(i.friendActivity),
        )
        .take(limit)
        .toList();
  }

  @override
  Future<void> setReaction({
    required String profileId,
    required FeedItem item,
    required Reaction reaction,
    required bool on,
  }) async {
    if (failReactionsWith != null) throw failReactionsWith!;
    reactions.add((item.productId, reaction, on));
  }

  @override
  Future<void> setSaved({
    required String profileId,
    required String videoId,
    required bool on,
    String? folderId,
  }) async => saves.add((videoId, on, folderId));

  @override
  Future<List<SaveFolder>> folders(String profileId) async => [...folderList];

  @override
  Future<SaveFolder> createFolder(String profileId, String name) async {
    final f = SaveFolder(id: 'f-${folderList.length + 1}', name: name);
    folderList.add(f);
    return f;
  }

  @override
  Future<void> recordView({
    required String profileId,
    required String videoId,
    required int watchMs,
    required bool completed,
    bool personal = false,
  }) async {
    views.add((videoId, watchMs));
    personalViews.add(personal);
  }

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
    for (final (i, e) in earmarkList.indexed)
      if (e.$1 == productId)
        Earmark(id: 'e$i', forProfileId: e.$2, forName: e.$3),
  ];

  @override
  Future<void> addEarmark({
    required String mainProfileId,
    required String productId,
    String? videoId,
    String? forProfileId,
    String? forLabel,
  }) async => earmarkList.add((productId, forProfileId, forLabel));

  @override
  Future<void> removeEarmark(String earmarkId) async {}

  @override
  Future<void> report({
    required String reporterProfileId,
    required ReportTarget target,
    required String targetId,
    required ReportReason reason,
    String? details,
  }) async {
    reports.add((target, targetId));
    reportReasons.add((reason, details));
  }
}

class FakeCommentsRepository implements CommentsRepository {
  FakeCommentsRepository([List<Comment> initial = const []])
    : comments = [...initial];

  final List<Comment> comments;
  var _n = 0;

  @override
  Future<List<Comment>> list(String videoId) async => [...comments];

  @override
  Future<void> add({
    required String videoId,
    required String profileId,
    required String body,
    String? parentId,
  }) async {
    comments.add(
      Comment(
        id: 'new-${_n++}',
        parentId: parentId,
        body: body,
        createdAt: DateTime.now(),
        authorProfileId: profileId,
        authorName: 'Anna',
        isMine: true,
        canDelete: true,
      ),
    );
  }

  @override
  Future<void> delete(String commentId) async =>
      comments.removeWhere((c) => c.id == commentId || c.parentId == commentId);

  @override
  Future<void> setLiked({
    required String commentId,
    required String profileId,
    required bool on,
  }) async {}
}

/// Player ohne echtes Video: sofort bereit, merkt sich Play/Pause.
class FakeVideoHandle implements FeedVideoHandle {
  FakeVideoHandle(this.url);

  final Uri url;
  final _phase = ValueNotifier(FeedVideoPhase.loading);
  bool playing = false;
  bool muted = false;
  bool disposed = false;
  Duration seekedTo = Duration.zero;

  @override
  ValueListenable<FeedVideoPhase> get phase => _phase;
  @override
  double get aspectRatio => 9 / 16;
  @override
  Duration get duration => const Duration(seconds: 20);
  @override
  Duration get position => seekedTo;
  @override
  bool get isPlaying => playing;

  @override
  Future<void> initialize() async => _phase.value = FeedVideoPhase.ready;
  @override
  Future<void> play() async => playing = true;
  @override
  Future<void> pause() async => playing = false;
  @override
  Future<void> setMuted(bool value) async => muted = value;
  @override
  Future<void> seekTo(Duration value) async => seekedTo = value;
  @override
  Widget buildView() =>
      ColoredBox(key: Key('player-$url'), color: Colors.black);
  @override
  Future<void> dispose() async => disposed = true;
}

class FakeVideoFactory {
  final created = <FakeVideoHandle>[];

  FeedVideoHandle call(Uri url) {
    final h = FakeVideoHandle(url);
    created.add(h);
    return h;
  }

  Iterable<FakeVideoHandle> get alive => created.where((h) => !h.disposed);
}
