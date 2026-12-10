// Mux-Webhook: Asset fertig -> Clip anfordern oder Stream-Felder setzen und
// automatisch prüfen. Aufruf ohne Supabase-JWT (verify_jwt = false),
// gesichert über die Mux-Signatur. Idempotent: Wiederholungen ändern nichts.
import { RuleBasedModeration, type Verdict } from "../_shared/moderation.ts";
import { muxFromEnv } from "../_shared/mux_api.ts";
import { json, Rest } from "../_shared/rest.ts";
import { muxThumbnail, onAssetReady, VIDEO_COLUMNS, type VideoRow } from "../_shared/video_pipeline.ts";
import { type MuxEvent, parseMuxEvent, verifyMuxSignature } from "./mux.ts";
import { captureException } from "../_shared/sentry.ts";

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

  const parsed = parseMuxEvent(event);
  if (!parsed) return json(200, { ignored: event.type ?? null });

  const db = Rest.service();
  try {
    if (parsed.kind === "failed") {
      await db.rpc("apply_moderation", {
        p_video_id: parsed.videoId,
        p_provider: "mux",
        p_verdict: "reject",
        p_reasons: ["processing_failed"],
      }).catch(() => {});
      return json(200, { ok: true });
    }
    const outcome = await onAssetReady({
      loadVideo: async (id) =>
        (await db.select<VideoRow>("videos", `id=eq.${id}&select=${VIDEO_COLUMNS}`))[0] ?? null,
      updateVideo: (id, fields) => db.patch("videos", `id=eq.${id}`, fields),
      applyModeration: (id, provider, verdict: Verdict, reasons) =>
        db.rpc<string>("apply_moderation", {
          p_video_id: id,
          p_provider: provider,
          p_verdict: verdict,
          p_reasons: reasons,
        }),
      mux: muxFromEnv(),
      moderation: new RuleBasedModeration(),
      thumbnailUrl: muxThumbnail,
    }, parsed);
    return json(200, { ok: true, outcome });
  } catch (e) {
    void captureException(e, { function: "mux-webhook" });
    // 500 -> Mux versucht es erneut
    return json(500, { error: "update_failed" });
  }
});
