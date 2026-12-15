import { assertEquals } from "jsr:@std/assert@1";
import { AmazonNotConfigured } from "../_shared/amazon.ts";
import { type DueLink, type RefreshDeps, refreshPrices, type StoreInput } from "./handler.ts";
import { isMockShop, mockShopPage } from "./mock_shop.ts";

const page = (price: string, availability = "InStock") =>
  `<script type="application/ld+json">{"@type":"Product","name":"X","offers":{"price":"${price}",
   "priceCurrency":"EUR","availability":"${availability}"}}</script>`;

function deps(due: DueLink[], pages: Record<string, string | null>, opts: { clockStep?: number } = {}) {
  const stored: StoreInput[] = [];
  const released: string[] = [];
  const sleeps: number[] = [];
  const order: string[] = [];
  let clock = 0;
  const d: RefreshDeps = {
    claim: (limit) => Promise.resolve(due.slice(0, limit)),
    store: (r) => {
      stored.push(r);
      return Promise.resolve();
    },
    release: (urls) => {
      released.push(...urls);
      return Promise.resolve();
    },
    sleep: (ms) => {
      sleeps.push(ms);
      return Promise.resolve();
    },
    now: () => (clock += opts.clockStep ?? 10),
    sourceOf: () => "page",
    fetchPage: (url) => {
      order.push(url);
      const html = pages[url];
      return Promise.resolve(html == null ? null : { html, finalUrl: url });
    },
    resolveRedirect: () => Promise.resolve(null),
    amazon: { name: "none", item: () => Promise.reject(new AmazonNotConfigured()) },
  };
  return { d, stored, released, sleeps, order };
}

const opts = { batch: 50, parallelHosts: 2, perHostDelayMs: 1500, budgetMs: 100_000 };

Deno.test("Preise speichern: ok, nicht lesbar, nicht lieferbar", async () => {
  const { d, stored } = deps([
    { url: "https://a.example/1", host: "a.example", asin: null },
    { url: "https://b.example/1", host: "b.example", asin: null },
    { url: "https://c.example/1", host: "c.example", asin: null },
  ], {
    "https://a.example/1": page("49,99"),
    "https://b.example/1": null,
    "https://c.example/1": page("10.00", "OutOfStock"),
  });
  const s = await refreshPrices(d, opts);
  assertEquals([s.claimed, s.ok, s.failed, s.unavailable, s.released], [3, 1, 1, 1, 0]);
  const by = Object.fromEntries(stored.map((r) => [r.url, [r.status, r.priceCents, r.error]]));
  assertEquals(by, {
    "https://a.example/1": ["ok", 4999, null],
    "https://b.example/1": ["failed", null, "unreadable_page"],
    "https://c.example/1": ["unavailable", null, null],
  });
});

Deno.test("Schonend: gleicher Shop nacheinander mit Pause", async () => {
  const due = [1, 2, 3].map((n) => ({ url: `https://a.example/${n}`, host: "a.example", asin: null }));
  const { d, sleeps, order } = deps(due, Object.fromEntries(due.map((l) => [l.url, page("1.00")])));
  await refreshPrices(d, opts);
  assertEquals(order, due.map((l) => l.url));
  assertEquals(sleeps, [1500, 1500]);
});

Deno.test("Zeitbudget: Rest wird freigegeben, nicht als Fehler gespeichert", async () => {
  const due = [1, 2, 3, 4].map((n) => ({ url: `https://a.example/${n}`, host: "a.example", asin: null }));
  const { d, stored, released } = deps(due, Object.fromEntries(due.map((l) => [l.url, page("1.00")])), {
    clockStep: 40,
  });
  const s = await refreshPrices(d, { ...opts, budgetMs: 150 });
  assertEquals(stored.length + released.length, 4);
  assertEquals(s.released, released.length);
  assertEquals(released.length > 0, true);
});

Deno.test("Amazon ohne Zugang: Preis wird ausgeblendet, Seite nie geladen", async () => {
  const { d, stored, order } = deps([
    { url: "https://www.amazon.de/dp/B0ABCDEF12", host: "www.amazon.de", asin: "B0ABCDEF12" },
  ], {});
  await refreshPrices(d, opts);
  assertEquals(order, []);
  assertEquals([stored[0].status, stored[0].error, stored[0].source], ["failed", "amazon_not_configured", "amazon"]);
});

Deno.test("Test-Shop: nur Beispiel-Adressen, Preis stabil je Tag", () => {
  assertEquals([isMockShop("example.com"), isMockShop("shop.example"), isMockShop("otto.de")], [true, true, false]);
  assertEquals(
    mockShopPage("https://example.com/a1", "2026-12-15"),
    mockShopPage("https://example.com/a1", "2026-12-15"),
  );
  assertEquals(mockShopPage("https://example.com/kaputt").includes("Product"), false);
  assertEquals(mockShopPage("https://example.com/ausverkauft").includes("OutOfStock"), true);
});
