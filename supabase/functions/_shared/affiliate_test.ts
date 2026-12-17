import { assert, assertEquals, assertRejects } from "jsr:@std/assert@1";
import {
  affiliateTarget,
  MockNetwork,
  networkFromEnv,
  NoNetwork,
  parseSkimlinksCommission,
  SkimlinksNetwork,
  SovrnNetwork,
  toCents,
} from "./affiliate.ts";

const CLICK = "3f2504e0-4f89-41d3-9a0c-0305e82c3301";
const skim = new SkimlinksNetwork({ siteId: "12345X678" });

Deno.test("Wishlo: fremde Partner-Parameter raus, Provisionslink mit Klick-ID als SubID", () => {
  const t = affiliateTarget(
    {
      kind: "wishlo",
      url: "https://shop.example/p/1?tag=fremd-21&utm_source=x&farbe=rot",
      host: "shop.example",
      asin: null,
    },
    CLICK,
    skim,
    null,
  );
  assertEquals(t.network, "skimlinks");
  const u = new URL(t.url);
  assertEquals(u.hostname, "go.skimresources.com");
  assertEquals(u.searchParams.get("id"), "12345X678");
  assertEquals(u.searchParams.get("xcust"), CLICK);
  assertEquals(u.searchParams.get("url"), "https://shop.example/p/1?farbe=rot");
});

Deno.test("Gesponsert: Creator-Link exakt unverändert, kein Netzwerk", () => {
  const url = "https://brand.example/p?ref=eva&utm_source=insta&tag=creator-21";
  const t = affiliateTarget({ kind: "sponsored", url, host: "brand.example", asin: null }, CLICK, skim, "wishlo-21");
  assertEquals(t, { url, network: "none" });
});

Deno.test("Amazon: Partner-Tag statt Netzwerk, fremder Tag ersetzt", () => {
  const t = affiliateTarget(
    {
      kind: "wishlo",
      url: "https://www.amazon.de/dp/B0TEST1234/ref=xyz?tag=fremd-21",
      host: "www.amazon.de",
      asin: "B0TEST1234",
    },
    CLICK,
    skim,
    "wishlo-21",
  );
  assertEquals(t, { url: "https://www.amazon.de/dp/B0TEST1234?tag=wishlo-21", network: "amazon" });
});

Deno.test("Amazon ohne Partner-Tag: bereinigter Link, gezählt ohne Netzwerk", () => {
  const t = affiliateTarget(
    {
      kind: "wishlo",
      url: "https://www.amazon.de/dp/B0TEST1234?tag=fremd-21",
      host: "www.amazon.de",
      asin: "B0TEST1234",
    },
    CLICK,
    skim,
    null,
  );
  assertEquals(t, { url: "https://www.amazon.de/dp/B0TEST1234", network: "none" });
});

Deno.test("Sovrn: Link-Umwandlung mit cuid", () => {
  const u = new URL(new SovrnNetwork("k123").wrap("https://shop.example/a", CLICK));
  assertEquals(u.hostname, "redirect.viglink.com");
  assertEquals(u.searchParams.get("cuid"), CLICK);
  assertEquals(u.searchParams.get("u"), "https://shop.example/a");
});

Deno.test("Netzwerk aus der Umgebung: ohne Zugang 'none', Mock nur mit Erlaubnis", () => {
  const mk = (vars: Record<string, string>) =>
    networkFromEnv((k) => vars[k], { mockClicks: () => Promise.resolve([]) }).name;
  assertEquals(mk({}), "none");
  assertEquals(mk({ AFFILIATE_NETWORK: "skimlinks" }), "none");
  assertEquals(mk({ AFFILIATE_NETWORK: "skimlinks", SKIMLINKS_SITE_ID: "1X2" }), "skimlinks");
  assertEquals(mk({ AFFILIATE_NETWORK: "sovrn", SOVRN_API_KEY: "k" }), "sovrn");
  assertEquals(mk({ AFFILIATE_NETWORK: "mock" }), "none");
  assertEquals(mk({ AFFILIATE_NETWORK: "mock", ALLOW_MOCK_AFFILIATE: "1" }), "mock");
});

