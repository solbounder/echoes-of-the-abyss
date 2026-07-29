local Campaign = {}

Campaign.HUB_ZONE = 'eota_echohaven'
Campaign.HUB_MAP = 0

-- The released Origins route is imported under Quest-owned IDs.  This keeps
-- its generators and encounter design while preventing Origins story scripts
-- from routing the player into a different save campaign.
Campaign.DUNGEONS = {
  {
    Id = 'eota_bramble_woods', SourceId = 'bramble_woods',
    Level = 6, BossMap = 'boss_beehive', BossLevel = 7
  },
  {
    Id = 'eota_faultline_ridge', SourceId = 'faultline_ridge',
    Level = 15, BossMap = 'boss_lycanroc'
  },
  {
    Id = 'eota_flyaway_cliffs', SourceId = 'flyaway_cliffs',
    Level = 20, BossMap = 'boss_skarmbliss'
  },
  {
    Id = 'eota_copper_quarry', SourceId = 'copper_quarry',
    Level = 25, BossMap = 'boss_fossil_sinnoh'
  },
  {
    Id = 'eota_thunderstruck_pass', SourceId = 'thunderstruck_pass',
    Level = 30, BossMap = 'boss_plus_minus_2'
  },
  {
    Id = 'eota_veiled_ridge', SourceId = 'veiled_ridge',
    Level = 35, BossMap = 'boss_eclipse'
  },
  {
    Id = 'eota_snowbound_path', SourceId = 'snowbound_path',
    Level = 40, BossMap = 'boss_eeveelution_2'
  },
  {
    Id = 'eota_champions_road', SourceId = 'champions_road',
    Level = 50, BossMap = 'boss_dragon_2'
  },
  {
    Id = 'eota_treacherous_mountain', SourceId = 'treacherous_mountain',
    Level = 60, BossMap = 'boss_trapper', Derived = true
  },
  {
    Id = 'eota_relic_tower', SourceId = 'relic_tower',
    Level = 70, BossMap = 'boss_celestial', Derived = true
  },
  {
    Id = 'eota_moonlit_courtyard', SourceId = 'moonlit_courtyard',
    Level = 80, BossMap = 'boss_pink_wall', Derived = true
  },
  {
    Id = 'eota_secret_garden', SourceId = 'secret_garden',
    Level = 90, BossMap = 'boss_cattle_pair', Derived = true
  },
  {
    Id = 'eota_guildmaster_trail', SourceId = 'guildmaster_trail',
    Level = 100, BossMap = 'boss_dragon_1', Derived = true, Final = true
  }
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
  build_index()
  return true
end

function Campaign.Get(id)
  Campaign.Validate()
  return by_id[id]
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
