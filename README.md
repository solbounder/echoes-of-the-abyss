# Echoes of the Abyss

`Echoes of the Abyss` is a standalone Pokémon Mystery Dungeon: Origins
**Quest** built around a persistent, linear PMD campaign. The repository holds
the Quest delta, development tools, tests, and documentation. Five scoped,
attributed character containers add missing Mega-form sprites; the full PMDO,
PMDC, RogueEssence, DumpAsset, and RawAsset trees are not redistributed.

## Android version

The Android player, APK releases, and installation guides are maintained in
the separate
[PMDO Android Player repository](https://github.com/solbounder/pmdo-android-player).

- [General Android installation](https://github.com/solbounder/pmdo-android-player/blob/main/docs/INSTALL-ANDROID.md)
- [AYN Thor installation](https://github.com/solbounder/pmdo-android-player/blob/main/docs/INSTALL-AYN-THOR.md)

This repository remains the canonical Echoes of the Abyss Quest source for the
Windows PMDO version and for importing the unchanged Quest into Android.

## Current direction

- Echohaven is a compact forest town based on a sanitized, Quest-owned import
  of Origins `base_camp_2`.
- The episode uses its own transparent `Echoes of the Abyss` title artwork;
  the Origins title sheet is no longer shown.
- Levels, EXP, moves, money, inventory, recruits, and dungeon progress use
  PMDO's native persistent systems.
- Expeditions use `DungeonStakes.Progress`: levels, EXP, moves and Poké survive
  victory, defeat, and Give Up. Victory keeps every item; after defeat or Give
  Up, Bidoof's upgradable recovery crew saves 2/4/8/16/all droppable item
  slots and prioritizes player-marked item types from level 2 onward. Only a boss clear unlocks the next dungeon and
  awards an Expansion Token.
- Thirteen Quest-owned Origins dungeon imports form a linear level 10–100
  campaign. Each has a terminal boss and unlocks the next dungeon.
- Secret-room exits remain reachable by ordinary movement, and Give Up or
  defeat settles the expedition even while the team is in a side segment.
- The rare Erkenntnissamen/Empowerment Seed grants DX-style Awakening:
  moves cannot miss, unfavorable resistance or immunity is neutralized, and
  25 sprite-supported Mega forms plus Primal Kyogre and Primal Groudon use
  their real form data. It can appear at 0.1% per regular floor in the five
  late main dungeons and four challenge routes, or at 1% as an extreme mission
  reward. A newly inflicted bad status or K. o. ends Awakening.
- Multi-select menus accept L, R, ZL, or ZR; any left/right shoulder pairing
  selects every sellable item across inventory pages.
- The first eight preserve their original level bands. Because Origins has no
  populated released level 60–100 route, five released dungeons are reused for
  those bands with only regular enemy levels remapped; their maps, encounter
  species, moves, item pools, floor ranges, and boss assets remain data-driven.
- New starters begin at level 5. Xatu's live-roster Resonance Call, Chatot's
  searchable native Assembly menu with favorites and protected release,
  bundled inhabited Friend Areas, freely selected facility construction,
  upgradable Xatu/Kecleon/Bank/Storage services, Electivire, Audino and Spinda
  are part of Echohaven. Croagunk, Combee, Porygon2 and Makuhita complete the
  facility roster, while four callback-free ambient groups appear gradually as
  `TownDevelopmentPoints` increase.
- Xatu rolls rarity before species at visible 60/25/10/4/1 rates. Defeat
  affinity changes only species odds inside the selected tier. Five-calls
  guarantee Rare-or-higher, persistent Epic/Mythic pity protects long streaks,
  and the Resonance Archive shows effective next-call rates and history.
- The former seeded-run, per-floor reward, relic, provision-package, rollback
  settlement, custom reward moves and party-size rebalance designs are retired.
- An optional native widescreen sidebar keeps gameplay at the exact 320x240
  4:3 render target while using spare screen space for party status, the
  current objective, and the discovered dungeon map. In Settings it can be
  disabled, moved or duplicated, and placed left, right, or split across both
  sides. Split automatically falls back to a single left panel when either
  half would become too narrow.

The production save schema is v11. Its compatibility chain recognizes older
supported state, removes obsolete run-only content, converts legacy Echoes into
Expansion Tokens, preserves town, recruitment, mission and Special Skill
progress, and migrates the former linear town rank into individual facility
levels and a construction queue. It replaces old Audino catch-up investment
with 20/50/100 percent reserve EXP and refunds exactly one previously invested
Expansion Token. See
[`docs/quest-architecture.md`](docs/quest-architecture.md) and
[`docs/legacy-v2-migration.md`](docs/legacy-v2-migration.md).

## Supported baseline

- Windows 11 x64
- PMDODump `v0.8.12`
- PMDODump commit `f7f79d1b2ebaf13633a4387cdb8deba73353a533`
- .NET SDK `8.0.422` for reproducible developer tooling
- RogueEssence EOTA runtime head
  `0fdeb1dc312d206bc3562cf8688c664abd37fb93` (atomic save handoff, optional
  Storage capacity APIs, confirmed Quest New Game, Ground Editor usability,
  the explicit EOTA runtime contract, shoulder multi-select, bounded audio,
  extended Assembly management, immediate ground-leader switching, the
  optional widescreen sidebar, Special Skills, and Xatu's presentation-only
  gacha UI capability)

The recursive dependency graph is pinned in
[`docs/upstream-lock.md`](docs/upstream-lock.md).
The patch protocol and crash-injection evidence are documented in
[`docs/engine-save-hardening.md`](docs/engine-save-hardening.md).
The exact fourteen-patch EOTA series is versioned under `patches/rogueessence/` and is
applied automatically by `tools/Get-Upstream.ps1`.

`Window format` controls the windowed back-buffer (`Classic` 4:3 or `Wide`).
Fullscreen always uses the real display slack, so the original 4:3 gameplay
view is never zoomed out into map areas that were not meant to be visible.
Settings live separately in `CONFIG/WidescreenSidebar.xml`. Removing the
sidebar configuration does not alter the official PMDO configuration.

## Repository layout

```text
quest/Echoes_of_the_Abyss/   Canonical Quest source
sidebar/                     Runtime-owned English/German sidebar resources
patches/                     Locked EOTA engine patch series and runtime profile
tools/                       PowerShell import, install, and verification tools
tests/                       Focused logic harnesses
docs/                        Current architecture and evidence
```

The upstream checkout and test runtime intentionally live outside this
OneDrive repository under `C:\src\pmd-eota` by default.

## Verification

Run the current non-interactive checks with:

```powershell
.\tools\Invoke-Verification.ps1 -Profile Fast
```

The `Runtime` profile additionally runs the current Echohaven client checks,
including a successful dungeon handoff and full restart/deserialization, and
therefore requires PMDC to be closed before it starts. Obsolete v2 Roguelite
probes are deliberately not part of either profile.

## Echohaven Ground Editor

The versioned `eota_echohaven.rsground` is the manually authored production
map. Start a protected editing session with:

```powershell
.\tools\Start-EchohavenEditor.ps1
```

The launcher backs up source and runtime maps and preserves a runtime map that
still needs import. After **Save** or **Save and Test**, close PMDC and run:

```powershell
.\tools\Import-EchohavenEditorMap.ps1
```

The importer validates identity, dimensions, named entities, animation
timings, collision sealing, and service reachability before replacing the
canonical map. `Install-Quest.ps1` refuses to erase an unimported editor map.
`New-EchohavenGround.ps1` now writes only an ignored scaffold by default; a
canonical reset requires the explicit `-ResetCanonical` switch.

The patched tile browser starts at 200% zoom and can be adjusted from 50% to
800%. Left-click chooses a tile; right-click chooses the opposite corner of a
rectangular tile stamp. On the Textures tab, `Copy region`/`Ctrl+C` lets you
drag a rectangular area from the active texture layer. It switches to
`Paste region` automatically; `Ctrl+V` returns to that reusable stamp. Every
paste is handled by the editor's normal undo stack.

## Distribution boundary

Only the reviewed Quest delta may be packaged. Saves, quicksaves, logs,
screenshots, runtime binaries, and generated base-data trees are excluded.
The sanitized Base Town import and the five pinned Awakening character
containers carry their provenance and license notices inside the Quest package.
