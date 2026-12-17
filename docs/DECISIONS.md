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


## Meilenstein 5: Wunschprofil und Kinderliste

- **Überraschung hängt am Profiltyp, nicht an einem Schalter.** Listen eines Hauptprofils sind immer im
  Überraschungsmodus: Der Inhaber bekommt von `get_wishlist_items` / `get_shared_wishlist` keinen Status und
  kann `reservations` per RLS nicht lesen. Listen eines Kinderprofils zeigen den Eltern (Manager) immer,
  was reserviert ist und von wem – sie müssen Doppelkäufe vermeiden können. `surprise_mode` wird vom
  Trigger gesetzt und kann vom Client nicht geändert werden.
- **Like = Wunsch.** Ein Like legt den Eintrag in der Standardliste an; Löschen aus der Standardliste nimmt
  das Like zurück (Trigger), damit Feed und Profil übereinstimmen. Eigene Listen (z. B. „Weihnachten“, mit
  Budget in Cent) bekommen Wünsche aus der Standardliste; bis zu `wishlists_per_profile` (20) Listen je Profil.
- **Pro Eintrag:** Priorität („wünsche ich mir sehr“), Notiz, Anlass, ausblenden, eigene Reihenfolge
  (`reorder_wishlist`). Ausgeblendete Wünsche sehen nur Inhaber/Eltern.
- **Besucheransicht** über RPCs mit Filtern (Preisbereich, Kategorie, Anlass). Reservieren
  (`reserve_wishlist_item`) mit Tageslimit (`reservations_per_day`); schon reserviert → Fehlercode `WL409`,
  den App und Web als „gerade jemand anderes“ erklären.
- **Aufrufe:** Ansichten werden pro Tag und Betrachter gezählt (`wishlist_views`, ohne Policies, nur über
  Funktionen); Inhaber/Eltern sehen „Aufrufe (30 Tage)“. Eigene Aufrufe zählen nicht, anonyme sind gedeckelt.
- **Geteilte Listen:** Token mit 32 Zufallsbytes, optional mit Ablauf (30/90 Tage), jederzeit widerrufbar.
  Gäste reservieren ohne Konto mit Name und E-Mail. Die E-Mail sieht niemand außer dem Backend; andere sehen
  nur den Namen. Zum Zurücknehmen bekommt der Gast einen Code, der nur als SHA-256 gespeichert wird und im
  Browser (localStorage) liegt. Gast-Reservierungen sind pro Liste und Stunde begrenzt.
- **Bekanntes Restrisiko:** Öffnet der Inhaber eines Hauptprofils seinen eigenen Link abgemeldet im Browser,
  sieht er den Status wie jeder Gast. Abhilfe wäre nur eine Anmeldung für alle Gäste; das widerspricht
  „ohne App reservieren“. Angemeldet (App) bleibt der Status verborgen.
- **Web-Ansicht** (`web/`, Next.js): serverseitig gerendert mit dem öffentlichen Schlüssel, nur die
  Share-RPCs. `noindex`, `Referrer-Policy: no-referrer`, kein Caching. Druckansicht per Print-CSS
  (Ankreuzliste, „Als PDF speichern“) statt eigener PDF-Erzeugung – keine Serverlast, funktioniert überall.
  Eigenes Design in den Wishlo-Farben, Kinderlisten mit türkisem Rahmen wie in der App.
- **Profil-Tabs:** Wünsche / Hab ich schon / Meine Videos / Gespeichert (Ordner). Fremde Profile (aus
  Freundesliste oder Feed) zeigen Wünsche, „Hab ich schon“ und Videos.
- **„Gruppe starten“** ist sichtbar, aber bis Meilenstein 7 deaktiviert („bald verfügbar“). Die Erinnerung
  drei Wochen vor dem Geburtstag kommt mit Push in Meilenstein 8.

## Meilenstein 6: Preisvergleich

- **Ein Weg zu den Preisen:** Die App fragt nur die Edge Function `offers`. Sie prüft per
  `request_offer_refresh` (im Namen des Nutzers), ob der Zwischenspeicher noch gilt
  (`offers_cache_ttl_hours`, 6 h). Nur wenn nicht, ruft sie die Quelle ab und speichert per
  `store_offers` (nur Service-Rolle). Die Quelle ist hinter `PriceSource` austauschbar (idealo, Mock).
- **Kein doppelter Abruf:** Eine Sperre in `offer_fetches` (30 s) sorgt dafür, dass gleichzeitige Anfragen
  nur einen Abruf auslösen; die anderen bekommen den letzten Stand mit Status `busy`.
- **Limit:** `offer_refreshes_per_hour` (60) je Konto zählt nur echte Abrufe. Darüber gibt es den letzten
  Stand (Status `limited`) statt eines Fehlers.
- **Fehler der Quelle** (Zeitüberschreitung 6 s, 5xx, unerwartete Antwort) ersetzen nichts: Die letzten
  Angebote bleiben stehen, die App sagt „letzter bekannter Stand“.
- **„Preis ab“ bleibt sichtbar**, auch wenn der Cache abgelaufen ist (`product_best_prices` ohne 6-h-Filter).
  Sonst verschwänden Preise im Feed, bis jemand die Angebote öffnet. Die Angebotsliste zeigt den Stand
  („vor 3 Std.“) und warnt ab 6 h.
- **Angebote werden geprüft**, bevor sie gespeichert werden: nur https-Links, Beträge als ganze Cent,
  höchstens 30 je Produkt, je Händler nur das günstigste. idealo-Anfragen nur mit EAN – lieber keine als
  falsch zugeordnete Angebote.
- **Klicks:** Shop-Links holt die App erst beim Antippen über `open_offer`. Gezählt wird nur je Produkt,
  Händler, Tag und Quelle (App/Web), ohne Konto oder Profil. Wurde ein Angebot zwischendurch ersetzt,
  lädt die Liste neu.
- **Mock ohne idealo-Schlüssel:** deterministische Angebote je Produkt, deren Bestpreis dem bekannten
  „Preis ab“ entspricht (keine wandernden Preise).
- **Kennzeichnung:** „Anzeige“ und Affiliate-Hinweis in App und Web-Ansicht.
- **Web-Ansicht:** zeigt „Am günstigsten bei …“ und „Zum Shop“, aber nicht bei Wünschen, die schon jemand
  anderes reserviert hat.
- **Preisalarm** (SPEC) und Preisverlauf sind nicht Teil dieses Meilensteins; der Alarm braucht Push (M8).

## Zwischenschritt: Teilen-Link mit Vorschau

- **Mit einem Klick teilen:** „Meine Wunschliste teilen“ im eigenen Profil nimmt die Standardliste,
  verwendet einen bestehenden Link weiter oder erzeugt einen ohne Ablauf und öffnet das Teilen-Menü.
  Gilt für Erwachsene und Kinder gleich.
- **Vorschau ohne Konto, Details mit Konto:** `get_shared_wishlist` liefert anonym nur Name, Anlass und
  die Wünsche mit Bild, Titel und Marke (`preview: true`). Preise, Notizen, Budget, Shop-Links und
  Reservierungsstatus gibt es nur angemeldet mit Profil. Damit ist auch das frühere Restrisiko weg
  (Inhaber sah abgemeldet im Browser den Status).
- **Reservieren nur noch mit Konto, für alle Listen.** `reserve_shared_item`/`cancel_shared_reservation`
  (Gast mit Name/E-Mail/Code) sind entfernt; neu ist `reserve_shared_list_item` für angemeldete Nutzer
  per Link (Tageslimit wie sonst, Eltern der Liste dürfen nicht). Bereits bestehende Gast-Reservierungen
  bleiben gültig und erscheinen mit dem Gastnamen.
- **Eltern** öffnen den Link ihres Kindes wie alle anderen, sehen dort aber nur den Hinweis „deine
  eigene Liste“ und reservieren nicht (das tun sie über ihre normale Ansicht).
- **Link → App:** `https://<domain>/l/<token>` (App Links/Universal Links) und `wishlo://app/l/<token>`
  öffnen die Route `/l/:token`. Ohne Anmeldung merkt sich die App den Link (`PendingLink`), der Login
  erklärt, warum ein Konto nötig ist, und nach Login/Onboarding geht es direkt in die Liste.
- **Web-Ansicht** ist jetzt reine Vorschau mit „In der App ansehen“, optionalen Store-Knöpfen und
  iOS-Smart-Banner (alles per Umgebungsvariable). Die Druckansicht entfällt, weil ohne Preise und Status
  nicht mehr viel zu drucken ist.
- **Geschenkgruppen (M7)** bleiben für Gäste per Link zahlbar ohne Konto (SPEC); die Registrierung wird
  dort nur angeboten.

