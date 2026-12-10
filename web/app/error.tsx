"use client";

import { useEffect } from "react";
import { messages, pickLocale } from "@/lib/i18n";
import { reportError } from "@/lib/sentry";

/** Fehler im Browser: melden und ruhig anzeigen. */
export default function ErrorPage({ error, reset }: { error: Error; reset: () => void }) {
  useEffect(() => {
    void reportError(error, { side: "client" });
  }, [error]);
  const t = messages[pickLocale(typeof navigator === "undefined" ? null : navigator.language)].admin;
  return (
    <section className="notice">
      <p>{t.failed}</p>
      <button className="btn" type="button" onClick={reset}>
        {t.reload}
      </button>
    </section>
  );
}
