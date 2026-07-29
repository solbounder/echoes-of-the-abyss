package.loaded['echoes_of_the_abyss.recovery'] = {
  BackupMainSave = function() return true end
}

local State = require 'echoes_of_the_abyss.state'
local Town = require 'echoes_of_the_abyss.town'
local Attempt = require 'echoes_of_the_abyss.attempt'
local Recruitment = require 'echoes_of_the_abyss.recruitment'
local Shop = require 'echoes_of_the_abyss.shop'

local cases = 0

local function v3(tier, echoes)
  return {
    SchemaVersion = 3,
    IntroCompleted = true,
    OnboardingVersion = 1,
    TownTier = tier,
    AbyssSigilUnlocked = true,
    TotalVictories = 7,
    Echoes = echoes,
    UnlockedSpecies = { 'chikorita', 'riolu', 'vulpix' },
    DefeatAffinity = {},
    Recruitment = {
      TotalPulls = 0, ConsecutiveDuplicates = 0, PendingReveal = nil
    },
    Shop = {
      Stock = { { ItemId = 'berry_oran', Amount = 1, Price = 80 } },
      RefreshCount = 0
    }
  }
end

local expected_points = { [0] = 0, [1] = 3, [2] = 6 }
for tier = 0, 2 do
  local ok, meta, changed, err, effects = State.MigrateMeta(v3(tier, tier + 2))
  assert(ok and err == nil and changed and meta.SchemaVersion == 11,
    tostring(err))
  assert(meta.TownDevelopmentPoints == expected_points[tier] and
    meta.ExpansionTokens == tier + 2 and meta.PurchasedExpansionTokens == 0)
  assert(meta.NextAttemptSequence == 1 and meta.LastSettledAttemptSequence == 0)
  assert(meta.StarterSelectionCompleted == true and
    effects.NormalizeDefaultStarters == true and
    effects.ClearAutomaticNicknames == true and State.ValidateMeta(meta))
  cases = cases + 1
end

local old_pending = {
  PullNumber = 2, Species = 'riolu', Rarity = 'common', Duplicate = true,
  RefundAmount = 125, LegacyExpansionTokensAwarded = 0,
  GuaranteeApplied = false, Price = 525
}
local v4 = {
  SchemaVersion = 4, IntroCompleted = true, OnboardingVersion = 1,
  TownRank = 3, AbyssSigilUnlocked = false, TotalVictories = 4,
  ExpansionTokens = 2, PurchasedExpansionTokens = 1,
  FacilityLevels = { Kecleon = 3, Storage = 2, Bank = 2 },
  UnlockedSpecies = { 'chikorita', 'riolu', 'vulpix' }, DefeatAffinity = {},
  Recruitment = {
    TotalPulls = 2, ConsecutiveDuplicates = 1, PendingReveal = old_pending
  },
  Shop = { Stock = { { ItemId = 'berry_oran', Amount = 1, Price = 80 } },
    RefreshCount = 3 },
  NextAttemptSequence = 5, LastSettledAttemptSequence = 3
}
local migrated_ok, migrated = State.MigrateMeta(v4)
assert(migrated_ok and migrated.SchemaVersion == 11 and
  migrated.TownDevelopmentPoints == 6 and migrated.FacilityLevels.Electivire == 1 and
  migrated.FacilityLevels.Audino == 0 and migrated.Construction.NextSequence == 1)
local batch = migrated.Recruitment.PendingReveal
assert(batch.FirstPullNumber == 2 and #batch.Results == 1 and
  batch.Results[1].Species == 'riolu' and batch.NextRevealIndex == 1 and
  batch.GrossPrice == 525 and batch.TotalRefund == 125)
cases = cases + 1

local newer = { SchemaVersion = 11, Sentinel = 'preserve' }
local ok, same, changed = State.MigrateMeta(newer)
assert(not ok and same == newer and not changed and same.Sentinel == 'preserve')
cases = cases + 1

