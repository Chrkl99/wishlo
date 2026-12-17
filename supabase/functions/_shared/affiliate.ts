// Affiliate-Netzwerke hinter einer Schnittstelle (austauschbar):
// - wrap(): Shop-Link in einen Provisionslink umwandeln, Klick-ID als SubID
// - transactions(): Käufe/Provisionen eines Zeitraums abholen (täglicher Abgleich)
//
// Skimlinks ist angebunden (Link-Umwandlung + Commission-Report), Sovrn nur die
// Link-Umwandlung. Ohne Zugang: "none" (Link bleibt bereinigt, Klick wird
// trotzdem gezählt) bzw. lokal "mock" mit ALLOW_MOCK_AFFILIATE=1.
// Amazon läuft nicht über das Netzwerk, sondern direkt mit dem Partner-Tag.
import { amazonMarketplace, isAmazonHost, stripAffiliateParams } from "./shop_link.ts";

export type NetworkName = "skimlinks" | "sovrn" | "mock" | "none";
export type TargetNetwork = NetworkName | "amazon";
export type TxStatus = "pending" | "confirmed" | "rejected";

/** Eine Transaktion im Format von `affiliate_store_transactions`. Beträge in Cent. */
export interface AffiliateTx {
  external_id: string;
  sub_id: string | null;
  merchant: string | null;
  order_cents: number | null;
  commission_cents: number;
  currency: string;
  status: TxStatus;
  occurred_at: string;
}

export interface DateRange {
  /** YYYY-MM-DD, einschließlich */
  from: string;
  to: string;
}

export interface AffiliateNetwork {
  readonly name: NetworkName;
  wrap(url: string, clickId: string): string;
  transactions(range: DateRange): Promise<AffiliateTx[]>;
}

export class NetworkError extends Error {
  constructor(readonly network: NetworkName, message: string) {
    super(`${network}: ${message}`);
  }
}

type FetchFn = typeof fetch;

/** Betrag in Währungseinheiten (Zahl oder Text "12,34"/"12.34") -> Cent. */
export function toCents(value: unknown): number | null {
  if (typeof value === "number" && Number.isFinite(value)) return Math.round(value * 100);
  if (typeof value === "string" && value.trim() !== "") {
    const n = Number(value.trim().replace(",", "."));
    return Number.isFinite(n) ? Math.round(n * 100) : null;
  }
  return null;
}

// ---------------------------------------------------------------------------
// Kein Netzwerk: Link bleibt bereinigt, keine Transaktionen
// ---------------------------------------------------------------------------
export class NoNetwork implements AffiliateNetwork {
  readonly name = "none" as const;
  wrap(url: string): string {
    return url;
  }
  transactions(): Promise<AffiliateTx[]> {
    return Promise.resolve([]);
  }
}

// ---------------------------------------------------------------------------
// Mock (lokal): Link unverändert; jeder vierte Klick wird zum Kauf,
// nach einem Tag bestätigt. Deterministisch über die Klick-ID.
// ---------------------------------------------------------------------------
export interface MockClick {
  click_id: string;
  created_at: string;
  merchant: string | null;
}

export class MockNetwork implements AffiliateNetwork {
  readonly name = "mock" as const;
  constructor(
    private readonly recentClicks: () => Promise<MockClick[]>,
    private readonly now: () => number = Date.now,
  ) {}

  wrap(url: string): string {
    return url;
  }

  async transactions(): Promise<AffiliateTx[]> {
    const clicks = await this.recentClicks();
    const out: AffiliateTx[] = [];
    for (const c of clicks) {
      const hex = c.click_id.replaceAll("-", "");
      if (parseInt(hex[0], 16) >= 4) continue;
      const order = 2000 + (parseInt(hex.slice(1, 5), 16) % 13000);
      const ageMs = this.now() - Date.parse(c.created_at);
      out.push({
        external_id: `mock-${c.click_id}`,
        sub_id: c.click_id,
        merchant: c.merchant,
        order_cents: order,
        commission_cents: Math.round(order * 0.05),
        currency: "EUR",
        status: ageMs >= 24 * 3600 * 1000 ? "confirmed" : "pending",
        occurred_at: c.created_at,
      });
    }
    return out;
  }
}

