local Campaign = require 'echoes_of_the_abyss.campaign'
local Attempt = require 'echoes_of_the_abyss.attempt'
local Recovery = require 'echoes_of_the_abyss.recovery'
local State = require 'echoes_of_the_abyss.state'
local Team = require 'echoes_of_the_abyss.team'
local FacilityContracts = require 'echoes_of_the_abyss.facility_contracts'
local Experience = require 'echoes_of_the_abyss.experience'

local Run = {}

Run.HUB_ZONE = Campaign.HUB_ZONE
Run.HUB_MAP = Campaign.HUB_MAP

function Run.ApplyReserveExp(zone)
  local level = SV.EOTA.Meta.FacilityLevels.Audino
  local percent = FacilityContracts.AUDINO_EXP_PERCENT[level]
  assert(percent ~= nil, 'invalid Audino reserve EXP level')
  -- ExpPercent scales both the active party and the Assembly in PMDO.  Keep
  -- native combat EXP at 100%; Attempt snapshots and scales only the reserve
  -- members when the expedition reaches a terminal result.
  zone.ExpPercent = 100
  PrintInfo('[EOTA] reserve_exp level=' .. tostring(level) ..
    ' percent=' .. tostring(percent) .. ' zone=' ..
    tostring(_ZONE and _ZONE.CurrentZoneID or 'loading'))
  return percent
end

local function assert_start_allowed(dungeon_id)
  State.AssertHubClean()
  Team.EnsureStarters()
  local entry = Campaign.Get(dungeon_id)
  assert(entry ~= nil, 'unknown campaign dungeon ' .. tostring(dungeon_id))
  assert(Campaign.IsUnlocked(dungeon_id),
    'campaign dungeon is not unlocked: ' .. tostring(dungeon_id))
  assert(SV.EOTA.Meta.Recruitment.PendingReveal == nil,
    'reveal the pending Xatu recruitment before starting an adventure')
  -- Construction completion has already been applied at settlement time.
  -- PendingReveal only schedules its hub presentation and must not strand a
  -- save on the route map or block another expedition.
  local _, members = Team.GetSelection()
  assert(#members >= 1 and #members <= Team.MAX_ACTIVE,
    'an adventure requires one to four active team members')
  return entry, members
end

function Run.Start(dungeon_id)
  local entry, members = assert_start_allowed(dungeon_id)
  Recovery.BackupMainSave('start_campaign_dungeon')
  State.ResetShopRefreshCount()
  Attempt.Start(dungeon_id)
  local valid, validation_err = State.ValidateMeta(SV.EOTA.Meta)
  assert(valid, validation_err)

  -- Native Progress preserves levels, EXP, moves and wallet while still using
  -- PMDO's normal quicksave/resume lifecycle. Victory keeps the complete
  -- inventory; the hub settlement applies Bidoof's item recovery capacity to
  -- defeat and Give Up.
  GAME:GroundSave()
  EOTA.ActiveCampaignDungeon = dungeon_id
  PrintInfo('[EOTA] campaign_start dungeon=' .. dungeon_id ..
    ' level=' .. tostring(entry.Level) ..
    ' team=' .. table.concat(members, ',') ..
    ' stakes=progress shop_refresh_reset=true attempt=' ..
    tostring(SV.EOTA.Attempt.Sequence))
  GAME:EnterDungeon(
    dungeon_id,
    0,
    0,
    0,
    RogueEssence.Data.GameProgress.DungeonStakes.Progress,
    true,
    false)
end

function Run.DebugStartAtFloor(dungeon_id, floor_index)
  assert(_DIAG.DevMode == true,
    'campaign floor jump is available only in developer mode')
  assert(type(floor_index) == 'number' and math.type(floor_index) == 'integer' and
    floor_index >= 0, 'campaign floor jump requires a non-negative integer')
  local entry, members = assert_start_allowed(dungeon_id)
  Recovery.BackupMainSave('debug_start_campaign_floor')
  State.ResetShopRefreshCount()
  Attempt.Start(dungeon_id)
  local valid, validation_err = State.ValidateMeta(SV.EOTA.Meta)
  assert(valid, validation_err)
  GAME:GroundSave()
  EOTA.ActiveCampaignDungeon = dungeon_id
  PrintInfo('[EOTA] campaign_debug_start dungeon=' .. dungeon_id ..
    ' floor=' .. tostring(floor_index) .. ' team=' ..
    table.concat(members, ',') .. ' stakes=progress')
  GAME:EnterDungeon(
    dungeon_id,
    0,
    floor_index,
    0,
    RogueEssence.Data.GameProgress.DungeonStakes.Progress,
    true,
    false)
end

function Run.DebugStartAtSegment(dungeon_id, segment_id, map_id)
  assert(_DIAG.DevMode == true,
    'campaign segment jump is available only in developer mode')
  assert(type(segment_id) == 'number' and math.type(segment_id) == 'integer' and
    segment_id > 0, 'campaign segment jump requires a positive segment integer')
  assert(type(map_id) == 'number' and math.type(map_id) == 'integer' and
    map_id >= 0, 'campaign segment jump requires a non-negative map integer')
  local entry, members = assert_start_allowed(dungeon_id)
  Recovery.BackupMainSave('debug_start_campaign_segment')
  State.ResetShopRefreshCount()
  Attempt.Start(dungeon_id)
  -- A direct developer jump has no parent map to observe in EnterSegment.
  -- Seed the deterministic start of the main route as its recovery target.
  Attempt.CaptureSideReturn(dungeon_id, segment_id, 0, 0, 0)
  local valid, validation_err = State.ValidateMeta(SV.EOTA.Meta)
  assert(valid, validation_err)
  GAME:GroundSave()
  EOTA.ActiveCampaignDungeon = dungeon_id
  PrintInfo('[EOTA] campaign_debug_start dungeon=' .. dungeon_id ..
    ' segment=' .. tostring(segment_id) .. ' map=' .. tostring(map_id) ..
    ' team=' .. table.concat(members, ',') .. ' stakes=progress')
  GAME:EnterDungeon(
    dungeon_id,
    segment_id,
    map_id,
    0,
    RogueEssence.Data.GameProgress.DungeonStakes.Progress,
    true,
    false)
