local order = {
  'Kecleon', 'Xatu', 'Storage', 'Bank', 'Electivire', 'Audino', 'Spinda',
  'Noctowl', 'Klefki', 'Kirlia', 'Croagunk', 'Combee', 'Porygon2',
  'Makuhita', 'Bibarel'
}
local limits = {
  Kecleon = 3, Xatu = 3, Storage = 4, Bank = 4, Electivire = 1,
  Audino = 1, Spinda = 1, Noctowl = 2, Klefki = 1, Kirlia = 1,
  Croagunk = 3, Combee = 3, Porygon2 = 1, Makuhita = 3, Bibarel = 4
}
local east = {
  Klefki = true, Kirlia = true, Croagunk = true,
  Combee = true, Porygon2 = true, Makuhita = true
}

package.loaded['echoes_of_the_abyss.state'] = {
  FACILITY_ORDER = order, FACILITY_LIMITS = limits
}
package.loaded['echoes_of_the_abyss.construction'] = {
  ProjectedLevel = function(meta, id)
    local level = meta.FacilityLevels[id]
    for _, job in ipairs(meta.Construction.Queue) do
      if job.FacilityId == id then level = job.ToLevel end
    end
    return level
  end
}
package.loaded['echoes_of_the_abyss.facilities'] = {
  CanUpgrade = function(id, meta)
    if east[id] and meta.TownDevelopmentPoints < 3 then
      return false, 'development_required', { RequiredDevelopment = 3 }
    end
    local projected = package.loaded['echoes_of_the_abyss.construction']
      .ProjectedLevel(meta, id)
    if projected >= limits[id] then
      return false, 'maximum_level', { MaximumLevel = limits[id] }
    end
    local offer = { ToLevel = projected + 1, MaximumLevel = limits[id] }
    if meta.ExpansionTokens < 1 then return false, 'token_required', offer end
    return true, 'ready', offer
  end
}

local Menu = require 'echoes_of_the_abyss.facility_upgrade_menu'
local cases = 0
assert(#Menu.FACILITIES == 14 and Menu.FACILITIES[1] == 'Kecleon' and
  Menu.FACILITIES[14] == 'Makuhita')
cases = cases + 1

local function meta(tokens, development)
  local levels = {}
  for _, id in ipairs(order) do levels[id] = 0 end
  levels.Kecleon = 1
  levels.Xatu = 1
  return {
    FacilityLevels = levels,
    ExpansionTokens = tokens,
    TownDevelopmentPoints = development,
    Construction = { Queue = {} }
  }
end

local ready = meta(2, 3)
for _, id in ipairs(Menu.FACILITIES) do
  local info = Menu.Describe(id, ready)
  assert(info.Id == id and info.Maximum == limits[id] and
    info.NameKey == 'Facility_Name_' .. id and
    info.DescriptionKey == 'Facility_Info_Description_' .. id and
    info.StagesKey == 'Facility_Info_Stages_' .. id)
  cases = cases + 1
end

ready.Construction.Queue[1] = { FacilityId = 'Storage', ToLevel = 1 }
local queued = Menu.Describe('Storage', ready)
assert(queued.Current == 0 and queued.Projected == 1 and queued.Ready and
  queued.ToLevel == 2)
cases = cases + 1

local maximum = meta(1, 3)
maximum.FacilityLevels.Porygon2 = 1
local info = Menu.Describe('Porygon2', maximum)
assert(not info.Ready and info.Reason == 'maximum_level' and info.ToLevel == nil)
cases = cases + 1

local locked = Menu.Describe('Combee', meta(1, 2))
assert(not locked.Ready and locked.Reason == 'development_required' and
  locked.RequiredDevelopment == 3)
cases = cases + 1

local early_noctowl = Menu.Describe('Noctowl', meta(1, 0))
assert(early_noctowl.Ready and early_noctowl.ToLevel == 1 and
  early_noctowl.Maximum == 2)
cases = cases + 1

local no_token = Menu.Describe('Bank', meta(0, 3))
assert(not no_token.Ready and no_token.Reason == 'token_required' and
  no_token.ToLevel == 1)
cases = cases + 1

EOTA_MODULE_HARNESS_RESULT_JSON = '{' ..
  '"kind":"facility-upgrade-menu",' ..
  '"passed":true,' ..
  '"cases":' .. tostring(cases) ..
  '}'
