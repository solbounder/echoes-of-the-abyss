# Quest architecture

This document describes Quest `0.8.2` and its schema-v6 persistent campaign.
Earlier seeded-run, rollback, town-rank, relic, artifact and custom reward-move
designs are compatibility-only history and are not production contracts.

## Ownership boundary

PMDO owns characters, active party and Assembly, levels, EXP, moves, HP,
wallet, Bank, inventory, Storage, dungeon unlocks and quicksaves. The Quest
does not mirror those values.

`SV.EOTA.Meta` owns Echohaven progress:

```text
SchemaVersion = 6
IntroCompleted / OnboardingVersion / StarterSelectionCompleted
TownDevelopmentPoints / ExpansionTokens / PurchasedExpansionTokens
AbyssSigilUnlocked / TotalVictories
RewardedDungeons
FacilityLevels {
  Kecleon, Xatu, Storage, Bank, Electivire, Audino, Spinda,
  Noctowl, Klefki, Kirlia, Croagunk, Combee, Porygon2, Makuhita, Bibarel
}
Construction { NextSequence, Queue, PendingReveal }
Garden { FloorProgress, ReadyHarvests }
UnlockedSpecies / DefeatAffinity
Recruitment {
  TotalPulls, ConsecutiveDuplicates,
  PendingReveal { FirstPullNumber, Results, NextRevealIndex, GrossPrice, TotalRefund }
}
Shop { Stock, RefreshCount }
NextAttemptSequence / LastSettledAttemptSequence
```

An active expedition has only the compact settlement envelope
`SV.EOTA.Attempt { Sequence, BankAtStart, FloorsCleared, DungeonId, Outcome,
FirstClearEligible, LegacyVictoryApplied }`. Native PMDO state remains
authoritative for everything earned in the dungeon.

## Expedition lifecycle

1. On a fresh save, Xatu asks the player to choose Phantump, Numel or Wimpod.
   Exactly the selected level-5 starter is created as the sole active member;
   the other two are not placed in the Assembly and receive no automatic
   nicknames.
2. Chatot opens the extended native Assembly menu for one to four active
   members, localized search, favorites and protected release for 500 Poké.
3. The board and east path select dungeons. West and north open the bundled
   Friend Areas and list only habitats occupied by the current live roster.
4. `EOTA.Run.Start(dungeonId)` backs up the main save, resets Kecleon's refresh
   counter, allocates an attempt, creates a Ground checkpoint and enters with
   `DungeonStakes.Progress`.
5. PMDO retains levels, EXP, moves and Poké for victory, defeat and Give Up.
   Victory retains every item. On defeat or Give Up, the Quest settlement
   keeps protected item types first and then the most valuable droppable item slots allowed by Bidoof's
   recovery level (`2/4/8/16/unlimited`); key items never count or disappear.
   Selection is deterministic by selling value, then rarity, equipped status,
   and stable item ID. Inventory order and RNG never choose the survivors.
6. Every boss clear records a victory and unlocks the successor dungeon. The
   first clear of each dungeon grants exactly one Expansion Token;
   `RewardedDungeons` prevents repeat-farming that token.
7. Every settled expedition outcome completes at most the oldest queued
   construction job. Tokens and successor unlocks remain victory-only. A saved
   `PendingReveal` blocks a second completion until the player has seen and
   acknowledged the first.
8. Hub entry reconciles victory effects and Bank interest exactly once, clears
   the attempt and saves with a prior backup.

The runtime suite proves retained wallet, EXP, item and interest after defeat
and Give Up, then proves the same values after a full PMDC restart. Neither
loss outcome unlocks the next dungeon or grants a token; either may finish an
already-paid construction job.

## Recruitment and town

Xatu performs the saved Resonance Call using `_DATA.Save.Rand`, a stable sorted
906-species catalog, campaign-gated availability, affinity weights, fourth-call
pity and rarity-based duplicate Poké refunds. Xatu's facility level limits the
available pool; level 3 additionally enables a five-call batch. A batch applies
live roster ownership, pity, prices and refunds sequentially, then persists all one or five
results plus `NextRevealIndex`. A restart therefore resumes the committed reveal
instead of rerolling it. New recruits start at
`clamp(5, 50, next recommended level - 10)` and receive no forced nickname.

Town development is non-linear. `FacilityLevels` is the authority; there is no
global town rank. Every queued facility level costs exactly one Expansion Token,
and projected levels include earlier jobs already in the queue. Jobs use the
stable `State.FACILITY_ORDER`, complete oldest-first, and each completion adds
one point to `TownDevelopmentPoints`. Timburr also sells tokens on the fixed
escalating price curve. Kecleon, Xatu, Storage and Bank have multiple levels. Audino's
three levels grant only the reserve members present at expedition start
20/50/100 percent of their dungeon EXP. Active members always retain 100
percent. The attempt envelope snapshots reserve identity, level and cumulative
EXP, then applies the selected share once at the terminal result; reordered or
new reserve entries are left safe. Spinda uses ordinary food for ordinary EXP;
Electivire exposes only PMDO's regular move functions. No custom reward skill,
relic, artifact or per-floor reward remains reachable.

Quest 0.8.2 includes a generated east-wing scaffold using complete copied Base
Town plot patterns. Its earlier visual acceptance is superseded; the imported
user-authored `.rsground` is the production map. Noctowl's archive, Klefki's native appraisal and Kirlia's regular
evolution service are implemented. Croagunk, Combee, Porygon2 and Makuhita are
implemented through bounded native-item, persistent-garden, legal-ability, and
normal level/move-processing contracts. Four callback-free ambient groups are
derived only from `TownDevelopmentPoints` at thresholds 2/5/9/14; they do not
add save fields or callbacks.

## Migration

The explicit stepwise migration chain through schema 6 is idempotent. The v5
to v6 step replaces the former Audino catch-up build, resets it to level zero
and refunds exactly one invested Expansion Token without changing development
points. The preceding step converts rank-based state into `TownDevelopmentPoints` and
individual facility levels, initializes the construction queue, wraps a pending
single recruitment reveal in the batch envelope, and seeds `RewardedDungeons`
from completed campaign dungeons. Existing saves retain their roster and are
not forced through the new starter prompt. Earlier migration steps still convert
legacy `Echoes` 1:1 to Expansion Tokens and normalize only untouched level-10
default starters to level 5. Customized, renamed or developed characters are
left unchanged. Unknown newer schemas are rejected without mutation.

Legacy settlement parser/journal code remains isolated only to drain an
already-written schema-2 handoff. Production expeditions never create rollback
receipts.

## Runtime patches

The supported EOTA runtime is RogueEssence commit
`422ea2d5f73da40d100d8141aafe80711e7ae7d4`. It contains the atomic save-handoff
commit `3a65f99f265e17b81c1ea55dc59ae33fbfdcd447`, backward-compatible optional
Storage limits, and a confirmed Quest New Game path that archives only the
active Quest namespace. Stock callers keep unlimited Storage through the
default `-1`; EOTA supplies 64/128/256/-1 according to facility level. It also
exposes runtime contract `1`, accepts all four shoulder buttons for item
multi-select, provides sell-all shoulder chords, and bounds fanfare/audio
volume values. It also provides localized Assembly search and favorites,
protected release rewards, and immediate ground-leader switching. The Quest
validates the runtime contract at startup. See
[`engine-save-hardening.md`](engine-save-hardening.md).
