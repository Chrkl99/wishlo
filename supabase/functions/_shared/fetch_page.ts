// Shop-Seite schonend laden: Zeitlimit, Größenlimit, wenige Weiterleitungen,
// nur öffentliche Adressen (jede Weiterleitung wird neu geprüft).
import { canonicalUrl, isPublicHost } from "./product_page.ts";

export const MAX_BYTES = 1_500_000;
export const TIMEOUT_MS = 6000;
export const MAX_REDIRECTS = 3;

/** Lädt eine HTML-Seite; null, wenn sie nicht lesbar ist. */
export async function fetchPage(
  start: string,
  fetchFn: typeof fetch = fetch,
): Promise<{ html: string; finalUrl: string } | null> {
  let url = start;
  for (let i = 0; i <= MAX_REDIRECTS; i++) {
    const res = await fetchFn(url, {
      redirect: "manual",
      signal: AbortSignal.timeout(TIMEOUT_MS),
      headers: { "User-Agent": "WishloBot/1.0 (+product preview)", Accept: "text/html" },
    });
    if (res.status >= 300 && res.status < 400) {
      const next = res.headers.get("location");
      const target = next ? canonicalUrl(new URL(next, url).toString()) : null;
      if (!target || !isPublicHost(new URL(target).hostname)) return null;
      url = target;
      continue;
    }
    if (!res.ok || !(res.headers.get("content-type") ?? "").includes("html")) return null;
    const reader = res.body?.getReader();
    if (!reader) return null;
    const chunks: Uint8Array[] = [];
    let size = 0;
    while (size < MAX_BYTES) {
      const { done, value } = await reader.read();
      if (done) break;
      chunks.push(value);
      size += value.length;
    }
    await reader.cancel().catch(() => {});
    const bytes = new Uint8Array(size);
    let offset = 0;
    for (const c of chunks) {
      bytes.set(c.subarray(0, Math.min(c.length, size - offset)), offset);
      offset += c.length;
    }
    return { html: new TextDecoder().decode(bytes), finalUrl: url };
  }
  return null;
}
