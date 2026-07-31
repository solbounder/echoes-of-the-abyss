local Recruitment = {}

Recruitment.REVEAL_KEYS = {
  New = 'Recruitment_Reveal_New',
  Duplicate = 'Recruitment_Reveal_Duplicate',
  LegacyDuplicate = 'Recruitment_Reveal_LegacyDuplicate'
}

Recruitment.RARITIES = {
  common = { BaseWeight = 50, DuplicateRefundPercent = 25, Rank = 1 },
  uncommon = { BaseWeight = 25, DuplicateRefundPercent = 35, Rank = 2 },
  rare = { BaseWeight = 15, DuplicateRefundPercent = 50, Rank = 3 },
  epic = { BaseWeight = 6, DuplicateRefundPercent = 75, Rank = 4 },
  mythic = { BaseWeight = 3, DuplicateRefundPercent = 100, Rank = 5 },
  urecho = { BaseWeight = 1, DuplicateRefundPercent = 100, Rank = 6 }
}

Recruitment.RARITY_ORDER = {
  'common', 'uncommon', 'rare', 'epic', 'mythic', 'urecho'
}
Recruitment.RARITY_TOKENS = {
  common = { Shape = 'circle', Color = 'gray', Pips = 1 },
  uncommon = { Shape = 'diamond', Color = 'green', Pips = 2 },
  rare = { Shape = 'triangle', Color = 'blue', Pips = 3 },
  epic = { Shape = 'star', Color = 'violet', Pips = 4 },
  mythic = { Shape = 'crown', Color = 'gold', Pips = 5 },
  urecho = { Shape = 'hexagon', Color = 'prism', Pips = 6 }
}

local function xatu_archive(title, odds, archive)
  local ok, capable = pcall(function()
    return GAME:HasEotaPresentationCapability('xatu_resonance_archive_v1')
  end)
  if not ok or capable ~= true then return nil end
  local opened, shown = pcall(function()
    return UI:OpenXatuResonanceArchive(
      title or '', odds or '', archive or '')
  end)
  if not opened or shown ~= true then return nil end
  local waited = pcall(function() UI:WaitXatuResonanceArchive() end)
  if not waited then return nil end
  return true
end

function Recruitment.OpenArchive(title, odds, archive)
  return xatu_archive(title, odds, archive)
end

Recruitment.CATALOG_CONTRACT = {
  SchemaVersion = 4,
  SourceGameVersion = '0.8.12.0',
  SourceDumpAssetCommit = '9d864d1425f002b051e7a54fffc639988d8ef9c9',
  CuratedPoolSHA256 = 'F2C029D723A7300C0DE5DC069687FEA648E822BF84585A052DEC0694B4BE75E7',
  CanonicalSHA256 = 'F1BBC48033CF2CFDAA047F159297AAFBAF6E88A8D55CB9971E48DD519FC7A8F8',
  Count = 906,
  RecruitableCount = 905,
  DrawableCount = 465,
  RarityCounts = {
    common = 121, uncommon = 123, rare = 94, epic = 44, mythic = 58,
    urecho = 25
  },
  AvailabilityCounts = { [0] = 274, [1] = 338, [2] = 465 }
}

local function is_integer(value)
  return type(value) == 'number' and math.type(value) == 'integer'
end

local function valid_species(species)
  return type(species) == 'string' and
    string.match(species, '^[a-z0-9_]+$') ~= nil
end

local function unlocked_lookup(unlocked)
  assert(type(unlocked) == 'table', 'unlocked species must be a list')
  local result = {}
  for index = 1, #unlocked do
    local species = unlocked[index]
    assert(valid_species(species), 'invalid unlocked species')
    assert(result[species] == nil, 'duplicate unlocked species')
    result[species] = true
  end
  return result
end

local function catalog_entries(catalog)
  assert(type(catalog) == 'table', 'recruitment catalog must be a table')
  if catalog.Entries ~= nil then
    assert(type(catalog.Entries) == 'table',
      'recruitment catalog Entries must be a list')
    return catalog.Entries
  end
  return catalog
end

