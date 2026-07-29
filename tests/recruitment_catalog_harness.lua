local Recruitment = require 'echoes_of_the_abyss.recruitment'
local Catalog = require 'echoes_of_the_abyss.recruitment_catalog'

local cases = 0
assert(Recruitment.ValidateCatalog(Catalog) == true)
assert(Catalog.Count == 906 and #Catalog.Entries == 906 and
  Catalog.RecruitableCount == 905 and Catalog.Entries[1].Id == 'abomasnow' and
  Catalog.Entries[906].Id == 'zygarde')
cases = cases + 1

local tier0 = Recruitment.GetOdds(Catalog, 0, {}, {})
local tier1 = Recruitment.GetOdds(Catalog, 1, {}, {})
local tier2 = Recruitment.GetOdds(Catalog, 2, {}, {})
assert(#tier0.Entries == 223 and #tier1.Entries == 374 and
  #tier2.Entries == 905 and tier2.LockedCount == 905)
cases = cases + 1

for index = 1, #tier2.Entries do
  assert(tier2.Entries[index].Id ~= 'celebi',
    'Celebi must be excluded before recruitment odds are weighted')
end
assert(Recruitment.GetTopAffinities(Catalog, 2, { celebi = 20 }, 3)[1] == nil,
  'Celebi must be excluded from affinity summaries')
cases = cases + 1

local unlocked_except_first = {}
for index = 2, #tier2.Entries do
  unlocked_except_first[#unlocked_except_first + 1] = tier2.Entries[index].Id
end
local pity = Recruitment.Select(Catalog, 2, {}, unlocked_except_first, 3,
  function(total) assert(total > 0); return 0 end, 'common', true, {})
assert(pity.GuaranteeApplied and not pity.Duplicate and pity.Species == 'abomasnow',
  'pity must select the sole recruitable locked species, never Celebi')
local five = Recruitment.PlanBatch({
  ExpansionTokens = 0, UnlockedSpecies = {}, DefeatAffinity = {},
  Recruitment = { TotalPulls = 0, ConsecutiveDuplicates = 0, PendingReveal = nil }
}, Catalog, 5, function(total) assert(total > 0); return 0 end, 2)
assert(#five.Results == 5 and five.GrossPrice == 2750)
for index = 1, #five.Results do
  assert(five.Results[index].Species ~= 'celebi',
    'five-pull recruitment must never roll Celebi')
end
cases = cases + 1

local tier0_lookup = {}
for index = 1, #tier0.Entries do
  tier0_lookup[tier0.Entries[index].Id] = true
end
assert(tier0_lookup.phantump and tier0_lookup.numel and tier0_lookup.wimpod,
  'all three starters must be available at campaign tier zero')
cases = cases + 1

local function reject(mutator, restore)
  mutator()
  local ok = pcall(function() Recruitment.ValidateCatalog(Catalog) end)
  restore()
  assert(not ok, 'mutated recruitment catalog was accepted')
  assert(Recruitment.ValidateCatalog(Catalog) == true,
    'catalog did not recover after a negative case')
  cases = cases + 1
end

local old_hash = Catalog.CanonicalSHA256
reject(function() Catalog.CanonicalSHA256 = string.rep('0', 64) end,
  function() Catalog.CanonicalSHA256 = old_hash end)

local first, second = Catalog.Entries[1], Catalog.Entries[2]
reject(function() Catalog.Entries[1], Catalog.Entries[2] = second, first end,
  function() Catalog.Entries[1], Catalog.Entries[2] = first, second end)

local entry = Catalog.Entries[1]
local old_rarity = entry.Rarity
reject(function() entry.Rarity = 'common' end,
  function() entry.Rarity = old_rarity end)

local old_tier = entry.AvailabilityTier
reject(function() entry.AvailabilityTier = 0 end,
  function() entry.AvailabilityTier = old_tier end)

local old_form = entry.Form
reject(function() entry.Form = 1 end,
  function() entry.Form = old_form end)

local old_gender = entry.Gender
reject(function() entry.Gender = 'male' end,
  function() entry.Gender = old_gender end)

local old_schema = Catalog.SchemaVersion
reject(function() Catalog.SchemaVersion = 2 end,
  function() Catalog.SchemaVersion = old_schema end)

local celebi = nil
for index = 1, #Catalog.Entries do
  if Catalog.Entries[index].Id == 'celebi' then celebi = Catalog.Entries[index] end
end
assert(celebi ~= nil and celebi.Recruitable == false)
local old_recruitable = celebi.Recruitable
reject(function() celebi.Recruitable = true end,
  function() celebi.Recruitable = old_recruitable end)

EOTA_MODULE_HARNESS_RESULT_JSON = '{' ..
  '"schemaVersion":3,' ..
  '"kind":"recruitment-catalog",' ..
  '"passed":true,' ..
  '"cases":' .. tostring(cases) .. ',' ..
  '"species":' .. tostring(Catalog.Count) .. ',' ..
  '"recruitable":' .. tostring(Catalog.RecruitableCount) .. ',' ..
  '"tier0":' .. tostring(#tier0.Entries) .. ',' ..
  '"tier1":' .. tostring(#tier1.Entries) .. ',' ..
  '"tier2":' .. tostring(#tier2.Entries) .. ',' ..
  '"sha256":"' .. Catalog.CanonicalSHA256 .. '"' ..
  '}'
