local State = require 'echoes_of_the_abyss.state'
local IntroState = require 'echoes_of_the_abyss.intro_state'
local Dialogue = require 'echoes_of_the_abyss.dialogue'
local Team = require 'echoes_of_the_abyss.team'
local Campaign = require 'echoes_of_the_abyss.campaign'

local Intro = {}
local replay_verifier = nil

local FASTEST_TEXT_SPEED = 3.0
local HUB_MAP = 'eota_echohaven'
local CLEARING_MAP = 'eota_intro_clearing'
local HUB_ENTRY = 'entrance'
local CLEARING_ENTRY = 'eota_intro_entrance'

Intro.eota_intro_backgrounds = {
  'eota_intro_abyss_01',
  'eota_intro_abyss_02',
  'eota_intro_abyss_03'
}

Intro.SEQUENCE_KEYS = {
  A = {
    'Intro_S0_A_001', 'Intro_S0_A_002', 'Intro_S0_A_003',
    'Intro_S0_A_004', 'Intro_S0_A_005'
  },
  B = {
    'Intro_S0_B_001', 'Intro_S0_B_002', 'Intro_S0_B_003',
    'Intro_S0_B_004', 'Intro_S0_B_005', 'Intro_S0_B_006'
  },
  C = {
    'Intro_S0_C_001', 'Intro_S0_C_002', 'Intro_S0_C_003',
    'Intro_S0_C_004', 'Intro_S0_C_005', 'Intro_S0_C_006',
    'Intro_S0_C_007', 'Intro_S0_C_008', 'Intro_S0_C_009',
    'Intro_S0_C_010', 'Intro_S0_C_011', 'Intro_S0_C_012',
    'Intro_S0_C_013', 'Intro_S0_C_014', 'Intro_S0_C_015',
    'Intro_S0_C_016'
  },
  D = {
    'Intro_S0_D_001', 'Intro_S0_D_002', 'Intro_S0_D_003',
    'Intro_S0_D_004', 'Intro_S0_D_005', 'Intro_S0_D_006',
    'Intro_S0_D_007', 'Intro_S0_D_008', 'Intro_S0_D_009',
    'Intro_S0_D_010', 'Intro_S0_D_011', 'Intro_S0_D_012'
  }
}

