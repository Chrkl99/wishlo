// Stripe-Webhook: Signatur prüfen, Ereignis genau einmal verbuchen
// (apply_stripe_event, idempotent über die Ereignis-ID). Ohne Supabase-JWT
// aufrufbar (Deploy mit --no-verify-jwt), gesichert über die Stripe-Signatur.
import { handleStripeWebhook } from "../_shared/gift_payments.ts";
import { json, Rest } from "../_shared/rest.ts";
import { captureException } from "../_shared/sentry.ts";

Deno.serve(async (req) => {
  if (req.method !== "POST") return json(405, { error: "method_not_allowed" });
  const db = Rest.service();
  try {
    const result = await handleStripeWebhook(
      {
        secret: Deno.env.get("STRIPE_WEBHOOK_SECRET"),
        apply: (id, type, object) => db.rpc<string>("apply_stripe_event", { p_event_id: id, p_type: type, p_object: object }),
      },
      req.headers.get("stripe-signature"),
      await req.text(),
    );
    return json(result.status, result.body);
  } catch (e) {
    void captureException(e, { function: "stripe-webhook" });
    return json(500, { error: "retry" });
  }
});
