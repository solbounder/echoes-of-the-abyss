# EOTA – Arbeitsauftrag: Kinematisches Intro und Story-Einstieg (Rework)

> **Projekt:** Pokémon Mystery Dungeon: Echoes of the Abyss (EOTA)<br>
> **Dokumenttyp:** Verbindlicher Umsetzungsauftrag + Drehbuch (v1.0)<br>
> **Dokumentstand:** 17. Juli 2026<br>
> **Bezug:** `eota-gesamtdokumentation.md`, `eota-lore-weltenbibel.md`, `eota-lore-charaktere.md`, `eota-lore-story-cutscenes.md`

Dieses Dokument ersetzt den bisherigen Spielbeginn. Es ist der maßgebliche Auftrag für die Umsetzung; die vier Referenzdokumente liefern Kanon und Mechanik. Bei Widersprüchen zum bisherigen Szenenplan gilt **dieses Dokument** – die betroffenen Stellen in `eota-lore-charaktere.md` und `eota-lore-story-cutscenes.md` wurden bereits angeglichen.

**Verbindliche Inszenierungsfortschreibung vom 18. Juli 2026:** Celebi ist den
Bewohnern im gegenwärtigen Echohafen bekannt, besitzt das Haus in der
Stadtmitte und stellt es der neuen Gilde als Quartier bereit. Unbekannt bleibt
nur Celebis historische Identität als Frühlingsgast. Vor Plaudageis
Teamregistrierung spricht Celebi persönlich und im Singular mit dem gefundenen
Pokémon. Erst danach spricht es Team und Gilde im Plural an. Der Bildprolog,
die Musikphasen, die neue Lichtung, die Versammlung in der Stadtmitte und
Zwirrfinsts sichtbarer Eintritt in Abschnitt 3 ersetzen abweichende ältere
Regieangaben und Zitate.

## 1. Problembefund am aktuellen Stand

1. **Kein Einstieg:** Der Spieler spawnt kommentarlos in Echohafen. Es fehlt ein kinematisches, lore-tragendes Intro mit bewegten Figuren.
2. **Zwirrfinst wirkungslos:** Er steht ohne Bezug zur Karte irgendwo herum und spricht einen einzelnen Satz. Das ausgearbeitete S1-Skript und das Staging (Posten an der Nordschwelle, Schwellenbuch, Umgebungszeilen) wurden nicht umgesetzt.
3. **Celebi fehlt am Anfang:** Kein Begleiter, kein roter Faden zur Story und zum Abyss sichtbar.
4. **Neue Vorgabe:** Celebi spielt **von Anfang an** eine große Rolle: Es findet den Spieler, bringt ihn nach Echohafen und klärt ihn über Abyss, Echos und die Stadt auf. Der spätere Twist (Charakterdokument 1.1) bleibt vollständig erhalten.

## 2. Neuer Ablauf bei „Neues Spiel"

Verbindliche Reihenfolge, **vor** jedem freien Spawn:

1. **Starterwahl (allererste Interaktion).** Frage: „Wer bist du?" mit den drei Startern samt Kurzbeschreibung (Paragoni – Pflanze/Geist, ungewöhnlich-defensiv; Camaub – Feuer/Boden, langsam-offensiv; Reißlaus – Käfer/Wasser, mobil). Alle Regeln aus Gesamtdokumentation 4.2 bleiben: Level 5, einziges Teammitglied, kein erzwungener Spitzname, keine Auto-Reserve.
2. **Skip-Frage (zweite Interaktion).** „Möchtest du das Intro ansehen oder überspringen?" – für Kenner des Spiels.
   - **Überspringen:** Plaudagei fragt zuerst nach dem Teamnamen. Danach werden alle Intro-Flags gesetzt, der Spieler steht am Marktplatz und erhält je eine kurze Ankerzeile von Xatu zur Freigabe des Brombeerwalds und von Celebi zum Gildenquartier in seinem Haus. Kanonische Lesart: Das Intro ist geschehen, nur nicht gezeigt. In der automatisierten Prüfung beginnt das freie Spiel nach weniger als 30 Sekunden.
   - **Ansehen:** Sequenzen A–D (Abschnitt 3).
3. Das Intro bleibt in beiden Fällen später **bei Xatu erneut ansehbar** (vorhandener Mechanismus).

