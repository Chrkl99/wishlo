// Demo-Version der App ohne Backend: alle Daten liegen im Speicher.
// Bauen: flutter build web -t demo/main_demo.dart
// ignore_for_file: invalid_use_of_visible_for_testing_member
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wishlo/app.dart';
import 'package:wishlo/core/analytics/analytics.dart';
import 'package:wishlo/core/storage/preferences.dart';
import 'package:wishlo/features/auth/data/auth_repository.dart';
import 'package:wishlo/features/chat/data/chat_media_picker.dart';
import 'package:wishlo/features/chat/data/chat_repository.dart';
import 'package:wishlo/features/chat/domain/chat.dart';
import 'package:wishlo/features/creator/data/creator_repository.dart';
import 'package:wishlo/features/creator/domain/creator_status.dart';
import 'package:wishlo/features/feed/data/comments_repository.dart';
import 'package:wishlo/features/feed/data/feed_repository.dart';
import 'package:wishlo/features/feed/domain/comment.dart';
import 'package:wishlo/features/feed/domain/playback.dart';
import 'package:wishlo/features/feed/presentation/video/feed_video.dart';
import 'package:wishlo/features/gift_group/data/gift_group_repository.dart';
import 'package:wishlo/features/gift_group/data/receipt_picker.dart';
import 'package:wishlo/features/payments/data/payments_repository.dart';
import 'package:wishlo/features/prices/data/prices_repository.dart';
import 'package:wishlo/features/prices/domain/offer.dart';
import 'package:wishlo/features/prices/domain/video_price.dart';
import 'package:wishlo/features/upload/domain/shop_link.dart';
import 'package:wishlo/features/profile/data/friends_repository.dart';
import 'package:wishlo/features/profile/data/profile_repository.dart';
import 'package:wishlo/features/search/data/search_repository.dart';
import 'package:wishlo/features/settings/data/account_repository.dart';
import 'package:wishlo/features/settings/data/export_sharer.dart';
import 'package:wishlo/features/upload/data/media_picker.dart';
import 'package:wishlo/features/upload/data/upload_repository.dart';
import 'package:wishlo/features/wishlist/data/wishlist_repository.dart';

import '../test/support/account_fakes.dart';
import '../test/support/chat_fakes.dart';
import '../test/support/creator_fakes.dart';
import '../test/support/feed_fakes.dart';
import '../test/support/group_fakes.dart';
import '../test/support/prices_fakes.dart';
import '../test/support/upload_fakes.dart';
import 'demo_repos.dart';
import 'demo_world.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SharedPreferences.setMockInitialValues({'analytics_consent': false});
  final prefs = await SharedPreferences.getInstance();

  final world = DemoWorld();
  final feed = DemoFeedRepository(world);

  runApp(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        authRepositoryProvider.overrideWithValue(DemoAuthRepository()),
        profileRepositoryProvider.overrideWithValue(
          DemoProfileRepository(world),
        ),
        friendsRepositoryProvider.overrideWithValue(DemoFriendsRepository()),
        feedRepositoryProvider.overrideWithValue(feed),
        commentsRepositoryProvider.overrideWithValue(
          FakeCommentsRepository(_comments()),
        ),
        playbackConfigProvider.overrideWithValue(
          const PlaybackConfig(muxStreamBase: 'demo', mockVideoUrl: ''),
        ),
        feedVideoFactoryProvider.overrideWithValue(DemoVideoHandle.new),
        uploadRepositoryProvider.overrideWithValue(
          // Demo: jeder https-Link wird als lesbar mit Beispielpreis behandelt
          FakeUploadRepository(acceptAnyLink: true),
        ),
        mediaPickerProvider.overrideWithValue(FakeMediaPicker()),
        wishlistRepositoryProvider.overrideWithValue(world.wishes),
        pricesRepositoryProvider.overrideWithValue(_prices()),
        linkOpenerProvider.overrideWithValue(FakeLinkOpener().call),
        giftGroupRepositoryProvider.overrideWithValue(_groups()),
        paymentsRepositoryProvider.overrideWithValue(FakePaymentsRepository()),
        receiptPickerProvider.overrideWithValue(FakeReceiptPicker()),
        chatRepositoryProvider.overrideWithValue(_chats()),
        chatMediaPickerProvider.overrideWithValue(FakeChatMediaPicker()),
        accountRepositoryProvider.overrideWithValue(FakeAccountRepository()),
        // Demo: noch kein Creator; die Bewerbung wird sofort angenommen
        creatorRepositoryProvider.overrideWithValue(
          FakeCreatorRepository(status: CreatorStatus.none, autoAccept: true),
        ),
        exportSharerProvider.overrideWithValue(FakeExportSharer().call),
        analyticsSinkProvider.overrideWithValue(MockAnalytics()),
        searchRepositoryProvider.overrideWithValue(
          DemoSearchRepository(world, feed),
        ),
      ],
      child: const WishloApp(locale: Locale('de')),
    ),
  );
}

