// Eingaben der App -> Parameter für begin_video_upload. Prüft nur die Form;
// die eigentlichen Regeln stehen in der Datenbank.

export interface UploadRequest {
  productId?: string;
  sourceMs?: number;
  trimStartMs?: number | null;
  trimEndMs?: number | null;
  coverTimeMs?: number | null;
  caption?: string | null;
  overlayText?: string | null;
  categorySlug?: string | null;
  occasions?: string[];
  ageGroups?: string[];
  priceRange?: string | null;
  tags?: string[];
  isAd?: boolean;
  width?: number;
  height?: number;
}

const int = (v: unknown) => (typeof v === "number" && Number.isFinite(v) ? Math.round(v) : null);
const str = (v: unknown) => (typeof v === "string" ? v : null);
const strings = (v: unknown) => (Array.isArray(v) ? v.filter((x) => typeof x === "string").slice(0, 20) : []);

export function toUploadParams(r: UploadRequest) {
  const productId = str(r.productId);
  const sourceMs = int(r.sourceMs);
  if (!productId || sourceMs === null) return null;
  return {
    p_product_id: productId,
    p_source_ms: sourceMs,
    p_trim_start_ms: int(r.trimStartMs) ?? 0,
    p_trim_end_ms: int(r.trimEndMs),
    p_cover_time_ms: int(r.coverTimeMs),
    p_caption: str(r.caption),
    p_overlay_text: str(r.overlayText),
    p_category_slug: str(r.categorySlug),
    p_occasions: strings(r.occasions),
    p_age_groups: strings(r.ageGroups),
    p_price_range: str(r.priceRange),
    p_tags: strings(r.tags),
    p_is_ad: r.isAd === true,
  };
}
