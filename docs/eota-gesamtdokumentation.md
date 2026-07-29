# Echoes of the Abyss – Gesamtdokumentation

> **Projekt:** Pokémon Mystery Dungeon: Echoes of the Abyss (EOTA)<br>
> **Format:** eigenständige Quest für Pokémon Mystery Dungeon: Origins (PMDO)<br>
> **Quest-Version:** 0.8.7<br>
> **Speicherschema:** v9<br>
> **Dokumentstand:** 24. Juli 2026<br>
> **Zweck:** gemeinsame Referenz für Geschichte, Welt, Figuren, Gameplay, Inhalte, Technik und weitere Entwicklung

Diese Datei ist die konsolidierte fachliche Referenz des aktuellen Arbeitsstands. Ältere fokussierte Dokumente im `docs`-Ordner enthalten teilweise bewusst historische Abnahme- oder Planungsstände; bei Widersprüchen gelten der aktuelle Quest-Code und seine automatisierten Verträge, gefolgt von dieser Gesamtdokumentation.

## 1. Was EOTA ist

**Echoes of the Abyss** ist eine lineare, auf langfristigen Fortschritt ausgelegte PMD-Kampagne. Der Spieler beginnt mit genau einem von drei Pokémon, baut in dreizehn immer anspruchsvolleren Mystery Dungeons ein dauerhaftes Erkundungsteam auf und hilft gleichzeitig dabei, die verlassene Waldsiedlung **Echohafen** wiederzubeleben.

Das zentrale Versprechen lautet:

- Das Team wächst dauerhaft. Level, Erfahrung, Attacken, Poké, rekrutierte Pokémon und freigeschaltete Dungeons werden nicht nach einer Expedition zurückgesetzt.
- Niederlagen kosten Vorräte, löschen aber nicht den Charakterfortschritt.
- Jeder erstmalig besiegte Wächter öffnet den nächsten Abschnitt des Weges zum Abyss und gewährt eine Ausbaumarke.
- Der Spieler bestimmt selbst, welche Einrichtungen Echohafen zuerst erhält oder verbessert.
- Die Stadt reagiert sichtbar auf den Wiederaufbau: Dienste werden verfügbar und neue Besucher oder Bewohner erscheinen.
- Die Kampagne führt über dreizehn Dungeons von empfohlenem Level 6 bis Level 100.

EOTA ist damit kein Roguelite mit regelmäßigem Komplettreset, sondern eine klassische PMD-Fortschrittskampagne mit einer ausbaubaren Heimatbasis.

## 2. Kanon, spielbarer Stand und geplante Ausarbeitung

Dieses Dokument unterscheidet drei Arten von Aussagen:

| Kennzeichnung | Bedeutung |
|---|---|
| **Spielbar** | Im aktuellen Quest-Stand vorhanden und über die normale Spieloberfläche erreichbar. |
| **Technisch vorhanden** | Als Daten, Speicherlogik oder Runtime-Vertrag implementiert, aber noch nicht vollständig manuell ausbalanciert oder inszeniert. |
| **Offen** | Noch zu testen, auszuschreiben oder für eine Veröffentlichung fertigzustellen. |

Wichtig für die Geschichte: Der spielbare Stand besitzt eine klare Prämisse, ein Intro, eine vollständige Dungeonroute, den Stadtwiederaufbau und einen gespeicherten Kampagnenabschluss. Er besitzt derzeit jedoch **keine dreizehn ausgearbeiteten Storykapitel mit individuellen Zwischensequenzen vor und nach jedem Dungeon**. Die Origins-Storyskripte der importierten Dungeons wurden absichtlich entfernt, damit sie den Spieler nicht in eine fremde Kampagne umleiten. Wo noch keine EOTA-eigene Szene existiert, erfindet dieses Dokument deshalb keinen nachträglichen Kanon.

## 3. Die Welt und ihre Ausgangslage

### 3.1 Echohafen

Hinter dem letzten kartierten Weg teilt sich der Meeresnebel um eine stille Siedlung. Verwitterte Dächer stehen an alten Waldpfaden. Unter den Steinen liegt ein ferner, beinahe lebendiger Puls. Der Ort hieß einst **Echohafen** und diente als Ausgangspunkt für jene, die über die Wege in den Abyss wachten.

Mit der Zeit wurde die Stimme des Abyss stärker. Fast alle Bewohner verließen den Ort. Zurück blieben alte Gebäude, unterbrochene Routen, einzelne Wächter und wenige Pokémon, die an eine Zukunft der Siedlung glauben. Zu Beginn der Kampagne ist Echohafen daher weder eine florierende Stadt noch eine vollständige Ruine: Es ist ein bewohnbarer Kern, der auf einen Neuanfang wartet.

### 3.2 Der Abyss

Der **Abyss** ist das langfristige Ziel der Reise und zugleich die Ursache der Unruhe. Seine Stimme oder Resonanz reicht bis in die Dungeons und gibt Erinnerungen eine körperliche Form. Diese Erscheinungen werden im Intro als **Echos** beschrieben.

Echos sind keine gewöhnlichen Wanderer. Sie reagieren auf Begegnungen und Kämpfe. Je häufiger das Team einer Pokémon-Art in den Dungeons begegnet und sie besiegt, desto stärker wird ihre Resonanz zum Spieler. Diese erzählerische Idee wird mechanisch durch Xatus Rekrutierungssystem abgebildet: besiegte Arten erhalten eine steigende Affinität und antworten mit höherem Gewicht auf einen späteren Resonanzruf.

### 3.3 Die versiegelten Wege

Der Weg zum Abyss ist nicht von Anfang an vollständig offen. Jeder Mystery Dungeon endet an einem Wächter. Erst ein Sieg über diesen Endkampf setzt den folgenden Pfad frei. Die Route ist daher bewusst linear: Der Spieler kann ältere Dungeons erneut besuchen, muss neue Gebiete aber in einer festen Reihenfolge erschließen.

Der letzte Sieg auf dem **Gildenmeister-Pfad** setzt das gespeicherte **Abyss-Siegel** frei und markiert den Abschluss der derzeitigen Kampagnenroute. Eine eigene Schlusssequenz, welche die endgültige Bedeutung dieses Siegels oder das Schicksal des Abyss erzählt, ist im aktuellen Stand noch nicht ausformuliert.

## 4. Einstieg und Rolle des Spielers

### 4.1 Der Beginn

Bei einem neuen Spiel ist die Starterwahl die erste Interaktion und die Frage
nach Ansehen oder Überspringen des Intros die zweite. Beim Ansehen beginnt das
Bild schwarz. Drei textfreie Abyss-Bildtafeln laufen zu ruhiger Musik, danach
findet Celebi das gewählte Pokémon auf einer verborgenen Waldlichtung.
Celebi spricht dort persönlich im Singular und führt es anschließend vom
unteren linken Waldausgang über den sichtbaren Weg nach Echohafen. Der Spieler
folgt dabei mit kurzem Abstand direkt hinter Celebi auf derselben Spur. Die
Stadtbewohner warten am Rückkehrpunkt in der Marktmitte. Dort trägt Plaudagei
das Pokémon als Team ein und
öffnet PMDOs native Teamnamensmaske. Ab dieser Registrierung sprechen Celebi
und die Bewohner das Team im Plural und mit seinem gewählten Namen an. Danach
erklären Celebi, Xatu und Zwirrfinst gemeinsam:

1. Echohafen war einst ein Wachposten an den Wegen zum Abyss.
2. Der Abyss erzeugt Echos aus Erinnerungen.
3. Jeder Dungeon muss durchquert und sein Wächter besiegt werden.
4. Teamfortschritt und Poké bleiben zwischen Expeditionen erhalten.
5. Der erste Sieg in jedem Dungeon gewährt eine Ausbaumarke.
6. Praktibalk organisiert den Wiederaufbau.
7. Kecleon versorgt Expeditionen mit Items.
8. Plaudagei und die Teamtafel verwalten das aktive Team.
9. Xatu kann über den Resonanzruf neue Pokémon erreichen.
10. Bidizas Bergungstrupp mildert Itemverluste nach gescheiterten Expeditionen.

Das Intro kann später bei Xatu erneut angesehen werden. Die Wiederholung zeigt
keine zweite Teamnamensmaske und verändert weder Intro-Flags noch Inventar,
Fortschritt, Freischaltungen oder den Teamnamen.

