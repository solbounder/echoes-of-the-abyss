local State = {}
local Recovery = require 'echoes_of_the_abyss.recovery'
local StoryState = require 'echoes_of_the_abyss.story_state'
local IntroState = require 'echoes_of_the_abyss.intro_state'
local SpecialSkills = require 'echoes_of_the_abyss.special_skills'

State.SCHEMA_VERSION = 11
State.ONBOARDING_VERSION = 1
State.STARTER_SPECIES = { 'numel', 'phantump', 'wimpod' }
State.LEGACY_STARTER_SPECIES = { 'chikorita', 'riolu', 'vulpix' }

-- This is the canonical, serializer-facing order.  Never derive it from
-- pairs(): queued construction and deterministic menus depend on it.
State.FACILITY_ORDER = {
  'Kecleon', 'Xatu', 'Storage', 'Bank', 'Electivire', 'Audino', 'Spinda',
  'Noctowl', 'Klefki', 'Kirlia', 'Croagunk', 'Combee', 'Porygon2',
  'Makuhita', 'Bibarel'
}

State.FACILITY_LIMITS = {
  Kecleon = 3,
  Xatu = 3,
  Storage = 4,
  Bank = 4,
  Electivire = 1,
  Audino = 3,
  Spinda = 1,
  Noctowl = 2,
  Klefki = 1,
  Kirlia = 1,
  Croagunk = 3,
  Combee = 3,
  Porygon2 = 1,
  Makuhita = 3,
  Bibarel = 4
}

State.DEFAULT_SHOP_STOCK = {
  { ItemId = 'berry_oran', Amount = 1, Price = 80 },
  { ItemId = 'food_apple', Amount = 1, Price = 100 },
  { ItemId = 'berry_leppa', Amount = 1, Price = 120 },
  { ItemId = 'seed_blast', Amount = 1, Price = 160 }
}

local RECRUITMENT_REFUND_PERCENT = {
  common = 25,
  uncommon = 35,
  rare = 50,
  epic = 75,
  mythic = 100,
  urecho = 100
}

local LEGACY_RELICS = {
  relic_abyss_shield = true,
  relic_echo_seal = true,
  relic_hunter_knot = true,
  relic_pathfinder_compass = true,
  relic_provision_cup = true
}

local LEGACY_REWARD_SKILLS = {
  skill_break_strike = true,
  skill_echo_beam = true,
  skill_life_pulse = true
}

local LEGACY_GUMMIS = {
  gummi_black = 'gummi_rainbow',
  gummi_blue = 'gummi_rainbow',
  gummi_brown = 'gummi_rainbow',
  gummi_clear = 'gummi_rainbow',
  gummi_foul = 'gummi_rainbow',
  gummi_gold = 'gummi_rainbow',
  gummi_grass = 'gummi_rainbow',
  gummi_gray = 'gummi_rainbow',
  gummi_green = 'gummi_rainbow',
  gummi_magenta = 'gummi_rainbow',
  gummi_orange = 'gummi_rainbow',
  gummi_pink = 'gummi_rainbow',
  gummi_purple = 'gummi_rainbow',
  gummi_red = 'gummi_rainbow',
  gummi_royal = 'gummi_rainbow',
  gummi_silver = 'gummi_rainbow',
  gummi_sky = 'gummi_rainbow',
  gummi_white = 'gummi_rainbow',
  gummi_yellow = 'gummi_rainbow',
  gummi_wonder = 'gummi_dx'
}

local function is_integer(value)
  return type(value) == 'number' and math.type(value) == 'integer'
end

local function valid_species(species)
  return type(species) == 'string' and
    string.match(species, '^[a-z0-9_]+$') ~= nil
end

local function valid_content_id(value)
  return type(value) == 'string' and
    string.match(value, '^[a-z0-9_]+$') ~= nil
end

local function copy_stock(source)
  local stock = {}
  for index = 1, #source do
    local entry = source[index]
    stock[index] = {
      ItemId = entry.ItemId,
      Amount = entry.Amount,
      Price = entry.Price
    }
  end
  return stock
end

local function new_missions()
  return {
    RescuePoints = 0,
    NextJobId = 1,
    BoardRevision = 0,
    BoardSeed = 0,
    LastRefreshAttemptSequence = 0,
    Jobs = {}
  }
end

local function new_meta_v10(abyss_sigil_unlocked)
  return {
    SchemaVersion = State.SCHEMA_VERSION,
    SpecialSkillsMigration = { Version = 1, State = 'done' },
    IntroCompleted = false,
    OnboardingVersion = 0,
    StarterSelectionCompleted = false,
    TownDevelopmentPoints = 0,
    AbyssSigilUnlocked = abyss_sigil_unlocked == true,
    TotalVictories = 0,
    ExpansionTokens = 0,
    PurchasedExpansionTokens = 0,
    RewardedDungeons = {},
    FacilityLevels = {
      Kecleon = 1,
      Xatu = 1,
      Storage = 0,
      Bank = 0,
      Electivire = 0,
      Audino = 0,
      Spinda = 0,
      Noctowl = 0,
      Klefki = 0,
      Kirlia = 0,
      Croagunk = 0,
      Combee = 0,
      Porygon2 = 0,
      Makuhita = 0,
      Bibarel = 0
    },
    Construction = {
      NextSequence = 1,
      Queue = {},
      PendingReveal = nil
    },
    Garden = {
      FloorProgress = 0,
      ReadyHarvests = {}
    },
    UnlockedSpecies = { 'numel', 'phantump', 'wimpod' },
    DefeatAffinity = {},
    Recruitment = {
      TotalPulls = 0,
      ConsecutiveDuplicates = 0,
      PendingReveal = nil
    },
    Shop = {
      Stock = copy_stock(State.DEFAULT_SHOP_STOCK),
      RefreshCount = 0
    },
    FirstDefeatHelpClaimed = false,
    FirstDefeatHelpPending = false,
    SalvageFavorites = {},
    EncounteredBosses = {},
    Missions = new_missions(),
    Preferences = {
      MissionRewardStyle = 'original',
      MissionPostCompletion = 'ask',
      MissionThanks = true
    },
    PendingRewardReports = {},
    NextAttemptSequence = 1,
    LastSettledAttemptSequence = 0
  }
end

local function new_meta(abyss_sigil_unlocked)
  local meta = new_meta_v10(abyss_sigil_unlocked)
  meta.SchemaVersion = State.SCHEMA_VERSION
  meta.Recruitment = {
    RulesVersion = 2,
    TotalPulls = 0,
    ConsecutiveDuplicates = 0,
    SubEpicMisses = 0,
    NonMythicMisses = 0,
    RecentResults = {},
    ReducedFlash = false,
    PendingReveal = nil
  }
  return meta
end

-- Migration 3 must still construct the historical v4 envelope before the
-- dedicated v4 -> v5 step runs.  Using the current new_meta() here would skip
-- historical schema shape and seed rules that did not exist at that time.
local function new_meta_v4(abyss_sigil_unlocked)
  return {
    SchemaVersion = 4,
    IntroCompleted = false,
    OnboardingVersion = 0,
    TownRank = 0,
    AbyssSigilUnlocked = abyss_sigil_unlocked == true,
    TotalVictories = 0,
    ExpansionTokens = 0,
    PurchasedExpansionTokens = 0,
    FacilityLevels = { Kecleon = 1, Storage = 0, Bank = 0 },
    UnlockedSpecies = { 'chikorita', 'riolu', 'vulpix' },
    DefeatAffinity = {},
    Recruitment = {
      TotalPulls = 0,
      ConsecutiveDuplicates = 0,
      PendingReveal = nil
    },
    Shop = {
      Stock = copy_stock(State.DEFAULT_SHOP_STOCK),
      RefreshCount = 0
    },
    NextAttemptSequence = 1,
    LastSettledAttemptSequence = 0
  }
end

local function recruitment_refund(price, rarity)
  local percent = RECRUITMENT_REFUND_PERCENT[rarity]
  if percent == nil then return nil end
  local rounded = math.floor((price * percent / 100) / 25) * 25
  return math.max(25, rounded)
end

local function validate_species_list(ids, field_name, minimum, maximum, sorted)
  if type(ids) ~= 'table' then return false, field_name .. ' must be a list' end
  if #ids < minimum or #ids > maximum then
    return false, field_name .. ' size is outside its supported range'
  end
  local seen = {}
  local previous = nil
  for index = 1, #ids do
    local species = ids[index]
    if not valid_species(species) then
      return false, field_name .. ' contains an invalid species'
    end
    if seen[species] then return false, field_name .. ' contains duplicate species' end
    if sorted and previous ~= nil and species <= previous then
      return false, field_name .. ' must be strictly sorted'
    end
    seen[species] = true
    previous = species
  end
  for key in pairs(ids) do
    if not is_integer(key) or key < 1 or key > #ids then
      return false, field_name .. ' contains a non-list key'
    end
  end
  return true
