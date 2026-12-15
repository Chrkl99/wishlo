import type { Revenue } from "@/lib/admin";
import { formatCents } from "@/lib/format";
import { type Locale, messages } from "@/lib/i18n";

/** Einnahmen-Übersicht: Klicks, Käufe, Provisionen, offene Creator-Auszahlungen. */
export function RevenuePanel({ locale, revenue }: { locale: Locale; revenue: Revenue }) {
  const t = messages[locale].admin.revenue;
  const money = (c: number | null) => (c == null ? t.pending : formatCents(c, "EUR", locale));
  const rows: [string, string][] = [
    [t.clicks, new Intl.NumberFormat(locale).format(revenue.clicks)],
    [t.purchases, revenue.purchases == null ? t.pending : String(revenue.purchases)],
    [t.commission, money(revenue.commission_cents)],
    [t.creatorShare, money(revenue.creator_share_cents)],
    [t.openPayouts, money(revenue.open_payouts_cents)],
    [t.amazon, money(revenue.amazon_cents)],
  ];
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
    </section>
  );
}
