// Alle Texte der Web-Ansicht. Deutsch zuerst, Englisch vorbereitet.
const de = {
  appName: "Wishlo",
  metaTitle: (name: string) => `Wunschliste von ${name}`,
  defaultListTitle: "Wünsche",
  listHeading: (name: string, title: string) => `${title} von ${name}`,
  budget: (amount: string) => `Budget bis ${amount}`,
  priceFrom: (amount: string) => `ab ${amount}`,
  priceUnknown: "Preis noch unbekannt",
  topWish: "Wünscht sich sehr",
  birthdayIn: (days: number) =>
    days === 0 ? "Hat heute Geburtstag" : days === 1 ? "Geburtstag morgen" : `Geburtstag in ${days} Tagen`,
  expiresOn: (date: string) => `Link gültig bis ${date}`,
  statusFree: "Frei",
  statusReserved: "Reserviert",
  statusReservedBy: (name: string) => `Reserviert von ${name}`,
  statusMine: "Von dir reserviert",
  give: "Ich schenke das",
  cancel: "Reservierung zurücknehmen",
  print: "Drucken oder als PDF sichern",
  printHint: "Tipp: Im Druckdialog „Als PDF speichern“ wählen.",
  intro: (name: string) =>
    `Hier siehst du, was sich ${name} wünscht. Reserviere ein Geschenk, damit niemand dasselbe kauft. Du brauchst dafür keine App.`,
  empty: "Auf dieser Liste steht gerade nichts.",
  formTitle: (title: string) => `„${title}“ reservieren`,
  formName: "Dein Name",
  formNameHint: "So sehen die anderen, wer es schenkt.",
  formEmail: "Deine E-Mail",
  formEmailHint: "Nur für Rückfragen. Andere sehen sie nicht.",
  formSubmit: "Verbindlich reservieren",
  formCancel: "Abbrechen",
  reservedDone: "Reserviert. Danke! Auf diesem Gerät kannst du die Reservierung wieder zurücknehmen.",
  cancelDone: "Reservierung zurückgenommen.",
  errNotFound: "Diese Liste gibt es nicht mehr, oder der Link ist abgelaufen.",
  errConflict: "Das hat gerade jemand anderes reserviert.",
  errRateLimit: "Gerade gehen zu viele Reservierungen ein. Versuch es in einer Stunde noch einmal.",
  errName: "Bitte gib deinen Namen an.",
  errEmail: "Bitte gib eine gültige E-Mail-Adresse an.",
  errGeneric: "Das hat nicht geklappt. Bitte versuch es noch einmal.",
  cheapestAt: (merchant: string) => `Am günstigsten bei ${merchant}`,
  toShop: "Zum Shop",
  affiliateNote:
    "Links zu Shops sind Affiliate-Links (Anzeige): Kaufst du darüber, erhält Wishlo eventuell eine Provision. Dein Preis ändert sich nicht.",
  errOfferGone: "Das Angebot hat sich geändert. Lade die Seite neu für aktuelle Preise.",
  notFoundTitle: "Liste nicht gefunden",
  notFoundBody: "Der Link ist abgelaufen oder wurde zurückgezogen. Frag am besten direkt nach einem neuen Link.",
  footer: "Wunschlisten zum Teilen – mit Wishlo",
  printFooter: (date: string) => `Stand: ${date}`,
  occasions: {
    birthday: "Geburtstag",
    christmas: "Weihnachten",
    easter: "Ostern",
    communion: "Kommunion/Konfirmation",
    wedding: "Hochzeit",
    other: "Anderer Anlass",
  } as Record<string, string>,
};

export type Messages = typeof de;

const en: Messages = {
  ...de,
  metaTitle: (name) => `${name}'s wishlist`,
  defaultListTitle: "Wishes",
  listHeading: (name, title) => `${title} of ${name}`,
  budget: (amount) => `Budget up to ${amount}`,
  priceFrom: (amount) => `from ${amount}`,
  priceUnknown: "Price not known yet",
  topWish: "Really wants this",
  birthdayIn: (days) =>
    days === 0 ? "Birthday today" : days === 1 ? "Birthday tomorrow" : `Birthday in ${days} days`,
  expiresOn: (date) => `Link valid until ${date}`,
  statusFree: "Available",
  statusReserved: "Reserved",
  statusReservedBy: (name) => `Reserved by ${name}`,
  statusMine: "Reserved by you",
  give: "I'll give this",
  cancel: "Cancel reservation",
  print: "Print or save as PDF",
  printHint: "Tip: choose “Save as PDF” in the print dialog.",
  intro: (name) =>
    `This is what ${name} is wishing for. Reserve a gift so nobody buys the same thing. No app needed.`,
  empty: "Nothing on this list right now.",
  formTitle: (title) => `Reserve “${title}”`,
  formName: "Your name",
  formNameHint: "So others can see who is giving it.",
  formEmail: "Your email",
  formEmailHint: "Only for questions. Others can't see it.",
  formSubmit: "Reserve",
  formCancel: "Cancel",
  reservedDone: "Reserved. Thank you! You can cancel it again on this device.",
  cancelDone: "Reservation cancelled.",
  errNotFound: "This list no longer exists or the link has expired.",
  errConflict: "Someone else just reserved this.",
  errRateLimit: "Too many reservations right now. Please try again in an hour.",
  errName: "Please enter your name.",
  errEmail: "Please enter a valid email address.",
  errGeneric: "That didn't work. Please try again.",
  cheapestAt: (merchant) => `Cheapest at ${merchant}`,
  toShop: "Go to shop",
  affiliateNote:
    "Shop links are affiliate links (ad): if you buy through them, Wishlo may earn a commission. Your price stays the same.",
  errOfferGone: "This offer has changed. Reload the page for current prices.",
  notFoundTitle: "List not found",
  notFoundBody: "The link has expired or was revoked. Ask for a new link.",
  footer: "Shareable wishlists – by Wishlo",
  printFooter: (date) => `As of ${date}`,
  occasions: {
    birthday: "Birthday",
    christmas: "Christmas",
    easter: "Easter",
    communion: "Communion/Confirmation",
    wedding: "Wedding",
    other: "Other occasion",
  },
};

export const messages = { de, en } as const;
export type Locale = keyof typeof messages;

export function pickLocale(acceptLanguage: string | null | undefined): Locale {
  // Deutsch ist Standard; Englisch nur, wenn es klar bevorzugt wird.
  const first = (acceptLanguage ?? "").split(",")[0]?.trim().toLowerCase() ?? "";
  return first.startsWith("en") ? "en" : "de";
}
