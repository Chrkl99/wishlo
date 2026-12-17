# Wishlo – Produktspezifikation

Stand: 9. Dezember 2026

## Überblick

Wishlo (Arbeitstitel) ist ein Video-Feed für Geschenkideen: Nutzer swipen durch kurze Produktvideos, liken, was ihnen gefällt (privat, nur für den eigenen Feed), und legen mit „Wünsch ich mir“ ihr Wunschprofil an. Freunde und Familie sehen dieses Profil, gründen eine Geschenkgruppe, sammeln dort das Geld und kaufen beim günstigsten Händler.

**Kernversprechen:** Nie wieder raten, was jemand will – und nie wieder Geld per PayPal hinterherlaufen.

**Zielgruppe:** Familien und Freundeskreise mit vielen Geschenkanlässen (Geburtstage, Weihnachten, Kommunion, Hochzeit). Eltern verwalten zusätzlich Wunschlisten ihrer Kinder.

**Plattformen:** iOS und Android als native App aus einer Codebasis. Dazu eine schlanke Web-Ansicht für geteilte Profile und Wunschlisten, damit Empfänger eines Links nichts installieren müssen.

**Sprache und Markt:** Start auf Deutsch, alle Texte von Anfang an übersetzbar (i18n), Währung und Händler pro Land konfigurierbar, damit ein späterer US-Start ohne Umbau möglich ist.

**Nicht Teil des Produkts:** Einbetten fremder Videos (TikTok, Instagram), Geldanlage-Funktionen, Kauf direkt in der App.

## Konto und Profile

Ein Konto gehört einer erwachsenen Person und kann mehrere Profile tragen: das eigene Hauptprofil und beliebig viele Kinder-Unterprofile. Kinder bekommen kein eigenes Login und bedienen die App nicht selbst.

| Element | Beschreibung | Pflicht |
| --- | --- | --- |
| Konto | Login per E-Mail, Apple, Google; Telefonnummer optional für Kontaktsuche | ja |
| Hauptprofil | Name, @Benutzername, Profilbild, Geburtstag (Tag + Monat, Jahr optional), kurze Bio | ja |
| Größen und Vorlieben | Kleider-, Schuh-, Ringgröße, Lieblingsfarben, „mag ich nicht"-Liste | nein |
| Adresse | Lieferadresse, nur für Gruppen sichtbar, die für diese Person sammeln | nein |
| Kinder-Unterprofil | Name, Bild, Geburtstag, Alterskategorie; wird vom Elternteil verwaltet | nein |

**Profilwechsel:** Oben im Feed tippt man auf sein Avatar und wechselt ins Kinder-Unterprofil. Alles, was man dort liked, landet auf der Liste des Kindes.

**Sichtbarkeit pro Profil:** öffentlich, nur Follower/Freunde oder nur per Link. Standard für Erwachsene: Freunde. Standard für Kinder: nur per Link, nie öffentlich durchsuchbar.

**Beziehungen:** Gegenseitige Freundschaft (Anfrage + Bestätigung) für Familie und Freunde; einseitiges Folgen für Creator. Kontakte aus dem Adressbuch können nach Zustimmung abgeglichen werden.

**Onboarding (unter 60 Sekunden):** Anmelden → Name und Geburtstag → 3 bis 5 Interessen wählen (Startwerte für den Feed) → direkt in den Feed. Profilbild und Größen erst später abfragen.

## Video-Feed

Der Feed ist ein vertikaler Vollbild-Feed: ein Video pro Bildschirm, nach oben wischen für das nächste. Jedes Video stellt genau ein Produkt vor und ist mit einem Produkteintrag verknüpft.

### Reaktionen auf ein Video

