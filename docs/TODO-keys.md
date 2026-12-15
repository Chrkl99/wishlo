# Externe Zugänge, die noch eingerichtet werden müssen

Solange ein Schlüssel fehlt, wird mit einem Mock weitergebaut. Secrets gehören nie ins Repo,
sondern in `app/.env` bzw. `supabase/functions/.env` (Vorlagen: `.env.example`).

| Dienst | Wofür | Ab Meilenstein | Was du tun musst | Status |
| --- | --- | --- | --- | --- |
| Supabase (Cloud, Frankfurt) | Staging/Produktion | vor erstem Test auf Gerät | Projekte „wishlo-staging“ und „wishlo-prod“ in Region eu-central-1 anlegen | offen |
| Apple Sign-In | Login | 2 | Apple-Developer-Konto, Capability „Sign in with Apple“, Service-ID + Key in Supabase Auth (`[auth.external.apple]`); danach `APPLE_SIGN_IN_ENABLED=true` in `app/.env` | offen (Button deaktiviert) |
| Google Sign-In | Login | 2 | OAuth-Clients (iOS, Android, Web) in Google Cloud; Web-Client in Supabase Auth (`SUPABASE_AUTH_EXTERNAL_GOOGLE_CLIENT_ID/_SECRET`, Provider in `config.jsonc` aktivieren); `GOOGLE_WEB_CLIENT_ID` + `GOOGLE_IOS_CLIENT_ID` in `app/.env`, iOS-URL-Scheme in `Info.plist` | offen (Button deaktiviert) |
| Mux | Video-Upload, HLS, Thumbnails | 3 | Konto (Region EU), Access Token (ID + Secret), Webhook auf `…/functions/v1/mux-webhook` mit Secret `MUX_WEBHOOK_SECRET`. Dazu `MUX_TOKEN_ID`/`MUX_TOKEN_SECRET` in die Function-Secrets. Bis dahin läuft `create-upload` im Mock-Modus (keine Datei, Video wird sofort geprüft) und Seed-Videos spielen ein Testvideo (`MOCK_VIDEO_URL`) | offen (Upload, Schnitt per Clip und Webhook fertig; mit echtem Konto testen) |
| ~~idealo~~ | – | – | entfällt seit Creator-Programm Schritt 4: Preise kommen aus den Shop-Links der Videos | – |
| Stripe Connect | Geldtopf, Auszahlung | 7 | Plattform-Konto (EU), Connect **Express** aktivieren (Land DE, Auszahlungsplan täglich), `STRIPE_SECRET_KEY` und `STRIPE_WEBHOOK_SECRET` als Function-Secrets. Webhook-Endpunkt `…/functions/v1/stripe-webhook` mit den Ereignissen `checkout.session.completed`, `checkout.session.async_payment_succeeded`, `checkout.session.async_payment_failed`, `checkout.session.expired`, `refund.created`, `refund.updated`, `refund.failed`, `account.updated` (inkl. Connect-Konten). Functions mit `--no-verify-jwt` deployen (`stripe-webhook`, `payments`). Apple Pay: Domain der Web-Ansicht in Stripe verifizieren. **PayPal früh beantragen** | offen (Mock: Test-Checkout-Seite, Konten sofort geprüft) |
| Firebase (FCM) | Push | 8 | Firebase-Projekt anlegen, Android-App (`app.wishlo`) und iOS-App registrieren, **APNs-Auth-Key** (.p8) in Firebase hochladen. Service-Account (Rolle „Firebase Cloud Messaging API Admin“) als JSON in das Function-Secret `FCM_SERVICE_ACCOUNT_JSON`. In `app/.env`: `FIREBASE_API_KEY`, `FIREBASE_PROJECT_ID`, `FIREBASE_MESSAGING_SENDER_ID`, `FIREBASE_ANDROID_APP_ID`, `FIREBASE_IOS_APP_ID`, `FIREBASE_IOS_BUNDLE_ID`. iOS: Capability „Push Notifications“ und Background Mode „Remote notifications“ in Xcode | offen (Mock: Pushes werden nur protokolliert, die App registriert kein Gerät) |
| Moderations-Dienst (z. B. Hive) | Video-Prüfung | 4 | Anbieter wählen, API-Key (`MODERATION_API_KEY`); neue Klasse hinter `ModerationProvider` in `_shared/moderation.ts` | offen (Stub: Wortliste + Format-Regeln) |
| PostHog | Analytics | 9 | Projekt in der EU-Cloud anlegen. Projekt-Key in `app/.env` (`POSTHOG_KEY`, `POSTHOG_HOST=https://eu.i.posthog.com`) und in der Web-Ansicht (`POSTHOG_KEY`, `POSTHOG_HOST`, nur serverseitig). Dashboards für die MVP-Kennzahlen aus den Events in `docs/DECISIONS.md` (M9) anlegen | offen (Mock: Events nur im Debug-Log) |
| Sentry | Absturzberichte | 9 | Organisation in der EU-Region (de.sentry.io), drei Projekte (Flutter, Deno, Next.js). DSNs: `SENTRY_DSN` in `app/.env`, `SENTRY_DSN` als Function-Secret, `NEXT_PUBLIC_SENTRY_DSN` im Web; jeweils `SENTRY_ENVIRONMENT` (staging/production) | offen (Mock: Fehler nur im Log) |

