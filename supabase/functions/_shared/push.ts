// Push-Aufträge aus push_outbox in Texte übersetzen und ausliefern.
import type { PushMessage, PushSender } from "./fcm.ts";

export interface PushJob {
  id: string;
  kind: string;
  data: Record<string, unknown>;
  locale: string;
  tokens: string[];
}

type Locale = "de" | "en";

const texts = {
  de: {
    newMessage: "Neue Nachricht",
    request: (name: string) => `${name} möchte dir schreiben`,
    image: "📷 Foto",
    video: "🎬 Video",
    shared_video: "🎞️ Video aus dem Feed",
    shared_product: "🎁 Produkt",
    group: "Geschenkgruppe",
    group_invite: (by: string, t: string) => `${by} lädt dich zu „${t}“ ein`,
    group_funded: (t: string) => `Ziel erreicht: „${t}“ ist komplett`,
    group_organizer: (t: string) => `Du organisierst jetzt „${t}“`,
    group_nudge: (t: string, amount: string) => `Erinnerung: Dein Anteil für „${t}“${amount}`,
    group_reminder: (t: string, amount: string) => `Noch nicht eingezahlt für „${t}“${amount}`,
    group_deadline: (t: string, amount: string) => `Morgen endet „${t}“ – dein Anteil${amount}`,
    group_closed: (t: string) => `„${t}“ wurde beendet – das Geld kommt zurück`,
    group_completed: (t: string) => `„${t}“ ist gekauft – schau dir den Beleg an`,
    group_paid_out: (t: string) => `Für „${t}“ wurde ausgezahlt`,
    other: "Es gibt Neuigkeiten",
    moderationTitle: "Hinweis zu deinem Inhalt",
    moderation: (reason: string) => `Wir haben einen Inhalt von dir eingeschränkt: ${reason}`,
    appeal: (reverted: boolean) =>
      reverted ? "Dein Widerspruch war erfolgreich" : "Dein Widerspruch wurde geprüft und abgelehnt",
    reportTitle: "Deine Meldung wurde geprüft",
    report: (resolved: boolean) =>
      resolved
        ? "Danke! Wir haben gegen den gemeldeten Inhalt Maßnahmen ergriffen."
        : "Danke! Wir haben keinen Verstoß festgestellt – der Inhalt bleibt online.",
  },
  en: {
    newMessage: "New message",
    request: (name: string) => `${name} wants to message you`,
    image: "📷 Photo",
    video: "🎬 Video",
    shared_video: "🎞️ Video from the feed",
    shared_product: "🎁 Product",
    group: "Gift group",
    group_invite: (by: string, t: string) => `${by} invited you to “${t}”`,
    group_funded: (t: string) => `Goal reached: “${t}” is fully funded`,
    group_organizer: (t: string) => `You are now organizing “${t}”`,
    group_nudge: (t: string, amount: string) => `Reminder: your share for “${t}”${amount}`,
    group_reminder: (t: string, amount: string) => `You haven't paid for “${t}” yet${amount}`,
    group_deadline: (t: string, amount: string) => `“${t}” ends tomorrow – your share${amount}`,
    group_closed: (t: string) => `“${t}” was closed – the money is coming back`,
    group_completed: (t: string) => `“${t}” has been bought – see the receipt`,
    group_paid_out: (t: string) => `“${t}” has been paid out`,
    other: "There is something new",
    moderationTitle: "About your content",
    moderation: (reason: string) => `We restricted some of your content: ${reason}`,
    appeal: (reverted: boolean) => reverted ? "Your appeal was successful" : "Your appeal was reviewed and rejected",
    reportTitle: "Your report was reviewed",
    report: (resolved: boolean) =>
      resolved
        ? "Thank you! We took action on the reported content."
        : "Thank you! We found no violation – the content stays online.",
  },
};

function str(v: unknown): string {
  return typeof v === "string" ? v : v == null ? "" : String(v);
}

export function formatCents(cents: number, locale: Locale): string {
  return new Intl.NumberFormat(locale === "de" ? "de-DE" : "en-IE", { style: "currency", currency: "EUR" })
    .format(cents / 100);
}

