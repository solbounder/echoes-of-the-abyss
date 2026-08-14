-- Pure planning for the expedition Kecleon shop.  Keep this module free of
-- LuaNet so it can be replay-tested without loading the dungeon engine.
local DungeonShop = {}

local MODULUS = 2147483647

local function route_hash(route_id)
  local value = 0
  for index = 1, #route_id do
    value = (value * 131 + string.byte(route_id, index)) % MODULUS
  end
  return value
end

local function next_random(state)
  return (state * 48271) % MODULUS
end

function DungeonShop.IsUnlocked(level)
  return (tonumber(level) or 0) >= 2
end

function DungeonShop.TierForProgression(progression_order)
  local order = math.max(1, math.floor(tonumber(progression_order) or 1))
  if order <= 4 then return 0 end
  if order <= 8 then return 1 end
  return 2
end

function DungeonShop.StockSize(tier)
  local sizes = { [0] = 3, [1] = 5, [2] = 8 }
  return sizes[math.min(2, math.max(0, tonumber(tier) or 0))]
end

local function eligible_floors(regular_floors, route_order)
  local result, seen = {}, {}
  local function add(floor)
    floor = tonumber(floor)
    if floor and floor % 1 == 0 and floor >= 2 and floor < regular_floors and not seen[floor] then
      seen[floor] = true
      result[#result + 1] = floor
    end
  end
  if type(route_order) == 'table' then
    for index = 1, #route_order do add(route_order[index]) end
  end
  if #result == 0 then
    for floor = 2, regular_floors - 1 do add(floor) end
  end
  return result
end

local function plan_from_draws(regular_floors, route_order, rolls, picks)
  regular_floors = math.max(0, math.floor(tonumber(regular_floors) or 0))
  local candidates = eligible_floors(regular_floors, route_order)
  local plan, used = {}, {}
  for attempt = 1, 2 do
    local passed = (tonumber(rolls[attempt]) or 100) < 70
    if passed and #candidates > #plan then
      local start = ((tonumber(picks[attempt]) or 0) % #candidates) + 1
      for offset = 0, #candidates - 1 do
        local floor = candidates[((start + offset - 1) % #candidates) + 1]
        if not used[floor] then
          used[floor] = true
          plan[#plan + 1] = floor
          break
        end
      end
    end
  end
  return plan
end

-- Exactly two independent 70% rolls.  A successful roll is assigned an unused
-- regular floor; collisions advance through the route order deterministically.
function DungeonShop.Plan(seed, route_id, regular_floors, route_order)
  local state = ((tonumber(seed) or 0) + route_hash(tostring(route_id or '')) +
    104729) % MODULUS
  local rolls, picks = {}, {}
  for attempt = 1, 2 do
    state = next_random(state)
    rolls[attempt] = state % 100
    state = next_random(state)
    picks[attempt] = state
  end
  return plan_from_draws(regular_floors, route_order, rolls, picks)
end

-- Pure reference seam for boundary tests; runtime generation always calls Plan.
function DungeonShop.PlanWithRolls(regular_floors, first_roll, second_roll,
    first_pick, second_pick, route_order)
  return plan_from_draws(regular_floors, route_order,
    { first_roll, second_roll }, { first_pick, second_pick })
end

function DungeonShop.SelectStock(pool, tier, seed)
  local candidates, stock = {}, {}
  for index = 1, #pool do candidates[index] = pool[index] end
  local state = (tonumber(seed) or 0) % MODULUS
  local count = math.min(DungeonShop.StockSize(tier), #candidates)
  for slot = 1, count do
    state = next_random(state)
    stock[slot] = table.remove(candidates, (state % #candidates) + 1)
  end
  return stock
end

return DungeonShop
