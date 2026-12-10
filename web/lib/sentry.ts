// Fehler an Sentry melden, ohne SDK (ein Envelope per HTTP). Ohne
// NEXT_PUBLIC_SENTRY_DSN nur in der Konsole (Mock). Keine personenbezogenen
// Daten: keine URLs mit Tokens, keine E-Mails, nur Fehlertyp, Meldung, Stack.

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

export function scrub(text: string): string {
  return text.replace(/[\w.+-]+@[\w-]+\.[\w.-]+/g, "[email]").replace(/\b[A-Za-z0-9_-]{32,}\b/g, "[token]");
}

export function buildEnvelope(
  dsn: SentryDsn,
  error: unknown,
  opts: { tags?: Record<string, string>; now?: Date; eventId?: string; environment?: string } = {},
): string {
  const now = opts.now ?? new Date();
  const eventId = opts.eventId ?? crypto.randomUUID().replaceAll("-", "");
  const err = error instanceof Error ? error : new Error(String(error));
  const event = {
    event_id: eventId,
    timestamp: now.getTime() / 1000,
    platform: "javascript",
    level: "error",
    environment: opts.environment ?? "production",
    tags: opts.tags ?? {},
    exception: {
      values: [
        {
          type: err.name || "Error",
          value: scrub(err.message ?? ""),
          stacktrace: err.stack
            ? { frames: err.stack.split("\n").slice(1, 30).reverse().map((l) => ({ function: scrub(l.trim()) })) }
            : undefined,
        },
      ],
    },
  };
  return [
    JSON.stringify({ event_id: eventId, dsn: dsn.dsn, sent_at: now.toISOString() }),
    JSON.stringify({ type: "event" }),
    JSON.stringify(event),
  ].join("\n");
}

/** Meldet einen Fehler; wirft nie. */
export async function reportError(
  error: unknown,
  tags: Record<string, string> = {},
  deps: { dsn?: string | null; fetch?: typeof fetch } = {},
): Promise<boolean> {
  console.error(error);
  const dsn = parseDsn(deps.dsn !== undefined ? deps.dsn : process.env.NEXT_PUBLIC_SENTRY_DSN);
  if (!dsn) return false;
  try {
    const res = await (deps.fetch ?? fetch)(dsn.url, {
      method: "POST",
      headers: {
        "content-type": "application/x-sentry-envelope",
        "x-sentry-auth": `Sentry sentry_version=7, sentry_key=${dsn.publicKey}, sentry_client=wishlo-web/1.0`,
      },
      body: buildEnvelope(dsn, error, { tags: { surface: "web", ...tags }, environment: process.env.NEXT_PUBLIC_SENTRY_ENVIRONMENT }),
      keepalive: true,
    });
    return res.ok;
  } catch {
    return false;
  }
}