function Recruitment.ValidateCatalog(catalog)
  local contract = Recruitment.CATALOG_CONTRACT
  assert(type(catalog) == 'table' and
    catalog.SchemaVersion == contract.SchemaVersion and
    catalog.SourceGameVersion == contract.SourceGameVersion and
    catalog.SourceDumpAssetCommit == contract.SourceDumpAssetCommit and
    catalog.CuratedPoolSHA256 == contract.CuratedPoolSHA256 and
    catalog.CanonicalSHA256 == contract.CanonicalSHA256 and
    catalog.Count == contract.Count and
    catalog.RecruitableCount == contract.RecruitableCount and
    catalog.DrawableCount == contract.DrawableCount,
    'recruitment catalog metadata does not match the pinned contract')

  local entries = catalog_entries(catalog)
  assert(#entries == contract.Count,
    'recruitment catalog must contain exactly 906 species')
  local rarity_counts = {}
  local availability_counts = { [0] = 0, [1] = 0, [2] = 0 }
  local recruitable_count = 0
  local drawable_count = 0
  local previous = nil
  for index = 1, #entries do
    local entry = entries[index]
    assert(type(entry) == 'table' and valid_species(entry.Id) and
      is_integer(entry.IndexNum) and entry.IndexNum > 0 and
      is_integer(entry.JoinRate) and
      type(entry.Recruitable) == 'boolean' and
      type(entry.Drawable) == 'boolean' and
      entry.Form == 0 and entry.Skin == 'normal' and entry.Gender == 'unknown',
      'invalid recruitment catalog entry at index ' .. tostring(index))
    assert(previous == nil or previous < entry.Id,
      'recruitment catalog must be unique and lexically sorted')
    assert(entry.Recruitable == (entry.Id ~= 'celebi'),
      'Celebi must be the only non-recruitable catalog species')
    if entry.Drawable then
      assert(entry.Recruitable and Recruitment.RARITIES[entry.Rarity] ~= nil and
        is_integer(entry.AvailabilityTier) and entry.AvailabilityTier >= 0 and
        entry.AvailabilityTier <= 2,
        'invalid drawable recruitment catalog entry for ' .. entry.Id)
      drawable_count = drawable_count + 1
      rarity_counts[entry.Rarity] = (rarity_counts[entry.Rarity] or 0) + 1
      for tier = entry.AvailabilityTier, 2 do
        availability_counts[tier] = availability_counts[tier] + 1
      end
    else
      assert(entry.Rarity == nil and entry.AvailabilityTier == nil,
        'nondrawable recruitment entry kept rarity/tier for ' .. entry.Id)
    end
    previous = entry.Id
    if entry.Recruitable then
      recruitable_count = recruitable_count + 1
    end
  end
  assert(recruitable_count == contract.RecruitableCount,
    'recruitment catalog recruitable count changed')
  assert(drawable_count == contract.DrawableCount,
    'recruitment catalog drawable count changed')
  for rarity, count in pairs(contract.RarityCounts) do
    assert(rarity_counts[rarity] == count,
      'recruitment rarity count changed for ' .. rarity)
  end
  for tier = 0, 2 do
    assert(availability_counts[tier] == contract.AvailabilityCounts[tier],
      'recruitment availability count changed for town tier ' .. tostring(tier))
  end
  return true
end

local function eligible(catalog, availability_tier)
  local entries = catalog_entries(catalog)
  assert(is_integer(availability_tier) and availability_tier >= 0 and
    availability_tier <= 2, 'invalid campaign availability tier')
  local result = {}
  local seen = {}
  for index = 1, #entries do
    local entry = entries[index]
    assert(type(entry) == 'table' and valid_species(entry.Id) and
      type(entry.Drawable) == 'boolean',
      'invalid recruitment catalog entry')
    assert(seen[entry.Id] == nil, 'duplicate recruitment catalog species')
    seen[entry.Id] = true
    if entry.Drawable then
      assert(Recruitment.RARITIES[entry.Rarity] ~= nil and
        is_integer(entry.AvailabilityTier) and entry.AvailabilityTier >= 0 and
        entry.AvailabilityTier <= 2 and entry.Recruitable ~= false,
        'invalid drawable recruitment catalog entry')
    else
      assert(entry.Rarity == nil and entry.AvailabilityTier == nil,
        'nondrawable recruitment entry kept rarity/tier')
    end
    if entry.Drawable and entry.Recruitable ~= false and
        entry.AvailabilityTier <= availability_tier then
      result[#result + 1] = {
        Id = entry.Id,
        AvailabilityTier = entry.AvailabilityTier,
      Rarity = entry.Rarity
      }
    end
  end
  table.sort(result, function(left, right) return left.Id < right.Id end)
  return result
end

function Recruitment.GetPrice(total_pulls)
  assert(is_integer(total_pulls) and total_pulls >= 0, 'invalid total pull count')
  return 500 + 25 * total_pulls
end

function Recruitment.GetBatchPrice(total_pulls, count)
  assert(is_integer(total_pulls) and total_pulls >= 0 and
    (count == 1 or count == 5), 'invalid recruitment batch request')
  local total = 0
  for offset = 0, count - 1 do
    total = total + Recruitment.GetPrice(total_pulls + offset)
  end
  return total
end

function Recruitment.GetDuplicateRefund(price, rarity)
  assert(is_integer(price) and price >= 0, 'invalid recruitment price')
  local rule = Recruitment.RARITIES[rarity]
  assert(rule ~= nil, 'unknown recruitment rarity')
  local raw = price * rule.DuplicateRefundPercent / 100
  return math.max(25, math.floor(raw / 25) * 25)
end

function Recruitment.EffectiveWeight(entry, defeat_affinity)
  assert(Recruitment.RARITIES[entry.Rarity] ~= nil, 'unknown recruitment rarity')
  local defeats = defeat_affinity[entry.Id] or 0
  assert(is_integer(defeats) and defeats >= 0, 'invalid species defeat affinity')
  return 1 + math.min(defeats, 20)
end

