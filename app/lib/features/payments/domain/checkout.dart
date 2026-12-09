import '../../gift_group/domain/gift_group.dart';

/// Stripe-Checkout für meinen Anteil: Anteil und Gebühr getrennt.
class CheckoutSession {
  const CheckoutSession({
    required this.url,
    required this.amountCents,
    required this.feeCents,
    required this.totalCents,
    this.currency = 'EUR',
  });

  final Uri url;
  final int amountCents;
  final int feeCents;
  final int totalCents;
  final String currency;

  factory CheckoutSession.fromJson(Map<String, dynamic> j) => CheckoutSession(
    url: Uri.parse(j['url'] as String),
    amountCents: j['amount_cents'] as int,
    feeCents: j['fee_cents'] as int,
    totalCents: j['total_cents'] as int,
    currency: j['currency'] as String? ?? 'EUR',
  );
}

/// Auszahlungskonto: geprüft, oder Link zur Identitätsprüfung bei Stripe.
class PayoutOnboarding {
  const PayoutOnboarding({required this.status, this.url});

  final PayoutAccountStatus status;
  final Uri? url;

  factory PayoutOnboarding.fromJson(Map<String, dynamic> j) => PayoutOnboarding(
    status: PayoutAccountStatus.fromDb(j['status'] as String?),
    url: j['url'] == null ? null : Uri.parse(j['url'] as String),
  );
}

/// Gesamtbetrag einer Zahlungsart für die Anzeige vor dem Bezahlen.
int totalWithFee(int shareCents, MethodFee fee) =>
    shareCents + (fee.feeCents ?? 0);
