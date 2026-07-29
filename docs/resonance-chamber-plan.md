# Resonance Chamber — in-engine recruitment reveal

Implementation plan for replacing the current text-only Resonance Call reveal
with a staged, in-engine ritual scene. Written for a Codex implementation pass.

Document language follows the `docs/` convention (English). Player-facing text
is authored in both `strings.resx` and `strings.de.resx`.

## 1. Goal

Today `Recruitment.PresentPendingReveal` plays one emote, one
`Fanfare/Treasure`, and one dialogue line. The gacha *logic* is complete and
correct — pity, affinity weights, five-call batches, duplicate refunds and a
crash-safe `PendingReveal` envelope all exist and are validated. Only the
presentation is missing.

The reveal moves into a dedicated ground map. The player is pulled into a
resonance chamber, the room itself escalates according to the rolled rarity,
and the recruited species appears as a real character sprite. Nothing is drawn
as bitmap UI, so nothing is downscaled and nothing looks soft: every pixel on
screen is native engine output at the 320x240 logical resolution.

## 2. Locked design decisions

| # | Decision |
|---|---|
| 1 | Two chambers. Common/Uncommon/Rare resolve in the outer chamber. Epic and Mythic break through into a second, deeper chamber. A single-chamber mode is a supported fallback behind one flag. |
| 2 | Only the player and the revealed species are present in the chamber. Xatu frames the ritual in Echohaven, before and after. |
| 3 | Rarity is expressed as *how far the pillar ring ignites*. A rare stall variant makes the ladder hesitate one step short before breaking through. |
| 4 | Duplicates get their own staging — cold, blue, no fanfare, an "echo" rather than an arrival. |
| 5 | Zero new pixel art. Every sprite is an existing sheet, recolored by a deterministic, committed tool. |

## 3. Invariants — do not break these

These come from the existing architecture and the runtime suite:

1. **Recruitment logic is frozen.** `recruitment.lua` selection, pricing, pity,
   refunds and commit order do not change. The ritual is presentation only.
2. **`PendingReveal` remains the anchor.** The batch is committed and saved
   *before* the chamber is entered. The chamber consumes the envelope entry by
   entry through `CurrentPendingResult` / `CompletePendingReveal`.
3. **Never call `GAME:GroundSave()` inside a chamber.** A ground save there
   would make the chamber the player's resume point. `Recruitment.Pull` already
   saves before the handoff; `CompletePendingReveal` uses
   `_DATA:SaveMainGameState()`, which is correct and must stay.
4. **Do not consume `_DATA.Save.Rand` for cosmetics.** Every presentation
   variant is derived deterministically from committed data (see §9). Drawing
   from the save RNG would shift the stream for future pulls and break replay
   determinism.
5. **Interrupted reveals stay honest.** If the process dies inside the chamber,
   the committed results are already on disk. Re-entering the hub resumes the
   remaining envelope, and the same result reproduces the same animation.
6. **Attribution stays exact.** Every derived sheet is recorded in
   `ATTRIBUTION.md` with source path, pinned commit and before/after SHA-256,
   matching the precedent already set for `eota_team_house` and
   `eota_post_office`.

## 4. Runtime architecture

### 4.1 New and changed files

```
Data/Script/echoes_of_the_abyss/
  ritual.lua                     -- director: beats, timing, tier staging
  ritual_assets.lua              -- sheet -> role -> per-tier variant table
  ground/eota_resonance_outer/init.lua
  ground/eota_resonance_outer/strings.resx (+ .de)
  ground/eota_resonance_deep/init.lua
  ground/eota_resonance_deep/strings.resx (+ .de)
  recruitment_menu.lua           -- CHANGED: hand off to the ritual
  ground/eota_echohaven/init.lua -- CHANGED: resume guard on hub entry
tools/
  New-ResonanceChamber.ps1       -- generates both maps from pinned sources
  New-RitualRecolors.py          -- deterministic .dir recolor + SHA manifest
docs/resonance-chamber-plan.md   -- this file
```

### 4.2 Flow

