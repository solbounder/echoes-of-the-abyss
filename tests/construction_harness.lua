local FACILITY_ORDER = {
  'Kecleon', 'Xatu', 'Storage', 'Bank', 'Electivire', 'Audino', 'Spinda',
  'Noctowl', 'Klefki', 'Kirlia', 'Croagunk', 'Combee', 'Porygon2',
  'Makuhita', 'Bibarel'
}

local FACILITY_LIMITS = {
  Kecleon = 3,
  Xatu = 3,
  Storage = 4,
  Bank = 4,
  Electivire = 1,
  Audino = 3,
  Spinda = 1,
  Noctowl = 2,
  Klefki = 1,
  Kirlia = 1,
  Croagunk = 3,
  Combee = 3,
  Porygon2 = 1,
  Makuhita = 3,
  Bibarel = 4
}

local function is_integer(value)
  return type(value) == 'number' and math.type(value) == 'integer'
end

local validation_calls = 0
local RealState = require 'echoes_of_the_abyss.state'
local FakeState = {
  FACILITY_ORDER = FACILITY_ORDER,
  FACILITY_LIMITS = FACILITY_LIMITS
}

local function valid_job(job)
  return type(job) == 'table' and is_integer(job.Sequence) and job.Sequence >= 1 and
    FACILITY_LIMITS[job.FacilityId] ~= nil and is_integer(job.FromLevel) and
    is_integer(job.ToLevel) and job.ToLevel == job.FromLevel + 1
end

function FakeState.ValidateMeta(meta)
  validation_calls = validation_calls + 1
  if type(meta) ~= 'table' or meta.SchemaVersion ~= 11 or
      not is_integer(meta.ExpansionTokens) or meta.ExpansionTokens < 0 or
      not is_integer(meta.TownDevelopmentPoints) or meta.TownDevelopmentPoints < 0 or
      type(meta.FacilityLevels) ~= 'table' or type(meta.Construction) ~= 'table' then
    return false, 'invalid construction harness meta'
  end
  local projected = {}
  for index = 1, #FACILITY_ORDER do
    local id = FACILITY_ORDER[index]
    local level = meta.FacilityLevels[id]
    if not is_integer(level) or level < 0 or level > FACILITY_LIMITS[id] then
      return false, 'invalid facility level'
    end
    projected[id] = level
  end
  local construction = meta.Construction
  if not is_integer(construction.NextSequence) or construction.NextSequence < 1 or
      type(construction.Queue) ~= 'table' then
    return false, 'invalid construction envelope'
  end
  local previous = 0
  for index = 1, #construction.Queue do
    local job = construction.Queue[index]
    if not valid_job(job) or job.Sequence <= previous or
        job.Sequence >= construction.NextSequence or
        projected[job.FacilityId] ~= job.FromLevel or
        job.ToLevel > FACILITY_LIMITS[job.FacilityId] then
      return false, 'invalid construction queue'
    end
    projected[job.FacilityId] = job.ToLevel
    previous = job.Sequence
  end
  local reveal = construction.PendingReveal
  if reveal ~= nil and (not valid_job(reveal) or
      meta.FacilityLevels[reveal.FacilityId] < reveal.ToLevel or
      reveal.Sequence >= construction.NextSequence) then
    return false, 'invalid construction reveal'
  end
  return true
end

package.loaded['echoes_of_the_abyss.state'] = FakeState
package.loaded['echoes_of_the_abyss.construction'] = nil
local Construction = require 'echoes_of_the_abyss.construction'

local function fresh(tokens, development)
  local levels = {}
  for index = 1, #FACILITY_ORDER do levels[FACILITY_ORDER[index]] = 0 end
  levels.Kecleon = 1
  levels.Xatu = 1
  return {
    SchemaVersion = 11,
    ExpansionTokens = tokens or 0,
    TownDevelopmentPoints = development or 0,
    FacilityLevels = levels,
    Construction = { NextSequence = 1, Queue = {}, PendingReveal = nil }
  }
end

local cases = 0

-- The recovery camp is a core-town service: unlike the future eastern wing,
-- its first improvement must be available on a fresh town with one token.
local recovery_meta = fresh(1, 0)
local recovery_ready, recovery_reason, recovery_offer =
  Construction.CanQueue(recovery_meta, 'Bibarel')
assert(recovery_ready and recovery_reason == 'ready' and
  recovery_offer.FromLevel == 0 and recovery_offer.ToLevel == 1)
cases = cases + 1

