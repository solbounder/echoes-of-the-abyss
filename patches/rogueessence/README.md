# RogueEssence EOTA patch series

This directory makes the required EOTA runtime reproducible without relying
on an unpublished RogueEssence branch. The numbered patches apply, in order,
to the official RogueEssence commit recorded in `series.json`.

Do not apply or edit these files by hand. `tools/Get-Upstream.ps1` restores the
official recursive submodule graph and calls
`tools/Apply-RogueEssencePatches.ps1`. The helper verifies every patch hash,
uses locked commit metadata, and requires the exact final commit and tree IDs.
`tools/Verify-Upstream.ps1` validates the result again before any build.
Whitespace inside the mail patches is source fidelity and is covered by the
manifest hashes; do not normalize it independently.

When intentionally changing the runtime patch series:

1. start from the locked official baseline in a separate RogueEssence repo;
2. create small reviewable commits with matching author/committer metadata;
3. export the complete series with `git format-patch --no-signature
   --full-index --binary`;
4. update `series.json`, tests, and runtime documentation;
5. prove application twice from a clean PMDODump checkout and rebuild PMDC.

The fourth patch is editor-only: it adds a 50-800% tile-browser zoom, exposes
rectangular tile-sheet stamps, and adds undoable copy/paste stamps for the
active Ground Editor texture layer.

The fifth patch introduces `GAME:GetEotaRuntimeContract()`. Later patches
advance the contract as runtime-only Quest features are added. The current
series exposes contract `3`, which covers the desktop sidebar plus the
Special-Skill room, Steamroll, and save-transfer contracts. The Quest checks
that exact version before loading so stock or mismatched PMDO runtimes fail
early with an actionable installation message.

Patch 0013 adds the optional, presentation-only `xatu_gacha_ui_v1`
capability without changing that contract. Lua probes it with
`GAME:HasEotaPresentationCapability("xatu_gacha_ui_v1")`, then may call
`UI:OpenXatuGacha(mode, title, odds, archive, card1, rarity1, ... card5,
rarity5, reducedFlash)`. All arguments are copied primitive values;
`UI:WaitXatuGacha()` returns only after the menu closes and
`UI:GetXatuGachaIntent()` reports `ack`, `skip`, or `cancel`. A false open
means the worker must use its Lua fallback.

Patch 0014 removes the presentation constructor's dependency on the global
font wrapper, which could still be null when Lua opened the menu, and replaces
it with deterministic bounded wrapping. It also lengthens the reveal cadence
and adds rarity-scaled resonance, burst, title-pulse, and card effects. A
Dev-only five-card runtime preview now proves that the real menu opens and
closes without falling back or mutating the save.
