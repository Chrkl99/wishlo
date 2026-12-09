// Abläufe rund um Geld in Geschenkgruppen, ohne HTTP und Datenbank-Details
// (testbar). Rechnen tut die Datenbank; hier wird nur Stripe angesprochen.
import type { CheckoutMethod, StripeApi } from "./stripe.ts";
import { verifyStripeSignature } from "./stripe.ts";

/** Ergebnis von prepare_payment / prepare_guest_payment. */
export interface PreparedPayment {
  payment_id: string;
  group_id: string;
  invite_token: string;
  amount_cents: number;
  fee_cents: number;
  total_cents: number;
  currency: string;
  method: CheckoutMethod;
  title: string | null;
  recipient_name: string;
  email: string | null;
}

export interface CheckoutResult {
  url: string;
  session_id: string;
  amount_cents: number;
  fee_cents: number;
  total_cents: number;
  currency: string;
}

export interface CheckoutLabels {
  /** z. B. "Anteil: Fahrrad für Ben" */
  share(title: string | null, recipient: string): string;
  fee: string;
}

export const GERMAN_LABELS: CheckoutLabels = {
  share: (title, recipient) => title ? `Anteil: ${title}` : `Anteil: Geschenk für ${recipient}`,
  fee: "Servicegebühr (Zahlungsanbieter)",
};

export async function startCheckout(
  deps: {
    prepare(): Promise<PreparedPayment>;
    attach(paymentId: string, sessionId: string): Promise<void>;
    stripe: StripeApi;
    webBase: string;
    nowSeconds?: number;
    labels?: CheckoutLabels;
    sessionMinutes?: number;
  },
): Promise<CheckoutResult> {
  const p = await deps.prepare();
  const labels = deps.labels ?? GERMAN_LABELS;
  const base = deps.webBase.replace(/\/+$/, "");
  const now = deps.nowSeconds ?? Math.floor(Date.now() / 1000);
  const session = await deps.stripe.createCheckoutSession({
    paymentId: p.payment_id,
    groupId: p.group_id,
    amountCents: p.amount_cents,
    feeCents: p.fee_cents,
    currency: p.currency,
    method: p.method,
    title: labels.share(p.title, p.recipient_name),
    feeLabel: labels.fee,
    email: p.email,
    successUrl: `${base}/g/${encodeURIComponent(p.invite_token)}?paid=1`,
    cancelUrl: `${base}/g/${encodeURIComponent(p.invite_token)}?cancelled=1`,
    // Stripe verlangt 30 Minuten bis 24 Stunden
    expiresAt: now + Math.min(Math.max(deps.sessionMinutes ?? 60, 30), 24 * 60) * 60,
  });
  await deps.attach(p.payment_id, session.id);
  return {
    url: session.url,
    session_id: session.id,
    amount_cents: p.amount_cents,
    fee_cents: p.fee_cents,
    total_cents: p.total_cents,
    currency: p.currency,
  };
}

export interface RefundJob {
  refund_id: string;
  amount_cents: number;
  payment_intent: string | null;
  reason: string;
}

/** Offene Erstattungen bei Stripe auslösen. Idempotent über die Refund-ID. */
export async function processRefunds(
  deps: {
    claim(): Promise<RefundJob[]>;
    complete(refundId: string, providerRef: string | null, status: "pending" | "succeeded" | "failed"): Promise<void>;
    stripe: StripeApi;
  },
): Promise<{ succeeded: number; pending: number; failed: number }> {
  const result = { succeeded: 0, pending: 0, failed: 0 };
  for (const job of await deps.claim()) {
    if (!job.payment_intent) {
      await deps.complete(job.refund_id, null, "failed");
      result.failed++;
      continue;
    }
    try {
      const r = await deps.stripe.createRefund({
        paymentIntent: job.payment_intent,
        amountCents: job.amount_cents,
        idempotencyKey: `refund-${job.refund_id}`,
      });
      await deps.complete(job.refund_id, r.id, r.status);
      result[r.status]++;
    } catch (e) {
      console.error("refund failed", job.refund_id, e);
      // bleibt offen und wird später erneut versucht (höchstens 5 Mal)
      await deps.complete(job.refund_id, null, "failed");
      result.failed++;
    }
  }
  return result;
}

export interface PreparedPayout {
  payout_id: string;
  group_id: string;
  amount_cents: number;
  currency: string;
  stripe_account_id: string;
  surplus_cents?: number;
}

