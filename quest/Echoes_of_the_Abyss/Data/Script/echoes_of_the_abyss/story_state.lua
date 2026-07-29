local StoryState = {}
local IntroState = require 'echoes_of_the_abyss.intro_state'

StoryState.SCHEMA_VERSION = 1

-- Serializer-facing order. These are the complete Phase-A chapter IDs;
-- never extend this list without a Story schema migration.
StoryState.SEEN_IDS = {
  'scene_s1', 'outline_o2', 'scene_s2',
  'outline_o4', 'outline_o5', 'outline_o6', 'scene_s3',
  'outline_o8', 'outline_o9', 'outline_o10', 'outline_o11',
  'outline_o12', 'scene_s4', 'scene_s5', 'scene_s6'
}

local EXPECTED_IDS = {}
for index = 1, #StoryState.SEEN_IDS do
  EXPECTED_IDS[StoryState.SEEN_IDS[index]] = true
end

local PHASE_DUNGEONS = {
  'eota_flyaway_cliffs',
  'eota_snowbound_path',
  'eota_relic_tower',
  'eota_guildmaster_trail'
}

local function new_story()
  local seen = {}
  for index = 1, #StoryState.SEEN_IDS do
    seen[StoryState.SEEN_IDS[index]] = false
  end
  return { SchemaVersion = StoryState.SCHEMA_VERSION, Seen = seen }
end

local function copy_seen(seen)
  local result = {}
  for index = 1, #StoryState.SEEN_IDS do
    local id = StoryState.SEEN_IDS[index]
    result[id] = seen[id]
  end
  return result
end

local function valid_id(id)
  return type(id) == 'string' and EXPECTED_IDS[id] == true
end

function StoryState.New()
  return new_story()
end

function StoryState.Validate(story)
  if type(story) ~= 'table' then
    return false, 'story envelope must be a table'
  end
  if story.SchemaVersion ~= StoryState.SCHEMA_VERSION then
    return false, 'unsupported story schema ' .. tostring(story.SchemaVersion)
  end
  if type(story.Seen) ~= 'table' then
    return false, 'story Seen envelope must be a table'
  end
  local count = 0
  for id, value in pairs(story.Seen) do
    if not valid_id(id) then
      return false, 'unknown story chapter ' .. tostring(id)
    end
    if type(value) ~= 'boolean' then
      return false, 'story chapter flag must be boolean: ' .. tostring(id)
    end
    count = count + 1
  end
  if count ~= #StoryState.SEEN_IDS then
    return false, 'story Seen envelope must contain exactly 15 chapter flags'
  end
  for index = 1, #StoryState.SEEN_IDS do
    local id = StoryState.SEEN_IDS[index]
    if type(story.Seen[id]) ~= 'boolean' then
      return false, 'missing story chapter flag ' .. id
    end
  end
  for key in pairs(story) do
    if key ~= 'SchemaVersion' and key ~= 'Seen' then
      return false, 'unknown story envelope field ' .. tostring(key)
    end
  end
  return true
end

function StoryState.Ensure()
  SV = SV or {}
  SV.EOTA = SV.EOTA or {}
  if SV.EOTA.Story == nil then
    SV.EOTA.Story = new_story()
    return true, nil, true
  end
  local ok, err = StoryState.Validate(SV.EOTA.Story)
  if not ok then return false, err, false end
  return true, nil, false
end

function StoryState.IsSeen(id)
  assert(valid_id(id), 'unknown story chapter ' .. tostring(id))
  local ok, err = StoryState.Ensure()
  assert(ok, err)
  return SV.EOTA.Story.Seen[id] == true
end

function StoryState.MarkSeen(id)
  assert(valid_id(id), 'unknown story chapter ' .. tostring(id))
  local ok, err = StoryState.Ensure()
  assert(ok, err)
  if SV.EOTA.Story.Seen[id] then return false end
  SV.EOTA.Story.Seen[id] = true
  local valid, validation_err = StoryState.Validate(SV.EOTA.Story)
  assert(valid, validation_err)
  return true
end

function StoryState.CelebiStage()
  return IntroState.Get().celebi_stage
end

function StoryState.CampaignPhase()
  local ok, err = StoryState.Ensure()
  assert(ok, err)
  local rewarded = SV.EOTA.Meta and SV.EOTA.Meta.RewardedDungeons or {}
  local completed = {}
  for index = 1, #rewarded do completed[rewarded[index]] = true end
  local phase = 0
  for index = 1, #PHASE_DUNGEONS do
    if completed[PHASE_DUNGEONS[index]] then phase = index end
  end
  return phase
end

function StoryState.Snapshot()
  local ok, err = StoryState.Ensure()
  assert(ok, err)
  return {
    SchemaVersion = StoryState.SCHEMA_VERSION,
    Seen = copy_seen(SV.EOTA.Story.Seen),
    CelebiStage = StoryState.CelebiStage(),
    CampaignPhase = StoryState.CampaignPhase()
  }
end

return StoryState
