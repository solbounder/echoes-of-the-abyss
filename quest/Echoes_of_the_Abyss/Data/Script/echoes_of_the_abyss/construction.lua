local State = require 'echoes_of_the_abyss.state'

local Construction = {}

Construction.EAST_WING_MIN_DEVELOPMENT = 3
Construction.EAST_WING = {
  Noctowl = true,
  Klefki = true,
  Kirlia = true,
  Croagunk = true,
  Combee = true,
  Porygon2 = true,
  Makuhita = true
}

local function is_integer(value)
  return type(value) == 'number' and math.type(value) == 'integer'
end

local function assert_contracts()
  assert(type(State.FACILITY_ORDER) == 'table' and
    type(State.FACILITY_LIMITS) == 'table',
    'construction requires the schema-v6 facility contracts')
  local seen = {}
  for index = 1, #State.FACILITY_ORDER do
    local id = State.FACILITY_ORDER[index]
    assert(type(id) == 'string' and id ~= '' and seen[id] == nil and
      is_integer(State.FACILITY_LIMITS[id]) and State.FACILITY_LIMITS[id] >= 1,
      'invalid facility contract at position ' .. tostring(index))
    seen[id] = index
  end
  for id in pairs(State.FACILITY_LIMITS) do
    assert(seen[id] ~= nil, 'facility limit is missing from FACILITY_ORDER: ' ..
      tostring(id))
  end
  for id in pairs(Construction.EAST_WING) do
    assert(seen[id] ~= nil, 'east-wing facility is missing from FACILITY_ORDER: ' .. id)
  end
  return seen
end

local FACILITY_INDEX = assert_contracts()

local function assert_meta(meta)
  local valid, err = State.ValidateMeta(meta)
  assert(valid, err)
  return meta
end

local function facility_level(meta, id)
  local level = meta.FacilityLevels[id]
  assert(is_integer(level), 'facility level is missing: ' .. tostring(id))
  return level
end

local function projected_level(meta, id)
  local level = facility_level(meta, id)
  for index = 1, #meta.Construction.Queue do
    local job = meta.Construction.Queue[index]
    if job.FacilityId == id then level = job.ToLevel end
  end
  return level
end

local function inspect_queue(meta, id)
  local order = FACILITY_INDEX[id]
  if order == nil then return false, 'unknown_facility', nil end
  if Construction.EAST_WING[id] and
      meta.TownDevelopmentPoints < Construction.EAST_WING_MIN_DEVELOPMENT then
    return false, 'development_required', {
      FacilityId = id,
      RequiredDevelopment = Construction.EAST_WING_MIN_DEVELOPMENT,
      Order = order
    }
  end

  local current = projected_level(meta, id)
  local maximum = State.FACILITY_LIMITS[id]
  if current >= maximum then
    return false, 'maximum_level', {
      FacilityId = id,
      FromLevel = current,
      ToLevel = nil,
      MaximumLevel = maximum,
      Order = order
    }
  end
  if meta.ExpansionTokens < 1 then
    return false, 'token_required', {
      FacilityId = id,
      FromLevel = current,
      ToLevel = current + 1,
      MaximumLevel = maximum,
      Order = order
    }
  end
  return true, 'ready', {
    FacilityId = id,
    FromLevel = current,
    ToLevel = current + 1,
    MaximumLevel = maximum,
    Order = order
  }
end

function Construction.ProjectedLevel(meta, id)
  assert_meta(meta)
  assert(FACILITY_INDEX[id] ~= nil, 'unknown facility ' .. tostring(id))
  return projected_level(meta, id)
end

function Construction.CanQueue(meta, id)
  assert_meta(meta)
  return inspect_queue(meta, id)
end

function Construction.AvailableUpgrades(meta)
  assert_meta(meta)
  local result = {}
  for index = 1, #State.FACILITY_ORDER do
    local id = State.FACILITY_ORDER[index]
    local ready, reason, offer = inspect_queue(meta, id)
    offer = offer or { FacilityId = id, Order = index }
    offer.Ready = ready
    offer.Reason = reason
    result[#result + 1] = offer
  end
  return result
end

function Construction.QueueUpgrade(meta, id)
  assert_meta(meta)
  local ready, reason, offer = inspect_queue(meta, id)
  if not ready then return false, reason, offer end

  local envelope = meta.Construction
  local job = {
    Sequence = envelope.NextSequence,
    FacilityId = id,
    FromLevel = offer.FromLevel,
    ToLevel = offer.ToLevel
  }
  meta.ExpansionTokens = meta.ExpansionTokens - 1
  envelope.NextSequence = envelope.NextSequence + 1
  envelope.Queue[#envelope.Queue + 1] = job
  assert_meta(meta)
  return true, job
end

Construction.Enqueue = Construction.QueueUpgrade
Construction.Queue = Construction.QueueUpgrade

function Construction.CompleteNext(meta)
  assert_meta(meta)
  local envelope = meta.Construction
  if envelope.PendingReveal ~= nil then
    return false, 'reveal_pending', envelope.PendingReveal
  end
  if #envelope.Queue == 0 then return false, 'queue_empty', nil end

  local job = envelope.Queue[1]
  local current = facility_level(meta, job.FacilityId)
  if current ~= job.FromLevel then return false, 'level_mismatch', job end

  table.remove(envelope.Queue, 1)
  meta.FacilityLevels[job.FacilityId] = job.ToLevel
  meta.TownDevelopmentPoints = meta.TownDevelopmentPoints + 1
  envelope.PendingReveal = job
  assert_meta(meta)
  return true, job
end

function Construction.AcknowledgeReveal(meta, sequence)
  assert_meta(meta)
  local envelope = meta.Construction
  local reveal = envelope.PendingReveal
  if reveal == nil then return false, 'no_pending_reveal', nil end
  if sequence ~= nil and sequence ~= reveal.Sequence then
    return false, 'sequence_mismatch', reveal
  end
  envelope.PendingReveal = nil
  assert_meta(meta)
  return true, reveal
end

return Construction
