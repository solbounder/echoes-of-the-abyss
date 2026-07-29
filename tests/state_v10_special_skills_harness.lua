LTBL = function(character)
  character.LuaData = character.LuaData or {}
  return character.LuaData
end

local function list(values)
  local result = { Count = #values }
  for index, value in ipairs(values) do result[index - 1] = value end
  return result
end

local function dictionary(values)
  values = values or {}
  function values:ContainsKey(key) return rawget(self, key) ~= nil end
  function values:Remove(key) rawset(self, key, nil) end
  return values
end

local function character(held, legacy, learned)
  local result = {
    EquippedItem = held or { ID = '' },
    LuaData = {}
  }
  if legacy then result.LuaData.EOTA_IQ = { Points = 999 } end
  if learned then
    result.LuaData.EOTA_SPECIAL_SKILLS = {
      SchemaVersion = 1,
      Learned = { brawl = true },
      Equipped = 'brawl'
    }
  end
  return result
end

local player = character({ ID = 'gummi_green', Amount = 1 }, true, true)
local guest = character(nil, true)
local reserve = character(nil, true)
local transfer = character(nil, true)
local bag = list({
  { ID = 'gummi_blue', Amount = 2 },
  { ID = 'gummi_rainbow', Amount = 1 }
})
local team = {
  Players = list({ player }),
  Guests = list({ guest }),
  Assembly = list({ reserve }),
  Storage = dictionary({ gummi_wonder = 3, gummi_dx = 1 }),
  BoxStorage = list({ { ID = 'gummi_foul', Amount = 1 } })
}
function team:GetInvCount() return bag.Count end
function team:GetInv(index) return bag[index] end

_DATA = {
  Save = {
    ActiveTeam = team,
    ItemsToStore = list({ { ID = 'gummi_red', Amount = 1 } }),
    StorageToStore = dictionary({ gummi_wonder = 2 }),
    CharsToStore = list({ transfer })
  }
}
function _DATA:GetItem(id)
  if id == 'gummi_rainbow' or id == 'gummi_dx' then return { ID = id } end
end

local State = require 'echoes_of_the_abyss.state'
local fresh_ok, meta = State.MigrateMeta(nil)
assert(fresh_ok)
meta.SchemaVersion = 9
meta.SpecialSkillsMigration = nil
local ok, _, changed = State.MigrateMeta(meta)
assert(ok and changed and meta.SchemaVersion == 10 and
  meta.SpecialSkillsMigration.Version == 1 and
  meta.SpecialSkillsMigration.State == 'pending')

local reconcile_ok, converted, cleared, err = State.ReconcileSpecialSkills(true)
assert(reconcile_ok, tostring(err))
assert(converted == 10 and cleared == 4)
assert(bag[0].ID == 'gummi_rainbow' and bag[0].Amount == 2)
assert(team.Storage.gummi_wonder == nil and team.Storage.gummi_dx == 4)
assert(team.BoxStorage[0].ID == 'gummi_rainbow')
assert(_DATA.Save.ItemsToStore[0].ID == 'gummi_rainbow')
assert(_DATA.Save.StorageToStore.gummi_wonder == nil and
  _DATA.Save.StorageToStore.gummi_dx == 2)
assert(player.EquippedItem.ID == 'gummi_rainbow')
assert(player.LuaData.EOTA_SPECIAL_SKILLS.Learned.brawl and
  player.LuaData.EOTA_SPECIAL_SKILLS.Equipped == 'brawl')
for _, member in ipairs({ player, guest, reserve, transfer }) do
  assert(member.LuaData.EOTA_IQ == nil)
  assert(member.LuaData.EOTA_SPECIAL_SKILLS.SchemaVersion == 1)
end

local retry_ok, retry_converted, retry_cleared =
  State.ReconcileSpecialSkills(true)
assert(retry_ok and retry_converted == 0 and retry_cleared == 0)

local get_item = _DATA.GetItem
_DATA.GetItem = function() return nil end
local failed, _, _, failure = State.ReconcileSpecialSkills(true)
assert(not failed and string.find(failure, 'unavailable', 1, true))
assert(bag[0].ID == 'gummi_rainbow')
_DATA.GetItem = get_item

EOTA_MODULE_HARNESS_RESULT_JSON = '{' ..
  '"schemaVersion":10,' ..
  '"kind":"special-skills-migration-v10",' ..
  '"converted":10,"cleared":4,"retrySafe":true,' ..
  '"cases":3,"passed":true}'
