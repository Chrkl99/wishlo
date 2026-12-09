import { assert, assertEquals, assertRejects } from "jsr:@std/assert@1";
import {
  handleStripeWebhook,
  mockEvent,
  onboardPayoutAccount,
  type PreparedPayment,
  processRefunds,
  runPayout,
  startCheckout,
} from "./gift_payments.ts";
import { MockStripe, signStripePayload, type StripeApi, StripeHttpError } from "./stripe.ts";

const prepared: PreparedPayment = {
  payment_id: "p1",
  group_id: "g1",
  invite_token: "tok",
  amount_cents: 3579,
  fee_cents: 80,
  total_cents: 3659,
  currency: "EUR",
  method: "card",
  title: "Kamera",
  recipient_name: "David",
  email: null,
};

Deno.test("Checkout: vorbereiten, Session anlegen, zuordnen", async () => {
  const attached: string[] = [];
  const stripe = new MockStripe("https://wishlo.app", () => "s1s1s1s1");
  let seen: Parameters<StripeApi["createCheckoutSession"]>[0] | null = null;
  const spy: StripeApi = {
    ...stripe,
    mode: "mock",
    createCheckoutSession: (i) => {
      seen = i;
      return stripe.createCheckoutSession(i);
    },
    createRefund: stripe.createRefund,
    createTransfer: stripe.createTransfer,
    createExpressAccount: stripe.createExpressAccount,
    createAccountLink: stripe.createAccountLink,
  };
  const r = await startCheckout({
    prepare: () => Promise.resolve(prepared),
    attach: (p, s) => Promise.resolve(void attached.push(`${p}:${s}`)),
    stripe: spy,
    webBase: "https://wishlo.app/",
    nowSeconds: 1000,
  });
  assertEquals(attached, ["p1:cs_mock_s1s1s1s1"]);
  assertEquals(r.total_cents, 3659);
  assertEquals(seen!.successUrl, "https://wishlo.app/g/tok?paid=1");
  assertEquals(seen!.title, "Anteil: Kamera");
  assertEquals(seen!.expiresAt, 1000 + 3600);
});

Deno.test("Erstattungen: gelingen, ohne Zahlung, Stripe-Fehler", async () => {
  const done: string[] = [];
  const stripe = new MockStripe("x");
  const failing: StripeApi = Object.assign(Object.create(stripe), {
    createRefund: () => Promise.reject(new StripeHttpError(500, null, "down")),
  });
  const jobs = [
    { refund_id: "r1", amount_cents: 65, payment_intent: "pi_1", reason: "surplus" },
    { refund_id: "r2", amount_cents: 65, payment_intent: null, reason: "surplus" },
  ];
  const r = await processRefunds({
    claim: () => Promise.resolve(jobs),
    complete: (id, ref, status) => Promise.resolve(void done.push(`${id}:${ref}:${status}`)),
    stripe,
  });
  assertEquals(r, { succeeded: 1, pending: 0, failed: 1 });
  assertEquals(done, ["r1:re_mock_refund-r1:succeeded", "r2:null:failed"]);

  done.length = 0;
  const r2 = await processRefunds({
    claim: () => Promise.resolve([jobs[0]]),
    complete: (id, ref, status) => Promise.resolve(void done.push(`${id}:${ref}:${status}`)),
    stripe: failing,
  });
  assertEquals(r2.failed, 1);
  assertEquals(done, ["r1:null:failed"], "bleibt offen für einen späteren Versuch");
});

Deno.test("Auszahlung: Transfer, bestätigen, dann Überschuss erstatten", async () => {
  const log: string[] = [];
  const r = await runPayout({
    prepare: () =>
      Promise.resolve({ payout_id: "po1", group_id: "g1", amount_cents: 6800, currency: "EUR", stripe_account_id: "acct_1" }),
    complete: (id, tr, ok) => Promise.resolve(void log.push(`complete:${id}:${tr}:${ok}`)),
    refunds: () => Promise.resolve(void log.push("refunds")),
    stripe: new MockStripe("x"),
  });
  assertEquals(r.transfer_id, "tr_mock_payout-po1");
  assertEquals(log, ["complete:po1:tr_mock_payout-po1:true", "refunds"]);
});

