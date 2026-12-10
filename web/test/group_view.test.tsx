import { renderToStaticMarkup } from "react-dom/server";
import { describe, expect, it } from "vitest";
import { GroupInviteClient } from "@/components/GroupInviteClient";
import { GroupSummary, GuestPay } from "@/components/GroupInviteView";
import { MockCheckout } from "@/components/MockCheckout";
import type { GroupInvite, GuestShare } from "@/lib/groups";

const TOKEN = "g".repeat(40);
const NOW = "2026-12-09T12:00:00Z";

const invite = (over: Partial<GroupInvite> = {}): GroupInvite => ({
  id: "g1",
  title: null,
  status: "open",
  currency: "EUR",
  target_cents: 2515,
  collected_cents: 1257,
  deadline: "2026-12-20T12:00:00Z",
  recipient: { name: "Ben", type: "child", avatar_url: null, avatar_preset: "rocket" },
  product: { title: "Fernglas", image_url: "https://img.test/f.jpg" },
  organizer_name: "David",
  members_count: 2,
  is_member: false,
  guest: null,
  ...over,
});

const guest = (over: Partial<GuestShare> = {}): GuestShare => ({
  name: "Oma",
  share_cents: 838,
  paid: false,
  processing: false,
  refunded_cents: 0,
  methods: [
    { method: "card", fee_cents: 39 },
    { method: "sepa_debit", fee_cents: 35 },
  ],
  ...over,
});

const plain = (html: string) => html.replace(/ /g, " ");

describe("Einladung im Browser", () => {
  it("zeigt Geschenk, Fortschritt, Mitglieder und Frist", () => {
    const html = plain(renderToStaticMarkup(<GroupSummary invite={invite()} locale="de" now={NOW} />));
    expect(html).toContain("Fernglas");
    expect(html).toContain("David sammelt für ein Geschenk für Ben");
    expect(html).toContain("12,57 € von 25,15 €");
    expect(html).toContain("2 Personen sind dabei · Noch 11 Tage");
    expect(html).toContain('aria-valuenow="50"');
  });

  it("ohne Titel und Produkt: Geschenk für …; Status-Hinweise", () => {
    const html = renderToStaticMarkup(
      <GroupSummary invite={invite({ product: null, status: "refunded" })} locale="de" now={NOW} />,
    );
    expect(html).toContain("Geschenk für Ben");
    expect(html).toContain("Alle bekommen ihr Geld zurück");
    expect(html).not.toContain("Noch 11 Tage");
  });

  it("Gast-Anteil: Gebühr getrennt, Summe je Zahlungsart", () => {
    const html = plain(
      renderToStaticMarkup(<GuestPay guest={guest()} currency="EUR" locale="de" method="sepa_debit" />),
    );
    expect(html).toContain("8,38 €");
    expect(html).toContain("Servicegebühr 0,39 €");
    expect(html).toMatch(/data-testid="total">8,73 €/);
    expect(html).toContain("Weiter zu Stripe");
  });

  it("bezahlt, Lastschrift läuft, erstattet", () => {
    const paid = renderToStaticMarkup(
      <GuestPay guest={guest({ paid: true, refunded_cents: 65 })} currency="EUR" locale="de" method={null} />,
    );
    expect(paid).toContain("guest-paid");
    expect(plain(paid)).toContain("0,65 € wurden an dich erstattet");
    expect(paid).not.toContain('data-testid="pay"');
    const pending = renderToStaticMarkup(
      <GuestPay guest={guest({ processing: true })} currency="EUR" locale="de" method={null} />,
    );
    expect(pending).toContain("guest-processing");
  });

  it("erster Aufruf: Beitrittsformular, Überraschungs-Hinweis, App-Link", () => {
    const html = renderToStaticMarkup(
      <GroupInviteClient
        token={TOKEN}
        initial={invite()}
        locale="de"
        now={NOW}
        returned="paid"
        openInApp={`wishlo://app/g/${TOKEN}`}
        api={{ url: "http://db.test", anonKey: "anon" }}
      />,
    );
    expect(html).toContain('data-testid="join-form"');
    expect(html).toContain("Schick den Link nicht an Ben");
    expect(html).toContain(`wishlo://app/g/${TOKEN}`);
    expect(html).toContain("returned-paid");
  });

  it("beendete Gruppe: kein Beitreten", () => {
    const html = renderToStaticMarkup(
      <GroupInviteClient
        token={TOKEN}
        initial={invite({ status: "completed" })}
        locale="en"
        now={NOW}
        returned={null}
        openInApp="wishlo://app/g/x"
        api={{ url: "http://db.test", anonKey: "anon" }}
      />,
    );
    expect(html).not.toContain("join-form");
    expect(html).toContain("This group is no longer collecting.");
    expect(html).toContain("The gift has been bought.");
  });

  it("Test-Bezahlseite zeigt Anteil und Gebühr", () => {
    const html = plain(
      renderToStaticMarkup(
        <MockCheckout
          session="cs_mock_abc12345"
          title="Anteil: Fernglas"
          amountCents={838}
          feeCents={35}
          currency="EUR"
          success={null}
          cancel={null}
          locale="de"
          api={{ url: "http://db.test", anonKey: "anon" }}
        />,
      ),
    );
    expect(html).toContain("Anteil: Fernglas");
    expect(html).toMatch(/mock-total">8,73 €/);
    expect(html).toContain("es fließt kein Geld");
  });
});
