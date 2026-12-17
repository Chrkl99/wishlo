import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wishlo/features/profile/domain/profile.dart';

import '../../support/fakes.dart';

void main() {
  testWidgets('Profilwechsel ins Kinderprofil zeigt Rahmen und Hinweis', (
    tester,
  ) async {
    await pumpWishlo(
      tester,
      profiles: FakeProfileRepository(
        MyProfiles(main: mainProfile(), children: [childProfile()]),
      ),
    );
    expect(find.byKey(const Key('kid-mode-frame')), findsNothing);

    // Profil wechseln geht über das Profil (Titel "@anna ▾")
    await tester.tap(find.byKey(const Key('nav-profile')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('profile-switcher')));
    await tester.pumpAndSettle();
    expect(find.text('Für wen likst du?'), findsOneWidget);
    await tester.tap(find.byKey(const Key('switch-to-p-ben')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('kid-mode-frame')), findsOneWidget);
    expect(find.text('Du likst gerade für Ben'), findsOneWidget);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('active_profile_id'), 'p-ben');

    // Zurück zu mir
    await tester.tap(find.byKey(const Key('profile-switcher')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('switch-to-p-anna')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('kid-mode-frame')), findsNothing);
  });

  testWidgets('Aktives Kinderprofil bleibt nach Neustart erhalten', (
    tester,
  ) async {
    await pumpWishlo(
      tester,
      prefs: {'active_profile_id': 'p-ben'},
      profiles: FakeProfileRepository(
        MyProfiles(main: mainProfile(), children: [childProfile()]),
      ),
    );
    expect(find.text('Du likst gerade für Ben'), findsOneWidget);
  });

  testWidgets('Gelöschtes Kind fällt auf das Hauptprofil zurück', (
    tester,
  ) async {
    await pumpWishlo(tester, prefs: {'active_profile_id': 'p-weg'});
    expect(find.byKey(const Key('kid-mode-frame')), findsNothing);
  });
}
