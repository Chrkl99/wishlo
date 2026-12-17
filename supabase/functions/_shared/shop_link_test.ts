import { assertEquals } from "jsr:@std/assert@1";
import { AmazonNotConfigured, type AmazonSource, MockAmazonSource } from "./amazon.ts";
import { parsePageOffer, parsePriceCents } from "./product_page.ts";
import {
  type CheckDeps,
  checkLink,
  extractAsin,
  merchantName,
  parseCheckRequest,
  stripAffiliateParams,
} from "./shop_link.ts";

const productPage = (offers: string) =>
  `<script type="application/ld+json">{"@type":"Product","name":"Kopfhörer X","gtin13":"4000000000068",
   "image":"https://cdn.shop.example/k.jpg","offers":${offers}}</script>`;

function deps(pages: Record<string, string | null>, amazon: AmazonSource = new MockAmazonSource()) {
  const fetched: string[] = [];
  const d: CheckDeps = {
    fetchPage: (url) => {
      fetched.push(url);
      const html = pages[url];
      return Promise.resolve(html == null ? null : { html, finalUrl: url });
    },
    resolveRedirect: (url) =>
      Promise.resolve(url.includes("amzn.to") ? "https://www.amazon.de/dp/B0ABCDEF12/ref=x?tag=fremd-21" : null),
    amazon,
  };
  return { d, fetched };
}

Deno.test("Preis: deutsche und englische Schreibweise, Zahl, Unsinn", () => {
  assertEquals(
    ["49,99", "1.299,00", "49.99", "1,299.50", "1.299", 19.9, "€ 5", "abc", -1].map(parsePriceCents),
    [4999, 129900, 4999, 129950, 129900, 1990, 500, null, null],
  );
});

Deno.test("Angebot aus JSON-LD: Offer, AggregateOffer, günstigste Variante", () => {
  assertEquals(
    parsePageOffer(productPage(`{"@type":"Offer","price":"49.99","priceCurrency":"eur",
      "availability":"https://schema.org/InStock"}`)),
    { priceCents: 4999, currency: "EUR", availability: "in_stock" },
  );
  assertEquals(
    parsePageOffer(productPage(`{"@type":"AggregateOffer","lowPrice":39,"highPrice":59,"priceCurrency":"EUR"}`)),
    { priceCents: 3900, currency: "EUR", availability: "unknown" },
  );
  assertEquals(
    parsePageOffer(productPage(`[{"price":"59.00","priceCurrency":"EUR"},{"price":"45.00","priceCurrency":"EUR",
      "availability":"OutOfStock"}]`)).priceCents,
    4500,
  );
});

Deno.test("Angebot aus Meta-Tags; ohne Währung kein Preis", () => {
  const meta = `<meta property="product:price:amount" content="24,95">
    <meta property="product:price:currency" content="EUR"><meta property="product:availability" content="out of stock">`;
  assertEquals(parsePageOffer(meta), { priceCents: 2495, currency: "EUR", availability: "out_of_stock" });
  assertEquals(parsePageOffer(`<meta property="product:price:amount" content="24,95">`).priceCents, null);
});

Deno.test("Partner- und Tracking-Parameter werden entfernt", () => {
  assertEquals(
    stripAffiliateParams("https://www.otto.de/p/123?awc=1_2&utm_source=ig&farbe=rot&subid=x#bewertungen"),
    "https://www.otto.de/p/123?farbe=rot",
  );
  assertEquals(
    stripAffiliateParams("https://www.amazon.de/Kopfhoerer/dp/B0ABCDEF12/ref=sr_1_3?tag=fremd-21&th=1&keywords=k"),
    "https://www.amazon.de/Kopfhoerer/dp/B0ABCDEF12?keywords=k",
  );
  assertEquals(stripAffiliateParams("javascript:alert(1)"), null);
  assertEquals(stripAffiliateParams("https://192.168.0.1/x"), null);
});

