# EOTA – Charakterbögen des Erzähl-Kanons

> **Projekt:** Pokémon Mystery Dungeon: Echoes of the Abyss (EOTA)<br>
> **Dokumenttyp:** Erzähl-Kanon (Vorschlag v1.0)<br>
> **Dokumentstand:** 17. Juli 2026<br>
> **Bezug:** `eota-lore-weltenbibel.md`, `eota-lore-story-cutscenes.md`, Gesamtdokumentation §15

Dieses Dokument definiert die tragenden Figuren der Story. Es ergänzt die bestehenden Schreibstimmen aus Gesamtdokumentation §15, ersetzt sie nicht. Neue Figuren verwenden ausschließlich vorhandene PMDO-Standard-Sprites und -Porträts; es wird nichts gepixelt.

## 1. Neue Figuren

### 1.1 Celebi – „der Frühlingsgast" (Begleiter, roter Faden, Plottwist)

**Rolle:** Nicht kämpfender Begleiter der Kampagne. Celebi betritt nie den Kampf, steht nie im Team und in keiner Reserve. Es existiert ausschließlich als Ground-Map-NPC und Szenenfigur – der rote Faden zwischen den Dungeons.

**Erscheinung:** Standard-Celebi-Sprite und -Porträt aus dem PMDO-Bestand. Optional, falls die Runtime Schillernd-Darstellung ohne Zusatzaufwand hergibt: die pinke Schillernd-Form als Anspielung auf das PMD-Erkundungsteam-Kanon-Celebi. Kein eigener Asset-Bedarf.

**Stimme und Wesen:** Warm, verspielt, altklug und ein wenig wehmütig – ein kleines Wesen mit sehr alter Geduld. Auf der einsamen Lichtung spricht Celebi persönlich im Singular mit dem gefundenen Pokémon. Nach Plaudageis Teamregistrierung adressiert es grundsätzlich die ganze Gilde, auch wenn gerade nur ein einzelnes Mitglied vor ihm steht. Es gibt Ratschläge als Halbversprechen und weicht direkten Fragen über seine historische Identität mit Charme aus. Sein sprachliches Markenzeichen ist verdrehte Zeit:

> „Ich erinnere mich an morgen. Meistens. An gestern … seltener."
> „Du wirst das gleich sehr gut gemacht haben. Ich mag diese Erinnerung."

**Was Celebi wirklich ist (Twist, Auflösung vor Dungeon 13):** Der wandelnde Begleiter ist **das Echo des Frühlingsgastes** – jenes Celebi, das bei der letzten großen Anhörung am Grund blieb und nach der Regel des Grundes aus allen Köpfen und Registern getilgt wurde (Weltenbibel §3.3). Das Echo stieg irgendwann wieder zum Saum auf: ohne Erinnerung an sein eigenes Ende, mit lückenhafter „Erinnerung an morgen" und einer unerklärlichen Bindung an Echohafen. Das heutige Celebi ist den Bewohnern als Nachbar und Eigentümer des Hauses in der Stadtmitte bekannt. Niemand erkennt jedoch seine getilgte historische Identität oder besitzt eine alte Urkunde, die diese Verbindung beweist. Genau diese Identität enthüllt erst S4.

Daraus folgt sein Verhalten rückwirkend schlüssig:

- Es kennt Wege, Schwellen und Bräuche der alten Gilde, „ohne zu wissen, woher".
- Es meidet Zwirrfinst, denn in dessen Nähe beginnt es sich fast zu erinnern – und das tut weh.
- Es wird stiller, je tiefer die Route führt, und kann den Gildenmeister-Pfad nicht betreten: Am Grund wartet sein eigenes Ende, und ein Echo, das seinem Ursprung begegnet, würde vom Grund wieder ganz aufgenommen.
- Seine Zukunftssplitter sind Erinnerungen des echten Celebi an geplante, nie gegangene Anhörungen – deshalb treffen sie auf der alten Route erstaunlich oft zu und werden in der Versunkenen Wacht unscharf.

