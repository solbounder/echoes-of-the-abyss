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

local function reserve_identity(member)
  return {
    Species = tostring(member.BaseForm.Species),
    Form = tonumber(member.BaseForm.Form),
    Skin = tostring(member.BaseForm.Skin),
    Gender = tostring(member.BaseForm.Gender),
    Nickname = tostring(member.Nickname),
    OriginalUUID = tostring(member.OriginalUUID or ''),
    OriginalTeam = tostring(member.OriginalTeam or ''),
    Discriminator = tonumber(member.Discriminator),
    Level = tonumber(member.Level),
    EXP = tonumber(member.EXP)
  }
end

local function same_form_identity(member, snapshot)
  return tostring(member.BaseForm.Species) == snapshot.Species and
    tonumber(member.BaseForm.Form) == snapshot.Form and
    tostring(member.BaseForm.Skin) == snapshot.Skin and
    tostring(member.BaseForm.Gender) == snapshot.Gender
end

local function same_reserve_member(member, snapshot)
  if not same_form_identity(member, snapshot) then return false end
  if snapshot.OriginalUUID ~= nil and snapshot.OriginalTeam ~= nil and
      snapshot.Discriminator ~= nil then
    return tostring(member.OriginalUUID or '') == snapshot.OriginalUUID and
      tostring(member.OriginalTeam or '') == snapshot.OriginalTeam and
      tonumber(member.Discriminator) == snapshot.Discriminator
  end
  -- Save-compatible fallback for attempts created before stable identity
  -- fields were added to the reserve snapshot.
  return tostring(member.Nickname) == snapshot.Nickname
end

local function cumulative_exp(member)
  local monster = _DATA:GetMonster(member.BaseForm.Species)
  local growth = _DATA:GetGrowth(monster.EXPTable)
  return tonumber(growth.EXPTable[member.Level - 1]) + tonumber(member.EXP), growth
end

function Attempt.SetCumulativeExp(member, total, growth, max_level)
  max_level = tonumber(max_level)
  local level = 1
  while level < max_level and tonumber(growth.EXPTable[level]) <= total do
    level = level + 1
  end
  member.Level = level
  if level >= max_level then member.EXP = 0
  else member.EXP = total - tonumber(growth.EXPTable[level - 1]) end
end

function Attempt.ScaleReserveTotals(start_total, current_total, percent)
  assert(is_integer(start_total) and start_total >= 0,
    'reserve EXP start total is invalid')
  assert(is_integer(current_total) and current_total >= start_total,
    'reserve EXP current total is invalid')
  assert(is_integer(percent) and percent >= 0 and percent <= 100,
    'reserve EXP percent is invalid')
  local earned = current_total - start_total
  local kept = math.floor(earned * percent / 100)
  return start_total + kept, earned, kept
end

