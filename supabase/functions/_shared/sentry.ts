// Fehler an Sentry melden, ohne SDK: ein Envelope per HTTP. Ohne SENTRY_DSN
// nur im Log (Mock). Keine personenbezogenen Daten: keine Header, Bodies,
// E-Mails oder IP-Adressen, nur Fehlertyp, Meldung und Stack.

export interface SentryDsn {
  url: string;
  publicKey: string;
  dsn: string;
}

export function parseDsn(dsn: string | undefined | null): SentryDsn | null {
  if (!dsn) return null;
  try {
    const u = new URL(dsn);
    const projectId = u.pathname.replace(/^\/+|\/+$/g, "");
    if (!u.username || !projectId) return null;
    return { url: `${u.protocol}//${u.host}/api/${projectId}/envelope/`, publicKey: u.username, dsn };
  } catch {
    return null;
  }
}

/** Entfernt E-Mail-Adressen und lange Tokens aus Fehlermeldungen. */
export function scrub(text: string): string {
  return text
    .replace(/[\w.+-]+@[\w-]+\.[\w.-]+/g, "[email]")
    .replace(/\b[A-Za-z0-9_-]{32,}\b/g, "[token]");
}

export function buildEnvelope(
  dsn: SentryDsn,
  error: unknown,
  opts: { release?: string; environment?: string; tags?: Record<string, string>; now?: Date; eventId?: string } = {},
): string {
  const now = opts.now ?? new Date();
  const eventId = opts.eventId ?? crypto.randomUUID().replaceAll("-", "");
  const err = error instanceof Error ? error : new Error(String(error));
  const event = {
    event_id: eventId,
    timestamp: now.getTime() / 1000,
    platform: "javascript",
    level: "error",
    release: opts.release,
    environment: opts.environment ?? "production",
    tags: opts.tags ?? {},
    exception: {
      values: [{
        type: err.name || "Error",
        value: scrub(err.message ?? ""),
        stacktrace: err.stack
          ? {
            frames: err.stack.split("\n").slice(1, 30).reverse().map((l) => ({ function: scrub(l.trim()) })),
          }
          : undefined,
      }],
    },
  };
  return [
    JSON.stringify({ event_id: eventId, dsn: dsn.dsn, sent_at: now.toISOString() }),
    JSON.stringify({ type: "event" }),
    JSON.stringify(event),
  ].join("\n");
}

type Fetch = typeof fetch;

/** Meldet einen Fehler; wirft nie. */
export async function captureException(
  error: unknown,
  tags: Record<string, string> = {},
  deps: { dsn?: string | null; fetch?: Fetch } = {},
): Promise<boolean> {
  console.error(error);
  const dsn = parseDsn(deps.dsn !== undefined ? deps.dsn : Deno.env.get("SENTRY_DSN"));
  if (!dsn) return false;
  try {
    const res = await (deps.fetch ?? fetch)(dsn.url, {
      method: "POST",
      headers: {
        "Content-Type": "application/x-sentry-envelope",
        "X-Sentry-Auth": `Sentry sentry_version=7, sentry_key=${dsn.publicKey}, sentry_client=wishlo-edge/1.0`,
      },
      body: buildEnvelope(dsn, error, { tags, environment: Deno.env.get("SENTRY_ENVIRONMENT") ?? undefined }),
    });
    await res.body?.cancel();
    return res.ok;
  } catch {
    return false;
  }
}
