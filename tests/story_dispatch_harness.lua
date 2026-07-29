PrintInfo = function() end
_DIAG = { DevMode = true }
_MENU = { MenuCount = 0 }
Gender = { Unknown = 0 }
Direction = { Up = 0, Down = 1 }
EOTA = {}
RogueEssence = { Data = { GameProgress = { UnlockState = {
  None = 0, Unlocked = 1, Completed = 2
} } } }
local dungeon_states = {}
_DATA = { Save = {
  GetDungeonUnlock = function(_, id)
    return dungeon_states[id] or RogueEssence.Data.GameProgress.UnlockState.None
  end
} }

package.loaded['echoes_of_the_abyss.dialogue'] = {
  SetSpeaker = function() EOTA.SpeakerActive = true end
}

local actors = {}
for _, name in ipairs({ 'PLAYER', 'Dusknoir', 'Celebi', 'Visitor_Sentret',
    'Noctowl', 'Combee' }) do
  actors[name] = {
    Position = { X = name == 'PLAYER' and 10 or 20, Y = 30 },
    Direction = 0,
    EntEnabled = true
  }
end
actors.Celebi.EntEnabled = false
actors.Noctowl.EntEnabled = false
actors.Combee.EntEnabled = false
CH = function(name) return actors[name] end

local boxes, saves, cutscene = 0, 0, false
local dialogues = {}
local choice_result = 1
local fail_after = nil
STRINGS = {
  FormatKey = function(_, key) return key end
}
UI = {
  WaitShowDialogue = function(_, value)
    boxes = boxes + 1
    dialogues[#dialogues + 1] = value
    if fail_after ~= nil and boxes >= fail_after then error('simulated process abort') end
    return value
  end,
  SetAutoFinish = function() end,
  SetSpeaker = function() EOTA.SpeakerActive = true end,
  SetSpeakerEmotion = function() end,
  ResetSpeaker = function() EOTA.SpeakerActive = false end,
  BeginChoiceMenu = function() end,
  WaitForChoice = function() end,
  ChoiceResult = function() return choice_result end
}
SOUND = { PlayBattleSE = function() end }
GROUND = {
  TeleportTo = function(_, actor, x, y, direction)
    actor.Position.X, actor.Position.Y, actor.Direction = x, y, direction
  end,
  Unhide = function(_, name) actors[name].EntEnabled = true end,
  Hide = function(_, name) actors[name].EntEnabled = false end,
  CharTurnToChar = function() end
}
GAME = {
  CutsceneMode = function(_, value) cutscene = value end,
  WaitFrames = function() end,
  MoveCamera = function() end,
  FadeInFront = function() end,
  FadeIn = function() end,
  GroundSave = function()
    assert(cutscene == false and EOTA.SpeakerActive == false,
      'Seen save occurred before common cleanup')
    saves = saves + 1
  end
}
TASK = {
  BranchCoroutine = function(_, callback) callback(); return {} end
}

local function fresh()
  EOTA.StoryRuntime = nil
  EOTA.StoryCoroutine = nil
  EOTA.SpeakerActive = false
  EOTA.StoryAutomationChoice = 'watch'
  EOTA.DusknoirAmbientCursor = nil
  dungeon_states = {}
  boxes, saves, cutscene, fail_after = 0, 0, false, nil
  dialogues = {}
  SV = { EOTA = {
    Meta = {
      IntroCompleted = true,
      OnboardingVersion = 1,
      RewardedDungeons = { 'eota_bramble_woods' },
      Recruitment = { PendingReveal = nil },
      Construction = { PendingReveal = nil }
    },
    Intro = { SchemaVersion = 1, intro_seen = true, intro_skipped = false,
      scene_s0 = true, scene_s1b = false, celebi_stage = 1,
      flow_phase = 'complete' }
  } }
end

local Story = require 'echoes_of_the_abyss.story'
local StoryState = require 'echoes_of_the_abyss.story_state'
local cases = 0

fresh()
Story.OnHubReady('Init')
assert(Story.OnHubReady('GameLoad') == 'scene_s1')
Story.OnHubReady('Enter')
assert(Story.Update() == true)
assert(StoryState.IsSeen('scene_s1') and SV.EOTA.Intro.scene_s1b and
  boxes == 5 and saves == 1 and not cutscene)
cases = cases + 1

-- A second source in the same visit and a restart after the saved flag do not retrigger.
assert(Story.OnHubReady('Abyss_Gate') == nil and Story.Update() == false)
local before_actor_boxes, before_actor_saves = boxes, saves
assert(Story.TalkActor('Dusknoir', actors.PLAYER) == true and
  boxes == before_actor_boxes + 1 and saves == before_actor_saves and
  dialogues[#dialogues] == 'EOTA_DUSKNOIR_AMBIENT_0_1')
EOTA.StoryRuntime = nil
Story.OnHubReady('Init'); Story.OnHubReady('Enter')
assert(Story.OnHubReady('Dusknoir') == nil)
cases = cases + 1

fresh()
EOTA.StoryAutomationChoice = 'skip'
Story.OnHubReady('Init'); Story.OnHubReady('Enter')
assert(Story.Update() == true)
assert(StoryState.IsSeen('scene_s1') and SV.EOTA.Intro.scene_s1b and
  boxes == 0 and saves == 1 and not cutscene)
cases = cases + 1

local snapshot = StoryState.Snapshot()
boxes, saves = 0, 0
assert(Story.Replay('scene_s1') == true and boxes == 5 and saves == 0)
local after = StoryState.Snapshot()
for id, value in pairs(snapshot.Seen) do assert(after.Seen[id] == value) end
cases = cases + 1

fresh()
fail_after = 3
Story.OnHubReady('Init'); Story.OnHubReady('Enter')
local ok = pcall(function() Story.Update() end)
assert(not ok and not StoryState.IsSeen('scene_s1') and
  not SV.EOTA.Intro.scene_s1b and saves == 0)
cases = cases + 1

-- A process restart discards transient runtime state and offers the open chapter again.
EOTA.StoryRuntime = nil
boxes, saves, cutscene, fail_after = 0, 0, false, nil
Story.OnHubReady('Init'); Story.OnHubReady('Enter')
assert(Story.Update() == true and StoryState.IsSeen('scene_s1') and saves == 1)
cases = cases + 1

-- O2 and S2 are retained only as legacy schema aliases and never trigger.
SV.EOTA.Meta.RewardedDungeons = { 'eota_faultline_ridge' }
Story.OnHubReady('Init')
assert(Story.OnHubReady('GameLoad') == nil)
assert(Story.Update() == false and actors.Celebi.EntEnabled == true)
cases = cases + 1

SV.EOTA.Meta.RewardedDungeons[#SV.EOTA.Meta.RewardedDungeons + 1] =
  'eota_flyaway_cliffs'
local before_o4_boxes, before_o4_saves = boxes, saves
Story.OnHubReady('Init')
assert(Story.OnHubReady('GameLoad') == 'outline_o4')
Story.OnHubReady('Enter')
assert(Story.Update() == true and StoryState.IsSeen('outline_o4') and
  boxes == before_o4_boxes + 10 and saves == before_o4_saves + 1 and
  not cutscene and StoryState.CelebiStage() == 1)
cases = cases + 1

-- O10 restores Noctowl's exact pre-scene visibility for both facility states.
SV.EOTA.Story.Seen.outline_o9 = true
SV.EOTA.Meta.RewardedDungeons = { 'eota_relic_tower' }
Story.OnHubReady('Init')
assert(Story.OnHubReady('GameLoad') == 'outline_o10')
Story.OnHubReady('Enter')
assert(Story.Update() == true and actors.Noctowl.EntEnabled == false)
cases = cases + 1

SV.EOTA.Story.Seen.outline_o10 = false
actors.Noctowl.EntEnabled = true
Story.OnHubReady('Init')
assert(Story.OnHubReady('GameLoad') == 'outline_o10')
Story.OnHubReady('Enter')
assert(Story.Update() == true and actors.Noctowl.EntEnabled == true)
cases = cases + 1

-- All three O11 answers are consequence-free, while Combee is restored to
-- the exact built/unbuilt visibility that preceded each run.
SV.EOTA.Story.Seen.outline_o10 = true
SV.EOTA.Meta.RewardedDungeons = { 'eota_moonlit_courtyard' }
for answer = 1, 3 do
  SV.EOTA.Story.Seen.outline_o11 = false
  choice_result = answer
  actors.Combee.EntEnabled = answer == 2
  local expected_visibility = actors.Combee.EntEnabled
  local before_rewards = #SV.EOTA.Meta.RewardedDungeons
  Story.OnHubReady('Init')
  assert(Story.OnHubReady('GameLoad') == 'outline_o11')
  Story.OnHubReady('Enter')
  assert(Story.Update() == true and
    actors.Combee.EntEnabled == expected_visibility and
    #SV.EOTA.Meta.RewardedDungeons == before_rewards)
  cases = cases + 1
end

-- Even if departure wins the race against the first Update frame, the queued
-- O12 chapter owns BeforeExpedition and cannot chain S4 in the same call.
SV.EOTA.Story.Seen.outline_o11 = true
SV.EOTA.Meta.RewardedDungeons = { 'eota_secret_garden' }
Story.OnHubReady('Init')
assert(Story.OnHubReady('GameLoad') == 'outline_o12')
Story.OnHubReady('Enter')
assert(Story.BeforeExpedition('eota_bramble_woods') == true and
  StoryState.IsSeen('outline_o12') and
  not StoryState.IsSeen('scene_s4'))
cases = cases + 1

-- On the next visit, the immediate expedition path executes the mandatory
-- one-time S4 fallback.
Story.OnHubReady('Init')
Story.OnHubReady('Enter')
assert(Story.BeforeExpedition('eota_bramble_woods') == true and
  StoryState.IsSeen('scene_s4') and StoryState.CelebiStage() == 2)
cases = cases + 1

SV.EOTA.Story.Seen.scene_s4 = false
Story.OnHubReady('Init')
assert(Story.OnHubReady('GameLoad') == 'scene_s4')
Story.OnHubReady('Enter')
assert(Story.Update() == true and StoryState.IsSeen('scene_s4'))
cases = cases + 1

-- Celebi reacts after every dungeon and rotates through all four safe posts.
local celebi_dungeons = {
  'eota_bramble_woods', 'eota_faultline_ridge', 'eota_flyaway_cliffs',
  'eota_copper_quarry', 'eota_thunderstruck_pass', 'eota_veiled_ridge',
  'eota_snowbound_path', 'eota_champions_road',
  'eota_treacherous_mountain', 'eota_relic_tower',
  'eota_moonlit_courtyard', 'eota_secret_garden',
  'eota_guildmaster_trail'
}
local celebi_posts = {
  { X = 368, Y = 281 },
  { X = 416, Y = 560 },
  { X = 720, Y = 368 },
  { X = 576, Y = 576 }
}
for completed = 0, 13 do
  dungeon_states = {}
  for index = 1, completed do
    dungeon_states[celebi_dungeons[index]] =
      RogueEssence.Data.GameProgress.UnlockState.Completed
  end
  if completed < #celebi_dungeons then
    dungeon_states[celebi_dungeons[completed + 1]] =
      RogueEssence.Data.GameProgress.UnlockState.Unlocked
  end

  local expected_post = celebi_posts[(completed % #celebi_posts) + 1]
  local celebi_post = Story.CelebiPost()
  assert(celebi_post.X == expected_post.X and celebi_post.Y == expected_post.Y,
    'Celebi post does not rotate for completion count ' .. tostring(completed))

  local before_celebi_boxes, before_celebi_saves = boxes, saves
  assert(Story.TalkActor('Celebi', actors.PLAYER) == true and
    boxes == before_celebi_boxes + 1 and saves == before_celebi_saves,
    'Celebi talk contract failed for completion count ' .. tostring(completed))
  local expected_dialogue = completed == 0 and 'EOTA_CELEBI_GUIDE_01' or
    string.format('EOTA_CELEBI_CLEAR_%02d', completed)
  assert(dialogues[#dialogues] == expected_dialogue,
    'Celebi dialogue mismatch for completion count ' .. tostring(completed))
  cases = cases + 1
end

-- S6 waits for both the S5 flag and the sigil created by settlement.  The
-- optional Duskull exchange follows the existing Bank build state only.
SV.EOTA.Story.Seen.scene_s5 = true
SV.EOTA.Meta.AbyssSigilUnlocked = true
SV.EOTA.Meta.RewardedDungeons = { 'eota_guildmaster_trail' }
SV.EOTA.Meta.FacilityLevels = { Bank = 0 }
local before_s6_boxes = boxes
Story.OnHubReady('Init')
assert(Story.OnHubReady('GameLoad') == 'scene_s6')
Story.OnHubReady('Enter')
assert(Story.Update() == true and boxes - before_s6_boxes == 11 and
  StoryState.IsSeen('scene_s6') and StoryState.CelebiStage() == 3 and
  SV.EOTA.Meta.AbyssSigilUnlocked == true)
cases = cases + 1

SV.EOTA.Story.Seen.scene_s6 = false
SV.EOTA.Meta.FacilityLevels.Bank = 1
before_s6_boxes = boxes
Story.OnHubReady('Init')
assert(Story.OnHubReady('GameLoad') == 'scene_s6')
Story.OnHubReady('Enter')
assert(Story.Update() == true and boxes - before_s6_boxes == 13 and
  SV.EOTA.Meta.FacilityLevels.Bank == 1)
cases = cases + 1

EOTA_MODULE_HARNESS_RESULT_JSON = '{' ..
  '"schemaVersion":1,"kind":"story-dispatch-runtime-v1",' ..
  '"passed":true,"cases":' .. tostring(cases) .. ',' ..
  '"s1Boxes":5,"o2s2Boxes":0,"o10VisibilityRestored":true,' ..
  '"o11AnswersConsequenceFree":3,' ..
  '"o12S4Separated":true,"s4ExpeditionFallback":true,' ..
  '"s6SettlementGated":true,"s6DuskullConditional":true,' ..
  '"cleanupBeforeSave":true}'
