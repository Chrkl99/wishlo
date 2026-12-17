"use client";

import { useState } from "react";
import { REJECT_REASONS, type RejectReason, rejectValid, type ReviewLink, type ReviewVideo } from "@/lib/admin";
import { formatCents, formatDate } from "@/lib/format";
import { type Locale, messages } from "@/lib/i18n";
import { VideoPlayer } from "./VideoPlayer";

/** Prüf-Warteschlange: Video ansehen, Links und Preise prüfen, freigeben oder ablehnen. */
export function ReviewQueue({
  locale,
  videos,
  onDecide,
}: {
  locale: Locale;
  videos: ReviewVideo[];
  onDecide: (video: ReviewVideo, approve: boolean, reason: RejectReason | null, note: string | null) => Promise<void>;
}) {
  const t = messages[locale].admin.review;
  if (videos.length === 0) return <p className="empty">{t.empty}</p>;
  return (
    <ul className="admin-list">
      {videos.map((v) => (
        <li key={v.id} className="panel admin-item admin-review" data-video={v.id}>
          <div className="admin-review-grid">
            {v.playback_id ? (
              <VideoPlayer playbackId={v.playback_id} poster={v.thumbnail_url} />
            ) : (
              <p className="hint admin-video">{t.noVideo}</p>
            )}
            <div className="admin-review-info">
              <div className="meta">
                <strong>{t.creator(v.creator.display_name ?? v.creator.name, v.creator.handle)}</strong>
                {v.creator.approved_videos != null && (
                  <span className="pill">{t.approvedVideos(v.creator.approved_videos)}</span>
                )}
                {v.kind === "sponsored" ? (
                  <span className="pill warn">{t.sponsored(v.brand ?? "")}</span>
                ) : v.is_ad ? (
                  <span className="pill warn">{t.ad}</span>
                ) : (
                  v.kind === "wishlo" && <span className="pill">{t.kindWishlo}</span>
                )}
                {v.reports.length > 0 && <span className="pill warn">{t.reported(v.reports.length)}</span>}
                {v.creator_trust && (
                  <span className={v.creator_trust.problem_videos > 0 ? "pill warn" : "pill"} data-trust>
                    {t.trust(v.creator_trust.approved_videos, v.creator_trust.problem_videos)}
                    {v.creator_trust.eligible ? ` · ${t.trustEligible}` : ""}
                  </span>
                )}
                {v.published_at && v.reports.length === 0 && <span className="pill">{t.edited}</span>}
                {v.duration_ms != null && <span className="hint">{t.duration(Math.round(v.duration_ms / 1000))}</span>}
                <span className="hint">{formatDate(v.created_at, locale)}</span>
              </div>
              {v.caption && <p className="admin-text">{v.caption}</p>}
              {v.overlay_text && <p className="hint">„{v.overlay_text}“</p>}
              {v.kind === "sponsored" && v.discount_code && (
                <p className="hint">
                  {t.discountCode}: <code>{v.discount_code}</code>
                </p>
              )}
              {v.product && (
                <p className="hint">
                  {t.product}: {v.product.title}
                  {v.product.brand ? ` · ${v.product.brand}` : ""}
                  {v.product.gtin ? ` · EAN ${v.product.gtin}` : ""}
                </p>
              )}
              <h3 className="admin-sub">{t.links}</h3>
              <LinkTable locale={locale} links={v.links} />
              {v.reports.length > 0 && (
                <>
                  <h3 className="admin-sub">{t.reportsTitle}</h3>
                  <ul className="admin-reasons" data-reports>
                    {v.reports.map((r, i) => (
                      <li key={i}>
                        {t.reportReasons[r.reason] ?? `„${r.reason}“`}
                        {r.details ? ` – „${r.details}“` : ""}
                        <span className="hint"> · {formatDate(r.created_at, locale)}</span>
                      </li>
                    ))}
                  </ul>
                </>
              )}
              {v.auto_checks.length > 0 && (
                <details>
                  <summary>{t.autoChecks}</summary>
                  <ul className="admin-reasons">
                    {v.auto_checks.map((c, i) => (
                      <li key={i}>
                        {c.provider}: {c.verdict}
                        {c.reasons.length > 0 ? ` (${c.reasons.join(", ")})` : ""}
                      </li>
                    ))}
                  </ul>
                </details>
              )}
              <ReviewDecision locale={locale} video={v} onDecide={onDecide} />
            </div>
          </div>
        </li>
      ))}
    </ul>
  );
}

