# Echoes of the Abyss

Public playtest `v0.8.1` for Pokemon Mystery Dungeon: Origins (PMDO) `0.8.12`.

## Spielen (Deutsch)

1. Installiere die offizielle Windows-x64-Version von PMDO `0.8.12`.
2. Lade im [GitHub Release v0.8.1](https://github.com/solbounder/echoes-of-the-abyss/releases/tag/v0.8.1)
   `Echoes-of-the-Abyss-0.8.1-PMDO-0.8.12-windows-x64.zip` herunter.
3. Entpacke das Archiv direkt in den Ordner, in dem `PMDO.exe` liegt.
4. Starte `Play Echoes of the Abyss.cmd`.

Der Starter prueft die offizielle PMDO-Version und alle Mod-Dateien. Er startet
`PMDO-EOTA.exe` als separate, fuer die Mod benoetigte Laufzeit. Die originale
`PMDO.exe`, offizielle Assets, andere Mods und Spielstaende werden nicht ersetzt.

## Play (English)

1. Install the official Windows x64 release of PMDO `0.8.12`.
2. Download `Echoes-of-the-Abyss-0.8.1-PMDO-0.8.12-windows-x64.zip` from the
   [v0.8.1 GitHub release](https://github.com/solbounder/echoes-of-the-abyss/releases/tag/v0.8.1).
3. Extract the archive directly into the folder that contains `PMDO.exe`.
4. Run `Play Echoes of the Abyss.cmd`.

The launcher verifies the official PMDO version and every mod file. It starts
the separate `PMDO-EOTA.exe` runtime required by this mod. It does not replace
the original `PMDO.exe`, official assets, other mods, or saves.

Windows 11 x64 is the supported playtest platform. The smaller
`quest-source.zip` asset is intended for source inspection and manual installs;
the Windows overlay ZIP is the recommended player download.

## Source and feedback

The Quest source is under `quest/Echoes_of_the_Abyss`. The exact eight-patch
runtime delta is under `patches/rogueessence`. Build instructions and
locked upstream identities are under `docs`. Package hashes are recorded in
`SHA256SUMS.txt` and source provenance in `SOURCE_SNAPSHOT.json`.

Please use the issue templates for playtest feedback or reproducible bugs.
EOTA-original code and documentation use the scoped MIT terms in `LICENSE.md`;
third-party material has separate terms documented in `THIRD_PARTY.md`.
