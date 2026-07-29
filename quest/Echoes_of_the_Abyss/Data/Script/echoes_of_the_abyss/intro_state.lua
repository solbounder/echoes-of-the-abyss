local IntroState = {}

IntroState.SCHEMA_VERSION = 2
IntroState.ARRIVAL_MOTION_SIGNATURE = table.concat({
  'Celebi@96,576',
  'Celebi@160,576>160,400>200,368>408,368>408,400>432,400',
  'PLAYER@160,576>160,400>200,368>408,368>408,400',
  'Timburr@360,336'
}, '|')

local PHASES = {
  awaiting_starter = true,
  awaiting_intro_choice = true,
  field_scene = true,
  city_arrival = true,
  team_registration = true,
  city_after_registration = true,
  skip_registration = true,
  skip_after_registration = true,
  complete = true
}

local TRANSITIONS = {
  awaiting_starter = { awaiting_intro_choice = true },
  awaiting_intro_choice = { field_scene = true, skip_registration = true },
  field_scene = { city_arrival = true },
  city_arrival = { team_registration = true },
  team_registration = { city_after_registration = true },
  city_after_registration = { complete = true },
  skip_registration = { skip_after_registration = true },
  skip_after_registration = { complete = true }
}

local function new_intro()
  return {
    SchemaVersion = IntroState.SCHEMA_VERSION,
    intro_seen = false,
    intro_skipped = false,
    scene_s0 = false,
    scene_s1b = false,
    celebi_stage = 1,
    arrival_motion_signature = '',
    flow_phase = 'awaiting_starter'
  }
end

local function legacy_intro()
  local story = SV.EOTA.Story
  local seen = story ~= nil and story.Seen or {}
  local stage = 1
  if seen.scene_s6 == true then
    stage = 3
  elseif seen.scene_s4 == true then
    stage = 2
  end
  return {
    SchemaVersion = IntroState.SCHEMA_VERSION,
    intro_seen = true,
    intro_skipped = false,
    scene_s0 = true,
    scene_s1b = seen.scene_s1 == true,
    celebi_stage = stage,
    arrival_motion_signature = '',
    flow_phase = 'complete'
  }
end

function IntroState.New()
  return new_intro()
end

local function migrate_v1(intro)
  local phase_map = {
    awaiting_starter = 'awaiting_starter',
    awaiting_intro_choice = 'awaiting_intro_choice',
    playing_s0 = 'field_scene',
    skip_anchors = 'skip_registration',
    complete = 'complete'
  }
  local phase = phase_map[intro.flow_phase]
  if phase == nil then return nil, 'unsupported intro v1 flow phase' end
  for _, key in ipairs({
    'intro_seen', 'intro_skipped', 'scene_s0', 'scene_s1b'
  }) do
    if type(intro[key]) ~= 'boolean' then
      return nil, 'intro v1 ' .. key .. ' must be boolean'
    end
  end
  if type(intro.celebi_stage) ~= 'number' or
      math.type(intro.celebi_stage) ~= 'integer' or
      intro.celebi_stage < 1 or intro.celebi_stage > 3 then
    return nil, 'invalid intro v1 celebi_stage'
  end
  return {
    SchemaVersion = IntroState.SCHEMA_VERSION,
    intro_seen = intro.intro_seen,
    intro_skipped = intro.intro_skipped,
    scene_s0 = intro.scene_s0,
    scene_s1b = intro.scene_s1b,
    celebi_stage = intro.celebi_stage,
    arrival_motion_signature = '',
    flow_phase = phase
  }
end

function IntroState.Validate(intro)
  if type(intro) ~= 'table' or
      intro.SchemaVersion ~= IntroState.SCHEMA_VERSION then
    return false, 'unsupported intro state schema'
  end
  for _, key in ipairs({
    'intro_seen', 'intro_skipped', 'scene_s0', 'scene_s1b'
  }) do
    if type(intro[key]) ~= 'boolean' then
      return false, key .. ' must be boolean'
    end
  end
  if type(intro.celebi_stage) ~= 'number' or
      math.type(intro.celebi_stage) ~= 'integer' or
      intro.celebi_stage < 1 or intro.celebi_stage > 3 then
    return false, 'celebi_stage must be 1, 2, or 3'
  end
  if type(intro.arrival_motion_signature) ~= 'string' or
      (intro.arrival_motion_signature ~= '' and
       intro.arrival_motion_signature ~= IntroState.ARRIVAL_MOTION_SIGNATURE) then
    return false, 'invalid arrival motion signature'
  end
  if PHASES[intro.flow_phase] ~= true then
    return false, 'unsupported intro flow phase ' .. tostring(intro.flow_phase)
  end
  if intro.scene_s0 ~= intro.intro_seen then
    return false, 'scene_s0 must mirror intro_seen'
  end
  if intro.intro_seen and intro.flow_phase ~= 'complete' then
    return false, 'completed intro must use the complete flow phase'
  end
  if intro.intro_skipped and intro.flow_phase ~= 'skip_registration' and
      intro.flow_phase ~= 'skip_after_registration' and
      intro.flow_phase ~= 'complete' then
    return false, 'intro_skipped is invalid before the skip checkpoint'
  end
  for key in pairs(intro) do
    if key ~= 'SchemaVersion' and key ~= 'intro_seen' and
        key ~= 'intro_skipped' and key ~= 'scene_s0' and
        key ~= 'scene_s1b' and key ~= 'celebi_stage' and
        key ~= 'arrival_motion_signature' and
        key ~= 'flow_phase' then
      return false, 'unknown intro state field ' .. tostring(key)
    end
  end
  return true
