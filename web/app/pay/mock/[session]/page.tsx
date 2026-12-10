import { headers } from "next/headers";
import { notFound } from "next/navigation";
import { MockCheckout } from "@/components/MockCheckout";
import { configFromEnv } from "@/lib/api";
import { pickLocale } from "@/lib/i18n";

export const dynamic = "force-dynamic";

type Props = {
  params: Promise<{ session: string }>;
  searchParams: Promise<Record<string, string | string[] | undefined>>;
};

const one = (v: string | string[] | undefined) => (typeof v === "string" ? v : null);
const cents = (v: string | null) => (v && /^\d{1,7}$/.test(v) ? Number(v) : 0);

/**
 * Test-Bezahlseite (nur ohne Stripe-Schlüssel). In Produktion abgeschaltet:
 * dort antwortet die Edge Function ohnehin mit 404.
 */
export default async function MockPayPage({ params, searchParams }: Props) {
  if (process.env.NEXT_PUBLIC_ENABLE_MOCK_PAY !== "1") notFound();
  const { session } = await params;
  if (!/^cs_mock_[a-z0-9]{8,64}$/.test(session)) notFound();
  const q = await searchParams;
  const locale = pickLocale((await headers()).get("accept-language"));
  const config = configFromEnv();
  const currency = one(q.currency)?.toUpperCase();
  return (
    <MockCheckout
      session={session}
      title={(one(q.title) ?? "").slice(0, 120)}
      amountCents={cents(one(q.amount))}
      feeCents={cents(one(q.fee))}
      currency={currency && /^[A-Z]{3}$/.test(currency) ? currency : "EUR"}
      success={one(q.success)}
      cancel={one(q.cancel)}
      locale={locale}
      api={{ url: config.url, anonKey: config.anonKey }}
    />
  );
}
