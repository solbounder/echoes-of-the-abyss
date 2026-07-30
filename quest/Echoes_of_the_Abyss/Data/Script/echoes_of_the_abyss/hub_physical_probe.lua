local Probe = {}

local FileType = luanet.import_type('System.IO.File')
local GroundCharType = luanet.import_type('RogueEssence.Ground.GroundChar')
local GroundObjectType = luanet.import_type('RogueEssence.Ground.GroundObject')
local GroundSceneType = luanet.import_type('RogueEssence.Ground.GroundScene')
local LuaEventType = luanet.import_type(
  'RogueEssence.Script.LuaEngine+EEntLuaEventTypes')
local TriggerType = luanet.import_type(
  'RogueEssence.Ground.GroundEntity+EEntityTriggerTypes')

local CELL_SIZE = 8
local ACTOR_SIZE = 16
local ACTOR_CELLS = ACTOR_SIZE / CELL_SIZE

local ACTIONS = {
  'Abyss_Gate', 'Team_House_Entrance', 'Post_Office',
  'Kecleon_Stall', 'Recruitment_Focus',
  'Timburr_Site', 'Bank_Service', 'Storage_Service', 'Training_Service',
  'Audino_Service', 'Cafe_Service', 'Bidoof_Service', 'Noctowl_Service',
  'Klefki_Service', 'Kirlia_Service', 'Croagunk_Service', 'Combee_Service',
  'Porygon2_Service', 'Makuhita_Service', 'Noctowl_Board'
}

local TOUCH_OBJECTS = {
  'West_Expedition_Exit', 'North_Expedition_Exit', 'East_Expedition_Exit'
}

local PASSIVE_OBJECTS = {
  'Klefki_Chest'
}

local TALKING_NPCS = {
  Chatot = true,
  Visitor_Sentret = true, Visitor_Rattata = true, Visitor_Zigzagoon = true,
  Builder_Machop = true, Builder_Geodude = true, Builder_Diglett = true,
  Garden_Budew = true, Garden_Bellossom = true, Garden_Sunflora = true,
  Resident_Marill = true, Resident_Skitty = true, Resident_Togetic = true
}

local OWNER_NPCS = {
  'Xatu', 'Kecleon', 'Timburr', 'Duskull', 'Kangaskhan', 'Electivire',
  'Chatot', 'Audino', 'Spinda', 'Bidoof', 'Noctowl', 'Klefki', 'Kirlia',
  'Croagunk', 'Combee', 'Porygon2', 'Makuhita',
  'Visitor_Sentret', 'Visitor_Rattata', 'Visitor_Zigzagoon',
  'Builder_Machop', 'Builder_Geodude', 'Builder_Diglett',
  'Garden_Budew', 'Garden_Bellossom', 'Garden_Sunflora',
  'Resident_Marill', 'Resident_Skitty', 'Resident_Togetic'
}

local WALK_DIRECTIONS = {
  { X = 1, Y = 0 }, { X = -1, Y = 0 },
  { X = 0, Y = 1 }, { X = 0, Y = -1 }
}

local BOUNDARY_DIRECTIONS = {
  { X = 1, Y = 0 }, { X = -1, Y = 0 },
  { X = 0, Y = 1 }, { X = 0, Y = -1 },
  -- Diagonal expansion deliberately over-approximates normal ground movement.
  -- If this graph cannot reach a perimeter, the engine's sliding response
  -- cannot expose a diagonal-only escape route either.
  { X = 1, Y = 1 }, { X = 1, Y = -1 },
  { X = -1, Y = 1 }, { X = -1, Y = -1 }
}

local BORDER_APPROACHES = {
  { Name = 'west', X = -1, Y = 0, Score = function(x, y, w, h) return x end },
  { Name = 'east', X = 1, Y = 0,
    Score = function(x, y, w, h) return w - ACTOR_CELLS - x end },
  { Name = 'north', X = 0, Y = -1, Score = function(x, y, w, h) return y end },
  { Name = 'south', X = 0, Y = 1,
    Score = function(x, y, w, h) return h - ACTOR_CELLS - y end },
  { Name = 'north_west', X = -1, Y = -1,
    Score = function(x, y, w, h) return x + y end },
  { Name = 'north_east', X = 1, Y = -1,
    Score = function(x, y, w, h) return (w - ACTOR_CELLS - x) + y end },
  { Name = 'south_west', X = -1, Y = 1,
    Score = function(x, y, w, h) return x + (h - ACTOR_CELLS - y) end },
  { Name = 'south_east', X = 1, Y = 1,
    Score = function(x, y, w, h)
      return (w - ACTOR_CELLS - x) + (h - ACTOR_CELLS - y)
    end }
}

