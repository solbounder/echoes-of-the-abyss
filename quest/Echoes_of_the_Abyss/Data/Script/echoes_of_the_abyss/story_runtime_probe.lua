local PopulationDialogue = require 'echoes_of_the_abyss.population_dialogue'
local StoryDialogue = require 'echoes_of_the_abyss.story_dialogue'
local FileType = luanet.import_type('System.IO.File')

local Probe = {}

local function enabled(name)
  return _DIAG.DevMode == true and
    System.Environment.GetEnvironmentVariable(name) == '1'
end

local function format_map_key(key)
  local value = STRINGS.MapStrings[key]
  assert(type(value) == 'string' and value ~= '',
    'missing map story runtime resource ' .. tostring(key))
  return STRINGS:Format(value, 'A', 'B', 'C', 'D', 'E',
    'F', 'G', 'H', 'I', 'J')
end

function Probe.TextEnabled()
  return enabled('EOTA_STORY_ENGINE_PROBE')
end

function Probe.RenderEchohaven()
  if not Probe.TextEnabled() or EOTA.StoryEngineProbeStage ~= nil then
    return false
  end
  EOTA.StoryProbeRenderedCount = 0
  for _, key in ipairs(StoryDialogue.RESOURCE_KEYS) do
    StoryDialogue.RenderKey(key, 'A', 'B', 'C', 'D', 'E',
      'F', 'G', 'H', 'I', 'J')
  end
  local quest_count = EOTA.StoryProbeRenderedCount
  assert(quest_count == #StoryDialogue.RESOURCE_KEYS and quest_count == 213,
    'quest-global story runtime render count changed')

  for _, name in ipairs(PopulationDialogue.SERVICE_SPEAKERS) do
    for phase = 1, 4 do
      StoryDialogue.RenderText(format_map_key(
        'CampaignPhase_' .. name .. '_' .. tostring(phase)))
    end
  end
  assert(EOTA.StoryProbeRenderedCount == quest_count + 68,
    'Echohaven phase runtime render count changed')
  EOTA.StoryEngineProbeStage = 'post_office'
  GAME:EnterGroundMap('eota_post_office', 'entrance_south', true)
  return true
end

function Probe.RenderPostOffice()
  if not Probe.TextEnabled() or EOTA.StoryEngineProbeStage ~= 'post_office' then
    return false
  end
  for _, name in ipairs({ 'Pelipper_Clerk', 'Pelipper_Courier' }) do
    for phase = 1, 4 do
      StoryDialogue.RenderText(format_map_key(
        'CampaignPhase_' .. name .. '_' .. tostring(phase)))
    end
  end
  assert(EOTA.StoryProbeRenderedCount == 289,
    'complete bilingual story runtime render count changed')
  local language = string.lower(tostring(STRINGS:LocaleCode()))
  local marker = '[EOTA] story_engine_runtime_verified lang=' .. language ..
    ' quest=213 echohaven=68 pelipper=8 boxes=289 actual=true'
  local result_path = System.Environment.GetEnvironmentVariable(
    'EOTA_STORY_ENGINE_RESULT')
  assert(result_path ~= nil and result_path ~= '',
    'story engine runtime result path is required')
  FileType.WriteAllText(result_path, marker)
  PrintInfo(marker)
  EOTA.StoryEngineProbeStage = 'complete'
  return true
end

return Probe
