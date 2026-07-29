-- Logic-only coverage for the Special Skill dungeon adapter.
RogueElements = { Priority = function(value) return value end }
RogueEssence = { Dungeon = {
  BattleScriptEvent = function(script) return { Script = script } end,
  SingleCharScriptEvent = function(script) return { Script = script } end
} }

local lua_data = setmetatable({}, { __mode = 'k' })
LTBL = function(character)
  lua_data[character] = lua_data[character] or {}
  return lua_data[character]
end

local active = { Players = {} }
local a, b, guest, foe =
  { HP = 50, MaxHP = 100, Fullness = 50 }, {},
  { HP = 50, MaxHP = 100, Fullness = 50, MaxFullness = 100,
    FullnessRemainder = 0 }, {}
active.Players = { a, b }
active.Guests = { guest }
local enabled = { xp_boost = true, defensive_rhythm = true,
  evasive_rhythm = true, notorious_healing = true,
  notorious_fasting = true, wary_walk = true, squeeze_out = true }
local skills = {
  IsActivePlayer = function(character, map)
    return map ~= nil and (character == a or character == b)
  end,
  IsActiveMember = function(character, map)
    return map ~= nil and
      (character == a or character == b or character == guest)
  end,
  TeamHas = function(map, id) return map ~= nil and enabled[id] == true end
}
package.preload['echoes_of_the_abyss.special_skills'] = function()
  return skills
end

local effects = require 'echoes_of_the_abyss.special_skill_effects'
local function list()
  local values = {}
  return {
    GetCountAtPriority = function(_, priority)
      local count = 0
      for _, entry in ipairs(values) do
        if entry.Priority == priority then count = count + 1 end
      end
      return count
    end,
    Get = function(_, priority, wanted)
      local count = 0
      for _, entry in ipairs(values) do
        if entry.Priority == priority then
          if count == wanted then return entry.Value end
          count = count + 1
        end
      end
    end,
    RemoveAt = function(_, priority, wanted)
      local count = 0
      for index, entry in ipairs(values) do
        if entry.Priority == priority then
          if count == wanted then table.remove(values, index); return end
          count = count + 1
        end
      end
    end,
    Add = function(_, priority, value)
      values[#values + 1] = { Priority = priority, Value = value }
    end,
    Values = values
  }
end

local map = { ActiveTeam = active, MapEffect = {
  OnActions = list(), BeforeHits = list(), OnHits = list(),
  AfterActions = list(), OnTurnStarts = list(), OnTurnEnds = list(),
  OnWalks = list(), OnDeaths = list()
} }
_DUNGEON = map
SINGLE_CHAR_SCRIPT = {}
require 'echoes_of_the_abyss.event_single'

local cases = 0
assert(effects.HasAura(a, 'xp_boost', map))
assert(not effects.HasAura(foe, 'xp_boost', map))
cases = cases + 1

local n, d = effects.BrawlMultiplier(0)
assert(n == 10 and d == 10)
n, d = effects.BrawlMultiplier(99)
assert(n == 15 and d == 10)
cases = cases + 1

n, d = effects.DamageMultiplier('thrown_item_boost')
assert(n == 3 and d == 2)
n, d = effects.DamageMultiplier('defensive_rhythm')
assert(n == 4 and d == 5)
cases = cases + 1

n, d = effects.AccuracyMultiplier('evasive_rhythm')
assert(n == 3 and d == 4)
cases = cases + 1

assert(effects.ExperienceMultiplier(map) == 2)
assert(effects.RestorationBonus(5) == 2)
cases = cases + 1

assert(effects.ActivateRhythms(a, map))
assert(effects.DefensiveRhythmActive(a))
assert(effects.EvasiveRhythmActive(a))
assert(effects.ClearRhythms(a))
assert(not effects.DefensiveRhythmActive(a))
cases = cases + 1

a.HP, a.Fullness = 55, 50
assert(effects.NaturalRegenAfter(a, 50, 50) == 5 and a.HP == 60)
cases = cases + 1

a.HP, a.Fullness = 44, 0
assert(effects.NaturalRegenAfter(a, 50, 0) == 0 and a.HP == 44)
cases = cases + 1

assert(effects.CanAvoidTrap(a, map, function() return 34 end))
assert(not effects.CanAvoidTrap(a, map, function() return 35 end))
assert(effects.CanSqueezeOut(a, map, function() return 24 end))
assert(not effects.CanSqueezeOut(a, map, function() return 25 end))
cases = cases + 1

SINGLE_CHAR_SCRIPT.EotaSpecialSkillsTurnEndBefore(
  nil, nil, { User = guest }, nil)
guest.HP = 55
SINGLE_CHAR_SCRIPT.EotaSpecialSkillsTurnEndAfter(
  nil, nil, { User = guest }, nil)
assert(guest.HP == 60,
  'active guests must benefit from the Notorious Healing team aura')
guest.HP, guest.Fullness = 30, 0
SINGLE_CHAR_SCRIPT.EotaSpecialSkillsTurnEndBefore(
  nil, nil, { User = guest }, nil)
assert(guest.Fullness == 100)
guest.HP = 31
SINGLE_CHAR_SCRIPT.EotaSpecialSkillsTurnEndAfter(
  nil, nil, { User = guest }, nil)
assert(guest.HP == 30 and guest.Fullness == 0,
  'active guests must benefit from the Notorious Fasting team aura')
cases = cases + 1

local context = {}
assert(effects.SnapshotItem(context, a))
local snapshot = effects.TakeItemSnapshot(context)
assert(snapshot.Character == a and snapshot.HP == 44)
assert(effects.TakeItemSnapshot(context) == nil)
cases = cases + 1

assert(effects.Attach(map))
assert(effects.Attach(map))
assert(#map.MapEffect.OnActions.Values == 1)
assert(#map.MapEffect.BeforeHits.Values == 2)
assert(#map.MapEffect.OnHits.Values == 1)
assert(#map.MapEffect.AfterActions.Values == 1)
assert(#map.MapEffect.OnTurnStarts.Values == 1)
assert(#map.MapEffect.OnTurnEnds.Values == 2)
assert(#map.MapEffect.OnWalks.Values == 1)
assert(#map.MapEffect.OnDeaths.Values == 0)
cases = cases + 1

EOTA_MODULE_HARNESS_RESULT_JSON =
  '{"kind":"special-skill-effects-v1","schemaVersion":1,"passed":true,' ..
  '"cases":' .. tostring(cases) .. '}'