Deno.test("ASIN und Shopnamen", () => {
  assertEquals(extractAsin("https://www.amazon.de/Name/dp/b0abcdef12?x=1"), "B0ABCDEF12");
  assertEquals(extractAsin("https://www.amazon.de/gp/product/3442267838/"), "3442267838");
  assertEquals(extractAsin("https://www.amazon.de/s?k=kopfhoerer"), null);
  assertEquals([merchantName("www.amazon.de"), merchantName("www.otto.de"), merchantName("shop.beispiel.de")], [
    "Amazon",
    "OTTO",
    "beispiel.de",
  ]);
});

Deno.test("Wishlo-Link: Name, Bild, EAN, Preis aus der Seite (bereinigter Link)", async () => {
  const { d, fetched } = deps({
    "https://shop.example/k": productPage(`{"price":"49.99","priceCurrency":"EUR","availability":"InStock"}`),
  });
  const c = await checkLink(d, " https://shop.example/k?utm_source=x ", "wishlo");
  assertEquals(fetched, ["https://shop.example/k"]);
  assertEquals(
    [c.status, c.error, c.inputUrl, c.normalizedUrl, c.merchant, c.title, c.gtin, c.priceCents, c.currency],
    [
      "ok",
      null,
      "https://shop.example/k?utm_source=x",
      "https://shop.example/k",
      "shop.example",
      "Kopfhörer X",
      "4000000000068",
      4999,
      "EUR",
    ],
  );
});

Deno.test("Wishlo-Link: Hinweise bei Fehlern", async () => {
  const { d } = deps({
    "https://shop.example/ohne-preis": productPage(`{"availability":"InStock"}`),
    "https://shop.example/weg": productPage(`{"price":"9.99","priceCurrency":"EUR","availability":"SoldOut"}`),
    "https://shop.example/leer": null,
  });
  const r = await Promise.all(
    ["https://shop.example/ohne-preis", "https://shop.example/weg", "https://shop.example/leer", "kein link"]
      .map((u) => checkLink(d, u, "wishlo")),
  );
  assertEquals(r.map((c) => [c.status, c.error, c.priceCents]), [
    ["failed", "no_price", null],
    ["unavailable", null, null],
    ["failed", "unreadable_page", null],
    ["failed", "invalid_url", null],
  ]);
});

Deno.test("Amazon: nur über die Schnittstelle, Seite wird nie geladen", async () => {
  const { d, fetched } = deps({});
  const c = await checkLink(d, "https://amzn.to/3abc", "wishlo");
  assertEquals(fetched, []);
  assertEquals([c.status, c.asin, c.normalizedUrl, c.merchant, c.currency], [
    "ok",
    "B0ABCDEF12",
    "https://www.amazon.de/dp/B0ABCDEF12",
    "Amazon",
    "EUR",
  ]);
  const none = await checkLink(
    deps({}, {
      name: "x",
      item: () => Promise.reject(new AmazonNotConfigured()),
    }).d,
    "https://www.amazon.de/dp/B0ABCDEF12",
    "wishlo",
  );
  assertEquals([none.status, none.error, none.priceCents], ["failed", "amazon_not_configured", null]);
});

Deno.test("Gesponsert: Link bleibt exakt, kein Preis", async () => {
  const url = "https://brand.example/eva?code=EVA10&utm_source=eva";
  const { d } = deps({ [url]: productPage(`{"price":"49.99","priceCurrency":"EUR"}`) });
  const c = await checkLink(d, url, "sponsored");
  assertEquals([c.status, c.normalizedUrl, c.title, c.priceCents, c.currency], ["ok", url, "Kopfhörer X", null, null]);
});

Deno.test("Anfrage: 1–3 Links (Wishlo), genau einer (Gesponsert), doppelte zählen einmal", () => {
  assertEquals(parseCheckRequest({ kind: "wishlo", urls: ["a", " a ", "b"] }), { kind: "wishlo", urls: ["a", "b"] });
  assertEquals(parseCheckRequest({ kind: "wishlo", urls: ["a", "b", "c", "d"] }), null);
  assertEquals(parseCheckRequest({ kind: "wishlo", urls: [] }), null);
  assertEquals(parseCheckRequest({ kind: "sponsored", urls: ["a", "b"] }), null);
  assertEquals(parseCheckRequest({ kind: "katalog", urls: ["a"] }), null);
});
