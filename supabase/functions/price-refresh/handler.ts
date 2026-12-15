// Täglicher Preisabruf ohne HTTP- und Datenbank-Details (testbar).
// Schonend: je Adresse höchstens einmal am Tag (das regelt die Datenbank),
// je Shop nacheinander mit Pause, wenige Shops parallel, Zeitbudget je Lauf.
import { type CheckDeps, checkLink, isAmazonHost } from "../_shared/shop_link.ts";
import type { Availability } from "../_shared/product_page.ts";

export interface DueLink {
  url: string;
  host: string;
  asin: string | null;
}

export interface StoreInput {
  url: string;
  status: "ok" | "failed" | "unavailable";
  priceCents: number | null;
  currency: string | null;
  availability: Availability;
  error: string | null;
  source: "page" | "amazon" | "mock";
  durationMs: number;
}

export interface RefreshDeps extends CheckDeps {
  claim(limit: number): Promise<DueLink[]>;
  store(result: StoreInput): Promise<void>;
  release(urls: string[]): Promise<void>;
  sleep(ms: number): Promise<void>;
  now(): number;
  /** "mock" für Beispiel-Shops im lokalen Betrieb, sonst "page". */
  sourceOf(host: string): "page" | "mock";
}

export interface RefreshOptions {
  batch: number;
  /** Gleichzeitig bearbeitete Shops. */
  parallelHosts: number;
  /** Pause zwischen zwei Abrufen beim selben Shop. */
  perHostDelayMs: number;
  /** Danach keine neuen Abrufe mehr starten (Rest wird freigegeben). */
  budgetMs: number;
}

export const DEFAULT_OPTIONS: RefreshOptions = {
  batch: 60,
  parallelHosts: 4,
  perHostDelayMs: 1500,
  budgetMs: 110_000,
};

export interface RefreshSummary {
  claimed: number;
  ok: number;
  failed: number;
  unavailable: number;
  released: number;
}

export async function refreshPrices(
  deps: RefreshDeps,
  options: RefreshOptions = DEFAULT_OPTIONS,
): Promise<RefreshSummary> {
  const start = deps.now();
  const due = await deps.claim(options.batch);
  const summary: RefreshSummary = { claimed: due.length, ok: 0, failed: 0, unavailable: 0, released: 0 };

  // Nach Shop gruppieren (Amazon zählt als ein Shop)
  const byHost = new Map<string, DueLink[]>();
  for (const link of due) {
    const key = isAmazonHost(link.host) ? "amazon" : link.host;
    byHost.set(key, [...(byHost.get(key) ?? []), link]);
  }
  const queues = [...byHost.values()];
  const skipped: string[] = [];

  async function worker() {
    for (let queue = queues.shift(); queue; queue = queues.shift()) {
      for (let i = 0; i < queue.length; i++) {
        const link = queue[i];
        if (deps.now() - start > options.budgetMs) {
          skipped.push(...queue.slice(i).map((l) => l.url));
          break;
        }
        if (i > 0) await deps.sleep(options.perHostDelayMs);
        const t0 = deps.now();
        const check = await checkLink(deps, link.url, "wishlo");
        const status = check.status;
        summary[status]++;
        await deps.store({
          url: link.url,
          status,
          priceCents: status === "ok" ? check.priceCents : null,
          currency: status === "ok" ? check.currency : null,
          availability: check.availability,
          error: check.error,
          source: check.asin ? "amazon" : deps.sourceOf(link.host),
          durationMs: Math.max(0, Math.round(deps.now() - t0)),
        });
      }
    }
  }
  await Promise.all(Array.from({ length: Math.max(1, options.parallelHosts) }, worker));

  if (skipped.length > 0) {
    await deps.release(skipped);
    summary.released = skipped.length;
  }
  return summary;
}
