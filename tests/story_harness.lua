PrintInfo = function() end
EOTA = {}
SV = { EOTA = {
  Meta = { RewardedDungeons = {} },
  Intro = { SchemaVersion = 1, intro_seen = true, intro_skipped = false,
    scene_s0 = true, scene_s1b = false, celebi_stage = 1,
    flow_phase = 'complete' }
} }

local StoryState = require 'echoes_of_the_abyss.story_state'
local Registry = require 'echoes_of_the_abyss.story_registry'

local cases = 0
local ok, err, changed = StoryState.Ensure()
assert(ok and err == nil and changed == true)
assert(SV.EOTA.Story.SchemaVersion == 1 and #StoryState.SEEN_IDS == 15)
local flag_count = 0
for _, value in pairs(SV.EOTA.Story.Seen) do
  assert(value == false)
  flag_count = flag_count + 1
end
assert(flag_count == 15)
cases = cases + 1

ok, err, changed = StoryState.Ensure()
assert(ok and err == nil and changed == false)
assert(StoryState.Validate(SV.EOTA.Story) == true)
cases = cases + 1

local newer = StoryState.New()
newer.SchemaVersion = 2
ok, err = StoryState.Validate(newer)
assert(ok == false and string.find(err, 'unsupported story schema', 1, true))
SV.EOTA.Story = newer
ok, err = StoryState.Ensure()
assert(ok == false and SV.EOTA.Story.SchemaVersion == 2,
  'unknown newer Story schema was mutated')
SV.EOTA.Story = StoryState.New()
cases = cases + 1

local IntroState = require 'echoes_of_the_abyss.intro_state'
assert(StoryState.CelebiStage() == 1)
assert(IntroState.SetCelebiStage(2) and StoryState.CelebiStage() == 2)
assert(IntroState.SetCelebiStage(3) and StoryState.CelebiStage() == 3)
cases = cases + 1

SV.EOTA.Meta.RewardedDungeons = {}
assert(StoryState.CampaignPhase() == 0)
for index, id in ipairs({
  'eota_flyaway_cliffs', 'eota_snowbound_path',
  'eota_relic_tower', 'eota_guildmaster_trail'
}) do
  SV.EOTA.Meta.RewardedDungeons[#SV.EOTA.Meta.RewardedDungeons + 1] = id
  assert(StoryState.CampaignPhase() == index)
end
cases = cases + 1

assert(#Registry.Entries == 0 and Registry.Validate() == true)
SV.EOTA.Intro.celebi_stage = 1
require 'echoes_of_the_abyss.story_scenes'
SV.EOTA.Meta.RewardedDungeons = {}
SV.EOTA.Meta.RewardedDungeons[#SV.EOTA.Meta.RewardedDungeons + 1] =
  'eota_bramble_woods'
SV.EOTA.Meta.RewardedDungeons[#SV.EOTA.Meta.RewardedDungeons + 1] =
  'eota_faultline_ridge'
assert(#Registry.Entries == 13 and Registry.Find('scene_s1') ~= nil and
  Registry.Find('scene_s3') ~= nil)
assert(Registry.Select('hub', { Source = 'Dusknoir' }).Id == 'scene_s1')
SV.EOTA.Intro.scene_s1b = true
SV.EOTA.Story.Seen.scene_s1 = true
assert(Registry.Select('hub', { Source = 'GameLoad' }) == nil,
  'obsolete O2 and S2 must not trigger after S0')
cases = cases + 1

local function register(id, priority, eligible)
  Registry.Register({
    Id = id, Kind = 'hub', Priority = priority, Replayable = false,
    Eligible = function(context) return eligible and context.Source == 'test' end,
    Run = function() end
  })
end
register('low', 1, true)
register('high-ineligible', 20, false)
register('high', 10, true)
assert(Registry.Select('hub', { Source = 'test' }).Id == 'high')
assert(Registry.Select('hub', { Source = 'other' }) == nil)
cases = cases + 1

local snapshot = StoryState.Snapshot()
snapshot.Seen.scene_s1 = false
assert(SV.EOTA.Story.Seen.scene_s1 == true,
  'story Snapshot leaked mutable state')
cases = cases + 1

-- Service phase lines are derived only from RewardedDungeons and never add
-- per-NPC Story state.  Phase zero is silent; phases one through four render.
local phase_boxes = 0
STRINGS = {
  MapStrings = {},
  Format = function(_, value) return value end
}
for phase = 1, 4 do
  STRINGS.MapStrings['CampaignPhase_Xatu_' .. tostring(phase)] =
    'phase-' .. tostring(phase)
end
CH = function(name)
  if name == 'Xatu' then return { Name = name } end
end
GROUND = { CharTurnToChar = function() end }
UI = {
  SetSpeaker = function() end,
  WaitShowDialogue = function() phase_boxes = phase_boxes + 1 end
}
local PopulationDialogue = require 'echoes_of_the_abyss.population_dialogue'
SV.EOTA.Meta.RewardedDungeons = {}
assert(PopulationDialogue.ShowServicePhase('Xatu', {}) == false and
  phase_boxes == 0)
local before_seen = StoryState.Snapshot().Seen
for _, dungeon_id in ipairs({
  'eota_flyaway_cliffs', 'eota_snowbound_path',
  'eota_relic_tower', 'eota_guildmaster_trail'
}) do
  SV.EOTA.Meta.RewardedDungeons[#SV.EOTA.Meta.RewardedDungeons + 1] = dungeon_id
  assert(PopulationDialogue.ShowServicePhase('Xatu', {}) == true)
end
assert(phase_boxes == 4)
for id, value in pairs(before_seen) do
  assert(StoryState.Snapshot().Seen[id] == value)
end
assert(not pcall(function()
  PopulationDialogue.ShowServicePhase('Celebi', {})
end))
cases = cases + 1

EOTA_MODULE_HARNESS_RESULT_JSON = '{' ..
  '"schemaVersion":1,"kind":"story-core-v1",' ..
  '"passed":true,"cases":' .. tostring(cases) .. ',' ..
  '"seenIds":15,"registryInitiallyEmpty":true}'
