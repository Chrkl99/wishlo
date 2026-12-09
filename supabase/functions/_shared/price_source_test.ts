import { assert, assertEquals, assertRejects } from "jsr:@std/assert@1";
import {
  affiliateUrl,
  IdealoPriceSource,
  mapIdealoOffers,
  MockPriceSource,
  PriceSourceError,
  priceSourceFromEnv,
  type ProductRef,
  sanitizeOffers,
  type SourceOffer,
  toCents,
} from "./price_source.ts";

const product: ProductRef = {
  id: "c0000000-0000-4000-8000-000000000001",
  title: "Espressomaschine",
  brand: "Barista",
  gtin: "4006381333931",
  knownBestCents: 12994,
};
const signal = () => AbortSignal.timeout(1000);

Deno.test("toCents versteht Zahlen und deutsche/englische Texte", () => {
  assertEquals(toCents(129.99), 12999);
  assertEquals(toCents("129,99"), 12999);
  assertEquals(toCents("129.9"), 12990);
  assertEquals(toCents("4,95 €"), 495);
  assertEquals(toCents(-1), null);
  assertEquals(toCents("1.299,00"), null); // Tausenderpunkte: lieber verwerfen als falsch lesen
  assertEquals(toCents(null), null);
});

Deno.test("affiliateUrl kodiert den Ziel-Link und verlangt https", () => {
  assertEquals(
    affiliateUrl("https://shop.example/p?a=1&b=2", "https://partner.example/c?pid=7&url={url}"),
    "https://partner.example/c?pid=7&url=https%3A%2F%2Fshop.example%2Fp%3Fa%3D1%26b%3D2",
  );
  assertEquals(affiliateUrl("https://shop.example/p", "http://partner.example/{url}"), null);
  assertEquals(affiliateUrl("https://shop.example/p", "https://partner.example/ohne-platzhalter"), null);
  assertEquals(affiliateUrl("https://shop.example/p", null), null);
});

Deno.test("sanitizeOffers: sortiert, je Händler das günstigste, verwirft Unsicheres", () => {
  const o = (merchant: string, price: number, shipping = 0, url = "https://s.example/p"): SourceOffer => ({
    merchant,
    price_cents: price,
    shipping_cents: shipping,
    currency: "EUR",
    delivery_time: null,
    url,
    affiliate_url: null,
  });
  const result = sanitizeOffers([
    o("B", 1000, 500),
    o("A", 1200),
    o("B", 1100),
    o("C", 900, 0, "http://unsicher.example/p"),
    o("  ", 100),
    o("D", 1.5),
  ]);
  assertEquals(result.map((r) => [r.merchant, r.price_cents + r.shipping_cents]), [["B", 1100], ["A", 1200]]);
});

Deno.test("Mock ist deterministisch und bleibt nah am bekannten Preis", async () => {
  const mock = new MockPriceSource("https://partner.example/c?url={url}");
  const a = await mock.fetchOffers(product);
  const b = await mock.fetchOffers(product);
  assertEquals(a, b);
  assert(a.length >= 2 && a.length <= 4);
  assertEquals(a[0].price_cents + a[0].shipping_cents, 12994, "Bestpreis bleibt der bekannte");
  assert(
    a.every((o) => o.affiliate_url?.startsWith("https://partner.example/c?url=https%3A%2F%2Fexample.com")),
  );
});

Deno.test("Mock ohne bekannten Preis liefert trotzdem plausible Preise", async () => {
  const offers = await new MockPriceSource().fetchOffers({ ...product, knownBestCents: null });
  assert(offers.every((o) => o.price_cents + o.shipping_cents >= 1499 && o.affiliate_url === null));
});

Deno.test("Mock: wiederholte Abrufe verschieben den Preis nicht", async () => {
  const mock = new MockPriceSource();
  let known = 12994;
  for (let i = 0; i < 5; i++) {
    const [best] = await mock.fetchOffers({ ...product, knownBestCents: known });
    known = best.price_cents + best.shipping_cents;
  }
  assertEquals(known, 12994);
});

