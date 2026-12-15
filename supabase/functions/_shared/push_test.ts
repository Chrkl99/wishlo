import { assert, assertEquals, assertStringIncludes } from "jsr:@std/assert@1";
import {
  classifyFcmError,
  fcmPayload,
  FcmPushSender,
  MockPushSender,
  type PushMessage,
  type PushSender,
  type SendResult,
  signJwt,
} from "./fcm.ts";
import { dispatchPushes, type PushJob, renderPush } from "./push.ts";

function job(kind: string, data: Record<string, unknown>, locale = "de"): PushJob {
  return { id: "j1", kind, data, locale, tokens: ["t1"] };
}

Deno.test("Einzelchat: Name als Titel, Text als Inhalt, Ziel ist der Chat", () => {
  const m = renderPush(job("chat_message", {
    conversation_id: "c1",
    conversation_type: "direct",
    title: "Carla",
    sender: "Carla",
    message_type: "text",
    preview: "Hast du Zeit?",
  }));
  assertEquals(m.title, "Carla");
  assertEquals(m.body, "Hast du Zeit?");
  assertEquals(m.data, { kind: "chat_message", conversation_id: "c1", route: "/chats/c1" });
  assertEquals(m.thread, "chat:c1");
});

Deno.test("Gruppenchat: Absender vor dem Text; Bild ohne Text bekommt Platzhalter", () => {
  const m = renderPush(job("chat_message", {
    conversation_id: "c2",
    conversation_type: "group",
    title: "Wichteln",
    sender: "David",
    message_type: "image",
    preview: "",
  }));
  assertEquals(m.title, "Wichteln");
  assertEquals(m.body, "David: 📷 Foto");
});

Deno.test("Anfrage und Englisch", () => {
  const m = renderPush(job("chat_request", {
    conversation_id: "c3",
    conversation_type: "direct",
    sender: "Eva",
    message_type: "text",
    preview: "Hi",
  }, "en"));
  assertEquals(m.title, "Eva wants to message you");
  assertEquals(m.body, "Hi");
});

Deno.test("Gruppenhinweise mit Betrag und Ziel Gruppe", () => {
  const m = renderPush(job("group_deadline", { group_id: "g1", title: "Espresso", share_cents: 6120 }));
  assertEquals(m.title, "Geschenkgruppe");
  assertStringIncludes(m.body, "„Espresso“");
  assertStringIncludes(m.body, "61,20");
  assertEquals(m.data.route, "/groups/g1");
  const invite = renderPush(job("group_invite", { group_id: "g1", title: "Espresso", by: "Carla" }, "en"));
  assertEquals(invite.body, "Carla invited you to “Espresso”");
  assertEquals(renderPush(job("unknown", {})).body, "Es gibt Neuigkeiten");
});

Deno.test("FCM-Fehler: abgemeldete Geräte entfernen, sonst später erneut", () => {
  assertEquals(classifyFcmError(404, '{"error":{"status":"NOT_FOUND"}}'), "invalid_token");
  assertEquals(classifyFcmError(400, '{"details":[{"errorCode":"UNREGISTERED"}]}'), "invalid_token");
  assertEquals(classifyFcmError(400, "The registration token is not a valid FCM registration token"), "invalid_token");
  assertEquals(classifyFcmError(503, "UNAVAILABLE"), "retry");
  assertEquals(classifyFcmError(429, "QUOTA_EXCEEDED"), "retry");
});

Deno.test("FCM-Nachricht gruppiert pro Chat und enthält nur Strings", () => {
  const p = fcmPayload("tok", { title: "T", body: "B", data: { a: "1" }, thread: "chat:c1" });
  assertEquals(p.apns.payload.aps["thread-id"], "chat:c1");
  assertEquals(p.android.notification.tag, "chat:c1");
  assert(Object.values(p.data).every((v) => typeof v === "string"));
});

