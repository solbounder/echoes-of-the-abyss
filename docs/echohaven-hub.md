# Echohaven Base Town hub

Status on 2026-07-16: the user-authored Ground Editor map is the validated
production layout. The generated east-wing district remains only a reset
scaffold whose earlier visual acceptance was superseded.

## Provenance and authored production map

`eota_echohaven.rsground` is a sanitized Quest-owned composition based on
Origins `base_camp_2`; Origins scripts and `SV.base_town` are never loaded.

| Field | Locked value |
|---|---|
| DumpAsset commit | `9d864d1425f002b051e7a54fffc639988d8ef9c9` |
| Source SHA-256 | `100705198264A9AE4901B3A5D507FFD71129C9DDB28C590F6E7993FF49CFE140` |
| Scaffold SHA-256 | `AC2E13EE998EC62765112C3ECB3D2D817568C7F75DC8D50D02E8CE4F8940BEFF` |
| Authored production SHA-256 | `42F1A1718BE9747A43443B76A0204D4AAB505E4E7AA96F3C2D31E462F7F4F40E` |
| Gameplay/collision/pixels | 46x32 / 138x96 / 1104x768 |
| Entity contract | 18 actions, 3 Touch exits, 4 required passive anchors, 29 NPCs; authored passive props allowed |

The scaffold generator keeps the original core, expands east, and copies
complete authored Base Town plots rather than isolated or guessed sprites. A
plot includes its path connection, hedge/fence frame, counter clearing and
asymmetrical flower/stump dressing. The south edge is resealed with the source
forest pattern. All animation frame times are at least 1. It writes below
`artifacts/echohaven-scaffold/` by default and cannot replace the versioned
map without `-ResetCanonical`. The versioned `.rsground` is manually authored
production data and is imported only through `Import-EchohavenEditorMap.ps1`.

## Services

Every operator is callback-free; only the aligned counter, table, door, board
or chest owns the callback.

| District | Service | Operator |
|---|---|---|
| Core | Resonance Call | Xatu |
| Core | Shop | Kecleon |
| Core | construction | Timburr |
| Core | Assembly | Chatot |
| Core | Storage, Bank, moves | Kangaskhan, Duskull, Electivire |
| Core tables | training, cafe | Audino, Spinda |
| East central table | loss-recovery upgrades | Bidoof |
| East upper row | expedition archive, appraisal | Noctowl, Klefki |
| East lower row | regular evolution | Kirlia |

The mission board and visible west, north and east boundary paths all open the
same expedition selector. The east path was deliberately made functional after
the 16x16 flood-fill found its visible border opening.

The intro begins outside this protected hub on the separate
`eota_intro_clearing` map. It uses the 384x288 ForestCampSecret area with its
original foreground and collision. Celebi and the protagonist leave through
the top forest path on the same track. Its source and runtime copies remain
guarded by the same backup and import discipline as Echohaven.

Celebi is the known owner of the central house and makes it available as the
new guild's hall. After the intro, Celebi stands by the house and well while
Dusknoir guards the north threshold only until Bramble Woods is completed.
The intro temporarily stages Xatu,
Chatot, Timburr, Kecleon, Bidoof, Celebi, and the player in the town center.
Chatot registers the freely chosen team name before the remaining residents
begin addressing the group.
This staging is script owned and does not alter the protected serialized map.
A black transition restores every service operator to the authored stand.

Noctowl lists campaign destinations and completion state. Klefki uses PMDO's
native appraisal flow and Kirlia uses the normal PMDO promotion requirements.
Croagunk, Combee, Porygon2 and Makuhita are functional. Their neutral invisible
service anchors and callback-free operators begin in the southern staging lawn
so authored stands can be styled and repositioned later without changing the
runtime contract.

Twelve additional callback-free characters form four staging groups on the
open eastern lawn. Curious visitors appear at 2 development points, builders at
5, the garden group at 9, and residents at 14. The serialized groups remain
visible in the Ground Editor; `population.lua` hides or reveals them at runtime.

## Authored production acceptance

The imported production map contains 74 decorations, 127 positive animation
timings, 26 GroundObjects and 29 callback-free NPCs. P4 turns the authored
`PlayerHouse` prop into `Assembly_Service`, reserves the former callback as
passive `Post_Office`, and retains `TentSpinda` as the only additional passive
prop. The former scaffold-only stump tables and Bidoof supply stack are
intentionally absent.

A conservative 16x16 flood-fill from the authored `entrance` marker reaches
5,465 actor positions. Every service has at least two interaction positions,
all three expedition exits have an inner approach, and no reachable footprint
touches the perimeter. The user accepted the layout as the provisional P3
visual result on 2026-07-16; the P4 assembly/post-office split then passed the
native full-map, player-view, entity-box and wall-overlay review.

## Superseded scaffold baseline

The generated layout contains 64 decorations and 121 positive animation timing
values. A conservative 16x16 flood-fill reaches all 18
services (minimum three interaction positions each), and zero perimeter
positions. This evidence describes only the rejected scaffold.

The accepted P4 tier-5 full-map capture is in ignored review session
`artifacts/hub-visual-review/20260716-152357-065-tier5-de`. See
[`hub-visual-review.md`](hub-visual-review.md). The former scaffold capture is
retained there only as superseded historical evidence.
