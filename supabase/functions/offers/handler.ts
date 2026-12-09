// Ablauf von "Wo am günstigsten?" ohne HTTP und Datenbank-Details (testbar).
import { RestError } from "../_shared/rest.ts";
import type { PriceSource, ProductRef, SourceOffer } from "../_shared/price_source.ts";

export interface OfferRow {
  id: string;
  merchant: string;
  price_cents: number;
  shipping_cents: number;
  total_cents: number;
  currency: string;
  delivery_time: string | null;
  fetched_at: string;
  is_stale: boolean;
}

/**
 * fresh     – Cache war gültig
 * refreshed – gerade neu abgerufen
 * busy      – ein anderer Abruf läuft; Ergebnis kommt beim nächsten Öffnen
 * limited   – Stundenlimit erreicht; es gibt die zuletzt bekannten Angebote
 * error     – Abruf fehlgeschlagen; es gibt die zuletzt bekannten Angebote
 */
export type OffersStatus = "fresh" | "refreshed" | "busy" | "limited" | "error";

export interface OffersDeps {
  /** request_offer_refresh im Namen des Nutzers: fresh | busy | claimed. */
  claim(productId: string, country: string): Promise<string>;
  loadProduct(productId: string, country: string): Promise<ProductRef | null>;
  store(
    productId: string,
    country: string,
    source: string,
    offers: SourceOffer[] | null,
    error: string | null,
  ): Promise<void>;
  /** get_offers im Namen des Nutzers. */
  read(productId: string, country: string): Promise<OfferRow[]>;
  source: PriceSource;
  timeoutMs: number;
}

export async function loadOffers(
  deps: OffersDeps,
  productId: string,
  country: string,
): Promise<{ status: OffersStatus; offers: OfferRow[] }> {
  let status: OffersStatus;
  let claim: string;
  try {
    claim = await deps.claim(productId, country);
  } catch (e) {
    if (e instanceof RestError && e.code === "WL429") {
      return { status: "limited", offers: await deps.read(productId, country) };
    }
    throw e;
  }

  if (claim === "claimed") {
    const product = await deps.loadProduct(productId, country);
    if (!product) throw new RestError(404, "WL404", "product not found", null);
    try {
      const offers = await deps.source.fetchOffers(product, country, AbortSignal.timeout(deps.timeoutMs));
      await deps.store(productId, country, deps.source.name, offers, null);
      status = "refreshed";
    } catch (e) {
      if (e instanceof RestError) throw e;
      const reason = e instanceof DOMException && e.name === "TimeoutError" ? "timeout" : String(e);
      console.error("price source failed", deps.source.name, reason);
      await deps.store(productId, country, deps.source.name, null, reason);
      status = "error";
    }
  } else {
    status = claim === "busy" ? "busy" : "fresh";
  }
  return { status, offers: await deps.read(productId, country) };
}
