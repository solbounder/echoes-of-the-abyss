# Quest architecture

This document describes the schema-v11 persistent campaign.
Earlier seeded-run, rollback, town-rank, relic, artifact and custom reward-move
designs are compatibility-only history and are not production contracts.

## Ownership boundary

PMDO owns characters, active party and Assembly, levels, EXP, moves, HP,
wallet, Bank, inventory, Storage, dungeon unlocks and quicksaves. The Quest
does not mirror those values.

`SV.EOTA.Meta` owns Echohaven progress:

```text
SchemaVersion = 11
SpecialSkillsMigration { Version, State }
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
  RulesVersion, TotalPulls, ConsecutiveDuplicates,
  SubEpicMisses, NonMythicMisses, RecentResults, ReducedFlash,
  PendingReveal {
    RulesVersion, TransactionId, Status,
    FirstPullNumber, Results, NextRevealIndex, GrossPrice, TotalRefund
  }
}
Shop { Stock, RefreshCount }
Missions { BoardSeed, RefreshCount, NextSequence, RankPoints, Rank,
  Active, Completed, Claimed }
Preferences { MissionRewardStyle, MissionPostCompletion, MissionThanks }
NextAttemptSequence / LastSettledAttemptSequence
```

An active expedition has only the compact settlement envelope
`SV.EOTA.Attempt { Sequence, BankAtStart, FloorsCleared, DungeonId, Outcome,
FirstClearEligible, LegacyVictoryApplied, SideReturn }`. `SideReturn` stores
the exact parent floor while a side segment is active and is cleared after the
parent loads or the attempt ends. Native PMDO state remains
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
   Main-route depths are data-generated as 10, 20, ... 130 floors. Reusable
   floor-generator ranges keep those files compact and make later depth edits
   a manifest regeneration rather than a hand-edited map fork.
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

Each main-route boss level is also the active-party level cap for that route.
An active member already at the cap receives exactly one EXP per defeated foe;
uncapped active members and all Assembly members retain their normal EXP path.

The runtime suite proves retained wallet, EXP, item and interest after defeat
and Give Up, then proves the same values after a full PMDC restart. Neither
loss outcome unlocks the next dungeon or grants a token; either may finish an
already-paid construction job.

## Recruitment and town

Xatu performs the saved Resonance Call using `_DATA.Save.Rand` and a stable,
sorted 906-species catalog. It selects rarity first at 60/25/10/4/1 base
weights, renormalized over available tiers, then applies defeat affinity only
inside that tier. Three duplicate results arm a compatible new-species
guarantee; every enabled five-call contains Rare-or-higher; eligible 25- and
100-result streaks force Epic-or-higher and Mythic. Xatu's facility level
limits the pool and level 3 enables the five-call once Rare-or-higher exists.
A batch applies live roster ownership, pity, prices and refunds sequentially,
then persists all results, bounded history and `NextRevealIndex`. A restart
therefore resumes the committed reveal instead of rerolling it. The reveal
itself is staged in the quest-owned `eota_resonance_outer` and
`eota_resonance_deep` chambers, where a ring of five pillars ignites one step
per rarity tier and the recruited species appears as a real ground character;
Epic and Mythic break through into the deeper chamber. That staging is
presentation only. It never rolls, never saves, never consumes `Save.Rand`,
and falls back to the plain dialogue reveal if any staging call fails, so an
interrupted ritual cannot cost the player a committed call. New recruits start at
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

