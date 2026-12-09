"use client";

import { useEffect, useState } from "react";
import {
  ApiError,
  type ApiConfig,
  cancelReservation,
  isSafeShopUrl,
  openOffer,
  readCodes,
  reserveItem,
  writeCodes,
} from "@/lib/api";
import { daysUntilBirthday, formatCents, formatDate } from "@/lib/format";
import { type Locale, messages } from "@/lib/i18n";
import type { SharedItem, SharedList } from "@/lib/types";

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
  list: SharedList;
  token: string;
  locale: Locale;
  api: ApiConfig;
  /** Zeitpunkt des Renderns, damit Server und Browser dasselbe zeigen. */
  today: string;
}

export function SharedListView({ list, token, locale, api, today }: Props) {
  const t = messages[locale];
  const [items, setItems] = useState<SharedItem[]>(list.items);
  const [codes, setCodes] = useState<Record<string, string>>({});
  const [active, setActive] = useState<SharedItem | null>(null);
  const [flash, setFlash] = useState<{ text: string; error?: boolean } | null>(null);

  useEffect(() => {
    setCodes(readCodes(window.localStorage, token));
  }, [token]);

  const title = list.wishlist.title ?? t.defaultListTitle;
  const { profile } = list;
  const isChild = profile.type === "child";
  const preset = profile.avatar_preset ? PRESETS[profile.avatar_preset] : undefined;
  const birthdayDays =
    profile.birth_day && profile.birth_month
      ? daysUntilBirthday(profile.birth_day, profile.birth_month, new Date(today))
      : null;

  const errorText = (e: unknown) => {
    const kind = e instanceof ApiError ? e.kind : "generic";
    return {
      notFound: t.errNotFound,
      conflict: t.errConflict,
      rateLimit: t.errRateLimit,
      name: t.errName,
      email: t.errEmail,
      generic: t.errGeneric,
    }[kind];
  };

  const setStatus = (id: string, status: SharedItem["status"], name: string | null) =>
    setItems((all) => all.map((i) => (i.id === id ? { ...i, status, reserved_by_name: name } : i)));

  const saveCodes = (next: Record<string, string>) => {
    setCodes(next);
    writeCodes(window.localStorage, token, next);
  };

  async function onReserve(item: SharedItem, name: string, email: string): Promise<string | null> {
    try {
      const code = await reserveItem(api, token, item.id, name, email);
      saveCodes({ ...codes, [item.id]: code });
      setStatus(item.id, "reserved", name.trim());
      setActive(null);
      setFlash({ text: t.reservedDone });
      return null;
    } catch (e) {
      if (e instanceof ApiError && e.kind === "conflict") {
        setStatus(item.id, "reserved", null);
        setActive(null);
        setFlash({ text: t.errConflict, error: true });
        return null;
      }
      return errorText(e);
    }
  }

  async function onCancel(item: SharedItem) {
    const code = codes[item.id];
    if (!code) return;
    try {
      await cancelReservation(api, token, item.id, code);
      const { [item.id]: _, ...rest } = codes;
      saveCodes(rest);
      setStatus(item.id, "free", null);
      setFlash({ text: t.cancelDone });
    } catch (e) {
      setFlash({ text: errorText(e), error: true });
    }
  }

  async function onShop(item: SharedItem) {
    if (!item.best_offer) return;
    // Fenster sofort öffnen (sonst blockt der Browser das Pop-up), Link danach setzen
    const win = window.open("about:blank", "_blank");
    try {
      const url = await openOffer(api, item.best_offer.id);
      if (!isSafeShopUrl(url)) throw new ApiError("generic");
      if (win) {
        win.opener = null;
        win.location.href = url;
      } else {
        window.location.href = url;
      }
    } catch (e) {
      win?.close();
      setFlash({ text: e instanceof ApiError && e.kind === "notFound" ? t.errOfferGone : errorText(e), error: true });
    }
  }

  const money = (cents: number, currency = "EUR") => formatCents(cents, currency, locale);
  const hasShopLinks = items.some((i) => i.best_offer);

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
            {list.wishlist.budget_cents != null && (
              <span className="pill pill-strong" data-testid="budget">
                {t.budget(money(list.wishlist.budget_cents))}
              </span>
            )}
          </p>
          <p className="intro no-print">{t.intro(profile.name)}</p>
        </div>
      </section>

      <div className="toolbar no-print">
        <button type="button" className="btn btn-ghost" onClick={() => window.print()}>
          {t.print}
        </button>
        <span className="hint">{t.printHint}</span>
      </div>

      {flash && (
        <p role="status" className={flash.error ? "flash flash-error no-print" : "flash no-print"}>
          {flash.text}
        </p>
      )}

      {items.length === 0 ? (
        <p className="empty">{t.empty}</p>
      ) : (
        <ul className="grid">
          {items.map((item) => {
            const mine = item.status === "reserved" && Boolean(codes[item.id]);
            return (
              <li key={item.id} className={`card status-${item.status ?? "hidden"}`} data-testid={`item-${item.id}`}>
                <div className="thumb">
                  {item.product.image_url ? (
                    // eslint-disable-next-line @next/next/no-img-element
                    <img src={item.product.image_url} alt="" loading="lazy" />
                  ) : (
                    <span aria-hidden="true" className="thumb-fallback" />
                  )}
                  {item.priority >= 2 && <span className="top">{t.topWish}</span>}
                </div>
                <div className="body">
                  <span className="print-box" aria-hidden="true" />
                  <h2>{item.product.title}</h2>
                  {item.product.brand && <p className="brand-name">{item.product.brand}</p>}
                  <p className="price">
                    {item.price_from_cents != null
                      ? t.priceFrom(money(item.price_from_cents, item.currency))
                      : t.priceUnknown}
                  </p>
                  {item.best_offer && <p className="cheapest">{t.cheapestAt(item.best_offer.merchant)}</p>}
                  {item.note && <p className="note">{item.note}</p>}
                  {item.status !== null && (
                    <p className="status">
                      {mine
                        ? t.statusMine
                        : item.status === "free"
                          ? t.statusFree
                          : item.reserved_by_name
                            ? t.statusReservedBy(item.reserved_by_name)
                            : t.statusReserved}
                    </p>
                  )}
                  <div className="actions no-print">
                    {item.status === "free" && (
                      <button type="button" className="btn" onClick={() => setActive(item)}>
                        {t.give}
                      </button>
                    )}
                    {/* Schon reserviert (von jemand anderem): nicht zum Kauf schicken */}
                    {item.best_offer && (item.status !== "reserved" || mine) && (
                      <button type="button" className="btn btn-ghost" onClick={() => onShop(item)}>
                        {t.toShop}
                      </button>
                    )}
                    {mine && (
                      <button type="button" className="btn btn-ghost" onClick={() => onCancel(item)}>
                        {t.cancel}
                      </button>
                    )}
                  </div>
                </div>
              </li>
            );
          })}
        </ul>
      )}

      {hasShopLinks && <p className="hint affiliate no-print">{t.affiliateNote}</p>}

      <p className="print-only print-footer">{t.printFooter(formatDate(today, locale))}</p>
      {list.wishlist.expires_at && (
        <p className="hint no-print">{t.expiresOn(formatDate(list.wishlist.expires_at, locale))}</p>
      )}

      {active && (
        <ReserveDialog
          item={active}
          locale={locale}
          onClose={() => setActive(null)}
          onSubmit={(name, email) => onReserve(active, name, email)}
        />
      )}
    </article>
  );
}

