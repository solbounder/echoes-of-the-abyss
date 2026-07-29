local State = require 'echoes_of_the_abyss.state'

local cases = 0

local function v5_meta()
  local ok, meta = State.MigrateMeta(nil)
  assert(ok)
  meta.SchemaVersion = 5
  meta.TownDevelopmentPoints = 17
  meta.ExpansionTokens = 4
  return meta
end

local function migrate(meta)
  local ok, migrated, changed, err, effects = State.MigrateMeta(meta)
  assert(ok, err)
  assert(changed and migrated == meta)
  assert(migrated.SchemaVersion == 11)
  assert(migrated.FacilityLevels.Audino == 0)
  assert(migrated.TownDevelopmentPoints == 17)
  assert(State.ValidateMeta(migrated))
  return migrated, effects
end

local built = v5_meta()
built.FacilityLevels.Audino = 1
local migrated, effects = migrate(built)
assert(migrated.ExpansionTokens == 5 and effects.AudinoReserveExpRefunded)
cases = cases + 1

local pending = v5_meta()
pending.Construction.NextSequence = 2
pending.Construction.PendingReveal = {
  Sequence = 1, FacilityId = 'Audino', FromLevel = 0, ToLevel = 1
}
migrated, effects = migrate(pending)
assert(migrated.ExpansionTokens == 5 and
  migrated.Construction.PendingReveal == nil and
  effects.AudinoReserveExpRefunded)
cases = cases + 1

local queued = v5_meta()
queued.Construction.NextSequence = 5
queued.Construction.Queue = {
  { Sequence = 1, FacilityId = 'Bank', FromLevel = 0, ToLevel = 1 },
  { Sequence = 2, FacilityId = 'Audino', FromLevel = 0, ToLevel = 1 },
  { Sequence = 4, FacilityId = 'Storage', FromLevel = 0, ToLevel = 1 }
}
migrated, effects = migrate(queued)
assert(migrated.ExpansionTokens == 5 and
  #migrated.Construction.Queue == 2 and
  migrated.Construction.Queue[1].FacilityId == 'Bank' and
  migrated.Construction.Queue[2].FacilityId == 'Storage' and
  effects.AudinoReserveExpRefunded)
cases = cases + 1

local combined = v5_meta()
combined.FacilityLevels.Audino = 1
combined.Construction.NextSequence = 2
combined.Construction.PendingReveal = {
  Sequence = 1, FacilityId = 'Audino', FromLevel = 0, ToLevel = 1
}
migrated, effects = migrate(combined)
assert(migrated.ExpansionTokens == 5 and effects.AudinoReserveExpRefunded)
local again_ok, again, again_changed = State.MigrateMeta(migrated)
assert(again_ok and again == migrated and not again_changed and
  again.ExpansionTokens == 5)
cases = cases + 1

local untouched = v5_meta()
migrated, effects = migrate(untouched)
assert(migrated.ExpansionTokens == 4 and not effects.AudinoReserveExpRefunded)
cases = cases + 1

local function v4(rank)
  return {
    SchemaVersion = 4,
    IntroCompleted = true,
    OnboardingVersion = 1,
    TownRank = rank,
    TotalVictories = 0,
    ExpansionTokens = 2,
    PurchasedExpansionTokens = 0,
    FacilityLevels = { Kecleon = 1, Storage = 0, Bank = 0 },
    UnlockedSpecies = { 'chikorita', 'riolu', 'vulpix' },
    DefeatAffinity = {},
    Recruitment = { TotalPulls = 0, ConsecutiveDuplicates = 0 },
    Shop = { Stock = { { ItemId = 'berry_oran', Amount = 1, Price = 80 } },
      RefreshCount = 0 }
  }
end

for rank = 3, 5 do
  local ok, legacy = State.MigrateMeta(v4(rank))
  assert(ok and legacy.SchemaVersion == 11 and
    legacy.TownDevelopmentPoints == math.floor(rank * (rank + 1) / 2) and
    legacy.FacilityLevels.Audino == 0 and
    legacy.ExpansionTokens == (rank >= 4 and 3 or 2))
  cases = cases + 1
end

local maximum_ok, maximum = State.MigrateMeta(v5_meta())
assert(maximum_ok)
maximum.FacilityLevels.Audino = 3
assert(State.ValidateMeta(maximum))
maximum.Construction.NextSequence = 2
maximum.Construction.Queue = {
  { Sequence = 1, FacilityId = 'Audino', FromLevel = 3, ToLevel = 4 }
}
assert(not State.ValidateMeta(maximum))
cases = cases + 1

EOTA_MODULE_HARNESS_RESULT_JSON = '{' ..
  '"schemaVersion":11,' ..
  '"kind":"audino-reserve-exp-v6",' ..
  '"passed":true,' ..
  '"cases":' .. tostring(cases) ..
  '}'