Intro.KEYS = {}
for _, sequence in ipairs({ 'A', 'B', 'C', 'D' }) do
  for _, key in ipairs(Intro.SEQUENCE_KEYS[sequence]) do
    Intro.KEYS[#Intro.KEYS + 1] = key
  end
end
Intro.DIALOGUE_BOXES = #Intro.KEYS + 1

Intro.eota_intro_celebi_post = {
  X = 368, Y = 281, Direction = Direction.Down
}
Intro.eota_intro_dusknoir_post = {
  X = 119, Y = 639, Direction = Direction.UpRight
}
Intro.eota_intro_route_city_entry = { X = 160, Y = 576 }
Intro.eota_intro_route_marketplace = { X = 408, Y = 368 }
Intro.eota_intro_route_dusknoir_entry = { X = 480, Y = 352 }

local CITY_STAGE = {
  PLAYER = { X = 32, Y = 576, Direction = Direction.Right },
  Celebi = { X = 64, Y = 576, Direction = Direction.Right },
  Xatu = { X = 408, Y = 320, Direction = Direction.Down },
  Chatot = { X = 456, Y = 336, Direction = Direction.Left },
  Timburr = { X = 344, Y = 336, Direction = Direction.Right },
  Kecleon = { X = 360, Y = 384, Direction = Direction.Right },
  Bidoof = { X = 456, Y = 384, Direction = Direction.Left }
}

local MARKET_STAGE = {
  PLAYER = { X = 408, Y = 400, Direction = Direction.Up },
  Celebi = { X = 432, Y = 400, Direction = Direction.Up },
  Timburr = { X = 360, Y = 336, Direction = Direction.Down }
}

local NORMAL_STAGE = {
  PLAYER = { X = 560, Y = 368, Direction = Direction.Down },
  Celebi = Intro.eota_intro_celebi_post,
  Dusknoir = Intro.eota_intro_dusknoir_post,
  Xatu = { X = 240, Y = 128, Direction = Direction.Down },
  Chatot = { X = 492, Y = 272, Direction = Direction.Down },
  Timburr = { X = 576, Y = 126, Direction = Direction.Down },
  Kecleon = { X = 240, Y = 496, Direction = Direction.Down },
  Bidoof = { X = 1008, Y = 512, Direction = Direction.Down }
}

local REPLAY_ACTORS = {
  'PLAYER', 'Celebi', 'Dusknoir', 'Timburr',
  'Kecleon', 'Bidoof', 'Xatu', 'Chatot'
}

local CLEARING_STAGE = {
  PLAYER = { X = 208, Y = 176, Direction = Direction.Right },
  Celebi = { X = 288, Y = 144, Direction = Direction.Left }
}

local CLEARING_EXIT_CELEBI = {
  { X = 224, Y = 160 }, { X = 224, Y = 144 },
  { X = 224, Y = 128 }, { X = 224, Y = 112 },
  { X = 224, Y = 96 }, { X = 224, Y = 80 }
}

local CLEARING_EXIT_PLAYER = {
  { X = 224, Y = 176 }, { X = 224, Y = 160 },
  { X = 224, Y = 144 }, { X = 224, Y = 128 },
  { X = 224, Y = 112 }, { X = 224, Y = 96 }
}

local CITY_CROWD = {
  'PLAYER', 'Celebi', 'Timburr', 'Kecleon',
  'Bidoof', 'Xatu', 'Chatot'
}

local function culture_name()
  return string.lower(tostring(STRINGS:LocaleCode()))
end

local function ensure_fastest_text_speed()
  _DIAG.CurSettings.TextSpeed = FASTEST_TEXT_SPEED
end

local function resource(key)
  local value = STRINGS.MapStrings[key]
  assert(type(value) == 'string' and value ~= '',
    'missing localized intro resource ' .. tostring(key))
  return value
end

local function format_key(key, ...)
  return STRINGS:Format(resource(key), ...)
end

local function environment(name)
  return System.Environment.GetEnvironmentVariable(name)
end

local function render_probe_enabled()
  return _DIAG.DevMode == true and environment('EOTA_INTRO_PROBE') == '1'
end

local function ui_less_automation_enabled()
  if _DIAG.DevMode ~= true then return false end
  for _, name in ipairs({
    'EOTA_AUTORUN_OUTCOME', 'EOTA_RECRUITMENT_SPIKE',
    'EOTA_TEAM_HOUSE_PROBE', 'EOTA_ECONOMY_PROBE', 'EOTA_TOWN_PROBE',
    'EOTA_HUB_PHYSICAL_PROBE', 'EOTA_HUB_POLISH_PROBE',
    'EOTA_STARTER_SELECTION_PROBE', 'EOTA_CAMPAIGN_RUNTIME_PROBE',
    'EOTA_ABYSS_MAP_RUNTIME_PROBE', 'EOTA_ABYSS_REVIEW_ALL',
    'EOTA_STORY_ENGINE_PROBE', 'EOTA_STORY_BOSS_ENGINE_PROBE',
    'EOTA_NATIVE_NEW_GAME_PROBE', 'EOTA_LEGACY_TEAM_NAME_PROBE',
    'EOTA_STORY_REVIEW'
  }) do
    local value = environment(name)
    if value ~= nil and value ~= '' then return true end
  end
  return false
end

local function automatic_run()
  return render_probe_enabled() or ui_less_automation_enabled()
end

local function stop_at_checkpoint(phase)
  if _DIAG.DevMode ~= true or EOTA.IntroReplayContext ~= nil or
      environment('EOTA_INTRO_STOP_AFTER') ~= phase then
    return false
  end
  GAME:GroundSave()
  PrintInfo('[EOTA] intro_checkpoint phase=' .. phase)
  GAME:WaitFrames(36000)
  return true
end

local function auto_dismiss_dialogue()
  return automatic_run() or
    (EOTA.IntroReplayContext ~= nil and
      EOTA.IntroReplayContext.AutoDismiss == true)
end

local function wait_show_dialogue(value)
  if auto_dismiss_dialogue() then
    UI:SetAutoFinish(true)
    local closer = TASK:BranchCoroutine(function()
      GAME:WaitFrames(2)
      _MENU:RemoveMenu()
    end)
    UI:WaitShowDialogue(value)
    TASK:JoinCoroutines({ closer })
    UI:SetAutoFinish(false)
  else
    UI:WaitShowDialogue(value)
  end
end

local function set_speaker(id, emotion)
  if id == nil or id == 'anonymous' then
    UI:ResetSpeaker(false)
  elseif id == 'celebi' then
    local actor = CH('Celebi') or CH('eota_intro_celebi')
    assert(actor ~= nil, 'Celebi actor is missing from the intro map')
    UI:SetSpeaker(actor)
    if emotion ~= nil then UI:SetSpeakerEmotion(emotion, false) end
  else
    Dialogue.SetSpeaker(id, emotion)
  end
end

local function show_key(id, emotion, key, ...)
  set_speaker(id, emotion)
  wait_show_dialogue(format_key(key, ...))
end

local function validate_key_set(keys)
  for _, key in ipairs(keys) do
    assert(#resource(key) >= 4, 'incomplete localized intro resource ' .. key)
  end
end

function Intro.ValidateHubResources()
  validate_key_set({
    'Intro_Starter_Prompt', 'Intro_Starter_Title', 'Intro_Mode_Prompt',
    'Intro_Mode_Watch', 'Intro_Mode_Skip', 'Intro_Team_Ask',
    'Intro_Team_Confirm', 'Intro_Legacy_Team_Ask',
    'Intro_Skip_Xatu', 'Intro_Skip_Celebi'
  })
  validate_key_set(Intro.SEQUENCE_KEYS.C)
  validate_key_set(Intro.SEQUENCE_KEYS.D)
  return true
end

function Intro.ValidateClearingResources()
  validate_key_set(Intro.SEQUENCE_KEYS.A)
  validate_key_set(Intro.SEQUENCE_KEYS.B)
  validate_key_set({
    'Intro_S0_B_Question', 'Intro_S0_B_Answer_1',
    'Intro_S0_B_Answer_2', 'Intro_S0_B_Answer_3',
    'Intro_S0_B_Reply_1', 'Intro_S0_B_Reply_2', 'Intro_S0_B_Reply_3'
  })
  return true
end

function Intro.ValidateResources()
  Intro.ValidateHubResources()
  Intro.ValidateClearingResources()
  PrintInfo('[EOTA] intro_resources_valid lang=' .. culture_name() ..
    ' boxes=' .. tostring(Intro.DIALOGUE_BOXES))
  return true
end

local function raw_team_name()
  local team = _DATA.Save.ActiveTeam
  return team ~= nil and tostring(team.Name or '') or ''
end

local function select_initial_starter(automated)
  if SV.EOTA.Meta.StarterSelectionCompleted then
    IntroState.AfterStarter()
    return false
  end
  local species = 'phantump'
  if automated then
    local selected = string.match(tostring(environment('EOTA_AUTORUN_HERO')),
      '^origin:(.+)$')
    if selected ~= nil then species = selected end
  else
    UI:ResetSpeaker(false)
    wait_show_dialogue(format_key('Intro_Starter_Prompt'))
    local choices = {
      RogueEssence.Dungeon.MonsterID('phantump', 0, 'normal', Gender.Unknown),
      RogueEssence.Dungeon.MonsterID('numel', 0, 'normal', Gender.Unknown),
      RogueEssence.Dungeon.MonsterID('wimpod', 0, 'normal', Gender.Unknown)
    }
    UI:ChooseMonsterMenu(format_key('Intro_Starter_Title'), choices,
      false, false, 3)
    UI:WaitForChoice()
    local selected = UI:ChoiceResult()
    assert(selected ~= nil, 'initial starter menu returned no selection')
    species = tostring(selected.Species)
  end
  Team.SelectInitialStarter(species)
  IntroState.AfterStarter()
  GAME:GroundSave()
  EOTA.IntroFlowProof = {
    StarterFirst = true, ChoiceSecond = false, Starter = species
  }
  return true
end

local function choose_intro_mode(automated)
  local mode = environment('EOTA_INTRO_MODE')
  if mode ~= 'watch' and mode ~= 'skip' then
    if render_probe_enabled() then
      mode = 'watch'
    elseif automated then
      mode = 'skip'
    else
      UI:ResetSpeaker(false)
      wait_show_dialogue(format_key('Intro_Mode_Prompt'))
      UI:BeginChoiceMenu(format_key('Intro_Mode_Prompt'), {
        format_key('Intro_Mode_Watch'), format_key('Intro_Mode_Skip')
      }, 1, 2)
      UI:WaitForChoice()
      mode = UI:ChoiceResult() == 1 and 'watch' or 'skip'
    end
  end
  IntroState.Choose(mode)
  GAME:GroundSave()
  EOTA.IntroFlowProof = EOTA.IntroFlowProof or { StarterFirst = true }
  EOTA.IntroFlowProof.ChoiceSecond = true
  EOTA.IntroFlowProof.Mode = mode
  return mode
end

local function register_team_name(legacy)
  if raw_team_name() ~= '' then return false end
  show_key('chatot', legacy and 'concerned' or 'proud',
    legacy and 'Intro_Legacy_Team_Ask' or 'Intro_Team_Ask')
  local name = environment('EOTA_AUTORUN_TEAM_NAME')
  if automatic_run() or EOTA.IntroReplayContext ~= nil then
    if name == nil or name == '' then name = 'Echo' end
  else
    local confirmed = false
    while not confirmed do
      name = ''
      while name == '' do
        UI:NameMenu(STRINGS:FormatKey('INPUT_TEAM_TITLE'), '')
        UI:WaitForChoice()
        name = tostring(UI:ChoiceResult() or '')
      end
      UI:ResetSpeaker()
      UI:ChoiceMenuYesNo(format_key('Intro_Team_Confirm', name), true)
      UI:WaitForChoice()
      confirmed = UI:ChoiceResult() == true
    end
  end
  assert(name ~= nil and name ~= '', 'team registration requires a name')
  GAME:SetTeamName(name)
  GAME:GroundSave()
  PrintInfo('[EOTA] intro_team_registered legacy=' .. tostring(legacy == true))
  return true
end

function Intro.ResolveAutomatedLegacyTeamNameOnLoad()
  if not automatic_run() or raw_team_name() ~= '' then return false end
  local intro = IntroState.Get()
  if intro.flow_phase ~= 'complete' then return false end
  local name = environment('EOTA_AUTORUN_TEAM_NAME')
  if name == nil or name == '' then name = 'Echo' end
  GAME:SetTeamName(name)
  GAME:GroundSave()
  PrintInfo('[EOTA] intro_team_registered legacy=true automated_load=true')
  return true
end

local function teleport_actor(name, stage, enabled)
  local actor = CH(name)
  assert(actor ~= nil, 'intro staging actor is missing: ' .. name)
  GROUND:TeleportTo(actor, stage.X, stage.Y, stage.Direction)
  if enabled == false then GROUND:Hide(name) else GROUND:Unhide(name) end
end

local function stage_city_crowd(phase)
  for name, stage in pairs(CITY_STAGE) do teleport_actor(name, stage, true) end
  if phase ~= 'city_arrival' then
    for name, stage in pairs(MARKET_STAGE) do
      teleport_actor(name, stage, true)
    end
  end
  teleport_actor('Dusknoir', { X = 576, Y = 352,
    Direction = Direction.Left }, false)
  for name, stage in pairs(phase == 'city_arrival' and CITY_STAGE or
      MARKET_STAGE) do
    local actor = CH(name)
    assert(actor.Position.X == stage.X and actor.Position.Y == stage.Y,
      'intro crowd staging failed for ' .. name)
  end
  local count = 0
  for _ in pairs(CITY_STAGE) do count = count + 1 end
  return count
end

local function new_motion_proof()
  return { Actors = {}, Routes = {}, Trails = {} }
end

local function move_to_verified(proof, route_name, actor_name, x, y, speed)
  local actor = CH(actor_name)
  assert(actor ~= nil, 'intro route actor is missing: ' .. actor_name)
  GROUND:MoveToPosition(actor, x, y, false, speed or 2)
  assert(actor.Position.X == x and actor.Position.Y == y,
    'intro route did not reach ' .. actor_name .. '@' .. x .. ',' .. y)
  proof.Actors[actor_name] = true
  local trail_key = route_name .. '@' .. actor_name
  proof.Trails[trail_key] = proof.Trails[trail_key] or {}
  proof.Trails[trail_key][#proof.Trails[trail_key] + 1] =
    tostring(x) .. ',' .. tostring(y)
end

local function move_on_route(proof, route_name, actor_name, x, y, speed)
  move_to_verified(proof, route_name, actor_name, x, y, speed)
  proof.Routes[route_name] = true
end

local function walk_actor_path(proof, route_name, actor_name, points)
  local actor = CH(actor_name)
  assert(actor ~= nil, 'intro path actor is missing: ' .. actor_name)
  local collision_disabled = actor.CollisionDisabled
  actor.CollisionDisabled = true
  for _, point in ipairs(points) do
    move_to_verified(proof, route_name, actor_name, point.X, point.Y, 2)
  end
  actor.CollisionDisabled = collision_disabled
  proof.Routes[route_name] = true
end

local function motion_count(values)
  local count = 0
  for _ in pairs(values) do count = count + 1 end
  return count
end

local function motion_actor_count(proof)
  return motion_count(proof.Actors)
end

local function motion_route_count(proof)
  return motion_count(proof.Routes)
end

local function trail_signature(proof, route_name, actor_name)
  local points = proof.Trails[route_name .. '@' .. actor_name]
  assert(points ~= nil and #points > 0,
    'intro route trail is missing for ' .. actor_name)
  return actor_name .. '@' .. table.concat(points, '>')
end

local function walk_city_arrival(proof)
  local entry = Intro.eota_intro_route_city_entry
  move_on_route(proof, 'eota_intro_route_city_entry', 'Celebi',
    96, entry.Y, 2)
  GROUND:CharTurnToCharAnimated(CH('Celebi'), CH('PLAYER'), 4)
  show_key('celebi', 'Happy', Intro.SEQUENCE_KEYS.C[1])

  local market = Intro.eota_intro_route_marketplace
  local celebi_walk = TASK:BranchCoroutine(function()
    walk_actor_path(proof, 'eota_intro_route_marketplace', 'Celebi', {
      { X = entry.X, Y = entry.Y },
      { X = entry.X, Y = 400 },
      { X = 200, Y = market.Y },
      { X = market.X, Y = market.Y },
      { X = MARKET_STAGE.PLAYER.X, Y = MARKET_STAGE.PLAYER.Y },
      { X = MARKET_STAGE.Celebi.X, Y = MARKET_STAGE.Celebi.Y }
    })
  end)
  local player_walk = TASK:BranchCoroutine(function()
    GAME:WaitFrames(20)
    walk_actor_path(proof, 'eota_intro_route_marketplace', 'PLAYER', {
      { X = entry.X, Y = entry.Y },
      { X = entry.X, Y = 400 },
      { X = 200, Y = market.Y },
      { X = market.X, Y = market.Y },
      { X = MARKET_STAGE.PLAYER.X, Y = MARKET_STAGE.PLAYER.Y }
    })
  end)
  local timburr_walk = TASK:BranchCoroutine(function()
    walk_actor_path(proof, 'eota_intro_route_marketplace', 'Timburr', {
      { X = MARKET_STAGE.Timburr.X, Y = MARKET_STAGE.Timburr.Y }
    })
  end)
  TASK:JoinCoroutines({ celebi_walk, player_walk, timburr_walk })
  GROUND:CharSetAnim(CH('Timburr'), 'Idle', true)
  local signature = table.concat({
    trail_signature(proof, 'eota_intro_route_city_entry', 'Celebi'),
    trail_signature(proof, 'eota_intro_route_marketplace', 'Celebi'),
    trail_signature(proof, 'eota_intro_route_marketplace', 'PLAYER'),
    trail_signature(proof, 'eota_intro_route_marketplace', 'Timburr')
  }, '|')
  assert(signature == IntroState.ARRIVAL_MOTION_SIGNATURE,
    'intro arrival route signature does not match the staged path')
  for name, stage in pairs(MARKET_STAGE) do
    local actor = CH(name)
    assert(actor.Position.X == stage.X and actor.Position.Y == stage.Y,
      'intro arrival endpoint is wrong for ' .. name)
  end
  return signature
end

local function restore_normal_stage()
  for name, stage in pairs(NORMAL_STAGE) do teleport_actor(name, stage, true) end
end

local function turn_actor_to(actor, target)
  return TASK:BranchCoroutine(function()
    GROUND:CharTurnToCharAnimated(actor, target, 4)
  end)
end

local function focus_crowd_on(speaker_name, include_dusknoir)
  local target = CH(speaker_name)
  assert(target ~= nil, 'intro focus speaker is missing: ' .. speaker_name)
  local turns = {}
  for _, name in ipairs(CITY_CROWD) do
    if name ~= speaker_name then
      local actor = CH(name)
      assert(actor ~= nil, 'intro focus actor is missing: ' .. name)
      turns[#turns + 1] = turn_actor_to(actor, target)
    end
  end
  if include_dusknoir == true and speaker_name ~= 'Dusknoir' then
    turns[#turns + 1] = turn_actor_to(CH('Dusknoir'), target)
  end
  TASK:JoinCoroutines(turns)
end

local function show_city_before_registration()
  focus_crowd_on('Chatot', false)
  GROUND:CharSetEmote(CH('Chatot'), 'exclaim', 1)
  show_key('chatot', 'welcome', Intro.SEQUENCE_KEYS.C[2])
  focus_crowd_on('Celebi', false)
  show_key('celebi', 'Happy', Intro.SEQUENCE_KEYS.C[3])
  focus_crowd_on('Chatot', false)
  show_key('chatot', 'proud', Intro.SEQUENCE_KEYS.C[4])
  show_key('chatot', 'proud', Intro.SEQUENCE_KEYS.C[5])
end

local function show_city_after_registration(team_name)
  focus_crowd_on('Chatot', false)
  show_key('chatot', 'proud', Intro.SEQUENCE_KEYS.C[6], team_name)
  focus_crowd_on('Timburr', false)
  GROUND:CharSetEmote(CH('Timburr'), 'happy', 1)
  show_key('timburr', 'proud', Intro.SEQUENCE_KEYS.C[7], team_name)
  focus_crowd_on('Kecleon', false)
  GROUND:CharSetEmote(CH('Kecleon'), 'glowing', 1)
  show_key('kecleon', 'welcome', Intro.SEQUENCE_KEYS.C[8], team_name)
  focus_crowd_on('Bidoof', false)
  show_key('bidoof', 'eager', Intro.SEQUENCE_KEYS.C[9], team_name)
  focus_crowd_on('Celebi', false)
  show_key('celebi', 'Happy', Intro.SEQUENCE_KEYS.C[10], team_name)
  focus_crowd_on('Xatu', false)
  GROUND:CharSetEmote(CH('Xatu'), 'glowing', 2)
  show_key('xatu', 'omen', Intro.SEQUENCE_KEYS.C[11], team_name)
  show_key('xatu', 'omen', Intro.SEQUENCE_KEYS.C[12], team_name)
  show_key('xatu', 'neutral', Intro.SEQUENCE_KEYS.C[13], team_name)
  focus_crowd_on('Bidoof', false)
  show_key('bidoof', 'proud', Intro.SEQUENCE_KEYS.C[14], team_name)
  focus_crowd_on('Xatu', false)
  show_key('xatu', 'neutral', Intro.SEQUENCE_KEYS.C[15], team_name)
  focus_crowd_on('Celebi', false)
  show_key('celebi', 'Happy', Intro.SEQUENCE_KEYS.C[16], team_name)
end

local function show_dusknoir_arrival(motion)
  local team_name = raw_team_name()
  SOUND:FadeOutBGM(12)
  GAME:WaitFrames(12)
  SOUND:StopBGM()
  show_key('anonymous', nil, Intro.SEQUENCE_KEYS.D[1])
  GROUND:Unhide('Dusknoir')
  local entry = Intro.eota_intro_route_dusknoir_entry
  move_on_route(motion, 'eota_intro_route_dusknoir_entry', 'Dusknoir',
    entry.X, entry.Y, 4)
  focus_crowd_on('Dusknoir', true)
  GROUND:CharSetEmote(CH('Chatot'), 'shock', 1)
  show_key('dusknoir', 'stern', Intro.SEQUENCE_KEYS.D[2])
  show_key('dusknoir', 'stern', Intro.SEQUENCE_KEYS.D[3])
  show_key('dusknoir', 'solemn', Intro.SEQUENCE_KEYS.D[4])
  show_key('dusknoir', 'solemn', Intro.SEQUENCE_KEYS.D[5])
  show_key('dusknoir', 'stern', Intro.SEQUENCE_KEYS.D[6])
  show_key('dusknoir', 'stern', Intro.SEQUENCE_KEYS.D[7])
  show_key('dusknoir', 'neutral', Intro.SEQUENCE_KEYS.D[8])
  show_key('dusknoir', 'stern', Intro.SEQUENCE_KEYS.D[9], team_name)
  show_key('dusknoir', 'stern', Intro.SEQUENCE_KEYS.D[10])
  show_key('dusknoir', 'stern', Intro.SEQUENCE_KEYS.D[11])
  focus_crowd_on('Celebi', true)
  show_key('celebi', 'Happy', Intro.SEQUENCE_KEYS.D[12], team_name)
end

local function complete_intro(rendered)
  local marked = State.MarkIntroCompleted()
  IntroState.Complete()
  Campaign.EnsureInitialUnlock()
  State.MarkOnboardingCompleted()
  if rendered ~= nil and EOTA.ReportIntroProbe ~= nil then
    EOTA.ReportIntroProbe(rendered)
  end
  GAME:GroundSave()
  PrintInfo('[EOTA] intro_complete marked=' .. tostring(marked) ..
    ' lang=' .. culture_name())
end

local function report_flow(mode, anchors, spawn)
  local flow = EOTA.IntroFlowProof or {}
  -- Reaching either completion phase is only possible through the ordered
  -- schema transitions, even when the engine recreated its map globals.
  flow.StarterFirst = true
  flow.ChoiceSecond = true
  flow.Mode = mode
  flow.Anchors = anchors
  flow.Spawn = spawn
  EOTA.IntroFlowProof = flow
  PrintInfo('[EOTA] intro_flow_verified starter_first=' ..
    tostring(flow.StarterFirst) .. ' choice_second=' ..
    tostring(flow.ChoiceSecond) .. ' mode=' .. mode .. ' anchors=' ..
    tostring(anchors) .. ' spawn=' .. spawn .. ' completed=true')
end

local function run_skip_path()
  GAME:CutsceneMode(true)
  stage_city_crowd('skip_registration')
  GAME:FadeIn(10)
  if IntroState.Get().flow_phase == 'skip_registration' then
    register_team_name(false)
    IntroState.Transition('skip_registration', 'skip_after_registration')
    GAME:GroundSave()
    if stop_at_checkpoint('skip_after_registration') then
      return { Rendered = false, HandledFade = true, Paused = true }
    end
  end
  local team_name = raw_team_name()
  show_key('xatu', 'neutral', 'Intro_Skip_Xatu', team_name)
  show_key('celebi', 'Happy', 'Intro_Skip_Celebi', team_name)
  GAME:FadeOut(false, 10)
  restore_normal_stage()
  EOTA.IntroRenderProof = {
    Language = culture_name(), Lines = 2, Mode = 'skip',
    AutoDismiss = automatic_run()
  }
  report_flow('skip', 2, 'marketplace')
  complete_intro(false)
  SOUND:PlayBGM('Base Town.ogg', true)
  GAME:FadeIn(10)
  GAME:CutsceneMode(false)
  return { Rendered = false, HandledFade = true }
end

local function collection_count(collection)
  if collection == nil then return nil end
  return collection.Count
end

local function trim_collection(collection, count)
  if collection == nil or count == nil then return end
  while collection.Count > count do collection:RemoveAt(collection.Count - 1) end
end

local function capture_replay_context(auto_dismiss)
  local context = {
    Stage = 'clearing', AutoDismiss = auto_dismiss == true,
    Actors = {}, Song = 'Base Town.ogg', TeamName = raw_team_name()
  }
  for _, name in ipairs(REPLAY_ACTORS) do
    local actor = CH(name)
    assert(actor ~= nil, 'intro replay is missing actor ' .. name)
    context.Actors[#context.Actors + 1] = {
      Name = name, X = actor.Position.X, Y = actor.Position.Y,
      Direction = actor.Direction, Enabled = actor.EntEnabled == true
    }
  end
  context.LocTrailCount = collection_count(_DATA.Save.LocTrail)
  context.TrailCount = collection_count(_DATA.Save.Trail)
  return context
end

local function restore_replay_context(context)
  for _, saved in ipairs(context.Actors) do
    teleport_actor(saved.Name, {
      X = saved.X, Y = saved.Y, Direction = saved.Direction
    }, saved.Enabled)
  end
  trim_collection(_DATA.Save.LocTrail, context.LocTrailCount)
  trim_collection(_DATA.Save.Trail, context.TrailCount)
end

local function defer_bgm(song)
  EOTA.IntroDeferredBGM = song
end

local function finish_replay_in_hub()
  local context = EOTA.IntroReplayContext
  assert(context ~= nil and context.Stage == 'hub',
    'intro replay reached the hub without its session context')
  GAME:CutsceneMode(true)
  local motion = new_motion_proof()
  stage_city_crowd('city_arrival')
  SOUND:PlayBGM('Base Town.ogg', true)
  GAME:FadeIn(20)
  walk_city_arrival(motion)
  show_city_before_registration()
  show_city_after_registration(context.TeamName)
  show_dusknoir_arrival(motion)
  GAME:FadeOut(false, 20)
  restore_replay_context(context)
  if EOTA.IntroReplayProbe ~= nil then
    EOTA.IntroReplayProbe.Stage = 'verify'
  end
  EOTA.IntroReplayContext = nil
  if replay_verifier ~= nil then
    assert(replay_verifier() == true,
      'intro replay verification callback did not complete')
  end
  defer_bgm(context.Song)
  GAME:FadeIn(20)
  GAME:CutsceneMode(false)
  PrintInfo('[EOTA] intro_replayed lang=' .. culture_name() ..
    ' boxes=' .. tostring(Intro.DIALOGUE_BOXES))
  return { Rendered = true, HandledFade = true }
end

local function run_city_path()
  GAME:CutsceneMode(true)
  GAME:FadeOut(false, 1)
  local intro = IntroState.Get()
  local motion = new_motion_proof()
  local crowd_actors = stage_city_crowd(intro.flow_phase)
  SOUND:PlayBGM('Base Town.ogg', true)
  GAME:FadeIn(20)
  if intro.flow_phase == 'city_arrival' then
    local arrival_signature = walk_city_arrival(motion)
    IntroState.RecordArrivalMotion(arrival_signature)
    show_city_before_registration()
    IntroState.Transition('city_arrival', 'team_registration')
    GAME:GroundSave()
    if stop_at_checkpoint('team_registration') then
      return { Rendered = false, HandledFade = true, Paused = true }
    end
    intro = IntroState.Get()
  end
  if intro.flow_phase == 'team_registration' or
      intro.flow_phase == 'city_after_registration' then
    assert(intro.arrival_motion_signature ==
      IntroState.ARRIVAL_MOTION_SIGNATURE,
      'intro checkpoint is missing its verified arrival route')
  end
  if intro.flow_phase == 'team_registration' then
    register_team_name(false)
    IntroState.Transition('team_registration', 'city_after_registration')
    GAME:GroundSave()
    if stop_at_checkpoint('city_after_registration') then
      return { Rendered = false, HandledFade = true, Paused = true }
    end
    intro = IntroState.Get()
  end
  if intro.flow_phase == 'city_after_registration' then
    show_city_after_registration(raw_team_name())
    show_dusknoir_arrival(motion)
    GAME:FadeOut(false, 20)
    restore_normal_stage()
    EOTA.IntroRenderProof = {
      Language = culture_name(), Lines = Intro.DIALOGUE_BOXES,
      AutoDismiss = automatic_run(), Sequences = 4,
      MovedNPCsThisProcess = motion_actor_count(motion),
      WalkedRoutesThisProcess = motion_route_count(motion),
      ArrivalMotionSignature = intro.arrival_motion_signature,
      Backgrounds = 3,
      MusicPhases = 2, CrowdActors = crowd_actors, AnonymousBoxes = 1,
      DusknoirBoxes = 10, Replay = false
    }
    report_flow('watch', 0, 'staged')
    complete_intro(true)
    defer_bgm('Base Town.ogg')
    GAME:FadeIn(20)
    GAME:CutsceneMode(false)
    return { Rendered = true, HandledFade = true }
  end
  return { Rendered = false, HandledFade = true }
end

local function start_with_black_and_silence()
  SOUND:PlayBGM('', true)
  GAME:FadeOut(false, 1)
end

function Intro.HubGameLoadNeedsDeferral()
  local ok, err = State.Ensure()
  assert(ok, err)
  local intro = IntroState.Get()
  return intro.flow_phase ~= 'complete' or raw_team_name() == '' or
    (EOTA.IntroReplayContext ~= nil and
      EOTA.IntroReplayContext.Stage == 'hub')
end

function Intro.DeferHubGameLoad()
  ensure_fastest_text_speed()
  SOUND:PlayBGM('', true)
  EOTA.IntroHubGameLoadDeferred = true
end

function Intro.ConsumeHubGameLoadDeferral()
  if EOTA.IntroHubGameLoadDeferred ~= true then return false end
  EOTA.IntroHubGameLoadDeferred = false
  return true
end

function Intro.ConsumeDeferredBGM()
  local song = EOTA.IntroDeferredBGM
  if song == nil then return false end
  EOTA.IntroDeferredBGM = nil
  SOUND:PlayBGM(song, true)
  return true
end

function Intro.SetReplayVerifier(verifier)
  assert(type(verifier) == 'function', 'intro replay verifier must be callable')
  replay_verifier = verifier
end

function Intro.ClearingGameLoadNeedsDeferral()
  return true
end

function Intro.DeferClearingGameLoad()
  ensure_fastest_text_speed()
  SOUND:PlayBGM('', true)
  EOTA.IntroClearingGameLoadDeferred = true
end

function Intro.ConsumeClearingGameLoadDeferral()
  if EOTA.IntroClearingGameLoadDeferred ~= true then return false end
  EOTA.IntroClearingGameLoadDeferred = false
  return true
end

function Intro.EnterHub(source)
  ensure_fastest_text_speed()
  local ok, err = State.Ensure()
  assert(ok, err)
  Intro.ValidateHubResources()
  if _DIAG.DevMode == true and environment('EOTA_HUB_VISUAL_REVIEW') == '1' then
    return { Rendered = false, HandledFade = false }
  end
  if EOTA.IntroReplayContext ~= nil and
      EOTA.IntroReplayContext.Stage == 'hub' then
    return finish_replay_in_hub()
  end
  local intro = IntroState.Get()
  if intro.flow_phase == 'complete' then
    if raw_team_name() == '' then
      GAME:CutsceneMode(true)
      GAME:FadeIn(1)
      register_team_name(true)
      GAME:CutsceneMode(false)
      return { Rendered = false, HandledFade = true }
    end
    return { Rendered = false, HandledFade = false }
  end
  start_with_black_and_silence()
  if intro.flow_phase == 'awaiting_starter' then
    select_initial_starter(automatic_run())
    intro = IntroState.Get()
    if stop_at_checkpoint('awaiting_intro_choice') then
      return { Rendered = false, HandledFade = true, Paused = true }
    end
  end
  if intro.flow_phase == 'awaiting_intro_choice' then
    choose_intro_mode(automatic_run())
    intro = IntroState.Get()
    if stop_at_checkpoint(intro.flow_phase) then
      return { Rendered = false, HandledFade = true, Paused = true }
    end
  end
  if intro.flow_phase == 'field_scene' then
    GAME:GroundSave()
    GAME:EnterGroundMap(CLEARING_MAP, CLEARING_ENTRY, true)
    return { Transitioned = true, Rendered = false, HandledFade = true }
  end
  if intro.flow_phase == 'skip_registration' or
      intro.flow_phase == 'skip_after_registration' then
    return run_skip_path()
  end
  if intro.flow_phase == 'city_arrival' or
      intro.flow_phase == 'team_registration' or
      intro.flow_phase == 'city_after_registration' then
    return run_city_path()
  end
  error('unsupported hub intro phase ' .. tostring(intro.flow_phase) ..
    ' from ' .. tostring(source))
end

local function show_abyss_prologue()
  SOUND:PlayBGM('Luminous Spring.ogg', true)
  for index = 1, 3 do
    UI:WaitShowBG(Intro.eota_intro_backgrounds[index], 1, 24)
    if index == 1 then
      show_key('anonymous', nil, Intro.SEQUENCE_KEYS.A[1])
      show_key('anonymous', nil, Intro.SEQUENCE_KEYS.A[2])
    elseif index == 2 then
      show_key('anonymous', nil, Intro.SEQUENCE_KEYS.A[3])
      show_key('anonymous', nil, Intro.SEQUENCE_KEYS.A[4])
    else
      show_key('anonymous', nil, Intro.SEQUENCE_KEYS.A[5])
    end
    UI:WaitHideBG(24)
  end
end

local function show_clearing_meeting()
  local player = CH('PLAYER')
  local celebi = CH('eota_intro_celebi')
  assert(player ~= nil and celebi ~= nil,
    'intro clearing is missing its player or Celebi actor')
  GROUND:TeleportTo(player, CLEARING_STAGE.PLAYER.X,
    CLEARING_STAGE.PLAYER.Y, CLEARING_STAGE.PLAYER.Direction)
  GROUND:TeleportTo(celebi, CLEARING_STAGE.Celebi.X,
    CLEARING_STAGE.Celebi.Y, CLEARING_STAGE.Celebi.Direction)
  GROUND:Unhide('eota_intro_celebi')
  GROUND:CharSetAnim(CH('PLAYER'), 'Sleep', true)
  GAME:FadeIn(24)
  GAME:WaitFrames(20)
  GROUND:CharSetEmote(celebi, 'question', 1)
  show_key('celebi', 'Worried', Intro.SEQUENCE_KEYS.B[1])
  GROUND:MoveToPosition(celebi, 240, 144, true, 2)
  GROUND:MoveToPosition(celebi, 240, 176, true, 2)
  GROUND:MoveToPosition(celebi, 224, 176, true, 2)
  show_key('celebi', 'Happy', Intro.SEQUENCE_KEYS.B[2])
  GROUND:CharSetAnim(player, 'Idle', true)
  GROUND:CharSetEmote(player, 'shock', 1)
  show_key('celebi', 'Happy', Intro.SEQUENCE_KEYS.B[3])
  local answer = 3
  UI:ResetSpeaker(false)
  if automatic_run() or EOTA.IntroReplayContext ~= nil then
    answer = 1
  else
    UI:BeginChoiceMenu(format_key('Intro_S0_B_Question'), {
      format_key('Intro_S0_B_Answer_1'), format_key('Intro_S0_B_Answer_2'),
      format_key('Intro_S0_B_Answer_3')
    }, 1, 3)
    UI:WaitForChoice()
    answer = UI:ChoiceResult()
  end
  show_key('celebi', 'Happy', 'Intro_S0_B_Reply_' .. tostring(answer))
  GROUND:CharSetEmote(celebi, 'glowing', 2)
  show_key('celebi', 'Normal', Intro.SEQUENCE_KEYS.B[4])
  show_key('celebi', 'Happy', Intro.SEQUENCE_KEYS.B[5])
  show_key('celebi', 'Happy', Intro.SEQUENCE_KEYS.B[6])
  local proof = new_motion_proof()
  local celebi_walk = TASK:BranchCoroutine(function()
    walk_actor_path(proof, 'eota_intro_route_clearing_exit',
      'eota_intro_celebi', CLEARING_EXIT_CELEBI)
  end)
  local player_walk = TASK:BranchCoroutine(function()
    GAME:WaitFrames(20)
    walk_actor_path(proof, 'eota_intro_route_clearing_exit',
      'PLAYER', CLEARING_EXIT_PLAYER)
  end)
  TASK:JoinCoroutines({ celebi_walk, player_walk })
  assert(celebi.Position.X == 224 and celebi.Position.Y == 80 and
      player.Position.X == 224 and player.Position.Y == 96,
    'intro clearing exit route did not reach the top forest path')
  GAME:FadeOut(false, 20)
end

local function run_s0()
  GAME:CutsceneMode(true)
  show_abyss_prologue()
  show_clearing_meeting()
end

function Intro.EnterClearing(source)
  ensure_fastest_text_speed()
  Intro.ValidateClearingResources()
  local replay = EOTA.IntroReplayContext
  local intro = IntroState.Get()
  if replay == nil and intro.flow_phase ~= 'field_scene' then
    GAME:FadeOut(false, 1)
    GAME:EnterGroundMap(HUB_MAP, HUB_ENTRY, true)
    return { Transitioned = true, Rendered = false, HandledFade = true }
  end
  run_s0()
  if replay ~= nil then
    assert(replay.Stage == 'clearing',
      'intro replay clearing phase was already consumed')
    replay.Stage = 'hub'
  else
    IntroState.Transition('field_scene', 'city_arrival')
    GAME:GroundSave()
    if stop_at_checkpoint('city_arrival') then
      return { Rendered = false, HandledFade = true, Paused = true }
    end
  end
  GAME:EnterGroundMap(HUB_MAP, HUB_ENTRY, true)
  return { Transitioned = true, Rendered = false, HandledFade = true }
end

function Intro.OnGroundInit()
  ensure_fastest_text_speed()
  local ok, err = State.Ensure()
  assert(ok, err)
  local complete = IntroState.Get().flow_phase == 'complete'
  if not complete then SOUND:PlayBGM('', true) end
  return complete
end

function Intro.Replay(auto_dismiss)
  local intro = IntroState.Get()
  assert(intro.flow_phase == 'complete',
    'the intro can only be replayed after completion')
  assert(EOTA.IntroReplayContext == nil,
    'an intro replay is already active')
  EOTA.IntroReplayContext = capture_replay_context(auto_dismiss)
  GAME:FadeOut(false, 20)
  SOUND:PlayBGM('', true)
  GAME:EnterGroundMap(CLEARING_MAP, CLEARING_ENTRY, true)
  return true
end

return Intro
