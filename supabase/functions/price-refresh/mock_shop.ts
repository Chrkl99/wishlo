// Nur lokal (ALLOW_MOCK_PRICES=1): Beispiel-Shops der Testdaten liefern eine
// feste Produktseite, damit sich der tägliche Abruf ohne Internet testen lässt.
// Der Preis schwankt je Tag leicht; Adressen mit "ausverkauft" sind nicht
// lieferbar, mit "kaputt" nicht lesbar.

export function isMockShop(host: string): boolean {
  const h = host.toLowerCase();
  return h === "example.com" || h.endsWith(".example") || h.endsWith(".test");
}

export function mockShopPage(url: string, day = new Date().toISOString().slice(0, 10)): string {
  if (url.includes("kaputt")) return "<html><body>Wartungsarbeiten</body></html>";
  const seed = [...`${url}|${day}`].reduce((a, c) => (a * 31 + c.charCodeAt(0)) >>> 0, 7);
  const price = (1999 + (seed % 9000)) / 100;
  const availability = url.includes("ausverkauft") ? "OutOfStock" : "InStock";
  return `<html><head><script type="application/ld+json">${
    JSON.stringify({
      "@type": "Product",
      name: "Testprodukt",
      offers: { "@type": "Offer", price: price.toFixed(2), priceCurrency: "EUR", availability },
    })
  }</script></head></html>`;
}
