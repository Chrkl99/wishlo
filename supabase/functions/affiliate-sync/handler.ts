// Täglicher Abgleich: Transaktionen des Netzwerks holen und speichern.
// Das Backend ordnet SubID -> Klick -> Video -> Creator zu und markiert
// bestätigte Käufe als "besorgt". Fenster: die letzten 90 Tage (Status
// ändert sich bei den Netzwerken über Wochen), erneutes Speichern ist idempotent.
import type { AffiliateNetwork, AffiliateTx } from "../_shared/affiliate.ts";

export interface SyncDeps {
  network: AffiliateNetwork;
  store(rows: AffiliateTx[]): Promise<{ stored: number; wishes_marked: number }>;
  log(entry: { durationMs: number; fetched: number; stored: number; error: string | null }): Promise<void>;
  now(): number;
}

export interface SyncSummary {
  network: string;
  fetched: number;
  stored: number;
  wishesMarked: number;
  error: string | null;
}

export const WINDOW_DAYS = 90;
export const CHUNK = 200;

const day = (ms: number) => new Date(ms).toISOString().slice(0, 10);

export async function syncTransactions(deps: SyncDeps, windowDays = WINDOW_DAYS): Promise<SyncSummary> {
  const started = deps.now();
  const summary: SyncSummary = { network: deps.network.name, fetched: 0, stored: 0, wishesMarked: 0, error: null };
  if (deps.network.name === "none") return summary;
  try {
    const rows = await deps.network.transactions({
      from: day(started - windowDays * 24 * 3600 * 1000),
      to: day(started),
    });
    summary.fetched = rows.length;
    for (let i = 0; i < rows.length; i += CHUNK) {
      const r = await deps.store(rows.slice(i, i + CHUNK));
      summary.stored += r.stored;
      summary.wishesMarked += r.wishes_marked;
    }
  } catch (e) {
    summary.error = e instanceof Error ? e.message : String(e);
  }
  await deps.log({
    durationMs: deps.now() - started,
    fetched: summary.fetched,
    stored: summary.stored,
    error: summary.error,
  });
  return summary;
}
