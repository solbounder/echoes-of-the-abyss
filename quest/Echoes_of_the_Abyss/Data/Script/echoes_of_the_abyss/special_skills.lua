-- DX-style, persistent per-character Special Skills.
local SpecialSkills = {}

SpecialSkills.KEY = 'EOTA_SPECIAL_SKILLS'
SpecialSkills.LEGACY_KEY = 'EOTA_IQ'
SpecialSkills.SCHEMA_VERSION = 1
SpecialSkills.RAINBOW_GUMMI = 'gummi_rainbow'
SpecialSkills.DX_GUMMI = 'gummi_dx'
SpecialSkills.TINY_APPLE = 'food_tiny_apple'
SpecialSkills.RAINBOW_SKILL_CHANCE = 20
SpecialSkills.LARGE_STAT_CHANCE = 20
SpecialSkills.MAX_STAT_BOOST = 256

SpecialSkills.SKILLS = {
  { Id = 'brawl', NameKey = 'EOTA_SKILL_BRAWL',
    DescKey = 'EOTA_SKILL_BRAWL_DESC' },
  { Id = 'rapid_bulls_eyes', NameKey = 'EOTA_SKILL_RAPID_BULLS_EYES',
    DescKey = 'EOTA_SKILL_RAPID_BULLS_EYES_DESC' },
  { Id = 'steamroll', NameKey = 'EOTA_SKILL_STEAMROLL',
    DescKey = 'EOTA_SKILL_STEAMROLL_DESC' },
  { Id = 'thrown_item_boost', NameKey = 'EOTA_SKILL_THROWN_ITEM_BOOST',
    DescKey = 'EOTA_SKILL_THROWN_ITEM_BOOST_DESC' },
  { Id = 'blast_control', NameKey = 'EOTA_SKILL_BLAST_CONTROL',
    DescKey = 'EOTA_SKILL_BLAST_CONTROL_DESC' },
  { Id = 'defensive_rhythm', NameKey = 'EOTA_SKILL_DEFENSIVE_RHYTHM',
    DescKey = 'EOTA_SKILL_DEFENSIVE_RHYTHM_DESC' },
  { Id = 'evasive_rhythm', NameKey = 'EOTA_SKILL_EVASIVE_RHYTHM',
    DescKey = 'EOTA_SKILL_EVASIVE_RHYTHM_DESC' },
  { Id = 'notorious_healing', NameKey = 'EOTA_SKILL_NOTORIOUS_HEALING',
    DescKey = 'EOTA_SKILL_NOTORIOUS_HEALING_DESC' },
  { Id = 'food_finder', NameKey = 'EOTA_SKILL_FOOD_FINDER',
    DescKey = 'EOTA_SKILL_FOOD_FINDER_DESC' },
  { Id = 'notorious_fasting', NameKey = 'EOTA_SKILL_NOTORIOUS_FASTING',
    DescKey = 'EOTA_SKILL_NOTORIOUS_FASTING_DESC' },
  { Id = 'small_stomach', NameKey = 'EOTA_SKILL_SMALL_STOMACH',
    DescKey = 'EOTA_SKILL_SMALL_STOMACH_DESC' },
  { Id = 'wary_walk', NameKey = 'EOTA_SKILL_WARY_WALK',
    DescKey = 'EOTA_SKILL_WARY_WALK_DESC' },
  { Id = 'notorious_restoration',
    NameKey = 'EOTA_SKILL_NOTORIOUS_RESTORATION',
    DescKey = 'EOTA_SKILL_NOTORIOUS_RESTORATION_DESC' },
  { Id = 'pp_pouch', NameKey = 'EOTA_SKILL_PP_POUCH',
    DescKey = 'EOTA_SKILL_PP_POUCH_DESC' },
  { Id = 'squeeze_out', NameKey = 'EOTA_SKILL_SQUEEZE_OUT',
    DescKey = 'EOTA_SKILL_SQUEEZE_OUT_DESC' },
  { Id = 'xp_boost', NameKey = 'EOTA_SKILL_XP_BOOST',
    DescKey = 'EOTA_SKILL_XP_BOOST_DESC' }
}

local SKILL_BY_ID = {}
for _, definition in ipairs(SpecialSkills.SKILLS) do
  SKILL_BY_ID[definition.Id] = definition
end