**Migration:** Bestehende Spielstände bekommen weder Starterwahl noch Intro erneut (Prinzip aus Gesamtdokumentation 17.4). Falls in einem vollständig migrierten Altstand noch kein roher PMDO-Teamname gespeichert ist, bittet Plaudagei einmalig um die fehlende Eintragung. Intro-Flags und Freischaltungen bleiben dabei unverändert.

**Texttempo:** Noch vor der Starterwahl wird PMDOs höchste Textgeschwindigkeit
`3.0` gesetzt. Die Intro-Lebenszyklen beider Karten stellen diesen Wert auch
nach einem Neustart oder einer Wiederaufnahme wieder her.

## 3. Drehbuch: Das kinematische Intro (Szene S0)

Sequenz A verwendet Texttafeln, Sequenz B die eigenständige Karte
`eota_intro_clearing`, Sequenzen C und D die bestehende Karte
`eota_echohaven`. Bewegungen sind geskriptete Routen; der Spieler hat bis zum
Ende von Sequenz D keine freie Kontrolle. Das Intro umfasst 40 angezeigte
Textboxen einschließlich der gewählten Antwort. Das Gesamtintro kann vor
seinem Beginn übersprungen werden.

### Sequenz A – Prolog (Bildtafeln auf Schwarz)

*(Das Bild beginnt vollständig schwarz. Drei zusammengehörige, textfreie
Abyss-Bilder werden mit langsamen Blenden gezeigt: vergessener Waldweg,
verlassene Lichter und ein ferner antwortender Puls. Dazu läuft `Luminous Spring.ogg`.)*

> Die Welt vergisst.
> Wege, die niemand mehr geht. Namen, die niemand mehr nennt. Orte, deren letzte Geschichte verklungen ist.
> Was vergessen wird, sinkt.
> Tief unter dem Nebel sammelt es sich – und sehnt sich, gehört zu werden.
> Dies ist die Geschichte einer Antwort.

### Sequenz B – Der Fund (einsame Graslichtung)

*(`Luminous Spring.ogg` läuft vom Bildprolog durch diese Szene weiter. Der
gewählte Starter liegt auf einer leeren Wiese. Celebi nähert sich, reagiert mit
Fragezeichen und Leuchten und hilft dem Pokémon langsam auf.)*

**CELEBI:** „Hallo? Hörst du mich?"
**CELEBI:** „Du atmest. Das ist ein brauchbarer Anfang."
**CELEBI:** „Kannst du aufstehen? Nur langsam."

*(Auswahl ohne Mechanikfolge: „Wo bin ich?" / „Wer bist du?" / schweigen.
Celebi antwortet passend und bleibt persönlich im Singular.)*

**CELEBI:** „Du musst mir jetzt nichts erklären. Ich sehe, dass du einen sicheren Ort brauchst."
**CELEBI:** „In Echohafen gibt es Wasser, ein Dach und jemanden mit einem sehr sorgfältigen Register."
**CELEBI:** „Komm mit. Den Rest finden wir heraus, sobald deine Füße sich wieder an den Boden erinnern."

*(Beide gehen zum Rand der Lichtung. Nach einer Schwarzblende wechseln sie in
die Stadt. Erst dort beginnt `Base Town.ogg`.)*

### Sequenz C – Ankunft in Echohafen (Weg zum Marktplatz, bewegte Stadt)

*(`Base Town.ogg` beginnt beim Wechsel in die Stadt. Die Stadtbewohner stehen
provisorisch um den Rückkehrpunkt in der Marktmitte. Celebi und der Spieler
kommen gemeinsam vom offenen unteren linken Waldausgang. Celebi geht auf dem
sichtbaren Weg voraus, der Spieler folgt mit kurzem Abstand auf derselben Spur,
und beide erreichen die Versammlung von Westen. Während des
Gesprächs dreht sich die ganze Versammlung jeweils gemeinsam zum aktuellen
Sprecher. Nach dem Intro bringt eine Schwarzblende alle wieder an ihre normalen
Stände.)*

Celebi stellt den Fund vor. Plaudagei erklärt, dass ein Team mit einer einzigen
Stimme beginnen darf, aber einen Namen braucht. Danach öffnet sich PMDOs
native Teamnamensmaske samt Bestätigung. Erst nach `GAME:SetTeamName` sprechen
Praktibalk, Kecleon, Bidiza, Celebi und Xatu den Namen als `Team {0}` aus.
Celebi überlässt dem Team sein Haus. Xatu erklärt Echos, Wächter und
Fortschritt. Bidiza erklärt die Bergung, die übrigen Dienste werden knapp und
organisch zugeordnet. Die vollständigen deutschen und englischen Laufzeittexte
liegen in den beiden Ressourcen von `ground/eota_echohaven`.

