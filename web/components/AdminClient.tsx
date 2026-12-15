"use client";

import { useCallback, useEffect, useState } from "react";
import type { ApiConfig } from "@/lib/api";
import {
  AdminError,
  allowedActions,
  type Appeal,
  type Creator,
  type CreatorApplication,
  decideAppeal,
  decideApplication,
  getApplications,
  getAppeals,
  getCreators,
  getKpis,
  getQueue,
  getReviewQueue,
  getDsaStats,
  getRevenue,
  isAdmin,
  type Kpis,
  type ModerationAction,
  needsReason,
  type QueueItem,
  type QueueTarget,
  resolveItem,
  type DsaStats,
  type Revenue,
  type ReviewVideo,
  reviewVideo,
  type Session,
  setAmazonRevenue,
  setCommission,
  SESSION_KEY,
  sessionValid,
  signIn,
} from "@/lib/admin";
import { formatDate } from "@/lib/format";
import { type Locale, messages } from "@/lib/i18n";
import { reportError } from "@/lib/sentry";
import { ApplicationList, CreatorList } from "./admin/Creators";
import { DsaPanel } from "./admin/DsaPanel";
import { RevenuePanel } from "./admin/RevenuePanel";
import { ReviewQueue } from "./admin/ReviewQueue";

type Tab = "review" | "creators" | "open" | "closed" | "appeals" | "revenue" | "dsa";
const TABS: Tab[] = ["review", "creators", "open", "closed", "appeals", "revenue", "dsa"];

interface Props {
  locale: Locale;
  api: { url: string; anonKey: string };
}

/**
 * Admin-Ansicht: Video-Prüfung, Creator-Bewerbungen, Meldungen, Verlauf,
 * Widersprüche, Einnahmen und Kennzahlen.
 */
export function AdminClient({ locale, api }: Props) {
  const t = messages[locale].admin;
  const config: ApiConfig = api;
  const [session, setSession] = useState<Session | null>(null);
  const [checked, setChecked] = useState(false);
  const [error, setError] = useState<string | null>(null);

  useEffect(() => {
    try {
      const stored = JSON.parse(window.sessionStorage.getItem(SESSION_KEY) ?? "null") as Session | null;
      if (sessionValid(stored)) setSession(stored);
    } catch {
      // ungültiger Eintrag: neu anmelden
    }
    setChecked(true);
  }, []);

  const signOut = useCallback((message: string | null = null) => {
    window.sessionStorage.removeItem(SESSION_KEY);
    setSession(null);
    setError(message);
  }, []);

  if (!checked) return null;
  if (!session) {
    return (
      <SignIn
        locale={locale}
        error={error}
        onSignIn={async (email, password) => {
          setError(null);
          try {
            const s = await signIn(config, email, password);
            if (!(await isAdmin(config, s))) {
              setError(t.notAdmin);
              return;
            }
            window.sessionStorage.setItem(SESSION_KEY, JSON.stringify(s));
            setSession(s);
          } catch (e) {
            setError(t.signInFailed);
            if (!(e instanceof AdminError)) reportError(e);
          }
        }}
      />
    );
  }
  return <Dashboard locale={locale} config={config} session={session} onSignOut={signOut} />;
}

export function SignIn({
  locale,
  error,
  onSignIn,
}: {
  locale: Locale;
  error: string | null;
  onSignIn: (email: string, password: string) => Promise<void>;
}) {
  const t = messages[locale].admin;
  const [email, setEmail] = useState("");
  const [password, setPassword] = useState("");
  const [busy, setBusy] = useState(false);
  return (
    <section className="panel admin-signin">
      <h1>{t.signInTitle}</h1>
      <form
        className="join"
        onSubmit={async (e) => {
          e.preventDefault();
          setBusy(true);
          await onSignIn(email, password);
          setBusy(false);
        }}
      >
        <label>
          {t.email}
          <input type="email" autoComplete="username" required value={email} onChange={(e) => setEmail(e.target.value)} />
        </label>
        <label>
          {t.password}
          <input
            type="password"
            autoComplete="current-password"
            required
            value={password}
            onChange={(e) => setPassword(e.target.value)}
          />
        </label>
        {error && <p className="admin-error" role="alert">{error}</p>}
        <button className="btn" type="submit" disabled={busy}>
          {t.signIn}
        </button>
      </form>
    </section>
  );
}