List<Comment> _comments() {
  final now = DateTime.now();
  return [
    Comment(
      id: 'k-1',
      body: 'Sieht super aus! Wie laut ist die?',
      createdAt: now.subtract(const Duration(hours: 5)),
      authorProfileId: 'p-carla',
      authorName: 'Carla',
      authorHandle: 'carla',
      authorAvatarPreset: 'bunny',
      likeCount: 2,
    ),
    Comment(
      id: 'k-2',
      parentId: 'k-1',
      body: 'Erstaunlich leise, ehrlich.',
      createdAt: now.subtract(const Duration(hours: 4)),
      authorProfileId: 'p-eva',
      authorName: 'Eva',
      authorHandle: 'eva',
      authorAvatarPreset: 'leaf',
    ),
    Comment(
      id: 'k-3',
      body: 'Steht auf meiner Liste 🙌',
      createdAt: now.subtract(const Duration(hours: 1)),
      authorProfileId: 'p-david',
      authorName: 'David',
      authorHandle: 'david',
      likeCount: 1,
    ),
  ];
}

FakePricesRepository _prices() {
  const shops = ['Kaufhaus Nord', 'Versandhaus Süd', 'Fachmarkt West'];
  final byProduct = <String, OfferList>{};
  final links = <String, String>{};
  for (final p in catalog) {
    final offers = [
      for (final (i, shop) in shops.indexed)
        offer(
          '${p.id}-o$i',
          shop,
          p.price + i * 450,
          shipping: i == 1 ? 495 : 0,
          delivery: i == 2 ? '3–5 Werktage' : '1–2 Werktage',
        ),
    ];
    byProduct[p.id] = OfferList(status: OffersStatus.fresh, offers: offers);
    for (final o in offers) {
      links[o.id] = 'https://example.com/${o.id}';
    }
  }
  // Shop-Links je Video: Wishlo mit Preisen, gesponsert nur der Creator-Link
  final byVideo = <String, List<VideoPrice>>{};
  final shopUrls = <String, String>{};
  for (final v in DemoFeedRepository.videos) {
    final sponsored = v.kind == VideoKind.sponsored;
    final price = product(v.productId).price;
    final list = [
      for (final (i, shop) in (sponsored ? shops.take(1) : shops).indexed)
        videoPrice(
          '${v.videoId}-l$i',
          shop,
          position: i + 1,
          price: sponsored ? null : price + i * 450,
        ),
    ];
    byVideo[v.videoId] = list;
    shopUrls[v.videoId] = 'https://example.com/${v.videoId}-l0';
    for (final l in list) {
      shopUrls['${v.videoId}/${l.linkId}'] = 'https://example.com/${l.linkId}';
    }
  }
  return FakePricesRepository(
    byProduct: byProduct,
    links: links,
    byVideo: byVideo,
    shopUrls: shopUrls,
  );
}

FakeGiftGroupRepository _groups() {
  final t = targetFor(12994);
  final share = (t.target / 3).ceil();
  return FakeGiftGroupRepository(
    groups: [
      giftGroup(
        title: 'Espressomaschine für David',
        giftCents: 12994,
        collected: share,
        deadline: DateTime.now().add(const Duration(days: 12)),
        members: [
          member('m-anna', 'Anna', share: share, me: true, organizer: true),
          member('m-carla', 'Carla', share: share, paid: true),
          member('m-jonas', 'Jonas', share: t.target - 2 * share),
        ],
      ),
    ],
  );
}

FakeChatRepository _chats() {
  final now = DateTime.now();
  DateTime ago(int minutes) => now.subtract(Duration(minutes: minutes));
  final carlaMsgs = [
    msg('m1', 'Hast du schon eine Idee für David?', at: ago(90)),
    msg(
      'm2',
      'Ja! Er wünscht sich die Espressomaschine. Ich starte eine Gruppe.',
      sender: me,
      at: ago(80),
    ),
    msg('m3', 'Super, ich bin dabei 🙌', at: ago(75)),
    msg('m4', 'Hab meinen Anteil schon eingezahlt.', at: ago(12)),
  ];
  final groupMsgs = [
    msg(
      'g1',
      'Wichteln dieses Jahr bis 30 €?',
      conversationId: 'c-group',
      sender: david,
      at: ago(300),
    ),
    msg('g2', 'Klingt gut!', conversationId: 'c-group', at: ago(290)),
  ];
  return FakeChatRepository(
    conversations: [
      directChat(
        unread: 1,
        last: LastMessage(
          type: MessageType.text,
          preview: carlaMsgs.last.body,
          createdAt: carlaMsgs.last.createdAt,
          senderName: 'Carla',
        ),
      ),
      groupChat(
        last: LastMessage(
          type: MessageType.text,
          preview: groupMsgs.last.body,
          createdAt: groupMsgs.last.createdAt,
          senderName: 'Carla',
        ),
      ),
      giftChat(),
    ],
    messages: {'c-carla': carlaMsgs, 'c-group': groupMsgs},
  );
}
