local Contracts = {}

Contracts.AUDINO_EXP_PERCENT = { [0] = 0, [1] = 20, [2] = 50, [3] = 100 }
Contracts.SWAP_PRICES = { 1000, 5000, 25000 }
Contracts.REGULAR_TRADES = {
  { Tier = 1, Item = 'berry_sitrus', ReqItem = { 'berry_oran', 'berry_leppa' } },
  { Tier = 1, Item = 'food_apple_big', ReqItem = { 'food_apple', 'berry_oran' } },
  { Tier = 2, Item = 'food_apple_huge', ReqItem = { 'food_apple_big', 'berry_sitrus' } },
  { Tier = 2, Item = 'food_banana_big', ReqItem = { 'food_banana', 'berry_lum' } }
}

Contracts.GARDEN_THRESHOLDS = { [1] = 8, [2] = 6, [3] = 4 }
Contracts.GARDEN_POOLS = {
  [1] = { 'berry_oran', 'berry_leppa', 'berry_pecha' },
  [2] = { 'berry_oran', 'berry_leppa', 'berry_lum', 'berry_sitrus',
    'berry_chesto', 'berry_rawst' },
  [3] = { 'berry_oran', 'berry_leppa', 'berry_lum', 'berry_sitrus',
    'berry_liechi', 'berry_petaya', 'boost_nectar' }
}

Contracts.PORYGON2_PRICE = 7500
Contracts.MAKUHITA_LEVEL_CAPS = { [1] = 30, [2] = 60, [3] = 100 }

local function is_integer(value)
  return type(value) == 'number' and math.type(value) == 'integer'
end

local function copy_trade(trade)
  local requirements = {}
  for index = 1, #trade.ReqItem do requirements[index] = trade.ReqItem[index] end
  return { Item = trade.Item, ReqItem = requirements }
end

function Contracts.BuildSwapCatalog(level, exclusive_trades, rarity_of)
  assert(is_integer(level) and level >= 1 and level <= 3,
    'Croagunk facility level must be 1 through 3')
  assert(type(exclusive_trades) == 'table' and type(rarity_of) == 'function',
    'Croagunk catalog requires trades and a rarity lookup')
  local catalog = {}
  for index = 1, #Contracts.REGULAR_TRADES do
    local trade = Contracts.REGULAR_TRADES[index]
    if trade.Tier <= level then catalog[#catalog + 1] = copy_trade(trade) end
  end
  for index = 1, #exclusive_trades do
    local trade = exclusive_trades[index]
    local rarity = rarity_of(trade.Item)
    if is_integer(rarity) and rarity >= 1 and rarity <= level then
      catalog[#catalog + 1] = copy_trade(trade)
    end
  end
  return catalog
end

function Contracts.AdvanceGarden(meta, floors, roll)
  assert(type(meta) == 'table' and type(meta.FacilityLevels) == 'table' and
    type(meta.Garden) == 'table', 'Combee garden requires schema-v6 meta')
  assert(is_integer(floors) and floors >= 0 and type(roll) == 'function',
    'Combee garden requires nonnegative floors and a roll callback')
  local level = meta.FacilityLevels.Combee
  assert(is_integer(level) and level >= 0 and level <= 3,
    'Combee facility level is invalid')
  if level == 0 then return {} end

  local garden = meta.Garden
  garden.FloorProgress = garden.FloorProgress + floors
  local generated = {}
  local threshold = Contracts.GARDEN_THRESHOLDS[level]
  local pool = Contracts.GARDEN_POOLS[level]
  while garden.FloorProgress >= threshold and #garden.ReadyHarvests < level do
    local selected = roll(#pool)
    assert(is_integer(selected) and selected >= 0 and selected < #pool,
      'Combee harvest roll is outside the pool')
    local item = pool[selected + 1]
    garden.FloorProgress = garden.FloorProgress - threshold
    garden.ReadyHarvests[#garden.ReadyHarvests + 1] = item
    generated[#generated + 1] = item
  end
  return generated
end

function Contracts.ClaimGarden(meta)
  assert(type(meta) == 'table' and type(meta.Garden) == 'table' and
    type(meta.Garden.ReadyHarvests) == 'table',
    'Combee garden requires schema-v6 meta')
  local claimed = {}
  for index = 1, #meta.Garden.ReadyHarvests do
    claimed[index] = meta.Garden.ReadyHarvests[index]
  end
  meta.Garden.ReadyHarvests = {}
  return claimed
end

function Contracts.LegalIntrinsics(form, current, default_intrinsic)
  assert(type(form) == 'table' or type(form) == 'userdata',
    'Porygon2 requires a monster form')
  local result = {}
  local seen = {}
  local fallback = tostring(default_intrinsic or '')
  for _, intrinsic in ipairs({ tostring(form.Intrinsic1), tostring(form.Intrinsic2),
      tostring(form.Intrinsic3) }) do
    if intrinsic ~= '' and intrinsic ~= 'nil' and intrinsic ~= fallback and
        intrinsic ~= tostring(current or '') and seen[intrinsic] ~= true then
      seen[intrinsic] = true
      result[#result + 1] = intrinsic
    end
  end
  return result
end

function Contracts.MakuhitaTarget(current_level, strongest_level, facility_level,
    maximum_level)
  assert(is_integer(current_level) and is_integer(strongest_level) and
    is_integer(facility_level) and facility_level >= 1 and facility_level <= 3,
    'Makuhita target requires valid levels')
  local maximum = maximum_level or 100
  assert(is_integer(maximum) and maximum >= 1, 'maximum level is invalid')
  return math.min(strongest_level, Contracts.MAKUHITA_LEVEL_CAPS[facility_level],
    maximum)
end

function Contracts.MakuhitaFactor(level)
  assert(is_integer(level) and level >= 1 and level <= 100,
    'Makuhita factor requires a level from 1 to 100')
  if level <= 31 then return 2 end
  if level <= 60 then return 2 + (level - 31) * 6 / 29 end
  return 8 + (level - 61) * 4 / 39
end

function Contracts.MakuhitaLevelPrice(level)
  local raw_price = level * level * Contracts.MakuhitaFactor(level)
  return math.floor(raw_price / 50 + 0.5) * 50
end

function Contracts.MakuhitaPrice(current_level, target_level)
  assert(is_integer(current_level) and is_integer(target_level) and
    current_level >= 1 and target_level >= current_level and target_level <= 100,
    'Makuhita price requires an ascending level range up to 100')
  local total = 0
  for level = current_level + 1, target_level do
    total = total + Contracts.MakuhitaLevelPrice(level)
  end
  return total
end

function Contracts.MakuhitaTargets(current_level, maximum_target)
  assert(is_integer(current_level) and is_integer(maximum_target) and
    current_level >= 1 and maximum_target >= current_level,
    'Makuhita targets require an ascending level range')
  local targets = {}
  local seen = {}
  for _, increase in ipairs({ 1, 5, 10 }) do
    local target = math.min(current_level + increase, maximum_target)
    if target > current_level and seen[target] ~= true then
      seen[target] = true
      targets[#targets + 1] = target
    end
  end
  if seen[maximum_target] ~= true and maximum_target > current_level then
    targets[#targets + 1] = maximum_target
  end
  return targets
end

return Contracts
