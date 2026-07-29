local Contracts = require 'echoes_of_the_abyss.facility_contracts'

local cases = 0

local exclusives = {
  { Item = 'rare_one', ReqItem = { 'a', 'b' } },
  { Item = 'rare_two', ReqItem = { 'c', 'd' } },
  { Item = 'rare_three', ReqItem = { 'e', 'f' } }
}
local rarities = { rare_one = 1, rare_two = 2, rare_three = 3 }
local catalog = Contracts.BuildSwapCatalog(1, exclusives,
  function(item) return rarities[item] end)
assert(#catalog == 3 and catalog[1].Item == 'berry_sitrus' and
  catalog[3].Item == 'rare_one')
cases = cases + 1

catalog = Contracts.BuildSwapCatalog(2, exclusives,
  function(item) return rarities[item] end)
assert(#catalog == 6 and catalog[6].Item == 'rare_two')
cases = cases + 1

catalog = Contracts.BuildSwapCatalog(3, exclusives,
  function(item) return rarities[item] end)
assert(#catalog == 7 and catalog[7].Item == 'rare_three')
cases = cases + 1

local function meta(level)
  return {
    FacilityLevels = { Combee = level },
    Garden = { FloorProgress = 0, ReadyHarvests = {} }
  }
end

local garden = meta(0)
assert(#Contracts.AdvanceGarden(garden, 99, function() error('unexpected roll') end) == 0 and
  garden.Garden.FloorProgress == 0)
cases = cases + 1

garden = meta(1)
assert(#Contracts.AdvanceGarden(garden, 7, function() return 0 end) == 0 and
  garden.Garden.FloorProgress == 7)
cases = cases + 1

local generated = Contracts.AdvanceGarden(garden, 1, function(size)
  assert(size == 3)
  return 1
end)
assert(#generated == 1 and generated[1] == 'berry_leppa' and
  garden.Garden.FloorProgress == 0 and #garden.Garden.ReadyHarvests == 1)
cases = cases + 1

Contracts.AdvanceGarden(garden, 16, function() error('full garden rolled') end)
assert(garden.Garden.FloorProgress == 16 and #garden.Garden.ReadyHarvests == 1)
cases = cases + 1

local claimed = Contracts.ClaimGarden(garden)
assert(#claimed == 1 and claimed[1] == 'berry_leppa' and
  #garden.Garden.ReadyHarvests == 0 and garden.Garden.FloorProgress == 16)
cases = cases + 1

generated = Contracts.AdvanceGarden(garden, 0, function() return 0 end)
assert(#generated == 1 and garden.Garden.FloorProgress == 8 and
  garden.Garden.ReadyHarvests[1] == 'berry_oran')
cases = cases + 1

garden = meta(3)
generated = Contracts.AdvanceGarden(garden, 12, function(size)
  assert(size == 7)
  return #generated % size
end)
assert(#generated == 3 and #garden.Garden.ReadyHarvests == 3 and
  garden.Garden.FloorProgress == 0)
cases = cases + 1

local form = { Intrinsic1 = 'overgrow', Intrinsic2 = 'chlorophyll',
  Intrinsic3 = 'overgrow' }
local abilities = Contracts.LegalIntrinsics(form, 'overgrow', '')
assert(#abilities == 1 and abilities[1] == 'chlorophyll')
cases = cases + 1

abilities = Contracts.LegalIntrinsics({ Intrinsic1 = '', Intrinsic2 = 'none',
  Intrinsic3 = 'download' }, 'trace', 'none')
assert(#abilities == 1 and abilities[1] == 'download')
cases = cases + 1

assert(Contracts.PORYGON2_PRICE == 7500)
cases = cases + 1

assert(Contracts.MakuhitaTarget(5, 80, 1, 100) == 30)
cases = cases + 1

assert(Contracts.MakuhitaTarget(35, 80, 2, 100) == 60)
cases = cases + 1

assert(Contracts.MakuhitaTarget(70, 80, 3, 100) == 80)
cases = cases + 1

assert(Contracts.MakuhitaTarget(70, 120, 3, 100) == 100)
cases = cases + 1

assert(Contracts.MakuhitaPrice(10, 10) == 0)
cases = cases + 1

assert(Contracts.MakuhitaPrice(5, 10) ==
  (36 + 49 + 64 + 81 + 100) * 10)
cases = cases + 1

assert(Contracts.MakuhitaPrice(50, 60) > Contracts.MakuhitaPrice(10, 20))
cases = cases + 1

EOTA_MODULE_HARNESS_RESULT_JSON = '{' ..
  '"kind":"p5-facilities",' ..
  '"passed":true,' ..
  '"cases":' .. tostring(cases) ..
  '}'
