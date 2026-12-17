// Monatlich per pg_cron (am 2.). Nur mit CRON_SECRET.
import { json, Rest } from "../_shared/rest.ts";
import { captureException } from "../_shared/sentry.ts";
import { stripeFromEnv } from "../_shared/stripe.ts";
import { type PreparedPayout, runCreatorPayouts } from "./handler.ts";

const db = Rest.service();
const stripe = stripeFromEnv();

Deno.serve(async (req) => {
  if (req.method !== "POST") return json(405, { error: "method_not_allowed" });
  const secret = Deno.env.get("CRON_SECRET") ?? Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
  if (!secret || req.headers.get("Authorization") !== `Bearer ${secret}`) {
    return json(401, { error: "unauthorized" });
  }
  try {
    const summary = await runCreatorPayouts({
      prepare: () => db.rpc<PreparedPayout[]>("creator_payout_prepare", {}),
      complete: async (id, transferId, ok, error) => {
        await db.rpc("creator_payout_complete", {
          p_payout_id: id,
          p_transfer_id: transferId,
          p_ok: ok,
          p_error: error,
        });
      },
      stripe,
      allowMock: Deno.env.get("ALLOW_MOCK_PAYOUTS") === "1",
    });
    console.log(JSON.stringify({ function: "creator-payouts", ...summary }));
    return json(200, summary);
  } catch (e) {
    void captureException(e, { function: "creator-payouts" });
    return json(500, { error: "failed" });
  }
});
