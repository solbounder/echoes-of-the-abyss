local Salvage = {}

-- The internal facility ID remains Bibarel for save compatibility.  Its
-- visible operator is Bidoof (Bidiza).  Capacity counts inventory slots, so a
-- stack of throwable items is one recovered slot.  Key items never consume a
-- recovery slot and are never removed.
Salvage.CAPACITY = { [0] = 2, [1] = 4, [2] = 8, [3] = 16, [4] = -1 }
Salvage.FAVORITES_LEVEL = 2

function Salvage.GetCapacity(facility_level)
  local capacity = Salvage.CAPACITY[facility_level]
  assert(capacity ~= nil, 'invalid Bidoof recovery facility level')
  return capacity
end

local function is_droppable(item)
  if item == nil or tostring(item.ID) == '' then return false end
  local data = item:GetData()
  return data == nil or data.CannotDrop ~= true
end

local function item_value(item)
  local ok, value = pcall(function() return item:GetSellValue() end)
  if not ok then return tonumber(item.Price) or 0 end
  return tonumber(value) or 0
end

local function item_rarity(item)
  local ok, data = pcall(function() return item:GetData() end)
  if not ok or data == nil then return 0 end
  return tonumber(data.Rarity) or 0
end

local function stable_item_key(item)
  return tostring(item.ID) .. ':' .. tostring(item.HiddenValue or '')
end

function Salvage.FavoriteKey(item)
  assert(item ~= nil and tostring(item.ID) ~= '', 'favorite requires an item')
  return stable_item_key(item)
end

local function favorite_lookup(meta, facility_level)
  local result = {}
  if facility_level < Salvage.FAVORITES_LEVEL or meta == nil then return result end
  for _, key in ipairs(meta.SalvageFavorites or {}) do result[key] = true end
  return result
end

function Salvage.IsFavorite(item, meta)
  local key = Salvage.FavoriteKey(item)
  for _, favorite in ipairs((meta or {}).SalvageFavorites or {}) do
    if favorite == key then return true end
  end
  return false
end

function Salvage.ToggleFavorite(item, meta, facility_level)
  assert(type(meta) == 'table', 'favorite toggle requires meta state')
  if facility_level < Salvage.FAVORITES_LEVEL then return false, 'locked' end
  local favorites = meta.SalvageFavorites or {}
  meta.SalvageFavorites = favorites
  local key = Salvage.FavoriteKey(item)
  for index = 1, #favorites do
    if favorites[index] == key then
      table.remove(favorites, index)
      return true, 'removed'
    end
  end
  local capacity = Salvage.GetCapacity(facility_level)
  if capacity >= 0 and #favorites >= capacity then return false, 'full' end
  favorites[#favorites + 1] = key
  table.sort(favorites)
  return true, 'added'
end

local function collect(team, favorites)
  local result = {}
  local order = 0
  for index = 0, team:GetInvCount() - 1 do
    local item = team:GetInv(index)
    if is_droppable(item) then
      order = order + 1
      result[#result + 1] = {
        Source = 'bag', Index = index, Item = item, Order = order,
        Value = item_value(item), Rarity = item_rarity(item),
        StableKey = stable_item_key(item), Favorite = favorites[stable_item_key(item)] == true
      }
    end
  end
  for index = 0, team.Players.Count - 1 do
    local item = team.Players[index].EquippedItem
    if is_droppable(item) then
      order = order + 1
      result[#result + 1] = {
        Source = 'equipped', Index = index, Item = item, Order = order,
        Value = item_value(item), Rarity = item_rarity(item),
        StableKey = stable_item_key(item), Favorite = favorites[stable_item_key(item)] == true
      }
    end
  end
  return result
end

function Salvage.Select(entries, capacity)
  assert(type(entries) == 'table' and type(capacity) == 'number',
    'salvage selection requires entries and capacity')
  local ordered = {}
  for index = 1, #entries do ordered[index] = entries[index] end
  table.sort(ordered, function(left, right)
    if (left.Favorite == true) ~= (right.Favorite == true) then
      return left.Favorite == true
    end
    if left.Value ~= right.Value then return left.Value > right.Value end
    if left.Rarity ~= right.Rarity then return left.Rarity > right.Rarity end
    if left.Source ~= right.Source then return left.Source == 'equipped' end
    if left.StableKey ~= right.StableKey then
      return left.StableKey < right.StableKey
    end
    return left.Order < right.Order
  end)
  local keep = {}
  if capacity < 0 then
    for index = 1, #ordered do keep[ordered[index]] = true end
  else
    for index = 1, math.min(capacity, #ordered) do
      keep[ordered[index]] = true
    end
  end
  return ordered, keep
end

function Salvage.Apply(team, facility_level, meta)
  assert(team ~= nil, 'salvage recovery requires an active team')
  local capacity = Salvage.GetCapacity(facility_level)
  local entries = collect(team, favorite_lookup(meta, facility_level))
  local ordered, keep = Salvage.Select(entries, capacity)
  local retained_names = {}
  local lost_names = {}
  local retained_value = 0
  local lost_value = 0
  local remove_bag = {}
  local remove_equipped = {}
  for index = 1, #ordered do
    local entry = ordered[index]
    local name = tostring(entry.Item:GetDisplayName())
    if keep[entry] then
      retained_names[#retained_names + 1] = name
      retained_value = retained_value + entry.Value
    else
      lost_names[#lost_names + 1] = name
      lost_value = lost_value + entry.Value
      if entry.Source == 'bag' then
        remove_bag[#remove_bag + 1] = entry.Index
      else
        remove_equipped[#remove_equipped + 1] = entry.Index
      end
    end
  end
  table.sort(remove_bag, function(left, right) return left > right end)
  for index = 1, #remove_bag do team:RemoveFromInv(remove_bag[index]) end
  for index = 1, #remove_equipped do
    team.Players[remove_equipped[index]]:SilentDequipItem()
  end
  local report = {
    Capacity = capacity,
    TotalDroppable = #entries,
    RetainedCount = #retained_names,
    LostCount = #lost_names,
    RetainedNames = retained_names,
    LostNames = lost_names,
    RetainedValue = retained_value,
    LostValue = lost_value,
    SelectionRule = facility_level >= Salvage.FAVORITES_LEVEL and
      'favorites_then_highest_sell_value' or 'highest_sell_value'
  }
  PrintInfo('[EOTA] loss_item_recovery facility_level=' ..
    tostring(facility_level) .. ' capacity=' .. tostring(capacity) ..
    ' eligible=' .. tostring(report.TotalDroppable) ..
    ' retained=' .. tostring(report.RetainedCount) ..
    ' lost=' .. tostring(report.LostCount) ..
    ' retained_value=' .. tostring(report.RetainedValue) ..
    ' lost_value=' .. tostring(report.LostValue) ..
    ' selection=' .. report.SelectionRule)
  return report
end

return Salvage
