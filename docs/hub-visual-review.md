# Echohaven hub visual acceptance

Review date: 2026-07-16. Result: **user-authored P4 production map accepted**.

The user-authored layout is the production map. The generated east district is
retained only as a reset scaffold and is not production visual evidence.

## Evidence

Codex launched PMDC visibly in the non-persistent review mode and inspected the
live central view, native 1104x768 full-map capture, entity boxes, and wall
overlay.

| Preview | Session | Accepted capture |
|---|---|---|
| facility fixture 5 | `20260716-152357-065-tier5-de` | `2026-07-16_17-24-08.png` |

The session lives under ignored `artifacts/hub-visual-review/`. The real user
save under `SAVE/MODS/Echoes_of_the_Abyss/SAVE.rssv` was not used. A sibling
`SAVE/Echoes_of_the_Abyss` directory is a legacy namespace and is ignored.

This P4 capture predates the twelve P6 ambient staging NPCs. Their progression
and collision contracts are verified, but their final authored placement will
receive a separate visual pass after the user distributes the four groups.

## Findings

- Chatot is visually adjacent to the orange assembly house. Its cyan entity
  box aligns with the door and the action callback belongs to that prop alone.
- The separate tree-building entrance remains visible as the reserved passive
  post office and no longer owns assembly behavior.
- All thirteen operators remain adjacent to a readable counter, door, table,
  board, or chest; all owners are callback-free.
- The red wall overlay follows buildings, hedges, fences, and the exterior
  forest boundary while leaving the intended paths and service approaches open.
- The accepted capture contains the complete map with no black, transparent,
  or void region. The launcher now rejects both black and transparent missing
  regions in later captures.
- Runtime collision acceptance reached all fourteen services and all three
  expedition approaches with zero reachable perimeter footprints.

## Superseded machine cross-check

The rejected scaffold is 46x32 gameplay fields (138x96 collision cells; 1104x768 px),
with SHA-256
`BF11D996E95C58F4489528459AAEE80EE634F41B8276FD38ECEBE83D2BC58763`.
It contains 18 action targets, three Touch exits, seven callback-free props,
17 callback-free owners, 64 decorations and no spawners. The 16x16 flood-fill
reaches every service and zero perimeter positions.
