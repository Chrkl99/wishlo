# Entscheidungen zum Datenmodell

Ergänzungen und bewusste Abweichungen gegenüber `docs/SPEC.md` (Abschnitt Datenmodell).
Neue Entscheidungen unten anfügen.

## Meilenstein 1 (9. Dezember 2026)

### Reservierungen in eigener Tabelle `reservations`
SPEC sieht `wishlist_items.reserved_by` vor. RLS wirkt auf Zeilen, nicht auf Spalten: Der Inhaber
muss seine Wünsche lesen können und hätte damit auch `reserved_by` gesehen. Deshalb eigene Tabelle
mit eigener Policy. Gäste (Web-Link) reservieren mit Name + E-Mail.

### Empfängerseite = nur der beschenkte Erwachsene (Hauptprofil)
Wer für sich selbst beschenkt wird, sieht Gruppe, Mitglieder, Zahlungen, Gruppenchat und
Reservierungen auf seiner Liste nie und kann nicht Mitglied werden (RLS + Trigger, gilt auch
fürs Backend).

**Eltern gehören nicht zur Empfängerseite** (Entscheidung 9.12.2026, Migration 09): Ist ein Kind
Empfänger, sehen seine Manager (Eltern, zweites Elternteil) Geschenkgruppen, Mitglieder und
Zahlungen für das Kind, sehen auf Kinderlisten, wer was reserviert hat, können selbst Gruppen
starten, Mitglied werden und reservieren. Den Gruppenchat lesen sie nur als Mitglied.

### Überraschungsmodus pro Liste (`wishlists.surprise_mode`)
Für Hauptprofile immer an (erzwungen). Für Kinderlisten standardmäßig aus, also sehen die Eltern
Reservierungen mit Namen. Laut SPEC optional einschaltbar („nicht für die Eltern, wenn die
Überraschung gewünscht ist“); dann sehen auch die Eltern keine Reservierungen.

### Likes → Standard-Wunschliste
Jedes Profil hat genau eine Liste `kind = 'default'` („Wünsche“). Ein Trigger auf `reactions`
legt bei einem Like den Eintrag an und entfernt ihn beim Unlike. Weitere Listen (`custom`) für
Kinder oder Anlässe werden manuell befüllt.

### Share-Token nur über RPC
Kinderprofile sind für Fremde nie über Tabellen lesbar. Geteilte Listen liest man über
`get_shared_wishlist(token)` (auch ohne Login), Tokens erzeugt nur `create_wishlist_share()`
(32 Zufallsbytes), widerrufen über `revoke_wishlist_share()`. Die RPC zeigt den
Reservierungsstatus, aber nicht, wer reserviert hat.

### Zusätzliche Tabellen
| Tabelle | Grund |
| --- | --- |
| `country_config` | Währung/Sprache pro Land (späterer US-Start) |
| `profile_details` | Größen und Vorlieben (SPEC: Konto und Profile) |
| `profile_addresses` | Adresse, nur lesbar für Gruppen, die für die Person sammeln |
| `categories`, `profile_interests` | Interessen im Onboarding = Kategorien der Videos/Produkte |
| `save_folders` | Ziel von `saves.folder_id` |
| `earmarks` | „Für jemanden vormerken“ (privat) |
| `comment_likes` | Likes auf Kommentare |
| `blocks` | Nutzer blockieren |
| `conversation_members` | Chat-Mitglieder; `last_read_at` für Lesebestätigung, `muted_until` |
| `payment_fee_config`, `payout_fee_config`, `app_settings` | Gebühren und Einstellungen als Konfiguration |

### Kleinere Abweichungen
- `accounts.id` = `auth.users.id`; Signup legt per Trigger Konto, Hauptprofil und Standardliste an.
- Geburtstag als `birth_day`, `birth_month`, optional `birth_year` (SPEC: Jahr optional).
- `profile_managers` enthält auch den Eigentümer (`owner`), nicht nur das zweite Elternteil.
- `gift_groups.organizer_profile_id` (statt `organizer_id`), Beträge aufgeteilt in
  `gift_cents`, `buffer_cents`, `payout_fee_cents`, `target_cents`.
- `group_members` hat eine `id`, auf die `payments.member_id` zeigt.
- `wishlist_items.occasion` ergänzt (Anlass pro Wunsch laut SPEC).
- Prozentsätze in Basispunkten (`percent_bp`, 25 = 0,25 %), damit alles ganzzahlig bleibt.

