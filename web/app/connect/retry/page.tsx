import { headers } from "next/headers";
import { messages, pickLocale } from "@/lib/i18n";

/** Rückkehr aus der Stripe-Einrichtung des Auszahlungskontos. */
export default async function ConnectRetryPage() {
  const t = messages[pickLocale((await headers()).get("accept-language"))].connect;
  return (
    <section className="notice">
      <h1>{t.retryTitle}</h1>
      <p>{t.retryBody}</p>
      <a className="btn" href="wishlo://app/groups">
        {t.back}
      </a>
    </section>
  );
}
