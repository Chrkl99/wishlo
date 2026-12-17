// Shop-Links beim Upload prüfen: Link bereinigen, Amazon erkennen (ASIN),
// Produktname, Bild, Preis, Währung, Verfügbarkeit und EAN auslesen.
// Ohne HTTP- und Datenbank-Details (testbar).
import { AmazonNotConfigured, type AmazonSource } from "./amazon.ts";
import {
  type Availability,
  canonicalUrl,
  isPublicHost,
  type PageOffer,
  type PageProduct,
  parsePageOffer,
  parseProductPage,
} from "./product_page.ts";

export type VideoKind = "wishlo" | "sponsored";
export type LinkStatus = "ok" | "failed" | "unavailable";

/** Fehlergründe, die die App als Hinweis zeigt. */
export type LinkError =
  | "invalid_url"
  | "unreadable_page"
  | "no_price"
  | "amazon_not_configured"
  | "amazon_unknown_item"
  | "timeout";

export interface LinkCheck {
  inputUrl: string;
  normalizedUrl: string;
  host: string;
  merchant: string;
  asin: string | null;
  title: string | null;
  brand: string | null;
  imageUrl: string | null;
  gtin: string | null;
  priceCents: number | null;
  currency: string | null;
  availability: Availability;
  status: LinkStatus;
  error: LinkError | null;
}

// Parameter von Partnerprogrammen und Tracking. Wishlo-Videos bekommen später
// eigene Provisionslinks (Schritt 6); fremde Partner-Kennungen fliegen raus.
const AFFILIATE_PARAMS = new Set([
  "tag",
  "ascsubtag",
  "linkcode",
  "linkid",
  "creative",
  "creativeasin",
  "camp",
  "psc",
  "th",
  "awc",
  "awinmid",
  "awinaffid",
  "irclickid",
  "irgwc",
  "clickref",
  "clickid",
  "subid",
  "sub_id",
  "subid1",
  "subid2",
  "afsrc",
  "aff_id",
  "affid",
  "affiliate",
  "affiliate_id",
  "partner",
  "partnerid",
  "ranmid",
  "raneaid",
  "ransiteid",
  "siteid",
  "cjevent",
  "cjdata",
  "sv1",
  "sv_campaign_id",
  "wt_mc",
  "wt.mc_id",
  "emc",
  "ref",
  "ref_",
  "referrer",
  "source",
  "srsltid",
  "mc_cid",
  "mc_eid",
  "gclid",
  "gbraid",
  "wbraid",
  "fbclid",
  "msclkid",
  "dclid",
  "ttclid",
  "igshid",
  "_ga",
]);

/** Link ohne Partner- und Tracking-Parameter; null bei unzulässigen Links. */
export function stripAffiliateParams(raw: string): string | null {
  const base = canonicalUrl(raw);
  if (!base) return null;
  const url = new URL(base);
  for (const key of [...url.searchParams.keys()]) {
    const k = key.toLowerCase();
    if (AFFILIATE_PARAMS.has(k) || k.startsWith("utm_") || k.startsWith("pd_rd_") || k.startsWith("pf_rd_")) {
      url.searchParams.delete(key);
    }
  }
  // Amazon: /ref=… am Pfadende ist reine Herkunftskennung
  if (isAmazonHost(url.hostname)) url.pathname = url.pathname.replace(/\/ref=[^/]*$/, "");
  return url.toString();
}

const AMAZON = /(^|\.)amazon\.(de|com|co\.uk|fr|it|es|nl|at|com\.be|pl|se)$/i;
const AMAZON_SHORT = /^(amzn\.to|amzn\.eu|a\.co)$/i;

export function isAmazonHost(host: string): boolean {
  return AMAZON.test(host);
}

export function isAmazonShortLink(host: string): boolean {
  return AMAZON_SHORT.test(host.replace(/^www\./i, ""));
}

/** ASIN aus /dp/, /gp/product/, /gp/aw/d/ oder /exec/obidos/ASIN/. */
export function extractAsin(url: string): string | null {
  let path: string;
  try {
    path = new URL(url).pathname;
  } catch {
    return null;
  }
  const m = /\/(?:dp|gp\/product|gp\/aw\/d|exec\/obidos\/asin|o\/asin)\/([A-Z0-9]{10})(?:[/?]|$)/i.exec(path);
  return m ? m[1].toUpperCase() : null;
}

/** Marktplatz einer Amazon-Adresse, z. B. "www.amazon.de". */
export function amazonMarketplace(host: string): string {
  return `www.${host.toLowerCase().replace(/^(www|smile|m)\./, "")}`;
}

const MERCHANTS: Record<string, string> = {
  "amazon": "Amazon",
  "otto.de": "OTTO",
  "zalando.de": "Zalando",
  "mediamarkt.de": "MediaMarkt",
  "saturn.de": "Saturn",
  "thalia.de": "Thalia",
  "douglas.de": "Douglas",
  "galaxus.de": "Galaxus",
  "ikea.com": "IKEA",
  "lego.com": "LEGO",
  "ebay.de": "eBay",
};

/** Anzeigename des Shops aus dem Host. */
export function merchantName(host: string): string {
  const lower = host.toLowerCase();
  const stripped = lower.replace(/^(www|m|shop)\./, "");
  const h = stripped.includes(".") ? stripped : lower;
  if (isAmazonHost(h)) return MERCHANTS.amazon;
  return MERCHANTS[h] ?? h;
}

