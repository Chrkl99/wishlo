// Stripe-Anbindung ohne SDK (fetch, Formular-Kodierung) plus Mock ohne Schlüssel.
// Modell: Plattform nimmt Zahlungen über Checkout an ("separate charges and
// transfers"), überweist den Topf per Transfer an das Express-Konto des
// Organisators und erstattet per Refund. Die App hält nie selbst Geld.

export type CheckoutMethod = "card" | "sepa_debit";

export interface CheckoutInput {
  paymentId: string;
  groupId: string;
  amountCents: number;
  feeCents: number;
  currency: string;
  method: CheckoutMethod;
  title: string;
  feeLabel: string;
  email: string | null;
  successUrl: string;
  cancelUrl: string;
  expiresAt: number; // Unix-Sekunden
}

export interface StripeApi {
  readonly mode: "live" | "mock";
  createCheckoutSession(input: CheckoutInput): Promise<{ id: string; url: string }>;
  createRefund(input: { paymentIntent: string; amountCents: number; idempotencyKey: string }): Promise<
    { id: string; status: "pending" | "succeeded" | "failed" }
  >;
  createTransfer(input: {
    amountCents: number;
    currency: string;
    destination: string;
    groupId: string;
    idempotencyKey: string;
    /** Standard: { group_id } */
    metadata?: Record<string, string>;
  }): Promise<{ id: string }>;
  createExpressAccount(input: { email: string | null; country: string; accountId: string }): Promise<{ id: string }>;
  /** Link zur Identitätsprüfung (KYC) bei Stripe; null, wenn nichts zu tun ist. */
  createAccountLink(input: { account: string; refreshUrl: string; returnUrl: string }): Promise<string | null>;
}

export class StripeHttpError extends Error {
  constructor(readonly status: number, readonly code: string | null, message: string) {
    super(message);
  }
}

/** Verschachtelte Parameter wie Stripe sie erwartet: a[b][0][c]=… */
export function formEncode(params: Record<string, unknown>, prefix = ""): string[] {
  const out: string[] = [];
  for (const [k, v] of Object.entries(params)) {
    if (v === undefined || v === null) continue;
    const key = prefix ? `${prefix}[${k}]` : k;
    if (Array.isArray(v)) {
      v.forEach((item, i) => {
        if (item !== null && typeof item === "object") {
          out.push(...formEncode(item as Record<string, unknown>, `${key}[${i}]`));
        } else out.push(`${encodeURIComponent(`${key}[${i}]`)}=${encodeURIComponent(String(item))}`);
      });
    } else if (typeof v === "object") {
      out.push(...formEncode(v as Record<string, unknown>, key));
    } else {
      out.push(`${encodeURIComponent(key)}=${encodeURIComponent(String(v))}`);
    }
  }
  return out;
}

export function checkoutParams(input: CheckoutInput): Record<string, unknown> {
  const currency = input.currency.toLowerCase();
  return {
    mode: "payment",
    payment_method_types: [input.method],
    line_items: [
      { quantity: 1, price_data: { currency, unit_amount: input.amountCents, product_data: { name: input.title } } },
      { quantity: 1, price_data: { currency, unit_amount: input.feeCents, product_data: { name: input.feeLabel } } },
    ],
    customer_email: input.email ?? undefined,
    client_reference_id: input.paymentId,
    metadata: { payment_id: input.paymentId, group_id: input.groupId },
    payment_intent_data: {
      metadata: { payment_id: input.paymentId, group_id: input.groupId },
      transfer_group: input.groupId,
    },
    success_url: input.successUrl,
    cancel_url: input.cancelUrl,
    expires_at: input.expiresAt,
  };
}

export class HttpStripe implements StripeApi {
  readonly mode = "live" as const;
  constructor(
    private readonly secretKey: string,
    private readonly fetchFn: typeof fetch = fetch,
    private readonly base = "https://api.stripe.com/v1",
  ) {}

  private async post<T>(path: string, params: Record<string, unknown>, idempotencyKey?: string): Promise<T> {
    const headers: Record<string, string> = {
      Authorization: `Bearer ${this.secretKey}`,
      "Content-Type": "application/x-www-form-urlencoded",
    };
    if (idempotencyKey) headers["Idempotency-Key"] = idempotencyKey;
    const res = await this.fetchFn(`${this.base}${path}`, {
      method: "POST",
      headers,
      body: formEncode(params).join("&"),
    });
    const body = await res.json().catch(() => ({}));
    if (!res.ok) {
      throw new StripeHttpError(res.status, body?.error?.code ?? null, body?.error?.message ?? `stripe ${res.status}`);
    }
    return body as T;
  }

  createCheckoutSession(input: CheckoutInput) {
    return this.post<{ id: string; url: string }>(
      "/checkout/sessions",
      checkoutParams(input),
      `checkout-${input.paymentId}`,
    );
  }

  async createRefund(input: { paymentIntent: string; amountCents: number; idempotencyKey: string }) {
    const r = await this.post<{ id: string; status: string }>(
      "/refunds",
      { payment_intent: input.paymentIntent, amount: input.amountCents },
      input.idempotencyKey,
    );
    const status = r.status === "succeeded"
      ? "succeeded"
      : r.status === "failed" || r.status === "canceled"
      ? "failed"
      : "pending";
    return { id: r.id, status } as const;
  }

