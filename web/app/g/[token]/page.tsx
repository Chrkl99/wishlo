import type { Metadata } from "next";
import { headers } from "next/headers";
import { analyticsFromEnv, captureLinkView } from "@/lib/analytics";
import { notFound } from "next/navigation";
import { cache } from "react";
import { GroupInviteClient } from "@/components/GroupInviteClient";
import { configFromEnv } from "@/lib/api";
import { getGroupInvite } from "@/lib/groups";
import { messages, pickLocale } from "@/lib/i18n";

export const dynamic = "force-dynamic";

type Props = {
  params: Promise<{ token: string }>;
  searchParams: Promise<Record<string, string | string[] | undefined>>;
};

const load = cache(async (token: string) => {
  try {
    return await getGroupInvite(configFromEnv(), token);
  } catch {
    return null;
  }
});

export async function generateMetadata({ params }: Props): Promise<Metadata> {
  const { token } = await params;
  const t = messages[pickLocale((await headers()).get("accept-language"))].group;
  const invite = await load(token);
  return {
    title: invite ? `${t.metaTitle(invite.recipient.name)} · Wishlo` : t.notFoundTitle,
    robots: { index: false, follow: false },
  };
}

export default async function GroupInvitePage({ params, searchParams }: Props) {
  const { token } = await params;
  const query = await searchParams;
  const locale = pickLocale((await headers()).get("accept-language"));
  const invite = await load(token);
  if (!invite) notFound();
  void captureLinkView(analyticsFromEnv(), "gift_group", token);
  const config = configFromEnv();
  return (
    <GroupInviteClient
      token={token}
      initial={invite}
      locale={locale}
      now={new Date().toISOString()}
      returned={query.paid === "1" ? "paid" : query.cancelled === "1" ? "cancelled" : null}
      openInApp={`wishlo://app/g/${encodeURIComponent(token)}`}
      api={{ url: config.url, anonKey: config.anonKey }}
    />
  );
}
