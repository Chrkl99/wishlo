// Auszahlung an den Organisator, sobald das Ziel erreicht ist.
// POST { group_id, keep_buffer } -> Transfer auf sein Express-Konto, danach
// wird ein Überschuss anteilig erstattet.
import { processRefunds, runPayout } from "../_shared/gift_payments.ts";
import { corsHeaders, errorResponse, json, Rest } from "../_shared/rest.ts";
import { StripeHttpError, stripeFromEnv } from "../_shared/stripe.ts";
import { captureException } from "../_shared/sentry.ts";

const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;
const stripe = stripeFromEnv();

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: corsHeaders });
  if (req.method !== "POST") return json(405, { code: "method_not_allowed" });
  const authorization = req.headers.get("Authorization");
  if (!authorization) return json(401, { code: "not_signed_in" });
  let body: { group_id?: unknown; keep_buffer?: unknown };
  try {
    body = await req.json();
  } catch {
    return json(400, { code: "22023", hint: "body" });
  }
  if (typeof body.group_id !== "string" || !UUID.test(body.group_id)) {
    return json(400, { code: "22023", hint: "group_id" });
  }
  const user = Rest.asUser(authorization);
  const db = Rest.service();
  try {
    const result = await runPayout({
      prepare: () => user.rpc("prepare_payout", { p_group_id: body.group_id, p_keep_buffer: body.keep_buffer !== false }),
      complete: (id, transfer, ok) => db.rpc("complete_payout", { p_payout_id: id, p_transfer_id: transfer, p_ok: ok }),
      refunds: () =>
        processRefunds({
          claim: () => db.rpc("claim_pending_refunds", { p_limit: 100 }),
          complete: (id, ref, status) => db.rpc("complete_refund", { p_refund_id: id, p_provider_ref: ref, p_status: status }),
          stripe,
        }),
      stripe,
    });
    return json(200, result);
  } catch (e) {
    if (e instanceof StripeHttpError) {
      void captureException(e, { function: "payouts" });
      return json(502, { code: "payout_failed", message: e.message });
    }
    return errorResponse(e);
  }
});
