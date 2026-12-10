"use client";

import { useState } from "react";
import { formatCents } from "@/lib/format";
import { completeMockCheckout, type MockOutcome, safeReturnUrl } from "@/lib/groups";
import { type Locale, messages } from "@/lib/i18n";

interface Props {
  session: string;
  title: string;
  amountCents: number;
  feeCents: number;
  currency: string;
  success: string | null;
  cancel: string | null;
  locale: Locale;
  api: { url: string; anonKey: string };
}

/** Ersatz für Stripe Checkout, solange kein Schlüssel eingerichtet ist. */
export function MockCheckout(p: Props) {
  const t = messages[p.locale];
  const eur = (c: number) => formatCents(c, p.currency, p.locale);
  const [state, setState] = useState<"idle" | "busy" | "done" | "error">("idle");

  async function finish(outcome: MockOutcome) {
    setState("busy");
    try {
      await completeMockCheckout(p.api, p.session, outcome);
      setState("done");
      const target = safeReturnUrl(outcome === "expired" ? p.cancel : p.success, window.location.origin);
      if (target) window.location.assign(target);
    } catch {
      setState("error");
    }
  }

  return (
    <section className="panel mock" data-testid="mock-checkout">
      <p className="pill">{t.mock.title}</p>
      <h1>{p.title}</h1>
      <dl className="breakdown">
        <dt>{t.group.share}</dt>
        <dd>{eur(p.amountCents)}</dd>
        <dt>{t.group.fee}</dt>
        <dd>{eur(p.feeCents)}</dd>
        <dt className="total">{t.group.total}</dt>
        <dd className="total" data-testid="mock-total">
          {eur(p.amountCents + p.feeCents)}
        </dd>
      </dl>
      <p className="hint">{t.mock.hint}</p>
      {state === "done" ? (
        <p className="ok">{t.mock.done}</p>
      ) : (
        <div className="actions">
          <button className="btn" disabled={state === "busy"} onClick={() => finish("paid")} data-testid="mock-paid">
            {t.mock.paid}
          </button>
          <button
            className="btn btn-ghost"
            disabled={state === "busy"}
            onClick={() => finish("processing")}
            data-testid="mock-processing"
          >
            {t.mock.processing}
          </button>
          <button
            className="btn btn-ghost"
            disabled={state === "busy"}
            onClick={() => finish("expired")}
            data-testid="mock-cancel"
          >
            {t.mock.cancel}
          </button>
        </div>
      )}
      {state === "error" && (
        <p className="banner error" role="alert">
          {t.group.errors.generic}
        </p>
      )}
    </section>
  );
}
