# Continuation plan and machine handoff

Status before handoff: product branch `codex/vertical-slice`. Package P0 has
made the required RogueEssence runtime reproducible from this repository; use
the latest pushed branch head as the handoff identity.

This document is the canonical continuation brief for moving development to a
second Windows PC. Update it whenever a package changes the architecture,
bootstrap process, acceptance gates, or recommended next model.

## Mandatory reporting contract

Every completed package must end with:

```text
Result:
Changed files:
Automated tests:
Manual tests:
Open risks:
Commit/branch:

Next task:
Recommended model:
Reasoning:
Reason:
```

Use one short `codex/` branch and one reviewable commit series per package.
Before editing, run `git status --short`. Do not overwrite unrelated or
uncommitted user work. Map changes require visual inspection; engine/save
changes require runtime, restart, and recovery tests.

Reasoning labels used by the Codex UI:

- `medium` = mittel
- `high` = hoch
- `xhigh` = sehr hoch
- `max` = ultra

Ultra is not currently required. Escalate to it only after a reproducible
serializer/save-lifecycle failure remains unresolved at `xhigh`.

## Completed baseline -- do not rebuild from scratch

- Quest with schema v11 and compatibility migrations.
- Thirteen linear Origins-derived dungeons with generated depths from 10 to 130 floors.
- Level-5 starter choice, one-member initial party, native New Game, and no
  forced nicknames.
- Chatot Assembly for one to four members.
- Xatu Resonance Call with the 906-species catalog, affinity, pity, duplicate
  refunds, saved reveals, portraits, and level-3 five-pull.
- Non-linear construction queue and the fixed escalating Expansion Token price
  curve.
- Construction completion after the next settled expedition.
- Bramble Woods ends with one level 7 Vespiquen and matching forest visuals. Its regular encounters span levels 4 to 7 so a solo level 5 starter can progress safely.
- Money, EXP, levels, and moves persist after victory, defeat, and Give Up.
- Bidoof recovery retains 2/4/8/16/unlimited droppable item slots on
  defeat or Give Up; victory retains every item.
- First-clear-only Expansion Tokens.
- Kecleon, Xatu, Storage, Bank, Electivire, Audino, Spinda, Bidoof, Noctowl,
  Klefki, and Kirlia services.
- Quest title art, bilingual portrait dialogue, and the Echohaven character
  bible.

User-confirmed behavior: default species names, native New Game, persistent
money/EXP, and a single Resonance Call work. Xatu's simple fanfare is accepted.
The original town core is accepted, but the generated east half is visually
rejected and must be manually redesigned.

## P0 -- make the required runtime portable (completed on old PC)

Completed runtime chain:

- RogueEssence commit `3a65f99f265e17b81c1ea55dc59ae33fbfdcd447`
  for atomic saves and cleared-adventure handoff;
- RogueEssence commit `0f27e2fd13d06ab454028a9ebd232dcb0fd4ef45`
  for optional Storage limits;
- RogueEssence commit `8757c8b577ef716deef7504889133995d98d87b7`
  for confirmed Quest New Game and namespace-local archival.
- RogueEssence commit `5630d2ca491deed1ce4828d564fc1ddab61694c1`
  for Ground Editor tile zoom and texture-region stamps.
- RogueEssence commit `fb9503846be7f468439042d322e439e0722ea055`
  for the explicit EOTA runtime contract.
- RogueEssence commit `a1a95e0e448feb373dcee5b4140327fe9c8de63e`
  for shoulder multi-select and sell-all chords.
- RogueEssence commit `8c874aa1b0407e9d05f4787403e778c47762e528`
  for bounded fanfare and audio backend volumes.
- RogueEssence commit `422ea2d5f73da40d100d8141aafe80711e7ae7d4`
  for searchable Assembly management, protected release, and immediate
  ground-leader switching.

Completed evidence:

1. All eight commits are stored under `patches/rogueessence/` with locked
   hashes, order, head, and tree.
2. `Get-Upstream.ps1` restores the official pin and applies the series
   deterministically; dirty or unapproved checkouts are rejected.
