import type { AppLinks } from "@/lib/api";
import { daysUntilBirthday, formatDate } from "@/lib/format";
import { type Locale, messages } from "@/lib/i18n";
import type { SharedPreview } from "@/lib/types";

// Gleiche Vorlagen wie in der App (AvatarPreset), hier als Emoji + Farbe.
const PRESETS: Record<string, [string, string]> = {
  fox: ["🦊", "#FF8A5B"],
  bunny: ["🐰", "#E59AC8"],
  bird: ["🐦", "#5BA4FF"],
  bee: ["🐝", "#F2C14E"],
  rocket: ["🚀", "#7A6CF0"],
  ball: ["⚽", "#3DBE8B"],
  palette: ["🎨", "#EF6B6B"],
  music: ["🎵", "#1FB5A8"],
  star: ["⭐", "#FFB547"],
  leaf: ["🌿", "#6BBF59"],
  bear: ["🧸", "#B98A62"],
  castle: ["🏰", "#8C2F6B"],
};

interface Props {
  list: SharedPreview;
  links: AppLinks;
  locale: Locale;
  /** Zeitpunkt des Renderns (für „Geburtstag in … Tagen“). */
  today: string;
}

/**
 * Vorschau einer geteilten Liste ohne Konto: Bilder und Namen der Wünsche.
 * Wer Preise, Notizen und Reservierungen sehen will, öffnet die App.
 */
export function SharedListView({ list, links, locale, today }: Props) {
  const t = messages[locale];
  const title = list.wishlist.title ?? t.defaultListTitle;
  const { profile } = list;
  const isChild = profile.type === "child";
  const preset = profile.avatar_preset ? PRESETS[profile.avatar_preset] : undefined;
  const birthdayDays =
    profile.birth_day && profile.birth_month
      ? daysUntilBirthday(profile.birth_day, profile.birth_month, new Date(today))
      : null;

  const cta = (
    <div className="cta">
      <a className="btn" href={links.open} data-testid="open-app">
        {t.openInApp}
      </a>
      {(links.ios || links.android) && (
        <p className="stores">
          <span>{t.noAppYet}</span>
          {links.ios && (
            <a className="btn btn-ghost" href={links.ios} rel="noopener">
              {t.appStore}
            </a>
          )}
          {links.android && (
            <a className="btn btn-ghost" href={links.android} rel="noopener">
              {t.playStore}
            </a>
          )}
        </p>
      )}
    </div>
  );

  return (
    <article className={isChild ? "list list-child" : "list"}>
      <section className="hero">
        <div className="avatar" aria-hidden="true" style={{ background: preset?.[1] }}>
          {profile.avatar_url ? (
            // eslint-disable-next-line @next/next/no-img-element
            <img src={profile.avatar_url} alt="" />
          ) : (
            <span>{preset?.[0] ?? profile.name.slice(0, 1).toUpperCase()}</span>
          )}
        </div>
        <div>
          <h1>{t.listHeading(profile.name, title)}</h1>
          <p className="meta">
            {list.wishlist.occasion && t.occasions[list.wishlist.occasion] && (
              <span className="pill">{t.occasions[list.wishlist.occasion]}</span>
            )}
            {birthdayDays !== null && birthdayDays <= 60 && <span className="pill">{t.birthdayIn(birthdayDays)}</span>}
          </p>
          <p className="intro">{t.intro(profile.name)}</p>
        </div>
      </section>

      {cta}

      {list.items.length === 0 ? (
        <p className="empty">{t.empty}</p>
      ) : (
        <ul className="grid">
          {list.items.map((item) => (
            <li key={item.id} className="card" data-testid={`item-${item.id}`}>
              <a className="card-link" href={links.open} aria-label={t.openItem(item.product.title)}>
                <div className="thumb">
                  {item.product.image_url ? (
                    // eslint-disable-next-line @next/next/no-img-element
                    <img src={item.product.image_url} alt="" loading="lazy" />
                  ) : (
                    <span aria-hidden="true" className="thumb-fallback" />
                  )}
                </div>
                <div className="body">
                  <h2>{item.product.title}</h2>
                  {item.product.brand && <p className="brand-name">{item.product.brand}</p>}
                  <p className="locked">{t.detailsInApp}</p>
                </div>
              </a>
            </li>
          ))}
        </ul>
      )}

      {list.items.length > 3 && cta}

      {list.wishlist.expires_at && <p className="hint">{t.expiresOn(formatDate(list.wishlist.expires_at, locale))}</p>}
    </article>
  );
}
