// Mux-Webhook: Signatur prüfen und Ereignisse lesen. Ohne Netzwerk testbar.

import { parseAspectRatio } from "../_shared/moderation.ts";
import { CLIP_SUFFIX } from "../_shared/mux_api.ts";
import type { AssetReady } from "../_shared/video_pipeline.ts";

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
    aspect_ratio?: string;
    playback_ids?: { id: string; policy: string }[];
  };
}

export type ParsedEvent =
  | ({ kind: "ready" } & AssetReady)
  | { kind: "failed"; videoId: string };

const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

/** `passthrough` trägt die Video-ID, bei Clips mit Suffix. */
export function parseMuxEvent(event: MuxEvent): ParsedEvent | null {
  const raw = event.data?.passthrough ?? "";
  const clip = raw.endsWith(CLIP_SUFFIX);
  const videoId = clip ? raw.slice(0, -CLIP_SUFFIX.length) : raw;
  if (!UUID.test(videoId) || !event.data?.id) return null;

  switch (event.type) {
    case "video.asset.ready": {
      const playback = event.data.playback_ids?.find((p) => p.policy === "public") ??
        event.data.playback_ids?.[0];
      const duration = event.data.duration;
      return {
        kind: "ready",
        videoId,
        clip,
        assetId: event.data.id,
        playbackId: playback?.id ?? null,
        durationMs: typeof duration === "number" ? Math.round(duration * 1000) : null,
        aspectRatio: parseAspectRatio(event.data.aspect_ratio),
      };
    }
    case "video.asset.errored":
      return { kind: "failed", videoId };
    default:
      return null;
  }
}