function Dashboard({
  locale,
  config,
  session,
  onSignOut,
}: {
  locale: Locale;
  config: ApiConfig;
  session: Session;
  onSignOut: (message?: string | null) => void;
}) {
  const t = messages[locale].admin;
  const [tab, setTab] = useState<Tab>("review");
  const [items, setItems] = useState<QueueItem[] | null>(null);
  const [appeals, setAppeals] = useState<Appeal[] | null>(null);
  const [review, setReview] = useState<ReviewVideo[] | null>(null);
  const [applications, setApplications] = useState<CreatorApplication[] | null>(null);
  const [creators, setCreators] = useState<Creator[] | null>(null);
  const [revenue, setRevenue] = useState<Revenue | null>(null);
  const [dsa, setDsa] = useState<DsaStats | null>(null);
  const [kpis, setKpis] = useState<Kpis | null>(null);
  const [error, setError] = useState<string | null>(null);
  const [notice, setNotice] = useState<string | null>(null);

  const fail = useCallback(
    (e: unknown) => {
      if (e instanceof AdminError && e.code === "session_expired") {
        onSignOut(t.expired);
        return;
      }
      if (!(e instanceof AdminError)) reportError(e);
      setError(t.failed);
    },
    [onSignOut, t],
  );

  const load = useCallback(async () => {
    setError(null);
    try {
      const kpiPromise = getKpis(config, session);
      switch (tab) {
        case "review":
          setReview(await getReviewQueue(config, session));
          break;
        case "creators": {
          const [a, c] = await Promise.all([getApplications(config, session), getCreators(config, session)]);
          setApplications(a);
          setCreators(c);
          break;
        }
        case "appeals":
          setAppeals(await getAppeals(config, session));
          break;
        case "revenue":
          setRevenue(await getRevenue(config, session));
          break;
        case "dsa":
          setDsa(await getDsaStats(config, session));
          break;
        default: {
          const list = await getQueue(config, session, tab);
          // Videos aus der Prüfung (ohne Meldungen) stehen unter „Video-Prüfung“
          setItems(tab === "open" ? list.filter((i) => i.source !== "auto") : list);
        }
      }
      setKpis(await kpiPromise);
    } catch (e) {
      fail(e);
    }
  }, [config, session, tab, fail]);

  useEffect(() => {
    void load();
  }, [load]);

  return (
    <div className="admin">
      <div className="admin-head">
        <h1>{t.title}</h1>
        <div className="actions">
          <button className="btn btn-ghost" type="button" onClick={() => void load()}>
            {t.reload}
          </button>
          <button className="btn btn-ghost" type="button" onClick={() => onSignOut()}>
            {t.signOut}
          </button>
        </div>
      </div>
      {kpis && <KpiRow locale={locale} kpis={kpis} />}
      <nav className="admin-tabs" role="tablist">
        {TABS.map((k) => (
          <button
            key={k}
            type="button"
            role="tab"
            aria-selected={tab === k}
            className={tab === k ? "tab active" : "tab"}
            onClick={() => {
              setNotice(null);
              setTab(k);
            }}
          >
            {t.tabs[k]}
          </button>
        ))}
      </nav>
      {error && <p className="admin-error" role="alert">{error}</p>}
      {notice && <p className="banner" role="status">{notice}</p>}
      {tab === "review" && review && (
        <ReviewQueue
          locale={locale}
          videos={review}
          onDecide={async (v, approve, reason, note) => {
            try {
              await reviewVideo(config, session, v.id, approve, reason, note);
              setNotice(approve ? t.review.approved : t.review.rejected);
              await load();
            } catch (e) {
              fail(e);
            }
          }}
        />
      )}
      {tab === "creators" && applications && (
        <ApplicationList
          locale={locale}
          applications={applications}
          onDecide={async (a, accept, reason, bp) => {
            try {
              await decideApplication(config, session, a.id, accept, reason, bp);
              setNotice(accept ? t.applications.accepted : t.applications.rejected);
              await load();
            } catch (e) {
              fail(e);
            }
          }}
        />
      )}
      {tab === "creators" && creators && (
        <CreatorList
          locale={locale}
          creators={creators}
          onSetCommission={async (c, bp) => {
            try {
              await setCommission(config, session, c.profile_id, bp);
              setNotice(t.creators.saved);
              await load();
            } catch (e) {
              fail(e);
            }
          }}
        />
      )}
      {tab === "revenue" && revenue && (
        <RevenuePanel
          locale={locale}
          revenue={revenue}
          onSaveAmazon={async (month, cents) => {
            try {
              await setAmazonRevenue(config, session, month, cents);
              setNotice(t.revenue.amazonSaved);
              await load();
            } catch (e) {
              fail(e);
            }
          }}
        />
      )}
      {tab === "dsa" && dsa && <DsaPanel locale={locale} stats={dsa} />}
      {(tab === "open" || tab === "closed") && items && (
        <QueueList
          locale={locale}
          items={items}
          readOnly={tab === "closed"}
          onResolve={async (item, action, reason) => {
            try {
              const r = await resolveItem(config, session, item.target_type, item.target_id, action, reason);
              setNotice(r.ban_suggested ? t.banSuggested : t.done);
              await load();
            } catch (e) {
              fail(e);
            }
          }}
        />
      )}
      {tab === "appeals" && appeals && (
        <AppealList
          locale={locale}
          appeals={appeals}
          onDecide={async (a, revert, note) => {
            try {
              await decideAppeal(config, session, a.id, revert, note);
              setNotice(t.done);
              await load();
            } catch (e) {
              fail(e);
            }
          }}
        />
      )}
    </div>
  );
}

