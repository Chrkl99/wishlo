import type { Metadata } from "next";
import { headers } from "next/headers";
import { messages, pickLocale } from "@/lib/i18n";

type Props = { params: Promise<{ token: string }> };

export const metadata: Metadata = { robots: { index: false, follow: false } };

/** Einladung zum Mitpflegen eines Profils: nur in der App einlösbar. */
export default async function ManageInvitePage({ params }: Props) {
  const { token } = await params;
  const t = messages[pickLocale((await headers()).get("accept-language"))].manage;
  return (
    <section className="notice" data-testid="manage-invite">
      <h1>{t.title}</h1>
      <p>{t.body}</p>
      <a className="btn" href={`wishlo://app/m/${encodeURIComponent(token)}`} data-testid="open-app">
        {t.open}
      </a>
    </section>
  );
}
