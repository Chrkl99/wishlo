import { describe, expect, it } from "vitest";
import { daysUntilBirthday, formatCents } from "@/lib/format";
import { pickLocale } from "@/lib/i18n";

describe("formatCents", () => {
  it("formatiert Cent als Euro", () => {
    expect(formatCents(12994).replace(/\s/g, " ")).toBe("129,94 €");
    expect(formatCents(8000, "EUR", "en")).toBe("€80.00");
  });
});

describe("daysUntilBirthday", () => {
  const today = new Date(2026, 11, 9);
  it("zählt bis zum nächsten Geburtstag", () => {
    expect(daysUntilBirthday(9, 12, today)).toBe(0);
    expect(daysUntilBirthday(10, 12, today)).toBe(1);
    expect(daysUntilBirthday(14, 1, today)).toBe(36);
    expect(daysUntilBirthday(8, 12, today)).toBe(364);
  });
  it("29. Februar fällt in Nicht-Schaltjahren auf den 28.", () => {
    expect(daysUntilBirthday(29, 2, new Date(2027, 1, 27))).toBe(1);
  });
});

describe("pickLocale", () => {
  it("Deutsch ist Standard", () => {
    expect(pickLocale(null)).toBe("de");
    expect(pickLocale("fr-FR,en;q=0.8")).toBe("de");
    expect(pickLocale("en-GB,en;q=0.9")).toBe("en");
  });
});