export function KpiRow({ locale, kpis }: { locale: Locale; kpis: Kpis }) {
  const t = messages[locale].admin;
  const keys = Object.keys(t.kpis) as (keyof Kpis)[];
  return (
    <dl className="kpis">
      {keys.map((k) => (
        <div key={k} className="kpi">
          <dt>{t.kpis[k]}</dt>
          <dd>{kpis[k]}</dd>
        </div>
      ))}
    </dl>
  );
}

function TargetPreview({ locale, target }: { locale: Locale; target: QueueTarget | null }) {
  const t = messages[locale].admin;
  if (!target) return <p className="hint">{t.missing}</p>;
  return (
    <div className="admin-target">
      {target.thumbnail_url && <img className="admin-thumb" src={target.thumbnail_url} alt="" />}
      <div>
        <p className="admin-text">{target.text || t.noText}</p>
        <p className="hint">
          {t.by(target.author_name ?? t.deletedAuthor)}
          {target.author_handle ? ` (@${target.author_handle})` : ""}
          {target.product ? ` · ${target.product}` : ""}
          {target.status ? ` · ${t.status(target.status)}` : ""}
        </p>
      </div>
    </div>
  );
}

export function QueueList({
  locale,
  items,
  readOnly,
  onResolve,
}: {
  locale: Locale;
  items: QueueItem[];
  readOnly: boolean;
  onResolve: (item: QueueItem, action: ModerationAction, reason: string | null) => Promise<void>;
}) {
  const t = messages[locale].admin;
  if (items.length === 0) return <p className="empty">{t.empty}</p>;
  return (
    <ul className="admin-list">
      {items.map((item) => (
        <li key={`${item.target_type}:${item.target_id}`} className="panel admin-item">
          <div className="meta">
            <span className="pill">{t.types[item.target_type]}</span>
            <span className="pill">
              {item.source === "auto" ? t.sourceAuto : t.reports(item.report_count, item.reporter_count)}
            </span>
            {item.strikes > 0 && <span className="pill warn">{t.strikes(item.strikes)}</span>}
            <span className="hint">{formatDate(item.last_at, locale)}</span>
          </div>
          <TargetPreview locale={locale} target={item.target} />
          {item.reports.length > 0 && (
            <ul className="admin-reasons">
              {item.reports.map((r, i) => <li key={i}>„{r.reason}“</li>)}
            </ul>
          )}
          {item.actions.length > 0 && (
            <details>
              <summary>{t.history}</summary>
              <ul className="admin-reasons">
                {item.actions.map((a, i) => (
                  <li key={i}>{t.decision(t.actions[a.action] ?? a.action, a.reason)}</li>
                ))}
              </ul>
            </details>
          )}
          {!readOnly && <Decide locale={locale} item={item} onResolve={onResolve} />}
        </li>
      ))}
    </ul>
  );
}