### Vom Backend verwaltete Felder
Trigger verhindern, dass die App diese Felder selbst setzt: Video-Status/Stream-IDs,
Gruppenstatus/Zielbetrag/Organisator, Zahlungen (nur Webhook), Share-Token, Kommentar-Status.
Nachrichten kann die App nur innerhalb einer Stunde als gelöscht markieren.

## Meilenstein 2: Konto und Profile

- **Login per E-Mail-Code** (6 Ziffern, Supabase OTP) statt Passwort; Vorlagen in `supabase/templates/`.
  Apple/Google sind vorbereitet, die Buttons bleiben deaktiviert, bis Schlüssel da sind.
- **Onboarding im Backend:** `complete_onboarding` setzt Name, Geburtstag, 3–5 Interessen und
  `onboarded_at` in einem Schritt. Grenzen stehen in `app_settings`. `onboarded_at` kann die App nicht selbst setzen.
- **Altersgruppe wird in der Datenbank berechnet** (Trigger + täglicher pg_cron-Job `refresh_age_groups`),
  nie von der App gesetzt.
- **Kinderprofile:** nur gezeichnete Avatare (`avatar_preset`), kein Foto (Constraint `child_no_photo`);
  vollständiges Geburtsdatum Pflicht (`child_full_birthday`), damit die Altersgruppe stimmt.
  Anlegen nur über `create_child_profile`.
- **Handles:** werden aus dem Namen erzeugt (Umlaute → ae/oe/ue/ss, eindeutig per Zähler),
  frei prüfbar über `is_handle_available`.
- **Freundschaften nur per RPC** (`send_friend_request`, `respond_friend_request`, `remove_friend`);
  direkte Schreibrechte auf `friendships` gibt es nicht mehr. Gegenseitige Anfrage = angenommen.
  Limit `friend_requests_per_day` (20) gegen Spam. Blockierte Personen tauchen in der Suche nicht auf.
- **Fehlercodes:** eigene SQLSTATEs `WL404` (nicht gefunden), `WL429` (zu viele Anfragen), `22023` mit Hint
  für ungültige Eingaben. Die App übersetzt sie in `AppFailure`.
- **Profilfotos** im Storage-Bucket `avatars` (öffentlich lesbar, max. 5 MB, JPEG/PNG/WebP); schreiben nur in
  den eigenen Ordner `<auth.uid()>/`. Öffentlich, weil Avatare auch in Kommentaren und Suche erscheinen.
- **Aktives Profil** wird lokal gemerkt (`active_profile_id`); im Kinderprofil umrahmt ein farbiger Rand die App.

## Meilenstein 3: Video-Feed

- **Feed-Gewichtung in Postgres** (`get_feed`), regelbasiert. Signale des aktiven Profils: Interessen,
  Likes/„hab ich“/„nicht mein Ding“, Speichern, Teilen und Verweildauer, jeweils nach Kategorie,
  Preisspanne und Creator; dazu Freunde als Creator, Beliebtheit (Likes 30 Tage) und Frische.
  Gesehenes und schon Gewünschtes rutscht nach hinten. Alle Gewichte stehen in `app_settings.feed_weights`.
- **Nachladen per Ausschlussliste** statt Offset: Die App schickt die schon gezeigten IDs mit, damit
  sich die Reihenfolge zwischen zwei Seiten ändern darf, ohne Doppelte.
- **Tab „Freunde“:** Videos von Freunden und Videos, die Freunde sich wünschen (nur wenn deren Profil
  für mich sichtbar ist), neueste Aktivität zuerst. Für Kinderprofile zählen die Freunde des Elternteils.
- **Kinderprofil im Backend abgesichert:** Feed, Reaktionen und Aufrufe nur für Videos der passenden
  Altersgruppe; **keine Werbung** im Kinder-Feed (nicht in der SPEC, aber naheliegend für Kinder).
- **Reaktionen schließen sich aus** (Trigger): Wunsch, „hab ich schon“ und „nicht mein Ding“. „Hab ich
  schon“ entfernt damit auch den Wunschlisten-Eintrag; beides blendet das Produkt im Feed aus.
- **Kommentare und Meldungen** dürfen direkt in die Tabellen geschrieben werden (RLS), Trigger
  begrenzen die Menge (`comments_per_hour`, `reports_per_day`). Lesen über `get_comments`
  (ohne Blockierte und ohne selbst Gemeldetes = „Ausblenden“).