```
Xatu menu (Echohaven)
  -> Recruitment.Pull(count)        [unchanged; commits + GroundSave]
  -> Ritual.Begin(count)
       GAME:CutsceneMode(true)
       GAME:FadeOut(false, 20)
       GAME:EnterGroundMap('eota_resonance_outer', ENTRY, true)
  -> outer/init.lua Enter callback
       for each pending result:
           Ritual.PlayResult(result)      -- §8 beat timeline
           Recruitment.CompletePendingReveal()
       Ritual.Finish()
  -> GAME:EnterGroundMap('eota_echohaven', XATU_ENTRY, true)
       GAME:CutsceneMode(false)
       Xatu closing line (refund total / batch summary)
```

`RecruitmentMenu.Pull` currently ends with
`Recruitment.ReconcilePendingReveal(false)`. That call is replaced by the
handoff above. `ReconcilePendingReveal(true)` — the silent path — stays exactly
as it is and remains the automated-test and crash-recovery route.

### 4.3 Resume guard

On `eota_echohaven` entry, if `SV.EOTA.Meta.Recruitment.PendingReveal ~= nil`:

- default: re-enter the chamber and play the remaining entries;
- if the player declines (or a `RITUAL.SILENT_RESUME` flag is set):
  `Recruitment.ReconcilePendingReveal(true)`, which is the current behaviour.

Either path leaves the envelope empty. The existing `State.ValidateMeta` call
must still pass afterwards.

## 5. Maps

Both maps are generated the way `eota_echohaven` already is: load a pinned
source `.rsground`, verify its SHA-256, strip source entities, write a
quest-owned asset. `ground_generator.lua` is the working reference for the
whole pattern including decoration-layer cloning.

| Map | Asset ID | Pinned source | Ring | Purpose |
|---|---|---|---|---|
| Outer chamber | `eota_resonance_outer` | `echo_cave.rsground` (308,830 B, already vendored) | centre (244, 244), r 88 | Ring of five pillars, altar, south entry |
| Deep chamber | `eota_resonance_deep` | `frigid_cavern.rsground` (351,324 B, already vendored) | centre (212, 236), r 96 | Larger, Epic/Mythic only |

Sources were selected by measuring the obstacle grid of every vendored Friend
Area map and taking the two with the largest wall-free circle - a five-pillar
ring needs room, and most chambers do not have it. Echo Cave is also simply the
right room for a Resonance Call. Ring centres are the point furthest from any
blocked cell in each map, not the geometric map centre.

Both sources are already in `Data/Ground/` as bundled Friend Areas, so this
adds no new third-party surface — only a new derivative, recorded like the
existing interiors.

Layout requirements for the outer chamber:

- playable area ~40x30 tiles, camera-locked, no exits reachable by the player;
- five pillar positions on a circle of radius ~7 tiles around a centre altar,
  ordered clockwise starting from the north pillar;
- player entry marker at the south edge, facing north;
- reveal spawn marker at the centre, one tile north of the altar;
- five "cross-arc" anchor points between adjacent pillars for the Epic+ arcs.

The deep chamber uses the same five-pillar topology at a larger radius so the
camera transition reads as *the same ritual, one level down*.

## 6. Visual assets

Verified facts about the container format (measured against the vendored
files): a `.dir` is `[int64 pngByteLength][PNG bytes][trailing metadata]`, where
the trailing block (16 bytes for simple sheets, larger where frame timing is
authored) describes frame rects and durations. **A pure recolor that preserves
image dimensions leaves the trailing block byte-identical.** That makes the
recolor tool trivially safe: read the length, decode, remap colours, re-encode,
write new length + new PNG + unchanged tail.

Frame counts below are inferred from sheet width; the trailing metadata is
authoritative and must be read through the engine's own sheet loader before
anchoring anything.

### 6.1 Sheets with clean alpha — usable as-is

