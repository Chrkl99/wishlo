// Konto löschen: Sperren prüfen, frische Anmeldung verlangen, Datenbank
// aufräumen (Postgres-Funktion delete_account), dann Dateien in Storage und
// Mux entfernen. Was dabei scheitert, bleibt in media_cleanup und wird von
// group-jobs erneut versucht.

export interface CleanupItem {
  id: number;
  bucket: string | null;
  path: string | null;
  mux_asset_id: string | null;
}

export interface CleanupDeps {
  removeObjects(bucket: string, paths: string[]): Promise<void>;
  /** null = Mux nicht eingerichtet (Mock): gilt als erledigt */
  deleteMuxAsset: ((assetId: string) => Promise<void>) | null;
  complete(done: number[], failed: Record<string, string>): Promise<void>;
}

export interface CleanupSummary {
  files: number;
  assets: number;
  failed: number;
}

export async function processCleanup(items: CleanupItem[], deps: CleanupDeps): Promise<CleanupSummary> {
  const done: number[] = [];
  const failed: Record<string, string> = {};
  const summary: CleanupSummary = { files: 0, assets: 0, failed: 0 };

  const byBucket = new Map<string, CleanupItem[]>();
  for (const item of items) {
    if (item.bucket && item.path) {
      byBucket.set(item.bucket, [...(byBucket.get(item.bucket) ?? []), item]);
    }
  }
  for (const [bucket, list] of byBucket) {
    // Storage nimmt bis zu 1000 Pfade pro Aufruf
    for (let i = 0; i < list.length; i += 500) {
      const chunk = list.slice(i, i + 500);
      try {
        await deps.removeObjects(bucket, chunk.map((c) => c.path!));
        done.push(...chunk.map((c) => c.id));
        summary.files += chunk.length;
      } catch (e) {
        for (const c of chunk) failed[String(c.id)] = message(e);
        summary.failed += chunk.length;
      }
    }
  }
  for (const item of items) {
    if (!item.mux_asset_id) continue;
    try {
      if (deps.deleteMuxAsset) await deps.deleteMuxAsset(item.mux_asset_id);
      done.push(item.id);
      summary.assets++;
    } catch (e) {
      failed[String(item.id)] = message(e);
      summary.failed++;
    }
  }
  if (done.length || Object.keys(failed).length) await deps.complete(done, failed);
  return summary;
}

function message(e: unknown): string {
  return (e instanceof Error ? e.message : String(e)).slice(0, 300);
}

/** Inhalt eines JWT ohne Prüfung (die Signatur prüft das Gateway). */
export function jwtPayload(authorization: string | null): Record<string, unknown> | null {
  const token = authorization?.startsWith("Bearer ") ? authorization.slice(7) : null;
  const part = token?.split(".")[1];
  if (!part) return null;
  try {
    const b64 = part.replace(/-/g, "+").replace(/_/g, "/").padEnd(Math.ceil(part.length / 4) * 4, "=");
    return JSON.parse(new TextDecoder().decode(Uint8Array.from(atob(b64), (c) => c.charCodeAt(0))));
  } catch {
    return null;
  }
}

/** Letzte Anmeldung (Passwort, OAuth, Magic Link …) liegt höchstens maxAgeSeconds zurück.
 * Supabase schreibt sie als `amr: [{ method, timestamp }]` in das Token; ein
 * Token-Refresh ändert sie nicht. */
export function recentlySignedIn(payload: Record<string, unknown>, nowSeconds: number, maxAgeSeconds = 600): boolean {
  const amr = Array.isArray(payload.amr) ? payload.amr : [];
  const latest = Math.max(
    0,
    ...amr.map((a) => (typeof a?.timestamp === "number" ? a.timestamp : 0)),
  );
  return latest > 0 && nowSeconds - latest <= maxAgeSeconds && latest <= nowSeconds + 60;
}

export type DeletionResult =
  | { status: 200; body: { deleted: true; cleanup: CleanupSummary } }
  | { status: 401; body: { code: "reauth_required" | "not_signed_in" } }
  | { status: 409; body: { code: "WL409"; hint: "blocked"; blockers: unknown[] } };

export interface DeletionDeps {
  blockers(): Promise<unknown[]>;
  deleteAccount(accountId: string): Promise<{ cleanup: CleanupItem[] }>;
  cleanup: CleanupDeps;
  now?: () => number;
}

export async function deleteAccount(authorization: string | null, deps: DeletionDeps): Promise<DeletionResult> {
  const payload = jwtPayload(authorization);
  const sub = typeof payload?.sub === "string" ? payload.sub : null;
  if (!payload || !sub || payload.role !== "authenticated") {
    return { status: 401, body: { code: "not_signed_in" } };
  }
  const blockers = await deps.blockers();
  if (blockers.length > 0) {
    return { status: 409, body: { code: "WL409", hint: "blocked", blockers } };
  }
  const now = deps.now?.() ?? Math.floor(Date.now() / 1000);
  if (!recentlySignedIn(payload, now)) {
    return { status: 401, body: { code: "reauth_required" } };
  }
  const result = await deps.deleteAccount(sub);
  const cleanup = await processCleanup(result.cleanup ?? [], deps.cleanup);
  return { status: 200, body: { deleted: true, cleanup } };
}

/** Echte Abhängigkeiten: Storage-API mit Service-Schlüssel, Mux (oder Mock), RPC. */
export function cleanupDepsFromEnv(
  rpc: (fn: string, params: Record<string, unknown>) => Promise<unknown>,
  mux: { deleteAsset(id: string): Promise<void> } | null,
): CleanupDeps {
  const url = Deno.env.get("SUPABASE_URL")!;
  const key = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;
  return {
    async removeObjects(bucket, paths) {
      const res = await fetch(`${url}/storage/v1/object/${encodeURIComponent(bucket)}`, {
        method: "DELETE",
        headers: { apikey: key, Authorization: `Bearer ${key}`, "Content-Type": "application/json" },
        body: JSON.stringify({ prefixes: paths }),
      });
      const text = await res.text();
      if (!res.ok) throw new Error(`storage ${res.status}: ${text.slice(0, 200)}`);
    },
    deleteMuxAsset: mux ? (id) => mux.deleteAsset(id) : null,
    complete: async (done, failed) => {
      await rpc("complete_media_cleanup", { p_done: done, p_failed: failed });
    },
  };
}
