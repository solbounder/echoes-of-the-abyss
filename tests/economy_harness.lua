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
  assert(ok and err == nil and changed and meta.SchemaVersion == 10,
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
assert(migrated_ok and migrated.SchemaVersion == 10 and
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
  { Id = 'b', AvailabilityTier = 0, Rarity = 'common' }
}
local recruit_meta = {
  ExpansionTokens = 0,
  UnlockedSpecies = { 'a' },
  DefeatAffinity = {},
  Recruitment = { TotalPulls = 3, ConsecutiveDuplicates = 3, PendingReveal = nil }
}
local calls = 0
local planned = Recruitment.PlanBatch(recruit_meta, catalog, 5,
  function(total)
    calls = calls + 1
    if calls == 1 then return 0 end
    return total - 1
  end, 0)
assert(#planned.Results == 5 and not planned.Results[1].Duplicate and
  planned.Results[1].Species == 'b')
for index = 2, 5 do assert(planned.Results[index].Duplicate) end
local pending = Recruitment.CommitBatch(recruit_meta, planned)
assert(recruit_meta.Recruitment.TotalPulls == 8 and
  recruit_meta.Recruitment.ConsecutiveDuplicates == 4 and
  #pending.Results == 5 and pending.NextRevealIndex == 1 and calls == 5)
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
  '"schemaVersion":10,' ..
  '"kind":"economy-v8",' ..
  '"passed":true,' ..
  '"cases":' .. tostring(cases) ..
  '}'