export interface CheckDeps {
  fetchPage(url: string): Promise<{ html: string; finalUrl: string } | null>;
  /** Folgt einem Kurzlink (nur die Weiterleitung, kein Seiteninhalt). */
  resolveRedirect(url: string): Promise<string | null>;
  amazon: AmazonSource;
}

const failed = (base: Omit<LinkCheck, "status" | "error">, error: LinkError): LinkCheck => ({
  ...base,
  status: "failed",
  error,
});

/**
 * Einen Link prüfen.
 * - wishlo: bereinigter Link, Preis Pflicht (sonst "no_price").
 * - sponsored: Link bleibt exakt wie eingegeben; nur Name/Bild, kein Preis.
 */
export async function checkLink(deps: CheckDeps, input: string, kind: VideoKind): Promise<LinkCheck> {
  const trimmed = input.trim();
  const cleaned = kind === "wishlo" ? stripAffiliateParams(trimmed) : canonicalUrl(trimmed) && trimmed;
  let host = "";
  try {
    host = new URL(trimmed).hostname.toLowerCase();
  } catch { /* unten */ }
  const empty = {
    inputUrl: trimmed,
    normalizedUrl: cleaned || trimmed,
    host,
    merchant: host ? merchantName(host) : "",
    asin: null,
    title: null,
    brand: null,
    imageUrl: null,
    gtin: null,
    priceCents: null,
    currency: null,
    availability: "unknown" as Availability,
  };
  if (!cleaned || !host || !isPublicHost(host)) return failed(empty, "invalid_url");

  // Amazon-Kurzlinks: nur die Weiterleitung lesen
  let target = cleaned;
  if (isAmazonShortLink(host)) {
    const resolved = await deps.resolveRedirect(cleaned).catch(() => null);
    const next = resolved ? stripAffiliateParams(resolved) : null;
    if (!next) return failed(empty, "unreadable_page");
    target = next;
  }
  const targetHost = new URL(target).hostname.toLowerCase();

  if (isAmazonHost(targetHost)) {
    const asin = extractAsin(target);
    const base = {
      ...empty,
      normalizedUrl: kind === "wishlo" && asin
        ? `https://${amazonMarketplace(targetHost)}/dp/${asin}`
        : empty.normalizedUrl,
      host: targetHost,
      merchant: merchantName(targetHost),
      asin,
    };
    if (!asin) return failed(base, "unreadable_page");
    let item;
    try {
      item = await deps.amazon.item(asin, amazonMarketplace(targetHost));
    } catch (e) {
      return failed(base, e instanceof AmazonNotConfigured ? "amazon_not_configured" : "timeout");
    }
    if (!item) return failed(base, "amazon_unknown_item");
    return finish(
      base,
      {
        title: item.title,
        brand: null,
        imageUrl: item.imageUrl,
        gtin: item.gtin,
      },
      { priceCents: item.priceCents, currency: item.currency, availability: item.availability },
      kind,
    );
  }

  let page;
  try {
    page = await deps.fetchPage(target);
  } catch (e) {
    return failed(empty, e instanceof DOMException && e.name === "TimeoutError" ? "timeout" : "unreadable_page");
  }
  const product = page ? parseProductPage(page.html, page.finalUrl) : null;
  if (!page || !product) return failed(empty, "unreadable_page");
  return finish(empty, product, parsePageOffer(page.html), kind);
}

function finish(
  base: Omit<LinkCheck, "status" | "error">,
  product: Omit<PageProduct, "title"> & { title: string | null },
  offer: PageOffer,
  kind: VideoKind,
): LinkCheck {
  const withData = {
    ...base,
    title: product.title?.slice(0, 200) ?? null,
    brand: product.brand?.slice(0, 120) ?? null,
    imageUrl: product.imageUrl,
    gtin: product.gtin,
    availability: offer.availability,
  };
  if (kind === "sponsored") {
    // Kein Preisvergleich bei Werbung; Name/Bild genügen (oder auch nicht)
    return { ...withData, status: withData.title ? "ok" : "failed", error: withData.title ? null : "unreadable_page" };
  }
  if (!withData.title) return failed(withData, "unreadable_page");
  if (offer.availability === "out_of_stock") {
    return { ...withData, status: "unavailable", error: null };
  }
  if (offer.priceCents === null || !offer.currency) return failed(withData, "no_price");
  return { ...withData, priceCents: offer.priceCents, currency: offer.currency, status: "ok", error: null };
}

/** Eingaben der App: 1–3 Links (Wishlo) bzw. genau einer (Gesponsert). */
export function parseCheckRequest(body: unknown): { urls: string[]; kind: VideoKind } | null {
  if (!body || typeof body !== "object") return null;
  const b = body as Record<string, unknown>;
  const kind = b.kind === "sponsored" ? "sponsored" : b.kind === "wishlo" ? "wishlo" : null;
  if (!kind || !Array.isArray(b.urls)) return null;
  const urls = [...new Set(b.urls.filter((u): u is string => typeof u === "string").map((u) => u.trim()))]
    .filter((u) => u.length > 0 && u.length <= 2000);
  const max = kind === "wishlo" ? 3 : 1;
  if (urls.length < 1 || urls.length > max) return null;
  return { urls, kind };
}