end

local function fallback_side_return(dungeon_id, segment_id, fallback)
  assert(type(fallback) == 'table',
    'side segment requires a generated fallback return')
  local parent_segment = tonumber(fallback.Segment)
  local map_id = tonumber(fallback.Map)
  local entry = tonumber(fallback.Entry) or 0
  Attempt.CaptureSideReturn(
    dungeon_id, segment_id, parent_segment, map_id, entry)
  PrintInfo('[EOTA] side_return_fallback dungeon=' .. dungeon_id ..
    ' side=' .. tostring(segment_id) .. ' parent=' ..
    tostring(parent_segment) .. ':' .. tostring(map_id))
end

function Run.EnterSegment(dungeon_id, segment_id, map_id, fallback)
  if segment_id == 0 then
    Attempt.ConfirmSideReturn(dungeon_id, segment_id, map_id)
    return false
  end
  local current = _ZONE ~= nil and _ZONE.CurrentMapID or nil
  if current ~= nil and tonumber(current.Segment) == 0 and
      tonumber(current.ID) ~= nil then
    -- The engine invokes EnterSegment before replacing CurrentMapID.  Resume
    -- on the following parent floor, as promised by the EOTA campaign rules.
    Attempt.CaptureSideReturn(dungeon_id, segment_id,
      tonumber(current.Segment), tonumber(current.ID) + 1, 0)
  elseif Attempt.GetSideReturn(dungeon_id, segment_id) == nil then
    fallback_side_return(dungeon_id, segment_id, fallback)
  end
  return true
end

function Run.ReturnFromSideSegment(dungeon_id, segment_id, fallback)
  local destination = Attempt.GetSideReturn(dungeon_id, segment_id)
  if destination == nil then
    fallback_side_return(dungeon_id, segment_id, fallback)
    destination = Attempt.GetSideReturn(dungeon_id, segment_id)
  end
  assert(destination ~= nil, 'side segment has no return destination')
  PrintInfo('[EOTA] campaign_side_return dungeon=' .. dungeon_id ..
    ' side=' .. tostring(segment_id) .. ' parent=' ..
    tostring(destination.ParentSegment) .. ':' .. tostring(destination.Map))
  GAME:ContinueDungeon(destination.ZoneId, destination.ParentSegment,
    destination.Map, destination.Entry)
  return true
end

function Run.ExitSegment(dungeon_id, result, segment_id, fallback)
  local cleared = RogueEssence.Data.GameProgress.ResultType.Cleared
  if segment_id > 0 and result == cleared then
    return Run.ReturnFromSideSegment(dungeon_id, segment_id, fallback)
  end
  Run.FinishSegment(dungeon_id, result)
  return true
end

function Run.CompleteDungeon(dungeon_id)
  local entry = Campaign.Get(dungeon_id)
  assert(entry ~= nil, 'unknown completed campaign dungeon ' .. tostring(dungeon_id))
  if entry.RouteKind == 'main' and entry.NextId ~= nil and
      not Campaign.IsUnlocked(entry.NextId) then
    GAME:UnlockDungeon(entry.NextId)
    PrintInfo('[EOTA] campaign_unlocked dungeon=' .. entry.NextId ..
      ' reason=boss_clear predecessor=' .. dungeon_id)
  end
  PrintInfo('[EOTA] campaign_boss_cleared dungeon=' .. dungeon_id ..
    ' route=' .. tostring(entry.RouteKind) ..
    ' settlement=pending_hub_reconcile final=' .. tostring(entry.Final == true))
  return entry
end

function Run.FinishSegment(dungeon_id, result)
  local entry = Campaign.Get(dungeon_id)
  assert(entry ~= nil, 'unknown campaign exit ' .. tostring(dungeon_id))
  local cleared = RogueEssence.Data.GameProgress.ResultType.Cleared
  local victory = result == cleared
  if victory then Run.CompleteDungeon(dungeon_id) end
  Experience.RestoreReserveEligibility()
  local outcome = Attempt.Finish(result)

  PrintInfo('[EOTA] campaign_finish dungeon=' .. dungeon_id ..
    ' result=' .. tostring(result) ..
    ' outcome=' .. outcome ..
    ' native_progress=true loss_penalty=' ..
    tostring(outcome == 'death' or outcome == 'abandon'))
  local probe_mode = _DIAG.DevMode == true and
    System.Environment.GetEnvironmentVariable('EOTA_CAMPAIGN_RUNTIME_PROBE') or nil
  local runtime_probe = probe_mode ~= nil and probe_mode ~= ''
  GAME:EndDungeonRun(
    result,
    Run.HUB_ZONE,
    -1,
    Run.HUB_MAP,
    0,
    not runtime_probe,
    victory,
    dungeon_id)
  GAME:EnterZone(Run.HUB_ZONE, -1, Run.HUB_MAP, 0)
end

return Run
