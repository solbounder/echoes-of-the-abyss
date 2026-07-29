require 'origin.common'

local EvolutionMenu = {}
local InputType = luanet.import_type('RogueEssence.FrameInput+InputType')

EvolutionMenu.RESOURCE_KEYS = {
  'Evolution_Menu_Title',
  'Evolution_Menu_List_Entry',
  'Evolution_Menu_Ready_Tag',
  'Evolution_Menu_Missing_Tag',
  'Evolution_Menu_Header',
  'Evolution_Menu_Current',
  'Evolution_Menu_Level',
  'Evolution_Menu_Target',
  'Evolution_Menu_Conditions',
  'Evolution_Menu_Required_Level',
  'Evolution_Menu_Required_Level_None',
  'Evolution_Menu_Required_Items',
  'Evolution_Menu_Required_Items_None',
  'Evolution_Menu_Price',
  'Evolution_Menu_Status',
  'Evolution_Menu_Status_Ready',
  'Evolution_Menu_Status_Missing',
  'Evolution_Menu_Controls',
  'Evolution_Menu_Page_Hint'
}

local function text(key, ...)
  local value = STRINGS.MapStrings[key]
  assert(type(value) == 'string' and value ~= '',
    'missing evolution menu resource ' .. tostring(key))
  return STRINGS:Format(value, ...)
end

local function color(hex, value)
  return '[color=#' .. hex .. ']' .. tostring(value) .. '[color]'
end

local function condition(value, ready)
  return color(ready and '80E080' or 'FF6060', value)
end

local function species_name(species)
  return _DATA:GetMonster(species).Name:ToLocal()
end

local function item_name(item_id)
  return RogueEssence.Dungeon.InvItem(item_id):GetDisplayName()
end

local function validate_options(options)
  assert(type(options) == 'table' and #options > 0,
    'evolution menu requires at least one option')
  for index = 1, #options do
    local option = options[index]
    assert(type(option) == 'table' and type(option.Result) == 'string' and
      (option.RequiredLevel == nil or
        type(option.RequiredLevel) == 'number') and
      type(option.RequiredItems) == 'table' and
      type(option.ItemsReady) == 'table' and
      #option.RequiredItems == #option.ItemsReady and
      type(option.Price) == 'number' and type(option.Ready) == 'boolean' and
      type(option.LevelReady) == 'boolean',
      'invalid evolution option at index ' .. tostring(index))
    for item_index = 1, #option.RequiredItems do
      assert(type(option.RequiredItems[item_index]) == 'string' and
        type(option.ItemsReady[item_index]) == 'boolean',
        'invalid evolution item requirement at option ' .. tostring(index))
    end
  end
end

