local Recruitment = {}

Recruitment.REVEAL_KEYS = {
  New = 'Recruitment_Reveal_New',
  Duplicate = 'Recruitment_Reveal_Duplicate',
  LegacyDuplicate = 'Recruitment_Reveal_LegacyDuplicate'
}

Recruitment.RARITIES = {
  common = { BaseWeight = 100, DuplicateRefundPercent = 25 },
  uncommon = { BaseWeight = 40, DuplicateRefundPercent = 35 },
  rare = { BaseWeight = 15, DuplicateRefundPercent = 50 },
  epic = { BaseWeight = 5, DuplicateRefundPercent = 75 },
  mythic = { BaseWeight = 1, DuplicateRefundPercent = 100 }
}

Recruitment.CATALOG_CONTRACT = {
  SchemaVersion = 3,
  SourceGameVersion = '0.8.12.0',
  SourceDumpAssetCommit = '9d864d1425f002b051e7a54fffc639988d8ef9c9',
  CanonicalSHA256 = '98622FDEBB4B4BBE79AC3425125FA390E2748CCC66AE671580A1C0D43D89D06B',
  Count = 906,
  RecruitableCount = 905,
  RarityCounts = {
    common = 221, uncommon = 129, rare = 24, epic = 384, mythic = 148
  },
  AvailabilityCounts = { [0] = 223, [1] = 374, [2] = 905 }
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

local function expected_rarity(join_rate)
  if join_rate >= 50 then return 'common' end
  if join_rate >= 20 then return 'uncommon' end
  if join_rate >= 1 then return 'rare' end
  if join_rate >= -39 then return 'epic' end
  return 'mythic'
end

local function expected_availability_tier(species, rarity)
  if species == 'phantump' or species == 'numel' or species == 'wimpod' then
    return 0
  end
  if rarity == 'common' then return 0 end
  if rarity == 'uncommon' or rarity == 'rare' then return 1 end
  return 2
end

function Recruitment.ValidateCatalog(catalog)
  local contract = Recruitment.CATALOG_CONTRACT
  assert(type(catalog) == 'table' and
    catalog.SchemaVersion == contract.SchemaVersion and
    catalog.SourceGameVersion == contract.SourceGameVersion and
    catalog.SourceDumpAssetCommit == contract.SourceDumpAssetCommit and
    catalog.CanonicalSHA256 == contract.CanonicalSHA256 and
    catalog.Count == contract.Count and
    catalog.RecruitableCount == contract.RecruitableCount,
    'recruitment catalog metadata does not match the pinned contract')

  local entries = catalog_entries(catalog)
  assert(#entries == contract.Count,
    'recruitment catalog must contain exactly 906 species')
  local rarity_counts = {}
  local availability_counts = { [0] = 0, [1] = 0, [2] = 0 }
  local recruitable_count = 0
  local previous = nil
  for index = 1, #entries do
    local entry = entries[index]
    assert(type(entry) == 'table' and valid_species(entry.Id) and
      is_integer(entry.IndexNum) and entry.IndexNum > 0 and
      is_integer(entry.JoinRate) and Recruitment.RARITIES[entry.Rarity] ~= nil and
      is_integer(entry.AvailabilityTier) and entry.AvailabilityTier >= 0 and
      entry.AvailabilityTier <= 2 and
      type(entry.Recruitable) == 'boolean' and
      entry.Form == 0 and entry.Skin == 'normal' and entry.Gender == 'unknown',
      'invalid recruitment catalog entry at index ' .. tostring(index))
    assert(previous == nil or previous < entry.Id,
      'recruitment catalog must be unique and lexically sorted')
    assert(entry.Rarity == expected_rarity(entry.JoinRate),
      'recruitment rarity does not match JoinRate for ' .. entry.Id)
    assert(entry.AvailabilityTier == expected_availability_tier(entry.Id, entry.Rarity),
      'recruitment availability tier does not match rarity for ' .. entry.Id)
    assert(entry.Recruitable == (entry.Id ~= 'celebi'),
      'Celebi must be the only non-recruitable catalog species')
    previous = entry.Id
    rarity_counts[entry.Rarity] = (rarity_counts[entry.Rarity] or 0) + 1
    if entry.Recruitable then
      recruitable_count = recruitable_count + 1
      for tier = entry.AvailabilityTier, 2 do
        availability_counts[tier] = availability_counts[tier] + 1
      end
    end
  end
  assert(recruitable_count == contract.RecruitableCount,
    'recruitment catalog recruitable count changed')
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
    local rarity = type(entry) == 'table' and Recruitment.RARITIES[entry.Rarity] or nil
    assert(type(entry) == 'table' and valid_species(entry.Id) and
      is_integer(entry.AvailabilityTier) and entry.AvailabilityTier >= 0 and
      entry.AvailabilityTier <= 2 and
      rarity ~= nil, 'invalid recruitment catalog entry')
    assert(seen[entry.Id] == nil, 'duplicate recruitment catalog species')
    seen[entry.Id] = true
    if entry.Recruitable ~= false and entry.AvailabilityTier <= availability_tier then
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
  local rarity = Recruitment.RARITIES[entry.Rarity]
  assert(rarity ~= nil, 'unknown recruitment rarity')
  local defeats = defeat_affinity[entry.Id] or 0
  assert(is_integer(defeats) and defeats >= 0, 'invalid species defeat affinity')
  return rarity.BaseWeight * (1 + math.min(defeats, 20))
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
    total = total + entry.Weight
    rarity_weights[entry.Rarity] = (rarity_weights[entry.Rarity] or 0) + entry.Weight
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
  local odds = Recruitment.GetOdds(
    catalog, availability_tier, meta.DefeatAffinity,
    owned_species or meta.UnlockedSpecies)
  local duplicates = meta.Recruitment.ConsecutiveDuplicates
  assert(is_integer(duplicates) and duplicates >= 0,
    'invalid duplicate counter')
  return {
    Price = Recruitment.GetPrice(meta.Recruitment.TotalPulls),
    ConsecutiveDuplicates = duplicates,
    GuaranteeReady = duplicates >= 3 and odds.LockedCount > 0,
    Odds = odds,
    RarityBasisPoints = Recruitment.GetRarityBasisPoints(odds),
    AvailabilityTier = availability_tier,
    TopAffinities = Recruitment.GetTopAffinities(
      catalog, availability_tier, meta.DefeatAffinity, affinity_limit or 3)
  }
end

function Recruitment.Select(catalog, availability_tier, defeat_affinity, unlocked,
    consecutive_duplicates, next_int)
  assert(is_integer(consecutive_duplicates) and consecutive_duplicates >= 0,
    'invalid duplicate counter')
  assert(type(next_int) == 'function', 'recruitment selection requires RNG adapter')
  local odds = Recruitment.GetOdds(
    catalog, availability_tier, defeat_affinity, unlocked)
  assert(#odds.Entries > 0 and odds.TotalWeight > 0,
    'no species are available for recruitment')

  local guarantee = consecutive_duplicates >= 3 and odds.LockedCount > 0
  local pool = {}
  local total = 0
  for index = 1, #odds.Entries do
    local entry = odds.Entries[index]
    if not guarantee or not entry.Unlocked then
      pool[#pool + 1] = entry
      total = total + entry.Weight
    end
  end

  local roll = next_int(total)
  assert(is_integer(roll) and roll >= 0 and roll < total,
    'recruitment RNG returned an out-of-range value')
  local cursor = roll
  local selected = nil
  for index = 1, #pool do
    local entry = pool[index]
    if cursor < entry.Weight then
      selected = entry
      break
    end
    cursor = cursor - entry.Weight
  end
  assert(selected ~= nil, 'weighted recruitment selection failed')
  local duplicate = selected.Unlocked == true
  return {
    Species = selected.Id,
    Rarity = selected.Rarity,
    Duplicate = duplicate,
    GuaranteeApplied = guarantee,
    Roll = roll,
    TotalWeight = total
  }
end

local function validate_meta(meta)
  assert(type(meta) == 'table' and type(meta.Recruitment) == 'table',
    'recruitment meta is missing')
  assert(is_integer(meta.Recruitment.TotalPulls) and
    meta.Recruitment.TotalPulls >= 0, 'invalid total pulls')
  assert(is_integer(meta.Recruitment.ConsecutiveDuplicates) and
    meta.Recruitment.ConsecutiveDuplicates >= 0 and
    meta.Recruitment.ConsecutiveDuplicates <= meta.Recruitment.TotalPulls,
    'invalid duplicate counter')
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
  local first = meta.Recruitment.TotalPulls + 1
  local results = {}
  local gross = 0
  local refund = 0
  for index = 1, count do
    local selection = Recruitment.Select(
      catalog, availability_tier, meta.DefeatAffinity, shadow_unlocked,
      shadow_duplicates, next_int)
    selection.PullNumber = first + index - 1
    selection.Price = Recruitment.GetPrice(selection.PullNumber - 1)
    selection.RefundAmount = selection.Duplicate and
      Recruitment.GetDuplicateRefund(selection.Price, selection.Rarity) or 0
    selection.LegacyExpansionTokensAwarded = 0
    results[index] = selection
    gross = gross + selection.Price
    refund = refund + selection.RefundAmount
    if selection.Duplicate then
      shadow_duplicates = shadow_duplicates + 1
    else
      shadow_duplicates = 0
      shadow_unlocked[#shadow_unlocked + 1] = selection.Species
      table.sort(shadow_unlocked)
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
      meta.Recruitment.ConsecutiveDuplicates + 1
  end
  meta.Recruitment.TotalPulls = transaction.PullNumber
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
    FirstPullNumber = transaction.FirstPullNumber,
    Results = transaction.Results,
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
  local message = STRINGS:Format(
    STRINGS.MapStrings[key], species_name, tostring(value))
  if not automated then
    local xatu = CH('Xatu')
    if xatu ~= nil then GROUND:CharSetEmote(xatu, 'glowing', 3) end
    SOUND:PlayFanfare('Fanfare/Treasure')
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
  local pending = envelope.Results[envelope.NextRevealIndex]
  if envelope.NextRevealIndex >= #envelope.Results then
    SV.EOTA.Meta.Recruitment.PendingReveal = nil
  else
    envelope.NextRevealIndex = envelope.NextRevealIndex + 1
  end
  local valid, validation_err = State.ValidateMeta(SV.EOTA.Meta)
  assert(valid, validation_err)
  _DATA:SaveMainGameState()
  PrintInfo('[EOTA] recruitment_reveal_completed pull=' ..
    tostring(pending.PullNumber) .. ' species=' .. pending.Species)
  return pending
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
