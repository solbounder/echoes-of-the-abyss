Direction = { Up = 0, Down = 1, Left = 2, Right = 3 }
Gender = { Unknown = 0 }
EOTA = {}

local actors = {
  PLAYER = {
    Position = { X = 10, Y = 20 }, Direction = Direction.Right,
    EntEnabled = true, CollisionDisabled = false
  },
  Celebi = {
    Position = { X = 30, Y = 40 }, Direction = Direction.Up,
    EntEnabled = false, CollisionDisabled = false
  },
  Dusknoir = {
    Position = { X = 50, Y = 60 }, Direction = Direction.Left,
    EntEnabled = true, CollisionDisabled = true
  }
}

CH = function(name) return actors[name] end

local teleports, moves, animated_turns, observer_turns = 0, 0, 0, 0
local emotes, animations, waits, camera_moves = 0, 0, 0, 0
local fade_outs, fade_ins, front_fades = 0, 0, 0
local cutscene = false

GROUND = {
  TeleportTo = function(_, character, x, y, direction)
    character.Position.X, character.Position.Y = x, y
    character.Direction = direction
    teleports = teleports + 1
  end,
  MoveToPosition = function(_, character, x, y)
    assert(character.CollisionDisabled == true,
      'directed movement must disable collision for the staged step')
    character.Position.X, character.Position.Y = x, y
    moves = moves + 1
  end,
  CharTurnToCharAnimated = function()
    animated_turns = animated_turns + 1
  end,
  CharTurnToChar = function()
    observer_turns = observer_turns + 1
  end,
  CharSetEmote = function() emotes = emotes + 1 end,
  CharSetAnim = function(_, character, animation, loop)
    character.Animation, character.AnimationLoops = animation, loop
    animations = animations + 1
  end,
  Unhide = function(_, name) actors[name].EntEnabled = true end,
  Hide = function(_, name) actors[name].EntEnabled = false end
}

GAME = {
  FadeOut = function() fade_outs = fade_outs + 1 end,
  FadeIn = function() fade_ins = fade_ins + 1 end,
  FadeInFront = function() front_fades = front_fades + 1 end,
  WaitFrames = function() waits = waits + 1 end,
  MoveCamera = function() camera_moves = camera_moves + 1 end,
  CutsceneMode = function(_, value) cutscene = value end
}

UI = {
  SetAutoFinish = function() end,
  ResetSpeaker = function() end
}

local StoryDirection = require 'echoes_of_the_abyss.story_direction'
local StoryScene = require 'echoes_of_the_abyss.story_scene'

local original = {}
for name, character in pairs(actors) do
  original[name] = {
    X = character.Position.X, Y = character.Position.Y,
    Direction = character.Direction, Enabled = character.EntEnabled,
    CollisionDisabled = character.CollisionDisabled
  }
end

local context = StoryScene.Begin({
  Actors = { 'Celebi', 'Dusknoir' }
}, { TriggerKind = 'hub' })
assert(cutscene == true and StoryDirection.WasStaged() == false)

StoryDirection.Stage({
  { Name = 'Celebi', X = 100, Y = 110, Facing = 'Down' },
  { Name = 'Dusknoir', X = 140, Y = 110, Facing = 'Left' },
  { Name = 'PLAYER', X = 120, Y = 150, Facing = 'Up' }
}, { X = 120, Y = 120, Frames = 1 })
assert(StoryDirection.WasStaged() == true and actors.Celebi.EntEnabled == true)
assert(actors.PLAYER.Position.X == 120 and actors.Celebi.Direction == Direction.Down)

StoryDirection.Focus('celebi', { 'celebi', 'dusknoir' })
StoryDirection.Apply('celebi', {
  PauseBefore = 8,
  Step = { X = 8, Y = -4, Speed = 2 },
  Look = 'Left',
  Emote = 'happy'
})
StoryDirection.Animate('celebi', 'Strike', 10)
StoryDirection.After({ PauseAfter = 6 })
assert(actors.Celebi.Position.X == 108 and actors.Celebi.Position.Y == 106)
assert(actors.Celebi.Direction == Direction.Left)
assert(actors.Celebi.CollisionDisabled == false)
assert(actors.Celebi.Animation == 'Idle' and actors.Celebi.AnimationLoops == true)

StoryScene.Finalize(context)
assert(cutscene == false and StoryDirection.WasStaged() == true)
for name, expected in pairs(original) do
  local actual = actors[name]
  assert(actual.Position.X == expected.X and actual.Position.Y == expected.Y)
  assert(actual.Direction == expected.Direction)
  assert(actual.EntEnabled == expected.Enabled)
  assert(actual.CollisionDisabled == expected.CollisionDisabled)
end
assert(fade_outs == 2 and fade_ins == 2 and front_fades == 1)
assert(camera_moves == 2 and teleports >= 7 and moves == 1)
assert(animated_turns == 2 and observer_turns == 1)
assert(emotes == 1 and animations == 2 and waits >= 4)

EOTA_MODULE_HARNESS_RESULT_JSON = '{' ..
  '"schemaVersion":1,"kind":"story-direction-v1",' ..
  '"passed":true,"cases":1,"staged":true,"restored":true,' ..
  '"animatedTurns":' .. tostring(animated_turns) .. ',' ..
  '"moves":' .. tostring(moves) .. ',' ..
  '"cameraMoves":' .. tostring(camera_moves) .. '}'
