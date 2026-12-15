// Monatliche Creator-Auszahlung: das Backend legt die Auszahlungen an (nur
// bestätigte Provision nach der Rückgabefrist, ab Mindestbetrag, verifiziertes
// Express-Konto), hier wird per Stripe-Transfer überwiesen.
import type { StripeApi } from "../_shared/stripe.ts";

export interface PreparedPayout {
  payout_id: string;
  creator_profile_id: string;
  amount_cents: number;
  currency: string;
  stripe_account_id: string;
}

export interface PayoutDeps {
  prepare(): Promise<PreparedPayout[]>;
  complete(id: string, transferId: string | null, ok: boolean, error: string | null): Promise<void>;
  stripe: StripeApi;
  /** Ohne Stripe-Schlüssel nur mit ausdrücklicher Erlaubnis (lokal) "auszahlen". */
  allowMock: boolean;
}

export interface PayoutSummary {
  skipped: "stripe_not_configured" | null;
  paid: number;
  failed: number;
  amountCents: number;
}

export async function runCreatorPayouts(deps: PayoutDeps): Promise<PayoutSummary> {
  const summary: PayoutSummary = { skipped: null, paid: 0, failed: 0, amountCents: 0 };
  // Sicherung: ohne echten Stripe-Zugang nie eine Auszahlung als erledigt markieren
  if (deps.stripe.mode === "mock" && !deps.allowMock) {
    return { ...summary, skipped: "stripe_not_configured" };
  }
  for (const p of await deps.prepare()) {
    try {
      const transfer = await deps.stripe.createTransfer({
        amountCents: p.amount_cents,
        currency: p.currency,
        destination: p.stripe_account_id,
        groupId: `creator-payout-${p.payout_id}`,
        idempotencyKey: `creator-payout-${p.payout_id}`,
        metadata: { creator_payout_id: p.payout_id, creator_profile_id: p.creator_profile_id },
      });
      await deps.complete(p.payout_id, transfer.id, true, null);
      summary.paid++;
      summary.amountCents += p.amount_cents;
    } catch (e) {
      await deps.complete(p.payout_id, null, false, e instanceof Error ? e.message : String(e));
      summary.failed++;
    }
  }
  return summary;
}
