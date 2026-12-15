// Shop-Links eines Uploads prüfen (vor dem Speichern): liest Produktname, Bild,
// Preis, Währung, Verfügbarkeit und EAN aus. Amazon nur über die offizielle
// Schnittstelle (ASIN). Ergebnisse landen in link_checks; begin_creator_upload
// übernimmt sie von dort – Preise kommen nie aus der App.
import { amazonFromEnv } from "../_shared/amazon.ts";
import { fetchPage, isSafeHost, TIMEOUT_MS } from "../_shared/fetch_page.ts";
import { isPublicHost } from "../_shared/product_page.ts";
import { corsHeaders, errorResponse, json, Rest } from "../_shared/rest.ts";
import { parseCheckRequest } from "../_shared/shop_link.ts";
import { checkLinks } from "./handler.ts";

async function resolveRedirect(url: string): Promise<string | null> {
  if (!(await isSafeHost(new URL(url).hostname))) return null;
  const res = await fetch(url, {
    method: "HEAD",
    redirect: "manual",
    signal: AbortSignal.timeout(TIMEOUT_MS),
    headers: { "User-Agent": "WishloBot/1.0 (+product preview)" },
  });
  await res.body?.cancel();
  const next = res.headers.get("location");
  if (!next) return null;
  const target = new URL(next, url);
  return isPublicHost(target.hostname) ? target.toString() : null;
}

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: corsHeaders });
  if (req.method !== "POST") return json(405, { code: "method_not_allowed" });
  const authorization = req.headers.get("Authorization");
  if (!authorization) return json(401, { code: "not_signed_in" });

  let input: ReturnType<typeof parseCheckRequest>;
  try {
    input = parseCheckRequest(await req.json());
  } catch {
    input = null;
  }
  if (!input) return json(400, { code: "22023", hint: "links" });

  const user = Rest.asUser(authorization);
  const db = Rest.service();
  try {
    const checks = await checkLinks(
      {
        begin: (url) => user.rpc<string>("begin_link_check", { p_url: url }),
        store: async (profileId, c) => {
          await db.insert("link_checks", {
            profile_id: profileId,
            input_url: c.inputUrl,
            normalized_url: c.normalizedUrl,
            host: c.host || "-",
            merchant: c.merchant || null,
            asin: c.asin,
            title: c.title,
            brand: c.brand,
            image_url: c.imageUrl,
            gtin: c.gtin,
            price_cents: c.priceCents,
            currency: c.currency,
            availability: c.availability,
            status: c.status,
            error: c.error,
          });
        },
        // Fehler landen in den Function-Logs (ohne Nutzerdaten)
        log: (message, extra) => console.warn(JSON.stringify({ message, ...extra })),
        fetchPage: (url) => fetchPage(url),
        resolveRedirect,
        amazon: amazonFromEnv(),
      },
      input.urls,
      input.kind,
    );
    return json(200, { checks });
  } catch (e) {
    return errorResponse(e);
  }
});
