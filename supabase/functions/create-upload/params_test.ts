import { assertEquals } from "jsr:@std/assert@1";
import { toUploadParams } from "./params.ts";

Deno.test("App-Eingaben werden zu RPC-Parametern", () => {
  assertEquals(
    toUploadParams({
      kind: "sponsored",
      links: ["https://brand.example/x?code=A", 3 as unknown as string],
      brand: "Marke",
      discountCode: "EVA10",
      sourceMs: 45000.4,
      width: 1080,
      height: 1920,
      trimStartMs: 1000,
      trimEndMs: 31000,
      caption: "Hallo",
      tags: ["a", 3 as unknown as string],
      occasions: ["birthday"],
    }),
    {
      p_kind: "sponsored",
      p_links: ["https://brand.example/x?code=A"],
      p_source_ms: 45000,
      p_width: 1080,
      p_height: 1920,
      p_brand: "Marke",
      p_discount_code: "EVA10",
      p_trim_start_ms: 1000,
      p_trim_end_ms: 31000,
      p_cover_time_ms: null,
      p_caption: "Hallo",
      p_overlay_text: null,
      p_category_slug: null,
      p_occasions: ["birthday"],
      p_age_groups: [],
      p_tags: ["a"],
    },
  );
});

Deno.test("Ohne Videoart, Länge oder Auflösung kein Upload", () => {
  const ok = { kind: "wishlo", sourceMs: 20000, width: 1080, height: 1920 };
  assertEquals(toUploadParams(ok)?.p_kind, "wishlo");
  assertEquals(toUploadParams({ ...ok, kind: "katalog" }), null);
  assertEquals(toUploadParams({ ...ok, sourceMs: undefined }), null);
  assertEquals(toUploadParams({ ...ok, width: undefined }), null);
});

Deno.test("Höchstens drei Links werden weitergereicht", () => {
  const p = toUploadParams({ kind: "wishlo", sourceMs: 20000, width: 1080, height: 1920, links: ["a", "b", "c", "d"] });
  assertEquals(p?.p_links, ["a", "b", "c"]);
});
