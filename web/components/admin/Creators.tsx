"use client";

import { useState } from "react";
import { bpToPercent, type Creator, type CreatorApplication, percentToBp } from "@/lib/admin";
import { formatDate } from "@/lib/format";
import { type Locale, messages } from "@/lib/i18n";

/** Offene Bewerbungen: annehmen (mit Anteil) oder ablehnen mit Grund. */
export function ApplicationList({
  locale,
  applications,
  defaultPercent = "70",
  onDecide,
}: {
  locale: Locale;
  applications: CreatorApplication[];
  defaultPercent?: string;
  onDecide: (app: CreatorApplication, accept: boolean, reason: string | null, commissionBp: number | null) => Promise<void>;
}) {
  const t = messages[locale].admin.applications;
  return (
    <section className="admin-section">
      <h2>{t.title}</h2>
      {applications.length === 0 ? (
        <p className="empty">{t.empty}</p>
      ) : (
        <ul className="admin-list">
          {applications.map((a) => (
            <li key={a.id} className="panel admin-item" data-application={a.id}>
              <div className="meta">
                <strong>{a.display_name}</strong>
                <span className="hint">
                  {a.profile_name}
                  {a.handle ? ` (@${a.handle})` : ""}
                </span>
                <span className="pill">{t.followers(new Intl.NumberFormat(locale).format(a.follower_count))}</span>
                <span className="hint">{formatDate(a.created_at, locale)}</span>
              </div>
              <a href={a.social_url} target="_blank" rel="noopener noreferrer nofollow">
                {a.social_url}
              </a>
              <p className="admin-text">{a.description}</p>
              <p className="hint">{t.consent(a.guidelines_version, a.terms_version)}</p>
              <ApplicationDecision locale={locale} app={a} defaultPercent={defaultPercent} onDecide={onDecide} />
            </li>
          ))}
        </ul>
      )}
    </section>
  );
}

function ApplicationDecision({
  locale,
  app,
  defaultPercent,
  onDecide,
}: {
  locale: Locale;
  app: CreatorApplication;
  defaultPercent: string;
  onDecide: (app: CreatorApplication, accept: boolean, reason: string | null, commissionBp: number | null) => Promise<void>;
}) {
  const t = messages[locale].admin.applications;
  const [percent, setPercent] = useState(defaultPercent);
  const [reason, setReason] = useState("");
  const [hint, setHint] = useState<string | null>(null);
  const [busy, setBusy] = useState(false);
  const run = async (accept: boolean) => {
    const bp = percentToBp(percent);
    if (accept && bp == null) {
      setHint(t.commissionInvalid);
      return;
    }
    if (!accept && reason.trim().length < 3) {
      setHint(t.reasonRequired);
      return;
    }
    setHint(null);
    setBusy(true);
    await onDecide(app, accept, accept ? null : reason.trim(), accept ? bp : null);
    setBusy(false);
  };
  return (
    <div className="admin-decide">
      <div className="admin-row">
        <label>
          {t.commissionLabel}
          <input inputMode="decimal" value={percent} onChange={(e) => setPercent(e.target.value)} />
        </label>
        <label className="grow">
          {t.reasonLabel}
          <input value={reason} maxLength={500} onChange={(e) => setReason(e.target.value)} />
        </label>
      </div>
      {hint && (
        <p className="admin-error" role="alert">
          {hint}
        </p>
      )}
      <div className="actions">
        <button className="btn" type="button" disabled={busy} onClick={() => void run(true)}>
          {t.accept}
        </button>
        <button className="btn btn-danger" type="button" disabled={busy} onClick={() => void run(false)}>
          {t.reject}
        </button>
      </div>
    </div>
  );
}

/** Angenommene Creator mit änderbarem Provisionsanteil. */
export function CreatorList({
  locale,
  creators,
  onSetCommission,
}: {
  locale: Locale;
  creators: Creator[];
  onSetCommission: (creator: Creator, bp: number) => Promise<void>;
}) {
  const t = messages[locale].admin.creators;
  const ta = messages[locale].admin.applications;
  const [values, setValues] = useState<Record<string, string>>({});
  const [hint, setHint] = useState<string | null>(null);
  return (
    <section className="admin-section">
      <h2>{t.title}</h2>
      {hint && (
        <p className="admin-error" role="alert">
          {hint}
        </p>
      )}
      {creators.length === 0 ? (
        <p className="empty">{t.empty}</p>
      ) : (
        <ul className="admin-list">
          {creators.map((c) => {
            const value = values[c.profile_id] ?? bpToPercent(c.commission_bp, locale);
            return (
              <li key={c.profile_id} className="panel admin-item" data-creator={c.profile_id}>
                <div className="meta">
                  <strong>{c.display_name}</strong>
                  <span className="hint">
                    {c.name}
                    {c.handle ? ` (@${c.handle})` : ""} · {t.since(formatDate(c.approved_at, locale))}
                  </span>
                </div>
                <p className="hint">{t.stats(c.live_videos, c.in_review, c.approved_videos)}</p>
                {c.social_url && (
                  <a href={c.social_url} target="_blank" rel="noopener noreferrer nofollow">
                    {c.social_url}
                  </a>
                )}
                <form
                  className="admin-row"
                  onSubmit={async (e) => {
                    e.preventDefault();
                    const bp = percentToBp(value);
                    if (bp == null) {
                      setHint(ta.commissionInvalid);
                      return;
                    }
                    setHint(null);
                    await onSetCommission(c, bp);
                  }}
                >
                  <label>
                    {ta.commissionLabel}
                    <input
                      inputMode="decimal"
                      value={value}
                      onChange={(e) => setValues({ ...values, [c.profile_id]: e.target.value })}
                    />
                  </label>
                  <button className="btn btn-ghost" type="submit">
                    {t.save}
                  </button>
                </form>
              </li>
            );
          })}
        </ul>
      )}
    </section>
  );
}
