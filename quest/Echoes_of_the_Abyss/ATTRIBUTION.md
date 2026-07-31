# Third-party attribution

Echoes of the Abyss includes a modified map-data layout derived from
Pokémon Mystery Dungeon: Origins. The imported data is limited to the visual
layers, decorations, and collision geometry of the following pinned file:

- Source: `DumpAsset/Data/Ground/base_camp_2.rsground`
- DumpAsset commit: `9d864d1425f002b051e7a54fffc639988d8ef9c9`
- Source size: `3,061,679` bytes
- Source SHA-256: `100705198264A9AE4901B3A5D507FFD71129C9DDB28C590F6E7993FF49CFE140`
- Modification: all Origins story entities, callbacks, markers, and spawners
  were removed; Echoes of the Abyss entities were added under the Quest-owned
  asset ID `eota_echohaven`.

The quest-owned `eota_team_house` and `eota_post_office` interiors retain the
visual layers and collision geometry of two additional Origins ground maps
from the same pinned DumpAsset commit:

- `guild_hut.rsground`, 219,169 bytes, SHA-256
  `F846EBC9F06CCA2120ECF1E84C4F6EB42A39DD0FE3CB00FBCC38954F1BF26954`
- `post_office.rsground`, 200,434 bytes, SHA-256
  `442A490FCFD7EAA604A23BD14EDBDC63D9C2DC89EEC32CF58657590E289689C3`

All Origins story characters, portals, journals, rescue/network behavior,
callbacks, spawners, and save-state dependencies were removed. The remaining
entrances, furniture, Pelipper visuals, and quest-owned interactions are
validated as isolated Echoes of the Abyss assets.

The Quest also contains sanitized zone-data derivatives of these released
Origins dungeons at the same pinned DumpAsset commit:

- `bramble_woods`, `faultline_ridge`, `flyaway_cliffs`, `copper_quarry`
- `thunderstruck_pass`, `veiled_ridge`, `snowbound_path`, `champions_road`
- `treacherous_mountain`, `relic_tower`, `moonlit_courtyard`
- `secret_garden`, `guildmaster_trail`

Their generated Quest IDs use the `eota_` prefix. Origins story/script steps
and story terminal maps are removed, and each main segment ends in a referenced
Origins boss map. The five level-60-through-100 derivatives preserve their
source generators and content pools while regular enemy levels and entry rules
are deterministically adapted for persistent-party progression. Exact source
and boss SHA-256 values are pinned by `tools/New-CampaignZones.ps1`; boss maps,
tiles, music, Pokemon data and other runtime assets are referenced from the
required PMDO installation and are not copied into the Quest delta.

Pokémon Mystery Dungeon: Origins is copyright Audino 2021 and is distributed
under the notice reproduced in `Licenses/PMDO-Origins-LICENSE.txt`. Its
unchanged README and contributor/asset attributions are reproduced in
`Licenses/PMDO-Origins-README.txt` and remain applicable.

Pokémon and associated names and assets belong to their respective owners,
including Nintendo, Creatures Inc., GAME FREAK inc., and Spike Chunsoft.
This attribution does not claim ownership of those materials.

The episode-specific `Content/UI/Title.png` composition is a new project
asset generated with OpenAI's built-in image-generation tool and locally
prepared as a 245x160 transparent PMDO title sheet. It is not copied from the
Origins title image. The Pokemon and Mystery Dungeon word marks remain the
property of their respective owners.

The three intro backgrounds under `Content/BG/eota_intro_abyss_*.dir` are
new project assets generated with OpenAI's built-in image-generation tool.
Their retained source PNG files are under `assets/source/intro`. They contain
no copied PMDO characters, logos, text, or interface elements and were locally
prepared as 320x240 PMDO background sheets.

The Resonance Chamber sprite set under `Content/Object/eota_res_*.dir` contains
no new artwork. Its 30 sheets are deterministic luminance-to-palette recolors
of already-vendored PMDO decoration sheets, produced by
`tools/New-RitualRecolors.py`. Image dimensions, alpha, frame geometry and
animation timing metadata are preserved. The complete source/output SHA-256
table is `tools/ritual-recolors.json`; check mode compares decoded RGBA pixels
plus the exact trailing metadata block and is independent of the PNG encoder.

| Source sheet | Source SHA-256 (prefix) | Generated sheets |
|---|---|---|
| `Content/Object/DR.dir` | `FC75BD72C1BB2988` | `eota_res_altar_*` (6) |
| `Content/Object/MM.dir` | `7F503019AA6E8350` | `eota_res_pillar_*` (6) |
| `Content/Object/bs_lightball.dir` | `6129DB6A267EB30D` | `eota_res_orb_*` (6) |
| `Content/Object/dsc_light.dir` | `4F10E3E59484383F` | `eota_res_halo_*` (6) |
| `Content/Object/ps_bubble.dir` | `95096452D1CD9D5A` | `eota_res_burst_*` (2) |
| `Content/Object/tm_thunder_1.dir` | `61CBE520B035B9E6` | `eota_res_arc_heavy_*` (2) |
| `Content/Object/tm_thunder_5.dir` | `B6D458904242957F` | `eota_res_arc_thin_*` (2) |

The three ritual chambers are quest-owned derivatives of already-vendored
Origins Friend Area maps from the pinned DumpAsset commit:

- `eota_resonance_outer` from `echo_cave.rsground`, SHA-256
  `44BB27AE203794BEACEA4DB02420F80BDB7421464EB25C7BF00484E82F31E90E`;
- `eota_resonance_deep` from `frigid_cavern.rsground`, SHA-256
  `02A62DDF662DF4FAFA72FB7E7D365B7BFAADD9165A4E909531A549F2E297910C`;
- `eota_resonance_urecho` from `dragon_cave.rsground`, SHA-256
  `FC445ED55DCEBEB7AC4C943BFA2586455727521B37AD0F7AEC6F1D80D1C1F9C4`.

The derivatives retain source visuals and collision geometry, remove source
story behavior, and add only passive Quest-owned ritual objects and markers.

The Awakening feature additionally contains five compiled character containers
under `Content/Chara` for Mega Steelix, Mega Tyranitar, Mega Medicham,
Mega Manectric, and Mega Altaria. They are reproducibly generated by
`tools/New-AwakeningSprites.ps1` from PMDO RawAsset commit
`03c80dad937911572f8fb19903771a47956fc696` with form 1 replaced from
SpriteCollab commit `466f853e154ce5e68423794eaef5957541795c08`.
All non-target payloads are verified byte-for-byte against the required PMDO
v0.8.12 installation. The imported form sheets credit baronessfaron,
Pokejavi., JFain, Top_Kec, and Emmuffin. SpriteCollab's CC BY-NC 4.0 license
is reproduced in `Licenses/SpriteCollab-CC-BY-NC-4.0.md`; EOTA distributions
containing these sheets are noncommercial.

The Quest-source package remains a Quest delta for PMDO v0.8.12. It does not
redistribute a runtime, RawAsset source tree, save files, logs, screenshots,
or referenced portrait and tile files. The five scoped compiled character
containers above and already attributed Quest music are explicit exceptions.
The separately produced Windows
overlay includes the EOTA sidecar runtime plus its license and dependency
notices; it never replaces the official PMDO executable or assets. Visual-review
screenshots are local QA artifacts and are not included in either package.
