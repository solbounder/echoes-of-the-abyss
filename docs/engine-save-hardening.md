# RogueEssence save-hardening patch

The persistent campaign and release contract require sixteen narrow RogueEssence patches on top of the
locked `v0.8.12` baseline.

## Locked patch

| Field | Value |
|---|---|
| Repository | `C:\src\pmd-eota\upstream\PMDODump\PMDC\RogueEssence` |
| Baseline | `4961b2271bb0cace74f40f6a85e799e8e4848ace` |
| Save patch | `3a65f99f265e17b81c1ea55dc59ae33fbfdcd447` |
| Storage patch | `0f27e2fd13d06ab454028a9ebd232dcb0fd4ef45` |
| Quest New Game patch | `8757c8b577ef716deef7504889133995d98d87b7` |
| Ground Editor patch | `5630d2ca491deed1ce4828d564fc1ddab61694c1` |
| Runtime contract patch | `fb9503846be7f468439042d322e439e0722ea055` |
| Shoulder multi-select patch | `a1a95e0e448feb373dcee5b4140327fe9c8de63e` |
| Audio volume bounds patch | `8c874aa1b0407e9d05f4787403e778c47762e528` |
| Assembly and ground-leader patch | `422ea2d5f73da40d100d8141aafe80711e7ae7d4` |
| Widescreen sidebar patch | `eb7079a0a7b66e84c0c28c1cf72a760564e7a817` |
| Sidebar contract patch | `c2035bec7cb9a69796588d17daa45ba072e9b3da` |
| Sidebar polish patch | `2fe7b5b23f34e3f735047ec64f34bb03f59a5144` |
| Special Skill runtime patch | `98ade2173e9a91fa53a74577975911f3ffc8809b` |
| Xatu Resonance Archive patch | `5c145de63e6cec2d63794a234cbbd4899bc7bd9a` |
| Immobilized movement-tap patch | `43aaee1f6aff816cc62374c2fa0b187aabcf94da` |
| Registered throwable shortcut patch | `31698d2bcce91a88062dfc29694a0a486475e36a` |
| Skill-preview binding correction | `b7119150a5157d28a98b70f0e6e6b751b7067b9b` |
| Locked runtime head | `b7119150a5157d28a98b70f0e6e6b751b7067b9b` |
| Resulting tree | `45e217fa6692a58a86bc31c8f219e31102a12463` |
| Portable series | `patches/rogueessence/series.json` |
| Scope | save transaction, Storage limits, Quest New Game, editor, runtime contract, menu shoulders, audio bounds, Assembly, sidebar, Special Skills, Xatu Resonance Archive, immobilized movement taps, registered throwable shortcut |

No Quest serializer contract, map, or combat rule is changed. RogueEssence
adds only backward-compatible
`UI:StorageMenu(maxUnits = -1)` and `GAME:DepositAll(maxUnits = -1)` overloads;
`-1` preserves every other mod's unlimited behavior.

The third patch exposes both Continue and New Game when an active Quest save
exists. New Game requires two confirmations and defers all archival until the
cancelable starter, gender, and name choices have completed. It then copies
the Quest namespace's main save, prior generation, quicksave, pending handoff,
and interrupted write to distinct `.new-game.bak` files before removing the
old live files. The operation is guarded to an active Quest; base-game and
other Quest namespaces are not touched.

The sixth patch lets L, R, ZL, or ZR toggle an item in multi-select menus. In
the sell menu, every left/right shoulder pairing selects all enabled sellable
items across pages while zero-value and key items remain disabled. The seventh
patch prevents fanfare frame overshoot from producing a volume below zero or
above one and clamps the desktop audio backend as a final boundary defense.
The eighth patch adds localized Assembly search and favorites filtering,
protected release for a caller-defined reward, and immediate leader updates
while on a ground map.

