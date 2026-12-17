# Wishlo – Anweisungen für Claude Code

Wishlo (Arbeitstitel) ist eine Social-Gifting-App: ein vertikaler Video-Feed mit Geschenkideen. Likes landen im Wunschprofil, Freunde sehen es, gründen eine Geschenkgruppe, sammeln dort Geld und kaufen beim günstigsten Händler.

Die vollständige Produktspezifikation liegt in `docs/SPEC.md`. Sie ist die Quelle der Wahrheit. Bei Widerspruch zwischen dieser Datei und SPEC.md gilt SPEC.md; frag nach, wenn etwas unklar ist.

## Stack (fest entschieden, nicht ändern)

- **App:** Flutter (Dart), handgeschriebener Code, **kein FlutterFlow**. iOS + Android aus einer Codebasis.
- **State:** Riverpod (mit Code-Generierung). **Navigation:** go_router.
- **Backend:** Supabase – Postgres, Auth, Row Level Security, Storage, Realtime, Edge Functions (TypeScript/Deno). Region EU (Frankfurt).
- **Video:** Mux (Upload, HLS-Auslieferung, Thumbnails). Player: `video_player` oder `media_kit`, die nächsten 2 Videos vorladen.
- **Zahlungen:** Stripe Connect. Die App hält nie selbst Kundengeld.
- **Produkte und Preise:** Kein Katalog. Produkte entstehen nur aus Shop-Links, die beim Upload angegeben werden. Preise werden nie von Hand eingetragen, sondern per Edge Function von der Shop-Seite ausgelesen (Amazon über die offizielle Schnittstelle) und täglich aktualisiert; nie direkt aus der App. Preise ohne Versand, angezeigt mit „zzgl. Versand". Kein idealo.
- **Affiliate:** Netzwerk hinter einer Abstraktion (`supabase/functions/_shared/affiliate.ts`, Skimlinks/Sovrn/Mock), Amazon mit eigenem Partner-Tag. Klicks laufen über die Edge Function `shop-click` (SubID = Klick-ID).
- **Push:** Firebase Cloud Messaging.
- **Web-Ansicht für geteilte Listen:** Next.js, eigener Ordner `web/`, erst ab Meilenstein 5.
- **Analytics/Fehler:** PostHog, Sentry.

## Repo-Struktur

```
app/                      Flutter-App
  lib/
    core/                 Theme, Router, Supabase-Client, Fehler, i18n
    features/
      auth/ profile/ kids/ feed/ upload/ wishlist/
      gift_group/ payments/ chat/ settings/
        data/             Repositories, DTOs
        domain/           Modelle, Logik
        presentation/     Screens, Widgets, Provider
  test/
supabase/
  migrations/             SQL-Migrationen (Schema, RLS, Funktionen)
  functions/              Edge Functions
  seed.sql                Testdaten
web/                      Next.js (später)
docs/SPEC.md              Produktspezifikation
```

## Unverrückbare Regeln

1. **Das Profil ist der zentrale Akteur, nicht das Konto.** Likes, Wunschlisten, Gruppen hängen an `profile_id`. Ein Konto hat ein Hauptprofil und beliebig viele Kinder-Unterprofile. Kinder haben kein Login; die Eltern bedienen das Kinderprofil.
2. **Der Beschenkte sieht nie, was für ihn geplant wird.** Geschenkgruppen, Reservierungen und Zahlungen, bei denen er Empfänger ist, sind für ihn per RLS unlesbar. Dafür gibt es Tests.
3. **Geschäftslogik gehört ins Backend.** Zahlungen, Reservierungen, Zielbetrag-Berechnung, Preisabfragen und Sichtbarkeit laufen in Edge Functions bzw. Postgres-Funktionen + RLS, nie nur in der App.
4. **Geld:** Beträge immer als Integer in Cent. Servicegebühr = exakt die Stripe-Gebühr der Zahlungsart des Einzahlers, getrennt angezeigt. Die Stripe-Auszahlungskosten an den Organisator (2,00 € aktives Konto im Auszahlungsmonat + 0,25 % + 0,10 € pro Auszahlung) werden beim Festlegen des Zielbetrags eingerechnet. Die Werte stehen in einer Konfigurationstabelle, nicht im Code.
5. **Organisator:** Wer eine Gruppe startet, ist Organisator und Empfänger der Auszahlung (Stripe Connect Express-Konto mit KYC). Rolle ist übertragbar. Kein Kauf direkt in der App.
6. **Kinderprofile:** nie öffentlich, kein Kommentieren, kein Upload, kein Chat. Lesbar nur für Manager und per gültigem `share_token`.
7. **Alle Texte über i18n** (Deutsch zuerst, Englisch vorbereitet). Keine hart codierten Strings in Widgets.
8. **Secrets nie ins Repo.** `.env` / `--dart-define`, `.env.example` pflegen.
9. **Keine Nachbildung von Instagram/TikTok-Design** über das Grundmuster „vertikaler Feed" hinaus. Eigenes Design.

## Bauen in Meilensteinen

Arbeite Meilenstein für Meilenstein. Jeder endet mit lauffähiger App, grünen Tests und einem Commit. Vor jedem Meilenstein kurz den Plan zeigen und auf mein OK warten.

