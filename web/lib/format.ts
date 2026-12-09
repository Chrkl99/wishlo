import type { Locale } from "./i18n";

const tag = (locale: Locale) => (locale === "de" ? "de-DE" : "en-GB");

/** Cent-Betrag als Währung, z. B. 12994 → "129,94 €". */
export function formatCents(cents: number, currency = "EUR", locale: Locale = "de"): string {
  return new Intl.NumberFormat(tag(locale), { style: "currency", currency }).format(cents / 100);
}

export function formatDate(iso: string | Date, locale: Locale = "de"): string {
  const d = typeof iso === "string" ? new Date(iso) : iso;
  return new Intl.DateTimeFormat(tag(locale), { day: "numeric", month: "long", year: "numeric" }).format(d);
}

/** Tage bis zum nächsten Geburtstag (0 = heute). 29.2. zählt in Nicht-Schaltjahren am 28.2. */
export function daysUntilBirthday(day: number, month: number, today: Date = new Date()): number {
  const start = Date.UTC(today.getFullYear(), today.getMonth(), today.getDate());
  const at = (year: number) => {
    const leap = (year % 4 === 0 && year % 100 !== 0) || year % 400 === 0;
    const d = month === 2 && day === 29 && !leap ? 28 : day;
    return Date.UTC(year, month - 1, d);
  };
  let next = at(today.getFullYear());
  if (next < start) next = at(today.getFullYear() + 1);
  return Math.round((next - start) / 86_400_000);
}
