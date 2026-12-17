// Shop-Seite schonend laden: Zeitlimit, Größenlimit, wenige Weiterleitungen,
// nur öffentliche Adressen (jede Weiterleitung wird neu geprüft – Name und
// aufgelöste IP-Adressen, Schutz vor DNS-Tricks ins interne Netz).
import { canonicalUrl, isPublicHost } from "./product_page.ts";

export type Resolver = (host: string) => Promise<string[] | null>;

/** Öffentliche IP-Adresse (v4 oder v6)? Private, lokale, reservierte Netze: nein. */
export function isPublicIp(ip: string): boolean {
  const a = ip.toLowerCase();
  const v4 = /^(\d+)\.(\d+)\.(\d+)\.(\d+)$/.exec(a);
  if (v4) {
    const [x, y, z] = [Number(v4[1]), Number(v4[2]), Number(v4[3])];
    if (x === 0 || x === 10 || x === 127 || x >= 224) return false;
    if (x === 169 && y === 254) return false;
    if (x === 172 && y >= 16 && y <= 31) return false;
    if (x === 192 && y === 168) return false;
    if (x === 100 && y >= 64 && y <= 127) return false; // Carrier-NAT
    if (x === 198 && (y === 18 || y === 19)) return false; // Benchmark
    if (x === 192 && y === 0 && (z === 0 || z === 2)) return false;
    if (x === 198 && y === 51 && z === 100) return false;
    if (x === 203 && y === 0 && z === 113) return false;
    return true;
  }
  if (!a.includes(":")) return false;
  if (a === "::" || a === "::1") return false;
  const mapped = /^::ffff:(\d+\.\d+\.\d+\.\d+)$/.exec(a);
  if (mapped) return isPublicIp(mapped[1]);
  if (/^::ffff:/.test(a) || /^64:ff9b:/.test(a)) return false; // gemappt/NAT64 in Hex: sicherheitshalber nein
  if (/^f[cd]/.test(a)) return false; // fc00::/7 privat
  if (/^fe[89ab]/.test(a)) return false; // fe80::/10 link-local
  if (/^ff/.test(a)) return false; // Multicast
  if (/^2001:db8:/.test(a)) return false; // Doku
  return true;
}

/** DNS über Deno; null, wenn die Laufzeit kein DNS-Abfragen erlaubt. */
export const denoResolver: Resolver = async (host) => {
  if (typeof Deno?.resolveDns !== "function") return null;
  const out: string[] = [];
  for (const type of ["A", "AAAA"] as const) {
    try {
      out.push(...(await Deno.resolveDns(host, type)));
    } catch {
      // kein Eintrag dieses Typs
    }
  }
  return out;
};

/**
 * Prüft Hostnamen und alle aufgelösten Adressen. Ohne DNS-Abfrage-Möglichkeit
 * gilt nur die Namensprüfung (siehe docs/DECISIONS.md, Schritt 8).
 */
export async function isSafeHost(host: string, resolve: Resolver = denoResolver): Promise<boolean> {
  if (!isPublicHost(host)) return false;
  if (/^\d+\.\d+\.\d+\.\d+$/.test(host)) return isPublicIp(host);
  const ips = await resolve(host);
  if (ips === null) return true;
  return ips.length > 0 && ips.every(isPublicIp);
}

export const MAX_BYTES = 1_500_000;
export const TIMEOUT_MS = 6000;
export const MAX_REDIRECTS = 3;

/** Lädt eine HTML-Seite; null, wenn sie nicht lesbar ist. */
export async function fetchPage(
  start: string,
  fetchFn: typeof fetch = fetch,
  resolve: Resolver = denoResolver,
): Promise<{ html: string; finalUrl: string } | null> {
  let url = start;
  for (let i = 0; i <= MAX_REDIRECTS; i++) {
    if (!(await isSafeHost(new URL(url).hostname, resolve))) return null;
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
