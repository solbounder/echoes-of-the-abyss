# EOTA – Story-Kapitel und Cutscenes

> **Projekt:** Pokémon Mystery Dungeon: Echoes of the Abyss (EOTA)<br>
> **Dokumenttyp:** Erzähl-Kanon (Vorschlag v1.0)<br>
> **Dokumentstand:** 17. Juli 2026<br>
> **Bezug:** `eota-lore-weltenbibel.md`, `eota-lore-charaktere.md`, Gesamtdokumentation §5, §6, §20.5

Dieses Dokument hält Plot, Kanon und Szenenabsicht fest. Für bereits
implementierte Kapitel sind die deutschen und englischen Ressourcen unter
`quest/Echoes_of_the_Abyss/Strings/` zusammen mit der Sprecherfolge in
`story_scenes.lua` der verbindliche Wortlaut. Ältere, längere Dialogauszüge in
diesem Dokument sind Autorenmaterial, kein Laufzeitvertrag. Neue und
überarbeitete Kapitel folgen dem Regievertrag in `scene-direction.md`.

> **Update Intro-Rework:** Der Spielbeginn wird durch `eota-intro-rework.md` ersetzt (Starterwahl zuerst, Skip-Frage, schwarzer Bildprolog, Celebi ab Anfang und Zwirrfinsts sichtbarer Eintritt nach einer anonymen Offzeile). Celebi ist als gegenwärtiger Bewohner und Eigentümer seines Hauses bekannt und stellt es der neuen Gilde als Quartier bereit. Unbekannt bleibt bis S4 allein seine historische Identität als Frühlingsgast. Die früheren Szenen O2 („Das Schimmern") und S2 („Der Gast") **entfallen**; die Substanz des früheren S1 ist in Intro-Sequenz D aufgegangen. Nach Dungeon 1 folgt stattdessen die Kurzszene S1b.

## 1. Inszenierungsprinzipien

Für Dialogrhythmus, Philosophie-Budget, Blocking, Timing und das verbindliche
Animationsvokabular gilt ergänzend
[`../scene-direction.md`](../scene-direction.md). Bei Widersprüchen beschreibt
dieses Lore-Dokument den Kanon; der Regieleitfaden beschreibt die spielbare
Inszenierung.

1. **Nur vorhandene Hooks.** Jede Szene hängt an einem Ereignis, das das Spiel bereits kennt: erster Abschluss eines Dungeons, nächster Stadtaufenthalt danach, Entwicklungspunkt-Schwellen. Keine neuen Systeme, keine neuen Trigger-Mechaniken.
2. **Nach der Verwaltung, vor der Freiheit.** Stadtszenen starten erst, nachdem der bestehende Rückkehr-Ablauf (Zinsen, Garten, Bergung, Bau-Enthüllung samt Bestätigung) vollständig durch ist. Story unterbricht niemals die Abrechnung.
3. **Festgelegte Schauplätze und vorhandene Sprites.** S0 verwendet zusätzlich die aus dem Origins-Bereich `ForestCampSecret` abgeleitete Karte `eota_intro_clearing`. Alle späteren Szenen spielen auf der Echohafen-Karte oder in den terminalen Bossarenen. Neue Figuren (Celebi, Zwirrfinst) verwenden PMDO-Bestandssprites und -porträts.
4. **Kurz halten.** Zielwerte: Zwischenszenen 10–25 Textboxen, Finale und Epilog bis 40. Jede Szene ist überspringbar; Schlüsselszenen sind später bei Xatu erneut ansehbar (gleicher Mechanismus wie das Intro).
5. **Kein Mechanik-Eingriff.** Szenen vergeben keine Items, keine EP, keine Marken und verändern keine Werte. Belohnung ist ausschließlich das, was das Spiel ohnehin vergibt.
6. **Bossarenen bleiben unangetastet.** Vor-/Nachszenen an Bossen sind reine Text-Inszenierung um den bestehenden Kampf herum; Besetzungen und Level bleiben wie dokumentiert.

**Sprecherkürzel:** SPIELER spricht nicht (stummer Protagonist); wo eine Reaktion nötig ist, genügt eine Auswahl ohne Mechanikfolge (Vorbild: Wiesors Lagerfeuerfrage). Regieanweisungen stehen *kursiv in Klammern*.

## 2. Szenenübersicht

| ID | Typ | Auslöser (Erstabschluss = EA) | Ort | Inhalt |
|---|---|---|---|---|
| S0 | Skript | Neues Spiel: Starterwahl → Skip-Frage → Intro | Texttafeln, einsame Lichtung, Marktplatz, Nordweg | Kinematisches Intro; Celebi findet das gewählte Pokémon; Plaudagei gründet und benennt das Team; Zwirrfinst-Einführung (Drehbuch: `eota-intro-rework.md`) |
| S1b | Skript (kurz) | EA Dungeon 1, nächster Stadtaufenthalt | Nördlicher Waldweg | Zwirrfinst trägt den ersten Sieg ins Schwellenbuch ein |
| O4 | Outline | vor Dungeon 4 (nach EA 3) | Nördlicher Waldweg | Zwirrfinst: Schwelle zu den Werktiefen |
| O5 | Outline | EA Dungeon 5, Rückkehr | Lagerfeuer | Celebi warnt vor den Schleiertiefen |
| O6 | Outline | vor Dungeon 6 (nach EA 5) | Nördlicher Waldweg | Zwirrfinst: das Omen; Xatu über die Verfinsterung |
| S3 | Skript | EA Dungeon 7, Rückkehr, Abendlicht | Bossarena (kurz), dann Lagerfeuer | Das Verstummen; Celebi wird formell Ratgeber der Gilde |
| O8 | Outline | vor Dungeon 8 | Nördlicher Waldweg | Zwirrfinst: die Prüfungstiefen; Gildenrang „Champion" |
| O9 | Outline | EA Dungeon 9, Rückkehr | Praktibalks Stand | Zwischenstand: die Stadt glaubt wieder an sich |
| O10 | Outline | EA Dungeon 10, Rückkehr | Expeditionsarchiv | Noctuh und die Lücken in den Registern |
| O11 | Outline | EA Dungeon 11, Rückkehr | Beerengarten, Nacht | Celebi und die Festnacht; Wadribies Antwort |
| O12 | Outline | EA Dungeon 12, Rückkehr | Teamhaus-Vorplatz | Praktibalks Familienfund; Ruhe vor dem Grund |
| S4 | Skript | EA Dungeon 12, nächster Stadtaufenthalt (nach O12, eigener Abend) | Xatus Platz | **Twist:** Zwirrfinst erkennt Celebi |
| S5 | Skript | Sieg in `boss_dragon_1` (EA Dungeon 13) | Bossarena Grund | Der Gildenmeister; das Siegel |
| S6 | Skript | erster Stadtaufenthalt nach S5 | Marktplatz | Epilog; Beginn der Lauschgänge |

