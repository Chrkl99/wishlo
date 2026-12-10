import { headers } from "next/headers";
import { messages, pickLocale } from "@/lib/i18n";

/** Rückkehr aus der Stripe-Einrichtung des Auszahlungskontos. */
export default async function ConnectDonePage() {
  const t = messages[pickLocale((await headers()).get("accept-language"))].connect;
  return (
    <section className="notice">
      <h1>{t.doneTitle}</h1>
      <p>{t.doneBody}</p>
      <a className="btn" href="wishlo://app/groups">
        {t.back}
      </a>
    </section>
  );
}