function Recruitment.GetOdds(catalog, availability_tier, defeat_affinity, unlocked)
  assert(type(defeat_affinity) == 'table', 'defeat affinity must be a table')
  local owned = unlocked_lookup(unlocked)
  local entries = eligible(catalog, availability_tier)
  local total = 0
  local locked_count = 0
  local rarity_weights = {}
  for index = 1, #entries do
    local entry = entries[index]
    entry.Weight = Recruitment.EffectiveWeight(entry, defeat_affinity)
    entry.Unlocked = owned[entry.Id] == true
    if not entry.Unlocked then locked_count = locked_count + 1 end
    rarity_weights[entry.Rarity] = Recruitment.RARITIES[entry.Rarity].BaseWeight
  end
  for _, rarity in ipairs(Recruitment.RARITY_ORDER) do
    if rarity_weights[rarity] ~= nil then total = total + rarity_weights[rarity] end
  end
  return {
    Entries = entries,
    TotalWeight = total,
    LockedCount = locked_count,
    RarityWeights = rarity_weights
  }
end

function Recruitment.GetRarityBasisPoints(odds)
  assert(type(odds) == 'table' and type(odds.RarityWeights) == 'table' and
    is_integer(odds.TotalWeight) and odds.TotalWeight > 0,
    'invalid recruitment odds summary')
  local result = {}
  for rarity in pairs(Recruitment.RARITIES) do
    local weight = odds.RarityWeights[rarity] or 0
    assert(is_integer(weight) and weight >= 0,
      'invalid recruitment rarity weight')
    result[rarity] = math.floor(
      (weight * 10000 + math.floor(odds.TotalWeight / 2)) / odds.TotalWeight)
  end
  return result
end

local function rank(rarity) return Recruitment.RARITIES[rarity].Rank end

local function has_tier_at_least(odds, rarity)
  local floor_rank = rank(rarity)
  for tier in pairs(odds.Tiers) do
    if rank(tier) >= floor_rank then return true end
  end
  return false
end

