local State = require 'echoes_of_the_abyss.state'
local Recovery = require 'echoes_of_the_abyss.recovery'
local Construction = require 'echoes_of_the_abyss.construction'

local Town = {}

local function is_integer(value)
  return type(value) == 'number' and math.type(value) == 'integer'
end

-- Price number is one-based: 5k, 10k x2, 20k x2, 50k x3,
-- 100k x5, then 250k for every remaining purchase.
function Town.GetExpansionTokenPrice(meta)
  local selected = meta or SV.EOTA.Meta
  local purchased = selected.PurchasedExpansionTokens
  assert(is_integer(purchased) and purchased >= 0,
    'expansion token price requires a valid purchase count')
  local number = purchased + 1
  if number == 1 then return 5000 end
  if number <= 3 then return 10000 end
  if number <= 5 then return 20000 end
  if number <= 8 then return 50000 end
  if number <= 13 then return 100000 end
  return 250000
end

function Town.AvailableConstructionMoney(meta)
  local wallet = tonumber(_DATA.Save.ActiveTeam.Money)
  local bank = meta.FacilityLevels.Bank >= 3 and
    tonumber(_DATA.Save.ActiveTeam.Bank) or 0
  return wallet + bank, wallet, bank
end

function Town.PayConstructionMoney(amount, meta)
  assert(is_integer(amount) and amount >= 0, 'invalid construction payment')
  local available, wallet = Town.AvailableConstructionMoney(meta)
  if available < amount then return false end
  local from_wallet = math.min(wallet, amount)
  local from_bank = amount - from_wallet
  _DATA.Save.ActiveTeam.Money = _DATA.Save.ActiveTeam.Money - from_wallet
  if from_bank > 0 then
    assert(meta.FacilityLevels.Bank >= 3,
      'bank construction payment requires bank level three')
    _DATA.Save.ActiveTeam.Bank = _DATA.Save.ActiveTeam.Bank - from_bank
  end
  return true, from_wallet, from_bank
end

function Town.HasUnqueuedNode(meta)
  for index = 1, #State.FACILITY_ORDER do
    local id = State.FACILITY_ORDER[index]
    if Construction.ProjectedLevel(meta, id) < State.FACILITY_LIMITS[id] then
      return true
    end
  end
  return false
end

function Town.BuyExpansionToken()
  local ok, err = State.Ensure()
  assert(ok, err)
  State.AssertHubClean()
  local meta = SV.EOTA.Meta
  if not Town.HasUnqueuedNode(meta) then
    return false, 'all_construction_queued', 0
  end
  local price = Town.GetExpansionTokenPrice(meta)
  local available = Town.AvailableConstructionMoney(meta)
  if available < price then return false, 'insufficient_funds', price end
  Recovery.BackupMainSave('buy_expansion_token')
  local paid, wallet, bank = Town.PayConstructionMoney(price, meta)
  assert(paid, 'confirmed expansion token payment failed')
  meta.ExpansionTokens = meta.ExpansionTokens + 1
  meta.PurchasedExpansionTokens = meta.PurchasedExpansionTokens + 1
  local valid, validation_err = State.ValidateMeta(meta)
  assert(valid, validation_err)
  GAME:GroundSave()
  PrintInfo('[EOTA] expansion_token_bought price=' .. tostring(price) ..
    ' wallet_paid=' .. tostring(wallet) .. ' bank_paid=' .. tostring(bank) ..
    ' tokens=' .. tostring(meta.ExpansionTokens))
  return true, price
end

function Town.CanQueue(facility_id, meta)
  return Construction.CanQueue(meta or SV.EOTA.Meta, facility_id)
end

function Town.QueueConstruction(facility_id)
  local ok, err = State.Ensure()
  assert(ok, err)
  State.AssertHubClean()
  local meta = SV.EOTA.Meta
  local ready, reason, offer = Construction.CanQueue(meta, facility_id)
  if not ready then return false, reason, offer end
  Recovery.BackupMainSave('queue_construction_' .. string.lower(facility_id))
  local queued, job = Construction.QueueUpgrade(meta, facility_id)
  assert(queued == true, 'confirmed construction order did not commit')
  local valid, validation_err = State.ValidateMeta(meta)
  assert(valid, validation_err)
  GAME:GroundSave()
  SOUND:PlayFanfare('Fanfare/RankUp')
  PrintInfo('[EOTA] construction_queued sequence=' .. tostring(job.Sequence) ..
    ' facility=' .. job.FacilityId .. ' from=' .. tostring(job.FromLevel) ..
    ' to=' .. tostring(job.ToLevel) .. ' tokens=' ..
    tostring(meta.ExpansionTokens))
  return true, job
end

function Town.GetStatus(meta)
  local selected = meta or SV.EOTA.Meta
  return {
    DevelopmentPoints = selected.TownDevelopmentPoints,
    Victories = selected.TotalVictories,
    ExpansionTokens = selected.ExpansionTokens,
    PurchasedExpansionTokens = selected.PurchasedExpansionTokens,
    TokenPrice = Town.GetExpansionTokenPrice(selected),
    QueueLength = #selected.Construction.Queue,
    PendingReveal = selected.Construction.PendingReveal,
    HasUnqueuedNode = Town.HasUnqueuedNode(selected)
  }
end

function Town.ValidateContracts()
  local expected = {
    [0] = 5000, [1] = 10000, [2] = 10000, [3] = 20000,
    [4] = 20000, [5] = 50000, [7] = 50000, [8] = 100000,
    [12] = 100000, [13] = 250000, [50] = 250000
  }
  for purchased, price in pairs(expected) do
    assert(Town.GetExpansionTokenPrice({
      PurchasedExpansionTokens = purchased
    }) == price, 'expansion token price curve changed')
  end
  return true
end

return Town
