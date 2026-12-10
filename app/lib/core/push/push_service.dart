import 'dart:async';
import 'dart:io';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../features/auth/data/auth_repository.dart';
import '../config/env.dart';
import '../errors/app_failure.dart';
import '../router/app_router.dart';
import '../supabase/supabase_providers.dart';

part 'push_service.g.dart';

/// Push-Benachrichtigungen. Ohne Firebase-Werte (siehe `.env.example`) läuft
/// ein Mock: keine Pushes, die App funktioniert sonst normal.
abstract interface class PushService {
  /// Startet und fragt nach Erlaubnis; false = keine Pushes.
  /// Geräte-Tokens kommen danach über [tokens] (auch bei Erneuerung).
  Future<bool> start();
  Stream<String> get tokens;

  /// Ziele aus angetippten Benachrichtigungen (auch beim Kaltstart).
  Stream<String> get openedRoutes;
  String get platform;
}

class MockPushService implements PushService {
  @override
  Future<bool> start() async {
    debugPrint('[push] Firebase nicht konfiguriert – Mock ohne Pushes');
    return false;
  }

  @override
  Stream<String> get tokens => const Stream.empty();

  @override
  Stream<String> get openedRoutes => const Stream.empty();

  @override
  String get platform => 'android';
}

class FirebasePushService implements PushService {
  final _routes = StreamController<String>.broadcast();
  var _started = false;

  @override
  String get platform => Platform.isIOS ? 'ios' : 'android';

  @override
  Future<bool> start() async {
    if (!_started) {
      _started = true;
      await Firebase.initializeApp(options: PushEnv.options);
      FirebaseMessaging.onMessageOpenedApp.listen(_open);
      final initial = await FirebaseMessaging.instance.getInitialMessage();
      if (initial != null) scheduleMicrotask(() => _open(initial));
    }
    final settings = await FirebaseMessaging.instance.requestPermission();
    if (settings.authorizationStatus == AuthorizationStatus.denied) {
      return false;
    }
    await FirebaseMessaging.instance.register();
    return true;
  }

  void _open(RemoteMessage message) {
    final route = message.data['route'];
    if (route is String && route.startsWith('/')) _routes.add(route);
  }

  @override
  Stream<String> get tokens => FirebaseMessaging.instance.onRegistered;

  @override
  Stream<String> get openedRoutes => _routes.stream;
}

@Riverpod(keepAlive: true)
PushService pushService(Ref ref) =>
    PushEnv.enabled ? FirebasePushService() : MockPushService();

/// Gerät beim Backend an- und abmelden.
abstract interface class PushTokenRepository {
  Future<void> register(String token, String platform);
  Future<void> unregister(String token);
}

class SupabasePushTokenRepository implements PushTokenRepository {
  SupabasePushTokenRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<void> register(String token, String platform) => guard(
    () => _client.rpc<void>(
      'register_push_token',
      params: {'p_token': token, 'p_platform': platform},
    ),
  );

  @override
  Future<void> unregister(String token) => guard(
    () =>
        _client.rpc<void>('unregister_push_token', params: {'p_token': token}),
  );
}

@Riverpod(keepAlive: true)
PushTokenRepository pushTokenRepository(Ref ref) =>
    SupabasePushTokenRepository(ref.watch(supabaseClientProvider));

/// Meldet das Gerät nach dem Login an und öffnet angetippte Ziele.
@Riverpod(keepAlive: true)
class PushRegistration extends _$PushRegistration {
  StreamSubscription<String>? _refresh;
  StreamSubscription<String>? _routes;

  @override
  String? build() {
    final signedIn = ref.watch(isSignedInProvider);
    final service = ref.watch(pushServiceProvider);
    ref.onDispose(() {
      _refresh?.cancel();
      _routes?.cancel();
    });
    _routes = service.openedRoutes.listen(
      (route) => ref.read(appRouterProvider).push(route),
    );
    if (signedIn) unawaited(_register(service));
    return null;
  }

  Future<void> _register(PushService service) async {
    _refresh = service.tokens.listen((token) async {
      try {
        await ref
            .read(pushTokenRepositoryProvider)
            .register(token, service.platform);
        if (ref.mounted) state = token;
      } catch (e) {
        debugPrint('[push] Gerät nicht angemeldet: $e');
      }
    });
    try {
      await service.start();
    } catch (e) {
      debugPrint('[push] Start fehlgeschlagen: $e');
    }
  }

  /// Vor dem Abmelden: Gerät soll keine Pushes des Kontos mehr bekommen.
  Future<void> unregister() async {
    final token = state;
    if (token == null) return;
    try {
      await ref.read(pushTokenRepositoryProvider).unregister(token);
    } catch (_) {}
  }
}
