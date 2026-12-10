import type { Metadata } from "next";
import { headers } from "next/headers";
import { AdminClient } from "@/components/AdminClient";
import { configFromEnv } from "@/lib/api";
import { messages, pickLocale } from "@/lib/i18n";

export const dynamic = "force-dynamic";

export async function generateMetadata(): Promise<Metadata> {
  const t = messages[pickLocale((await headers()).get("accept-language"))].admin;
  return { title: `${t.title} · Wishlo`, robots: { index: false, follow: false } };
}

/** Melde-Warteschlange. Zugriff entscheidet die Datenbank (accounts.is_admin). */
export default async function AdminPage() {
  const locale = pickLocale((await headers()).get("accept-language"));
  const { url, anonKey } = configFromEnv();
  return <AdminClient locale={locale} api={{ url, anonKey }} />;
}