Celebi ist im heutigen Echohafen bekannt, besitzt das Haus in der Stadtmitte
und stellt es der neuen Gilde als Quartier bereit. Vor der Teamgründung spricht
es mit dem einzelnen Fund, danach stets zur ganzen Gilde. Der spätere Twist
betrifft ausschließlich Celebis getilgte historische
Identität als Frühlingsgast. Zwirrfinsts erster Satz kommt bei verstummter
Musik anonym aus dem Off; danach läuft er sichtbar von rechts in den
Marktkreis. Celebi und der Spieler sehen sich vorher kurz um und bleiben dann
stehen. Eine Schwarzblende stellt
am Ende alle normalen Standorte und die Stadtmusik wieder her.

### 4.2 Starterwahl

Der Spieler wählt genau eines dieser drei Pokémon:

| Pokémon | Typen | Entwicklung | Rolle im Trio |
|---|---|---|---|
| **Paragoni** | Pflanze / Geist | über die reguläre PMDO-Entwicklung zu Trombork | Ungewöhnlicher defensiver und statusorientierter Start; Pflanze hilft unter anderem gegen Boden und Wasser. |
| **Camaub** | Feuer / Boden | regulär ab Level 33 zu Camerupt | Langsamerer, offensiver Start mit starker Feuer- und Bodenabdeckung. |
| **Reißlaus** | Käfer / Wasser | regulär ab Level 30 zu Tectass | Mobiler Wasserstart mit Käferabdeckung und einer deutlich anderen frühen Spielweise. |

Die drei sind bewusst keine klassischen Starter-Pokémon. Ihre Typen bilden kein vollkommen symmetrisches Turnierdreieck, ergänzen einander aber: Wasser bedroht Camaubs Feuer-/Bodentyp, Feuer trifft Paragonis Pflanzentyp, und Pflanze trifft sowohl Wasser als auch Boden. Käfer-, Geist- und Sekundärtypen verhindern dabei, dass sich das Trio wie eine bloße Kopie von Pflanze–Feuer–Wasser anfühlt.

Regeln der Auswahl:

- Das gewählte Pokémon startet auf **Level 5**.
- Es ist zunächst das einzige aktive Teammitglied.
- Die beiden nicht gewählten Pokémon werden nicht automatisch in die Reserve gelegt.
- Es wird kein Spitzname erzwungen.
- Anfangswerte und Attacken stammen aus den regulären PMDO-Pokémondaten; EOTA vergibt keine künstlichen Belohnungsattacken.

### 4.3 Identität des Spielers

EOTA schreibt dem Spieler derzeit keine feste menschliche Vorgeschichte, kein festes Geschlecht und keinen festen Teamnamen vor. Den Teamnamen wählt der Spieler selbst bei Plaudageis Registrierung. Der Spieler ist ein Reisender beziehungsweise neuer Erkundender, dessen Entscheidungen für Echohafen wichtig werden. Die Beziehung zur Stadt entsteht durch Handlungen: Expeditionen, Rekrutierung, Bauentscheidungen und die Zusammensetzung des Teams.

## 5. Der erzählerische Kampagnenbogen

### 5.1 Akt I – Ein einzelnes Echo

Der Spieler erreicht eine beinahe verstummte Siedlung und entscheidet sich für eine von drei wartenden Resonanzen. Das erste Ziel ist der **Brombeerwald**. Der Beginn ist absichtlich klein: ein Level-5-Pokémon, wenige Vorräte, ein einfacher Laden und Xatus grundlegender Resonanzruf.

Der erste Wächter ist eine einzelne Vespiquen auf Level 7. Die regulären Gegner wurden auf Level 4 bis 7 gedrosselt und die ursprünglichen drei Combee-Begleiter der Origins-Arena wurden entfernt, damit der erste Dungeon für ein frisches Soloteam auf Level 5 fair bleibt. Mit diesem Sieg beweist der Spieler, dass Echohafens Pfade wieder geöffnet werden können.

### 5.2 Akt II – Eine Stadt antwortet

Mit jedem weiteren Sieg wachsen zwei Dinge parallel:

- Das Team sammelt Level, Erfahrung, Attacken, Geld und Gefährten.
- Echohafen erhält durch Ausbaumarken neue Funktionen.

Der Wiederaufbau ist nicht nur eine Einkaufsliste. Jede abgeschlossene Baumaßnahme zählt als Entwicklungspunkt. Bei bestimmten Schwellen kommen neue Pokémon in die Stadt. Dadurch wird der Platz mit der Zeit belebter und zeigt, dass sichere Wege und funktionierende Einrichtungen Vertrauen schaffen.

### 5.3 Akt III – Die lange Route

Ab Level 50 wird die Reise deutlich länger. Für Level 60 bis 100 verwendet EOTA fünf veröffentlichte und vollständig bevölkerte Origins-Dungeons, deren reguläre Gegnerlevel deterministisch an die neuen Kampagnenbänder angepasst wurden. Die Alternative wären unveröffentlichte, weitgehend leere Testgebiete gewesen. EOTA bewahrt deshalb Karten, Pokémon-Arten, Attacken, Items, Fallen, Musik und Layouts der ausgewählten veröffentlichten Gebiete und verändert nur die für eine persistente Kampagne notwendigen Regeln.

Der erzählerische Sinn dieser langen Route ist der Übergang vom Wiederaufbau zur Bewährung: Echohafen kann wieder bestehen, doch das Team muss zeigen, ob es auch die entferntesten und gefährlichsten Wege erreicht.

### 5.4 Akt IV – Der Gildenmeister-Pfad

Der **Gildenmeister-Pfad** ist das dreizehnte und einzige finale Gebiet. Sein Endkampf markiert die gespeicherte Vollendung der Kampagne und schaltet das Abyss-Siegel frei. Der **Pass des Champions** ist ausdrücklich noch nicht das Finale; er öffnet erst den Weg zum Tückischen Gebirge.

Der technische Abschluss ist spielbar. Noch offen ist eine EOTA-eigene Schlussinszenierung, die beantwortet, was das Abyss-Siegel bewirkt, wie Echohafen auf den endgültigen Sieg reagiert und ob danach ein Epilog oder Postgame folgt.

## 6. Die vollständige Dungeonroute

Die Route umfasst **13 Dungeons mit insgesamt 910 Hauptebenen**, einschließlich ihrer terminalen Bossarenen. Die Tiefe steigt pro Story-Dungeon in festen Zehnerschritten; die Generatorvorlagen werden kompakt über Ebenenbereiche wiederverwendet.

| Nr. | Deutscher Name | Interne ID | Empfohlenes Level | Hauptebenen | Terminale Bossarena | Herkunft |
|---:|---|---|---:|---:|---|---|
| 1 | Brombeerwald | `eota_bramble_woods` | 6 | 10 | `boss_beehive`; EOTA-Variante mit einer Vespiquen auf Level 7 | veröffentlichter Origins-Dungeon, für den Soloeinstieg auf Level 5 gedrosselt |
| 2 | Grat der Bruchlinie | `eota_faultline_ridge` | 15 | 20 | `boss_lycanroc` | veröffentlichter Origins-Dungeon |
| 3 | Ausflugsklippen | `eota_flyaway_cliffs` | 20 | 30 | `boss_skarmbliss` | veröffentlichter Origins-Dungeon |
| 4 | Kupfersteinbruch | `eota_copper_quarry` | 25 | 40 | `boss_fossil_sinnoh` | veröffentlichter Origins-Dungeon |
| 5 | Donnerschlag-Übergang | `eota_thunderstruck_pass` | 30 | 50 | `boss_plus_minus_2` | veröffentlichter Origins-Dungeon |
| 6 | Verdeckter Grat | `eota_veiled_ridge` | 35 | 60 | `boss_eclipse` | veröffentlichter Origins-Dungeon |
| 7 | Eingeschneiter Pfad | `eota_snowbound_path` | 40 | 70 | `boss_eeveelution_2` | veröffentlichter Origins-Dungeon |
| 8 | Pass des Champions | `eota_champions_road` | 50 | 80 | `boss_dragon_2` | veröffentlichter Origins-Dungeon |
| 9 | Tückisches Gebirge | `eota_treacherous_mountain` | 60 | 90 | `boss_trapper` | veröffentlichter Dungeon, Gegnerlevel auf 50–60 angepasst |
| 10 | Reliktenturm | `eota_relic_tower` | 70 | 100 | `boss_celestial` | veröffentlichter Dungeon, Gegnerlevel auf 60–70 angepasst |
| 11 | Mondheller Innenhof | `eota_moonlit_courtyard` | 80 | 110 | `boss_pink_wall` | veröffentlichter Dungeon, Gegnerlevel auf 70–80 angepasst |
| 12 | Geheimer Garten | `eota_secret_garden` | 90 | 120 | `boss_cattle_pair` | veröffentlichter Dungeon, Gegnerlevel auf 80–90 angepasst |
| 13 | Gildenmeister-Pfad | `eota_guildmaster_trail` | 100 | 130 | `boss_dragon_1` | veröffentlichter Dungeon, Gegnerlevel auf 90–100 angepasst; Finale |

