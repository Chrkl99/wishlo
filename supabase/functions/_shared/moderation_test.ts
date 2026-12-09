import { assertEquals } from "jsr:@std/assert@1";
import { type ModerationInput, parseAspectRatio, RuleBasedModeration } from "./moderation.ts";

const base: ModerationInput = {
  videoId: "v",
  caption: "Perfekter Espresso zu Hause",
  overlayText: null,
  tags: ["kaffee"],
  aspectRatio: 9 / 16,
  durationMs: 30000,
  thumbnailUrl: null,
};
const mod = new RuleBasedModeration();

Deno.test("unauffällig -> ok", async () => {
  assertEquals(await mod.check(base), { verdict: "ok", reasons: [] });
});

Deno.test("Begriffe aus Text, Overlay oder Tags -> Prüfung mit Kategorie", async () => {
  assertEquals((await mod.check({ ...base, caption: "Die beste Pistole" })).reasons, ["weapons"]);
  assertEquals((await mod.check({ ...base, overlayText: "DROGEN" })).verdict, "review");
  assertEquals((await mod.check({ ...base, tags: ["#gewalt"] })).reasons, ["violence"]);
});

Deno.test("keine Treffer in längeren Wörtern (Sexy-Kleid ja, Essex nein)", async () => {
  assertEquals((await mod.check({ ...base, caption: "Urlaub in Essex" })).verdict, "ok");
  assertEquals((await mod.check({ ...base, caption: "Blutorange-Marmelade" })).verdict, "ok");
});

Deno.test("Querformat und Überlänge -> Prüfung", async () => {
  assertEquals((await mod.check({ ...base, aspectRatio: 16 / 9 })).reasons, ["not_portrait"]);
  assertEquals((await mod.check({ ...base, durationMs: 75000 })).reasons, ["too_long"]);
});

Deno.test("klar verbotene Inhalte -> abgelehnt", async () => {
  assertEquals((await mod.check({ ...base, caption: "waffen ohne schein" })).verdict, "reject");
});

Deno.test("Seitenverhältnis lesen", () => {
  assertEquals(parseAspectRatio("9:16"), 0.5625);
  assertEquals(parseAspectRatio("16:9"), 16 / 9);
  assertEquals(parseAspectRatio(undefined), null);
  assertEquals(parseAspectRatio("quatsch"), null);
});