// ---------------------------------------------------------------------------
// Skimlinks
// Link:   https://go.skimresources.com/?id=<site>&xs=1&url=<ziel>&xcust=<klick-id>
// Report: OAuth (client credentials) + Commission-Report der Reporting-API.
// Die Feldzuordnung in parseSkimlinksCommission ist nach der öffentlichen
// Doku gebaut und beim Einrichten des Kontos gegen echte Daten zu prüfen
// (docs/TODO-keys.md).
// ---------------------------------------------------------------------------
export interface SkimlinksConfig {
  siteId: string;
  publisherId?: string;
  clientId?: string;
  clientSecret?: string;
  authUrl?: string;
  reportUrl?: string;
}

// deno-lint-ignore no-explicit-any
type Json = any;

export function parseSkimlinksStatus(c: Json): TxStatus {
  const status = String(c?.transaction_details?.status ?? c?.status ?? "").toLowerCase();
  const payment = String(c?.transaction_details?.payment_status ?? c?.payment_status ?? "").toLowerCase();
  if (["cancelled", "canceled", "declined", "rejected", "reversed"].includes(status)) return "rejected";
  if (["confirmed", "approved", "paid", "locked"].includes(status) || payment === "paid") return "confirmed";
  return "pending";
}

export function parseSkimlinksCommission(c: Json): AffiliateTx | null {
  const id = c?.commission_id ?? c?.id;
  const occurred = c?.transaction_details?.transaction_date ?? c?.transaction_date ?? c?.date;
  if (id == null || !occurred) return null;
  const basket = c?.transaction_details?.basket ?? {};
  const commission = toCents(
    c?.transaction_details?.basket?.publisher_amount ?? c?.commission_details?.publisher_amount ??
      c?.publisher_amount ?? c?.commission_amount,
  );
  if (commission == null) return null;
  const date = new Date(occurred);
  if (Number.isNaN(date.getTime())) return null;
  return {
    external_id: String(id),
    sub_id: c?.click_details?.custom_id ?? c?.custom_id ?? c?.xcust ?? null,
    merchant: c?.merchant_details?.merchant_name ?? c?.merchant_name ?? null,
    order_cents: toCents(basket.order_amount ?? c?.order_amount),
    commission_cents: Math.max(commission, 0),
    currency: String(basket.currency ?? c?.currency ?? "EUR").toUpperCase(),
    status: parseSkimlinksStatus(c),
    occurred_at: date.toISOString(),
  };
}

export class SkimlinksNetwork implements AffiliateNetwork {
  readonly name = "skimlinks" as const;
  constructor(private readonly config: SkimlinksConfig, private readonly fetchFn: FetchFn = fetch) {}

  wrap(url: string, clickId: string): string {
    const q = new URLSearchParams({ id: this.config.siteId, xs: "1", url, xcust: clickId });
    return `https://go.skimresources.com/?${q}`;
  }

  private async token(): Promise<string> {
    const { clientId, clientSecret } = this.config;
    if (!clientId || !clientSecret) throw new NetworkError("skimlinks", "reporting not configured");
    const res = await this.fetchFn(this.config.authUrl ?? "https://authentication.skimapis.com/access_token", {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({ client_id: clientId, client_secret: clientSecret, grant_type: "client_credentials" }),
      signal: AbortSignal.timeout(15000),
    });
    if (!res.ok) throw new NetworkError("skimlinks", `auth failed (${res.status})`);
    const body = await res.json();
    if (typeof body?.access_token !== "string") throw new NetworkError("skimlinks", "auth: no token");
    return body.access_token;
  }