Zusätzlich: Umgebungsdialog-Phasen (Abschnitt 6) und Postgame-Zeilen (Abschnitt 7).

## 3. Akt I – Ein einzelnes Echo (Intro, Dungeons 1–3)

### S0 – Kinematisches Intro (Skript, ausgelagert)

Vollständiges Drehbuch samt Ablauf (Starterwahl zuerst, dann Skip-Frage, dann Sequenzen A–D) in **`eota-intro-rework.md`**. Inhalt: schwarzer Prolog mit drei Abyss-Bildtafeln und eigener Musikphase; Celebi findet das gewählte Pokémon auf einer einsamen Graslichtung und spricht dort persönlich im Singular; Versammlung der wichtigen Figuren in der Stadtmitte; Plaudageis Teamgründung mit frei wählbarem Namen; danach Xatus Systemteil im Plural; Zwirrfinsts anonymer erster Satz und sichtbarer Eintritt; Freischaltung des Brombeerwalds. Nach einer Schwarzblende kehren alle an ihre Stände zurück. Celebi bleibt als bekannter Bewohner, Hausbesitzer und Tiefenweiser bei Haus und Brunnen.

### S1b – „Die erste Eintragung" (kurzes Skript)

*Auslöser: erster Abschluss Brombeerwald, nächster Stadtaufenthalt nach der Rückkehr-Verrechnung. Am nördlichen Waldweg; Zwirrfinst schlägt das Schwellenbuch auf, Celebi schwebt am Rand.*

**ZWIRRFINST:** „Brombeerwald. Acht Ebenen. Eine Hüterin. **Bestanden.**"
**ZWIRRFINST:** „Im Nebel sagte ich dir: Dein Name steht im Buch. Jetzt steht hinter deinem Namen das erste Siegel. Es werden dreizehn, wenn du taugst."
**ZWIRRFINST:** „Die Marke, die du trägst, ist altes Stadtrecht. Bauen darf, wer Wege sichert. Bring sie zu Praktibalk. Eine Stadt, die wächst, ist lauter als jede Stimme von unten."
**ZWIRRFINST:** „Und die Hüterin hält ihren Posten wieder mit Freude, falls Wächter so etwas empfinden. Wir empfinden so etwas. Sag es niemandem."
**CELEBI:** *(halblaut zum Spieler)* „Er mag dich. Das eben war Mögen. Ich übersetze dir das künftig."

*Umgebungsdialog Zwirrfinst ab jetzt (Beispiele):* „Acht Ebenen Saum. Elf am Grat. Ich zähle mit." / „Die Hüterin steht wieder auf ihrem Posten. Besuch sie ruhig erneut. Wächter langweilen sich." *(Ab Dungeon 2 genügt je Erstabschluss eine aktualisierte Buch-Zeile statt einer eigenen Szene.)*

## 4. Akt II – Eine Stadt antwortet (Dungeons 4–7)

### O4 – „Schwelle zu den Werktiefen" (Skript)

*Auslöser: vor dem ersten Betreten des Kupfersteinbruchs. Zwirrfinst gibt am
nördlichen Waldweg den Auftrag; Celebi prüft die Regel mit zwei konkreten
Gegenfragen. Zwirrfinst gibt den Weg am Ende sichtbar frei.*

**ZWIRRFINST:** „Halt. Der Steinbruch war eine Werkstatt, keine Schatzkammer."
**CELEBI:** „Also Pfoten weg von Wänden, die nur hübsch funkeln?"
**ZWIRRFINST:** „Genau. Nehmt mit, was offen auf eurem Weg liegt. Der Wächter achtet darauf."
**CELEBI:** „Und wenn hinter uns etwas klopft?"
**ZWIRRFINST:** „Dann dreht ihr euch gemeinsam um. Keiner jagt einem Geräusch allein nach."
**ZWIRRFINST:** „Die alten Werktrupps kamen mit dreckigen Pfoten und sauberen Listen zurück."
**CELEBI:** „Dreckige Pfoten kann ich versprechen."
**ZWIRRFINST:** „Vollständige Listen wären mir lieber."
**ZWIRRFINST:** „Wenn ihr umkehrt, ist das kein Versagen. Morgen geht ihr vorbereitet wieder hinein."
**ZWIRRFINST:** „Vorräte. Team. Rückweg. Prüfen. Dann los."

### O5 – „Warnung vor dem Schleier" (Outline)

*Auslöser: erster Abschluss des Donnerschlag-Übergangs, nach dem Rückkehrablauf. Am Lagerfeuer schwebt Celebi dicht über den Flammen und hält die Hände theatralisch hin.*

