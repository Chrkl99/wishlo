import { assertEquals, assertRejects } from "jsr:@std/assert@1";
import { RestError } from "../_shared/rest.ts";
import type { PriceSource, SourceOffer } from "../_shared/price_source.ts";
import { loadOffers, type OfferRow, type OffersDeps } from "./handler.ts";

const P = "c0000000-0000-4000-8000-000000000001";
const row: OfferRow = {
  id: "o1",
  merchant: "Shop Nord",
  price_cents: 12999,
  shipping_cents: 0,
  total_cents: 12999,
  currency: "EUR",
  delivery_time: null,
  fetched_at: "2026-12-09T10:00:00Z",
  is_stale: false,
};
const offer: SourceOffer = {
  merchant: "Shop Nord",
  price_cents: 12999,
  shipping_cents: 0,
  currency: "EUR",
  delivery_time: null,
  url: "https://n.example",
  affiliate_url: null,
};

function deps(claim: string | Error, source: Partial<PriceSource> = {}) {
  const stored: { offers: SourceOffer[] | null; error: string | null }[] = [];
  let fetched = 0;
  const d: OffersDeps = {
    claim: () => (claim instanceof Error ? Promise.reject(claim) : Promise.resolve(claim)),
    loadProduct: (id) => Promise.resolve({ id, title: "x", brand: null, gtin: null, knownBestCents: null }),
    store: (_p, _c, _s, offers, error) => {
      stored.push({ offers, error });
      return Promise.resolve();
    },
    read: () => Promise.resolve([row]),
    source: {
      name: "test",
      fetchOffers: () => {
        fetched++;
        return Promise.resolve([offer]);
      },
      ...source,
    },
    timeoutMs: 50,
  };
  return { d, stored, fetched: () => fetched };
}

Deno.test("Gültiger Cache: kein Abruf bei der Quelle", async () => {
  const t = deps("fresh");
  const r = await loadOffers(t.d, P, "DE");
  assertEquals(r.status, "fresh");
  assertEquals(r.offers, [row]);
  assertEquals(t.fetched(), 0);
});

Deno.test("Abgelaufen: abrufen, speichern, Ergebnis liefern", async () => {
  const t = deps("claimed");
  const r = await loadOffers(t.d, P, "DE");
  assertEquals(r.status, "refreshed");
  assertEquals(t.stored, [{ offers: [offer], error: null }]);
});

Deno.test("Laufender Abruf eines anderen: nicht doppelt abrufen", async () => {
  const t = deps("busy");
  assertEquals((await loadOffers(t.d, P, "DE")).status, "busy");
  assertEquals(t.fetched(), 0);
});

Deno.test("Stundenlimit: letzte bekannte Angebote statt Fehler", async () => {
  const t = deps(new RestError(400, "WL429", "too many", null));
  const r = await loadOffers(t.d, P, "DE");
  assertEquals(r.status, "limited");
  assertEquals(r.offers, [row]);
});

Deno.test("Quelle antwortet nicht: Zeitüberschreitung wird vermerkt, alte Angebote bleiben", async () => {
  const t = deps("claimed", {
    fetchOffers: (_p, _c, signal) =>
      new Promise((_, reject) => signal.addEventListener("abort", () => reject(signal.reason))),
  });
  const r = await loadOffers(t.d, P, "DE");
  assertEquals(r.status, "error");
  assertEquals(t.stored, [{ offers: null, error: "timeout" }]);
  assertEquals(r.offers, [row]);
});

Deno.test("Andere Datenbankfehler (z. B. unbekanntes Produkt) gehen an die App", async () => {
  const t = deps(new RestError(400, "WL404", "product not found", null));
  await assertRejects(() => loadOffers(t.d, P, "DE"), RestError);
});
