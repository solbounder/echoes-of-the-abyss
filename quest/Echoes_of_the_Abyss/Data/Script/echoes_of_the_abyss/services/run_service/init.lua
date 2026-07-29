require 'origin.services.baseservice'

local Campaign = require 'echoes_of_the_abyss.campaign'
local Attempt = require 'echoes_of_the_abyss.attempt'
local Boss = require 'echoes_of_the_abyss.boss'
local Defeats = require 'echoes_of_the_abyss.defeats'
local Experience = require 'echoes_of_the_abyss.experience'
local CombatRules = require 'echoes_of_the_abyss.combat_rules'
local SpecialSkillEffects =
  require 'echoes_of_the_abyss.special_skill_effects'
local MissionGuard = require 'echoes_of_the_abyss.mission_guard'
local Recovery = require 'echoes_of_the_abyss.recovery'
local Recruitment = require 'echoes_of_the_abyss.recruitment'
local RecruitmentCatalog = require 'echoes_of_the_abyss.recruitment_catalog'
local State = require 'echoes_of_the_abyss.state'
local Story = require 'echoes_of_the_abyss.story'

local RunService = Class('EotaRunService', BaseService)

function RunService:EnsureState(source)
  local ok, err = State.Ensure()
  if not ok then
    PrintInfo('[EOTA] state_rejected source=' .. source ..
      ' detail=' .. tostring(err))
    return false
  end
  return true
end

function RunService:Subscribe(mediator)
  mediator:Subscribe('EotaRunService', EngineServiceEvents.Init,
    function()
      if _DIAG.DevMode == true and EOTA.GroundGenerator ~= nil and
          EOTA.GroundGenerator.GenerateRequested() then
        return
      end
      if _DIAG.DevMode == true and EOTA.ResonanceGenerator ~= nil and
          EOTA.ResonanceGenerator.GenerateRequested() then
        return
      end
      Campaign.Validate()
      Recruitment.ValidateCatalog(RecruitmentCatalog)
      Recovery.Initialize()
      PrintInfo('[EOTA] campaign_catalog_validated dungeons=' ..
        tostring(#Campaign.DUNGEONS) .. ' lifecycle=native_progress')
      PrintInfo('[EOTA] recruitment_catalog_validated species=' ..
        tostring(RecruitmentCatalog.Count) .. ' sha256=' ..
        RecruitmentCatalog.CanonicalSHA256)
    end)
  mediator:Subscribe('EotaRunService', EngineServiceEvents.NewGame,
    function() self:EnsureState('NewGame') end)
  mediator:Subscribe('EotaRunService', EngineServiceEvents.UpgradeSave,
    function() self:EnsureState('UpgradeSave') end)
  mediator:Subscribe('EotaRunService', EngineServiceEvents.LoadSavedData,
    function() self:EnsureState('LoadSavedData') end)
  mediator:Subscribe('EotaRunService', EngineServiceEvents.SaveData,
    function() self:EnsureState('SaveData') end)
  mediator:Subscribe('EotaRunService', EngineServiceEvents.DungeonMapInit,
    function(_, args)
      Boss.PrepareMap(args[0], args[1])
      Experience.Attach(args[1])
      Defeats.Attach(args[1])
      CombatRules.Attach(args[1])
      SpecialSkillEffects.Attach(args[1])
      MissionGuard.Attach(args[1])
    end)
  mediator:Subscribe('EotaRunService', EngineServiceEvents.DungeonFloorExit,
    function(_, args) Attempt.MarkFloorExit(args[0]) end)
  mediator:Subscribe('EotaRunService', EngineServiceEvents.Update,
    function()
      Boss.OnUpdate()
      Story.Update()
    end)
end

SCRIPT:AddService('EotaRunService', RunService:new())
return RunService
