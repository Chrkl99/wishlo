"use client";

import { useCallback, useEffect, useState } from "react";
import { GroupSummary, GuestPay } from "@/components/GroupInviteView";
import type { ApiConfig } from "@/lib/api";
import {
  errorKey,
  getGroupInvite,
  type GroupInvite,
  guestStorageKey,
  joinAsGuest,
  type PayMethod,
  startGuestCheckout,
} from "@/lib/groups";
import { type Locale, messages } from "@/lib/i18n";

interface Props {
  token: string;
  initial: GroupInvite;
  locale: Locale;
  now: string;
  /** Rückkehr von Stripe: "paid" | "cancelled" */
  returned: "paid" | "cancelled" | null;
  openInApp: string;
  api: { url: string; anonKey: string };
}

/**
 * Einladung im Browser: Gäste treten mit Name + E-Mail bei und zahlen ihren
 * Anteil. Das Gast-Geheimnis liegt nur in diesem Browser (localStorage).
 */
export function GroupInviteClient({ token, initial, locale, now, returned, openInApp, api }: Props) {
  const t = messages[locale].group;
  const config: ApiConfig = api;
  const [invite, setInvite] = useState(initial);
  const [secret, setSecret] = useState<string | null>(null);
  const [name, setName] = useState("");
  const [email, setEmail] = useState("");
  const [method, setMethod] = useState<PayMethod | null>(null);
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState<string | null>(null);

  const reload = useCallback(
    async (s: string | null) => {
      const next = await getGroupInvite(config, token, s);
      if (next) {
        setInvite(next);
        setMethod((m) => m ?? next.guest?.methods[0]?.method ?? null);
      }
      return next;
    },
    [token, api.url, api.anonKey],
  );

  useEffect(() => {
    const stored = window.localStorage.getItem(guestStorageKey(token));
    if (!stored) return;
    setSecret(stored);
    reload(stored).catch(() => undefined);
    // Nach der Rückkehr von Stripe kommt der Webhook evtl. ein paar Sekunden später
    if (returned === "paid") {
      const timer = window.setInterval(() => reload(stored).catch(() => undefined), 3000);
      const stop = window.setTimeout(() => window.clearInterval(timer), 30_000);
      return () => {
        window.clearInterval(timer);
        window.clearTimeout(stop);
      };
    }
  }, [token, returned, reload]);

  async function join(e: React.FormEvent) {
    e.preventDefault();
    setBusy(true);
    setError(null);
    try {
      const s = await joinAsGuest(config, token, name, email);
      window.localStorage.setItem(guestStorageKey(token), s);
      setSecret(s);
      await reload(s);
    } catch (err) {
      setError(t.errors[errorKey(err)] ?? t.errors.generic);
    } finally {
      setBusy(false);
    }
  }

  async function pay() {
    if (!secret || !method) return;
    setBusy(true);
    setError(null);
    try {
      const checkout = await startGuestCheckout(config, token, secret, method);
      window.location.assign(checkout.url);
    } catch (err) {
      setError(t.errors[errorKey(err)] ?? t.errors.generic);
      setBusy(false);
    }
  }

  const guest = secret ? invite.guest : null;
  const open = invite.status === "open";

  return (
    <div className="group-page">
      <GroupSummary invite={invite} locale={locale} now={now} />
      {returned === "paid" && <p className="banner ok" data-testid="returned-paid">{t.thanks}</p>}
      {returned === "cancelled" && <p className="banner" data-testid="returned-cancelled">{t.cancelled}</p>}
      {error && (
        <p className="banner error" role="alert" data-testid="error">
          {error}
        </p>
      )}

      {guest ? (
        <GuestPay
          guest={guest}
          currency={invite.currency}
          locale={locale}
          method={method}
          busy={busy}
          onMethod={setMethod}
          onPay={pay}
        />
      ) : open ? (
        <form className="panel join" onSubmit={join} data-testid="join-form">
          <h2>{t.joinTitle}</h2>
          <label>
            {t.name}
            <input
              value={name}
              onChange={(e) => setName(e.target.value)}
              maxLength={80}
              required
              autoComplete="name"
              data-testid="guest-name"
            />
          </label>
          <label>
            {t.email}
            <input
              type="email"
              value={email}
              onChange={(e) => setEmail(e.target.value)}
              maxLength={254}
              required
              autoComplete="email"
              data-testid="guest-email"
            />
          </label>
          <p className="hint">{t.joinHint}</p>
          <button className="btn" type="submit" disabled={busy} data-testid="guest-join">
            {busy ? t.joining : t.join}
          </button>
        </form>
      ) : (
        <p className="panel">{t.closed}</p>
      )}

      <div className="cta">
        <p className="hint">{t.haveApp}</p>
        <a className="btn btn-ghost" href={openInApp} data-testid="open-app">
          {t.openInApp}
        </a>
        <p className="hint">{t.surprise(invite.recipient.name)}</p>
      </div>
    </div>
  );
}
