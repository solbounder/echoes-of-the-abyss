local Registry = { Entries = {} }

local VALID_KINDS = { hub = true, expedition = true, boss_start = true,
  boss_victory = true }

local function validate_entry(entry)
  assert(type(entry) == 'table', 'story registry entry must be a table')
  assert(type(entry.Id) == 'string' and entry.Id ~= '',
    'story registry entry requires an ID')
  assert(VALID_KINDS[entry.Kind] == true,
    'story registry entry has an invalid kind')
  if entry.Kinds ~= nil then
    assert(type(entry.Kinds) == 'table', 'story registry Kinds must be a table')
    for kind, enabled in pairs(entry.Kinds) do
      assert(VALID_KINDS[kind] == true and enabled == true,
        'story registry entry has an invalid secondary kind')
    end
  end
  assert(type(entry.Priority) == 'number' and
    math.type(entry.Priority) == 'integer',
    'story registry priority must be an integer')
  assert(type(entry.Eligible) == 'function' and type(entry.Run) == 'function',
    'story registry entry requires Eligible and Run functions')
  assert(entry.Replayable == true or entry.Replayable == false,
    'story registry Replayable must be boolean')
  return true
end

function Registry.Register(entry)
  validate_entry(entry)
  for index = 1, #Registry.Entries do
    assert(Registry.Entries[index].Id ~= entry.Id,
      'duplicate story registry ID ' .. entry.Id)
  end
  Registry.Entries[#Registry.Entries + 1] = entry
  table.sort(Registry.Entries, function(left, right)
    if left.Priority == right.Priority then return left.Id < right.Id end
    return left.Priority > right.Priority
  end)
  return entry
end

function Registry.Validate()
  local seen = {}
  for index = 1, #Registry.Entries do
    local entry = Registry.Entries[index]
    validate_entry(entry)
    assert(seen[entry.Id] == nil, 'duplicate story registry ID ' .. entry.Id)
    seen[entry.Id] = true
  end
  return true
end

function Registry.Find(id)
  for index = 1, #Registry.Entries do
    if Registry.Entries[index].Id == id then return Registry.Entries[index] end
  end
  return nil
end

function Registry.Select(kind, context)
  assert(VALID_KINDS[kind] == true, 'invalid story registry selection kind')
  for index = 1, #Registry.Entries do
    local entry = Registry.Entries[index]
    if (entry.Kind == kind or
        (entry.Kinds ~= nil and entry.Kinds[kind] == true)) and
        entry.Eligible(context or {}) then return entry end
  end
  return nil
end

return Registry
