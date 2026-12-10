# Wishlo

Social-Gifting-App: vertikaler Video-Feed mit Geschenkideen, Wunschprofile, Kinder-Wunschlisten
und Geschenkgruppen mit Geldtopf. Spezifikation: [`docs/SPEC.md`](docs/SPEC.md),
Arbeitsregeln: [`CLAUDE.md`](CLAUDE.md).

## Voraussetzungen

- Flutter (stable), Docker, [Supabase CLI](https://supabase.com/docs/guides/local-development)

## Lokal starten

```bash
supabase start          # Postgres, Auth, Storage, Realtime lokal (Docker)
supabase db reset       # Migrationen + seed.sql neu einspielen
supabase test db        # pgTAP-Tests (RLS)
```

```bash
cd app
cp .env.example .env    # Key aus `supabase status` eintragen
flutter pub get
dart run build_runner build
flutter run --dart-define-from-file=.env
```

Testkonten aus `supabase/seed.sql` (Passwort `wishlo-dev-123`): `anna@`, `carla@`, `david@`,
`eva@example.com`.

## Tests

```bash
supabase test db                 # Datenbank / RLS
cd app && flutter analyze && flutter test
cd web && npm test && npm run lint
```

## Web-Ansicht für geteilte Listen

```bash
cd web
cp .env.example .env.local   # URL + öffentlichen Schlüssel aus `supabase status`
npm install
npm run dev                  # http://localhost:3000/l/<token>
```

Seed-Link zum Ausprobieren:
`http://localhost:3000/l/seed-share-token-ben-birthday-2027-0123456789abcdef`.
Die App baut Links aus `SHARE_BASE_URL` (in `app/.env`), lokal z. B. `http://localhost:3000`.

Ohne Konto zeigt die Web-Ansicht nur eine Vorschau (Name, Anlass, Wünsche mit Bild und Titel) und
„In der App ansehen“ (`wishlo://app/l/<token>`). Preise, Notizen, Budget und Reservieren gibt es nach
der Anmeldung in der App; ein Link, der vor dem Login geöffnet wurde, wird danach automatisch geöffnet.
Auf Android lässt sich das testen mit:

```bash
adb shell am start -a android.intent.action.VIEW -d "wishlo://app/l/seed-share-token-ben-birthday-2027-0123456789abcdef"
```

## Geschenkgruppen und Zahlung (lokal, ohne Stripe)

Ohne `STRIPE_SECRET_KEY` läuft Stripe als Mock: Der Checkout öffnet die Test-Seite
`http://localhost:3000/pay/mock/<session>` (dafür `NEXT_PUBLIC_ENABLE_MOCK_PAY=1` in `web/.env.local`),
dort „Zahlung erfolgreich“, „Lastschrift“ oder „Abbrechen“ wählen. Auszahlungskonten gelten im Mock
sofort als geprüft, Auszahlungen und Erstattungen gelingen sofort.

```bash
supabase functions serve --env-file supabase/functions/.env   # payments, stripe-webhook, connect, payouts, group-jobs, push-dispatch
cd web && npm run build && npm start
```

Seed-Einladungen (als Gast im Browser oder in der App unter `/g/<token>`):
`http://localhost:3000/g/seed-invite-ben-fernglas-0123456789abcdef` (für Ben, Organisator David) und
`http://localhost:3000/g/seed-invite-anna-espresso-0123456789abcdef` (für Anna – mit Annas Konto nicht
sichtbar). Fristen, Erinnerungen und offene Erstattungen erledigt `group-jobs`; lokal per

```bash
curl -X POST http://127.0.0.1:54321/functions/v1/group-jobs -H "Authorization: Bearer <service_role key>"
```

## Chat und Push (lokal, ohne Firebase)

Seed-Chats: Carla ↔ Anna (Einzelchat), „Weihnachtswichteln“ (Carla, David, Anna) und die
Geschenkgruppen-Chats (Anna sieht den Chat der Gruppe für sie nicht). Pushes landen in `push_outbox`;
ohne `FCM_SERVICE_ACCOUNT_JSON` gibt `push-dispatch` sie nur im Log aus:

```bash
curl -X POST http://127.0.0.1:54321/functions/v1/push-dispatch -H "Authorization: Bearer <service_role key>"
```

Push in der App einschalten: Firebase-Werte in `app/.env` (siehe `app/.env.example` und
`docs/TODO-keys.md`).

## Admin-Ansicht und Konto löschen

Die Melden-Warteschlange liegt unter `http://localhost:3000/admin` (Web-Ansicht starten wie oben).
Seed-Admin: `admin@example.com`, Passwort `wishlo-dev-123`. Andere Konten sehen „keine Admin-Rechte“.

Konto löschen und Datenexport gibt es in der App unter Profil → Zahnrad. Lokal braucht das
`supabase functions serve` (Funktion `delete-account`). Carlas Konto ist absichtlich blockiert
(sie organisiert eine Gruppe mit Geld).

Ohne `POSTHOG_KEY` und `SENTRY_DSN` laufen Analytics und Fehlerberichte als Mock (nur Log).

## Suche und Produktseite

Die Lupe oben im Feed öffnet die Suche (Personen, Geschenke, Videos). Mit den Seed-Daten z. B. als
Carla „an" (findet Anna) oder „espresso" (Geschenk) suchen. Im Tab „Freunde" lässt sich ein einzelner
Freund auswählen; „Für wen?" zeigt nach der Personenwahl eine Einschätzung, ob es passt. Details in
`docs/DECISIONS.md`.

## Demo ohne Backend

`app/demo/main_demo.dart` startet die App mit festen Beispieldaten im Speicher (du bist Anna, Kind Ben,
Freunde Carla und David). Kein Supabase, keine Schlüssel nötig:

```bash
cd app
flutter create --platforms=web .   # einmalig, falls der web-Ordner fehlt
flutter run -d chrome -t demo/main_demo.dart
```

## Struktur

```
app/                 Flutter-App (Riverpod, go_router, i18n DE/EN)
supabase/migrations  Schema, RLS, Funktionen
supabase/tests       pgTAP-Tests
supabase/seed.sql    Testdaten
web/                 Next.js-Ansicht geteilter Wunschlisten
docs/                Spezifikation, Entscheidungen, offene Schlüssel
```

### Edge Functions testen

```bash
cd supabase/functions && deno test
```

Lokal starten (ohne Mux-Schlüssel im Mock-Modus: Uploads werden sofort geprüft und live gestellt):

```bash
supabase functions serve --env-file supabase/functions/.env
```
