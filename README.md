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