local action_counts = {}
local running = false
local completed = false

local function enabled()
  return _DIAG.DevMode == true and
    System.Environment.GetEnvironmentVariable('EOTA_HUB_PHYSICAL_PROBE') == '1'
end

local function key(x, y)
  assert(x == math.floor(x) and y == math.floor(y),
    'physical hub collision key requires integer cell coordinates')
  return string.format('%d:%d', x, y)
end

local function mark_rect(blocked, rect, width, height)
  local min_x = math.max(0, math.floor(rect.X / CELL_SIZE))
  local min_y = math.max(0, math.floor(rect.Y / CELL_SIZE))
  local max_x = math.min(width - 1,
    math.floor((rect.X + rect.Width - 1) / CELL_SIZE))
  local max_y = math.min(height - 1,
    math.floor((rect.Y + rect.Height - 1) / CELL_SIZE))
  for x = min_x, max_x do
    for y = min_y, max_y do blocked[key(x, y)] = true end
  end
end

local function build_collision_contract(map)
  local width = map.Width * map.TexSize
  local height = map.Height * map.TexSize
  assert(width == 138 and height == 96,
    'physical hub probe requires the canonical 138x96 collision grid')
  local blocked = {}
  for _, name in ipairs(ACTIONS) do
    local object = map:FindObject(name)
    assert(object ~= nil and object.Passable == false,
      'physical hub probe is missing action blocker ' .. name)
    mark_rect(blocked, object.Bounds, width, height)
  end
  for _, name in ipairs(PASSIVE_OBJECTS) do
    local object = map:FindObject(name)
    assert(object ~= nil and object.Passable == false,
      'physical hub probe is missing passive blocker ' .. name)
    mark_rect(blocked, object.Bounds, width, height)
  end
  for _, name in ipairs(TOUCH_OBJECTS) do
    local object = map:FindObject(name)
    assert(object ~= nil and object.Passable == false and
      object.TriggerType == TriggerType.Touch,
      'physical hub probe is missing expedition boundary ' .. name)
    mark_rect(blocked, object.Bounds, width, height)
    PrintInfo('[EOTA] hub_physical_expedition_exit name=' .. name ..
      ' x=' .. tostring(object.Bounds.X) ..
      ' y=' .. tostring(object.Bounds.Y) ..
      ' width=' .. tostring(object.Bounds.Width) ..
      ' height=' .. tostring(object.Bounds.Height) ..
      ' enabled=' .. tostring(object.EntEnabled))
  end
  -- Include every owner even when its facility tier currently hides it.  This
  -- proves the most restrictive tier-2 layout, while tier 0/1 can only expose
  -- additional walkable space.
  for _, name in ipairs(OWNER_NPCS) do
    local character = map:GetMapChar(name)
    assert(character ~= nil, 'physical hub probe is missing owner NPC ' .. name)
    mark_rect(blocked, character.Bounds, width, height)
  end

  local function cell_open(x, y)
    return x >= 0 and y >= 0 and x < width and y < height and
      map:GetObstacle(x, y) == 0 and blocked[key(x, y)] ~= true
  end

  local function footprint_open(x, y)
    for offset_x = 0, ACTOR_CELLS - 1 do
      for offset_y = 0, ACTOR_CELLS - 1 do
        if not cell_open(x + offset_x, y + offset_y) then return false end
      end
    end
    return true
  end

  local entrance = map:GetMarker('entrance')
  assert(entrance ~= nil,
    'physical hub probe requires an entrance marker')
  -- Ground Editor permits pixel-level marker placement.  Collision is sampled
  -- on PMDO's 8x8 grid, so use the containing collision cell just like the
  -- structural importer instead of rejecting an otherwise valid authored map.
  local start_x = math.floor(entrance.Bounds.X / CELL_SIZE)
  local start_y = math.floor(entrance.Bounds.Y / CELL_SIZE)
  assert(footprint_open(start_x, start_y),
    'entrance cannot contain a 16x16 actor footprint')

  local function flood(directions)
    local visited = {}
    local nodes = {}
    local queue_x = { start_x }
    local queue_y = { start_y }
    local queue_distance = { 0 }
    visited[key(start_x, start_y)] = true
    local head = 1
    while head <= #queue_x do
      local x = queue_x[head]
      local y = queue_y[head]
      local distance = queue_distance[head]
      nodes[#nodes + 1] = { X = x, Y = y, Distance = distance }
      head = head + 1
      for _, direction in ipairs(directions) do
        local next_x = x + direction.X
        local next_y = y + direction.Y
        local next_key = key(next_x, next_y)
        local continuous_step = true
        if direction.X ~= 0 and direction.Y ~= 0 then
          -- A continuous 16x16 actor cannot teleport diagonally between two
          -- blocked cardinal neighbours. PMDC may slide along either open
          -- axis, so require at least one such intermediate footprint.
          continuous_step = footprint_open(x + direction.X, y) or
            footprint_open(x, y + direction.Y)
        end
        if visited[next_key] ~= true and continuous_step and
            footprint_open(next_x, next_y) then
          visited[next_key] = true
          queue_x[#queue_x + 1] = next_x
          queue_y[#queue_y + 1] = next_y
          queue_distance[#queue_distance + 1] = distance + 1
        end
      end
    end
    return nodes
  end
  local walk_nodes = flood(WALK_DIRECTIONS)
  local boundary_nodes = flood(BOUNDARY_DIRECTIONS)
  assert(#walk_nodes > 1000,
    'physical hub probe found an isolated cardinal-walk entrance')
  assert(#boundary_nodes >= #walk_nodes,
    'boundary over-approximation lost cardinal-walk footprints')
  return {
    Width = width,
    Height = height,
    Nodes = walk_nodes,
    BoundaryNodes = boundary_nodes,
    FootprintOpen = footprint_open
  }
end

local function front_uniquely_selects(map, focused, expected, pixel_x, pixel_y,
    direction_x, direction_y)
  local front = RogueElements.Rect(
    pixel_x + direction_x, pixel_y + direction_y,
    ACTOR_SIZE, ACTOR_SIZE)
  local action_targets = 0
  for obstacle in luanet.each(map:Find(front)) do
    if LUA_ENGINE:TypeOf(obstacle) == luanet.ctype(GroundObjectType) and
        obstacle.EntEnabled and obstacle.TriggerType == TriggerType.Action then
      action_targets = action_targets + 1
      if obstacle.EntName ~= expected then return false end
    elseif LUA_ENGINE:TypeOf(obstacle) == luanet.ctype(GroundCharType) and
        obstacle ~= focused and obstacle.EntEnabled and
        (obstacle.TriggerType ~= TriggerType.None or
          obstacle:HasScriptEvent(LuaEventType.Action)) then
      return false
    end
  end
  return action_targets == 1
end

local function interaction_candidate(contract, map, focused, object)
  local bounds = object.Bounds
  local best = nil
  for _, node in ipairs(contract.Nodes) do
    local left = node.X * CELL_SIZE
    local top = node.Y * CELL_SIZE
    local right = left + ACTOR_SIZE
    local bottom = top + ACTOR_SIZE
    local object_right = bounds.X + bounds.Width
    local object_bottom = bounds.Y + bounds.Height
    local vertical_overlap = top < object_bottom and bottom > bounds.Y
    local horizontal_overlap = left < object_right and right > bounds.X
    local direction = nil
    local direction_x = nil
    local direction_y = nil
    local pixel_x = left
    local pixel_y = top
    if right <= bounds.X and bounds.X - right < CELL_SIZE and vertical_overlap then
      direction = RogueElements.Dir8.Right
      direction_x = 1
      direction_y = 0
      pixel_x = bounds.X - ACTOR_SIZE
    elseif left >= object_right and left - object_right < CELL_SIZE and vertical_overlap then
      direction = RogueElements.Dir8.Left
      direction_x = -1
      direction_y = 0
      pixel_x = object_right
    elseif bottom <= bounds.Y and bounds.Y - bottom < CELL_SIZE and horizontal_overlap then
      direction = RogueElements.Dir8.Down
      direction_x = 0
      direction_y = 1
      pixel_y = bounds.Y - ACTOR_SIZE
    elseif top >= object_bottom and top - object_bottom < CELL_SIZE and horizontal_overlap then
      direction = RogueElements.Dir8.Up
      direction_x = 0
      direction_y = -1
      pixel_y = object_bottom
    end
    if direction ~= nil and
        front_uniquely_selects(map, focused, object.EntName,
          pixel_x, pixel_y, direction_x, direction_y) and
        (best == nil or node.Distance < best.Distance) then
      best = { X = node.X, Y = node.Y, Distance = node.Distance,
        PixelX = pixel_x, PixelY = pixel_y,
        Direction = direction, DirectionX = direction_x, DirectionY = direction_y }
    end
  end
  return best
end

local function verify_callback_contract(map)
  for _, name in ipairs(ACTIONS) do
    local object = map:FindObject(name)
    assert(object.TriggerType == TriggerType.Action and
      object:HasScriptEvent(LuaEventType.Action) and
      not object:HasScriptEvent(LuaEventType.Touch) and
      not object:HasScriptEvent(LuaEventType.Think) and
      not object:HasScriptEvent(LuaEventType.Update) and
      not object:HasScriptEvent(LuaEventType.EntSpawned),
      'action callback contract changed for ' .. name)
  end
  for _, name in ipairs(TOUCH_OBJECTS) do
    local object = map:FindObject(name)
    assert(object.TriggerType == TriggerType.Touch and
      object:HasScriptEvent(LuaEventType.Touch) and
      not object:HasScriptEvent(LuaEventType.Action) and
      not object:HasScriptEvent(LuaEventType.Think) and
      not object:HasScriptEvent(LuaEventType.Update) and
      not object:HasScriptEvent(LuaEventType.EntSpawned),
      'expedition exit callback contract changed for ' .. name)
  end
  for _, name in ipairs(OWNER_NPCS) do
    local character = map:GetMapChar(name)
    if TALKING_NPCS[name] then
      assert(character.TriggerType == TriggerType.Action and
        character:HasScriptEvent(LuaEventType.Action) and
        not character:HasScriptEvent(LuaEventType.Think),
        'talking NPC callback changed: ' .. name)
    else
      assert(character.TriggerType == TriggerType.None and
        not character:HasScriptEvent(LuaEventType.Action) and
        not character:HasScriptEvent(LuaEventType.Think),
        'visual owner unexpectedly exposes a callback: ' .. name)
    end
  end
end

local function assert_single_front_target(map, focused, expected, candidate)
  local bounds = focused.Bounds
  local front = RogueElements.Rect(
    bounds.X + candidate.DirectionX, bounds.Y + candidate.DirectionY,
    bounds.Width, bounds.Height)
  local action_targets = {}
  for obstacle in luanet.each(map:Find(front)) do
    if LUA_ENGINE:TypeOf(obstacle) == luanet.ctype(GroundObjectType) and
        obstacle.EntEnabled and obstacle.TriggerType == TriggerType.Action then
      action_targets[#action_targets + 1] = obstacle.EntName
    elseif LUA_ENGINE:TypeOf(obstacle) == luanet.ctype(GroundCharType) and
        obstacle ~= focused and obstacle.EntEnabled then
      assert(obstacle.TriggerType == TriggerType.None and
        not obstacle:HasScriptEvent(LuaEventType.Action),
        'front-facing owner can intercept action callback: ' .. obstacle.EntName)
    end
  end
  assert(#action_targets == 1 and action_targets[1] == expected,
    'engine interaction ray does not uniquely select ' .. expected)
end

local function verify_boundaries(contract)
  local details = {}
  for _, approach in ipairs(BORDER_APPROACHES) do
    local closest = nil
    local closest_score = nil
    for _, node in ipairs(contract.BoundaryNodes) do
      local score = approach.Score(
        node.X, node.Y, contract.Width, contract.Height)
      if closest == nil or score < closest_score then
        closest = node
        closest_score = score
      end
    end
    assert(closest ~= nil and closest_score > 0,
      'reachable 16x16 actor footprint touches the ' .. approach.Name ..
      ' border at ' .. tostring(closest and closest.X) .. ',' ..
      tostring(closest and closest.Y))
    assert(not contract.FootprintOpen(
      closest.X + approach.X, closest.Y + approach.Y),
      'collision contract permits an outward step at ' .. approach.Name)
    details[#details + 1] = approach.Name .. ':' ..
      string.format('%d', closest_score)
  end
  return table.concat(details, ',')
end

function Probe.Action(name, object, activator)
  if not enabled() then return false end
  assert(running == true, 'physical callback entry occurred outside the probe')
  assert(object ~= nil and object.EntName == name,
    'physical callback received the wrong GroundObject for ' .. name)
  assert(activator == GroundSceneType.Instance.FocusedCharacter,
    'physical callback was not activated by the focused 16x16 actor')
  local count = (action_counts[name] or 0) + 1
  assert(count == 1, 'physical callback fired more than once for ' .. name)
  action_counts[name] = count
  PrintInfo('[EOTA] hub_physical_action_entry name=' .. name ..
    ' count=1 via=GroundScene.ProcessObjectInteract')
  return true
end

function Probe.Run(map)
  if not enabled() or completed then return false end
  assert(map ~= nil and map.AssetName == 'eota_echohaven',
    'physical hub probe requires Echohaven')
  local focused = GroundSceneType.Instance.FocusedCharacter
  assert(focused ~= nil and focused.Bounds.Width == ACTOR_SIZE and
    focused.Bounds.Height == ACTOR_SIZE,
    'physical hub probe requires the engine 16x16 focused actor')

  PrintInfo('[EOTA] hub_physical_probe_phase name=contracts')
  verify_callback_contract(map)
  local contract = build_collision_contract(map)
  PrintInfo('[EOTA] hub_physical_probe_phase name=flood' ..
    ' cardinal=' .. tostring(#contract.Nodes) ..
    ' continuous_diagonal=' .. tostring(#contract.BoundaryNodes))
  local boundary_details = verify_boundaries(contract)
  PrintInfo('[EOTA] hub_physical_probe_phase name=boundaries details=' ..
    boundary_details)
  local original_loc = focused.MapLoc
  local original_dir = focused.CharDir
  local noctowl_board = map:FindObject('Noctowl_Board')
  local noctowl_board_enabled = noctowl_board.EntEnabled
  -- The mission board is hidden until the archive reaches tier 1.  Exercise
  -- its physical callback independently of a fresh test save's facility tier.
  noctowl_board.EntEnabled = true
  local station_entries = {}
  running = true
  for _, name in ipairs(ACTIONS) do
    local object = map:FindObject(name)
    local candidate = interaction_candidate(contract, map, focused, object)
    assert(candidate ~= nil,
      'no reachable 16x16 interaction footprint for ' .. name)
    focused:SetMapLoc(RogueElements.Loc(
      candidate.PixelX, candidate.PixelY))
    focused.CharDir = candidate.Direction
    assert_single_front_target(map, focused, name, candidate)
    PrintInfo('[EOTA] hub_physical_probe_phase name=interact target=' .. name ..
      ' x=' .. tostring(candidate.X) .. ' y=' .. tostring(candidate.Y))
    TASK:WaitTask(GroundSceneType.Instance:ProcessObjectInteract(focused))
    assert(action_counts[name] == 1,
      'engine interaction did not enter the expected callback for ' .. name)
    PrintInfo('[EOTA] hub_physical_station_verified name=' .. name ..
      ' reachable=true path_steps=' .. tostring(candidate.Distance) ..
      ' actor=16x16 unique_callback=true')
    station_entries[#station_entries + 1] = name .. ':' ..
      tostring(candidate.Distance)
  end
  running = false
  focused:SetMapLoc(original_loc)
  focused.CharDir = original_dir
  noctowl_board.EntEnabled = noctowl_board_enabled

  local total = 0
  local callback_entries = {}
  for _, name in ipairs(ACTIONS) do
    assert(action_counts[name] == 1,
      'physical callback count changed for ' .. name)
    total = total + action_counts[name]
    callback_entries[#callback_entries + 1] = name .. ':1'
  end
  assert(total == #ACTIONS, 'physical callback total changed')

  -- There is no supported engine API for injecting ten seconds of directional
  -- player input from Lua.  The probe therefore validates the exact runtime
  -- collision grid with an over-approximating 16x16 eight-direction floodfill,
  -- then drives each service through the engine's real ProcessObjectInteract
  -- coroutine.  The PowerShell result reports this limitation explicitly.
  local marker = '[EOTA] hub_physical_probe_result actions=20 callbacks=38' ..
    ' expedition_exits=3' ..
    ' reachable=20 owners_without_callbacks=16 boundary_approaches=8' ..
    ' reachable_perimeter=0 actor=16x16 interaction=engine' ..
    ' literal_movement_seconds=0 boundary_mode=runtime_collision_contract'
  local result_path = System.Environment.GetEnvironmentVariable(
    'EOTA_HUB_PHYSICAL_PROBE_RESULT')
  assert(result_path ~= nil and result_path ~= '',
    'physical hub probe result path is required')
  FileType.WriteAllText(result_path, marker .. '\ncallbacks=' ..
    table.concat(callback_entries, ',') .. '\nstations=' ..
    table.concat(station_entries, ',') .. '\nboundaries=' .. boundary_details)
  PrintInfo('[EOTA] hub_physical_boundary_verified approaches=' ..
    boundary_details .. ' reachable_perimeter=0 actor=16x16')
  PrintInfo(marker)
  completed = true
  return true
end

return Probe
