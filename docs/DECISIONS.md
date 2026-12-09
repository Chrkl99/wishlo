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
