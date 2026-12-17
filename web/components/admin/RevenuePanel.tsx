"use client";

import { useState } from "react";
import { euroToCents, type Revenue } from "@/lib/admin";
import { formatCents, formatDate } from "@/lib/format";
import { type Locale, messages } from "@/lib/i18n";

/** Einnahmen-Übersicht: Klicks, Käufe, Provisionen, offene Creator-Auszahlungen, Amazon. */
export function RevenuePanel({
  locale,
  revenue,
  onSaveAmazon,
}: {
  locale: Locale;
  revenue: Revenue;
  /** month: YYYY-MM, cents: Gesamtprovision */
  onSaveAmazon?: (month: string, cents: number) => Promise<void>;
}) {
  const t = messages[locale].admin.revenue;
  const money = (c: number | null) => (c == null ? t.pending : formatCents(c, "EUR", locale));
  const n = new Intl.NumberFormat(locale);
  const rows: [string, string][] = [
    [t.clicks, n.format(revenue.clicks)],
    [t.purchases, revenue.purchases == null ? t.pending : n.format(revenue.purchases)],
    [t.commission, money(revenue.commission_cents)],
    [t.creatorShare, money(revenue.creator_share_cents)],
    [t.openPayouts, money(revenue.open_payouts_cents)],
    [t.amazon, money(revenue.amazon_cents)],
  ];
  const sync = revenue.last_sync;
  return (
    <section className="admin-section">
      <h2>{t.title(revenue.days)}</h2>
      {!revenue.tracking_ready && <p className="banner">{t.notReady}</p>}
      <dl className="kpis">
        {rows.map(([label, value]) => (
          <div key={label} className="kpi">
            <dt>{label}</dt>
            <dd>{value}</dd>
          </div>
        ))}
      </dl>
      {revenue.clicks_wishlo != null && (
        <p className="hint">
          {t.clickSplit(revenue.clicks_wishlo, revenue.clicks_sponsored ?? 0, revenue.clicks_amazon ?? 0)}
        </p>
      )}
      {revenue.tracking_ready && (
        <p className="hint" data-sync>
          {sync ? t.lastSync(sync.network, formatDate(sync.at, locale), sync.stored) : t.noSync}
        </p>
      )}
      {sync?.error && <p className="banner">{t.syncError(sync.error)}</p>}
      {onSaveAmazon && <AmazonForm locale={locale} onSave={onSaveAmazon} />}
    </section>
  );
}

function AmazonForm({ locale, onSave }: { locale: Locale; onSave: (month: string, cents: number) => Promise<void> }) {
  const t = messages[locale].admin.revenue;
  const [month, setMonth] = useState(() => new Date().toISOString().slice(0, 7));
  const [amount, setAmount] = useState("");
  const [error, setError] = useState<string | null>(null);
  const [busy, setBusy] = useState(false);
  return (
    <form
      className="panel"
      onSubmit={async (e) => {
        e.preventDefault();
        const cents = euroToCents(amount);
        if (!/^\d{4}-\d{2}$/.test(month) || cents == null) {
          setError(t.amazonInvalid);
          return;
        }
        setError(null);
        setBusy(true);
        try {
          await onSave(month, cents);
          setAmount("");
        } finally {
          setBusy(false);
        }
      }}
    >
      <h3>{t.amazonTitle}</h3>
      <p className="hint">{t.amazonHint}</p>
      <label>
        {t.amazonMonth}
        <input type="month" name="month" value={month} onChange={(e) => setMonth(e.target.value)} required />
      </label>
      <label>
        {t.amazonAmount}
        <input name="amount" inputMode="decimal" value={amount} onChange={(e) => setAmount(e.target.value)} required />
      </label>
      {error && <p className="banner">{error}</p>}
      <button className="btn" type="submit" disabled={busy}>
        {t.amazonSave}
      </button>
    </form>
  );
}