end

function IntroState.Ensure(existing_eota_state)
  SV = SV or {}
  SV.EOTA = SV.EOTA or {}
  local changed = false
  if SV.EOTA.Intro == nil then
    SV.EOTA.Intro = existing_eota_state and legacy_intro() or new_intro()
    changed = true
  end
  local intro = SV.EOTA.Intro
  if type(intro) == 'table' and intro.SchemaVersion == 1 then
    local migrated, migration_err = migrate_v1(intro)
    if migrated == nil then return false, migration_err, changed end
    SV.EOTA.Intro = migrated
    intro = migrated
    changed = true
  end
  if type(intro) == 'table' and intro.SchemaVersion == 2 and
      intro.arrival_motion_signature == nil then
    intro.arrival_motion_signature = ''
    changed = true
  end
  local initial_ok, initial_err = IntroState.Validate(intro)
  if not initial_ok then return false, initial_err, changed end
  local story_seen = SV.EOTA.Story ~= nil and SV.EOTA.Story.Seen or {}
  local minimum_stage = story_seen.scene_s6 == true and 3 or
    (story_seen.scene_s4 == true and 2 or 1)
  if story_seen.scene_s1 == true and not intro.scene_s1b then
    intro.scene_s1b = true
    changed = true
  elseif intro.scene_s1b and story_seen.scene_s1 == false then
    story_seen.scene_s1 = true
    changed = true
  end
  if intro.celebi_stage < minimum_stage then
    intro.celebi_stage = minimum_stage
    changed = true
  end
  if intro.intro_seen and SV.EOTA.Meta.IntroCompleted ~= true then
    SV.EOTA.Meta.IntroCompleted = true
    changed = true
  end
  local ok, err = IntroState.Validate(intro)
  if not ok then return false, err, changed end
  return true, nil, changed
end

function IntroState.Get()
  local ok, err = IntroState.Ensure(false)
  assert(ok, err)
  return SV.EOTA.Intro
end

function IntroState.AfterStarter()
  local intro = IntroState.Get()
  if intro.flow_phase == 'awaiting_starter' then
    intro.flow_phase = 'awaiting_intro_choice'
    return true
  end
  return false
end

function IntroState.Transition(expected, next_phase)
  local intro = IntroState.Get()
  assert(intro.flow_phase == expected,
    'intro phase must be ' .. tostring(expected) .. ', got ' ..
      tostring(intro.flow_phase))
  assert(TRANSITIONS[expected] ~= nil and
    TRANSITIONS[expected][next_phase] == true,
    'invalid intro phase transition ' .. tostring(expected) .. ' to ' ..
      tostring(next_phase))
  intro.flow_phase = next_phase
  local ok, err = IntroState.Validate(intro)
  assert(ok, err)
  return true
end

function IntroState.RecordArrivalMotion(signature)
  local intro = IntroState.Get()
  assert(intro.flow_phase == 'city_arrival',
    'arrival motion can only be recorded during city arrival')
  assert(signature == IntroState.ARRIVAL_MOTION_SIGNATURE,
    'arrival motion signature does not match the verified route')
  intro.arrival_motion_signature = signature
  local ok, err = IntroState.Validate(intro)
  assert(ok, err)
  return true
end

function IntroState.Choose(mode)
  assert(mode == 'watch' or mode == 'skip', 'invalid intro mode')
  local intro = IntroState.Get()
  assert(intro.flow_phase == 'awaiting_intro_choice',
    'intro mode can only be chosen after starter selection')
  intro.intro_skipped = mode == 'skip'
  intro.flow_phase = mode == 'skip' and 'skip_registration' or 'field_scene'
  local ok, err = IntroState.Validate(intro)
  assert(ok, err)
  return true
end

function IntroState.Complete()
  local intro = IntroState.Get()
  assert(intro.flow_phase == 'city_after_registration' or
    intro.flow_phase == 'skip_after_registration',
    'intro completion requires a finished registration path')
  intro.intro_seen = true
  intro.scene_s0 = true
  intro.flow_phase = 'complete'
  local ok, err = IntroState.Validate(intro)
  assert(ok, err)
  return true
end

function IntroState.MarkS1b()
  local intro = IntroState.Get()
  if intro.scene_s1b then return false end
  intro.scene_s1b = true
  return true
end

function IntroState.SetCelebiStage(stage)
  local intro = IntroState.Get()
  assert(type(stage) == 'number' and math.type(stage) == 'integer' and
    stage >= 1 and stage <= 3, 'invalid Celebi stage')
  if stage <= intro.celebi_stage then return false end
  intro.celebi_stage = stage
  return true
end

function IntroState.Snapshot()
  local intro = IntroState.Get()
  return {
    SchemaVersion = intro.SchemaVersion,
    intro_seen = intro.intro_seen,
    intro_skipped = intro.intro_skipped,
    scene_s0 = intro.scene_s0,
    scene_s1b = intro.scene_s1b,
    celebi_stage = intro.celebi_stage,
    arrival_motion_signature = intro.arrival_motion_signature,
    flow_phase = intro.flow_phase
  }
end

return IntroState