### Sequenz D – Der Schwellenwart (Stadtmitte und Nordschwelle)

*(Die Versammlung folgt auch hier dem aktuellen Sprecher mit dem Blick. Die
Musik verstummt mit der anonymen ersten Zeile und bleibt bis zur
Schwarzblende aus. Erst danach läuft Zwirrfinst sichtbar von rechts in den
Marktkreis und alle drehen sich zu ihm. Ab seiner zweiten Zeile zeigt die Textbox eindeutig Namen und
Porträt. Es gibt keinen Materialisierungs- oder Spawn-Effekt. Celebi und der
Spieler bleiben dabei an ihren Plätzen.)*

**ZWIRRFINST:** „Halt. Einen Schritt nur. Der kostet nichts."
**ZWIRRFINST:** „Mein Name ist Zwirrfinst. Letzter Wächter der Gilde von Echohafen. Falls dir jemand sagt, die Gilde sei tot: Sie hat noch genau ein Mitglied, und das steht vor dir."
**ZWIRRFINST:** „Hinter mir beginnt der Saum – der freundlichste Teil der Tiefe und trotzdem Tiefe. Am Ende des Waldes wacht eine Kollegin. Vespiquen. Sie hält ihren Posten allein, seit ihr Hofstaat verklungen ist. Länger, als du lebst."
**ZWIRRFINST:** „Die Wächter da unten prüfen nicht aus Bosheit. Sie prüfen, damit die Tiefe niemanden bekommt, der ihr nicht gewachsen ist. Besteh vor ihr, und der nächste Weg öffnet sich. So arbeitet sich dein Weg von Schwelle zu Schwelle – bis ganz nach unten."
**ZWIRRFINST:** *(zieht das Schwellenbuch hervor)* „Ich führe ein Buch über alle, die die Schwellen gehen. Dein Name steht jetzt darin. Sorg dafür, dass ich ihn nie durchstreichen muss."
**ZWIRRFINST:** *(gibt den Weg frei, bezieht seinen Posten am Wegrand)* „Der Brombeerwald ist offen. Rüste dich bei Kecleon. Und – Neuling. Komm zurück. Das ist keine Höflichkeit. Das ist eine Dienstanweisung."
**CELEBI:** *(wieder näher, leiser)* „Geh du voran. Ich halte hier oben die Stellung. Irgendwer muss sich ja merken, wie du losgezogen bist – für die Geschichte später."

*(Am Ende wird kurz schwarz übergeblendet. Alle Bewohner kehren an ihre Stände
zurück, Celebi bezieht seinen Platz bei Haus und Brunnen, Zwirrfinst die
Nordschwelle. `Base Town.ogg` läuft und die freie Kontrolle beginnt.)*

**Abdeckungspflicht:** Die zehn Intro-Punkte aus Gesamtdokumentation 4.1 müssen zwischen Celebi (Weltteil: Punkte 1–2), Xatu (Systemteil: Punkte 3–9) und Zwirrfinst (Wächterteil: Punkt 3 vertieft) vollständig abgedeckt sein; Punkt 10 (Bidiza) ist über den Zuruf in Sequenz C angerissen und wird vom Dienst selbst erklärt.

## 4. Zwirrfinst-Staging (Korrektur)

- **Fester Posten:** an der Schwelle des nördlichen Waldwegs, Blickrichtung Weg – er bewacht etwas, er dekoriert nicht. (Exakte Kachel platziert der Projektinhaber final; provisorische Platzierung durch den Agenten.)
- **Präsenz statt Einzeiler:** Einführung im Intro mit mindestens acht Textboxen (Sequenz D). Danach **rotierende Umgebungszeilen**, phasenabhängig (Vorlagen in `eota-lore-story-cutscenes.md`, Abschnitte 7–8; mindestens vier Zeilen pro Kampagnenphase).
- **Folgeszenen:** Nach jedem Erstabschluss trägt er den Sieg ins Schwellenbuch ein (Kurzszene S1b nach Dungeon 1 als Muster; ab Dungeon 2 genügt eine aktualisierte Umgebungszeile). Seine großen Auftritte (O4, O8, S4) bleiben wie im Szenenplan.
- Optional, falls Ground-Routen es hergeben: kurze Patrouille zwischen Nordweg und Expeditionsbrett mit Rückkehr zum Posten. Kein Muss.

