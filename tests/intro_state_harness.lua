local backups = {}
package.loaded['echoes_of_the_abyss.recovery'] = {
  BackupMainSave = function(reason)
    backups[#backups + 1] = reason
    return true
  end
}

PrintInfo = function() end
EOTA = {}
_DATA = nil
SV = {}

local State = require 'echoes_of_the_abyss.state'
local StoryState = require 'echoes_of_the_abyss.story_state'
local IntroState = require 'echoes_of_the_abyss.intro_state'
local cases = 0

local ensure_ok, ensure_err = State.Ensure()
assert(ensure_ok == true, tostring(ensure_err))
local fresh = IntroState.Snapshot()
assert(fresh.SchemaVersion == 2 and not fresh.intro_seen and
  not fresh.intro_skipped and not fresh.scene_s0 and not fresh.scene_s1b and
  fresh.celebi_stage == 1 and fresh.flow_phase == 'awaiting_starter' and
  fresh.arrival_motion_signature == '' and
  SV.EOTA.Meta.StarterSelectionCompleted == false)
cases = cases + 1

SV.EOTA.Meta.StarterSelectionCompleted = true
assert(IntroState.AfterStarter() and fresh.flow_phase == 'awaiting_starter')
assert(IntroState.Get().flow_phase == 'awaiting_intro_choice')
assert(IntroState.Choose('watch'))
assert(IntroState.Get().flow_phase == 'field_scene' and
  not IntroState.Get().intro_skipped)
IntroState.Transition('field_scene', 'city_arrival')
assert(IntroState.RecordArrivalMotion(IntroState.ARRIVAL_MOTION_SIGNATURE))
IntroState.Transition('city_arrival', 'team_registration')
IntroState.Transition('team_registration', 'city_after_registration')
assert(IntroState.Complete())
assert(IntroState.Get().intro_seen and IntroState.Get().scene_s0 and
  IntroState.Get().flow_phase == 'complete')
cases = cases + 1

SV.EOTA.Intro = IntroState.New()
SV.EOTA.Meta.StarterSelectionCompleted = true
IntroState.AfterStarter()
IntroState.Choose('skip')
assert(IntroState.Get().intro_skipped and
  IntroState.Get().flow_phase == 'skip_registration')
IntroState.Transition('skip_registration', 'skip_after_registration')
IntroState.Complete()
assert(IntroState.Get().intro_seen and IntroState.Get().intro_skipped)
cases = cases + 1

local invalid = IntroState.New()
invalid.scene_s0 = true
assert(IntroState.Validate(invalid) == false)
invalid = IntroState.New()
invalid.extra = true
assert(IntroState.Validate(invalid) == false)
invalid = IntroState.New()
invalid.SchemaVersion = 3
assert(IntroState.Validate(invalid) == false)
invalid = IntroState.New()
invalid.arrival_motion_signature = 'unverified'
assert(IntroState.Validate(invalid) == false)
cases = cases + 1

for old_phase, new_phase in pairs({
  awaiting_starter = 'awaiting_starter',
  awaiting_intro_choice = 'awaiting_intro_choice',
  playing_s0 = 'field_scene',
  skip_anchors = 'skip_registration',
  complete = 'complete'
}) do
  local complete = old_phase == 'complete'
  SV.EOTA.Intro = {
    SchemaVersion = 1,
    intro_seen = complete,
    intro_skipped = old_phase == 'skip_anchors',
    scene_s0 = complete,
    scene_s1b = false,
    celebi_stage = 1,
    flow_phase = old_phase
  }
  backups = {}
  ensure_ok, ensure_err = State.Ensure()
  assert(ensure_ok == true, tostring(ensure_err))
  assert(SV.EOTA.Intro.SchemaVersion == 2 and
    SV.EOTA.Intro.flow_phase == new_phase and
    SV.EOTA.Intro.arrival_motion_signature == '' and
    backups[#backups] == 'migrate_intro_v2')
end
cases = cases + 1

local migrated_ok, legacy_meta = State.MigrateMeta(nil)
assert(migrated_ok and legacy_meta.SchemaVersion == 11)
legacy_meta.IntroCompleted = true
legacy_meta.StarterSelectionCompleted = true
legacy_meta.TotalVictories = 7
SV = { EOTA = { Meta = legacy_meta, Story = StoryState.New() } }
SV.EOTA.Story.Seen.scene_s1 = true
SV.EOTA.Story.Seen.scene_s4 = true
EOTA.StateMigrationNeedsSave = nil
backups = {}
ensure_ok, ensure_err = State.Ensure()
assert(ensure_ok == true, tostring(ensure_err))
local migrated = IntroState.Snapshot()
assert(migrated.intro_seen and migrated.scene_s0 and migrated.scene_s1b and
  not migrated.intro_skipped and migrated.celebi_stage == 2 and
  migrated.arrival_motion_signature == '' and
  migrated.flow_phase == 'complete' and
  SV.EOTA.Meta.StarterSelectionCompleted == true and
  SV.EOTA.Meta.TotalVictories == 7 and
  EOTA.StateMigrationNeedsSave == true and
  backups[#backups] == 'migrate_intro_v1')
cases = cases + 1

SV.EOTA.Intro.scene_s1b = false
assert(IntroState.Ensure(true) == true and SV.EOTA.Intro.scene_s1b)
SV.EOTA.Story.Seen.scene_s1 = false
assert(IntroState.Ensure(true) == true and SV.EOTA.Story.Seen.scene_s1)
cases = cases + 1

assert(IntroState.SetCelebiStage(3) and not IntroState.SetCelebiStage(2) and
  IntroState.Get().celebi_stage == 3)
cases = cases + 1

_DATA = { Save = { GetDungeonUnlock = function() return 'None' end } }
local exported = require('echoes_of_the_abyss.export').State()
for _, fragment in ipairs({
  '"intro":{"schemaVersion":2', '"introSeen":true',
  '"introSkipped":false', '"sceneS0":true', '"sceneS1b":true',
  '"celebiStage":3', '"arrivalMotionSignature":',
  '"flowPhase":"complete"'
}) do
  assert(string.find(exported, fragment, 1, true),
    'export omitted ' .. fragment)
end
cases = cases + 1

local saved_eota = SV.EOTA
State.ResetMeta()
assert(SV.EOTA.Intro.SchemaVersion == 2 and
  SV.EOTA.Intro.flow_phase == 'awaiting_starter' and
  SV.EOTA.Meta.SchemaVersion == 11 and SV.EOTA.Story.SchemaVersion == 1)
SV.EOTA = saved_eota
cases = cases + 1

local future = { SchemaVersion = 3, Sentinel = 'preserve' }
SV.EOTA.Intro = future
local ok, err = State.Ensure()
assert(not ok and string.find(err, 'unsupported intro state schema', 1, true) and
  SV.EOTA.Intro == future and future.Sentinel == 'preserve')
cases = cases + 1

EOTA_MODULE_HARNESS_RESULT_JSON = '{' ..
  '"kind":"intro-state-v2","schemaVersion":2,' ..
  '"cases":' .. tostring(cases) .. ',"passed":true,' ..
  '"legacyPreserved":true,"futurePreserved":true}'
