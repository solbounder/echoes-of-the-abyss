LTBL = function(character)
  character.LuaData = character.LuaData or {}
  return character.LuaData
end

local SpecialSkills = require 'echoes_of_the_abyss.special_skills'
local cases = 0

local function character()
  return {
    LuaData = {},
    MaxHPBonus = 0,
    AtkBonus = 0,
    DefBonus = 0,
    MAtkBonus = 0,
    MDefBonus = 0,
    SpeedBonus = 0
  }
end

local function random(values)
  local index = 0
  return function(maximum)
    index = index + 1
    assert(values[index] ~= nil, 'random sequence exhausted')
    assert(values[index] >= 0 and values[index] < maximum,
      'random value outside range')
    return values[index]
  end
end

local subject = character()
subject.LuaData.EOTA_IQ = { Points = 250 }
local state = SpecialSkills.State(subject)
assert(subject.LuaData.EOTA_IQ ~= nil and state.SchemaVersion == 1 and
  next(state.Learned) == nil and state.Equipped == nil)
assert(SpecialSkills.ClearLegacy(subject) and
  subject.LuaData.EOTA_IQ == nil and SpecialSkills.ValidState(subject))
cases = cases + 1

local learned, auto = SpecialSkills.Learn(subject, 'brawl')
assert(learned and auto and SpecialSkills.Equipped(subject) == 'brawl')
assert(SpecialSkills.LearnedCount(subject) == 1)
cases = cases + 1

learned, auto = SpecialSkills.Learn(subject, 'steamroll')
assert(learned and not auto and SpecialSkills.Equipped(subject) == 'brawl')
assert(not SpecialSkills.Learn(subject, 'steamroll'))
cases = cases + 1

assert(SpecialSkills.Equip(subject, 'steamroll'))
assert(SpecialSkills.Equipped(subject) == 'steamroll')
assert(not SpecialSkills.Equip(subject, 'unknown'))
assert(SpecialSkills.Equip(subject, nil))
assert(SpecialSkills.Equipped(subject) == nil)
cases = cases + 1

local guest = character()
SpecialSkills.Learn(guest, 'xp_boost')
local dungeon = {
  ActiveTeam = { Players = { subject }, Guests = { guest } }
}
assert(SpecialSkills.IsActiveMember(subject, dungeon) and
  SpecialSkills.IsActiveMember(guest, dungeon) and
  not SpecialSkills.IsActivePlayer(guest, dungeon) and
  not SpecialSkills.TeamHas(dungeon, 'xp_boost'))
SpecialSkills.Equip(subject, 'steamroll')
assert(SpecialSkills.TeamHas(dungeon, 'steamroll'))
cases = cases + 1

local legacy_list = character()
legacy_list.LuaData.EOTA_SPECIAL_SKILLS = {
  SchemaVersion = 99,
  Learned = { 'brawl', 'unknown', 'xp_boost' },
  Equipped = 'unknown'
}
state = SpecialSkills.State(legacy_list)
assert(state.SchemaVersion == 1 and state.Learned.brawl and
  state.Learned.xp_boost and not state.Learned.unknown and
  state.Equipped == nil)
cases = cases + 1

local rainbow_miss = character()
local result = SpecialSkills.Feed(rainbow_miss, 'gummi_rainbow',
  random({ 0, 99, 99 }))
assert(result.StatId == 'hp' and result.StatGain == 3 and
  not result.SkillRolled and result.SkillId == nil and
  rainbow_miss.MaxHPBonus == 3)
cases = cases + 1

local rainbow_hit = character()
result = SpecialSkills.Feed(rainbow_hit, 'gummi_rainbow',
  random({ 1, 0, 0, 2 }))
assert(result.StatId == 'attack' and result.StatGain == 3 and
  result.SkillId == 'steamroll' and result.LearnedNew and
  result.AutoEquipped and SpecialSkills.Equipped(rainbow_hit) == 'steamroll')
cases = cases + 1

result = SpecialSkills.Feed(rainbow_hit, 'gummi_dx',
  random({ 2, 99, 2 }))
assert(result.StatId == 'defense' and result.StatGain == 1 and
  result.SkillRolled and result.Duplicate and not result.LearnedNew and
  SpecialSkills.Equipped(rainbow_hit) == 'steamroll')
cases = cases + 1

local capped = character()
capped.MaxHPBonus = SpecialSkills.MAX_STAT_BOOST
result = SpecialSkills.Feed(capped, 'gummi_dx', random({ 0, 99, 0 }))
assert(result.StatId == 'attack' and result.StatGain == 1 and
  capped.AtkBonus == 1)
cases = cases + 1

local all_capped = character()
for _, field in ipairs({
    'MaxHPBonus', 'AtkBonus', 'DefBonus', 'MAtkBonus', 'MDefBonus',
    'SpeedBonus'
  }) do
  all_capped[field] = SpecialSkills.MAX_STAT_BOOST
end
result = SpecialSkills.Feed(all_capped, 'gummi_dx', random({ 0 }))
assert(result.StatId == nil and result.StatGain == 0 and
  result.SkillId == 'brawl')
cases = cases + 1

local collector = character()
for _, definition in ipairs(SpecialSkills.SKILLS) do
  assert(SpecialSkills.Learn(collector, definition.Id))
end
assert(SpecialSkills.LearnedCount(collector) == 16)
cases = cases + 1

local a, b, c = character(), character(), character()
SpecialSkills.Learn(a, 'xp_boost')
SpecialSkills.Learn(b, 'xp_boost')
SpecialSkills.Learn(c, 'brawl')
local active = SpecialSkills.ActiveSet({ Players = { a, b, c } })
assert(active.xp_boost and active.brawl)
local active_count = 0
for _ in pairs(active) do active_count = active_count + 1 end
assert(active_count == 2)
cases = cases + 1

local map = {
  ActiveTeam = {
    Players = { Count = 2, [0] = a, [1] = b },
    Guests = { Count = 1, [0] = c }
  }
}
assert(SpecialSkills.IsActivePlayer(a, map))
assert(not SpecialSkills.IsActivePlayer(c, map))
assert(SpecialSkills.TeamHas(map, 'xp_boost'))
assert(not SpecialSkills.TeamHas(map, 'brawl'))
cases = cases + 1

assert(SpecialSkills.IsGummi('gummi_rainbow'))
assert(SpecialSkills.IsGummi('gummi_dx'))
assert(not SpecialSkills.IsGummi('gummi_red'))
cases = cases + 1

local ok = pcall(function()
  SpecialSkills.Feed(character(), 'gummi_red', random({}))
end)
assert(not ok)
cases = cases + 1

local invalid = character()
invalid.LuaData.EOTA_SPECIAL_SKILLS = {
  Learned = { brawl = true, unknown = true },
  Equipped = 'unknown'
}
assert(SpecialSkills.ClearLegacy(invalid) == false)
state = SpecialSkills.State(invalid)
assert(state.Learned.brawl and not state.Learned.unknown and
  state.Equipped == nil)
cases = cases + 1

EOTA_MODULE_HARNESS_RESULT_JSON =
  '{"schemaVersion":1,"kind":"special-skills-core-v1","passed":true,"cases":' ..
  tostring(cases) .. '}'