| Sheet | Size | Inferred frames | Role in the ritual |
|---|---|---|---|
| `MC.dir` | 72x72 | 1 | **Primary pillar.** Glowing crystal monolith with a luminous cap and banded glow. Recolored into 5 tier variants + 1 dormant variant. |
| `DR.dir` | 77x77 | 1 | Centre altar / deep-chamber pillar. Stacked stone with a glowing crystal top. |
| `MM.dir` | 82x82 | 1 | Deep-chamber crystal cluster dressing. |
| `mv_moon.dir` | 1080x60 | 18 @ 60x60 | **Core orb** above the altar. Full pulse cycle already animated. |
| `bs_lightball.dir` | 128x16 | 8 @ 16x16 | Ignition flare at each pillar cap. |
| `dsc_light.dir` | 266x39 | 7 @ 38x39 | Soft radial halo — pillar bloom and floor light pool. |
| `tm_thunder_5.dir` | 720x7 | thin arcs | Hairline arcs between pillars (Epic). |
| `tm_thunder_1.dir` / `_2` | 864x41 | large arcs | Heavy arcs (Mythic). |
| `ef_energy.dir` | 90x75 | trail | Rising energy column into the orb. |
| `Snow.dir` | 512x32 | particle field | Rising motes, recolored per tier. |
| `Blizzard.dir` | 24x24 | streaks | Fast motes at high tiers. |
| `ps_bubble.dir` | 147x17 | burst | Shard burst at the reveal. |
| `c_smoke_3.dir` / `_4` | 175x36 | puffs | Dissipation after the burst. |

### 6.2 Sheets to avoid

`ei_light_*`, `si_light_*`, `tp_ripples`, `tup_ripples`, `vp_pop_*`,
`sp_fire_*`, `c_magma`, `li_wave`, `ec_wave_*` all carry baked opaque
backgrounds (they were authored to sit on water or lava surfaces). They will
render as visible rectangles over stone. Do not use them unless a verified
additive draw mode exists.

### 6.3 Recolor specification

Recoloring is a **luminance-to-ramp remap**, not a hue rotation: hue rotation
muddies the near-white highlights that make these sprites read as "lit". For
each source pixel, compute luminance `L = 0.299R + 0.587G + 0.114B`, normalize
against the sheet's own min/max luminance over non-transparent pixels, and
sample the tier ramp. Alpha is passed through untouched.

| Tier | Shadow | Mid | Highlight |
|---|---|---|---|
| dormant | `#2A2E3C` | `#3C4256` | `#525A72` |
| common | `#4A5464` | `#8E9AAC` | `#C8D0DC` |
| uncommon | `#1E5A32` | `#3FA85C` | `#6FE07A` |
| rare | `#12406E` | `#2E82C8` | `#5AB4FF` |
| epic | `#3A1264` | `#7A34B4` | `#B96BFF` |
| mythic | `#6E4A08` | `#D19A1C` | `#FFD34A` + `#FFFFFF` core |

Ramps match the rarity palette already used in the odds screen mock-up, so the
chamber and the menu speak the same colour language.

Output naming: `eota_res_<role>_<tier>.dir`, e.g. `eota_res_pillar_epic.dir`,
`eota_res_orb_mythic.dir`, `eota_res_mote_rare.dir`.

Generated set (6 tiers x 3 roles + shared effects) is roughly 24 files, all
produced by `tools/New-RitualRecolors.py` from a manifest, with a SHA-256 table
written next to it. No file is hand-edited.

## 7. Tier staging

| Tier | Pillars lit | Chamber | Camera | Extra |
|---|---|---|---|---|
| common | 1 | outer | static | halo only, short hold |
| uncommon | 2 | outer | slow push | motes begin |
| rare | 3 | outer | push + settle | orb pulses, BGM cuts out |
| epic | 4 | **deep** | push + light shake | thin arcs between pillars |
| mythic | 5 | **deep** | hard push + shake | heavy arcs, white flash, full ring |

The ladder is honest: the number of lit pillars always equals the rolled tier
at the end of the sequence. The player learns to read the room, which is
exactly what makes the wait feel like a stake rather than a loading screen.

## 8. Beat timeline

