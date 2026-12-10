import { formatCents } from "@/lib/format";
import { daysLeft, type GroupInvite, type GuestShare, type MethodFee, type PayMethod, progressOf } from "@/lib/groups";
import { type Locale, messages } from "@/lib/i18n";

interface SummaryProps {
  invite: GroupInvite;
  locale: Locale;
  /** Zeitpunkt des Renderns (für die Restzeit). */
  now: string;
}

/** Kopf der Einladung: Geschenk, Fortschritt, Frist. Ohne Beträge Einzelner. */
export function GroupSummary({ invite, locale, now }: SummaryProps) {
  const t = messages[locale].group;
  const eur = (c: number) => formatCents(c, invite.currency, locale);
  const title = invite.title ?? invite.product?.title ?? t.giftFor(invite.recipient.name);
  const pct = Math.round(progressOf(invite) * 100);
  const days = invite.status === "open" ? daysLeft(invite.deadline, new Date(now)) : null;
  const banner =
    invite.status === "funded" || invite.status === "paid_out"
      ? t.statusFunded
      : invite.status === "completed"
        ? t.statusDone
        : invite.status === "refunded" || invite.status === "cancelled"
          ? t.statusRefunded
          : null;

  return (
    <section className="hero group-hero" data-testid="group-summary">
      <div className="group-gift">
        {invite.product?.image_url ? (
          <img className="group-image" src={invite.product.image_url} alt="" />
        ) : (
          <div className="group-image group-image-fallback" aria-hidden="true">🎁</div>
        )}
        <div>
          <h1>{title}</h1>
          <p className="intro">{t.intro(invite.organizer_name ?? "", invite.recipient.name)}</p>
        </div>
      </div>
      <div
        className="progress"
        role="progressbar"
        aria-valuemin={0}
        aria-valuemax={100}
        aria-valuenow={pct}
        data-testid="group-progress"
      >
        <span style={{ width: `${pct}%` }} />
      </div>
      <p className="progress-text">
        <strong>
          {t.progress(eur(invite.collected_cents), invite.target_cents == null ? "–" : eur(invite.target_cents))}
        </strong>
        <span>
          {t.members(invite.members_count)}
          {days != null && ` · ${t.daysLeft(days)}`}
        </span>
      </p>
      {banner && (
        <p className="banner" data-testid="group-banner">
          {banner}
        </p>
      )}
    </section>
  );
}

interface PayProps {
  guest: GuestShare;
  currency: string;
  locale: Locale;
  method: PayMethod | null;
  busy?: boolean;
  onMethod?: (m: PayMethod) => void;
  onPay?: () => void;
}

/** Mein Gast-Anteil: Zahlungsart wählen, Anteil und Gebühr getrennt. */
export function GuestPay({ guest, currency, locale, method, busy, onMethod, onPay }: PayProps) {
  const t = messages[locale].group;
  const eur = (c: number) => formatCents(c, currency, locale);
  const share = guest.share_cents;
  const selected: MethodFee | undefined = guest.methods.find((m) => m.method === method);
  const label = (m: PayMethod) => (m === "card" ? t.methodCard : t.methodSepa);

  return (
    <section className="panel" data-testid="guest-share">
      <h2>{t.yourShare}</h2>
      {share == null ? (
        <p>{t.shareOpen}</p>
      ) : (
        <p className="share-amount" data-testid="guest-share-amount">
          {eur(share)}
        </p>
      )}
      {guest.refunded_cents > 0 && <p className="hint">{t.refunded(eur(guest.refunded_cents))}</p>}
      {guest.paid ? (
        <p className="ok" data-testid="guest-paid">
          {t.paid}
        </p>
      ) : guest.processing ? (
        <p className="ok" data-testid="guest-processing">
          {t.processing}
        </p>
      ) : share != null && share > 0 ? (
        <>
          <fieldset className="methods">
            {guest.methods.map((m) => (
              <label key={m.method} className="method">
                <input
                  type="radio"
                  name="method"
                  value={m.method}
                  checked={method === m.method}
                  onChange={() => onMethod?.(m.method)}
                  data-testid={`method-${m.method}`}
                />
                <span>
                  <strong>{label(m.method)}</strong>
                  <small>
                    {t.fee} {eur(m.fee_cents ?? 0)}
                    {m.method === "sepa_debit" && ` · ${t.sepaHint}`}
                  </small>
                </span>
              </label>
            ))}
          </fieldset>
          {selected && (
            <dl className="breakdown" data-testid="breakdown">
              <dt>{t.share}</dt>
              <dd>{eur(share)}</dd>
              <dt>{t.fee}</dt>
              <dd>{eur(selected.fee_cents ?? 0)}</dd>
              <dt className="total">{t.total}</dt>
              <dd className="total" data-testid="total">
                {eur(share + (selected.fee_cents ?? 0))}
              </dd>
            </dl>
          )}
          <p className="hint">{t.feeHint}</p>
          <button type="button" className="btn" disabled={!selected || busy} onClick={onPay} data-testid="pay">
            {t.pay}
          </button>
        </>
      ) : null}
    </section>
  );
}
