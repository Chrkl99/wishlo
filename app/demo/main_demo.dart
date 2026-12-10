// Demo-Version der App ohne Backend: alle Daten liegen im Speicher.
// Bauen: flutter build web -t demo/main_demo.dart
// ignore_for_file: invalid_use_of_visible_for_testing_member
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wishlo/app.dart';
import 'package:wishlo/core/analytics/analytics.dart';
import 'package:wishlo/core/storage/preferences.dart';
import 'package:wishlo/features/auth/data/auth_repository.dart';
import 'package:wishlo/features/chat/data/chat_media_picker.dart';
import 'package:wishlo/features/chat/data/chat_repository.dart';
import 'package:wishlo/features/chat/domain/chat.dart';
import 'package:wishlo/features/feed/data/comments_repository.dart';
import 'package:wishlo/features/feed/data/feed_repository.dart';
import 'package:wishlo/features/feed/domain/comment.dart';
import 'package:wishlo/features/feed/domain/playback.dart';
import 'package:wishlo/features/feed/presentation/video/feed_video.dart';
import 'package:wishlo/features/gift_group/data/gift_group_repository.dart';
import 'package:wishlo/features/gift_group/data/receipt_picker.dart';
import 'package:wishlo/features/gift_group/domain/gift_group.dart';
import 'package:wishlo/features/payments/data/payments_repository.dart';
import 'package:wishlo/features/prices/data/prices_repository.dart';
import 'package:wishlo/features/prices/domain/offer.dart';
import 'package:wishlo/features/profile/data/friends_repository.dart';
import 'package:wishlo/features/profile/data/profile_repository.dart';
import 'package:wishlo/features/search/data/search_repository.dart';
import 'package:wishlo/features/settings/data/account_repository.dart';
import 'package:wishlo/features/settings/data/export_sharer.dart';
import 'package:wishlo/features/upload/data/media_picker.dart';
import 'package:wishlo/features/upload/data/upload_repository.dart';
import 'package:wishlo/features/upload/domain/upload_product.dart';
import 'package:wishlo/features/wishlist/data/wishlist_repository.dart';

import '../test/support/account_fakes.dart';
import '../test/support/chat_fakes.dart';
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
          FakeUploadRepository(
            catalog: [
              for (final p in catalog)
                UploadProduct(
                  id: p.id,
                  title: p.title,
                  brand: p.brand,
                  categorySlug: p.category,
                  priceFromCents: p.price,
                ),
            ],
          ),
        ),
        mediaPickerProvider.overrideWithValue(FakeMediaPicker()),
        wishlistRepositoryProvider.overrideWithValue(world.wishes),
        pricesRepositoryProvider.overrideWithValue(_prices()),
        linkOpenerProvider.overrideWithValue(_openDemoShop),
        giftGroupRepositoryProvider.overrideWithValue(_groups()),
        paymentsRepositoryProvider.overrideWithValue(FakePaymentsRepository()),
        receiptPickerProvider.overrideWithValue(FakeReceiptPicker()),
        chatRepositoryProvider.overrideWithValue(_chats()),
        chatMediaPickerProvider.overrideWithValue(FakeChatMediaPicker()),
        accountRepositoryProvider.overrideWithValue(FakeAccountRepository()),
        exportSharerProvider.overrideWithValue(FakeExportSharer().call),
        analyticsSinkProvider.overrideWithValue(MockAnalytics()),
        searchRepositoryProvider.overrideWithValue(
          DemoSearchRepository(world, feed),
        ),
      ],
      child: Stack(
        textDirection: TextDirection.ltr,
        children: [
          const WishloApp(locale: Locale('de')),
          ValueListenableBuilder(
            valueListenable: _demoShop,
            builder: (_, uri, _) => uri == null
                ? const SizedBox.shrink()
                : Positioned.fill(child: _DemoShop(uri: uri)),
          ),
        ],
      ),
    ),
  );
}

