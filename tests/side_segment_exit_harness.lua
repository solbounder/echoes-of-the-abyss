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
EOTA = { Run = {
  EnterSegment = function(zone_id, segment_id, map_id, fallback)
    calls[#calls + 1] = {
      Kind = 'enter', Zone = zone_id, Segment = segment_id,
      Map = map_id, Fallback = fallback
    }
  end,
  ExitSegment = function(zone_id, result, segment_id, fallback)
    calls[#calls + 1] = {
      Kind = 'exit', Zone = zone_id, Result = result,
      Segment = segment_id, Fallback = fallback
    }
  end
} }

local script_path = EOTA_SCRIPT_ROOT ..
  '/echoes_of_the_abyss/zone/eota_bramble_woods/init.lua'
local zone_script = dofile(script_path)
local cases = 0

local function assert_exit(result, segment, expect_fallback)
  assert(#calls == 1 and calls[1].Kind == 'exit',
    'zone script did not delegate the segment exit')
  assert(calls[1].Zone == 'eota_bramble_woods' and
    calls[1].Result == result and calls[1].Segment == segment,
    'ExitSegment did not preserve zone/result/segment')
  local fallback = calls[1].Fallback
  if expect_fallback then
    assert(fallback ~= nil and fallback.Segment == 0 and
      fallback.Map == 6 and fallback.Entry == 0,
      'side-segment return fallback was not generated')
  else
    assert(fallback == nil, 'main segment unexpectedly received a fallback')
  end
  calls = {}
  cases = cases + 1
end

zone_script.ExitSegment(nil,
  RogueEssence.Data.GameProgress.ResultType.Cleared, nil, 0, 10)
assert_exit(RogueEssence.Data.GameProgress.ResultType.Cleared, 0, false)

zone_script.ExitSegment(nil,
  RogueEssence.Data.GameProgress.ResultType.Cleared, nil, 1, 0)
assert_exit(RogueEssence.Data.GameProgress.ResultType.Cleared, 1, true)

for _, result in ipairs({
  RogueEssence.Data.GameProgress.ResultType.GaveUp,
  RogueEssence.Data.GameProgress.ResultType.Failed,
  RogueEssence.Data.GameProgress.ResultType.Escaped,
  RogueEssence.Data.GameProgress.ResultType.TimedOut,
  RogueEssence.Data.GameProgress.ResultType.Unknown
}) do
  zone_script.ExitSegment(nil, result, nil, 1, 0)
  assert_exit(result, 1, true)
end

EOTA_MODULE_HARNESS_RESULT_JSON = string.format(
  '{"kind":"side-segment-exit-v2","cases":%d,"passed":true}', cases)
