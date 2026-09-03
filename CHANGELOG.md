# Changelog

## 0.8.13 - Windows release and dungeon shops

- Restored a complete Windows x64 player download with the required
  runtime-contract-3 launcher.
- Added native Kecleon shop rooms to all main and secret dungeons after
  Kecleon's facility reaches level 2.
- Extended the main campaign to 10, 15, 20, …, 70 floors and increased loose
  Poké with route order and floor depth.
- Added a short first-install guide for Windows players.

## 0.8.12 - Existing-save control recovery

- Unlocks movement and menus when a Thor pause-save resumes Echohaven with
  PMDO's serialized cutscene flag still enabled.
- Restores the normal hub camera and music without relocating ordinary saves.
- Releases input before optional post-ritual presentation calls can fail.
- Published only the EOTA Quest update; no Android Player or APK is included.

## 0.8.11 - Resonance return hotfix

- Fixed the return from Xatu's Resonance Chamber after a five-call batch.
- Restored the position beside Xatu, town music, camera, movement, and menus.
- Published only the EOTA Quest update; no Android Player or APK is included.

## 0.8.10 - Controller shortcut hotfix

- Moved the skill preview to ZL+R while the skills overlay is active.
- Kept ZL+ZR as the registered throwable shortcut and R alone as leader swap.
- Updated the bundled Android Player to v0.1.14 / versionCode 19.

## 0.8.9 - Gameplay shortcut update

- Made an attempted movement while immobilized consume one turn on the initial
  directional press without repeating while the direction remains held.
- Added favoriteable throwable items and a ZL+ZR shortcut that throws the
  registered item from the skills overlay.

## 0.8.8 - Urecho Resonance Call update

- Added Urecho as a sixth visible tier with a 1% base rate, its own guarantee
  behavior, full duplicate refund, six-pip prism marker, and third chamber.
- Rebalanced the complete visible rarity ladder to 50/25/15/6/3/1 while
  retaining compatible five-call, Epic, and Mythic guarantees.
- Centered the ritual staging, made the recruited Pokemon sprite visible,
  restored the standard lower result dialogue, and clear each reveal before
  a consecutive call begins.
- Added a non-persisting six-tier chamber preview and kept reduced flash
  focused on full-screen flashes without hiding ritual information.
- Hardened crash/resume so an interrupted reveal neither rerolls nor grants
  twice.

## 0.8.7 - Xatu Resonance gacha update

- Reworked Xatu's Resonance Call into visible Common, Uncommon, Rare, Epic,
  and Mythic tiers at fixed 60/25/10/4/1 base rates.
- Added Rare-or-higher five-call protection, Epic/Mythic hard pity, compatible
  guarantee stacking, and a three-duplicate new-species latch.
- Added an archive with effective odds, pity progress, recent results, and a
  persistent reduced-effects option.
- Added rarity-scaled crystal reveals through an optional desktop/Android
  presentation capability with a complete Lua fallback.
- Migrated recruitment state crash-safely to schema 11.

## 0.8.6 - DX playtest and Android contract update

- Added DX/Rainbow Gummis and one equipable Special Skill per Pokemon.
- Completed the Dungeon/Cafe flow and clarified Noctowl mission settings,
  outcomes, thank-you dialogue, and reward presentation.
- Incorporated relevant playtest fixes for combat, IQ, evolution, EXP, and
  mission guards.
- Ships with the audited Android Player 0.1.11 / versionCode 12 contract-3
  update; install it over the existing app without uninstalling.

## 0.8.2 - Approved Abyss artwork integration

- Integrated the accepted vertical Abyss concept as the actual engine-native
  GroundMap tileset instead of merely recording its source hash.
- Realigned dungeon targets and the scripted descent with the visible route.
- Added regression checks that require all 3,024 base tiles to reference the
  approved `EOTA_Abyss_Concept` sheet.

## 0.8.1 - Abyss map load hotfix

- Fixed the Abyss selection map immediately fading to black because its
  generated `ActiveChar` value could not be deserialized by RogueEssence.
- Added a real-engine regression probe that enters the 42x72 map and verifies
  both required entry markers after deserialization.

## 0.8.0 - Abyss campaign update

- Vertical, one-sided Abyss dungeon-selection map with camera-guided selection.
- Thirteen main dungeons plus six unlockable secret dungeons and challenge rules.
- Friend Area map flow, recruitment progression, and expanded campaign balancing.
- Secret-room generation and escape handling hardened against inaccessible layouts.
- Shoulder-button marking and select-all support for controller and Android play.
- Eight-patch attested runtime plus deterministic Windows, Quest-source, and Android update packages.

## 0.7.0 - Public playtest

- Persistent thirteen-dungeon campaign and Echohaven hub.
- Quest-native progression, recruitment, facilities, storage, and save migration.
- Directed story scenes and localized English/German dialogue.
- Attested Windows x64 sidecar runtime for PMDO 0.8.12.
- Deterministic player and quest-source packages with per-file verification.