## 5. Celebi als roter Faden (ab Intro)

- **Fester Platz:** ab Intro dauerhaft bei Brunnen und eigenem Haus in der Stadtmitte. Das Haus gehört Celebi und dient mit seiner Zustimmung als Quartier der neuen Gilde. Schwebende Idle-Animation, falls das Sprite-Set sie hergibt.
- **Tiefenweiser:** Celebis Umgebungsdialog richtet sich nach dem höchsten freigeschalteten, noch nicht abgeschlossenen Dungeon und gibt je eine Lore-Zeile als Wegweiser. Alle Laufzeitfassungen der folgenden thematischen Vorlagen sprechen die ganze Gilde im Plural an.

| Nächstes Ziel | Celebis Zeile |
|---|---|
| 1 Brombeerwald | „Der Saum ist die freundlichste Frage des Abyss. Antworte höflich, dann summt er dir nach." |
| 2 Grat der Bruchlinie | „Hier brach das Land, als der Riss kam. Die Läufer der Gilde kannten jeden Spalt. Ihr Echo kennt sie noch." |
| 3 Ausflugsklippen | „Unter den Klippen liegt erinnerter Himmel. Fall nicht hinein. – Das war ein Witz. Halb." |
| 4 Kupfersteinbruch | „Stein erinnert am längsten. Sei höflich zu dem, was älter ist als alle Namen." |
| 5 Donnerschlag-Übergang | „Die Gründer haben hier Gewitter gezähmt, um Laternen zu füttern. Der Sturm läuft noch in alten Bahnen. Bleib aus ihnen raus." |
| 6 Verdeckter Grat | „Da oben hängt ein Tag, den niemand deuten konnte. Sieh hin, ohne wegzusehen. Mehr verlangt er nicht." |
| 7 Eingeschneiter Pfad | „Dieser Schnee ist ein Winter, über den die Stadt nicht spricht. Sei behutsam. Mit allem dort. Auch mit dir." |
| 8 Pass des Champions | „Ab hier prüfte die Gilde ihre Besten. Einer wartet noch auf das Ende seiner Prüfung. Gib es ihm." |
| 9 Tückisches Gebirge | „Der Berg lügt. Nur die Fallen sagen die Wahrheit: Kehr um, wenn du nicht fertig bist. … Bist du fertig?" |
| 10 Reliktenturm | „Ein Turm voller Namen. In manchen Zeilen sind Lücken. Sieh sie dir genau an. Bitte." |
| 11 Mondheller Innenhof | „Dort feiert eine Stadt ihre letzte Nacht. Für immer. Geh hindurch wie ein Gast, nicht wie ein Gewinner." |
| 12 Geheimer Garten | „Jede Blüte dort ist ein Name. Einundvierzig Ebenen voller Namen. Tritt weich auf." |
| 13 Gildenmeister-Pfad | „… Diesen Weg kann ich nicht mitgehen. Frag mich heute nicht, warum. Geh. Besteh. Komm zurück – in fast allen morgen kommst du zurück." |

- Nach dem Twist (S4) und im Postgame erhalten Zeile 13 bzw. alle Zeilen die bereits dokumentierten Varianten (Story-Dokument, Abschnitte 6–7).
- Celebi kämpft weiterhin **nie**, betritt keine Dungeons und bleibt vom Rekrutierungskatalog gesperrt (reservierter Eintrag, `Recruitable = false` – Charakterdokument 1.1).

## 6. Platzierung und Assets