**CELEBI:** „Ah, da seid ihr ja. Ihr habt den Sturm in seine einzelnen Geräusche zerlegt und seid trotzdem noch ganz. Das ist sehr ordentlich gemacht."
**CELEBI:** „Die Signalhüter mochten Takt. Zwei Pole, ein Licht, kein Schritt allein zu weit. Ich erinnere mich an ihre Laternen, obwohl ich nicht weiß, woher. Unverschämt praktisch, Erinnerung."
**CELEBI:** „Jetzt kommt die Schicht, die Städte nicht anschauen wollen. Nicht weil sie hässlich ist. Weil sie wehtut, wenn man lange genug hinsieht."
**CELEBI:** „Dort werden Bilder weich an den Rändern. Ein Weg weiß noch, dass er ein Weg war, aber nicht mehr, wen er nach Hause gebracht hat."
**CELEBI:** „Wenn dir jemand dort unten fremd vorkommt: Sei nicht böse auf ihn. Er ist vielleicht nur eine Erinnerung, die ihr Gesicht verloren hat."
**CELEBI:** „Sei auch dem Himmel nicht böse. Der Himmel dort hat etwas gesehen, das er nicht deuten konnte. Das macht selbst einen Himmel still."
*(Celebi senkt die Hände. Das Feuer spiegelt sich in seinen Augen.)*
**CELEBI:** „Als ich das letzte Mal dort—"
**CELEBI:** „… Komisch. Da war nie ein letztes Mal. Vergiss das. Oder merk es dir sehr locker, wie einen Stein in der Tasche."
**CELEBI:** „Du wirst den Schleier nicht besiegen, indem du ihn anschreist. Geh hindurch, sieh hin, und komm wieder heraus. Das ist mutiger."
**CELEBI:** „Ich halte dir hier einen Platz am Feuer frei. Nicht, weil du ihn brauchst. Weil Plätze, die frei bleiben, manchmal der Anfang einer Stadt sind."

### O6 – „Das Omen" (Outline)

*Auslöser: vor dem ersten Betreten des Verdeckten Grats. Xatu hält den Spieler am Platz kurz an; danach bleibt der Weg frei. Zwirrfinsts letzte Zeile ist ein optionaler Umgebungsdialog am Waldweg.*

**XATU:** „Warte einen Atemzug. Der nächste Grat war einmal ein Tag, den Echohafen nicht vergessen konnte."
**XATU:** „Die Sonne stand dort, und doch wurde es dunkel. Der Mond war da, und doch gab er kein Licht. Zwei Wahrheiten gleichzeitig; keine tröstete die andere."
**XATU:** „Wir nannten es die Verfinsterung. Ein Name ist keine Deutung, aber er gibt den Händen etwas, das sie festhalten können."
**XATU:** „Ich sah damals in stilles Wasser. Nicht nur den dunklen Himmel. Ich sah einen leeren Marktplatz danach."
**XATU:** „Ich sprach, weil Schweigen wie Feigheit wirkte. Viele gingen früher. Viele gingen sicherer. Und dennoch gingen sie."
**XATU:** „Ich weiß bis heute nicht, ob meine Warnung eine Rettung war oder eine Tür, die ich selbst geöffnet habe."
**XATU:** „Darum sage ich dir nicht, was du dort finden wirst. Eine Zukunft, die man ungefragt erhält, kann schwerer sein als ein Rucksack."
**XATU:** „Sieh hin. Nicht, damit du recht behältst. Damit du später sagen kannst, dass du da warst und nicht wegsahst."
**XATU:** „Wenn der Weg dich ängstigt, nimm nicht die Angst als Zeichen zum Umkehren. Nimm sie als Zeichen, auf dein Team zu achten."
**XATU:** „Kehre zurück, wenn du kannst. Dann hören wir gemeinsam, was die Verfinsterung wirklich gefragt hat."

*Optionaler Umgebungsdialog Zwirrfinst:* **ZWIRRFINST:** „Die Verfinsterung wartet auf jemanden, der hinsieht, ohne wegzusehen. Die meisten schaffen eines von beidem."

### S3 – „Das Verstummen" (Skript, zweiteilig)

*Teil 1 – unmittelbar nach dem Sieg über die Weggegangenen (`boss_eeveelution_2`), noch in der Arena. Schneetreiben legt sich.*

**CELEBI:** *(erscheint zwischen den Schneeflocken, ohne Glockenton, ungewohnt leise)* „Da seid ihr ja."
**CELEBI:** „Sieh sie dir an. Alle aus demselben Nest, und jede und jeder ist etwas anderes geworden. Das ist es, was diese Stadt verloren hat. Nicht Häuser. **Ausgänge von Geschichten.**"
**CELEBI:** „Komm heim. Ich erzähl's dir am Feuer. Geschichten über Schnee erzählt man nur am Feuer, das ist ein Gesetz."

*Teil 2 – Echohafen, Lagerfeuer, Abend. Rückkehrablauf abgeschlossen. Celebi sitzt am Feuer; wenn Wiesor/Rattfratz/Zigzachs anwesend sind, sitzen sie mit im Hintergrund.*

**CELEBI:** „Der Pfad, den du heute gegangen bist, ist ein Winter. **Der** Winter. Die Leute hier nennen ihn das Verstummen, wenn sie überhaupt davon reden. Tun sie selten."
**CELEBI:** „Damals wurde die Stimme von unten so laut, dass jeder Abend ein Abschied war. Also packten sie. Schlitten. Laternen. Kinder. Und gingen – dorthin, wo es still ist."
**CELEBI:** „Ich erinnere mich an diesen Winter falsch herum. Bei mir kommen die Leute **an**. Rückwärts, mit den Laternen voran. Es ist eine schönere Reihenfolge. Ich bleibe bei meiner."
*(Pause. Das Feuer knackt. Celebi sieht ins Feuer statt zum Spieler.)*
**CELEBI:** „Ich habe lange zugesehen, wie diese Stadt leiser wurde. Ich konnte nichts tun. Ich bin klein, und meine Art zu helfen ist … Erinnern. Erinnern hilft nur, wenn jemand zuhört."
**CELEBI:** „Du hörst zu. Du gehst sogar hin und **antwortest**, mit diesem Dickschädel und diesem Team."
**CELEBI:** *(sehr leise)* „Weißt du noch – der Nebel, ganz am Anfang? Ich sagte, ich hätte dich gesucht. Das war untertrieben. Ich habe **gewartet**. Länger, als ich zählen mag. Frag mich nicht, worauf genau. Ich weiß es selbst erst, seit du da bist."
**CELEBI:** *(schwebt auf, mit Mühe wieder das alte Funkeln)* „Und wenn du das nächste Mal hinabsteigst: Ich erinnere mich an morgen, weißt du. An deins besonders gern. Es sieht gut aus."
*(Ab jetzt werden Celebis Umgebungszeilen persönlicher; das Twist-Foreshadowing verdichtet sich.)*