## Meilenstein 7: Geschenkgruppen und Zahlung

- **Alles über Datenbank-Funktionen.** Gruppen und Mitglieder schreibt die App nie direkt (Schreibrechte
  entzogen). Ziel, Anteile, Gebühren und Status rechnet nur das Backend; die App zeigt eine Vorschau
  (`quote_gift_group`).
- **Zielbetrag = Geschenk + Puffer + Auszahlungskosten.** Die Auszahlungskosten (2,00 € aktives Konto +
  0,10 € + 0,25 % der Auszahlung) hängen vom Ziel selbst ab, daher als Fixpunkt gerechnet und aufgerundet
  (297,15 € → 300,00 €). Werte in `payout_fee_config`. Die 2,00 € werden immer eingerechnet; fallen sie in
  dem Monat schon an, bleibt Überschuss, der anteilig erstattet wird.
- **Servicegebühr** = Stripe-Gebühr der gewählten Zahlungsart, ebenfalls als Fixpunkt aufgerundet, getrennt
  vom Anteil angezeigt und separat im Checkout (eigene Position). Werte in `payment_fee_config`.
- **Aufteilung:** gleichmäßig (Rest-Cent an die zuerst Beigetretenen) oder frei; Anteile, die bezahlt sind
  oder per Lastschrift laufen, bleiben fest, der Rest wird neu verteilt. Freie Anteile müssen genau das
  Ziel ergeben.
- **Wer darf starten:** wer die Liste sehen darf, auch Eltern für ihr Kind und angemeldete Link-Inhaber
  (der Link berechtigt). Niemand für sich selbst. Die Gruppe reserviert den Wunsch (`reservations.gift_group_id`),
  sodass niemand ihn zusätzlich einzeln kauft; im Wunsch steht „Gruppe sammelt“ mit Fortschritt und
  „mitmachen“.
- **Empfänger sieht nichts:** Gruppen, Mitglieder, Zahlungen, Auszahlungen, Erstattungen und Hinweise
  sind für die Empfängerseite per RLS unlesbar; `app.notify` schickt nie Hinweise an den Empfänger;
  Beitreten antwortet ihm wie bei einem falschen Link. **Restrisiko:** Leitet jemand den Einladungslink an
  den Beschenkten weiter, sieht der abgemeldet im Browser, dass es eine Gruppe gibt (Titel, Fortschritt).
  Angemeldet sieht er nichts, und als Gast mit seiner eigenen E-Mail kann er nicht beitreten. App und Web
  weisen beim Teilen darauf hin.
- **Gäste zahlen ohne Konto** (SPEC): Name + E-Mail, dafür ein zufälliges Geheimnis, das nur der Browser
  kennt (in der DB nur als SHA-256). Spalten mit E-Mail und Hash sind für Clients gesperrt (Spalten-Grants).
- **Stripe-Modell:** Checkout (Karte inkl. Apple/Google Pay, SEPA-Lastschrift) auf Plattformkonto,
  Auszahlung per Transfer an das Express-Konto des Organisators („Separate Charges and Transfers“), dann
  Stripe-Payout. Die App hält nie Kundengeld. PayPal ist vorbereitet, aber abgeschaltet.
- **Webhook idempotent:** jedes Ereignis einmal (`stripe_events`), alles in einer Transaktion
  (`apply_stripe_event`); Betrag muss exakt passen, sonst `amount_mismatch` und keine Gutschrift.
  Signatur wird geprüft (Toleranz 5 min).
- **Ziel verfehlt:** zur Frist automatisch `refunded`, alle bekommen ihr Geld zurück. Vorher darf der
  Organisator das Ziel senken und mit dem Gesammelten kaufen. Abbrechen geht bis zur Auszahlung.
- **Überschuss** (z. B. ungenutzter Puffer) wird bei der Auszahlung entschieden: Puffer mitnehmen oder
  anteilig erstatten (größter Rest, centgenau).
- **Auszahlung** nur bei erreichtem Ziel und geprüftem Konto (KYC über Stripe-Onboarding); danach
  Beleg-Upload (privater Bucket `receipts`, lesbar für Mitglieder und Eltern) → `completed`.
- **Realtime:** `gift_groups` und `payments` sind in der Realtime-Publikation; RLS gilt. Die App lädt die
  Gruppe bei jeder Änderung neu (Fortschrittsbalken live). Die Web-Seite fragt nach der Rückkehr von
  Stripe 30 s lang alle 3 s nach, weil der Webhook etwas später kommen kann.
- **Erinnerungen:** In-App-Hinweise (`notifications`) 2 Tage nach Beitritt ohne Zahlung und 1 Tag vor
  Frist; „Erinnern“ durch den Organisator höchstens alle 12 h je Person. Push folgt in M8.
- **Neuer Tab „Gruppen“** in der App (Hinweise + laufende/abgeschlossene Gruppen); Einladungslink
  `/g/<token>` wird wie `/l/<token>` vor dem Login gemerkt.
- **Mock ohne Stripe-Schlüssel:** `MockStripe` erzeugt eine Test-Checkout-Seite in der Web-Ansicht
  (`/pay/mock/…`, nur mit `NEXT_PUBLIC_ENABLE_MOCK_PAY=1`), Konten sind sofort geprüft, Transfers und
  Erstattungen gelingen sofort. Die Weiterleitung danach geht nur auf `/g/…` derselben Domain.

## Meilenstein 8: Chat

- **Drei Chat-Arten:** Einzelchat (genau ein Chat je Paar, `direct_key`), Gruppenchat mit Freunden
  (bis 50, Wert in `app_settings`) und Geschenkgruppen-Chat. Kinderprofile sind nie Mitglied
  (Trigger `require_main_profile`); im Kindermodus zeigt die App statt Chats einen Hinweis.
- **Geschenkgruppen-Chat folgt der Gruppe:** Er entsteht mit der Gruppe, Mitglieder kommen und gehen mit
  den Gruppenmitgliedern (Trigger). Der Beschenkte ist nie Mitglied, bekommt keine Pushes und findet den
  Chat auch nicht über `get_gift_group_chat`. Gäste ohne Konto sind nicht im Chat.
- **Nachrichtenanfragen:** Freunde schreiben sich sofort. Wer nicht befreundet ist, aber das Profil sehen
  darf (öffentlich), stellt eine Anfrage: höchstens 3 Nachrichten bis zur Antwort, 20 Anfragen pro Tag.
  Antworten oder Annehmen nimmt an, Ablehnen löscht den Chat. Bis dahin sieht der Anfragende keine
  Lesebestätigung.
- **Alles über Datenbank-Funktionen** (`send_message`, `delete_message`, …); Schreibrechte auf die
  Tabellen sind entzogen. Doppelt gesendete Nachrichten (Netz weg) erkennt das Backend an der `client_id`.
  30 Nachrichten pro Minute.
- **Nachrichtenarten:** Text (max. 4000 Zeichen), Foto, Video (max. 2 Minuten und 100 MB, Foto 20 MB),
  geteiltes Feed-Video und Produkt als Karte mit „Wo am günstigsten?“. Fotos werden auf dem Gerät
  verkleinert; Videos werden nicht serverseitig umgerechnet (Länge und Größe prüft das Backend anhand
  der Upload-Metadaten). Medien liegen im privaten Bucket `chat-media/<chat>/…`, lesbar nur für
  Mitglieder, ausgeliefert über signierte Links (1 h). **Umfragen** (SPEC: „später“) lehnt das Backend
  vorerst ab.
- **Löschen** nur eigene Nachrichten und nur in der ersten Stunde, immer „für alle“: Inhalt und Reaktionen
  werden entfernt, ein Platzhalter bleibt. Bearbeiten gibt es nicht.
- **Reaktionen:** feste Auswahl (❤️ 😂 😮 😢 👍 🎁), eine pro Person und Nachricht.
- **Lesebestätigung** über `last_read_at` je Mitglied; im Einzelchat „Gelesen“, in Gruppen „Gelesen von n“
  an der neuesten gelesenen eigenen Nachricht.
- **Realtime:** `messages`, `message_reactions` und `conversation_members` sind in der Publikation (RLS
  gilt). Tipp-Anzeige über einen **privaten** Broadcast-Kanal `chat:<id>` mit RLS auf
  `realtime.messages` – nur Mitglieder können senden und empfangen (lokal mit zwei Konten geprüft).
- **Blockieren** beendet die Freundschaft und offene Anfragen. Ein bestehender Einzelchat bleibt lesbar,
  aber keiner kann mehr schreiben; neue Chats sind nicht möglich. In Gruppen werden Nachrichten von
  Blockierten ausgeblendet und lösen keinen Push aus. Liste unter Einstellungen → Blockierte Personen.
