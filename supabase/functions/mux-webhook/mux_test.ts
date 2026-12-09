import { assertEquals } from "jsr:@std/assert@1";
import { parseMuxEvent, signMuxPayload, verifyMuxSignature } from "./mux.ts";

const secret = "test-secret";
const videoId = "d0000000-0000-4000-8000-000000000001";

Deno.test("gültige Signatur wird akzeptiert", async () => {
  const body = '{"type":"video.asset.ready"}';
  const header = await signMuxPayload(body, secret, 1_000_000);
  assertEquals(await verifyMuxSignature(header, body, secret, 1_000_010), true);
});

Deno.test("veränderter Inhalt, falsches Secret und alte Zeitstempel werden abgelehnt", async () => {
  const body = '{"type":"video.asset.ready"}';
  const header = await signMuxPayload(body, secret, 1_000_000);
  assertEquals(await verifyMuxSignature(header, body + " ", secret, 1_000_000), false);
  assertEquals(await verifyMuxSignature(header, body, "anderes", 1_000_000), false);
  assertEquals(await verifyMuxSignature(header, body, secret, 1_000_000 + 301), false);
  assertEquals(await verifyMuxSignature(null, body, secret), false);
  assertEquals(await verifyMuxSignature("kaputt", body, secret), false);
});

Deno.test("asset.ready: öffentliche Playback-ID, Dauer, Seitenverhältnis", () => {
  assertEquals(
    parseMuxEvent({
      type: "video.asset.ready",
      data: {
        id: "asset-1",
        passthrough: videoId,
        duration: 42.4,
        aspect_ratio: "9:16",
        playback_ids: [{ id: "pb-signed", policy: "signed" }, { id: "pb-1", policy: "public" }],
      },
    }),
    {
      kind: "ready",
      videoId,
      clip: false,
      assetId: "asset-1",
      playbackId: "pb-1",
      durationMs: 42400,
      aspectRatio: 0.5625,
    },
  );
});

Deno.test("Clips werden am Suffix erkannt", () => {
  const ev = parseMuxEvent({ type: "video.asset.ready", data: { id: "a", passthrough: `${videoId}:clip` } });
  assertEquals(ev?.kind === "ready" && ev.clip && ev.videoId, videoId);
});

Deno.test("Fehler bei der Verarbeitung", () => {
  assertEquals(parseMuxEvent({ type: "video.asset.errored", data: { id: "a", passthrough: videoId } }), {
    kind: "failed",
    videoId,
  });
});

Deno.test("Unbekannte Ereignisse und fremde passthrough-Werte werden ignoriert", () => {
  assertEquals(
    parseMuxEvent({ type: "video.upload.created", data: { id: "a", passthrough: videoId } }),
    null,
  );
  assertEquals(parseMuxEvent({ type: "video.asset.ready", data: { id: "a", passthrough: "x; drop" } }), null);
  assertEquals(parseMuxEvent({ type: "video.asset.ready" }), null);
});
