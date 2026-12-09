import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/supabase/supabase_providers.dart';
import '../../gift_group/domain/gift_group.dart';
import '../domain/checkout.dart';

part 'payments_repository.g.dart';

/// Geld bewegt nur das Backend (Edge Functions + Stripe). Die App startet den
/// Checkout, richtet das Auszahlungskonto ein und stößt die Auszahlung an.
abstract interface class PaymentsRepository {
  Future<CheckoutSession> checkout(String groupId, PayMethod method);
  Future<PayoutOnboarding> connectPayoutAccount();
  Future<void> payout(String groupId, {required bool keepBuffer});
}

class SupabasePaymentsRepository implements PaymentsRepository {
  SupabasePaymentsRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<CheckoutSession> checkout(String groupId, PayMethod method) =>
      guard(() async {
        final res = await _client.functions.invoke(
          'payments',
          body: {
            'action': 'checkout',
            'group_id': groupId,
            'method': method.dbValue,
          },
        );
        return CheckoutSession.fromJson(
          (res.data as Map).cast<String, dynamic>(),
        );
      });

  @override
  Future<PayoutOnboarding> connectPayoutAccount() => guard(() async {
    final res = await _client.functions.invoke('connect');
    return PayoutOnboarding.fromJson((res.data as Map).cast<String, dynamic>());
  });

  @override
  Future<void> payout(String groupId, {required bool keepBuffer}) =>
      guard(() async {
        await _client.functions.invoke(
          'payouts',
          body: {'group_id': groupId, 'keep_buffer': keepBuffer},
        );
      });
}

@riverpod
PaymentsRepository paymentsRepository(Ref ref) =>
    SupabasePaymentsRepository(ref.watch(supabaseClientProvider));
