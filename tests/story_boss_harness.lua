PrintInfo = function() end
_DIAG = { DevMode = true }
_MENU = { MenuCount = 0 }
Gender = { Unknown = 0 }
EOTA = { StoryAutomationChoice = 'watch' }

local D7 = { Id = 'eota_snowbound_path', BossMap = 'boss_eeveelution_2',
  Level = 40 }
local D13 = { Id = 'eota_guildmaster_trail', BossMap = 'boss_dragon_1',
  Level = 100, Final = true }
package.loaded['echoes_of_the_abyss.campaign'] = {
  Get = function(id)
    if id == D7.Id then return D7 end
    if id == D13.Id then return D13 end
  end,
  MarkBossEncountered = function() end,
  ResolveBossLevel = function(entry) return entry.Level end
}
package.loaded['echoes_of_the_abyss.dialogue'] = {
  SetSpeaker = function() EOTA.SpeakerActive = true end
}

local actors = {
  PLAYER = { Position = { X = 10, Y = 20 }, Direction = 0,
    EntEnabled = true },
  Celebi = { Position = { X = 30, Y = 40 }, Direction = 0,
    EntEnabled = false },
  Visitor_Sentret = { Position = { X = 31, Y = 40 }, Direction = 0,
    EntEnabled = true },
  Visitor_Rattata = { Position = { X = 32, Y = 40 }, Direction = 0,
    EntEnabled = true },
  Visitor_Zigzagoon = { Position = { X = 33, Y = 40 }, Direction = 0,
    EntEnabled = true }
}
CH = function(name) return actors[name] end

local boxes, saves, end_segments, cutscene = 0, 0, 0, false
local fail_after = nil
local fail_end_segment = false
local speaker_species = nil
STRINGS = { FormatKey = function(_, key) return key end }
UI = {
  WaitShowDialogue = function()
    boxes = boxes + 1
    if fail_after ~= nil and boxes >= fail_after then
      error('simulated boss-story process abort')
    end
  end,
  SetAutoFinish = function() end,
  SetSpeaker = function(_, _, _, species)
    EOTA.SpeakerActive = true
    speaker_species = species
  end,
  SetSpeakerEmotion = function() end,
  ResetSpeaker = function() EOTA.SpeakerActive = false end
}
GROUND = {
  TeleportTo = function() end,
  Unhide = function(_, name) actors[name].EntEnabled = true end,
  Hide = function(_, name) actors[name].EntEnabled = false end
}
GAME = {
  CutsceneMode = function(_, value) cutscene = value end,
  WaitFrames = function() end,
  MoveCamera = function() end,
  FadeInFront = function() end,
  FadeIn = function() end,
  GroundSave = function()
    assert(cutscene == false and EOTA.SpeakerActive ~= true,
      'S3 persisted before common cleanup')
    saves = saves + 1
  end
}
_GAME = {
  EndSegment = function()
    end_segments = end_segments + 1
    if fail_end_segment then error('simulated EndSegment crash') end
    return 'cleared'
  end
}
RogueEssence = {
  Data = { GameProgress = { ResultType = { Cleared = 'cleared' } } },
  Dungeon = { SingleCharScriptEvent = function(name) return name end }
}
RogueElements = { Priority = function(value) return value end }
TASK = { BranchCoroutine = function(_, callback) callback(); return {} end }
_DUNGEON = { ResetTurns = function() end }

