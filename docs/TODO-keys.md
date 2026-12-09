# Externe Zugänge, die noch eingerichtet werden müssen

Solange ein Schlüssel fehlt, wird mit einem Mock weitergebaut. Secrets gehören nie ins Repo,
sondern in `app/.env` bzw. `supabase/functions/.env` (Vorlagen: `.env.example`).

| Dienst | Wofür | Ab Meilenstein | Was du tun musst | Status |
| --- | --- | --- | --- | --- |
| Supabase (Cloud, Frankfurt) | Staging/Produktion | vor erstem Test auf Gerät | Projekte „wishlo-staging“ und „wishlo-prod“ in Region eu-central-1 anlegen | offen |
| Apple Sign-In | Login | 2 | Apple-Developer-Konto, Service-ID + Key, in Supabase Auth eintragen | offen |
| Google Sign-In | Login | 2 | OAuth-Client (iOS, Android, Web) in Google Cloud, in Supabase Auth eintragen | offen |
| Mux | Video-Upload, HLS, Thumbnails | 3 | Konto anlegen, Access Token (ID + Secret), Webhook-Secret | offen |
| idealo | Preisvergleich | 6 | Zugangsdaten + Bedingungen (Abruflimits, Pflicht-Hinweise) festhalten | offen |
| Stripe Connect | Geldtopf, Auszahlung | 7 | Plattform-Konto, Connect (Express) aktivieren, Webhook-Secret; **PayPal früh beantragen** | offen |
| Firebase (FCM) | Push | 8 | Firebase-Projekt, APNs-Key hochladen, Service-Account-JSON | offen |
| Moderations-Dienst (z. B. Hive) | Video-Prüfung | 4 | Anbieter wählen, API-Key | offen |
| PostHog | Analytics | 9 | Projekt (EU-Cloud), Projekt-Key | offen |
| Sentry | Absturzberichte | 9 | Projekt (EU-Region), DSN | offen |

## Zu prüfen

- Stripe-Gebühren in `payment_fee_config` (Startwerte: Karte/Wallets 1,5 % + 0,25 €, SEPA 0,35 €,
  PayPal deaktiviert) mit dem echten Stripe-Vertrag abgleichen.
