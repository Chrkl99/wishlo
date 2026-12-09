import { describe, expect, it, vi } from "vitest";
import {
  ApiError,
  cancelReservation,
  errorKind,
  getSharedList,
  isPlausibleToken,
  isSafeShopUrl,
  openOffer,
  readCodes,
  reserveItem,
  writeCodes,
} from "@/lib/api";

const TOKEN = "seed-share-token-ben-birthday-2027-0123456789abcdef";

function fakeFetch(status: number, body: unknown) {
  return vi.fn(async (_url: string | URL | Request, _init?: RequestInit) =>
    new Response(body === undefined ? "" : JSON.stringify(body), { status }),
  );
}

describe("errorKind", () => {
  it("kennt die Wishlo-Fehlercodes", () => {
    expect(errorKind({ code: "WL404" })).toBe("notFound");
    expect(errorKind({ code: "WL409" })).toBe("conflict");
    expect(errorKind({ code: "WL429" })).toBe("rateLimit");
    expect(errorKind({ code: "22023", hint: "email" })).toBe("email");
    expect(errorKind({ code: "22023", hint: "name" })).toBe("name");
    expect(errorKind({ code: "XX000" })).toBe("generic");
    expect(errorKind(null)).toBe("generic");
  });
});

describe("isPlausibleToken", () => {
  it("lässt nur lange, URL-sichere Tokens zu", () => {
    expect(isPlausibleToken(TOKEN)).toBe(true);
    expect(isPlausibleToken("kurz")).toBe(false);
    expect(isPlausibleToken(`${"a".repeat(40)}/../x`)).toBe(false);
  });
});

describe("RPC-Aufrufe", () => {
  it("lädt eine Liste über get_shared_wishlist mit dem öffentlichen Schlüssel", async () => {
    const fetch = fakeFetch(200, { wishlist: {}, profile: {}, items: [] });
    await getSharedList({ url: "http://db.test/", anonKey: "anon", fetch }, TOKEN);
    const [url, init] = fetch.mock.calls[0]!;
    expect(url).toBe("http://db.test/rest/v1/rpc/get_shared_wishlist");
    expect((init!.headers as Record<string, string>).apikey).toBe("anon");
    expect(JSON.parse(init!.body as string)).toEqual({ p_token: TOKEN });
  });

  it("fragt unplausible Tokens gar nicht erst ab", async () => {
    const fetch = fakeFetch(200, null);
    expect(await getSharedList({ url: "http://db.test", anonKey: "a", fetch }, "x")).toBeNull();
    expect(fetch).not.toHaveBeenCalled();
  });

  it("Reservieren schickt getrimmte Werte und liefert den Abbruch-Code", async () => {
    const fetch = fakeFetch(200, "code-123");
    const code = await reserveItem({ url: "http://db.test", anonKey: "a", fetch }, TOKEN, "item-1", " Oma ", " o@x.de ");
    expect(code).toBe("code-123");
    expect(JSON.parse(fetch.mock.calls[0]![1]!.body as string)).toEqual({
      p_token: TOKEN,
      p_item_id: "item-1",
      p_name: "Oma",
      p_email: "o@x.de",
    });
  });

  it("schon reserviert → conflict", async () => {
    const fetch = fakeFetch(400, { code: "WL409", message: "already reserved" });
    await expect(reserveItem({ url: "http://db.test", anonKey: "a", fetch }, TOKEN, "i", "A", "a@b.de")).rejects.toEqual(
      new ApiError("conflict"),
    );
  });

  it("falscher Code beim Zurücknehmen → notFound", async () => {
    const fetch = fakeFetch(400, { code: "WL404" });
    await expect(cancelReservation({ url: "http://db.test", anonKey: "a", fetch }, TOKEN, "i", "falsch")).rejects.toMatchObject({
      kind: "notFound",
    });
  });

  it("Netzfehler → generic", async () => {
    const fetch = vi.fn(async () => {
      throw new TypeError("offline");
    });
    await expect(getSharedList({ url: "http://db.test", anonKey: "a", fetch }, TOKEN)).rejects.toMatchObject({
      kind: "generic",
    });
  });
});

describe("Shop-Links", () => {
  it("open_offer zählt als Web-Klick", async () => {
    const fetch = fakeFetch(200, "https://partner.example/c?id=1");
    expect(await openOffer({ url: "http://db.test", anonKey: "a", fetch }, "o1")).toBe("https://partner.example/c?id=1");
    expect(JSON.parse(fetch.mock.calls[0]![1]!.body as string)).toEqual({ p_offer_id: "o1", p_source: "web" });
  });
  it("öffnet nur https-Links", () => {
    expect(isSafeShopUrl("https://shop.example/p")).toBe(true);
    expect(isSafeShopUrl("javascript:alert(1)")).toBe(false);
    expect(isSafeShopUrl("http://shop.example")).toBe(false);
    expect(isSafeShopUrl(null)).toBe(false);
  });
});

describe("Abbruch-Codes im Browser", () => {
  it("speichert je Liste und verträgt kaputte Daten", () => {
    const data = new Map<string, string>();
    const storage = { getItem: (k: string) => data.get(k) ?? null, setItem: (k: string, v: string) => void data.set(k, v) };
    writeCodes(storage, TOKEN, { "item-1": "abc" });
    expect(readCodes(storage, TOKEN)).toEqual({ "item-1": "abc" });
    expect(readCodes(storage, "other-token-0123456789abcdef0123456789")).toEqual({});
    data.set([...data.keys()][0]!, "{kaputt");
    expect(readCodes(storage, TOKEN)).toEqual({});
    expect(readCodes(undefined, TOKEN)).toEqual({});
  });
});
