-- Dungeon adapter for the DX-style, team-wide Special Skill auras.
--
-- Map scripts are used instead of permanent engine passives because the map
-- effect lists are global.  Every callback therefore gates the user/target
-- against active players/guests, while TeamHas derives aura sources only from
-- active player PokÃ©mon.
local SpecialSkills = require 'echoes_of_the_abyss.special_skills'
local Effects = {}
local ITEM_SNAPSHOTS = setmetatable({}, { __mode = 'k' })

Effects.RUNTIME_KEY = 'EOTA_SPECIAL_SKILL_RUNTIME'
Effects.FOOD_FINDER_RATE = 35
Effects.WARY_WALK_RATE = 35
Effects.SQUEEZE_OUT_RATE = 25

Effects.PRIORITY = {
  Action = RogueElements.Priority(12),
  ItemSnapshot = RogueElements.Priority(-50),
  BeforeHit = RogueElements.Priority(12),
  OnHit = RogueElements.Priority(50),
  AfterAction = RogueElements.Priority(12),
  TurnStart = RogueElements.Priority(12),
  TurnEndBefore = RogueElements.Priority(14),
  TurnEndAfter = RogueElements.Priority(16),
  Walk = RogueElements.Priority(-20),
}

Effects.SCRIPTS = {
  OnActions = 'EotaSpecialSkillsBeforeAction',
  ItemSnapshot = 'EotaSpecialSkillsItemSnapshot',
  BeforeHits = 'EotaSpecialSkillsBeforeHit',
  OnHits = 'EotaSpecialSkillsHit',
  AfterActions = 'EotaSpecialSkillsAfterAction',
  TurnStart = 'EotaSpecialSkillsTurnStart',
  TurnEndBefore = 'EotaSpecialSkillsTurnEndBefore',
  TurnEndAfter = 'EotaSpecialSkillsTurnEndAfter',
  OnWalks = 'EotaSpecialSkillsWalk'
}

local function active_map()
  return _DUNGEON
end

local function random_next(maximum)
  return _DATA.Save.Rand:Next(maximum)
end

function Effects.Roll(percent, random)
  if type(random) == 'function' then return random(100) < percent end
  if random ~= nil and random.Next ~= nil then
    return random:Next(100) < percent
  end
  return random_next(100) < percent
end

function Effects.HasAura(character, id, map)
  map = map or active_map()
  return map ~= nil and SpecialSkills.IsActiveMember(character, map) and
    SpecialSkills.TeamHas(map, id)
end

function Effects.TeamHas(id, map)
  return SpecialSkills.TeamHas(map or active_map(), id)
end

function Effects.Runtime(character)
  if character == nil then return nil end
  local data = LTBL(character)
  if type(data[Effects.RUNTIME_KEY]) ~= 'table' then
    data[Effects.RUNTIME_KEY] = {}
  end
  return data[Effects.RUNTIME_KEY]
end

function Effects.SnapshotItem(context, character)
  if context == nil or character == nil then return false end
  ITEM_SNAPSHOTS[context] = {
    Character = character,
    HP = tonumber(character.HP) or 0,
    Belly = tonumber(character.Fullness) or 0
  }
  return true
end

function Effects.TakeItemSnapshot(context)
  local result = context ~= nil and ITEM_SNAPSHOTS[context] or nil
  if context ~= nil then ITEM_SNAPSHOTS[context] = nil end
  return result
end

function Effects.ClearRhythms(character)
  local runtime = Effects.Runtime(character)
  if runtime == nil then return false end
  local changed = runtime.DefensiveRhythm == true or
    runtime.EvasiveRhythm == true
  runtime.DefensiveRhythm = nil
  runtime.EvasiveRhythm = nil
  return changed
end

function Effects.ActivateRhythms(character, map)
  local runtime = Effects.Runtime(character)
  if runtime == nil then return false end
  local changed = false
  if Effects.HasAura(character, 'defensive_rhythm', map) then
    runtime.DefensiveRhythm = true
    changed = true
  end
  if Effects.HasAura(character, 'evasive_rhythm', map) then
    runtime.EvasiveRhythm = true
    changed = true
  end
  return changed
end

function Effects.DefensiveRhythmActive(character)
  local runtime = Effects.Runtime(character)
  return runtime ~= nil and runtime.DefensiveRhythm == true
end

function Effects.EvasiveRhythmActive(character)
  local runtime = Effects.Runtime(character)
  return runtime ~= nil and runtime.EvasiveRhythm == true
end

function Effects.BrawlMultiplier(hostile_count)
  local count = math.max(0, math.min(5, tonumber(hostile_count) or 0))
  return 10 + count, 10
end

function Effects.DamageMultiplier(id)
  if id == 'thrown_item_boost' then return 3, 2 end
  if id == 'defensive_rhythm' then return 4, 5 end
  return 1, 1
