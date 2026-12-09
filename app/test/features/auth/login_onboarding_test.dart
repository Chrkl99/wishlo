import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wishlo/features/profile/domain/birthday.dart';
import 'package:wishlo/features/profile/domain/profile.dart';

import '../../support/fakes.dart';

void main() {
  testWidgets(
    'Ohne Anmeldung erscheint der Login; Apple/Google noch nicht verfügbar',
    (tester) async {
      await pumpWishlo(tester, auth: FakeAuthRepository());

      expect(find.text('Willkommen bei Wishlo'), findsOneWidget);
      expect(find.textContaining('Noch nicht verfügbar'), findsNWidgets(2));
    },
  );

  testWidgets('Ungültige E-Mail wird abgelehnt', (tester) async {
    final auth = FakeAuthRepository();
    await pumpWishlo(tester, auth: auth);

    await tester.enterText(find.byKey(const Key('login-email')), 'keine-mail');
    await tester.tap(find.byKey(const Key('login-send-code')));
    await tester.pumpAndSettle();

    expect(
      find.text('Bitte gib eine gültige E-Mail-Adresse ein.'),
      findsOneWidget,
    );
    expect(auth.lastCodeSentTo, isNull);
  });

  testWidgets(
    'Login mit Code, dann Onboarding in drei Schritten bis in den Feed',
    (tester) async {
      final auth = FakeAuthRepository();
      final profiles = FakeProfileRepository(
        MyProfiles(main: mainProfile(onboarded: false, name: 'nina')),
      );
      await pumpWishlo(tester, auth: auth, profiles: profiles);

      // E-Mail -> Code
      await tester.enterText(
        find.byKey(const Key('login-email')),
        'nina@example.com',
      );
      await tester.tap(find.byKey(const Key('login-send-code')));
      await tester.pumpAndSettle();
      expect(auth.lastCodeSentTo, 'nina@example.com');
      expect(
        find.text(
          'Wir haben dir einen 6-stelligen Code an nina@example.com geschickt.',
        ),
        findsOneWidget,
      );

      // Falscher Code
      await tester.enterText(find.byKey(const Key('verify-code')), '000000');
      await tester.pumpAndSettle();
      expect(
        find.text('Der Code stimmt nicht oder ist abgelaufen.'),
        findsOneWidget,
      );

      // Richtiger Code -> Onboarding
      await tester.enterText(
        find.byKey(const Key('verify-code')),
        FakeAuthRepository.validCode,
      );
      await tester.pumpAndSettle();
      expect(find.text('Schritt 1 von 3'), findsOneWidget);

      // 1: Name (vorbelegt, wird überschrieben)
      await tester.enterText(find.byKey(const Key('onboarding-name')), 'Nina');
      await tester.tap(find.byKey(const Key('onboarding-next')));
      await tester.pumpAndSettle();

      // 2: Geburtstag ohne Jahr
      expect(find.text('Wann hast du Geburtstag?'), findsOneWidget);
      await pickDropdown(tester, const Key('birthday-day'), '14');
      await pickDropdown(tester, const Key('birthday-month'), 'Februar');
      await tester.tap(find.byKey(const Key('onboarding-next')));
      await tester.pumpAndSettle();

      // 3: Interessen – erst ab 3 geht es weiter, mehr als 5 geht nicht
      expect(find.text('Was magst du?'), findsOneWidget);
      final next = find.byKey(const Key('onboarding-next'));
      for (final slug in ['tech', 'books']) {
        await tester.tap(find.byKey(Key('interest-$slug')));
        await tester.pump();
      }
      await tester.pumpAndSettle();
      expect(tester.widget<FilledButton>(next).onPressed, isNull);
      for (final slug in ['toys', 'music', 'home', 'kitchen']) {
        await tester.tap(find.byKey(Key('interest-$slug')));
        await tester.pump();
      }
      await tester.pumpAndSettle();
      expect(find.text('5 von 5 gewählt'), findsOneWidget);

      await tester.tap(next);
      await tester.pumpAndSettle();

      // Im Feed angekommen, Daten gespeichert
      expect(find.text('Für dich'), findsOneWidget);
      expect(profiles.profiles.main.name, 'Nina');
      expect(
        profiles.profiles.main.birthday,
        const Birthday(day: 14, month: 2),
      );
      expect(profiles.interests['p-anna'], hasLength(5));
    },
  );
}
