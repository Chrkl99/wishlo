import { assert, assertEquals, assertStringIncludes } from "jsr:@std/assert@1";
import {
  checkoutParams,
  formEncode,
  HttpStripe,
  MockStripe,
  signStripePayload,
  StripeHttpError,
  verifyStripeSignature,
} from "./stripe.ts";

const input = {
  paymentId: "p1",
  groupId: "g1",
  amountCents: 2500,
  feeCents: 64,
  currency: "EUR",
  method: "card" as const,
  title: "Anteil: Rad (für Ben)",
  feeLabel: "Servicegebühr",
  email: "oma@example.com",
  successUrl: "https://wishlo.app/g/t?paid=1",
  cancelUrl: "https://wishlo.app/g/t?cancelled=1",
  expiresAt: 1_900_000_000,
};

Deno.test("Signatur: gültig, falsch, abgelaufen, mehrere v1", async () => {
  const body = '{"id":"evt_1"}';
  const header = await signStripePayload(body, "whsec_x", 1000);
  assert(await verifyStripeSignature(header, body, "whsec_x", 1100));
  assert(!(await verifyStripeSignature(header, body, "whsec_y", 1100)), "anderes Geheimnis");
  assert(!(await verifyStripeSignature(header, body + " ", "whsec_x", 1100)), "veränderter Inhalt");
  assert(!(await verifyStripeSignature(header, body, "whsec_x", 1000 + 301)), "zu alt");
  assert(!(await verifyStripeSignature(null, body, "whsec_x", 1100)));
  const rotated = `t=1000,v1=${"0".repeat(64)},${header.split(",")[1]}`;
  assert(await verifyStripeSignature(rotated, body, "whsec_x", 1100), "Schlüsselwechsel: eine passt");
});

Deno.test("Checkout: Anteil und Gebühr als getrennte Posten, nur die gewählte Zahlungsart", () => {
  const p = checkoutParams(input);
  const form = decodeURIComponent(formEncode(p).join("&"));
  assertStringIncludes(form, "line_items[0][price_data][unit_amount]=2500");
  assertStringIncludes(form, "line_items[1][price_data][unit_amount]=64");
  assertStringIncludes(form, "line_items[0][price_data][currency]=eur");
  assertStringIncludes(form, "payment_method_types[0]=card");
  assertStringIncludes(form, "metadata[payment_id]=p1");
  assertStringIncludes(form, "payment_intent_data[transfer_group]=g1");
  assertStringIncludes(form, "client_reference_id=p1");
});

Deno.test("HttpStripe sendet Formular, Schlüssel und Idempotenz-Schlüssel", async () => {
  const calls: { url: string; init: RequestInit }[] = [];
  const fetchFn = ((url: string, init: RequestInit) => {
    calls.push({ url, init });
    return Promise.resolve(new Response(JSON.stringify({ id: "re_1", status: "succeeded" }), { status: 200 }));
  }) as typeof fetch;
  const s = new HttpStripe("sk_test_x", fetchFn);
  const r = await s.createRefund({ paymentIntent: "pi_1", amountCents: 65, idempotencyKey: "refund-r1" });
  assertEquals(r, { id: "re_1", status: "succeeded" });
  const headers = calls[0].init.headers as Record<string, string>;
  assertEquals(calls[0].url, "https://api.stripe.com/v1/refunds");
  assertEquals(headers.Authorization, "Bearer sk_test_x");
  assertEquals(headers["Idempotency-Key"], "refund-r1");
  assertEquals(calls[0].init.body, "payment_intent=pi_1&amount=65");
});

Deno.test("HttpStripe: Fehler von Stripe werden zu StripeHttpError", async () => {
  const fetchFn = (() =>
    Promise.resolve(
      new Response(JSON.stringify({ error: { code: "balance_insufficient", message: "nope" } }), { status: 400 }),
    )) as typeof fetch;
  try {
    await new HttpStripe("sk", fetchFn).createTransfer({
      amountCents: 1,
      currency: "EUR",
      destination: "acct_1",
      groupId: "g",
      idempotencyKey: "k",
    });
    throw new Error("erwartet Fehler");
  } catch (e) {
    assert(e instanceof StripeHttpError);
    assertEquals(e.code, "balance_insufficient");
  }
});

Deno.test("Mock: Checkout führt auf die Testseite der Web-Ansicht", async () => {
  const s = new MockStripe("http://localhost:3000/", () => "abc12345");
  const r = await s.createCheckoutSession(input);
  assertEquals(r.id, "cs_mock_abc12345");
  assert(r.url.startsWith("http://localhost:3000/pay/mock/cs_mock_abc12345?"));
  const q = new URL(r.url).searchParams;
  assertEquals(q.get("amount"), "2500");
  assertEquals(q.get("fee"), "64");
  assertEquals(q.get("success"), input.successUrl);
  assertEquals((await s.createRefund({ paymentIntent: "pi", amountCents: 1, idempotencyKey: "k" })).status, "succeeded");
  assertEquals(await s.createAccountLink({ account: "a", refreshUrl: "r", returnUrl: "u" }), null);
});