function ReserveDialog({
  item,
  locale,
  onClose,
  onSubmit,
}: {
  item: SharedItem;
  locale: Locale;
  onClose: () => void;
  onSubmit: (name: string, email: string) => Promise<string | null>;
}) {
  const t = messages[locale];
  const [name, setName] = useState("");
  const [email, setEmail] = useState("");
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState<string | null>(null);

  useEffect(() => {
    const onKey = (e: KeyboardEvent) => e.key === "Escape" && onClose();
    window.addEventListener("keydown", onKey);
    return () => window.removeEventListener("keydown", onKey);
  }, [onClose]);

  return (
    <div className="backdrop" onClick={onClose}>
      <form
        className="dialog"
        role="dialog"
        aria-modal="true"
        aria-labelledby="reserve-title"
        onClick={(e) => e.stopPropagation()}
        onSubmit={async (e) => {
          e.preventDefault();
          setBusy(true);
          setError(await onSubmit(name, email));
          setBusy(false);
        }}
      >
        <h2 id="reserve-title">{t.formTitle(item.product.title)}</h2>
        <label>
          {t.formName}
          <input name="name" required maxLength={80} autoComplete="name" value={name} onChange={(e) => setName(e.target.value)} autoFocus />
          <small>{t.formNameHint}</small>
        </label>
        <label>
          {t.formEmail}
          <input
            name="email"
            type="email"
            required
            maxLength={254}
            autoComplete="email"
            value={email}
            onChange={(e) => setEmail(e.target.value)}
          />
          <small>{t.formEmailHint}</small>
        </label>
        {error && (
          <p role="alert" className="flash flash-error">
            {error}
          </p>
        )}
        <div className="dialog-actions">
          <button type="button" className="btn btn-ghost" onClick={onClose}>
            {t.formCancel}
          </button>
          <button type="submit" className="btn" disabled={busy}>
            {t.formSubmit}
          </button>
        </div>
      </form>
    </div>
  );
}