Deno.test("FCM: holt OAuth-Token einmal und sendet an HTTP v1", async () => {
  const { privateKey } = await crypto.subtle.generateKey(
    { name: "RSASSA-PKCS1-v1_5", modulusLength: 2048, publicExponent: new Uint8Array([1, 0, 1]), hash: "SHA-256" },
    true,
    ["sign", "verify"],
  );
  const pkcs8 = new Uint8Array(await crypto.subtle.exportKey("pkcs8", privateKey));
  const pem = `-----BEGIN PRIVATE KEY-----\n${btoa(String.fromCharCode(...pkcs8))}\n-----END PRIVATE KEY-----\n`;
  const account = { project_id: "wishlo-test", client_email: "push@wishlo-test.iam", private_key: pem };

  const jwt = await signJwt(account, "https://oauth2.googleapis.com/token", 1000);
  const claims = JSON.parse(atob(jwt.split(".")[1].replace(/-/g, "+").replace(/_/g, "/")));
  assertEquals(claims.iss, "push@wishlo-test.iam");
  assertEquals(claims.scope, "https://www.googleapis.com/auth/firebase.messaging");

  const calls: string[] = [];
  const fakeFetch = (input: string | URL | Request, init?: RequestInit) => {
    const url = String(input);
    calls.push(url);
    if (url.includes("oauth2")) {
      return Promise.resolve(Response.json({ access_token: "at", expires_in: 3600 }));
    }
    assertEquals((init?.headers as Record<string, string>).Authorization, "Bearer at");
    const token = JSON.parse(String(init?.body)).message.token;
    return Promise.resolve(
      token === "gone"
        ? new Response('{"error":{"details":[{"errorCode":"UNREGISTERED"}]}}', { status: 404 })
        : Response.json({ name: "projects/wishlo-test/messages/1" }),
    );
  };
  const fcm = new FcmPushSender(account, fakeFetch as typeof fetch, () => 1_000_000);
  const msg: PushMessage = { title: "T", body: "B", data: {} };
  assertEquals(await fcm.send("ok", msg), "ok");
  assertEquals(await fcm.send("gone", msg), "invalid_token");
  assertEquals(calls.filter((c) => c.includes("oauth2")).length, 1);
  assertEquals(calls[1], "https://fcm.googleapis.com/v1/projects/wishlo-test/messages:send");
});

class ScriptedSender implements PushSender {
  readonly name = "scripted";
  constructor(private readonly results: Record<string, SendResult | "throw">) {}
  send(token: string): Promise<SendResult> {
    const r = this.results[token];
    if (r === "throw") return Promise.reject(new Error("network"));
    return Promise.resolve(r ?? "ok");
  }
}

Deno.test("Auslieferung: erledigt, ungültige Geräte melden, Fehler erneut", async () => {
  const completed: { id: string; ok: boolean; error: string | null; invalid: string[] }[] = [];
  const store = {
    claim: () =>
      Promise.resolve([
        { id: "a", kind: "chat_message", data: {}, locale: "de", tokens: ["good", "gone"] },
        { id: "b", kind: "group_funded", data: {}, locale: "de", tokens: ["gone"] },
        { id: "c", kind: "group_funded", data: {}, locale: "de", tokens: ["down"] },
        { id: "d", kind: "group_funded", data: {}, locale: "de", tokens: [] },
      ]),
    complete: (id: string, ok: boolean, error: string | null, invalid: string[]) => {
      completed.push({ id, ok, error, invalid });
      return Promise.resolve();
    },
  };
  const summary = await dispatchPushes(store, new ScriptedSender({ gone: "invalid_token", down: "throw" }));
  assertEquals(summary, { jobs: 4, sent: 3, failed: 1, invalid_tokens: 2 });
  assertEquals(completed[0], { id: "a", ok: true, error: null, invalid: ["gone"] });
  assertEquals(completed[1], { id: "b", ok: true, error: null, invalid: ["gone"] });
  assertEquals(completed[2], { id: "c", ok: false, error: "network", invalid: [] });
  assertEquals(completed[3].ok, true);
});

Deno.test("Mock merkt sich gesendete Pushes", async () => {
  const mock = new MockPushSender();
  assertEquals(await mock.send("token-123456", { title: "T", body: "B", data: {} }), "ok");
  assertEquals(mock.sent.length, 1);
});

Deno.test("Moderation: Begründung im Text, Ziel ist der Verlauf in den Einstellungen", () => {
  const m = renderPush(job("moderation", { action_id: "a1", reason: "Spam" }));
  assertEquals(m.title, "Hinweis zu deinem Inhalt");
  assertStringIncludes(m.body, "Spam");
  assertEquals(m.data, { kind: "moderation", action_id: "a1", route: "/settings/moderation" });
  const e = renderPush(job("appeal_decided", { action_id: "a1", reverted: true }, "en"));
  assertEquals(e.body, "Your appeal was successful");
});

Deno.test("Meldung entschieden: Rückmeldung an die meldende Person (DSA)", () => {
  const m = renderPush(job("report_decided", { report_id: "r1", status: "rejected", target_type: "video" }));
  assertEquals(m.title, "Deine Meldung wurde geprüft");
  assertStringIncludes(m.body, "keinen Verstoß");
  assertEquals(m.data, { kind: "report_decided", report_id: "r1", route: "/settings/reports" });
  assertStringIncludes(renderPush(job("report_decided", { status: "resolved" }, "en")).body, "took action");
});
