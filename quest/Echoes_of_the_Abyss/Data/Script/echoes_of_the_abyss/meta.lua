local State = require 'echoes_of_the_abyss.state'
local Settlement = require 'echoes_of_the_abyss.settlement'
local Recovery = require 'echoes_of_the_abyss.recovery'
local TitleSceneType = luanet.import_type('RogueEssence.TitleScene')

local Meta = {}

-- Retained only to consume saves made by the pre-Echohaven slice.
Meta.OUTCOME_MARKERS = {
  victory = 'echoes_of_the_abyss:outcome_victory',
  death = 'echoes_of_the_abyss:outcome_death',
  abandon = 'echoes_of_the_abyss:outcome_abandon'
}

local OUTCOME_ORDER = { 'victory', 'death', 'abandon' }

local function session()
  EOTA.MetaSession = EOTA.MetaSession or { ReconcileCount = 0, LastConsumed = nil }
  return EOTA.MetaSession
end

local function bool_text(value)
  return value and 'true' or 'false'
end

function Meta.IsOutcome(outcome)
  return Meta.OUTCOME_MARKERS[outcome] ~= nil
end

function Meta.MarkerForOutcome(outcome)
  local marker = Meta.OUTCOME_MARKERS[outcome]
  assert(marker ~= nil, 'invalid EOTA outcome marker: ' .. tostring(outcome))
  return marker
end

function Meta.BeginRun()
  local current = session()
  current.ReconcileCount = 0
  current.LastConsumed = nil
end

