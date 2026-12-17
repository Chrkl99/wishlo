// Upload beginnen: prüft alles in der Datenbank (begin_creator_upload, mit dem
// JWT des Nutzers), legt das Video an und holt bei Mux eine Upload-Adresse.
// Foto-Beiträge: begin_photo_upload, die App lädt die Bilder in den Speicher
// (post-images/<id>/<n>.jpg) und ruft danach { action: "finish", videoId } auf.
// Ohne Mux-Schlüssel (lokal/Tests): Mock – das Video gilt sofort als
// verarbeitet und läuft durch die Moderation wie ein echtes.
import { RuleBasedModeration, type Verdict } from "../_shared/moderation.ts";
import { muxFromEnv } from "../_shared/mux_api.ts";
import { corsHeaders, errorResponse, json, Rest } from "../_shared/rest.ts";
import { onAssetReady, VIDEO_COLUMNS, type VideoRow } from "../_shared/video_pipeline.ts";
import { toPhotoParams, toUploadParams, type UploadRequest } from "./params.ts";
import { finishPhotoUpload, ImagesMissing, PHOTO_BUCKET } from "./photos.ts";

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: corsHeaders });
  if (req.method !== "POST") return json(405, { code: "method_not_allowed" });

  const authorization = req.headers.get("Authorization");
  if (!authorization) return json(401, { code: "not_signed_in" });

  let input: UploadRequest & { action?: string; videoId?: string };
  try {
    input = await req.json();
  } catch {
    return json(400, { code: "22023", hint: "body" });
  }

  if (input.action === "finish") return await finishPhotos(authorization, input.videoId);
  if (input.mediaType === "photos") {
    const photo = toPhotoParams(input);
    if (!photo) return json(400, { code: "22023", hint: "body" });
    try {
      const videoId = await Rest.asUser(authorization).rpc<string>("begin_photo_upload", photo);
      // uploadUrl = Ordner im Speicher, in den die App die Bilder legt
      return json(200, { videoId, uploadUrl: `${PHOTO_BUCKET}/${videoId}`, mock: false });
    } catch (e) {
      return errorResponse(e);
    }
  }

  const params = toUploadParams(input);
  if (!params) return json(400, { code: "22023", hint: "body" });

  try {
    const videoId = await Rest.asUser(authorization).rpc<string>("begin_creator_upload", params);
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
      loadVideo: async (id) => (await db.select<VideoRow>("videos", `id=eq.${id}&select=${VIDEO_COLUMNS}`))[0] ?? null,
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

async function finishPhotos(authorization: string, videoId: string | undefined): Promise<Response> {
  if (typeof videoId !== "string" || !/^[0-9a-f-]{36}$/.test(videoId)) {
    return json(400, { code: "22023", hint: "video_id" });
  }
  const user = Rest.asUser(authorization);
  const db = Rest.service();
  const url = Deno.env.get("SUPABASE_URL")!;
  const key = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;
  try {
    const status = await finishPhotoUpload({
      pendingCount: (id) => user.rpc<number>("photo_upload_pending", { p_video_id: id }),
      listImages: async (id) => {
        const res = await fetch(`${url}/storage/v1/object/list/${PHOTO_BUCKET}`, {
          method: "POST",
          headers: { apikey: key, Authorization: `Bearer ${key}`, "Content-Type": "application/json" },
          body: JSON.stringify({ prefix: `${id}/`, limit: 20 }),
        });
        if (!res.ok) throw new Error(`storage list ${res.status}`);
        const rows = (await res.json()) as { name: string }[];
        return rows.map((r) => r.name).filter((n) => !n.startsWith("."));
      },
      publicUrl: (path) => `${url}/storage/v1/object/public/${PHOTO_BUCKET}/${path}`,
      complete: (id, urls) => db.rpc<void>("complete_photo_upload", { p_video_id: id, p_urls: urls }),
      loadTexts: async (id) =>
        (await db.select<{ caption: string | null; overlay_text: string | null; tags: string[] }>(
          "videos",
          `id=eq.${id}&select=caption,overlay_text,tags`,
        ))[0],
      applyModeration: (id, provider, verdict: Verdict, reasons) =>
        db.rpc<string>("apply_moderation", {
          p_video_id: id,
          p_provider: provider,
          p_verdict: verdict,
          p_reasons: reasons,
        }),
      moderation: new RuleBasedModeration(),
    }, videoId);
    return json(200, { videoId, status });
  } catch (e) {
    if (e instanceof ImagesMissing) {
      return json(409, { code: "22023", hint: "images_missing", expected: e.expected, found: e.found });
    }
    return errorResponse(e);
  }
}
