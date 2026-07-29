# Szenenregie und Dialogstil

Status: verbindlicher Produktionsleitfaden für Questdialoge und Cutscenes in
Echoes of the Abyss. Die Lore-Dokumente legen fest, **was** geschieht. Dieses
Dokument legt fest, **wie** daraus eine spielbare Szene wird.

## Das Ziel

Eine gute Szene ist keine vertonte Enzyklopädie. Eine Figur will in diesem
Moment etwas, eine andere Figur oder die Situation setzt Widerstand, und am
Ende hat sich mindestens eine Beziehung, Entscheidung oder Erwartung
verschoben. Text, Körper, Raum und Pause erzählen denselben Vorgang.

Für EOTA bedeutet das:

- Lore wird an einer sichtbaren Handlung vermittelt: ein Buch wird geprüft,
  eine Liste verglichen, eine Pflanze gegossen oder ein Rückweg freigehalten.
- Figuren antworten aufeinander. Zwei kurze Gegenreden sind meist lebendiger
  als sechs aufeinanderfolgende Erklärboxen derselben Person.
- Der Spieler bleibt stumm, ist aber körperlich Teil der Szene. Figuren wenden
  sich ihm zu, treten näher, warten auf eine Auswahl oder lassen ihm Raum.
- Jede Szene besitzt einen konkreten emotionalen Umschlag. Sie beginnt und
  endet nicht im selben Gefühl.
- Der philosophische Unterton bleibt als Nachhall. Er ersetzt nicht das
  eigentliche Gespräch.

## Warum die alten Szenen steif wirkten

Die bisherige Laufzeit wechselte Sprecherporträts und Emotes, ließ die Figuren
aber meistens an ihren normalen, weit auseinanderliegenden Dienstposten
stehen. Viele Kapitel bestanden außerdem aus zehn ähnlich langen Aussagen mit
dem Muster Erklärung, Deutung, Merksatz. Dadurch fehlten drei Ebenen:

1. **Blocking:** Wer steht wo, wer nähert sich wem, wer weicht aus?
2. **Reaktion:** Was tut eine Figur, bevor sie antwortet?
3. **Dramatische Bewegung:** Welche neue Information oder welches neue Gefühl
   zwingt die Szene, ihre Richtung zu ändern?

Ein Emote über jeder zweiten Textbox löst das nicht. Bewegung wird erst dann
zu Regie, wenn sie eine Absicht sichtbar macht.

## Das Fünf-Beat-Modell

Kurze EOTA-Szenen werden in fünf Beats entworfen. Nicht jeder Beat braucht
gleich viele Textboxen.

| Beat | Aufgabe | Sichtbares Signal |
|---|---|---|
| 1. Aufhänger | Etwas ist jetzt anders oder verlangt Aufmerksamkeit. | Eintritt, Ruf, geöffnetes Buch, ungewöhnliche Stille |
| 2. Absicht | Eine Figur sagt oder zeigt, was sie gerade erreichen will. | Annäherung, Blick zum Ziel oder Gegenstand |
| 3. Reibung | Ein Einwand, Missverständnis oder Risiko verhindert den geraden Weg. | Gegenblick, kleiner Rückzug, unterbrochene Arbeit |
| 4. Umschlag | Eine Entdeckung, Entscheidung oder ehrliche Reaktion verändert die Lage. | Pause vor der Antwort, neuer Fokus, gezieltes Emote |
| 5. Entlassung | Die Szene gibt Kontrolle und ein klares Gefühl zurück. | Schritt zum Weg, Blick nach Hause, gemeinsame Ausrichtung |

Eine Szene ohne Beat 3 ist meist eine Ansprache. Eine Szene ohne Beat 4 ist
meist Information, aber kein Ereignis.

## Schreibvertrag

### Konkretes vor Deutung

Zuerst kommt, was eine Figur sieht, hört, berührt oder tut. Erst danach darf
sie es deuten.

Schwächer:

> Eine Stadt ist ein Fundament, auf dem Erinnerung wieder Heimat findet.

Stärker:

> Der zweite Balken hält. Morgen bauen wir die Bank daneben.

Der zweite Satz kann später eine Bedeutung bekommen. Er muss sie nicht sofort
aussprechen.

### Philosophie-Budget