end

function Effects.AccuracyMultiplier(id)
  if id == 'evasive_rhythm' then return 3, 4 end
  return 1, 1
end

function Effects.NaturalRegenAfter(character, before_hp, before_fullness)
  if character == nil or before_hp == nil then return 0 end
  local after_hp = tonumber(character.HP) or 0
  local delta = after_hp - before_hp
  if before_fullness <= 0 then return 0 end
  if Effects.HasAura(character, 'notorious_healing') and delta > 0 then
    local extra = math.min(delta,
      (tonumber(character.MaxHP) or after_hp) - after_hp)
    character.HP = after_hp + extra
    return extra
  end
  return 0
end

function Effects.ExperienceMultiplier(map)
  if SpecialSkills.TeamHas(map or active_map(), 'xp_boost') then return 2, 1 end
  return 1, 1
end

function Effects.RestorationBonus(value)
  return math.floor(math.max(0, tonumber(value) or 0) / 2)
end

function Effects.FoodSpawnBonus(map)
  return SpecialSkills.TeamHas(map or active_map(), 'food_finder') and 1 or 0
end

function Effects.CanAvoidTrap(character, map, random)
  return Effects.HasAura(character, 'wary_walk', map) and
    Effects.Roll(Effects.WARY_WALK_RATE, random)
end

function Effects.CanSqueezeOut(character, map, random)
  return Effects.HasAura(character, 'squeeze_out', map) and
    Effects.Roll(Effects.SQUEEZE_OUT_RATE, random)
end

function Effects.EnsureRoomTags(map)
  if map == nil or map.Width == nil or map.Height == nil or
      map.GetTile == nil or map.TileBlocked == nil or luanet == nil then
    return false
  end
  local state_type = luanet.import_type(
    'RogueEssence.Dungeon.EotaRoomIndexState')
  local state_ctype = luanet.ctype(state_type)
  for x = 0, map.Width - 1 do
    for y = 0, map.Height - 1 do
      local tile = map:GetTile(RogueElements.Loc(x, y))
      if tile ~= nil and tile.Effect ~= nil and
          tile.Effect.TileStates:GetWithDefault(state_ctype) ~= nil then
        return false
      end
    end
  end
  -- Static and loaded boss arenas have no generated FloorPlan. Treat their
  -- connected passable arena as one room.
  for x = 0, map.Width - 1 do
    for y = 0, map.Height - 1 do
      local loc = RogueElements.Loc(x, y)
      if not map:TileBlocked(loc) then
        map:GetTile(loc).Effect.TileStates:Set(state_type(0))
      end
    end
  end
  return true
end

local function remove_script(events, priority, script)
  for index = events:GetCountAtPriority(priority) - 1, 0, -1 do
    local event = events:Get(priority, index)
    if event ~= nil and tostring(event.Script) == script then
      events:RemoveAt(priority, index)
    end
  end
end

local function attach(events, priority, script, constructor)
  remove_script(events, priority, script)
  events:Add(priority, constructor(script))
end

function Effects.Attach(map)
  if map == nil or map.MapEffect == nil then return false end
  local battle = RogueEssence.Dungeon.BattleScriptEvent
  local single = RogueEssence.Dungeon.SingleCharScriptEvent
  attach(map.MapEffect.OnActions, Effects.PRIORITY.Action,
    Effects.SCRIPTS.OnActions, battle)
  attach(map.MapEffect.BeforeHits, Effects.PRIORITY.ItemSnapshot,
    Effects.SCRIPTS.ItemSnapshot, battle)
  attach(map.MapEffect.BeforeHits, Effects.PRIORITY.BeforeHit,
    Effects.SCRIPTS.BeforeHits, battle)
  attach(map.MapEffect.OnHits, Effects.PRIORITY.OnHit,
    Effects.SCRIPTS.OnHits, battle)
  attach(map.MapEffect.AfterActions, Effects.PRIORITY.AfterAction,
    Effects.SCRIPTS.AfterActions, battle)
  attach(map.MapEffect.OnTurnStarts, Effects.PRIORITY.TurnStart,
    Effects.SCRIPTS.TurnStart, single)
  attach(map.MapEffect.OnTurnEnds, Effects.PRIORITY.TurnEndBefore,
    Effects.SCRIPTS.TurnEndBefore, single)
  attach(map.MapEffect.OnTurnEnds, Effects.PRIORITY.TurnEndAfter,
    Effects.SCRIPTS.TurnEndAfter, single)
  attach(map.MapEffect.OnWalks, Effects.PRIORITY.Walk,
    Effects.SCRIPTS.OnWalks, single)
  Effects.EnsureRoomTags(map)
  return true
end

return Effects
