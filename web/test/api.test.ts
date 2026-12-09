import { describe, expect, it, vi } from "vitest";
import { ApiError, appLinks, getSharedPreview, isPlausibleToken } from "@/lib/api";

const TOKEN = "seed-share-token-ben-birthday-2027-0123456789abcdef";

function fakeFetch(status: number, body: unknown) {
  return vi.fn(async (_url: string | URL | Request, _init?: RequestInit) =>
    new Response(body === undefined ? "" : JSON.stringify(body), { status }),
  );
}

describe("isPlausibleToken", () => {
  it("lässt nur lange, URL-sichere Tokens zu", () => {
    expect(isPlausibleToken(TOKEN)).toBe(true);
    expect(isPlausibleToken("kurz")).toBe(false);
    expect(isPlausibleToken(`${"a".repeat(40)}/../x`)).toBe(false);
  });
});

describe("getSharedPreview", () => {
  it("fragt get_shared_wishlist anonym mit dem öffentlichen Schlüssel ab", async () => {
    const fetch = fakeFetch(200, { preview: true, wishlist: {}, profile: {}, items: [] });
    const list = await getSharedPreview({ url: "http://db.test/", anonKey: "anon", fetch }, TOKEN);
    expect(list?.preview).toBe(true);
    const [url, init] = fetch.mock.calls[0]!;
    expect(url).toBe("http://db.test/rest/v1/rpc/get_shared_wishlist");
    const h = init!.headers as Record<string, string>;
    expect(h.apikey).toBe("anon");
    expect(h.authorization).toBe("Bearer anon");
    expect(JSON.parse(init!.body as string)).toEqual({ p_token: TOKEN });
  });

  it("unplausible Tokens werden gar nicht erst abgefragt", async () => {
    const fetch = fakeFetch(200, null);
    expect(await getSharedPreview({ url: "http://db.test", anonKey: "a", fetch }, "x")).toBeNull();
    expect(fetch).not.toHaveBeenCalled();
  });

  it("abgelaufen/unbekannt ergibt null, andere Fehler werfen", async () => {
    const cfg = (status: number, body: unknown) => ({ url: "http://db.test", anonKey: "a", fetch: fakeFetch(status, body) });
    expect(await getSharedPreview(cfg(400, { code: "WL404" }), TOKEN)).toBeNull();
    expect(await getSharedPreview(cfg(200, null), TOKEN)).toBeNull();
    await expect(getSharedPreview(cfg(500, { code: "XX000" }), TOKEN)).rejects.toBeInstanceOf(ApiError);
  });
});

describe("appLinks", () => {
  it("öffnet die App direkt in der Liste", () => {
    expect(appLinks(TOKEN, {}).open).toBe(`wishlo://app/l/${TOKEN}`);
  });

  it("Store-Links und App-ID nur, wenn gültig gesetzt", () => {
    const none = appLinks(TOKEN, {});
    expect([none.ios, none.android, none.iosAppId]).toEqual([null, null, null]);
    const set = appLinks(TOKEN, {
      NEXT_PUBLIC_IOS_APP_URL: "https://apps.apple.com/app/id123",
      NEXT_PUBLIC_ANDROID_APP_URL: "javascript:alert(1)",
      NEXT_PUBLIC_IOS_APP_ID: "123",
    });
    expect(set.ios).toBe("https://apps.apple.com/app/id123");
    expect(set.android).toBeNull();
    expect(set.iosAppId).toBe("123");
  });
});