- **Melden:** Nachrichten und Personen landen in `reports` (Warteschlange kommt in M9).
- **Push:** Neue Nachrichten und alle Gruppen-Hinweise kommen in die Warteschlange `push_outbox` (nur für
  Hauptprofile mit Gerät, nicht bei Stummschaltung, je Ereignis einmal). Die Edge Function
  `push-dispatch` holt Aufträge, übersetzt sie (Deutsch/Englisch nach `accounts.locale`), sendet über
  FCM HTTP v1 und entfernt abgemeldete Geräte; Fehlschläge werden bis zu 5-mal wiederholt. Antippen
  öffnet den Chat bzw. die Gruppe. Ohne `FCM_SERVICE_ACCOUNT_JSON` protokolliert ein Mock nur; ohne
  Firebase-Werte in `app/.env` registriert die App kein Gerät. Beim Abmelden wird das Gerät abgemeldet.
- **Navigation:** Neuer Tab „Chats“ mit Badge (ungelesene, nicht stummgeschaltete Chats). Damit es bei
  fünf Tabs bleibt, sind die **Einstellungen hinter das Zahnrad im Profil** gewandert. Chats starten über
  „Neuer Chat“ (Freunde), „Nachricht“ im Profil einer Person und den Chat-Knopf einer Geschenkgruppe;
  Feed-Videos und Wünsche lassen sich „In einen Chat senden“.
- **Kleinkram:** Beitrittszeit in Gruppen ist jetzt `clock_timestamp()`, damit die Verteilung der
  Rest-Cents auch bei Beitritten in derselben Transaktion eindeutig ist. `group-jobs` und `push-dispatch`
  laufen ohne JWT-Prüfung (Zeitplaner nutzen `CRON_SECRET`).

## Meilenstein 9: Feinschliff

- **Konto löschen** (Einstellungen → Konto löschen) läuft über die Edge Function `delete-account`, die
  `delete_account()` in einer einzigen Transaktion aufruft. Verlangt wird eine frische Anmeldung (höchstens
  10 Minuten alt, geprüft am `amr`-Zeitstempel des JWT); die App fordert dafür einen neuen Login-Code an
  bzw. meldet neu mit Apple/Google an.
- **Blockiert wird nur, wo fremdes Geld hängt:** Organisierst du eine offene oder volle Gruppe, in der schon
  Geld liegt oder eine Zahlung läuft, oder steht eine Auszahlung aus, erklärt die App, welche Gruppe es ist,
  und schlägt Abschließen bzw. Erstatten vor. Gruppen ohne Geld werden abgesagt; Mitgliedschaften ohne
  Zahlung entfallen.
- **Platzhalter statt Löschung, wo andere Daten daran hängen:** Profile, die in Gruppen (als Empfänger,
  Organisator, Mitglied mit Zahlung) oder in Auszahlungen vorkommen, bleiben als anonymer Platzhalter
  (`account_id` leer, `deleted_at` gesetzt, Name/Bild/Bio/Geburtstag gelöscht), damit Belege und
  Geldflüsse für die anderen nachvollziehbar bleiben. Alles andere wird gelöscht. Eigene Chat-Nachrichten
  werden geleert (Platzhalter bleibt im Verlauf). Vormerkungen anderer behalten den Namen als Text.
- **Kinderprofile** gehen an einen zweiten Elternteil über, wenn es einen gibt; sonst werden sie gelöscht.
- **Dateien:** Avatare, Videos, Chat-Medien und Mux-Assets kommen in die Warteschlange `media_cleanup`.
  `delete-account` arbeitet sie sofort ab, Reste erledigt `group-jobs`.
- **Datenexport** (`export_my_data()`): JSON mit Konto, Profilen, Wünschen, Likes, Videos, Kommentaren,
  Freundschaften, Nachrichten, eigenen Gruppen und Zahlungen. **Nicht** enthalten: Gruppen, in denen man
  Empfänger ist (Überraschung bleibt), und Tokens.
- **Admin-Ansicht** unter `/admin` in `web/` (nur Konten mit `accounts.is_admin`; alle Abfragen laufen über
  `admin_*`-Funktionen, die das prüfen). Die Warteschlange zeigt gemeldete Videos, Kommentare, Nachrichten
  und Profile sowie Videos aus der automatischen Prüfung. Aktionen: Verwerfen, Ausblenden, Löschen,
  Sperren. Ein Grund ist Pflicht (außer bei Verwerfen); Profile kennen nur Verwerfen/Sperren, Nachrichten
  kein Löschen (Ausblenden reicht).
- **Verwarnungen:** Jede Ausblenden/Löschen-Aktion zählt als Verwarnung; ab 3 in 365 Tagen schlägt die
  Ansicht eine Sperre vor (Werte in `app_settings`). Gesperrt wird nicht automatisch.
- **Sperre:** `auth.users.banned_until` (+100 Jahre; `infinity` mag GoTrue nicht), Profil wird verborgen.
  Aufheben stellt die vorherige Sichtbarkeit wieder her.
- **Einspruch:** Betroffene bekommen einen Push und sehen die Maßnahme unter Einstellungen → Moderation.
  Einspruch ist 14 Tage möglich; der Admin entscheidet (Rücknahme stellt Inhalt bzw. Konto wieder her).
- **PostHog:** Events für die MVP-Kennzahlen (`app_opened`, `signup_completed`, `video_liked`,
  `list_shared`, `group_started`, `group_joined`, `payment_started`, `chat_message_sent`,
  `upload_published`; Web: `shared_link_viewed`). Keine Inhalte, keine Namen, keine Beträge; die
  Personen-ID ist die Hauptprofil-ID. **Nur mit Einwilligung:** Beim ersten Start fragt die App einmal;
  bis dahin werden höchstens 20 Events gepuffert und bei Nein verworfen. Änderbar in den Einstellungen.
  Ohne `POSTHOG_KEY` landen Events nur im Debug-Log. Das Web zählt Link-Aufrufe serverseitig mit
  gehashter Link-ID, ohne Cookies.
- **Sentry** in App, Edge Functions und Web; vor dem Senden werden E-Mail-Adressen, Tokens und
  Authorization-Header entfernt, `sendDefaultPii` ist aus. Ohne DSN nur Log-Ausgabe. Die Edge Functions
  senden über einen kleinen eigenen Client (kein SDK im Deno-Bundle).
- **Admin-Kennzahlen:** Die Admin-Seite zeigt Zählerstände aus der Datenbank (Konten, Profile mit
  geteilter Liste, geteilte Kinderlisten, Gruppen gesamt/voll, offene Meldungen, Videos in Prüfung, offene
  Einsprüche); die eigentlichen Trichter laufen in PostHog.

## Nach M9: Suche, Freunde-Filter, Passt-Einschätzung, Zufriedenheit

- **Suche** (Lupe oben im Feed): Tabs Personen / Geschenke / Videos, ab 2 Zeichen, 300 ms Verzögerung,
  letzte Suchen nur lokal auf dem Gerät. Läuft über Postgres-Funktionen (`search_people`, `search_gifts`,
  `search_videos`) mit normalisiertem `ilike` – für die MVP-Datenmenge reicht das; eine Suchmaschine
  (Typesense/Meilisearch) ist erst bei großen Katalogen nötig.
- **Personensuche** findet nur Hauptprofile, die nicht auf „nur per Link" stehen, nicht blockiert und nicht
  gelöscht sind, plus die eigenen Kinder. **Fremde Kinderprofile tauchen nie auf.** Im Kindermodus gibt es
  keinen Personen-Tab und kein „Für wen?".
- **Produktseite** (`/product/:id`): Preis, „Wo am günstigsten?", Wünsch ich mir / Hab ich / Für wen?,
  eigene Bewertung und alle Live-Videos zum Produkt (für Kinder nach Altersgruppe gefiltert).
- **Freunde-Leiste** im Tab „Freunde": Auswahl eines Freundes zeigt nur dessen Videos und das, was er
  geliked hat (über das neueste Live-Video des Produkts), plus Sprung ins Wunschprofil. Nur für bestätigte
  Freunde, sonst WL404.
- **Vormerken mit echtem Profil:** Beim „Für wen?" wählt man einen Freund/ein eigenes Kind oder sucht eine
  Person; ein freier Name bleibt möglich und lässt sich später unter Profil → Vormerkungen mit einem Profil
  verknüpfen (Duplikate werden zusammengelegt). Ein Trigger prüft, dass das Zielprofil für einen sichtbar ist.
  Vormerkungen sieht weiterhin nur, wer sie angelegt hat.