## 5. Akt III – Die lange Route (Dungeons 8–12)

### O8 – „Die Prüfungstiefen" (Outline)

*Auslöser: vor dem ersten Betreten des Passes des Champions. Zwirrfinst wartet am Waldweg, Celebi schwebt neben dem geschlossenen Schwellenbuch.*

**ZWIRRFINST:** „Der Pass vor dir trägt einen Rang im Namen. Lass dich davon nicht blenden. Ein Champion war bei uns kein Sieger über andere."
**ZWIRRFINST:** „Champion hieß: Du darfst eine Anhörung allein führen. Du darfst zuhören, entscheiden und deine Gefährten lebend zurückbringen."
**ZWIRRFINST:** „Dieser Rang war Vertrauen, kein Schmuck. Wer ihn trug, bekam keinen höheren Platz am Tisch. Nur einen schwereren Auftrag."
**ZWIRRFINST:** „Die Wache dort war der stärkste Prüfling ihrer Zeit. Ihre letzte Anhörung kam nie zustande; die Gilde zerfiel vorher."
**ZWIRRFINST:** „Sie wartet nicht auf einen Gegner. Sie wartet auf einen Abschluss. Gib ihr einen, ohne sie gering zu achten."
**ZWIRRFINST:** „Bis hierhin habe ich dich geprüft. Ab hier prüft dich die Gilde selbst. Nicht ihre Ruinen – ihr Gedanke."
**ZWIRRFINST:** „Du hast gelernt, durchzukommen. Nun zeig, dass du weißt, warum du zurückkehrst."
**CELEBI:** *(salutiert mit übertrieben ernstem Gesicht)* „Zur Erinnerung an die Gilde: Haltung gerade, Herzen nicht zu eng, Snacks in greifbarer Nähe. So stand es bestimmt in irgendeiner Vorschrift."
**CELEBI:** *(leiser)* „Sie klingt nach einem Ort, an dem man bleiben wollte. Ich vermisse ihn, ohne ihn zu kennen. Das ist ein seltsames Heimweh."
**ZWIRRFINST:** „Dann geh, Anwärter. Und komm als jemand zurück, dem eine Stimme anvertraut werden kann."

### O9 – „Die Stadt glaubt wieder" (Outline)

*Auslöser: erster Abschluss des Tückischen Gebirges, nach dem Rückkehrablauf. Praktibalks Stand; Bidiza und vorhandene Bau- oder Gartengruppe bilden nur die Kulisse. Die Szene verändert weder Baufortschritt noch Dienste.*

**PRAKTIBALK:** „Da bist du ja! Ich hab gehört, das Gebirge hat versucht, euch mit falschen Wegen zu ärgern. Sehr unhöflich gebaut, so ein Berg."
**BIDIZA:** „Aber ihr seid wieder da. Und diesmal reden die Leute nicht bloß darüber, was noch kaputt ist."
**PRAKTIBALK:** „Heute Morgen wollte jemand wissen, wo eine zweite Bank hinpasst. Eine Bank! Nicht als Notlösung, sondern weil dort künftig Leute sitzen sollen."
**BIDIZA:** „Die Bergungstrupps haben schon Wetten abgeschlossen, welche Außenroute zuerst wieder sicher genug wird. Ich setze auf die mit den wenigsten Gerölllawinen."
**PRAKTIBALK:** „Vernünftig. Zukunft braucht gute Fundamente und schlechte Wetten, sonst wird sie zu geschniegelt."
**BAUGRUPPE:** „Die neuen Pfosten halten. Wir können daran weiterbauen."
**GARTENGRUPPE:** „Und die jungen Triebe sind durch die Erde gekommen. Die haben nicht gefragt, ob es sich lohnt."
**PRAKTIBALK:** „Das ist es. Früher haben wir repariert, damit nichts weiter verlorengeht. Jetzt bauen wir, weil etwas kommen darf."
**BIDIZA:** „Nicht, dass wir deswegen leichtsinnig werden. Morgen räumen wir immer noch Taschen aus Schluchten. Aber heute darf man sich freuen."
**CELEBI:** „Ich erinnere mich an morgen: Da stehen hier mehr Stimmen als gestern. Das ist meine liebste Art Vorhersage."
**PRAKTIBALK:** „Hast du gehört, Team? Weiter so. Eine Stadt wird nicht auf einmal fertig. Sie merkt nur irgendwann, dass sie wieder nach vorn schaut."

### O10 – „Die Lücken" (Outline)

*Auslöser: erster Abschluss des Reliktenturms, nach dem Rückkehrablauf. Noctuh erscheint für diese Szene vor dem Expeditionsarchiv und verschwindet anschließend wieder; Xatu tritt hinzu. Celebi bleibt ungewöhnlich still am Rand.*