local STATS = {
  { Id = 'hp', Field = 'MaxHPBonus', Small = 3, Large = 5,
    NameKey = 'EOTA_STAT_HP' },
  { Id = 'attack', Field = 'AtkBonus', Small = 1, Large = 3,
    NameKey = 'EOTA_STAT_ATTACK' },
  { Id = 'defense', Field = 'DefBonus', Small = 1, Large = 3,
    NameKey = 'EOTA_STAT_DEFENSE' },
  { Id = 'special_attack', Field = 'MAtkBonus', Small = 1, Large = 3,
    NameKey = 'EOTA_STAT_SPECIAL_ATTACK' },
  { Id = 'special_defense', Field = 'MDefBonus', Small = 1, Large = 3,
    NameKey = 'EOTA_STAT_SPECIAL_DEFENSE' },
  { Id = 'speed', Field = 'SpeedBonus', Small = 1, Large = 3,
    NameKey = 'EOTA_STAT_SPEED' }
}

local function character_lua(character)
  if character == nil then return nil end
  return LTBL(character)
end

local function normalize_state(character)
  local data = character_lua(character)
  if data == nil then return nil end
  if type(data[SpecialSkills.KEY]) ~= 'table' then
    data[SpecialSkills.KEY] = {
      SchemaVersion = SpecialSkills.SCHEMA_VERSION,
      Learned = {},
      Equipped = nil
    }
  end
  local result = data[SpecialSkills.KEY]
  result.SchemaVersion = SpecialSkills.SCHEMA_VERSION
  local learned = {}
  if type(result.Learned) == 'table' then
    for id, value in pairs(result.Learned) do
      if type(id) == 'number' and type(value) == 'string' then
        id, value = value, true
      end
      id = tostring(id)
      if value == true and SKILL_BY_ID[id] ~= nil then learned[id] = true end
    end
  end
  result.Learned = learned
  if type(result.Equipped) ~= 'string' or
      learned[result.Equipped] ~= true then
    result.Equipped = nil
  end
  return result
end

local function collection_each(collection, action)
  if collection == nil then return end
  if type(collection) == 'table' then
    if type(collection.Count) == 'number' then
      for index = 0, collection.Count - 1 do action(collection[index]) end
      return
    end
    for _, member in ipairs(collection) do action(member) end
    return
  end
  for index = 0, collection.Count - 1 do action(collection[index]) end
end

local function players_from(value)
  if value == nil then return nil end
  if value.ActiveTeam ~= nil then return value.ActiveTeam.Players end
  if value.Players ~= nil then return value.Players end
  return value
end

local function random_next(random, maximum)
  assert(maximum > 0, 'random maximum must be positive')
  if type(random) == 'function' then return random(maximum) end
  if random ~= nil and random.Next ~= nil then return random:Next(maximum) end
  assert(_DATA ~= nil and _DATA.Save ~= nil and _DATA.Save.Rand ~= nil,
    'save random is unavailable')
  return _DATA.Save.Rand:Next(maximum)
end

function SpecialSkills.State(character)
  return normalize_state(character)
end

function SpecialSkills.Definition(id)
  return SKILL_BY_ID[tostring(id)]
end

function SpecialSkills.Learned(character, id)
  local state = normalize_state(character)
  return state ~= nil and state.Learned[tostring(id)] == true
end

function SpecialSkills.LearnedCount(character)
  local state = normalize_state(character)
  if state == nil then return 0 end
  local count = 0
  for _, definition in ipairs(SpecialSkills.SKILLS) do
    if state.Learned[definition.Id] == true then count = count + 1 end
  end
  return count
end

function SpecialSkills.Equipped(character)
  local state = normalize_state(character)
  return state ~= nil and state.Equipped or nil
end

function SpecialSkills.Learn(character, id)
  local state = normalize_state(character)
  id = tostring(id)
  if state == nil or SKILL_BY_ID[id] == nil then return false, false end
  if state.Learned[id] == true then return false, false end
  state.Learned[id] = true
  local auto_equipped = false
  if state.Equipped == nil then
    state.Equipped = id
    auto_equipped = true
  end
  return true, auto_equipped
end

function SpecialSkills.Equip(character, id)
  local state = normalize_state(character)
  if state == nil then return false end
  if id == nil or tostring(id) == '' then
    local changed = state.Equipped ~= nil
    state.Equipped = nil
    return changed
  end
  id = tostring(id)
  if state.Learned[id] ~= true then return false end
  local changed = state.Equipped ~= id
  state.Equipped = id
  return changed
