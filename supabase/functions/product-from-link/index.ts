// "Produkt per Link": liest Titel, Marke, Bild und EAN aus einer Shop-Seite und
// legt das Produkt an (oder findet es über EAN bzw. Link wieder).
import { fetchPage } from "../_shared/fetch_page.ts";
import { canonicalUrl, parseProductPage } from "../_shared/product_page.ts";
import { corsHeaders, errorResponse, json, Rest } from "../_shared/rest.ts";

interface ProductRow {
  id: string;
  title: string;
  brand: string | null;
  gtin: string | null;
  category_slug: string | null;
  image_url: string | null;
}
const COLUMNS = "id,title,brand,gtin,category_slug,image_url";

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: corsHeaders });
  if (req.method !== "POST") return json(405, { code: "method_not_allowed" });
  const authorization = req.headers.get("Authorization");
  if (!authorization) return json(401, { code: "not_signed_in" });

  let raw: unknown;
  try {
    raw = (await req.json())?.url;
  } catch {
    return json(400, { code: "22023", hint: "url" });
  }
  const url = typeof raw === "string" ? canonicalUrl(raw) : null;
  if (!url) return json(400, { code: "22023", hint: "url" });

  try {
    // Prüft Anmeldung und Tageslimit
    await Rest.asUser(authorization).rpc("register_product_link_request", { p_url: url });
    const db = Rest.service();

    const known = await db.select<ProductRow>(
      "products",
      `source_url=eq.${encodeURIComponent(url)}&select=${COLUMNS}`,
    );
    if (known[0]) return json(200, { product: known[0], created: false });

    let page: Awaited<ReturnType<typeof fetchPage>>;
    try {
      page = await fetchPage(url);
    } catch {
      page = null;
    }
    const parsed = page ? parseProductPage(page.html, page.finalUrl) : null;
    if (!parsed) return json(422, { code: "22023", hint: "unreadable_page" });

    if (parsed.gtin) {
      const byGtin = await db.select<ProductRow>("products", `gtin=eq.${parsed.gtin}&select=${COLUMNS}`);
      if (byGtin[0]) return json(200, { product: byGtin[0], created: false });
    }

    const product = await db.insert<ProductRow>("products", {
      title: parsed.title,
      brand: parsed.brand,
      gtin: parsed.gtin,
      image_url: parsed.imageUrl,
      source_url: url,
    }, "source_url");
    return json(200, { product, created: true });
  } catch (e) {
    return errorResponse(e);
  }
});
