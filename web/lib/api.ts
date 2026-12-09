import type { SharedPreview } from "./types";

export interface ApiConfig {
  url: string;
  anonKey: string;
  fetch?: typeof fetch;
}

export class ApiError extends Error {}

export function configFromEnv(): ApiConfig {
  const url = process.env.NEXT_PUBLIC_SUPABASE_URL;
  const anonKey = process.env.NEXT_PUBLIC_SUPABASE_ANON_KEY;
  if (!url || !anonKey) {
    throw new Error("NEXT_PUBLIC_SUPABASE_URL und NEXT_PUBLIC_SUPABASE_ANON_KEY fehlen (siehe .env.example)");
  }
  return { url, anonKey };
}

/** Links bestehen aus mindestens 32 URL-sicheren Zeichen; alles andere gar nicht erst abfragen. */
export function isPlausibleToken(token: string): boolean {
  return /^[A-Za-z0-9_-]{32,128}$/.test(token);
}

/**
 * Lädt die Vorschau einer geteilten Liste (immer anonym: Details gibt es nur
 * in der App). `null`, wenn der Link ungültig oder abgelaufen ist.
 */
export async function getSharedPreview(config: ApiConfig, token: string): Promise<SharedPreview | null> {
  if (!isPlausibleToken(token)) return null;
  const f = config.fetch ?? fetch;
  const res = await f(`${config.url.replace(/\/+$/, "")}/rest/v1/rpc/get_shared_wishlist`, {
    method: "POST",
    headers: {
      apikey: config.anonKey,
      authorization: `Bearer ${config.anonKey}`,
      "content-type": "application/json",
    },
    body: JSON.stringify({ p_token: token }),
    cache: "no-store",
  });
  const text = await res.text();
  const body = text ? JSON.parse(text) : null;
  if (!res.ok) {
    if (body?.code === "WL404") return null;
    throw new ApiError(body?.code ?? String(res.status));
  }
  return body as SharedPreview | null;
}

export interface AppLinks {
  /** Öffnet die installierte App direkt in dieser Liste. */
  open: string;
  ios: string | null;
  android: string | null;
  iosAppId: string | null;
}

/** Links in die App; Store-Adressen kommen aus der Umgebung (siehe .env.example). */
export function appLinks(token: string, env: Record<string, string | undefined> = process.env): AppLinks {
  const https = (v: string | undefined) => (v && /^https:\/\/\S+$/.test(v) ? v : null);
  const appId = env.NEXT_PUBLIC_IOS_APP_ID;
  return {
    open: `wishlo://app/l/${encodeURIComponent(token)}`,
    ios: https(env.NEXT_PUBLIC_IOS_APP_URL),
    android: https(env.NEXT_PUBLIC_ANDROID_APP_URL),
    iosAppId: appId && /^\d+$/.test(appId) ? appId : null,
  };
}
