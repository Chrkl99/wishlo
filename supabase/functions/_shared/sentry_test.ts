import { assert, assertEquals, assertStringIncludes } from "jsr:@std/assert@1";
import { buildEnvelope, captureException, parseDsn, scrub } from "./sentry.ts";

Deno.test("DSN wird in Envelope-URL und Schlüssel zerlegt", () => {
  assertEquals(parseDsn("https://abc123@o1.ingest.de.sentry.io/42"), {
    url: "https://o1.ingest.de.sentry.io/api/42/envelope/",
    publicKey: "abc123",
    dsn: "https://abc123@o1.ingest.de.sentry.io/42",
  });
  assertEquals(parseDsn(""), null);
  assertEquals(parseDsn("kein-dsn"), null);
  assertEquals(parseDsn("https://o1.ingest.sentry.io/42"), null);
});

Deno.test("Keine personenbezogenen Daten in Meldungen", () => {
  assertEquals(scrub("Fehler für anna@example.com"), "Fehler für [email]");
  assertEquals(scrub("token eyJhbGciOiJIUzI1NiJ9abcdefghijklmnopqrstuv"), "token [token]");
});

Deno.test("Envelope: Kopf, Typ, Ereignis mit Fehlertyp", () => {
  const dsn = parseDsn("https://k@sentry.example/7")!;
  const env = buildEnvelope(dsn, new TypeError("kaputt für a@b.de"), {
    now: new Date("2026-12-10T10:00:00Z"),
    eventId: "e".repeat(32),
    tags: { function: "payouts" },
  });
  const [head, type, event] = env.split("\n").map((l) => JSON.parse(l));
  assertEquals(head.event_id, "e".repeat(32));
  assertEquals(type, { type: "event" });
  assertEquals(event.exception.values[0].type, "TypeError");
  assertEquals(event.exception.values[0].value, "kaputt für [email]");
  assertEquals(event.tags, { function: "payouts" });
});

Deno.test("Ohne DSN: nur Log, kein Versand", async () => {
  let called = false;
  const fake = (() => {
    called = true;
    return Promise.resolve(new Response("{}"));
  }) as typeof fetch;
  const orig = console.error;
  console.error = () => {};
  try {
    assertEquals(await captureException(new Error("x"), {}, { dsn: null, fetch: fake }), false);
    assert(!called);
    assertEquals(await captureException(new Error("x"), {}, { dsn: "https://k@sentry.example/7", fetch: fake }), true);
    assert(called);
  } finally {
    console.error = orig;
  }
});

Deno.test("Versandfehler werden geschluckt", async () => {
  const orig = console.error;
  console.error = () => {};
  try {
    const failing = (() => Promise.reject(new Error("offline"))) as typeof fetch;
    assertEquals(await captureException("text", {}, { dsn: "https://k@sentry.example/7", fetch: failing }), false);
  } finally {
    console.error = orig;
  }
  assertStringIncludes(scrub("ok"), "ok");
});
