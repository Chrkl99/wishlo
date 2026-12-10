// PostHog-Ereignisse der Web-Ansicht (serverseitig, ohne Cookies): nur, dass
// ein geteilter Link geöffnet wurde – für die Kennzahl „Anteil geteilter
// Links, die zu einer Registrierung führen“. Ohne Schlüssel: nichts (Mock).

export interface AnalyticsConfig {
  key: string | null;
  host: string;
  fetch?: typeof fetch;
}

export function analyticsFromEnv(env: Record<string, string | undefined> = process.env): AnalyticsConfig {
  return { key: env.POSTHOG_KEY || null, host: (env.POSTHOG_HOST || "https://eu.i.posthog.com").replace(/\/+$/, "") };
}

/** Kennung des Links ohne den Link selbst (der ist geheim). */
export async function linkId(token: string): Promise<string> {
  const digest = await crypto.subtle.digest("SHA-256", new TextEncoder().encode(token));
  return Array.from(new Uint8Array(digest).slice(0, 8), (b) => b.toString(16).padStart(2, "0")).join("");
}

export async function captureLinkView(
  config: AnalyticsConfig,
  kind: "wishlist" | "gift_group",
  token: string,
): Promise<boolean> {
  if (!config.key) return false;
  try {
    const id = await linkId(token);
    const res = await (config.fetch ?? fetch)(`${config.host}/i/v0/e/`, {
      method: "POST",
      headers: { "content-type": "application/json" },
      body: JSON.stringify({
        api_key: config.key,
        event: "shared_link_viewed",
        // anonym, kein Personenprofil: pro Aufruf eine neue Kennung
        distinct_id: crypto.randomUUID(),
        properties: { kind, link_id: id, surface: "web", $process_person_profile: false },
      }),
      cache: "no-store",
    });
    return res.ok;
  } catch {
    return false;
  }
}