Frame counts assume the 60 fps logical clock that `GAME:WaitFrames` counts
against — verify once against the locked checkout and scale the table if the
ground loop differs. All values live in `ritual.lua` as a single `BEATS` table
so tuning never touches control flow.

```
P0  Entry            0-45f    fade in from black, camera on ring, BGM already
                              faded out in Echohaven, low drone SE loop starts
P1  Charge          45-120f   motes rise (mote sheet, tier-neutral white),
                              orb fades in at 40% scale and begins its pulse,
                              altar halo grows
P2  Ignition ladder           per step k = 1..N:
                                pillar k swaps dormant -> tier sprite
                                flare (bs_lightball) at the cap, 8 frames
                                halo (dsc_light) expands under the pillar
                                ignition SE, one step up the ladder
                              step spacing: 26f, 22f, 18f, 15f, 13f
                              (accelerating spacing is what sells escalation)
P2b Stall (rare)              see §9 — inserted before the final step
P3  Hold            +40f      everything hums, camera settles, no input
P4  Threshold                 EPIC/MYTHIC only:
                              altar ring flashes, GAME:FadeOut(true, 8),
                              EnterGroundMap('eota_resonance_deep'),
                              fade in over 12f, arcs start, shake begins
P5  Reveal                    orb bursts (shards + smoke + white flash 6f),
                              species spawns at the centre marker,
                              CharSetAnim 'Idle', emote, two steps toward the
                              player, tier fanfare, name line
P6  Exit             +30f     fade out, return to Echohaven at Xatu
```

Duration budget: common ≈ 5 s, mythic ≈ 12 s including the chamber
transition. Anything longer stops being a thrill and starts being a tax — the
five-pull path is where that matters most, so measure it early.

## 9. The stall variant

Occasionally the ladder hesitates one step short of the true tier: the lights
dim, the drone drops out, there is a 55-frame dead pause, and then the final
pillar breaks through anyway. It never shows more pillars than the true rarity,
so it never lies; it just teaches the player that a stall means *good news*,
which turns the pause itself into the spike.

Selection must be deterministic, not RNG:

```lua
-- stable across crash-resume: same result -> same animation
local function stall_hash(result)
  local h = 2166136261
  local s = result.Species .. ':' .. tostring(result.PullNumber)
  for i = 1, #s do
    h = (h ~ string.byte(s, i)) * 16777619 % 4294967296
  end
  return h
end

Ritual.UsesStall = function(result, tier_index)
  return tier_index >= 2 and (stall_hash(result) % 100) < 12
end
```

Roughly one in eight non-common pulls. Tune the threshold in one place.

## 10. Duplicates

A duplicate is not a failure state and should not be staged as one — it is
still a payout (the refund scales 25% to 100% by rarity). But it must be
instantly distinguishable so the player never mis-reads it as a new species:

- ignition ladder runs at the true tier, but all sprites use the **rare/blue**
  ramp regardless of tier, at reduced halo scale;
- no chamber transition — duplicates always resolve in the outer chamber, even
  at Epic/Mythic;
- no burst, no fanfare: the orb dims and folds inward;
- the species appears as an **echo** rather than an arrival;
- refund line uses the existing `Recruitment_Reveal_Duplicate` string;
- total duration ≈ 4 s regardless of tier, and skippable from the first frame.

**Echo rendering — verify before choosing.** If a ground character exposes a
draw alpha or colour modulation from Lua, spawn the species and render it at
~45% alpha in blue. If it does not (assume it does not until proven), the
fallback is: do not spawn the character at all; show the recolored halo sheet
at the spawn point as a glowing silhouette pool and carry the identity through
the existing portrait dialogue, which already sets the species portrait via
`UI:SetSpeaker`. The fallback is fully implementable with what is proven to
exist and should be built first.

## 11. Five-call batches

The chamber is entered **once** for a five-call batch. `Ritual.PlayResult` runs
five times inside it, so the player pays one load, not five.

- between results: 20f reset — pillars fade to dormant, orb shrinks back;
- a batch that contains an Epic/Mythic result transitions to the deep chamber
  for that result and returns to the outer chamber afterwards;
