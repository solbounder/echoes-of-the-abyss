local Campaign = require 'echoes_of_the_abyss.campaign'
local Construction = require 'echoes_of_the_abyss.construction'
local FacilityContracts = require 'echoes_of_the_abyss.facility_contracts'
local Recovery = require 'echoes_of_the_abyss.recovery'
local Salvage = require 'echoes_of_the_abyss.salvage'
local State = require 'echoes_of_the_abyss.state'

local Attempt = {}

local INTEREST = {
  [0] = { Percent = 0, Cap = 0 },
  [1] = { Percent = 0, Cap = 0 },
  [2] = { Percent = 1, Cap = 250 },
  [3] = { Percent = 2, Cap = 750 },
  [4] = { Percent = 3, Cap = 2000 }
}

local function is_integer(value)
  return type(value) == 'number' and math.type(value) == 'integer'
end

function Attempt.Validate(envelope)
  if envelope == nil then return true end
  if type(envelope) ~= 'table' or not is_integer(envelope.Sequence) or
      envelope.Sequence < 1 or not is_integer(envelope.BankAtStart) or
      envelope.BankAtStart < 0 or not is_integer(envelope.FloorsCleared) or
      envelope.FloorsCleared < 0 or type(envelope.DungeonId) ~= 'string' or
      Campaign.Get(envelope.DungeonId) == nil or
      type(envelope.FirstClearEligible) ~= 'boolean' or
      type(envelope.LegacyVictoryApplied) ~= 'boolean' then
    return false, 'attempt envelope is invalid'
  end
  if envelope.Outcome ~= nil and envelope.Outcome ~= 'victory' and
      envelope.Outcome ~= 'death' and envelope.Outcome ~= 'abandon' then
    return false, 'attempt outcome is invalid'
  end
  return true
end

function Attempt.Start(dungeon_id)
  local ok, err = State.Ensure()
  assert(ok, err)
  assert(SV.EOTA.Attempt == nil, 'an expedition attempt is already active')
  assert(Campaign.Get(dungeon_id) ~= nil, 'unknown attempt dungeon')
  local meta = SV.EOTA.Meta
  local sequence = meta.NextAttemptSequence
  local rewarded = false
  for index = 1, #meta.RewardedDungeons do
    if meta.RewardedDungeons[index] == dungeon_id then
      rewarded = true
      break
    end
  end
  meta.NextAttemptSequence = sequence + 1
  SV.EOTA.Attempt = {
    Sequence = sequence,
    BankAtStart = tonumber(_DATA.Save.ActiveTeam.Bank),
    FloorsCleared = 0,
    DungeonId = dungeon_id,
    Outcome = nil,
    FirstClearEligible = not rewarded,
    LegacyVictoryApplied = false
  }
  local valid, validation_err = State.ValidateMeta(meta)
  assert(valid, validation_err)
  return sequence
end

function Attempt.MarkFloorExit(map_name)
  local envelope = SV ~= nil and SV.EOTA ~= nil and SV.EOTA.Attempt or nil
  if envelope == nil or envelope.Outcome ~= nil then return false end
  local valid, err = Attempt.Validate(envelope)
  assert(valid, err)
  local campaign = Campaign.Get(envelope.DungeonId)
  if tostring(map_name) == campaign.BossMap then return false end
  envelope.FloorsCleared = envelope.FloorsCleared + 1
  PrintInfo('[EOTA] attempt_floor_cleared sequence=' ..
    tostring(envelope.Sequence) .. ' floors=' ..
    tostring(envelope.FloorsCleared))
  return true
end

function Attempt.Finish(result)
  local envelope = SV ~= nil and SV.EOTA ~= nil and SV.EOTA.Attempt or nil
  assert(envelope ~= nil, 'expedition finished without an attempt envelope')
  local valid, err = Attempt.Validate(envelope)
  assert(valid, err)
  if envelope.Outcome ~= nil then return envelope.Outcome end
  local result_type = RogueEssence.Data.GameProgress.ResultType
  if result == result_type.Cleared then
    envelope.Outcome = 'victory'
  elseif result == result_type.GaveUp or result == result_type.Escaped then
    envelope.Outcome = 'abandon'
  else
    envelope.Outcome = 'death'
  end
  return envelope.Outcome
