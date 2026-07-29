require 'origin.common'

local Campaign = require 'echoes_of_the_abyss.campaign'
local Missions = require 'echoes_of_the_abyss.missions'
local Run = require 'echoes_of_the_abyss.run'
local Salvage = require 'echoes_of_the_abyss.salvage'
local State = require 'echoes_of_the_abyss.state'
local Story = require 'echoes_of_the_abyss.story'
local Team = require 'echoes_of_the_abyss.team'
local GraphicsManager = luanet.import_type(
  'RogueEssence.Content.GraphicsManager')
local GameZoom = luanet.import_type(
  'RogueEssence.Content.GraphicsManager+GameZoom')
local InputType = luanet.import_type('RogueEssence.FrameInput+InputType')
local Environment = luanet.import_type('System.Environment')

local AbyssMap = {}
local previous_zoom = nil

AbyssMap.MAP_ID = 'eota_abyss_route'
AbyssMap.ENTRY = 'entrance'

local function text(key, ...)
  local value = STRINGS.MapStrings[key]
  assert(type(value) == 'string' and value ~= '',
    'missing Abyss map resource ' .. tostring(key))
  return STRINGS:Format(value, ...)
end

local function color(hex, value)
  return '[color=#' .. hex .. ']' .. tostring(value) .. '[color]'
end

function AbyssMap.BeginView()
  if previous_zoom == nil then previous_zoom = GraphicsManager.Zoom end
  GraphicsManager.Zoom = GameZoom.x2Far
end

function AbyssMap.RestoreView()
  if previous_zoom ~= nil then
    GraphicsManager.Zoom = previous_zoom
    previous_zoom = nil
  end
end

function AbyssMap.IsZoomedOut()
  return GraphicsManager.Zoom == GameZoom.x2Far
end

local function review_all_routes()
  return _DIAG.DevMode == true and
    Environment.GetEnvironmentVariable('EOTA_ABYSS_REVIEW_ALL') == '1'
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

local function summary_parts(entry)
  local completed = Campaign.IsCompleted(entry.Id)
  local active_missions = Missions.ActiveCount(entry.Id)
  local route = color('80D8FF', entry.RouteKind == 'secret' and
    text('Abyss_Type_Secret') or text('Abyss_Type_Main'))
  local status = color(completed and '80E080' or 'FFFFFF',
    text(completed and 'Abyss_Status_Complete' or 'Abyss_Status_Open'))
  local boss_known = Campaign.IsBossKnown(entry.Id)
  local boss = color(boss_known and 'FFB050' or 'A0A0A0',
    boss_known and text('Abyss_Boss_Known', Campaign.BossNames(entry.Id)) or
      text('Abyss_Boss_Unknown'))
  local rules = AbyssMap.RuleText(entry)
  return {
    Header = table.concat({
      color('FFFF00', Campaign.ZoneName(entry.Id)),
      text('Abyss_Summary_Meta', route, color('FFFF80', entry.Level), status,
        color('D8B0FF', entry.Depth))
    }, '\n'),
    Lore = color('C0C8D0',
      text('Abyss_Lore_Depth_' .. tostring(entry.Depth))),
    Boss = boss,
    Missions = active_missions > 0 and color('FFFF00',
      text('Abyss_Active_Missions', tostring(active_missions))) or nil,
    Rules = color(entry.Challenge == true and 'FFB060' or '80E080', rules),
    Controls = color('A0A0A0', text('Abyss_Controls'))
  }
end