end

function SpecialSkills.ActiveSet(team_or_map)
  local result = {}
  collection_each(players_from(team_or_map), function(member)
    local equipped = SpecialSkills.Equipped(member)
    if equipped ~= nil then result[equipped] = true end
  end)
  return result
end

function SpecialSkills.TeamHas(team_or_map, id)
  return SpecialSkills.ActiveSet(team_or_map)[tostring(id)] == true
end

function SpecialSkills.IsActivePlayer(character, map)
  if character == nil or map == nil or map.ActiveTeam == nil then return false end
  local found = false
  collection_each(map.ActiveTeam.Players, function(member)
    if member == character then found = true end
  end)
  return found
end

function SpecialSkills.IsActiveMember(character, map)
  if character == nil or map == nil or map.ActiveTeam == nil then return false end
  local found = false
  collection_each(map.ActiveTeam.Players, function(member)
    if member == character then found = true end
  end)
  collection_each(map.ActiveTeam.Guests, function(member)
    if member == character then found = true end
  end)
  return found
end

local function available_stats(character)
  local result = {}
  for _, definition in ipairs(STATS) do
    local current = tonumber(character[definition.Field]) or 0
    if current < SpecialSkills.MAX_STAT_BOOST then
      result[#result + 1] = definition
    end
  end
  return result
end

local function boost_random_stat(character, random)
  local available = available_stats(character)
  if #available == 0 then return nil, 0 end
  local definition = available[random_next(random, #available) + 1]
  local large = random_next(random, 100) <
    SpecialSkills.LARGE_STAT_CHANCE
  local requested = large and definition.Large or definition.Small
  local before = tonumber(character[definition.Field]) or 0
  local after = math.min(SpecialSkills.MAX_STAT_BOOST, before + requested)
  character[definition.Field] = after
  return definition, after - before
end

function SpecialSkills.IsGummi(item_id)
  item_id = tostring(item_id or '')
  return item_id == SpecialSkills.RAINBOW_GUMMI or
    item_id == SpecialSkills.DX_GUMMI
end

function SpecialSkills.Feed(character, item_id, random)
  item_id = tostring(item_id or '')
  assert(SpecialSkills.IsGummi(item_id), 'unsupported special gummi ' .. item_id)
  assert(character ~= nil, 'gummi target is required')
  local stat, stat_gain = boost_random_stat(character, random)
  local skill_roll = item_id == SpecialSkills.DX_GUMMI or
    random_next(random, 100) < SpecialSkills.RAINBOW_SKILL_CHANCE
  local skill_id = nil
  local learned_new = false
  local auto_equipped = false
  if skill_roll then
    skill_id = SpecialSkills.SKILLS[
      random_next(random, #SpecialSkills.SKILLS) + 1].Id
    learned_new, auto_equipped = SpecialSkills.Learn(character, skill_id)
  end
  return {
    ItemId = item_id,
    StatId = stat ~= nil and stat.Id or nil,
    StatNameKey = stat ~= nil and stat.NameKey or nil,
    StatGain = stat_gain,
    SkillRolled = skill_roll,
    SkillId = skill_id,
    LearnedNew = learned_new,
    Duplicate = skill_roll and not learned_new,
    AutoEquipped = auto_equipped
  }
end

function SpecialSkills.ClearLegacy(character)
  local data = character_lua(character)
  if data == nil then return false end
  local changed = data[SpecialSkills.LEGACY_KEY] ~= nil
  -- Materialize and validate the replacement before discarding legacy IQ.
  -- This ordering keeps a failed migration retryable without data loss.
  normalize_state(character)
  data[SpecialSkills.LEGACY_KEY] = nil
  return changed
end

function SpecialSkills.HasLegacy(character)
  local data = character_lua(character)
  return data ~= nil and data[SpecialSkills.LEGACY_KEY] ~= nil
end

function SpecialSkills.ValidState(character)
  local state = normalize_state(character)
  if state == nil or state.SchemaVersion ~= SpecialSkills.SCHEMA_VERSION or
      type(state.Learned) ~= 'table' then
    return false
  end
  if state.Equipped ~= nil and state.Learned[state.Equipped] ~= true then
    return false
  end
  return true
end

return SpecialSkills