Deno.test("mapIdealoOffers ordnet Felder zu und nutzt Clickout-Links", () => {
  const offers = mapIdealoOffers({
    offers: [
      {
        shopName: "Kaffeewelt",
        price: "119,99",
        shippingCosts: 0,
        currency: "eur",
        deliveryTime: "1–2 Werktage",
        url: "https://kaffeewelt.example/p/1",
        clickoutUrl: "https://idealo.example/click/1",
      },
      { shopName: "Shop Süd", price: 118.99, shippingCosts: "4,95", url: "https://sued.example/p" },
      { shopName: "Kaputt", price: "gratis", url: "https://x.example" },
      { shopName: "Unsicher", price: 1, url: "http://x.example" },
    ],
  }, "https://partner.example/c?url={url}");
  assertEquals(offers.length, 2);
  assertEquals(offers[0].merchant, "Kaffeewelt");
  assertEquals(offers[0].affiliate_url, "https://idealo.example/click/1");
  assertEquals(offers[0].currency, "EUR");
  assertEquals(offers[1].shipping_cents, 495);
  assertEquals(offers[1].affiliate_url, "https://partner.example/c?url=https%3A%2F%2Fsued.example%2Fp");
});

Deno.test("mapIdealoOffers: unerwartete Antwort ist ein Fehler", () => {
  let thrown = false;
  try {
    mapIdealoOffers({ results: [] }, null);
  } catch (e) {
    thrown = e instanceof PriceSourceError;
  }
  assert(thrown);
});

Deno.test("IdealoPriceSource fragt per EAN mit Schlüssel an", async () => {
  let seen: { url: string; auth: string | null } | null = null;
  const fakeFetch = ((input: URL, init?: RequestInit) => {
    seen = { url: input.toString(), auth: new Headers(init?.headers).get("Authorization") };
    return Promise.resolve(
      Response.json({ offers: [{ shopName: "A", price: 10, url: "https://a.example" }] }),
    );
  }) as typeof fetch;
  const source = new IdealoPriceSource(
    { apiUrl: "https://api.idealo.example/v1", apiKey: "geheim", partnerId: "p1", affiliateTemplate: null },
    fakeFetch,
  );
  const offers = await source.fetchOffers(product, "DE", signal());
  assertEquals(offers.length, 1);
  assertEquals(seen!.url, "https://api.idealo.example/v1/offers?gtin=4006381333931&country=DE&partnerId=p1");
  assertEquals(seen!.auth, "Bearer geheim");
});

Deno.test("IdealoPriceSource: ohne EAN keine Anfrage, 404 = keine Angebote, 5xx = Fehler", async () => {
  let calls = 0;
  const make = (status: number) =>
    new IdealoPriceSource(
      { apiUrl: "https://api.idealo.example", apiKey: "k", partnerId: null, affiliateTemplate: null },
      (() => {
        calls++;
        return Promise.resolve(new Response("{}", { status }));
      }) as typeof fetch,
    );
  assertEquals(await make(200).fetchOffers({ ...product, gtin: null }, "DE", signal()), []);
  assertEquals(calls, 0);
  assertEquals(await make(404).fetchOffers(product, "DE", signal()), []);
  await assertRejects(() => make(503).fetchOffers(product, "DE", signal()), PriceSourceError);
});

Deno.test("priceSourceFromEnv: Mock ohne Schlüssel, idealo nur mit https-Adresse", () => {
  const env = (vars: Record<string, string>) => (k: string) => vars[k];
  assertEquals(priceSourceFromEnv(env({})).name, "mock");
  assertEquals(priceSourceFromEnv(env({ IDEALO_API_KEY: "k" })).name, "mock");
  assertEquals(priceSourceFromEnv(env({ IDEALO_API_KEY: "k", IDEALO_API_URL: "http://x" })).name, "mock");
  assertEquals(
    priceSourceFromEnv(env({ IDEALO_API_KEY: "k", IDEALO_API_URL: "https://api.example" })).name,
    "idealo",
  );
});
