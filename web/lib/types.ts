export type ItemStatus = "free" | "reserved" | null;

export interface SharedItem {
  id: string;
  priority: number;
  note: string | null;
  occasion: string | null;
  price_from_cents: number | null;
  currency: string;
  product: {
    id: string;
    title: string;
    brand: string | null;
    image_url: string | null;
    category_slug: string | null;
  };
  /** Günstigstes bekanntes Angebot (für "Zum Shop"). */
  best_offer: { id: string; merchant: string; total_cents: number } | null;
  status: ItemStatus;
  reserved_by_name: string | null;
}

export interface SharedList {
  wishlist: {
    id: string;
    title: string | null;
    kind: "default" | "custom";
    occasion: string | null;
    budget_cents: number | null;
    expires_at: string | null;
  };
  profile: {
    name: string;
    avatar_url: string | null;
    avatar_preset: string | null;
    type: "main" | "child";
    age_group: string | null;
    birth_day: number | null;
    birth_month: number | null;
  };
  items: SharedItem[];
}
