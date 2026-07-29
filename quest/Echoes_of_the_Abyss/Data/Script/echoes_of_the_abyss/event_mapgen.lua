local Awakening = require 'echoes_of_the_abyss.awakening'
local SpecialSkills = require 'echoes_of_the_abyss.special_skills'

local RandomRoomSpawnStepType =
  luanet.import_type('RogueElements.RandomRoomSpawnStep`2')
local PickerSpawnType =
  luanet.import_type('RogueElements.PickerSpawner`2')
local PresetMultiRandType =
  luanet.import_type('RogueElements.PresetMultiRand`1')
local PresetPickerType =
  luanet.import_type('RogueElements.PresetPicker`1')
local MapItemType = luanet.import_type('RogueEssence.Dungeon.MapItem')
local ScriptGenStepType =
  luanet.import_type('RogueEssence.LevelGen.ScriptGenStep`1')

local function route_hash(route_id)
  local value = 0
  for index = 1, #route_id do
    value = (value * 131 + string.byte(route_id, index)) % 2147483647
  end
  return value
end

local function enqueue_preset_item(context, queue, item_id, priority)
  local item = RogueEssence.Dungeon.MapItem(item_id)
  local preset = LUA_ENGINE:MakeGenericType(
    PresetPickerType, { MapItemType }, { item })
  local multi = LUA_ENGINE:MakeGenericType(
    PresetMultiRandType, { MapItemType }, { preset })
  local picker = LUA_ENGINE:MakeGenericType(
    PickerSpawnType, { context:GetType(), MapItemType }, { multi })
  local placement = LUA_ENGINE:MakeGenericType(
    RandomRoomSpawnStepType, { context:GetType(), MapItemType }, {})
  placement.Spawn = picker
  placement.Filters:Add(PMDC.LevelGen.RoomFilterConnectivity(
    PMDC.LevelGen.ConnectivityRoom.Connectivity.Main))
  queue:Enqueue(priority, placement)
end

function ZONE_GEN_SCRIPT.EotaSpawnEmpowermentSeed(
    zone_context, context, queue, seed, args)
  if _DATA.Save.Rescue ~= nil and _DATA.Save.Rescue.Rescuing then return end
  local regular_floors = tonumber(args.RegularFloors) or 0
  local rate = tonumber(args.RatePerThousand) or 0
  if _DIAG.DevMode == true and
      System.Environment.GetEnvironmentVariable(
        'EOTA_AWAKENING_RUNTIME_PROBE') == '1' then
    rate = 1000
  end
  local route_id = tostring(args.RouteId or zone_context.CurrentZone)
  local floor = tonumber(zone_context.CurrentID) or 0
  if floor < 0 or floor >= regular_floors or rate < 1 then return end

  local roll_seed = ((tonumber(seed) or 0) + route_hash(route_id) +
    floor * 104729) % 2147483647
  local random = RogueElements.ReRandom(roll_seed)
  if random:Next(1000) >= rate then return end

  enqueue_preset_item(context, queue, Awakening.ITEM_ID,
    RogueElements.Priority(5, 2, 1))
  PrintInfo('[EOTA] empowerment_seed_spawned dungeon=' .. route_id ..
    ' floor=' .. tostring(floor + 1))
end

function ZONE_GEN_SCRIPT.EotaSpawnFoodFinderApple(
    zone_context, context, queue, seed, args)
  if _DATA.Save.Rescue ~= nil and _DATA.Save.Rescue.Rescuing then return end
  if not SpecialSkills.TeamHas(_DATA.Save.ActiveTeam, 'food_finder') then
    return
  end
  local regular_floors = tonumber(args.RegularFloors) or 0
  local floor = tonumber(zone_context.CurrentID) or 0
  if floor < 0 or floor >= regular_floors then return end
  local route_id = tostring(args.RouteId or zone_context.CurrentZone)
  local roll_seed = ((tonumber(seed) or 0) + route_hash(route_id) +
    floor * 130363 + 7919) % 2147483647
  local random = RogueElements.ReRandom(roll_seed)
  if random:Next(100) >= 35 then return end
  enqueue_preset_item(context, queue, SpecialSkills.TINY_APPLE,
    RogueElements.Priority(5, 2, 2))
  PrintInfo('[EOTA] food_finder_spawned dungeon=' .. route_id ..
    ' floor=' .. tostring(floor + 1))
end

function ZONE_GEN_SCRIPT.EotaTagSpecialSkillRooms(
    zone_context, context, queue, seed, args)
  local step = LUA_ENGINE:MakeGenericType(
    ScriptGenStepType, { context:GetType() },
    { 'EotaTagSpecialSkillRooms' })
  queue:Enqueue(RogueElements.Priority(15), step)
end

function FLOOR_GEN_SCRIPT.EotaTagSpecialSkillRooms(context, args)
  if context == nil or context.RoomPlan == nil then return end
  for room_index = 0, context.RoomPlan.RoomCount - 1 do
    local draw = context.RoomPlan:GetRoomPlan(room_index).RoomGen.Draw
    for x = draw.X, draw.End.X - 1 do
      for y = draw.Y, draw.End.Y - 1 do
        local loc = RogueElements.Loc(x, y)
        if not context:TileBlocked(loc) then
          context:GetTile(loc).Effect.TileStates:Set(
            RogueEssence.Dungeon.EotaRoomIndexState(room_index))
        end
      end
    end
  end
end