Patches nine through eleven add the optional widescreen sidebar and its exact
runtime contract. Patch twelve provides EOTA's Special Skill room and action
markers. Patch thirteen adds the presentation-only
`xatu_resonance_archive_v1` menu capability. It accepts copied scalar strings,
provides bounded text wrapping and paging, and owns no RNG, wallet, roster or
save state. Contract 3 remains unchanged. The ritual presentation itself stays
in Lua and therefore has no engine-side card-reveal implementation.

Patch fourteen treats a new directional press while immobilized as one wait
action without repeating on a held direction. Patch fifteen stores one
favorite throwable by item ID, exposes Favorite/Unfavorite in the bag menu,
and throws the available registered item when ZR is newly pressed while ZL is
held. Patch sixteen moves the skill preview to ZL+R, leaving ZL+ZR dedicated to
quick throw while preserving the normal R-only leader cycle.

## Failure model and protocol

The pinned engine originally archived `QUICKSAVE.rsqs` before the merged
successful adventure was written to `SAVE.rssv`. A power loss in between
therefore removed the resumable run while leaving only the pre-adventure
checkpoint.

The patched cleared-run order is:

1. Serialize the complete merged result to `SAVE.rssv.pending.tmp`.
2. Flush the file through the operating system and rename it to
   `SAVE.rssv.pending`.
3. Finalize and archive the quicksave as the normal replay.
4. Atomically replace `SAVE.rssv` with the prepared file and retain the old
   main save as `SAVE.rssv.bak`.

Startup recovery uses the quicksave as the transaction journal:

- pending plus quicksave: discard pending and resume the adventure;
- valid pending without quicksave: commit the completed result;
- invalid pending without quicksave: quarantine it as `.corrupt` and retain
  the existing main save;
- no pending: load the main save normally, with the one-generation backup as
  a deserialization fallback.

All ordinary main-save writes now use the same write-through temporary file,
atomic replace, and rotating one-generation backup.

## Verification

`tools/Test-EngineSaveTransaction.ps1` compiles the actual production
`SaveTransaction.cs` into a focused child-process harness. The child exits at
four injection points instead of unwinding normally:

- during the pending write;
- after durable prepare but before quicksave archival;
- after quicksave archival but before commit;
- after commit.

It also checks corrupt-pending quarantine and two consecutive atomic backup
rotations. All six cases pass.

`tools/Test-PersistentCampaignRuntime.ps1` additionally proves the integration
in the published win-x64 PMDC client. It loads the authored Bramble Woods boss,
finishes through the regular `Boss.OnUpdate`/`EndSegment` path, and verifies:

- one victory and one Expansion Token;
- `eota_faultline_ridge` unlocked;
- main save and backup present;
- pending and quicksave absent after commit;
- the same state deserializes after PMDC is fully terminated and restarted;
- the unrelated base-game save remains byte-identical.

The same runtime probe now also forces both defeat and Give Up after creating
1,234 Poké, 123 EXP, one Oran Berry and one eligible Bank-interest settlement.
All values survive hub return and a full client restart; interest is paid once,
while no successor dungeon or Expansion Token is granted.

`tools/Test-StorageCapacityPatch.ps1` verifies the 64/128/256/unlimited API
contract, atomic rejection of over-capacity deposits, always-allowed
withdrawals, and occupied/maximum menu display.

`tools/Test-QuestNewGamePatch.ps1` verifies the two-confirmation wiring,
post-choice archive timing, Quest guard, distinct archives, and copy-before-
delete order. `tools/Test-QuestNewGameRuntime.ps1` verifies the live Continue /
New Game menu and that opening its first confirmation does not mutate the
existing save.

`tools/Test-RogueEssencePatchSeries.ps1` creates an isolated local clone at the
official baseline, applies all sixteen patches, checks the exact head and tree,
repeats the application idempotently, and proves a dirty worktree is rejected.

The patch series is therefore required for every EOTA test or release runtime. A
stock PMDO `v0.8.12` binary remains suitable for content inspection but is not
an approved persistent-campaign release runtime.
