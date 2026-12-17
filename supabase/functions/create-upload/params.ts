// Eingaben der App -> Parameter für begin_creator_upload. Prüft nur die Form;
// die eigentlichen Regeln stehen in der Datenbank.

export interface UploadRequest {
  kind?: string;
  links?: string[];
  brand?: string | null;
  discountCode?: string | null;
  sourceMs?: number;
  width?: number;
  height?: number;
  trimStartMs?: number | null;
  trimEndMs?: number | null;
  coverTimeMs?: number | null;
  caption?: string | null;
  overlayText?: string | null;
  categorySlug?: string | null;
  occasions?: string[];
  ageGroups?: string[];
  tags?: string[];
  /** 'photos' = Foto-Beitrag (1–10 Bilder statt Video) */
  mediaType?: string;
  imageCount?: number;
}

const int = (v: unknown) => (typeof v === "number" && Number.isFinite(v) ? Math.round(v) : null);
const str = (v: unknown) => (typeof v === "string" ? v : null);
const strings = (v: unknown, max = 20) => Array.isArray(v) ? v.filter((x) => typeof x === "string").slice(0, max) : [];

export function toUploadParams(r: UploadRequest) {
  const kind = r.kind === "wishlo" || r.kind === "sponsored" ? r.kind : null;
  const sourceMs = int(r.sourceMs);
  const width = int(r.width);
  const height = int(r.height);
  if (!kind || sourceMs === null || width === null || height === null) return null;
  return {
    p_kind: kind,
    p_links: strings(r.links, 3),
    p_source_ms: sourceMs,
    p_width: width,
    p_height: height,
    p_brand: str(r.brand),
    p_discount_code: str(r.discountCode),
    p_trim_start_ms: int(r.trimStartMs) ?? 0,
    p_trim_end_ms: int(r.trimEndMs),
    p_cover_time_ms: int(r.coverTimeMs),
    p_caption: str(r.caption),
    p_overlay_text: str(r.overlayText),
    p_category_slug: str(r.categorySlug),
    p_occasions: strings(r.occasions),
    p_age_groups: strings(r.ageGroups),
    p_tags: strings(r.tags),
  };
}

/** Foto-Beitrag -> Parameter für begin_photo_upload (ohne Länge/Auflösung). */
export function toPhotoParams(r: UploadRequest) {
  const kind = r.kind === "wishlo" || r.kind === "sponsored" ? r.kind : null;
  const count = int(r.imageCount);
  if (!kind || count === null) return null;
  return {
    p_kind: kind,
    p_links: strings(r.links, 3),
    p_image_count: count,
    p_brand: str(r.brand),
    p_discount_code: str(r.discountCode),
    p_caption: str(r.caption),
    p_overlay_text: str(r.overlayText),
    p_category_slug: str(r.categorySlug),
    p_occasions: strings(r.occasions),
    p_age_groups: strings(r.ageGroups),
    p_tags: strings(r.tags),
  };
}
