import { describe, expect, it } from "vitest";
import { ApiError } from "@/lib/api";
import {
  completeMockCheckout,
  daysLeft,
  errorKey,
  getGroupInvite,
  joinAsGuest,
  progressOf,
  safeReturnUrl,
  startGuestCheckout,
} from "@/lib/groups";

const TOKEN = "g".repeat(40);

function fakeFetch(status: number, body: unknown) {
  const calls: { url: string; init: RequestInit }[] = [];
  const f = (async (url: string, init: RequestInit) => {
    calls.push({ url, init });
    return new Response(body === undefined ? "" : JSON.stringify(body), { status });
  }) as unknown as typeof fetch;
  return { f, calls };
}

const cfg = (f: typeof fetch) => ({ url: "http://db.test/", anonKey: "anon", fetch: f });

describe("Gruppen-API im Browser", () => {
  it("lädt die Einladung mit Gast-Geheimnis", async () => {
    const { f, calls } = fakeFetch(200, { id: "g1" });
    expect(await getGroupInvite(cfg(f), TOKEN, "secret")).toEqual({ id: "g1" });
    expect(calls[0].url).toBe("http://db.test/rest/v1/rpc/get_group_invite");
    expect(JSON.parse(String(calls[0].init.body))).toEqual({ p_invite_token: TOKEN, p_guest_secret: "secret" });
    expect((calls[0].init.headers as Record<string, string>).apikey).toBe("anon");
  });

  it("fragt unplausible Links gar nicht erst ab", async () => {
    const { f, calls } = fakeFetch(200, null);
    expect(await getGroupInvite(cfg(f), "kurz")).toBeNull();
    expect(calls).toHaveLength(0);
  });

  it("Beitreten: Name und E-Mail getrimmt, Fehlercodes mit Hinweis", async () => {
    const ok = fakeFetch(200, "geheim");
    expect(await joinAsGuest(cfg(ok.f), TOKEN, "  Oma ", " oma@example.com ")).toBe("geheim");
    expect(JSON.parse(String(ok.calls[0].init.body))).toEqual({
      p_invite_token: TOKEN,
      p_name: "Oma",
      p_email: "oma@example.com",
    });

    const bad = fakeFetch(400, { code: "22023", hint: "email" });
    const err = await joinAsGuest(cfg(bad.f), TOKEN, "Oma", "x").catch((e) => e);
    expect(err).toBeInstanceOf(ApiError);
    expect(errorKey(err)).toBe("email");
  });

  it("Checkout und Test-Zahlung über die Edge Function", async () => {
    const { f, calls } = fakeFetch(200, { url: "https://pay.test/x", total_cents: 1293 });
    await startGuestCheckout(cfg(f), TOKEN, "s", "sepa_debit");
    expect(calls[0].url).toBe("http://db.test/functions/v1/payments");
    expect(JSON.parse(String(calls[0].init.body))).toEqual({
      action: "guest_checkout",
      invite_token: TOKEN,
      guest_secret: "s",
      method: "sepa_debit",
    });
    await completeMockCheckout(cfg(f), "cs_mock_abc12345", "paid");
    expect(JSON.parse(String(calls[1].init.body))).toEqual({
      action: "mock_complete",
      session_id: "cs_mock_abc12345",
      outcome: "paid",
    });
  });

  it("Fehlertexte je Code", () => {
    expect(errorKey(new ApiError("WL409:paid"))).toBe("paid");
    expect(errorKey(new ApiError("WL409:full"))).toBe("full");
    expect(errorKey(new ApiError("WL409:closed"))).toBe("closed");
    expect(errorKey(new ApiError("WL404"))).toBe("closed");
    expect(errorKey(new ApiError("WL429"))).toBe("rate");
    expect(errorKey(new ApiError("22023:name"))).toBe("name");
    expect(errorKey(new Error("boom"))).toBe("generic");
  });

  it("Fortschritt und Restzeit", () => {
    expect(progressOf({ collected_cents: 1257, target_cents: 2515 })).toBeCloseTo(0.4998, 3);
    expect(progressOf({ collected_cents: 5000, target_cents: 2515 })).toBe(1);
    expect(progressOf({ collected_cents: 0, target_cents: null })).toBe(0);
    const now = new Date("2026-12-09T12:00:00Z");
    expect(daysLeft("2026-12-12T13:00:00Z", now)).toBe(3);
    expect(daysLeft("2026-12-01T00:00:00Z", now)).toBe(0);
    expect(daysLeft(null, now)).toBeNull();
  });

  it("Rückleitung nur auf die eigene Einladungsseite", () => {
    const origin = "https://wishlo.app";
    expect(safeReturnUrl("https://wishlo.app/g/abc?paid=1", origin)).toBe("https://wishlo.app/g/abc?paid=1");
    expect(safeReturnUrl("/g/abc?cancelled=1", origin)).toBe("https://wishlo.app/g/abc?cancelled=1");
    expect(safeReturnUrl("https://evil.test/g/abc", origin)).toBeNull();
    expect(safeReturnUrl("https://wishlo.app/l/abc", origin)).toBeNull();
    expect(safeReturnUrl("javascript:alert(1)", origin)).toBeNull();
    expect(safeReturnUrl(null, origin)).toBeNull();
  });
});
