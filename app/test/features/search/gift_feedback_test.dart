import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wishlo/core/router/app_routes.dart';
import 'package:wishlo/features/profile/domain/profile.dart';
import 'package:wishlo/features/search/domain/search_models.dart';

import '../../support/fakes.dart';
import '../../support/search_fakes.dart';

void main() {
  testWidgets('Idee zeigt Abgleich mit Grund; verschenkt -> wie kam es an?', (
    tester,
  ) async {
    final search = FakeSearchRepository(
      earmarks: [
        const MyEarmark(
          id: 'e1',
          productId: 'prod-7',
          productTitle: 'Brettspiel',
          forProfileId: 'c-mama',
          forName: 'Mama',
        ),
      ],
      fits: {
        'c-mama': const GiftFit(
          verdict: FitVerdict.unlikely,
          name: 'Mama',
          reasons: [FitReason(code: 'similar_people_unhappy', count: 2)],
        ),
      },
    )..managedIds.add('c-mama');
    await pumpWishlo(tester, search: search);
    GoRouter.of(tester.element(find.byType(Scaffold).first))
        .push(AppRoutes.earmarks);
    await tester.pumpAndSettle();

    expect(
      find.text(
        'Passt eher nicht zu Mama · 2 Leuten mit gleichem Steckbrief hat es '
        'nicht gefallen',
      ),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const Key('earmark-menu-e1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('earmark-given-e1')));
    await tester.pumpAndSettle();

    expect(find.text('Wie kam Brettspiel bei Mama an?'), findsOneWidget);
    await tester.tap(find.byKey(const Key('star-2')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('satisfaction-save')));
    await tester.pumpAndSettle();

    expect(search.earmarks, isEmpty);
    expect(search.answers.single.$2, Satisfaction.two);
    expect(find.text('Danke! Das fließt in Empfehlungen ein.'), findsOneWidget);
  });

  testWidgets('Beschenkte mit App: Karte im eigenen Profil', (tester) async {
    final search = FakeSearchRepository();
    search.feedback.add(
      const GiftFeedbackRequest(
        id: 'fb1',
        productId: 'prod-3',
        productTitle: 'Rucksack',
        recipientProfileId: 'p-anna',
        recipientName: 'Anna',
        isMe: true,
        giverName: 'Carla',
      ),
    );
    await pumpWishlo(tester, search: search);
    await tester.tap(find.text('Profil'));
    await tester.pumpAndSettle();

    expect(find.text('Wie gefällt dir Rucksack?'), findsOneWidget);
    expect(find.text('Geschenk von Carla'), findsOneWidget);
    expect(find.text('Lieber nicht bewerten'), findsOneWidget);
    expect(find.text('Nicht bekommen'), findsNothing);
    await tester.tap(find.byKey(const Key('gift-feedback-rate-fb1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('star-5')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('satisfaction-save')));
    await tester.pumpAndSettle();

    expect(search.answers.single.$2, Satisfaction.five);
    expect(find.text('Wie gefällt dir Rucksack?'), findsNothing);
  });

  testWidgets('Gruppengeschenk fürs Kind: Eltern werden gefragt', (
    tester,
  ) async {
    final search = FakeSearchRepository();
    search.feedback.add(
      const GiftFeedbackRequest(
        id: 'fb2',
        productId: 'prod-5',
        productTitle: 'Fernglas',
        recipientProfileId: 'p-ben',
        recipientName: 'Ben',
        giverName: 'David',
        fromGroup: true,
      ),
    );
    await pumpWishlo(
      tester,
      search: search,
      profiles: FakeProfileRepository(
        MyProfiles(main: mainProfile(), children: [childProfile()]),
      ),
    );
    await tester.tap(find.text('Profil'));
    await tester.pumpAndSettle();

    expect(find.text('Wie kam Fernglas bei Ben an?'), findsOneWidget);
    expect(find.text('Weiß ich nicht'), findsOneWidget);
    expect(
      find.text('Gemeinsames Geschenk, organisiert von David'),
      findsOneWidget,
    );
  });
}
