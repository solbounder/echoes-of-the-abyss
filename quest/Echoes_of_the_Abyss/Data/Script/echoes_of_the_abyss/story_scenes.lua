local Registry = require 'echoes_of_the_abyss.story_registry'
local StoryDialogue = require 'echoes_of_the_abyss.story_dialogue'
local StoryDirection = require 'echoes_of_the_abyss.story_direction'
local StoryState = require 'echoes_of_the_abyss.story_state'
local IntroState = require 'echoes_of_the_abyss.intro_state'

local StoryScenes = {}

local function rewarded(dungeon_id)
  local values = SV.EOTA.Meta.RewardedDungeons
  for index = 1, #values do
    if values[index] == dungeon_id then return true end
  end
  return false
end

local function show_lines(speaker, emotion, prefix, count)
  for index = 1, count do
    StoryDialogue.Show(speaker, emotion,
      string.format('%s_%03d', prefix, index))
  end
end

local function show_range(speaker, emotion, prefix, first, last)
  for index = first, last do
    StoryDialogue.Show(speaker, emotion,
      string.format('%s_%03d', prefix, index))
  end
end

local STAGES = {
  threshold = {
    Camera = { X = 480, Y = 264 },
    Points = {
      { Name = 'Dusknoir', X = 480, Y = 240, Facing = 'Down' },
      { Name = 'Celebi', X = 448, Y = 272, Facing = 'Right' },
      { Name = 'PLAYER', X = 480, Y = 288, Facing = 'Up' }
    }
  },
  fire = {
    Camera = { X = 416, Y = 368 },
    Points = {
      { Name = 'Celebi', X = 432, Y = 368, Facing = 'Down' },
      { Name = 'PLAYER', X = 408, Y = 400, Facing = 'Up' }
    }
  },
  council = {
    Camera = { X = 408, Y = 368 },
    Points = {
      { Name = 'Xatu', X = 392, Y = 336, Facing = 'Down' },
      { Name = 'Dusknoir', X = 440, Y = 352, Facing = 'Left' },
      { Name = 'Celebi', X = 424, Y = 384, Facing = 'Up' },
      { Name = 'PLAYER', X = 392, Y = 400, Facing = 'Up' }
    }
  },
  rebuild = {
    Camera = { X = 408, Y = 368 },
    Points = {
      { Name = 'Timburr', X = 360, Y = 336, Facing = 'Down' },
      { Name = 'Bidoof', X = 456, Y = 384, Facing = 'Left' },
      { Name = 'Celebi', X = 432, Y = 400, Facing = 'Up' },
      { Name = 'Dusknoir', X = 456, Y = 336, Facing = 'Down' },
      { Name = 'Xatu', X = 408, Y = 320, Facing = 'Down' },
      { Name = 'Duskull', X = 360, Y = 384, Facing = 'Right' },
      { Name = 'PLAYER', X = 408, Y = 416, Facing = 'Up' }
    }
  },
  archive = {
    Camera = { X = 800, Y = 168 },
    Points = {
      { Name = 'Noctowl', X = 800, Y = 128, Facing = 'Down' },
      { Name = 'Xatu', X = 768, Y = 160, Facing = 'Right' },
      { Name = 'Celebi', X = 824, Y = 160, Facing = 'Left' },
      { Name = 'PLAYER', X = 784, Y = 208, Facing = 'Up' }
    }
  },
  garden = {
    Camera = { X = 744, Y = 432 },
    Points = {
      { Name = 'Combee', X = 712, Y = 416, Facing = 'Down' },
      { Name = 'Celebi', X = 784, Y = 416, Facing = 'Down' },
      { Name = 'PLAYER', X = 752, Y = 456, Facing = 'Up' }
    }
  }
}

