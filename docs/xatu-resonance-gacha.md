# Xatu's Resonance Call

Xatu's Resonance Call uses the curated `recruitment-pool.csv` as its sole
rarity and drawability authority. The catalog contains 906 structural species,
of which 465 are drawable. A call rolls the rarity first and then selects a
species within that tier; defeat affinity changes only that second selection.

## Rarity rates

| Rarity | Base rate | Accessible marker |
| --- | ---: | --- |
| Common | 50% | gray circle, one pip |
| Uncommon | 25% | green diamond, two pips |
| Rare | 15% | blue triangle, three pips |
| Epic | 6% | violet star, four pips |
| Mythic | 3% | gold crown, five pips |
| Urecho | 1% | prismatic hexagon, six pips |

Unavailable tiers are removed and the remaining direct tier rates are
renormalized. There is no species-weighted rarity pool. The Resonance Archive
shows effective rates, pity state, guarantees and recent results through the
optional engine capability `xatu_resonance_archive_v1`.

## Guarantees and refunds

- Three consecutive duplicates arm the next compatible new-species result.
- Every enabled five-call contains at least one Rare-or-higher result.
- The 25th eligible result without Epic-or-higher is Epic-or-higher.
- The 100th eligible result without Mythic-or-higher is Mythic-or-higher.
- Urecho satisfies both the Epic+ and Mythic+ guarantees.
- Duplicate refunds are 25/35/50/75/100/100 percent from Common through
  Urecho, rounded down to 25 Poké.

## Persistence and recovery

Save schema 11 persists the price, roster change, pity counters, history and
complete result envelope before presentation starts. Each acknowledgement is
bound to its transaction and pull index. On restart, the chamber resumes from
the stored next index; it neither rerolls nor charges, refunds or grants twice.

## Resonance Chambers

Common through Epic use `eota_resonance_outer`, Mythic uses
`eota_resonance_deep`, and Urecho uses `eota_resonance_urecho`. The Urecho
re-ignition beat cycles the five committed crystal colours around the full
ring. The spoiler exemption is keyed only to that named beat; all ordinary
tier presentations reject sprites above the rolled tier.

Reduced Flash replaces bright full-screen flashes with a dark cover. Crystal
count, tier markers, localized text and the covered spawn remain unchanged.
The six-tier Chamber preview is process-local and synthetic: it never consumes
RNG, charges money, recruits, changes pity/history or writes the save.
