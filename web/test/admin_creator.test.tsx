import { renderToStaticMarkup } from "react-dom/server";
import { describe, expect, it } from "vitest";
import { ApplicationList, CreatorList } from "@/components/admin/Creators";
import { DsaPanel } from "@/components/admin/DsaPanel";
import { RevenuePanel } from "@/components/admin/RevenuePanel";
import { LinkTable, ReviewQueue } from "@/components/admin/ReviewQueue";
import {
  bpToPercent,
  type CreatorApplication,
  decideApplication,
  euroToCents,
  getReviewQueue,
  percentToBp,
  playbackUrl,
  rejectValid,
  type ReviewVideo,
  reviewVideo,
  setCommission,
} from "@/lib/admin";

type Call = { url: string; init: RequestInit };

function fakeFetch(status: number, body: unknown, calls: Call[] = []) {
  return (async (url: string, init: RequestInit) => {
    calls.push({ url, init });
    return new Response(body === undefined ? "" : JSON.stringify(body), { status });
  }) as unknown as typeof fetch;
}

const session = { accessToken: "admin-jwt", expiresAt: 2_000_000_000 };

const video = (over: Partial<ReviewVideo> = {}): ReviewVideo => ({
  id: "v1",
  created_at: "2026-12-14T10:00:00Z",
  published_at: null,
  creator: {
    profile_id: "p-eva",
    name: "Eva",
    handle: "eva",
    display_name: "Eva schenkt",
    commission_bp: 7000,
    approved_videos: 3,
    strikes: 0,
  },
  caption: "Kleine Entdecker",
  overlay_text: null,
  duration_ms: 20400,
  playback_id: "mock-playback-5",
  thumbnail_url: null,
  is_ad: false,
  moderation_reason: null,
  product: { id: "c5", title: "Kinder-Fernglas", brand: "Entdecker", image_url: null, gtin: "4000000000051" },
  links: [
    {
      position: 1,
      url: "https://www.spielwelt.de/fernglas",
      merchant: null,
      title: "Fernglas 8x21",
      image_url: null,
      price_cents: 2298,
      currency: "EUR",
      availability: "in_stock",
      fetched_at: "2026-12-15T06:00:00Z",
      fetch_status: "ok",
    },
    {
      position: 2,
      url: "https://shop.example/x",
      merchant: "Shop X",
      title: null,
      image_url: null,
      price_cents: null,
      currency: null,
      availability: null,
      fetched_at: null,
      fetch_status: "failed",
    },
  ],
  reports: [],
  auto_checks: [],
  ...over,
});

const application: CreatorApplication = {
  id: "app-1",
  profile_id: "p-david",
  handle: "david",
  profile_name: "David",
  display_name: "Davids Gadgets",
  social_url: "https://www.tiktok.com/@davidsgadgets",
  follower_count: 3100,
  description: "Technik-Gadgets und Outdoor-Kram",
  guidelines_version: "2026-12-15",
  terms_version: "2026-12-15",
  status: "pending",
  reject_reason: null,
  created_at: "2026-12-14T10:00:00Z",
  decided_at: null,
};

describe("Admin: Hilfsfunktionen", () => {
  it("Prozent ↔ Basispunkte", () => {
    expect(percentToBp("70")).toBe(7000);
    expect(percentToBp(" 72,5 ")).toBe(7250);
    expect(percentToBp("0")).toBe(0);
    expect(percentToBp("101")).toBeNull();
    expect(percentToBp("-1")).toBeNull();
    expect(percentToBp("viel")).toBeNull();
    expect(bpToPercent(7250, "de")).toBe("72,5");
  });

  it("Video-Adresse: Mux oder Testvideo", () => {
    expect(playbackUrl(null)).toBeNull();
    expect(playbackUrl("abc123")).toBe("https://stream.mux.com/abc123.m3u8");
    expect(playbackUrl("abc", { muxBase: "https://m.example/" })).toBe("https://m.example/abc.m3u8");
    expect(playbackUrl("mock-playback-1", { mockUrl: "https://t.example/v.m3u8" })).toBe("https://t.example/v.m3u8");
  });

  it("Ablehnen nur mit Grund, „Sonstiges“ mit Text", () => {
    expect(rejectValid(null, "")).toBe(false);
    expect(rejectValid("too_dark", "")).toBe(true);
    expect(rejectValid("other", "  ")).toBe(false);
    expect(rejectValid("other", "Ton fehlt")).toBe(true);
  });
});

