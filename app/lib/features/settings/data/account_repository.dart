import 'dart:convert';

import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/supabase/supabase_providers.dart';
import '../domain/account.dart';

part 'account_repository.g.dart';

/// Konto löschen, Datenexport, Moderationshinweise.
abstract interface class AccountRepository {
  /// E-Mail des Kontos (für die erneute Anmeldung per Code).
  String? get email;
  Future<List<DeletionBlocker>> deletionBlockers();
  Future<DeletionResult> deleteAccount();

  /// Alle eigenen Daten als formatiertes JSON.
  Future<String> exportData();
  Future<List<ModerationNotice>> moderationNotices();
  Future<void> appeal(String actionId, String text);

  /// Eigene Meldungen der letzten 12 Monate mit Bearbeitungsstand.
  Future<List<MyReport>> myReports();
}

class SupabaseAccountRepository implements AccountRepository {
  SupabaseAccountRepository(this._client);

  final SupabaseClient _client;

  @override
  String? get email => _client.auth.currentUser?.email;

  @override
  Future<List<DeletionBlocker>> deletionBlockers() => guard(() async {
    final res = await _client.rpc<List<dynamic>>(
      'get_account_deletion_blockers',
    );
    return res
        .map((e) => DeletionBlocker.fromJson(e as Map<String, dynamic>))
        .toList();
  });

  @override
  Future<DeletionResult> deleteAccount() async {
    try {
      await _client.functions.invoke('delete-account');
    } on FunctionException catch (e) {
      final details = e.details is Map ? e.details as Map : const {};
      if (e.status == 401 && details['code'] == 'reauth_required') {
        return const ReauthRequired();
      }
      if (e.status == 409 && details['hint'] == 'blocked') {
        return DeletionBlocked([
          for (final b in details['blockers'] as List? ?? const [])
            DeletionBlocker.fromJson(Map<String, dynamic>.from(b as Map)),
        ]);
      }
      throw AppFailure.from(e);
    } catch (e) {
      throw AppFailure.from(e);
    }
    // Sitzung ist serverseitig weg; lokal abmelden
    try {
      await _client.auth.signOut(scope: SignOutScope.local);
    } catch (_) {}
    return const AccountDeleted();
  }

  @override
  Future<String> exportData() => guard(() async {
    final data = await _client.rpc<Map<String, dynamic>>('export_my_data');
    return const JsonEncoder.withIndent('  ').convert(data);
  });

  @override
  Future<List<ModerationNotice>> moderationNotices() => guard(() async {
    final res = await _client.rpc<List<dynamic>>('get_my_moderation_actions');
    return res
        .map((e) => ModerationNotice.fromJson(e as Map<String, dynamic>))
        .toList();
  });

  @override
  Future<void> appeal(String actionId, String text) => guard(
    () => _client.rpc<void>(
      'appeal_moderation_action',
      params: {'p_action_id': actionId, 'p_text': text.trim()},
    ),
  );

  @override
  Future<List<MyReport>> myReports() => guard(() async {
    final res = await _client.rpc<List<dynamic>>('get_my_reports');
    return res
        .map((e) => MyReport.fromJson(e as Map<String, dynamic>))
        .toList();
  });
}

@Riverpod(keepAlive: true)
AccountRepository accountRepository(Ref ref) =>
    SupabaseAccountRepository(ref.watch(supabaseClientProvider));