end

local function validate_scalar_map(values, field_name)
  if type(values) ~= 'table' then return false, field_name .. ' must be a table' end
  for key, value in pairs(values) do
    if not valid_species(key) or not is_integer(value) or value < 0 then
      return false, field_name .. ' contains an invalid entry'
    end
  end
  return true
end

local function validate_recruitment_result(result, unlocked)
  local refund = type(result) == 'table' and
    recruitment_refund(tonumber(result.Price) or 0, result.Rarity) or nil
  if type(result) ~= 'table' or not is_integer(result.PullNumber) or
      result.PullNumber < 1 or not valid_species(result.Species) or
      refund == nil or type(result.Duplicate) ~= 'boolean' or
      (result.RulesVersion ~= 1 and result.RulesVersion ~= 2) or
      not is_integer(result.RefundAmount) or result.RefundAmount < 0 or
      not is_integer(result.LegacyExpansionTokensAwarded) or
      result.LegacyExpansionTokensAwarded < 0 or
      type(result.GuaranteeApplied) ~= 'boolean' or
      not is_integer(result.Price) or result.Price < 0 then
    return false, 'Recruitment.PendingReveal contains an invalid result'
  end
  if result.Price ~= 500 + 25 * (result.PullNumber - 1) then
    return false, 'Recruitment.PendingReveal result price is invalid'
  end
  if unlocked[result.Species] ~= true then
    return false, 'Recruitment.PendingReveal species is not unlocked'
  end
  local expected_refund = result.Duplicate and refund or 0
  if result.LegacyExpansionTokensAwarded > 0 then expected_refund = 0 end
  if result.RefundAmount ~= expected_refund then
    return false, 'Recruitment.PendingReveal refund value is invalid'
  end
  if not result.Duplicate and result.LegacyExpansionTokensAwarded ~= 0 then
    return false, 'Recruitment.PendingReveal legacy token value is invalid'
  end
  if result.RulesVersion == 2 then
    local guarantees = result.Guarantees
    if type(guarantees) ~= 'table' or
        type(guarantees.NewSpecies) ~= 'boolean' or
        type(guarantees.FiveRare) ~= 'boolean' or
        type(guarantees.EpicPity) ~= 'boolean' or
        type(guarantees.MythicPity) ~= 'boolean' or
        result.GuaranteeApplied ~= guarantees.NewSpecies or
        type(result.EpicTierAvailable) ~= 'boolean' or
        type(result.MythicTierAvailable) ~= 'boolean' or
        not is_integer(result.TierRoll) or result.TierRoll < 0 or
        not is_integer(result.TierTotal) or result.TierTotal < 1 or
        result.TierRoll >= result.TierTotal or
        not is_integer(result.SpeciesRoll) or result.SpeciesRoll < 0 or
        not is_integer(result.SpeciesTotal) or result.SpeciesTotal < 1 or
        result.SpeciesRoll >= result.SpeciesTotal then
      return false, 'Recruitment result rules-v2 evidence is invalid'
    end
  end
  return true
end

local function copy_legacy_recruitment_result_v11(result)
  return {
    RulesVersion = 1,
    PullNumber = result.PullNumber,
    Species = result.Species,
    Rarity = result.Rarity,
    Duplicate = result.Duplicate == true,
    RefundAmount = tonumber(result.RefundAmount) or 0,
    LegacyExpansionTokensAwarded =
      tonumber(result.LegacyExpansionTokensAwarded) or 0,
    GuaranteeApplied = result.GuaranteeApplied == true,
    Price = result.Price
  }
end

