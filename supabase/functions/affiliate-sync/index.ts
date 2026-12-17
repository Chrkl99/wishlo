// Täglich per pg_cron (Migration 20261220000600_affiliate.sql). Nur mit CRON_SECRET.
import { type AffiliateTx, type MockClick, networkFromEnv } from "../_shared/affiliate.ts";
import { json, Rest } from "../_shared/rest.ts";
import { captureException } from "../_shared/sentry.ts";
import { syncTransactions } from "./handler.ts";

const db = Rest.service();
const network = networkFromEnv((k) => Deno.env.get(k), {
  mockClicks: () => db.rpc<MockClick[]>("affiliate_mock_clicks", { p_days: 60 }),
});

Deno.serve(async (req) => {
  if (req.method !== "POST") return json(405, { error: "method_not_allowed" });
  const secret = Deno.env.get("CRON_SECRET") ?? Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
  if (!secret || req.headers.get("Authorization") !== `Bearer ${secret}`) {
    return json(401, { error: "unauthorized" });
  }
  try {
    const summary = await syncTransactions({
      network,
      store: (rows: AffiliateTx[]) =>
        db.rpc<{ stored: number; wishes_marked: number }>("affiliate_store_transactions", {
          p_network: network.name,
          p_rows: rows,
        }),
      log: async (e) => {
        await db.rpc("affiliate_log_sync", {
          p_network: network.name,
          p_duration_ms: e.durationMs,
          p_fetched: e.fetched,
          p_stored: e.stored,
          p_error: e.error,
        });
      },
      now: () => Date.now(),
    });
    console.log(JSON.stringify({ function: "affiliate-sync", ...summary }));
    if (summary.error) void captureException(new Error(summary.error), { function: "affiliate-sync" });
    return json(summary.error ? 502 : 200, summary);
  } catch (e) {
    void captureException(e, { function: "affiliate-sync" });
    return json(500, { error: "failed" });
  }
});