local function stage(name, participants)
  local definition = STAGES[name]
  assert(definition ~= nil, 'unknown story stage ' .. tostring(name))
  local selected = { PLAYER = true }
  for _, participant in ipairs(participants or {}) do
    selected[participant] = true
  end
  local points = {}
  for _, point in ipairs(definition.Points) do
    if selected[point.Name] then points[#points + 1] = point end
  end
  StoryDirection.Stage(points, definition.Camera)
end

local function focus_cast_on(speaker, cast)
  StoryDirection.Focus(speaker, cast)
end

local function show_cast(prefix, cast, emotions, emotes, first_index, beats)
  local previous_speaker = nil
  for index, speaker in ipairs(cast) do
    if speaker ~= previous_speaker then focus_cast_on(speaker, cast) end
    local beat = beats ~= nil and beats[index] or nil
    StoryDirection.Apply(speaker, beat)
    if emotes ~= nil and emotes[index] ~= nil and
        (beat == nil or beat.Emote == nil) then
      StoryDirection.Emote(speaker, emotes[index], 1)
    end
    StoryDialogue.Show(speaker, emotions ~= nil and emotions[index] or nil,
      string.format('%s_%03d', prefix, (first_index or 1) + index - 1))
    StoryDirection.After(beat)
    previous_speaker = speaker
  end
end

Registry.Register({
  Id = 'scene_s1',
  Kind = 'hub',
  Priority = 100,
  Replayable = true,
  Actors = { 'Dusknoir', 'Celebi' },
  Eligible = function(context)
    return (context.Source == 'GameLoad' or context.Source == 'Enter' or
        context.Source == 'Dusknoir') and
      not IntroState.Get().scene_s1b and
      rewarded('eota_bramble_woods')
  end,
  Run = function()
    stage('threshold', { 'Dusknoir', 'Celebi' })
    show_cast('EOTA_STORY_S1B',
      { 'dusknoir', 'dusknoir', 'dusknoir', 'dusknoir', 'celebi' },
      { 'stern', 'neutral', 'stern', 'solemn', 'Joyous' },
      { nil, nil, nil, 'happy', 'glowing' }, nil, {
        [1] = { PauseBefore = 6 },
        [2] = { PauseBefore = 8 },
        [4] = { PauseBefore = 10, Look = 'Left' },
        [5] = { Step = { X = 8, Y = 0 }, PauseAfter = 8 }
      })
  end,
  AfterComplete = function()
    local changed = IntroState.MarkS1b()
    assert(changed == true, 'S1b was already recorded before completion')
  end
})

Registry.Register({
  Id = 'scene_s3',
  Kind = 'hub',
  Kinds = { boss_victory = true },
  Priority = 75,
  Replayable = true,
  Dungeon = true,
  Actors = { 'Celebi', 'Visitor_Sentret', 'Visitor_Rattata',
    'Visitor_Zigzagoon' },
  Eligible = function(context)
    if context.TriggerKind == 'boss_victory' then
      return context.Entry ~= nil and
        context.Entry.Id == 'eota_snowbound_path' and
        context.FirstClearEligible == true and
        not StoryState.IsSeen('scene_s3') and
        context.Runtime.S3Part1Pending ~= true
    end
    return context.TriggerKind == 'hub' and
      not StoryState.IsSeen('scene_s3') and
      IntroState.Get().scene_s0 and
      rewarded('eota_snowbound_path')
  end,
  ShouldPersist = function(context)
    return context.TriggerKind == 'hub'
  end,
  AfterComplete = function(context)
    if context.TriggerKind == 'boss_victory' then
      context.Runtime.S3Part1Pending = true
    end
  end,
  AfterPersist = function(context)
    context.Runtime.S3Part1Pending = false
    local celebi = CH('Celebi')
    if celebi ~= nil then GROUND:Unhide('Celebi') end
  end,
  Run = function(context)
    local function arena()
      show_cast('EOTA_STORY_S3_ARENA',
        { 'celebi', 'celebi', 'celebi' },
        { 'Joyous', 'Happy', 'Determined' },
        { 'exclaim', 'happy', 'glowing' }, nil, {
          [1] = { Step = { X = 0, Y = 8 }, PauseAfter = 6 },
          [3] = { PauseBefore = 8 }
        })
    end
    local function fire()
      show_cast('EOTA_STORY_S3_FIRE',
        { 'celebi', 'celebi', 'celebi', 'celebi',
          'celebi', 'celebi', 'celebi', 'celebi' },
        { 'Worried', 'Sad', 'Worried', 'Determined',
          'Happy', 'Joyous', 'Happy', 'Joyous' },
        { nil, nil, nil, nil, 'happy', 'glowing', nil, 'happy' }, nil, {
          [1] = { Look = 'Up', PauseBefore = 10 },
          [3] = { PauseBefore = 12, Look = 'Left', PauseAfter = 8 },
          [4] = { Look = 'Down' },
          [6] = { Step = { X = 8, Y = 0 }, PauseAfter = 6 },
          [8] = { PauseBefore = 10 }
        })
    end
    if context.Replay == true then
      stage('fire', { 'Celebi' })
      arena()
      fire()
    elseif context.TriggerKind == 'boss_victory' then
      arena()
    else
      stage('fire', { 'Celebi' })
      fire()
    end
  end
})

Registry.Register({
  Id = 'outline_o4', Kind = 'hub', Priority = 70,
  Replayable = true, Actors = { 'Dusknoir', 'Celebi' },
  Eligible = function(context)
    return (context.Source == 'GameLoad' or context.Source == 'Enter') and
      IntroState.Get().scene_s0 and
      not StoryState.IsSeen('outline_o4') and
      rewarded('eota_flyaway_cliffs')
  end,
  Run = function()
    stage('threshold', { 'Dusknoir', 'Celebi' })
    show_cast('EOTA_STORY_O4',
      { 'dusknoir', 'celebi', 'dusknoir', 'celebi', 'dusknoir',
        'dusknoir', 'celebi', 'dusknoir', 'dusknoir', 'dusknoir' },
      { 'stern', 'Happy', 'neutral', 'Worried', 'stern',
        'solemn', 'Joyous', 'neutral', 'neutral', 'stern' },
      { 'exclaim', nil, nil, 'question', nil, nil, 'happy', nil, nil, nil }, nil, {
        [1] = { PauseBefore = 6 },
        [2] = { Step = { X = 8, Y = 0 } },
        [5] = { PauseBefore = 8 },
        [8] = { PauseBefore = 6 },
        [10] = { Step = { X = 0, Y = 8 }, PauseAfter = 8 }
      })
  end
})

Registry.Register({
  Id = 'outline_o5', Kind = 'hub', Priority = 65,
  Replayable = true, Actors = { 'Celebi' },
  Eligible = function(context)
    return (context.Source == 'GameLoad' or context.Source == 'Enter') and
      StoryState.IsSeen('outline_o4') and
      not StoryState.IsSeen('outline_o5') and
      rewarded('eota_thunderstruck_pass')
  end,
  Run = function()
    stage('fire', { 'Celebi' })
    show_cast('EOTA_STORY_O5',
      { 'celebi', 'celebi', 'celebi', 'celebi', 'celebi',
        'celebi', 'celebi', 'celebi', 'celebi', 'celebi' },
      { 'Joyous', 'Surprised', 'Worried', 'Worried', 'Worried',
        'Determined', 'Normal', 'Happy', 'Joyous', 'Determined' },
      { 'happy', 'shock', nil, nil, nil, nil, nil, 'happy', nil, 'glowing' }, nil, {
        [1] = { Step = { X = -8, Y = 0 } },
        [3] = { Look = 'Left', PauseBefore = 8 },
        [5] = { PauseBefore = 8, Look = 'Up' },
        [6] = { Look = 'Down' },
        [10] = { Step = { X = 8, Y = 0 }, PauseAfter = 8 }
      })
  end
})

Registry.Register({
  Id = 'outline_o6', Kind = 'hub', Priority = 60,
  Replayable = true, Actors = { 'Xatu', 'Dusknoir' },
  Eligible = function(context)
    return (context.Source == 'GameLoad' or context.Source == 'Enter') and
      StoryState.IsSeen('outline_o5') and
      not StoryState.IsSeen('outline_o6') and
      rewarded('eota_thunderstruck_pass')
  end,
  Run = function()
    stage('council', { 'Xatu', 'Dusknoir' })
    show_cast('EOTA_STORY_O6',
      { 'xatu', 'xatu', 'xatu', 'xatu', 'xatu',
        'xatu', 'xatu', 'xatu', 'xatu', 'dusknoir' },
      { 'concerned', 'omen', 'concerned', 'neutral', 'concerned',
        'neutral', 'omen', 'warm', 'concerned', 'solemn' },
      { 'exclaim', nil, nil, nil, nil, nil, 'glowing', nil, nil, nil }, nil, {
        [3] = { Look = 'Up', PauseBefore = 10 },
        [4] = { PauseBefore = 8 },
        [6] = { Look = 'Down' },
        [9] = { Step = { X = 0, Y = 8 } },
        [10] = { PauseBefore = 8, Step = { X = -8, Y = 0 } }
      })
  end
})

Registry.Register({
  Id = 'outline_o8', Kind = 'hub', Priority = 55,
  Replayable = true, Actors = { 'Dusknoir', 'Celebi' },
  Eligible = function(context)
    return (context.Source == 'GameLoad' or context.Source == 'Enter') and
      StoryState.IsSeen('scene_s3') and
      not StoryState.IsSeen('outline_o8') and
      rewarded('eota_snowbound_path')
  end,
  Run = function()
    stage('threshold', { 'Dusknoir', 'Celebi' })
    show_cast('EOTA_STORY_O8',
      { 'dusknoir', 'dusknoir', 'dusknoir', 'dusknoir', 'dusknoir',
        'dusknoir', 'dusknoir', 'celebi', 'celebi', 'dusknoir' },
      { 'stern', 'neutral', 'stern', 'solemn', 'neutral',
        'solemn', 'stern', 'Joyous', 'Happy', 'stern' },
      { nil, nil, nil, nil, nil, nil, nil, 'happy', nil, nil }, nil, {
        [1] = { PauseBefore = 6 },
        [4] = { PauseBefore = 8, Look = 'Left' },
        [7] = { Look = 'Down', Step = { X = 0, Y = 8 } },
        [8] = { Step = { X = 8, Y = 0 } },
        [10] = { PauseBefore = 8 }
      })
  end
})

Registry.Register({
  Id = 'outline_o9', Kind = 'hub', Priority = 50,
  Replayable = true, Actors = { 'Timburr', 'Bidoof', 'Celebi' },
  Eligible = function(context)
    return (context.Source == 'GameLoad' or context.Source == 'Enter') and
      StoryState.IsSeen('outline_o8') and
      not StoryState.IsSeen('outline_o9') and
      rewarded('eota_treacherous_mountain')
  end,
  Run = function()
    stage('rebuild', { 'Timburr', 'Bidoof', 'Celebi' })
    show_cast('EOTA_STORY_O9',
      { 'timburr', 'bidoof', 'bidoof', 'bidoof', 'timburr', 'timburr',
        'celebi', 'celebi', 'bidoof', 'celebi', 'celebi' },
      { 'fired_up', 'eager', 'welcome', 'proud', 'proud', 'ready',
        'Happy', 'Happy', 'eager', 'Joyous', 'Happy' },
      { 'exclaim', 'happy', nil, nil, 'glowing', nil,
        'happy', nil, nil, 'glowing', nil }, nil, {
        [1] = { PauseBefore = 6 },
        [2] = { Step = { X = -8, Y = 0 } },
        [5] = { Step = { X = 8, Y = 0 } },
        [7] = { Look = 'Up', PauseBefore = 6 },
        [9] = { Step = { X = 0, Y = -8 } },
        [11] = { PauseBefore = 8 }
      })
  end
})

Registry.Register({
  Id = 'outline_o10', Kind = 'hub', Priority = 45,
  Replayable = true, Actors = { 'Noctowl', 'Xatu', 'Celebi' },
  Eligible = function(context)
    return (context.Source == 'GameLoad' or context.Source == 'Enter') and
      StoryState.IsSeen('outline_o9') and
      not StoryState.IsSeen('outline_o10') and
      rewarded('eota_relic_tower')
  end,
  Run = function()
    if CH('Noctowl') ~= nil then GROUND:Unhide('Noctowl') end
    stage('archive', { 'Noctowl', 'Xatu', 'Celebi' })
    show_cast('EOTA_STORY_O10',
      { 'noctowl', 'noctowl', 'noctowl', 'noctowl', 'noctowl',
        'xatu', 'xatu', 'xatu', 'celebi', 'celebi' },
      { 'focused', 'focused', 'concerned', 'focused', 'concerned',
        'omen', 'concerned', 'neutral', 'Worried', 'Sad' },
      { 'exclaim', nil, nil, nil, nil, 'glowing', nil, nil, 'sweatdrop', nil }, nil, {
        [1] = { PauseBefore = 8 },
        [3] = { PauseBefore = 8, Look = 'Left' },
        [5] = { Look = 'Down' },
        [6] = { PauseBefore = 10 },
        [9] = { Step = { X = -8, Y = 0 } },
        [10] = { PauseBefore = 8 }
      })
  end
})

Registry.Register({
  Id = 'outline_o11', Kind = 'hub', Priority = 40,
  Replayable = true, Actors = { 'Combee', 'Celebi' },
  Eligible = function(context)
    return (context.Source == 'GameLoad' or context.Source == 'Enter') and
      StoryState.IsSeen('outline_o10') and
      not StoryState.IsSeen('outline_o11') and
      rewarded('eota_moonlit_courtyard')
  end,
  Run = function()
    if CH('Combee') ~= nil then GROUND:Unhide('Combee') end
    stage('garden', { 'Combee', 'Celebi' })
    StoryDirection.Look('Celebi', 'Up')
    show_range('celebi', 'Worried', 'EOTA_STORY_O11', 1, 4)
    StoryDirection.Look('Celebi', 'Down')
    StoryDirection.Step('Celebi', -8, 0, 2)
    local answer = StoryDialogue.Choose('EOTA_STORY_O11_QUESTION', {
      'EOTA_STORY_O11_ANSWER_1', 'EOTA_STORY_O11_ANSWER_2',
      'EOTA_STORY_O11_ANSWER_3'
    }, 1)
    StoryDirection.Emote('Celebi', answer == 3 and 'question' or 'happy', 1)
    StoryDialogue.Show('celebi', 'Worried',
      'EOTA_STORY_O11_REPLY_' .. tostring(answer))
    local cast = { 'combee', 'combee', 'combee', 'combee', 'celebi',
      'celebi', 'celebi', 'combee', 'celebi' }
    local emotions = { 'welcome', 'pleased', 'neutral', 'pleased', 'Happy',
      'Joyous', 'Happy', 'pleased', 'Joyous' }
    local emotes = { 'exclaim', nil, nil, 'happy', nil,
      'happy', nil, nil, 'glowing' }
    show_cast('EOTA_STORY_O11', cast, emotions, emotes, 5, {
      [1] = { Step = { X = 0, Y = 8 } },
      [4] = { PauseBefore = 6 },
      [5] = { PauseBefore = 6, Look = 'Left' },
      [8] = { Step = { X = -8, Y = 0 } },
      [9] = { PauseBefore = 8 }
    })
  end
})

Registry.Register({
  Id = 'outline_o12', Kind = 'hub', Priority = 35,
  Replayable = true, Actors = { 'Celebi', 'Dusknoir' },
  Eligible = function(context)
    return (context.Source == 'GameLoad' or context.Source == 'Enter') and
      StoryState.IsSeen('outline_o11') and
      not StoryState.IsSeen('outline_o12') and
      rewarded('eota_secret_garden')
  end,
  Run = function()
    stage('threshold', { 'Celebi', 'Dusknoir' })
    show_cast('EOTA_STORY_O12',
      { 'celebi', 'celebi', 'celebi', 'celebi', 'dusknoir',
        'celebi', 'celebi', 'dusknoir', 'celebi', 'celebi' },
      { 'Happy', 'Happy', 'Normal', 'Joyous', 'solemn',
        'Happy', 'Normal', 'neutral', 'Happy', 'Joyous' },
      { 'happy', nil, nil, 'glowing', nil, nil, nil, nil, nil, 'happy' }, nil, {
        [1] = { Step = { X = 8, Y = 0 } },
        [4] = { PauseBefore = 6 },
        [5] = { Look = 'Left', PauseBefore = 8 },
        [6] = { Look = 'Up' },
        [8] = { Step = { X = 0, Y = 8 } },
        [10] = { Look = 'Down', PauseAfter = 8 }
      })
  end
})

Registry.Register({
  Id = 'scene_s4', Kind = 'hub', Kinds = { expedition = true },
  Priority = 34, Replayable = true,
  Actors = { 'Dusknoir', 'Xatu', 'Celebi' },
  Eligible = function(context)
    if not StoryState.IsSeen('outline_o12') or
        StoryState.IsSeen('scene_s4') then return false end
    if context.TriggerKind == 'expedition' then return true end
    return context.Source == 'GameLoad' or context.Source == 'Enter'
  end,
  Run = function()
    stage('council', { 'Dusknoir', 'Xatu', 'Celebi' })
    show_cast('EOTA_STORY_S4',
      { 'dusknoir', 'dusknoir', 'dusknoir', 'celebi', 'celebi',
        'celebi', 'celebi', 'xatu', 'dusknoir', 'celebi',
        'celebi', 'celebi', 'dusknoir' },
      { 'solemn', 'solemn', 'stern', 'Surprised', 'Worried',
        'Sad', 'Worried', 'concerned', 'solemn', 'Sad',
        'Worried', 'Determined', 'stern' },
      { nil, nil, 'exclaim', 'shock', nil, nil, nil, 'glowing',
        nil, nil, nil, 'glowing', nil }, nil, {
        [1] = { PauseBefore = 8 },
        [3] = { PauseBefore = 12, Step = { X = -8, Y = 0 } },
        [4] = { Step = { X = -8, Y = -8 } },
        [5] = { Look = 'Left', PauseBefore = 8 },
        [6] = { Look = 'Up', PauseBefore = 10 },
        [8] = { PauseBefore = 10, Look = 'Left' },
        [10] = { Look = 'Down' },
        [11] = { Step = { X = 8, Y = 0 } },
        [12] = { Look = 'Up', PauseBefore = 8 },
        [13] = { Step = { X = 0, Y = 8 }, PauseAfter = 10 }
      })
  end,
  AfterComplete = function()
    IntroState.SetCelebiStage(2)
  end
})

Registry.Register({
  Id = 'scene_s5', Kind = 'boss_victory', Kinds = { boss_start = true },
  Priority = 30, Replayable = true, Dungeon = true,
  SaveOnPersist = false, Actors = {},
  Eligible = function(context)
    return context.Entry ~= nil and
      context.Entry.Id == 'eota_guildmaster_trail' and
      StoryState.IsSeen('scene_s4') and
      not StoryState.IsSeen('scene_s5')
  end,
  ShouldPersist = function(context)
    return context.TriggerKind == 'boss_victory'
  end,
  Run = function(context)
    if context.Replay == true then
      show_lines('guildmaster', 'Determined', 'EOTA_STORY_S5_PRE', 3)
      show_lines('guildmaster', 'Normal', 'EOTA_STORY_S5_POST', 9)
    elseif context.TriggerKind == 'boss_start' then
      StoryDirection.Pause(12)
      show_lines('guildmaster', 'Determined', 'EOTA_STORY_S5_PRE', 3)
    else
      StoryDirection.Pause(12)
      show_lines('guildmaster', 'Normal', 'EOTA_STORY_S5_POST', 9)
    end
  end
})

Registry.Register({
  Id = 'scene_s6', Kind = 'hub', Priority = 25,
  Replayable = true,
  Actors = { 'Xatu', 'Dusknoir', 'Celebi', 'Timburr', 'Duskull',
    'Visitor_Sentret', 'Visitor_Rattata', 'Visitor_Zigzagoon',
    'Builder_Machop', 'Builder_Geodude', 'Builder_Diglett',
    'Garden_Budew', 'Garden_Bellossom', 'Garden_Sunflora',
    'Resident_Marill', 'Resident_Skitty', 'Resident_Togetic' },
  Eligible = function(context)
    return (context.Source == 'GameLoad' or context.Source == 'Enter') and
      StoryState.IsSeen('scene_s5') and
      not StoryState.IsSeen('scene_s6') and
      SV.EOTA.Meta.AbyssSigilUnlocked == true and
      rewarded('eota_guildmaster_trail')
  end,
  Run = function()
    stage('rebuild', { 'Xatu', 'Dusknoir', 'Celebi', 'Timburr', 'Duskull' })
    show_cast('EOTA_STORY_S6',
      { 'timburr', 'dusknoir', 'dusknoir', 'dusknoir', 'dusknoir',
        'celebi', 'celebi', 'xatu' },
      { 'fired_up', 'stern', 'solemn', 'solemn', 'neutral',
        'Surprised', 'Joyous', 'warm' },
      { 'exclaim', nil, nil, nil, nil, 'shock', 'happy', 'glowing' }, nil, {
        [1] = { PauseBefore = 6 },
        [2] = { Step = { X = -8, Y = 0 } },
        [4] = { PauseBefore = 8, Look = 'Left' },
        [5] = { PauseBefore = 8 },
        [6] = { Step = { X = -8, Y = 0 }, PauseBefore = 10 },
        [7] = { PauseBefore = 8 },
        [8] = { Step = { X = 0, Y = 8 } }
      })
    local facilities = SV.EOTA.Meta.FacilityLevels
    if facilities ~= nil and tonumber(facilities.Bank) > 0 then
      StoryDirection.Step('Duskull', 0, -8, 2)
      StoryDirection.Emote('Duskull', 'sweating', 1)
      show_lines('duskull', 'delighted', 'EOTA_STORY_S6_DUSKULL', 2)
    end
    StoryDirection.Pause(8)
    StoryDialogue.Show('dusknoir', 'stern', 'EOTA_STORY_S6_009')
    StoryDirection.Step('Xatu', 0, 8, 2)
    StoryDialogue.Show('xatu', 'warm', 'EOTA_STORY_S6_010')
    StoryDirection.Emote('Xatu', 'glowing', 2)
    StoryDialogue.Show('xatu', 'omen', 'EOTA_STORY_S6_011')
  end,
  AfterComplete = function()
    IntroState.SetCelebiStage(3)
  end
})

StoryScenes.Count = #Registry.Entries
return StoryScenes
