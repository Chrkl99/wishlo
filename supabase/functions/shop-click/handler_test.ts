import { assertEquals, assertRejects } from "jsr:@std/assert@1";
import { NoNetwork, SkimlinksNetwork } from "../_shared/affiliate.ts";
import { type ClickDeps, handleClick, parseClickRequest, type Resolved } from "./handler.ts";

const V = "d0000000-0000-4000-8000-000000000001";
const L = "e0000000-0000-4000-8000-000000000001";
const P = "b0000000-0000-4000-8000-000000000001";

Deno.test("Anfrage: Video oder Link nötig, Profil nur mit Einwilligung", () => {
  assertEquals(parseClickRequest({ video_id: V, profile_id: P, consent: true }), {
    videoId: V,
    linkId: null,
    profileId: P,
  });
  assertEquals(parseClickRequest({ link_id: L, profile_id: P }), { videoId: null, linkId: L, profileId: null });
  assertEquals(parseClickRequest({ video_id: V, profile_id: P, consent: "yes" })?.profileId, null);
  assertEquals(parseClickRequest({}), null);
  assertEquals(parseClickRequest({ video_id: "kaputt" }), null);
  assertEquals(parseClickRequest({ video_id: V, link_id: "kaputt" }), null);
  assertEquals(parseClickRequest(null), null);
});

function deps(resolved: Resolved, network = new NoNetwork() as ClickDeps["network"]) {
  const recorded: unknown[] = [];
  const d: ClickDeps = {
    resolve: () => Promise.resolve(resolved),
    record: (id, r, net, url) => {
      recorded.push({ id, video: r.video_id, net, url });
      return Promise.resolve();
    },
    network,
    amazonTag: "wishlo-21",
    newId: () => "11111111-1111-4111-8111-111111111111",
  };
  return { d, recorded };
}

Deno.test("Klick: Provisionslink gebaut und mit Klick-ID gespeichert", async () => {
  const { d, recorded } = deps(
    { kind: "wishlo", url: "https://shop.example/a?utm_source=x", host: "shop.example", asin: null, video_id: V },
    new SkimlinksNetwork({ siteId: "S1" }),
  );
  const { url } = await handleClick(d, { videoId: V, linkId: null, profileId: null });
  assertEquals(new URL(url).searchParams.get("xcust"), "11111111-1111-4111-8111-111111111111");
  assertEquals(recorded, [{ id: "11111111-1111-4111-8111-111111111111", video: V, net: "skimlinks", url }]);
});

Deno.test("Gesponserter Klick: Ziel unverändert, aber gezählt", async () => {
  const link = "https://brand.example/p?ref=eva";
  const { d, recorded } = deps({ kind: "sponsored", url: link, host: "brand.example", asin: null, video_id: V });
  assertEquals(await handleClick(d, { videoId: V, linkId: null, profileId: null }), { url: link });
  assertEquals(recorded.length, 1);
});

Deno.test("Nicht sichtbar: Fehler, nichts gespeichert", async () => {
  const { d, recorded } = deps({ kind: "wishlo", url: "", host: "", asin: null });
  d.resolve = () => Promise.reject(new Error("video not found"));
  await assertRejects(() => handleClick(d, { videoId: V, linkId: null, profileId: null }));
  assertEquals(recorded, []);
});
