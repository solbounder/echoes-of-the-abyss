require 'origin.common'

local Missions = require 'echoes_of_the_abyss.missions'
local Campaign = require 'echoes_of_the_abyss.campaign'
local Experience = require 'echoes_of_the_abyss.experience'

local PresetMultiTeamSpawnerType = luanet.import_type(
  'RogueEssence.LevelGen.PresetMultiTeamSpawner`1')
local PlaceRandomMobsStepType = luanet.import_type(
  'RogueEssence.LevelGen.PlaceRandomMobsStep`1')
local MapEffectStepType = luanet.import_type(
  'RogueEssence.LevelGen.MapEffectStep`1')
local GenderType = luanet.import_type('RogueEssence.Data.Gender')

local function matching_job(zone_context)
  if SV == nil or SV.EOTA == nil or SV.EOTA.Meta == nil or
      SV.EOTA.Meta.Missions == nil then
    return nil
  end
  for index = 1, #SV.EOTA.Meta.Missions.Jobs do
    local job = SV.EOTA.Meta.Missions.Jobs[index]
    if job.Status == 'accepted' and job.ZoneId == zone_context.CurrentZone and
        job.Segment == zone_context.CurrentSegment and
        job.Floor == zone_context.CurrentID + 1 then
      return job
    end
  end
  return nil
end

function ZONE_GEN_SCRIPT.EotaSpawnMissions(zone_context, context, queue, seed, args)
  local context_type = context:GetType()
  if _DATA.Save.Rescue ~= nil and _DATA.Save.Rescue.Rescuing then return end
  local job = matching_job(zone_context)
  if job == nil then return end

  local entry = Campaign.Get(job.ZoneId)
  local team = RogueEssence.LevelGen.SpecificTeamSpawner()
  team.Explorer = true
  local target = RogueEssence.LevelGen.MobSpawn()
  target.BaseForm = RogueEssence.Dungeon.MonsterID(
    job.Target, 0, 'normal', GenderType.Unknown)
  target.Tactic = 'slow_patrol'
  target.Level = RogueElements.RandRange(math.max(1, entry.Level - 3))
  target.SpawnFeatures:Add(PMDC.LevelGen.MobSpawnInteractable(
    RogueEssence.Dungeon.BattleScriptEvent('EotaMissionRescueReached')))
  target.SpawnFeatures:Add(PMDC.LevelGen.MobSpawnLuaTable(
    Serpent.line({ MissionId = job.Id })))
  team.Spawns:Add(target)

  local picker = LUA_ENGINE:MakeGenericType(
    PresetMultiTeamSpawnerType, { context_type }, {})
  picker.Spawns:Add(team)
  local placement = LUA_ENGINE:MakeGenericType(
    PlaceRandomMobsStepType, { context_type }, { picker })
  placement.Ally = true
  placement.Filters:Add(PMDC.LevelGen.RoomFilterConnectivity(
    PMDC.LevelGen.ConnectivityRoom.Connectivity.Main))
  placement.ClumpFactor = 20
  queue:Enqueue(RogueElements.Priority(5, 2, 1), placement)

  local active_effect = RogueEssence.Data.ActiveEffect()
  active_effect.OnMapStarts:Add(-6,
    RogueEssence.Dungeon.SingleCharScriptEvent('DestinationFloor'))
  local note = LUA_ENGINE:MakeGenericType(
    MapEffectStepType, { context_type }, { active_effect })
  queue:Enqueue(RogueElements.Priority(-6), note)
  PrintInfo('[EOTA] mission_spawned id=' .. tostring(job.Id) ..
    ' dungeon=' .. job.ZoneId .. ' floor=' .. tostring(job.Floor))
end

function SINGLE_CHAR_SCRIPT.EotaLevelCapBefore(owner, owner_char, context, args)
  Experience.Before(context.User)
end

function SINGLE_CHAR_SCRIPT.EotaLevelCapAfter(owner, owner_char, context, args)
  Experience.After(context.User)