- after the fifth: a `SummaryMenu` (plain text, no new art — the pattern in
  `facility_upgrade_menu.lua` is the working reference) lists all five results
  with the highest tier highlighted and the total refund;
- skip: a branch coroutine polls input and sets `Ritual.Skip`. Each beat checks
  the flag and collapses its remaining waits. **Fallback if per-frame input
  polling is not reachable from a ground cutscene:** a `RITUAL.FAST` preference
  that halves every value in `BEATS`, exposed as a Xatu menu toggle. Ship the
  fallback if the poll is not proven within the first implementation pass — an
  unskippable twelve-second animation on the fifth repeat is the single most
  likely reason a player would come to resent this feature.

## 12. Audio

Default: **no new audio assets.** The ignition ladder uses five existing engine
SEs chosen to ascend in pitch; Codex inventories the base-game SE names at the
pinned commit and records the chosen five in `ritual_assets.lua`. Tier fanfares
map to existing fanfares, with `Fanfare/Treasure` reserved for Mythic so it
stops being the sound of every outcome.

BGM: `SOUND:FadeOutBGM(12)` before the handoff, silence through P1-P4, BGM
restored on return to Echohaven. Silence is doing real work here — it is what
makes the ignition SEs land.

If `SOUND:PlaySE` turns out to accept a pitch or speed argument, prefer one
source SE pitched across five steps; it is cleaner than five unrelated sounds.

## 13. Strings

New keys in `ground/eota_resonance_outer/strings{,.de}.resx`, mirroring the
existing `Recruitment_*` naming. Both locales are authored in the same pass;
`RecruitmentMenu.ValidateResources` already asserts presence and minimum
length, so extend `RESOURCE_KEYS` and let the existing guard cover them.

```
Ritual_Chamber_Enter          entry line, once per visit
Ritual_Reveal_New             replaces the current New line in-chamber
Ritual_Reveal_Echo            duplicate/echo line
Ritual_Batch_Summary_Title
Ritual_Batch_Summary_Entry    {species} {tier} {refund}
Ritual_Batch_Summary_Total
Ritual_Skip_Hint
```

## 14. Engine facts to verify — do not guess

Each item lists the fallback to implement if the check fails. Codex verifies
against the locked RogueEssence checkout (`4961b227…` plus the eight-patch
series), not against memory or the web.

| # | To verify | Fallback if unavailable |
|---|---|---|
| 1 | Can decoration/object anims be swapped or toggled at runtime from Lua? | Place both dormant and lit pillar objects at build time; toggle with `GROUND:Hide` / `GROUND:Unhide`, which are proven in use. |
| 2 | Is there a native screen shake? | Camera jitter via short alternating `GAME:MoveCamera` calls (already used four times in the codebase). |
| 3 | Does `UI:WaitShowBG` layer over a live ground map? | Skip the BG layer entirely; the room dressing carries the scene. |
| 4 | Can `GroundChar` draw alpha / colour be set from Lua? | Echo fallback in §10. |
| 5 | Per-frame input polling inside a ground cutscene? | `RITUAL.FAST` toggle in §11. |
| 6 | Does `SOUND:PlaySE` accept pitch? | Five distinct ascending SEs. |
| 7 | Authoritative frame rects in the `.dir` trailing block | Read through the engine sheet loader before anchoring; do not hand-parse. |

## 15. Tooling and attribution

`tools/New-RitualRecolors.py` reads a manifest of `(source .dir, role, tier)`,
applies §6.3, and emits both the `.dir` files and a SHA-256 manifest. The tool
is committed, so every derived sheet is reproducible from the pinned sources —
matching how `SOURCE_SNAPSHOT.json` and `SHA256SUMS.txt` already work.

