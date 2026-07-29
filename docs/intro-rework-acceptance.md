# EOTA Intro Rework Abschlussbericht

Stand: 19. Juli 2026

## Ergebnis

Der Intro Rework ist vollständig implementiert. Der neue Ablauf beginnt auf
schwarzem Bild ohne Musik und mit maximaler Textgeschwindigkeit. Nach der
Starterwahl folgt die Entscheidung zum Ansehen oder Überspringen. Der
Beobachten Pfad wechselt für Bildprolog und Celebi Fund auf die neue kleine
Lichtung, führt anschließend zur Teamgründung durch Plaudagei in Echohafen und
endet mit der bestehenden Zwirrfinst Einführung. Danach beginnt freies Spiel.

Die finale optische Kachelgestaltung der absichtlich leeren Lichtung bleibt
wie vereinbart beim Projektinhaber. Alle benötigten Marker und der Celebi Aktor
sind provisorisch platziert und mit `eota_intro_` gekennzeichnet.

## Akzeptanzstatus

1. Erster Kontakt ist die Auswahl zwischen Paragoni, Camaub und Reißlaus.
   Erfüllt und für alle drei Starter in PMDO geprüft.
2. Zweiter Kontakt ist die Entscheidung zum Ansehen oder Überspringen.
   Erfüllt.
3. Starterwahl und Moduswahl erscheinen schwarz und ohne Musik. Die
   Textgeschwindigkeit steht bereits dabei auf `3.0`. Erfüllt.
4. Drei geprüfte Abyss Bilder laufen zu `Luminous Spring.ogg`. Die Musik bleibt
   auf der Lichtung erhalten. `Base Town.ogg` beginnt erst beim Stadtwechsel.
   Erfüllt.
5. Celebi findet das gewählte Pokémon auf `eota_intro_clearing`, spricht dort
   persönlich im Singular und führt es nach Echohafen. Die Karte verwendet
   den gewünschten geheimen Waldbereich mit den Bestandskacheln
   `ForestCampSecret` und der zugehörigen Originalkollision. Celebi
   führt den Protagonisten auf derselben Spur durch den oberen Waldweg hinaus.
   Erfüllt.
6. Xatu, Plaudagei, Praktibalk, Kecleon und Bidiza warten am Rückkehrpunkt in
   der Marktmitte. Celebi kommt über den echten Weg vom unteren linken
   Waldausgang, der Spieler folgt mit kurzem Abstand auf derselben Spur. Die Laufwege sind gegen die
   Kollisionskarte geprüft und enthalten beim Laufen keine erzwungenen
   Drehungen. Am Ziel dreht sich die ganze Versammlung gemeinsam zum jeweils
   aktuellen Sprecher. Erfüllt.
7. Plaudagei gründet das Team über PMDOs native Namensmaske samt Bestätigung.
   Nach der Registrierung sprechen Celebi und die Bewohner im Plural und mit
   `Team {0}`. Erfüllt.
8. Der Überspringen Pfad verlangt ebenfalls zuerst einen Teamnamen, zeigt genau
   zwei Ankerzeilen und erreicht im automatisierten echten Clientlauf in unter
   30 Sekunden freies Spiel. Erfüllt.
9. Zwirrfinsts erste Zeile bleibt anonym und schaltet die Stadtmusik bis zur
   Schwarzblende aus. Danach läuft Zwirrfinst sichtbar von rechts in
   die Szene, alle drehen sich zu ihm, und er spricht mit eindeutigem Namen und Porträt. Seine Texte und
   sein dauerhafter Posten wurden nicht inhaltlich zurückgebaut. Erfüllt.
10. Nach der Schlussblende stehen alle Bewohner wieder an ihren Ständen,
    Celebi bei Haus und Brunnen und Zwirrfinst an der Nordschwelle. Erfüllt.
11. Celebi bleibt als dauerhafter Tiefenweiser erhalten. Der Katalog behält 906
    strukturelle Arten und arbeitet mit 905 rekrutierbaren Arten. Erfüllt.
12. `intro_seen`, `intro_skipped`, `scene_s0`, `scene_s1b`, `celebi_stage` und
    `flow_phase` liegen in Intro Schema 2 im EOTA Speicherbereich. Schema 1
    wird mit Sicherung migriert, unbekannte neuere Schemata werden abgewiesen.
    Erfüllt.
13. Wiederaufnahme ist nach Starterwahl, Moduswahl, Lichtung, vor
    Teamregistrierung, nach Teamregistrierung und im Überspringen Pfad geprüft.
    Die Stadtankunft speichert erst nach verifizierten Wegpunkten und
    Zielpositionen eine vollständige Routensignatur. Ein Neustart leitet den
    Bewegungsbeleg nicht aus dem Phasennamen ab.
    Erfüllt.