Das Level des jeweiligen Story-Bosses ist zugleich das Level-Cap der aktiven
Gruppe. Pokémon am Cap erhalten pro besiegtem Gegner genau einen EP; aktive
Mitglieder unterhalb des Caps und Pokémon im Lager erhalten weiterhin ihre
normalen EP. Seltene exklusive Items zur Erhöhung der Attacken-AP erscheinen
nur tief in den durch Noctuh freigeschalteten Sonderdungeons.

Für alle dreizehn Routen gilt:

- Es gibt Erfahrungspunkte; versehentliche Null-EXP-Einstellungen wurden normalisiert.
- Team, Inventar und Geld werden nicht beim Betreten auf einen besonderen Challenge-Stand zurückgesetzt.
- Nur der Abschluss des Hauptsegments zählt als Kampagnensieg.
- Nebensegmente dürfen keine Expedition versehentlich als beendet markieren.
- Origins-eigene Storyschritte wurden entfernt.
- Der nächste Dungeon wird ausschließlich durch einen Bossabschluss freigeschaltet.
- Eine Ausbaumarke gibt es nur beim ersten Abschluss des jeweiligen Dungeons.

## 7. Zentrale Gameplay-Schleife

Eine normale Spielsitzung folgt diesem Ablauf:

1. **In Echohafen vorbereiten:** Team zusammenstellen, Geld verwalten, Items lagern, einkaufen, Attacken anpassen oder weitere Dienste nutzen.
2. **Ziel wählen:** Am Expeditionsbrett oder an einem der drei Waldwege einen freigeschalteten Dungeon wählen.
3. **Expedition starten:** Das Spiel legt eine Sicherung des Hauptspielstands an, erzeugt einen kompakten Expeditionsdatensatz und betritt den Dungeon mit persistentem Fortschritt.
4. **Dungeon erkunden:** Gegner besiegen, Erfahrung sammeln, Items finden und Etagen abschließen.
5. **Wächter bezwingen oder scheitern:** Sieg, Niederlage und Aufgeben führen zu unterschiedlichen Itemfolgen, behalten aber den Charakterfortschritt.
6. **Nach Echohafen zurückkehren:** Zinsen, Gartenfortschritt, Bergung, Kampagnensieg und genau ein ältester Bauauftrag werden sicher verrechnet.
7. **Stadtentwicklung ansehen:** Ein fertiggestellter Bau wird enthüllt und bestätigt, bevor eine weitere Expedition beginnt.
8. **Neu planen:** Ausbaumarke investieren, Team verändern, neuen Rekruten ausrüsten oder den nächsten Dungeon angehen.

## 8. Expeditionen, Persistenz und Niederlagen

### 8.1 Was immer erhalten bleibt

EOTA verwendet `DungeonStakes.Progress`. Nach Sieg, Niederlage oder freiwilligem Aufgeben bleiben erhalten:

- Level,
- Erfahrung,
- gelernte und vergessene Attacken,
- Poké im Geldbeutel,
- rekrutierte Pokémon,
- Team- und Reservefortschritt,
- Kampagnen- und Stadtfortschritt.

### 8.2 Items nach einem Sieg

Nach einem Sieg behält das Team alle mitgebrachten und gefundenen Items. Erst ein Bossabschluss öffnet den nächsten Dungeon. Ein wiederholter Sieg kann weiterhin für Erfahrung, Poké und Beute genutzt werden, vergibt aber keine zweite Ausbaumarke.

### 8.3 Items nach Niederlage oder Aufgeben

Nach einer Niederlage oder dem Aufgeben greift Bidizas Bergungstrupp ein. Ab Ausbaustufe 2 rettet er zuerst vom Spieler geschützte Item-Arten. Die übrigen verlierbaren Inventar- und Ausrüstungsplätze sortiert er deterministisch nach Verkaufswert. Bei gleichem Verkaufswert haben seltenere Gegenstände Vorrang, danach getragene Gegenstände und schließlich die stabile Itemkennung. Die Reihenfolge im Beutel oder ein Zufallswert beeinflussen die Auswahl nicht.

| Interne Ausbaustufe | Gerettete verlierbare Itemplätze |
|---:|---:|
| 0 | 2 |
| 1 | 4 |
| 2 | 8 |
| 3 | 16 |
| 4 | unbegrenzt |

Dabei zählt ein Stapel Wurfitems als ein Inventarplatz. Schlüsselitems und andere nicht abwerfbare Items verbrauchen keinen Bergungsplatz und werden nie entfernt.

Eine gescheiterte Expedition:

- öffnet keinen neuen Dungeon,
- gibt keine Ausbaumarke,
- kann aber einen bereits bezahlten Bauauftrag fertigstellen,
- kann Gartenfortschritt und Bankzinsen erzeugen, sofern mindestens eine reguläre Etage abgeschlossen wurde.

### 8.4 Bankzinsen

Die Zinsen werden anhand des Bankguthabens **zu Beginn** der Expedition berechnet. Mindestens eine reguläre Etage muss abgeschlossen worden sein.

| Bankstufe | Zins | Höchstbetrag pro Expedition | Zusatzfunktion |
|---:|---:|---:|---|
| 0 | 0 % | 0 | Bank nicht gebaut |
| 1 | 0 % | 0 | Ein- und Auszahlungen |
| 2 | 1 % | 250 Poké | begrenzte Zinsen |
| 3 | 2 % | 750 Poké | Praktibalk darf nach dem Geldbeutel auch auf Bankguthaben zugreifen |
| 4 | 3 % | 2.000 Poké | höchste Zinsstufe |

## 9. Teamverwaltung

### 9.1 Aktives Team

Das aktive Expeditionsteam besteht aus **einem bis vier Pokémon**. Plaudagei verwaltet den Außenstand. Im begehbaren Teamhaus steht zusätzlich eine Teamtafel. Beide greifen auf PMDOs dauerhafte Team- und Reserveverwaltung zu.

Der Spieler kann:

- aktive Mitglieder aus der Reserve wählen,
- die Teamgröße zwischen eins und vier festlegen,
- den Anführer bestimmen,
- die Reihenfolge anpassen,
- Zusammenfassungen ansehen,
- Spitznamen verwalten.

Reserve-Pokémon bleiben echte persistente Teammitglieder. EOTA legt keine zweite, konkurrierende Liste an.

### 9.2 Level neuer Rekruten

Neue Pokémon aus Xatus Resonanzruf beginnen zehn Level unter der Empfehlung des nächsten Dungeons, jedoch nie unter Level 5 und nie über Level 50. Die tatsächlich verwendete Regel lautet:

```text
clamp(5, 50, nächstes empfohlenes Level - 10)
```

Der Wert liegt also nie unter 5 und nie über 50. Ein neuer Rekrut wird nicht automatisch mit einem Spitznamen versehen.

## 10. Xatus Resonanzruf

### 10.1 Erzählung und Funktion

Xatu richtet seinen Fokus auf die Echos, denen das Team auf seinen Reisen begegnet. Gegen Poké antwortet ein Pokémon aus dem aktuell verfügbaren Katalog. Ein neuer Ruf fügt das Pokémon dauerhaft zur Reserve hinzu.

### 10.2 Katalog und Freischaltung

Der Katalog enthält **906 sortierte Pokémon-Arten** aus dem festgelegten
PMDO-Datenstand. Celebi bleibt als reservierter Struktureintrag erhalten und
ist nicht ziehbar. Alle Ziehungen und Quoten arbeiten deshalb mit höchstens
**905 rekrutierbaren Arten**.

| Kampagnenstand | Verfügbarkeitsstufe | Grundpool |
|---|---:|---:|
| vor dem ersten abgeschlossenen Dungeon | 0 | 223 Arten |
| nach mindestens einem abgeschlossenen Dungeon | 1 | 374 Arten |
| nach mindestens drei abgeschlossenen Dungeons | 2 | 906 Einträge, davon 905 rekrutierbar |

