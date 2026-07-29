# Legacy v2 migration

Schema v3 replaces the old rollback-based Roguelite lifecycle with PMDO's
native persistent campaign lifecycle.

On the first load of a v1/v2 Quest save, the migration:

- creates and verifies the normal Quest main-save backup before persistence;
- preserves the Abyss Sigil, intro state, legacy town tier, victories, and the
  legacy `Echoes` field (which the v3-to-v4 step converts 1:1 to Expansion Tokens),
  unlocked species, defeat affinity, and recruitment transaction;
- preserves the historical Riolu, Vulpix, and Chikorita unlocks and any
  already-materialized roster members without injecting missing candidates;
- refunds the full recorded price of an old prepared provision package;
- removes the obsolete custom run envelope and retired temporary items;
- removes the three former run-granted moves once, after which Electivire can
  teach them permanently;
- initializes Kecleon's native shop envelope and onboarding version; and
- quarantines an incompatible old quicksave instead of attempting to resume
  it under different stakes.

If a v2 completion marker or write-ahead journal already exists, the retained
legacy reader may settle that one transaction before migration. Schema-v3
adventures never write new settlement markers or journals. The reader can be
removed only after support for pre-v3 saves is deliberately dropped.

Unknown newer schemas are not overwritten.
