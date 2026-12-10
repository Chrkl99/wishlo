// Auszahlungskonto des Organisators (Stripe Connect Express mit KYC).
// POST -> { status: verified | pending | restricted, url: Link zur Prüfung | null }
import { onboardPayoutAccount, type PayoutAccountInfo } from "../_shared/gift_payments.ts";
import { corsHeaders, errorResponse, json, Rest } from "../_shared/rest.ts";
import { stripeFromEnv } from "../_shared/stripe.ts";

const stripe = stripeFromEnv();
const webBase = (Deno.env.get("PUBLIC_WEB_URL") ?? "http://localhost:3000").replace(/\/+$/, "");

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: corsHeaders });
  if (req.method !== "POST") return json(405, { code: "method_not_allowed" });
  const authorization = req.headers.get("Authorization");
  if (!authorization) return json(401, { code: "not_signed_in" });
  const user = Rest.asUser(authorization);
  const db = Rest.service();
  try {
    const result = await onboardPayoutAccount({
      load: () => user.rpc<PayoutAccountInfo>("get_payout_account", {}),
      save: (accountId, stripeId, status) =>
        db.rpc("save_payout_account", { p_account_id: accountId, p_stripe_account_id: stripeId, p_status: status }),
      stripe,
      // Nach der Prüfung zurück in die App (über die Web-Ansicht, die auf die App verweist)
      returnUrl: `${webBase}/connect/done`,
      refreshUrl: `${webBase}/connect/retry`,
    });
    return json(200, result);
  } catch (e) {
    return errorResponse(e);
  }
});
