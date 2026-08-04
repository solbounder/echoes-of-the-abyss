# Upstream lock

Audit baseline: 2026-07-15.

All repositories below are official upstream repositories and must remain on
the exact Git object recorded here. Never use `git submodule update --remote`
for the supported vertical-slice baseline.

| Component | Repository | Commit |
|---|---|---|
| PMDODump | https://github.com/audinowho/PMDODump.git | `f7f79d1b2ebaf13633a4387cdb8deba73353a533` (`v0.8.12`) |
| PMDC | https://github.com/PMDCollab/PMDC.git | `e975bd33e32bc774a43fdab24dc2e781c5a38bab` |
| DumpAsset | https://github.com/audinowho/DumpAsset.git | `9d864d1425f002b051e7a54fffc639988d8ef9c9` |
| RawAsset | https://github.com/PMDCollab/RawAsset.git | `03c80dad937911572f8fb19903771a47956fc696` |
| RogueEssence | https://github.com/RogueCollab/RogueEssence.git | `4961b2271bb0cace74f40f6a85e799e8e4848ace` |
| RogueElements | https://github.com/audinowho/RogueElements.git | `a3869ec8f451ada25efdb453b85281fd098c1671` |

EOTA's release tooling adds exactly sixteen narrow product patches to the locked
RogueEssence baseline:

| Patch | Commit |
|---|---|
| Atomic main-save and cleared-adventure handoff | `3a65f99f265e17b81c1ea55dc59ae33fbfdcd447` |
| Optional Storage capacity APIs | `0f27e2fd13d06ab454028a9ebd232dcb0fd4ef45` |
| Confirmed Quest New Game with save archival | `8757c8b577ef716deef7504889133995d98d87b7` |
| Zoomable tile browser and texture-region stamps | `5630d2ca491deed1ce4828d564fc1ddab61694c1` |
| Explicit EOTA runtime contract | `fb9503846be7f468439042d322e439e0722ea055` |
| Shoulder multi-select and sell-all chords | `a1a95e0e448feb373dcee5b4140327fe9c8de63e` |
| Bounded fanfare and desktop audio volumes | `8c874aa1b0407e9d05f4787403e778c47762e528` |
| Assembly search, protected release and immediate ground leaders | `422ea2d5f73da40d100d8141aafe80711e7ae7d4` |
| Optional 4:3-safe widescreen sidebar and runtime objective API | `eb7079a0a7b66e84c0c28c1cf72a760564e7a817` |
| Required EOTA sidebar runtime contract | `c2035bec7cb9a69796588d17daa45ba072e9b3da` |
| Sidebar placement, split rendering and options-flow polish | `2fe7b5b23f34e3f735047ec64f34bb03f59a5144` |
| Special Skill runtime contracts | `98ade2173e9a91fa53a74577975911f3ffc8809b` |
| Xatu Resonance Archive reader | `5c145de63e6cec2d63794a234cbbd4899bc7bd9a` |
| Immobilized directional-tap wait | `43aaee1f6aff816cc62374c2fa0b187aabcf94da` |
| Registered throwable ZL+ZR shortcut | `31698d2bcce91a88062dfc29694a0a486475e36a` |
| Skill preview moved to ZL+R | `b7119150a5157d28a98b70f0e6e6b751b7067b9b` |

The exact mail-formatted patches, their SHA-256 hashes, order, resulting head,
and resulting tree are locked in `patches/rogueessence/series.json`.
`tools/Get-Upstream.ps1` first restores the official submodule graph and then
applies only the locked EOTA series. It refuses dirty or unapproved checkouts;
`tools/Verify-Upstream.ps1` verifies the complete commit chain and tree.
Behavior and verification are recorded in `docs/engine-save-hardening.md`.

The lock is verified with `tools/Verify-Upstream.ps1`. That script also emits
the complete recursive submodule graph so transitive FNA/NLua/KeraLua/native
dependencies remain auditable without duplicating every nested hash here.

## Distribution boundary

The quest-source package contains only the reviewed quest delta and project
files. It includes a sanitized full import of the Origins Base Town map data
under the Quest-owned `eota_echohaven` asset and five pinned compiled character
containers for the missing Awakening Mega sprites. No RawAsset source tree,
save, log, or screenshot file is bundled. The recommended
Windows overlay additionally carries the attestably built EOTA sidecar runtime
and its dependency notices, while the official PMDO `v0.8.12` installation
remains a prerequisite.

## Base Town asset provenance

| Field | Locked value |
|---|---|
| Source | `DumpAsset/Data/Ground/base_camp_2.rsground` |
| DumpAsset commit | `9d864d1425f002b051e7a54fffc639988d8ef9c9` |
| Source bytes | `3,061,679` |
| SHA-256 | `100705198264A9AE4901B3A5D507FFD71129C9DDB28C590F6E7993FF49CFE140` |
| Imported dimensions | 38x32 gameplay fields / 114x96 collision cells / 912x768 pixels |
| Imported data | visual layers, decorations, collision geometry |
| Removed data | all Origins NPCs, spawners, markers, callbacks, and story entities |

Retained animations are normalized to `FrameTime >= 1`. The importer then adds
only the Quest-owned ten action targets, nine callback-free owner NPCs, two
expedition Touch exits, one callback-free sentinel, two callback-free
decorations, and one entrance marker.
The asset remains under `eota_echohaven`; Origins map IDs, Lua callbacks, and
`SV.base_town` are not loaded. This requires no engine or PMDC fork.

The Origins license permits copying and modification. Its license notice,
unchanged README attribution, source identity, commit, and hash travel with
the Quest delta under `quest/Echoes_of_the_Abyss/`.

Runtime migration, repeated-load, boundary, and rank-0-through-5 visual
acceptance pass on the published EOTA runtime. The generated map SHA-256 is
`66CB450007562CA38E6D52A806007C06B704194D98525D94BE8CB1DB1115F96F`.

## Campaign-zone provenance

The linear campaign importer reads thirteen released Origins zone JSON files
from the locked DumpAsset commit and writes them under Quest-owned `eota_` IDs.
Every source-zone and terminal boss-map SHA-256 is embedded in
`tools/New-CampaignZones.ps1`; a hash mismatch stops generation. The imported
route and late-game audit are documented in `docs/campaign-progression.md`.

No nominal Origins dungeon above level 50 is both released and populated at
this pin. The level 60-100 route therefore uses deterministic derivatives of
five additional released zones. Only regular enemy levels and persistent-party
entry flags are adapted; Origins story steps are removed. The importer is
byte-deterministic and its generated zone index contains the hub plus thirteen
campaign dungeons.