local function summary_pages(entry, description)
  local parts = summary_parts(entry)
  local first = { parts.Header, parts.Lore, parts.Boss }
  if parts.Missions ~= nil then first[#first + 1] = parts.Missions end
  local full_parts = {}
  for index = 1, #first do full_parts[#full_parts + 1] = first[index] end
  full_parts[#full_parts + 1] = ''
  full_parts[#full_parts + 1] = parts.Rules
  full_parts[#full_parts + 1] = ''
  full_parts[#full_parts + 1] = parts.Controls
  local full = table.concat(full_parts, '\n')
  description:SetAndFormatText(full)
  if description:GetTextSize().Y <= description.Rect.Height then
    return { full }
  end

  local function page_hint(page)
    return color('A0A0A0', text('Abyss_Page_Hint', page, 2))
  end
  return {
    table.concat(first, '\n') .. '\n\n' .. page_hint(1),
    table.concat({
      parts.Header, parts.Rules, '', parts.Controls, '', page_hint(2)
    }, '\n')
  }
end

local function label(entry)
  local completed = Campaign.IsCompleted(entry.Id) and
    text('Abyss_Completed_Tag') or ''
  local challenge = entry.Challenge == true and
    text('Abyss_Challenge_Tag') or ''
  return text('Abyss_List_Entry', Campaign.ZoneName(entry.Id), challenge,
    completed)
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
  local toggle_summary = nil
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
    if Missions.ActiveCount(entries[index].Id) > 0 then
      local marker = RogueEssence.Menu.MenuDirTex(
        RogueElements.Loc(2, 0),
        RogueEssence.Menu.MenuDirTex.TexType.Icon,
        RogueEssence.Content.AnimData('EOTA_Mission_Letter', 1))
      options[index] = RogueEssence.Menu.MenuElementChoice(
        function() choose(selected) end, true, marker,
        RogueEssence.Menu.MenuText(label(entries[index]),
          RogueElements.Loc(16, 1)))
    else
      options[index] = RogueEssence.Menu.MenuElementChoice(
        function() choose(selected) end, true,
        RogueEssence.Menu.MenuText(label(entries[index]),
          RogueElements.Loc(2, 1)))
    end
  end

  local graphics = RogueEssence.Content.GraphicsManager
  local origin = RogueElements.Loc(4, 8)
  local list_width = math.min(168, math.floor(graphics.ScreenWidth * 0.50))
  menu = RogueEssence.Menu.ScriptableMultiPageMenu(
    'EOTA_ABYSS_ROUTE_MENU', origin, list_width, text('Abyss_Menu_Title'),
    luanet.make_array(RogueEssence.Menu.MenuElementChoice, options),
    default_index - 1, 8, cancel, function()
      if toggle_summary ~= nil then toggle_summary() end
    end, true)

  local summary_left = menu.Bounds.Right + 4
  local summary = RogueEssence.Menu.SummaryMenu('EOTA_ABYSS_ROUTE_SUMMARY',
    RogueElements.Rect.FromPoints(RogueElements.Loc(summary_left, 8),
      RogueElements.Loc(graphics.ScreenWidth - 4, graphics.ScreenHeight - 8)))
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
    context.SummaryPages = summary_pages(entry, description)
    context.SummaryPage = 1
    description:SetAndFormatText(context.SummaryPages[1])
  end
  toggle_summary = function()
    if context.SummaryPages == nil or #context.SummaryPages < 2 then return end
    context.SummaryPage = context.SummaryPage % #context.SummaryPages + 1
    description:SetAndFormatText(context.SummaryPages[context.SummaryPage])
    SOUND:PlaySE('Menu/Skip')
  end
  menu.ChoiceChangedFunction = update_selection
  menu.UpdateFunction = function(input)
    -- The controller's X/turn action temporarily exposes the map, while the
    -- Y/menu action remains available for paging overflowing information.
    menu.Visible = not input[InputType.Turn]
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
  local entries = review_all_routes() and Campaign.AllEntries() or
    Campaign.SelectableEntries()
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
    UI:ChoiceMenuYesNo(text('Abyss_Confirm',
      color('FFFF00', Campaign.ZoneName(entry.Id)),
      color('FFFF80', entry.Level), color('80D8FF', #members),
      color('80E080', capacity_text),
      color(entry.Challenge == true and 'FFB060' or '80E080',
        AbyssMap.RuleText(entry))), false)
    UI:WaitForChoice()
    if UI:ChoiceResult() then return entry end
  end
end

function AbyssMap.ApplyVisibility(map)
  local visible = { abyss_base = true }
  for _, entry in ipairs(Campaign.AllEntries()) do
    visible[entry.Map.Layer] = review_all_routes() or
      Campaign.IsUnlocked(entry.Id)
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
    GROUND:CharAnimateTurnTo(player,
      direction_between(previous, target), 1)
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
  AbyssMap.RestoreView()
  -- A resumed save can briefly load the route map and its Cryptic Cave BGM
  -- before GameLoad recovers to town.  Never preserve that selection-map
  -- music when returning to Echohaven.
  GAME:EnterGroundMap('eota_echohaven', 'entrance', false)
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
  SOUND:PlayBGM('', true)
  GAME:FadeOut(false, 20)
  AbyssMap.RestoreView()
  -- Run.Start writes the main save; never persist the map's input lock.
  GAME:CutsceneMode(false)
  Run.Start(entry.Id)
  return true, entry.Id
end

function AbyssMap.Open(source)
  State.AssertHubClean()
  if Campaign.EnsureInitialUnlock() then GAME:GroundSave() end
  -- Any pending chapter is completed while Echohaven and its actors are still
  -- loaded.  The route map is selection-only and must never host a town scene.
  Story.BeforeExpedition('__abyss_map__')
  EOTA.AbyssReturnSource = source or 'gate'
  GAME:FadeOut(false, 20)
  GAME:EnterGroundMap(AbyssMap.MAP_ID, AbyssMap.ENTRY, true)
  return true, AbyssMap.MAP_ID
end

return AbyssMap