- **Provisorisch durch den Agenten, final durch den Projektinhaber.** Der Agent platziert alle neuen/versetzten Entities und Routen provisorisch und markiert sie auffindbar (Kommentar/Namenspräfix `eota_intro_`); die endgültige Kachelposition setzt der Projektinhaber selbst im Editor.
- **Kartenänderungen nur über den geschützten Workflow:** `eota_echohaven.rsground` ausschließlich über Projektwerkzeug + Importprüfung bearbeiten (Gesamtdokumentation §19). Keine Direktänderungen an der Runtime-Karte.
- **Neue Lichtung:** `eota_intro_clearing.rsground` verwendet den zusammenhängenden Bereich `ForestCampSecret` aus der festgeschriebenen Origins-Karte `forest_camp`. Die 384 mal 288 Pixel große Waldlichtung übernimmt beide Bildebenen und die Originalkollision. Celebi und der Protagonist verlassen sie auf einer gemeinsamen Spur durch den oberen Waldweg. Alle Marker und der Celebi-Aktor tragen das Präfix `eota_intro_`. Erzeugung, Editorstart und Import erfolgen ausschließlich über `New-IntroClearingGround.ps1`, `Start-IntroClearingEditor.ps1` und `Import-IntroClearingEditorMap.ps1`.
- **Benötigte Sprites/Porträts (alle im PMDO-Bestand):** Celebi, Zwirrfinst; alle übrigen Intro-Figuren (Xatu, Praktibalk, Kecleon, Bidiza) stehen bereits auf der Karte. Starter-Sprites (Paragoni, Camaub, Reißlaus) existieren durch die Starterwahl.
- **Effekte:** Blenden, Glocken-Soundcue und vorhandene Emotes stammen aus dem Bestand. Ein Spawn-Effekt für Zwirrfinst ist ausdrücklich ausgeschlossen.
- **Neue Bildtafeln:** Genau drei textfreie Abyss-Hintergründe wurden für Sequenz A erzeugt. Die Quellen liegen unter `assets/source/intro`, die PMDO-Importe unter `Content/BG`. Weitere neue Assets sind nicht vorgesehen.
- **Bewegungsrouten:** Celebi-Umkreisung und Vorausschweben (Sequenz B), gemeinsamer Weg vom unteren linken Waldausgang bis zum Rückkehrpunkt in der Marktmitte mit dem Spieler direkt hinter Celebi auf derselben Spur (Sequenz C), Zwirrfinsts Eintritt von rechts (Sequenz D), Praktibalk-Hämmern als Idle-Loop. Celebi und Spieler folgen am Marktplatz dem jeweiligen Sprecher mit dem Blick und bleiben vor Zwirrfinsts Eintritt dort stehen. Alles mit vorhandenen Ground-Script-Mitteln.
- **Bewegungsnachweis:** Jeder geskriptete Wegpunkt wird nach der Bewegung gegen die tatsächliche Actorposition geprüft. Erst nach den korrekten Zielpositionen wird die vollständige Ankunftsroute als Checkpointbeleg gespeichert. Eine Wiederaufnahme darf den Beleg nicht allein aus `flow_phase` ableiten.

## 7. Technik, Flags, Verträge

- **Flags:** `intro_seen` und `intro_skipped` (beide erlauben das Wiederansehen bei Xatu); `scene_s0` als gesehen-Flag; `celebi_stage` vereinfacht zu 1 = Begleiter ab Intro, 2 = Twist bekannt (nach S4), 3 = Postgame (nach S6).
- **Keine Mechanikänderung:** Das Intro vergibt keine Items, keine EP, keine Marken; Starterregeln aus 4.2 unangetastet; Rückkehr-Verrechnung und Bau-Enthüllung bleiben unberührt.
- **Bestehender Intro-Inhalt:** Die bisherige Xatu-Intro-Erklärung wird durch S0 ersetzt bzw. in S0 integriert; der Wiederansehen-Eintrag bei Xatu zeigt künftig S0.
- **Speicherschema:** Neue Flags im EOTA-Bereich ergänzen (v5-kompatibel); Migration setzt bei Altständen `intro_seen = true` und überspringt die Starterwahl.
- **Sprachen:** Deutsch final, Englisch nachziehen; beide Ressourcendateien pflegen.

## 8. Akzeptanzkriterien