end

function SINGLE_CHAR_SCRIPT.EotaCombatExpBefore(owner, owner_char, context, args)
  Experience.Before(context.User)
end

function SINGLE_CHAR_SCRIPT.EotaCombatExpAfter(owner, owner_char, context, args)
  Experience.After(context.User)
end

function BATTLE_SCRIPT.EotaMissionRescueReached(owner, owner_char, context, args)
  local table_data = LTBL(context.Target)
  local mission_id = tonumber(table_data.MissionId)
  local job = mission_id ~= nil and Missions.Find(mission_id) or nil
  if job == nil or job.Status ~= 'accepted' then
    context.CancelState.Cancel = true
    return
  end

  local old_direction = context.Target.CharDir
  DUNGEON:CharTurnToChar(context.Target, context.User)
  UI:ResetSpeaker()
  local target_name = _DATA:GetMonster(job.Target).Name:ToLocal()
  UI:ChoiceMenuYesNo(STRINGS:Format(
    RogueEssence.StringKey('DLG_MISSION_RESCUE_ASK'):ToLocal(), target_name), false)
  UI:WaitForChoice()
  if not UI:ChoiceResult() then
    context.Target.CharDir = old_direction
    context.CancelState.Cancel = true
    return
  end

  assert(Missions.MarkCompleted(mission_id),
    'accepted EOTA mission could not be completed')
  local pose = RogueEssence.Dungeon.CharAnimPose(
    context.User.CharLoc, context.User.CharDir, 50, 0)
  DUNGEON:CharSetAction(context.User, pose)
  UI:WaitShowDialogue(STRINGS:Format(
    RogueEssence.StringKey('DLG_MISSION_RESCUE_DONE'):ToLocal(), target_name))
  if Missions.Preferences().MissionThanks then
    UI:SetSpeaker(context.Target)
    UI:WaitShowDialogue(STRINGS:Format(
      RogueEssence.StringKey('DLG_MISSION_RESCUE_THANKS'):ToLocal()))
  end
  TASK:WaitTask(_DUNGEON:ProcessBattleFX(
    context.Target, context.Target, _DATA.SendHomeFX))
  _DUNGEON:RemoveChar(context.Target)
  DUNGEON:CharEndAnim(context.User)
  context.TurnCancel.Cancel = true

  local preference = Missions.PostCompletionPreference()
  local return_now = preference == 'return'
  if preference == 'ask' then
    UI:BeginChoiceMenu(STRINGS:FormatKey(
      'DLG_EOTA_MISSION_RETURN_PROMPT'), {
        {
          STRINGS:FormatKey('DLG_EOTA_MISSION_RETURN_NOW'), true
        },
        {
          STRINGS:FormatKey('DLG_EOTA_MISSION_CONTINUE'), true
        }
      }, 1, 2)
    UI:WaitForChoice()
    return_now = UI:ChoiceResult() == 1
  end
  if return_now then
    local Attempt = require 'echoes_of_the_abyss.attempt'
    local Run = require 'echoes_of_the_abyss.run'
    Attempt.RequestMissionReturn()
    Run.FinishSegment(job.ZoneId,
      RogueEssence.Data.GameProgress.ResultType.Escaped)
  end
end

function SINGLE_CHAR_SCRIPT.EotaMissionStairGuard(owner, owner_char, context, args)
  local current = _ZONE ~= nil and _ZONE.CurrentMapID or nil
  if current == nil then return end
  local jobs = Missions.AcceptedAt(tostring(_ZONE.CurrentZoneID),
    tonumber(current.Segment), tonumber(current.ID) + 1)
  if #jobs == 0 then return end
  UI:ChoiceMenuYesNo(STRINGS:FormatKey(
    'DLG_EOTA_MISSION_STAIR_WARNING', tostring(#jobs)), false)
  UI:WaitForChoice()
  if not UI:ChoiceResult() then
    context.CancelState.Cancel = true
    context.TurnCancel.Cancel = true
  end
end

return true
