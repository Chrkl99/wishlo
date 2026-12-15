// Klick auf "Zum Shop" / einen Shop in "Weitere Shops" / ein Angebot.
// Ablauf: Ziel als Nutzer bestimmen (click_resolve prüft Sichtbarkeit und wählt
// den Link) -> Provisionslink mit Klick-ID bauen -> Klick als Service speichern.
import {
  type AffiliateNetwork,
  affiliateTarget,
  type ResolvedClick,
  type TargetNetwork,
} from "../_shared/affiliate.ts";

const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

export interface ClickRequest {
  videoId: string | null;
  linkId: string | null;
  /** Aktives Profil; wird nur mit Einwilligung (Tracking) mitgeschickt. */
  profileId: string | null;
}

/** null = ungültige Anfrage (fehlende oder kaputte IDs). */
export function parseClickRequest(body: unknown): ClickRequest | null {
  if (typeof body !== "object" || body === null) return null;
  const b = body as Record<string, unknown>;
  const id = (v: unknown) => (typeof v === "string" && UUID.test(v) ? v : null);
  const videoId = id(b.video_id);
  const linkId = id(b.link_id);
  if (!videoId && !linkId) return null;
  if ((b.video_id != null && !videoId) || (b.link_id != null && !linkId)) return null;
  // Ohne Einwilligung kein Personenbezug, auch wenn die App ein Profil schickt
  const profileId = b.consent === true ? id(b.profile_id) : null;
  return { videoId, linkId, profileId };
}

export interface Resolved extends ResolvedClick {
  [key: string]: unknown;
}

export interface ClickDeps {
  resolve(req: ClickRequest): Promise<Resolved>;
  record(clickId: string, resolved: Resolved, network: TargetNetwork, url: string): Promise<void>;
  network: AffiliateNetwork;
  amazonTag: string | null;
  newId(): string;
}

export async function handleClick(deps: ClickDeps, req: ClickRequest): Promise<{ url: string }> {
  const resolved = await deps.resolve(req);
  const clickId = deps.newId();
  const target = affiliateTarget(resolved, clickId, deps.network, deps.amazonTag);
  await deps.record(clickId, resolved, target.network, target.url);
  return { url: target.url };
}
