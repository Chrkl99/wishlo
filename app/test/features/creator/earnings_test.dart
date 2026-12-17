import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wishlo/features/creator/domain/creator_earnings.dart';
import 'package:wishlo/features/upload/domain/shop_link.dart';

import '../../support/creator_fakes.dart';
import '../../support/fakes.dart';
import '../../support/group_fakes.dart';
import '../../support/prices_fakes.dart';

Future<void> openEarnings(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('nav-profile')));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const Key('open-settings')));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const Key('creator-earnings')));
  await tester.pumpAndSettle();
}

Future<void> reveal(WidgetTester tester, String key) async {
  await tester.scrollUntilVisible(
    find.byKey(Key(key)),
    200,
    scrollable: find.byType(Scrollable).last,
  );
  await tester.pumpAndSettle();
}

void main() {
  test('Einnahmen aus dem Backend lesen', () {
    final e = CreatorEarnings.fromJson({
      'commission_bp': 7000,
      'min_payout_cents': 2500,
      'return_days': 30,
      'payout_account': 'verified',
      'totals': {
        'clicks': 3,
        'purchases': 2,
        'open_cents': 0,
        'confirmed_cents': 2940,
        'payable_cents': 2100,
        'paid_cents': 0,
      },
      'videos': [
        {
          'video_id': 'v1',
          'kind': 'sponsored',
          'caption': null,
          'product_title': 'Waffeleisen',
          'clicks': 1,
          'purchases': 0,
          'open_cents': 0,
          'confirmed_cents': 0,
        },
      ],
      'payouts': [
        {'month': '2026-11-01', 'amount_cents': 2800, 'status': 'paid'},
      ],
    });
    expect(e.payoutReady, isTrue);
    expect(e.totals.payableCents, 2100);
    expect(e.videos.single.kind, VideoKind.sponsored);
    expect(e.videos.single.title, 'Waffeleisen');
    expect(e.payouts.single.month, DateTime(2026, 11));
  });

  testWidgets('Dashboard: Summen, je Video, Regeln, Amazon-Hinweis', (
    tester,
  ) async {
    final creator = FakeCreatorRepository();
    await pumpWishlo(tester, creator: creator);
    await openEarnings(tester);

    expect(find.text('Deine Einnahmen'), findsOneWidget);
    expect(find.textContaining('70 % der Provision'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const Key('earnings-payable')),
        matching: find.textContaining(RegExp(r'^21,00.€$')),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(const Key('earnings-open')),
        matching: find.textContaining(RegExp(r'^8,40.€$')),
      ),
      findsOneWidget,
    );
    expect(find.textContaining('Rückgabefrist (30 Tage)'), findsOneWidget);

    await reveal(tester, 'earnings-amazon-note');
    expect(find.textContaining('Amazon-Links'), findsOneWidget);

    await reveal(tester, 'earnings-video-v-waffel');
    expect(
      find.text(
        '80 Klicks · 4 Käufe\noffen 8,40 € · bestätigt 29,40 €'.replaceAll(
          ' €',
          ' €',
        ),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(const Key('earnings-video-v-waffel')),
        matching: find.text('Gesponsert'),
      ),
      findsOneWidget,
    );

    await reveal(tester, 'earnings-payout-2026-11');
    expect(find.text('überwiesen'), findsOneWidget);
  });

  testWidgets('Ohne Auszahlungskonto: einrichten öffnet Stripe', (
    tester,
  ) async {
    final links = FakeLinkOpener();
    final creator = FakeCreatorRepository();
    await pumpWishlo(
      tester,
      creator: creator,
      payments: FakePaymentsRepository(),
      links: links,
    );
    await openEarnings(tester);
    await reveal(tester, 'earnings-account-setup');
    expect(find.textContaining('Stripe'), findsWidgets);

    await tester.tap(find.byKey(const Key('earnings-account-setup')));
    await tester.pumpAndSettle();
    expect(links.uris.single.toString(), 'https://connect.stripe.test/onboard');
    expect(creator.earningsLoads, 2, reason: 'nach dem Einrichten neu geladen');
  });
}