/// Shop-Link der Demo: statt eines echten Shops eine Beispielseite über der
/// App (in der echten App öffnet sich der Shop im In-App-Browser).
final _demoShop = ValueNotifier<Uri?>(null);

Future<bool> _openDemoShop(Uri uri) async {
  _demoShop.value = uri;
  return true;
}

class _DemoShop extends StatelessWidget {
  const _DemoShop({required this.uri});

  final Uri uri;

  @override
  Widget build(BuildContext context) {
    // Link: https://shop.example/<shop>/<produkt>?cents=<preis>
    final parts = uri.pathSegments;
    final shop = Uri.decodeComponent(parts.isNotEmpty ? parts[0] : 'Shop');
    final p = catalog.where((c) => c.id == (parts.length > 1 ? parts[1] : ''));
    final cents = int.tryParse(uri.queryParameters['cents'] ?? '') ?? 0;
    final price = '${(cents / 100).toStringAsFixed(2).replaceAll('.', ',')} €';
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: Colors.blueGrey),
      home: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            tooltip: 'Zurück zu Wishlo',
            icon: const Icon(Icons.close),
            onPressed: () => _demoShop.value = null,
          ),
          title: Text(shop),
          bottom: const PreferredSize(
            preferredSize: Size.fromHeight(20),
            child: Text(
              'Demo – hier öffnet sich der echte Shop in der App',
              style: TextStyle(fontSize: 12),
            ),
          ),
        ),
        body: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            AspectRatio(
              aspectRatio: 1.4,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: Colors.blueGrey.shade50,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Icon(Icons.shopping_bag_outlined, size: 72),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              p.isEmpty ? 'Produkt' : p.first.title,
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            if (p.isNotEmpty) Text(p.first.brand),
            const SizedBox(height: 8),
            Text(
              price,
              style: Theme.of(context).textTheme.headlineMedium
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: null,
              icon: const Icon(Icons.add_shopping_cart),
              label: const Text('In den Warenkorb'),
            ),
            const SizedBox(height: 12),
            OutlinedButton(
              key: const Key('demo-shop-close'),
              onPressed: () => _demoShop.value = null,
              child: const Text('Zurück zu Wishlo'),
            ),
          ],
        ),
      ),
    );
  }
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
      links[o.id] =
          'https://shop.example/${Uri.encodeComponent(o.merchant)}/${p.id}?cents=${o.totalCents}';
    }
  }
  return FakePricesRepository(byProduct: byProduct, links: links);
}

FakeGiftGroupRepository _groups() {
  final t = targetFor(12994);
  final share = (t.target / 3).ceil();
  return _DemoGroupRepository(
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

/// Wie der Fake, aber neue Gruppen bekommen Empfänger und Geschenk aus der
/// Vormerkung (`earmark:<produkt>:<person>`) und eine eigene Id.
class _DemoGroupRepository extends FakeGiftGroupRepository {
  _DemoGroupRepository({super.groups});

  var _n = 0;

  @override
  Future<String> start(StartGroupInput input) async {
    await super.start(input);
    final parts = (input.itemId ?? '').split(':');
    final productId = parts.length == 3 ? parts[1] : 'prod-1';
    final recipientId =
        input.recipientProfileId ?? (parts.length == 3 ? parts[2] : 'p-david');
    final p = catalog.where((c) => c.id == productId).firstOrNull;
    final title = input.title ?? p?.title ?? 'Geschenk';
    final t = targetFor(input.giftCents + input.bufferCents);
    final id = 'g-new-${++_n}';
    byId
      ..remove('g-new')
      ..[id] = giftGroup(
        id: id,
        title: title,
        giftCents: input.giftCents,
        bufferCents: input.bufferCents,
        deadline: input.deadline,
        recipientId: recipientId,
        recipientName: person(recipientId)?.name ?? 'David',
        productId: productId,
        productTitle: p?.title ?? title,
        members: [
          member('m-anna', 'Anna', share: t.target, me: true, organizer: true),
        ],
      );
    return id;
  }
}