Xatus Einrichtungsstufe erweitert den innerhalb dieser Kampagnenfreigabe nutzbaren Pool. Auf Stufe 3 wird außerdem ein Fünferruf freigeschaltet.

### 10.3 Preis

Der erste Ruf kostet 500 Poké. Jeder weitere Ruf kostet dauerhaft 25 Poké mehr:

```text
Preis = 500 + 25 × Anzahl aller bisherigen Rufe
```

Ein Fünferruf bezahlt exakt die fünf aufeinanderfolgenden Einzelpreise. Es gibt keinen versteckten Mengenrabatt.

### 10.4 Seltenheit

| Seltenheit | Grundgewicht | Erstattung bei Duplikat |
|---|---:|---:|
| gewöhnlich | 60 | 25 % |
| ungewöhnlich | 25 | 35 % |
| selten | 10 | 50 % |
| episch | 4 | 75 % |
| mythisch | 1 | 100 % |

Erstattungen werden auf Schritte von 25 Poké abgerundet, betragen aber mindestens 25 Poké.

### 10.5 Affinität und Garantien

Zuerst wird die Seltenheitsstufe gezogen. Erst danach erhöht jede besiegte
Pokémon-Art ihre Resonanz innerhalb dieser Stufe bis zu einem begrenzten Bonus:

```text
1 + min(Besiegte Exemplare, 20)
```

Dadurch beeinflusst die Spielreise, welche Arten innerhalb einer Seltenheit
häufiger antworten, aber nicht die Seltenheitsquote selbst.

Nach drei aufeinanderfolgenden Duplikaten greift beim vierten kompatiblen Ruf
ein noch nicht besessenes Pokémon. Jeder Fünferruf enthält mindestens ein
seltenes oder höheres Ergebnis. Der 25. geeignete Ruf ohne episch oder höher
wird episch oder höher; der 100. geeignete Ruf ohne mythisch wird mythisch.
Ein Ergebnis kann mehrere Garantien gleichzeitig erfüllen. Solange die
Zielstufe kampagnenbedingt noch nicht im Pool liegt, pausiert ihr Zähler.

### 10.6 Sichere Enthüllung

Das Ergebnis wird vor seiner Animation vollständig gespeichert. Bei einem Absturz oder Neustart wird genau dieselbe ausstehende Enthüllung fortgesetzt; das Ergebnis wird nicht neu gewürfelt. Das gilt auch für alle fünf Ergebnisse eines Fünferrufs.

## 11. Echohafen als spielbare Basis

### 11.1 Aktuelle Karte

Die Produktionskarte wurde im Ground Editor manuell gestaltet und anschließend validiert importiert. Ihr technischer Rahmen lautet:

- 46 × 32 Gameplay-Felder,
- 138 × 96 Kollisionszellen,
- 1.104 × 768 Pixel,
- 93 Dekorationen,
- 27 GroundObjects,
- 29 Charaktere,
- 3 Marker,
- 19 interaktive Aktionsobjekte,
- 3 berührbare Gebietsausgänge.

Die tropischen Blumen verwenden eine verlangsamte Animationszeit von 7. Die Karte besitzt versiegelte Außenränder, erreichbare Interaktionspositionen und drei funktionale Zugänge zur Expeditionsauswahl.

Wichtig ist die Trennung von Aussehen und Verhalten: Betreiber-Pokémon tragen keine eigenen Service-Callbacks. Der sichtbare Tresen, Tisch, Gegenstand, die Tür oder die Tafel besitzt die Interaktion. Dadurch kann der Spieler die NPCs im Editor versetzen, ohne versehentlich die Funktion des Dienstes mitzubewegen oder zu duplizieren.

### 11.2 Begehbares Teamhaus

Celebis Teamhaus in der Stadtmitte ist begehbar. Celebi besitzt das Haus und
stellt es der neuen Gilde als Quartier zur Verfügung. Im Inneren befindet sich
die Teamtafel zur Verwaltung von Reserve und aktivem Expeditionsteam.
Plaudagei steht außerhalb am zugehörigen Teamstand und ist nicht mehr
fälschlich an die Haustür gebunden.

### 11.3 Pelipper-Station

Auch die Pelipper-Station ist begehbar. Zwei Pelipper arbeiten dort an alten Routenbüchern und Postsäcken. Die Station ist derzeit **atmosphärischer Weltbau**:

- Sie bietet noch keine Netzwerkrettung.
- Sie verwaltet keine Wunderpost.
- Sie startet keine Fernmissionen.
- Ihre Dialoge erklären, dass die äußeren Routen noch nicht sicher genug für den regulären Fernpostdienst sind.

Damit ist das Gebäude sinnvoll in der Welt verankert, ohne ein nicht implementiertes Online- oder Rettungssystem vorzutäuschen.

### 11.4 Expeditionszugänge

Das Expeditionsmenü ist erreichbar über:

- das Missions- beziehungsweise Expeditionsbrett,
- den westlichen Waldweg,
- den nördlichen Waldweg,
- den östlichen Waldweg.

Alle Zugänge zeigen dieselben aktuell freigeschalteten Dungeons und deren empfohlenes Level.

## 12. Wiederaufbau und Ausbaumarken

### 12.1 Ausbaumarken

Jeder erste Bossabschluss vergibt genau eine Ausbaumarke. Bereits belohnte Dungeons werden gespeichert und können nicht für weitere Marken wiederholt werden.

Zusätzliche Marken verkauft Praktibalk nach einer festen Preisstaffel:

| Kaufnummer | Preis pro Marke |
|---:|---:|
| 1 | 5.000 Poké |
| 2–3 | 10.000 Poké |
| 4–5 | 20.000 Poké |
| 6–8 | 50.000 Poké |
| 9–13 | 100.000 Poké |
| ab 14 | 250.000 Poké |

Jede Einrichtungsausbaustufe kostet exakt **eine** Ausbaumarke. Vor Bankstufe 3 kann Praktibalk nur Geld aus dem Geldbeutel verwenden. Ab Bankstufe 3 wird zuerst der Geldbeutel und danach bei Bedarf das Bankguthaben belastet.

### 12.2 Bauwarteschlange

Der Spieler kann mehrere zukünftige Ausbauten bestellen, solange genügend Marken vorhanden sind. Die Reihenfolge wird gespeichert.

- Jeder Auftrag kennt Einrichtung, Ausgangsstufe und Zielstufe.
- Bereits geplante Stufen werden im Menü als projizierter Stand angezeigt.
- Nach jeder beendeten Expedition wird höchstens der älteste Auftrag fertiggestellt.
- Sieg, Niederlage und Aufgeben können einen Auftrag abschließen.
- Ein abgeschlossener Bau wird zunächst als Enthüllung gespeichert.
- Vor der nächsten Expedition muss der Spieler diese Fertigstellung sehen und bestätigen.
- Jeder fertiggestellte Ausbau erhöht die Stadtentwicklung um einen Punkt.

Einrichtungen im östlichen Ausbaugebiet – Noctowl, Klefki, Kirlia, Croagunk, Combee, Porygon2 und Makuhita – können erst ab drei abgeschlossenen Stadtbauten bestellt werden.

### 12.3 Praktibalks Ausbaumenü

Das aktuelle Menü zeigt 14 von Praktibalk verwaltete Einrichtungen auf zwei Seiten mit je sieben Zeilen. Links und rechts wechseln die Auswahlliste. Rechts befindet sich ein eigenes Informationsfenster mit:

- Name,
- aktueller und maximaler Stufe,
- bereits geplanten Stufen,
- Beschreibung,
- verfügbarem Markenbestand,
- nächstem Preis oder Sperrgrund.

Die Menütaste – abhängig von der Tastenbelegung typischerweise X oder Y – wechselt zwischen der allgemeinen Beschreibung und einer zweiten Seite mit allen Ausbaustufen. Praktibalks Porträt wird separat angezeigt. Bidizas Bergungsstufen werden direkt bei Bidiza ausgebaut und erscheinen deshalb nicht in Praktibalks 14 Einträgen.

## 13. Alle Einrichtungen

### 13.1 Übersicht