**NOCTUH:** „Du warst im Turm. Ich erkenne es an dem Staub, den man nicht sieht, aber mitbringt. Er riecht nach Papier, das lange auf eine Stimme gewartet hat."
**NOCTUH:** „Du hast Register gefunden? Dann sag mir nicht zuerst, was darin stand. Sag mir, was fehlte."
*(Der Spieler berichtet von den Lücken: Zeilen mit sauberem Rand, in denen einmal Namen gewesen sein müssen.)*
**NOCTUH:** „Leere Zeilen … Nein. Nicht leer. Eine Leere hat keine Ränder. Das sind Wunden in einem Buch."
**NOCTUH:** „Ein Name kann verblassen. Tinte kann fortlaufen. Aber warum sollte auch die Erinnerung an die Tinte fehlen?"
**XATU:** „Weil der Grund nicht nur nimmt, was ihm gegeben wird. Er nimmt auch die Spur des Nehmens."
**NOCTUH:** „Dann ist das seine Regel? Wer ihm ganz gehört, wird oben vergessen – in Registern, in Geschichten, in uns?"
**XATU:** „Ja. Und wir haben sie nie so klar ausgesprochen, weil Klarheit manchmal schwerer zu tragen ist als Unwissen."
**XATU:** „Vor dem Verstummen sah ich, wohin Schweigen führen würde. Ich warnte die Stadt. Sie ging früher, geordneter, sicherer – und ich habe mich dennoch gefragt, ob ich sie aus ihr herausgesprochen habe."
**NOCTUH:** „Ein Archiv kann keine Antwort auf jede Frage schreiben. Aber es kann die Frage offen lassen, ohne so zu tun, als sei sie nie gestellt worden."
**CELEBI:** „Manche Lücken haben eine Form, findet ihr nicht?"
*(Celebi dreht sich weg und verlässt das Archiv, bevor jemand antworten kann.)*

### O11 – „Die Festnacht" (Outline)

*Auslöser: erster Abschluss des Mondhellen Innenhofs, nachts am Beerengarten. Wadribie erscheint nur für die Szene und wird danach wieder verborgen. Die Auswahl ist rein erzählerisch und hat keine Folge.*

**CELEBI:** „Der Hof war also wirklich noch da. Ein Ort, an dem der Mond nicht untergeht, weil das Fest sonst vorbei wäre. Sehr vernünftige Himmelsordnung."
**CELEBI:** „Dort haben sie getanzt, damit Namen nicht still werden. Nicht aus Fröhlichkeit gegen den Kummer. Eher damit beides einen Platz hat."
**CELEBI:** „Ich wusste das schon, bevor du es erzählt hast. Oder ich habe es gerade erst gelernt. Bei mir ist das manchmal dieselbe Schublade."
**CELEBI:** „Sag mir etwas, Team. War es grausam, dort hindurchzugehen?"
**AUSWAHL:** „Es war nötig."
**CELEBI:** „Ja. Nötig kann trotzdem wehtun. Das ist keine Entschuldigung, aber vielleicht erlaubt es einem, danach vorsichtiger zu sein."
**AUSWAHL:** „Es war schön."
**CELEBI:** „Dann nimm diese Schönheit ernst. Gerade weil sie untergegangen ist, darfst du sie nicht kleinreden."
**AUSWAHL:** *(Schweigen.)*
**CELEBI:** „Schweigen ist auch eine Antwort. Nicht die des Grundes – deine. Ich hör sie."
*(Wadribie kommt mit einer Gießkanne aus dem Garten und betrachtet die jungen Beeren.)*
**WADRIBIE:** „Unten wächst Erinnerung. Oben wächst Zukunft. Beides braucht Gießen."
**WADRIBIE:** „Wenn der Boden schwer ist, gießt man nicht weniger. Man gießt langsamer. Dann erreicht das Wasser die Wurzeln."
**CELEBI:** „Hast du gehört? Fachkundige Zukunft. Ich glaube, der Garten weiß mehr als ich. Das ist beruhigend."
**CELEBI:** „Komm. Morgen ist auch ein Fest, wenn wir es ernst genug meinen."

### O12 – „Familienarbeit" (Outline)

*Auslöser: erster Abschluss des Geheimen Gartens, nach dem Rückkehrablauf. Vorplatz von Celebis Teamhaus und Gildenquartier. Die Szene ist eigenständig; sie bereitet keine weitere Szene vor und setzt keine Tageszeitfolge voraus.*

**PRAKTIBALK:** „Ein geheimer Garten unter der Versunkenen Wacht? Wartet. Beschreib mir noch mal die Mauern. Nicht die Blumen – die Fugen."
*(Der Spieler schildert die versetzten Steine, die schmalen Regenrinnen und die alten Stützpfeiler.)*
**PRAKTIBALK:** „Ha! Diese Fugen! Das ist Familienarbeit. Drei kleine Steine, dann ein langer quer. Mein Urgroßonkel hätte gesagt: ,Damit der Regen merkt, dass er eingeladen ist.'"
**PRAKTIBALK:** „Die Erste Wacht hat nicht gebaut, um sich vor allem abzuschließen. Sie hat gebaut, damit Wasser, Wurzeln und Leute einen Weg finden."
**PRAKTIBALK:** „Und wir bauen hier weiter. Nicht, um sie nachzumachen. Eine Kopie hält keinem neuen Sturm stand."
**PRAKTIBALK:** „Wir schreiben den Satz mit unserem Werkzeug fort. Andere Steine, andere Hände, dieselbe Frage: Was muss bleiben, damit jemand zurückkommen kann?"
**CELEBI:** „Ich mag das. Häuser sind Erinnerungen, in die man hineingehen kann, ohne traurig zu werden."
**PRAKTIBALK:** „Genau. Und wenn mal ein Balken schief steht, ist das kein Ende der Welt. Dann richtet man ihn zu zweit."
**PRAKTIBALK:** „Dein Team hat heute einen Garten gefunden, der weiterwachsen wollte. Das ist keine alte Geschichte. Das ist ein Auftrag ohne Eile."
**CELEBI:** „Ich erinnere mich an morgen: Du gehst wieder los. Aber heute darfst du erst mal hier sein. Das ist ebenfalls Arbeit."
**PRAKTIBALK:** „Danke, dass du mir die Fugen gezeigt hast. Ich werde sie nicht kopieren. Aber ich werde gut zuhören, wenn ich das nächste Fundament setze."

