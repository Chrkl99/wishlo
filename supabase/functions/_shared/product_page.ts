// Produktdaten aus einer Shop-Seite lesen (Open Graph + JSON-LD) und
// Links auf Sicherheit prüfen (kein Zugriff auf interne Adressen).

export interface PageProduct {
  title: string;
  brand: string | null;
  imageUrl: string | null;
  gtin: string | null;
}

const decode = (s: string) =>
  s.replace(/&amp;/g, "&").replace(/&quot;/g, '"').replace(/&#39;|&apos;/g, "'")
    .replace(/&lt;/g, "<").replace(/&gt;/g, ">").replace(
      /&#(\d+);/g,
      (_, n) => String.fromCharCode(Number(n)),
    )
    .replace(/\s+/g, " ").trim();

function meta(html: string, key: string): string | null {
  const re = new RegExp(
    `<meta[^>]+(?:property|name)=["']${key}["'][^>]*content=["']([^"']*)["']` +
      `|<meta[^>]+content=["']([^"']*)["'][^>]*(?:property|name)=["']${key}["']`,
    "i",
  );
  const m = re.exec(html);
  const v = m?.[1] ?? m?.[2];
  return v ? decode(v) : null;
}

type Json = Record<string, unknown>;

function findProduct(node: unknown): Json | null {
  if (Array.isArray(node)) {
    for (const n of node) {
      const p = findProduct(n);
      if (p) return p;
    }
    return null;
  }
  if (node && typeof node === "object") {
    const o = node as Json;
    const type = o["@type"];
    if (type === "Product" || (Array.isArray(type) && type.includes("Product"))) return o;
    if (o["@graph"]) return findProduct(o["@graph"]);
  }
  return null;
}

function jsonLdProduct(html: string): Json | null {
  const re = /<script[^>]+type=["']application\/ld\+json["'][^>]*>([\s\S]*?)<\/script>/gi;
  for (const m of html.matchAll(re)) {
    try {
      const p = findProduct(JSON.parse(m[1]));
      if (p) return p;
    } catch {
      // kaputtes JSON-LD ignorieren
    }
  }
  return null;
}

const asString = (v: unknown): string | null => {
  if (typeof v === "string") return decode(v);
  if (Array.isArray(v)) return asString(v[0]);
  if (v && typeof v === "object") return asString((v as Json)["name"] ?? (v as Json)["url"]);
  return null;
};

export function parseProductPage(html: string, pageUrl: string): PageProduct | null {
  const ld = jsonLdProduct(html);
  const title = asString(ld?.["name"]) ?? meta(html, "og:title") ??
    (/<title[^>]*>([^<]*)<\/title>/i.exec(html)?.[1] ? decode(/<title[^>]*>([^<]*)<\/title>/i.exec(html)![1]) : null);
  if (!title) return null;

  const gtinRaw = asString(
    ld?.["gtin13"] ?? ld?.["gtin"] ?? ld?.["gtin14"] ?? ld?.["gtin8"] ?? ld?.["gtin12"],
  );
  const gtin = gtinRaw && isValidGtin(gtinRaw) ? gtinRaw : null;

  let image = asString(ld?.["image"]) ?? meta(html, "og:image");
  if (image) {
    try {
      image = new URL(image, pageUrl).toString();
      if (!image.startsWith("https://")) image = null;
    } catch {
      image = null;
    }
  }

  return {
    title: title.slice(0, 200),
    brand: asString(ld?.["brand"]) ?? meta(html, "product:brand") ?? meta(html, "og:brand"),
    imageUrl: image,
    gtin,
  };
}

/** Normalisiert einen Link (ohne Fragment und Tracking-Parameter). */
export function canonicalUrl(raw: string): string | null {
  let url: URL;
  try {
    url = new URL(raw.trim());
  } catch {
    return null;
  }
  if (url.protocol !== "https:" && url.protocol !== "http:") return null;
  if (url.username || url.password) return null;
  if (!isPublicHost(url.hostname)) return null;
  url.hash = "";
  for (const p of [...url.searchParams.keys()]) {
    if (/^(utm_|fbclid|gclid|ref|tag$|campaign)/i.test(p)) url.searchParams.delete(p);
  }
  return url.toString();
}

/** Nur öffentliche Hostnamen (Schutz vor Zugriffen ins interne Netz). */
export function isPublicHost(host: string): boolean {
  const h = host.toLowerCase().replace(/^\[|\]$/g, "");
  if (!h.includes(".") || h === "localhost") return false;
  if (/\.(local|internal|localhost|lan|home|corp)$/.test(h)) return false;
  if (h.includes(":")) return false; // IPv6-Literale grundsätzlich nicht
  const v4 = /^(\d+)\.(\d+)\.(\d+)\.(\d+)$/.exec(h);
  if (v4) {
    const [a, b] = [Number(v4[1]), Number(v4[2])];
    if (a === 10 || a === 127 || a === 0 || a >= 224) return false;
    if (a === 169 && b === 254) return false;
    if (a === 172 && b >= 16 && b <= 31) return false;
    if (a === 192 && b === 168) return false;
    if (a === 100 && b >= 64 && b <= 127) return false;
  }
  return true;
}

/** EAN/GTIN mit 8, 12, 13 oder 14 Ziffern und gültiger Prüfziffer. */
export function isValidGtin(value: string): boolean {
  if (!/^(\d{8}|\d{12,14})$/.test(value)) return false;
  let sum = 0;
  for (let i = 0; i < value.length - 1; i++) {
    const d = Number(value[value.length - 2 - i]);
    sum += i % 2 === 0 ? d * 3 : d;
  }
  return (10 - (sum % 10)) % 10 === Number(value[value.length - 1]);
}

// ---------------------------------------------------------------------------
// Preis und Verfügbarkeit (schema.org Offer / AggregateOffer, sonst Meta-Tags)
// ---------------------------------------------------------------------------

export type Availability = "in_stock" | "out_of_stock" | "unknown";

export interface PageOffer {
  /** Preis in Cent (ohne Versand), null wenn nicht lesbar. */
  priceCents: number | null;
  currency: string | null;
  availability: Availability;
}

/** "49,99" / "1.299,00" / "49.99" / 49.99 -> Cent; sonst null. */
export function parsePriceCents(v: unknown): number | null {
  if (typeof v === "number") return Number.isFinite(v) && v >= 0 ? Math.round(v * 100) : null;
  if (typeof v !== "string") return null;
  let s = v.replace(/[^\d.,]/g, "");
  if (!s) return null;
  const lastComma = s.lastIndexOf(","), lastDot = s.lastIndexOf(".");
  if (lastComma > lastDot) s = s.replace(/\./g, "").replace(",", ".");
  else if (lastDot > lastComma && lastComma >= 0) s = s.replace(/,/g, "");
  else if (lastComma < 0 && /^\d{1,3}(\.\d{3})+$/.test(s)) s = s.replace(/\./g, "");
  const n = Number(s);
  return Number.isFinite(n) && n >= 0 && n < 10_000_000 ? Math.round(n * 100) : null;
}

function availabilityOf(v: unknown): Availability {
  const s = (asString(v) ?? "").toLowerCase();
  if (!s) return "unknown";
  if (/(outofstock|soldout|discontinued|out of stock|oos)/.test(s.replace(/[_\s-]/g, ""))) return "out_of_stock";
  if (
    /(instock|limitedavailability|onlineonly|instoreonly|preorder|backorder|in stock)/.test(s.replace(/[_\s-]/g, ""))
  ) {
    return "in_stock";
  }
  return "unknown";
}

function firstOffer(offers: unknown): Json | null {
  if (Array.isArray(offers)) {
    // Günstigstes lesbares Angebot der Seite (mehrere Varianten)
    let best: Json | null = null;
    let bestPrice = Infinity;
    for (const o of offers) {
      const f = firstOffer(o);
      const p = f ? parsePriceCents(f["price"] ?? f["lowPrice"]) : null;
      if (f && p !== null && p < bestPrice) [best, bestPrice] = [f, p];
    }
    return best ?? (offers.length ? firstOffer(offers[0]) : null);
  }
  if (offers && typeof offers === "object") {
    const o = offers as Json;
    if (o["offers"] && o["price"] === undefined && o["lowPrice"] === undefined) return firstOffer(o["offers"]);
    return o;
  }
  return null;
}

export function parsePageOffer(html: string): PageOffer {
  const offer = firstOffer(jsonLdProduct(html)?.["offers"]);
  let priceCents: number | null = null;
  let currency: string | null = null;
  let availability: Availability = "unknown";
  if (offer) {
    const spec = offer["priceSpecification"] as Json | undefined;
    priceCents = parsePriceCents(offer["price"] ?? offer["lowPrice"] ?? spec?.["price"]);
    currency = asString(offer["priceCurrency"] ?? spec?.["priceCurrency"]);
    availability = availabilityOf(offer["availability"]);
  }
  if (priceCents === null) {
    priceCents = parsePriceCents(meta(html, "product:price:amount") ?? meta(html, "og:price:amount"));
    currency = meta(html, "product:price:currency") ?? meta(html, "og:price:currency") ?? currency;
  }
  if (availability === "unknown") {
    availability = availabilityOf(meta(html, "product:availability") ?? meta(html, "og:availability"));
  }
  currency = currency && /^[A-Za-z]{3}$/.test(currency) ? currency.toUpperCase() : null;
  return { priceCents: currency ? priceCents : null, currency: priceCents === null ? null : currency, availability };
}
