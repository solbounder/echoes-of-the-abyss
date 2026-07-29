local Population = require 'echoes_of_the_abyss.population'

local cases = 0
local expected_stages = {
  [0] = 0, [1] = 0, [2] = 1, [4] = 1, [5] = 2,
  [8] = 2, [9] = 3, [13] = 3, [14] = 4, [32] = 4
}
for points, expected in pairs(expected_stages) do
  assert(Population.Stage(points) == expected)
  cases = cases + 1
end

local function visible_count(points)
  local count = 0
  for _, visible in pairs(Population.VisibleLookup(points)) do
    if visible then count = count + 1 end
  end
  return count
end

assert(visible_count(0) == 0 and visible_count(2) == 3)
cases = cases + 1
assert(visible_count(5) == 6 and visible_count(9) == 9 and
  visible_count(14) == 12)
cases = cases + 1

local visible = Population.VisibleLookup(8)
assert(visible.Visitor_Sentret and visible.Builder_Machop and
  not visible.Garden_Budew and not visible.Resident_Marill)
cases = cases + 1

local names = {}
for _, group in ipairs(Population.GROUPS) do
  assert(#group.Members == 3)
  for _, member in ipairs(group.Members) do
    assert(names[member.Name] == nil)
    names[member.Name] = true
  end
end
assert(#Population.GROUPS == 4)
cases = cases + 1

for _, invalid in ipairs({ -1, 1.5, '2' }) do
  assert(not pcall(Population.Stage, invalid))
  cases = cases + 1
end

EOTA_MODULE_HARNESS_RESULT_JSON = '{' ..
  '"kind":"p6-population",' ..
  '"passed":true,' ..
  '"cases":' .. tostring(cases) ..
  '}'