3. `Verify-Upstream.ps1` checks the patched chain and recursive graph.
4. The package-0 build and verification evidence is recorded in
   `docs/build-audit.md`.

Model: **GPT-5.6 Sol, reasoning xhigh (sehr hoch)**.

After completion recommend P1 with **GPT-5.6 Terra, reasoning high**.

## P1 -- bootstrap and verify the new PC (completed)

Completed on 2026-07-16 from product baseline
`a5b81867f706fada2932bebf3b87b115208c9d69` on Windows 11 x64.

Completion evidence:

- bootstrapped a previously absent `C:\src\pmd-eota` development tree;
- restored all 15 locked recursive submodule entries and verified the four
  portable RogueEssence patches at head
  `5ece6d0625e71ea36c74e5854911c931f220a478` and tree
  `6770401f546a00fdc8754af7512c23cd73963378`;
- installed and SHA-512-verified .NET SDK `8.0.422`;
- restored, published the `win-x64` PMDC runtime, and installed Quest 0.7.0;
- passed the Fast profile with 24 checks and 0 failures;
- passed the Runtime profile with 32 checks and 0 failures, including real
  PMDC restarts, native New Game, victory, defeat, Give Up, hub migration, ten
  reloads, and station/collision acceptance;
- kept PMDC closed outside the runtime harnesses and left base saves unchanged.

The first Fast run exposed a Windows portability issue: `core.autocrlf=true`
converted the canonical campaign-generator outputs to CRLF while the generator
correctly emitted deterministic LF. Targeted `.gitattributes` rules now keep
the zone index, generated campaign JSON, and generated zone scripts at LF.
The isolated 13-zone/244-floor/27-file determinism gate and both complete
profiles passed after the fix.

Reproduction procedure retained for future machines:

Verify the branch and the final P0 commit:

```powershell
git fetch origin
git switch codex/vertical-slice
git pull --ff-only
git rev-parse HEAD
git status --short
```

Then create the short external development tree and run the now-portable
bootstrap:

```powershell
.\tools\Get-Upstream.ps1
.\tools\Install-DotNetSdk.ps1
.\tools\Build-Upstream.ps1
.\tools\Install-Quest.ps1
.\tools\Invoke-Verification.ps1 -Profile Fast
.\tools\Invoke-Verification.ps1 -Profile Runtime
```

PMDC must be closed for the Runtime profile. Record the final commit and test
counts in this file or a linked evidence report.

To continue the existing playtest, copy the entire directory while PMDC is
closed:

```text
C:\src\pmd-eota\runtime\win-x64\SAVE
```

The current Quest main save is under
`SAVE\MODS\Echoes_of_the_Abyss\SAVE.rssv` with its `.bak` sibling. A sibling
`SAVE\Echoes_of_the_Abyss` directory can be a legacy local playtest namespace;
do not substitute it for the path reported by current PMDC logs. Runtime, SDK,
caches, logs, screenshots, and saves are intentionally not stored in Git.

Model: **GPT-5.6 Terra, reasoning high**. Escalate to Sol/xhigh only for a
reproducible patch, native build, or runtime failure.

After completion recommend P2 with **GPT-5.6 Terra, reasoning high**.

## P2 -- safe graphical Ground Editor workflow (completed)

- Add `Start-EchohavenEditor.ps1` with source/runtime backups and dirty-state
  checks.
- Add `Import-EchohavenEditorMap.ps1` to validate and copy the runtime map back
  into the product repo while PMDC is closed.
- Prevent `Install-Quest.ps1` and the ground generator from silently erasing
  unimported editor work.
- Make the manually authored `.rsground` the canonical production map; retain
  the generator only as an explicit scaffold/reset tool or temporary-output
  test.
- Validate asset ID, dimensions, positive animation timings, absence of
  Origins callbacks, named entities, collision, boundary sealing, and service
  reachability.
- Correct the save-location check in `Start-HubVisualReview.ps1`.
- Mark the current east-wing visual acceptance as superseded by user feedback.

Completed on 2026-07-16. The workflow now backs up source and runtime maps,
resumes pending imports without reinstalling over them, validates editor output
before an atomic import, and provides 50--800% tile zoom plus rectangular
texture-sheet selection and map-region copy/paste.

