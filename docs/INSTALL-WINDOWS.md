# Echoes of the Abyss auf Windows installieren

Du brauchst Windows 11 x64 und etwa 1 GB freien Speicherplatz. Vorhandene
PMDO-Spielstaende und andere Mods werden nicht ersetzt.

## 1. PMDO 0.8.12 installieren

Oeffne den [offiziellen PMDO-Release](https://github.com/audinowho/PMDODump/releases/tag/v0.8.12),
lade `setup-windows-x64.zip` herunter, entpacke das ZIP und starte
`PMDOSetup.exe`. Merke dir den Installationsordner.

## 2. Echoes of the Abyss entpacken

Oeffne [EOTA v0.8.13](https://github.com/solbounder/echoes-of-the-abyss/releases/tag/v0.8.13)
und lade `Echoes-of-the-Abyss-0.8.13-PMDO-0.8.12-windows-x64.zip` herunter.
Entpacke den gesamten Inhalt direkt in den PMDO-Ordner. Danach muessen dort
mindestens diese drei Dateien nebeneinander liegen:

```text
PMDO.exe
PMDO-EOTA.exe
Play Echoes of the Abyss.cmd
```

So sieht der fertige Ordner aus. Wichtig sind vor allem `PMDO.exe`,
`PMDO-EOTA.exe` und `Play Echoes of the Abyss.cmd`:

![Fertiger PMDO-Ordner mit Echoes of the Abyss](images/01-extracted-package.jpg)

Wenn du nur `Echoes-of-the-Abyss-Quest-Update-v0.8.13.zip` siehst, hast du das
Update fuer bestehende kompatible Installationen heruntergeladen. Fuer eine
neue Windows-Installation brauchst du das `windows-x64`-ZIP.

## 3. Spielen

Doppelklicke `Play Echoes of the Abyss.cmd`. Das Fenster prueft zuerst die
offizielle PMDO-Version und alle EOTA-Dateien und startet dann das Spiel.

Starte EOTA spaeter immer ueber diese CMD-Datei, nicht ueber `PMDO.exe` oder
`PMDO-EOTA.exe`.

Beim ersten Start erscheint zunaechst der PMDO-Hinweisbildschirm. Wenn du ihn
siehst, wurde die EOTA-Laufzeit erfolgreich gestartet:

![Erfolgreich gestartete EOTA-Laufzeit](images/02-game-start.jpg)

## Update und Fehlerhilfe

Fuer ein spaeteres EOTA-Update entpackst du das neue Windows-ZIP wieder in
denselben PMDO-Ordner. Spielstaende bleiben erhalten.

- Meldung `PMDO 0.8.12 installation is incomplete`: Das EOTA-ZIP liegt nicht
  im Ordner mit `PMDO.exe`, oder PMDO wurde noch nicht fertig installiert.
- Meldung `PMDO.exe is not the official Windows x64 executable`: Installiere
  die unveraenderte offizielle PMDO-Version 0.8.12 fuer Windows x64.
- Windows blendet eine Sicherheitswarnung ein: Pruefe, dass der Download aus
  dem oben verlinkten `solbounder/echoes-of-the-abyss`-Release stammt, und
  kontrolliere bei Bedarf die SHA-256-Werte in `SHA256SUMS.txt`.

---

# Install Echoes of the Abyss on Windows

Install the official PMDO 0.8.12 Windows x64 release, extract the EOTA
`windows-x64` ZIP directly into the folder containing `PMDO.exe`, then run
`Play Echoes of the Abyss.cmd`. Always use that launcher for EOTA. The
launcher verifies the installation and does not replace saves or other mods.
