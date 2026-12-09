// Upload beginnen: prüft alles in der Datenbank (begin_video_upload, mit dem
// JWT des Nutzers), legt das Video an und holt bei Mux eine Upload-Adresse.
// Ohne Mux-Schlüssel (lokal/Tests): Mock – das Video gilt sofort als
// verarbeitet und läuft durch die Moderation wie ein echtes.
import { RuleBasedModeration, type Verdict } from "../_shared/moderation.ts";
import { muxFromEnv } from "../_shared/mux_api.ts";
import { corsHeaders, errorResponse, json, Rest } from "../_shared/rest.ts";
import { onAssetReady, VIDEO_COLUMNS, type VideoRow } from "../_shared/video_pipeline.ts";
import { toUploadParams, type UploadRequest } from "./params.ts";

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: corsHeaders });
  if (req.method !== "POST") return json(405, { code: "method_not_allowed" });

  const authorization = req.headers.get("Authorization");
  if (!authorization) return json(401, { code: "not_signed_in" });

  let input: UploadRequest;
  try {
    input = await req.json();
  } catch {
    return json(400, { code: "22023", hint: "body" });
  }
  const params = toUploadParams(input);
  if (!params) return json(400, { code: "22023", hint: "body" });

  try {
    const videoId = await Rest.asUser(authorization).rpc<string>("begin_video_upload", params);
    const db = Rest.service();
    const mux = muxFromEnv();

    if (mux) {
      const upload = await mux.createDirectUpload(videoId);
      await db.patch("videos", `id=eq.${videoId}`, { upload_id: upload.uploadId });
      return json(200, { videoId, uploadUrl: upload.url, mock: false });
    }

    // Mock: so tun, als wäre die Datei bei Mux angekommen und verarbeitet.
    const clipMs = (params.p_trim_end_ms ?? params.p_source_ms) - (params.p_trim_start_ms ?? 0);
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
      mux: null,
      moderation: new RuleBasedModeration(),
      thumbnailUrl: () => null,
    }, {
      videoId,
      clip: true,
      assetId: `mock-asset-${videoId}`,
      playbackId: `mock-${videoId}`,
      durationMs: clipMs,
      aspectRatio: input.width && input.height ? input.width / input.height : null,
    });
    return json(200, { videoId, uploadUrl: null, mock: true, status: outcome.split(":")[1] ?? null });
  } catch (e) {
    return errorResponse(e);
  }
});