## Zu prüfen

- **Creator-Richtlinien und Nutzungsbedingungen** (`creatorGuidelinesText`, `creatorTermsText` in
  `app/lib/core/i18n/arb/app_*.arb`) sind Entwürfe: anwaltlich prüfen lassen (Lizenz für App und Werbung,
  Provision, Kündigung, Steuern). Bei jeder inhaltlichen Änderung die Fassung in `app_settings`
  (`creator_guidelines_version`, `creator_terms_version`) hochsetzen.

- Werbekennzeichnung der Shop-Links („Anzeige“ + Affiliate-Hinweis) anwaltlich prüfen lassen.

- Mux mit echtem Konto prüfen: Direct Upload (CORS-Origin, `passthrough` = Video-ID), Clip-Erzeugung
  über `input: mux://assets/<id>` mit `start_time`/`end_time` und das `:clip`-Suffix im Webhook.
- Produkt per Link: manche Shops blockieren Server-Abrufe oder liefern ohne JavaScript kaum Daten.
  Langfristig besser über Händler-Feeds des Affiliate-Netzwerks anreichern (Schritt 6).

- Eigene Domain für geteilte Links festlegen (`SHARE_BASE_URL`, Platzhalter `wishlo.app`) und die
  Web-Ansicht `web/` dort hosten (z. B. Vercel mit Region Frankfurt). Dort `NEXT_PUBLIC_SUPABASE_URL` und
  `NEXT_PUBLIC_SUPABASE_ANON_KEY` (öffentlicher Schlüssel, nie Service-Role) setzen.
