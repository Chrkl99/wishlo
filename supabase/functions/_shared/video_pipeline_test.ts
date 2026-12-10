import { assertEquals } from "jsr:@std/assert@1";
import { RuleBasedModeration } from "./moderation.ts";
import type { MuxApi } from "./mux_api.ts";
import {
  type AssetReady,
  muxThumbnail,
  onAssetReady,
  type PipelineDeps,
  type VideoRow,
} from "./video_pipeline.ts";

function setup(video: Partial<VideoRow> | null, withMux = true) {
  const row: VideoRow | null = video === null ? null : {
    id: "v1",
    status: "processing",
    caption: "Schöner Rucksack",
    overlay_text: null,
    tags: [],
    trim_start_ms: null,
    trim_end_ms: null,
    cover_time_ms: null,
    ...video,
  };
  const updates: Record<string, unknown>[] = [];
  const clips: unknown[][] = [];
  const verdicts: string[] = [];
  const mux: MuxApi = {
    createDirectUpload: () => Promise.reject(new Error("unused")),
    deleteAsset: () => Promise.resolve(),
    createClip: (...args) => {
      clips.push(args);
      return Promise.resolve();
    },
  };
  const deps: PipelineDeps = {
    loadVideo: () => Promise.resolve(row),
    updateVideo: (_, f) => {
      updates.push(f);
      return Promise.resolve();
    },
    applyModeration: (_, __, verdict) => {
      verdicts.push(verdict);
      return Promise.resolve(verdict === "ok" ? "live" : verdict === "review" ? "review" : "removed");
    },
    mux: withMux ? mux : null,
    moderation: new RuleBasedModeration(),
    thumbnailUrl: muxThumbnail,
  };
  return { deps, updates, clips, verdicts };
}

const ready: AssetReady = {
  videoId: "v1",
  clip: false,
  assetId: "asset-1",
  playbackId: "pb-1",
  durationMs: 20000,
  aspectRatio: 0.5625,
};

Deno.test("ungekürzt: Stream-Felder setzen, prüfen, live", async () => {
  const t = setup({ cover_time_ms: 4000 });
  assertEquals(await onAssetReady(t.deps, ready), "moderated:live");
  assertEquals(t.updates[0], {
    stream_id: "asset-1",
    playback_id: "pb-1",
    duration_ms: 20000,
    thumbnail_url: "https://image.mux.com/pb-1/thumbnail.jpg?time=4.0",
  });
  assertEquals(t.clips, []);
});

Deno.test("mit Schnittmarken: erst Clip anfordern, dann den Clip prüfen", async () => {
  const t = setup({ trim_start_ms: 10000, trim_end_ms: 40000, cover_time_ms: 12500 });
  assertEquals(await onAssetReady(t.deps, ready), "clip_requested");
  assertEquals(t.clips, [["asset-1", "v1", 10000, 40000]]);
  assertEquals(t.verdicts, []);

  assertEquals(
    await onAssetReady(t.deps, { ...ready, clip: true, assetId: "clip-1", playbackId: "pb-2" }),
    "moderated:live",
  );
  assertEquals(t.updates.at(-1)?.thumbnail_url, "https://image.mux.com/pb-2/thumbnail.jpg?time=2.5");
});

Deno.test("Querformat landet in der Prüfung", async () => {
  const t = setup({});
  assertEquals(await onAssetReady(t.deps, { ...ready, aspectRatio: 16 / 9 }), "moderated:review");
});

Deno.test("Wiederholte Webhooks und unbekannte Videos ändern nichts", async () => {
  const done = setup({ status: "live" });
  assertEquals(await onAssetReady(done.deps, ready), "ignored");
  assertEquals(done.updates, []);
  assertEquals(await onAssetReady(setup(null).deps, ready), "ignored");
});

Deno.test("Ohne Mux (Mock) wird auch mit Schnittmarken direkt geprüft", async () => {
  const t = setup({ trim_start_ms: 0, trim_end_ms: 30000 }, false);
  assertEquals(await onAssetReady(t.deps, ready), "moderated:live");
});