local function valid_default(options, default_index)
  local selected = tonumber(default_index) or 1
  selected = math.floor(selected)
  return math.max(1, math.min(#options, selected))
end

local function money_ready(option)
  return tonumber(GAME:GetPlayerMoney()) >= tonumber(option.Price)
end

local function overall_ready(option)
  return option.Ready == true and money_ready(option)
end

local function list_label(option)
  local tag = overall_ready(option) and
    color('80E080', text('Evolution_Menu_Ready_Tag')) or
    color('FF6060', text('Evolution_Menu_Missing_Tag'))
  return text('Evolution_Menu_List_Entry', tag,
    color('FFFF00', species_name(option.Result)))
end

local function requirement_parts(option)
  local level_ready = option.RequiredLevel == nil or option.LevelReady == true
  local level = nil
  if option.RequiredLevel == nil then
    level = condition(text('Evolution_Menu_Required_Level_None'), true)
  else
    level = condition(text('Evolution_Menu_Required_Level',
      tostring(option.RequiredLevel)), level_ready)
  end

  local items = nil
  if #option.RequiredItems == 0 then
    items = condition(text('Evolution_Menu_Required_Items_None'), true)
  else
    local names = {}
    for index = 1, #option.RequiredItems do
      names[index] = condition(item_name(option.RequiredItems[index]),
        option.ItemsReady[index] == true)
    end
    items = text('Evolution_Menu_Required_Items', table.concat(names, ', '))
  end

  local price = condition(text('Evolution_Menu_Price',
    STRINGS:FormatKey('MONEY_AMOUNT', option.Price)), money_ready(option))
  return level, items, price
end

local function summary_parts(member, option)
  local level, items, price = requirement_parts(option)
  local menu_key = _DIAG:GetControlString(InputType.Menu)
  local confirm_key = _DIAG:GetControlString(InputType.Confirm)
  local ready = overall_ready(option)
  local status = condition(text(ready and
    'Evolution_Menu_Status_Ready' or 'Evolution_Menu_Status_Missing'),
    ready)
  return {
    Header = color('80D8FF', text('Evolution_Menu_Header')),
    Current = text('Evolution_Menu_Current',
      member:GetDisplayName(true)),
    Level = text('Evolution_Menu_Level', tostring(member.Level)),
    Target = text('Evolution_Menu_Target',
      color('FFFF00', species_name(option.Result))),
    Conditions = text('Evolution_Menu_Conditions'),
    RequiredLevel = level,
    RequiredItems = items,
    Price = price,
    Status = text('Evolution_Menu_Status', status),
    Controls = color('A0A0A0',
      text('Evolution_Menu_Controls', confirm_key, menu_key)),
    MenuKey = menu_key
  }
end

local function summary_pages(member, option, description)
  local parts = summary_parts(member, option)
  local full = table.concat({
    parts.Header,
    parts.Current,
    parts.Level,
    parts.Target,
    '',
    parts.Conditions,
    parts.RequiredLevel,
    parts.RequiredItems,
    parts.Price,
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
      text('Evolution_Menu_Page_Hint', parts.MenuKey, page, 2))
  end
  return {
    table.concat({
      parts.Header,
      parts.Current,
      parts.Level,
      parts.Target,
      parts.Status,
      '',
      page_hint(1)
    }, '\n'),
    table.concat({
      parts.Header,
      parts.Conditions,
      parts.RequiredLevel,
      parts.RequiredItems,
      parts.Price,
      '',
      parts.Controls,
      '',
      page_hint(2)
    }, '\n')
  }
end

function EvolutionMenu.ValidateResources()
  for _, key in ipairs(EvolutionMenu.RESOURCE_KEYS) do
    local value = STRINGS.MapStrings[key]
    assert(type(value) == 'string' and value ~= '',
      'missing evolution menu resource ' .. key)
  end
  return true
end

function EvolutionMenu.BuildMenu(member, options, default_index)
  assert(member ~= nil and tonumber(member.Level) ~= nil,
    'evolution menu requires a valid team member')
  validate_options(options)
  default_index = valid_default(options, default_index)

  local context = {
    Result = nil,
    SelectedIndex = default_index,
    SummaryPage = 1,
    SummaryPages = nil
  }
  local menu = nil
  local description = nil
  local toggle_summary = nil
  local choices = {}

  local function finish(index)
    context.Result = index
    if menu ~= nil then
      context.SelectedIndex = menu.CurrentChoiceTotal + 1
    end
    _MENU:RemoveMenu()
  end

  for index = 1, #options do
    local selected = index
    choices[index] = RogueEssence.Menu.MenuElementChoice(
      function() finish(selected) end,
      overall_ready(options[index]),
      RogueEssence.Menu.MenuText(list_label(options[index]),
        RogueElements.Loc(2, 1)))
  end

  local graphics = RogueEssence.Content.GraphicsManager
  local origin = RogueElements.Loc(4, 8)
  local list_width = math.min(164, math.floor(graphics.ScreenWidth * 0.48))
  menu = RogueEssence.Menu.ScriptableMultiPageMenu(
    'EOTA_EVOLUTION_MENU',
    origin,
    list_width,
    text('Evolution_Menu_Title'),
    luanet.make_array(RogueEssence.Menu.MenuElementChoice, choices),
    default_index - 1,
    8,
    function() finish(nil) end,
    function()
      if toggle_summary ~= nil then toggle_summary() end
    end,
    true)

  local summary_left = menu.Bounds.Right + 4
  local summary = RogueEssence.Menu.SummaryMenu(
    'EOTA_EVOLUTION_SUMMARY',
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

  local function update_selection()
    local index = menu.CurrentChoiceTotal + 1
    context.SelectedIndex = index
    context.SummaryPages = summary_pages(
      member, options[index], description)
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
  update_selection()

  context.Menu = menu
  context.Summary = summary
  context.Description = description
  context.ToggleSummary = toggle_summary
  return context
end

function EvolutionMenu.Select(member, options, default_index)
  local context = EvolutionMenu.BuildMenu(member, options, default_index)
  UI:SetCustomMenu(context.Menu)
  UI:WaitForChoice()
  return context.Result
end

return EvolutionMenu