- **Melden:** einmal pro Person und Ziel. Ab `report_hide_threshold` (3) verschiedenen Meldungen wird
  ein Kommentar ausgeblendet bzw. ein Video zurück in `review` gesetzt (Warteschlange, Meilenstein 9).
- **Neue Tabellen** `video_views` (Verweildauer) und `video_shares`; Schreiben nur per RPC.
- **Mux-Webhook** (`supabase/functions/mux-webhook`): prüft die Signatur, setzt Stream-ID,
  Playback-ID, Dauer und Vorschaubild. Den Status ändert er nicht (das macht die Moderation in M4).
  Ohne npm-Abhängigkeit, schreibt per PostgREST mit der Service-Rolle.
- **Wiedergabe:** `video_player` (HLS), Vorladen von aktueller, nächsten zwei und voriger Seite, alles
  andere wird freigegeben. Spielt nur, wenn Tab und App sichtbar sind. Seed-Videos (`mock-…`) nutzen
  ein Testvideo; fällt ein Video aus, zeigt die Seite Kategorie-Platzhalter, Produkt und Aktionen trotzdem.
- **Design:** Aktionen als waagerechte Leiste unter der Produktkarte statt einer Seitenleiste;
  Tab-Umschalter als Pille.
- **„Wo am günstigsten?“** liest bis Meilenstein 6 die Angebote aus dem Zwischenspeicher (Seed),
  mit Affiliate-Hinweis.

## Meilenstein 4: Upload

- **Videos entstehen nur über `begin_video_upload`** (Postgres, security definer). Die Funktion prüft
  Hauptprofil (Kinder nie), Onboarding, Produkt, Längen (Quelle bis 10 min, Ausschnitt 1–60 s, Cover im
  Ausschnitt), Texte, Tags (max. 10, bereinigt) und das Tageslimit `uploads_per_day` (10). Direkte Inserts
  aus der App sind gesperrt; Status, Stream-Felder, Schnittmarken und Moderationsfelder setzt nur das Backend.
- **Nachträgliche Änderung** an Text, Overlay, Tags oder Produkt eines Live-Videos schickt es zurück in die
  Prüfung (Begründung `edited`).
- **Schneiden macht Mux**, nicht das Gerät: Die App speichert Start/Ende/Cover. Ist das Video gekürzt, fordert
  der Webhook nach `asset.ready` einen Clip an; erst der Clip wird geprüft und ausgeliefert. Kein
  FFmpeg in der App (Größe, Lizenz, Akku).
- **Text-Overlay** wird von der App über das Video gelegt (nicht eingebrannt), damit es änderbar und
  übersetzbar bleibt; `get_feed` liefert es mit.
- **Moderation** hinter einer Schnittstelle (`ModerationProvider`: ok / review / reject mit Gründen).
  Der Stub prüft Wortlisten in Text, Overlay und Tags sowie Hochformat und Länge. ok → live,
  review → Warteschlange, reject → entfernt. Jede Entscheidung landet in `moderation_events`; die
  Begründung steht am Video und wird in „Meine Videos“ verständlich angezeigt (DSA).
- **Ohne Mux-Schlüssel (Mock):** `create-upload` legt das Video an und lässt die Pipeline sofort mit
  einer Mock-Playback-ID laufen; die App überspringt den Datei-Upload. So ist der ganze Ablauf lokal testbar.
- **Produkt verknüpfen:** Katalogsuche (`search_products`: Titel, Marke, exakte EAN), per Link
  (Edge Function liest JSON-LD/Open Graph, legt das Produkt an oder findet es über EAN/URL wieder) und
  per EAN-Eingabe mit Prüfziffer. Barcode-Scan per Kamera folgt später (eigene Abhängigkeit). Der
  Link-Abruf ist gegen interne Adressen abgesichert (nur öffentliche Hosts, Weiterleitungen geprüft,
  Größen- und Zeitlimit) und begrenzt (`product_links_per_day`).
- **Seed-EANs** haben jetzt gültige Prüfziffern, weil App und Link-Parser sie prüfen.
- **Upload als eigener Tab „Teilen“** in der unteren Leiste; fünf Schritte mit eigener Fortschrittsleiste.
  Kinderprofile sehen stattdessen einen Hinweis mit Wechsel zum eigenen Profil.
- **„Meine Videos“** vorerst als Seite im Profil (Status, Begründung, Löschen); entfernte Videos bleiben
  30 Tage sichtbar. In Meilenstein 5 wird daraus der Tab im Wunschprofil.

