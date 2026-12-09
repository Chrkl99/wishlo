import type { Metadata } from "next";
import { headers } from "next/headers";
import { notFound } from "next/navigation";
import { cache } from "react";
import { SharedListView } from "@/components/SharedListView";
import { configFromEnv, getSharedList } from "@/lib/api";
import { messages, pickLocale } from "@/lib/i18n";

export const dynamic = "force-dynamic";

type Params = { params: Promise<{ token: string }> };

// cache: Metadaten und Seite teilen sich eine Abfrage (der Aufruf zählt als Ansicht).
const load = cache(async (token: string) => {
  try {
    return await getSharedList(configFromEnv(), token);
  } catch {
    return null;
  }
});

export async function generateMetadata({ params }: Params): Promise<Metadata> {
  const { token } = await params;
  const t = messages[pickLocale((await headers()).get("accept-language"))];
  const list = await load(token);
  return {
    title: list ? `${t.metaTitle(list.profile.name)} · Wishlo` : t.notFoundTitle,
    robots: { index: false, follow: false },
  };
}

export default async function SharedListPage({ params }: Params) {
  const { token } = await params;
  const locale = pickLocale((await headers()).get("accept-language"));
  const list = await load(token);
  if (!list) notFound();
  const { url, anonKey } = configFromEnv();
  return <SharedListView list={list} token={token} locale={locale} api={{ url, anonKey }} today={new Date().toISOString()} />;
}