local function snapshot_reserve_exp(meta)
  local percent = FacilityContracts.AUDINO_EXP_PERCENT[
    meta.FacilityLevels.Audino]
  assert(percent ~= nil, 'invalid Audino reserve EXP level')
  local members = {}
  local team = _DATA.Save.ActiveTeam
  if team.Assembly ~= nil then
    for index = 0, team.Assembly.Count - 1 do
      members[#members + 1] = reserve_identity(team.Assembly[index])
    end
  end
  return { Percent = percent, Applied = false, Members = members }
end

function Attempt.FindReserveMembers(team)
  local envelope = SV ~= nil and SV.EOTA ~= nil and SV.EOTA.Attempt or nil
  if envelope == nil or envelope.ReserveEXP == nil then return {} end
  team = team or (_DATA.Save ~= nil and _DATA.Save.ActiveTeam or nil)
  if team == nil or team.Assembly == nil then return {} end
  local matches = {}
  local used = {}
  for snapshot_index = 1, #envelope.ReserveEXP.Members do
    local snapshot = envelope.ReserveEXP.Members[snapshot_index]
    for roster_index = 0, team.Assembly.Count - 1 do
      if used[roster_index] ~= true and
          same_reserve_member(team.Assembly[roster_index], snapshot) then
        matches[#matches + 1] = {
          Member = team.Assembly[roster_index],
          Snapshot = snapshot,
          RosterIndex = roster_index
        }
        used[roster_index] = true
        break
      end
    end
  end
  return matches
end

function Attempt.ApplyReserveExp()
  local envelope = SV ~= nil and SV.EOTA ~= nil and SV.EOTA.Attempt or nil
  if envelope == nil or envelope.ReserveEXP == nil or
      envelope.ReserveEXP.Applied then return false, 0 end
  local reserve = envelope.ReserveEXP
  if #reserve.Members == 0 then
    reserve.Applied = true
    return true, 0
  end
  local team = _DATA.Save.ActiveTeam
  assert(team.Assembly ~= nil, 'reserve roster is unavailable')
  local total_earned = 0
  local total_kept = 0
  local matches = Attempt.FindReserveMembers(team)
  local missing = #reserve.Members - #matches
  for index = 1, #matches do
    local member = matches[index].Member
    local snapshot = matches[index].Snapshot
    local current_total, growth = cumulative_exp(member)
    local start_total = tonumber(growth.EXPTable[snapshot.Level - 1]) +
      snapshot.EXP
    if current_total >= start_total then
      local target, earned, kept = Attempt.ScaleReserveTotals(
        start_total, current_total, reserve.Percent)
      Attempt.SetCumulativeExp(member, target, growth, _DATA.Start.MaxLevel)
      total_earned = total_earned + earned
      total_kept = total_kept + kept
    else
      missing = missing + 1
    end
  end
  reserve.Applied = true
  PrintInfo('[EOTA] reserve_exp_applied sequence=' ..
    tostring(envelope.Sequence) .. ' percent=' .. tostring(reserve.Percent) ..
    ' members=' .. tostring(#reserve.Members) .. ' earned=' ..
    tostring(total_earned) .. ' kept=' .. tostring(total_kept) ..
    ' unmatched=' .. tostring(missing))
  return true, total_kept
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
      envelope.Outcome ~= 'death' and envelope.Outcome ~= 'abandon' and
      envelope.Outcome ~= 'mission_return' then
    return false, 'attempt outcome is invalid'
  end
  if envelope.ExitKind ~= nil and envelope.ExitKind ~= 'mission_return' then
    return false, 'attempt exit kind is invalid'
  end
  if envelope.SideReturn ~= nil then
    local side = envelope.SideReturn
    if type(side) ~= 'table' or type(side.ZoneId) ~= 'string' or
        side.ZoneId ~= envelope.DungeonId or
        not is_integer(side.SideSegment) or side.SideSegment < 1 or
        not is_integer(side.ParentSegment) or side.ParentSegment < 0 or
        side.ParentSegment == side.SideSegment or
        not is_integer(side.Map) or side.Map < 0 or
        not is_integer(side.Entry) or side.Entry < 0 then
      return false, 'attempt side return is invalid'
    end
  end
  if envelope.Outcome == 'mission_return' and
      envelope.ExitKind ~= 'mission_return' then
    return false, 'mission return outcome is missing its exit kind'
  end
  if envelope.ReserveEXP ~= nil then
    local reserve = envelope.ReserveEXP
    if type(reserve) ~= 'table' or not is_integer(reserve.Percent) or
        reserve.Percent < 0 or reserve.Percent > 100 or
        type(reserve.Applied) ~= 'boolean' or type(reserve.Members) ~= 'table' then
      return false, 'attempt reserve EXP snapshot is invalid'
    end
    for index = 1, #reserve.Members do
      local member = reserve.Members[index]
      if type(member) ~= 'table' or type(member.Species) ~= 'string' or
          not is_integer(member.Form) or type(member.Skin) ~= 'string' or
          type(member.Gender) ~= 'string' or type(member.Nickname) ~= 'string' or
          (member.OriginalUUID ~= nil and
            type(member.OriginalUUID) ~= 'string') or
          (member.OriginalTeam ~= nil and
            type(member.OriginalTeam) ~= 'string') or
          (member.Discriminator ~= nil and
            not is_integer(member.Discriminator)) or
          not is_integer(member.Level) or member.Level < 1 or
          not is_integer(member.EXP) or member.EXP < 0 then
        return false, 'attempt reserve EXP member is invalid'
      end
    end
  end
  return true
end

function Attempt.Start(dungeon_id)
  local ok, err = State.Ensure()
  assert(ok, err)
  assert(SV.EOTA.Attempt == nil, 'an expedition attempt is already active')
  local route = Campaign.Get(dungeon_id)
  assert(route ~= nil, 'unknown attempt dungeon')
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
    ExitKind = nil,
    FirstClearEligible = route.RouteKind == 'main' and not rewarded,
    LegacyVictoryApplied = false,
    ReserveEXP = snapshot_reserve_exp(meta)
  }
  local valid, validation_err = State.ValidateMeta(meta)
  assert(valid, validation_err)
  return sequence
end

function Attempt.CaptureSideReturn(zone_id, side_segment, parent_segment,
    return_map, entry)
  local envelope = SV ~= nil and SV.EOTA ~= nil and SV.EOTA.Attempt or nil
  if envelope == nil or envelope.Outcome ~= nil then return false end
  assert(zone_id == envelope.DungeonId,
    'side return zone does not match the active expedition')
  local value = {
    ZoneId = zone_id,
    SideSegment = side_segment,
    ParentSegment = parent_segment,
    Map = return_map,
    Entry = entry or 0
  }
  envelope.SideReturn = value
  local valid, err = Attempt.Validate(envelope)
  assert(valid, err)
  PrintInfo('[EOTA] side_return_captured sequence=' ..
    tostring(envelope.Sequence) .. ' side=' .. tostring(side_segment) ..
    ' parent=' .. tostring(parent_segment) .. ':' .. tostring(return_map))
  return true, value
end

function Attempt.GetSideReturn(zone_id, side_segment)
  local envelope = SV ~= nil and SV.EOTA ~= nil and SV.EOTA.Attempt or nil
  if envelope == nil or envelope.Outcome ~= nil then return nil end
  local value = envelope.SideReturn
  if value == nil or value.ZoneId ~= zone_id or
      value.SideSegment ~= side_segment then return nil end
  return value
end

function Attempt.ConfirmSideReturn(zone_id, segment, map_id)
  local envelope = SV ~= nil and SV.EOTA ~= nil and SV.EOTA.Attempt or nil
  local value = envelope ~= nil and envelope.SideReturn or nil
  if value == nil or value.ZoneId ~= zone_id or
      value.ParentSegment ~= segment or value.Map ~= map_id then
    return false
  end
  envelope.SideReturn = nil
  local valid, err = Attempt.Validate(envelope)
  assert(valid, err)
  PrintInfo('[EOTA] side_return_confirmed sequence=' ..
    tostring(envelope.Sequence) .. ' parent=' .. tostring(segment) ..
    ':' .. tostring(map_id))
  return true
end

function Attempt.RequestMissionReturn()
  local envelope = SV ~= nil and SV.EOTA ~= nil and SV.EOTA.Attempt or nil
  assert(envelope ~= nil and envelope.Outcome == nil,
    'mission return requires an active expedition')
  envelope.ExitKind = 'mission_return'
  local valid, err = Attempt.Validate(envelope)
  assert(valid, err)
  PrintInfo('[EOTA] mission_return_requested sequence=' ..
    tostring(envelope.Sequence) .. ' dungeon=' .. envelope.DungeonId)
  return true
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
    envelope.ExitKind = nil
  elseif result == result_type.Escaped and
      envelope.ExitKind == 'mission_return' then
    envelope.Outcome = 'mission_return'
  elseif result == result_type.GaveUp or result == result_type.Escaped then
    envelope.Outcome = 'abandon'
    envelope.ExitKind = nil
  else
    envelope.Outcome = 'death'
    envelope.ExitKind = nil
  end
  envelope.SideReturn = nil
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
  -- EndDungeonRun restores native LevelCap backups before the hub loads.
  -- Applying reserve EXP here avoids mutating the temporary capped roster and
  -- lets the normal save receive the intended Audino share exactly once.
  Attempt.ApplyReserveExp()
  local interest = Attempt.GetInterest(
    meta.FacilityLevels.Bank, envelope.BankAtStart, envelope.FloorsCleared)
  if interest > 0 then
    _DATA.Save.ActiveTeam.Bank = _DATA.Save.ActiveTeam.Bank + interest
  end
  local item_recovery = nil
  if envelope.Outcome == 'death' or envelope.Outcome == 'abandon' then
    item_recovery = Salvage.Apply(_DATA.Save.ActiveTeam,
      meta.FacilityLevels.Bibarel, meta)
    EOTA.PendingItemRecoveryReport = item_recovery
  end
  local first_defeat_help = false
  if envelope.Outcome == 'death' and meta.FirstDefeatHelpClaimed ~= true then
    meta.FirstDefeatHelpClaimed = true
    meta.FirstDefeatHelpPending = true
    _DATA.Save.ActiveTeam.Money = _DATA.Save.ActiveTeam.Money + 500
    first_defeat_help = true
  end
  local garden_generated = FacilityContracts.AdvanceGarden(meta,
    envelope.FloorsCleared, function(total)
      return _DATA.Save.Rand:Next(total)
    end)
  local victory = nil
  local construction = nil
  local route = Campaign.Get(envelope.DungeonId)
  if envelope.Outcome == 'victory' and route.RouteKind == 'main' and
      not envelope.LegacyVictoryApplied then
    victory = State.ApplyBossVictory(meta, envelope.DungeonId,
      route.Final == true, envelope.FirstClearEligible)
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
  local Missions = require 'echoes_of_the_abyss.missions'
  local missions_settled, reward_reports =
    Missions.SettleCompleted(envelope.Sequence, false)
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
    tostring(construction ~= nil and construction.Completed) ..
    ' missions_settled=' .. tostring(missions_settled == true) ..
    ' mission_reports=' .. tostring(#reward_reports))
  return true, interest, {
    Victory = victory,
    Construction = construction,
    ItemRecovery = item_recovery,
    FirstDefeatHelp = first_defeat_help,
    MissionRewards = reward_reports,
    Garden = {
      Generated = garden_generated,
      FloorProgress = meta.Garden.FloorProgress,
      ReadyHarvests = #meta.Garden.ReadyHarvests
    }
  }
end

return Attempt
