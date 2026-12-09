import { assertEquals } from "jsr:@std/assert@1";
import { toUploadParams } from "./params.ts";

Deno.test("App-Eingaben werden zu RPC-Parametern", () => {
  assertEquals(
    toUploadParams({
      productId: "c1",
      sourceMs: 45000.4,
      trimStartMs: 1000,
      trimEndMs: 31000,
      caption: "Hallo",
      tags: ["a", 3 as unknown as string],
      isAd: true,
      occasions: ["birthday"],
    }),
    {
      p_product_id: "c1",
      p_source_ms: 45000,
      p_trim_start_ms: 1000,
      p_trim_end_ms: 31000,
      p_cover_time_ms: null,
      p_caption: "Hallo",
      p_overlay_text: null,
      p_category_slug: null,
      p_occasions: ["birthday"],
      p_age_groups: [],
      p_price_range: null,
      p_tags: ["a"],
      p_is_ad: true,
    },
  );
});

Deno.test("Ohne Produkt oder Länge kein Upload", () => {
  assertEquals(toUploadParams({ sourceMs: 1000 }), null);
  assertEquals(toUploadParams({ productId: "c1" }), null);
});
