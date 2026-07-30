# Changelog

## 0.8.7 - 2026-07-30

- Xatu's Resonance Call is now presented as a staged in-engine ritual instead
  of a single dialogue line. The player is drawn into a chamber where a ring of
  five crystal pillars ignites one step per rarity tier, and the recruited
  species appears as a real character sprite rather than a drawn card.
- Epic and Mythic calls break through into a second, deeper chamber with arcs
  between the pillars and a camera shake. `Ritual.CONFIG.TwoStage = false`
  keeps the whole ritual in the outer chamber.
- Occasionally the ladder stalls one step short before breaking through. The
  variant is derived from the committed result, never from `Save.Rand`, so an
  interrupted reveal replays identically and future pulls are unaffected.
- Duplicates stage as a cold blue echo with no fanfare and no chamber
  transition, so they can never be mistaken for a new species.
- The reveal is skippable, and holding the hurry input speeds it up; both use
  the same inputs as the Abyss route travel skip.
- Recruitment selection, pricing, pity, refunds and the `PendingReveal`
  envelope are unchanged. The ritual is presentation only: it never rolls,
  never saves, and falls back to the previous dialogue reveal if any staging
  call fails.
- New sprites are deterministic recolors of already-vendored decoration sheets
  (`tools/New-RitualRecolors.py`); no new artwork was authored.
- Added `tools/test/ritual_spec.lua`, an offline harness that drives the
  director against engine stubs and proves the staging only touches objects the
  map generator actually places.

- Reworked Xatu's Resonance Call into a rarity-first system with visible
  Common, Uncommon, Rare, Epic and Mythic tiers at 60/25/10/4/1 base rates.
- Added a guaranteed Rare-or-higher result to five-calls, persistent
  Epic-or-higher and Mythic hard pity, and compatible guarantee stacking.
- Added the Resonance Archive with effective live rates, pity progress,
  availability and recent results.
- Added an accessible crystal reveal with five distinct shape/pip markers,
  a visible persistent reduced-effects option, skip support, and a safe Lua
  fallback.
- Added crash-safe schema-11 migration and idempotent reveal
  acknowledgement.
- Added the optional desktop/Android RogueEssence presentation capability
  `xatu_gacha_ui_v1` without changing EOTA runtime contract 3.