| Einrichtung | Betreiber | Stufen | Hauptfunktion |
|---|---|---:|---|
| Kramladen | Kecleon | 3 | Items kaufen, verkaufen und Sortiment erneuern |
| Resonanzfokus | Xatu | 3 | neue Pokémon rekrutieren |
| Lager | Kangama | 4 | Items zwischen Expeditionen schützen |
| Bank | Zwirrlicht | 4 | Poké lagern und später Zinsen erhalten |
| Attackentraining | Elevoltek | 1 | reguläre Attacken erinnern und vergessen |
| EP Verbindung | Ohrdoch | 3 | Reserve erhält 20/50/100 Prozent Kampf EP |
| Café | Pandir | 1 | gewöhnliches Essen in gewöhnliche Erfahrung umwandeln |
| Rettungsbüro | Noctuh | 2 | Stufe 1: Auftragsbrett; Stufe 2: zusätzlich Expeditionsarchiv |
| Schatzschlosserei | Clavion | 1 | verschlossene Boxen begutachten und öffnen |
| Leuchtquell-Altar | Kirlia | 1 | reguläre Entwicklungen durchführen |
| Tauschwerkstatt | Glibunkel | 3 | Materialrezepte und legale exklusive Items tauschen |
| Beerengarten | Wadribie | 3 | durch abgeschlossene Etagen Ernten erzeugen |
| Fähigkeitslabor | Porygon2 | 1 | legale Fähigkeit der aktuellen Form ändern |
| Aufhol-Dojo | Makuhita | 3 | schwächere Mitglieder bis zum stärksten Teamlevel trainieren |
| Bergungstrupp | Bidiza | 4 Ausbauten über Grundstufe | wertvolle Itemplätze nach Fehlschlägen retten |

### 13.2 Kecleons Kramladen

Kecleon verkauft ein zufällig zusammengestelltes Expeditionssortiment.

| Stufe | Angebote | Pool |
|---:|---:|---|
| 1 | 4 | grundlegende Beeren, Äpfel, Samen, Kräuter und Wurfitems |
| 2 | 6 | erweiterte Auswahl, unter anderem stärkere Nahrung und Belebersamen |
| 3 | 8 | größte Auswahl, einschließlich wertvollerer Orbs und Spezialitems |

Das Sortiment kann gegen Poké neu gewürfelt werden:

```text
Aktualisierungspreis = 100 + 100 × bisherige Aktualisierungen seit Expeditionsstart
```

Der Zähler wird beim Start der nächsten Expedition auf null gesetzt. Kaufen und Verkaufen verwenden normale PMDO-Items und Poké.

### 13.3 Xatus Resonanzfokus

| Stufe | Wirkung |
|---:|---|
| 1 | Basisrekrutierung |
| 2 | größerer Kandidatenpool |
| 3 | größter Pool und Fünferruf |

Details stehen in Abschnitt 10.

### 13.4 Kangamas Lager

| Stufe | Kapazität |
|---:|---:|
| 1 | 64 Itemplätze |
| 2 | 128 Itemplätze |
| 3 | 256 Itemplätze |
| 4 | unbegrenzt |

Das Lager kann getragene, ausgerüstete und eingelagerte Items über PMDOs normale Menüs bewegen. Stufe 0 bedeutet, dass der Dienst noch nicht gebaut ist.

### 13.5 Zwirrlichts Bank

Die Bank verwendet PMDOs normales Ein- und Auszahlungsmenü. Ihre Zins- und Bauzugriffsregeln stehen in Abschnitt 8.4.

### 13.6 Elevolteks Attackentraining

Elevoltek bietet ausschließlich reguläre PMDO-Funktionen:

- eine legal erinnerbare Attacke lernen,
- eine vorhandene Attacke vergessen,
- bei vier belegten Plätzen eine Attacke ersetzen.

Es gibt keine EOTA-exklusiven Belohnungsattacken, keine Reliktattacken und keinen separaten Fähigkeitsbaum.

### 13.7 Ohrdochs EP Verbindung

Ohrdochs drei Ausbaustufen geben allen Reservemitgliedern in Kampagnendungeons
20, 50 beziehungsweise 100 Prozent der regulär erkämpften Erfahrung. Jede
Stufe kostet wie jeder andere Ausbau genau eine Ausbaumarke. Das frühere
bezahlte Aufholtraining wurde vollständig ersetzt.

### 13.8 Pandirs Café

Pandir wandelt gewöhnliche Nahrung in gewöhnliche Erfahrung für ein gewähltes Teammitglied um:

| Verbrauchtes Item | Erfahrung |
|---|---:|
| Apfel | 200 |
| Großer Apfel | 400 |
| Banane | 800 |
| Tsitrubeere | 300 |

Das Café verleiht keine geheimen Buffs und verwendet keine besonderen Roguelite-Effekte.

### 13.9 Noctuhs Rettungsbüro und Expeditionsarchiv

Noctuhs erste Stufe ist von Anfang an für eine Ausbaumarke bestellbar. Das
physische Brett öffnet direkt die angebotenen Rettungsjobs. Noctuh ist
unabhängig davon ansprechbar und öffnet sein eigenes Menü; dessen erster Punkt
„Missionen“ führt zum gleichen Brett. Angenommene und erledigte Jobs wechseln
in die „Auftragsliste“ direkt hinter „Team“ im Startmenü.
Normale Aufträge liegen nur in den letzten drei freigeschalteten Dungeons und
nie im neuesten Story-Dungeon. Katastrophennotrufe führen tief in Sonder- und
Challenge-Dungeons und zahlen entsprechend seltene Belohnungen. Volle
Belohnungen werden bei jeder Rückkehr nach Echohaven automatisch ausgezahlt,
auch nach Niederlage oder Aufgabe. Die Verlustabwicklung geschieht davor.
Belohnungen wandern zuerst ins Inventar, dann zu Kangama und werden erst bei
vollem Lager automatisch verkauft. Auszahlung, Jobentfernung und ein
persistenter Bericht werden gemeinsam gespeichert, bevor die Anzeige beginnt.
Die Anzeige ist in den Spieleinstellungen zwischen „Original“ und „Kompakt“
umschaltbar. Abgeschlossene Aufträge erhöhen den Rettungsrang.

Die zweite Stufe ergänzt das Archiv. Es listet die bekannten Kampagnenrouten.
Für jedes Gebiet zeigt es:

- Namen,
- empfohlenes Level,
- offen oder abgeschlossen,
- ob die einmalige Ausbaumarke bereits geborgen wurde.

Noctuh erfindet keine unbekannten Informationen und ersetzt nicht die eigentliche Zielauswahl.

### 13.10 Clavions Schatzschlosserei

Clavion öffnet vorhandene verschlossene PMDO-Schatzboxen über den nativen Begutachtungsablauf. Der Preis beträgt **150 Poké pro Box**. Inhalt und Zufall stammen aus dem normalen PMDO-System; EOTA verspricht kein Neuwürfeln durch Laden.

### 13.11 Kirlias Leuchtquell-Altar

Kirlia zeigt ausschließlich Entwicklungszweige, deren normale Voraussetzungen das ausgewählte Pokémon erfüllt. Formen, Level, Items und andere Anforderungen werden nicht umgangen. Die Entwicklung bleibt eine freiwillige Entscheidung des Spielers.

### 13.12 Glibunkels Tauschwerkstatt

Die Werkstatt kombiniert feste Materialrezepte mit PMDOs legalem Katalog exklusiver Items.

Feste Rezepte:

| Werkstattstufe | Ergebnis | Benötigte Items |
|---:|---|---|
| 1 | Tsitrubeere | Sinelbeere + Jonagobeere |
| 1 | Großer Apfel | Apfel + Sinelbeere |
| 2 | Riesiger Apfel | Großer Apfel + Tsitrubeere |
| 2 | Große Banane | Banane + Prunusbeere |

Exklusive Items werden nur angeboten, wenn sie im nativen PMDO-Tauschkatalog legal sind. Stufe 1 bis 3 erlaubt jeweils entsprechende Seltenheiten. Die Poképreise für diese exklusiven Ergebnisse betragen 1.000, 5.000 oder 25.000 Poké. Gewöhnliche Rezepte benötigen nur ihre angezeigten Materialien. Das fertige Item geht direkt ins Lager.

### 13.13 Wadribies Beerengarten

Abgeschlossene reguläre Dungeonetagen treiben den Garten voran.

| Stufe | Etagen pro Ernte | Maximale fertige Ernten | Mögliche Erzeugnisse |
|---:|---:|---:|---|
| 1 | 8 | 1 | Sinel-, Jonago- oder Pirsifbeere |
| 2 | 6 | 2 | zusätzlich Prunus-, Tsitru-, Maron- und Fragiabeere |
| 3 | 4 | 3 | zusätzlich Lydzi-, Tahaybeere und Nektar |

