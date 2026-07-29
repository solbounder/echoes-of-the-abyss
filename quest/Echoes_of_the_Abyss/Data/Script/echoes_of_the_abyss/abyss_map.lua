require 'origin.common'

local Campaign = require 'echoes_of_the_abyss.campaign'
local Run = require 'echoes_of_the_abyss.run'
local Salvage = require 'echoes_of_the_abyss.salvage'
local State = require 'echoes_of_the_abyss.state'
local Story = require 'echoes_of_the_abyss.story'
local Team = require 'echoes_of_the_abyss.team'

local AbyssMap = {}

AbyssMap.MAP_ID = 'eota_abyss_route'
AbyssMap.ENTRY = 'entrance'

local function text(key, ...)
  local value = STRINGS.MapStrings[key]
  assert(type(value) == 'string' and value ~= '',
    'missing Abyss map resource ' .. tostring(key))
  return STRINGS:Format(value, ...)
end

local function rule_lines(entry)
  local rules = entry.Rules or {}
  local lines = {}
  if rules.LevelCap == true then
    lines[#lines + 1] = text('Abyss_Rule_Level', tostring(entry.Level))
    if rules.KeepSkills ~= true then
      lines[#lines + 1] = text('Abyss_Rule_Skills')
    end
  end
  if rules.TeamRestrict == true then
    lines[#lines + 1] = text('Abyss_Rule_Solo')
  elseif tonumber(rules.TeamSize) ~= nil and tonumber(rules.TeamSize) > -1 then
    lines[#lines + 1] = text('Abyss_Rule_Team', tostring(rules.TeamSize))
  end
  if rules.MoneyRestrict == true then
    lines[#lines + 1] = text('Abyss_Rule_Money')
  end
  if tonumber(rules.BagRestrict) ~= nil and tonumber(rules.BagRestrict) > -1 then
    if tonumber(rules.BagRestrict) == 0 then
      lines[#lines + 1] = text(rules.KeepTreasure == true and
        'Abyss_Rule_No_Items_Treasure' or 'Abyss_Rule_No_Items')
    else
      lines[#lines + 1] = text(rules.KeepTreasure == true and
        'Abyss_Rule_Items_Treasure' or 'Abyss_Rule_Items',
        tostring(rules.BagRestrict))
    end
  end
  if #lines == 0 then lines[1] = text('Abyss_Rule_None') end
  return lines
end

function AbyssMap.RuleText(entry)
  return table.concat(rule_lines(entry), '\n')
end

local function summary_text(entry)
  local completed = Campaign.IsCompleted(entry.Id)
  local route = entry.RouteKind == 'secret' and
    text('Abyss_Type_Secret') or text('Abyss_Type_Main')
  local status = text(completed and 'Abyss_Status_Complete' or
    'Abyss_Status_Open')
  local boss = Campaign.IsBossKnown(entry.Id) and
    text('Abyss_Boss_Known', Campaign.BossNames(entry.Id)) or
    text('Abyss_Boss_Unknown')
  local lines = {
    Campaign.ZoneName(entry.Id),
    text('Abyss_Summary_Meta', route, tostring(entry.Level), status,
      tostring(entry.Depth)),
    text('Abyss_Lore_Depth_' .. tostring(entry.Depth)),
    boss,
    '',
    AbyssMap.RuleText(entry),
    '',
    text('Abyss_Controls')
  }
  return table.concat(lines, '\n')
end

local function label(entry)
  local completed = Campaign.IsCompleted(entry.Id) and
    text('Abyss_Completed_Tag') or ''
  local challenge = entry.Challenge == true and
    text('Abyss_Challenge_Tag') or ''
  return text('Abyss_List_Entry', Campaign.ZoneName(entry.Id),
    tostring(entry.Level), challenge, completed)
end

local function set_camera(map, context)
  local dx = context.TargetX - context.CameraX
  local dy = context.TargetY - context.CameraY
  local function step(delta)
    if math.abs(delta) <= 1 then return delta end
    local amount = math.max(1, math.floor(math.abs(delta) / 5))
    return delta < 0 and -amount or amount
  end
  context.CameraX = context.CameraX + step(dx)
  context.CameraY = context.CameraY + step(dy)
  map.ViewCenter = RogueElements.Loc(
    math.floor(context.CameraX), math.floor(context.CameraY))
end

function AbyssMap.BuildMenu(map, entries, default_index)
  local context = {
    Result = nil,
    CameraX = entries[default_index].Map.CameraX,
    CameraY = entries[default_index].Map.CameraY,
    TargetX = entries[default_index].Map.CameraX,
    TargetY = entries[default_index].Map.CameraY
  }
  map.ViewCenter = RogueElements.Loc(context.CameraX, context.CameraY)
  local menu = nil
  local description = nil
  local options = {}
  local function choose(index)
    context.Result = entries[index]
    context.SelectedIndex = index
    _MENU:RemoveMenu()
  end
  local function cancel()
    context.Result = nil
    _MENU:RemoveMenu()
  end
  for index = 1, #entries do
    local selected = index
    options[index] = RogueEssence.Menu.MenuElementChoice(
      function() choose(selected) end, true,
      RogueEssence.Menu.MenuText(label(entries[index]), RogueElements.Loc(2, 1)))
  end

  local graphics = RogueEssence.Content.GraphicsManager
  local origin = RogueElements.Loc(12, 12)
  local list_width = math.min(196, math.floor(graphics.ScreenWidth * 0.42))
  menu = RogueEssence.Menu.ScriptableMultiPageMenu(
    'EOTA_ABYSS_ROUTE_MENU', origin, list_width, text('Abyss_Menu_Title'),
    luanet.make_array(RogueEssence.Menu.MenuElementChoice, options),
    default_index - 1, 8, cancel, function() end, true)

  local summary_left = menu.Bounds.Right + 8
  local summary = RogueEssence.Menu.SummaryMenu('EOTA_ABYSS_ROUTE_SUMMARY',
    RogueElements.Rect.FromPoints(RogueElements.Loc(summary_left, 12),
      RogueElements.Loc(graphics.ScreenWidth - 12, graphics.ScreenHeight - 12)))
  description = RogueEssence.Menu.DialogueText('',
    RogueElements.Rect.FromPoints(
      RogueElements.Loc(graphics.MenuBG.TileWidth * 2, graphics.MenuBG.TileHeight),
      RogueElements.Loc(summary.Bounds.Width - graphics.MenuBG.TileWidth * 2,
        summary.Bounds.Height - graphics.MenuBG.TileHeight * 2)), 12)
  summary.Elements:Add(description)
  menu.SummaryMenus:Add(summary)

  local function update_selection()
    local index = menu.CurrentChoiceTotal + 1
    local entry = entries[index]
    context.SelectedIndex = index
    context.TargetX = entry.Map.CameraX
    context.TargetY = entry.Map.CameraY
    description:SetAndFormatText(summary_text(entry))
  end
  menu.ChoiceChangedFunction = update_selection
  menu.UpdateFunction = function(input)
    set_camera(map, context)
  end
  update_selection()
  context.Menu = menu
  context.Summary = summary
  return context
end

local function select_once(map, entries, default_index)
  local context = AbyssMap.BuildMenu(map, entries, default_index)
  UI:SetCustomMenu(context.Menu)
  UI:WaitForChoice()
  return context.Result, context.SelectedIndex or default_index
end

function AbyssMap.Select(map)
  local entries = Campaign.SelectableEntries()
  assert(#entries > 0, 'Abyss map has no selectable route')
  local default_index = Campaign.DefaultSelectableIndex(entries)
  while true do
    local entry, selected = select_once(map, entries, default_index)
    if entry == nil then return nil end
    default_index = selected
    local _, members = Team.GetSelection()
    local capacity = Salvage.GetCapacity(SV.EOTA.Meta.FacilityLevels.Bibarel)
    local capacity_text = capacity < 0 and text('Abyss_Recovery_Unlimited') or
      tostring(capacity)
    UI:ChoiceMenuYesNo(text('Abyss_Confirm', Campaign.ZoneName(entry.Id),
      tostring(entry.Level), tostring(#members), capacity_text,
      AbyssMap.RuleText(entry)), false)
    UI:WaitForChoice()
    if UI:ChoiceResult() then return entry end
  end
end

function AbyssMap.ApplyVisibility(map)
  local visible = { abyss_base = true }
  for _, entry in ipairs(Campaign.AllEntries()) do
    visible[entry.Map.Layer] = Campaign.IsUnlocked(entry.Id)
  end
  for index = 0, map.Layers.Count - 1 do
    local layer = map.Layers[index]
    layer.Visible = visible[tostring(layer.Name)] == true
  end
  return visible
end

local function direction_between(from, target)
  local dx = target.X - from.X
  local dy = target.Y - from.Y
  if math.abs(dx) > math.abs(dy) then
    return dx < 0 and Direction.Left or Direction.Right
  end
  return dy < 0 and Direction.Up or Direction.Down
end

function AbyssMap.Travel(entry)
  local player = CH('PLAYER')
  local previous_collision = player.CollisionDisabled
  -- The route map is intentionally solid against normal input.  Scripted
  -- travel temporarily ignores that collision grid.
  player.CollisionDisabled = true
  local path = entry.Map.Path
  assert(type(path) == 'table' and #path > 1,
    'Abyss route has no generated travel path')
  local start = path[1]
  GROUND:TeleportTo(player, start.X, start.Y, Direction.Down)
  GAME:MoveCamera(start.X, start.Y, 20, false)
  GROUND:Unhide('PLAYER')
  GAME:MoveCamera(0, 0, 8, true)

  local previous = start
  local skipped = false
  for index = 2, #path do
    if GAME:IsInputDown(9) then
      skipped = true
      break
    end
    local target = path[index]
    local speed = GAME:IsInputDown(1) and 12 or 5
    GROUND:CharSetAnim(player, 'Walk', true)
    GROUND:MoveToPosition(player, target.X, target.Y, false, speed)
    GROUND:CharEndAnim(player)
    GROUND:CharTurnTo(player, direction_between(previous, target))
    previous = target
  end
  if skipped then
    GROUND:TeleportTo(player, entry.Map.TargetX, entry.Map.TargetY,
      Direction.Down)
  end
  player.CollisionDisabled = previous_collision
  return skipped
end

function AbyssMap.ReturnToHub()
  GAME:CutsceneMode(false)
  EOTA.AbyssReturnPending = EOTA.AbyssReturnSource or 'gate'
  GAME:FadeOut(false, 12)
  GAME:EnterGroundMap('eota_echohaven', 'entrance', true)
end

function AbyssMap.RunSelection(map)
  GAME:CutsceneMode(true)
  GROUND:Hide('PLAYER')
  local entry = AbyssMap.Select(map)
  if entry == nil then
    AbyssMap.ReturnToHub()
    return false, 'cancelled'
  end
  AbyssMap.Travel(entry)
  Story.BeforeExpedition(entry.Id)
  SOUND:PlayBGM('', true)
  GAME:FadeOut(false, 20)
  -- Run.Start writes the main save; never persist the map's input lock.
  GAME:CutsceneMode(false)
  Run.Start(entry.Id)
  return true, entry.Id
end

function AbyssMap.Open(source)
  State.AssertHubClean()
  if Campaign.EnsureInitialUnlock() then GAME:GroundSave() end
  EOTA.AbyssReturnSource = source or 'gate'
  GAME:FadeOut(false, 20)
  GAME:EnterGroundMap(AbyssMap.MAP_ID, AbyssMap.ENTRY, true)
  return true, AbyssMap.MAP_ID
end

return AbyssMap
