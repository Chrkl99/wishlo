import type { Metadata } from "next";
import { headers } from "next/headers";
import { analyticsFromEnv, captureLinkView } from "@/lib/analytics";
import { notFound } from "next/navigation";
import { cache } from "react";
import { SharedListView } from "@/components/SharedListView";
import { appLinks, configFromEnv, getSharedPreview } from "@/lib/api";
import { messages, pickLocale } from "@/lib/i18n";

export const dynamic = "force-dynamic";

type Params = { params: Promise<{ token: string }> };

// cache: Metadaten und Seite teilen sich eine Abfrage (der Aufruf zählt als Ansicht).
const load = cache(async (token: string) => {
  try {
    return await getSharedPreview(configFromEnv(), token);
  } catch {
    return null;
  }
});

export async function generateMetadata({ params }: Params): Promise<Metadata> {
  const { token } = await params;
  const t = messages[pickLocale((await headers()).get("accept-language"))];
  const list = await load(token);
  const links = appLinks(token);
  return {
    title: list ? `${t.metaTitle(list.profile.name)} · Wishlo` : t.notFoundTitle,
    robots: { index: false, follow: false },
    // iOS-Safari zeigt oben „In App öffnen“ bzw. „Laden“, sobald die App-ID gesetzt ist
    itunes: links.iosAppId && list ? { appId: links.iosAppId, appArgument: links.open } : undefined,
  };
}

export default async function SharedListPage({ params }: Params) {
  const { token } = await params;
  const locale = pickLocale((await headers()).get("accept-language"));
  const list = await load(token);
  if (!list) notFound();
  void captureLinkView(analyticsFromEnv(), "wishlist", token);
  return <SharedListView list={list} links={appLinks(token)} locale={locale} today={new Date().toISOString()} />;
}