  async transactions(range: DateRange): Promise<AffiliateTx[]> {
    const publisher = this.config.publisherId;
    if (!publisher) throw new NetworkError("skimlinks", "reporting not configured");
    const token = await this.token();
    const base = this.config.reportUrl ?? `https://reporting.skimapis.com/publisher/${publisher}/commission-report`;
    const out: AffiliateTx[] = [];
    const limit = 200;
    for (let offset = 0, page = 0; page < 100; page++, offset += limit) {
      const q = new URLSearchParams({
        start_date: range.from,
        end_date: range.to,
        limit: String(limit),
        offset: String(offset),
        access_token: token,
      });
      const res = await this.fetchFn(`${base}?${q}`, { signal: AbortSignal.timeout(20000) });
      if (!res.ok) throw new NetworkError("skimlinks", `report failed (${res.status})`);
      const body = await res.json();
      const rows: Json[] = Array.isArray(body?.commissions) ? body.commissions : [];
      for (const c of rows) {
        const tx = parseSkimlinksCommission(c);
        if (tx) out.push(tx);
      }
      if (rows.length < limit) break;
    }
    return out;
  }
}

// ---------------------------------------------------------------------------
// Sovrn Commerce: Link-Umwandlung (Abgleich noch nicht angebunden)
// Link: https://redirect.viglink.com?key=<api-key>&u=<ziel>&cuid=<klick-id>
// ---------------------------------------------------------------------------
export class SovrnNetwork implements AffiliateNetwork {
  readonly name = "sovrn" as const;
  constructor(private readonly apiKey: string) {}

  wrap(url: string, clickId: string): string {
    const q = new URLSearchParams({ key: this.apiKey, u: url, cuid: clickId });
    return `https://redirect.viglink.com?${q}`;
  }

  transactions(): Promise<AffiliateTx[]> {
    return Promise.reject(new NetworkError("sovrn", "reporting not implemented"));
  }
}

// ---------------------------------------------------------------------------
// Auswahl über die Umgebung
// ---------------------------------------------------------------------------
export function networkFromEnv(
  env: (k: string) => string | undefined,
  deps: { mockClicks: () => Promise<MockClick[]>; fetchFn?: FetchFn },
): AffiliateNetwork {
  const wanted = (env("AFFILIATE_NETWORK") ?? "").toLowerCase();
  if (wanted === "skimlinks" && env("SKIMLINKS_SITE_ID")) {
    return new SkimlinksNetwork({
      siteId: env("SKIMLINKS_SITE_ID")!,
      publisherId: env("SKIMLINKS_PUBLISHER_ID"),
      clientId: env("SKIMLINKS_CLIENT_ID"),
      clientSecret: env("SKIMLINKS_CLIENT_SECRET"),
    }, deps.fetchFn);
  }
  if (wanted === "sovrn" && env("SOVRN_API_KEY")) return new SovrnNetwork(env("SOVRN_API_KEY")!);
  if (wanted === "mock" && env("ALLOW_MOCK_AFFILIATE") === "1") return new MockNetwork(deps.mockClicks);
  return new NoNetwork();
}

// ---------------------------------------------------------------------------
// Ziel eines Klicks
// ---------------------------------------------------------------------------
export interface ResolvedClick {
  kind: "wishlo" | "sponsored";
  url: string;
  host: string;
  asin: string | null;
}

/**
 * Gesponsert: Creator-Link exakt wie eingegeben (nur gezählt).
 * Wishlo: fremde Partner-Parameter entfernen, dann Amazon-Partner-Tag bzw.
 * Provisionslink des Netzwerks mit der Klick-ID als SubID.
 */
export function affiliateTarget(
  r: ResolvedClick,
  clickId: string,
  network: AffiliateNetwork,
  amazonTag: string | null,
): { url: string; network: TargetNetwork } {
  if (r.kind === "sponsored") return { url: r.url, network: "none" };
  const clean = stripAffiliateParams(r.url) ?? r.url;
  const host = (() => {
    try {
      return new URL(clean).hostname;
    } catch {
      return r.host;
    }
  })();
  if (isAmazonHost(host)) {
    if (!amazonTag) return { url: clean, network: "none" };
    // Amazon erlaubt keine SubID je Klick: nur der Partner-Tag
    const target = r.asin ? new URL(`https://${amazonMarketplace(host)}/dp/${r.asin}`) : new URL(clean);
    target.searchParams.set("tag", amazonTag);
    return { url: target.toString(), network: "amazon" };
  }
  return { url: network.wrap(clean, clickId), network: network.name };
}
