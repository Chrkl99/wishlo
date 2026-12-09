// Preisquellen für den Preisvergleich. Die App kennt nur das eigene Backend;
// die Quelle (idealo, Mock, später andere) ist hier austauschbar.

export interface ProductRef {
  id: string;
  title: string;
  brand: string | null;
  gtin: string | null;
  /** Zuletzt bekannter Bestpreis (Mock nutzt ihn, damit Preise stimmig bleiben). */
  knownBestCents: number | null;
}

/** Ein Angebot in der Form, die `store_offers` erwartet (Beträge in Cent). */
export interface SourceOffer {
  merchant: string;
  price_cents: number;
  shipping_cents: number;
  currency: string;
  delivery_time: string | null;
  url: string;
  affiliate_url: string | null;
}

export interface PriceSource {
  readonly name: string;
  fetchOffers(product: ProductRef, country: string, signal: AbortSignal): Promise<SourceOffer[]>;
}

export class PriceSourceError extends Error {}

const MAX_OFFERS = 30;

/** Euro-Beträge aus Zahlen oder Texten ("129,99", "129.99", 129.99) in Cent. */
export function toCents(value: unknown): number | null {
  if (typeof value === "number") {
    return Number.isFinite(value) && value >= 0 ? Math.round(value * 100) : null;
  }
  if (typeof value !== "string") return null;
  const s = value.replace(/[^\d,.-]/g, "");
  if (!/^\d{1,7}([.,]\d{1,2})?$/.test(s)) return null;
  return Math.round(Number(s.replace(",", ".")) * 100);
}

export function isHttpsUrl(value: unknown): value is string {
  if (typeof value !== "string" || value.length > 2000) return false;
  try {
    return new URL(value).protocol === "https:";
  } catch {
    return false;
  }
}

/**
 * Affiliate-Link aus einer Vorlage, z. B.
 * `https://partner.example/click?pid=123&url={url}`. Ohne gültige Vorlage: null.
 */
export function affiliateUrl(url: string, template: string | null | undefined): string | null {
  if (!template || !template.includes("{url}")) return null;
  const built = template.replaceAll("{url}", encodeURIComponent(url));
  return isHttpsUrl(built) ? built : null;
}

/** Säubert und begrenzt Angebote einer Quelle; Ungültiges fällt still heraus. */
export function sanitizeOffers(offers: SourceOffer[]): SourceOffer[] {
  const seen = new Set<string>();
  return offers
    .filter((o) =>
      o.merchant.trim().length > 0 && o.merchant.trim().length <= 100 &&
      Number.isInteger(o.price_cents) && o.price_cents >= 0 && o.price_cents < 1e9 &&
      Number.isInteger(o.shipping_cents) && o.shipping_cents >= 0 && o.shipping_cents < 1e7 &&
      /^[A-Z]{3}$/.test(o.currency) && isHttpsUrl(o.url) &&
      (o.affiliate_url === null || isHttpsUrl(o.affiliate_url))
    )
    .map((o) => ({
      ...o,
      merchant: o.merchant.trim(),
      delivery_time: o.delivery_time?.trim().slice(0, 60) || null,
    }))
    .sort((a, b) => (a.price_cents + a.shipping_cents) - (b.price_cents + b.shipping_cents))
    // je Händler nur das günstigste Angebot
    .filter((o) => (seen.has(o.merchant) ? false : (seen.add(o.merchant), true)))
    .slice(0, MAX_OFFERS);
}

// ---------------------------------------------------------------------------
// Mock: deterministische Angebote, solange kein idealo-Schlüssel eingerichtet ist.
// ---------------------------------------------------------------------------

const MOCK_MERCHANTS: [name: string, factor: number, shipping: number, delivery: string][] = [
  ["Shop Nord", 1.0, 0, "1–2 Tage"],
  ["Shop Süd", 0.97, 495, "3–5 Tage"],
  ["Spielwelt", 1.04, 0, "1–2 Tage"],
  ["Wohnwerk", 1.08, 395, "2–4 Tage"],
  ["Sportlager", 0.99, 299, "2–3 Tage"],
];

function hash(s: string): number {
  let h = 2166136261;
  for (let i = 0; i < s.length; i++) {
    h ^= s.charCodeAt(i);
    h = Math.imul(h, 16777619);
  }
  return h >>> 0;
}

export class MockPriceSource implements PriceSource {
  readonly name = "mock";

  constructor(private readonly affiliateTemplate: string | null = null) {}