local price_cases = {
  [0] = 5000, [1] = 10000, [2] = 10000, [3] = 20000,
  [4] = 20000, [5] = 50000, [7] = 50000, [8] = 100000,
  [12] = 100000, [13] = 250000, [99] = 250000
}
for purchased, expected in pairs(price_cases) do
  assert(Town.GetExpansionTokenPrice({ PurchasedExpansionTokens = purchased }) == expected)
end
cases = cases + 1

assert(Attempt.GetInterest(1, 100000, 5) == 0)
assert(Attempt.GetInterest(2, 100000, 0) == 0)
assert(Attempt.GetInterest(2, 100000, 1) == 250)
assert(Attempt.GetInterest(3, 10000, 1) == 200)
assert(Attempt.GetInterest(3, 100000, 1) == 750)
assert(Attempt.GetInterest(4, 100000, 1) == 2000)
cases = cases + 1

assert(Recruitment.GetDuplicateRefund(500, 'common') == 125)
assert(Recruitment.GetDuplicateRefund(525, 'uncommon') == 175)
assert(Recruitment.GetDuplicateRefund(575, 'rare') == 275)
assert(Recruitment.GetDuplicateRefund(625, 'epic') == 450)
assert(Recruitment.GetDuplicateRefund(675, 'mythic') == 675)
assert(Recruitment.GetBatchPrice(0, 5) == 2750)
assert(Recruitment.GetBatchPrice(10, 5) == 4000)
cases = cases + 1

for tier = 0, 2 do
  for _, entry in ipairs(Shop.GetAvailablePool(tier)) do
    assert(entry.ItemId ~= 'gummi_rainbow' and entry.ItemId ~= 'gummi_dx',
      'Special Skill Gummis must not enter regular shop stock')
  end
end
cases = cases + 1

local catalog = {
  { Id = 'a', AvailabilityTier = 0, Rarity = 'common' },
  { Id = 'b', AvailabilityTier = 0, Rarity = 'common' },
  { Id = 'c', AvailabilityTier = 0, Rarity = 'rare' }
}
local recruit_meta = {
  ExpansionTokens = 0,
  UnlockedSpecies = { 'a' },
  DefeatAffinity = {},
  Recruitment = { TotalPulls = 3, ConsecutiveDuplicates = 3, PendingReveal = nil,
    RecentResults = {} }
}
local calls = 0
local planned = Recruitment.PlanBatch(recruit_meta, catalog, 5,
  function(total)
    calls = calls + 1
    return 0
  end, 0)
assert(#planned.Results == 5 and not planned.Results[1].Duplicate and
  planned.Results[1].Species == 'b')
for index = 2, 4 do assert(planned.Results[index].Duplicate) end
assert(planned.Results[5].Rarity == 'rare' and not planned.Results[5].Duplicate and
  planned.Results[5].Guarantees.FiveRare)
local pending = Recruitment.CommitBatch(recruit_meta, planned)
assert(recruit_meta.Recruitment.TotalPulls == 8 and
  recruit_meta.Recruitment.ConsecutiveDuplicates == 0 and
  #pending.Results == 5 and pending.NextRevealIndex == 1 and calls == 10 and
  pending.Results[1].RulesVersion == 2 and
  pending.Results[1].Guarantees.NewSpecies == true and
  pending.Results[1].TierRoll < pending.Results[1].TierTotal and
  pending.Results[1].SpeciesRoll < pending.Results[1].SpeciesTotal)
cases = cases + 1
assert(#recruit_meta.Recruitment.RecentResults == 5 and
  recruit_meta.Recruitment.RecentResults[1] ~= pending.Results[1])
local first_pending, advanced = Recruitment.AcknowledgeReveal(recruit_meta,
  pending.TransactionId, pending.Results[1].PullNumber)
assert(advanced and first_pending.PullNumber == pending.FirstPullNumber)
local stale, stale_advanced = Recruitment.AcknowledgeReveal(recruit_meta,
  pending.TransactionId, first_pending.PullNumber)
