import { assertEquals, assertRejects } from "jsr:@std/assert@1";
import { MockAmazonSource } from "../_shared/amazon.ts";
import { RestError } from "../_shared/rest.ts";
import type { LinkCheck } from "../_shared/shop_link.ts";
import { checkLinks, type ShopLinksDeps } from "./handler.ts";

function deps(overrides: Partial<ShopLinksDeps> = {}) {
  const stored: [string, LinkCheck][] = [];
  const logs: string[] = [];
  const d: ShopLinksDeps = {
    begin: () => Promise.resolve("profil-1"),
    store: (p, c) => {
      stored.push([p, c]);
      return Promise.resolve();
    },
    log: (m) => logs.push(m),
    fetchPage: () => Promise.resolve(null),
    resolveRedirect: () => Promise.resolve(null),
    amazon: new MockAmazonSource(),
    ...overrides,
  };
  return { d, stored, logs };
}

Deno.test("Jede Prüfung wird gespeichert, Fehler werden protokolliert", async () => {
  const { d, stored, logs } = deps();
  const r = await checkLinks(d, ["https://www.amazon.de/dp/B0ABCDEF12", "https://shop.example/x"], "wishlo");
  assertEquals(r.map((c) => c.status), ["ok", "failed"]);
  assertEquals(stored.map(([p, c]) => [p, c.inputUrl]), [
    ["profil-1", "https://www.amazon.de/dp/B0ABCDEF12"],
    ["profil-1", "https://shop.example/x"],
  ]);
  assertEquals(logs, ["shop link not readable"]);
});

Deno.test("Ohne Creator-Recht wird nichts geladen", async () => {
  let loaded = false;
  const { d, stored } = deps({
    begin: () => Promise.reject(new RestError(403, "42501", "creators only", "creator_required")),
    fetchPage: () => {
      loaded = true;
      return Promise.resolve(null);
    },
  });
  await assertRejects(() => checkLinks(d, ["https://shop.example/x"], "wishlo"), RestError);
  assertEquals([loaded, stored.length], [false, 0]);
});
