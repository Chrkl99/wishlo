// Mux-Webhook: setzt Stream-Felder an `videos`, sobald Mux ein Asset fertig hat.
// Aufruf ohne Supabase-JWT (verify_jwt = false), gesichert über die Mux-Signatur.
import { mapMuxEvent, type MuxEvent, verifyMuxSignature } from "./mux.ts";

const json = (status: number, body: unknown) =>
  new Response(JSON.stringify(body), {
    status,
    headers: { "Content-Type": "application/json" },
  });

Deno.serve(async (req) => {
  if (req.method !== "POST") return json(405, { error: "method_not_allowed" });

  const secret = Deno.env.get("MUX_WEBHOOK_SECRET");
  if (!secret) {
    // Schlüssel fehlt noch (docs/TODO-keys.md) – nichts annehmen.
    return json(503, { error: "not_configured" });
  }

  const body = await req.text();
  if (!(await verifyMuxSignature(req.headers.get("mux-signature"), body, secret))) {
    return json(401, { error: "invalid_signature" });
  }

  let event: MuxEvent;
  try {
    event = JSON.parse(body);
  } catch {
    return json(400, { error: "invalid_json" });
  }

  const update = mapMuxEvent(event);
  if (!update) return json(200, { ignored: event.type ?? null });

  // Service-Rolle umgeht RLS; der Guard-Trigger lässt Backend-Updates zu.
  const serviceKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;
  const res = await fetch(
    `${Deno.env.get("SUPABASE_URL")}/rest/v1/videos?id=eq.${update.videoId}`,
    {
      method: "PATCH",
      headers: {
        apikey: serviceKey,
        Authorization: `Bearer ${serviceKey}`,
        "Content-Type": "application/json",
        Prefer: "return=minimal",
      },
      body: JSON.stringify(update.fields),
    },
  );
  if (!res.ok) {
    console.error("mux-webhook update failed", res.status, await res.text());
    // 500 -> Mux versucht es erneut
    return json(500, { error: "update_failed" });
  }
  return json(200, { ok: true });
});
