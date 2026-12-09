// Regelmäßige Aufgaben (z. B. alle 15 Minuten per Cron, siehe docs/TODO-keys.md):
// abgelaufene Gruppen schließen (alles zurück), Erinnerungen anlegen,
// offene Erstattungen bei Stripe auslösen. Nur mit dem Service-Schlüssel.
import { processRefunds } from "../_shared/gift_payments.ts";
import { json, Rest } from "../_shared/rest.ts";
import { stripeFromEnv } from "../_shared/stripe.ts";

const stripe = stripeFromEnv();

Deno.serve(async (req) => {
  if (req.method !== "POST") return json(405, { error: "method_not_allowed" });
  const secret = Deno.env.get("CRON_SECRET") ?? Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
  if (!secret || req.headers.get("Authorization") !== `Bearer ${secret}`) {
    return json(401, { error: "unauthorized" });
  }
  const db = Rest.service();
  try {
    const closed = await db.rpc<number>("close_expired_gift_groups", {});
    const reminders = await db.rpc<number>("create_group_reminders", {});
    const refunds = await processRefunds({
      claim: () => db.rpc("claim_pending_refunds", { p_limit: 100 }),
      complete: (id, ref, status) => db.rpc("complete_refund", { p_refund_id: id, p_provider_ref: ref, p_status: status }),
      stripe,
    });
    return json(200, { closed, reminders, refunds });
  } catch (e) {
    console.error("group jobs", e);
    return json(500, { error: "failed" });
  }
});
