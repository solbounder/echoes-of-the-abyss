# Xatu's Resonance Call

Xatu's Resonance Call uses a rarity-first draw model. The selected rarity is
rolled before a species is selected. Defeat affinity changes only the relative
chance of species inside that rarity and never changes the rarity rates.

## Rarity rates

| Rarity | Base rate | Accessible marker |
| --- | ---: | --- |
| Common | 60% | gray circle, one pip |
| Uncommon | 25% | green diamond, two pips |
| Rare | 10% | blue triangle, three pips |
| Epic | 4% | violet star, four pips |
| Mythic | 1% | gold crown, five pips |

Tiers that are not yet available in the current campaign pool are removed and
the remaining weights are renormalized. The in-game Resonance Archive displays
the effective rates for the next call, including an active pity floor. It also
shows the complete guarantee rules and the five latest results; longer native
panels use visible left and right pagination.

## Guarantees

- After three consecutive duplicate results, the next compatible call is a
  species the player does not own. If a stronger rarity guarantee has no
  compatible new species, that rarity wins and the new-species guarantee
  remains armed.
- Every explicit five-call transaction contains at least one Rare-or-higher
  result. Five-calls remain unavailable until the campaign pool contains a
  Rare-or-higher species.
- The 25th eligible result without Epic-or-higher is Epic-or-higher.
- The 100th eligible result without Mythic is Mythic.
- A single result can satisfy all compatible guarantees. For example, a new
  Mythic can satisfy the new-species, five-call, Epic and Mythic guarantees.

Epic and Mythic counters pause while their target tiers are not yet present in
the campaign pool. The Archive reports that state instead of advertising an
unfulfillable guarantee.

## Persistence and recovery

Save schema 11 records the two rarity-pity counters, a capped duplicate latch,
up to 100 recent results, and a committed reveal envelope. Price, refunds,
roster changes, counters, history and the complete result batch are saved before
the first animation. A restart can repeat a presentation, but it cannot reroll,
recharge, refund or grant a result twice.

Every reveal acknowledgement names its transaction and pull number. A stale or
duplicate acknowledgement cannot advance to a later card.

Schema-10 saves migrate with both new rarity counters at zero. A committed
legacy reveal is copied without rerolling or repricing and resumes at its
existing reveal index.

## Presentation and accessibility

The patched EOTA runtime exposes the optional presentation capability
`xatu_gacha_ui_v1`. It renders the crystal sequence, rarity escalation,
one-/five-card results and the Archive with PMDO-native menu and renderer
primitives on desktop and Android. Lua owns all game rules and persistent
state.

If the capability or an optional presentation asset is unavailable, the same
committed result is shown through the complete Lua dialogue fallback. Reduced
flash keeps the rarity markers and information while removing escalating
flashes. Its current state and exact effect are visible in the Archive, where
the player can switch it persistently for later calls. Skip or Cancel closes
the remaining presentation only and never changes an already committed
outcome.

The reveal uses a deterministic, renderer-independent text wrapper. This keeps
the native menu available before its labels have completed their first draw
pass and prevents a failed layout from silently selecting the dialogue
fallback. Higher rarities have longer charge and burst stages, a pulsing title,
more resonance lines and increasingly prominent star separators. Those cues
remain visibly distinct even without relying on color alone.

## Money-free runtime preview

Players can select **Preview all rarity animations (free)** in Xatu's menu.
The preview presents synthetic Common, Uncommon, Rare, Epic and Mythic cards,
but never charges money, recruits a Pokémon or changes the save.

Developers can run the same complete sequence automatically.
`tools/Test-XatuGachaRuntime.ps1` installs the working Quest into a chosen
runtime, then asserts that the native UI was used and the save hash did not
change:

```powershell
.\tools\Test-XatuGachaRuntime.ps1 -RuntimeRoot C:\path\to\PMDO
```

The preview is available only in development mode through the
`EOTA_XATU_GACHA_PREVIEW=1` process environment flag. It cannot charge money,
grant a recruit or mutate the campaign save.