### S4 – „Die verwischte Zeile" (Skript)

*Auslöser: nach O12, nächster Stadtaufenthalt, Abend, an Xatus Platz. Anwesend: Zwirrfinst (mit Schwellenbuch), Xatu, Celebi. Der Grund ist freigeschaltet, aber die Szene läuft vor der nächsten Expedition.*

**ZWIRRFINST:** „Wartet. Diese Zeile war eben noch leer."
**ZWIRRFINST:** „Neben dem Gildenmeister. Dort, wo der Name seines Partners stehen müsste."
*(Zwirrfinst tritt mit dem geöffneten Buch näher. Erst dann sieht er auf.)*
**ZWIRRFINST:** „Jetzt ist Tinte da. Celebi."
**CELEBI:** „Was? Nein. Das kann nicht... Zeig her."
*(Celebi kommt an das Buch heran und weicht beim Erkennen der Kerbe mit dem Blick aus.)*
**CELEBI:** „Die Kerbe im Einband. Die habe ich gemacht."
**CELEBI:** „Also war ich es. Ich war bei ihm."
**CELEBI:** „Und als er hinunterging, riss der Abyss ihn aus meiner Erinnerung."
**XATU:** „Ich sah deinen Namen. Ich schwieg, weil eine Vision dein Gedächtnis nicht ersetzen darf."
**ZWIRRFINST:** „Der Meister suchte seinen verschwundenen Partner. Bis zum letzten Pfad."
**CELEBI:** „Darum kenne ich seine Stimme. Nicht aus einem Traum."
**CELEBI:** „Ich kann euch trotzdem nicht begleiten. Dort unten könnte der Abyss den Rest von mir nehmen."
**CELEBI:** „Geht zu ihm. Ich halte hier das Feuer am Brennen. Für beide Rückwege."
*(Celebi wendet sich dem nördlichen Weg zu. Zwirrfinst schließt das Buch.)*
**ZWIRRFINST:** „Sagt ihm: Sein Schüler führt das Buch. Kein Name ging verloren."

### 5.1 Hinweise zu S4

- Die Szene blockiert nichts: Nach S4 kann der Spieler beliebig weiter grinden, bauen und rekrutieren; Dungeon 13 bleibt einfach der nächste Erstabschluss.
- Celebis Abwesenheit auf dem Gildenmeister-Pfad ist rein erzählerisch begründet und erfordert keine Technik – der Begleiter betritt ohnehin nie Dungeons.

## 6. Akt IV – Der Grund (Dungeon 13, Finale, Epilog)

### S5 – „Die letzte Anhörung" (Skript)

*Teil 1 – optional, unmittelbar vor dem Bosskampf `boss_dragon_1`, falls ein Vor-Boss-Texthook ohne Eingriff in die Arena machbar ist. Andernfalls entfällt Teil 1 ersatzlos; Teil 2 trägt die Szene allein.*

**GILDENMEISTER:** „Schritte. Nach so langer Zeit … Schritte, die bis hier unten tragen."
**GILDENMEISTER:** „Ich kenne dein Buch nicht, Kind der neuen Wege. Aber ich kenne deine Gangart. So geht jemand, der zurückkehren will. Gut. Dann prüfen wir das."
**GILDENMEISTER:** „Ich bin der letzte Posten. Besteh vor mir – oder geh mit meinem Segen wieder hinauf. Beides ist ein Sieg. Nur Bleiben wäre eine Niederlage."

*Sprecherregel für S5: Es spricht ausschließlich das Anführer-Dragoran als GILDENMEISTER. Garados, Aerodactyl und Glurak sind stumme Begleitwächter (Echos seiner alten Weggefährten) und erhalten weder Textboxen noch Porträts.*

*Teil 2 – nach dem Sieg, in der Arena. Die Kampfmusik verklingt; der Puls des Grundes wird als sanftes, rhythmisches Licht inszeniert (vorhandene Ambient-Effekte genügen). Die drei Begleitwächter treten zurück und neigen die Köpfe – sie haben ihren Dienst getan; von hier an gehört die Szene dem Meister.*

**GILDENMEISTER:** „Genug. … Genug. Es ist bestanden."
**GILDENMEISTER:** „Weißt du, was du soeben beendet hast? Die längste Anhörung der Gildengeschichte. Sie begann vor Generationen, und ich stand die ganze Zeit auf ihrem letzten Posten und wusste nicht mehr, **warum**."
**GILDENMEISTER:** „Mir fehlte etwas. Ich stieg hinab, um es zu suchen. Der Grund zeigte mir alles, was er hält – jede Straße, jeden Namen, jedes Lied. Nur eines zeigte er mir nie: das Fehlende. Man kann nicht finden, was einem aus dem Kopf genommen wurde."
*(Der Spieler tritt vor. Hier setzt das Spiel das Abyss-Siegel – der bestehende gespeicherte Abschluss. Inszenierung: ein einzelner heller Ton, dann Stille, in der das pulsierende Licht ruhig wird.)*
**GILDENMEISTER:** „… Die Stimme. Hörst du? Sie ruft nicht mehr. Sie **summt**. So klang der Grund, als die Gilde noch antwortete. Du hast ihr geantwortet. Im Namen deiner Stadt."
**GILDENMEISTER:** „Und mit der Antwort …" *(hält inne; sehr langsam)* „… kommt es zurück. Das Feld neben meinem Namen. Die zweite Stimme im Lied. Der Gast, der im Frühling kam und blieb. **Celebi.** Ich hatte einen Gefährten, und sein Name war die Lücke, und jetzt ist er wieder ein Name."
**GILDENMEISTER:** „Es lebt? … Es wartet **oben**? Am Feuer meiner Stadt?" *(Pause)* „Dann ist jede Ebene dieses Pfades gut bezahlt gewesen."
**GILDENMEISTER:** „Hör mir zu, du da, mit dem Dickschädel und dem Team. Die alte Regel lautete: Was der Grund nimmt, nimmt er ganz. Ihr habt eine bessere geschrieben: **Was beantwortet wird, darf bleiben.** Halte sie in Ehren. Sie ist ab heute das ganze Gesetz dieses Ortes."
**GILDENMEISTER:** „Mein Amt ist vollbracht. Sag meinem Schüler: Er darf die Zeile schließen – nicht durchstreichen, **schließen**. Und sag dem Gast …" *(das erste und einzige Mal so etwas wie ein Lächeln)* „… er schuldet mir noch immer eine Beere. Er weiß, welche."
**GILDENMEISTER:** „Der Posten des Grundes gehört jetzt dem Lied. Und das Amt des Meisters –" *(er neigt den Kopf vor dem Spieler, tief und förmlich)* „– gehört dir. Trag es hinauf. Ich bleibe hier, wo es jetzt still ist, und ruhe **im** Lied, nicht gegen es."
*(Das Licht wird warm und ruhig. Der Gildenmeister nimmt seinen Platz in der Arena wieder ein – kein Verschwinden, kein Todesbild: Ein Wächter ruht auf seinem Posten. Rückkehr nach Echohafen über den normalen Ablauf.)*

