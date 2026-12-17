import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../supabase/supabase_providers.dart';

part 'consent_sync.g.dart';

/// Überträgt die Analyse-Einwilligung an den Server (Stand am Konto und
/// Protokoll als Nachweis). Der Server schreibt persönliche Verhaltensdaten nur,
/// wenn sie dort vorliegt; ein Widerruf löscht die persönliche Sehhistorie.
typedef ConsentSync = Future<void> Function(bool granted);

@Riverpod(keepAlive: true)
ConsentSync consentSync(Ref ref) => (granted) async {
  await ref
      .read(supabaseClientProvider)
      .rpc<dynamic>('set_analytics_consent', params: {'p_granted': granted});
};