assert(stale == nil and not stale_advanced and
  recruit_meta.Recruitment.PendingReveal.NextRevealIndex == 2)
cases = cases + 1

-- Tier availability masks renormalize the fixed 60/25/10/4/1 basis; affinity
-- changes only the within-tier candidate choice.
local masks = { 'common', 'uncommon', 'rare', 'epic', 'mythic' }
for mask = 1, 31 do
  local entries, expected = {}, 0
  for bit = 1, 5 do
    if math.floor(mask / 2 ^ (bit - 1)) % 2 == 1 then
      entries[#entries + 1] = { Id = 'm' .. tostring(bit), AvailabilityTier = 0, Rarity = masks[bit] }
      expected = expected + Recruitment.RARITIES[masks[bit]].BaseWeight
    end
  end
  local odds = Recruitment.GetProductionOdds(entries, 0, {}, {})
  assert(odds.TotalWeight == expected)
  local basis = Recruitment.GetRarityBasisPoints(odds)
  for bit = 1, 5 do
    local rarity = masks[bit]
    local included = math.floor(mask / 2 ^ (bit - 1)) % 2 == 1
    local expected_basis = included and math.floor(
      (Recruitment.RARITIES[rarity].BaseWeight * 10000 +
        math.floor(expected / 2)) / expected) or 0
    assert(basis[rarity] == expected_basis)
  end
end
local affinity_catalog = {
  { Id = 'a', AvailabilityTier = 0, Rarity = 'common' },
  { Id = 'b', AvailabilityTier = 0, Rarity = 'common' },
  { Id = 'c', AvailabilityTier = 0, Rarity = 'rare' }
}
assert(Recruitment.GetProductionOdds(affinity_catalog, 0, {}, {}).TotalWeight ==
  Recruitment.GetProductionOdds(affinity_catalog, 0, { a = 20 }, {}).TotalWeight)
cases = cases + 1

local pity_catalog = {
  { Id = 'pc', AvailabilityTier = 0, Rarity = 'common' },
  { Id = 'pu', AvailabilityTier = 0, Rarity = 'uncommon' },
  { Id = 'pr', AvailabilityTier = 0, Rarity = 'rare' },
  { Id = 'pe', AvailabilityTier = 0, Rarity = 'epic' },
  { Id = 'pm', AvailabilityTier = 0, Rarity = 'mythic' }
}
local function pity_meta(sub_epic, non_mythic, duplicates, unlocked)
  return {
    ExpansionTokens = 0,
    UnlockedSpecies = unlocked or {},
    DefeatAffinity = {},
    Recruitment = {
      RulesVersion = 2,
      TotalPulls = 100,
      ConsecutiveDuplicates = duplicates or 0,
      SubEpicMisses = sub_epic,
      NonMythicMisses = non_mythic,
      RecentResults = {},
      ReducedFlash = false,
      PendingReveal = nil
    }
  }
end

local epic_plan = Recruitment.PlanBatch(
  pity_meta(24, 0), pity_catalog, 1, function() return 0 end, 0)
assert(epic_plan.Results[1].Rarity == 'epic' and
  epic_plan.Results[1].Guarantees.EpicPity and
  not epic_plan.Results[1].Guarantees.MythicPity)
local both_plan = Recruitment.PlanBatch(
  pity_meta(24, 99), pity_catalog, 1, function() return 0 end, 0)
assert(both_plan.Results[1].Rarity == 'mythic' and
  both_plan.Results[1].Guarantees.EpicPity and
  both_plan.Results[1].Guarantees.MythicPity)
cases = cases + 1

local paused_catalog = {
  { Id = 'pc', AvailabilityTier = 0, Rarity = 'common' },
  { Id = 'pr', AvailabilityTier = 0, Rarity = 'rare' }
}
local paused_meta = pity_meta(24, 99)
local paused_plan = Recruitment.PlanBatch(
  paused_meta, paused_catalog, 1, function() return 0 end, 0)
Recruitment.CommitBatch(paused_meta, paused_plan)
assert(paused_meta.Recruitment.SubEpicMisses == 24 and
  paused_meta.Recruitment.NonMythicMisses == 99 and
  not paused_plan.Results[1].Guarantees.EpicPity and
  not paused_plan.Results[1].Guarantees.MythicPity)
cases = cases + 1

local deferred_meta = pity_meta(24, 99, 3, { 'pm' })
local deferred_status = Recruitment.GetStatus(
  deferred_meta, pity_catalog, 3, 0)
assert(not deferred_status.GuaranteeReady and
  deferred_status.GuaranteeDeferred)
local deferred = Recruitment.PlanBatch(
  deferred_meta, pity_catalog, 1, function() return 0 end, 0)
assert(deferred.Results[1].Species == 'pm' and
  deferred.Results[1].Duplicate and
  not deferred.Results[1].Guarantees.NewSpecies and
  deferred.Results[1].Guarantees.EpicPity and
  deferred.Results[1].Guarantees.MythicPity)
Recruitment.CommitBatch(deferred_meta, deferred)
assert(deferred_meta.Recruitment.ConsecutiveDuplicates == 3)
deferred_meta.Recruitment.PendingReveal = nil
local compatible = Recruitment.PlanBatch(
  deferred_meta, pity_catalog, 1, function() return 0 end, 0)
assert(not compatible.Results[1].Duplicate and
  compatible.Results[1].Guarantees.NewSpecies)
cases = cases + 1

local trim_catalog = {
  { Id = 'pc', AvailabilityTier = 0, Rarity = 'common' }
}
local trim_meta = pity_meta(0, 0, 0, { 'pc' })
trim_meta.Recruitment.TotalPulls = 0
for pull = 1, 101 do
  local batch_to_trim = Recruitment.PlanBatch(
    trim_meta, trim_catalog, 1, function() return 0 end, 0)
  Recruitment.CommitBatch(trim_meta, batch_to_trim)
  trim_meta.Recruitment.PendingReveal = nil
end
assert(#trim_meta.Recruitment.RecentResults == 100 and
  trim_meta.Recruitment.RecentResults[1].PullNumber == 2 and
  trim_meta.Recruitment.RecentResults[100].PullNumber == 101)
cases = cases + 1

local repull_meta = {
  ExpansionTokens = 0,
  UnlockedSpecies = { 'a' },
  DefeatAffinity = {},
  Recruitment = { TotalPulls = 1, ConsecutiveDuplicates = 1, PendingReveal = nil }
}
local repull = Recruitment.PlanBatch(repull_meta, catalog, 1,
  function() return 0 end, 0, {})
assert(repull.Results[1].Species == 'a' and not repull.Results[1].Duplicate and
  repull.Results[1].RefundAmount == 0)
Recruitment.CommitBatch(repull_meta, repull, {})
assert(#repull_meta.UnlockedSpecies == 1 and
  repull_meta.Recruitment.ConsecutiveDuplicates == 0)
cases = cases + 1

local fresh_ok, fresh = State.MigrateMeta(nil)
assert(fresh_ok and State.ValidateMeta(fresh))
local first = State.ApplyBossVictory(
  fresh, 'eota_bramble_woods', false, true)
local repeat_clear = State.ApplyBossVictory(
  fresh, 'eota_bramble_woods', false, false)
assert(first.TokenAwarded and not repeat_clear.TokenAwarded and
  fresh.TotalVictories == 2 and fresh.ExpansionTokens == 1 and
  #fresh.RewardedDungeons == 1 and
  fresh.RewardedDungeons[1] == 'eota_bramble_woods' and
  State.ValidateMeta(fresh))
cases = cases + 1

EOTA_MODULE_HARNESS_RESULT_JSON = '{' ..
  '"schemaVersion":11,' ..
  '"kind":"economy-v8",' ..
  '"passed":true,' ..
  '"cases":' .. tostring(cases) ..
  '}'
