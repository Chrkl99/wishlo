// Schnittstelle für die automatische Video-Prüfung.
// Heute: einfache Regeln (Platzhalter). Später: Anbieter wie Hive oder AWS
// Rekognition – nur eine neue Implementierung von ModerationProvider.

export type Verdict = "ok" | "review" | "reject";

export interface ModerationInput {
  videoId: string;
  caption: string | null;
  overlayText: string | null;
  tags: string[];
  /** Breite/Höhe des fertigen Videos, falls bekannt (z. B. von Mux "9:16"). */
  aspectRatio: number | null;
  durationMs: number | null;
  thumbnailUrl: string | null;
}

export interface ModerationResult {
  verdict: Verdict;
  /** Maschinenlesbare Gründe; werden dem Creator als Begründung angezeigt. */
  reasons: string[];
}

export interface ModerationProvider {
  readonly name: string;
  check(input: ModerationInput): Promise<ModerationResult>;
}

/** Begriffe, die eine manuelle Prüfung auslösen (Nacktheit, Gewalt, Waffen, Drogen). */
export const REVIEW_TERMS: Record<string, string[]> = {
  nudity: ["nackt", "nude", "porno", "porn", "sex"],
  violence: ["blut", "töten", "gewalt", "kill", "gore"],
  weapons: ["waffe", "pistole", "gewehr", "messer kaufen", "gun", "weapon"],
  drugs: ["drogen", "kokain", "cannabis kaufen", "drugs", "cocaine"],
};

/** Begriffe, die sofort abgelehnt werden. */
export const REJECT_TERMS: Record<string, string[]> = {
  illegal: ["kinderporno", "csam", "waffen ohne schein"],
};

function normalize(text: string): string {
  return text.toLowerCase().normalize("NFKC").replace(/[_\-.#]+/g, " ");
}

function findCategories(text: string, terms: Record<string, string[]>): string[] {
  const found = new Set<string>();
  for (const [category, words] of Object.entries(terms)) {
    for (const w of words) {
      const pattern = new RegExp(
        `(^|[^\\p{L}])${w.replace(/[.*+?^${}()|[\]\\]/g, "\\$&")}([^\\p{L}]|$)`,
        "u",
      );
      if (pattern.test(text)) found.add(category);
    }
  }
  return [...found];
}

/** Regelbasierter Platzhalter: prüft Text, Tags und Format. */
export class RuleBasedModeration implements ModerationProvider {
  readonly name = "rules";

  check(input: ModerationInput): Promise<ModerationResult> {
    const text = normalize([input.caption, input.overlayText, ...input.tags].filter(Boolean).join(" "));
    const reject = findCategories(text, REJECT_TERMS);
    if (reject.length) return Promise.resolve({ verdict: "reject", reasons: reject });

    const reasons = findCategories(text, REVIEW_TERMS);
    if (input.aspectRatio !== null && input.aspectRatio > 1) reasons.push("not_portrait");
    if (input.durationMs !== null && input.durationMs > 60500) reasons.push("too_long");
    return Promise.resolve(reasons.length ? { verdict: "review", reasons } : { verdict: "ok", reasons: [] });
  }
}

/** "9:16" -> 0.5625; unbekannt -> null */
export function parseAspectRatio(value: string | undefined | null): number | null {
  const m = /^(\d+(?:\.\d+)?):(\d+(?:\.\d+)?)$/.exec(value ?? "");
  if (!m) return null;
  const h = Number(m[2]);
  return h > 0 ? Number(m[1]) / h : null;
}
