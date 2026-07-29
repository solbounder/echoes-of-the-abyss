# Echohaven hub visual review

- Session: `{{SESSION}}`
- Captured UTC: `{{DATE}}`
- Reviewer: `Codex`
- Quest version: `0.8.7`
- Save schema: `5`
- PMDO version: `0.8.12`
- Expected/observed non-persistent core preview fixture: `{{TIER_EXPECTED}}` / `{{TIER_OBSERVED}}`
- Language: `{{LANGUAGE}}`
- Source: `DumpAsset/Data/Ground/base_camp_2.rsground`
- DumpAsset commit: `9d864d1425f002b051e7a54fffc639988d8ef9c9`
- Source SHA-256: `100705198264A9AE4901B3A5D507FFD71129C9DDB28C590F6E7993FF49CFE140`
- Expected dimensions: `46x32 fields / 138x96 collision cells / 1104x768 px`

## Captures

{{SCREENSHOTS}}

## Checklist

- [ ] Clean native full-map overview captured.
- [ ] Normal central-plaza player view and all fourteen action targets captured.
- [ ] Walls overlay shows a closed exterior boundary.
- [ ] Entity/decor boxes align with visible counters, doors, and NPCs.
- [ ] Save and Test reaches Echohaven without a crash or exception.
- [ ] Expected and observed preview fixtures match; no fixture value is written
      to the schema-v6 save.
- [ ] Every NPC is immediately adjacent to its one understandable interaction target.
- [ ] Entrance and all core stations read as one compact town in player view.
- [ ] All four edges and four corners prevent leaving the map.
- [ ] Locked/unlocked facility visibility matches the projected `FacilityLevels`
      of the selected fixture.
- [ ] Thirteen NPC owners are callback-free and visually adjacent to the intended
      counter, door, or table; Abyss Gate remains understandable without an owner.
- [ ] No void areas, overlapping blockers, softlocks, or duplicate interactions are visible.
- [ ] Review notes distinguish implemented east-wing plots from the four
      deliberately deferred stands and ambient visitor population.

## Result

`PENDING`

Notes and follow-ups:

- 