- E-Mail-Versand (SMTP, z. B. Postmark/Resend mit EU-Region) für den Login-Code in der Cloud einrichten;
  lokal landen die Mails in Mailpit (http://127.0.0.1:54324).

- Stripe-Gebühren in `payment_fee_config` (Startwerte: Karte/Wallets 1,5 % + 0,25 €, SEPA 0,35 €,
  PayPal deaktiviert) mit dem echten Stripe-Vertrag abgleichen.

## Geschenkgruppen (M7)

- **Zeitplaner für `group-jobs`:** stündlich `POST …/functions/v1/group-jobs` mit
  `Authorization: Bearer <CRON_SECRET>` (z. B. `pg_cron` + `pg_net` in Supabase oder ein externer
  Scheduler). Schließt abgelaufene Gruppen (Erstattung), legt Erinnerungen an, stößt offene Erstattungen an.
- `PUBLIC_WEB_URL` (Function-Secret) = Domain der Web-Ansicht, z. B. `https://wishlo.app`.
- In der Web-Ansicht in Produktion `NEXT_PUBLIC_ENABLE_MOCK_PAY` **leer lassen**.
- **E-Mails an Gäste** (Zahlungsbestätigung kommt von Stripe; Erinnerungen und „Ziel verfehlt –
  Geld kommt zurück“ brauchen SMTP, siehe oben). Bis dahin gibt es Erinnerungen nur in der App.
- **Push** für Erinnerungen und „Ziel erreicht“ läuft seit M8 über `push-dispatch` (siehe unten).
- Rechtlich prüfen lassen: Rolle als Plattform bei „Separate Charges and Transfers“, Hinweise im
  Checkout, Widerruf/Erstattung, Aufbewahrung der Belege (Bucket `receipts`).
- App/Universal Links auch für `/g/<token>` (Android-Intent-Filter ist schon da).

## Chat und Push (M8)

- **Zeitplaner für `push-dispatch`:** jede Minute `POST …/functions/v1/push-dispatch` mit
  `Authorization: Bearer <CRON_SECRET>` (z. B. `pg_cron` + `pg_net`). Für sofortige Pushes später
  zusätzlich einen Database-Webhook auf `push_outbox` (Insert) auf dieselbe Funktion legen.
- Deploy: `supabase functions deploy push-dispatch --no-verify-jwt` (ebenso `group-jobs`).
- Den Firebase-Service-Account nur als Function-Secret ablegen, nie in die App.
- Android 13+: die App fragt beim ersten Start nach der Push-Erlaubnis; auf einem echten Gerät mit
  Firebase-Werten testen (im Emulator nur mit Google-Play-Image).
- Chat-Medien (`chat-media`) sind privat; Aufbewahrung/Löschung mit dem Datenschutzkonzept klären
  (Konto löschen kommt in M9).

## Teilen-Links → App

- Domain festlegen (Platzhalter `wishlo.app`: `manifestPlaceholders["shareHost"]` in
  `app/android/app/build.gradle.kts`, `SHARE_BASE_URL` in `app/.env`).
- Android App Links: `https://<domain>/.well-known/assetlinks.json` mit Paketname und SHA-256 des
  Signaturzertifikats ausliefern (z. B. aus `web/public/.well-known/`).
- iOS Universal Links: Capability „Associated Domains“ (`applinks:<domain>`) im Xcode-Projekt anlegen
  (braucht Apple-Developer-Team) und `apple-app-site-association` unter `/.well-known/` ausliefern.
  Bis dahin funktioniert auf iOS nur `wishlo://app/l/<token>`.
- Nach Store-Veröffentlichung in der Web-Ansicht setzen: `NEXT_PUBLIC_IOS_APP_URL`,
  `NEXT_PUBLIC_ANDROID_APP_URL`, `NEXT_PUBLIC_IOS_APP_ID` (Smart-App-Banner).

## Feinschliff (M9)

- **Admins festlegen:** In der Cloud-Datenbank `update public.accounts set is_admin = true where id = '<auth-user-id>';`
  (nicht über die App möglich). Die Admin-Seite liegt unter `<web-domain>/admin`.
- **`group-jobs`** räumt jetzt auch die Datei-Warteschlange `media_cleanup` auf; der stündliche Zeitplaner
  (siehe M7) reicht. Für Mux-Assets braucht die Funktion `MUX_TOKEN_ID`/`MUX_TOKEN_SECRET`.
- **Rechtlich prüfen lassen:** Datenschutzerklärung (PostHog, Sentry, Einwilligungstext in der App),
  Aufbewahrungsfristen für Zahlungsdaten trotz Kontolöschung (Platzhalter-Profile, Stripe-Belege),
  Moderations- und Einspruchsverfahren nach DSA, Impressum/Kontakt für Meldungen.
- Für Kontolöschung über Apple-Login: Apple verlangt das Widerrufen des Tokens (`/auth/revoke`), sobald
  Apple Sign-In aktiv ist – dann in `delete-account` ergänzen.

## Creator-Programm, Schritt 3: Upload mit Shop-Links

- **Amazon-Preise:** Für Wishlo-Videos mit Amazon-Links braucht `shop-links` einen Zugang zur
  offiziellen Amazon-Schnittstelle (Product Advertising API 5.0 bzw. deren Nachfolger – vor dem
  Einrichten prüfen, welche Schnittstelle Amazon für neue Partner aktuell anbietet und welche
  Mindestumsätze dafür gelten). Benötigt: Partner-Tag, Access-Key, Secret-Key als Function-Secrets
  (`AMAZON_PARTNER_TAG`, `AMAZON_ACCESS_KEY`, `AMAZON_SECRET_KEY`). Die Anbindung selbst ist noch ein
  Platzhalter (`_shared/amazon.ts`, Schnittstelle `AmazonSource`) – bis dahin erhalten Amazon-Links den
  Hinweis „Amazon-Preise sind noch nicht freigeschaltet“. Amazon-Seiten werden nie direkt gelesen.
- **`ALLOW_MOCK_PRICES=1`** nur lokal setzen (feste Beispielpreise für Amazon), nie in Produktion.
- Deploy: `supabase functions deploy shop-links` (mit JWT-Prüfung, nur Creator und Admin dürfen prüfen).
- Viele Shops blockieren Bots oder liefern Preise nur per JavaScript – solche Links bekommen den
  Hinweis „nicht lesbar“. Für bessere Abdeckung später ggf. Händler-Feeds des Affiliate-Netzwerks
  (Schritt 6) nutzen.

## Creator-Programm, Schritt 4: täglicher Preisabruf

- **Zeitplan aktivieren (Supabase Cron):** Die Migration legt den Job `price-refresh` an
  (nachts 1–5 Uhr UTC alle 15 Minuten). Er ruft die Edge Function über `pg_net` auf und braucht:
  1. Erweiterung **pg_net** aktivieren (Dashboard → Database → Extensions).
  2. Im **Vault** zwei Secrets anlegen: `project_url` (z. B. `https://<ref>.supabase.co`) und
     `cron_secret` (gleicher Wert wie das Function-Secret `CRON_SECRET`).
  3. `supabase functions deploy price-refresh --no-verify-jwt`.
  Ohne pg_net/Vault schreibt der Job nur einen Hinweis ins Datenbank-Log und ruft nichts auf.
- **Kontrolle:** `select * from public.price_fetch_log order by started_at desc limit 50;` (nur Admins);
  Einstellungen in `app_settings`: `price_max_age_hours` (36), `price_refresh_batch` (60),
  `price_fetch_log_days` (30).
- **Bot-Erkennung:** Manche Shops sperren Server-Abrufe. Häufen sich Fehler bei einem Shop,
  zeigt das Protokoll das; dann Händler-Feed über das Affiliate-Netzwerk prüfen (Schritt 6).
- **Amazon:** ohne Zugang (siehe Schritt 3) werden Amazon-Preise beim täglichen Abruf ausgeblendet.
- **Rechtlich prüfen lassen:** Angabe „Preis von heute / Stand: Datum“ und „zzgl. Versand“
  (Preisangabenverordnung: Preise inkl. MwSt. wie vom Shop angegeben; Versandkosten nicht bekannt).
