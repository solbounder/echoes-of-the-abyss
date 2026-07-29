require 'origin.services.baseservice'

local SpecialSkills = require 'echoes_of_the_abyss.special_skills'
local IQMenuService = Class('EotaIQMenuService', BaseService)
local OTHERS_MENU = RogueEssence.Menu.MenuLabel.OTHERS_MENU
local IQ_LABEL = 'EOTA_SPECIAL_SKILLS'

local function text(key, ...)
  return STRINGS:FormatKey(key, ...)
end

local function add_members(lines, title_key, members)
  if members == nil then return end
  lines[#lines + 1] = text(title_key)
  for index = 0, members.Count - 1 do
    local member = members[index]
    local equipped = SpecialSkills.Equipped(member)
    local definition = equipped ~= nil and
      SpecialSkills.Definition(equipped) or nil
    local equipped_text = definition ~= nil and text(definition.NameKey) or
      text('MENU_EOTA_SPECIAL_NONE')
    lines[#lines + 1] = text('MENU_EOTA_SPECIAL_MEMBER',
      tostring(member:GetDisplayName(true)),
      tostring(SpecialSkills.LearnedCount(member)),
      tostring(#SpecialSkills.SKILLS), equipped_text)
  end
end

function IQMenuService:initialize()
  BaseService.initialize(self)
end

function IQMenuService:QueueOpen()
  GAME:QueueLeaderEvent(function() self:Show() end)
  RogueEssence.Menu.MenuManager.Instance:ClearMenus()
end

function IQMenuService:Show()
  local team = _DATA ~= nil and _DATA.Save ~= nil and _DATA.Save.ActiveTeam or nil
  if team == nil then return end
  local lines = { text('MENU_EOTA_SPECIAL_TITLE') }
  add_members(lines, 'MENU_EOTA_SPECIAL_ACTIVE', team.Players)
  add_members(lines, 'MENU_EOTA_SPECIAL_RESERVE', team.Assembly)
  UI:WaitShowDialogue(table.concat(lines, '\n'))
end

function IQMenuService:OnAddMenu(menu)
  if menu == nil or menu.Label ~= OTHERS_MENU or
      menu:GetChoiceIndexByLabel(IQ_LABEL) >= 0 then return end
  menu.Choices:Add(RogueEssence.Menu.MenuTextChoice(IQ_LABEL,
    text('MENU_EOTA_SPECIAL_TITLE'),
    function() self:QueueOpen() end))
  menu:SetupTitleAndSummary()
  menu:InitMenu()
end

function IQMenuService:Subscribe(mediator)
  mediator:Subscribe('EotaIQMenuService', EngineServiceEvents.AddMenu,
    function(_, args) self:OnAddMenu(args[0]) end)
end

SCRIPT:AddService('EotaIQMenuService', IQMenuService:new())
return IQMenuService
