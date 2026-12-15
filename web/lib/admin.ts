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
  creator_applications_open: number;
  creators: number;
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

// ---------------------------------------------------------------------------
// Creator-Programm: Bewerbungen, Creator, Video-Prüfung, Einnahmen
// ---------------------------------------------------------------------------

export type ApplicationStatus = "pending" | "accepted" | "rejected";

export interface CreatorApplication {
  id: string;
  profile_id: string;
  handle: string | null;
  profile_name: string;
  display_name: string;
  social_url: string;
  follower_count: number;
  description: string;
  guidelines_version: string;
  terms_version: string;
  status: ApplicationStatus;
  reject_reason: string | null;
  created_at: string;
  decided_at: string | null;
}

export interface Creator {
  profile_id: string;
  display_name: string;
  name: string;
  handle: string | null;
  commission_bp: number;
  approved_at: string;
  approved_videos: number;
  live_videos: number;
  in_review: number;
  social_url: string | null;
}

export type RejectReason = "too_dark" | "product_unclear" | "link_mismatch" | "missing_label" | "other";
export const REJECT_REASONS: RejectReason[] = ["too_dark", "product_unclear", "link_mismatch", "missing_label", "other"];

export interface ReviewLink {
  position: number;
  url: string;
  merchant: string | null;
  title: string | null;
  image_url: string | null;
  price_cents: number | null;
  currency: string | null;
  availability: string | null;
  fetched_at: string | null;
  fetch_status: string;
  asin?: string | null;
}

export interface ReviewVideo {
  id: string;
  created_at: string;
  published_at: string | null;
  creator: {
    profile_id: string;
    name: string;
    handle: string | null;
    display_name: string | null;
    commission_bp: number | null;
    approved_videos: number | null;
    strikes: number;
  };
  caption: string | null;
  overlay_text: string | null;
  duration_ms: number | null;
  playback_id: string | null;
  thumbnail_url: string | null;
  is_ad: boolean;
  moderation_reason: string | null;
  product: { id: string; title: string; brand: string | null; image_url: string | null; gtin: string | null } | null;
  /** Seit Schritt 3: Videoart, bei gesponserten Videos Marke und Rabattcode. */
  kind?: "wishlo" | "sponsored";
  brand?: string | null;
  discount_code?: string | null;
  links: ReviewLink[];
  reports: { reason: string; details?: string | null; created_at: string }[];
  /** Seit Schritt 7: Prüfgrund ("reported" = nach Meldungen offline) und Vertrauens-Kennzahlen. */
  review_reason?: string | null;
  creator_trust?: { approved_videos: number; problem_videos: number; eligible: boolean; enabled: boolean } | null;
  auto_checks: { provider: string; verdict: string; reasons: string[]; created_at: string }[];
}

export interface Revenue {
  days: number;
  tracking_ready: boolean;
  clicks: number;
  purchases: number | null;
  commission_cents: number | null;
  creator_share_cents: number | null;
  open_payouts_cents: number | null;
  amazon_cents: number | null;
  clicks_wishlo?: number;
  clicks_sponsored?: number;
  clicks_amazon?: number;
  amazon_months?: { month: string; commission_cents: number }[];
  last_sync?: { network: string; at: string; stored: number; error: string | null } | null;
}

export const getApplications = (c: ApiConfig, s: Session, status: ApplicationStatus | null = "pending") =>
  adminRpc<CreatorApplication[]>(c, s, "admin_list_creator_applications", { p_status: status });
export const decideApplication = (
  c: ApiConfig,
  s: Session,
  id: string,
  accept: boolean,
  reason: string | null,
  commissionBp: number | null = null,
) =>
  adminRpc<null>(c, s, "admin_decide_creator_application", {
    p_application_id: id,
    p_accept: accept,
    p_reason: reason,
    p_commission_bp: commissionBp,
  });
export const getCreators = (c: ApiConfig, s: Session) => adminRpc<Creator[]>(c, s, "admin_list_creators");
export const setCommission = (c: ApiConfig, s: Session, profileId: string, bp: number) =>
  adminRpc<null>(c, s, "admin_set_creator_commission", { p_profile_id: profileId, p_commission_bp: bp });
export const getReviewQueue = (c: ApiConfig, s: Session) => adminRpc<ReviewVideo[]>(c, s, "admin_get_review_queue");
export const reviewVideo = (
  c: ApiConfig,
  s: Session,
  id: string,
  approve: boolean,
  reason: RejectReason | null = null,
  note: string | null = null,
) =>
  adminRpc<null>(c, s, "admin_review_video", { p_video_id: id, p_approve: approve, p_reason: reason, p_note: note });
export const getRevenue = (c: ApiConfig, s: Session, days = 30) =>
  adminRpc<Revenue>(c, s, "admin_get_revenue", { p_days: days });
/** DSA-Transparenzzahlen (Art. 15, 24) für einen Zeitraum (Standard: letzte 6 Monate). */
export interface DsaStats {
  from: string;
  to: string;
  reports: number;
  open: number;
  resolved: number;
  rejected: number;
  by_target: Record<string, number>;
  by_reason: Record<string, number>;
  median_hours: number | null;
  auto_offline: number;
  actions: Record<string, number>;
  appeals: number;
  appeals_reverted: number;
  video_rejections: number;
}
export const getDsaStats = (c: ApiConfig, s: Session) => adminRpc<DsaStats>(c, s, "admin_get_dsa_stats", {});
/** Amazon-Gesamtprovision eines Monats (aus dem PartnerNet-Bericht). month: YYYY-MM */
export const setAmazonRevenue = (c: ApiConfig, s: Session, month: string, cents: number) =>
  adminRpc<null>(c, s, "admin_set_amazon_revenue", { p_month: `${month}-01`, p_commission_cents: cents });

/** Euro-Betrag („12,34“, „12.34“, „12“) → Cent; null bei ungültiger Eingabe. */
export function euroToCents(input: string): number | null {
  const t = input.trim().replace(/\s|€/g, "").replace(",", ".");
  if (!/^\d+(\.\d{1,2})?$/.test(t)) return null;
  return Math.round(Number(t) * 100);
}

/** Prozent (z. B. „70“ oder „72,5“) → Basispunkte; null bei ungültiger Eingabe. */
export function percentToBp(input: string): number | null {
  const v = Number(input.trim().replace(",", "."));
  if (!Number.isFinite(v) || v < 0 || v > 100) return null;
  return Math.round(v * 100);
}

export const bpToPercent = (bp: number, locale: string) =>
  new Intl.NumberFormat(locale, { maximumFractionDigits: 2 }).format(bp / 100);

/** HLS-Adresse eines Videos (Mux); Seed-/Mock-Videos spielen ein Testvideo. */
export function playbackUrl(
  playbackId: string | null,
  env: { muxBase?: string; mockUrl?: string } = {},
): string | null {
  if (!playbackId) return null;
  if (playbackId.startsWith("mock-")) {
    return env.mockUrl || "https://test-streams.mux.dev/x36xhzz/x36xhzz.m3u8";
  }
  const base = (env.muxBase || "https://stream.mux.com").replace(/\/+$/, "");
  return `${base}/${encodeURIComponent(playbackId)}.m3u8`;
}

/** Ablehnen: Grund Pflicht, bei „Sonstiges“ zusätzlich Freitext (wie admin_review_video). */
export function rejectValid(reason: RejectReason | null, note: string): boolean {
  if (!reason) return false;
  return reason !== "other" || note.trim().length >= 3;
}