describe("Admin: RPCs", () => {
  it("ruft Prüfung, Entscheidung, Bewerbung und Anteil mit den richtigen Parametern", async () => {
    const calls: Call[] = [];
    const config = { url: "http://sb", anonKey: "anon", fetch: fakeFetch(200, [], calls) };
    await getReviewQueue(config, session);
    await reviewVideo(config, session, "v1", false, "too_dark", "Bitte heller filmen");
    await decideApplication(config, session, "app-1", true, null, 7500);
    await setCommission(config, session, "p-eva", 8000);
    expect(calls.map((c) => c.url.split("/rpc/")[1])).toEqual([
      "admin_get_review_queue",
      "admin_review_video",
      "admin_decide_creator_application",
      "admin_set_creator_commission",
    ]);
    expect(JSON.parse(String(calls[1].init.body))).toEqual({
      p_video_id: "v1",
      p_approve: false,
      p_reason: "too_dark",
      p_note: "Bitte heller filmen",
    });
    expect(JSON.parse(String(calls[2].init.body))).toEqual({
      p_application_id: "app-1",
      p_accept: true,
      p_reason: null,
      p_commission_bp: 7500,
    });
    expect((calls[0].init.headers as Record<string, string>).authorization).toBe("Bearer admin-jwt");
  });
});