Model: **GPT-5.6 Terra, reasoning high**.

After completion the user authors P3; Codex integration uses **GPT-5.6 Sol,
reasoning high**.

## P3 -- user-authored east district (completed)

The user edits only Textures, Decorations, and Walls in PMDO's Ground Editor.
Do not edit callbacks, NPC entities, markers, or scripts during visual
authoring.

Acceptance targets:

- cozy forest-town composition with short, readable paths;
- prop-backed stand plots instead of empty grass;
- no void, dead ends, open perimeter, or blocked service approach;
- room for Chatot, Croagunk, Combee, Porygon2, Makuhita, and ambient visitors;
- stable placement anchors for later NPC and trigger integration.

Save and Test, import with the P2 tool, and commit the canonical map.

Completed on 2026-07-16 with user approval. The imported production asset has
SHA-256 `86CA6B7E73E136F3FFBD69E10D6173AA5BE03B9CDF9017E8075E6A126CE162C9`,
74 decorations, 22 GroundObjects, 13 NPCs and 119 positive animation timings.
The 16x16 structural check reaches 5,591 actor positions, every service and
all three expedition approaches while reaching zero perimeter positions.
Authored passive props are allowed; four obsolete scaffold-only table/supply
objects are no longer part of the production contract.

## P4 -- integrate the authored map and separate Chatot/post office (completed)

- Position all NPCs, callbacks, markers, and entrances against approved visual
  anchors.
- Give Chatot a dedicated prop-backed Assembly stand with one callback.
- Remove Assembly behavior from the post-office entrance and leave it visibly
  reserved for a future function.
- Revalidate leader/avatar updates and parties of one to four.
- Run full-map, player-view, entity-overlay, collision, reachability, and
  repeated-load review.

Completed on 2026-07-16. The integrated production map has SHA-256
`DD9489E9417F28C1CBB8A624F3286B7E590BC511AAC8ECBDF7D924F52CF883C5`.
The authored orange `PlayerHouse` is now the sole `Assembly_Service`, Chatot is
positioned beside it, and the former `Team_House` entrance is passive
`Post_Office`. The 16x16 flood-fill reaches 5,597 actor positions, all fourteen
services and all three expedition approaches with zero reachable perimeter
positions. Runtime acceptance invoked all 14 action callbacks, verified
one-to-four-member assembly behavior, migrated an old save, and completed ten
hub loads without a Lua or divide-by-zero failure. Tier-5 visual review session
`20260716-152357-065-tier5-de` covered the native full map, player view,
entity boxes, and wall overlay without mutating the save.

Model: **GPT-5.6 Sol, reasoning high**.

After completion recommend P5 with **GPT-5.6 Terra, reasoning high**.

## P5 -- complete the four reserved facilities (completed)

Completed on 2026-07-16. Croagunk exposes material recipes and legal PMDO
exclusive-item swaps by facility level. Combee persists 1–3 automatic
berry/Nectar harvest slots advanced by completed dungeon floors. Porygon2
changes only legal current-form abilities for 7,500 Poké. Makuhita offers
transparent +1/+5/+10/maximum roster catch-up with a gentler early-game and
steep late-game price curve while preserving normal PMDO level-up stat and move
processing.

All four services have EN/DE dialogue, portrait/emotion contracts, construction
levels, callback-free operators, and invisible neutral staging anchors for the
user's later visual placement. The authored production map is now SHA-256
`40D2C2C91F1B44249240F3DC9A1FD289FF305AECDA0D5DE1C89859F11A31F5ED`;
the 16x16 flood-fill reaches 5,547 actor positions, all 18 services, all three
expedition approaches, and no perimeter position. Verification passed 26/26
fast checks and 34/34 runtime checks, including V7 layout migration, ten loads,
and 18 engine callback entries.

Model used: **Sol, reasoning high**.

After completion recommend P6 with **GPT-5.6 Terra, reasoning high**.

## P6 -- ambient town growth (functional staging complete)

