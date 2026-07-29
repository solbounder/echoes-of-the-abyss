PrintInfo = function() end

local function item(id, value, cannot_drop, rarity, hidden_value)
  return {
    ID = id,
    Price = value,
    HiddenValue = hidden_value or '',
    GetData = function()
      return { CannotDrop = cannot_drop == true, Rarity = rarity or 0 }
    end,
    GetSellValue = function() return value end,
    GetDisplayName = function() return id end
  }
end

local function player(equipped)
  return {
    EquippedItem = equipped,
    SilentDequipItem = function(self) self.EquippedItem = item('', 0, true) end
  }
end

local function team(bag, players)
  local result = { Bag = bag, Players = { Count = #players } }
  for index = 1, #players do result.Players[index - 1] = players[index] end
  function result:GetInvCount() return #self.Bag end
  function result:GetInv(index) return self.Bag[index + 1] end
  function result:RemoveFromInv(index) table.remove(self.Bag, index + 1) end
  return result
end

local Salvage = require 'echoes_of_the_abyss.salvage'
assert(Salvage.GetCapacity(0) == 1 and Salvage.GetCapacity(1) == 2 and
  Salvage.GetCapacity(2) == 4 and Salvage.GetCapacity(3) == 8 and
  Salvage.GetCapacity(4) == -1)

local first = team({
  item('cheap', 10), item('valuable', 1000), item('key', 0, true)
}, { player(item('equipped', 100)) })
local report = Salvage.Apply(first, 0)
assert(report.TotalDroppable == 3 and report.RetainedCount == 1 and
  report.LostCount == 2 and #first.Bag == 2 and
  first.Bag[1].ID == 'valuable' and first.Bag[2].ID == 'key' and
  first.Players[0].EquippedItem.ID == '' and
  report.RetainedNames[1] == 'valuable' and
  report.RetainedValue == 1000 and report.LostValue == 110 and
  report.SelectionRule == 'highest_sell_value')

local upgraded = team({
  item('a', 1), item('b', 2), item('c', 3), item('d', 4), item('e', 5)
}, {})
local upgraded_report = Salvage.Apply(upgraded, 2)
assert(upgraded_report.RetainedCount == 4 and upgraded_report.LostCount == 1 and
  #upgraded.Bag == 4 and upgraded.Bag[1].ID == 'b')

local unlimited = team({ item('a', 1), item('b', 2) }, {})
local unlimited_report = Salvage.Apply(unlimited, 4)
assert(unlimited_report.RetainedCount == 2 and unlimited_report.LostCount == 0 and
  #unlimited.Bag == 2)

-- Equal prices never fall back to incidental inventory order.  Rarity wins,
-- then an actively equipped item, then the stable item ID.
local rarity_tie = team({
  item('common', 500, false, 1), item('rare', 500, false, 4)
}, {})
local rarity_report = Salvage.Apply(rarity_tie, 0)
assert(rarity_report.RetainedNames[1] == 'rare' and
  rarity_tie.Bag[1].ID == 'rare')

local equipped_tie = team({ item('bag_item', 500, false, 2) }, {
  player(item('held_item', 500, false, 2))
})
local equipped_report = Salvage.Apply(equipped_tie, 0)
assert(equipped_report.RetainedNames[1] == 'held_item' and
  #equipped_tie.Bag == 0 and
  equipped_tie.Players[0].EquippedItem.ID == 'held_item')

local stable_a = team({
  item('zeta', 500, false, 2), item('alpha', 500, false, 2)
}, {})
local stable_b = team({
  item('alpha', 500, false, 2), item('zeta', 500, false, 2)
}, {})
assert(Salvage.Apply(stable_a, 0).RetainedNames[1] == 'alpha' and
  Salvage.Apply(stable_b, 0).RetainedNames[1] == 'alpha')

EOTA_MODULE_HARNESS_RESULT_JSON =
  '{"schemaVersion":5,"kind":"loss-item-salvage-v1",' ..
  '"passed":true,"cases":15}'
