import { assertEquals } from "jsr:@std/assert@1";
import { type AffiliateNetwork, type AffiliateTx, NoNetwork } from "../_shared/affiliate.ts";
import { CHUNK, type SyncDeps, syncTransactions } from "./handler.ts";

const tx = (i: number): AffiliateTx => ({
  external_id: `t${i}`,
  sub_id: null,
  merchant: null,
  order_cents: null,
  commission_cents: 100,
  currency: "EUR",
  status: "pending",
  occurred_at: "2026-12-01T00:00:00Z",
});

function setup(network: AffiliateNetwork) {
  const stored: number[] = [];
  const logs: unknown[] = [];
  const d: SyncDeps = {
    network,
    store: (rows) => {
      stored.push(rows.length);
      return Promise.resolve({ stored: rows.length, wishes_marked: 1 });
    },
    log: (e) => {
      logs.push(e);
      return Promise.resolve();
    },
    now: () => Date.parse("2026-12-15T04:17:00Z"),
  };
  return { d, stored, logs };
}

Deno.test("Abgleich: 90 Tage, in Blöcken gespeichert, protokolliert", async () => {
  let range: unknown;
  const net: AffiliateNetwork = {
    name: "skimlinks",
    wrap: (u) => u,
    transactions: (r) => {
      range = r;
      return Promise.resolve(Array.from({ length: CHUNK + 5 }, (_, i) => tx(i)));
    },
  };
  const { d, stored, logs } = setup(net);
  const s = await syncTransactions(d);
  assertEquals(range, { from: "2026-09-16", to: "2026-12-15" });
  assertEquals(stored, [CHUNK, 5]);
  assertEquals([s.fetched, s.stored, s.wishesMarked, s.error], [CHUNK + 5, CHUNK + 5, 2, null]);
  assertEquals(logs.length, 1);
});

Deno.test("Netzwerk-Fehler: protokolliert, nichts gespeichert", async () => {
  const net: AffiliateNetwork = {
    name: "sovrn",
    wrap: (u) => u,
    transactions: () => Promise.reject(new Error("sovrn: reporting not implemented")),
  };
  const { d, stored, logs } = setup(net);
  const s = await syncTransactions(d);
  assertEquals(s.error, "sovrn: reporting not implemented");
  assertEquals(stored, []);
  assertEquals((logs[0] as { error: string }).error, "sovrn: reporting not implemented");
});

Deno.test("Ohne Netzwerk: nichts zu tun", async () => {
  const { d, logs } = setup(new NoNetwork());
  assertEquals((await syncTransactions(d)).fetched, 0);
  assertEquals(logs, []);
});
