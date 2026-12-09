import { assertEquals } from "jsr:@std/assert@1";
import { mapMuxEvent, signMuxPayload, verifyMuxSignature } from "./mux.ts";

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

Deno.test("asset.ready setzt Stream-Felder, nicht den Status", () => {
  const update = mapMuxEvent({
    type: "video.asset.ready",
    data: {
      id: "asset-1",
      passthrough: videoId,
      duration: 42.4,
      playback_ids: [{ id: "pb-signed", policy: "signed" }, { id: "pb-1", policy: "public" }],
    },
  });
  assertEquals(update, {
    videoId,
    fields: {
      stream_id: "asset-1",
      playback_id: "pb-1",
      duration_ms: 42400,
      thumbnail_url: "https://image.mux.com/pb-1/thumbnail.jpg?time=1",
    },
  });
});

Deno.test("Dauer wird auf 60 s begrenzt", () => {
  const update = mapMuxEvent({
    type: "video.asset.ready",
    data: { id: "a", passthrough: videoId, duration: 75, playback_ids: [] },
  });
  assertEquals(update && "duration_ms" in update.fields ? update.fields.duration_ms : -1, 60000);
});

Deno.test("Fehler und Löschung entfernen das Video", () => {
  for (const type of ["video.asset.errored", "video.asset.deleted"]) {
    assertEquals(mapMuxEvent({ type, data: { id: "a", passthrough: videoId } }), {
      videoId,
      fields: { status: "removed" },
    });
  }
});

Deno.test("Unbekannte Ereignisse und fremde passthrough-Werte werden ignoriert", () => {
  assertEquals(mapMuxEvent({ type: "video.upload.created", data: { id: "a", passthrough: videoId } }), null);
  assertEquals(mapMuxEvent({ type: "video.asset.ready", data: { id: "a", passthrough: "x; drop" } }), null);
  assertEquals(mapMuxEvent({ type: "video.asset.ready" }), null);
});