end

function Attempt.GetInterest(bank_level, bank_at_start, floors_cleared)
  local rule = INTEREST[bank_level]
  assert(rule ~= nil, 'unsupported bank level')
  if floors_cleared < 1 or rule.Percent == 0 then return 0 end
  return math.min(rule.Cap, math.floor(bank_at_start * rule.Percent / 100))
end

function Attempt.Reconcile()
  local ok, err = State.Ensure()
  assert(ok, err)
  local envelope = SV.EOTA.Attempt
  if envelope == nil then return false, 0 end
  local valid, validation_err = Attempt.Validate(envelope)
  assert(valid, validation_err)
  local meta = SV.EOTA.Meta
  if envelope.Sequence <= meta.LastSettledAttemptSequence then
    SV.EOTA.Attempt = nil
    EOTA.HubNeedsSave = true
    return false, 0
  end
  if envelope.Outcome == nil then
    -- A main save can only see an unfinished envelope if native recovery has
    -- already abandoned its quicksave.  It earned no settlement yet.
    SV.EOTA.Attempt = nil
    EOTA.HubNeedsSave = true
    PrintInfo('[EOTA] unfinished_attempt_discarded sequence=' ..
      tostring(envelope.Sequence))
    return false, 0
  end
  assert(envelope.Sequence < meta.NextAttemptSequence,
    'attempt sequence was never allocated')
  Recovery.BackupMainSave('settle_attempt_' .. tostring(envelope.Sequence))
  local interest = Attempt.GetInterest(
    meta.FacilityLevels.Bank, envelope.BankAtStart, envelope.FloorsCleared)
  if interest > 0 then
    _DATA.Save.ActiveTeam.Bank = _DATA.Save.ActiveTeam.Bank + interest
  end
  local item_recovery = nil
  if envelope.Outcome ~= 'victory' then
    item_recovery = Salvage.Apply(_DATA.Save.ActiveTeam,
      meta.FacilityLevels.Bibarel)
    EOTA.PendingItemRecoveryReport = item_recovery
  end
  local garden_generated = FacilityContracts.AdvanceGarden(meta,
    envelope.FloorsCleared, function(total)
      return _DATA.Save.Rand:Next(total)
    end)
  local victory = nil
  local construction = nil
  if envelope.Outcome == 'victory' and not envelope.LegacyVictoryApplied then
    local campaign = Campaign.Get(envelope.DungeonId)
    victory = State.ApplyBossVictory(meta, envelope.DungeonId,
      campaign.Final == true, envelope.FirstClearEligible)
  end
  -- Timburr promises completion after the next finished expedition, not only
  -- after a successful boss clear. Tokens and campaign unlocks remain
  -- victory-only; construction merely advances time already paid for.
  local completed, reason, job = Construction.CompleteNext(meta)
  construction = {
    Completed = completed,
    Reason = reason,
    Job = job
  }
  meta.LastSettledAttemptSequence = envelope.Sequence
  SV.EOTA.Attempt = nil
  local meta_valid, meta_err = State.ValidateMeta(meta)
  assert(meta_valid, meta_err)
  EOTA.HubNeedsSave = true
  PrintInfo('[EOTA] attempt_settled sequence=' .. tostring(envelope.Sequence) ..
    ' outcome=' .. envelope.Outcome .. ' floors=' ..
    tostring(envelope.FloorsCleared) .. ' interest=' .. tostring(interest) ..
    ' token_awarded=' .. tostring(victory ~= nil and victory.TokenAwarded) ..
    ' garden_generated=' .. tostring(#garden_generated) ..
    ' garden_ready=' .. tostring(#meta.Garden.ReadyHarvests) ..
    ' construction_completed=' ..
    tostring(construction ~= nil and construction.Completed))
  return true, interest, {
    Victory = victory,
    Construction = construction,
    ItemRecovery = item_recovery,
    Garden = {
      Generated = garden_generated,
      FloorProgress = meta.Garden.FloorProgress,
      ReadyHarvests = #meta.Garden.ReadyHarvests
    }
  }
end

return Attempt