1. **Fundament:** Flutter-Projekt, Ordnerstruktur, Theme, Router, i18n, Supabase lokal (`supabase start`), komplettes Datenbankschema aus SPEC.md (Abschnitt Datenmodell) als Migrationen inkl. RLS, Seed-Daten, RLS-Tests (pgTAP).
2. **Konto und Profile:** Login (E-Mail, Apple, Google), Onboarding unter 60 s (Name, Geburtstag, 3–5 Interessen), Hauptprofil bearbeiten, Kinder-Unterprofil anlegen, Profilwechsel oben im Feed mit farbigem Rahmen, Freundschaften (Anfrage/Bestätigung).
3. **Video-Feed:** Mux-Integration, vertikaler Vollbild-Feed mit Vorladen, Reaktionen (Like, „hab ich schon", „nicht mein Ding", Speichern mit Ordnern, Teilen, „für jemanden vormerken"), Kommentare (eine Ebene Antworten, melden), Produktkarte mit „Preis ab". Tabs „Für dich" und „Freunde". Kinderprofil zeigt nur passende Altersgruppe. Einfache regelbasierte Feed-Gewichtung in Postgres.
4. **Upload:** Aufnahme/Galerie (max. 60 s, Hochformat), kürzen, Cover, Produkt per Link verknüpfen, Tags, Werbe-Label, Status `processing → review → live`. Automatische Moderation als Stub mit klarer Schnittstelle.
5. **Wunschprofil und Kinderliste:** Tabs Wünsche / Hab ich schon / Meine Videos / Gespeichert, Priorität + Notiz, Besucheransicht mit Filtern und Reservieren (für den Inhaber unsichtbar). Kinder-Wunschlisten, mehrere Listen pro Kind, Budget, Teilen-Link mit Token und Ablauf. Next.js-Web-Ansicht für geteilte Listen.
6. **Preisvergleich:** Preise aus den Shop-Links (siehe Creator-Programm), Angebotsliste mit Affiliate-Links, „Wo am günstigsten?".
7. **Geschenkgruppen und Zahlung:** Gruppe starten, einladen (App, Kontakte, Link; Gastzugang mit E-Mail), Zielbetrag + Aufteilung + Frist, Einzahlung über Stripe (Apple Pay, Google Pay, Karte, SEPA), Fortschrittsbalken (Realtime), Erinnerungen, Auszahlung an Organisator, Beleg-Upload, Rückerstattung bei Überschuss oder verfehltem Ziel. Stripe-Webhooks in einer Edge Function, idempotent.
8. **Chat:** Einzel-, Gruppen- und Geschenkgruppen-Chat über Realtime; Text, Bilder, Videos, geteilte Feed-Videos und Produkte als Karten, Lesebestätigung, Tipp-Anzeige, löschen, blockieren, melden. Push über FCM.
9. **Feinschliff:** Konto löschen in der App, Datenexport, Melden-Warteschlange (einfache Admin-Ansicht), PostHog-Events für die MVP-Kennzahlen aus SPEC.md, Sentry.

## Creator-Programm (nach M9)

Umgesetzt in 8 Schritten (Details in `docs/DECISIONS.md`, Einrichtung in `docs/TODO-keys.md`):

- **Upload nur für Creator und Admin.** Creator bewerben sich; das Wishlo-Konto (Admin) lädt über denselben Weg hoch, ohne Prüfung.
- **Videoart:** `wishlo` = Preisvergleich mit Wishlo-Affiliate-Links; `sponsored` = Kooperation des Creators, Link bleibt unverändert, kein Preisvergleich, Kennzeichnung Pflicht.
- **Prüfung** im Web-Admin (Next.js, `web/`): freigeben oder ablehnen mit Grund; ab 3 Meldungen geht ein Video offline zurück in die Prüfung.
- **Provision:** Creator bekommen 70 % der Netto-Provision ihrer Videos (`creators.commission_bp`), Auszahlung über Stripe Connect Express nach Rückgabefrist und Mindestbetrag. Amazon-Provision wird nicht zugeordnet.
- **Ranking:** anonyme Verhaltensdaten je Video ergeben einen Qualitätswert; persönliche Sehhistorie und Klicks mit Profilbezug nur mit Einwilligung (serverseitig geprüft).
- **Schreiben auf Klicks, Umsätze, Preise nur über Edge Functions (Service-Rolle).** Creator sehen nur eigene Daten.
- **DSA:** Meldungen mit Zeitstempel, Status und Verlauf; „Meine Meldungen" in der App; Transparenzzahlen im Web-Admin.
- Vorbereitet, nicht aktiv: KI-Prüfung, Vertrauensstufen (direkt live nach 10 problemlosen Videos, mit Stichproben), Verwarnungen.

## Qualität

- Tests: RLS-Regeln (pgTAP), Geldberechnung und Gruppenlogik (Unit-Tests), wichtige Screens (Widget-Tests).
- `flutter analyze` ohne Warnungen, `dart format`.
- Kleine, beschreibende Commits auf Deutsch oder Englisch, einheitlich.
- Wenn ein externer Schlüssel fehlt (Mux, Stripe, Affiliate-Netzwerk, Amazon, FCM): mit Mock weiterbauen und in `docs/TODO-keys.md` notieren, was ich einrichten muss.