Implemented on 2026-07-16 with Sol/high. Four stable, callback-free groups each
contain three characters: curious visitors, builders, a garden group, and later
residents. They unlock at 2/5/9/14 `TownDevelopmentPoints`; no new persistent
save field or dialogue is required. All twelve are serialized in four tight
blocks on the empty eastern lawn so the user can distribute related characters
together in the Ground Editor.

The staging production map has SHA-256
`42F1A1718BE9747A43443B76A0204D4AAB505E4E7AA96F3C2D31E462F7F4F40E`.
Its conservative 16x16 flood-fill reaches 5,465 positions, all 18 services,
three expedition approaches, and zero perimeter positions even with all 29 NPC
colliders included. Fast verification passes 27/27; V8 migration, ten reloads,
and physical runtime acceptance pass. Final authored placement and tier-by-tier
visual review remain after the user moves the four staging blocks.

After completion recommend P7 with **GPT-5.6 Sol, reasoning xhigh**.

## P7 -- campaign and economy balancing

Early acceptance:

- fresh level-5 solo starter and first-dungeon progression;
- single Vespiquen balance;
- useful progress after expected early losses;
- Bidoof recovery at 2/4/8/16/unlimited, with protected item types from level 2;
- victory retains all items;
- repeat first-boss clears grant no additional token;
- delayed construction/fanfare and reveal;
- Xatu single/five-pull, Kecleon refresh/reset, token prices, and build pace.

Campaign acceptance:

- debug boss-entry checks for all thirteen termini;
- representative solo, duo, trio, and four-member parties;
- real early/mid/late/final dungeon samples and level curve through 100;
- simplify or retheme individual bosses only when playtest evidence requires
  it, preserving each dungeon's visual identity.

Model: **GPT-5.6 Sol, reasoning xhigh**.

After completion recommend P8 with **GPT-5.6 Sol, reasoning xhigh**.

## P8 -- complete technical acceptance

- Add real serialized v2-v5 migration fixtures.
- Cover all thirteen boss completions and successor unlocks.
- Verify victory, defeat, Give Up, restart, interrupted reveal, construction,
  interest, Storage limits, and power-loss recovery.
- Verify all town stages, services, team sizes, German, and English.
- Run both verification profiles from a clean state.

Model: **GPT-5.6 Sol, reasoning xhigh**.

After completion recommend P9 with **GPT-5.6 Terra, reasoning high**.

## P9 -- release preparation

- Correct stale hub dimensions, hashes, patch inventory, and schema-era test
  names.
- Remove tracked development intermediates under `tmp/` where no longer
  required.
- Add a deterministic Quest-delta packager and SHA-256 output.
- Exclude runtime, saves, logs, screenshots, generated upstream data, and
  unlicensed bundles.
- Verify attribution and license notices.
- Recreate and test the package from a clean checkout.
- Tag the accepted known-good commit.

Model: **GPT-5.6 Terra, reasoning high**. Pure final documentation cleanup may
drop to **GPT-5.6 Luna, reasoning medium**.

## Phase A -- narrative campaign layer (complete)

Implemented on 2026-07-17 on `codex/phase-a-story`. Phase A adds the complete
15-chapter bilingual Story layer without changing schema-v5 progression,
economy, serialized zones, boss groups, rewards, or `Mod.xml`. Echohaven is V10
(`ACA5051035B602AD63B4A1564E6E580EFE7DA2BF9A91EB81ECECB059B784E305`),
and Recruitment catalog schema 3 contains 906 structural / 905 recruitable
species with deterministic hash
`98622FDEBB4B4BBE79AC3425125FA390E2748CCC66AE671580A1C0D43D89D06B`.

The Story runtime uses a queue-only GameLoad path, safe-frame Update dispatch,
one scene per hub visit, exact actor restoration, state-neutral S1-S6 replay,
durable S3 recovery from the reconciled D7 reward, and boss continuations owned
by the existing lifecycle. Celebi and Dusknoir use their own derived ambient
lines rather than the generic service-phase system. A real PMDC probe renders
185 quest-global, 68 Echohaven-phase, and 8 Pelipper-phase resources per
language (522 DE/EN boxes) plus the live three-box S5 map-start event. Phase A is
intentionally local-only: no release, version change, tag, or push was
performed.
