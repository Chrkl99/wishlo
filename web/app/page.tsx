import { headers } from "next/headers";
import { messages, pickLocale } from "@/lib/i18n";

// Startseite: Diese Web-Ansicht zeigt nur geteilte Listen (/l/<token>).
export default async function Home() {
  const t = messages[pickLocale((await headers()).get("accept-language"))];
  return (
    <section className="notice">
      <h1>{t.notFoundTitle}</h1>
      <p>{t.notFoundBody}</p>
    </section>
  );
}