### S6 – „Der Hafen der Echos" (Skript, Epilog)

*Auslöser: erster Stadtaufenthalt nach S5; Rückkehrablauf abgeschlossen. Marktplatz, Morgenlicht. Anwesend: Xatu, Zwirrfinst, Celebi, Praktibalk, sowie – je nach Entwicklungspunkten – die vorhandenen Bevölkerungsgruppen an ihren Plätzen.*

**PRAKTIBALK:** „Da! Da ist er ja! He, alle mal herhören – die Expedition ist zurück! **Die** Expedition!"
**ZWIRRFINST:** „Bericht. Wortgetreu, wenn ich bitten darf."
*(Stille Blende oder kurzes Schwarzbild: Der Bericht selbst wird nicht wiederholt – das Spiel hat ihn erlebt.)*
**ZWIRRFINST:** „… Er hat den Posten gehalten. Bis zuletzt. Natürlich hat er das." *(Er öffnet das Schwellenbuch, sehr langsam.)* „Ich schließe die Zeile des Meisters. Ich streiche sie nicht durch. Es gibt einen Unterschied. Heute verstehe ich ihn."
**CELEBI:** *(ungewohnt still, dann mit brüchigem Funkeln)* „Er erinnert sich an mich. Da unten summt ein ganzer Grund, und ein Ton darin gehört ihm, und der Ton kennt meinen Namen." *(Pause)* „… Die Beere. Er hat die Beere erwähnt, oder? Typisch. **Ty-pisch.**"
**XATU:** „Die Stimme ist beantwortet. Nicht verstummt – beantwortet. Der Abyss wird weiter erinnern, denn die Welt wird weiter vergessen. Es werden weiter Echos aufsteigen. Es wird weiter Arbeit geben."
**ZWIRRFINST:** „Dann sage ich es förmlich, damit es im Buch stehen kann: Die Wächtergilde von Echohafen nimmt ihre Anhörungen wieder auf. Wir nennen sie fortan Lauschgänge. Jeder Weg, jede Tiefe, so oft es die Pflege der Pfade verlangt." *(zum Spieler)* „Und eine Gilde braucht einen Meister. Der letzte hat seine Empfehlung … außergewöhnlich deutlich hinterlassen."
**PRAKTIBALK:** „Gildenmeisterin oder Gildenmeister von Echohafen! Das muss gefeiert werden! Und angebaut! Ich meine – erst gefeiert, dann angebaut. Oder gleichzeitig!"
**CELEBI:** „Und ich bin dann wohl offiziell Bewohner Nummer eins der neuen Ära. Erster Bürger! Ich verlange ein Amt. Etwas mit wenig Arbeit und viel Feuerplatz."
*(Wenn Zwirrlicht gebaut/anwesend ist, optional:)*
**ZWIRRLICHT:** „Eine Formalie. Das älteste Konto des Hauses – Inhaberzeichen: eine Glocke – ist soeben wieder zuordenbar. Guthaben: eine Beere. Hinterlegt vor sehr langer Zeit." *(Pause)* „Die Auszahlung übernehme ich persönlich."
**CELEBI:** „… Ich muss kurz weinen und dann sehr lange lachen. In dieser Reihenfolge."
**XATU:** *(tritt ans stille Wasser, blickt hinein; lange Pause)* „Ich sehe etwas."
**XATU:** *(wendet sich ab, zum ersten Mal im ganzen Spiel mit einem Lächeln in der Stimme)* „Es kann warten. Manche Zukünfte soll man nicht sehen. Man soll sie bauen."
*(Ausblende auf den Marktplatz im Morgenlicht. Danach normale Spielkontrolle: Alle Routen, Dienste und der volle Katalog bleiben unbegrenzt verfügbar.)*

## 7. Postgame – Kanon und Zeilen

Nach S6 ändert sich mechanisch nichts; erzählerisch gilt der Postgame-Kanon der Weltenbibel §6.2. Zur Verankerung genügen Umgebungsdialog-Varianten (je eine Zeile pro Figur, Flag: Kampagne abgeschlossen):

