import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wishlo/core/theme/wishlo_theme.dart';

import 'support/fakes.dart';

void main() {
  testWidgets('angemeldet und fertig onboardet: startet im Feed (Deutsch)', (
    tester,
  ) async {
    await pumpWishlo(tester);

    expect(find.text('Für dich'), findsOneWidget);
    expect(find.text('Freunde'), findsOneWidget);
    expect(find.text('Entdecken'), findsOneWidget);
  });

  testWidgets('Navigation wechselt zum Profil', (tester) async {
    await pumpWishlo(tester);

    await tester.tap(find.text('Profil'));
    await tester.pumpAndSettle();

    expect(find.text('Anna'), findsOneWidget);
    expect(find.text('@anna'), findsOneWidget);
  });

  testWidgets('Englisch ist vorbereitet', (tester) async {
    await pumpWishlo(tester, locale: const Locale('en'));

    expect(find.text('For you'), findsOneWidget);
    expect(find.text('Discover'), findsOneWidget);
  });

  testWidgets('Theme enthält die Wishlo-Tokens', (tester) async {
    await pumpWishlo(tester);

    final context = tester.element(find.byType(Scaffold).first);
    expect(Theme.of(context).extension<WishloTheme>(), isNotNull);
  });

  testWidgets('Abmelden führt zurück zum Login', (tester) async {
    await pumpWishlo(tester);

    await tester.tap(find.byKey(const Key('nav-profile')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('open-settings')));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const Key('sign-out')),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.ensureVisible(find.byKey(const Key('sign-out')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('sign-out')));
    await tester.pumpAndSettle();

    expect(find.text('Willkommen bei Wishlo'), findsOneWidget);
  });
}