/** Text der Benachrichtigung; Daten für das Antippen (Ziel in der App). */
export function renderPush(job: PushJob): PushMessage {
  const locale: Locale = job.locale?.startsWith("en") ? "en" : "de";
  const t = texts[locale];
  const d = job.data;

  if (job.kind === "chat_message" || job.kind === "chat_request") {
    const conversationId = str(d.conversation_id);
    const sender = str(d.sender);
    const type = str(d.message_type);
    const preview = str(d.preview) ||
      (type in t ? (t as unknown as Record<string, string>)[type] : "") || t.newMessage;
    const isDirect = d.conversation_type === "direct";
    const title = job.kind === "chat_request" ? t.request(sender) : (str(d.title) || sender || t.newMessage);
    const body = isDirect || job.kind === "chat_request" ? preview : `${sender}: ${preview}`;
    return {
      title,
      body,
      thread: `chat:${conversationId}`,
      data: { kind: job.kind, conversation_id: conversationId, route: `/chats/${conversationId}` },
    };
  }

  if (job.kind === "moderation" || job.kind === "appeal_decided") {
    return {
      title: t.moderationTitle,
      body: job.kind === "moderation" ? t.moderation(str(d.reason)) : t.appeal(d.reverted === true),
      data: { kind: job.kind, action_id: str(d.action_id), route: "/settings/moderation" },
    };
  }

  if (job.kind === "report_decided") {
    return {
      title: t.reportTitle,
      body: t.report(d.status === "resolved"),
      data: { kind: job.kind, report_id: str(d.report_id), route: "/settings/reports" },
    };
  }

  const groupId = str(d.group_id);
  const title = str(d.title) || t.group;
  const share = typeof d.share_cents === "number" ? `: ${formatCents(d.share_cents, locale)}` : "";
  let body: string;
  switch (job.kind) {
    case "group_invite":
      body = t.group_invite(str(d.by), title);
      break;
    case "group_funded":
    case "group_organizer":
    case "group_closed":
    case "group_completed":
    case "group_paid_out":
      body = t[job.kind](title);
      break;
    case "group_nudge":
    case "group_reminder":
    case "group_deadline":
      body = t[job.kind](title, share);
      break;
    default:
      body = t.other;
  }
  return {
    title: t.group,
    body,
    thread: groupId ? `group:${groupId}` : undefined,
    data: { kind: job.kind, group_id: groupId, route: groupId ? `/groups/${groupId}` : "/groups" },
  };
}

export interface PushStore {
  claim(limit: number): Promise<PushJob[]>;
  complete(id: string, ok: boolean, error: string | null, invalidTokens: string[]): Promise<void>;
}

export interface DispatchSummary {
  jobs: number;
  sent: number;
  failed: number;
  invalid_tokens: number;
}

/** Ein Auftrag gilt als erledigt, wenn mindestens ein Gerät ihn bekommen hat
 * oder alle Geräte ungültig waren. Sonst kommt er später erneut dran. */
export async function dispatchPushes(store: PushStore, sender: PushSender, limit = 100): Promise<DispatchSummary> {
  const jobs = await store.claim(limit);
  const summary: DispatchSummary = { jobs: jobs.length, sent: 0, failed: 0, invalid_tokens: 0 };
  for (const job of jobs) {
    const message = renderPush(job);
    const invalid: string[] = [];
    let delivered = 0;
    let retry = 0;
    let error: string | null = null;
    for (const token of job.tokens ?? []) {
      try {
        const r = await sender.send(token, message);
        if (r === "ok") delivered++;
        else if (r === "invalid_token") invalid.push(token);
        else retry++;
      } catch (e) {
        retry++;
        error = e instanceof Error ? e.message : String(e);
      }
    }
    const ok = delivered > 0 || retry === 0;
    if (!ok && !error) error = "delivery failed";
    await store.complete(job.id, ok, ok ? null : error, invalid);
    summary.invalid_tokens += invalid.length;
    if (ok) summary.sent++;
    else summary.failed++;
  }
  return summary;
}