- [x] Neues Spiel: allererste Interaktion ist die Starterwahl, zweite die Skip-Frage; nichts davor.
- [x] Überspringen führt in unter 30 Sekunden ins freie Spiel; beide Wege erlauben Wiederansehen bei Xatu.
- [x] Intro deckt die zehn Punkte aus Gesamtdokumentation 4.1 nachweisbar ab (Zuordnung Celebi/Xatu/Zwirrfinst).
- [x] Sequenz C zeigt mindestens drei NPCs in Bewegung/Aktion.
- [x] Zwirrfinst: fester Posten an der Nordschwelle, Intro-Auftritt mit mindestens acht Textboxen, danach mindestens vier rotierende Umgebungszeilen pro Kampagnenphase.
- [x] Celebi: ab Intro dauerhaft präsent; Tiefenweiser-Zeile für jeden freigeschalteten, unabgeschlossenen Dungeon; kämpft nie; Katalog-Sperre aktiv.
- [x] Altspielstände: kein erneutes Intro, keine erneute Starterwahl, keine Datenverluste.
- [x] Kartenänderungen ausschließlich über den geschützten Editor-/Import-Workflow; alle neuen Entities mit Präfix `eota_intro_` markiert für die finale Platzierung durch den Projektinhaber.
- [x] Keine Szene verändert Items, EP, Marken oder Verrechnungslogik.
- [x] Automatisierte Prüfungen laufen; deutsche Texte vollständig, englische nachgezogen.
- [x] Sequenz A beginnt schwarz und zeigt drei geprüfte Abyss-Bilder zu `Luminous Spring.ogg`; diese Musik bleibt auf der Lichtung erhalten. Erst beim Wechsel in die Stadt beginnt `Base Town.ogg`.
- [x] Plaudagei registriert vor dem freien Spiel über PMDOs native Namensmaske einen Teamnamen. Vorher spricht Celebi persönlich im Singular, danach im Plural und mit `Team {0}`.
- [x] Zwirrfinsts erste Zeile ist anonym und aus dem Off; danach läuft er sichtbar herein und spricht mindestens zehn klar benannte Textboxen.
- [x] Nach der Schlussblende stehen alle Bewohner wieder an ihren normalen Ständen, Celebi bei seinem Haus und Zwirrfinst an der Nordschwelle.

## 9. Prompt für den Planmodus

```text
Du bist im Planmodus: Analysiere und plane nur – keine Dateiänderungen.

Projekt: EOTA, Arbeitsverzeichnis C:/programming_stuff/pmd-echoes-of-the-abyss

Lies zuerst vollständig:
1. docs/lore/eota-intro-rework.md   ← verbindlicher Arbeitsauftrag inkl. Drehbuch
2. docs/eota-gesamtdokumentation.md
3. docs/lore/eota-lore-weltenbibel.md
4. docs/lore/eota-lore-charaktere.md
5. docs/lore/eota-lore-story-cutscenes.md

Konfliktregel: Quest-Code/Verträge > Gesamtdokumentation > Intro-Rework >
übrige Lore-Dokumente. Der Intro-Rework ersetzt den bisherigen Spielbeginn.

Dein Auftrag: Erstelle einen Umsetzungsplan für den Intro-Rework. Untersuche
dazu den bestehenden New-Game-/Intro-/Spawn-Flow, die Starterwahl, das
Wiederansehen bei Xatu, die Story-Flag-Struktur und den Ground-Script- und
Karten-Workflow. Der Plan muss beantworten:

1. Ist-Analyse: Wie läuft „Neues Spiel" heute ab (Reihenfolge, beteiligte
   Skripte/Dateien)? Was existiert von Zwirrfinst/Celebi bereits und in
   welchem Zustand?
2. Änderungsliste pro Arbeitspaket mit konkreten Dateien: Ablauf-Umbau
   (Starterwahl zuerst, Skip-Frage), Sequenzen A–D, Zwirrfinst-Staging,
   Celebi-Platzierung + Tiefenweiser-Dialoge, Flags und Migration,
   Wiederansehen bei Xatu, Sprachressourcen DE/EN.
3. Reihenfolge einzeln testbarer Schritte; Pilot ist der Ablauf-Umbau
   (Starterwahl → Skip-Frage) mit Skip-Pfad, danach Sequenzen A–D.
4. Risiken: Migration von Altständen, Speicherschema v5, geschützter
   Karten-Workflow (§19), Kollisionen mit Rückkehr-Verrechnung/Enthüllung.
5. Testplan: automatisierte Prüfungen + manuelle Abnahme entlang der
   Akzeptanzkriterien in Abschnitt 8 des Auftrags (inkl. Skip, Neustart
   während des Intros, Altspielstand, DE/EN).
6. Offene Fragen als Entscheidungsliste mit Empfehlung (z. B. verfügbare
   Posen/Effekte für Sequenz B, Machbarkeit der Patrouillen-Route).

Harte Leitplanken: keine neuen Mechaniken, außer den drei ausdrücklich
freigegebenen Intro-Bildtafeln keine neuen Assets, keine
Item-/EP-/Markenvergabe durch Szenen, Kartenänderungen nur über den
geschützten Editor-/Import-Workflow, neue Entities mit Präfix eota_intro_
provisorisch platzieren (finale Platzierung macht der Projektinhaber).
```
