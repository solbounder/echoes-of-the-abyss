local Catalog = require 'echoes_of_the_abyss.generated.abyss_catalog'
local Campaign = {}

Campaign.HUB_ZONE = 'eota_echohaven'
Campaign.HUB_MAP = 0

-- Runtime progression, map placement and challenge rules are generated from
-- assets/source/abyss-map/route.json. The imported zones retain Quest-owned
-- IDs, so old native unlock states remain compatible.
Campaign.DUNGEONS = Catalog.DUNGEONS
Campaign.SECRET_DUNGEONS = Catalog.SECRET_DUNGEONS
Campaign.ABYSS_START = Catalog.START
Campaign.BOSS_SPECIES = {
  eota_bramble_woods = { 'vespiquen' },
  eota_faultline_ridge = { 'lycanroc' },
  eota_flyaway_cliffs = { 'skarmory', 'blissey' },
  eota_copper_quarry = { 'rampardos', 'bastiodon', 'bronzong' },
  eota_thunderstruck_pass = { 'ampharos', 'manectric' },
  eota_veiled_ridge = { 'espeon', 'umbreon' },
  eota_snowbound_path = { 'espeon', 'umbreon', 'leafeon', 'glaceon' },
  eota_champions_road = { 'salamence', 'feraligatr', 'gallade', 'honchkrow' },
  eota_treacherous_mountain = { 'ariados', 'banette', 'wobbuffet' },
  eota_relic_tower = { 'solrock', 'lunatone', 'minior' },
  eota_moonlit_courtyard = { 'clefable', 'jigglypuff', 'happiny' },
  eota_secret_garden = { 'tauros', 'miltank' },
  eota_guildmaster_trail = { 'dragonite', 'charizard', 'gyarados', 'aerodactyl' },
  eota_tiny_tunnel = { 'mothim', 'wormadam' },
  eota_fertile_valley = { 'volcarona', 'solrock', 'lycanroc' },
  eota_forsaken_desert = { 'flygon', 'dugtrio', 'fearow' },
  eota_wayward_wetlands = { 'politoed', 'poliwrath' },
  eota_geode_crevice = { 'armaldo', 'cradily', 'torkoal' },
  eota_sleeping_caldera = { 'arcanine', 'camerupt', 'flareon', 'houndoom' }
}

-- Pinned late-game audit.  Origins has no released dungeon above level 50.
-- The nominal L60/L70/L80/L100 files are unreleased shells with no populated
-- regular encounter pool, and there is no nominal L90 file.  The selectable
-- route therefore reuses five released Origins dungeons, preserving their
-- maps, species, moves, items and floor ranges while remapping only regular
-- enemy levels into ten-level campaign bands.  See docs/campaign-progression.md.
Campaign.POSTGAME_AUDIT = {
  {
    Level = 60, Decision = 'scaled_released', SourceId = 'treacherous_mountain',
    Rejected = 'inscribed_cave', Reason = 'unreleased_empty_encounter_pool'
  },
  {
    Level = 70, Decision = 'scaled_released', SourceId = 'relic_tower',
    Rejected = 'the_sky', Reason = 'unreleased_empty_encounter_pool'
  },
  {
    Level = 80, Decision = 'scaled_released', SourceId = 'moonlit_courtyard',
    Rejected = 'royal_halls', Reason = 'unreleased_empty_encounter_pool'
  },
  {
    Level = 90, Decision = 'scaled_released', SourceId = 'secret_garden',
    Reason = 'no_nominal_origins_zone'
  },
  {
    Level = 100, Decision = 'scaled_released', SourceId = 'guildmaster_trail',
    Rejected = 'the_abyss', Reason = 'unreleased_empty_encounter_pool'
  }
}

local by_id = nil

local function build_index()
  if by_id ~= nil then return by_id end
  by_id = {}
  for index = 1, #Campaign.DUNGEONS do
    local entry = Campaign.DUNGEONS[index]
    entry.Index = index
    entry.NextId = Campaign.DUNGEONS[index + 1] and
      Campaign.DUNGEONS[index + 1].Id or nil
    by_id[entry.Id] = entry
  end
  for index = 1, #Campaign.SECRET_DUNGEONS do
    local entry = Campaign.SECRET_DUNGEONS[index]
    entry.Index = index
    by_id[entry.Id] = entry
  end
  return by_id
