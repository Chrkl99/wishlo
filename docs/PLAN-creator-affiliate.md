# Plan: Creator-Programm, Shop-Links, Affiliate & Provision

Stand: 15.12.2026 – Entwurf, wartet auf Antworten zu den offenen Punkten (unten).

## Ausgangslage (bestehende Codebasis, M1–M9 fertig)

| Bereich | Heute | Neu gewünscht | Folge |
| --- | --- | --- | --- |
| Wer lädt hoch | jedes Hauptprofil, automatische Prüfung (Stub) → bei ok sofort live | nur angenommene Creator + Admin; jedes Creator-Video manuell prüfen | `begin_video_upload` prüft Creator-Status; Status immer `review` (Admin: `live`) |
| Video-Speicher | Mux (Upload, HLS, Clip-Schnitt, Webhook) | Supabase Storage | **offener Punkt 1** |
| Produkt | Tabelle `products` (Katalog-Suche, EAN-Eingabe, Link), genau 1 Produkt je Video | kein Katalog; Produkte entstehen nur aus 1–3 Shop-Links | Katalogsuche + EAN-Eingabe im Upload entfernen; `products` bleibt intern (Wunschliste, Gruppen, Likes hängen daran), wird aus dem ersten Link erzeugt |
| Preise | idealo (Mock), Cache 6 h, „letzter Stand bleibt sichtbar" | JSON-LD/Meta je Link, Amazon über PA-API, täglicher Cron, alter Preis nie sichtbar | idealo-Quelle raus, neue Tabelle `shop_links` mit Preisfeldern; „Preis ab" nur aus heutigem Abruf |
| Preisspannen | 5 Stufen (`lt_25 … gte_250`), vom Uploader getaggt | 4 Stufen, automatisch | **offener Punkt 5** |
| Wortlaut | „Wo am günstigsten?" an 5 Stellen (App, Chat, Web, Functions) | verboten | überall ersetzen („Preise vergleichen" / „Weitere Shops") |
| Werbung | `videos.is_ad` (Häkchen „Bezahlte Partnerschaft") | `kind = 'wishlo' | 'sponsored'` | `is_ad` wird aus `kind` abgeleitet |
| Klicks | `offer_clicks` anonym je Produkt/Händler/Tag | Klick je Nutzer/Video/Link/Art über Edge Function, mit Klick-ID als SubID | neue Tabelle `link_clicks`, Function `go` |
| Admin | Web `/admin` (Next.js): Meldungen, Moderation, Kennzahlen | + Bewerbungen, Prüf-Warteschlange, Einnahmen | Web-Admin erweitern (**offener Punkt 7**) |
| Meldungen | `reports`, ab 3 → `review`, DSA-Felder, Einspruch | wie gewünscht | existiert weitgehend; nur Gründe/Anzeige anpassen |
| Stripe Connect | Express-Konten für Gruppen-Organisatoren (`payout_accounts`) | Creator-Auszahlungen | wiederverwenden (**offener Punkt 9**) |
| Consent | Einwilligung nur für PostHog | Tracking nur nach Consent | **offener Punkt 12** |

## Datenmodell (neu/geändert, Entwurf)

- `creator_applications` – profile_id, display_name, social_url, follower_count, description,
  accepted_guidelines_at, accepted_terms_at (+ Version), status `pending|accepted|rejected`, reject_reason,
  decided_by/at. Schreiben nur per RPC `apply_as_creator`, Entscheidung per `admin_decide_application`.
- `creators` – profile_id (PK), commission_bp (Standard 7000 = 70 %, in `app_settings`), approved_at,
  trust_level (vorbereitet, ungenutzt), payout-Konto-Referenz.
- `videos` + `kind video_kind ('wishlo','sponsored')`, `brand`, `discount_code`, `review_reason`
  (enum: too_dark, product_unclear, link_mismatch, missing_label, other) + `review_note`.
- `shop_links` – video_id, position 1–3 (1 = Link des Creators), original_url, normalized_url (Affiliate-
  Parameter entfernt), host, merchant, asin, title, image_url, price_cents, currency, availability, gtin,
  price_range, fetched_at, fetch_status (`ok|failed|unavailable|blocked`), fetch_error.
  Schreiben nur Service-Rolle. Lesbar: Live-Video → alle; eigenes Video → Creator; Admin.
- `price_fetch_log` – url, Zeitpunkt, Dauer, HTTP-Status, Fehler (schonender Abruf, Fehler-Logging).
- `link_clicks` – id (= SubID), profile_id (nur mit Consent), video_id, shop_link_id, kind, provider,
  target_url, created_at. Nur Service-Rolle schreibt.
- `affiliate_transactions` – provider, external_id (unique), click_id, merchant, amount_cents, commission_cents,
  status `pending|confirmed|rejected`, occurred_at, confirmed_at. Nur Service-Rolle.
- `creator_earnings` – transaction_id, creator_profile_id, video_id, share_bp, amount_cents, status
  `pending|confirmed|rejected|paid`, payout_id.
- `amazon_revenue` – Monat, Betrag gesamt (keine Creator-Zuordnung).
- `creator_payouts` – Creator, Monat, Betrag, Stripe-Transfer-ID, Status.
- `video_engagement` – erweitert `video_views`: watch_ms, completed, quick_skip (< 2 s), Klicks; Likes kommen aus `reactions`.

## Edge Functions (neu)

- `shop-links` (beim Speichern): liest je Link Name, Bild, Preis, Währung, Verfügbarkeit, EAN aus
  JSON-LD/OpenGraph/`product:price:amount`; Amazon: ASIN → `AmazonPriceSource` (PA-API, Mock ohne Schlüssel).
  Nutzt den vorhandenen sicheren Abruf aus `product-from-link` (nur öffentliche Hosts, Timeout, Größenlimit).
  Antwort je Link: ok / nicht auslesbar (sofortiger Hinweis in der App).
- `price-refresh` (pg_cron täglich): alle Links von Live-Videos, je URL höchstens 1×/Tag, Timeout 8 s,
  gedrosselt je Host, Fehler in `price_fetch_log`; Fehler/nicht verfügbar → Preis wird `null`.
- `go` (Klick): speichert Klick, baut Ziel-URL. `AffiliateProvider`-Schnittstelle: `SkimlinksProvider`,
  `SovrnProvider`, `AmazonTagProvider`, `PassthroughProvider` (gesponsert), `MockProvider`.
- `affiliate-sync` (pg_cron täglich): Transaktionen abholen, über SubID Klick → Video → Creator,
  Anteil buchen, bei Bestätigung Wunsch als „besorgt" markieren.
- `creator-payouts` (monatlich): bestätigte Provision ≥ 25 € auszahlen.

## App (Flutter)

1. Profil: „Als Creator bewerben" → Formular, Status-Anzeige; Upload-Tab nur für Creator/Admin.
2. Upload: technische Prüfung vor Upload (Hochformat, 10–60 s, ≥ 720p); Videoart wählen;
   Wishlo: 1–3 Links (keine Preise), sofortige Rückmeldung je Link; Gesponsert: Marke, Link, Rabattcode.
   Katalogsuche/EAN-Eingabe/Preisspannen-Tag entfallen. „Meine Videos" mit Status + Ablehnungsgrund.
3. Feed-Overlay je Videoart (Preis „ab … bei …", „Stand: heute", „Zum Shop", „Weitere Shops",
   „Anzeige · Provisionslink" bzw. „Werbung", Marke, Rabattcode + Kopieren), In-App-Browser,
   „Ich hab's gekauft", „Melden", Budget-Filter.
4. Creator-Dashboard: Klicks, Käufe, offene/bestätigte Einnahmen pro Video und gesamt, Amazon-Hinweis,
   Auszahlungskonto einrichten.

## Web-Admin (Next.js `/admin`)

Bewerbungen, Prüf-Warteschlange (Video abspielen, Links + ausgelesene Preise, Freigeben/Ablehnen mit Grund),
Meldungen (vorhanden), Einnahmen (Klicks, Käufe, Provisionen, offene Creator-Auszahlungen, Amazon gesamt),
Provisionsanteil je Creator ändern.

## Schritte (jeweils mit Tests, Commit und Test-Anleitung für dich)

1. Creator-Bewerbung · 2. Admin-Bereich · 3. Upload · 4. Preise · 5. Feed-Overlay ·
6. Affiliate & Provision · 7. Qualitätskontrolle · 8. Sicherheits-Check (RLS-Abdeckung, Rechte, Consent, DSA).

## Vorbereitet, nicht gebaut (Punkt 7)

KI-Inhaltsprüfung (vorhandene `ModerationProvider`-Schnittstelle), Vertrauensstufen
(`creators.trust_level`, Zähler freigegebener Videos), Verwarnungssystem (es gibt schon Verwarnungen in M9).
