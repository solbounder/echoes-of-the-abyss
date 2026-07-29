local State = require 'echoes_of_the_abyss.state'
local Recovery = require 'echoes_of_the_abyss.recovery'

local Shop = {}

-- Additions are cumulative.  Their explicit order is part of the deterministic
-- shop contract: never replace these arrays with unordered table iteration.
Shop.POOL_ADDITIONS = {
  [0] = {
    { ItemId = 'ammo_stick', Amount = 9, Price = 45 },
    { ItemId = 'berry_leppa', Amount = 1, Price = 120 },
    { ItemId = 'berry_lum', Amount = 1, Price = 120 },
    { ItemId = 'berry_oran', Amount = 1, Price = 80 },
    { ItemId = 'food_apple', Amount = 1, Price = 100 },
    { ItemId = 'herb_white', Amount = 1, Price = 80 },
    { ItemId = 'seed_blast', Amount = 1, Price = 160 },
    { ItemId = 'seed_sleep', Amount = 1, Price = 80 }
  },
  [1] = {
    { ItemId = 'ammo_iron_thorn', Amount = 9, Price = 90 },
    { ItemId = 'food_apple_big', Amount = 1, Price = 150 },
    { ItemId = 'herb_mental', Amount = 1, Price = 120 },
    { ItemId = 'seed_blinker', Amount = 1, Price = 80 },
    { ItemId = 'seed_reviver', Amount = 1, Price = 500 },
    { ItemId = 'seed_warp', Amount = 1, Price = 80 },
    { ItemId = 'wand_path', Amount = 9, Price = 180 },
    { ItemId = 'wand_pounce', Amount = 9, Price = 180 }
  },
  [2] = {
    { ItemId = 'food_banana', Amount = 1, Price = 500 },
    { ItemId = 'herb_power', Amount = 1, Price = 250 },
    { ItemId = 'orb_all_protect', Amount = 1, Price = 250 },
    { ItemId = 'orb_escape', Amount = 1, Price = 150 },
    { ItemId = 'orb_petrify', Amount = 1, Price = 250 },
    { ItemId = 'orb_revival', Amount = 1, Price = 1000 },
    { ItemId = 'orb_scanner', Amount = 1, Price = 350 },
    { ItemId = 'seed_last_chance', Amount = 1, Price = 150 }
  }
}

Shop.STOCK_SIZE_BY_TIER = { [0] = 4, [1] = 6, [2] = 8 }

local function is_integer(value)
  return type(value) == 'number' and math.type(value) == 'integer'
end

local function assert_town_tier(town_tier)
  assert(is_integer(town_tier) and town_tier >= 0 and town_tier <= 2,
    'shop town tier must be between zero and two')
end

local function copy_entry(entry)
  return {
    ItemId = entry.ItemId,
    Amount = entry.Amount,
    Price = entry.Price
  }
end

local function validate_entry(entry, seen)
  assert(type(entry) == 'table' and type(entry.ItemId) == 'string' and
    string.match(entry.ItemId, '^[a-z0-9_]+$') ~= nil and
    is_integer(entry.Amount) and entry.Amount >= 1 and entry.Amount <= 99 and
    is_integer(entry.Price) and entry.Price >= 1,
    'invalid native shop pool entry')
  assert(seen[entry.ItemId] ~= true,
    'duplicate native shop pool item ' .. entry.ItemId)
  seen[entry.ItemId] = true
end

function Shop.ValidatePools()
  local seen = {}
  for tier = 0, 2 do
    local additions = Shop.POOL_ADDITIONS[tier]
    assert(type(additions) == 'table' and #additions >= 1,
      'missing native shop pool for town tier ' .. tostring(tier))
    local previous = nil
    for index = 1, #additions do
      local entry = additions[index]
      validate_entry(entry, seen)
      assert(previous == nil or previous < entry.ItemId,
        'native shop tier additions must be sorted by item ID')
      previous = entry.ItemId
    end
    assert(is_integer(Shop.STOCK_SIZE_BY_TIER[tier]) and
      Shop.STOCK_SIZE_BY_TIER[tier] >= 1,
      'invalid native shop stock size for town tier ' .. tostring(tier))
  end
  return true
end

