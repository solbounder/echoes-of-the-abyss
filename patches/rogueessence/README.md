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

Patch 0013 adds the optional, presentation-only
`xatu_resonance_archive_v1` capability without changing that contract. Lua
probes it with
`GAME:HasEotaPresentationCapability("xatu_resonance_archive_v1")`, then may
call `UI:OpenXatuResonanceArchive(title, odds, archive)` and
`UI:WaitXatuResonanceArchive()`. The pageable reader owns copied strings only
and cannot reveal cards, roll, award, save, or retain Lua data. A false open
means the Quest uses its complete Lua dialogue fallback.

Patch 0014 turns the first directional press of an immobilized character into
a wait action. A held direction does not repeatedly advance turns. Patch 0015
lets players favorite one throwable from the bag and use it with ZL+ZR. Patch
0016 moves the skill preview to ZL+R so quick throw and preview remain available
at the same time; R alone still cycles the active team leader.