describe("Admin: Ansichten", () => {
  it("Prüf-Warteschlange zeigt Video, Links mit Preisen und alle Ablehnungsgründe", () => {
    const html = renderToStaticMarkup(
      <ReviewQueue
        locale="de"
        videos={[video({ reports: [{ reason: "Link falsch", created_at: "2026-12-15T09:00:00Z" }] })]}
        onDecide={async () => undefined}
      />,
    );
    expect(html).toContain("Eva schenkt (@eva)");
    expect(html).toContain("<video");
    expect(html).toContain("22,98");
    expect(html).toContain("spielwelt.de");
    expect(html).toContain("nicht auslesbar");
    expect(html).toContain("1 Meldung – offline");
    for (const r of ["Zu dunkel", "Produkt nicht erkennbar", "Link passt nicht zum Produkt", "Kennzeichnung fehlt", "Sonstiges"]) {
      expect(html).toContain(r);
    }
    expect(html).toContain("Freigeben");
    expect(renderToStaticMarkup(<ReviewQueue locale="en" videos={[]} onDecide={async () => undefined} />)).toContain(
      "No videos in review.",
    );
  });

  it("Meldungen: lesbarer Grund, Freitext und Vertrauens-Kennzahlen", () => {
    const html = renderToStaticMarkup(
      <ReviewQueue
        locale="de"
        videos={[
          video({
            review_reason: "reported",
            reports: [
              { reason: "misleading", details: "Preis stimmt nicht", created_at: "2026-12-15T09:00:00Z" },
              { reason: "undisclosed_ad", details: null, created_at: "2026-12-15T10:00:00Z" },
            ],
            creator_trust: { approved_videos: 4, problem_videos: 1, eligible: false, enabled: false },
          }),
        ]}
        onDecide={async () => undefined}
      />,
    );
    expect(html).toContain("2 Meldungen – offline");
    expect(html).toContain("Preis, Link oder Produkt stimmt nicht – „Preis stimmt nicht“");
    expect(html).toContain("Werbung nicht gekennzeichnet");
    expect(html).toContain("Vertrauen: 4 freigegeben, 1 Problemvideo");
    expect(html).not.toContain("direktes Live-Schalten");
    const trusted = renderToStaticMarkup(
      <ReviewQueue
        locale="en"
        videos={[video({ creator_trust: { approved_videos: 12, problem_videos: 0, eligible: true, enabled: false } })]}
        onDecide={async () => undefined}
      />,
    );
    expect(trusted).toContain("Trust: 12 approved, 0 problem videos · meets criteria for direct publishing");
  });

  it("Videoart: gesponsert mit Marke und Rabattcode, sonst Wishlo-Video", () => {
    const sponsored = renderToStaticMarkup(
      <ReviewQueue
        locale="de"
        videos={[video({ kind: "sponsored", brand: "Klangwerk", discount_code: "EVA10", is_ad: true })]}
        onDecide={async () => undefined}
      />,
    );
    expect(sponsored).toContain("Gesponsert · Klangwerk");
    expect(sponsored).toContain("<code>EVA10</code>");
    const wishlo = renderToStaticMarkup(
      <ReviewQueue locale="de" videos={[video({ kind: "wishlo" })]} onDecide={async () => undefined} />,
    );
    expect(wishlo).toContain("Wishlo-Video");
    expect(wishlo).not.toContain("Rabattcode");
  });

  it("Link-Tabelle: nicht verfügbar statt Preis", () => {
    const html = renderToStaticMarkup(
      <LinkTable
        locale="de"
        links={[{ ...video().links[0], availability: "out_of_stock" }]}
      />,
    );
    expect(html).toContain("nicht verfügbar");
    expect(html).not.toContain("22,98");
  });

  it("Bewerbungen und Creator-Liste", () => {
    const apps = renderToStaticMarkup(
      <ApplicationList locale="de" applications={[application]} onDecide={async () => undefined} />,
    );
    expect(apps).toContain("Davids Gadgets");
    expect(apps).toContain("3.100 Follower");
    expect(apps).toContain("https://www.tiktok.com/@davidsgadgets");
    expect(apps).toContain("Zugestimmt: Richtlinien 2026-12-15");
    expect(apps).toContain('value="70"');
    expect(apps).toContain("Annehmen");

    const creators = renderToStaticMarkup(
      <CreatorList
        locale="de"
        creators={[
          {
            profile_id: "p-eva",
            display_name: "Eva schenkt",
            name: "Eva",
            handle: "eva",
            commission_bp: 7250,
            approved_at: "2026-12-01T10:00:00Z",
            approved_videos: 4,
            live_videos: 4,
            in_review: 1,
            social_url: null,
          },
        ]}
        onSetCommission={async () => undefined}
      />,
    );
    expect(creators).toContain("4 live · 1 in Prüfung · 4 freigegeben");
    expect(creators).toContain('value="72,5"');
  });

  it("Einnahmen: Platzhalter bis Schritt 6", () => {
    const html = renderToStaticMarkup(
      <RevenuePanel
        locale="de"
        revenue={{
          days: 30,
          tracking_ready: false,
          clicks: 1234,
          purchases: null,
          commission_cents: null,
          creator_share_cents: null,
          open_payouts_cents: null,
          amazon_cents: null,
        }}
      />,
    );
    expect(html).toContain("1.234");
    expect(html).toContain("Klick-Tracking ist noch nicht aktiv");
    expect(html).toContain("Letzte 30 Tage");
  });

  it("zeigt Käufe, Provisionen, Amazon und den letzten Abgleich", () => {
    const html = renderToStaticMarkup(
      <RevenuePanel
        locale="de"
        revenue={{
          days: 30,
          tracking_ready: true,
          clicks: 120,
          clicks_wishlo: 100,
          clicks_sponsored: 20,
          clicks_amazon: 7,
          purchases: 4,
          commission_cents: 4200,
          creator_share_cents: 2940,
          open_payouts_cents: 2100,
          amazon_cents: 4321,
          last_sync: { network: "skimlinks", at: "2026-12-15T04:17:00Z", stored: 12, error: null },
        }}
        onSaveAmazon={async () => {}}
      />,
    );
    expect(html).toContain("29,40");
    expect(html).toContain("43,21");
    expect(html).toContain("Wishlo 100 · gesponsert 20 · davon Amazon 7");
    expect(html).toContain("Letzter Abgleich (skimlinks)");
    expect(html).toContain("Amazon-Umsatz eintragen");
    expect(html).not.toContain("noch nicht aktiv");
  });

  it("DSA-Transparenz: Meldungen, Bearbeitungszeit, Gründe, Widersprüche", () => {
    const html = renderToStaticMarkup(
      <DsaPanel
        locale="de"
        stats={{
          from: "2026-06-15",
          to: "2026-12-15",
          reports: 12,
          open: 2,
          resolved: 4,
          rejected: 6,
          by_target: { video: 9, comment: 3 },
          by_reason: { misleading: 5, spam: 4 },
          median_hours: 5.5,
          auto_offline: 1,
          actions: { hide: 3 },
          appeals: 2,
          appeals_reverted: 1,
          video_rejections: 4,
        }}
      />,
    );
    expect(html).toContain("Meldungen und Moderation 15. Juni 2026 – 15. Dezember 2026");
    expect(html).toContain("Eingegangene Meldungen");
    expect(html).toContain("5,5 h");
    expect(html).toContain("Preis, Link oder Produkt stimmt nicht: 5");
    expect(html).toContain("2 (davon stattgegeben: 1)");
  });

  it("Euro-Eingabe in Cent", () => {
    expect(euroToCents("123,45")).toBe(12345);
    expect(euroToCents("12 €")).toBe(1200);
    expect(euroToCents("1.5")).toBe(150);
    expect(euroToCents("-3")).toBeNull();
    expect(euroToCents("12,345")).toBeNull();
    expect(euroToCents("")).toBeNull();
  });
});
