# Externe Zugänge, die noch eingerichtet werden müssen

Solange ein Schlüssel fehlt, wird mit einem Mock weitergebaut. Secrets gehören nie ins Repo,
sondern in `app/.env` bzw. `supabase/functions/.env` (Vorlagen: `.env.example`).

| Dienst | Wofür | Ab Meilenstein | Was du tun musst | Status |
| --- | --- | --- | --- | --- |
| Supabase (Cloud, Frankfurt) | Staging/Produktion | vor erstem Test auf Gerät | Projekte „wishlo-staging“ und „wishlo-prod“ in Region eu-central-1 anlegen | offen |
| Apple Sign-In | Login | 2 | Apple-Developer-Konto, Capability „Sign in with Apple“, Service-ID + Key in Supabase Auth (`[auth.external.apple]`); danach `APPLE_SIGN_IN_ENABLED=true` in `app/.env` | offen (Button deaktiviert) |
| Google Sign-In | Login | 2 | OAuth-Clients (iOS, Android, Web) in Google Cloud; Web-Client in Supabase Auth (`SUPABASE_AUTH_EXTERNAL_GOOGLE_CLIENT_ID/_SECRET`, Provider in `config.jsonc` aktivieren); `GOOGLE_WEB_CLIENT_ID` + `GOOGLE_IOS_CLIENT_ID` in `app/.env`, iOS-URL-Scheme in `Info.plist` | offen (Button deaktiviert) |
| Mux | Video-Upload, HLS, Thumbnails | 3 | Konto anlegen, Access Token (ID + Secret), Webhook-Secret | offen |
| idealo | Preisvergleich | 6 | Zugangsdaten + Bedingungen (Abruflimits, Pflicht-Hinweise) festhalten | offen |
| Stripe Connect | Geldtopf, Auszahlung | 7 | Plattform-Konto, Connect (Express) aktivieren, Webhook-Secret; **PayPal früh beantragen** | offen |
| Firebase (FCM) | Push | 8 | Firebase-Projekt, APNs-Key hochladen, Service-Account-JSON | offen |
| Moderations-Dienst (z. B. Hive) | Video-Prüfung | 4 | Anbieter wählen, API-Key | offen |
| PostHog | Analytics | 9 | Projekt (EU-Cloud), Projekt-Key | offen |
| Sentry | Absturzberichte | 9 | Projekt (EU-Region), DSN | offen |

## Zu prüfen

- E-Mail-Versand (SMTP, z. B. Postmark/Resend mit EU-Region) für den Login-Code in der Cloud einrichten;
  lokal landen die Mails in Mailpit (http://127.0.0.1:54324).

- Stripe-Gebühren in `payment_fee_config` (Startwerte: Karte/Wallets 1,5 % + 0,25 €, SEPA 0,35 €,
  PayPal deaktiviert) mit dem echten Stripe-Vertrag abgleichen.
