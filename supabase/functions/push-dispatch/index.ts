// Push-Warteschlange abarbeiten (z. B. jede Minute per Zeitplaner, siehe
// docs/TODO-keys.md). Nur mit CRON_SECRET oder dem Service-Schlüssel.
import { pushSenderFromEnv } from "../_shared/fcm.ts";
import { dispatchPushes, type PushJob } from "../_shared/push.ts";
import { json, Rest } from "../_shared/rest.ts";
import { captureException } from "../_shared/sentry.ts";

const sender = pushSenderFromEnv();

Deno.serve(async (req) => {
  if (req.method !== "POST") return json(405, { error: "method_not_allowed" });
  const secret = Deno.env.get("CRON_SECRET") ?? Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
  if (!secret || req.headers.get("Authorization") !== `Bearer ${secret}`) {
    return json(401, { error: "unauthorized" });
  }
  const db = Rest.service();
  try {
    const summary = await dispatchPushes({
      claim: (limit) => db.rpc<PushJob[]>("claim_push_jobs", { p_limit: limit }),
      complete: (id, ok, error, invalid) =>
        db.rpc("complete_push_job", { p_id: id, p_ok: ok, p_error: error, p_invalid_tokens: invalid }),
    }, sender);
    return json(200, { sender: sender.name, ...summary });
  } catch (e) {
    void captureException(e, { function: "push-dispatch" });
    return json(500, { error: "failed" });
  }
});