  createTransfer(input: Parameters<StripeApi["createTransfer"]>[0]) {
    return this.post<{ id: string }>(
      "/transfers",
      {
        amount: input.amountCents,
        currency: input.currency.toLowerCase(),
        destination: input.destination,
        transfer_group: input.groupId,
        metadata: input.metadata ?? { group_id: input.groupId },
      },
      input.idempotencyKey,
    );
  }

  createExpressAccount(input: { email: string | null; country: string; accountId: string }) {
    return this.post<{ id: string }>(
      "/accounts",
      {
        type: "express",
        country: input.country,
        email: input.email ?? undefined,
        capabilities: { transfers: { requested: true } },
        business_type: "individual",
        metadata: { account_id: input.accountId },
      },
      `account-${input.accountId}`,
    );
  }

  async createAccountLink(input: { account: string; refreshUrl: string; returnUrl: string }) {
    const r = await this.post<{ url: string }>("/account_links", {
      account: input.account,
      refresh_url: input.refreshUrl,
      return_url: input.returnUrl,
      type: "account_onboarding",
    });
    return r.url;
  }
}

/**
 * Verhält sich wie Stripe, ohne Geld zu bewegen: Checkout führt auf eine
 * Testseite der Web-Ansicht (/pay/mock/<session>), Refunds und Transfers
 * gelingen sofort, die Identitätsprüfung gilt als bestanden.
 */
export class MockStripe implements StripeApi {
  readonly mode = "mock" as const;
  constructor(
    private readonly webBase: string,
    private readonly newId = () => crypto.randomUUID().replaceAll("-", ""),
  ) {}

  createCheckoutSession(input: CheckoutInput) {
    const id = `cs_mock_${this.newId()}`;
    const q = new URLSearchParams({
      amount: String(input.amountCents),
      fee: String(input.feeCents),
      currency: input.currency,
      method: input.method,
      title: input.title,
      success: input.successUrl,
      cancel: input.cancelUrl,
    });
    return Promise.resolve({ id, url: `${this.webBase.replace(/\/+$/, "")}/pay/mock/${id}?${q}` });
  }

  createRefund(input: Parameters<StripeApi["createRefund"]>[0]) {
    return Promise.resolve({ id: `re_mock_${input.idempotencyKey}`, status: "succeeded" as const });
  }

  createTransfer(input: Parameters<StripeApi["createTransfer"]>[0]) {
    return Promise.resolve({ id: `tr_mock_${input.idempotencyKey}` });
  }

  createExpressAccount(input: Parameters<StripeApi["createExpressAccount"]>[0]) {
    return Promise.resolve({ id: `acct_mock_${input.accountId.replaceAll("-", "").slice(0, 16)}` });
  }

  createAccountLink(_input: Parameters<StripeApi["createAccountLink"]>[0]): Promise<string | null> {
    return Promise.resolve(null);
  }
}

export function stripeFromEnv(): StripeApi {
  const key = Deno.env.get("STRIPE_SECRET_KEY");
  if (key) return new HttpStripe(key);
  return new MockStripe(Deno.env.get("PUBLIC_WEB_URL") ?? "http://localhost:3000");
}

// ---------------------------------------------------------------------------
// Webhook-Signatur: Header `Stripe-Signature: t=<unix>,v1=<hex>[,v1=…]`,
// HMAC-SHA256(secret, `${t}.${body}`), Toleranz 5 Minuten.
// ---------------------------------------------------------------------------
export const STRIPE_SIGNATURE_TOLERANCE_SECONDS = 300;
const encoder = new TextEncoder();

async function hmacHex(secret: string, payload: string): Promise<string> {
  const key = await crypto.subtle.importKey("raw", encoder.encode(secret), { name: "HMAC", hash: "SHA-256" }, false, [
    "sign",
  ]);
  const sig = await crypto.subtle.sign("HMAC", key, encoder.encode(payload));
  return [...new Uint8Array(sig)].map((b) => b.toString(16).padStart(2, "0")).join("");
}

function safeEqual(a: string, b: string): boolean {
  if (a.length !== b.length) return false;
  let d = 0;
  for (let i = 0; i < a.length; i++) d |= a.charCodeAt(i) ^ b.charCodeAt(i);
  return d === 0;
}

export async function verifyStripeSignature(
  header: string | null,
  body: string,
  secret: string,
  nowSeconds = Math.floor(Date.now() / 1000),
): Promise<boolean> {
  if (!header || !secret) return false;
  let t = NaN;
  const signatures: string[] = [];
  for (const part of header.split(",")) {
    const i = part.indexOf("=");
    const k = part.slice(0, i).trim();
    const v = part.slice(i + 1).trim();
    if (k === "t") t = Number(v);
    if (k === "v1") signatures.push(v);
  }
  if (!Number.isFinite(t) || signatures.length === 0) return false;
  if (Math.abs(nowSeconds - t) > STRIPE_SIGNATURE_TOLERANCE_SECONDS) return false;
  const expected = await hmacHex(secret, `${t}.${body}`);
  return signatures.some((s) => safeEqual(expected, s));
}

export async function signStripePayload(body: string, secret: string, t: number): Promise<string> {
  return `t=${t},v1=${await hmacHex(secret, `${t}.${body}`)}`;
}
