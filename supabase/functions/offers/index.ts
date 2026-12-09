// "Wo am günstigsten?": liefert Angebote aus dem Zwischenspeicher und ruft sie
// bei Bedarf (älter als offers_cache_ttl_hours) neu ab – idealo oder Mock.
import { priceSourceFromEnv, type ProductRef } from "../_shared/price_source.ts";
import { corsHeaders, errorResponse, json, Rest } from "../_shared/rest.ts";
import { loadOffers, type OfferRow } from "./handler.ts";

const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;
const source = priceSourceFromEnv();

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: corsHeaders });
  if (req.method !== "POST") return json(405, { code: "method_not_allowed" });
  const authorization = req.headers.get("Authorization");
  if (!authorization) return json(401, { code: "not_signed_in" });

  let productId: unknown;
  let country: unknown;
  try {
    ({ product_id: productId, country = "DE" } = await req.json());
  } catch {
    return json(400, { code: "22023", hint: "body" });
  }
  if (typeof productId !== "string" || !UUID.test(productId)) {
    return json(400, { code: "22023", hint: "product_id" });
  }
  if (typeof country !== "string" || !/^[A-Za-z]{2}$/.test(country)) {
    return json(400, { code: "22023", hint: "country" });
  }

  const user = Rest.asUser(authorization);
  const db = Rest.service();
  try {
    const result = await loadOffers(
      {
        claim: (p, c) => user.rpc<string>("request_offer_refresh", { p_product_id: p, p_country: c }),
        loadProduct: async (p, c) => {
          const [row] = await db.select<Omit<ProductRef, "knownBestCents">>(
            "products",
            `id=eq.${p}&select=id,title,brand,gtin`,
          );
          if (!row) return null;
          const [best] = await db.select<{ total_cents: number }>(
            "product_best_prices",
            `product_id=eq.${p}&country=eq.${c}&select=total_cents`,
          );
          return { ...row, knownBestCents: best?.total_cents ?? null };
        },
        store: async (p, c, s, offers, error) => {
          await db.rpc("store_offers", {
            p_product_id: p,
            p_country: c,
            p_source: s,
            p_offers: offers,
            p_error: error,
          });
        },
        read: (p, c) => user.rpc<OfferRow[]>("get_offers", { p_product_id: p, p_country: c }),
        source,
        timeoutMs: 6000,
      },
      productId,
      country.toUpperCase(),
    );
    return json(200, { ...result, source: source.name });
  } catch (e) {
    return errorResponse(e);
  }
});
