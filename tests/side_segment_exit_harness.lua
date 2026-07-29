PrintInfo = function() end

RogueEssence = { Data = { GameProgress = { ResultType = {
  Cleared = 1,
  GaveUp = 2,
  Failed = 3,
  Escaped = 4,
  TimedOut = 5,
  Unknown = 6
} } } }

local calls = {}
EOTA = { Run = { FinishSegment = function(zone_id, result)
  calls[#calls + 1] = { Zone = zone_id, Result = result }
end } }

local script_path = EOTA_SCRIPT_ROOT ..
  '/echoes_of_the_abyss/zone/eota_faultline_ridge/init.lua'
local zone_script = dofile(script_path)
local cases = 0

local function assert_calls(expected, result)
  assert(#calls == expected,
    'unexpected FinishSegment call count for result ' .. tostring(result))
  if expected == 1 then
    assert(calls[1].Zone == 'eota_faultline_ridge' and
      calls[1].Result == result, 'FinishSegment did not preserve zone/result')
  end
  calls = {}
  cases = cases + 1
end

zone_script.ExitSegment(nil,
  RogueEssence.Data.GameProgress.ResultType.Cleared, nil, 0, 10)
assert_calls(1, RogueEssence.Data.GameProgress.ResultType.Cleared)

zone_script.ExitSegment(nil,
  RogueEssence.Data.GameProgress.ResultType.Cleared, nil, 1, 0)
assert_calls(0, RogueEssence.Data.GameProgress.ResultType.Cleared)

for _, result in ipairs({
  RogueEssence.Data.GameProgress.ResultType.GaveUp,
  RogueEssence.Data.GameProgress.ResultType.Failed,
  RogueEssence.Data.GameProgress.ResultType.Escaped,
  RogueEssence.Data.GameProgress.ResultType.TimedOut,
  RogueEssence.Data.GameProgress.ResultType.Unknown
}) do
  zone_script.ExitSegment(nil, result, nil, 1, 0)
  assert_calls(1, result)
end

EOTA_MODULE_HARNESS_RESULT_JSON = string.format(
  '{"kind":"side-segment-exit-v1","cases":%d,"passed":true}', cases)