- Pro kurzer Szene gibt es höchstens **einen** zitierfähigen Merksatz.
- Nie stehen zwei abstrakte Bilder direkt hintereinander.
- Nach einem abstrakten Satz folgt eine konkrete Reaktion, Aufgabe oder Frage.
- Wörter wie Erinnerung, Echo, Wahrheit, Zukunft, Name, Weg und Tiefe sind
  Motive, keine automatische Dramaturgie. Höchstens zwei davon tragen
  denselben Satz.
- Wenn jede Figur poetisch spricht, hat keine Figur mehr eine eigene Stimme.
  Dusknoir darf formell, Xatu bildhaft und Celebi verspielt sein; Timburr,
  Bidoof und Combee holen eine Szene zurück in die greifbare Gegenwart.

### Dialogrhythmus

- Eine Textbox trägt einen Gedanken oder eine emotionale Bewegung.
- Nach spätestens drei Boxen derselben Figur braucht es eine Gegenstimme,
  sichtbare Handlung oder echte Pause. Enthüllungsmonologe sind die Ausnahme.
- Fragen müssen eine Funktion haben: Antwort, Ausweichen oder sichtbares
  Zögern. Rhetorische Fragen als Schmuck werden gestrichen.
- Figuren dürfen einander korrigieren, unterbrechen und unterschiedlich
  benennen, was gerade passiert.
- Humor entsteht aus Situation und Beziehung, nicht aus einem nachträglichen
  Gag am Ende jeder ernsten Passage.
- Mechanische Hinweise bleiben klar. Bildsprache darf niemals Kosten,
  Voraussetzung oder Konsequenz verdecken.

### Texttest

Vor der Abnahme werden alle Zeilen einmal ohne Porträts vorgelesen. Wenn die
Sprecher ohne Namensschild nicht unterscheidbar sind oder drei Zeilen in Folge
wie Erzählertext klingen, wird neu geschrieben.

## Animationsvokabular

Die Produktions-API liegt in
`Data/Script/echoes_of_the_abyss/story_direction.lua`. Szenen verwenden diese
Helfer statt lose Engine-Aufrufe zu verteilen. Die Regie bleibt dadurch
überspringbar, wiederholbar und räumt ihren Zustand zuverlässig auf.

| Mittel | Dramatische Bedeutung | Gute Verwendung | Nicht verwenden für |
|---|---|---|---|
| `Stage` | Ort und Beziehung werden lesbar. | Figuren vor Szenenbeginn in einem gemeinsamen Bild aufstellen. | Jeden Satz neu arrangieren. |
| `Focus` | Aufmerksamkeit wechselt. | Beim Sprecherwechsel Blicke sammeln. | Identische Figur vor jeder eigenen Folgezeile erneut fokussieren. |
| `Step` | Nähe, Rückzug oder Entschluss. | Celebi tritt neugierig näher; Dusknoir gibt am Ende den Weg frei. | Zielloses Pendeln. |
| `Look` | Gedanke wird körperlich. | Wegsehen vor einem Eingeständnis, Blick zum Ausgang vor dem Aufbruch. | Beliebige Richtungswechsel ohne Bezug zum Satz. |
| `Emote` | Deutlicher, kurzer Impuls. | Schock bei einer Entdeckung, Freude nach einer echten Entlastung. | Dauerhafte Gefühlsuntertitel. |
| `Animate` | Eine konkrete Tätigkeit. | Timburr schlägt einen Balken fest, eine Figur schläft oder greift an. | Kampfanimation als allgemeine Gesprächsgeste. |
| `Pause` | Erwartung oder Gewicht. | Reaktion vor einer Enthüllung, Stille nach einem Verlust. | Gleich lange Pause nach jeder Box. |
| Kamera | Raum, Objekt oder Machtverhältnis. | Neues Bühnenbild etablieren oder einen Reveal isolieren. | Automatischer Schnitt bei jedem Sprecher. |

### Timing

- 6 bis 8 Frames: kleiner Reaktionsbeat.
- 10 bis 16 Frames: Zögern, Blickwechsel oder Gewicht vor einer Antwort.
- 20 Frames und mehr: nur für Ankunft, Abgang oder klaren Übergang.
- In einer Szene mit zehn Boxen reichen meist drei bis fünf markante
  Blocking-Änderungen. Nicht jede Zeile braucht eine Bewegung.

### Technisches Beat-Beispiel