local function receipt_markers()
  local result = {}
  for key in luanet.each(_DATA.Save.DungeonUnlocks.Keys) do
    local marker = tostring(key)
    if string.sub(marker, 1, #Settlement.MARKER_PREFIX) == Settlement.MARKER_PREFIX then
      result[#result + 1] = marker
    end
  end
  table.sort(result)
  return result
end

local function legacy_markers()
  local result = {}
  for index = 1, #OUTCOME_ORDER do
    local marker = Meta.OUTCOME_MARKERS[OUTCOME_ORDER[index]]
    if _DATA.Save.DungeonUnlocks:ContainsKey(marker) then
      result[#result + 1] = marker
    end
  end
  return result
end

local function block_settlement(reason)
  EOTA.SettlementBlocked = tostring(reason)
  PrintInfo('[EOTA] settlement_blocked reason=' .. EOTA.SettlementBlocked)
end

local function persist_reconciliation(reason)
  Recovery.BackupMainSave(reason)
  if _GAME ~= nil and _GAME.CurrentScene ~= nil and
      LUA_ENGINE:TypeOf(_GAME.CurrentScene) == luanet.ctype(TitleSceneType) then
    local protected_state = _DATA:LoadMainGameState(false)
    assert(protected_state ~= nil and protected_state.Save ~= nil and
      protected_state.Zone ~= nil,
      'cannot persist settlement from title without a protected hub state')
    LUA_ENGINE:SaveData(_DATA.Save)
    protected_state.Save = _DATA.Save
    _DATA:SaveGameState(protected_state)
  else
    _DATA:SaveMainGameState()
  end
end

function Meta.AssertRunAllowed()
  State.AssertHubClean()
  assert(_DATA ~= nil and _DATA.Save ~= nil,
    'run start requires a loaded Quest save')
  assert(EOTA.SettlementBlocked == nil,
    'run start blocked by settlement recovery: ' ..
      tostring(EOTA.SettlementBlocked))
  local receipts = receipt_markers()
  local legacy = legacy_markers()
  assert(#receipts == 0 and #legacy == 0,
    'run start blocked while a settlement receipt is pending')
  return true
end

local function no_completion()
  local current = session()
  return {
    Outcome = 'none',
    Consumed = false,
    MetaChanged = false,
    SigilUnlocked = SV.EOTA.Meta.AbyssSigilUnlocked,
    ReconcileCount = current.ReconcileCount,
    WalletPayout = 0,
    EchoesAwarded = 0
  }
end

local function reconcile_legacy()
  local markers = legacy_markers()
  if #markers == 0 then return nil end
  if #markers > 1 then
    block_settlement('multiple legacy EOTA outcome markers are ambiguous')
    local result = no_completion()
    result.Error = EOTA.SettlementBlocked
    return result
  end
  local found_marker = markers[1]
  local found_outcome = nil
  for outcome, marker in pairs(Meta.OUTCOME_MARKERS) do
    if marker == found_marker then found_outcome = outcome end
  end
  _DATA.Save.DungeonUnlocks:Remove(found_marker)
  local changed = false
  if found_outcome == 'victory' and not SV.EOTA.Meta.AbyssSigilUnlocked then
    SV.EOTA.Meta.AbyssSigilUnlocked = true
    changed = true
  end
  local current = session()
  current.ReconcileCount = current.ReconcileCount + 1
  local result = {
    Outcome = found_outcome,
    Marker = found_marker,
    Consumed = true,
    Legacy = true,
    MetaChanged = changed,
    SigilUnlocked = SV.EOTA.Meta.AbyssSigilUnlocked,
    ReconcileCount = current.ReconcileCount,
    WalletPayout = 0,
    EchoesAwarded = 0
  }
  current.LastConsumed = result
  persist_reconciliation('consume_legacy_outcome')
  return result
end

function Meta.ReconcileCompletion()
  State.AssertHubClean()
  assert(_DATA ~= nil and _DATA.Save ~= nil,
    'meta reconcile requires a loaded Quest save')
  local markers = receipt_markers()
  if #markers == 0 then
    local legacy = reconcile_legacy()
    return legacy or no_completion()
  end
  if #markers > 1 then
    block_settlement('multiple pending settlement receipts')
    PrintInfo('[EOTA] settlement_rejected reason=ambiguous count=' .. tostring(#markers))
    local result = no_completion()
    result.Error = EOTA.SettlementBlocked
    return result
  end

  local marker = markers[1]
  local receipt, parse_err = Settlement.ReceiptFromMarker(marker)
  if receipt == nil then
    _DATA.Save.DungeonUnlocks:Remove(marker)
    block_settlement('invalid settlement receipt: ' .. tostring(parse_err))
    persist_reconciliation('persist_invalid_receipt_quarantine')
    PrintInfo('[EOTA] settlement_quarantined reason=' .. tostring(parse_err))
    local result = no_completion()
    result.Consumed = true
    result.Error = parse_err
    return result
  end

  local before_sigil = SV.EOTA.Meta.AbyssSigilUnlocked
  local ok, applied = Settlement.Apply(SV.EOTA.Meta, receipt)
  if not ok then
    _DATA.Save.DungeonUnlocks:Remove(marker)
    block_settlement('rejected settlement receipt: ' .. tostring(applied))
    persist_reconciliation('persist_rejected_receipt_quarantine')
    PrintInfo('[EOTA] settlement_quarantined reason=' .. tostring(applied) ..
      ' sequence=' .. tostring(receipt.RunSequence))
    local result = no_completion()
    result.Consumed = true
    result.Error = applied
    return result
  end

  if applied.Applied then
    _DATA.Save.ActiveTeam.Money = _DATA.Save.ActiveTeam.Money + applied.WalletPayout
  end
  _DATA.Save.DungeonUnlocks:Remove(marker)
  local valid, validation_err = State.ValidateMeta(SV.EOTA.Meta)
  assert(valid, validation_err)
  persist_reconciliation('settle_run_receipt')

  local current = session()
  current.ReconcileCount = current.ReconcileCount + 1
  local result = {
    Outcome = receipt.Outcome,
    Marker = marker,
    Receipt = receipt,
    Consumed = true,
    Duplicate = applied.Duplicate == true,
    MetaChanged = applied.Applied == true,
    SigilUnlocked = SV.EOTA.Meta.AbyssSigilUnlocked,
    SigilChanged = not before_sigil and SV.EOTA.Meta.AbyssSigilUnlocked,
    ReconcileCount = current.ReconcileCount,
    WalletPayout = applied.WalletPayout or 0,
    EchoesAwarded = applied.EchoesAwarded or 0,
    ProvisionConsumed = applied.ProvisionConsumed
  }
  current.LastConsumed = result
  PrintInfo('[EOTA] hub_reconcile outcome=' .. result.Outcome ..
    ' sequence=' .. tostring(receipt.RunSequence) ..
    ' consumed=true duplicate=' .. bool_text(result.Duplicate) ..
    ' meta_changed=' .. bool_text(result.MetaChanged) ..
    ' payout=' .. tostring(result.WalletPayout) ..
    ' echoes=' .. tostring(result.EchoesAwarded) ..
    ' sigil=' .. bool_text(result.SigilUnlocked) ..
    ' count=' .. tostring(result.ReconcileCount) ..
    ' provision_consumed=' .. tostring(result.ProvisionConsumed or 'none'))
  return result
end

function Meta.ProbeCompletionDetail(outcome)
  if not Meta.IsOutcome(outcome) then return '' end
  local result = EOTA.HubReconciliation
  assert(result ~= nil and result.Consumed == true,
    'autorun returned without consuming a settlement receipt')
  assert(result.Outcome == outcome, 'autorun outcome did not match the receipt')
  assert(result.ReconcileCount == 1, 'autorun completion was reconciled more than once')
  return ' meta_outcome=' .. result.Outcome ..
    ' meta_consumed=true meta_changed=' .. bool_text(result.MetaChanged) ..
    ' meta_reconcile_count=' .. tostring(result.ReconcileCount) ..
    ' wallet_payout=' .. tostring(result.WalletPayout) ..
    ' receipt_sequence=' .. tostring(result.Receipt and result.Receipt.RunSequence or 0) ..
    ' hub_clean=true'
end

return Meta