**Bogen im Spielverlauf** (Stand Intro-Rework, siehe `eota-intro-rework.md`):

| Phase | Auftritt |
|---|---|
| Intro (S0) | **Celebi findet das gewählte Pokémon** auf einer einsamen Graslichtung und spricht dort persönlich mit ihm. Es führt den Fund zu Plaudagei. Nach Teamregistrierung und Namenswahl spricht Celebi im Plural zu `Team {0}`, stellt sein Haus in der Stadtmitte als Gildenquartier bereit und bezieht den festen NPC-Platz bei Brunnen und Haus. |
| Laufend | **Tiefenweiser:** Für jeden freigeschalteten, noch nicht abgeschlossenen Dungeon eine Lore-Wegweiser-Zeile (Tabelle im Intro-Rework §5) – der sichtbare rote Faden der Kampagne. |
| Nach Dungeon 5 | Warnung vor den Schleiertiefen (O5); erste Selbst-Irritation („Als ich das letzte Mal dort—"). |
| Nach Dungeon 7 | **Persönlichster Moment (S3):** das Verstummen; Celebi erklärt seine offizielle Rolle als Ratgeber der Gilde und vertieft die bereits seit dem Intro bestehende Bindung. |
| Vor Dungeon 10–12 | Führung durch die Versunkene Wacht; wachsende Unruhe, erste Risse in der Fassade. |
| Vor Dungeon 13 | **Twist-Szene (S4):** Zwirrfinst erkennt es; die Lücken in den Registern bekommen ihr Gesicht. Celebi gesteht, was es ist und warum es nicht mitkann. |
| Finale / Epilog | Am Grund begegnen sich sein Ursprung und der Gildenmeister (Story-Dokument S5). Nach dem Siegel gilt die Regel der Antwort: Celebi **bleibt**. Es war bereits Bewohner und Hausbesitzer; neu sind seine öffentlich anerkannte historische Identität und seine formelle Aufgabe als Ratgeber und Quartiergeber der vereinten Gilde. |

**Implementierungshinweise (kein neues System nötig):**

- Celebi ist reiner Szenen- und Karten-NPC: Sichtbarkeit pro Story-Flag, wie bei den Bevölkerungs-NPCs aus Gesamtdokumentation §14.
- Es kämpft nie und gewährt keine Boni; sein „Helfen" besteht aus Hinweisen, Wegdeutung und Vorausblick in Dialogen. Damit bleibt der Loop (Expedition → Stadt → Ausbau) unangetastet.
- **Katalog (festgeschriebene Lesart):** Celebi bleibt als **reservierter, niemals ziehbarer Eintrag** im Katalog – `Data/Script/echoes_of_the_abyss/recruitment_catalog.lua`, Eintrag `Id = 'celebi'` (mythisch, Verfügbarkeitsstufe 2) erhält `Recruitable = false`. Der Katalog behält seine 906 strukturellen Einträge samt Hashes und Mengenverträgen; alle Ziehungen und Quoten arbeiten mit 905 rekrutierbaren Arten. Kanonische Begründung: In Xatus Katalog existiert der Faden des Frühlingsgastes – aber er antwortet keinem Ruf, **weil er schon hier ist**. (Optionale Xatu-Zeile ab `celebi_stage` ≥ 3: „Eine Resonanz in meinem Katalog antwortet mir nie. Sie sitzt am Feuer und hält sich für unentdeckt.") Bei der Umsetzung ist die 906er-Angabe in der Gesamtdokumentation §10.2 um den Halbsatz „davon 905 rekrutierbar" zu ergänzen.
- Celebi-Assets sind im festgeschriebenen Datenstand vorhanden (Art-ID `celebi` wird in Katalog- und Zonendaten referenziert); ein Spezies-Fallback ist voraussichtlich unnötig. Sollte wider Erwarten das Porträt fehlen: Victini (zweite Wahl) oder Mew (dritte Wahl) – alle Szenentexte bräuchten nur Name und Zeitmotiv angepasst.

### 1.2 Der Gildenmeister (Finalfigur, Wächter des Grundes)

**Rolle:** Dreizehnter Wächter, Endboss der Kampagne, tragische Vaterfigur der Vorgeschichte. Erscheint ausschließlich am Grund (Bossarena `boss_dragon_1`) sowie vorher in Erzählungen, Registern und Zwirrfinsts Erinnerungen.

**Spezies (festgeschriebene Lesart):** Die Arena `boss_dragon_1` bleibt als unveränderte Vierergruppe bestehen (Vorgabe aus Gesamtdokumentation 20.2: visuelle Identität der Dungeons bleibt erhalten). Kanonisch gilt: **Das Anführer-Dragoran ist der Gildenmeister und die einzige sprechende Figur.** Garados, Aerodactyl und Glurak sind stumme Begleitwächter – Echos seiner alten Weggefährten aus der Gildenzeit, die der Grund ihm zur Seite erinnerte, damit er den ewigen Posten nicht allein hält. Sie sprechen nie, werden nie namentlich adressiert und benötigen keine Porträts; alle Szenen sprechen ausschließlich den „Gildenmeister" an.

**Wesen:** Ruhig, förmlich, erschöpft und würdevoll. Er spricht wie jemand, der sehr lange niemanden zum Sprechen hatte: langsam, genau, ohne Drohung. Sein Humor ist trocken und winzig. Er behandelt den Spieler vom ersten Satz an als Kollegen, nicht als Eindringling.

**Geschichte:** Letzter Meister der Wächtergilde. Verlor beim Scheitern der großen Anhörung seinen Gefährten – und durch die Regel des Grundes auch die Erinnerung daran, **wen** er verlor. Stieg dem namenlosen Fehlen hinterher bis zum Grund. Statt zu vergehen, bezog er den Posten und hält seit Generationen die letzte Schwelle. Sein Echo will zweierlei: dass niemand Unfertiges den Grund erreicht, und dass irgendwer eines Tages die Anhörung beendet, die er nicht beenden konnte.

**Funktion im Finale:** Sein Kampf ist die letzte Prüfung („die letzte Anhörung"). Nach der Niederlage übergibt er Amt und Antwort: Der Spieler setzt das Siegel, der Gildenmeister erkennt den Frühlingsgast wieder – die Lücke in seinem Gedächtnis schließt sich in dem Moment, in dem die Regel der Antwort greift – und darf loslassen. Er vergeht nicht im Nichts, sondern legt sich zur Ruhe **in** das nun beruhigte Lied des Grundes. (Vollständiges Skript: Story-Dokument S5.)

**Nach dem Finale:** Sein Echo bleibt als Boss bekämpfbar (Postgame-Kanon: Ehrenprüfung des alten Meisters für die neue Gilde). Umgebungsdialoge dürfen ihn fortan „den alten Meister" nennen.

## 2. Aufgewertete Bestandsfiguren

### 2.1 Zwirrfinst – der Schwellenwart (aktive Rolle, bisher nur Schreibvertrag)

Gesamtdokumentation §15 definiert Zwirrfinst als „ernster, disziplinierter Wächter" ohne aktive Szene. Dieser Kanon gibt ihm die Rolle, für die die Stimme gebaut wurde:

**Rolle:** Letzter aktiver Wächter der alten Gilde und Schüler des Gildenmeisters. Er hütet das Schwellenbuch – das Register aller Posten und Prüfungen – und tritt an den Tiefengrenzen der Route auf: erstmals nach Dungeon 1, danach in den Schwellen- und Schlüsselszenen der Route (genauer Szenenplan im Story-Dokument, Abschnitt 2).

**Wesen:** Karg, präzise, unbestechlich; Respekt muss man sich bei ihm erlaufen. Hinter der Härte steht kein Misstrauen, sondern Angst: Er hat alle gehen sehen – in die Tiefe oder in die Fremde – und prüft so streng, weil er niemanden mehr verlieren will. Sein Bogen führt vom Türsteher zum Fürsprecher: Mit jedem bestandenen Wächter übergibt er dem Spieler mehr vom Erbe der Gilde, bis er ihn am Ende selbst für das Meisteramt vorschlägt.

**Sein Ritual:** Jeden Abend sagt er die Namen aus dem Schwellenbuch auf – laut, vollständig, in fester Reihenfolge. Er weiß, dass der Grund Namen aus den Köpfen nimmt; das Aufsagen ist seine einzige Waffe dagegen. Dass im Buch eine Zeile steht, die er **nicht** lesen kann – ein Gefährtenfeld neben dem Namen des Gildenmeisters, leer bis auf einen Tintenrest –, quält ihn seit Jahren. Diese Leerstelle ist das Foreshadowing des Celebi-Twists, und Zwirrfinst ist derjenige, der den Twist auslöst: Als Celebi vor Dungeon 13 zwischen ihm und dem Buch steht, passt das Echo in die Lücke.

**Verwandtschaft:** Zwirrlicht, der Bankverwalter, stammt aus derselben Linie (Zwirrlicht → Zwirrklop → Zwirrfinst). Kanon: zwei Ämter einer Familie – „Mein Verwandter zählt, was die Stadt sich schuldet. Ich zähle, was die Tiefe fordert." Die Verwandtschaft bleibt Hintergrund und erzeugt keine neue Mechanik.

**Implementierung:** Ein Ground-NPC mit Story-Flag-Sichtbarkeit plus Szenenauftritte; Sprite und Porträt vorhanden. Kein Dienst, kein Menü, keine Speicherfelder über Story-Flags hinaus.

### 2.2 Xatu – der Seher, der schwieg und sprach (vertiefter Bogen)

Bestehende Stimme (§15) bleibt vollständig gültig. Neuer Hintergrund:

Vor dem Verstummen sah Xatu im stillen Wasser den leeren Marktplatz. Es stand vor der ältesten Frage seines Daseins: schweigen oder sprechen. Es sprach. Die Bewohner gingen früher, geordneter, sicherer – aber sie gingen. Seither trägt Xatu die Frage, ob seine Warnung die Stadt gerettet oder erst geleert hat, und beantwortet sie sich nie.

Sein Bogen in der Kampagne: Vom Verwalter der Resonanzen zurück zum Deuter mit Hoffnung. Der Spieler ist die erste Zukunft, die Xatu nicht nur vorhersieht, sondern **mitbaut**. Auflösung im Epilog, bewusst leise: Xatu blickt ins Wasser, sieht etwas – und behält es zum ersten Mal lächelnd für sich.

> „Manche Zukünfte soll man nicht sehen. Man soll sie bauen."

Xatu ahnt früh, was Celebi ist (zwei Wesen, die quer zur Zeit stehen, erkennen einander). Es schweigt darüber – diesmal aus gelernter Weisheit, nicht aus Angst: Manche Wahrheiten muss der Betroffene zuerst selbst hören. Das macht sein Schweigen zum Spiegel seines alten Fehlers, nur richtig herum.

### 2.3 Weitere Bestandsfiguren – kleine Bögen und Story-Beats

Diese Figuren behalten ihre Stimmen aus §15 unverändert. Jede erhält genau einen kleinen erzählerischen Faden, abrufbar über normale Umgebungsdialoge (keine neuen Systeme):

| Figur | Kleiner Bogen / Beat |
|---|---|
| **Praktibalk** | Seine Linie hat halb Alt-Echohafen gebaut. Nach Dungeon 11/12 erkennt es in Beschreibungen der Versunkenen Wacht die Handschrift der eigenen Vorfahren („Diese Fugen! Das ist Familienarbeit!") – Wiederaufbau als Fortschreiben, nicht Ersetzen. |
| **Zwirrlicht** | Führt ein uraltes Konto weiter, dessen Inhaber es nicht benennen kann – es steht nur ein Glockenzeichen im Buch. (Stilles Celebi-Foreshadowing; Auflösung im Epilog: das Konto des Frühlingsgastes, Guthaben: eine Beere, hinterlegt vor Generationen.) |
| **Bidiza** | Verlor als junger Bergungshelfer eine ganze Karawane an die Tiefen; seine Seilschaft ist sein Wiedergutmachen. Er spricht nie darüber, außer einmal – nach der ersten Niederlage des Spielers, als Trost: „Ich hab' mehr verloren als Taschen, Kollege. Deshalb rette ich Taschen." |
| **Noctuh** | Träumt vom Reliktenturm, dem großen Bruder seines Archivs. Nach Dungeon 10 bringt ihm der Spieler (rein erzählerisch, ohne Item-Mechanik) Kunde von den Lücken in den Registern – Noctuhs Entsetzen darüber macht die Regel des Grundes für die Stadt fassbar. |
| **Plaudagei** | Besteht darauf, jeden neuen Rekruten mit vollem Namen ins Register zu singen. Kanon-Begründung: „Ein Name ist ein Anker." Es ahnt nicht, wie recht es hat. |
| **Wadribie** | Pflegt den Beerengarten als bewusstes Gegenstück zum Gedenkgarten der Tiefe: „Unten wächst Erinnerung. Oben wächst Zukunft. Beides braucht Gießen." |
| **Kirlia** | Deutet Entwicklung als „eine Erinnerung an das, was man werden kann" – der freundliche Kontrapunkt zu den Weggegangenen aus Dungeon 7. |
| **Kecleon, Kangama, Elevoltek, Ohrdoch, Pandir, Clavion, Glibunkel, Porygon2, Makuhita** | Keine eigenen Bögen; sie erhalten je 1–2 neue Umgebungszeilen pro Kampagnenphase (Vorlagen im Story-Dokument, Abschnitt Umgebungsdialoge), damit die Stadt auf große Siege reagiert. |
| **Pelipper (2)** | Warten auf sichere Außenrouten. Nach dem Siegel neue Zeile: Die erste Ferntaube seit Jahren sei gelandet – Haken für eine spätere echte Stationsfunktion, ohne eine zu versprechen. |

### 2.4 Die drei Starter – die wartenden Resonanzen

Kanon-Deutung, bewusst knapp: Paragoni, Camaub und Reißlaus sind die drei Resonanzen, die im leeren Echohafen ausharrten, als alle anderen verklangen. Warum genau diese drei, beantwortet der Kanon nicht – und die Geschichte stellt die Frage nie lauter als in einer einzigen optionalen Xatu-Zeile spät in der Kampagne:

> „Drei Resonanzen warteten hier, als sonst nichts mehr klang. Ich habe nie gefragt, worauf. Vielleicht auf dich."

Die Identitätsoffenheit des Spielers (Gesamtdokumentation 4.3) bleibt unangetastet: keine Vorgeschichte, kein festes Geschlecht, kein erzwungener Name.

## 3. Sprechregeln für alle Story-Szenen

1. Jede Figur behält ihre in §15 definierte Stimme; Story-Szenen dürfen Stimmen vertiefen, nie brechen.
2. Niemand lügt den Spieler über Mechanik an: Preise, Risiken und Regeln bleiben in Szenen so verlässlich wie in Menüs.
3. Verlust wird benannt, nicht ausgemalt. Kein Charakter stirbt on-screen; Vergehen ist im Kanon ein Verklingen, kein Tod-Schockmoment.
4. Humor ist erlaubt und erwünscht (Celebi, Pandir, Glibunkel tragen ihn), aber nie auf Kosten eines Verlusts.
5. Der Spieler wird nie moralisch verurteilt – auch nicht nach Niederlagen oder beim Grinden. Wiederholte Expeditionen sind kanonisch Gildendienst, kein „Trödeln".