Ist der Garten voll, bleibt überschüssiger Etagenfortschritt gespeichert, bis Platz geschaffen wurde. Abgeholte Ernten werden sicher ins Lager gelegt.

### 13.14 Porygon2s Fähigkeitslabor

Für **7.500 Poké** kann Porygon2 den ersten Fähigkeitsslot eines Pokémon auf eine andere, für dessen aktuelle Form legal hinterlegte Fähigkeit umstellen.

Es kann nicht:

- eine fremde oder illegale Fähigkeit vergeben,
- die Form des Pokémon ändern,
- eine nicht in den Pokémondaten vorhandene EOTA-Fähigkeit erzeugen.

### 13.15 Makuhitas Aufhol-Dojo

Makuhita kann ein schwächeres Reservemitglied bis zum Level des stärksten vorhandenen Teammitglieds trainieren, begrenzt durch die Dojostufe:

| Dojostufe | Höchstes Ziellevel |
|---:|---:|
| 1 | 30 |
| 2 | 60 |
| 3 | 100 |

Für jedes einzelne gewonnene Level wird zuerst ein Levelpreis berechnet:

```text
Level² × Faktor, kaufmännisch auf 50 Poké gerundet
```

Bis einschließlich Level 31 beträgt der Faktor 2. Von Level 31 bis 60 steigt
er linear von 2 auf 8, von Level 61 bis 100 linear von 8 auf 12. Der
Gesamtpreis ist die Summe der einzeln gerundeten Levelpreise; beispielsweise
kosten Level 20 bis 30 insgesamt 13.150 Poké. Der Spieler wählt +1, +5, +10
oder das erreichbare Maximum und sieht Ziellevel, Gesamtpreis und aktuelles
Guthaben vor der Bestätigung. Normale Statussteigerungen und
Level-up-Attacken werden verarbeitet. Das System bleibt im Late Game ein
deutlicher Geldsink und unterscheidet sich von Ohrdoch: Ohrdoch teilt passiv
Kampferfahrung mit der Reserve; Makuhita trainiert ein gewähltes Mitglied
aktiv in Richtung des stärksten Teamlevels.

### 13.16 Bidizas Bergungstrupp

Bidiza ist vom Beginn an sichtbar. Der Dienst erklärt die Folgen einer Niederlage, lässt seine eigene Bergungskapazität direkt ausbauen und erlaubt ab Ausbaustufe 2 das Markieren geschützter Item-Arten. Das interne Speicherfeld heißt aus Kompatibilitätsgründen weiterhin `Bibarel`, obwohl der sichtbare Betreiber Bidiza ist.

## 14. Stadtbevölkerung und Umgebungsdialoge

Jeder fertiggestellte Bau erhöht `TownDevelopmentPoints` um eins. Bei vier Schwellen erscheinen jeweils drei weitere, rein atmosphärische Pokémon. Sie besitzen keine Servicefunktion und keine eigenen Speicherfelder.

### 14.1 Ab 2 Entwicklungspunkten – Besucher am Lagerfeuer

- **Wiesor** sitzt am Feuer und fragt den Spieler, was ihn nach einer langen Expedition dorthin zieht: Geschichten, Wärme oder Ruhe. Jede Antwort führt nur zu einer passenden Unterhaltung und verändert keine Werte.
- **Rattfratz** hat sich den wärmsten Stuhl genommen und hört den anderen zu.
- **Zigzachs** sammelt begeistert trockenes Holz und muss daran erinnert werden, etwas für den nächsten Tag übrigzulassen.

### 14.2 Ab 5 Entwicklungspunkten – Baugruppe

- **Machollo** vermisst den Weg, bevor neue Lasten bewegt werden.
- **Kleinstein** prüft Kanten und Fundamente.
- **Digda** untersucht, wo der Boden fest oder hohl ist.

Ihre Dialoge zeigen, dass der Wiederaufbau nicht allein von Praktibalk abhängt, sondern immer mehr Helfer anzieht.

### 14.3 Ab 9 Entwicklungspunkten – Gartengruppe

- **Knospi** sitzt bewusst etwas abseits und genießt einen ruhigen Platz.
- **Blubella** teilt mit Sonnflora einen sonnigen Tisch.
- **Sonnflora** vergleicht mit Blubella die hellsten Stellen und neuen Blüten.

Die Figuren sind räumlich nicht als untrennbare Gruppe behandelt: Knospi darf allein stehen, während Blubella und Sonnflora ihre gemeinsame Situation erwähnen.

### 14.4 Ab 14 Entwicklungspunkten – neue Bewohner

- **Marill** hält bei den Blumen für eine farbenfrohe Pause an.
- **Eneco** beobachtet, welche Vorbeigehenden an einem Weg langsamer werden.
- **Togetic** betrachtet ein Wegeschild und stellt sich vor, einer der Pfeile könne ein Abenteuer auswählen.

Diese Dialoge beziehen die konkrete Platzierung auf der Karte ein. NPCs am Feuer reden über das Feuer, Pokémon an Blumen über den Garten und Togetic über das Schild, vor dem es steht.

## 15. Hauptfiguren und Schreibstimmen

### Xatu – Seher und geduldiger Führer

Xatu ist ruhig, aufmerksam und leicht unheimlich, aber nicht absichtlich rätselhaft. Es erklärt Resonanz, Wege und Folgen klar. Bilder von Echos, Fäden und stillem Wasser passen zu seiner Stimme. Xatu behandelt den Spieler als jemanden, dessen Entscheidungen Gewicht haben.

### Kecleon – fröhlicher, fairer Händler

Kecleon ist lebhaft und stolz auf sein Geschäft. Preise, Sortiment und Aktualisierungskosten werden deutlich genannt. Es begrüßt einen zurückkehrenden Erkundenden als geschätzten Kunden und macht aus einer Niederlage keinen Vorwurf.

### Praktibalk – praktisches Herz des Wiederaufbaus

Praktibalk ist direkt, arbeitsam und optimistisch. Es benennt Material, Preis, Warteschlange und Ergebnis klar. Der Spieler ist sein Baupartner; Praktibalk beansprucht den Wiederaufbau nicht allein für sich.

### Plaudagei – genauer Teamregistrar

Plaudagei ist musikalisch, gesprächig und stolz auf eine sauber geführte Aufstellung. Es behandelt Reservemitglieder als echte Teamgefährten und nicht als austauschbare Menüpunkte.

### Zwirrlicht – stiller Bankverwalter

Zwirrlicht spricht knapp und genau über Einzahlungen und Abhebungen. Vertrauen entsteht durch Zuverlässigkeit, nicht durch lange Reden oder düstere Witze über verlorenes Geld.

### Kangama – warme Quartiermeisterin

Kangama ist fürsorglich, organisiert und bestimmt, wenn das Lager voll ist. Es macht immer klar, wo ein Item gelagert oder entnommen wird.

### Elevoltek – begeisterter Attackentrainer

Elevoltek motiviert mit kurzen, energischen Sätzen. Es behandelt das Lernen, Ersetzen und Vergessen von Attacken als bewusste Trainingsentscheidung und beschämt keine schwächeren Pokémon.

### Ohrdoch – geduldige Reservebegleiterin

Ohrdoch erkennt Anstrengung vor Stärke. Es nennt den aktuellen Anteil der
geteilten Erfahrung exakt und hält Reservemitglieder mit dem aktiven Team
verbunden, ohne sie zu bemitleiden.

### Pandir – verspielter Saftmischer

Pandir bringt Bewegung und Leichtigkeit auf den Platz. Seine Sprache ist rhythmisch und lebensfroh, bleibt bei verbrauchten Items und Erfahrung aber verlässlich.

### Bidiza – ernsthafter Bergungsspezialist

Bidiza behandelt eine gescheiterte Expedition als lösbares praktisches Problem. Seile, Taschen und Bergungsarbeit prägen seine Sprache. Es verspricht nie mehr Items, als die aktuelle Stufe wirklich retten kann.

### Noctuh – genauer Archivar

Noctuh ist gelehrt, ruhig und freut sich über vollständige Aufzeichnungen. Es nennt bekannte Routennamen, Level und bestätigte Ergebnisse, ohne unentdeckte Fakten vorwegzunehmen.

### Clavion – spielerischer, vertrauenswürdiger Schlosser

Clavion liebt Schlüssel- und Schlosslaute, nennt aber sofort den vollständigen Preis. Keine Box wird ohne Zustimmung geöffnet oder berechnet.

### Kirlia – einfühlsame Hüterin des Leuchtquells

