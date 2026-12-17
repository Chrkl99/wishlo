// POST { video_id?, link_id?, profile_id?, consent? } -> { url }
// Jeder Shop-Klick der App läuft hierüber (Zählung + Provisionslink).
import { networkFromEnv } from "../_shared/affiliate.ts";
import { corsHeaders, errorResponse, json, Rest } from "../_shared/rest.ts";
import { handleClick, parseClickRequest, type Resolved } from "./handler.ts";

const env = (k: string) => Deno.env.get(k);
const db = Rest.service();
// Das Mock-Netzwerk braucht hier keine Klickliste (nur zum Abgleich)
const network = networkFromEnv(env, { mockClicks: () => Promise.resolve([]) });
const amazonTag = env("AMAZON_PARTNER_TAG") || null;

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: corsHeaders });
  if (req.method !== "POST") return json(405, { code: "method_not_allowed" });
  const authorization = req.headers.get("Authorization");
  if (!authorization) return json(401, { code: "not_signed_in" });
  let body: unknown;
  try {
    body = await req.json();
  } catch {
    return json(400, { code: "22023", hint: "body" });
  }
  const parsed = parseClickRequest(body);
  if (!parsed) return json(400, { code: "22023", hint: "video_id" });
  const user = Rest.asUser(authorization);
  try {
    const result = await handleClick({
      resolve: (r) =>
        user.rpc<Resolved>("click_resolve", {
          p_video_id: r.videoId,
          p_link_id: r.linkId,
          p_profile_id: r.profileId,
        }),
      record: async (clickId, resolved, net, url) => {
        await db.rpc("click_record", {
          p_click_id: clickId,
          p_resolved: resolved,
          p_network: net,
          p_target_url: url,
          p_source: "app",
        });
      },
      network,
      amazonTag,
      newId: () => crypto.randomUUID(),
    }, parsed);
    return json(200, result);
  } catch (e) {
    return errorResponse(e);
  }
});
