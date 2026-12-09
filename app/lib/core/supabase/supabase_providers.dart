import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../errors/app_failure.dart';

part 'supabase_providers.g.dart';

/// Zentraler Zugriff auf den Supabase-Client. Repositories bekommen ihn
/// ausschließlich über diesen Provider (in Tests überschreibbar).
@Riverpod(keepAlive: true)
SupabaseClient supabaseClient(Ref ref) {
  try {
    return Supabase.instance.client;
  } on AssertionError {
    throw const AppFailure.notConfigured();
  }
}

/// Aktuelle Sitzung als Stream (Login/Logout). Grundlage für den Auth-Redirect
/// im Router ab Meilenstein 2.
@Riverpod(keepAlive: true)
Stream<AuthState> authStateChanges(Ref ref) {
  return ref.watch(supabaseClientProvider).auth.onAuthStateChange;
}
