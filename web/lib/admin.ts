// Melde-Warteschlange für Admins: Anmeldung über Supabase Auth, alle
// Entscheidungen laufen über Postgres-Funktionen (Admin-Recht wird dort geprüft).
import type { ApiConfig } from "./api";

export type TargetType = "video" | "comment" | "message" | "profile";
export type ModerationAction = "dismiss" | "hide" | "delete" | "ban";

export interface QueueTarget {
  exists?: boolean;
  profile_id?: string | null;
  author_name?: string | null;
  author_handle?: string | null;
  text?: string | null;
  status?: string | null;
  thumbnail_url?: string | null;
  playback_id?: string | null;
  product?: string | null;
  moderation_reason?: string | null;
  avatar_url?: string | null;
  type?: string | null;
}

export interface QueueItem {
  target_type: TargetType;
  target_id: string;
  source: "reports" | "auto";
  report_count: number;
  reporter_count: number;
  reports: { reason: string; created_at: string; status: string }[];
  first_at: string;
  last_at: string;
  target: QueueTarget | null;
  strikes: number;
  actions: { action: string; reason: string; created_at: string; appeal_status: string | null }[];
}

export interface Appeal {
  id: string;
  target_type: TargetType;
  target_id: string;
  action: string;
  reason: string;
  preview: string | null;
  created_at: string;
  appeal_text: string;
  appealed_at: string;
  target: QueueTarget | null;
}

export interface Kpis {
  accounts_total: number;
  accounts_7d: number;
  main_profiles_sharing: number;
  child_lists_shared: number;
  groups_total: number;
  groups_funded: number;
  open_reports: number;
  videos_in_review: number;
  open_appeals: number;
}

export interface ResolveResult {
  action: ModerationAction;
  action_id?: string;
  strikes?: number;
  ban_suggested?: boolean;
}

export interface Session {
  accessToken: string;
  expiresAt: number;
}

export class AdminError extends Error {
  constructor(
    readonly code: string,
    readonly hint: string | null = null,
  ) {
    super(code);
  }
}

const base = (config: ApiConfig) => config.url.replace(/\/+$/, "");

export async function signIn(config: ApiConfig, email: string, password: string): Promise<Session> {
  const f = config.fetch ?? fetch;
  const res = await f(`${base(config)}/auth/v1/token?grant_type=password`, {
    method: "POST",
    headers: { apikey: config.anonKey, "content-type": "application/json" },
    body: JSON.stringify({ email: email.trim(), password }),
  });
  const body = await res.json().catch(() => null);
  if (!res.ok || !body?.access_token) {
    throw new AdminError(body?.error_code ?? body?.code ?? "sign_in_failed");
  }
  return { accessToken: body.access_token, expiresAt: Number(body.expires_at ?? 0) };
}

export async function adminRpc<T>(
  config: ApiConfig,
  session: Session,
  fn: string,
  params: Record<string, unknown> = {},
): Promise<T> {
  const f = config.fetch ?? fetch;
  const res = await f(`${base(config)}/rest/v1/rpc/${fn}`, {
    method: "POST",
    headers: {
      apikey: config.anonKey,
      authorization: `Bearer ${session.accessToken}`,
      "content-type": "application/json",
    },
    body: JSON.stringify(params),
    cache: "no-store",
  });
  const text = await res.text();
  const body = text ? JSON.parse(text) : null;
  if (!res.ok) {
    if (res.status === 401) throw new AdminError("session_expired");
    throw new AdminError(body?.code ?? String(res.status), body?.hint ?? null);
  }
  return body as T;
}

export const isAdmin = (c: ApiConfig, s: Session) => adminRpc<boolean>(c, s, "am_i_admin");
export const getQueue = (c: ApiConfig, s: Session, state: "open" | "closed") =>
  adminRpc<QueueItem[]>(c, s, "admin_get_queue", { p_state: state });
export const getAppeals = (c: ApiConfig, s: Session) => adminRpc<Appeal[]>(c, s, "admin_get_appeals");
export const getKpis = (c: ApiConfig, s: Session) => adminRpc<Kpis>(c, s, "admin_get_kpis");
export const resolveItem = (
  c: ApiConfig,
  s: Session,
  type: TargetType,
  id: string,
  action: ModerationAction,
  reason: string | null,
) =>
  adminRpc<ResolveResult>(c, s, "admin_resolve", {
    p_target_type: type,
    p_target_id: id,
    p_action: action,
    p_reason: reason,
  });
export const decideAppeal = (c: ApiConfig, s: Session, id: string, revert: boolean, note: string | null) =>
  adminRpc<null>(c, s, "admin_decide_appeal", { p_action_id: id, p_revert: revert, p_note: note });

/** Welche Entscheidungen es für einen Inhalt gibt (wie in admin_resolve). */
export function allowedActions(type: TargetType): ModerationAction[] {
  switch (type) {
    case "profile":
      return ["dismiss", "ban"];
    case "message":
      return ["dismiss", "hide", "ban"];
    default:
      return ["dismiss", "hide", "delete", "ban"];
  }
}

/** Alles außer „abweisen" braucht eine Begründung (DSA: Begründung an den Betroffenen). */
export const needsReason = (action: ModerationAction) => action !== "dismiss";

export const SESSION_KEY = "wishlo.admin.session";

export function sessionValid(session: Session | null, nowSeconds = Date.now() / 1000): session is Session {
  return !!session && session.expiresAt - 30 > nowSeconds;
}
