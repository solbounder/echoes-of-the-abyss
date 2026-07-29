local State = require 'echoes_of_the_abyss.state'
local Construction = require 'echoes_of_the_abyss.construction'
local Facilities = require 'echoes_of_the_abyss.facilities'

local FacilityUpgradeMenu = {}

FacilityUpgradeMenu.FACILITIES = {}
for index = 1, #State.FACILITY_ORDER do
  local id = State.FACILITY_ORDER[index]
  if id ~= 'Bibarel' then
    FacilityUpgradeMenu.FACILITIES[#FacilityUpgradeMenu.FACILITIES + 1] = id
  end
end

FacilityUpgradeMenu.RESOURCE_KEYS = {
  'Facility_Upgrade_Title', 'Facility_Info_Level', 'Facility_Info_Projected',
  'Facility_Info_Stages', 'Facility_Info_Tokens', 'Facility_Info_Ready',
  'Facility_Info_Max', 'Facility_Info_Development', 'Facility_Info_Token_Required',
  'Facility_Info_Page_Hint', 'Facility_Info_Page_Info',
  'Facility_Info_Page_Stages'
}
for _, id in ipairs(FacilityUpgradeMenu.FACILITIES) do
  FacilityUpgradeMenu.RESOURCE_KEYS[#FacilityUpgradeMenu.RESOURCE_KEYS + 1] =
    'Facility_Name_' .. id
  FacilityUpgradeMenu.RESOURCE_KEYS[#FacilityUpgradeMenu.RESOURCE_KEYS + 1] =
    'Facility_Info_Description_' .. id
  FacilityUpgradeMenu.RESOURCE_KEYS[#FacilityUpgradeMenu.RESOURCE_KEYS + 1] =
    'Facility_Info_Stages_' .. id
end

local function text(key, ...)
  return STRINGS:Format(STRINGS.MapStrings[key], ...)
end

function FacilityUpgradeMenu.ValidateResources()
  for _, key in ipairs(FacilityUpgradeMenu.RESOURCE_KEYS) do
    assert(type(STRINGS.MapStrings[key]) == 'string' and
      #STRINGS.MapStrings[key] >= 2,
      'missing facility upgrade menu resource ' .. key)
  end
  return true
end

function FacilityUpgradeMenu.Describe(id, meta)
  assert(State.FACILITY_LIMITS[id] ~= nil and id ~= 'Bibarel',
    'unknown Praktibalk facility ' .. tostring(id))
  local selected = meta or SV.EOTA.Meta
  local current = selected.FacilityLevels[id]
  local projected = Construction.ProjectedLevel(selected, id)
  local ready, reason, offer = Facilities.CanUpgrade(id, selected)
  return {
    Id = id,
    NameKey = 'Facility_Name_' .. id,
    DescriptionKey = 'Facility_Info_Description_' .. id,
    StagesKey = 'Facility_Info_Stages_' .. id,
    Current = current,
    Projected = projected,
    Maximum = State.FACILITY_LIMITS[id],
    Tokens = selected.ExpansionTokens,
    Ready = ready,
    Reason = reason,
    ToLevel = offer and offer.ToLevel or nil,
    RequiredDevelopment = offer and offer.RequiredDevelopment or nil
  }
end

local function info_summary_text(info, detail_key)
  local lines = {
    '[color=#FFFF00]' .. text(info.NameKey) .. '[color]',
    text('Facility_Info_Level', tostring(info.Current), tostring(info.Maximum))
  }
  if info.Projected ~= info.Current then
    lines[#lines + 1] = text('Facility_Info_Projected', tostring(info.Projected))
  end
  lines[#lines + 1] = ''
  lines[#lines + 1] = text(info.DescriptionKey)
  lines[#lines + 1] = ''
  lines[#lines + 1] = text('Facility_Info_Tokens', tostring(info.Tokens))
  if info.Ready then
    lines[#lines + 1] = text('Facility_Info_Ready', tostring(info.ToLevel))
  elseif info.Reason == 'maximum_level' then
    lines[#lines + 1] = text('Facility_Info_Max')
  elseif info.Reason == 'development_required' then
    lines[#lines + 1] = text('Facility_Info_Development',
      tostring(info.RequiredDevelopment))
  else
    lines[#lines + 1] = text('Facility_Info_Token_Required')
  end
  lines[#lines + 1] = ''
  lines[#lines + 1] = text('Facility_Info_Page_Hint', detail_key,
    text('Facility_Info_Page_Stages'))
  return table.concat(lines, '\n')
end

local function stages_summary_text(info, detail_key)
  local lines = {
    '[color=#FFFF00]' .. text(info.NameKey) .. '[color]',
    text('Facility_Info_Stages'),
    text(info.StagesKey),
    '',
    text('Facility_Info_Page_Hint', detail_key,
      text('Facility_Info_Page_Info'))
  }
  return table.concat(lines, '\n')
end

function FacilityUpgradeMenu.Build(meta)
  FacilityUpgradeMenu.ValidateResources()
  local selected = meta or SV.EOTA.Meta
  local context = { Result = nil, DetailPage = 1 }
  local menu = nil
  local update_summary = nil
  local options = {}
  local function choose(id)
    context.Result = id
    _MENU:RemoveMenu()
  end
  for _, id in ipairs(FacilityUpgradeMenu.FACILITIES) do
    local choice_id = id
    local label = RogueEssence.Menu.MenuText(text('Facility_Name_' .. choice_id),
      RogueElements.Loc(2, 1))
    options[#options + 1] = RogueEssence.Menu.MenuElementChoice(
      function() choose(choice_id) end, true, label)
  end
  local graphics = RogueEssence.Content.GraphicsManager
  local origin = RogueElements.Loc(16, 16)
  local list_width = math.min(152, math.floor(graphics.ScreenWidth * 0.46))
  local refuse = function() choose(nil) end
  local function toggle_details()
    context.DetailPage = context.DetailPage == 1 and 2 or 1
    if update_summary ~= nil then update_summary() end
  end
  menu = RogueEssence.Menu.ScriptableMultiPageMenu(
    'EOTA_FACILITY_UPGRADE_MENU', origin, list_width,
    text('Facility_Upgrade_Title'),
    luanet.make_array(RogueEssence.Menu.MenuElementChoice, options),
    0, 7, refuse, toggle_details, true)

  local summary_left = menu.Bounds.Right + 8
  local summary = RogueEssence.Menu.SummaryMenu('EOTA_FACILITY_UPGRADE_SUMMARY',
    RogueElements.Rect.FromPoints(RogueElements.Loc(summary_left, 16),
      RogueElements.Loc(graphics.ScreenWidth - 16, graphics.ScreenHeight - 16)))
  local description = RogueEssence.Menu.DialogueText('',
    RogueElements.Rect.FromPoints(
      RogueElements.Loc(graphics.MenuBG.TileWidth * 2, graphics.MenuBG.TileHeight),
      RogueElements.Loc(summary.Bounds.Width - graphics.MenuBG.TileWidth * 2,
        summary.Bounds.Height - graphics.MenuBG.TileHeight * 2)), 12)
  summary.Elements:Add(description)
  menu.SummaryMenus:Add(summary)

  local portrait_size = graphics.PortraitSize
  local portrait_top = menu.Bounds.Bottom + 8
  local portrait_box = RogueEssence.Menu.SummaryMenu(
    'EOTA_FACILITY_UPGRADE_PORTRAIT',
    RogueElements.Rect.FromPoints(
      RogueElements.Loc(origin.X, portrait_top),
      RogueElements.Loc(origin.X + portrait_size + graphics.MenuBG.TileWidth * 2,
        portrait_top + portrait_size + graphics.MenuBG.TileHeight * 2)))
  local portrait = RogueEssence.Menu.SpeakerPortrait(
    RogueEssence.Dungeon.MonsterID('timburr', 0, 'normal', Gender.Unknown),
    RogueEssence.Content.EmoteStyle(0),
    RogueElements.Loc(graphics.MenuBG.TileWidth, graphics.MenuBG.TileHeight),
    false)
  portrait_box.Elements:Add(portrait)
  menu.SummaryMenus:Add(portrait_box)

  local detail_key = _DIAG:GetControlString(
    RogueEssence.FrameInput.InputType.Menu)
  update_summary = function()
    local index = menu.CurrentChoiceTotal + 1
    local id = FacilityUpgradeMenu.FACILITIES[index]
    local info = FacilityUpgradeMenu.Describe(id, selected)
    if context.DetailPage == 1 then
      description:SetAndFormatText(info_summary_text(info, detail_key))
    else
      description:SetAndFormatText(stages_summary_text(info, detail_key))
    end
  end
  menu.ChoiceChangedFunction = update_summary
  update_summary()
  context.Menu = menu
  context.Summary = summary
  context.PortraitBox = portrait_box
  context.Portrait = portrait
  context.Description = description
  context.UpdateSummary = update_summary
  context.ToggleDetails = toggle_details
  return context
end

function FacilityUpgradeMenu.Select(meta)
  local context = FacilityUpgradeMenu.Build(meta)
  UI:SetCustomMenu(context.Menu)
  UI:WaitForChoice()
  return context.Result
end

return FacilityUpgradeMenu
