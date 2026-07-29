local EvolutionRules = require 'echoes_of_the_abyss.evolution_rules'
local cases = 0

local function detail(kind, values)
  local result = values or {}
  result.TypeName = kind
  result.IsHardReq = result.IsHardReq or function() return false end
  result.GetReq = result.GetReq or function() return true end
  return result
end

local function branch(result, details)
  return { Result = result, Details = details }
end

local data = {
  base_three = { PromoteFrom = '', Promotions = {} },
  middle = { PromoteFrom = 'base_three', Promotions = {} },
  final = { PromoteFrom = 'middle', Promotions = {} },
  base_two = { PromoteFrom = '', Promotions = {} },
  terminal = { PromoteFrom = 'base_two', Promotions = {} },
  stone_target = { PromoteFrom = 'base_two', Promotions = {} }
}
data.base_three.Promotions = {
  branch('middle', { detail('EvoLevel', { Level = 16 }) })
}
data.middle.Promotions = {
  branch('final', { detail('EvoLevel', { Level = 36 }) })
}
data.base_two.Promotions = {
  branch('terminal', { detail('EvoFriendship') }),
  branch('stone_target', {
    detail('EvoItem', { ItemNum = 'evo_fire_stone',
      GetReq = function(_, member) return member.HasStone == true end })
  })
}

local function lookup(id) return data[id] end

assert(EvolutionRules.Price(data.base_three, data.middle) == 2500)
assert(EvolutionRules.Price(data.middle, data.final) == 7500)
assert(EvolutionRules.Price(data.base_two, data.terminal) == 5000)
cases = cases + 3

local member = {
  Level = 15, HasStone = false,
  BaseForm = { Species = 'base_three' }
}
local options = EvolutionRules.BuildOptions(member, data.base_three, lookup)
assert(#options == 1 and options[1].RequiredLevel == 16 and
  not options[1].LevelReady and not options[1].Ready and
  options[1].Price == 2500)
cases = cases + 1

member.Level = 16
options = EvolutionRules.BuildOptions(member, data.base_three, lookup)
assert(options[1].Ready)
cases = cases + 1

member.Level = 5
options = EvolutionRules.BuildOptions(member, data.base_two, lookup)
assert(#options == 2 and options[1].RequiredLevel == 30 and
  not options[1].Ready and options[2].RequiredLevel == nil and
  options[2].RequiredItems[1] == 'evo_fire_stone' and
  not options[2].ItemsReady[1])
cases = cases + 1

member.HasStone = true
options = EvolutionRules.BuildOptions(member, data.base_two, lookup)
assert(options[2].Ready and options[2].Price == 5000)
cases = cases + 1

local hard = branch('terminal', {
  detail('EvoGender', {
    IsHardReq = function() return true end,
    GetReq = function() return false end
  })
})
local excluded = EvolutionRules.Analyze(member, hard, data.base_two, lookup)
assert(excluded == nil)
cases = cases + 1

local ignored = branch('terminal', {
  detail('EvoLevel', { Level = 20 }),
  detail('EvoTime', { GetReq = function() return false end }),
  detail('EvoMove', { GetReq = function() return false end })
})
member.Level = 20
local simplified = EvolutionRules.Analyze(
  member, ignored, data.base_two, lookup)
assert(simplified.Ready and simplified.RequiredLevel == 20)
cases = cases + 1

EOTA_MODULE_HARNESS_RESULT_JSON = '{' ..
  '"schemaVersion":1,"kind":"evolution-rules-v1",' ..
  '"passed":true,"cases":' .. tostring(cases) .. '}'
