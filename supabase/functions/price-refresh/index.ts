// Täglicher Preisabruf für alle Shop-Links von Live-Videos (nachts alle 15 min
// per pg_cron + pg_net, siehe Migration 20261220000400_prices.sql). Nur mit
// CRON_SECRET. Fehlschlag oder nicht lieferbar: Preis wird ausgeblendet.
import { amazonFromEnv } from "../_shared/amazon.ts";
import { fetchPage } from "../_shared/fetch_page.ts";
import { json, Rest } from "../_shared/rest.ts";
import { captureException } from "../_shared/sentry.ts";
import { DEFAULT_OPTIONS, type DueLink, refreshPrices } from "./handler.ts";
import { isMockShop, mockShopPage } from "./mock_shop.ts";

const amazon = amazonFromEnv();
const allowMock = Deno.env.get("ALLOW_MOCK_PRICES") === "1";

Deno.serve(async (req) => {
  if (req.method !== "POST") return json(405, { error: "method_not_allowed" });
  const secret = Deno.env.get("CRON_SECRET") ?? Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
  if (!secret || req.headers.get("Authorization") !== `Bearer ${secret}`) {
    return json(401, { error: "unauthorized" });
  }
  const db = Rest.service();
  try {
    const summary = await refreshPrices({
      claim: (limit) => db.rpc<DueLink[]>("price_refresh_claim", { p_limit: limit }),
      store: async (r) => {
        await db.rpc("price_refresh_store", {
          p_url: r.url,
          p_status: r.status,
          p_price_cents: r.priceCents,
          p_currency: r.currency,
          p_availability: r.availability,
          p_error: r.error,
          p_source: r.source,
          p_duration_ms: r.durationMs,
        });
      },
      release: async (urls) => {
        await db.rpc("price_refresh_release", { p_urls: urls });
      },
      sleep: (ms) => new Promise((resolve) => setTimeout(resolve, ms)),
      now: () => Date.now(),
      sourceOf: (host) => (allowMock && isMockShop(host) ? "mock" : "page"),
      // Lokal: Beispiel-Shops (example.com, *.example) liefern feste Testseiten
      fetchPage: (url) =>
        allowMock && isMockShop(new URL(url).hostname)
          ? Promise.resolve({ html: mockShopPage(url), finalUrl: url })
          : fetchPage(url),
      resolveRedirect: () => Promise.resolve(null),
      amazon,
    }, DEFAULT_OPTIONS);
    // Kurzes Protokoll ohne Nutzerdaten
    console.log(JSON.stringify({ function: "price-refresh", ...summary }));
    return json(200, summary);
  } catch (e) {
    void captureException(e, { function: "price-refresh" });
    return json(500, { error: "failed" });
  }
});