- **Passt-Einschätzung** (`get_gift_fit`, im Backend): „hat er schon" bzw. „wünscht er sich" direkt; sonst
  Punkte: +2 passendes Interesse, bis +3 für ähnliche Likes/Hab-ich in der Kategorie, +1 gleiche Marke,
  −3 falsche Altersgruppe (Kind), ±1 aus der Zufriedenheit anderer Besitzer. Ergebnis „passt gut" (≥3),
  „könnte passen" (≥1), „eher nicht"; bei zu wenig Signalen „zu wenig gelikt". Schwellen stehen in
  `app_settings.gift_fit`. „Nicht mein Ding" und Gespeichertes fließen bewusst **nicht** ein. Der
  Beschenkte erfährt nichts davon.
- **Zufriedenheit:** Nach „Hab ich" fragt ein kleines Sheet „Bist du zufrieden?" (Zufrieden / Geht so /
  Nicht zufrieden / Überspringen), später auf der Produktseite änderbar. Die eigene Bewertung sehen Freunde
  unter „Hab ich schon". Auf der Produktseite erscheint nur ein anonymer Anteil, und erst ab 3 Bewertungen.

## Creator-Programm, Schritt 1: Bewerbung (15. Dezember 2026)

Plan und offene Punkte: `docs/PLAN-creator-affiliate.md`. Abgestimmt: Mux bleibt, `products` bleibt intern
(entsteht aus Shop-Links), idealo entfällt (Schritt 4), Upload nur für Creator und das Wishlo-Team.

- **Bewerbung nur per RPC** (`apply_as_creator`): Hauptprofil mit abgeschlossenem Onboarding, eine offene
  Bewerbung je Profil (Unique-Index), Pflicht-Zustimmung zu Richtlinien und Nutzungsbedingungen. Gespeichert
  wird, **welche Fassung** zugestimmt wurde (`creator_guidelines_version`, `creator_terms_version` in
  `app_settings`) und wann. Nach Ablehnung ist eine neue Bewerbung möglich; die alte bleibt als Verlauf.
- **Social-Link:** nur Instagram- oder TikTok-Profile (`app.normalize_social_url`, ergänzt `https://`);
  die App prüft mit derselben Regel vor dem Absenden.
- **Status** über `get_my_creator_status()`: none / pending / accepted / rejected (+ Grund), `can_upload`,
  `is_admin`, Provisionsanteil.
- **Creator-Tabelle `creators`** mit eigenem Anteil in Basispunkten (Standard `creator_default_commission_bp`
  = 7000). Vorbereitet für später: `trust_level`, `approved_videos`.
- **Upload-Sperre im Backend:** Trigger `videos_creator_only` lässt Videos mit Nutzer-Login nur für Creator
  und Admin-Konten zu (`app.can_upload`) – auch wenn jemand die App umgeht. Bestehende Videos bleiben.
- **Admin-Funktionen** (`admin_list_creator_applications`, `admin_decide_creator_application`,
  `admin_set_creator_commission`) gibt es schon; die Oberfläche kommt in Schritt 2 (Web-Admin).
  Ablehnen nur mit Grund, Entscheidungen sind endgültig.
- **App:** Kasten im Profil (bewerben / wird geprüft / abgelehnt mit Grund + erneut bewerben / Creator mit
  Anteil / Wishlo-Team). Der Tab „Teilen“ erscheint nur bei `can_upload`; ein direkter Aufruf zeigt einen
  Hinweis. Richtlinien und Bedingungen sind **Entwürfe** in den ARB-Dateien (siehe `TODO-keys.md`).
- **Datenexport** enthält Bewerbungen und Creator-Eintrag (`export_my_data` ruft die alte Fassung
  `app.export_my_data_v1` auf und ergänzt).

## Creator-Programm, Schritt 2: Admin-Bereich (15. Dezember 2026)

- **Web-Admin** (`/admin`, wie bisher nur `accounts.is_admin`) hat jetzt die Tabs **Video-Prüfung**, **Creator**,
  Meldungen, Erledigt, Widersprüche und **Einnahmen**. Kennzahlen um offene Bewerbungen und Creator ergänzt
  (`admin_get_kpis` erweitert die alte Fassung `app.admin_get_kpis_v1`).
- **Video-Prüfung** (`admin_get_review_queue`): alle Videos mit Status `review` – neu hochgeladen, nach
  Änderung oder nach 3 Meldungen offline. Gemeldete zuerst. Abspielen per HLS (Safari nativ, sonst hls.js,
  nur in der Admin-Seite geladen). Dazu Creator (Anzeigename, freigegebene Videos, Verstöße), Produkt,
  Meldungen, automatische Prüfungen und **Shop-Links mit ausgelesenen Preisen**
  (`app.video_review_links`; bis Schritt 3 Produkt-Link + gespeicherte Angebote, danach die Shop-Links am Video).
- **Entscheidung** (`admin_review_video`): Freigeben → `live` (offene Meldungen werden abgewiesen, Zähler
  `creators.approved_videos` für spätere Vertrauensstufen). Ablehnen → `removed` mit
  `review_reason` (zu dunkel / Produkt nicht erkennbar / Link passt nicht / Kennzeichnung fehlt / Sonstiges)
  und optionalem Hinweis (`moderation_reason`, bei „Sonstiges“ Pflicht); offene Meldungen gelten als erledigt.
  Jede Entscheidung landet in `moderation_events` (Anbieter `admin`). Ablehnen bei der Prüfung ist **keine
  Verwarnung** (das bleibt den Meldungen vorbehalten).
- **Meldungen-Tab** zeigt nur noch gemeldete Inhalte; reine Prüf-Videos stehen unter „Video-Prüfung“.
- **Creator-Tab:** offene Bewerbungen annehmen (Anteil vorbelegt mit 70 %, änderbar) oder mit Grund
  ablehnen; Liste der Creator mit änderbarem Provisionsanteil.
- **Einnahmen** (`admin_get_revenue`): Grundgerüst. Bis Schritt 6 gibt es nur die bisherigen Shop-Klicks;
  Käufe, Provisionen, Creator-Anteile, offene Auszahlungen und Amazon gesamt folgen mit dem Affiliate-Tracking.

## Creator-Programm, Schritt 3: Upload mit Videoart und Shop-Links (15. Dezember 2026)

- **Kein Katalog mehr beim Upload.** Der Produktschritt (Suche/Link/EAN) ist ersetzt durch „Videoart
  und Links“. Das interne Produkt entsteht aus dem ersten lesbaren Link (wiedergefunden über EAN,
  sonst über den bereinigten Link). Bei gesponserten Videos ohne lesbaren Link trägt das Produkt den
  Markennamen.
- **Zwei Schritte im Backend:** `shop-links` (Edge Function) liest die Links aus und speichert das
  Ergebnis in `link_checks` (nur Service-Rolle). `begin_creator_upload` übernimmt nur Prüfungen
  derselben Person aus den letzten 24 Stunden – Preise kommen nie aus der App.
- **Wishlo-Video:** 1–3 Links, mindestens einer muss mit Preis lesbar sein; nicht lesbare zusätzliche
  Links bleiben mit Status gespeichert (Schritt 4 versucht sie täglich neu). Partner-/Tracking-
  Parameter werden entfernt (eigene Provisionslinks kommen in Schritt 6).
- **Gesponsert:** Marke Pflicht, genau ein Link, der exakt wie eingegeben gespeichert wird; Rabattcode
  optional; `is_ad` folgt automatisch der Videoart; kein Preis wird gespeichert.
- **Amazon:** ASIN aus dem Link (Kurzlinks über die Weiterleitung), Preis nur über `AmazonSource`.
- **Technische Prüfung** in App und Datenbank: Hochformat, kürzere Seite ≥ 720 px, Ausschnitt 10–60 s
  (Werte in `app_settings`: `upload_min_clip_ms`, `upload_min_short_side_px`).
- **Prüfung:** Die automatische Moderation setzt Creator-Videos nur noch auf „wartet auf Prüfung“;
  live schaltet das Wishlo-Team im Admin-Bereich. Videos von Admin-Konten gehen nach der
  automatischen Prüfung direkt live.
- **Abwärtskompatibel:** `begin_video_upload` bleibt als interne Funktion (für die App gesperrt);
  bestehende Werbe-Videos wurden zu `kind = 'sponsored'`. Videoart und Produkt sind nach dem Upload
  fest; geänderte Marke/Rabattcode bei Live-Videos lösen eine neue Prüfung aus.
- Preisspanne und Werbe-Frage sind aus dem Upload entfernt (Preisband berechnet Schritt 4 automatisch).

## Creator-Programm, Schritt 4: Preise (15. Dezember 2026)