function Shop.GetAvailablePool(town_tier)
  assert_town_tier(town_tier)
  Shop.ValidatePools()
  local result = {}
  for tier = 0, town_tier do
    local additions = Shop.POOL_ADDITIONS[tier]
    for index = 1, #additions do
      result[#result + 1] = copy_entry(additions[index])
    end
  end
  return result
end

function Shop.GetRefreshPrice(meta)
  local selected = meta or (SV and SV.EOTA and SV.EOTA.Meta)
  assert(type(selected) == 'table' and type(selected.Shop) == 'table' and
    is_integer(selected.Shop.RefreshCount) and selected.Shop.RefreshCount >= 0,
    'native shop refresh price requires valid shop state')
  return 100 + 100 * selected.Shop.RefreshCount
end

function Shop.GenerateStock(town_tier)
  assert_town_tier(town_tier)
  assert(_DATA ~= nil and _DATA.Save ~= nil and _DATA.Save.Rand ~= nil,
    'native shop generation requires the replayable save RNG')
  local candidates = Shop.GetAvailablePool(town_tier)
  local count = math.min(Shop.STOCK_SIZE_BY_TIER[town_tier], #candidates)
  local stock = {}
  for slot = 1, count do
    local draw = _DATA.Save.Rand:Next(#candidates) + 1
    stock[slot] = table.remove(candidates, draw)
  end
  table.sort(stock, function(left, right)
    return left.ItemId < right.ItemId
  end)
  return stock
end

function Shop.BuildNativeCatalog(stock)
  local source = stock or SV.EOTA.Meta.Shop.Stock
  assert(type(source) == 'table', 'native shop catalog requires a stock list')
  local catalog = {}
  local seen = {}
  for index = 1, #source do
    local entry = source[index]
    validate_entry(entry, seen)
    catalog[index] = {
      Item = RogueEssence.Dungeon.InvItem(
        entry.ItemId, false, entry.Amount),
      Price = entry.Price
    }
  end
  return catalog
end

local function normalize_purchase_indices(selection, stock_count)
  if type(selection) ~= 'table' or #selection == 0 then
    return nil, 'cancelled'
  end
  local indices = {}
  local seen = {}
  for position = 1, #selection do
    local index = tonumber(selection[position])
    if not is_integer(index) or index < 1 or index > stock_count or seen[index] then
      return nil, 'invalid_selection'
    end
    seen[index] = true
    indices[#indices + 1] = index
  end
  table.sort(indices)
  return indices, nil
end

function Shop.GetPurchaseQuote(selection)
  local ok, err = State.Ensure()
  assert(ok, err)
  local stock = SV.EOTA.Meta.Shop.Stock
  local indices, selection_err = normalize_purchase_indices(selection, #stock)
  if indices == nil then return false, selection_err end
  local total = 0
  for position = 1, #indices do
    total = total + stock[indices[position]].Price
  end
  return true, {
    Indices = indices,
    Count = #indices,
    Total = total,
    FirstItemId = stock[indices[1]].ItemId
  }
end

function Shop.PurchaseSelection(selection)
  local ok, err = State.Ensure()
  assert(ok, err)
  State.AssertHubClean()
  local quoted, quote = Shop.GetPurchaseQuote(selection)
  if not quoted then return false, quote end
  if GAME:GetPlayerMoney() < quote.Total then
    return false, 'insufficient_funds', quote
  end
  local occupied = GAME:GetPlayerBagCount() + GAME:GetPlayerEquippedCount()
  if occupied + quote.Count > GAME:GetPlayerBagLimit() then
    return false, 'bag_full', quote
  end

  Recovery.BackupMainSave('shop_purchase')
  GAME:RemoveFromPlayerMoney(quote.Total)
  local stock = SV.EOTA.Meta.Shop.Stock
  for position = 1, #quote.Indices do
    local entry = stock[quote.Indices[position]]
    GAME:GivePlayerItem(entry.ItemId, entry.Amount, false)
  end
  for position = #quote.Indices, 1, -1 do
    table.remove(stock, quote.Indices[position])
  end
  local valid, validation_err = State.ValidateMeta(SV.EOTA.Meta)
  assert(valid, validation_err)
  GAME:GroundSave()
  PrintInfo('[EOTA] shop_purchase count=' .. tostring(quote.Count) ..
    ' total=' .. tostring(quote.Total) ..
    ' wallet=' .. tostring(GAME:GetPlayerMoney()) ..
    ' stock_remaining=' .. tostring(#stock))
  return true, quote
end

local function sale_item(slot)
  if slot.IsEquipped == true then
    return GAME:GetPlayerEquippedItem(slot.Slot)
  end
  return GAME:GetPlayerBagItem(slot.Slot)
end

local function normalize_sale(selection)
  if type(selection) ~= 'table' or #selection == 0 then
    return nil, 'cancelled'
  end
  local slots = {}
  local seen = {}
  for position = 1, #selection do
    local selected = selection[position]
    local slot = tonumber(selected.Slot)
    local equipped = selected.IsEquipped == true
    local key = (equipped and 'e:' or 'b:') .. tostring(slot)
    if not is_integer(slot) or slot < 0 or seen[key] then
      return nil, 'invalid_selection'
    end
    seen[key] = true
    slots[#slots + 1] = { IsEquipped = equipped, Slot = slot }
  end
  table.sort(slots, function(left, right)
    if left.IsEquipped ~= right.IsEquipped then
      return left.IsEquipped == true
    end
    return left.Slot > right.Slot
  end)
  return slots, nil
end

function Shop.GetSaleQuote(selection)
  local slots, selection_err = normalize_sale(selection)
  if slots == nil then return false, selection_err end
  local total = 0
  for position = 1, #slots do
    total = total + tonumber(sale_item(slots[position]):GetSellValue())
  end
  return true, { Slots = slots, Count = #slots, Total = total }
end

function Shop.SellSelection(selection)
  local ok, err = State.Ensure()
  assert(ok, err)
  State.AssertHubClean()
  local quoted, quote = Shop.GetSaleQuote(selection)
  if not quoted then return false, quote end

  Recovery.BackupMainSave('shop_sale')
  for position = 1, #quote.Slots do
    local slot = quote.Slots[position]
    if slot.IsEquipped then
      GAME:TakePlayerEquippedItem(slot.Slot, true)
    else
      GAME:TakePlayerBagItem(slot.Slot, true)
    end
  end
  GAME:AddToPlayerMoney(quote.Total)
  local valid, validation_err = State.ValidateMeta(SV.EOTA.Meta)
  assert(valid, validation_err)
  GAME:GroundSave()
  PrintInfo('[EOTA] shop_sale count=' .. tostring(quote.Count) ..
    ' total=' .. tostring(quote.Total) ..
    ' wallet=' .. tostring(GAME:GetPlayerMoney()))
  return true, quote
end

function Shop.Refresh()
  local ok, err = State.Ensure()
  assert(ok, err)
  State.AssertHubClean()
  Shop.ValidatePools()
  local meta = SV.EOTA.Meta
  local price = Shop.GetRefreshPrice(meta)
  if GAME:GetPlayerMoney() < price then
    return false, 'insufficient_funds', price
  end

  Recovery.BackupMainSave('shop_refresh')
  GAME:RemoveFromPlayerMoney(price)
  local new_stock = Shop.GenerateStock(meta.FacilityLevels.Kecleon - 1)
  meta.Shop.Stock = new_stock
  meta.Shop.RefreshCount = meta.Shop.RefreshCount + 1
  local valid, validation_err = State.ValidateMeta(meta)
  assert(valid, validation_err)
  GAME:GroundSave()
  PrintInfo('[EOTA] shop_refreshed price=' .. tostring(price) ..
    ' count=' .. tostring(meta.Shop.RefreshCount) ..
    ' stock=' .. tostring(#new_stock) ..
    ' wallet=' .. tostring(GAME:GetPlayerMoney()))
  return true, new_stock, price
end

function Shop.ResetRefreshCount()
  return State.ResetShopRefreshCount()
end

local function validate_callbacks(callbacks)
  assert(type(callbacks) == 'table' and type(callbacks.Text) == 'function',
    'native shop menu requires a Text callback')
  assert(type(callbacks.Explain) == 'function',
    'native shop menu requires an Explain callback')
end

local function set_emotion(callbacks, alias)
  if type(callbacks.SetEmotion) == 'function' then callbacks.SetEmotion(alias) end
end

local function say(callbacks, key, ...)
  UI:WaitShowDialogue(callbacks.Text(key, ...))
end

function Shop.OpenBuy(callbacks)
  validate_callbacks(callbacks)
  local ok, err = State.Ensure()
  assert(ok, err)
  local stock = SV.EOTA.Meta.Shop.Stock
  if #stock == 0 then
    say(callbacks, 'StockEmpty')
    return false, 'empty_stock'
  end

  UI:ShopMenu(Shop.BuildNativeCatalog(stock))
  UI:WaitForChoice()
  local selection = UI:ChoiceResult()
  local quoted, quote = Shop.GetPurchaseQuote(selection)
  if not quoted then return false, quote end
  if GAME:GetPlayerMoney() < quote.Total then
    set_emotion(callbacks, 'concerned')
    say(callbacks, 'InsufficientFunds',
      STRINGS:FormatKey('MONEY_AMOUNT', quote.Total),
      STRINGS:FormatKey('MONEY_AMOUNT', GAME:GetPlayerMoney()))
    set_emotion(callbacks, 'welcome')
    return false, 'insufficient_funds'
  end
  local occupied = GAME:GetPlayerBagCount() + GAME:GetPlayerEquippedCount()
  if occupied + quote.Count > GAME:GetPlayerBagLimit() then
    set_emotion(callbacks, 'concerned')
    say(callbacks, 'BagFull')
    set_emotion(callbacks, 'welcome')
    return false, 'bag_full'
  end

  UI:ChoiceMenuYesNo(callbacks.Text('BuyConfirm',
    STRINGS:FormatKey('MONEY_AMOUNT', quote.Total), tostring(quote.Count)), false)
  UI:WaitForChoice()
  if not UI:ChoiceResult() then return false, 'cancelled' end
  local purchased, result = Shop.PurchaseSelection(selection)
  assert(purchased == true, 'confirmed native shop purchase failed: ' ..
    tostring(result))
  SOUND:PlayBattleSE('DUN_Money')
  set_emotion(callbacks, 'pleased')
  say(callbacks, 'BuyComplete')
  set_emotion(callbacks, 'welcome')
  return true, result
end

function Shop.OpenSell(callbacks)
  validate_callbacks(callbacks)
  if GAME:GetPlayerBagCount() + GAME:GetPlayerEquippedCount() == 0 then
    set_emotion(callbacks, 'concerned')
    say(callbacks, 'BagEmpty')
    set_emotion(callbacks, 'welcome')
    return false, 'empty_bag'
  end

  UI:SellMenu()
  UI:WaitForChoice()
  local selection = UI:ChoiceResult()
  local quoted, quote = Shop.GetSaleQuote(selection)
  if not quoted then return false, quote end
  UI:ChoiceMenuYesNo(callbacks.Text('SellConfirm',
    STRINGS:FormatKey('MONEY_AMOUNT', quote.Total), tostring(quote.Count)), false)
  UI:WaitForChoice()
  if not UI:ChoiceResult() then return false, 'cancelled' end
  local sold, result = Shop.SellSelection(selection)
  assert(sold == true, 'confirmed native shop sale failed: ' .. tostring(result))
  SOUND:PlayBattleSE('DUN_Money')
  set_emotion(callbacks, 'pleased')
  say(callbacks, 'SellComplete')
  set_emotion(callbacks, 'welcome')
  return true, result
end

function Shop.OpenRefresh(callbacks)
  validate_callbacks(callbacks)
  local ok, err = State.Ensure()
  assert(ok, err)
  local price = Shop.GetRefreshPrice(SV.EOTA.Meta)
  if GAME:GetPlayerMoney() < price then
    set_emotion(callbacks, 'concerned')
    say(callbacks, 'InsufficientFunds',
      STRINGS:FormatKey('MONEY_AMOUNT', price),
      STRINGS:FormatKey('MONEY_AMOUNT', GAME:GetPlayerMoney()))
    set_emotion(callbacks, 'welcome')
    return false, 'insufficient_funds'
  end

  UI:ChoiceMenuYesNo(callbacks.Text('RefreshConfirm',
    STRINGS:FormatKey('MONEY_AMOUNT', price)), false)
  UI:WaitForChoice()
  if not UI:ChoiceResult() then return false, 'cancelled' end
  local refreshed, stock, paid = Shop.Refresh()
  assert(refreshed == true, 'confirmed native shop refresh failed: ' ..
    tostring(stock))
  SOUND:PlayBattleSE('DUN_Money')
  set_emotion(callbacks, 'sales_pitch')
  say(callbacks, 'RefreshComplete', tostring(#stock),
    STRINGS:FormatKey('MONEY_AMOUNT', paid))
  set_emotion(callbacks, 'welcome')
  return true, stock, paid
end

function Shop.Open(callbacks)
  validate_callbacks(callbacks)
  local ok, err = State.Ensure()
  assert(ok, err)
  State.AssertHubClean()
  Shop.ValidatePools()
  set_emotion(callbacks, 'welcome')

  while true do
    local refresh_price = Shop.GetRefreshPrice(SV.EOTA.Meta)
    local choices = {
      { callbacks.Text('Buy'), true },
      { callbacks.Text('Sell'), true },
      { callbacks.Text('Refresh',
          STRINGS:FormatKey('MONEY_AMOUNT', refresh_price)), true },
      { callbacks.Text('Explain'), true },
      { callbacks.Text('Exit'), true }
    }
    UI:BeginChoiceMenu(callbacks.Text('MenuTitle'), choices, 1, #choices)
    UI:WaitForChoice()
    local choice = UI:ChoiceResult()
    if choice == 1 then
      Shop.OpenBuy(callbacks)
    elseif choice == 2 then
      Shop.OpenSell(callbacks)
    elseif choice == 3 then
      Shop.OpenRefresh(callbacks)
    elseif choice == 4 then
      callbacks.Explain()
      set_emotion(callbacks, 'welcome')
    else
      say(callbacks, 'Goodbye')
      return true, 'closed'
    end
  end
end

return Shop
