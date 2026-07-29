require 'origin.common'

local Campaign = require 'echoes_of_the_abyss.campaign'

local MissionBoardMenu = {}
local InputType = luanet.import_type('RogueEssence.FrameInput+InputType')

MissionBoardMenu.RESOURCE_KEYS = {
  'Mission_Menu_Title',
  'Mission_Active_Title',
  'Mission_Menu_List_Entry',
  'Mission_Menu_Header',
  'Mission_Menu_Target',
  'Mission_Menu_Dungeon',
  'Mission_Menu_Floor',
  'Mission_Menu_Class',
  'Mission_Menu_Reward',
  'Mission_Menu_Rescue_Points',
  'Mission_Menu_Status',
  'Mission_Menu_Status_Offered',
  'Mission_Menu_Status_Accepted',
  'Mission_Menu_Status_Completed',
  'Mission_Menu_Shoulder_Keys',
  'Mission_Menu_Controls',
  'Mission_Active_Controls',
  'Mission_Menu_Page_Hint'
}

local STATUS_COLORS = {
  offered = 'FFFF00',
  accepted = '80D8FF',
  completed = '80E080'
}

local function text(key, ...)
  local value = STRINGS.MapStrings[key]
  assert(type(value) == 'string' and value ~= '',
    'missing mission board menu resource ' .. tostring(key))
  return STRINGS:Format(value, ...)
end

local function color(hex, value)
  return '[color=#' .. hex .. ']' .. tostring(value) .. '[color]'
end

local function status_text(job)
  local status = tostring(job.Status)
  local status_color = STATUS_COLORS[status]
  assert(status_color ~= nil, 'invalid mission status ' .. status)
  local key = 'Mission_Menu_Status_' ..
    status:sub(1, 1):upper() .. status:sub(2)
  return color(status_color, text(key))
end

local function class_text(job)
  local extreme = job.Class == 'extreme'
  local value = text(extreme and
    'Mission_Class_Extreme' or 'Mission_Class_Normal')
  return color(extreme and 'FF6060' or 'FFFFFF', value)
end

local function reward_text(reward)
  local money = tonumber(reward.Money) > 0 and
    STRINGS:FormatKey('MONEY_AMOUNT', reward.Money) or nil
  if reward.ItemId == nil then
    return text('Mission_Reward_Money', money)
  end
  local item = RogueEssence.Dungeon.InvItem(
    reward.ItemId, false, reward.Amount):GetDisplayName()
  if money ~= nil then return text('Mission_Reward_Both', money, item) end
  return text('Mission_Reward_Item', item)
end

local function target_name(job)
  return _DATA:GetMonster(job.Target).Name:ToLocal()
end

local function list_label(job, mode)
  local route_color = job.Class == 'extreme' and 'FF6060' or 'FFFFFF'
  local prefix = mode == 'board' and color('FFFF00', '!') or status_text(job)
  return text('Mission_Menu_List_Entry', prefix,
    color(route_color, Campaign.ZoneName(job.ZoneId)), tostring(job.Floor))
end

local function summary_parts(job, mode)
  local menu_key = _DIAG:GetControlString(InputType.Menu)
  local confirm_key = _DIAG:GetControlString(InputType.Confirm)
  local controls
  if mode == 'board' then
    controls = text('Mission_Menu_Controls',
      text('Mission_Menu_Shoulder_Keys'), confirm_key, menu_key)
  else
    controls = text('Mission_Active_Controls', confirm_key, menu_key)
  end
  return {
    Header = color(job.Class == 'extreme' and 'FF6060' or 'FFFF00',
      text('Mission_Menu_Header', tostring(job.Id))),
    Target = text('Mission_Menu_Target', target_name(job)),
    Dungeon = text('Mission_Menu_Dungeon',
      color('FFFF80', Campaign.ZoneName(job.ZoneId))),
    Floor = text('Mission_Menu_Floor', color('FFFF80', tostring(job.Floor))),
    Class = text('Mission_Menu_Class', class_text(job)),
    Reward = text('Mission_Menu_Reward',
      color('80E080', reward_text(job.Reward))),
    Points = text('Mission_Menu_Rescue_Points',
      color('80D8FF', tostring(job.RescuePoints))),
    Status = text('Mission_Menu_Status', status_text(job)),
    Controls = color('A0A0A0', controls),
    MenuKey = menu_key
  }
end

local function summary_pages(job, description, mode)
  local parts = summary_parts(job, mode)
  local full = table.concat({
    parts.Header,
    parts.Target,
    parts.Dungeon,
    parts.Floor,
    parts.Class,
    parts.Reward,
    parts.Points,
    parts.Status,
    '',
    parts.Controls
  }, '\n')
  description:SetAndFormatText(full)
  if description:GetTextSize().Y <= description.Rect.Height then
    return { full }
  end

  local function page_hint(page)
    return color('A0A0A0',
      text('Mission_Menu_Page_Hint', parts.MenuKey, page, 2))
  end
  return {
    table.concat({
      parts.Header,
      parts.Target,
      parts.Dungeon,
      parts.Floor,
      parts.Class,
      parts.Status,
      '',
      page_hint(1)
    }, '\n'),
    table.concat({
      parts.Header,
      parts.Reward,
      parts.Points,
      '',
      parts.Controls,
      '',
      page_hint(2)
    }, '\n')
  }
end