local function validate_pending_reveal(pending, meta, unlocked)
  if pending == nil then return true end
  if type(pending) ~= 'table' or
      (pending.RulesVersion ~= 1 and pending.RulesVersion ~= 2) or
      pending.Status ~= 'committed' or
      not is_integer(pending.FirstPullNumber) or pending.FirstPullNumber < 1 or
      pending.TransactionId ~= tostring(pending.FirstPullNumber) or
      type(pending.Results) ~= 'table' or
      (#pending.Results ~= 1 and #pending.Results ~= 5) or
      not is_integer(pending.NextRevealIndex) or
      pending.NextRevealIndex < 1 or
      pending.NextRevealIndex > #pending.Results or
      not is_integer(pending.GrossPrice) or pending.GrossPrice < 0 or
      not is_integer(pending.TotalRefund) or pending.TotalRefund < 0 then
    return false, 'Recruitment.PendingReveal is invalid'
  end
  if pending.FirstPullNumber ~=
      meta.Recruitment.TotalPulls - #pending.Results + 1 then
    return false, 'Recruitment.PendingReveal range does not match TotalPulls'
  end
  local gross = 0
  local refund = 0
  local trailing_duplicates = 0
  for index = 1, #pending.Results do
    local result = pending.Results[index]
    local ok, err = validate_recruitment_result(result, unlocked)
    if not ok then return false, err end
    if result.RulesVersion ~= pending.RulesVersion then
      return false, 'Recruitment.PendingReveal mixes rules versions'
    end
    if result.PullNumber ~= pending.FirstPullNumber + index - 1 then
      return false, 'Recruitment.PendingReveal pull numbers are not contiguous'
    end
    gross = gross + result.Price
    refund = refund + result.RefundAmount
    if result.Duplicate then
      trailing_duplicates = trailing_duplicates + 1
    else
      trailing_duplicates = 0
    end
    for key in pairs(pending.Results) do
      if not is_integer(key) or key < 1 or key > #pending.Results then
        return false, 'Recruitment.PendingReveal Results is not a dense list'
      end
    end
  end
  if gross ~= pending.GrossPrice or refund ~= pending.TotalRefund then
    return false, 'Recruitment.PendingReveal totals are invalid'
  end
  if math.min(3, trailing_duplicates) >
      meta.Recruitment.ConsecutiveDuplicates then
    return false, 'Recruitment.PendingReveal pity state is inconsistent'
  end
  return true
end

local function validate_rewarded_dungeons(ids)
  if type(ids) ~= 'table' or #ids > 13 then
    return false, 'RewardedDungeons must be a supported list'
  end
  local previous = nil
  for index = 1, #ids do
    local id = ids[index]
    if type(id) ~= 'string' or
        string.match(id, '^eota_[a-z0-9_]+$') == nil or
        (previous ~= nil and id <= previous) then
      return false, 'RewardedDungeons must be unique and strictly sorted'
    end
    previous = id
  end
  for key in pairs(ids) do
    if not is_integer(key) or key < 1 or key > #ids then
      return false, 'RewardedDungeons contains a non-list key'
    end
  end
  return true
end

local function validate_facility_levels(levels)
  if type(levels) ~= 'table' then return false, 'FacilityLevels is invalid' end
  local seen = {}
  for index = 1, #State.FACILITY_ORDER do
    local id = State.FACILITY_ORDER[index]
    local level = levels[id]
    local minimum = (id == 'Kecleon' or id == 'Xatu') and 1 or 0
    if not is_integer(level) or level < minimum or
        level > State.FACILITY_LIMITS[id] then
      return false, 'FacilityLevels is invalid for ' .. id
    end
    seen[id] = true
  end
  for id in pairs(levels) do
    if seen[id] ~= true then return false, 'FacilityLevels contains unknown ' .. tostring(id) end
  end
  return true
end

local function validate_construction_job(job)
  if type(job) ~= 'table' or not is_integer(job.Sequence) or job.Sequence < 1 or
      State.FACILITY_LIMITS[job.FacilityId] == nil or
      not is_integer(job.FromLevel) or not is_integer(job.ToLevel) or
      job.ToLevel ~= job.FromLevel + 1 or job.FromLevel < 0 or
      job.ToLevel > State.FACILITY_LIMITS[job.FacilityId] then
    return false, 'Construction contains an invalid job'
  end
  return true
end

local function validate_construction(envelope, levels)
  if type(envelope) ~= 'table' or not is_integer(envelope.NextSequence) or
      envelope.NextSequence < 1 or type(envelope.Queue) ~= 'table' then
    return false, 'Construction envelope is invalid'
  end
  local projected = {}
  for id, level in pairs(levels) do projected[id] = level end
  local previous_sequence = envelope.PendingReveal and
    envelope.PendingReveal.Sequence or 0
  if envelope.PendingReveal ~= nil then
    local ok, err = validate_construction_job(envelope.PendingReveal)
    if not ok then return false, err end
    local reveal = envelope.PendingReveal
    if levels[reveal.FacilityId] ~= reveal.ToLevel then
      return false, 'Construction.PendingReveal does not match the completed level'
    end
  end
  for index = 1, #envelope.Queue do
    local job = envelope.Queue[index]
    local ok, err = validate_construction_job(job)
    if not ok then return false, err end
    if job.Sequence <= previous_sequence or job.Sequence >= envelope.NextSequence then
      return false, 'Construction sequences are not strictly ordered'
    end
    if projected[job.FacilityId] ~= job.FromLevel then
      return false, 'Construction queue does not match projected facility levels'
    end
    projected[job.FacilityId] = job.ToLevel
    previous_sequence = job.Sequence
  end
  for key in pairs(envelope.Queue) do
    if not is_integer(key) or key < 1 or key > #envelope.Queue then
      return false, 'Construction.Queue contains a non-list key'
    end
  end
  if previous_sequence >= envelope.NextSequence then
    return false, 'Construction.NextSequence is not ahead of all jobs'
  end
  return true
end

local function validate_garden(garden)
  if type(garden) ~= 'table' or not is_integer(garden.FloorProgress) or
      garden.FloorProgress < 0 or type(garden.ReadyHarvests) ~= 'table' or
      #garden.ReadyHarvests > 3 then
    return false, 'Garden envelope is invalid'
  end
  for index = 1, #garden.ReadyHarvests do
    if not valid_content_id(garden.ReadyHarvests[index]) then
      return false, 'Garden contains an invalid harvest'
    end
  end
  return true
end

local function validate_shop(shop)
  if type(shop) ~= 'table' or not is_integer(shop.RefreshCount) or
      shop.RefreshCount < 0 or type(shop.Stock) ~= 'table' or
      #shop.Stock > 12 then
    return false, 'Shop envelope is invalid'
  end
  local seen = {}
  for index = 1, #shop.Stock do
    local entry = shop.Stock[index]
    if type(entry) ~= 'table' or type(entry.ItemId) ~= 'string' or
        string.match(entry.ItemId, '^[a-z0-9_]+$') == nil or
        not is_integer(entry.Amount) or entry.Amount < 1 or entry.Amount > 99 or
        not is_integer(entry.Price) or entry.Price < 1 then
      return false, 'Shop stock contains an invalid entry'
    end
    if seen[entry.ItemId] then return false, 'Shop stock contains a duplicate item' end
    seen[entry.ItemId] = true
  end
  for key in pairs(shop.Stock) do
    if not is_integer(key) or key < 1 or key > #shop.Stock then
      return false, 'Shop stock contains a non-list key'
    end
  end
  return true
end

local function validate_mission_reward(reward)
  if type(reward) ~= 'table' or
      not is_integer(reward.Money) or reward.Money < 0 or
      not is_integer(reward.Amount) or reward.Amount < 0 or reward.Amount > 99 then
    return false, 'mission reward is invalid'
  end
  if reward.ItemId ~= nil and not valid_content_id(reward.ItemId) then
    return false, 'mission reward item is invalid'
  end
  if reward.ItemId == nil and reward.Amount ~= 0 then
    return false, 'money-only mission reward has an item amount'
  end
  if reward.ItemId ~= nil and reward.Amount < 1 then
    return false, 'item mission reward has no amount'
  end
  if reward.Money == 0 and reward.ItemId == nil then
    return false, 'mission reward is empty'
  end
  return true
end

local function validate_recent_recruitment_results(results, meta, unlocked)
  if type(results) ~= 'table' or #results > 100 then
    return false, 'Recruitment.RecentResults must contain at most 100 entries'
  end
  local previous = nil
  for index = 1, #results do
    local result = results[index]
    local ok, err = validate_recruitment_result(result, unlocked)
    if not ok then return false, err end
    if previous ~= nil and result.PullNumber <= previous then
      return false, 'Recruitment.RecentResults must be strictly ordered'
    end
    if result.PullNumber > meta.Recruitment.TotalPulls then
      return false, 'Recruitment.RecentResults exceeds TotalPulls'
    end
    previous = result.PullNumber
  end
  for key in pairs(results) do
    if not is_integer(key) or key < 1 or key > #results then
      return false, 'Recruitment.RecentResults must be a dense list'
    end
  end
  return true
end

local function validate_missions(missions)
  if type(missions) ~= 'table' or
      not is_integer(missions.RescuePoints) or missions.RescuePoints < 0 or
      not is_integer(missions.NextJobId) or missions.NextJobId < 1 or
      not is_integer(missions.BoardRevision) or missions.BoardRevision < 0 or
      not is_integer(missions.BoardSeed) or missions.BoardSeed < 0 or
      not is_integer(missions.LastRefreshAttemptSequence) or
      missions.LastRefreshAttemptSequence < 0 or
      type(missions.Jobs) ~= 'table' then
    return false, 'missions envelope is invalid'
  end
  local previous_id = 0
  local occupied = {}
  for index = 1, #missions.Jobs do
    local job = missions.Jobs[index]
    if type(job) ~= 'table' or not is_integer(job.Id) or
        job.Id <= previous_id or job.Id >= missions.NextJobId or
        not is_integer(job.Revision) or job.Revision < 1 or
        (job.Class ~= 'normal' and job.Class ~= 'extreme') or
        job.Objective ~= 'rescue' or not valid_content_id(job.ZoneId) or
        not is_integer(job.Segment) or job.Segment < 0 or
        not is_integer(job.Floor) or job.Floor < 1 or
        not valid_species(job.Client) or not valid_species(job.Target) or
        not is_integer(job.Difficulty) or job.Difficulty < 1 or
        not is_integer(job.RescuePoints) or job.RescuePoints < 1 or
        (job.Status ~= 'offered' and job.Status ~= 'accepted' and
          job.Status ~= 'completed') then
      return false, 'mission job is invalid at position ' .. tostring(index)
    end
    local reward_ok, reward_err = validate_mission_reward(job.Reward)
    if not reward_ok then return false, reward_err end
    local location = job.ZoneId .. ':' .. tostring(job.Segment) .. ':' ..
      tostring(job.Floor)
    if occupied[location] then
      return false, 'mission jobs collide at ' .. location
    end
    occupied[location] = true
    previous_id = job.Id
  end
  for key in pairs(missions.Jobs) do
    if not is_integer(key) or key < 1 or key > #missions.Jobs then
      return false, 'mission jobs must be a dense list'
    end
  end
  return true
end

local MISSION_RANK_IDS = {
  bronze = true,
  silver = true,
  gold = true,
  platinum = true,
  diamond = true,
  master = true
}

local function validate_reward_job_snapshot(job)
  if type(job) ~= 'table' or not is_integer(job.Id) or job.Id < 1 or
      not is_integer(job.Revision) or job.Revision < 1 or
      (job.Class ~= 'normal' and job.Class ~= 'extreme') or
      job.Objective ~= 'rescue' or not valid_content_id(job.ZoneId) or
      not is_integer(job.Segment) or job.Segment < 0 or
      not is_integer(job.Floor) or job.Floor < 1 or
      not valid_species(job.Client) or not valid_species(job.Target) or
      not is_integer(job.Difficulty) or job.Difficulty < 1 or
      not is_integer(job.RescuePoints) or job.RescuePoints < 1 or
      job.Status ~= 'completed' then
    return false, 'pending mission reward contains an invalid job snapshot'
  end
  return validate_mission_reward(job.Reward)
end

local function validate_preferences(preferences)
  if type(preferences) ~= 'table' or
      (preferences.MissionRewardStyle ~= 'original' and
        preferences.MissionRewardStyle ~= 'compact') or
      (preferences.MissionPostCompletion ~= 'ask' and
        preferences.MissionPostCompletion ~= 'return' and
        preferences.MissionPostCompletion ~= 'continue') or
      type(preferences.MissionThanks) ~= 'boolean' then
    return false, 'mission reward preference is invalid'
  end
  return true
end

local function validate_pending_reward_reports(reports)
  if type(reports) ~= 'table' then
    return false, 'pending mission reward reports must be a list'
  end
  local seen = {}
  for index = 1, #reports do
    local report = reports[index]
    if type(report) ~= 'table' or not is_integer(report.JobId) or
        report.JobId < 1 or
        (report.AttemptSequence ~= nil and
          (not is_integer(report.AttemptSequence) or
            report.AttemptSequence < 1)) or
        (report.Delivery ~= 'none' and report.Delivery ~= 'bag' and
          report.Delivery ~= 'storage' and report.Delivery ~= 'sold') or
        not is_integer(report.Sold) or report.Sold < 0 or
        not is_integer(report.RescuePointsBefore) or
        report.RescuePointsBefore < 0 or
        not is_integer(report.RescuePointsAfter) or
        report.RescuePointsAfter < report.RescuePointsBefore or
        not MISSION_RANK_IDS[report.RankBefore] or
        not MISSION_RANK_IDS[report.RankAfter] then
      return false, 'pending mission reward report is invalid at position ' ..
        tostring(index)
    end
    local job_ok, job_err = validate_reward_job_snapshot(report.Job)
    if not job_ok then return false, job_err end
    if report.JobId ~= report.Job.Id or seen[report.JobId] then
      return false, 'pending mission reward reports contain a duplicate job'
    end
    seen[report.JobId] = true
  end
  for key in pairs(reports) do
    if not is_integer(key) or key < 1 or key > #reports then
      return false, 'pending mission reward reports must be a dense list'
    end
  end
  return true
end

function State.ValidateMeta(meta)
  if type(meta) ~= 'table' then return false, 'meta envelope must be a table' end
  if meta.SchemaVersion ~= State.SCHEMA_VERSION then
    return false, 'unsupported meta schema ' .. tostring(meta.SchemaVersion)
  end
  local special_migration = meta.SpecialSkillsMigration
  if type(special_migration) ~= 'table' or
      special_migration.Version ~= 1 or
      special_migration.State ~= 'pending' and
        special_migration.State ~= 'done' then
    return false,
      'SpecialSkillsMigration must be a version-one pending/done marker'
  end
  if type(meta.IntroCompleted) ~= 'boolean' then
    return false, 'IntroCompleted must be boolean'
  end
  if not is_integer(meta.OnboardingVersion) or meta.OnboardingVersion < 0 or
      meta.OnboardingVersion > State.ONBOARDING_VERSION then
    return false, 'OnboardingVersion is outside its supported range'
  end
  if type(meta.StarterSelectionCompleted) ~= 'boolean' then
    return false, 'StarterSelectionCompleted must be boolean'
  end
  if not is_integer(meta.TownDevelopmentPoints) or
      meta.TownDevelopmentPoints < 0 then
    return false, 'TownDevelopmentPoints must be a non-negative integer'
  end
  if type(meta.AbyssSigilUnlocked) ~= 'boolean' then
    return false, 'AbyssSigilUnlocked must be boolean'
  end
  if not is_integer(meta.TotalVictories) or meta.TotalVictories < 0 then
    return false, 'TotalVictories must be a non-negative integer'
  end
  if not is_integer(meta.ExpansionTokens) or meta.ExpansionTokens < 0 then
    return false, 'ExpansionTokens must be a non-negative integer'
  end
  if not is_integer(meta.PurchasedExpansionTokens) or
      meta.PurchasedExpansionTokens < 0 then
    return false, 'PurchasedExpansionTokens must be a non-negative integer'
  end
  local ok, err = validate_rewarded_dungeons(meta.RewardedDungeons)
  if not ok then return false, err end
  local levels = meta.FacilityLevels
  ok, err = validate_facility_levels(levels)
  if not ok then return false, err end
  ok, err = validate_construction(meta.Construction, levels)
  if not ok then return false, err end
  ok, err = validate_garden(meta.Garden)
  if not ok then return false, err end
  ok, err = validate_species_list(
    meta.UnlockedSpecies, 'UnlockedSpecies', 3, 906, true)
  if not ok then return false, err end
  local unlocked = {}
  for index = 1, #meta.UnlockedSpecies do unlocked[meta.UnlockedSpecies[index]] = true end
  local current_starters, legacy_starters = true, true
  for index = 1, #State.STARTER_SPECIES do
    current_starters = current_starters and
      unlocked[State.STARTER_SPECIES[index]] == true
  end
  for index = 1, #State.LEGACY_STARTER_SPECIES do
    legacy_starters = legacy_starters and
      unlocked[State.LEGACY_STARTER_SPECIES[index]] == true
  end
  if not current_starters and not legacy_starters then
    return false, 'UnlockedSpecies is missing a supported starter set'
  end
  ok, err = validate_scalar_map(meta.DefeatAffinity, 'DefeatAffinity')
  if not ok then return false, err end
  if type(meta.Recruitment) ~= 'table' or
      meta.Recruitment.RulesVersion ~= 2 or
      not is_integer(meta.Recruitment.TotalPulls) or
      meta.Recruitment.TotalPulls < 0 or
      not is_integer(meta.Recruitment.ConsecutiveDuplicates) or
      meta.Recruitment.ConsecutiveDuplicates < 0 or
      meta.Recruitment.ConsecutiveDuplicates > 3 or
      not is_integer(meta.Recruitment.SubEpicMisses) or
      meta.Recruitment.SubEpicMisses < 0 or
      meta.Recruitment.SubEpicMisses > 24 or
      not is_integer(meta.Recruitment.NonMythicMisses) or
      meta.Recruitment.NonMythicMisses < 0 or
      meta.Recruitment.NonMythicMisses > 99 or
      type(meta.Recruitment.ReducedFlash) ~= 'boolean' then
    return false, 'Recruitment counters are invalid'
  end
  ok, err = validate_recent_recruitment_results(
    meta.Recruitment.RecentResults, meta, unlocked)
  if not ok then return false, err end
  ok, err = validate_pending_reveal(meta.Recruitment.PendingReveal, meta, unlocked)
  if not ok then return false, err end
  ok, err = validate_shop(meta.Shop)
  if not ok then return false, err end
  if meta.FirstDefeatHelpClaimed ~= nil and
      type(meta.FirstDefeatHelpClaimed) ~= 'boolean' then
    return false, 'FirstDefeatHelpClaimed must be boolean when present'
  end
  if meta.FirstDefeatHelpPending ~= nil and
      type(meta.FirstDefeatHelpPending) ~= 'boolean' then
    return false, 'FirstDefeatHelpPending must be boolean when present'
  end
  if meta.SalvageFavorites ~= nil then
    if type(meta.SalvageFavorites) ~= 'table' then
      return false, 'SalvageFavorites must be a list when present'
    end
    local favorites = {}
    for index = 1, #meta.SalvageFavorites do
      local key = meta.SalvageFavorites[index]
      if type(key) ~= 'string' or key == '' or favorites[key] then
        return false, 'SalvageFavorites contains an invalid or duplicate key'
      end
      favorites[key] = true
    end
  end
  if meta.EncounteredBosses ~= nil then
    if type(meta.EncounteredBosses) ~= 'table' then
      return false, 'EncounteredBosses must be a map when present'
    end
    for id, encountered in pairs(meta.EncounteredBosses) do
      if not valid_content_id(id) or encountered ~= true then
        return false, 'EncounteredBosses contains an invalid entry'
      end
    end
  end
  ok, err = validate_missions(meta.Missions)
  if not ok then return false, err end
  ok, err = validate_preferences(meta.Preferences)
  if not ok then return false, err end
  ok, err = validate_pending_reward_reports(meta.PendingRewardReports)
  if not ok then return false, err end
  if not is_integer(meta.NextAttemptSequence) or meta.NextAttemptSequence < 1 or
      not is_integer(meta.LastSettledAttemptSequence) or
      meta.LastSettledAttemptSequence < 0 or
      meta.LastSettledAttemptSequence >= meta.NextAttemptSequence then
    return false, 'attempt sequence counters are invalid'
  end
  return true
end

local META_MIGRATIONS = {
  [0] = function(meta)
    if meta.AbyssSigilUnlocked == nil then
      meta.AbyssSigilUnlocked = false
    elseif type(meta.AbyssSigilUnlocked) ~= 'boolean' then
      return false, 'legacy AbyssSigilUnlocked must be boolean'
    end
    meta.SchemaVersion = 1
    return true
  end,
  [1] = function(meta)
    local replacement = {
      SchemaVersion = 2,
      IntroCompleted = false,
      TownTier = 0,
      AbyssSigilUnlocked = meta.AbyssSigilUnlocked == true,
      TotalVictories = 0,
      Echoes = 0,
      UnlockedSpecies = { 'chikorita', 'riolu', 'vulpix' },
      DefeatAffinity = {},
      Recruitment = {
        TotalPulls = 0,
        ConsecutiveDuplicates = 0,
        PendingReveal = nil
      },
      PreparedProvision = nil,
      NextRunSequence = 1,
      LastSettledRunSequence = 0
    }
    for key in pairs(meta) do meta[key] = nil end
    for key, value in pairs(replacement) do meta[key] = value end
    return true
  end,
  [2] = function(meta)
    local replacement = {
      SchemaVersion = 3,
      IntroCompleted = meta.IntroCompleted == true,
      OnboardingVersion = 0,
      TownTier = meta.TownTier or 0,
      AbyssSigilUnlocked = meta.AbyssSigilUnlocked == true,
      TotalVictories = meta.TotalVictories or 0,
      Echoes = meta.Echoes or 0,
      UnlockedSpecies = meta.UnlockedSpecies,
      DefeatAffinity = meta.DefeatAffinity,
      Recruitment = meta.Recruitment,
      Shop = {
        Stock = copy_stock(State.DEFAULT_SHOP_STOCK),
        RefreshCount = 0
      }
    }
    local effects = {
      ProvisionRefund = type(meta.PreparedProvision) == 'table' and
        tonumber(meta.PreparedProvision.Price) or 0,
      RemoveLegacyRunContent = true
    }
    for key in pairs(meta) do meta[key] = nil end
    for key, value in pairs(replacement) do meta[key] = value end
    return true, nil, effects
  end,
  [3] = function(meta)
    local old_tier = tonumber(meta.TownTier) or 0
    local mapped_rank = ({ [0] = 0, [1] = 2, [2] = 3 })[old_tier] or 0
    local replacement = new_meta_v4(meta.AbyssSigilUnlocked)
    replacement.IntroCompleted = meta.IntroCompleted == true
    replacement.OnboardingVersion = tonumber(meta.OnboardingVersion) or 0
    replacement.TownRank = mapped_rank
    replacement.TotalVictories = tonumber(meta.TotalVictories) or 0
    replacement.ExpansionTokens = tonumber(meta.Echoes) or 0
    replacement.UnlockedSpecies = meta.UnlockedSpecies
    replacement.DefeatAffinity = meta.DefeatAffinity
    replacement.Shop = meta.Shop or replacement.Shop
    replacement.FacilityLevels = {
      Kecleon = mapped_rank >= 3 and 3 or (mapped_rank >= 1 and 2 or 1),
      Storage = mapped_rank >= 3 and 3 or (mapped_rank >= 1 and 1 or 0),
      Bank = mapped_rank >= 3 and 2 or (mapped_rank >= 2 and 1 or 0)
    }
    local old_recruitment = meta.Recruitment or {}
    replacement.Recruitment.TotalPulls = tonumber(old_recruitment.TotalPulls) or 0
    replacement.Recruitment.ConsecutiveDuplicates =
      tonumber(old_recruitment.ConsecutiveDuplicates) or 0
    if type(old_recruitment.PendingReveal) == 'table' then
      local old_pending = old_recruitment.PendingReveal
      replacement.Recruitment.PendingReveal = {
        PullNumber = old_pending.PullNumber,
        Species = old_pending.Species,
        Rarity = old_pending.Rarity,
        Duplicate = old_pending.Duplicate == true,
        RefundAmount = 0,
        LegacyExpansionTokensAwarded = tonumber(old_pending.EchoesAwarded) or 0,
        GuaranteeApplied = old_pending.GuaranteeApplied == true,
        Price = old_pending.Price
      }
    end
    local effects = {
      RemoveLegacyRunContent = true,
      NormalizeDefaultStarters = true
    }
    for key in pairs(meta) do meta[key] = nil end
    for key, value in pairs(replacement) do meta[key] = value end
    return true, nil, effects
  end,
  [4] = function(meta)
    local old_rank = tonumber(meta.TownRank) or 0
    if not is_integer(old_rank) or old_rank < 0 or old_rank > 5 then
      return false, 'legacy TownRank is invalid'
    end
    local replacement = new_meta_v10(meta.AbyssSigilUnlocked)
    -- Migration 4 must still yield the historical schema-v5 envelope so the
    -- dedicated Audino refund migration below always runs.
    replacement.SchemaVersion = 5
    replacement.IntroCompleted = meta.IntroCompleted == true
    replacement.OnboardingVersion = tonumber(meta.OnboardingVersion) or 0
    replacement.StarterSelectionCompleted = true
    replacement.TownDevelopmentPoints = math.floor(old_rank * (old_rank + 1) / 2)
    replacement.TotalVictories = tonumber(meta.TotalVictories) or 0
    replacement.ExpansionTokens = tonumber(meta.ExpansionTokens) or 0
    replacement.PurchasedExpansionTokens =
      tonumber(meta.PurchasedExpansionTokens) or 0
    replacement.UnlockedSpecies = meta.UnlockedSpecies
    replacement.DefeatAffinity = meta.DefeatAffinity
    replacement.Shop = meta.Shop or replacement.Shop
    replacement.NextAttemptSequence = tonumber(meta.NextAttemptSequence) or 1
    replacement.LastSettledAttemptSequence =
      tonumber(meta.LastSettledAttemptSequence) or 0

    local old_levels = meta.FacilityLevels or {}
    replacement.FacilityLevels.Kecleon = tonumber(old_levels.Kecleon) or 1
    replacement.FacilityLevels.Storage = tonumber(old_levels.Storage) or 0
    replacement.FacilityLevels.Bank = tonumber(old_levels.Bank) or 0
    replacement.FacilityLevels.Electivire = old_rank >= 3 and 1 or 0
    replacement.FacilityLevels.Audino = old_rank >= 4 and 1 or 0
    replacement.FacilityLevels.Spinda = old_rank >= 5 and 1 or 0

    local old_recruitment = meta.Recruitment or {}
    replacement.Recruitment.TotalPulls =
      tonumber(old_recruitment.TotalPulls) or 0
    replacement.Recruitment.ConsecutiveDuplicates =
      tonumber(old_recruitment.ConsecutiveDuplicates) or 0
    if type(old_recruitment.PendingReveal) == 'table' then
      local result = old_recruitment.PendingReveal
      replacement.Recruitment.PendingReveal = {
        FirstPullNumber = result.PullNumber,
        Results = {
          {
            PullNumber = result.PullNumber,
            Species = result.Species,
            Rarity = result.Rarity,
            Duplicate = result.Duplicate == true,
            RefundAmount = tonumber(result.RefundAmount) or 0,
            LegacyExpansionTokensAwarded =
              tonumber(result.LegacyExpansionTokensAwarded) or 0,
            GuaranteeApplied = result.GuaranteeApplied == true,
            Price = result.Price
          }
        },
        NextRevealIndex = 1,
        GrossPrice = tonumber(result.Price) or 0,
        TotalRefund = tonumber(result.RefundAmount) or 0
      }
    end

    local effects = {
      ClearAutomaticNicknames = true,
      SeedRewardedDungeons = true,
      ReconcileXatuLevel = true
    }
    for key in pairs(meta) do meta[key] = nil end
    for key, value in pairs(replacement) do meta[key] = value end
    return true, nil, effects
  end,
  [5] = function(meta)
    local levels = meta.FacilityLevels or {}
    local construction = meta.Construction or {}
    local invested = (tonumber(levels.Audino) or 0) > 0

    if type(construction.PendingReveal) == 'table' and
        construction.PendingReveal.FacilityId == 'Audino' then
      construction.PendingReveal = nil
      invested = true
    end

    if type(construction.Queue) == 'table' then
      local retained = {}
      for index = 1, #construction.Queue do
        local job = construction.Queue[index]
        if type(job) == 'table' and job.FacilityId == 'Audino' then
          invested = true
        else
          retained[#retained + 1] = job
        end
      end
      construction.Queue = retained
    end

    levels.Audino = 0
    if invested then
      meta.ExpansionTokens = (tonumber(meta.ExpansionTokens) or 0) + 1
    end
    meta.SchemaVersion = 6
    return true, nil, { AudinoReserveExpRefunded = invested }
  end,
  [6] = function(meta)
    local levels = meta.FacilityLevels or {}
    local construction = meta.Construction or {}
    local preserved_archive = tonumber(levels.Noctowl) == 1
    if preserved_archive then
      levels.Noctowl = 2
      local reveal = construction.PendingReveal
      if type(reveal) == 'table' and reveal.FacilityId == 'Noctowl' and
          reveal.ToLevel == 1 then
        reveal.FromLevel = 1
        reveal.ToLevel = 2
      end
    end
    meta.Missions = new_missions()
    meta.SchemaVersion = 7
    return true, nil, { LegacyNoctowlArchivePreserved = preserved_archive }
  end,
  [7] = function(meta)
    meta.Preferences = {
      MissionRewardStyle = 'original'
    }
    meta.PendingRewardReports = {}
    meta.SchemaVersion = 8
    return true
  end,
  [8] = function(meta)
    meta.Preferences = meta.Preferences or {}
    meta.Preferences.MissionRewardStyle = meta.Preferences.MissionRewardStyle or
      'original'
    meta.Preferences.MissionPostCompletion = 'ask'
    meta.Preferences.MissionThanks = true
    meta.SchemaVersion = 9
    return true
  end,
  [9] = function(meta)
    -- External roster/inventory data is migrated after the validated meta
    -- envelope.  Persisting "pending" makes a partial failure retryable.
    meta.SpecialSkillsMigration = { Version = 1, State = 'pending' }
    meta.SchemaVersion = 10
    return true
  end,
  [10] = function(meta)
    local old = meta.Recruitment
    if type(old) ~= 'table' or
        not is_integer(old.TotalPulls) or old.TotalPulls < 0 or
        not is_integer(old.ConsecutiveDuplicates) or
        old.ConsecutiveDuplicates < 0 or
        old.ConsecutiveDuplicates > old.TotalPulls then
      return false, 'legacy recruitment counters are invalid'
    end

    local upgraded = {
      RulesVersion = 2,
      TotalPulls = old.TotalPulls,
      ConsecutiveDuplicates = math.min(old.ConsecutiveDuplicates, 3),
      SubEpicMisses = 0,
      NonMythicMisses = 0,
      RecentResults = {},
      ReducedFlash = false,
      PendingReveal = nil
    }
    if old.PendingReveal ~= nil then
      local pending = old.PendingReveal
      if type(pending) ~= 'table' or
          not is_integer(pending.FirstPullNumber) or
          type(pending.Results) ~= 'table' or
          (#pending.Results ~= 1 and #pending.Results ~= 5) or
          not is_integer(pending.NextRevealIndex) or
          pending.NextRevealIndex < 1 or
          pending.NextRevealIndex > #pending.Results or
          not is_integer(pending.GrossPrice) or pending.GrossPrice < 0 or
          not is_integer(pending.TotalRefund) or pending.TotalRefund < 0 then
        return false, 'legacy Recruitment.PendingReveal is invalid'
      end
      local results = {}
      for index = 1, #pending.Results do
        results[index] =
          copy_legacy_recruitment_result_v11(pending.Results[index])
        upgraded.RecentResults[index] =
          copy_legacy_recruitment_result_v11(pending.Results[index])
      end
      upgraded.PendingReveal = {
        RulesVersion = 1,
        TransactionId = tostring(pending.FirstPullNumber),
        Status = 'committed',
        FirstPullNumber = pending.FirstPullNumber,
        Results = results,
        NextRevealIndex = pending.NextRevealIndex,
        GrossPrice = pending.GrossPrice,
        TotalRefund = pending.TotalRefund
      }
    end
    meta.Recruitment = upgraded
    meta.SchemaVersion = 11
    return true
  end
}

function State.MigrateMeta(meta)
  if meta == nil then return true, new_meta(false), true, nil, {} end
  if type(meta) ~= 'table' then
    return false, meta, false, 'meta envelope must be a table', {}
  end
  local version = meta.SchemaVersion
  if version == nil then version = 0 end
  if not is_integer(version) or version < 0 then
    return false, meta, false, 'invalid meta schema ' .. tostring(version), {}
  end
  if version > State.SCHEMA_VERSION then
    return false, meta, false, 'newer meta schema ' .. tostring(version), {}
  end

  local changed = false
  -- Development builds briefly emitted a scalar v10 marker.  Canonicalize it
  -- before validation so those saves remain forward-compatible.
  if version == 10 and type(meta.SpecialSkillsMigration) == 'string' and
      (meta.SpecialSkillsMigration == 'pending' or
        meta.SpecialSkillsMigration == 'done') then
    meta.SpecialSkillsMigration = {
      Version = 1,
      State = meta.SpecialSkillsMigration
    }
    changed = true
  end
  local effects = {}
  while version < State.SCHEMA_VERSION do
    local migration = META_MIGRATIONS[version]
    if migration == nil then
      return false, meta, changed,
        'missing meta migration from ' .. tostring(version), effects
    end
    local ok, err, step_effects = migration(meta)
    if not ok then return false, meta, changed, err, effects end
    if step_effects ~= nil then
      for key, value in pairs(step_effects) do effects[key] = value end
    end
    changed = true
    version = meta.SchemaVersion
  end
  local ok, err = State.ValidateMeta(meta)
  if not ok then return false, meta, changed, err, effects end
  return true, meta, changed, nil, effects
end

local function receipt_markers()
  local Settlement = require 'echoes_of_the_abyss.settlement'
  local result = {}
  if _DATA == nil or _DATA.Save == nil then return result end
  for key in luanet.each(_DATA.Save.DungeonUnlocks.Keys) do
    local marker = tostring(key)
    if string.sub(marker, 1, #Settlement.MARKER_PREFIX) ==
        Settlement.MARKER_PREFIX then
      result[#result + 1] = marker
    end
  end
  table.sort(result)
  return result
end

local function drain_legacy_settlement(meta)
  local markers = receipt_markers()
  if #markers == 0 then return true, false end
  if #markers > 1 then
    return false, false, 'multiple legacy settlement receipts require manual recovery'
  end
  local Settlement = require 'echoes_of_the_abyss.settlement'
  local receipt, parse_err = Settlement.ReceiptFromMarker(markers[1])
  if receipt == nil then
    return false, false, 'invalid legacy settlement receipt: ' .. tostring(parse_err)
  end
  local ok, result = Settlement.Apply(meta, receipt)
  if not ok then return false, false, 'legacy settlement rejected: ' .. tostring(result) end
  if result.Applied then
    _DATA.Save.ActiveTeam.Money = _DATA.Save.ActiveTeam.Money + result.WalletPayout
  end
  _DATA.Save.DungeonUnlocks:Remove(markers[1])
  PrintInfo('[EOTA] legacy_settlement_drained sequence=' ..
    tostring(receipt.RunSequence) .. ' applied=' .. tostring(result.Applied == true))
  return true, true
end

local function roster_characters()
  local result = {}
  if _DATA == nil or _DATA.Save == nil or _DATA.Save.ActiveTeam == nil then
    return result
  end
  local team = _DATA.Save.ActiveTeam
  for index = 0, team.Players.Count - 1 do result[#result + 1] = team.Players[index] end
  for index = 0, team.Guests.Count - 1 do result[#result + 1] = team.Guests[index] end
  for index = 0, team.Assembly.Count - 1 do result[#result + 1] = team.Assembly[index] end
  if _DATA.Save.CharsToStore ~= nil then
    for index = 0, _DATA.Save.CharsToStore.Count - 1 do
      result[#result + 1] = _DATA.Save.CharsToStore[index]
    end
  end
  return result
end

local function convert_inv_item(item)
  if item == nil then return 0 end
  local replacement = LEGACY_GUMMIS[tostring(item.ID)]
  if replacement == nil then return 0 end
  item.ID = replacement
  return math.max(1, tonumber(item.Amount) or 1)
end

local function convert_dictionary(storage)
  if storage == nil then return 0 end
  local converted = 0
  local additions = {}
  for source, target in pairs(LEGACY_GUMMIS) do
    if storage:ContainsKey(source) then
      local amount = tonumber(storage[source]) or 0
      converted = converted + amount
      additions[target] = (additions[target] or 0) + amount
      storage:Remove(source)
    end
  end
  for target, amount in pairs(additions) do
    storage[target] = (storage:ContainsKey(target) and
      tonumber(storage[target]) or 0) + amount
  end
  return converted
end

local function count_legacy_dictionary(storage)
  if storage == nil then return 0 end
  local count = 0
  for item_id in pairs(LEGACY_GUMMIS) do
    if storage:ContainsKey(item_id) then
      count = count + (tonumber(storage[item_id]) or 0)
    end
  end
  return count
end

local function count_legacy_inv_item(item)
  if item == nil then return 0 end
  return LEGACY_GUMMIS[tostring(item.ID)] ~= nil and
    math.max(1, tonumber(item.Amount) or 1) or 0
end

local function preflight_special_skill_save_objects(require_complete)
  if _DATA == nil or _DATA.Save == nil or
      _DATA.Save.ActiveTeam == nil then return true end
  if _DATA.GetItem == nil or _DATA:GetItem(SpecialSkills.RAINBOW_GUMMI) == nil or
      _DATA:GetItem(SpecialSkills.DX_GUMMI) == nil then
    if not require_complete then return true, nil, true end
    return false, 'new Special Skill Gummi data is unavailable'
  end
  local team = _DATA.Save.ActiveTeam
  if team == nil or team.Players == nil or team.Guests == nil or
      team.Assembly == nil or team.Storage == nil or
      team.BoxStorage == nil then
    if not require_complete then return true, nil, true end
    return false, 'active-team save collections are unavailable'
  end
  if _DATA.Save.ItemsToStore == nil or
      _DATA.Save.StorageToStore == nil or
      _DATA.Save.CharsToStore == nil then
    if not require_complete then return true, nil, true end
    return false, 'transfer-buffer save collections are unavailable'
  end
  return true
end

local function convert_special_skill_save_objects()
  if _DATA == nil or _DATA.Save == nil or
      _DATA.Save.ActiveTeam == nil then return 0, 0 end
  local save = _DATA.Save
  local team = save.ActiveTeam
  local converted = 0
  for index = 0, team:GetInvCount() - 1 do
    converted = converted + convert_inv_item(team:GetInv(index))
  end
  converted = converted + convert_dictionary(team.Storage)
  for index = 0, team.BoxStorage.Count - 1 do
    converted = converted + convert_inv_item(team.BoxStorage[index])
  end
  if save.ItemsToStore ~= nil then
    for index = 0, save.ItemsToStore.Count - 1 do
      converted = converted + convert_inv_item(save.ItemsToStore[index])
    end
  end
  converted = converted + convert_dictionary(save.StorageToStore)

  local cleared = 0
  for _, character in ipairs(roster_characters()) do
    converted = converted + convert_inv_item(character.EquippedItem)
    if SpecialSkills.ClearLegacy(character) then cleared = cleared + 1 end
  end
  return converted, cleared
end

local function count_legacy_special_skill_save_objects()
  if _DATA == nil or _DATA.Save == nil or
      _DATA.Save.ActiveTeam == nil then return 0, 0 end
  local save = _DATA.Save
  local team = save.ActiveTeam
  local gummis = 0
  for index = 0, team:GetInvCount() - 1 do
    gummis = gummis + count_legacy_inv_item(team:GetInv(index))
  end
  gummis = gummis + count_legacy_dictionary(team.Storage)
  for index = 0, team.BoxStorage.Count - 1 do
    gummis = gummis + count_legacy_inv_item(team.BoxStorage[index])
  end
  for index = 0, save.ItemsToStore.Count - 1 do
    gummis = gummis + count_legacy_inv_item(save.ItemsToStore[index])
  end
  gummis = gummis + count_legacy_dictionary(save.StorageToStore)
  local legacy_iq = 0
  for _, character in ipairs(roster_characters()) do
    gummis = gummis + count_legacy_inv_item(character.EquippedItem)
    if SpecialSkills.HasLegacy(character) then legacy_iq = legacy_iq + 1 end
    if not SpecialSkills.ValidState(character) then
      error('invalid Special Skill state after reconciliation')
    end
  end
  return gummis, legacy_iq
end

local function reconcile_special_skill_save_objects(require_complete)
  local ready, preflight_err, skip =
    preflight_special_skill_save_objects(require_complete == true)
  if not ready then return false, 0, 0, preflight_err end
  if skip then return true, 0, 0 end
  local ok, converted, cleared = pcall(convert_special_skill_save_objects)
  if not ok then
    return false, 0, 0, 'Special Skill conversion failed: ' .. tostring(converted)
  end
  local scan_ok, legacy_gummis, legacy_iq =
    pcall(count_legacy_special_skill_save_objects)
  if not scan_ok then
    return false, converted, cleared,
      'Special Skill post-scan failed: ' .. tostring(legacy_gummis)
  end
  if legacy_gummis > 0 or legacy_iq > 0 then
    return false, converted, cleared,
      'Special Skill reconciliation left legacy data'
  end
  return true, converted, cleared
end

function State.ReconcileSpecialSkills(require_complete)
  return reconcile_special_skill_save_objects(require_complete)
end

local function remove_legacy_run_content()
  if _DATA == nil or _DATA.Save == nil or _DATA.Save.ActiveTeam == nil then
    return 0, 0
  end
  local team = _DATA.Save.ActiveTeam
  local removed_items = 0
  local removed_skills = 0
  for index = team:GetInvCount() - 1, 0, -1 do
    if LEGACY_RELICS[tostring(team:GetInv(index).ID)] then
      team:RemoveFromInv(index)
      removed_items = removed_items + 1
    end
  end
  for item_id in pairs(LEGACY_RELICS) do
    if team.Storage:ContainsKey(item_id) then
      removed_items = removed_items + tonumber(team.Storage[item_id])
      team.Storage:Remove(item_id)
    end
  end
  for index = team.BoxStorage.Count - 1, 0, -1 do
    if LEGACY_RELICS[tostring(team.BoxStorage[index].ID)] then
      team.BoxStorage:RemoveAt(index)
      removed_items = removed_items + 1
    end
  end
  for _, character in ipairs(roster_characters()) do
    if LEGACY_RELICS[tostring(character.EquippedItem.ID)] then
      character:SilentDequipItem()
      removed_items = removed_items + 1
    end
    for slot = character.BaseSkills.Count - 1, 0, -1 do
      if LEGACY_REWARD_SKILLS[tostring(character.BaseSkills[slot].SkillNum)] then
        character:DeleteSkill(slot, false)
        removed_skills = removed_skills + 1
      end
    end
  end
  return removed_items, removed_skills
end

local function default_skills_match(character, template)
  if character.BaseSkills.Count ~= template.BaseSkills.Count then return false end
  for slot = 0, character.BaseSkills.Count - 1 do
    local current = character.BaseSkills[slot]
    local expected = template.BaseSkills[slot]
    if tostring(current.SkillNum) ~= tostring(expected.SkillNum) or
        current.CanForget ~= expected.CanForget then
      return false
    end
  end
  return true
end

local function normalize_default_starters()
  if _DATA == nil or _DATA.Save == nil or _DATA.Save.ActiveTeam == nil then
    return 0
  end
  local starter = {}
  for index = 1, #State.LEGACY_STARTER_SPECIES do
    starter[State.LEGACY_STARTER_SPECIES[index]] = true
  end
  local normalized = 0
  for _, character in ipairs(roster_characters()) do
    local species = tostring(character.BaseForm.Species)
    if starter[species] and character.Level == 10 and character.EXP == 0 and
        tostring(character.Nickname) == species then
      local monster_id = RogueEssence.Dungeon.MonsterID(
        species, 0, 'normal', Gender.Unknown)
      local compare_random = RogueElements.ReRandom(0)
      local level_ten = _DATA.Save.ActiveTeam:CreatePlayer(
        compare_random, monster_id, 10, '', _DATA.Start.Personality)
      if default_skills_match(character, level_ten) then
        local replacement_random = RogueElements.ReRandom(0)
        local level_five = _DATA.Save.ActiveTeam:CreatePlayer(
          replacement_random, monster_id, 5, '', _DATA.Start.Personality)
        character.Level = 5
        character.EXP = 0
        for slot = 0, character.BaseSkills.Count - 1 do
          character.BaseSkills[slot] =
            RogueEssence.Dungeon.SlotSkill(level_five.BaseSkills[slot])
        end
        character:FullRestore()
        normalized = normalized + 1
      end
    end
  end
  return normalized
end

local function clear_automatic_nicknames()
  local cleared = 0
  for _, character in ipairs(roster_characters()) do
    local species = string.lower(tostring(character.BaseForm.Species))
    local nickname = string.lower(tostring(character.Nickname))
    if nickname ~= '' and nickname == species then
      character.Nickname = ''
      cleared = cleared + 1
    end
  end
  return cleared
end

local function seed_rewarded_dungeons(meta)
  if _DATA == nil or _DATA.Save == nil then return 0 end
  local Campaign = require 'echoes_of_the_abyss.campaign'
  local active_id = type(SV.EOTA.Attempt) == 'table' and
    SV.EOTA.Attempt.DungeonId or nil
  local rewarded = {}
  for index = 1, #Campaign.DUNGEONS do
    local id = Campaign.DUNGEONS[index].Id
    -- An unsettled legacy attempt is deliberately excluded.  If it resumes,
    -- its captured eligibility decides the reward; if it is discarded it can
    -- never create a second settlement.
    if id ~= active_id and Campaign.IsCompleted(id) then
      rewarded[#rewarded + 1] = id
    end
  end
  table.sort(rewarded)
  meta.RewardedDungeons = rewarded
  return #rewarded
end

local function reconcile_xatu_level(meta)
  if _DATA == nil or _DATA.Save == nil then return false end
  local Campaign = require 'echoes_of_the_abyss.campaign'
  local compatible = math.min(3, Campaign.RecruitmentAvailabilityTier() + 1)
  if meta.FacilityLevels.Xatu >= compatible then return false end
  meta.FacilityLevels.Xatu = compatible
  return true
end

local function migrate_active_attempt(meta, legacy)
  local attempt = SV.EOTA.Attempt
  if type(attempt) ~= 'table' then return false end
  local rewarded = {}
  for index = 1, #meta.RewardedDungeons do
    rewarded[meta.RewardedDungeons[index]] = true
  end
  local changed = false
  if attempt.FirstClearEligible == nil then
    attempt.FirstClearEligible = rewarded[attempt.DungeonId] ~= true
    changed = true
  end
  if attempt.LegacyVictoryApplied == nil then
    attempt.LegacyVictoryApplied = legacy and attempt.Outcome == 'victory' or false
    changed = true
  end
  return changed
end

function State.Ensure()
  SV = SV or {}
  SV.EOTA = SV.EOTA or {}
  local existing_eota_state = SV.EOTA.Meta ~= nil or
    SV.EOTA.Story ~= nil or SV.EOTA.Intro ~= nil
  local missing_intro_state = existing_eota_state and SV.EOTA.Intro == nil
  local current_meta = SV.EOTA.Meta
  local current_version = current_meta ~= nil and current_meta.SchemaVersion or 0
  if current_version == nil then current_version = 0 end
  local legacy = type(current_version) == 'number' and
    current_version < State.SCHEMA_VERSION
  local drained = false
  if legacy then
    Recovery.BackupMainSave('migrate_meta_v11')
    if current_version == 2 and current_meta ~= nil then
      local drain_ok, did_drain, drain_err = drain_legacy_settlement(current_meta)
      if not drain_ok then return false, drain_err end
      drained = did_drain
    end
  end

  local ok, meta, changed, err, effects = State.MigrateMeta(current_meta)
  if not ok then return false, err end
  SV.EOTA.Meta = meta
  local converted_gummis, cleared_iq = 0, 0
  local special_marker = meta.SpecialSkillsMigration
  local special_pending = special_marker.State == 'pending'
  if special_pending and not legacy then
    Recovery.BackupMainSave('migrate_special_skills_v10_retry')
  end
  -- Reconcile on every Ensure, even after completion: Rogue-mode transfer
  -- buffers may be merged after the first migration pass.
  local special_ok, converted, cleared, special_err =
    State.ReconcileSpecialSkills(special_pending)
  if not special_ok then return false, special_err end
  converted_gummis = converted
  cleared_iq = cleared
  if special_pending then
    special_marker.State = 'done'
    changed = true
  end
  if effects.ProvisionRefund ~= nil and effects.ProvisionRefund > 0 and
      _DATA ~= nil and _DATA.Save ~= nil then
    _DATA.Save.ActiveTeam.Money = _DATA.Save.ActiveTeam.Money +
      effects.ProvisionRefund
    PrintInfo('[EOTA] legacy_provision_refunded amount=' ..
      tostring(effects.ProvisionRefund))
  end
  local removed_items, removed_skills = 0, 0
  local normalized_starters = 0
  local cleared_nicknames = 0
  local seeded_dungeons = 0
  if effects.RemoveLegacyRunContent then
    removed_items, removed_skills = remove_legacy_run_content()
    SV.EOTA.Run = nil
  elseif SV.EOTA.Run ~= nil then
    -- Schema v3 never owns an expedition envelope.  Seeing one after the
    -- migration indicates stale v2 data and is safer to discard than execute.
    SV.EOTA.Run = nil
    changed = true
  end
  if effects.NormalizeDefaultStarters then
    normalized_starters = normalize_default_starters()
  end
  if effects.ClearAutomaticNicknames then
    cleared_nicknames = clear_automatic_nicknames()
  end
  if effects.SeedRewardedDungeons then
    seeded_dungeons = seed_rewarded_dungeons(meta)
  end
  if effects.ReconcileXatuLevel then reconcile_xatu_level(meta) end
  if migrate_active_attempt(meta, legacy) then changed = true end
  local migrated_valid, migrated_err = State.ValidateMeta(meta)
  if not migrated_valid then return false, migrated_err end
  local story_ok, story_err, story_changed = StoryState.Ensure()
  if not story_ok then return false, story_err end
  if story_changed then changed = true end
  local intro_v1 = not missing_intro_state and
    type(SV.EOTA.Intro) == 'table' and SV.EOTA.Intro.SchemaVersion == 1
  if missing_intro_state and not legacy then
    Recovery.BackupMainSave('migrate_intro_v1')
  elseif intro_v1 then
    Recovery.BackupMainSave('migrate_intro_v2')
  end
  local intro_ok, intro_err, intro_changed =
    IntroState.Ensure(existing_eota_state)
  if not intro_ok then return false, intro_err end
  if missing_intro_state then
    meta.IntroCompleted = true
    meta.StarterSelectionCompleted = true
  end
  if intro_changed or missing_intro_state then changed = true end
  if changed or drained then
    EOTA.StateMigrationNeedsSave = true
    PrintInfo('[EOTA] meta_migrated schema=11 relics_removed=' ..
      tostring(removed_items) .. ' reward_skills_removed=' ..
      tostring(removed_skills) .. ' starters_normalized=' ..
      tostring(normalized_starters) .. ' automatic_names_cleared=' ..
      tostring(cleared_nicknames) .. ' rewarded_dungeons_seeded=' ..
      tostring(seeded_dungeons) .. ' gummis_converted=' ..
      tostring(converted_gummis) .. ' legacy_iq_cleared=' ..
      tostring(cleared_iq))
  end
  return true
end

function State.IsSigilUnlocked()
  local ok, err = State.Ensure()
  assert(ok, err)
  return SV.EOTA.Meta.AbyssSigilUnlocked == true
end

function State.MarkIntroCompleted()
  local ok, err = State.Ensure()
  assert(ok, err)
  if SV.EOTA.Meta.IntroCompleted then return false end
  Recovery.BackupMainSave('complete_intro')
  SV.EOTA.Meta.IntroCompleted = true
  local valid, validation_err = State.ValidateMeta(SV.EOTA.Meta)
  assert(valid, validation_err)
  return true
end

function State.MarkOnboardingCompleted()
  local ok, err = State.Ensure()
  assert(ok, err)
  if SV.EOTA.Meta.OnboardingVersion >= State.ONBOARDING_VERSION then return false end
  Recovery.BackupMainSave('complete_onboarding')
  SV.EOTA.Meta.OnboardingVersion = State.ONBOARDING_VERSION
  local valid, validation_err = State.ValidateMeta(SV.EOTA.Meta)
  assert(valid, validation_err)
  return true
end

function State.RecordDefeatAffinity(species)
  local ok, err = State.Ensure()
  assert(ok, err)
  assert(valid_species(species), 'invalid defeated species')
  local affinity = SV.EOTA.Meta.DefeatAffinity
  affinity[species] = (affinity[species] or 0) + 1
  return affinity[species]
end

function State.ApplyBossVictory(meta, dungeon_id, final_dungeon, first_clear_eligible)
  assert(type(meta) == 'table' and
    type(dungeon_id) == 'string' and
    string.match(dungeon_id, '^eota_[a-z0-9_]+$') ~= nil and
    type(final_dungeon) == 'boolean' and
    type(first_clear_eligible) == 'boolean',
    'boss completion contract is invalid')
  meta.TotalVictories = meta.TotalVictories + 1
  local already_rewarded = false
  for index = 1, #meta.RewardedDungeons do
    if meta.RewardedDungeons[index] == dungeon_id then
      already_rewarded = true
      break
    end
  end
  local token_awarded = first_clear_eligible and not already_rewarded
  if token_awarded then
    meta.RewardedDungeons[#meta.RewardedDungeons + 1] = dungeon_id
    table.sort(meta.RewardedDungeons)
    meta.ExpansionTokens = meta.ExpansionTokens + 1
  end
  if final_dungeon then meta.AbyssSigilUnlocked = true end
  return {
    VictoryNumber = meta.TotalVictories,
    TokenAwarded = token_awarded,
    FirstClear = token_awarded
  }
end

function State.RecordBossVictory(dungeon_id, final_dungeon, first_clear_eligible)
  local ok, err = State.Ensure()
  assert(ok, err)
  local result = State.ApplyBossVictory(
    SV.EOTA.Meta, dungeon_id, final_dungeon, first_clear_eligible)
  local valid, validation_err = State.ValidateMeta(SV.EOTA.Meta)
  assert(valid, validation_err)
  return result
end

function State.ResetShopRefreshCount()
  local ok, err = State.Ensure()
  assert(ok, err)
  local previous = SV.EOTA.Meta.Shop.RefreshCount
  SV.EOTA.Meta.Shop.RefreshCount = 0
  return previous ~= 0
end

function State.AssertHubClean()
  local ok, err = State.Ensure()
  assert(ok, err)
  assert(SV.EOTA.Run == nil, 'legacy run state leaked into the schema-v11 hub')
  return true
end

function State.ResetMeta()
  Recovery.BackupMainSave('reset_test_meta')
  SV = SV or {}
  SV.EOTA = {
    Meta = new_meta(false), Story = StoryState.New(), Intro = IntroState.New()
  }
end

return State
