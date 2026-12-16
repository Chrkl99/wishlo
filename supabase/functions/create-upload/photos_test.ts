import { assertEquals, assertRejects } from "jsr:@std/assert@1";
import { RuleBasedModeration } from "../_shared/moderation.ts";
import { finishPhotoUpload, ImagesMissing, type PhotoDeps, sortImages } from "./photos.ts";
import { toPhotoParams } from "./params.ts";

function deps(files: string[], expected = 2) {
  const calls: { complete?: string[]; moderation?: string } = {};
  const d: PhotoDeps = {
    pendingCount: () => Promise.resolve(expected),
    listImages: () => Promise.resolve(files),
    publicUrl: (p) => `https://cdn.example/post-images/${p}`,
    complete: (_id, urls) => {
      calls.complete = urls;
      return Promise.resolve();
    },
    loadTexts: () => Promise.resolve({ caption: "Ideen fürs Bad", overlay_text: null, tags: [] }),
    applyModeration: (_id, _p, verdict) => {
      calls.moderation = verdict;
      return Promise.resolve(verdict === "ok" ? "live" : "review");
    },
    moderation: new RuleBasedModeration(),
  };
  return { d, calls };
}

Deno.test("Bilder in Reihenfolge der Nummern", () => {
  assertEquals(sortImages(["10.jpg", "2.jpg", "1.jpg"]), ["1.jpg", "2.jpg", "10.jpg"]);
});

Deno.test("Abschluss: URLs übernehmen und prüfen", async () => {
  const { d, calls } = deps(["2.jpg", "1.jpg"]);
  const status = await finishPhotoUpload(d, "v1");
  assertEquals(calls.complete, [
    "https://cdn.example/post-images/v1/1.jpg",
    "https://cdn.example/post-images/v1/2.jpg",
  ]);
  assertEquals(typeof status, "string");
});

Deno.test("Fehlende Bilder: kein Abschluss", async () => {
  const { d, calls } = deps(["1.jpg"]);
  await assertRejects(() => finishPhotoUpload(d, "v1"), ImagesMissing);
  assertEquals(calls.complete, undefined);
});

Deno.test("Foto-Parameter ohne Länge und Auflösung", () => {
  assertEquals(toPhotoParams({ kind: "wishlo", links: ["https://a.example/x"], imageCount: 3, caption: "x" }), {
    p_kind: "wishlo",
    p_links: ["https://a.example/x"],
    p_image_count: 3,
    p_brand: null,
    p_discount_code: null,
    p_caption: "x",
    p_overlay_text: null,
    p_category_slug: null,
    p_occasions: [],
    p_age_groups: [],
    p_tags: [],
  });
  assertEquals(toPhotoParams({ kind: "wishlo" }), null);
});
