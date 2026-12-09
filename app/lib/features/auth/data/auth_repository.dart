import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/config/env.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/supabase/supabase_providers.dart';

part 'auth_repository.g.dart';

abstract interface class AuthRepository {
  /// Feuert bei jedem Login/Logout/Token-Wechsel.
  Stream<void> get changes;
  bool get isSignedIn;

  bool get appleAvailable;
  bool get googleAvailable;

  /// Schickt einen 6-stelligen Code per E-Mail (legt neue Konten automatisch an).
  Future<void> sendEmailCode(String email);
  Future<void> verifyEmailCode({required String email, required String code});
  Future<void> signInWithApple();
  Future<void> signInWithGoogle();
  Future<void> signOut();
}

class SupabaseAuthRepository implements AuthRepository {
  SupabaseAuthRepository(this._client);

  final SupabaseClient _client;

  GoTrueClient get _auth => _client.auth;

  @override
  Stream<void> get changes => _auth.onAuthStateChange.map((_) {});

  @override
  bool get isSignedIn => _auth.currentSession != null;

  @override
  bool get appleAvailable => Env.appleSignInEnabled;

  @override
  bool get googleAvailable => Env.googleSignInEnabled;

  @override
  Future<void> sendEmailCode(String email) => guard(
    () => _auth.signInWithOtp(email: email.trim(), shouldCreateUser: true),
  );

  @override
  Future<void> verifyEmailCode({required String email, required String code}) =>
      guard(
        () => _auth.verifyOTP(
          email: email.trim(),
          token: code.trim(),
          type: OtpType.email,
        ),
      );

  @override
  Future<void> signInWithApple() => guard(() async {
    if (!appleAvailable) throw const AppFailure.notConfigured();
    final rawNonce = _randomNonce();
    try {
      final credential = await SignInWithApple.getAppleIDCredential(
        scopes: [
          AppleIDAuthorizationScopes.email,
          AppleIDAuthorizationScopes.fullName,
        ],
        nonce: sha256.convert(utf8.encode(rawNonce)).toString(),
      );
      final idToken = credential.identityToken;
      if (idToken == null) throw const AppFailure.notSignedIn();
      await _auth.signInWithIdToken(
        provider: OAuthProvider.apple,
        idToken: idToken,
        nonce: rawNonce,
      );
    } on SignInWithAppleAuthorizationException catch (e) {
      if (e.code == AuthorizationErrorCode.canceled) {
        throw const AppFailure.cancelled();
      }
      rethrow;
    }
  });

  @override
  Future<void> signInWithGoogle() => guard(() async {
    if (!googleAvailable) throw const AppFailure.notConfigured();
    final google = GoogleSignIn.instance;
    await google.initialize(
      clientId: Env.googleIosClientId.isEmpty ? null : Env.googleIosClientId,
      serverClientId: Env.googleWebClientId,
    );
    try {
      final account = await google.authenticate();
      final idToken = account.authentication.idToken;
      if (idToken == null) throw const AppFailure.notSignedIn();
      await _auth.signInWithIdToken(
        provider: OAuthProvider.google,
        idToken: idToken,
      );
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) {
        throw const AppFailure.cancelled();
      }
      rethrow;
    }
  });

  @override
  Future<void> signOut() => guard(() => _auth.signOut());

  static String _randomNonce([int length = 32]) {
    const chars =
        '0123456789ABCDEFGHIJKLMNOPQRSTUVXYZabcdefghijklmnopqrstuvwxyz-._';
    final random = Random.secure();
    return List.generate(
      length,
      (_) => chars[random.nextInt(chars.length)],
    ).join();
  }
}

@Riverpod(keepAlive: true)
AuthRepository authRepository(Ref ref) =>
    SupabaseAuthRepository(ref.watch(supabaseClientProvider));

/// Ist gerade jemand angemeldet? Aktualisiert sich bei Login/Logout.
@Riverpod(keepAlive: true)
bool isSignedIn(Ref ref) {
  final repo = ref.watch(authRepositoryProvider);
  final current = repo.isSignedIn;
  final sub = repo.changes.listen((_) {
    if (repo.isSignedIn != current) ref.invalidateSelf();
  });
  ref.onDispose(sub.cancel);
  return current;
}
