import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wishlo/app.dart';
import 'package:wishlo/core/theme/wishlo_theme.dart';

Future<void> pumpApp(WidgetTester tester, Locale locale) async {
  tester.platformDispatcher.localesTestValue = [locale];
  addTearDown(tester.platformDispatcher.clearLocalesTestValue);
  await tester.pumpWidget(const ProviderScope(child: WishloApp()));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('startet auf Deutsch im Feed mit beiden Tabs', (tester) async {
    await pumpApp(tester, const Locale('de'));

    expect(find.text('Für dich'), findsOneWidget);
    expect(find.text('Freunde'), findsOneWidget);
    expect(find.text('Entdecken'), findsOneWidget);
    expect(find.text('Profil'), findsOneWidget);
  });

  testWidgets('Navigation wechselt zum Profil', (tester) async {
    await pumpApp(tester, const Locale('de'));

    await tester.tap(find.text('Profil'));
    await tester.pumpAndSettle();

    expect(
      find.text('Dein Wunschprofil entsteht aus deinen Likes.'),
      findsOneWidget,
    );
  });

  testWidgets('Englisch ist vorbereitet', (tester) async {
    await pumpApp(tester, const Locale('en'));

    expect(find.text('For you'), findsOneWidget);
    expect(find.text('Discover'), findsOneWidget);
  });

  testWidgets('Theme enthält die Wishlo-Tokens (Kindermodus-Rahmen)', (
    tester,
  ) async {
    await pumpApp(tester, const Locale('de'));

    final context = tester.element(find.byType(Scaffold).first);
    expect(Theme.of(context).extension<WishloTheme>(), isNotNull);
  });
}
