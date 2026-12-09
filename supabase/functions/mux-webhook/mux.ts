// Reine Logik für den Mux-Webhook: Signatur prüfen und Ereignisse in
// Datenbank-Änderungen übersetzen. Ohne Netzwerk, damit sie testbar bleibt.

/** Toleranz für den Zeitstempel in der Signatur (Schutz vor Wiederholung). */
export const SIGNATURE_TOLERANCE_SECONDS = 300;

const encoder = new TextEncoder();

async function hmacSha256Hex(secret: string, payload: string): Promise<string> {
  const key = await crypto.subtle.importKey(
    "raw",
    encoder.encode(secret),
    { name: "HMAC", hash: "SHA-256" },
    false,
    ["sign"],
  );
  const sig = await crypto.subtle.sign("HMAC", key, encoder.encode(payload));
  return [...new Uint8Array(sig)].map((b) => b.toString(16).padStart(2, "0")).join("");
}

function timingSafeEqual(a: string, b: string): boolean {
  if (a.length !== b.length) return false;
  let diff = 0;
  for (let i = 0; i < a.length; i++) diff |= a.charCodeAt(i) ^ b.charCodeAt(i);
  return diff === 0;
}

/**
 * Prüft den Header `mux-signature: t=<unix>,v1=<hex>` gegen
 * HMAC-SHA256(secret, `${t}.${body}`).
 */
export async function verifyMuxSignature(
  header: string | null,
  body: string,
  secret: string,
  nowSeconds = Math.floor(Date.now() / 1000),
): Promise<boolean> {
  if (!header || !secret) return false;
  const parts = Object.fromEntries(
    header.split(",").map((p) => {
      const i = p.indexOf("=");
      return [p.slice(0, i).trim(), p.slice(i + 1).trim()];
    }),
  );
  const t = Number(parts["t"]);
  const v1 = parts["v1"];
  if (!Number.isFinite(t) || !v1) return false;
  if (Math.abs(nowSeconds - t) > SIGNATURE_TOLERANCE_SECONDS) return false;
  const expected = await hmacSha256Hex(secret, `${t}.${body}`);
  return timingSafeEqual(expected, v1);
}

/** Erzeugt eine Signatur (für Tests und lokale Aufrufe). */
export async function signMuxPayload(body: string, secret: string, t: number): Promise<string> {
  return `t=${t},v1=${await hmacSha256Hex(secret, `${t}.${body}`)}`;
}

export interface MuxEvent {
  type: string;
  data?: {
    id?: string;
    passthrough?: string;
    duration?: number;
    playback_ids?: { id: string; policy: string }[];
  };
}

/** Änderung an `videos`, die aus einem Ereignis folgt. */
export type VideoUpdate =
  | {
    videoId: string;
    fields: {
      stream_id: string;
      playback_id: string | null;
      duration_ms: number | null;
      thumbnail_url: string | null;
    };
  }
  | { videoId: string; fields: { status: "removed" } };

const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

/**
 * Übersetzt ein Mux-Ereignis. `passthrough` trägt beim Upload die Video-ID.
 * Der Status (processing -> review -> live) bleibt Sache der Moderation (Meilenstein 4);
 * hier werden nur Stream-Felder gesetzt. Gleiche Ereignisse ergeben dieselbe
 * Änderung, der Webhook ist damit idempotent.
 */
export function mapMuxEvent(event: MuxEvent): VideoUpdate | null {
  const videoId = event.data?.passthrough;
  if (!videoId || !UUID.test(videoId) || !event.data?.id) return null;

  switch (event.type) {
    case "video.asset.ready": {
      const playback = event.data.playback_ids?.find((p) => p.policy === "public") ??
        event.data.playback_ids?.[0];
      const duration = event.data.duration;
      return {
        videoId,
        fields: {
          stream_id: event.data.id,
          playback_id: playback?.id ?? null,
          duration_ms: typeof duration === "number"
            ? Math.min(Math.max(Math.round(duration * 1000), 1), 60000)
            : null,
          thumbnail_url: playback ? `https://image.mux.com/${playback.id}/thumbnail.jpg?time=1` : null,
        },
      };
    }
    case "video.asset.errored":
    case "video.asset.deleted":
      return { videoId, fields: { status: "removed" } };
    default:
      return null;
  }
}
