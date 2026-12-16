// Foto-Beiträge abschließen: Bilder im Speicher prüfen, URLs übernehmen,
// automatisch prüfen und Status setzen. Ohne Netzwerk testbar.
import type { ModerationProvider, Verdict } from "../_shared/moderation.ts";

export const PHOTO_BUCKET = "post-images";

export interface PhotoDeps {
  /** Wie viele Bilder erwartet werden (prüft Eigentümer und Zustand als Nutzer). */
  pendingCount(videoId: string): Promise<number>;
  /** Dateinamen im Ordner des Beitrags. */
  listImages(videoId: string): Promise<string[]>;
  publicUrl(path: string): string;
  complete(videoId: string, urls: string[]): Promise<void>;
  loadTexts(videoId: string): Promise<{ caption: string | null; overlay_text: string | null; tags: string[] }>;
  applyModeration(id: string, provider: string, verdict: Verdict, reasons: string[]): Promise<string>;
  moderation: ModerationProvider;
}

export class ImagesMissing extends Error {
  constructor(readonly expected: number, readonly found: number) {
    super(`expected ${expected} images, found ${found}`);
  }
}

/** Sortiert nach Nummer im Dateinamen (1.jpg, 2.jpg, … 10.jpg). */
export function sortImages(names: string[]): string[] {
  const num = (n: string) => Number.parseInt(n.split("/").pop() ?? "", 10);
  return [...names].sort((a, b) => (num(a) || 0) - (num(b) || 0) || a.localeCompare(b));
}

export async function finishPhotoUpload(deps: PhotoDeps, videoId: string): Promise<string> {
  const expected = await deps.pendingCount(videoId);
  const names = sortImages(await deps.listImages(videoId));
  if (names.length !== expected) throw new ImagesMissing(expected, names.length);
  await deps.complete(videoId, names.map((n) => deps.publicUrl(`${videoId}/${n}`)));
  const texts = await deps.loadTexts(videoId);
  const result = await deps.moderation.check({
    videoId,
    caption: texts.caption,
    overlayText: texts.overlay_text,
    tags: texts.tags,
    aspectRatio: null,
    durationMs: null,
    thumbnailUrl: null,
  });
  return await deps.applyModeration(videoId, deps.moderation.name, result.verdict, result.reasons);
}
