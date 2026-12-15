// Amazon: Preise nur über die offizielle Schnittstelle (Product Advertising API
// bzw. deren Nachfolger), nie durch Lesen der Amazon-Seiten.
// Ohne Zugangsdaten gibt es keinen Preis ("amazon_not_configured"); zum
// Entwickeln liefert ALLOW_MOCK_PRICES=1 feste Beispielwerte.
import type { Availability } from "./product_page.ts";

export interface AmazonItem {
  title: string | null;
  imageUrl: string | null;
  priceCents: number | null;
  currency: string | null;
  availability: Availability;
  gtin: string | null;
}

export interface AmazonSource {
  readonly name: string;
  /** Daten zu einer ASIN; null, wenn Amazon sie nicht kennt. */
  item(asin: string, marketplace: string): Promise<AmazonItem | null>;
}

export class AmazonNotConfigured extends Error {
  constructor() {
    super("amazon_not_configured");
  }
}

/** Fester Beispielwert, nur für Entwicklung und Tests. */
export class MockAmazonSource implements AmazonSource {
  readonly name = "amazon-mock";
  item(asin: string): Promise<AmazonItem | null> {
    const n = [...asin].reduce((a, c) => a + c.charCodeAt(0), 0);
    return Promise.resolve({
      title: `Amazon-Artikel ${asin}`,
      imageUrl: null,
      priceCents: 1999 + (n % 50) * 100,
      currency: "EUR",
      availability: "in_stock",
      gtin: null,
    });
  }
}

/** Noch ohne Zugang: jede Abfrage scheitert sichtbar. */
export class UnconfiguredAmazonSource implements AmazonSource {
  readonly name = "amazon-none";
  item(): Promise<AmazonItem | null> {
    return Promise.reject(new AmazonNotConfigured());
  }
}

export function amazonFromEnv(env: (k: string) => string | undefined = (k) => Deno.env.get(k)): AmazonSource {
  // TODO(keys): echte Anbindung, sobald Zugang + Partner-Tag vorliegen (docs/TODO-keys.md)
  if (env("ALLOW_MOCK_PRICES") === "1") return new MockAmazonSource();
  return new UnconfiguredAmazonSource();
}
