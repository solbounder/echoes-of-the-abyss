package.loaded['echoes_of_the_abyss.recovery'] = {
  BackupMainSave = function() return true end
}

local State = require 'echoes_of_the_abyss.state'

local cases = 0

local function fresh_v10()
  local ok, meta = State.MigrateMeta(nil)
  assert(ok and meta.SchemaVersion == 11)
  meta.SchemaVersion = 10
  meta.Recruitment = {
    TotalPulls = 0,
    ConsecutiveDuplicates = 0,
    PendingReveal = nil
  }
  return meta
end

local ok, fresh, changed, err = State.MigrateMeta(nil)
assert(ok and changed and err == nil and fresh.SchemaVersion == 11)
assert(fresh.Recruitment.RulesVersion == 2 and
  fresh.Recruitment.TotalPulls == 0 and
  fresh.Recruitment.ConsecutiveDuplicates == 0 and
  fresh.Recruitment.SubEpicMisses == 0 and
  fresh.Recruitment.NonMythicMisses == 0 and
  #fresh.Recruitment.RecentResults == 0 and
  fresh.Recruitment.ReducedFlash == false and
  State.ValidateMeta(fresh))
cases = cases + 1

local legacy = fresh_v10()
legacy.Recruitment.TotalPulls = 8
legacy.Recruitment.ConsecutiveDuplicates = 5
local results = {}
local gross, refund = 0, 0
for index = 1, 5 do
  local pull = index + 3
  local price = 500 + 25 * (pull - 1)
  local amount = math.max(25, math.floor((price * 25 / 100) / 25) * 25)
  results[index] = {
    PullNumber = pull,
    Species = 'numel',
    Rarity = 'common',
    Duplicate = true,
    RefundAmount = amount,
    LegacyExpansionTokensAwarded = 0,
    GuaranteeApplied = index == 1,
    Price = price
  }
  gross = gross + price
  refund = refund + amount
end
legacy.Recruitment.PendingReveal = {
  FirstPullNumber = 4,
  Results = results,
  NextRevealIndex = 3,
  GrossPrice = gross,
  TotalRefund = refund
}

local migrated_ok, migrated, migrated_changed, migrated_err =
  State.MigrateMeta(legacy)
assert(migrated_ok and migrated_changed and migrated_err == nil and
  migrated.SchemaVersion == 11 and
  migrated.Recruitment.RulesVersion == 2 and
  migrated.Recruitment.ConsecutiveDuplicates == 3 and
  migrated.Recruitment.SubEpicMisses == 0 and
  migrated.Recruitment.NonMythicMisses == 0 and
  #migrated.Recruitment.RecentResults == 5, tostring(migrated_err))
local pending = migrated.Recruitment.PendingReveal
assert(pending.RulesVersion == 1 and pending.TransactionId == '4' and
  pending.Status == 'committed' and pending.NextRevealIndex == 3 and
  #pending.Results == 5 and pending.Results[1].RulesVersion == 1 and
  pending.Results[1].GuaranteeApplied == true and
  migrated.Recruitment.RecentResults[1] ~= pending.Results[1] and
  State.ValidateMeta(migrated))
cases = cases + 1

local again_ok, same, again_changed, again_err = State.MigrateMeta(migrated)
assert(again_ok and same == migrated and not again_changed and
  again_err == nil and #same.Recruitment.RecentResults == 5 and
  same.Recruitment.PendingReveal.NextRevealIndex == 3)
cases = cases + 1

local no_pending = fresh_v10()
no_pending.Recruitment.TotalPulls = 12
no_pending.Recruitment.ConsecutiveDuplicates = 2
local no_pending_ok, upgraded = State.MigrateMeta(no_pending)
assert(no_pending_ok and upgraded.SchemaVersion == 11 and
  upgraded.Recruitment.TotalPulls == 12 and
  upgraded.Recruitment.ConsecutiveDuplicates == 2 and
  #upgraded.Recruitment.RecentResults == 0 and
  upgraded.Recruitment.PendingReveal == nil and State.ValidateMeta(upgraded))
cases = cases + 1

local live_ok, live = State.MigrateMeta(nil)
assert(live_ok)
local live_result = {
  RulesVersion = 2,
  PullNumber = 1,
  Species = 'numel',
  Rarity = 'common',
  Duplicate = true,
  RefundAmount = 125,
  LegacyExpansionTokensAwarded = 0,
  GuaranteeApplied = false,
  Guarantees = {
    NewSpecies = false,
    FiveRare = false,
    EpicPity = false,
    MythicPity = false
  },
  EpicTierAvailable = false,
  MythicTierAvailable = false,
  TierRoll = 0,
  TierTotal = 60,
  SpeciesRoll = 0,
  SpeciesTotal = 1,
  Price = 500
}
local history_result = {}
for key, value in pairs(live_result) do history_result[key] = value end
history_result.Guarantees = {
  NewSpecies = false, FiveRare = false,
  EpicPity = false, MythicPity = false
}
live.Recruitment.TotalPulls = 1
live.Recruitment.ConsecutiveDuplicates = 1
live.Recruitment.RecentResults = { history_result }
live.Recruitment.PendingReveal = {
  RulesVersion = 2,
  TransactionId = '1',
  Status = 'committed',
  FirstPullNumber = 1,
  Results = { live_result },
  NextRevealIndex = 1,
  GrossPrice = 500,
  TotalRefund = 125
}
assert(State.ValidateMeta(live))
live_result.Guarantees.NewSpecies = true
local invalid_live, invalid_live_err = State.ValidateMeta(live)
assert(not invalid_live and type(invalid_live_err) == 'string')
cases = cases + 1

local corrupt = fresh_v10()
corrupt.Recruitment.TotalPulls = 1
corrupt.Recruitment.PendingReveal = {
  FirstPullNumber = 1,
  Results = {},
  NextRevealIndex = 1,
  GrossPrice = 500,
  TotalRefund = 0
}
local corrupt_ok, corrupt_same, corrupt_changed, corrupt_err =
  State.MigrateMeta(corrupt)
assert(not corrupt_ok and corrupt_same == corrupt and not corrupt_changed and
  type(corrupt_err) == 'string' and corrupt.SchemaVersion == 10)
cases = cases + 1

EOTA_MODULE_HARNESS_RESULT_JSON = '{' ..
  '"schemaVersion":11,' ..
  '"kind":"recruitment-migration-v11",' ..
  '"passed":true,' ..
  '"cases":' .. tostring(cases) ..
  '}'