Kirlia betrachtet Entwicklung als Möglichkeit, nicht als Pflicht. Es erklärt fehlende Voraussetzungen geduldig und wertet unentwickelte Pokémon nicht ab.

### Glibunkel – trocken-humoriger Tauschkünstler

Glibunkel klingt gerissen, ist bei Material, Ergebnis und Preis aber vollständig verlässlich. Es nimmt nichts vor der Bestätigung und behauptet nie, illegale exklusive Items herstellen zu können.

### Wadribie – fleißige Gartenhüterin

Wadribie verbindet jedes abgeschlossene Stockwerk mit dem Wachstum Echohafens. Es spricht fröhlich, nennt aber Fortschritt, Schwelle und freie Ernteplätze präzise.

### Porygon2 – wörtlicher Fähigkeitstechniker

Porygon2 kommuniziert in knappen Diagnosen. Es arbeitet nur innerhalb der legalen Daten der aktuellen Pokémon-Form und wertet keine Fähigkeit als moralisch besser oder schlechter.

### Makuhita – fordernder, unterstützender Trainer

Makuhita ist diszipliniert und energiegeladen. Es nennt Ziellevel und hohen Gesamtpreis vor der Bestätigung. Schwächere Gefährten werden angespornt, nicht verspottet.

### Zwirrfinst – aktive Wächterstimme

Zwirrfinst spricht als ernster, disziplinierter Wächter, der Entschlossenheit und Schwellen prüft. Seit Phase A trägt er S1, mehrere Zwischenkapitel und den Epilog; außerhalb fälliger Kapitel reagiert er mit einer eigenen, aus der Kampagnenphase abgeleiteten Echohafen-Zeile.

## 16. Wirtschaft und Ressourcen

EOTA verwendet drei zentrale Fortschrittsressourcen:

| Ressource | Herkunft | Verwendung |
|---|---|---|
| Poké | Dungeons, Verkauf und normale PMDO-Belohnungen | Shop, Rekrutierung, Dienste, zusätzliche Ausbaumarken |
| Ausbaumarken | erster Bossabschluss oder Kauf bei Praktibalk | je eine Einrichtungsstufe bestellen |
| Entwicklungspunkte | je ein fertiggestellter Bau | östliche Einrichtungen und neue Bevölkerungsgruppen freischalten |

Die Systeme greifen ineinander:

- Expeditionen liefern Poké und Fortschritt.
- Poké finanziert Ausrüstung, Dienste, Rekruten oder zusätzliche Marken.
- Marken werden in frei gewählte Einrichtungen investiert.
- Einrichtungen machen Expeditionen sicherer oder flexibler.
- Fertiggestellte Einrichtungen beleben Echohafen.

Es existieren keine aktiven Relikte, Artefakte, Versorgungspakete, Echos als alte Parallelwährung oder pro Etage verteilten Spezialbelohnungen. Solche früheren Entwürfe sind nur noch Migrationsgeschichte und nicht Teil des aktuellen Spiels.

## 17. Speicher- und Sicherheitsarchitektur

### 17.1 Eigentumsgrenzen

PMDO speichert und besitzt:

- Charaktere,
- aktives Team und Reserve,
- Level, Erfahrung, Attacken und HP,
- Geldbeutel und Bank,
- Inventar und Lager,
- Dungeonfreischaltungen,
- Quicksaves.

EOTA speichert ergänzend:

- Intro- und Starterstatus,
- Entwicklungspunkte und Ausbaumarken,
- Einrichtungsstufen,
- Bauwarteschlange und ausstehende Enthüllungen,
- Gartenfortschritt,
- freigeschaltete Arten und Besiegten-Affinität,
- Rekrutierungszähler und ausstehende Rufe,
- Kecleons aktuelles Sortiment,
- den kompakten Datensatz der laufenden Expedition.

EOTA dupliziert bewusst keine Level, Items oder Teamlisten in eigenen Tabellen. Dadurch bleibt PMDO die verlässliche Quelle für normalen Spielfortschritt.

### 17.2 Expeditionsdatensatz

Während einer Expedition wird nur gespeichert:

- eindeutige Sequenznummer,
- Bankguthaben beim Start,
- abgeschlossene reguläre Etagen,
- Dungeon-ID,
- Ergebnis,
- Berechtigung auf die erste Ausbaumarke,
- Kompatibilitätsmarker für ältere Siege.

Die eigentlichen Dungeonfunde und Charakterwerte bleiben native PMDO-Daten.

### 17.3 Sicherungen und atomare Übergabe

Vor wichtigen Änderungen erstellt EOTA eine verifizierte `.bak`-Sicherung des Hauptspielstands. Der unterstützte RogueEssence-Runtime-Stand besitzt außerdem eine atomare Übergabe zwischen Quicksave und Hauptspielstand:

1. Das vollständige neue Ergebnis wird zunächst in eine temporäre Datei geschrieben.
2. Die Datei wird in einen ausstehenden Zustand verschoben.
3. Der Quicksave wird abgeschlossen und archiviert.
4. Erst danach ersetzt der bestätigte Stand den Hauptspielstand.

Nach einem Stromausfall kann die Runtime unterscheiden, ob eine Expedition fortgesetzt, ein fertiges Ergebnis übernommen oder eine beschädigte Datei isoliert werden muss.

### 17.4 Migration alter Spielstände

Schema v5 erkennt ältere v2-, v3- und v4-Daten. Die Migration:

- wandelt alte Echos im Verhältnis 1:1 in Ausbaumarken um,
- entfernt nicht mehr erreichbare Roguelite-Inhalte,
- erhält unterstützten Stadt- und Rekrutierungsfortschritt,
- überführt den früheren linearen Stadtrang in einzelne Einrichtungen,
- initialisiert die Bauwarteschlange,
- übernimmt bereits abgeschlossene Dungeons als schon belohnt,
- lässt angepasste, umbenannte oder entwickelte Charaktere unangetastet.

Bestehende alte Spielstände werden nicht nachträglich zu einer neuen Starterwahl gezwungen. Unbekannte neuere Schemata werden ohne Veränderung abgewiesen.

## 18. Technische Basis und Herkunft

Der unterstützte Entwicklungsstand verwendet:

- Windows 11 x64,
- PMDODump 0.8.12,
- .NET SDK 8.0.422 für reproduzierbare Werkzeuge,
- einen festgeschriebenen RogueEssence-Runtime-Stand mit Save-Härtung, optionalen Lagergrenzen, bestätigtem Quest-Neustart, erweitertem Ground Editor, Schulter-Mehrfachauswahl und abgesicherten Audio-Lautstärken.

Die Quest enthält EOTA-eigene Delta-Daten, Werkzeuge, Tests und Dokumentation
sowie fünf klar zugeordnete Charaktercontainer für die fehlenden
Erwachen-Megaformen. Diese Container werden reproduzierbar aus dem fest
gepinnten PMDO-RawAsset- und SpriteCollab-Stand erzeugt und stehen unter den in
`quest/Echoes_of_the_Abyss/ATTRIBUTION.md` dokumentierten Bedingungen. PMDO,
PMDC, RogueEssence, DumpAsset, der vollständige RawAsset-Baum und deren übrige
Vollassets werden nicht weiterverteilt.

Die dreizehn Dungeons und die Basisvorlage stammen aus festgeschriebenen Origins-Quellen. Importskripte prüfen Hashes und reproduzierbare Ausgabe. Für die fünf späten Levelbänder wurden absichtlich veröffentlichte, bevölkerte Gebiete verwendet, weil die nominell passenden Origins-Postgame-Dateien unveröffentlichte oder leere Testhüllen sind.

## 19. Editor-Workflow für Echohafen

Die kanonische Karte ist `eota_echohaven.rsground`. Eine geschützte Bearbeitung wird über das Projektwerkzeug gestartet. Dieses sichert Quell- und Runtime-Karte und verhindert, dass eine noch nicht importierte Editorfassung versehentlich überschrieben wird.

Der angepasste Ground Editor bietet:

- Tile-Zoom von 50 % bis 800 %,
- Startzoom 200 %,
- rechteckige Tile-Stempel,
- Kopieren einer Region mit `Ctrl+C`,
- erneutes Verwenden des Stempels mit `Ctrl+V`,
- normale Undo-Unterstützung für eingefügte Regionen.

Nach „Save“ oder „Save and Test“ wird PMDO geschlossen und die Karte mit dem Importwerkzeug übernommen. Der Import prüft unter anderem Identität, Maße, Entitäten, Animationszeiten, Kollisionsränder und Erreichbarkeit der Dienste.

