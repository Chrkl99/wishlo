// Geschenkgruppen im Browser: Einladung ansehen, als Gast beitreten und den
// eigenen Anteil über Stripe bezahlen. Alles läuft über öffentliche
// Datenbank-Funktionen bzw. die Edge Function `payments` (anon-Schlüssel);
// Beträge rechnet ausschließlich das Backend.
import { ApiError, type ApiConfig, isPlausibleToken } from "./api";

export type PayMethod = "card" | "sepa_debit";

export interface MethodFee {
  method: PayMethod;
  fee_cents: number | null;
}

export interface GuestShare {
  name: string;
  share_cents: number | null;
  paid: boolean;
  processing: boolean;
  refunded_cents: number;
  methods: MethodFee[];
}

export interface GroupInvite {
  id: string;
  title: string | null;
  status: "open" | "funded" | "paid_out" | "completed" | "refunded" | "cancelled";
  currency: string;
  target_cents: number | null;
  collected_cents: number;
  deadline: string | null;
  recipient: { name: string; type: "main" | "child"; avatar_url: string | null; avatar_preset: string | null };
  product: { title: string; image_url: string | null } | null;
  organizer_name: string | null;
  members_count: number;
  is_member: boolean;
  /** Nur mit gültigem Gast-Geheimnis: mein Anteil und die Gebühren je Zahlungsart. */
  guest: GuestShare | null;
}

export interface CheckoutStart {
  url: string;
  amount_cents: number;
  fee_cents: number;
  total_cents: number;
  currency: string;
  mode: "live" | "mock";
}

export type MockOutcome = "paid" | "processing" | "expired";

const base = (c: ApiConfig) => c.url.replace(/\/+$/, "");

const headers = (c: ApiConfig) => ({
  apikey: c.anonKey,
  authorization: `Bearer ${c.anonKey}`,
  "content-type": "application/json",
});

async function call<T>(c: ApiConfig, path: string, body: unknown): Promise<T> {
  const f = c.fetch ?? fetch;
  const res = await f(`${base(c)}${path}`, {
    method: "POST",
    headers: headers(c),
    body: JSON.stringify(body),
    cache: "no-store",
  });
  const text = await res.text();
  const json = text ? JSON.parse(text) : null;
  if (!res.ok) {
    throw new ApiError(json?.hint ? `${json.code}:${json.hint}` : (json?.code ?? String(res.status)));
  }
  return json as T;
}

/** Vorschau der Einladung; mit Geheimnis auch der eigene Gast-Anteil. `null` = ungültig. */
export async function getGroupInvite(c: ApiConfig, token: string, guestSecret?: string | null): Promise<GroupInvite | null> {
  if (!isPlausibleToken(token)) return null;
  return call<GroupInvite | null>(c, "/rest/v1/rpc/get_group_invite", {
    p_invite_token: token,
    p_guest_secret: guestSecret ?? null,
  });
}

/** Als Gast beitreten. Gibt das Geheimnis zurück, das nur dieser Browser kennt. */
export function joinAsGuest(c: ApiConfig, token: string, name: string, email: string): Promise<string> {
  return call<string>(c, "/rest/v1/rpc/join_gift_group_as_guest", {
    p_invite_token: token,
    p_name: name.trim(),
    p_email: email.trim(),
  });
}

export function startGuestCheckout(c: ApiConfig, token: string, guestSecret: string, method: PayMethod) {
  return call<CheckoutStart>(c, "/functions/v1/payments", {
    action: "guest_checkout",
    invite_token: token,
    guest_secret: guestSecret,
    method,
  });
}

/** Nur im Test-Modus ohne Stripe-Schlüssel: Zahlung simulieren. */
export function completeMockCheckout(c: ApiConfig, sessionId: string, outcome: MockOutcome) {
  return call<{ outcome: string }>(c, "/functions/v1/payments", {
    action: "mock_complete",
    session_id: sessionId,
    outcome,
  });
}

/** Unter diesem Schlüssel merkt sich der Browser das Gast-Geheimnis. */
export const guestStorageKey = (token: string) => `wishlo.guest.${token}`;

/** Fortschritt 0..1 */
export function progressOf(invite: Pick<GroupInvite, "collected_cents" | "target_cents">): number {
  const t = invite.target_cents;
  if (!t || t <= 0) return 0;
  return Math.min(1, Math.max(0, invite.collected_cents / t));
}

/** Ganze Tage bis zur Frist (0 = heute oder vorbei), null ohne Frist. */
export function daysLeft(deadline: string | null, now: Date): number | null {
  if (!deadline) return null;
  const ms = new Date(deadline).getTime() - now.getTime();
  return ms <= 0 ? 0 : Math.floor(ms / 86_400_000);
}

/**
 * Weiterleitung nach der Test-Zahlung nur auf die eigene Seite – sonst könnte
 * jemand einen präparierten Link nutzen, um Besucher wegzuschicken.
 */
export function safeReturnUrl(raw: string | null, origin: string): string | null {
  if (!raw) return null;
  try {
    const u = new URL(raw, origin);
    return u.origin === origin && u.pathname.startsWith("/g/") ? u.toString() : null;
  } catch {
    return null;
  }
}

/** Fehlercode aus dem Backend → Schlüssel für den Text in `messages.group.errors`. */
export function errorKey(e: unknown): string {
  const code = e instanceof Error ? e.message : "";
  if (code.endsWith(":name")) return "name";
  if (code.endsWith(":email")) return "email";
  if (code === "WL409:paid") return "paid";
  if (code === "WL409:full") return "full";
  if (code.startsWith("WL409") || code.startsWith("WL404")) return "closed";
  if (code.startsWith("WL429") || code === "429") return "rate";
  return "generic";
}
