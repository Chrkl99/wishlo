# Externe Zugänge, die noch eingerichtet werden müssen

Solange ein Schlüssel fehlt, wird mit einem Mock weitergebaut. Secrets gehören nie ins Repo,
sondern in `app/.env` bzw. `supabase/functions/.env` (Vorlagen: `.env.example`).

| Dienst | Wofür | Ab Meilenstein | Was du tun musst | Status |
| --- | --- | --- | --- | --- |
| Supabase (Cloud, Frankfurt) | Staging/Produktion | vor erstem Test auf Gerät | Projekte „wishlo-staging“ und „wishlo-prod“ in Region eu-central-1 anlegen | offen |
| Apple Sign-In | Login | 2 | Apple-Developer-Konto, Capability „Sign in with Apple“, Service-ID + Key in Supabase Auth (`[auth.external.apple]`); danach `APPLE_SIGN_IN_ENABLED=true` in `app/.env` | offen (Button deaktiviert) |
| Google Sign-In | Login | 2 | OAuth-Clients (iOS, Android, Web) in Google Cloud; Web-Client in Supabase Auth (`SUPABASE_AUTH_EXTERNAL_GOOGLE_CLIENT_ID/_SECRET`, Provider in `config.jsonc` aktivieren); `GOOGLE_WEB_CLIENT_ID` + `GOOGLE_IOS_CLIENT_ID` in `app/.env`, iOS-URL-Scheme in `Info.plist` | offen (Button deaktiviert) |
| Mux | Video-Upload, HLS, Thumbnails | 3 | Konto (Region EU), Access Token (ID + Secret), Webhook auf `…/functions/v1/mux-webhook` mit Secret `MUX_WEBHOOK_SECRET`. Dazu `MUX_TOKEN_ID`/`MUX_TOKEN_SECRET` in die Function-Secrets. Bis dahin läuft `create-upload` im Mock-Modus (keine Datei, Video wird sofort geprüft) und Seed-Videos spielen ein Testvideo (`MOCK_VIDEO_URL`) | offen (Upload, Schnitt per Clip und Webhook fertig; mit echtem Konto testen) |
| idealo | Preisvergleich | 6 | `IDEALO_API_KEY`, `IDEALO_API_URL`, `IDEALO_PARTNER_ID` als Function-Secrets; bis dahin Mock-Angebote | offen |
| Stripe Connect | Geldtopf, Auszahlung | 7 | Plattform-Konto, Connect (Express) aktivieren, Webhook-Secret; **PayPal früh beantragen** | offen |
| Firebase (FCM) | Push | 8 | Firebase-Projekt, APNs-Key hochladen, Service-Account-JSON | offen |
| Moderations-Dienst (z. B. Hive) | Video-Prüfung | 4 | Anbieter wählen, API-Key (`MODERATION_API_KEY`); neue Klasse hinter `ModerationProvider` in `_shared/moderation.ts` | offen (Stub: Wortliste + Format-Regeln) |
| PostHog | Analytics | 9 | Projekt (EU-Cloud), Projekt-Key | offen |
| Sentry | Absturzberichte | 9 | Projekt (EU-Region), DSN | offen |

## Zu prüfen

- **idealo-Schnittstelle abgleichen:** Endpunkt und Antwortformat in
  `supabase/functions/_shared/price_source.ts` (`IdealoPriceSource`, `mapIdealoOffers`) sind Annahmen
  (`GET {IDEALO_API_URL}/offers?gtin=…&country=DE`, Antwort `{ offers: [{ shopName, price, shippingCosts,
  currency, deliveryTime, url, clickoutUrl }] }`). Mit der echten Doku anpassen; die Tests dort zeigen,
  was erwartet wird. Außerdem festhalten: Abruflimits (danach `offer_refreshes_per_hour` und
  `offers_cache_ttl_hours` in `app_settings` einstellen), Pflicht-Hinweise/Logo, Vergütungsmodell.
- **Affiliate-Links:** Liefert idealo eigene Clickout-Links, ist nichts zu tun. Sonst
  `AFFILIATE_URL_TEMPLATE` mit `{url}` setzen (z. B. Partnernetzwerk).
- Werbekennzeichnung der Shop-Links („Anzeige“ + Affiliate-Hinweis) anwaltlich prüfen lassen.

- Mux mit echtem Konto prüfen: Direct Upload (CORS-Origin, `passthrough` = Video-ID), Clip-Erzeugung
  über `input: mux://assets/<id>` mit `start_time`/`end_time` und das `:clip`-Suffix im Webhook.
- Produkt per Link: manche Shops blockieren Server-Abrufe oder liefern ohne JavaScript kaum Daten.
  Langfristig besser über idealo (Meilenstein 6) oder Partner-Feeds anreichern.

- Eigene Domain für geteilte Links festlegen (`SHARE_BASE_URL`, Platzhalter `wishlo.app`) und die
  Web-Ansicht `web/` dort hosten (z. B. Vercel mit Region Frankfurt). Dort `NEXT_PUBLIC_SUPABASE_URL` und
  `NEXT_PUBLIC_SUPABASE_ANON_KEY` (öffentlicher Schlüssel, nie Service-Role) setzen.
- E-Mail-Versand (SMTP, z. B. Postmark/Resend mit EU-Region) für den Login-Code in der Cloud einrichten;
  lokal landen die Mails in Mailpit (http://127.0.0.1:54324).

- Stripe-Gebühren in `payment_fee_config` (Startwerte: Karte/Wallets 1,5 % + 0,25 €, SEPA 0,35 €,
  PayPal deaktiviert) mit dem echten Stripe-Vertrag abgleichen.