Deno.test("Beträge: Zahl oder Text in Cent", () => {
  assertEquals(toCents(12.34), 1234);
  assertEquals(toCents("12,5"), 1250);
  assertEquals(toCents("x"), null);
  assertEquals(toCents(null), null);
});

Deno.test("Skimlinks-Provision wird übersetzt (SubID, Status, Beträge)", () => {
  const tx = parseSkimlinksCommission({
    commission_id: 987,
    click_details: { custom_id: CLICK },
    merchant_details: { merchant_name: "Shop Süd" },
    transaction_details: {
      transaction_date: "2026-12-01T10:00:00Z",
      status: "active",
      payment_status: "paid",
      basket: { order_amount: 124.99, publisher_amount: 4.37, currency: "eur" },
    },
  });
  assertEquals(tx, {
    external_id: "987",
    sub_id: CLICK,
    merchant: "Shop Süd",
    order_cents: 12499,
    commission_cents: 437,
    currency: "EUR",
    status: "confirmed",
    occurred_at: "2026-12-01T10:00:00.000Z",
  });
  assertEquals(
    parseSkimlinksCommission({
      commission_id: 1,
      transaction_details: { transaction_date: "2026-12-01", status: "cancelled", basket: { publisher_amount: 1 } },
    })?.status,
    "rejected",
  );
  assertEquals(parseSkimlinksCommission({ commission_id: 2 }), null);
});

Deno.test("Skimlinks-Abgleich: Token holen, seitenweise laden", async () => {
  const calls: string[] = [];
  const fetchFn = ((input: string | URL | Request) => {
    const url = String(input);
    calls.push(url);
    if (url.includes("access_token") && !url.includes("commission-report")) {
      return Promise.resolve(Response.json({ access_token: "tok" }));
    }
    return Promise.resolve(Response.json({
      commissions: [{
        commission_id: 5,
        click_details: { custom_id: CLICK },
        transaction_details: { transaction_date: "2026-12-02", basket: { publisher_amount: "2.00" } },
      }],
    }));
  }) as typeof fetch;
  const net = new SkimlinksNetwork(
    { siteId: "1", publisherId: "99", clientId: "c", clientSecret: "s", authUrl: "https://auth.test/access_token" },
    fetchFn,
  );
  const rows = await net.transactions({ from: "2026-09-01", to: "2026-12-02" });
  assertEquals(rows.map((r) => [r.external_id, r.commission_cents, r.status]), [["5", 200, "pending"]]);
  assert(calls[1].includes("/publisher/99/commission-report"));
  assert(calls[1].includes("start_date=2026-09-01"));
  assert(calls[1].includes("access_token=tok"));
});

Deno.test("Skimlinks ohne Reporting-Zugang: klarer Fehler", async () => {
  await assertRejects(
    () => skim.transactions({ from: "2026-01-01", to: "2026-01-02" }),
    Error,
    "reporting not configured",
  );
});

Deno.test("Mock: jeder vierte Klick kauft, nach einem Tag bestätigt", async () => {
  const now = Date.parse("2026-12-15T12:00:00Z");
  const net = new MockNetwork(() =>
    Promise.resolve([
      { click_id: "0aaaaaaa-0000-4000-8000-000000000001", created_at: "2026-12-10T10:00:00Z", merchant: "A" },
      { click_id: "1bbbbbbb-0000-4000-8000-000000000002", created_at: "2026-12-15T11:00:00Z", merchant: "B" },
      { click_id: "fccccccc-0000-4000-8000-000000000003", created_at: "2026-12-10T10:00:00Z", merchant: "C" },
    ]), () => now);
  const rows = await net.transactions();
  assertEquals(rows.map((r) => [r.merchant, r.status]), [["A", "confirmed"], ["B", "pending"]]);
  assert(rows.every((r) => r.commission_cents > 0 && r.sub_id));
  assertEquals(new NoNetwork().wrap("https://x.example"), "https://x.example");
});