export function LinkTable({ locale, links }: { locale: Locale; links: ReviewLink[] }) {
  const t = messages[locale].admin.review;
  if (links.length === 0) return <p className="hint">{t.noLinks}</p>;
  return (
    <table className="admin-links">
      <tbody>
        {links.map((l, i) => {
          const status =
            l.fetch_status === "failed"
              ? t.fetchFailed
              : l.availability === "out_of_stock" || l.fetch_status === "unavailable"
                ? t.unavailable
                : null;
          return (
            <tr key={i}>
              <td>
                <a href={l.url} target="_blank" rel="noopener noreferrer nofollow">
                  {l.merchant ?? hostOf(l.url)}
                </a>
                {l.position <= 1 && l.fetch_status === "source" && <span className="hint"> · {t.linkSource}</span>}
                {l.title && <div className="hint">{l.title}</div>}
              </td>
              <td className="num">
                {status ? (
                  <span className="admin-error">{status}</span>
                ) : l.price_cents != null ? (
                  formatCents(l.price_cents, l.currency ?? "EUR", locale)
                ) : (
                  <span className="hint">{t.priceMissing}</span>
                )}
                {l.fetched_at && <div className="hint">{t.checkedAt(formatDate(l.fetched_at, locale))}</div>}
              </td>
            </tr>
          );
        })}
      </tbody>
    </table>
  );
}

function hostOf(url: string): string {
  try {
    return new URL(url).hostname.replace(/^www\./, "");
  } catch {
    return url;
  }
}

function ReviewDecision({
  locale,
  video,
  onDecide,
}: {
  locale: Locale;
  video: ReviewVideo;
  onDecide: (video: ReviewVideo, approve: boolean, reason: RejectReason | null, note: string | null) => Promise<void>;
}) {
  const t = messages[locale].admin.review;
  const [reason, setReason] = useState<RejectReason | null>(null);
  const [note, setNote] = useState("");
  const [hint, setHint] = useState<string | null>(null);
  const [busy, setBusy] = useState(false);
  const run = async (approve: boolean) => {
    if (!approve && !rejectValid(reason, note)) {
      setHint(t.rejectInvalid);
      return;
    }
    setHint(null);
    setBusy(true);
    await onDecide(video, approve, approve ? null : reason, approve ? null : note.trim() || null);
    setBusy(false);
  };
  return (
    <div className="admin-decide">
      <label>
        {t.reasonLabel}
        <select
          value={reason ?? ""}
          onChange={(e) => setReason((e.target.value || null) as RejectReason | null)}
        >
          <option value="">{t.reasonChoose}</option>
          {REJECT_REASONS.map((r) => (
            <option key={r} value={r}>
              {t.reasons[r]}
            </option>
          ))}
        </select>
      </label>
      <label>
        {t.noteLabel}
        <input value={note} maxLength={500} placeholder={t.notePlaceholder} onChange={(e) => setNote(e.target.value)} />
      </label>
      {hint && (
        <p className="admin-error" role="alert">
          {hint}
        </p>
      )}
      <div className="actions">
        <button className="btn" type="button" disabled={busy} onClick={() => void run(true)}>
          {t.approve}
        </button>
        <button className="btn btn-danger" type="button" disabled={busy} onClick={() => void run(false)}>
          {t.reject}
        </button>
      </div>
    </div>
  );
}