local meta = fresh(6, 2)
local available = Construction.AvailableUpgrades(meta)
assert(#available == #FACILITY_ORDER)
for index = 1, #available do
  assert(available[index].FacilityId == FACILITY_ORDER[index] and
    available[index].Order == index, 'facility offers lost stable state order')
end
cases = cases + 1

local ready, reason, noctowl = Construction.CanQueue(meta, 'Noctowl')
assert(ready and reason == 'ready' and noctowl.FromLevel == 0 and
  noctowl.ToLevel == 1 and meta.ExpansionTokens == 6)
cases = cases + 1

local queued, first = Construction.QueueUpgrade(meta, 'Kecleon')
assert(queued and first.Sequence == 1 and first.FromLevel == 1 and
  first.ToLevel == 2 and meta.ExpansionTokens == 5 and
  meta.FacilityLevels.Kecleon == 1 and Construction.ProjectedLevel(meta, 'Kecleon') == 2)
cases = cases + 1

queued, second = Construction.QueueUpgrade(meta, 'Kecleon')
assert(queued and second.Sequence == 2 and second.FromLevel == 2 and
  second.ToLevel == 3 and meta.ExpansionTokens == 4 and
  Construction.ProjectedLevel(meta, 'Kecleon') == 3)
ready, reason = Construction.CanQueue(meta, 'Kecleon')
assert(not ready and reason == 'maximum_level' and meta.ExpansionTokens == 4)
cases = cases + 1

queued, third = Construction.Enqueue(meta, 'Storage')
assert(queued and third.Sequence == 3 and third.FacilityId == 'Storage' and
  #meta.Construction.Queue == 3 and meta.ExpansionTokens == 3)
cases = cases + 1

local completed, reveal = Construction.CompleteNext(meta)
assert(completed and reveal.Sequence == 1 and meta.FacilityLevels.Kecleon == 2 and
  meta.TownDevelopmentPoints == 3 and #meta.Construction.Queue == 2 and
  meta.Construction.Queue[1].Sequence == 2 and
  meta.Construction.PendingReveal.Sequence == 1)
cases = cases + 1

local before_development = meta.TownDevelopmentPoints
completed, reason, reveal = Construction.CompleteNext(meta)
assert(not completed and reason == 'reveal_pending' and reveal.Sequence == 1 and
  meta.TownDevelopmentPoints == before_development and #meta.Construction.Queue == 2)
cases = cases + 1

local acknowledged
acknowledged, reason = Construction.AcknowledgeReveal(meta, 99)
assert(not acknowledged and reason == 'sequence_mismatch' and
  meta.Construction.PendingReveal.Sequence == 1)
acknowledged, reveal = Construction.AcknowledgeReveal(meta, 1)
assert(acknowledged and reveal.Sequence == 1 and meta.Construction.PendingReveal == nil)
cases = cases + 1

completed, reveal = Construction.CompleteNext(meta)
assert(completed and reveal.Sequence == 2 and meta.FacilityLevels.Kecleon == 3 and
  meta.TownDevelopmentPoints == 4 and #meta.Construction.Queue == 1)
assert(Construction.AcknowledgeReveal(meta, 2))
cases = cases + 1

queued, reveal = Construction.Queue(meta, 'Noctowl')
assert(queued and reveal.Sequence == 4 and reveal.FromLevel == 0 and
  reveal.ToLevel == 1 and meta.ExpansionTokens == 2 and
  meta.FacilityLevels.Noctowl == 0)
cases = cases + 1

completed, reveal = Construction.CompleteNext(meta)
assert(completed and reveal.Sequence == 3 and reveal.FacilityId == 'Storage' and
  meta.FacilityLevels.Storage == 1 and meta.FacilityLevels.Noctowl == 0 and
  meta.TownDevelopmentPoints == 5 and #meta.Construction.Queue == 1)
cases = cases + 1

assert(Construction.AcknowledgeReveal(meta, 3))
completed, reveal = Construction.CompleteNext(meta)
assert(completed and reveal.Sequence == 4 and reveal.FacilityId == 'Noctowl' and
  meta.FacilityLevels.Noctowl == 1 and meta.TownDevelopmentPoints == 6 and
  #meta.Construction.Queue == 0)
cases = cases + 1

assert(Construction.AcknowledgeReveal(meta, 4))
queued, reveal = Construction.Queue(meta, 'Noctowl')
assert(queued and reveal.Sequence == 5 and reveal.FromLevel == 1 and
  reveal.ToLevel == 2 and meta.ExpansionTokens == 1)
completed, reveal = Construction.CompleteNext(meta)
assert(completed and reveal.Sequence == 5 and reveal.FacilityId == 'Noctowl' and
  meta.FacilityLevels.Noctowl == 2 and meta.TownDevelopmentPoints == 7)
assert(Construction.AcknowledgeReveal(meta, 5))
cases = cases + 1

completed, reason = Construction.CompleteNext(meta)
assert(not completed and reason == 'queue_empty')
cases = cases + 1

local broke = fresh(0, 3)
ready, reason = Construction.CanQueue(broke, 'Storage')
assert(not ready and reason == 'token_required')
queued, reason = Construction.QueueUpgrade(broke, 'missing')
assert(not queued and reason == 'unknown_facility' and broke.ExpansionTokens == 0 and
  broke.Construction.NextSequence == 1 and #broke.Construction.Queue == 0)
cases = cases + 1

assert(validation_calls >= 20, 'construction module bypassed State.ValidateMeta')
cases = cases + 1

local migrated, real_meta, changed, migration_err = RealState.MigrateMeta(nil)
assert(migrated and changed and migration_err == nil and
  RealState.ValidateMeta(real_meta), 'real schema-v8 fixture is invalid')
real_meta.ExpansionTokens = 2
real_meta.TownDevelopmentPoints = 3
queued, first = Construction.QueueUpgrade(real_meta, 'Croagunk')
assert(queued and first.FromLevel == 0 and first.ToLevel == 1 and
  RealState.ValidateMeta(real_meta),
  'queued construction does not satisfy the real State.ValidateMeta contract')
completed, reveal = Construction.CompleteNext(real_meta)
assert(completed and reveal.FacilityId == 'Croagunk' and
  real_meta.FacilityLevels.Croagunk == 1 and
  real_meta.TownDevelopmentPoints == 4 and RealState.ValidateMeta(real_meta),
  'completed construction does not satisfy the real State.ValidateMeta contract')
assert(Construction.AcknowledgeReveal(real_meta, reveal.Sequence) and
  RealState.ValidateMeta(real_meta),
  'acknowledged construction reveal violates the real schema-v8 contract')
cases = cases + 1

package.loaded['echoes_of_the_abyss.state'] = RealState

EOTA_MODULE_HARNESS_RESULT_JSON = '{' ..
  '"schemaVersion":11,' ..
  '"kind":"construction-v8",' ..
  '"passed":true,' ..
  '"cases":' .. tostring(cases) ..
  '}'
