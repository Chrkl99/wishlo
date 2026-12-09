/**
 * Was der Browser ohne Konto zu sehen bekommt (Vorschau): Wer wünscht sich
 * etwas, zu welchem Anlass, und welche Wünsche (Bild + Titel). Preise,
 * Notizen, Budget und Reservierungen gibt es nur angemeldet in der App.
 */
export interface PreviewItem {
  id: string;
  product: {
    id: string;
    title: string;
    brand: string | null;
    image_url: string | null;
    category_slug: string | null;
  };
}

export interface SharedPreview {
  preview: boolean;
  wishlist: {
    id: string;
    title: string | null;
    kind: "default" | "custom";
    occasion: string | null;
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
  items: PreviewItem[];
}
