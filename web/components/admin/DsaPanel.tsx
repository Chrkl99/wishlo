import type { DsaStats } from "@/lib/admin";
import { formatDate } from "@/lib/format";
import { type Locale, messages } from "@/lib/i18n";

/** DSA-Transparenz: Meldungen, Bearbeitungszeit, Maßnahmen, Widersprüche. */
export function DsaPanel({ locale, stats }: { locale: Locale; stats: DsaStats }) {
  const m = messages[locale].admin;
  const t = m.dsa;
  const n = new Intl.NumberFormat(locale);
  const rows: [string, string][] = [
    [t.reports, n.format(stats.reports)],
    [t.open, n.format(stats.open)],
    [t.resolved, n.format(stats.resolved)],
    [t.rejected, n.format(stats.rejected)],
    [t.median, stats.median_hours == null ? t.none : t.hours(stats.median_hours)],
    [t.autoOffline, n.format(stats.auto_offline)],
    [t.videoRejections, n.format(stats.video_rejections)],
    [t.appeals, `${n.format(stats.appeals)} (${t.appealsReverted}: ${n.format(stats.appeals_reverted)})`],
  ];
  const list = (title: string, data: Record<string, number>, label: (k: string) => string) => {
    const entries = Object.entries(data).sort((a, b) => b[1] - a[1]);
    return (
      <div>
        <h3 className="admin-sub">{title}</h3>
        {entries.length === 0 ? (
          <p className="hint">{t.none}</p>
        ) : (
          <ul className="admin-reasons">
            {entries.map(([k, v]) => (
              <li key={k}>
                {label(k)}: {n.format(v)}
              </li>
            ))}
          </ul>
        )}
      </div>
    );
  };
  return (
    <section className="admin-section" data-dsa>
      <h2>{t.title(formatDate(stats.from, locale), formatDate(stats.to, locale))}</h2>
      <dl className="kpis">
        {rows.map(([label, value]) => (
          <div key={label} className="kpi">
            <dt>{label}</dt>
            <dd>{value}</dd>
          </div>
        ))}
      </dl>
      {list(t.byTarget, stats.by_target, (k) => k)}
      {list(t.byReason, stats.by_reason, (k) => m.review.reportReasons[k] ?? k)}
      {list(t.byAction, stats.actions, (k) => k)}
      <p className="hint">{t.note}</p>
    </section>
  );
}
