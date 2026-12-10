// Schlanker Zugriff auf PostgREST ohne npm-Abhängigkeit.
import { captureException } from "./sentry.ts";

export class Rest {
  constructor(
    private readonly url: string,
    private readonly apiKey: string,
    /** Authorization-Header; ohne Angabe die Service-Rolle (umgeht RLS). */
    private readonly authorization = `Bearer ${apiKey}`,
  ) {}

  static service(): Rest {
    const key = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;
    return new Rest(Deno.env.get("SUPABASE_URL")!, key);
  }

  /** Im Namen des aufrufenden Nutzers (RLS und auth.uid() greifen). */
  static asUser(authorization: string): Rest {
    return new Rest(Deno.env.get("SUPABASE_URL")!, Deno.env.get("SUPABASE_ANON_KEY")!, authorization);
  }

  private headers(extra: Record<string, string> = {}) {
    return {
      apikey: this.apiKey,
      Authorization: this.authorization,
      "Content-Type": "application/json",
      ...extra,
    };
  }

  async rpc<T>(fn: string, params: Record<string, unknown>): Promise<T> {
    const res = await fetch(`${this.url}/rest/v1/rpc/${fn}`, {
      method: "POST",
      headers: this.headers(),
      body: JSON.stringify(params),
    });
    const body = await res.text();
    if (!res.ok) throw RestError.from(res.status, body);
    return (body ? JSON.parse(body) : null) as T;
  }

  async select<T>(table: string, query: string): Promise<T[]> {
    const res = await fetch(`${this.url}/rest/v1/${table}?${query}`, { headers: this.headers() });
    const body = await res.text();
    if (!res.ok) throw RestError.from(res.status, body);
    return JSON.parse(body) as T[];
  }

  async patch(table: string, query: string, values: Record<string, unknown>): Promise<void> {
    const res = await fetch(`${this.url}/rest/v1/${table}?${query}`, {
      method: "PATCH",
      headers: this.headers({ Prefer: "return=minimal" }),
      body: JSON.stringify(values),
    });
    if (!res.ok) throw RestError.from(res.status, await res.text());
  }

  async insert<T>(table: string, values: Record<string, unknown>, onConflict?: string): Promise<T> {
    const q = onConflict ? `?on_conflict=${onConflict}` : "";
    const res = await fetch(`${this.url}/rest/v1/${table}${q}`, {
      method: "POST",
      headers: this.headers({
        Prefer: `return=representation${onConflict ? ",resolution=merge-duplicates" : ""}`,
      }),
      body: JSON.stringify(values),
    });
    const body = await res.text();
    if (!res.ok) throw RestError.from(res.status, body);
    return (JSON.parse(body) as T[])[0];
  }
}

/** Fehler aus PostgREST mit SQLSTATE (z. B. WL429, 22023). */
export class RestError extends Error {
  constructor(
    readonly status: number,
    readonly code: string | null,
    message: string,
    readonly hint: string | null,
  ) {
    super(message);
  }

  static from(status: number, body: string): RestError {
    try {
      const j = JSON.parse(body);
      return new RestError(status, j.code ?? null, j.message ?? body, j.hint ?? null);
    } catch {
      return new RestError(status, null, body, null);
    }
  }
}

export const json = (status: number, body: unknown) =>
  new Response(JSON.stringify(body), {
    status,
    headers: { "Content-Type": "application/json", ...corsHeaders },
  });

export const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
};

/** Datenbankfehler an die App durchreichen (Code + Hint bleiben erhalten). */
export function errorResponse(e: unknown): Response {
  if (e instanceof RestError) {
    const status = e.code === "WL429" ? 429 : e.code === "WL404" ? 404 : e.code === "42501" ? 403 : 400;
    return json(status, { code: e.code, message: e.message, hint: e.hint });
  }
  void captureException(e);
  return json(500, { code: "unexpected", message: "unexpected error" });
}
