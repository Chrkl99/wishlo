// Einzahlen in eine Geschenkgruppe über Stripe Checkout (Karte inkl. Apple/
// Google Pay, SEPA-Lastschrift). Mitglieder mit Konto und Gäste per Link.
//   POST { action: "checkout", group_id, method }                 (angemeldet)
//   POST { action: "guest_checkout", invite_token, guest_secret, method }
//   POST { action: "mock_complete", session_id, outcome }         (nur Mock)
import { mockEvent, type MockOutcome, startCheckout } from "../_shared/gift_payments.ts";
import { corsHeaders, errorResponse, json, Rest } from "../_shared/rest.ts";
import { stripeFromEnv } from "../_shared/stripe.ts";

const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;
const METHODS = new Set(["card", "sepa_debit"]);
const OUTCOMES = new Set(["paid", "processing", "async_succeeded", "async_failed", "expired"]);
const stripe = stripeFromEnv();
const webBase = Deno.env.get("PUBLIC_WEB_URL") ?? "http://localhost:3000";

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: corsHeaders });
  if (req.method !== "POST") return json(405, { code: "method_not_allowed" });
  let body: Record<string, unknown>;
  try {
    body = await req.json();
  } catch {
    return json(400, { code: "22023", hint: "body" });
  }
  const db = Rest.service();

  try {
    if (body.action === "checkout" || body.action === "guest_checkout") {
      if (typeof body.method !== "string" || !METHODS.has(body.method)) {
        return json(400, { code: "22023", hint: "method" });
      }
      let prepare;
      if (body.action === "checkout") {
        const authorization = req.headers.get("Authorization");
        if (!authorization) return json(401, { code: "not_signed_in" });
        if (typeof body.group_id !== "string" || !UUID.test(body.group_id)) {
          return json(400, { code: "22023", hint: "group_id" });
        }
        const user = Rest.asUser(authorization);
        prepare = () => user.rpc("prepare_payment", { p_group_id: body.group_id, p_method: body.method });
      } else {
        if (typeof body.invite_token !== "string" || typeof body.guest_secret !== "string") {
          return json(400, { code: "22023", hint: "guest" });
        }
        const anon = new Rest(Deno.env.get("SUPABASE_URL")!, Deno.env.get("SUPABASE_ANON_KEY")!);
        prepare = () =>
          anon.rpc("prepare_guest_payment", {
            p_invite_token: body.invite_token,
            p_guest_secret: body.guest_secret,
            p_method: body.method,
          });
      }
      const result = await startCheckout({
        // deno-lint-ignore no-explicit-any
        prepare: prepare as any,
        attach: (paymentId, sessionId) =>
          db.rpc("attach_checkout_session", { p_payment_id: paymentId, p_session_id: sessionId }),
        stripe,
        webBase,
      });
      return json(200, { ...result, mode: stripe.mode });
    }

    if (body.action === "mock_complete") {
      if (stripe.mode !== "mock") return json(404, { code: "not_found" });
      if (typeof body.session_id !== "string" || !/^cs_mock_[a-z0-9]{8,64}$/.test(body.session_id)) {
        return json(400, { code: "22023", hint: "session_id" });
      }
      if (typeof body.outcome !== "string" || !OUTCOMES.has(body.outcome)) {
        return json(400, { code: "22023", hint: "outcome" });
      }
      const [payment] = await db.select<{ id: string; amount_cents: number; fee_cents: number }>(
        "payments",
        `provider_ref=eq.${body.session_id}&select=id,amount_cents,fee_cents`,
      );
      if (!payment) return json(404, { code: "WL404" });
      const event = mockEvent(body.session_id, body.outcome as MockOutcome, payment);
      const outcome = await db.rpc<string>("apply_stripe_event", {
        p_event_id: event.id,
        p_type: event.type,
        p_object: event.object,
      });
      return json(200, { outcome });
    }

    return json(400, { code: "22023", hint: "action" });
  } catch (e) {
    return errorResponse(e);
  }
});