-- The returned object is deliberately the sole odds source for both UI and RNG.
function Recruitment.GetProductionOdds(catalog, availability_tier, defeat_affinity,
    unlocked, rarity_floor, unowned_only)
  local base = Recruitment.GetOdds(catalog, availability_tier, defeat_affinity, unlocked)
  rarity_floor = rarity_floor or 'common'
  local floor_rank = rank(rarity_floor)
  local tiers, total = {}, 0
  for _, rarity in ipairs(Recruitment.RARITY_ORDER) do
    local candidates, candidate_total = {}, 0
    if rank(rarity) >= floor_rank then
      for _, entry in ipairs(base.Entries) do
        if entry.Rarity == rarity and (not unowned_only or not entry.Unlocked) then
          candidates[#candidates + 1] = entry
          candidate_total = candidate_total + entry.Weight
        end
      end
    end
    if #candidates > 0 then
      local weight = Recruitment.RARITIES[rarity].BaseWeight
      tiers[rarity] = { Candidates = candidates, CandidateWeight = candidate_total,
        TierWeight = weight }
      total = total + weight
    end
  end
  return { Entries = base.Entries, LockedCount = base.LockedCount, Tiers = tiers,
    TotalWeight = total, RarityWeights = (function()
      local result = {}; for rarity, tier in pairs(tiers) do result[rarity] = tier.TierWeight end; return result
    end)(), RarityFloor = rarity_floor, UnownedOnly = unowned_only == true }
end

function Recruitment.GetTopAffinities(catalog, availability_tier, defeat_affinity, limit)
  assert(type(defeat_affinity) == 'table' and is_integer(limit) and limit >= 1,
    'invalid recruitment affinity summary request')
  local entries = eligible(catalog, availability_tier)
  local result = {}
  for index = 1, #entries do
    local species = entries[index].Id
    local defeats = defeat_affinity[species] or 0
    assert(is_integer(defeats) and defeats >= 0,
      'invalid species defeat affinity')
    if defeats > 0 then
      result[#result + 1] = {
        Species = species,
        Defeats = defeats,
        Multiplier = 1 + math.min(defeats, 20)
      }
    end
  end
  table.sort(result, function(left, right)
    if left.Defeats ~= right.Defeats then return left.Defeats > right.Defeats end
    return left.Species < right.Species
  end)
  while #result > limit do table.remove(result) end
  return result
end

function Recruitment.GetStatus(meta, catalog, affinity_limit, availability_tier,
    owned_species)
  assert(type(meta) == 'table' and type(meta.Recruitment) == 'table',
    'recruitment meta is missing')
  if availability_tier == nil then
    local Campaign = require 'echoes_of_the_abyss.campaign'
    availability_tier = math.min(
      Campaign.RecruitmentAvailabilityTier(), meta.FacilityLevels.Xatu - 1)
  end
  local base_odds = Recruitment.GetProductionOdds(
    catalog, availability_tier, meta.DefeatAffinity,
    owned_species or meta.UnlockedSpecies)
  local duplicates = meta.Recruitment.ConsecutiveDuplicates
  assert(is_integer(duplicates) and duplicates >= 0,
    'invalid duplicate counter')
  local epic_available = has_tier_at_least(base_odds, 'epic')
  local mythic_available = has_tier_at_least(base_odds, 'mythic')
  local epic_due = (meta.Recruitment.SubEpicMisses or 0) >= 24 and epic_available
  local mythic_due = (meta.Recruitment.NonMythicMisses or 0) >= 99 and mythic_available
  local floor = mythic_due and 'mythic' or (epic_due and 'epic' or 'common')
  local locked_odds = duplicates >= 3 and Recruitment.GetProductionOdds(
    catalog, availability_tier, meta.DefeatAffinity,
    owned_species or meta.UnlockedSpecies, floor, true) or nil
  local new_species_compatible =
    locked_odds ~= nil and locked_odds.TotalWeight > 0
  local odds = new_species_compatible and locked_odds or
    Recruitment.GetProductionOdds(catalog, availability_tier,
      meta.DefeatAffinity, owned_species or meta.UnlockedSpecies, floor)
  return {
    Price = Recruitment.GetPrice(meta.Recruitment.TotalPulls),
    ConsecutiveDuplicates = duplicates,
    GuaranteeReady = new_species_compatible,
    GuaranteeDeferred = duplicates >= 3 and not new_species_compatible and
      base_odds.LockedCount > 0,
    Odds = odds,
    BaseOdds = base_odds,
    RarityBasisPoints = Recruitment.GetRarityBasisPoints(odds),
    AvailabilityTier = availability_tier,
    TopAffinities = Recruitment.GetTopAffinities(
      catalog, availability_tier, meta.DefeatAffinity, affinity_limit or 3),
    EpicPityPaused = (meta.Recruitment.SubEpicMisses or 0) >= 24 and not epic_available,
    MythicPityPaused = (meta.Recruitment.NonMythicMisses or 0) >= 99 and not mythic_available
  }
end

function Recruitment.Select(catalog, availability_tier, defeat_affinity, unlocked,
    consecutive_duplicates, next_int, rarity_floor, force_unowned, flags)
  assert(is_integer(consecutive_duplicates) and consecutive_duplicates >= 0,
    'invalid duplicate counter')
  assert(type(next_int) == 'function', 'recruitment selection requires RNG adapter')
  local odds = Recruitment.GetProductionOdds(catalog, availability_tier,
    defeat_affinity, unlocked, rarity_floor or 'common', force_unowned)
  assert(#odds.Entries > 0 and odds.TotalWeight > 0,
    'no species are available for recruitment')
  local tier_roll = next_int(odds.TotalWeight)
  assert(is_integer(tier_roll) and tier_roll >= 0 and tier_roll < odds.TotalWeight,
    'recruitment RNG returned an out-of-range value')
  local cursor, selected_tier = tier_roll, nil
  for _, rarity in ipairs(Recruitment.RARITY_ORDER) do
    local tier = odds.Tiers[rarity]
    if tier ~= nil then
      if cursor < tier.TierWeight then selected_tier = tier; break end
      cursor = cursor - tier.TierWeight
    end
  end
  assert(selected_tier ~= nil, 'rarity selection failed')
  local candidate_roll = next_int(selected_tier.CandidateWeight)
  assert(is_integer(candidate_roll) and candidate_roll >= 0 and candidate_roll < selected_tier.CandidateWeight,
    'recruitment candidate RNG returned an out-of-range value')
  cursor = candidate_roll
  local selected = nil
  for _, entry in ipairs(selected_tier.Candidates) do
    if cursor < entry.Weight then selected = entry
      break
    end
    cursor = cursor - entry.Weight
  end
  assert(selected ~= nil, 'weighted recruitment selection failed')
  local duplicate = selected.Unlocked == true
  return {
    RulesVersion = 2,
    Species = selected.Id,
    Rarity = selected.Rarity,
    Duplicate = duplicate,
    GuaranteeApplied = force_unowned == true,
    Guarantees = { NewSpecies = force_unowned == true,
      FiveRare = flags and flags.FiveRare == true or false,
      EpicPity = flags and flags.EpicPity == true or false,
      MythicPity = flags and flags.MythicPity == true or false },
    TierRoll = tier_roll, TierTotal = odds.TotalWeight,
    SpeciesRoll = candidate_roll, SpeciesTotal = selected_tier.CandidateWeight
  }
end

local function validate_meta(meta)
  assert(type(meta) == 'table' and type(meta.Recruitment) == 'table',
    'recruitment meta is missing')
  assert(is_integer(meta.Recruitment.TotalPulls) and
    meta.Recruitment.TotalPulls >= 0, 'invalid total pulls')
  assert(is_integer(meta.Recruitment.ConsecutiveDuplicates) and
    meta.Recruitment.ConsecutiveDuplicates >= 0 and
    meta.Recruitment.ConsecutiveDuplicates <= 3,
    'invalid duplicate counter')
  assert((meta.Recruitment.SubEpicMisses == nil or (is_integer(meta.Recruitment.SubEpicMisses) and meta.Recruitment.SubEpicMisses >= 0 and meta.Recruitment.SubEpicMisses <= 24)) and
    (meta.Recruitment.NonMythicMisses == nil or (is_integer(meta.Recruitment.NonMythicMisses) and meta.Recruitment.NonMythicMisses >= 0 and meta.Recruitment.NonMythicMisses <= 99)), 'invalid rarity pity counter')
  assert(meta.Recruitment.PendingReveal == nil,
    'a recruitment reveal is already pending')
  assert(is_integer(meta.ExpansionTokens) and meta.ExpansionTokens >= 0,
    'invalid Expansion Token balance')
  unlocked_lookup(meta.UnlockedSpecies)
end

local function copy_list(source)
  local result = {}
  for index = 1, #source do result[index] = source[index] end
  return result
end

function Recruitment.PlanBatch(meta, catalog, count, next_int, availability_tier,
    owned_species)
  validate_meta(meta)
  assert(count == 1 or count == 5, 'recruitment batch must contain one or five calls')
  if availability_tier == nil then
    local Campaign = require 'echoes_of_the_abyss.campaign'
    availability_tier = math.min(
      Campaign.RecruitmentAvailabilityTier(), meta.FacilityLevels.Xatu - 1)
  end
  local shadow_unlocked = copy_list(owned_species or meta.UnlockedSpecies)
  local shadow_duplicates = meta.Recruitment.ConsecutiveDuplicates
  local sub_epic = meta.Recruitment.SubEpicMisses or 0
  local non_mythic = meta.Recruitment.NonMythicMisses or 0
  local first = meta.Recruitment.TotalPulls + 1
  local results = {}
  local gross = 0
  local refund = 0
  for index = 1, count do
    local base_odds = Recruitment.GetProductionOdds(catalog, availability_tier,
      meta.DefeatAffinity, shadow_unlocked)
    local epic_available = has_tier_at_least(base_odds, 'epic')
    local mythic_available = has_tier_at_least(base_odds, 'mythic')
    local epic_pity = sub_epic >= 24 and epic_available
    local mythic_pity = non_mythic >= 99 and mythic_available
    local floor = mythic_pity and 'mythic' or (epic_pity and 'epic' or 'common')
    local five_rare = count == 5 and index == 5
    if five_rare then
      local earlier_rare = false
      for prior = 1, #results do if rank(results[prior].Rarity) >= rank('rare') then earlier_rare = true end end
      if not earlier_rare then
        local rare_odds = Recruitment.GetProductionOdds(catalog, availability_tier,
          meta.DefeatAffinity, shadow_unlocked, 'rare')
        if rare_odds.TotalWeight == 0 then error('no Rare+ tier is available for five-pull guarantee') end
        if rank(floor) < rank('rare') then floor = 'rare' end
      else five_rare = false end
    end
    -- Check the duplicate latch against the final (strongest) floor; an empty
    -- intersection deliberately leaves it armed for a later compatible pull.
    local unowned = shadow_duplicates >= 3
    local locked_odds = unowned and Recruitment.GetProductionOdds(catalog,
      availability_tier, meta.DefeatAffinity, shadow_unlocked, floor, true) or nil
    if locked_odds ~= nil and locked_odds.TotalWeight == 0 then unowned = false end
    local selection = Recruitment.Select(
      catalog, availability_tier, meta.DefeatAffinity, shadow_unlocked,
      shadow_duplicates, next_int, floor, unowned,
      { FiveRare = five_rare, EpicPity = epic_pity, MythicPity = mythic_pity })
    selection.PullNumber = first + index - 1
    selection.EpicTierAvailable = epic_available
    selection.MythicTierAvailable = mythic_available
    selection.Price = Recruitment.GetPrice(selection.PullNumber - 1)
    selection.RefundAmount = selection.Duplicate and
      Recruitment.GetDuplicateRefund(selection.Price, selection.Rarity) or 0
    selection.LegacyExpansionTokensAwarded = 0
    results[index] = selection
    gross = gross + selection.Price
    refund = refund + selection.RefundAmount
    if selection.Duplicate then
      shadow_duplicates = math.min(3, shadow_duplicates + 1)
    else
      shadow_duplicates = 0
      shadow_unlocked[#shadow_unlocked + 1] = selection.Species
      table.sort(shadow_unlocked)
    end
    if epic_available then
      sub_epic = rank(selection.Rarity) >= rank('epic') and 0 or
        math.min(24, sub_epic + 1)
    end
    if mythic_available then
      non_mythic = rank(selection.Rarity) >= rank('mythic') and 0 or
        math.min(99, non_mythic + 1)
    end
  end
  return {
    FirstPullNumber = first,
    Results = results,
    GrossPrice = gross,
    TotalRefund = refund
  }
end

function Recruitment.PlanPull(meta, catalog, next_int, availability_tier)
  return Recruitment.PlanBatch(
    meta, catalog, 1, next_int, availability_tier).Results[1]
end

local copy_result

local function apply_result(meta, transaction, owned, historical)
  assert((owned[transaction.Species] == true) == transaction.Duplicate,
    'recruitment duplicate flag does not match sequential ownership')
  local expected_refund = transaction.Duplicate and
    Recruitment.GetDuplicateRefund(transaction.Price, transaction.Rarity) or 0
  assert(transaction.RefundAmount == expected_refund,
    'recruitment duplicate refund changed')
  if not transaction.Duplicate then
    if historical[transaction.Species] ~= true then
      meta.UnlockedSpecies[#meta.UnlockedSpecies + 1] = transaction.Species
      table.sort(meta.UnlockedSpecies)
      historical[transaction.Species] = true
    end
    owned[transaction.Species] = true
    meta.Recruitment.ConsecutiveDuplicates = 0
  else
    meta.Recruitment.ConsecutiveDuplicates =
      math.min(3, meta.Recruitment.ConsecutiveDuplicates + 1)
  end
  if transaction.EpicTierAvailable then
    meta.Recruitment.SubEpicMisses =
      rank(transaction.Rarity) >= rank('epic') and 0 or
      math.min(24, (meta.Recruitment.SubEpicMisses or 0) + 1)
  end
  if transaction.MythicTierAvailable then
    meta.Recruitment.NonMythicMisses =
      rank(transaction.Rarity) >= rank('mythic') and 0 or
      math.min(99, (meta.Recruitment.NonMythicMisses or 0) + 1)
  end
  meta.Recruitment.TotalPulls = transaction.PullNumber
  local history = meta.Recruitment.RecentResults
  if type(history) == 'table' then
    history[#history + 1] = copy_result(transaction)
    while #history > 100 do table.remove(history, 1) end
  end
end

copy_result = function(source)
  local copy = {
    RulesVersion = source.RulesVersion, PullNumber = source.PullNumber,
    Species = source.Species, Rarity = source.Rarity, Duplicate = source.Duplicate,
    RefundAmount = source.RefundAmount,
    LegacyExpansionTokensAwarded = source.LegacyExpansionTokensAwarded,
    GuaranteeApplied = source.GuaranteeApplied, Price = source.Price,
    EpicTierAvailable = source.EpicTierAvailable,
    MythicTierAvailable = source.MythicTierAvailable,
    TierRoll = source.TierRoll, TierTotal = source.TierTotal,
    SpeciesRoll = source.SpeciesRoll, SpeciesTotal = source.SpeciesTotal
  }
  if source.RulesVersion == 2 then
    copy.Guarantees = { NewSpecies = source.Guarantees.NewSpecies,
      FiveRare = source.Guarantees.FiveRare, EpicPity = source.Guarantees.EpicPity,
      MythicPity = source.Guarantees.MythicPity }
  end
  return copy
end

function Recruitment.CommitBatch(meta, transaction, owned_species)
  validate_meta(meta)
  assert(type(transaction) == 'table' and type(transaction.Results) == 'table' and
    (#transaction.Results == 1 or #transaction.Results == 5) and
    is_integer(transaction.FirstPullNumber) and
    transaction.FirstPullNumber == meta.Recruitment.TotalPulls + 1 and
    is_integer(transaction.GrossPrice) and transaction.GrossPrice >= 0 and
    is_integer(transaction.TotalRefund) and transaction.TotalRefund >= 0,
    'invalid recruitment batch transaction')
  local owned = unlocked_lookup(owned_species or meta.UnlockedSpecies)
  local historical = unlocked_lookup(meta.UnlockedSpecies)
  local gross = 0
  local refund = 0
  for index = 1, #transaction.Results do
    local result = transaction.Results[index]
    assert(type(result) == 'table' and valid_species(result.Species) and
      Recruitment.RARITIES[result.Rarity] ~= nil and
      type(result.Duplicate) == 'boolean' and
      type(result.GuaranteeApplied) == 'boolean' and
      result.RulesVersion == 2 and type(result.Guarantees) == 'table' and
      type(result.Guarantees.NewSpecies) == 'boolean' and type(result.Guarantees.FiveRare) == 'boolean' and
      type(result.Guarantees.EpicPity) == 'boolean' and type(result.Guarantees.MythicPity) == 'boolean' and
      type(result.EpicTierAvailable) == 'boolean' and type(result.MythicTierAvailable) == 'boolean' and
      is_integer(result.RefundAmount) and result.RefundAmount >= 0 and
      result.LegacyExpansionTokensAwarded == 0 and
      is_integer(result.PullNumber) and
      result.PullNumber == transaction.FirstPullNumber + index - 1 and
      is_integer(result.Price) and
      result.Price == Recruitment.GetPrice(result.PullNumber - 1),
      'invalid recruitment result transaction')
    gross = gross + result.Price
    refund = refund + result.RefundAmount
    apply_result(meta, result, owned, historical)
  end
  assert(gross == transaction.GrossPrice and refund == transaction.TotalRefund,
    'recruitment batch totals changed')
  meta.Recruitment.PendingReveal = {
    RulesVersion = 2, TransactionId = tostring(transaction.FirstPullNumber), Status = 'committed',
    FirstPullNumber = transaction.FirstPullNumber,
    Results = (function()
      local copied = {}; for i = 1, #transaction.Results do copied[i] = copy_result(transaction.Results[i]) end; return copied
    end)(),
    NextRevealIndex = 1,
    GrossPrice = transaction.GrossPrice,
    TotalRefund = transaction.TotalRefund
  }
  return meta.Recruitment.PendingReveal
end

function Recruitment.Commit(meta, transaction)
  local batch = {
    FirstPullNumber = transaction.PullNumber,
    Results = { transaction },
    GrossPrice = transaction.Price,
    TotalRefund = transaction.RefundAmount
  }
  local pending = Recruitment.CommitBatch(meta, batch)
  return pending.Results[1]
end

function Recruitment.CurrentPendingResult(meta)
  assert(type(meta) == 'table' and type(meta.Recruitment) == 'table',
    'recruitment meta is missing')
  local pending = meta.Recruitment.PendingReveal
  if pending == nil then return nil end
  return pending.Results[pending.NextRevealIndex]
end

local function locale_code()
  return string.lower(tostring(STRINGS:LocaleCode()))
end

function Recruitment.ValidateRevealResources()
  for _, key in pairs(Recruitment.REVEAL_KEYS) do
    local value = STRINGS.MapStrings[key]
    assert(type(value) == 'string' and #value >= 20,
      'missing or incomplete recruitment reveal resource ' .. key)
  end
  return true
end

local function reveal_message(pending)
  local monster = _DATA:GetMonster(pending.Species)
  assert(monster ~= nil, 'pending recruitment species data is missing')
  local species_name = monster.Name:ToLocal()
  local key = Recruitment.REVEAL_KEYS.New
  local value = pending.RefundAmount
  if pending.Duplicate then key = Recruitment.REVEAL_KEYS.Duplicate end
  if pending.LegacyExpansionTokensAwarded > 0 then
    key = Recruitment.REVEAL_KEYS.LegacyDuplicate
    value = pending.LegacyExpansionTokensAwarded
  end
  return species_name,
    STRINGS:Format(STRINGS.MapStrings[key], species_name, tostring(value))
end

function Recruitment.PresentPendingReveal(pending, automated, auto_dismiss)
  assert(type(pending) == 'table' and valid_species(pending.Species) and
    Recruitment.RARITIES[pending.Rarity] ~= nil and
    type(pending.Duplicate) == 'boolean' and
    is_integer(pending.RefundAmount) and pending.RefundAmount >= 0 and
    is_integer(pending.LegacyExpansionTokensAwarded) and
    pending.LegacyExpansionTokensAwarded >= 0 and
    is_integer(pending.PullNumber) and pending.PullNumber > 0,
    'invalid pending recruitment reveal')
  assert(type(automated) == 'boolean',
    'recruitment reveal automation flag must be boolean')
  if auto_dismiss == nil then auto_dismiss = false end
  assert(type(auto_dismiss) == 'boolean' and not (automated and auto_dismiss),
    'invalid recruitment reveal render mode')
  Recruitment.ValidateRevealResources()

  local species_name, message = reveal_message(pending)
  -- Emergency dialogue fallback only. Production presentation is owned by the
  -- Ground-map Resonance Chamber and the engine patch exposes Archive/status
  -- text only.
  local reduced_flash = SV and SV.EOTA and SV.EOTA.Meta and
    SV.EOTA.Meta.Recruitment and
    SV.EOTA.Meta.Recruitment.ReducedFlash == true
  if not automated then
    local xatu = CH('Xatu')
    if xatu ~= nil then GROUND:CharSetEmote(xatu, 'glowing', 3) end
    if not reduced_flash then SOUND:PlayFanfare('Fanfare/Treasure') end
    GAME:WaitFrames(24)
    UI:SetSpeaker(species_name, true, pending.Species, 0, 'normal', Gender.Unknown)
    UI:SetSpeakerEmotion(pending.Duplicate and 'Worried' or 'Happy', false)
    if auto_dismiss then UI:SetAutoFinish(true) end
    local closer = nil
    if auto_dismiss then
      closer = TASK:BranchCoroutine(function()
        GAME:WaitFrames(2)
        _MENU:RemoveMenu()
      end)
    end
    UI:WaitShowDialogue(message)
    if closer ~= nil then TASK:JoinCoroutines({ closer }) end
    if auto_dismiss then UI:SetAutoFinish(false) end
  end
  PrintInfo('[EOTA] recruitment_reveal_presented pull=' ..
    tostring(pending.PullNumber) .. ' species=' .. pending.Species ..
    ' duplicate=' .. tostring(pending.Duplicate) ..
    ' lang=' .. locale_code() .. ' visible=' .. tostring(not automated) ..
    ' automated=' .. tostring(automated) ..
    ' auto_dismiss=' .. tostring(auto_dismiss))
  return message
end

function Recruitment.SetReducedFlash(meta, enabled)
  assert(type(meta) == 'table' and type(meta.Recruitment) == 'table' and type(enabled) == 'boolean', 'invalid reduced-flash preference')
  meta.Recruitment.ReducedFlash = enabled
end

function Recruitment.Pull(catalog, count)
  local State = require 'echoes_of_the_abyss.state'
  local Recovery = require 'echoes_of_the_abyss.recovery'
  local Team = require 'echoes_of_the_abyss.team'
  local ok, err = State.Ensure()
  assert(ok, err)
  local meta = SV.EOTA.Meta
  count = count or 1
  if count ~= 1 and count ~= 5 then return false, 'invalid_count', 0 end
  if count == 5 and meta.FacilityLevels.Xatu < 3 then
    return false, 'xatu_level_required', 0
  end
  assert(meta.Recruitment.PendingReveal == nil,
    'complete the pending recruitment reveal before another pull')
  local gross_price = Recruitment.GetBatchPrice(
    meta.Recruitment.TotalPulls, count)
  if _DATA.Save.ActiveTeam.Money < gross_price then
    return false, 'insufficient_funds', gross_price
  end
  if count == 5 then
    local availability = math.min((require 'echoes_of_the_abyss.campaign').RecruitmentAvailabilityTier(), meta.FacilityLevels.Xatu - 1)
    local rare_plus = Recruitment.GetProductionOdds(catalog, availability,
      meta.DefeatAffinity, Team.GetRosterSpecies(), 'rare')
    if rare_plus.TotalWeight == 0 then return false, 'rare_unavailable', gross_price end
  end

  Recovery.BackupMainSave('recruitment_pull')
  local owned_species = Team.GetRosterSpecies()
  local transaction = Recruitment.PlanBatch(meta, catalog, count,
    function(total) return _DATA.Save.Rand:Next(total) end, nil, owned_species)
  assert(transaction.GrossPrice == gross_price,
    'recruitment batch price changed during transaction')
  _DATA.Save.ActiveTeam.Money = _DATA.Save.ActiveTeam.Money - gross_price
  local pending = Recruitment.CommitBatch(meta, transaction, owned_species)
  _DATA.Save.ActiveTeam.Money =
    _DATA.Save.ActiveTeam.Money + pending.TotalRefund
  for index = 1, #pending.Results do
    local result = pending.Results[index]
    if not result.Duplicate then
      local created = Team.MaterializeRecruit(result.Species)
      assert(created == true, 'new recruitment result already exists in the roster')
    end
  end
  local valid, validation_err = State.ValidateMeta(meta)
  assert(valid, validation_err)
  GAME:GroundSave()
  PrintInfo('[EOTA] recruitment_committed first_pull=' ..
    tostring(pending.FirstPullNumber) .. ' count=' .. tostring(#pending.Results) ..
    ' gross_price=' .. tostring(pending.GrossPrice) ..
    ' total_refund=' .. tostring(pending.TotalRefund) ..
    ' wallet=' .. tostring(_DATA.Save.ActiveTeam.Money) ..
    ' pending_reveal=true')
  return true, pending, gross_price
end

function Recruitment.CompletePendingReveal()
  local State = require 'echoes_of_the_abyss.state'
  local Recovery = require 'echoes_of_the_abyss.recovery'
  local ok, err = State.Ensure()
  assert(ok, err)
  local envelope = SV.EOTA.Meta.Recruitment.PendingReveal
  if envelope == nil then return nil end
  Recovery.BackupMainSave('complete_recruitment_reveal')
  local pending, advanced = Recruitment.AcknowledgeReveal(SV.EOTA.Meta,
    tostring(envelope.TransactionId or envelope.FirstPullNumber),
    envelope.Results[envelope.NextRevealIndex].PullNumber)
  assert(advanced == true, 'current recruitment reveal acknowledgement failed')
  local valid, validation_err = State.ValidateMeta(SV.EOTA.Meta)
  assert(valid, validation_err)
  _DATA:SaveMainGameState()
  PrintInfo('[EOTA] recruitment_reveal_completed pull=' ..
    tostring(pending.PullNumber) .. ' species=' .. pending.Species)
  return pending
end

-- A presentation acknowledgement is intentionally idempotent: stale callbacks
-- cannot consume a later result in the committed envelope.
function Recruitment.AcknowledgeReveal(meta, transaction_id, pull_number)
  assert(type(meta) == 'table' and type(meta.Recruitment) == 'table', 'recruitment meta is missing')
  local envelope = meta.Recruitment.PendingReveal
  if envelope == nil or tostring(envelope.TransactionId or envelope.FirstPullNumber) ~= tostring(transaction_id) then return nil, false end
  local pending = envelope.Results[envelope.NextRevealIndex]
  if pending == nil or pending.PullNumber ~= pull_number then return nil, false end
  if envelope.NextRevealIndex >= #envelope.Results then meta.Recruitment.PendingReveal = nil else envelope.NextRevealIndex = envelope.NextRevealIndex + 1 end
  return pending, true
end

function Recruitment.ReconcilePendingReveal(automated, auto_dismiss)
  assert(type(automated) == 'boolean',
    'recruitment reveal automation flag must be boolean')
  local State = require 'echoes_of_the_abyss.state'
  local ok, err = State.Ensure()
  assert(ok, err)
  local last = nil
  while SV.EOTA.Meta.Recruitment.PendingReveal ~= nil do
    local pending = Recruitment.CurrentPendingResult(SV.EOTA.Meta)
    Recruitment.PresentPendingReveal(pending, automated, auto_dismiss)
    last = Recruitment.CompletePendingReveal()
  end
  return last
end

return Recruitment