local function list(values)
  local result = { Count = #values }
  for index = 1, #values do result[index - 1] = values[index] end
  return result
end

local function event_list(priorities)
  local result = { Count = 0, Priorities = {} }
  for _, value in ipairs(priorities or {}) do
    result.Priorities[#result.Priorities + 1] = value
    result.Count = result.Count + 1
  end
  result.Clear = function(self)
    self.Count = 0
    self.Priorities = {}
  end
  result.Add = function(self, priority)
    self.Count = self.Count + 1
    self.Priorities[#self.Priorities + 1] = priority
  end
  return result
end

local player
local enemy
local map
local function new_map(entry, resumed)
  entry = entry or D7
  player = { Dead = false }
  enemy = {
    Dead = false, Level = 1, BaseForm = { Species = 'glaceon' },
    Tactic = { Initialize = function() end },
    RefreshTraits = function() end, FullRestore = function() end,
    _ltbl = {}
  }
  map = {
    AssetName = entry.BossMap, MapTurns = resumed and 1 or 0,
    Begun = resumed == true,
    ScriptEvents = event_list(), AllyTeams = event_list(),
    MapEffect = { OnDeaths = event_list(),
      OnMapStarts = event_list({ -15, -10, -5 }) },
    MapTeams = list({ { Players = list({ enemy }), Guests = list({}) } }),
    ActiveTeam = { Players = list({ player }), Guests = list({}) }
  }
  _ZONE = { CurrentZoneID = entry.Id, CurrentMap = map }
  return map
end
LTBL = function(character) return character._ltbl end

local function fresh(first_clear)
  EOTA.StoryRuntime = nil
  EOTA.CampaignBossState = nil
  EOTA.SpeakerActive = false
  EOTA.StoryAutomationChoice = 'watch'
  boxes, saves, end_segments, cutscene, fail_after = 0, 0, 0, false, nil
  fail_end_segment, speaker_species = false, nil
  actors.Celebi.EntEnabled = false
  SV = { EOTA = {
    Meta = {
      IntroCompleted = true, OnboardingVersion = 1,
      RewardedDungeons = {},
      Recruitment = { PendingReveal = nil },
      Construction = { PendingReveal = nil }
    },
    Intro = { SchemaVersion = 1, intro_seen = true, intro_skipped = false,
      scene_s0 = true, scene_s1b = false, celebi_stage = 1,
      flow_phase = 'complete' },
    Attempt = { DungeonId = D7.Id, FirstClearEligible = first_clear == true }
  } }
end

local Boss = require 'echoes_of_the_abyss.boss'
local Story = require 'echoes_of_the_abyss.story'
local StoryState = require 'echoes_of_the_abyss.story_state'
local cases = 0

fresh(true)
StoryState.Ensure()
assert(Boss.PrepareMap(D7.BossMap, new_map()) == true)
Boss.OnUpdate()
assert(end_segments == 0 and boxes == 0)
enemy.Dead = true
player.Dead = true
Boss.OnUpdate()
assert(end_segments == 0 and EOTA.CampaignBossState.TransitionScheduled == false)
player.Dead = false
Boss.OnUpdate()
assert(end_segments == 1 and boxes == 3 and saves == 0 and
  EOTA.StoryRuntime.S3Part1Pending == true and
  not StoryState.IsSeen('scene_s3'))
Boss.OnUpdate()
assert(end_segments == 1, 'boss transition repeated')
cases = cases + 1

-- Settlement/reveals/save are complete before the next hub dispatcher frame.
SV.EOTA.Attempt = nil
SV.EOTA.Meta.RewardedDungeons = { D7.Id }
EOTA.StoryRuntime = nil
Story.OnHubReady('Init')
assert(Story.OnHubReady('GameLoad') == 'scene_s3')
Story.OnHubReady('Enter')
assert(Story.Update() == true and boxes == 11 and saves == 1 and
  end_segments == 1 and StoryState.IsSeen('scene_s3') and
  EOTA.StoryRuntime.S3Part1Pending == false and
  actors.Celebi.EntEnabled == true)
cases = cases + 1

-- An abort during the arena scene neither persists nor hands off the win.
fresh(true)
fail_after = 2
Boss.PrepareMap(D7.BossMap, new_map())
enemy.Dead = true
local ok = pcall(function() Boss.OnUpdate() end)
assert(not ok and end_segments == 0 and saves == 0 and
  not StoryState.IsSeen('scene_s3') and
  EOTA.StoryRuntime.S3Part1Pending ~= true)
cases = cases + 1

-- A process restart discards the scheduled transition and permits a fresh try.
EOTA.StoryRuntime = nil
EOTA.CampaignBossState = nil
boxes, end_segments, fail_after = 0, 0, nil
Boss.PrepareMap(D7.BossMap, new_map())
enemy.Dead = true
Boss.OnUpdate()
assert(end_segments == 1 and boxes == 3 and
  EOTA.StoryRuntime.S3Part1Pending == true)
cases = cases + 1

-- Repeat victories retain the existing segment path without replaying S3.
fresh(false)
Boss.PrepareMap(D7.BossMap, new_map())
enemy.Dead = true
Boss.OnUpdate()
assert(end_segments == 1 and boxes == 0 and saves == 0 and
  EOTA.StoryRuntime.S3Part1Pending ~= true)
cases = cases + 1

-- S5 part 1 runs only through the fresh-map hook.  Part 2 marks Seen after
-- cleanup and immediately before the existing atomic EndSegment handoff.
fresh(true)
SV.EOTA.Attempt.DungeonId = D13.Id
assert(StoryState.Ensure() == true)
assert(StoryState.MarkSeen('scene_s4') == true)
local s5map = new_map(D13, false)
Boss.PrepareMap(D13.BossMap, s5map)
local enemy_before = enemy
assert(Boss.OnStoryMapStart(player) == true and boxes == 3 and
  not StoryState.IsSeen('scene_s5') and enemy == enemy_before and
  enemy.Dead == false and speaker_species == 'dragonite')
enemy.Dead = true
Boss.OnUpdate()
assert(boxes == 12 and end_segments == 1 and saves == 0 and
  StoryState.IsSeen('scene_s5') and speaker_species == 'dragonite' and
  SV.EOTA.Meta.AbyssSigilUnlocked == nil)
Boss.OnUpdate()
assert(end_segments == 1)
cases = cases + 1

-- A crash during dialogue is before the flag and therefore before handoff.
fresh(true)
SV.EOTA.Attempt.DungeonId = D13.Id
StoryState.Ensure(); StoryState.MarkSeen('scene_s4')
Boss.PrepareMap(D13.BossMap, new_map(D13, false))
Boss.OnStoryMapStart(player)
fail_after = 5
enemy.Dead = true
local s5_ok = pcall(function() Boss.OnUpdate() end)
assert(not s5_ok and not StoryState.IsSeen('scene_s5') and
  end_segments == 0 and saves == 0)
cases = cases + 1

-- A crash inside EndSegment happens after the in-memory flag, but the sigil
-- still belongs exclusively to later Attempt.Reconcile settlement.
fresh(true)
SV.EOTA.Attempt.DungeonId = D13.Id
StoryState.Ensure(); StoryState.MarkSeen('scene_s4')
Boss.PrepareMap(D13.BossMap, new_map(D13, false))
Boss.OnStoryMapStart(player)
fail_end_segment = true
enemy.Dead = true
s5_ok = pcall(function() Boss.OnUpdate() end)
assert(not s5_ok and StoryState.IsSeen('scene_s5') and
  end_segments == 1 and saves == 0 and
  SV.EOTA.Meta.AbyssSigilUnlocked == nil)
cases = cases + 1

-- The D13 spike adds only the priority-0 story hook after the existing
-- formation/fade/universal events.  It is fresh-first-clear only and nil-safe.
fresh(true)
SV.EOTA.Attempt.DungeonId = D13.Id
local d13map = new_map(D13, false)
local original_enemy = enemy
assert(Boss.PrepareMap(D13.BossMap, d13map) == true)
assert(table.concat(d13map.MapEffect.OnMapStarts.Priorities, ',') ==
  '-15,-10,-5,0')
assert(enemy == original_enemy and enemy.Dead == false and
  d13map.MapTeams.Count == 1 and d13map.ActiveTeam.Players.Count == 1)
assert(Boss.OnStoryMapStart(nil) == false)
assert(Boss.OnStoryMapStart(player) == false and
  EOTA.CampaignBossState.StoryMapStartHandled == true)
assert(Boss.OnStoryMapStart(player) == false)
cases = cases + 1

fresh(true)
SV.EOTA.Attempt.DungeonId = D13.Id
local resumed_map = new_map(D13, true)
assert(Boss.PrepareMap(D13.BossMap, resumed_map) == true and
  #resumed_map.MapEffect.OnMapStarts.Priorities == 3 and
  EOTA.CampaignBossState.StoryMapStartEligible == false)
fresh(false)
SV.EOTA.Attempt.DungeonId = D13.Id
local repeat_map = new_map(D13, false)
assert(Boss.PrepareMap(D13.BossMap, repeat_map) == true and
  #repeat_map.MapEffect.OnMapStarts.Priorities == 3)
cases = cases + 1

-- Direct static-map transitions may expose an empty AssetName even though the
-- transition supplied the correct map name.
fresh(true)
SV.EOTA.Attempt.DungeonId = D13.Id
local direct_map = new_map(D13, false)
direct_map.AssetName = ''
assert(Boss.PrepareMap(D13.BossMap, direct_map) == true)
assert(EOTA.CampaignBossState ~= nil and
  EOTA.CampaignBossState.ZoneId == D13.Id)
cases = cases + 1

EOTA_MODULE_HARNESS_RESULT_JSON = '{' ..
  '"schemaVersion":1,"kind":"story-boss-runtime-v1",' ..
  '"passed":true,"cases":' .. tostring(cases) .. ',' ..
  '"s3Boxes":11,"endSegmentExactlyOnce":true,' ..
  '"simultaneousKoSuppressed":true,"abortLeavesOpen":true,' ..
  '"s5HookOrder":"-15,-10,-5,0","s5HookNoArenaMutation":true,' ..
  '"s5Boxes":12,"s5NoGroundSave":true,"s5CrashWindows":3}'