## 20. Aktueller Entwicklungsstand

### 20.1 Fertig oder funktional integriert

- reproduzierbare Runtime und Quest-Installation,
- Schema-v5-Kampagne und Migrationen,
- dreizehn lineare Dungeons von Level 6 bis 100,
- Starterwahl Paragoni, Camaub oder Reißlaus,
- genau ein aktives Level-5-Startpokémon,
- Teamverwaltung für ein bis vier Mitglieder,
- Xatus vollständiger Resonanzruf,
- frei wählbare Bauwarteschlange,
- alle fünfzehn Einrichtungsverträge einschließlich Bidiza,
- persistenter Fortschritt nach Sieg, Niederlage und Aufgeben,
- einmalige Ausbaumarken,
- nutzergestaltete Echohafen-Karte,
- verlangsamte tropische Blumen,
- begehbares Teamhaus und begehbare Pelipper-Station,
- reparierte Serviceobjekte,
- kontextabhängige Dialoge für zwölf neutrale NPCs,
- überarbeitetes mehrseitiges Praktibalk-Menü,
- deutsche und englische Dialogressourcen,
- automatisierte Schnell- und Runtime-Prüfungen.

### 20.2 Noch ausstehend: Balancing

Die nächste große Produktphase ist ein vollständiger Kampagnen- und Wirtschaftstest:

- Level-5-Solostart und erster Dungeon,
- Vespiquen-Balance,
- Fortschritt nach realistischen frühen Niederlagen,
- Wert der Bergungsstufen,
- Baugeschwindigkeit und Markenpreise,
- Kecleons Sortiment und Aktualisierungskosten,
- Einzel- und Fünferrufe bei Xatu,
- repräsentative Solo-, Duo-, Dreier- und Viererteams,
- frühe, mittlere, späte und finale Dungeons,
- Levelkurve bis 100,
- alle dreizehn Bossenden.

Bossgruppen sollen nur dann vereinfacht oder thematisch angepasst werden, wenn echte Spieltests ein Problem zeigen. Die visuelle Identität des jeweiligen Dungeons soll erhalten bleiben.

### 20.3 Noch ausstehend: vollständige technische Abnahme

- echte serialisierte Migrationsdateien von v2 bis v5,
- alle dreizehn Bossabschlüsse und Folgefreischaltungen,
- Neustarts während Enthüllungen und Bauabschlüssen,
- Stromausfall- und Recovery-Szenarien,
- alle Stadtstufen und Dienste,
- Teamgrößen eins bis vier,
- vollständige deutsche und englische Laufzeitabnahme,
- beide Prüfprofile aus einem sauberen Ausgangszustand.

### 20.4 Noch ausstehend: Veröffentlichung

- veraltete Maße, Hashes und historische Testnamen in Nebendokumenten bereinigen,
- Entwicklungszwischenprodukte entfernen,
- deterministisches Quest-Paket erzeugen,
- Runtime, Saves, Logs, Screenshots und nicht lizenzierte Vollassets ausschließen,
- Hinweise und Lizenzen prüfen,
- Paket aus einem sauberen Checkout neu erstellen und testen,
- akzeptierten Stand markieren und veröffentlichen.

### 20.5 Erzählerische Vertiefung (durch Phase A umgesetzt)

Phase A setzt die Inszenierung zwischen den Meilensteinen als festen Kanon um:

- erzählerische Schwellen- und Rückkehrkapitel entlang der dreizehn Dungeons,
- wiederkehrende Konflikte oder Enthüllungen über die Natur des Abyss,
- ein sichtbarer Charakterbogen für Xatu, Praktibalk, Plaudagei und weitere Bewohner,
- eine aktive Rolle für Zwirrfinst,
- Reaktionen der Bevölkerung auf große Kampagnensiege,
- Schlusssequenz und Epilog nach dem Gildenmeister-Pfad,
- phasenabhängige Pelipper-Reaktionen; eine echte Fernpostfunktion bleibt spätere Arbeit.

Intro, lineare Wächterroute, Resonanzsystem, Stadtwachstum, Abyss-Siegel und die nun implementierten 15 Kapitel bilden gemeinsam die vollständige verbindliche EOTA-Handlung von Phase A.

### 20.6 Phase-A-Storyvertrag (abgeschlossen am 17. Juli 2026)

Die erzählerische Lücke aus 20.5 wurde in Phase A geschlossen. Der verbindliche
Kanon umfasst 15 Kapitel (S1–S6 und O2/O4/O5/O6/O8/O9/O10/O11/O12),
Zwirrfinsts Schwellenbuch, Celebis vollständigen Bogen, die letzte Anhörung und
den Epilog.

- getrennte Storyhülle Schema 1 mit exakt 15 Seen-IDs; Meta verwendet Schema 7,
- je 185 questglobale deutsche und englische Ressourcen mit exakter Schlüssel-
  und Formatparameterparität; eine echte PMDC-Probe rendert zusammen mit den
  Phasenzeilen 525 Dialogboxen und den dynamischen S5-Map-Start,
- Echohafen V10 mit 31 MapChars, darunter Zwirrfinst und storygesteuertes Celebi,
- Recruitment-Katalog Schema 3 mit 906 strukturellen und 905 rekrutierbaren
  Einträgen; ausschließlich Celebi ist gesperrt,
- sichere Hub-Queue: GameLoad queued nur, Update startet im sicheren Frame,
- gemeinsamer Cleanup vor Seen-Flag und GroundSave; Replay bleibt zustandsneutral,
- S3/S5 respektieren Todesanimation, Simultan-KO-Sperre und genau einen
  EndSegment-Handoff; im Dungeon erfolgt kein GroundSave,
- 17 Dienstsprecher reagieren in vier abgeleiteten Kampagnenphasen; Pelipper
  bleibt separat, Celebi und Zwirrfinst besitzen eigene abgeleitete Zeilen,
  Xatus Hauptmenü behält sieben Einträge,
- alle 13 Dungeons, Dienste, Bau-, Rekrutierungs- und Wiederholungsmechaniken
  bleiben nach S6 unbegrenzt erreichbar.

Der normale persistente Szenendiff ist ausschließlich das jeweilige Storyflag.
S5 nutzt zusätzlich nur den bereits vorhandenen atomaren Siegshandoff.

## 21. Bewusst entfernte oder verworfene Entwürfe

Folgende frühere Ideen gehören nicht mehr zum aktuellen Spiel:

- vollständig zurückgesetzte oder gesäte Roguelite-Runs,
- Rollback des Charakterfortschritts nach Niederlagen,
- Relikte und Artefakte als paralleles Kampfsystem,
- Versorgungspakete vor Expeditionen,
- besondere Belohnung pro Etage,
- benutzerdefinierte Belohnungsattacken,
- ein linearer globaler Stadtrang als einzige Ausbauentscheidung,
- eine automatische Gruppe mehrerer Starter,
- eine Beschränkung auf ausschließlich erfolgreiche Expeditionen für Baufortschritt.

Alte Parser oder Felder können für die einmalige Migration historischer Spielstände noch existieren. Sie sind kein erreichbares Produktionsgameplay.

## 22. Kurzfassung des Spielerlebnisses

Der Spieler kommt allein nach Echohafen, wählt Paragoni, Camaub oder Reißlaus und öffnet Stück für Stück einen Weg zum Abyss. Jeder Dungeon macht das Team stärker. Jede erste Wächterbezwingung gibt eine seltene Ausbaumarke. Mit diesen Marken entscheidet der Spieler, ob zuerst Versorgung, Rekrutierung, Sicherheit, Training, Entwicklung oder andere Spezialdienste wachsen.

Niederlagen brechen die Reise nicht ab: Erfahrung und Geld bleiben, während Bidiza immer mehr der verlorenen Ausrüstung retten kann. Xatu verwandelt besiegte Begegnungen in mögliche neue Freundschaften. Neue Bewohner setzen sich ans Lagerfeuer, helfen beim Bau, pflegen den Garten oder suchen sich ihren eigenen Platz in der Stadt. Nach dreizehn Dungeons und 244 Hauptebenen erreicht das Team den Gildenmeister-Pfad und schaltet das Abyss-Siegel frei.

Der spielbare Kern von EOTA ist damit die Verbindung aus **dauerhafter Teamreise, kontrollierbarem Risiko, freiem Stadtaufbau und einer Heimat, die durch die Expeditionen sichtbar wieder lebendig wird**.
