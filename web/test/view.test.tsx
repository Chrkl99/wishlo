import { renderToStaticMarkup } from "react-dom/server";
import { describe, expect, it } from "vitest";
import { SharedListView } from "@/components/SharedListView";
import type { SharedList } from "@/lib/types";

const list = (over: Partial<SharedList> = {}): SharedList => ({
  wishlist: {
    id: "l1",
    title: "Geburtstag 2027",
    kind: "custom",
    occasion: "birthday",
    budget_cents: 8000,
    expires_at: null,
  },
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
      priority: 2,
      note: "am liebsten blau",
      occasion: null,
      price_from_cents: 5999,
      currency: "EUR",
      product: { id: "p1", title: "Lego Raumstation", brand: "Lego", image_url: null, category_slug: "toys" },
      status: "reserved",
      reserved_by_name: "Oma Gerda",
    },
    {
      id: "i2",
      priority: 0,
      note: null,
      occasion: null,
      price_from_cents: null,
      currency: "EUR",
      product: { id: "p2", title: "Ball", brand: null, image_url: null, category_slug: null },
      status: "free",
      reserved_by_name: null,
    },
  ],
  ...over,
});

const render = (l: SharedList, locale: "de" | "en" = "de") =>
  renderToStaticMarkup(
    <SharedListView list={l} token={"t".repeat(40)} locale={locale} api={{ url: "http://x", anonKey: "a" }} today="2026-12-09T10:00:00Z" />,
  );

describe("SharedListView", () => {
  it("zeigt Kopf, Budget, Anlass und Geburtstag", () => {
    const html = render(list());
    expect(html).toContain("Geburtstag 2027 von Ben");
    expect(html).toContain("Budget bis 80,00");
    expect(html).toContain("Geburtstag in 27 Tagen");
    expect(html).toContain("list-child");
    expect(html).toContain("🚀");
  });

  it("zeigt Status und Name, aber Schenken nur bei freien Wünschen", () => {
    const html = render(list());
    expect(html).toContain("Reserviert von Oma Gerda");
    expect(html).toContain("Frei");
    expect(html.match(/Ich schenke das/g)).toHaveLength(1);
    expect(html).toContain("Wünscht sich sehr");
    expect(html).toContain("am liebsten blau");
    expect(html).toContain("ab 59,99");
    expect(html).toContain("Preis noch unbekannt");
  });

  it("ohne Status (Überraschung für den Inhaber) gibt es weder Status noch Schenken", () => {
    const l = list();
    l.items = l.items.map((i) => ({ ...i, status: null, reserved_by_name: null }));
    const html = render(l);
    expect(html).not.toContain("Reserviert");
    expect(html).not.toContain("Frei");
    expect(html).not.toContain("Ich schenke das");
  });

  it("Standardliste heißt Wünsche, leere Liste hat einen Hinweis", () => {
    const html = render(list({ wishlist: { ...list().wishlist, title: null, budget_cents: null }, items: [] }));
    expect(html).toContain("Wünsche von Ben");
    expect(html).not.toContain("Budget");
    expect(html).toContain("Auf dieser Liste steht gerade nichts.");
  });

  it("Druckansicht ist vorbereitet", () => {
    const html = render(list());
    expect(html).toContain("Drucken oder als PDF sichern");
    expect(html).toContain("Stand: 9. Dezember 2026");
  });

  it("Englisch ist vorbereitet", () => {
    expect(render(list(), "en")).toContain("Reserved by Oma Gerda");
  });
});
