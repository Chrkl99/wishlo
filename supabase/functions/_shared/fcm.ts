// Firebase Cloud Messaging (HTTP v1). Ohne FCM_SERVICE_ACCOUNT_JSON läuft ein
// Mock, der nur protokolliert (siehe docs/TODO-keys.md).

export interface PushMessage {
  title: string;
  body: string;
  /** Wird in der App für die Navigation beim Antippen gelesen. Nur Strings. */
  data: Record<string, string>;
  /** Benachrichtigungen desselben Chats ersetzen/gruppieren sich. */
  thread?: string;
}

export type SendResult = "ok" | "invalid_token" | "retry";

export interface PushSender {
  readonly name: string;
  send(token: string, message: PushMessage): Promise<SendResult>;
}

export interface ServiceAccount {
  project_id: string;
  client_email: string;
  private_key: string;
  token_uri?: string;
}

export class MockPushSender implements PushSender {
  readonly name = "mock";
  readonly sent: { token: string; message: PushMessage }[] = [];

  send(token: string, message: PushMessage): Promise<SendResult> {
    this.sent.push({ token, message });
    console.log(`[push mock] ${token.slice(0, 8)}… ${message.title}: ${message.body}`);
    return Promise.resolve("ok");
  }
}

type Fetch = typeof fetch;

export class FcmPushSender implements PushSender {
  readonly name = "fcm";
  private accessToken: { value: string; expires: number } | null = null;

  constructor(
    private readonly account: ServiceAccount,
    private readonly fetcher: Fetch = fetch,
    private readonly now: () => number = Date.now,
  ) {}

  async send(token: string, message: PushMessage): Promise<SendResult> {
    const access = await this.token();
    const res = await this.fetcher(
      `https://fcm.googleapis.com/v1/projects/${this.account.project_id}/messages:send`,
      {
        method: "POST",
        headers: { Authorization: `Bearer ${access}`, "Content-Type": "application/json" },
        body: JSON.stringify({ message: fcmPayload(token, message) }),
      },
    );
    if (res.ok) {
      await res.body?.cancel();
      return "ok";
    }
    const text = await res.text();
    return classifyFcmError(res.status, text);
  }

  private async token(): Promise<string> {
    const nowSec = Math.floor(this.now() / 1000);
    if (this.accessToken && this.accessToken.expires - 60 > nowSec) return this.accessToken.value;
    const tokenUri = this.account.token_uri ?? "https://oauth2.googleapis.com/token";
    const assertion = await signJwt(this.account, tokenUri, nowSec);
    const res = await this.fetcher(tokenUri, {
      method: "POST",
      headers: { "Content-Type": "application/x-www-form-urlencoded" },
      body: new URLSearchParams({
        grant_type: "urn:ietf:params:oauth:grant-type:jwt-bearer",
        assertion,
      }),
    });
    if (!res.ok) throw new Error(`fcm oauth ${res.status}: ${await res.text()}`);
    const body = await res.json() as { access_token: string; expires_in: number };
    this.accessToken = { value: body.access_token, expires: nowSec + body.expires_in };
    return body.access_token;
  }
}

export function fcmPayload(token: string, m: PushMessage) {
  return {
    token,
    notification: { title: m.title, body: m.body },
    data: m.data,
    android: {
      priority: "high",
      notification: { channel_id: "wishlo_default", ...(m.thread ? { tag: m.thread } : {}) },
    },
    apns: {
      payload: { aps: { sound: "default", ...(m.thread ? { "thread-id": m.thread } : {}) } },
    },
  };
}

/** Abgemeldete oder kaputte Tokens entfernen; Serverfehler später erneut. */
export function classifyFcmError(status: number, body: string): SendResult {
  if (status === 404 || body.includes("UNREGISTERED")) return "invalid_token";
  if (status === 400 && body.includes("registration token")) return "invalid_token";
  if (status === 400 && body.includes("INVALID_ARGUMENT") && body.includes("token")) return "invalid_token";
  return "retry";
}

function b64url(data: Uint8Array | string): string {
  const bytes = typeof data === "string" ? new TextEncoder().encode(data) : data;
  let bin = "";
  for (const b of bytes) bin += String.fromCharCode(b);
  return btoa(bin).replace(/\+/g, "-").replace(/\//g, "_").replace(/=+$/, "");
}

export async function signJwt(account: ServiceAccount, audience: string, nowSec: number): Promise<string> {
  const header = b64url(JSON.stringify({ alg: "RS256", typ: "JWT" }));
  const claims = b64url(JSON.stringify({
    iss: account.client_email,
    scope: "https://www.googleapis.com/auth/firebase.messaging",
    aud: audience,
    iat: nowSec,
    exp: nowSec + 3600,
  }));
  const pem = account.private_key.replace(/-----[^-]+-----/g, "").replace(/\s+/g, "");
  const der = Uint8Array.from(atob(pem), (c) => c.charCodeAt(0));
  const key = await crypto.subtle.importKey(
    "pkcs8",
    der,
    { name: "RSASSA-PKCS1-v1_5", hash: "SHA-256" },
    false,
    ["sign"],
  );
  const input = `${header}.${claims}`;
  const sig = new Uint8Array(await crypto.subtle.sign("RSASSA-PKCS1-v1_5", key, new TextEncoder().encode(input)));
  return `${input}.${b64url(sig)}`;
}

export function pushSenderFromEnv(): PushSender {
  const raw = Deno.env.get("FCM_SERVICE_ACCOUNT_JSON");
  if (!raw) return new MockPushSender();
  return new FcmPushSender(JSON.parse(raw) as ServiceAccount);
}