- **idealo entfällt.** Der Zwischenspeicher `offers` (Tabelle), `offer_fetches`, `offer_refresh_requests`,
  `request_offer_refresh`, `store_offers` und die Edge Function `offers` sind entfernt. `public.offers` ist
  jetzt eine **Sicht** auf die aktuellen Preise der Shop-Links (Live-Wishlo-Videos), mit denselben
  Spalten wie früher. Dadurch lesen Wunschliste, Gruppen-Zielbetrag, Chat-Karten, Suche, Produktseite und
  Web-Ansicht ohne Umbau die neuen Preise. Die App liest die Angebotsliste direkt per `get_offers`.
- **Täglicher Abruf:** `price-refresh` (Edge Function) holt per `price_refresh_claim` fällige Adressen
  (heute noch nicht versucht, jede Adresse nur einmal, auch wenn mehrere Videos sie nutzen), lädt sie
  mit Timeout (6 s je Seite, 3 Weiterleitungen), je Shop nacheinander mit 1,5 s Pause, höchstens
  4 Shops parallel und Zeitbudget je Lauf (Rest wird freigegeben). Jedes Ergebnis landet in
  `price_fetch_log`.
- **Nie ein alter Preis:** Bei Fehler oder „nicht lieferbar“ wird der Preis gelöscht. Zusätzlich gilt
  ein Preis nur, wenn er höchstens `price_max_age_hours` (36 h) alt ist – fällt der Abruf aus, verschwinden
  Preise nach anderthalb Tagen von selbst. Anzeige: „Preis von heute“ oder „Stand: Datum“.
- **Preise ohne Versand** (Shops nennen Versand selten maschinenlesbar); die App zeigt „zzgl. Versand“.
  „Preis ab“ ist dadurch der Artikelpreis, nicht mehr der Gesamtpreis.
- **Preisband** (`videos.price_band`: unter 25 / 25–50 / 50–100 / über 100 €) aus dem niedrigsten
  aktuellen Preis der Links, per Trigger aktuell gehalten; `get_feed(p_budget => …)` filtert danach (UI in
  Schritt 5). Die Feed-Gewichtung nutzt das Preisband statt der früher getaggten Preisspanne.
- **Feed-Preis je Video:** `get_feed` liefert den niedrigsten aktuellen Preis der eigenen Links des Videos
  (mit Shop und Stand), gesponserte Videos nie einen Preis; dazu Videoart, Marke, Rabattcode für das
  Overlay in Schritt 5. `get_video_prices(video)` liefert alle Links mit Preis und Stand.
- **Wortlaut:** „Wo am günstigsten?“/„Am günstigsten“ ersetzt durch „Preise vergleichen“; keine
  Hervorhebung des niedrigsten Preises mehr.
- Seed: Die Beispielpreise sind jetzt Shop-Links der Seed-Videos; die Werbe-Videos sind gesponsert.

## Creator-Programm, Schritt 5: Feed-Overlay (15. Dezember 2026)

- **Overlay statt eingebrannt:** Preis, Hinweise und Knöpfe sind Teil der Produktkarte der App, nie im
  Video. Die Karte unterscheidet nach `kind`:
  - **Wishlo:** „ab XX,XX € bei Shop“ (niedrigster aktueller Preis der eigenen Links), darunter klein
    „Stand: heute · zzgl. Versand“ (sonst „Stand: Datum“; ohne aktuellen Preis „Preis im Shop“, kein
    Stand), „Zum Shop“, „Weitere Shops“ und klein „Anzeige · Provisionslink“. Nirgends „am günstigsten“.
  - **Gesponsert:** „Werbung“-Label, Marke, Rabattcode groß mit „Kopieren“, „Zum Shop“ mit dem Link des
    Creators. Kein Preis, keine weiteren Shops. Das Werbe-Label steht nur in der Karte (nicht doppelt
    neben dem Creator).
- **„Zum Shop“** ruft `open_shop_link(video, link?)` auf: zählt den Klick (weiterhin ohne Personenbezug
  in `offer_clicks`) und liefert das Ziel. Ohne Link-Wahl: Wishlo → Link mit niedrigstem aktuellem
  Preis, sonst der erste; gesponsert → Creator-Link **exakt wie eingegeben**. Wishlo-Links gehen bis
  Schritt 6 als bereinigter Link (ohne fremde Partner-Parameter) raus; dort kommt die
  Affiliate-Umwandlung samt Klick-ID über eine Edge Function.
- **„Weitere Shops“:** Sheet mit allen Links des Videos (`get_video_prices`), nach Preis sortiert, Links
  ohne aktuellen Preis am Ende mit „Preis im Shop“ bzw. „Gerade nicht lieferbar“. Der Preisvergleich
  je Produkt („Preise vergleichen“) bleibt für Wunschliste, Chat und Produktseite.
- **In-App-Browser:** Shop-Links öffnen in Custom Tabs / Safari View Controller
  (`LaunchMode.inAppBrowserView`), bei Fehler im externen Browser.
- **„Ich hab's gekauft“** setzt die Reaktion „Hab ich schon“: Der Wunsch verschwindet aus der
  Wunschliste und steht unter „Hab ich schon“ (besorgt). Ohne Zufriedenheitsfrage (gerade erst
  gekauft); „Rückgängig“ stellt auch den Wunsch wieder her. Es gilt für das aktive Profil.
- **Budget-Filter:** €-Knopf oben im Feed, Mehrfachauswahl der vier Preisbänder, gilt für beide Tabs.
  Bei aktivem Filter fallen Videos ohne aktuellen Preis (auch gesponserte) heraus; leerer Feed zeigt
  „Filter zurücksetzen“.

## Creator-Programm, Schritt 6: Affiliate-Links, Klick-Tracking, Creator-Provision (15. Dezember 2026)

- **Jeder Shop-Klick über die Edge Function `shop-click`:** Die App schickt Video bzw. Link (und das
  aktive Profil nur mit Tracking-Einwilligung). `click_resolve` läuft als Nutzer (prüft Sichtbarkeit,
  wählt den Link wie in Schritt 5), die Function baut das Ziel, `click_record` speichert als Service
  (user/Konto, Profil, Video, Link, Art, Netzwerk, Ziel). Ohne Einwilligung: Klick ohne Profil (Konto
  bleibt für den Missbrauchsschutz `clicks_per_hour`). `open_offer` und `open_shop_link` sind
  geschlossen; auch der Preisvergleich der Wunschliste läuft über `shop-click`.
- **Ziel:** Wishlo-Video → fremde Partner-Parameter entfernen, Provisionslink des Netzwerks mit der
  **Klick-ID als SubID**; Amazon → eigener Partner-Tag (keine SubID möglich); gesponsert → Link des
  Creators **unverändert**, nur gezählt.
- **Netzwerk austauschbar** (`AffiliateNetwork` in `_shared/affiliate.ts`: `wrap` + `transactions`):
  Skimlinks (Link + Abgleich), Sovrn (nur Link), Mock (lokal), keins. Auswahl per `AFFILIATE_NETWORK`.
