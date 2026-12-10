// Regelmäßige Aufgaben (z. B. alle 15 Minuten per Cron, siehe docs/TODO-keys.md):
// abgelaufene Gruppen schließen (alles zurück), Erinnerungen anlegen,
// offene Erstattungen bei Stripe auslösen, liegengebliebene Dateien gelöschter
// Konten und Videos entfernen. Nur mit dem Service-Schlüssel.
import { cleanupDepsFromEnv, type CleanupItem, processCleanup } from "../_shared/account_deletion.ts";
import { processRefunds } from "../_shared/gift_payments.ts";
import { muxFromEnv } from "../_shared/mux_api.ts";
import { json, Rest } from "../_shared/rest.ts";
import { captureException } from "../_shared/sentry.ts";
import { stripeFromEnv } from "../_shared/stripe.ts";

const stripe = stripeFromEnv();
const mux = muxFromEnv();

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
    const media = await processCleanup(
      await db.rpc<CleanupItem[]>("claim_media_cleanup", { p_limit: 100 }),
      cleanupDepsFromEnv((fn, p) => db.rpc(fn, p), mux),
    );
    return json(200, { closed, reminders, refunds, media });
  } catch (e) {
    void captureException(e, { function: "group-jobs" });
    return json(500, { error: "failed" });
  }
});
