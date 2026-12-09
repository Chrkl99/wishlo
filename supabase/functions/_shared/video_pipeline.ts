// Was passiert, wenn ein Video fertig verarbeitet ist:
//   1. Mit Schnittmarken und Original-Asset: Clip bei Mux anfordern, fertig.
//   2. Sonst: Stream-Felder setzen, automatisch prüfen, Status setzen
//      (ok -> live, review -> Warteschlange, reject -> entfernt).
// Ohne Netzwerk testbar: alle Abhängigkeiten kommen von außen.

import type { MuxApi } from "./mux_api.ts";
import type { ModerationProvider, Verdict } from "./moderation.ts";

export interface VideoRow {
  id: string;
  status: "processing" | "review" | "live" | "removed";
  caption: string | null;
  overlay_text: string | null;
  tags: string[];
  trim_start_ms: number | null;
  trim_end_ms: number | null;
  cover_time_ms: number | null;
}

export const VIDEO_COLUMNS = "id,status,caption,overlay_text,tags,trim_start_ms,trim_end_ms,cover_time_ms";

export interface AssetReady {
  videoId: string;
  /** true, wenn das Asset schon der gekürzte Clip ist */
  clip: boolean;
  assetId: string;
  playbackId: string | null;
  durationMs: number | null;
  aspectRatio: number | null;
}

export interface PipelineDeps {
  loadVideo(id: string): Promise<VideoRow | null>;
  updateVideo(id: string, fields: Record<string, unknown>): Promise<void>;
  applyModeration(id: string, provider: string, verdict: Verdict, reasons: string[]): Promise<string>;
  mux: MuxApi | null;
  moderation: ModerationProvider;
  /** Vorschaubild zu Playback-ID und Zeitpunkt (Sekunden). */
  thumbnailUrl(playbackId: string, seconds: number): string | null;
}

export type PipelineOutcome = "ignored" | "clip_requested" | `moderated:${string}`;

export const muxThumbnail = (playbackId: string, seconds: number) =>
  `https://image.mux.com/${playbackId}/thumbnail.jpg?time=${seconds.toFixed(1)}`;

export async function onAssetReady(deps: PipelineDeps, ev: AssetReady): Promise<PipelineOutcome> {
  const video = await deps.loadVideo(ev.videoId);
  // Nur einmal verarbeiten: Wiederholte Webhooks ändern nichts mehr.
  if (!video || video.status !== "processing") return "ignored";

  const trimmed = video.trim_start_ms !== null && video.trim_end_ms !== null;
  if (trimmed && !ev.clip && deps.mux) {
    await deps.updateVideo(video.id, { stream_id: ev.assetId });
    await deps.mux.createClip(ev.assetId, video.id, video.trim_start_ms!, video.trim_end_ms!);
    return "clip_requested";
  }

  const start = video.trim_start_ms ?? 0;
  const cover = Math.max(((video.cover_time_ms ?? start + 1000) - start) / 1000, 0);
  await deps.updateVideo(video.id, {
    stream_id: ev.assetId,
    playback_id: ev.playbackId,
    duration_ms: ev.durationMs === null ? null : Math.min(Math.max(ev.durationMs, 1), 60000),
    thumbnail_url: ev.playbackId ? deps.thumbnailUrl(ev.playbackId, cover) : null,
  });

  const result = await deps.moderation.check({
    videoId: video.id,
    caption: video.caption,
    overlayText: video.overlay_text,
    tags: video.tags,
    aspectRatio: ev.aspectRatio,
    durationMs: ev.durationMs,
    thumbnailUrl: null,
  });
  const status = await deps.applyModeration(video.id, deps.moderation.name, result.verdict, result.reasons);
  return `moderated:${status}`;
}