  fetchOffers(product: ProductRef): Promise<SourceOffer[]> {
    const h = hash(product.id);
    const count = 2 + (h % 3); // 2–4 Händler
    const start = h % MOCK_MERCHANTS.length;
    const chosen = Array.from(
      { length: count },
      (_, i) => MOCK_MERCHANTS[(start + i) % MOCK_MERCHANTS.length],
    );
    // Grundpreis so wählen, dass der günstigste Gesamtpreis dem bekannten entspricht –
    // sonst wanderte "Preis ab" mit jedem Abruf.
    const best = product.knownBestCents ?? 1499 + (h % 18500);
    const minFactor = Math.min(...chosen.map(([, factor]) => factor));
    const base = best / minFactor;
    const offers: SourceOffer[] = [];
    for (const [merchant, factor, shipping, delivery] of chosen) {
      const total = factor === minFactor ? best : Math.round(base * factor);
      const price = Math.max(0, total - shipping);
      const slug = merchant.toLowerCase().replace(/[^a-z]+/g, "-");
      const url = `https://example.com/mock/${slug}/${product.id}`;
      offers.push({
        merchant,
        price_cents: price,
        shipping_cents: Math.min(shipping, total),
        currency: "EUR",
        delivery_time: delivery,
        url,
        affiliate_url: affiliateUrl(url, this.affiliateTemplate),
      });
    }
    return Promise.resolve(sanitizeOffers(offers));
  }
}

// ---------------------------------------------------------------------------
// idealo
// ACHTUNG: Endpunkt und Antwortformat sind Annahmen, bis die Doku des
// freigegebenen Zugangs vorliegt (siehe docs/TODO-keys.md). Die Zuordnung steckt
// komplett in mapIdealoOffers, damit nur diese Funktion angepasst werden muss.
// ---------------------------------------------------------------------------

export interface IdealoConfig {
  apiUrl: string;
  apiKey: string;
  partnerId: string | null;
  affiliateTemplate: string | null;
}

/** Erwartet `{ offers: [{ shopName, price, shippingCosts, currency, deliveryTime, url, clickoutUrl }] }`. */
export function mapIdealoOffers(body: unknown, affiliateTemplate: string | null): SourceOffer[] {
  const list = (body as { offers?: unknown })?.offers;
  if (!Array.isArray(list)) throw new PriceSourceError("unexpected idealo response");
  const offers: SourceOffer[] = [];
  for (const raw of list) {
    const o = raw as Record<string, unknown>;
    const price = toCents(o.price);
    const shipping = o.shippingCosts == null ? 0 : toCents(o.shippingCosts);
    const url = o.url;
    if (typeof o.shopName !== "string" || price === null || shipping === null || !isHttpsUrl(url)) continue;
    const clickout = isHttpsUrl(o.clickoutUrl) ? o.clickoutUrl : null;
    offers.push({
      merchant: o.shopName,
      price_cents: price,
      shipping_cents: shipping,
      currency: typeof o.currency === "string" ? o.currency.toUpperCase() : "EUR",
      delivery_time: typeof o.deliveryTime === "string" ? o.deliveryTime : null,
      url,
      affiliate_url: clickout ?? affiliateUrl(url, affiliateTemplate),
    });
  }
  return sanitizeOffers(offers);
}

export class IdealoPriceSource implements PriceSource {
  readonly name = "idealo";

  constructor(
    private readonly config: IdealoConfig,
    private readonly fetchFn: typeof fetch = fetch,
  ) {}

  async fetchOffers(product: ProductRef, country: string, signal: AbortSignal): Promise<SourceOffer[]> {
    // Ohne EAN wäre die Zuordnung unsicher; lieber keine Angebote als falsche.
    if (!product.gtin) return [];
    const url = new URL(
      "offers",
      this.config.apiUrl.endsWith("/") ? this.config.apiUrl : `${this.config.apiUrl}/`,
    );
    url.searchParams.set("gtin", product.gtin);
    url.searchParams.set("country", country);
    if (this.config.partnerId) url.searchParams.set("partnerId", this.config.partnerId);
    const res = await this.fetchFn(url, {
      headers: { Authorization: `Bearer ${this.config.apiKey}`, Accept: "application/json" },
      signal,
    });
    if (res.status === 404) return [];
    if (!res.ok) throw new PriceSourceError(`idealo ${res.status}`);
    return mapIdealoOffers(await res.json(), this.config.affiliateTemplate);
  }
}

/** idealo, wenn Schlüssel und Adresse gesetzt sind, sonst Mock. */
export function priceSourceFromEnv(
  env: (k: string) => string | undefined = (k) => Deno.env.get(k),
): PriceSource {
  const apiKey = env("IDEALO_API_KEY");
  const apiUrl = env("IDEALO_API_URL");
  const affiliateTemplate = env("AFFILIATE_URL_TEMPLATE") || null;
  if (apiKey && apiUrl && isHttpsUrl(apiUrl)) {
    return new IdealoPriceSource({
      apiKey,
      apiUrl,
      partnerId: env("IDEALO_PARTNER_ID") || null,
      affiliateTemplate,
    });
  }
  return new MockPriceSource(affiliateTemplate);
}