/** Topf an den Organisator überweisen, danach Überschuss erstatten. */
export async function runPayout(
  deps: {
    prepare(): Promise<PreparedPayout>;
    complete(payoutId: string, transferId: string | null, ok: boolean): Promise<void>;
    refunds(): Promise<unknown>;
    stripe: StripeApi;
  },
): Promise<{ payout_id: string; amount_cents: number; transfer_id: string }> {
  const p = await deps.prepare();
  let transferId: string;
  try {
    ({ id: transferId } = await deps.stripe.createTransfer({
      amountCents: p.amount_cents,
      currency: p.currency,
      destination: p.stripe_account_id,
      groupId: p.group_id,
      idempotencyKey: `payout-${p.payout_id}`,
    }));
  } catch (e) {
    await deps.complete(p.payout_id, null, false);
    throw e;
  }
  await deps.complete(p.payout_id, transferId, true);
  await deps.refunds();
  return { payout_id: p.payout_id, amount_cents: p.amount_cents, transfer_id: transferId };
}

export interface PayoutAccountInfo {
  account_id: string;
  status: "none" | "pending" | "verified" | "restricted";
  stripe_account_id: string | null;
  email: string | null;
  country: string;
}

/** Auszahlungskonto anlegen bzw. Link zur Identitätsprüfung holen. */
export async function onboardPayoutAccount(
  deps: {
    load(): Promise<PayoutAccountInfo>;
    save(accountId: string, stripeAccountId: string, status: string): Promise<void>;
    stripe: StripeApi;
    returnUrl: string;
    refreshUrl: string;
  },
): Promise<{ status: string; url: string | null }> {
  const info = await deps.load();
  if (info.status === "verified") return { status: "verified", url: null };
  let stripeId = info.stripe_account_id;
  if (!stripeId) {
    ({ id: stripeId } = await deps.stripe.createExpressAccount({
      email: info.email,
      country: info.country,
      accountId: info.account_id,
    }));
    // Im Mock gilt die Prüfung sofort als bestanden; echt meldet Stripe per Webhook.
    await deps.save(info.account_id, stripeId, deps.stripe.mode === "mock" ? "verified" : "pending");
    if (deps.stripe.mode === "mock") return { status: "verified", url: null };
  }
  const url = await deps.stripe.createAccountLink({
    account: stripeId,
    refreshUrl: deps.refreshUrl,
    returnUrl: deps.returnUrl,
  });
  return { status: info.status === "none" ? "pending" : info.status, url };
}

/** Webhook: Signatur prüfen, Ereignis an die Datenbank (genau einmal). */
export async function handleStripeWebhook(
  deps: {
    secret: string | undefined;
    apply(eventId: string, type: string, object: Record<string, unknown>): Promise<string>;
    nowSeconds?: number;
  },
  signature: string | null,
  body: string,
): Promise<{ status: number; body: Record<string, unknown> }> {
  if (!deps.secret) return { status: 503, body: { error: "not_configured" } };
  if (!(await verifyStripeSignature(signature, body, deps.secret, deps.nowSeconds))) {
    return { status: 400, body: { error: "invalid_signature" } };
  }
  let event: { id?: unknown; type?: unknown; data?: { object?: unknown } };
  try {
    event = JSON.parse(body);
  } catch {
    return { status: 400, body: { error: "invalid_json" } };
  }
  if (typeof event.id !== "string" || typeof event.type !== "string" || typeof event.data?.object !== "object") {
    return { status: 400, body: { error: "invalid_event" } };
  }
  // Fehler hier -> 500, Stripe versucht es später erneut
  const outcome = await deps.apply(event.id, event.type, event.data.object as Record<string, unknown>);
  return { status: 200, body: { received: true, outcome } };
}

export type MockOutcome = "paid" | "processing" | "async_succeeded" | "async_failed" | "expired";

/** Nur im Mock: so tun, als hätte Stripe ein Ereignis geschickt. */
export function mockEvent(
  sessionId: string,
  outcome: MockOutcome,
  payment: { id: string; amount_cents: number; fee_cents: number },
): { id: string; type: string; object: Record<string, unknown> } {
  const base = {
    id: sessionId,
    amount_total: payment.amount_cents + payment.fee_cents,
    payment_intent: `pi_mock_${sessionId.replace(/^cs_mock_/, "")}`,
    metadata: { payment_id: payment.id },
  };
  switch (outcome) {
    case "paid":
      return { id: `evt_mock_${sessionId}_paid`, type: "checkout.session.completed", object: { ...base, payment_status: "paid" } };
    case "processing":
      return {
        id: `evt_mock_${sessionId}_processing`,
        type: "checkout.session.completed",
        object: { ...base, payment_status: "unpaid" },
      };
    case "async_succeeded":
      return {
        id: `evt_mock_${sessionId}_async_ok`,
        type: "checkout.session.async_payment_succeeded",
        object: { ...base, payment_status: "paid" },
      };
    case "async_failed":
      return {
        id: `evt_mock_${sessionId}_async_failed`,
        type: "checkout.session.async_payment_failed",
        object: { ...base, payment_status: "unpaid" },
      };
    case "expired":
      return { id: `evt_mock_${sessionId}_expired`, type: "checkout.session.expired", object: { ...base, payment_status: "unpaid" } };
  }
}
