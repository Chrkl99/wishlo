// Ablauf der Link-Prüfung ohne HTTP- und Datenbank-Details (testbar).
import { RestError } from "../_shared/rest.ts";
import { type CheckDeps, checkLink, type LinkCheck, type VideoKind } from "../_shared/shop_link.ts";

export interface ShopLinksDeps extends CheckDeps {
  /** begin_link_check im Namen der Person: Creator-Recht + Tageslimit, liefert die Profil-ID. */
  begin(url: string): Promise<string>;
  /** Ergebnis in link_checks speichern (Service-Rolle). */
  store(profileId: string, check: LinkCheck): Promise<void>;
  /** Fehler protokollieren (z. B. Sentry), ohne die Antwort zu stören. */
  log(message: string, extra: Record<string, unknown>): void;
}

export async function checkLinks(deps: ShopLinksDeps, urls: string[], kind: VideoKind): Promise<LinkCheck[]> {
  // Erst alle Rechte/Limits prüfen, dann parallel auslesen
  const profiles: string[] = [];
  for (const url of urls) profiles.push(await deps.begin(url));

  return await Promise.all(urls.map(async (url, i) => {
    const check = await checkLink(deps, url, kind);
    if (check.status !== "ok") deps.log("shop link not readable", { host: check.host, error: check.error });
    try {
      await deps.store(profiles[i], check);
    } catch (e) {
      if (e instanceof RestError) deps.log("link check not stored", { code: e.code });
      throw e;
    }
    return check;
  }));
}