- **Täglicher Abgleich** (`affiliate-sync`): letzte 90 Tage, idempotent je (Netzwerk, Transaktions-ID).
  SubID → Klick → Video → Creator. Creator-Anteil = `creators.commission_bp` (Standard 70 %) der
  **Netto-Provision**, beim ersten Eintrag festgehalten; Storno → 0; gesponserte Videos und Wishlos
  eigene Videos → kein Anteil. Bestätigter Kauf mit Profil am Klick → Reaktion „Hab ich schon“
  (Wunsch wandert wie bei „Ich hab's gekauft“). Ausgezahlte Transaktionen ändert ein späterer
  Abgleich nicht mehr (spätere Stornos nach Auszahlung: manuell, selten).
- **Auszahlung** (`creator-payouts`, monatlich am 2.): nur bestätigt **und** Rückgabefrist
  (`affiliate_return_days`, 30 Tage ab Kauf) vorbei, ab 25 €, nur EUR, nur mit verifiziertem
  Stripe-Express-Konto (dasselbe wie für Geschenkgruppen). Fehlgeschlagene Überweisung gibt die
  Beträge für den nächsten Monat frei. Ohne Stripe-Schlüssel wird nie etwas als ausgezahlt markiert.
- **Creator-Dashboard** (App: Profil → „Einnahmen“): Klicks, Käufe, offen (unbestätigt), bestätigt,
  auszahlbar, ausgezahlt – gesamt und je Video; Regeln, Auszahlungskonto, Hinweise zu Amazon (keine
  Zuordnung möglich) und gesponserten Videos (nur Klicks).
- **Admin-Einnahmen** (Web): echte Zahlen (Klicks nach Art, Käufe, Provision, Creator-Anteil, offene
  Auszahlungen, Amazon-Gesamtumsatz, letzter Abgleich) und Eingabe des Amazon-Monatsumsatzes.
- Alle neuen Tabellen (`clicks`, `affiliate_transactions`, `creator_payouts`, `amazon_revenue`,
  `affiliate_sync_log`) sind ohne Client-Zugriff; Creator sehen nur eigene Summen über
  `get_creator_earnings`.

## Creator-Programm, Schritt 7: Qualitätskontrolle (15. Dezember 2026)

**Melden.** Videos haben zwei zusätzliche Gründe: „Preis, Link oder Produkt stimmt nicht“ (`misleading`) und „Werbung nicht gekennzeichnet“ (`undisclosed_ad`). Dazu kommt optionaler Freitext (`reports.details`, max. 500 Zeichen), der bei „Etwas anderes“ Pflicht ist. Kommentare, Nachrichten und Profile behalten das kurze Ein-Tipp-Menü.
- Ab `report_hide_threshold` (3) Meldungen verschiedener Profile geht ein Live-Video zurück in die Prüfung. Es bekommt `review_reason = 'reported'`, die Meldungen stehen auf `in_review`, und das Moderationsprotokoll erhält einen Eintrag (`provider = 'reports'`, Gründe).
- Der Creator sieht „Gemeldet – wird geprüft“.
- Die Admin-Prüfung zeigt die Gründe lesbar, mit Freitext und Zeitpunkt.
- Freigeben weist die Meldungen ab; Ablehnen erledigt sie.

**Verhaltensdaten.** `record_view` zählt jeden Aufruf anonym in `video_stats`: Aufrufe, Sehdauer, zu Ende gesehen und schnell weggewischt (nicht zu Ende und unter `quick_skip_ms` = 2 s). Aufrufe unter 300 ms meldet die App gar nicht, das ist Durchscrollen.
- Die persönliche Sehhistorie (`video_views`) für „schon gesehen“ und Vorlieben wird nur mit Analyse-Einwilligung geschrieben (`p_personal`).
- Likes, Merken, Teilen, Klicks und Meldungen zählt `app.refresh_video_stats()` stündlich per pg_cron (`video-stats`).

**Qualitätswert.** Pro Video gibt es Raten mit Bayes-Glättung: Abschluss, Wegwischen, Likes und Klicks je Aufruf. Bei wenigen Aufrufen (`quality_prior_views` = 20) liegen sie nahe am angenommenen Durchschnitt.
- Gewichtet nach `quality_weights`, minus 0,5 pro offener Meldung, begrenzt auf −3 … 3. Ohne Daten ist der Wert 0.
- Der Wert fließt mit `feed_weights.quality` (1,0) in `get_feed` ein.
- Alle Gewichte stehen in `app_settings` und lassen sich ohne Deploy anpassen.

**Vorbereitet, nicht gebaut:**
- **Vertrauensstufen:** `app.creator_trust(profile)` liefert freigegebene Videos, Problemvideos und `eligible`.
  - Ein Problemvideo ist eins, das wegen Meldungen offline ging oder nach Veröffentlichung abgelehnt wurde.
  - `eligible` gilt ab `trust_auto_live_after` = 10 Freigaben ohne Problemvideo.
  - Die Admin-Prüfung zeigt die Kennzahl an.
  - Einstellungen: `trust_auto_live_enabled` (false) und `trust_spot_check_percent` (10).
  - Zum Aktivieren muss `begin_creator_upload` bzw. der Mux-Webhook bei `eligible` und eingeschaltet direkt `live` setzen und dabei per Zufall `trust_spot_check_percent` % trotzdem in `review` schicken. Ein Problemvideo setzt die Stufe automatisch zurück, weil `eligible` dann false ist.
- **KI-Prüfung:** Die Schnittstelle besteht schon (Moderations-Stub aus M4, `moderation_events` mit `provider`). Ein Anbieter schreibt dort `verdict` (`ok`/`review`/`reject`) mit Gründen. Bei `review`/`reject` bleibt das Video in der Admin-Prüfung, die die Ergebnisse unter „Automatische Prüfungen“ zeigt.
- **Verwarnungen:** `moderation_actions`/`strikes` aus M9 gibt es für Konten. Geplant ist, dass Ablehnungen mit `missing_label`/`link_mismatch` und abgewiesene Meldungen in eine Creator-Verwarnung münden. Ab X Verwarnungen sinkt die Vertrauensstufe und es folgt ein Hinweis bzw. eine Sperre. Noch nicht verdrahtet.

## Creator-Programm, Schritt 8: Sicherheit & Recht (15. Dezember 2026)

**RLS und Rechte.** Alle Tabellen in `public` haben RLS. Meta-Tests in `00_rls_coverage` sichern das ab:
- Keine Tabelle ist ohne Policy, außer bewusst backend-only.
- `anon` hat keine Tabellenrechte.
- App-Rollen haben kein TRUNCATE/TRIGGER/REFERENCES. Vorher hatte `authenticated` TRUNCATE auf 46 Tabellen; über die API war das nicht erreichbar, bei direktem DB-Zugang hätte es RLS umgangen. Default Privileges sind ebenfalls angepasst.
- Schreibrechte gibt es nur, wo eine Policy das Schreiben regelt.
- Ohne Anmeldung sind nur Teilen-Links und Gastzugang aufrufbar (feste Liste).
- Keine security-definer-Funktion ist für PUBLIC freigegeben.

Interne Funktionen mit Seiteneffekt (`app.notify`, `app.set_account_ban`, Zahlungs- und Push-Helfer, `refresh_video_stats`, `creator_trust`) sind nur noch aus Backend-Funktionen aufrufbar.

**Creator sehen nur eigene Daten.**
- `creators`, `creator_applications` und `link_checks` sind per Policy auf das eigene Profil beschränkt.
- `get_creator_earnings` rechnet nur eigene Videos.
- Admin-Funktionen verlangen `require_admin`.
- `clicks`, `affiliate_transactions`, `creator_payouts` und `amazon_revenue` sind für die App gar nicht lesbar.
- Tests: `19_security_legal`.

**Klicks, Umsätze, Preise nur über Edge Functions.** `shop_links` (Preise), `price_fetch_log`, `product_best_prices`, Klick-, Umsatz- und Auszahlungstabellen sowie `video_stats` haben keine Schreibrechte für App-Rollen. Die schreibenden Funktionen (`click_record`, `affiliate_store_transactions`, `price_refresh_*`, `creator_payout_*`, `open_offer`) darf nur die Service-Rolle aufrufen. Beides ist getestet.

**Tracking nur nach Einwilligung.**
- Die App fragt einmal nach der Analyse-Einwilligung (wie bisher). PostHog sendet nur mit Einwilligung.
- Neu: Der Stand wird an den Server gemeldet (`set_analytics_consent`) und als Nachweis protokolliert (`consent_events`, DSGVO Art. 7 Abs. 1).
- Der Server prüft die Einwilligung selbst: Persönliche Sehhistorie (`video_views`) und Klicks mit Profilbezug (`click_resolve`) gibt es nur, wenn die Einwilligung auch serverseitig vorliegt. Das App-Flag allein reicht nicht.
- Ein Widerruf löscht die persönliche Sehhistorie.
- Ohne Einwilligung bleiben nur anonyme Zähler je Video (Qualitätswert) und Klicks ohne Personenbezug (für die Provision nötig, berechtigtes Interesse).
- Der Status lässt sich nicht per Kontoupdate ändern.
- Sentry läuft ohne PII (`sendDefaultPii = false`, Scrubbing).
- Die Web-Ansicht zählt geteilte Links serverseitig, ohne Cookies und mit zufälliger ID je Aufruf. Es gibt keinen Zugriff aufs Endgerät, daher keine Einwilligung nach § 25 TDDDG nötig.
- Bestehende Nutzer: Beim nächsten App-Start überträgt die App den lokalen Stand. Bis dahin gilt serverseitig „keine Einwilligung“.

**DSA Notice-and-Action.**
- Meldungen haben jetzt:
  - `created_at` (Eingang) und `updated_at`;
  - `handled_at` und `handled_by` (Entscheidung);
  - `automated` (Schwellwert);
  - einen vollständigen Statusverlauf (`report_events`).
- Die meldende Person sieht unter Einstellungen → „Meine Meldungen“ ihre Meldungen der letzten 12 Monate mit Stand: eingegangen, in Prüfung, Maßnahme ergriffen oder kein Verstoß, jeweils mit Zeitpunkt. Das ist die Eingangsbestätigung nach Art. 16 Abs. 4.
- Bei der Entscheidung bekommt sie eine Benachrichtigung bzw. einen Push (Art. 16 Abs. 5).
- Betroffene Creator sehen die Begründung (Art. 17) bereits unter „Meine Videos“ bzw. „Hinweise der Moderation“ mit Widerspruch (Art. 20, seit M9).
- Für den Transparenzbericht (Art. 15/24) liefert `admin_get_dsa_stats` die Kennzahlen; das Web-Admin zeigt sie im Tab „Transparenz (DSA)“:
  - Meldungen nach Art, Grund und Ergebnis;
  - Median-Bearbeitungszeit;
  - automatische Offline-Schaltungen;
  - Maßnahmen und Widersprüche.
- Der Datenexport enthält Einwilligungen und eigene Meldungen.

**Shop-Links: Schutz vor Zugriffen ins interne Netz.**
- Vor jedem Abruf und nach jeder Weiterleitung prüft `fetchPage` jetzt auch die aufgelösten IP-Adressen (A/AAAA), nicht nur den Hostnamen. Private, lokale und reservierte Netze, auch IPv6 und IPv4-gemappt, werden abgelehnt. Das schützt gegen DNS-Einträge, die auf interne Adressen zeigen.
- Restrisiko: Zwischen Prüfung und Abruf löst `fetch` den Namen erneut auf (Rebinding mit sehr kurzer TTL). Vollständig verhindern lässt sich das nur mit einem Egress-Proxy bzw. Netzwerk-Regeln der Laufzeit.
- Bietet die Laufzeit kein `Deno.resolveDns`, gilt nur die Namensprüfung.

## Zusammenführung mit dem UI-Stand (`wip/demo-ui`)

Das abgestimmte App-Design hat Vorrang; die Creator-Funktionen sind so eingeordnet:

- Feed: schmale Produktzeile statt Shop-Knöpfen. Wishlo-Videos öffnen die Produktseite, dort öffnet „Wo am günstigsten?“ direkt den günstigsten Shop (Klick über `shop-click`), danach Hinweis mit „Andere Shops“. Gesponserte Videos: Zeile mit „Werbung“, Marke und Rabattcode (kopierbar); Antippen öffnet den unveränderten Creator-Link.
- „Ich hab's gekauft“ ist in „Hab ich schon“ (Geschenk-Menü, Sterne + Satz) aufgegangen.
- Melden mit den neuen Gründen über das „…“-Menü.
- ＋ oben links im Feed nur für Creator und das Wishlo-Team; Creator-Bereich (Bewerbung, Einnahmen) und „Meine Meldungen“ hinter dem Zahnrad (`/settings/creator/…`).
- Budget-Filter oben im Feed neben „Für dich | Freunde“.

Das Backend dazu ist nachgezogen (siehe „Backend für den UI-Stand“ unten).

## Design-Überarbeitung (Dezember 2026)

Ziel: hochwertig, ruhig, übersichtlich – ohne Effekthascherei und ohne bunte Verläufe. Funktionen unverändert.

- **Schrift:** Inter (OFL, liegt in `app/assets/fonts/`, Lizenz `Inter-OFL.txt`), leicht negativer Zeichenabstand bei Überschriften.
- **Farben** (`core/theme/app_colors.dart`): Tinte `#141413` als Primärfarbe, warmer Hintergrund `#F7F6F3`, weiße Karten mit Haarlinie, ein Akzent (Korall `#E2553E`) nur für Herz, Badges und Hinweise. Feed dunkel in neutralem Anthrazit. Kindermodus weiter mit eigenem Rahmen (Petrol).
- **Komponenten** (`core/theme/app_theme.dart`): explizite ColorSchemes statt Seed-Farbe, flache AppBar, Karten Radius 16, Buttons Radius 12, gefüllte Eingabefelder ohne Rahmen, Bottom-Sheets mit Griff, schwebende Snackbar.
- **Feed:** Seitenleiste mit freien Symbolen (Schatten statt schwarzer Kreise), Produktzeile als Glasfläche, Kategorie-Platzhalter mit gedämpften Tönen.

## Backend für den UI-Stand (Dezember 2026)

Alles, was der abgestimmte App-Stand bisher nur in der Demo konnte, läuft jetzt über Postgres-Funktionen, RLS und Edge Functions (Migrationen `20261221000100` bis `…0600`, pgTAP `20`–`23`).

- **Wunsch getrennt vom Like:** Reaktion `wish` füllt die Standard-Wunschliste (vorher tat das das Like). Regeln: Like steht für sich (nur „nicht mein Ding“ nimmt es zurück); Wunsch und „hab ich schon“ schließen sich aus; „nicht mein Ding“ nimmt Like und Wunsch zurück, „hab ich schon“ bleibt. Bestand: jedes bisherige Like wurde zusätzlich ein Wunsch. Wünsche sind wie Likes für Freunde sichtbar.
- **Zufriedenheit:** 1–5 Sterne (`'1'…'5'`) und ein kurzer Satz (≤ 280 Zeichen, nicht für Kinderprofile). Alte Werte happy/okay/unhappy werden als 5/3/1 gespeichert und weiter angenommen. Produktseite: Sterne-Verteilung anonym ab 3 Bewertungen, Bewertungen mit Namen nur von Profilen, die man ohnehin sehen darf (Freunde zuerst).
- **Feed:** `wished`, Foto-Beiträge (`media_type`, `image_urls`), Tab „Freunde“ mit `friend_reason` und `p_friend_mode` (`wishes` = Wünsche aus allen sichtbaren Listen, `might_like` = Likes + Vorschläge mit Grund). Je Video zählt die wichtigste Aktivität: Wunsch vor Like vor eigenem Video vor Vorschlag.
- **Vorschläge** (`app.suggestions_for`, `get_gift_suggestions`): Produkte mit Live-Video, die zu sichtbaren Likes, Wünschen, „hab ich“ (nicht unzufrieden) und Interessen passen; „nicht mein Ding“ bleibt privat und fließt nicht ein.
- **Gemeinsame Listen:** `event_date` und Partner (nur befreundete Hauptprofile, höchstens 5, nur per Funktion). Partner gehören zur Empfängerseite: Sie sehen weder Reservierungen noch Geschenkgruppen auf der Liste (`app.can_read_reservation`, `app.is_recipient_side`). Die Liste erscheint auch beim Partner.
- **Eigene Einträge ohne Link** (Wunsch oder „hab ich“): interne Produkte mit `custom_profile_id`, nur lesbar für wer das Profil sehen darf, nur in Listen dieses Profils, verschwinden mit dem letzten Eintrag. Der Betrag ist die Schätzung des Wünschenden (`custom_price_cents`), kein Shop-Preis, ohne Preisvergleich – die Regel „Preise nie von Hand“ gilt für Shop-Produkte.
- **Folgen** über `set_follow` (nur sichtbare Hauptprofile). Profilkopf mit Freunden, Followern, „folge ich“ und Mitpflegenden.
- **Profile ohne App (Kontakte):** Profiltyp `contact`, wie Kinderprofile nie öffentlich, kein Handle, nur für Pfleger sichtbar. Mitpflegen per Link `/m/<token>` (nur Hash gespeichert, 14 Tage, einmal einlösbar; gilt auch für Kinderprofile). Bei Kontolöschung gehen Kontakte wie Kinder an einen weiteren Pfleger.
- **Anlässe:** eigene Anlässe (jährlich oder einmalig, privat). `get_occasions` liefert dazu Geburtstage von Freunden und gepflegten Profilen sowie Listen mit Datum von Freunden.
- **Foto-Beiträge:** `create-upload` mit `mediaType: photos` → `begin_photo_upload` (dieselben Regeln wie Videos außer Länge/Auflösung), die App lädt 1–10 Bilder nach `post-images/<id>/<n>.jpg` (Speicher-Policy: nur eigener, offener Beitrag, höchstens angekündigte Anzahl), danach `{ action: "finish" }`: Bilder zählen, URLs übernehmen (`complete_photo_upload`, nur Service-Rolle), automatische Prüfung wie bei Videos. Gelöschte Beiträge räumen ihre Bilder über `media_cleanup` auf.

## Steckbrief für Profile ohne App (Dezember 2026)

- **Keine Vorschlagsliste mehr im Profil ohne App.** Der Tab „Könnte Mama gefallen“ ist durch „Steckbrief“ ersetzt. Ideen sieht man nur beim Wischen in Entdecken (Tab „Freunde“, Person „Mama“ unter „Ohne App“ oder über „Ideen für Mama entdecken“).
- **Fragebogen statt Likes:** Alter, Freizeit, Stil, ruhig/gesellig, was am meisten freut (je eine Antwort) und bis zu 3 Interessen. Die festen Schlüssel stehen in `app.is_trait_key` und `profile/domain/traits.dart`. Gespeichert wird nur über `set_profile_traits`, lesen dürfen nur die Pfleger (RLS).
- **Vorschläge:** was sich Hauptprofile mit mindestens 3 gleichen Antworten wünschen (Reaktion `wish`), gewichtet nach Übereinstimmung. Anonym: ein Produkt erscheint erst, wenn mindestens 2 solche Personen es sich wünschen. Die Werte stehen in `app_settings.trait_match` (`min_traits`, `min_shared`, `min_peers`).
- **Einschätzung beim Vormerken:** Bei Profilen ohne App nie aus Likes. `get_gift_fit` liefert `needs_traits` (mit Knopf zum Fragebogen), `good` („3 Leute mit gleichem Steckbrief wünschen sich das“) oder `no_match`. Profile mit App wie bisher (`app.gift_fit_from_likes`).
- **Eigenes Profil:** Den Steckbrief kann man unter „Profil bearbeiten“ freiwillig ausfüllen. Nur dann zählt man für Vorschläge an andere; die Antworten sieht niemand.
- **Demo:** simuliert die „Leute mit gleichem Steckbrief“ über eine feste Zuordnung Antwort → Kategorien (`traitCategories` in `demo_world.dart`).
- **Nebenbei behoben:** Ausgewählte Chips (z. B. Interessen) hatten dunklen Text auf dunklem Grund.

## Profil ohne App: Wünsche, Abgleich bei Ideen, „Hat es gefallen?“ (Dezember 2026)

- **Profil ohne App:** Tabs „Wünsche“ (Pfleger tragen ein) und „Hat Mama schon“. Der Steckbrief steht nicht mehr dauerhaft im Profil: Fehlt er, erscheint ein Hinweis. Ist er ausgefüllt, gibt es nur „Ideen für Mama entdecken“. Bearbeiten geht über das Symbol oben rechts.
- **Entdecken:** Einträge auf Mamas Liste heißen „Steht auf Mamas Liste“, nicht „Mama wünscht sich das“, weil die Pfleger sie eingetragen haben.
- **Abgleich bei jeder Idee:** Unter jeder Idee steht das Urteil mit dem wichtigsten Grund (aus `get_gift_fit`), z. B. „Passt eher nicht zu Mama · 2 Leuten mit gleichem Steckbrief hat es nicht gefallen“.
- **Verschenkt → Rückfrage:** Im Menü einer Idee gibt es „Verschenkt“ (`mark_gift_given`). Die Idee verschwindet, und es entsteht eine Rückfrage (`gift_feedback`).
  - Profil ohne App: Es steht sofort unter „Hat Mama schon“, und der Pfleger wird gleich gefragt: „Wie kam es bei Mama an?“ (1–5 Sterne, optional ein Satz).
  - Beschenkte mit App: Sie sehen in ihrem Profil „Wie gefällt dir …? Geschenk von Anna“. Erst ihre Antwort legt es unter „Hab ich schon“ ab. „Weiß ich nicht“ verwirft die Rückfrage.
- **Fließt in Empfehlungen ein:**
  - Die Antwort ist eine normale „Hab ich schon“-Bewertung und zählt anonym bei „x % der Besitzer sind zufrieden“.
  - Beim Steckbrief zählen jetzt auch Profile ohne App als „Leute wie Mama“. 4–5 Sterne zählen wie ein Wunsch, 1–2 Sterne sprechen dagegen („Leuten mit gleichem Steckbrief hat es nicht gefallen“ → „Passt eher nicht“). Auch hier gilt: erst ab 2 Personen.
- **Nach Geschenkgruppen:** Bei der Auszahlung entsteht automatisch eine Rückfrage (Trigger auf `gift_groups`). Fällig ist sie 2 Wochen nach dem späteren von zwei Zeitpunkten (`app.group_feedback_due`, Tage in `app_settings.gift_feedback_delay_days`):
  - der Auszahlung,
  - dem Anlass: das Datum der Liste des Wunsches, sonst der nächste Geburtstag innerhalb von 120 Tagen nach Gruppenstart.
- **Vorher ist sie für den Beschenkten unsichtbar** (RLS und Funktion), damit er nicht vorab erfährt, was er bekommt. Nur der Organisator sieht, dass nachgefragt wird.
- Bei Kindern antworten die Eltern, nur mit Sternen und ohne Kommentar. Der Text lautet „Gemeinsames Geschenk, organisiert von David“.

## Herkunft von Wünschen bei Profilen ohne App (Dezember 2026)

- Auf der Liste eines Profils ohne App steht unter jedem Wunsch, woher man davon weiß:
  - „Mama hat es dir gesagt“
  - „Sybille hat es David gesagt“
  - „Du hast es mitbekommen“
- **Datenmodell:** `wishlist_items` bekommt drei Spalten:
  - `source`: `said`, `noticed` oder `other`
  - `source_name`: nur bei `other`, 1–60 Zeichen
  - `added_by_profile_id`: wird per Trigger beim Eintragen gesetzt
- **Setzen:** über `set_wish_source`, nur für Verwalter des Profils.
- **Sichtbarkeit:** `get_wishlist_items` liefert Herkunft und „eingetragen von“ nur an Verwalter. Teilen-Links und Besucher sehen sie nie.
- **Ablauf:**
  - Beim freien Eintragen eines Wunsches für Mama kommt gleich „Woher weißt du das?“ mit drei Antworten: „Mama hat es mir gesagt“, „Hab ich selbst mitbekommen“ oder „Jemand anderes hat es mir gesagt“ mit Name. „Später“ überspringt die Frage.
  - Fehlt die Herkunft, steht auf der Karte „Woher? Antippen“. Ändern geht auch im Bearbeiten-Sheet.
- **Mehrere Pfleger:** Hat ein anderer Pfleger den Wunsch eingetragen, steht dessen Name im Satz („… hat es David gesagt“).
- **Demo:** Mamas Beispielwünsche haben eine Herkunft: Kräutergarten „Du hast es mitbekommen“ (Notiz „Hat sie im Laden bewundert“), Kochbuch „Sybille hat es dir gesagt“.

## Likes zählen immer für mich (Dezember 2026)

- Ein Like ist nur „gefällt mir“. Es fließt in die eigenen Vorlieben ein (Feed, Vorschläge), landet aber nie auf der Wunschliste. Dafür gibt es „Wünsch ich mir“ im Geschenk-Menü.
- **Erster Like (einmalig):** Ein Hinweis erklärt das: „Gefällt dir – dein Feed lernt daraus. Auf deine Wunschliste kommt es nur mit ‚Wünsch ich mir‘.“
  - Gespeichert wird das in `SharedPreferences` unter `like_hint_seen`, also einmal pro Gerät.
  - Kommt nur im Hauptprofil, nicht im Kinderprofil (dort zeigt der farbige Rahmen, für wen man likt).
- **Freunde-Tab:** Unter der Freundesauswahl steht dauerhaft „Deine Likes zählen für dich“ bzw. „Du stöberst bei Carla · deine Likes zählen für dich“.
- **Wer eigentlich für Carla liken wollte:** Der Hinweis beim ersten Like hat den Knopf „Für Carla merken“. Er merkt die Idee direkt vor, ohne Auswahl-Sheet. Gemeint ist der ausgewählte Freund oder, bei „Alle“, der Freund, von dem das Video stammt.
- **Rückfrage nach dem Schenken:** Statt „Nicht bekommen“ steht dort für alle „Weiß ich nicht“. Das schließt die Rückfrage ohne Bewertung.
- **Profil:** Der Tab heißt „Meine Beiträge“ statt „Meine Videos“, weil es auch Foto-Beiträge gibt. Im fremden Profil heißt er „Beiträge“.

## Likes sind privat (Dezember 2026)

- **Wer was sieht:** Likes sieht nur, wer das Profil verwaltet (RLS auf `reactions`). Wünsche und „Hab ich schon“ bleiben für Freunde sichtbar.
- **Freunde-Feed:**
  - „Carla gefällt das“ gibt es nicht mehr.
  - Wünsche heißen „Carla wünscht sich das“. Das ist das Signal zum Schenken.
- **„Könnte Carla gefallen“:** Ab 2 Likes in einer Kategorie (`app_settings.friend_taste.min_likes`) zeigt der Freunde-Feed Videos aus dieser Kategorie mit dem Grund „Mag schon 3 Sachen aus Küche“ (`similar_likes`). Welches Video sie geliket hat, verrät das nicht.
- **Anonym wirken Likes weiter:** in Zählern, im Ranking, im eigenen Feed und in der Einschätzung „Könnte gut gefallen“.
- Migration `20261221001100_private_likes.sql`, Tests in `28_private_likes.test.sql`.
