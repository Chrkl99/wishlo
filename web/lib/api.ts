import type { SharedList } from "./types";

export type ApiErrorKind = "notFound" | "conflict" | "rateLimit" | "name" | "email" | "generic";

export class ApiError extends Error {
  constructor(public readonly kind: ApiErrorKind) {
    super(kind);
  }
}

export interface ApiConfig {
  url: string;
  anonKey: string;
  fetch?: typeof fetch;
}

export function configFromEnv(): ApiConfig {
  const url = process.env.NEXT_PUBLIC_SUPABASE_URL;
  const anonKey = process.env.NEXT_PUBLIC_SUPABASE_ANON_KEY;
  if (!url || !anonKey) {
    throw new Error("NEXT_PUBLIC_SUPABASE_URL und NEXT_PUBLIC_SUPABASE_ANON_KEY fehlen (siehe .env.example)");
  }
  return { url, anonKey };
}

/** Übersetzt Fehler von PostgREST in Arten, die die Oberfläche kennt. */
export function errorKind(body: { code?: string; hint?: string | null } | null): ApiErrorKind {
  switch (body?.code) {
    case "WL404":
      return "notFound";
    case "WL409":
    case "23505":
      return "conflict";
    case "WL429":
      return "rateLimit";
    case "22023":
      return body.hint === "name" ? "name" : body.hint === "email" ? "email" : "generic";
    default:
      return "generic";
  }
}

async function rpc<T>(config: ApiConfig, fn: string, args: Record<string, unknown>): Promise<T> {
  const f = config.fetch ?? fetch;
  let res: Response;
  try {
    res = await f(`${config.url.replace(/\/+$/, "")}/rest/v1/rpc/${fn}`, {
      method: "POST",
      headers: {
        apikey: config.anonKey,
        authorization: `Bearer ${config.anonKey}`,
        "content-type": "application/json",
      },
      body: JSON.stringify(args),
      cache: "no-store",
    });
  } catch {
    throw new ApiError("generic");
  }
  const text = await res.text();
  const body = text ? JSON.parse(text) : null;
  if (!res.ok) throw new ApiError(errorKind(body));
  return body as T;
}

/** Links bestehen aus mindestens 32 URL-sicheren Zeichen; alles andere gar nicht erst abfragen. */
export function isPlausibleToken(token: string): boolean {
  return /^[A-Za-z0-9_-]{32,128}$/.test(token);
}

export async function getSharedList(config: ApiConfig, token: string): Promise<SharedList | null> {
  if (!isPlausibleToken(token)) return null;
  return rpc<SharedList | null>(config, "get_shared_wishlist", { p_token: token });
}

export function reserveItem(
  config: ApiConfig,
  token: string,
  itemId: string,
  name: string,
  email: string,
): Promise<string> {
  return rpc<string>(config, "reserve_shared_item", {
    p_token: token,
    p_item_id: itemId,
    p_name: name.trim(),
    p_email: email.trim(),
  });
}

export async function cancelReservation(
  config: ApiConfig,
  token: string,
  itemId: string,
  code: string,
): Promise<void> {
  await rpc<null>(config, "cancel_shared_reservation", { p_token: token, p_item_id: itemId, p_code: code });
}

/** Zählt den Klick (anonym) und liefert den Shop-Link (Affiliate). */
export function openOffer(config: ApiConfig, offerId: string): Promise<string> {
  return rpc<string>(config, "open_offer", { p_offer_id: offerId, p_source: "web" });
}

/** Nur https-Links öffnen. */
export function isSafeShopUrl(url: unknown): url is string {
  if (typeof url !== "string") return false;
  try {
    return new URL(url).protocol === "https:";
  } catch {
    return false;
  }
}

/** Abbruch-Codes liegen nur im Browser des Gastes (localStorage), je Liste. */
export const codeStorageKey = (token: string) => `wishlo.codes.${token.slice(0, 16)}`;

export function readCodes(storage: Pick<Storage, "getItem"> | undefined, token: string): Record<string, string> {
  try {
    const raw = storage?.getItem(codeStorageKey(token));
    const parsed = raw ? JSON.parse(raw) : {};
    return parsed && typeof parsed === "object" ? parsed : {};
  } catch {
    return {};
  }
}

export function writeCodes(
  storage: Pick<Storage, "setItem"> | undefined,
  token: string,
  codes: Record<string, string>,
): void {
  try {
    storage?.setItem(codeStorageKey(token), JSON.stringify(codes));
  } catch {
    // Privater Modus o. Ä.: Zurücknehmen geht dann nur nicht auf diesem Gerät.
  }
}
