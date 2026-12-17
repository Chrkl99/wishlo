import { renderToStaticMarkup } from "react-dom/server";
import { describe, expect, it } from "vitest";
import { AppealList, KpiRow, QueueList, SignIn } from "@/components/AdminClient";
import {
  AdminError,
  allowedActions,
  type Appeal,
  getQueue,
  isAdmin,
  needsReason,
  type QueueItem,
  resolveItem,
  sessionValid,
  signIn,
} from "@/lib/admin";
import { captureLinkView, linkId } from "@/lib/analytics";
import { buildEnvelope, parseDsn, reportError, scrub } from "@/lib/sentry";

type Call = { url: string; init: RequestInit };

function fakeFetch(status: number, body: unknown, calls: Call[] = []) {
  return (async (url: string, init: RequestInit) => {
    calls.push({ url, init });
    return new Response(body === undefined ? "" : JSON.stringify(body), { status });
  }) as unknown as typeof fetch;
}

const session = { accessToken: "user-jwt", expiresAt: 2_000_000_000 };

const item = (over: Partial<QueueItem> = {}): QueueItem => ({
  target_type: "video",
  target_id: "v1",
  source: "reports",
  report_count: 2,
  reporter_count: 2,
  reports: [
    { reason: "Spam", created_at: "2026-12-09T10:00:00Z", status: "open" },
    { reason: "Werbung", created_at: "2026-12-09T11:00:00Z", status: "open" },
  ],
  first_at: "2026-12-09T10:00:00Z",
  last_at: "2026-12-09T11:00:00Z",
  target: { author_name: "Eva", author_handle: "eva", text: "Mein Lieblingsspiel", status: "live", thumbnail_url: null },
  strikes: 1,
  actions: [],
  ...over,
});

describe("Admin-API", () => {
  it("meldet an und ruft RPCs mit dem Nutzertoken", async () => {
    const calls: Call[] = [];
    const s = await signIn(
      { url: "http://sb/", anonKey: "anon", fetch: fakeFetch(200, { access_token: "t", expires_at: 99 }, calls) },
      " admin@example.com ",
      "pw",
    );
    expect(s).toEqual({ accessToken: "t", expiresAt: 99 });
    expect(calls[0].url).toBe("http://sb/auth/v1/token?grant_type=password");
    expect(JSON.parse(String(calls[0].init.body)).email).toBe("admin@example.com");

    const rpcCalls: Call[] = [];
    await resolveItem({ url: "http://sb", anonKey: "anon", fetch: fakeFetch(200, { action: "hide" }, rpcCalls) },
      session, "video", "v1", "hide", "Spam");
    expect(rpcCalls[0].url).toBe("http://sb/rest/v1/rpc/admin_resolve");
    expect((rpcCalls[0].init.headers as Record<string, string>).authorization).toBe("Bearer user-jwt");
    expect(JSON.parse(String(rpcCalls[0].init.body))).toEqual({
      p_target_type: "video", p_target_id: "v1", p_action: "hide", p_reason: "Spam",
    });
  });

  it("falsches Passwort und fehlende Rechte werden zu Fehlercodes", async () => {
    await expect(signIn({ url: "http://sb", anonKey: "a", fetch: fakeFetch(400, { error_code: "invalid_credentials" }) },
      "x@y.de", "pw")).rejects.toMatchObject({ code: "invalid_credentials" });
    await expect(getQueue({ url: "http://sb", anonKey: "a", fetch: fakeFetch(403, { code: "42501" }) }, session, "open"))
      .rejects.toBeInstanceOf(AdminError);
    await expect(getQueue({ url: "http://sb", anonKey: "a", fetch: fakeFetch(401, {}) }, session, "open"))
      .rejects.toMatchObject({ code: "session_expired" });
    expect(await isAdmin({ url: "http://sb", anonKey: "a", fetch: fakeFetch(200, false) }, session)).toBe(false);
  });

  it("Aktionen je Inhaltstyp und Begründungspflicht wie im Backend", () => {
    expect(allowedActions("profile")).toEqual(["dismiss", "ban"]);
    expect(allowedActions("message")).not.toContain("delete");
    expect(allowedActions("video")).toEqual(["dismiss", "hide", "delete", "ban"]);
    expect(needsReason("dismiss")).toBe(false);
    expect(needsReason("hide")).toBe(true);
    expect(sessionValid(session, 1_000)).toBe(true);
    expect(sessionValid({ accessToken: "x", expiresAt: 100 }, 1_000)).toBe(false);
    expect(sessionValid(null)).toBe(false);
  });
});

