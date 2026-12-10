// Konto löschen (Apple-Pflicht, DSGVO Art. 17). POST mit dem Token des Nutzers.
// 409 blocked: Gruppen mit Geld, die er organisiert (Liste kommt mit).
// 401 reauth_required: letzte Anmeldung älter als 10 Minuten – erneut anmelden.
// 200: Konto gelöscht; Dateien in Storage und Mux werden entfernt.
import { cleanupDepsFromEnv, type CleanupItem, deleteAccount } from "../_shared/account_deletion.ts";
import { muxFromEnv } from "../_shared/mux_api.ts";
import { corsHeaders, errorResponse, json, Rest } from "../_shared/rest.ts";

const mux = muxFromEnv();

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: corsHeaders });
  if (req.method !== "POST") return json(405, { code: "method_not_allowed" });
  const authorization = req.headers.get("Authorization");
  if (!authorization) return json(401, { code: "not_signed_in" });
  const user = Rest.asUser(authorization);
  const db = Rest.service();
  try {
    const result = await deleteAccount(authorization, {
      blockers: () => user.rpc<unknown[]>("get_account_deletion_blockers", {}),
      deleteAccount: (id) => db.rpc<{ cleanup: CleanupItem[] }>("delete_account", { p_account_id: id }),
      cleanup: cleanupDepsFromEnv((fn, p) => db.rpc(fn, p), mux),
    });
    return json(result.status, result.body);
  } catch (e) {
    return errorResponse(e);
  }
});
