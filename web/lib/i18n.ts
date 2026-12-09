// Alle Texte der Web-Ansicht. Deutsch zuerst, Englisch vorbereitet.
const de = {
  appName: "Wishlo",
  metaTitle: (name: string) => `Wunschliste von ${name}`,
  defaultListTitle: "Wünsche",
  listHeading: (name: string, title: string) => `${title} von ${name}`,
  birthdayIn: (days: number) =>
    days === 0 ? "Hat heute Geburtstag" : days === 1 ? "Geburtstag morgen" : `Geburtstag in ${days} Tagen`,
  expiresOn: (date: string) => `Link gültig bis ${date}`,
  intro: (name: string) =>
    `Das wünscht sich ${name}. Preise, Notizen und wer schon was schenkt siehst du in der Wishlo-App – dort reservierst du auch, damit niemand dasselbe kauft.`,
  openInApp: "In der App ansehen",
  openItem: (title: string) => `„${title}“ in der App ansehen`,
  detailsInApp: "Preis & Details in der App",
  noAppYet: "Noch keine App?",
  appStore: "App Store",
  playStore: "Google Play",
  empty: "Auf dieser Liste steht gerade nichts.",
  notFoundTitle: "Liste nicht gefunden",
  notFoundBody: "Der Link ist abgelaufen oder wurde zurückgezogen. Frag am besten direkt nach einem neuen Link.",
  footer: "Wunschlisten zum Teilen – mit Wishlo",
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
  birthdayIn: (days) =>
    days === 0 ? "Birthday today" : days === 1 ? "Birthday tomorrow" : `Birthday in ${days} days`,
  expiresOn: (date) => `Link valid until ${date}`,
  intro: (name) =>
    `This is what ${name} is wishing for. Prices, notes and who is already giving what are in the Wishlo app – reserve there so nobody buys the same thing.`,
  openInApp: "View in the app",
  openItem: (title) => `View “${title}” in the app`,
  detailsInApp: "Price & details in the app",
  noAppYet: "No app yet?",
  empty: "Nothing on this list right now.",
  notFoundTitle: "List not found",
  notFoundBody: "The link has expired or was revoked. Ask for a new link.",
  footer: "Shareable wishlists – by Wishlo",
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
