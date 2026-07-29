require 'origin.services.baseservice'

local Missions = require 'echoes_of_the_abyss.missions'
local State = require 'echoes_of_the_abyss.state'
local GameManager = luanet.import_type('RogueEssence.GameManager')
local DungeonScene = luanet.import_type('RogueEssence.Dungeon.DungeonScene')

local MissionMenuService = Class('EotaMissionMenuService', BaseService)

local MAIN_MENU_LABEL = RogueEssence.Menu.MenuLabel.MAIN_MENU
local SETTINGS_MENU_LABEL = RogueEssence.Menu.MenuLabel.SETTINGS_MENU
local MISSION_LABEL = 'EOTA_MISSION_LIST'
local SETTINGS_PAGE = 'echoes_of_the_abyss.mission_rewards'

local function valid_meta()
  if SV == nil or SV.EOTA == nil or SV.EOTA.Meta == nil then return false end
  return State.ValidateMeta(SV.EOTA.Meta)
end

local function in_dungeon()
  return GameManager.Instance.CurrentScene == DungeonScene.Instance
end

local function quest_text(key)
  return STRINGS:FormatKey(key)
end

function MissionMenuService:initialize()
  BaseService.initialize(self)
  self.save_preferences_pending = false
end

function MissionMenuService:CanShowMissionList()
  if not valid_meta() then return false end
  return (tonumber(SV.EOTA.Meta.FacilityLevels.Noctowl) or 0) >= 1
end

function MissionMenuService:QueueAcceptedList()
  local read_only = in_dungeon()
  GAME:QueueLeaderEvent(function() Missions.ShowAccepted(read_only) end)
  RogueEssence.Menu.MenuManager.Instance:ClearMenus()
end

function MissionMenuService:InjectMainMenu(menu)
  if menu.Label ~= MAIN_MENU_LABEL or not self:CanShowMissionList() then return end
  if menu:GetChoiceIndexByLabel(MISSION_LABEL) >= 0 then return end

  local team_index = menu:GetChoiceIndexByLabel(RogueEssence.Menu.MenuLabel.MAIN_TEAM)
  if team_index < 0 then return end
  menu.Choices:Insert(team_index + 1, RogueEssence.Menu.MenuTextChoice(
    MISSION_LABEL, quest_text('MENU_EOTA_MISSION_LIST'),
    function() self:QueueAcceptedList() end))
  menu:SetupTitleAndSummary()
  menu:InitMenu()
end

function MissionMenuService:InjectSettings(menu)
  if menu.Label ~= SETTINGS_MENU_LABEL or
      not RogueEssence.Menu.SettingsTitleMenu.InGame or not valid_meta() or
      menu:HasPage(SETTINGS_PAGE) then
    return
  end
  local style = SV.EOTA.Meta.Preferences.MissionRewardStyle
  local default = style == 'compact' and 1 or 0
  local page = menu:AddPage(
    SETTINGS_PAGE, quest_text('MENU_EOTA_SETTINGS_PAGE'))
  page:AddSetting(quest_text('MENU_EOTA_REWARD_STYLE'), {
      quest_text('MENU_EOTA_REWARD_ORIGINAL'),
      quest_text('MENU_EOTA_REWARD_COMPACT')
    }, default,
    function(setting)
      SV.EOTA.Meta.Preferences.MissionRewardStyle =
        setting.CurrentChoice == 1 and 'compact' or 'original'
      self.save_preferences_pending = true
    end)
end

function MissionMenuService:OnAddMenu(menu)
  if menu == nil then return end
  self:InjectMainMenu(menu)
  self:InjectSettings(menu)
end

function MissionMenuService:OnUpdate()
  if self.save_preferences_pending then
    self.save_preferences_pending = false
    if in_dungeon() then
      EOTA.HubNeedsSave = true
    else
      GAME:GroundSave()
    end
  end
end

function MissionMenuService:Subscribe(mediator)
  mediator:Subscribe('EotaMissionMenuService', EngineServiceEvents.AddMenu,
    function(_, args) self:OnAddMenu(args[0]) end)
  mediator:Subscribe('EotaMissionMenuService', EngineServiceEvents.Update,
    function() self:OnUpdate() end)
end

SCRIPT:AddService('EotaMissionMenuService', MissionMenuService:new())
return MissionMenuService