Quest 0.8.6 includes a generated east-wing scaffold using complete copied Base
Town plot patterns. Its earlier visual acceptance is superseded; the imported
user-authored `.rsground` is the production map. Noctowl level 1 is available
from the start for one Expansion Token. The physical board opens only offered
jobs; speaking to Noctowl opens a separate menu whose first entry reaches the
same board, while level 2 adds the route archive. Accepted and completed jobs
live in the top-level Start-menu `Job List`. The deterministic board offers
several simultaneous
normal jobs only in the latest three cleared routes while excluding the newest
story route. Disaster calls target deep challenge/secret routes and pay the
strongest money and item rewards. Rewards are settled automatically on every
return, including failure and Give Up, after Bidoof loss handling. Overflow
goes from the bag to Kangaskhan Storage and is sold for Poké only when both
are full. A persisted pending report makes payout exactly-once even if the
reward presentation is replayed; that presentation can be switched between
original-style and compact in the in-game settings. Mission points advance
the saved rescue rank. Noctowl also exposes the current rank and controls
whether completion asks, returns immediately, or continues, plus whether
client thank-you dialogue is shown. The Start-menu job list uses the engine's
serialized leader-event path and is read-only in dungeons. Mission-floor stair
clones warn before leaving an accepted target behind and default to staying.
Klefki's native appraisal and Kirlia's regular
evolution service are implemented. Croagunk, Combee, Porygon2 and Makuhita are
implemented through bounded native-item, persistent-garden, legal-ability, and
normal level/move-processing contracts. Four callback-free ambient groups are
derived only from `TownDevelopmentPoints` at thresholds 2/5/9/14; they do not
add save fields or callbacks.

Noctowl-unlocked secret routes contain rare deep-floor exclusive items that
increase move PP. Their spawn pools are generated from the route manifest and
never leak into ordinary story routes.

Rainbow and DX Gummis now use a DX-style per-character Special Skill system.
Both permanently raise one random non-capped stat (80% small, 20% large);
Rainbow Gummis additionally roll a uniformly random skill at 20%, while DX
Gummis always roll one. Duplicate rolls are allowed. Every owned PokÃ©mon can
learn all 16 skills but equip at most one. The first learned skill auto-equips;
Spinda's CafÃ© feeds Gummis from bag then Storage and manages later equipment.
Gummis remain usable in dungeons. The equipped skills of active player
PokÃ©mon form one non-stacking team aura; guests benefit but do not contribute,
and reserve members have no dungeon effect.

The 16 runtime effects cover Brawl room scaling, Rapid Bull's-Eyes, Steamroll,
thrown-item power/catch prevention, Blast Control, Defensive and Evasive
Rhythm, Notorious Healing/Fasting/Restoration, Food Finder, Small Stomach,
Wary Walk, PP Pouch, Squeeze Out and XP Boost. Generated room tile states make
Brawl independent of sight range. A narrow RogueEssence action marker lets
Steamroll normalize native resistance and intrinsic elemental immunity or
absorption without bypassing Wonder Guard or status immunities. Damaging
player-team moves and thrown attacks still remove friendly alignment after
confusion modifiers, while beneficial effects retain their native targets.

## Migration

The explicit stepwise migration chain through schema 11 is idempotent. The v10
to v11 step adds rarity-pity counters, bounded history and transaction-scoped
reveal acknowledgement. It copies committed legacy reveals without rerolling,
repricing or moving their reveal cursor. The v9 to v10 step records a retryable
external migration marker. It converts every
legacy colored/Foul Gummi to Rainbow, Wonder Gummis to DX, and removes old IQ
points/unlocks only after a valid Special Skill replacement exists. Bag,
Storage, box storage, held items, player/guest/Assembly rosters and rogue-mode
item/character transfer buffers are reconciled. Reconciliation also runs after
the marker is complete so late transfer merges cannot strand legacy data.
The v8
to v9 step adds the post-completion and thank-you preferences. The v7
to v8 step adds the mission reward presentation preference and persistent
pending reward reports without changing existing offered, accepted or
completed jobs. The v6
to v7 step preserves the former Noctowl archive as level 2 and initializes the
deterministic mission envelope. The v5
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
`98ade2173e9a91fa53a74577975911f3ffc8809b`. It contains the atomic save-handoff
commit `3a65f99f265e17b81c1ea55dc59ae33fbfdcd447`, backward-compatible optional
Storage limits, and a confirmed Quest New Game path that archives only the
active Quest namespace. Stock callers keep unlimited Storage through the
default `-1`; EOTA supplies 64/128/256/-1 according to facility level. It also
exposes runtime contract `3`, accepts all four shoulder buttons for item
multi-select, provides sell-all shoulder chords, and bounds fanfare/audio
volume values. It also provides localized Assembly search and favorites,
protected release rewards, immediate ground-leader switching, Special Skill
room/action states and Lua persistence for rogue-mode character transfers. The Quest
validates the runtime contract at startup. See
[`engine-save-hardening.md`](engine-save-hardening.md).