Deno.test("Auszahlung scheitert: als fehlgeschlagen markieren, keine Erstattungen", async () => {
  const log: string[] = [];
  const stripe: StripeApi = Object.assign(Object.create(new MockStripe("x")), {
    createTransfer: () => Promise.reject(new StripeHttpError(400, "balance_insufficient", "no")),
  });
  await assertRejects(() =>
    runPayout({
      prepare: () =>
        Promise.resolve({ payout_id: "po1", group_id: "g1", amount_cents: 1, currency: "EUR", stripe_account_id: "a" }),
      complete: (id, tr, ok) => Promise.resolve(void log.push(`complete:${id}:${tr}:${ok}`)),
      refunds: () => Promise.resolve(void log.push("refunds")),
      stripe,
    })
  );
  assertEquals(log, ["complete:po1:null:false"]);
});

Deno.test("Auszahlungskonto: Mock gilt sofort als geprüft, echtes Konto bekommt den KYC-Link", async () => {
  const saved: string[] = [];
  const base = { account_id: "u1", status: "none" as const, stripe_account_id: null, email: "c@x.de", country: "DE" };
  const mock = await onboardPayoutAccount({
    load: () => Promise.resolve(base),
    save: (a, s, st) => Promise.resolve(void saved.push(`${a}:${s}:${st}`)),
    stripe: new MockStripe("x"),
    returnUrl: "r",
    refreshUrl: "f",
  });
  assertEquals(mock, { status: "verified", url: null });
  assertEquals(saved, ["u1:acct_mock_u1:verified"]);

  const live: StripeApi = Object.assign(Object.create(new MockStripe("x")), {
    mode: "live",
    createAccountLink: () => Promise.resolve("https://connect.stripe.com/setup/x"),
  });
  saved.length = 0;
  const r = await onboardPayoutAccount({
    load: () => Promise.resolve(base),
    save: (a, s, st) => Promise.resolve(void saved.push(`${a}:${s}:${st}`)),
    stripe: live,
    returnUrl: "r",
    refreshUrl: "f",
  });
  assertEquals(r, { status: "pending", url: "https://connect.stripe.com/setup/x" });
  assertEquals(saved, ["u1:acct_mock_u1:pending"]);

  const verified = await onboardPayoutAccount({
    load: () => Promise.resolve({ ...base, status: "verified", stripe_account_id: "acct_1" }),
    save: () => Promise.reject(new Error("nicht erwartet")),
    stripe: live,
    returnUrl: "r",
    refreshUrl: "f",
  });
  assertEquals(verified.status, "verified");
});

Deno.test("Webhook: ohne Geheimnis 503, falsche Signatur 400, gültig verbucht", async () => {
  const applied: string[] = [];
  const apply = (id: string, type: string) => Promise.resolve((applied.push(`${id}:${type}`), "succeeded"));
  const body = JSON.stringify({ id: "evt_1", type: "checkout.session.completed", data: { object: { id: "cs_1" } } });
  assertEquals((await handleStripeWebhook({ secret: undefined, apply }, null, body)).status, 503);
  assertEquals((await handleStripeWebhook({ secret: "whsec", apply, nowSeconds: 10 }, "t=10,v1=00", body)).status, 400);
  const sig = await signStripePayload(body, "whsec", 10);
  const ok = await handleStripeWebhook({ secret: "whsec", apply, nowSeconds: 10 }, sig, body);
  assertEquals(ok, { status: 200, body: { received: true, outcome: "succeeded" } });
  assertEquals(applied, ["evt_1:checkout.session.completed"]);
  const broken = "{nope";
  assertEquals(
    (await handleStripeWebhook({ secret: "whsec", apply, nowSeconds: 10 }, await signStripePayload(broken, "whsec", 10), broken))
      .status,
    400,
  );
});

Deno.test("Mock-Ereignisse tragen Betrag und Zahlung", () => {
  const e = mockEvent("cs_mock_abc", "paid", { id: "p1", amount_cents: 3579, fee_cents: 80 });
  assertEquals(e.type, "checkout.session.completed");
  assertEquals(e.object.amount_total, 3659);
  assertEquals(e.object.payment_status, "paid");
  assert(e.id !== mockEvent("cs_mock_abc", "processing", { id: "p1", amount_cents: 1, fee_cents: 1 }).id);
  assertEquals(mockEvent("cs_mock_abc", "processing", { id: "p1", amount_cents: 1, fee_cents: 1 }).object.payment_status, "unpaid");
});
