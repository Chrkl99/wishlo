import { assertEquals } from "jsr:@std/assert@1";
import { MockStripe, type StripeApi } from "../_shared/stripe.ts";
import { type PayoutDeps, type PreparedPayout, runCreatorPayouts } from "./handler.ts";

const payout = (id: string, cents: number): PreparedPayout => ({
  payout_id: id,
  creator_profile_id: "p-eva",
  amount_cents: cents,
  currency: "EUR",
  stripe_account_id: "acct_eva",
});

function setup(stripe: StripeApi, allowMock: boolean, list = [payout("a", 2800), payout("b", 3100)]) {
  const completed: unknown[] = [];
  let prepared = 0;
  const d: PayoutDeps = {
    prepare: () => {
      prepared++;
      return Promise.resolve(list);
    },
    complete: (id, tr, ok, err) => {
      completed.push([id, tr, ok, err]);
      return Promise.resolve();
    },
    stripe,
    allowMock,
  };
  return { d, completed, prepared: () => prepared };
}

Deno.test("Ohne Stripe-Schlüssel wird nichts als ausgezahlt markiert", async () => {
  const { d, completed, prepared } = setup(new MockStripe("http://x"), false);
  assertEquals((await runCreatorPayouts(d)).skipped, "stripe_not_configured");
  assertEquals(prepared(), 0);
  assertEquals(completed, []);
});

Deno.test("Überweisung je Auszahlung, Fehler einzeln zurückgemeldet", async () => {
  const transfers: unknown[] = [];
  const stripe = new MockStripe("http://x");
  stripe.createTransfer = (input) => {
    transfers.push([input.destination, input.amountCents, input.idempotencyKey, input.metadata?.creator_payout_id]);
    return input.amountCents === 3100
      ? Promise.reject(new Error("insufficient balance"))
      : Promise.resolve({ id: "tr_1" });
  };
  const { d, completed } = setup(stripe, true);
  const s = await runCreatorPayouts(d);
  assertEquals([s.paid, s.failed, s.amountCents], [1, 1, 2800]);
  assertEquals(transfers[0], ["acct_eva", 2800, "creator-payout-a", "a"]);
  assertEquals(completed, [["a", "tr_1", true, null], ["b", null, false, "insufficient balance"]]);
});
