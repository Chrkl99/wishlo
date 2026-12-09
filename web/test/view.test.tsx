import { renderToStaticMarkup } from "react-dom/server";
import { describe, expect, it } from "vitest";
import { SharedListView } from "@/components/SharedListView";
import { appLinks } from "@/lib/api";
import type { SharedPreview } from "@/lib/types";

const TOKEN = "t".repeat(40);

const list = (over: Partial<SharedPreview> = {}): SharedPreview => ({
  preview: true,
  wishlist: { id: "l1", title: "Geburtstag 2027", kind: "custom", occasion: "birthday", expires_at: null },
  profile: {
    name: "Ben",
    avatar_url: null,
    avatar_preset: "rocket",
    type: "child",
    age_group: "6_8",
    birth_day: 5,
    birth_month: 1,
  },
  items: [
    {
      id: "i1",
      product: { id: "p1", title: "Lego Raumstation", brand: "Lego", image_url: "https://img.test/lego.jpg", category_slug: "toys" },
    },
    { id: "i2", product: { id: "p2", title: "Ball", brand: null, image_url: null, category_slug: null } },
  ],
  ...over,
});

const render = (l: SharedPreview, locale: "de" | "en" = "de", env: Record<string, string> = {}) =>
  renderToStaticMarkup(<SharedListView list={l} links={appLinks(TOKEN, env)} locale={locale} today="2026-12-09T10:00:00Z" />);

describe("SharedListView (Vorschau ohne Konto)", () => {
  it("zeigt Kopf, Anlass und Geburtstag", () => {
    const html = render(list());
    expect(html).toContain("Geburtstag 2027 von Ben");
    expect(html).toContain("Geburtstag in 27 Tagen");
    expect(html).toContain("list-child");
    expect(html).toContain("🚀");
  });

  it("zeigt Wünsche mit Bild und Titel, aber keine Preise, Notizen oder Reservierungen", () => {
    const html = render(list());
    expect(html).toContain("Lego Raumstation");
    expect(html).toContain("https://img.test/lego.jpg");
    expect(html).toContain("Ball");
    expect(html.match(/Preis &amp; Details in der App/g)).toHaveLength(2);
    for (const hidden of ["Reserviert", "Ich schenke das", "ab ", "Budget", "Zum Shop", "€"]) {
      expect(html).not.toContain(hidden);
    }
  });

  it("jeder Wunsch und der Hauptknopf öffnen die App in dieser Liste", () => {
    const html = render(list());
    expect(html).toContain("In der App ansehen");
    expect(html.match(new RegExp(`href="wishlo://app/l/${TOKEN}"`, "g"))!.length).toBe(3);
  });

  it("Store-Knöpfe nur, wenn konfiguriert", () => {
    expect(render(list())).not.toContain("Noch keine App?");
    const html = render(list(), "de", { NEXT_PUBLIC_ANDROID_APP_URL: "https://play.google.com/store/apps/details?id=app.wishlo" });
    expect(html).toContain("Noch keine App?");
    expect(html).toContain("Google Play");
    expect(html).not.toContain("App Store");
  });

  it("Standardliste heißt Wünsche, leere Liste hat einen Hinweis", () => {
    const html = render(list({ wishlist: { ...list().wishlist, title: null }, items: [] }));
    expect(html).toContain("Wünsche von Ben");
    expect(html).toContain("Auf dieser Liste steht gerade nichts.");
  });

  it("Englisch ist vorbereitet", () => {
    expect(render(list(), "en")).toContain("View in the app");
  });
});