local function valid_default(jobs, default_index)
  assert(type(jobs) == 'table' and #jobs > 0,
    'mission board menu requires at least one job')
  local selected = tonumber(default_index) or 1
  selected = math.floor(selected)
  return math.max(1, math.min(#jobs, selected))
end

function MissionBoardMenu.ValidateResources()
  for _, key in ipairs(MissionBoardMenu.RESOURCE_KEYS) do
    local value = STRINGS.MapStrings[key]
    assert(type(value) == 'string' and value ~= '',
      'missing mission board menu resource ' .. key)
  end
  return true
end

function MissionBoardMenu.BuildMenu(jobs, default_index, mode)
  mode = mode or 'board'
  assert(mode == 'board' or mode == 'active', 'invalid mission menu mode')
  default_index = valid_default(jobs, default_index)
  local context = {
    Result = nil,
    SelectedIndex = default_index,
    SummaryPage = 1,
    SummaryPages = nil
  }
  local menu = nil
  local description = nil
  local toggle_summary = nil
  local options = {}

  local function finish(result)
    context.Result = result
    if menu ~= nil then
      context.SelectedIndex = menu.CurrentChoiceTotal + 1
    end
    _MENU:RemoveMenu()
  end

  for index = 1, #jobs do
    local selected = index
    options[index] = RogueEssence.Menu.MenuElementChoice(
      function()
        finish({ Kind = 'single', Index = selected })
      end,
      true,
      RogueEssence.Menu.MenuText(list_label(jobs[index], mode),
        RogueElements.Loc(2, 1)))
  end

  local function cancel()
    finish({ Kind = 'cancel' })
  end

  local function accept_batch(indices)
    local selected = {}
    for _, zero_index in ipairs(indices) do
      local index = tonumber(zero_index) + 1
      if jobs[index] ~= nil and jobs[index].Status == 'offered' then
        selected[#selected + 1] = index
      end
    end
    if #selected == 0 then return end
    table.sort(selected)
    finish({ Kind = 'batch', Indices = selected })
  end

  local graphics = RogueEssence.Content.GraphicsManager
  local origin = RogueElements.Loc(4, 8)
  local list_width = math.min(168, math.floor(graphics.ScreenWidth * 0.50))
  local title = text(mode == 'board' and
    'Mission_Menu_Title' or 'Mission_Active_Title')
  local array = luanet.make_array(
    RogueEssence.Menu.MenuElementChoice, options)
  local on_menu = function()
    if toggle_summary ~= nil then toggle_summary() end
  end
  if mode == 'board' then
    menu = RogueEssence.Menu.ScriptableMultiPageMenu(
      'EOTA_MISSION_BOARD_MENU',
      origin,
      list_width,
      title,
      array,
      default_index - 1,
      8,
      cancel,
      on_menu,
      true,
      #jobs,
      accept_batch)
  else
    menu = RogueEssence.Menu.ScriptableMultiPageMenu(
      'EOTA_MISSION_ACTIVE_MENU',
      origin,
      list_width,
      title,
      array,
      default_index - 1,
      8,
      cancel,
      on_menu,
      true)
  end

  local summary_left = menu.Bounds.Right + 4
  local summary = RogueEssence.Menu.SummaryMenu(
    'EOTA_MISSION_BOARD_SUMMARY',
    RogueElements.Rect.FromPoints(
      RogueElements.Loc(summary_left, 8),
      RogueElements.Loc(graphics.ScreenWidth - 4,
        graphics.ScreenHeight - 8)))
  description = RogueEssence.Menu.DialogueText('',
    RogueElements.Rect.FromPoints(
      RogueElements.Loc(graphics.MenuBG.TileWidth * 2,
        graphics.MenuBG.TileHeight),
      RogueElements.Loc(
        summary.Bounds.Width - graphics.MenuBG.TileWidth * 2,
        summary.Bounds.Height - graphics.MenuBG.TileHeight * 2)),
    12)
  summary.Elements:Add(description)
  menu.SummaryMenus:Add(summary)

  local function clear_disallowed_marks()
    if mode ~= 'board' then return end
    for index = 1, #jobs do
      if jobs[index].Status ~= 'offered' then
        local choice = menu:GetTotalChoiceAtIndex(index - 1)
        if choice.Selected then choice:SilentSelect(false) end
      end
    end
  end

  local function update_selection()
    clear_disallowed_marks()
    local index = menu.CurrentChoiceTotal + 1
    context.SelectedIndex = index
    context.SummaryPages = summary_pages(jobs[index], description, mode)
    context.SummaryPage = 1
    description:SetAndFormatText(context.SummaryPages[1])
  end

  toggle_summary = function()
    if context.SummaryPages == nil or #context.SummaryPages < 2 then return end
    context.SummaryPage = context.SummaryPage % #context.SummaryPages + 1
    description:SetAndFormatText(
      context.SummaryPages[context.SummaryPage])
    SOUND:PlaySE('Menu/Skip')
  end

  menu.ChoiceChangedFunction = update_selection
  menu.MultiSelectChangedFunction = clear_disallowed_marks
  update_selection()

  context.Menu = menu
  context.Summary = summary
  context.Description = description
  context.ToggleSummary = toggle_summary
  return context
end

function MissionBoardMenu.Select(jobs, default_index, mode)
  local context = MissionBoardMenu.BuildMenu(jobs, default_index, mode)
  UI:SetCustomMenu(context.Menu)
  UI:WaitForChoice()
  return context.Result, context.SelectedIndex
end

return MissionBoardMenu