function Decide({
  locale,
  item,
  onResolve,
}: {
  locale: Locale;
  item: QueueItem;
  onResolve: (item: QueueItem, action: ModerationAction, reason: string | null) => Promise<void>;
}) {
  const t = messages[locale].admin;
  const [reason, setReason] = useState("");
  const [busy, setBusy] = useState(false);
  const [hint, setHint] = useState<string | null>(null);
  return (
    <div className="admin-decide">
      <label>
        {t.reasonLabel}
        <input value={reason} maxLength={1000} placeholder={t.reasonPlaceholder} onChange={(e) => setReason(e.target.value)} />
      </label>
      {hint && <p className="admin-error" role="alert">{hint}</p>}
      <div className="actions">
        {allowedActions(item.target_type).map((action) => (
          <button
            key={action}
            type="button"
            disabled={busy}
            className={action === "dismiss" ? "btn btn-ghost" : action === "hide" ? "btn" : "btn btn-danger"}
            onClick={async () => {
              const text = reason.trim();
              if (needsReason(action) && text.length < 3) {
                setHint(t.reasonRequired);
                return;
              }
              if ((action === "delete" || action === "ban") && !window.confirm(t.confirm(t.actions[action]))) return;
              setHint(null);
              setBusy(true);
              await onResolve(item, action, needsReason(action) ? text : null);
              setBusy(false);
            }}
          >
            {action === "dismiss" && item.source === "auto" ? t.approve : t.actions[action]}
          </button>
        ))}
      </div>
    </div>
  );
}

export function AppealList({
  locale,
  appeals,
  onDecide,
}: {
  locale: Locale;
  appeals: Appeal[];
  onDecide: (appeal: Appeal, revert: boolean, note: string | null) => Promise<void>;
}) {
  const t = messages[locale].admin;
  const [notes, setNotes] = useState<Record<string, string>>({});
  if (appeals.length === 0) return <p className="empty">{t.empty}</p>;
  return (
    <ul className="admin-list">
      {appeals.map((a) => (
        <li key={a.id} className="panel admin-item">
          <div className="meta">
            <span className="pill">{t.types[a.target_type]}</span>
            <span className="hint">{formatDate(a.appealed_at, locale)}</span>
          </div>
          <p>{t.decision(t.actions[a.action] ?? a.action, a.reason)}</p>
          <TargetPreview locale={locale} target={a.target ?? { text: a.preview }} />
          <blockquote className="admin-appeal">
            <strong>{t.appealBy}:</strong> {a.appeal_text}
          </blockquote>
          <label>
            {t.noteLabel}
            <input
              value={notes[a.id] ?? ""}
              maxLength={1000}
              onChange={(e) => setNotes({ ...notes, [a.id]: e.target.value })}
            />
          </label>
          <div className="actions">
            <button className="btn" type="button" onClick={() => void onDecide(a, true, notes[a.id]?.trim() || null)}>
              {t.revert}
            </button>
            <button
              className="btn btn-ghost"
              type="button"
              onClick={() => void onDecide(a, false, notes[a.id]?.trim() || null)}
            >
              {t.uphold}
            </button>
          </div>
        </li>
      ))}
    </ul>
  );
}