14. Vollständig migrierte Altstände erhalten keine neue Starterwahl und kein
    neues Intro. Fehlt nur der rohe Teamname, bittet Plaudagei genau einmal um
    den Nachtrag. Flags und Starter bleiben unverändert. Erfüllt.
15. Xatus Wiederholung zeigt das Intro ohne zweite Namensmaske und ohne
    Änderungen an Flags, Teamname, Positionen, Inventar, Erfahrung, Geld,
    Marken oder Freischaltungen. Erfüllt für ursprüngliches Ansehen und
    Überspringen.
16. Deutsche und englische Intro Ressourcen sind vollständig gepaart. Die
    sichtbaren Intro Texte enthalten weder Emojis noch kurze oder lange
    Bindestrichzeichen. Erfüllt.
17. Intro und Wiederholung vergeben keine Items, Erfahrung oder Marken. Die
    Rückkehrverrechnung, Bauenthüllung und Bossarenen bleiben unverändert.
    Erfüllt.
18. Die vom Projektinhaber im Ground Editor gesetzten Positionen für Celebi
    und Zwirrfinst wurden über den geschützten Importweg übernommen. SHA256:
    `7CD33ABBCD76E88C87B85F00CBEEEA50BC1D3E7EDA151F2D2732970B12CBAAF8`.
    Der Importer bewahrt vorhandene Positionen und Richtungen und gleicht nur
    die zugehörigen Collider an. Erfüllt.
19. Die neue Lichtung besitzt geschützte Erzeugungs, Editor und Importwerkzeuge
    sowie einen Installationsschutz gegen nicht importierte Editorstände.
    Erfüllt.
20. Intro, Kampagnenszenen und Umgebungsdialoge sind in Deutsch und Englisch
    emotionaler, verspielter und konkreter formuliert. Sprecher verwenden
    passende Porträtausdrücke und, wenn möglich, Figurenreaktionen. Sämtliche
    sichtbaren Questtexte werden automatisch auf nicht darstellbare
    Bindestriche und Emojis geprüft. Erfüllt.
21. Der Brombeerwald ist für den Soloeinstieg auf Level 5 gedrosselt. Die
    Empfehlung liegt bei Level 6, reguläre Gegner liegen auf Level 4 bis 7 und
    Vespiquen auf Level 7. Etagenzahl, Bossarena, Belohnung und
    Rückkehrverrechnung bleiben unverändert. Erfüllt.
22. Celebi besitzt für jeden der dreizehn Dungeonabschlüsse eine eigene
    Reaktion in beiden Sprachen. Sein dauerhafter Standort rotiert abhängig
    von der Zahl abgeschlossener Dungeons zwischen vier erreichbaren Plätzen.
    Erfüllt.
23. Alle dreizehn Kampagnenkapitel sind nach dem Erleben bei Xatu erneut
    ansehbar. Das Entwicklungswerkzeug `Start-StoryCutsceneReview.ps1` stellt
    zusätzlich alle Kapitel direkt zur Bewertung bereit. Wiederholungen ändern
    keinen Kampagnenfortschritt. Fehlt ein Quest Spielstand, erzeugt der
    Entwicklungsstart dafür einen wegwerfbaren Testspielstand. Erfüllt.

## Prüfungen

1. `Invoke-Verification.ps1 -Profile Fast`: 33 bestanden, 0 fehlgeschlagen.
2. `Invoke-Verification.ps1 -Profile Runtime`: 46 bestanden, 0 fehlgeschlagen.
3. Echter Intro Client: Deutsch und Englisch gerendert, sämtliche vorgesehenen Textboxen,
   Beobachten und Überspringen, Wiederholung nach beiden Ursprüngen,
   Altstandnachtrag und alle gespeicherten Zwischenphasen bestanden.
4. Echter nativer PMDO Menüweg: `TopMenu.TOP_NEW`, Quest Spielstand erstellt,
   genau ein Starter auf Level 5, keine automatische Reserve, bestanden.
5. Kartenstruktur: geschlossene Kollisionskante, vier Intro Marker, keine
   Ausgänge oder Spawner und alle für PMDO nötigen Ground Felder vorhanden.
6. Geschützte Echohafen Karte ausschließlich über den Importweg aktualisiert,
   importierte Nutzerpositionen erhalten und Basisspielstand in allen
   Clientprüfungen unverändert.