describe("Admin-Ansicht", () => {
  it("zeigt Meldungen mit Gründen, Autorin, Verstößen und passenden Knöpfen", () => {
    const html = renderToStaticMarkup(
      <QueueList locale="de" items={[item()]} readOnly={false} onResolve={async () => undefined} />,
    );
    expect(html).toContain("2 Meldungen von 2 Personen");
    expect(html).toContain("„Spam“");
    expect(html).toContain("von Eva (@eva)");
    expect(html).toContain("1 früherer Verstoß");
    expect(html).toContain("Ausblenden");
    expect(html).toContain("Konto sperren");
    expect(html).toContain("Begründung für die betroffene Person");
  });

  it("automatisch geprüfte Videos und Profile", () => {
    const html = renderToStaticMarkup(
      <QueueList
        locale="de"
        items={[item({ source: "auto", report_count: 0, reports: [] }), item({ target_type: "profile", target_id: "p1" })]}
        readOnly={false}
        onResolve={async () => undefined}
      />,
    );
    expect(html).toContain("Automatische Prüfung");
    expect(html).toContain("Freigeben");
    expect(html.match(/Löschen/g)?.length).toBe(1);
  });

  it("Verlauf ohne Knöpfe, leere Liste, Kennzahlen", () => {
    const closed = renderToStaticMarkup(
      <QueueList locale="de" items={[item({ actions: [{ action: "hide", reason: "Spam", created_at: "", appeal_status: null }] })]}
        readOnly onResolve={async () => undefined} />,
    );
    expect(closed).not.toContain("Konto sperren");
    expect(closed).toContain("Entscheidung: Ausblenden – Spam");
    expect(renderToStaticMarkup(<QueueList locale="en" items={[]} readOnly onResolve={async () => undefined} />))
      .toContain("Nothing to do.");
    const kpis = renderToStaticMarkup(
      <KpiRow locale="de" kpis={{ accounts_total: 5, accounts_7d: 2, main_profiles_sharing: 1, child_lists_shared: 1,
        groups_total: 2, groups_funded: 1, open_reports: 3, videos_in_review: 1, open_appeals: 0,
        creator_applications_open: 4, creators: 2 }} />,
    );
    expect(kpis).toContain("Gruppen mit Ziel erreicht");
    expect(kpis).toContain("<dd>3</dd>");
    expect(kpis).toContain("Offene Bewerbungen");
  });

  it("Widersprüche mit Text und beiden Entscheidungen; Anmeldung", () => {
    const appeal: Appeal = {
      id: "a1", target_type: "video", target_id: "v1", action: "hide", reason: "Werbung", preview: "Video",
      created_at: "2026-12-08T10:00:00Z", appeal_text: "Ist gekennzeichnet", appealed_at: "2026-12-09T10:00:00Z",
      target: null,
    };
    const html = renderToStaticMarkup(<AppealList locale="de" appeals={[appeal]} onDecide={async () => undefined} />);
    expect(html).toContain("Ist gekennzeichnet");
    expect(html).toContain("Stattgeben (rückgängig)");
    expect(html).toContain("Ablehnen (bleibt)");
    const signin = renderToStaticMarkup(<SignIn locale="de" error="Dieses Konto hat keine Admin-Rechte." onSignIn={async () => undefined} />);
    expect(signin).toContain('type="password"');
    expect(signin).toContain("keine Admin-Rechte");
  });
});

describe("Sentry und PostHog (Web)", () => {
  it("DSN, Envelope ohne personenbezogene Daten", () => {
    const dsn = parseDsn("https://k@o1.ingest.de.sentry.io/9")!;
    expect(dsn.url).toBe("https://o1.ingest.de.sentry.io/api/9/envelope/");
    expect(parseDsn("")).toBeNull();
    const event = JSON.parse(buildEnvelope(dsn, new Error("kaputt bei a@b.de"), { eventId: "e" }).split("\n")[2]);
    expect(event.exception.values[0].value).toBe("kaputt bei [email]");
    expect(scrub("x".repeat(40))).toBe("[token]");
  });

  it("ohne DSN kein Versand", async () => {
    const calls: Call[] = [];
    const orig = console.error;
    console.error = () => undefined;
    expect(await reportError(new Error("x"), {}, { dsn: null, fetch: fakeFetch(200, {}, calls) })).toBe(false);
    expect(calls.length).toBe(0);
    expect(await reportError(new Error("x"), {}, { dsn: "https://k@s.example/1", fetch: fakeFetch(200, {}, calls) })).toBe(true);
    console.error = orig;
  });

  it("Link-Aufruf: ohne Schlüssel nichts, sonst ohne den Link selbst", async () => {
    const token = "t".repeat(40);
    const calls: Call[] = [];
    expect(await captureLinkView({ key: null, host: "https://ph", fetch: fakeFetch(200, {}, calls) }, "wishlist", token))
      .toBe(false);
    expect(calls.length).toBe(0);
    expect(await captureLinkView({ key: "phc_x", host: "https://ph", fetch: fakeFetch(200, {}, calls) }, "wishlist", token))
      .toBe(true);
    const body = JSON.parse(String(calls[0].init.body));
    expect(body.event).toBe("shared_link_viewed");
    expect(body.properties.link_id).toBe(await linkId(token));
    expect(String(calls[0].init.body)).not.toContain(token);
  });
});