`ATTRIBUTION.md` gains one section listing, per generated sheet: source path,
DumpAsset commit `9d864d14…`, source SHA-256, output SHA-256, and the
transformation ("deterministic luminance-to-palette remap; dimensions, frame
geometry and timing metadata unchanged"). Both new maps get entries in the same
form as `eota_team_house` / `eota_post_office`.

## 16. Tests

Extend the existing runtime suite rather than inventing a parallel one:

1. **Logic untouched** — the current recruitment tests pass unchanged.
2. **Silent path** — `ReconcilePendingReveal(true)` still resolves a full
   five-entry envelope with no chamber entry and no visual calls.
3. **Crash resume** — commit a batch, kill the process inside the chamber,
   restart: remaining entries resolve, wallet, roster and
   `TotalPulls` / `ConsecutiveDuplicates` match the pre-crash expectation, and
   `State.ValidateMeta` passes.
4. **Determinism** — the same `(Species, PullNumber)` yields the same stall
   decision across runs and across a restart.
5. **No RNG drift** — a fixed seed produces an identical pull sequence with the
   ritual enabled and disabled. This is the test that catches a cosmetic
   `Save.Rand` call sneaking in.
6. **No ground save** — no `GroundSave` occurs while a chamber is the active
   map; the resume point after a chamber visit is Echohaven.
7. **Strings** — both locales resolve for every new key.
8. **Budget** — measured wall-clock for a five-call batch stays under the
   agreed ceiling.

## 17. Work order

1. Recolor tool + generated sheet set + attribution entries. *(Standalone,
   verifiable in isolation, unblocks everything visual.)*
2. Both maps generated, entered manually via a debug hook, walked around.
3. `ritual.lua` skeleton: enter, hold, exit, return — no effects yet. Prove the
   handoff and the save-safety invariants first, while the scene is still cheap
   to reason about.
4. Ignition ladder + tiers 1-3 in the outer chamber.
5. Reveal beat: spawn, animation, fanfare, dialogue.
6. Epic/Mythic threshold transition into the deep chamber.
7. Duplicate staging (fallback echo first).
8. Five-call sequencing, summary menu, skip or `RITUAL.FAST`.
9. Stall variant.
10. Timing pass against the duration budget, then the test suite.

## 18. Single-chamber fallback

`RITUAL.TWO_STAGE = false` keeps everything in the outer chamber: the P4
threshold beat becomes an in-place escalation — full white flash, all five
pillars re-lit at the higher ramp, arcs and shake in the same room. Steps 1-5
and 7-10 of the work order are unaffected, which is why step 6 sits where it
does: the two-chamber idea can be cut after seeing it in motion without
stranding any other work.

## 19. Implementation status

Built, and where the implementation deviates from the plan above.

**Landed**

| Piece | Files |
|---|---|
| Recolor tool, 30 generated sheets, SHA manifest | `tools/New-RitualRecolors.py`, `tools/ritual-recolors.json`, `Content/Object/eota_res_*.dir` |
| Asset and layout contract | `ritual_assets.lua` |
| Beat director | `ritual.lua` |
| Map generator | `resonance_generator.lua` |
| Chamber scripts and strings (EN/DE) | `ground/eota_resonance_outer/`, `ground/eota_resonance_deep/` |
| Menu handoff and hub return | `recruitment_menu.lua`, `ground/eota_echohaven/init.lua`, `main.lua` |
| Offline test harness | `tools/test/ritual_spec.lua` (1,537 checks) |

**Deviations, all in the direction of proven API surface**

1. **Skip needed no fallback.** `abyss_map.lua` already skips its travel
   animation with `GAME:IsInputDown(9)` and hurries with `IsInputDown(1)`. The
   ritual reuses both, so the chord a player learned on the Abyss route works
   here unchanged. The `RITUAL.FAST` toggle was not needed.
2. **Pillar state uses the Hide/Unhide fallback by choice.** Every tier variant
   of every sprite is placed at build time and toggled by name.
   `facilities.lua` and `population.lua` already drive objects and characters
   this way, so no runtime animation swap had to be invented.
3. **Duplicates use the echo fallback, not character alpha.** No draw-alpha API
   had to be confirmed: the duplicate stages as a cold halo plus the portrait
   dialogue, which is both safer and more distinct than a translucent sprite.
4. **Chambers derive from already-vendored maps.** `aged_chamber_o` and
   `ancient_relic` are Friend Areas the Quest already ships, so the generator
   needs no submodule checkout and adds no new third-party surface.
5. **The reveal reuses the source maps' `ASSEMBLY_1` spawner** rather than
   constructing a spawner entity, which is why the generator deliberately does
   not clear the source entity layer.
6. **Sound cues are restricted to names already used in this repository.** The
   ascending ladder is approximated with `DUN_Money` x3, `EVT_Evolution_Start`
   and `DUN_Explosion`; a richer ladder is a one-line change in
   `RitualAssets.SOUNDS` once the pinned SE table is confirmed.
7. **The batch summary is a choice menu**, not a `SummaryMenu` panel - fewer
   constructed menu objects, same information.
8. **Automated smoke runs keep the inline reveal.** `RecruitmentMenu.Pull`
   falls back to `ReconcilePendingReveal` when `EOTA_SMOKE_TOKEN` is set, so no
   probe has to drive a cutscene map.

**Still required before this can be seen**

1. **Generate the two maps.** They do not exist yet. In developer mode, set
   `EOTA_GENERATE_RESONANCE_OUTER` / `EOTA_RESONANCE_OUTER_SOURCE` and the
   matching `..._DEEP` variables and call
   `EOTA.ResonanceGenerator.GenerateRequested()`.
2. **One visual pass in the ground editor.** The ring is placed at the
   geometric centre of each source chamber, which is a guess about floor
   layout. `RitualAssets.CENTER_OFFSET_X/Y` moves the whole formation and
   `DRAW_ADJUST_X/Y` corrects the sprite anchor; both are read by the generator
   and the director, so one edit keeps them in sync.
3. **Timing pass.** `Ritual.BEATS` is the only file region that needs touching;
   measure the five-call path first, since that is where a reveal stops being a
   thrill and starts being a tax.


## 20. Post-generation fix: the ring landed in the corner

First in-game run put the whole formation in the map's upper-left corner. The
cause was a unit error, not an anchor offset.

`GroundMap.Width` counts **tiles**, and a tile is `8 * TexSize` pixels. That is
not constant across maps: Echohaven's `base_camp_2` source is `TexSize 1`, so
`ground_generator.lua` multiplying by a flat 8 is correct there. The vendored
chamber maps are `TexSize 3`. Multiplying their width by 8 produced 160x104 px
instead of 480x312, so the computed centre (80, 52) sat in the corner - exactly
where the orb appeared in the screenshot.

Fixes:

1. `RitualAssets.PixelSize(map)` now returns `Width * 8 * TexSize`.
2. Ring centres are no longer derived from the map centre at all. The `.rsground`
   files are JSON, so each source map's obstacle grid was measured offline and
   the ring is pinned to the largest wall-free circle in
   `RitualAssets.CHAMBERS`. Both the generator and the director read that one
   table, and the sources are SHA-pinned, so the floor plan cannot drift.
3. Both the generator and the director assert the loaded map's pixel size
   against the pinned chamber, so a wrong or changed source fails loudly rather
   than staging into a wall.
4. `ritual_spec.lua` gained a regression guard for the TexSize conversion and a
   bounds check that walks the real ring points; all five pillars, the altar and
   the player entrance were verified against the actual obstacle grids of both
   maps (5/5 on walkable floor in each).

## 21. Art direction pass

The first correctly placed run still looked wrong, for reasons that only show
up in a full-scene composite rather than in a sprite sheet:

- `MC.dir` reads as a smooth hooded lump at native size. Replaced with
  `MM.dir`, a faceted shard whose three inlays take the highlight colour.
- `mv_moon.dir` is a fully opaque 60 px sphere with a hard rim, so it read as a
  ball. Replaced with `bs_lightball.dir`: a small hot core under a soft bloom.
- Every sprite was drawn at full opacity. `ObjAnimData.Alpha` (present in every
  stock ground map) now carries per-role draw alpha, 150-235 for light.
- `Snow.dir` is a 512 px flake field; placed as one object it became a straight
  dotted band across the room. Removed.
- The altar now takes the tier colour instead of staying a dark lump.
- Ring radius 72 crowded five 52 px shards. Now 88, with the centre moved to
  y 244 so the southern shards stay on the map - a bound the harness caught.

Current pinned geometry: outer centre (244, 244) radius 88; deep centre
(212, 236) radius 96. `tools/Invoke-ResonanceGeneration.ps1` verifies the
sprite manifest, mirrors the working copy into the PMDO install, generates both
maps with the right environment variables and reports the geometry the
generator logged, so the contract cannot drift from the prompt again.

## 22. Zone registration

`GAME:EnterGroundMap` resolves a map through its **zone**, not through the file
system. A `.rsground` that exists on disk but is not listed in the zone's
`GroundMaps` array fails at runtime with:

    System.ArgumentException: Invalid Ground Map Name: eota_resonance_outer

Both chambers are therefore listed in
`Data/Zone/eota_echohaven.json` alongside `eota_echohaven`,
`eota_intro_clearing`, `eota_team_house`, `eota_post_office` and
`eota_abyss_route`. The file is edited as text to preserve its LF endings and
generated indentation; `Data/Zone/index.idx` is untouched because no new zone
is added.

Two guards now cover this, since the failure only appears after a full launch:

- `ritual_spec.lua` asserts both asset names appear in the zone file;
- `Invoke-ResonanceGeneration.ps1` refuses to launch when either is missing,
  and copies the generated maps *and* the zone file back into the installation
  after generating - the generator writes into the repository, so without that
  step the install stays one revision behind and fails the same way.

## 23. Hiding the seams

Playtest note: the room visibly assembled itself on entry and the revealed
species popped in afterwards. Both are ordering problems, not timing ones.

**Entry.** The fade used to open before the camera had moved onto the ring and
before the sprites were staged, so the player watched the camera slide off the
entrance and the crystals appear one Unhide at a time.
`Ritual.PrepareChamber(map, kind)` now runs from the Enter callback while the
screen is still black: it stages the opening picture, snaps the camera with a
one-frame `MoveCamera`, and marks the chamber prepared so `present()` does not
re-stage it. `BEATS.BlackHold` then holds pure black for 18 frames before
`BEATS.EntryFade` opens over 24, which also covers the map load itself.

The deep chamber gets the same treatment through `Ritual.StageArrival`, so a
breakthrough arrives on a ring that is already at full tier rather than one
that lights up after the fade.

**Reveal.** The white flash used to fade back in *before* the species was
spawned. The spawn, the placement and the first animation frame now all happen
between `FadeOut(true, …)` and `FadeIn(…)`, so the species is already standing
in front of the altar when the flash clears. The emote fires after the fade, so
it is seen rather than wasted on a white screen.

## 24. Colour follows the count, not the result

Playtest note: the ring painted the rolled rarity from the very first crystal,
so a mythic call announced itself at step one and the ladder had nothing left
to reveal. The count escalated; the colour did not.

The ladder now repaints on every step. One crystal is common grey; when the
second ignites, both step to uncommon green; at three both earlier crystals
step to rare blue, and so on. The final picture is unchanged - N crystals in
tier N's colour - but at no point does the ring wear a colour it has not
climbed to. The stall variant still works, because it dims a crystal in the
colour the ring is *currently* wearing rather than in the final one.

Two consequences:

- `Ritual.Ramp` no longer forces duplicates into a cold blue. The ladder is a
  rarity readout and must not lie about it; whether the call is an arrival or
  an echo is answered at the reveal instead. A blue ring on a common duplicate
  was itself a spoiler in the opposite direction.
- The echo therefore cools the centre to **dormant** rather than to blue, which
  is the only cold colour that can never sit above the rolled tier.

`ritual_spec.lua` enforces both halves (2,191 checks):

- no sprite whose name ends in a tier above the rolled rarity may ever be
  shown - this is the spoiler guard;
- every crystal must have worn the colour of each step the ladder passed
  through, not just the final one.

Reintroducing the old behaviour makes the harness report 96 failures, so the
guard has teeth rather than merely existing.
