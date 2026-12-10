import { assertEquals } from "jsr:@std/assert@1";
import {
  type CleanupDeps,
  type CleanupItem,
  deleteAccount,
  jwtPayload,
  processCleanup,
  recentlySignedIn,
} from "./account_deletion.ts";

function token(payload: Record<string, unknown>): string {
  const b64 = btoa(JSON.stringify(payload)).replace(/=+$/, "").replace(/\+/g, "-").replace(/\//g, "_");
  return `Bearer eyJhbGciOiJIUzI1NiJ9.${b64}.sig`;
}

const NOW = 1_800_000_000;

function fakeCleanup() {
  const removed: [string, string[]][] = [];
  const muxDeleted: string[] = [];
  const completed: { done: number[]; failed: Record<string, string> }[] = [];
  const deps: CleanupDeps = {
    removeObjects: (bucket, paths) => {
      if (bucket === "broken") return Promise.reject(new Error("storage down"));
      removed.push([bucket, paths]);
      return Promise.resolve();
    },
    deleteMuxAsset: (id) => {
      muxDeleted.push(id);
      return Promise.resolve();
    },
    complete: (done, failed) => {
      completed.push({ done, failed });
      return Promise.resolve();
    },
  };
  return { deps, removed, muxDeleted, completed };
}

const items: CleanupItem[] = [
  { id: 1, bucket: "avatars", path: "u1/a.jpg", mux_asset_id: null },
  { id: 2, bucket: "chat-media", path: "c1/x.jpg", mux_asset_id: null },
  { id: 3, bucket: "avatars", path: "u1/b.jpg", mux_asset_id: null },
  { id: 4, bucket: null, path: null, mux_asset_id: "asset-1" },
];

Deno.test("jwtPayload liest das Token, recentlySignedIn prüft amr", () => {
  const p = jwtPayload(token({ sub: "u1", amr: [{ method: "password", timestamp: NOW - 30 }] }))!;
  assertEquals(p.sub, "u1");
  assertEquals(recentlySignedIn(p, NOW), true);
  assertEquals(recentlySignedIn(p, NOW + 3600), false);
  assertEquals(recentlySignedIn({ sub: "u1" }, NOW), false);
  assertEquals(jwtPayload("Basic abc"), null);
  assertEquals(jwtPayload("Bearer nicht.base64!"), null);
});

Deno.test("Aufräumen: Dateien je Bucket gebündelt, Mux-Assets einzeln, Fehler bleiben liegen", async () => {
  const f = fakeCleanup();
  const s = await processCleanup([...items, { id: 5, bucket: "broken", path: "p", mux_asset_id: null }], f.deps);
  assertEquals(s, { files: 3, assets: 1, failed: 1 });
  assertEquals(f.removed, [["avatars", ["u1/a.jpg", "u1/b.jpg"]], ["chat-media", ["c1/x.jpg"]]]);
  assertEquals(f.muxDeleted, ["asset-1"]);
  assertEquals(f.completed[0].done.sort(), [1, 2, 3, 4]);
  assertEquals(Object.keys(f.completed[0].failed), ["5"]);
});

Deno.test("Aufräumen ohne Mux-Schlüssel: Assets gelten als erledigt (Mock)", async () => {
  const f = fakeCleanup();
  const s = await processCleanup([items[3]], { ...f.deps, deleteMuxAsset: null });
  assertEquals(s.assets, 1);
  assertEquals(f.completed[0].done, [4]);
});

Deno.test("Nichts zu tun: kein Aufruf an die Datenbank", async () => {
  const f = fakeCleanup();
  await processCleanup([], f.deps);
  assertEquals(f.completed.length, 0);
});

function deletionDeps(blockers: unknown[] = []) {
  const f = fakeCleanup();
  const deleted: string[] = [];
  return {
    f,
    deleted,
    deps: {
      blockers: () => Promise.resolve(blockers),
      deleteAccount: (id: string) => {
        deleted.push(id);
        return Promise.resolve({ cleanup: items });
      },
      cleanup: f.deps,
      now: () => NOW,
    },
  };
}

Deno.test("Löschen: nur angemeldet", async () => {
  const d = deletionDeps();
  assertEquals((await deleteAccount(null, d.deps)).status, 401);
  assertEquals((await deleteAccount(token({ sub: "u1", role: "anon" }), d.deps)).status, 401);
  assertEquals(d.deleted, []);
});

Deno.test("Löschen: Gruppen mit Geld blockieren, mit Liste", async () => {
  const d = deletionDeps([{ group_id: "g1", reason: "money" }]);
  const r = await deleteAccount(
    token({ sub: "u1", role: "authenticated", amr: [{ method: "password", timestamp: NOW }] }),
    d.deps,
  );
  assertEquals(r.status, 409);
  assertEquals(r.body, { code: "WL409", hint: "blocked", blockers: [{ group_id: "g1", reason: "money" }] });
  assertEquals(d.deleted, []);
});

Deno.test("Löschen: alte Anmeldung verlangt erneutes Anmelden", async () => {
  const d = deletionDeps();
  const r = await deleteAccount(
    token({ sub: "u1", role: "authenticated", amr: [{ method: "password", timestamp: NOW - 3600 }] }),
    d.deps,
  );
  assertEquals(r, { status: 401, body: { code: "reauth_required" } });
  assertEquals(d.deleted, []);
});

Deno.test("Löschen: frisch angemeldet -> Konto weg, Dateien aufgeräumt", async () => {
  const d = deletionDeps();
  const r = await deleteAccount(
    token({ sub: "u1", role: "authenticated", amr: [{ method: "oauth", timestamp: NOW - 60 }] }),
    d.deps,
  );
  assertEquals(r, { status: 200, body: { deleted: true, cleanup: { files: 3, assets: 1, failed: 0 } } });
  assertEquals(d.deleted, ["u1"]);
});
