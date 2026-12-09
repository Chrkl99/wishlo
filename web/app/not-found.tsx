import { headers } from "next/headers";
import { messages, pickLocale } from "@/lib/i18n";

export default async function NotFound() {
  const t = messages[pickLocale((await headers()).get("accept-language"))];
  return (
    <section className="notice" data-testid="not-found">
      <h1>{t.notFoundTitle}</h1>
      <p>{t.notFoundBody}</p>
    </section>
  );
}
