local DungeonShop = require 'echoes_of_the_abyss.dungeon_shop'
local cases = 0

assert(not DungeonShop.IsUnlocked(1) and DungeonShop.IsUnlocked(2)); cases = cases + 1
local observed = {}
for seed = 1, 200 do
  local plan = DungeonShop.Plan(seed, 'abyss_route', 12)
  assert(#plan <= 2)
  local unique = {}
  for _, floor in ipairs(plan) do
    assert(floor >= 2 and floor < 12 and not unique[floor])
    unique[floor] = true
  end
  observed[#plan] = true
  local again = DungeonShop.Plan(seed, 'abyss_route', 12)
  assert(table.concat(plan, ',') == table.concat(again, ','))
end
assert(observed[0] and observed[1] and observed[2]); cases = cases + 1
assert(#DungeonShop.Plan(1, 'route', 2) == 0); cases = cases + 1

-- Both trials use the exact < 70 boundary and are independent.  These four
-- vectors cover fail/fail, pass/fail, fail/pass and pass/pass explicitly.
local none = DungeonShop.PlanWithRolls(12, 70, 70, 0, 0)
local first = DungeonShop.PlanWithRolls(12, 69, 70, 0, 0)
local second = DungeonShop.PlanWithRolls(12, 70, 69, 0, 0)
local both = DungeonShop.PlanWithRolls(12, 69, 69, 0, 0)
assert(#none == 0 and #first == 1 and #second == 1 and #both == 2)
assert(first[1] == second[1] and both[1] == first[1] and
  both[2] ~= both[1])
cases = cases + 1

assert(DungeonShop.TierForProgression(1) == 0 and
  DungeonShop.TierForProgression(5) == 1 and
  DungeonShop.TierForProgression(9) == 2); cases = cases + 1
assert(DungeonShop.StockSize(0) == 3 and DungeonShop.StockSize(1) == 5 and
  DungeonShop.StockSize(2) == 8); cases = cases + 1
local pool = {}
for index = 1, 12 do pool[index] = { ItemId = 'item_' .. index, Amount = index, Price = index * 10 } end
for tier = 0, 2 do
  local stock = DungeonShop.SelectStock(pool, tier, 77)
  assert(#stock >= 3 and #stock <= 8)
  for _, entry in ipairs(stock) do assert(entry.Amount and entry.Price) end
end
cases = cases + 1
EOTA_MODULE_HARNESS_RESULT_JSON = '{"schemaVersion":1,"kind":"dungeon-shop-v1","passed":true,"cases":' .. cases .. '}'