```lua
show_cast('EOTA_STORY_S4', cast, emotions, emotes, nil, {
  [3] = { PauseBefore = 12, Step = { X = -8, Y = 0 } },
  [4] = { Step = { X = -8, Y = -8 } },
  [5] = { Look = 'Left', PauseBefore = 8 },
  [13] = { Step = { X = 0, Y = 8 }, PauseAfter = 10 }
})
```

Die Tabelle beschreibt nur bedeutungstragende Abweichungen. Sprecherfokus,
Porträt und Standard-Emote bleiben Teil des gemeinsamen Ablaufs.

## EOTA-Bühnenbilder

Die Koordinaten sind zentral in `story_scenes.lua` unter `STAGES` definiert.
Sie dürfen nur auf der produktiven Echohafen-Karte angepasst werden.

| Bühne | Funktion | Typische Kapitel |
|---|---|---|
| `threshold` | Prüfung, Auftrag, Aufbruch | S1b, O4, O8, O12 |
| `fire` | Erinnerung, Schutz, persönliches Gespräch | O5, S3 |
| `council` | Warnung, Streit, Enthüllung | O6, S4 |
| `rebuild` | Arbeit, Rückkehr, Gemeinschaft | O9, S6 |
| `archive` | Beleg, Lücke, Recherche | O10 |
| `garden` | Trauer, Fürsorge, leiser Humor | O11 |

Vor dem Aufstellen blendet die Laufzeit kurz aus. Nach der Szene werden
Position, Blickrichtung, Sichtbarkeit und Kollisionszustand aller Beteiligten
wiederhergestellt. Ein Skip führt keine Bühnenbewegung aus. Boss-Szenen
verändern weder Arena noch Teams.

## Beispiel: Information wird Szene

Die alte O4-Fassung ließ Dusknoir zehn Regeln nacheinander erklären. Die neue
Fassung gibt Celebi eine konkrete Gegenfrage:

> **Dusknoir:** Halt. Der Steinbruch war eine Werkstatt, keine Schatzkammer.<br>
> **Celebi:** Also Pfoten weg von Wänden, die nur hübsch funkeln?<br>
> **Dusknoir:** Genau. Nehmt mit, was offen auf eurem Weg liegt. Der Wächter
> achtet darauf.<br>
> **Celebi:** Und wenn hinter uns etwas klopft?<br>
> **Dusknoir:** Dann dreht ihr euch gemeinsam um. Keiner jagt einem Geräusch
> allein nach.

Die Lore bleibt erhalten, aber sie entsteht im Austausch. Celebis Schritt nach
vorn und Dusknoirs abschließender Schritt zum Weg machen Auftrag und Freigabe
sichtbar.

## Abnahmecheckliste

- [ ] Die Szene lässt sich in einem Satz als gegenwärtiger Konflikt oder Wunsch beschreiben.
- [ ] Zwischen Anfang und Ende ändert sich Wissen, Beziehung, Entscheidung oder Stimmung.
- [ ] Mindestens eine Handlung trägt Information, die nicht zusätzlich erklärt werden muss.
- [ ] Keine Figur hält ohne begründete Ausnahme mehr als drei Boxen am Stück.
- [ ] Das Philosophie-Budget ist eingehalten.
- [ ] Jede Bewegung hat ein lesbares Verb: nähern, ausweichen, prüfen, freigeben, arbeiten.
- [ ] Emotes markieren Umschläge, nicht jeden Satz.
- [ ] Die Kamera zeigt alle aktiven Sprecher und springt nicht bei jedem Wechsel.
- [ ] Deutsch und Englisch besitzen dieselben Schlüssel und dieselbe Sprecherfolge.
- [ ] Skip, Replay, Abbruch und Szenenende stellen den Ground-Zustand wieder her.
- [ ] Storyszenen verändern keine Items, EP, Marken, Freischaltungen oder Kampfzustände.

## Arbeitsablauf für neue Kapitel

1. Szene in fünf Beats als Verben notieren, noch ohne Dialog.
2. Eine konkrete Tätigkeit oder ein Objekt festlegen.
3. Sprecherabsichten und Reibung bestimmen.
4. Dialog in den Stimmen der Charakterbibel schreiben.
5. Philosophie-Budget und Drei-Boxen-Regel prüfen.
6. Bühne wählen und nur die bedeutenden Bewegungsbeats notieren.
7. Deutsch und Englisch gemeinsam implementieren.
8. statische Story-Prüfung und Laufzeitharness ausführen.
9. das Kapitel über Xatus Szenenwiederholung im echten Client ansehen.
