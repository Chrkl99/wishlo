// "Produkt per Link": liest Titel, Marke, Bild und EAN aus einer Shop-Seite und
// legt das Produkt an (oder findet es über EAN bzw. Link wieder).
import { canonicalUrl, isPublicHost, parseProductPage } from "../_shared/product_page.ts";
import { corsHeaders, errorResponse, json, Rest } from "../_shared/rest.ts";

const MAX_BYTES = 1_500_000;
const TIMEOUT_MS = 6000;
const MAX_REDIRECTS = 3;

interface ProductRow {
  id: string;
  title: string;
  brand: string | null;
  gtin: string | null;
  category_slug: string | null;
  image_url: string | null;
}
const COLUMNS = "id,title,brand,gtin,category_slug,image_url";

async function fetchPage(start: string): Promise<{ html: string; finalUrl: string } | null> {
  let url = start;
  for (let i = 0; i <= MAX_REDIRECTS; i++) {
    const res = await fetch(url, {
      redirect: "manual",
      signal: AbortSignal.timeout(TIMEOUT_MS),
      headers: { "User-Agent": "WishloBot/1.0 (+product preview)", Accept: "text/html" },
    });
    if (res.status >= 300 && res.status < 400) {
      const next = res.headers.get("location");
      const target = next ? canonicalUrl(new URL(next, url).toString()) : null;
      if (!target || !isPublicHost(new URL(target).hostname)) return null;
      url = target;
      continue;
    }
    if (!res.ok || !(res.headers.get("content-type") ?? "").includes("html")) return null;
    const reader = res.body?.getReader();
    if (!reader) return null;
    const chunks: Uint8Array[] = [];
    let size = 0;
    while (size < MAX_BYTES) {
      const { done, value } = await reader.read();
      if (done) break;
      chunks.push(value);
      size += value.length;
    }
    await reader.cancel().catch(() => {});
    const bytes = new Uint8Array(size);
    let offset = 0;
    for (const c of chunks) {
      bytes.set(c.subarray(0, Math.min(c.length, size - offset)), offset);
      offset += c.length;
    }
    return { html: new TextDecoder().decode(bytes), finalUrl: url };
  }
  return null;
}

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
