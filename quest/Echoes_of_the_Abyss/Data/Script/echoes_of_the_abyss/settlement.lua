local Settlement = {}

Settlement.SCHEMA_VERSION = 1
Settlement.MARKER_PREFIX = 'echoes_of_the_abyss:receipt:v1:'

local OUTCOME_CODE = {
  victory = 'v',
  death = 'd',
  abandon = 'a'
}

local CODE_OUTCOME = {
  v = 'victory',
  d = 'death',
  a = 'abandon'
}

local PAYOUT_PERCENT = {
  victory = 100,
  death = 50,
  abandon = 25
}

local RECEIPT_FIELDS = {
  SchemaVersion = true,
  RunSequence = true,
  Outcome = true,
  FloorsCleared = true,
  Knockouts = true,
  TotalKOs = true,
  RawMoney = true,
  WalletPayout = true,
  EchoesAwarded = true,
  Checksum = true
}

local function is_integer(value)
  return type(value) == 'number' and math.type(value) == 'integer'
end

local function valid_species(species)
  return type(species) == 'string' and
    string.match(species, '^[a-z0-9_]+$') ~= nil
end

local function normalized_knockouts(counts)
  if type(counts) ~= 'table' then
    return nil, 'defeat counts must be a table'
  end
  local result = {}
  for species, count in pairs(counts) do
    if not valid_species(species) then
      return nil, 'invalid defeated species ' .. tostring(species)
    end
    if not is_integer(count) or count < 1 then
      return nil, 'invalid defeat count for ' .. species
    end
    result[#result + 1] = { Species = species, Count = count }
  end
  table.sort(result, function(left, right)
    return left.Species < right.Species
  end)
  return result
end

local function derived(run_sequence, outcome, floors_cleared, knockouts)
  if not is_integer(run_sequence) or run_sequence < 1 then
    return nil, 'run sequence must be a positive integer'
  end
  if PAYOUT_PERCENT[outcome] == nil then
    return nil, 'invalid settlement outcome'
  end
  if not is_integer(floors_cleared) or floors_cleared < 0 or floors_cleared > 6 then
    return nil, 'cleared non-boss floors must be between zero and six'
  end

  local total_kos = 0
  for index = 1, #knockouts do
    total_kos = total_kos + knockouts[index].Count
  end
  local raw_money = 25 * total_kos + 75 * floors_cleared
  if outcome == 'victory' then raw_money = raw_money + 500 end
  return {
    TotalKOs = total_kos,
    RawMoney = raw_money,
    WalletPayout = math.floor(raw_money * PAYOUT_PERCENT[outcome] / 100),
    EchoesAwarded = outcome == 'victory' and 1 or 0
  }
end

local function knockout_text(knockouts)
  local encoded = {}
  for index = 1, #knockouts do
    local entry = knockouts[index]
    encoded[index] = entry.Species .. '=' .. tostring(entry.Count)
  end
  return table.concat(encoded, ',')
end

local function canonical_unchecked(receipt)
  return 'v=' .. tostring(receipt.SchemaVersion) ..
    '|seq=' .. tostring(receipt.RunSequence) ..
    '|out=' .. receipt.Outcome ..
    '|floors=' .. tostring(receipt.FloorsCleared) ..
    '|kos=' .. knockout_text(receipt.Knockouts) ..
    '|total=' .. tostring(receipt.TotalKOs) ..
    '|raw=' .. tostring(receipt.RawMoney) ..
    '|pay=' .. tostring(receipt.WalletPayout) ..
    '|echo=' .. tostring(receipt.EchoesAwarded)
end

function Settlement.Checksum(canonical)
  assert(type(canonical) == 'string', 'checksum input must be a string')
  local hash = 7
  for index = 1, #canonical do
    hash = (hash * 131 + string.byte(canonical, index)) % 2147483647
  end
  return string.format('%08X', hash)
end

function Settlement.CreateReceipt(run_sequence, outcome, floors_cleared, defeat_counts)
  local knockouts, err = normalized_knockouts(defeat_counts)
  assert(knockouts ~= nil, err)
  local values, derived_err = derived(run_sequence, outcome, floors_cleared, knockouts)
  assert(values ~= nil, derived_err)

  local receipt = {
    SchemaVersion = Settlement.SCHEMA_VERSION,
    RunSequence = run_sequence,
    Outcome = outcome,
    FloorsCleared = floors_cleared,
    Knockouts = knockouts,
    TotalKOs = values.TotalKOs,
    RawMoney = values.RawMoney,
    WalletPayout = values.WalletPayout,
    EchoesAwarded = values.EchoesAwarded
  }
  receipt.Checksum = Settlement.Checksum(canonical_unchecked(receipt))
  return receipt
end

function Settlement.ValidateReceipt(receipt)
  if type(receipt) ~= 'table' then
    return false, 'receipt must be a table'
  end
  for key in pairs(receipt) do
    if RECEIPT_FIELDS[key] ~= true then
      return false, 'unknown receipt field ' .. tostring(key)
    end
  end
  if receipt.SchemaVersion ~= Settlement.SCHEMA_VERSION then
    return false, 'unsupported receipt schema ' .. tostring(receipt.SchemaVersion)
  end
  if type(receipt.Knockouts) ~= 'table' then
    return false, 'receipt knockouts must be a list'
  end

  local counts = {}
  local previous = nil
  for index = 1, #receipt.Knockouts do
    local entry = receipt.Knockouts[index]
    if type(entry) ~= 'table' or not valid_species(entry.Species) or
        not is_integer(entry.Count) or entry.Count < 1 then
      return false, 'invalid receipt knockout at index ' .. tostring(index)
    end
    if previous ~= nil and entry.Species <= previous then
      return false, 'receipt knockouts must be strictly sorted'
    end
    previous = entry.Species
    counts[entry.Species] = entry.Count
  end

  local expected_ok, expected = pcall(
    Settlement.CreateReceipt,
    receipt.RunSequence,
    receipt.Outcome,
    receipt.FloorsCleared,
    counts)
  if not expected_ok then return false, tostring(expected) end
  for _, field in ipairs({
      'TotalKOs', 'RawMoney', 'WalletPayout', 'EchoesAwarded', 'Checksum' }) do
    if receipt[field] ~= expected[field] then
      return false, 'receipt ' .. field .. ' mismatch'
    end
  end
  return true
end

function Settlement.Canonical(receipt)
  local ok, err = Settlement.ValidateReceipt(receipt)
  assert(ok, err)
  return canonical_unchecked(receipt)
end

function Settlement.MarkerForReceipt(receipt)
  local ok, err = Settlement.ValidateReceipt(receipt)
  assert(ok, err)
  local kos = knockout_text(receipt.Knockouts)
  if kos == '' then kos = '-' end
  return Settlement.MARKER_PREFIX .. tostring(receipt.RunSequence) .. ':' ..
    OUTCOME_CODE[receipt.Outcome] .. ':' .. tostring(receipt.FloorsCleared) ..
    ':' .. kos .. ':' .. receipt.Checksum
end

function Settlement.ReceiptFromMarker(marker)
  if type(marker) ~= 'string' or
      string.sub(marker, 1, #Settlement.MARKER_PREFIX) ~= Settlement.MARKER_PREFIX then
    return nil, 'not an EOTA receipt marker'
  end
  local payload = string.sub(marker, #Settlement.MARKER_PREFIX + 1)
  local sequence_text, outcome_code, floors_text, ko_text, checksum =
    string.match(payload, '^(%d+):([vda]):(%d+):([a-z0-9_,=%-]+):([0-9A-F]+)$')
  if sequence_text == nil then return nil, 'malformed receipt marker' end

  local counts = {}
  if ko_text ~= '-' then
    local position = 1
    while position <= #ko_text do
      local separator = string.find(ko_text, ',', position, true)
      local encoded = separator ~= nil and
        string.sub(ko_text, position, separator - 1) or string.sub(ko_text, position)
      local species, count_text = string.match(encoded, '^([a-z0-9_]+)=(%d+)$')
      if species == nil or counts[species] ~= nil then
        return nil, 'invalid receipt marker knockout list'
      end
      counts[species] = tonumber(count_text)
      position = separator ~= nil and separator + 1 or #ko_text + 1
    end
  end

  local ok, receipt = pcall(
    Settlement.CreateReceipt,
    tonumber(sequence_text),
    CODE_OUTCOME[outcome_code],
    tonumber(floors_text),
    counts)
  if not ok then return nil, tostring(receipt) end
  if receipt.Checksum ~= checksum then return nil, 'receipt marker checksum mismatch' end
  return receipt
end

local function validate_meta(meta)
  if type(meta) ~= 'table' or not is_integer(meta.LastSettledRunSequence) or
      meta.LastSettledRunSequence < 0 or not is_integer(meta.NextRunSequence) or
      meta.NextRunSequence < 1 or not is_integer(meta.TotalVictories) or
      meta.TotalVictories < 0 or not is_integer(meta.Echoes) or meta.Echoes < 0 or
      type(meta.DefeatAffinity) ~= 'table' or
      type(meta.AbyssSigilUnlocked) ~= 'boolean' then
    return false, 'meta cannot accept settlement'
  end
  for species, count in pairs(meta.DefeatAffinity) do
    if not valid_species(species) or not is_integer(count) or count < 0 then
      return false, 'meta defeat affinity is invalid'
    end
  end
  return true
end

function Settlement.Apply(meta, receipt)
  local receipt_ok, receipt_err = Settlement.ValidateReceipt(receipt)
  if not receipt_ok then return false, receipt_err end
  local meta_ok, meta_err = validate_meta(meta)
  if not meta_ok then return false, meta_err end
  if receipt.RunSequence == meta.LastSettledRunSequence then
    return true, {
      Applied = false, Duplicate = true, WalletPayout = 0,
      ProvisionConsumed = nil
    }
  end
  if receipt.RunSequence < meta.LastSettledRunSequence then
    return false, 'stale settlement receipt'
  end
  if receipt.RunSequence >= meta.NextRunSequence then
    return false, 'settlement sequence was not allocated by the hub'
  end

  local affinity = {}
  for species, count in pairs(meta.DefeatAffinity) do affinity[species] = count end
  for index = 1, #receipt.Knockouts do
    local entry = receipt.Knockouts[index]
    affinity[entry.Species] = (affinity[entry.Species] or 0) + entry.Count
  end

  meta.DefeatAffinity = affinity
  meta.LastSettledRunSequence = receipt.RunSequence
  meta.Echoes = meta.Echoes + receipt.EchoesAwarded
  local provision_consumed = meta.PreparedProvision ~= nil and
    meta.PreparedProvision.Id or nil
  meta.PreparedProvision = nil
  if receipt.Outcome == 'victory' then
    meta.TotalVictories = meta.TotalVictories + 1
    meta.AbyssSigilUnlocked = true
  end
  return true, {
    Applied = true,
    Duplicate = false,
    WalletPayout = receipt.WalletPayout,
    EchoesAwarded = receipt.EchoesAwarded,
    Outcome = receipt.Outcome,
    RunSequence = receipt.RunSequence,
    ProvisionConsumed = provision_consumed
  }
end

-- Public boundary used by the physical hub.  The late require avoids a module
-- cycle while keeping receipt encoding independent from save reconciliation.
function Settlement.Reconcile()
  return require('echoes_of_the_abyss.meta').ReconcileCompletion()
end

return Settlement