end

function Campaign.Validate()
  local ids = {}
  local previous_level = 0
  for index = 1, #Campaign.DUNGEONS do
    local entry = Campaign.DUNGEONS[index]
    assert(type(entry.Id) == 'string' and
      string.match(entry.Id, '^eota_[a-z0-9_]+$') ~= nil,
      'campaign dungeon has an invalid Quest ID')
    assert(type(entry.SourceId) == 'string' and entry.SourceId ~= '',
      'campaign dungeon is missing its pinned source ID')
    assert(type(entry.BossMap) == 'string' and
      string.match(entry.BossMap, '^boss_[a-z0-9_]+$') ~= nil,
      'campaign dungeon is missing its terminal boss map')
    assert(type(entry.Level) == 'number' and math.type(entry.Level) == 'integer' and
      entry.Level > previous_level,
      'campaign dungeon levels must be strictly increasing')
    assert(entry.BossLevel == nil or
      (math.type(entry.BossLevel) == 'integer' and entry.BossLevel >= entry.Level and
        entry.BossLevel <= entry.Level + 3),
      'campaign boss level override is invalid')
    assert(entry.Final == true or entry.Final == nil,
      'campaign final flag must be true or absent')
    assert((index == #Campaign.DUNGEONS) == (entry.Final == true),
      'only the last campaign dungeon may be final')
    assert(ids[entry.Id] == nil, 'duplicate campaign dungeon ' .. entry.Id)
    ids[entry.Id] = true
    previous_level = entry.Level
  end
  for index = 1, #Campaign.SECRET_DUNGEONS do
    local entry = Campaign.SECRET_DUNGEONS[index]
    assert(type(entry.Id) == 'string' and ids[entry.Id] == nil,
      'duplicate or invalid secret dungeon')
    assert(entry.RouteKind == 'secret' and entry.NextId == nil,
      'secret dungeon must not participate in main progression')
    assert(math.type(entry.Price) == 'integer' and entry.Price > 0,
      'secret dungeon price is invalid')
    assert(math.type(entry.UnlockAfter) == 'integer' and
      Campaign.DUNGEONS[entry.UnlockAfter] ~= nil,
      'secret dungeon prerequisite is invalid')
    assert(type(entry.Map) == 'table' and type(entry.Rules) == 'table',
      'secret dungeon map/rule metadata is missing')
    ids[entry.Id] = true
  end
  build_index()
  return true
end

function Campaign.Get(id)
  Campaign.Validate()
  return by_id[id]
end

function Campaign.ResolveBossLevel(entry)
  assert(type(entry) == 'table' and math.type(entry.Level) == 'integer',
    'boss level requires a campaign entry')
  return entry.BossLevel or math.min(100, entry.Level + 3)
end

function Campaign.First()
  return Campaign.DUNGEONS[1]
end

function Campaign.UnlockState(id)
  assert(Campaign.Get(id) ~= nil, 'unknown campaign dungeon ' .. tostring(id))
  return _DATA.Save:GetDungeonUnlock(id)
end

function Campaign.IsUnlocked(id)
  return Campaign.UnlockState(id) ~=
    RogueEssence.Data.GameProgress.UnlockState.None
end

function Campaign.IsCompleted(id)
  return Campaign.UnlockState(id) ==
    RogueEssence.Data.GameProgress.UnlockState.Completed
end

function Campaign.EnsureInitialUnlock()
  local first = Campaign.First()
  if Campaign.IsUnlocked(first.Id) then return false end
  GAME:UnlockDungeon(first.Id)
  PrintInfo('[EOTA] campaign_unlocked dungeon=' .. first.Id .. ' reason=initial')
  return true
end

function Campaign.UnlockedEntries()
  local entries = {}
  for index = 1, #Campaign.DUNGEONS do
    local entry = Campaign.DUNGEONS[index]
    if Campaign.IsUnlocked(entry.Id) then entries[#entries + 1] = entry end
  end
  return entries
end

function Campaign.AllEntries()
  Campaign.Validate()
  local entries = {}
  for _, entry in ipairs(Campaign.DUNGEONS) do entries[#entries + 1] = entry end
  for _, entry in ipairs(Campaign.SECRET_DUNGEONS) do entries[#entries + 1] = entry end
  return entries
end

function Campaign.SelectableEntries()
  Campaign.Validate()
  local entries = {}
  for _, entry in ipairs(Campaign.DUNGEONS) do
    if Campaign.IsUnlocked(entry.Id) then entries[#entries + 1] = entry end
  end
  for _, entry in ipairs(Campaign.SECRET_DUNGEONS) do
    if Campaign.IsUnlocked(entry.Id) then entries[#entries + 1] = entry end
  end
  table.sort(entries, function(left, right)
    if left.Map.TargetY == right.Map.TargetY then
      return left.Map.TargetX < right.Map.TargetX
    end
    return left.Map.TargetY < right.Map.TargetY
  end)
  return entries
end

function Campaign.DefaultSelectableIndex(entries)
  local target = Campaign.DeepestUnlockedIncomplete()
  if target == nil then target = Campaign.First() end
  for index, entry in ipairs(entries) do
    if entry.Id == target.Id then return index end
  end
  return 1
end

function Campaign.CompletedCount()
  local count = 0
  for index = 1, #Campaign.DUNGEONS do
    if Campaign.IsCompleted(Campaign.DUNGEONS[index].Id) then count = count + 1 end
  end
  return count
end

function Campaign.DeepestUnlockedIncomplete()
  Campaign.Validate()
  local selected = nil
  for index = 1, #Campaign.DUNGEONS do
    local entry = Campaign.DUNGEONS[index]
    if Campaign.IsUnlocked(entry.Id) and not Campaign.IsCompleted(entry.Id) then
      selected = entry
    end
  end
  return selected
end

function Campaign.NextRecommendedLevel()
  for index = 1, #Campaign.DUNGEONS do
    local entry = Campaign.DUNGEONS[index]
    if Campaign.IsUnlocked(entry.Id) and not Campaign.IsCompleted(entry.Id) then
      return entry.Level
    end
  end
  for index = 1, #Campaign.DUNGEONS do
    local entry = Campaign.DUNGEONS[index]
    if not Campaign.IsCompleted(entry.Id) then return entry.Level end
  end
  return Campaign.DUNGEONS[#Campaign.DUNGEONS].Level
end

function Campaign.RecruitmentLevel()
  local level = 5
  for index = 1, #Campaign.DUNGEONS do
    local entry = Campaign.DUNGEONS[index]
    if Campaign.IsCompleted(entry.Id) then level = math.max(level, entry.Level) end
  end
  return level
end

function Campaign.MarkBossEncountered(id)
  local entry = Campaign.Get(id)
  assert(entry ~= nil, 'unknown campaign dungeon ' .. tostring(id))
  SV.EOTA.Meta.EncounteredBosses = SV.EOTA.Meta.EncounteredBosses or {}
  if SV.EOTA.Meta.EncounteredBosses[id] == true then return false end
  SV.EOTA.Meta.EncounteredBosses[id] = true
  EOTA.HubNeedsSave = true
  return true
end

function Campaign.IsBossKnown(id)
  if Campaign.IsCompleted(id) then return true end
  local encountered = SV.EOTA.Meta.EncounteredBosses or {}
  return encountered[id] == true
end

function Campaign.BossNames(id)
  local species = Campaign.BOSS_SPECIES[id]
  assert(type(species) == 'table' and #species > 0,
    'missing boss species for ' .. tostring(id))
  local names = {}
  for index = 1, #species do
    names[index] = _DATA:GetMonster(species[index]).Name:ToLocal()
  end
  return table.concat(names, ', ')
end

function Campaign.RecruitmentAvailabilityTier()
  local completed = Campaign.CompletedCount()
  if completed >= 3 then return 2 end
  if completed >= 1 then return 1 end
  return 0
end

function Campaign.ZoneName(id)
  local entry = Campaign.Get(id)
  assert(entry ~= nil, 'unknown campaign dungeon ' .. tostring(id))
  return _DATA:GetZone(id):GetColoredName()
end

return Campaign