| Figur | Postgame-Zeile (Beispiel) |
|---|---|
| Zwirrfinst | „Lauschgang geplant? Ich trage ihn ein. Meister oder nicht – das Buch führt immer noch ich." |
| Celebi | „Wieder runter? Nimm mich nicht mit, ich halte den Feuerplatz. Ich erinnere mich an dein Morgen: Es geht gut aus. Wie eigentlich immer neuerdings." |
| Xatu | „Der Katalog steht dir ganz offen. Die Tiefe kennt deinen Klang jetzt. Sie antwortet gern." |
| Kecleon | „Für die Gildenmeisterei gibt's keinen Rabatt! Aber Ehrenkundschaft ist Ehrenkundschaft." |
| Praktibalk | „Die Stadt ist nie fertig! Das ist das Schöne an Städten. Nächste Marke, nächster Plan!" |
| Bidiza | „Auch Meister verlieren mal Taschen. Deshalb bleib ich, wie ich bin: startklar." |
| Pelipper | „Heute ist die erste Ferntaube seit Jahren gelandet. Vielleicht … vielleicht bald wieder richtige Post." |
| Vespiquen-Bezug (Zwirrfinst) | „Die Hüterin summt wieder, sagt man. Der ganze Saum klingt anders, seit du geantwortet hast." |

Wiederholte Bosskämpfe heißen im Postgame kanonisch **Anklänge** – Ehrenprüfungen unter Kollegen. Optionale spätere Ausbaustufen (nicht Teil dieses Kanons, nur Haken): echte Pelipper-Funktion, Zwirrfinst-Szenen für wiederholte Grund-Besuche.

## 8. Umgebungsdialog-Phasen der Kampagne

Damit die Stadt auf große Siege reagiert (Gesamtdokumentation 20.5), erhalten die Dienst-NPCs je Kampagnenphase eine zusätzliche Umgebungszeile. Phasenwechsel an vier Flags: nach Erstabschluss Dungeon 3, 7, 10 und 13. Beispiele als Schreibvorlage:

| Figur | nach D3 | nach D7 | nach D10 |
|---|---|---|---|
| Kecleon | „Drei offene Wege! Das Sortiment dankt es dir." | „Winterware raus, Hoffnung rein. Sag ich jetzt immer." | „Kundschaft aus alten Geschichten wäre mir auch willkommen. Falls du wen triffst: Wir haben geöffnet!" |
| Kangama | „Das Lager riecht wieder nach Aufbruch statt nach Staub." | „Für jeden Heimkehrer ein Fach. Für jeden Neuen zwei." | „Manche Dinge lagert man, manche trägt man. Du kennst den Unterschied inzwischen besser als ich." |
| Ohrdoch | „Deine Neuen wachsen schneller, seit die Wege sicherer sind." | „Nach so einem Pfad braucht jeder ein warmes Wort. Auch du." | „Stärke ist, wie oft man wiederkommt. Du kommst immer wieder." |
| Pandir | „Saft für die Siegerin! Oder den Sieger! Saft für alle!" | „Heute mische ich was Warmes. Der Schnee steckt dir noch im Fell." | „Ein Schluck auf die, die nicht mehr hier sind. Und zwei auf die, die wiederkommen." |
| Plaudagei | „Neue Namen im Register! Ich singe sie dir vor, wenn du magst." | „Jeder Name ein Anker, sag ich. Heute glaub ich's mehr denn je." | „Die alten Register unten haben Lücken, hörte ich. Meine nicht. **Meine nicht.**" |

(Für die übrigen Dienst-NPCs analog beim Ausschreiben; Ton gemäß §15-Stimmen.)

## 9. Implementierungs-Checkliste

**Story-Flags (Vorschlag, im EOTA-Speicherbereich):** `scene_s0`, `scene_s1b`, `scene_s3 … scene_s6`, `outline_o4 … o12` als gesehen-Flags; `intro_seen`/`intro_skipped` gemäß Intro-Rework §7; `celebi_stage` (1 = Begleiter ab Intro, 2 = Twist bekannt nach S4, 3 = Postgame nach S6); `campaign_phase` (abgeleitet aus Erstabschlüssen 3/7/10/13 – vermutlich ohne neues Feld aus vorhandenen Abschlussdaten berechenbar).

**Benötigte Assets (alle im PMDO-Bestand erwartet, zu verifizieren):**

- Sprite + Porträt: Celebi (Fallback: Victini, Mew), Zwirrfinst.
- Alle übrigen Szenenfiguren (Xatu, Praktibalk, Kecleon, Zwirrlicht, Noctuh, Wadribie, Bidiza, Pandir, Plaudagei, Kangama, Ohrdoch, Pelipper, Bevölkerungs-NPCs) sind bereits auf der Karte.
- Gildenmeister: ausschließlich die vorhandene `boss_dragon_1`-Besetzung samt Porträt; keine neuen Assets.
- Effekte: nur vorhandene Mittel (Bildschirmblende, Soundcue „Glocke" aus dem Bestand, Ambient-Licht der Arena).

**Prüfpunkte:**

- [x] Celebi ist in Katalogschema 3 als einziger der 906 strukturellen Einträge nicht rekrutierbar; bestehende Pending-Reveals bleiben unverändert.
- [x] S5 Teil 1 nutzt einen dynamischen Priorität-0-Hook nach Formation, Fade und Universalereignissen, ohne Arena- oder Teamänderung.
- [x] Szenen starten erst nach Rückkehr-Verrechnung, Bau-/Recruitment-Reveals und fälligem Save.
- [x] Alle Szenen sind überspringbar; S1–S6 sind bei Xatu zustandsneutral erneut ansehbar.
- [x] Deutsche Redaktion und englische Schlüssel-/Formatparität gehören zum Phase-A-Abschlussgate.
- [x] Statische und Runtime-Prüfungen verbieten Items, EP, Marken, Freischaltungen und sonstige Mechanikmutation in Storyszenen.

**Empfohlene Schreibreihenfolge bei der Umsetzung:** S0 (Intro-Rework, inkl. Ablauf-Umbau Starterwahl/Skip) → S1b → S3, dann S4–S6 (Finale-Paket), dann Outlines O4–O12, zuletzt Umgebungsphasen und Postgame-Zeilen.