| Aktion | Geste / Button | Wirkung |
| --- | --- | --- |
| Like | Herz oder Doppeltipp | Produkt landet in der Wunschliste des aktiven Profils |
| Hab ich schon | eigener Button | Signal für den Algorithmus; Produkt erscheint im Profil als „hab ich", damit es niemand doppelt schenkt |
| Nicht mein Ding | lange drücken → Menü | weniger Ähnliches im Feed |
| Speichern | Lesezeichen | privat gemerkt, nicht auf der Wunschliste (z. B. als Geschenkidee für andere) |
| Kommentieren | Sprechblase | öffentlicher Kommentar unter dem Video |
| Teilen | Pfeil | Link nach außen oder direkt in einen Chat der App |
| Für jemanden vormerken | Geschenk-Symbol | Produkt einem Freund zuordnen („Idee für Mama"), nur für mich sichtbar |

### Produktkarte im Video

Unten im Video steht eine Karte mit Produktname, Bild, Preis ab (aus dem Preisvergleich) und dem Button „Wo am günstigsten?".

### Kommentare

- Antworten auf Kommentare (eine Ebene tief), Likes auf Kommentare
- Melden und Ausblenden; Ersteller kann Kommentare unter eigenen Videos löschen
- Kinderprofile kommentieren nicht

### Gespeichert

Eigener Bereich im Profil mit Ordnern („Ideen für Papa", „Weihnachten"). Nur für den Nutzer selbst sichtbar.

### Video hochladen

Jeder Nutzer kann Videos mit Geschenkideen hochladen.

1. Video aufnehmen oder aus der Galerie wählen (max. 60 Sekunden, Hochformat)
2. Kürzen, Text-Overlay, Cover-Bild wählen
3. Produkt verknüpfen: Suche im Produktkatalog, per Link (URL einfügen) oder per Barcode-Scan
4. Kategorie, Anlass, Altersgruppe und Preisspanne taggen
5. Veröffentlichen; Video läuft durch die automatische Prüfung (siehe Moderation), bevor es im Feed erscheint

Werbekennzeichnung: Beim Upload fragt die App „Bezahlte Partnerschaft?"; wenn ja, erscheint im Video das Label „Werbung".

### Feed-Logik

- Start: Interessen aus dem Onboarding + beliebte Videos
- Danach: Likes, „hab ich schon", Verweildauer, Speichern, Teilen und „Nicht mein Ding" gewichten Kategorien, Preisspannen und Creator
- Zwei Tabs oben: **Für dich** (Algorithmus) und **Freunde** (Wünsche von Freunden, Videos von Freunden und „Könnte gefallen“ aus ihrem Geschmack; einzelne Likes sind privat)
- Im Kinder-Unterprofil zeigt der Feed nur Videos mit passender Alterskategorie

## Wunschprofil

Jedes Like landet automatisch im Profil; wer das Profil besucht, sieht sofort, was er schenken kann.

**Tabs im eigenen Profil:**

- **Wünsche** – alle gelikten Produkte als Raster, neueste zuerst
- **Hab ich schon** – damit Schenkende Doppelte vermeiden
- **Meine Beiträge** – selbst hochgeladene Ideen (Videos und Fotos)
- **Gespeichert** – nur für mich sichtbar

**Was der Nutzer am Wunsch einstellen kann:** Priorität („wünsche ich mir sehr"), Notiz („in Blau, Größe M"), Anlass (Geburtstag, Weihnachten, egal), ausblenden, löschen.

**Ansicht für Besucher:**

- Filter nach Preisspanne, Kategorie und Anlass
- Pro Wunsch: Preis ab, Button „Schenken" und Button „Gruppe starten"
- Status je Wunsch: frei, reserviert (jemand kauft es), Gruppe sammelt (mit Fortschrittsbalken)
- **Der Profilinhaber sieht den Status nicht**, damit die Überraschung bleibt. Er sieht nur, dass seine Wünsche angesehen wurden.

**Anlass-Countdown:** Im Profil steht der nächste Geburtstag. Freunde bekommen 3 Wochen vorher eine Erinnerung mit drei passenden Wünschen aus dem Profil.

## Geschenkgruppen, Geldsammeln und Preisvergleich

Eine Geschenkgruppe bündelt Chat, Geldtopf und Kauf für ein Geschenk an eine Person; der Beschenkte sieht die Gruppe nie.

### Ablauf einer Gruppe

1. **Starten:** Im fremden Profil auf einem Wunsch „Gruppe starten" tippen. Alternativ eine leere Gruppe für eine Person anlegen und Wünsche zur Abstimmung hinzufügen. Wer die Gruppe startet, ist der festgelegte Organisator und Empfänger der Auszahlung; er kann die Rolle an ein anderes Mitglied übergeben.
2. **Einladen:** Freunde aus der App, Kontakte oder per Link (WhatsApp). Wer per Link kommt, kann ohne volles Konto beitreten und zahlen (Gastzugang mit E-Mail).
3. **Abstimmen (optional):** Mehrere Wünsche zur Wahl stellen, jedes Mitglied stimmt ab.
4. **Ziel festlegen:** Zielbetrag = Preis des günstigsten Angebots, optional plus Puffer für Versand, plus Stripe-Auszahlungskosten (siehe Servicegebühr). Aufteilung gleichmäßig oder frei wählbar; Frist (z. B. 5 Tage vor dem Geburtstag).
5. **Einzahlen:** Jedes Mitglied zahlt seinen Anteil in der App per PayPal, Apple Pay, Google Pay, Karte oder SEPA-Lastschrift. Fortschrittsbalken und Liste „wer hat gezahlt".
6. **Erinnern:** Automatische Erinnerung an Mitglieder, die noch nicht gezahlt haben (z. B. nach 2 Tagen und 1 Tag vor Frist); der Organisator kann manuell anstupsen.
7. **Kaufen:** Ist das Ziel erreicht, zahlt die App den gesammelten Topf auf das Konto des Organisators aus; er kauft selbst, z. B. über den Preisvergleich-Link. Einen Kauf direkt in der App gibt es nicht.
8. **Abschließen:** Kaufbeleg hochladen (Foto), Überschuss wird anteilig zurückerstattet oder für Karte/Verpackung freigegeben. Wird das Ziel bis zur Frist nicht erreicht, entscheidet der Organisator: anderes Geschenk wählen oder alles zurückerstatten.

### Funktionen in der Gruppe

- Gruppenchat mit allen Chat-Funktionen (siehe Chat)
- Geldtopf mit Zielbetrag, Fortschritt, Frist und Zahlungsliste
- Wunsch-Karte mit aktuellem Bestpreis und Preisverlauf
- Gemeinsame Grußkarte: jedes Mitglied schreibt einen Satz, die App erzeugt eine digitale Karte zum Verschicken
- Rollen: Organisator (verwaltet Ziel, Frist, Auszahlung) und Mitglied

### Zahlungsabwicklung

Die App nimmt nie selbst fremdes Geld entgegen. Sammeln und Auszahlen läuft über Stripe Connect, einen lizenzierten Zahlungsdienstleister mit Marktplatz-Funktion. Der Organisator wird dort als Empfänger mit Identitätsprüfung (KYC) angelegt, bevor er auszahlen kann.

**PayPal:** läuft als Zahlungsart über Stripe, nicht über eine eigene PayPal-Integration. Für Stripe-Connect-Plattformen muss PayPal im Stripe-Dashboard beantragt werden; Stripe und PayPal prüfen den Antrag, das kann mehrere Wochen dauern. Bis zur Freigabe läuft die App ohne PayPal, die Zahlungsart wird per Konfiguration zugeschaltet.

**Servicegebühr:** Jeder Einzahlende zahlt zu seinem Anteil genau die Stripe-Gebühr seiner Zahlungsart dazu (bei Stripe ein Prozentsatz plus Festbetrag, je nach Karte, SEPA oder Wallet). Die App rechnet sie vor dem Bezahlen aus und zeigt sie getrennt an: „Anteil 25,00 € + Gebühr". So erreicht der Topf immer genau den Zielbetrag, und niemand zahlt mehr als die echten Kosten.

**Auszahlungskosten:** Stripe Connect berechnet für die Auszahlung an den Organisator 2,00 € für das aktive Konto (nur im Monat der Auszahlung) sowie 0,25 % + 0,10 € pro Auszahlung. Die App rechnet diese Kosten beim Festlegen des Zielbetrags ein, so dass sie sich auf alle Mitglieder verteilen. Beispiel: Topf 300 € → 2,00 € + 0,75 € + 0,10 € = 2,85 €, bei 6 Mitgliedern rund 0,48 € pro Person. Gebührenwerte liegen in einer Konfigurationstabelle, nicht im Code.

Die App verdient am Topf nichts, sondern über die Affiliate-Links.

### Preisvergleich

Pro Produkt zeigt die App die günstigsten Angebote: Händler, Preis inkl. Versand, Lieferzeit, Link. Der Link ist ein Affiliate-Link, an dem die App verdient.

**Datenquelle:** idealo. Der Zugang zu den Preisdaten für die App ist freigegeben.

**Technisch:** Die Preisabfrage läuft immer über das eigene Backend (Zwischenspeicher, z. B. 6 Stunden gültig), nie direkt aus der App. So lässt sich die Datenquelle später tauschen, ohne die App neu auszuliefern.

**Preisalarm:** Wer einen Wunsch gespeichert oder vorgemerkt hat, kann sich benachrichtigen lassen, wenn der Preis unter einen Wert fällt.

## Chat

Der Chat verbindet Freunde direkt und ist zugleich der Raum jeder Geschenkgruppe.

| Funktion | Einzelchat | Gruppenchat | Geschenkgruppe |
| --- | --- | --- | --- |
| Textnachrichten, Emojis, Reaktionen | ja | ja | ja |
| Bilder und Videos aus Galerie oder Kamera | ja | ja | ja |
| Videos aus dem Feed teilen (als Vorschau-Karte, abspielbar im Chat) | ja | ja | ja |
| Wunsch oder Produkt teilen (mit Preis und „Schenken"-Button) | ja | ja | ja |
| Sprachnachrichten | später | später | später |
| Umfrage | nein | ja | ja |
| Geldtopf-Karte und Zahlungserinnerungen | nein | nein | ja |

**Grundfunktionen:** Lesebestätigung, Tipp-Anzeige, Push-Benachrichtigung, Nachricht löschen (für alle, innerhalb 1 Stunde), stummschalten, Nutzer blockieren und melden.

**Wer darf schreiben:** Einzelchats nur zwischen Freunden oder nach angenommener Nachrichtenanfrage. Kinder-Unterprofile haben keinen Chat.

**Medienlimits:** Bilder bis 20 MB, Videos bis 2 Minuten. Medien werden beim Upload komprimiert.

**Verschlüsselung:** Transport immer verschlüsselt (TLS). Ende-zu-Ende-Verschlüsselung ist für das MVP nicht vorgesehen, weil sie Moderation und Gastzugang erschwert.

## Kinder-Unterprofil und Wunschliste

Eltern legen für jedes Kind ein Unterprofil an, liken darin Videos stellvertretend für das Kind, das die App nicht selbst bedient, und verschicken die daraus entstehende Wunschliste an Verwandte.

**Anlegen:** Profil → „Kind hinzufügen" → Name, Bild (optional, Avatar statt Foto empfohlen), Geburtstag, Interessen. Ein Kinderprofil kann einem zweiten Elternteil freigegeben werden, damit beide es pflegen.

**Liken im Kinderprofil:**

- Profilwechsel oben im Feed; ein farbiger Rahmen zeigt, dass man gerade für das Kind liked
- Feed zeigt nur Videos der passenden Alterskategorie (0–2, 3–5, 6–9, 10–13, 14–17)
- Kein Kommentieren, kein Hochladen, kein Chat aus dem Kinderprofil

**Die Wunschliste:**

- Wird automatisch aus den Likes erzeugt; Eltern können sortieren, Priorität setzen, Einträge entfernen und Notizen ergänzen („Lego, keine Duplo mehr")
- Mehrere Listen pro Kind möglich, z. B. „Geburtstag 2027" und „Weihnachten"
- Optional ein Budgetrahmen pro Liste („bitte bis 30 €")

**Teilen:**

- Als Link per WhatsApp, E-Mail oder SMS; der Link öffnet eine Web-Ansicht, ohne App-Installation
- Besucher können einen Eintrag reservieren („ich kaufe das"), damit nichts doppelt geschenkt wird; Name nur für andere Schenkende sichtbar, nicht für die Eltern, wenn die Überraschung gewünscht ist
- Aus jedem Eintrag kann eine Geschenkgruppe gestartet werden
- Optional als PDF zum Ausdrucken für Großeltern
- Link widerrufbar und optional mit Ablaufdatum

## Datenmodell

Das Profil, nicht das Konto, ist der zentrale Akteur: Likes, Wunschlisten und Geschenkgruppen hängen immer an einem Profil, damit Kinder-Unterprofile ohne Sonderlogik funktionieren.

| Tabelle | Wichtigste Felder | Beziehung |
| --- | --- | --- |
| accounts | id, email, phone, created_at, country, locale | 1 Konto → n Profile |
| profiles | id, account_id, type (main/child), name, handle, avatar_url, birthday, visibility, age_group | gehört zu accounts |
| profile_managers | profile_id, account_id, role | zweites Elternteil für Kinderprofile |
| friendships | profile_a, profile_b, status (pending/accepted/blocked) | Profil ↔ Profil |
| follows | follower_id, creator_id | einseitig |
| products | id, title, brand, gtin/ean, category, image_url, age_group | 1 Produkt → n Videos, n Angebote |
| offers | product_id, merchant, price, shipping, url, affiliate_url, fetched_at | Preisvergleich-Zwischenspeicher |
| videos | id, creator_profile_id, product_id, stream_id, thumbnail, duration, tags, is_ad, status (processing/review/live/removed) | gehört zu profiles, products |
| reactions | profile_id, video_id, product_id, type (like/owned/not_interested), created_at | ergibt Wunschliste |
| saves | profile_id, video_id, folder_id | privat |
| comments | id, video_id, profile_id, parent_id, text, status | Antworten über parent_id |
| wishlists | id, profile_id, title, occasion, budget, share_token, expires_at | Kinderlisten und Anlass-Listen |
| wishlist_items | wishlist_id, product_id, priority, note, reserved_by, hidden | |
| gift_groups | id, recipient_profile_id, organizer_id, product_id, target_amount, deadline, status | Beschenkter hat keinen Lesezugriff |
| group_members | group_id, profile_id oder guest_email, share_amount, paid_at | |
| payments | id, group_id, member_id, amount, fee, provider_ref, status | Abgleich mit Stripe |
| conversations | id, type (direct/group/gift_group), gift_group_id | |
| messages | id, conversation_id, sender_id, type (text/image/video/shared_video/shared_product/poll), body, media_url, created_at | |
| reports | id, reporter_id, target_type, target_id, reason, status | Moderation |

Alle Geldbeträge als Integer in Cent.

**Regeln, die in der Datenbank erzwungen werden (Row Level Security):**

- Ein Beschenkter kann keine Geschenkgruppe, Reservierung oder Zahlung lesen, die ihn als Empfänger hat
- Kinderprofile sind nur für ihre Manager und per gültigem share_token lesbar
- Gespeicherte Videos und Vormerkungen sind nur für den Eigentümer lesbar

## Technische Architektur

Flutter mit handgeschriebenem Dart-Code (kein FlutterFlow), Supabase als Backend und spezialisierte Dienste für Video und Zahlungen.

```
[App: Flutter, iOS + Android]      [Web-Ansicht: Next.js]
               \                        /
        [Supabase-Backend, EU/Frankfurt]
   Auth | Postgres + RLS | Realtime | Storage | Edge Functions
                         |
              (Edge Functions rufen auf)
                         |
 [Mux: Video + CDN] [Stripe Connect] [idealo] [FCM Push] [Moderation]
```

App und Web-Ansicht sprechen nur mit Supabase; Zahlungen, Preise und Video-Verarbeitung laufen über Edge Functions zu den Spezialdiensten. Abgespielt werden Videos direkt aus dem CDN des Video-Dienstes.

| Baustein | Entscheidung | Warum |
| --- | --- | --- |
| App (iOS + Android) | Flutter, State-Management mit Riverpod, Navigation mit go_router | eine Codebasis, gute Video-Performance |
| Video-Player im Feed | video_player bzw. media_kit mit HLS, Vorladen der nächsten 2 Videos | flüssiges Swipen ohne Ladekringel |
| Backend und Datenbank | Supabase: Postgres, Auth, Row Level Security, Storage, Edge Functions | relationale Daten (Gruppen, Zahlungen) passen zu Postgres |
| Echtzeit (Chat, Fortschrittsbalken) | Supabase Realtime | im Backend enthalten |
| Video-Verarbeitung und Auslieferung | Mux | Umwandlung in mehrere Qualitäten, CDN, Thumbnails |
| Bilder im Chat | Supabase Storage + Bildtransformation | |
| Zahlungen | Stripe Connect | Geldsammeln für Dritte nur über lizenzierten Anbieter |
| Push-Nachrichten | Firebase Cloud Messaging (Android + iOS über APNs) | Standard |
| Deep Links | Universal Links / App Links auf eigener Domain | geteilte Listen und Gruppeneinladungen öffnen direkt die App |
| Web-Ansicht für geteilte Listen | Next.js auf eigener Domain | schnelle Ladezeit und Link-Vorschau in WhatsApp |
| Suche | Postgres-Volltextsuche, später Typesense oder Meilisearch | einfacher Start |
| Empfehlungen | Phase 1: Regeln in Postgres (Kategorie-Gewichte); Phase 2: Embeddings mit pgvector | erst Daten sammeln, dann Modell |
| Moderation | automatische Bild-/Video-Prüfung (z. B. Hive oder AWS Rekognition) + Admin-Oberfläche | Pflicht bei Nutzer-Uploads |
| Analytics und Fehler | PostHog (Ereignisse, Funnels), Sentry (Abstürze) | Messen, was funktioniert |
| Hosting | EU-Region (Frankfurt) | DSGVO |

**Code-Struktur der App:** nach Funktionen getrennt (feature-first): auth, profile, feed, upload, wishlist, gift_group, chat, kids, settings. Jede Funktion mit eigenen Ordnern für Daten, Logik und Oberfläche.

**Geschäftslogik gehört ins Backend:** Zahlungen, Reservierungen, Preisabfragen und Sichtbarkeitsregeln laufen in Edge Functions und Datenbank-Regeln, nie nur in der App.

**Umgebungen:** Entwicklung, Staging, Produktion mit getrennten Supabase-Projekten. Automatische Builds über GitHub Actions oder Codemagic; Tests für Zahlungs- und Sichtbarkeitslogik sind Pflicht.

## Recht, Sicherheit und Moderation

Drei Punkte müssen vor dem Start rechtlich geprüft werden: Geldsammeln, Kinderdaten und Haftung für Nutzer-Videos. Diese Liste ersetzt keine Rechtsberatung.

| Thema | Anforderung in der App | Prüfen mit |
| --- | --- | --- |
| Geldsammeln für Dritte | Abwicklung nur über Stripe Connect; App hält nie Kundengeld; KYC für Organisatoren | Stripe, Anwalt (Zahlungsdiensterecht) |
| Kinderdaten | Kinderprofile ohne Login, nicht öffentlich, Avatar statt Foto empfohlen, Daten löschbar durch Eltern | Datenschutzbeauftragter |
| DSGVO allgemein | Einwilligungen (Kontakte, Tracking), Datenexport, Konto löschen in der App, Hosting in der EU, Auftragsverarbeitungsverträge mit allen Diensten | Datenschutzbeauftragter |
| Nutzer-Videos | Melde-Button, Prüfung gemeldeter Inhalte, Begründung bei Löschung, Widerspruch möglich (Digital Services Act) | Anwalt (IT-Recht) |
| Werbung | Label „Werbung" bei bezahlten Partnerschaften und Affiliate-Hinweis bei Preislinks | Anwalt (Wettbewerbsrecht) |
| Marke und Design | Eigener Name, eigenes Logo, eigenes Design; keine Nachbildung von Instagram- oder TikTok-Elementen über das Muster „vertikaler Feed" hinaus | Markenanwalt, Recherche bei DPMA/EUIPO |
| App-Stores | Konto löschen in der App (Apple-Pflicht), Altersfreigabe, Hinweise zu Nutzerinhalten | Store-Richtlinien |

**Moderation von Videos:**

1. Upload läuft durch automatische Prüfung (Nacktheit, Gewalt, Waffen, Drogen)
2. Unauffällig → live; auffällig → Warteschlange für manuelle Prüfung
3. Gemeldete Videos und Kommentare landen in derselben Warteschlange
4. Wiederholte Verstöße führen zur Sperre des Kontos

**Sicherheit:** Zahlungsdaten nur bei Stripe, nie in der eigenen Datenbank. Teilen-Links mit langen Zufallstoken, widerrufbar. Ratenbegrenzung für Freundschaftsanfragen und Nachrichten gegen Spam.

## MVP-Umfang und Roadmap

Das MVP enthält alle Kernfunktionen in einfacher Form; Komfort kommt in Phase 2 und 3.

| Funktion | MVP | Phase 2 | Phase 3 |
| --- | --- | --- | --- |
| Konto, Profil, Freunde | ja | Kontaktabgleich | |
| Video-Feed mit Like, „hab ich schon", Speichern, Kommentaren | ja | „Freunde"-Tab | lernender Algorithmus (Embeddings) |
| Video-Upload mit Produktverknüpfung | per Link | Katalogsuche, Barcode | Creator-Programm |
| Wunschprofil mit Reservieren | ja | Anlass-Countdown, Erinnerungen | |
| Kinder-Unterprofil und teilbare Liste | ja, Web-Ansicht | PDF, zweites Elternteil | |
| Geschenkgruppe mit Geldtopf | Auszahlung an Organisator | Abstimmung, Grußkarte | |
| Preisvergleich (idealo) | ja | Preisalarm, Preisverlauf | |
| Chat mit Bildern, Videos, geteilten Videos | ja | Sprachnachrichten, Umfragen | |
| Moderation | automatisch + Melden | Admin-Werkzeuge | |

**Startinhalt:** Der Gründer produziert 50 Produktvideos zum Start; die Verteilung auf Kategorien folgt noch. 50 Videos sind beim Swipen in wenigen Minuten durch; deshalb können zum Start auch die ersten Nutzer eigene Ideen hochladen, und der Feed mischt Videos von Freunden bevorzugt ein.

**Erfolgsmessung im MVP:**

- Likes pro Nutzer in der ersten Sitzung (zeigt, ob der Feed packt)
- Anteil der Nutzer, die ihr Profil oder eine Kinderliste teilen
- Anteil geteilter Links, die zu einer neuen Registrierung führen
- Anzahl Geschenkgruppen mit erreichtem Zielbetrag

### Offene Fragen

- [ ] Markenrecherche für den Arbeitstitel Wishlo
- [ ] Bedingungen des idealo-Zugangs festhalten (Abruflimits, Vergütung, Pflicht-Hinweise)
- [ ] Kategorien für die 50 Startvideos festlegen
- [ ] PayPal-Freigabe für Stripe Connect im Stripe-Dashboard früh beantragen (Prüfung dauert mehrere Wochen)
