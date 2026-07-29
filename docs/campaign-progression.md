# Linear campaign progression

## Runtime route

Echoes of the Abyss uses a thirteen-dungeon, linear persistent-party route.
The first eight entries are sanitized copies of their released Origins source
zones.  The final five are deterministic level adaptations of additional
released Origins zones.  Every entry ends in one static Origins boss arena;
no relic, artifact, per-floor reward or run-reset system participates in this
route.

| Order | Recommended level | Quest zone | Pinned Origins source | Boss map | Main floors |
|---:|---:|---|---|---|---:|
| 1 | 6 | `eota_bramble_woods` | `bramble_woods` | `boss_beehive` | 8 |
| 2 | 15 | `eota_faultline_ridge` | `faultline_ridge` | `boss_lycanroc` | 11 |
| 3 | 20 | `eota_flyaway_cliffs` | `flyaway_cliffs` | `boss_skarmbliss` | 11 |
| 4 | 25 | `eota_copper_quarry` | `copper_quarry` | `boss_fossil_sinnoh` | 12 |
| 5 | 30 | `eota_thunderstruck_pass` | `thunderstruck_pass` | `boss_plus_minus_2` | 15 |
| 6 | 35 | `eota_veiled_ridge` | `veiled_ridge` | `boss_eclipse` | 17 |
| 7 | 40 | `eota_snowbound_path` | `snowbound_path` | `boss_eeveelution_2` | 19 |
| 8 | 50 | `eota_champions_road` | `champions_road` | `boss_dragon_2` | 24 |
| 9 | 60 | `eota_treacherous_mountain` | `treacherous_mountain` | `boss_trapper` | 21 |
| 10 | 70 | `eota_relic_tower` | `relic_tower` | `boss_celestial` | 14 |
| 11 | 80 | `eota_moonlit_courtyard` | `moonlit_courtyard` | `boss_pink_wall` | 15 |
| 12 | 90 | `eota_secret_garden` | `secret_garden` | `boss_cattle_pair` | 41 |
| 13 | 100 | `eota_guildmaster_trail` | `guildmaster_trail` | `boss_dragon_1` | 31 |

`eota_guildmaster_trail` is the only final entry.  Champion's Road unlocks
Treacherous Mountain and therefore cannot grant final-campaign completion.

The first arena has a Quest-owned deterministic override of Origins
`boss_beehive`: the compact 9x9 authored layout and start formation remain,
the three Combee adds are removed, Vespiquen is the sole level 7 boss, and the
arena projects the same Mystifying Forest tiles used by Bramble Woods. The
importer pins both source and output hashes and is byte-identical across runs.

## Pinned late-game audit

At DumpAsset commit `9d864d1425f002b051e7a54fffc639988d8ef9c9`, no
released Origins zone has a nominal level above 50.  The apparently matching
postgame files are not safe campaign content:

| Nominal level | Pinned candidate | Audit result |
|---:|---|---|
| 60 | `inscribed_cave` | `Released=false`, three test-texture floors, zero regular encounter entries |
| 70 | `the_sky` | `Released=false`, thirty generated floors, zero regular encounter entries |
| 80 | `royal_halls` | `Released=false`, twenty-five generated floors, zero regular encounter entries and 0% EXP |
| 90 | none | no corresponding Origins zone exists |
| 100 | `the_abyss` | `Released=false`, ninety generated floors, zero regular encounter entries, level cap, solo team and empty bag |

Importing those files would create visually generated but largely empty
dungeons.  The campaign instead selects five released zones with populated
map, item, trap and encounter data.

## Deterministic derivative boundary

For the level 60-100 entries, the importer changes only what is necessary for
the persistent-party campaign contract:

- regular `TeamSpawnZoneStep` enemy levels are linearly remapped into
  `50-60`, `60-70`, `70-80`, `80-90` and `90-100` respectively;
- EXP, unrestricted team/bag/money entry and non-level-cap behavior are
  normalized for persistent progression;
- Origins story/script steps are removed;
- an Origins boss map replaces an `end_*` story map or is appended as the
  final main floor.

Species, forms, moves, tactics, encounter floor ranges, item pools, traps,
tilesets, music, layouts and non-scripted optional segments remain from the
pinned source.  Side-segment exits never settle a dungeon; only segment zero
can invoke the campaign completion path.

The same importer guarantees that all thirteen routes award EXP.  Positive
Origins EXP multipliers remain unchanged; only explicit zero/no-EXP source
settings are normalized to 100%.  This prevents Snowbound Path and Champion's
Road from stalling the persistent level curve.

`tools/New-CampaignZones.ps1` pins every source-zone and boss-map SHA-256.
`tools/Test-CampaignZoneImports.ps1` imports twice, compares every generated
byte, validates all thirteen boss termini and verifies the scaled encounter
and persistent-entry contracts.
