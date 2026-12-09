import { assertEquals } from "jsr:@std/assert@1";
import { canonicalUrl, isPublicHost, isValidGtin, parseProductPage } from "./product_page.ts";

Deno.test("JSON-LD-Produkt hat Vorrang (Name, Marke, EAN, Bild)", () => {
  const html = `<html><head>
    <meta property="og:title" content="Shop | Kopfhörer">
    <script type="application/ld+json">{"@context":"https://schema.org","@graph":[
      {"@type":"WebSite"},
      {"@type":"Product","name":"Kabellose Kopfhörer &amp; Case","brand":{"@type":"Brand","name":"Klangwerk"},
       "gtin13":"4000000000068","image":["/img/k.jpg"]}]}</script></head></html>`;
  assertEquals(parseProductPage(html, "https://shop.example/p/1"), {
    title: "Kabellose Kopfhörer & Case",
    brand: "Klangwerk",
    imageUrl: "https://shop.example/img/k.jpg",
    gtin: "4000000000068",
  });
});

Deno.test("ohne JSON-LD: Open Graph, sonst <title>", () => {
  const og =
    `<meta content="https://cdn.example/a.png" property="og:image"><meta property="og:title" content="Yogamatte">`;
  assertEquals(parseProductPage(og, "https://s.example/"), {
    title: "Yogamatte",
    brand: null,
    imageUrl: "https://cdn.example/a.png",
    gtin: null,
  });
  assertEquals(parseProductPage("<title> Nur Titel </title>", "https://s.example/")?.title, "Nur Titel");
  assertEquals(parseProductPage("<p>nichts</p>", "https://s.example/"), null);
});

Deno.test("ungültige EAN und unsichere Bilder werden verworfen", () => {
  const html =
    `<script type="application/ld+json">{"@type":"Product","name":"X","gtin":"abc","image":"http://unsicher/x.jpg"}</script>`;
  const p = parseProductPage(html, "https://s.example/");
  assertEquals([p?.gtin, p?.imageUrl], [null, null]);
});

Deno.test("Links: Tracking weg, nur http(s), keine internen Adressen", () => {
  assertEquals(
    canonicalUrl("https://shop.example/p/1?utm_source=x&id=5#bewertungen"),
    "https://shop.example/p/1?id=5",
  );
  assertEquals(canonicalUrl("ftp://shop.example/p"), null);
  assertEquals(canonicalUrl("http://localhost:54321/rest/v1"), null);
  assertEquals(canonicalUrl("http://192.168.0.1/"), null);
  assertEquals(canonicalUrl("http://user:pw@shop.example/"), null);
  for (
    const h of ["10.0.0.1", "127.0.0.1", "169.254.169.254", "172.20.1.1", "kong", "db.internal", "[::1]"]
  ) {
    assertEquals(isPublicHost(h), false, h);
  }
  assertEquals(isPublicHost("www.example.de"), true);
});

Deno.test("EAN-Prüfziffer", () => {
  assertEquals(isValidGtin("4006381333931"), true);
  assertEquals(isValidGtin("4006381333932"), false);
  assertEquals(isValidGtin("96385074"), true);
  assertEquals(isValidGtin("12345"), false);
});
