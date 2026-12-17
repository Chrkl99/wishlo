import { assert, assertEquals } from "jsr:@std/assert@1";
import { fetchPage, isPublicIp, isSafeHost, type Resolver } from "./fetch_page.ts";

const dns = (table: Record<string, string[]>): Resolver => (host) => Promise.resolve(table[host] ?? []);

Deno.test("öffentliche und interne IP-Adressen", () => {
  for (const ip of ["93.184.216.34", "2a00:1450:4001:82a::2003", "::ffff:93.184.216.34"]) assert(isPublicIp(ip), ip);
  for (
    const ip of [
      "127.0.0.1",
      "10.1.2.3",
      "172.20.0.1",
      "192.168.1.1",
      "169.254.169.254",
      "100.64.0.1",
      "0.0.0.0",
      "::1",
      "fd00::1",
      "fe80::1",
      "::ffff:127.0.0.1",
      "::ffff:7f00:1",
    ]
  ) assert(!isPublicIp(ip), ip);
});

Deno.test("Hostname, der auf eine interne Adresse zeigt, wird abgelehnt (DNS-Rebinding)", async () => {
  const resolve = dns({ "shop.example": ["93.184.216.34"], "evil.example": ["93.184.216.34", "10.0.0.5"] });
  assert(await isSafeHost("shop.example", resolve));
  assert(!(await isSafeHost("evil.example", resolve)), "eine interne Adresse reicht zur Ablehnung");
  assert(!(await isSafeHost("nx.example", resolve)), "ohne Auflösung kein Abruf");
  assert(!(await isSafeHost("localhost", resolve)));
  assert(!(await isSafeHost("169.254.169.254", resolve)));
  assert(await isSafeHost("shop.example", () => Promise.resolve(null)), "ohne DNS-Abfrage nur Namensprüfung");
});

Deno.test("fetchPage ruft interne Ziele nicht ab, auch nicht nach Weiterleitung", async () => {
  const calls: string[] = [];
  const fakeFetch = ((input: string | URL | Request) => {
    const url = String(input);
    calls.push(url);
    if (url.startsWith("https://shop.example/")) {
      return Promise.resolve(new Response(null, { status: 302, headers: { location: "https://evil.example/x" } }));
    }
    return Promise.resolve(new Response("<html></html>", { headers: { "content-type": "text/html" } }));
  }) as typeof fetch;
  const resolve = dns({ "shop.example": ["93.184.216.34"], "evil.example": ["127.0.0.1"] });
  assertEquals(await fetchPage("https://shop.example/p", fakeFetch, resolve), null);
  assertEquals(calls, ["https://shop.example/p"]);
  assertEquals(await fetchPage("https://evil.example/p", fakeFetch, resolve), null);
  assertEquals(calls.length, 1);
});
