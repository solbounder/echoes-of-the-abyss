local StoryDialogue = require 'echoes_of_the_abyss.story_dialogue'
local StoryDirection = require 'echoes_of_the_abyss.story_direction'

local StoryScene = {}

local function capture_actor(name)
  local actor = CH(name)
  if actor == nil then return nil end
  return {
    Name = name,
    X = actor.Position.X,
    Y = actor.Position.Y,
    Direction = actor.Direction,
    Enabled = actor.EntEnabled == true,
    CollisionDisabled = actor.CollisionDisabled
  }
end

function StoryScene.Begin(entry, execution)
  StoryDirection.Reset()
  local trigger = execution ~= nil and execution.TriggerKind or nil
  local context = { Actors = {}, Dungeon = entry.Dungeon == true and
    (trigger == 'boss_start' or trigger == 'boss_victory') }
  if context.Dungeon then
    GAME:CutsceneMode(true)
    return context
  end
  local names = { 'PLAYER' }
  for index = 1, #(entry.Actors or {}) do names[#names + 1] = entry.Actors[index] end
  local seen = {}
  for index = 1, #names do
    if not seen[names[index]] then
      seen[names[index]] = true
      local actor = capture_actor(names[index])
      if actor ~= nil then context.Actors[#context.Actors + 1] = actor end
    end
  end
  GAME:CutsceneMode(true)
  return context
end

function StoryScene.Finalize(context, options)
  options = options or {}
  if context.Dungeon then
    StoryDialogue.Reset()
    GAME:CutsceneMode(false)
    return
  end
  if StoryDirection.WasStaged() and GAME.FadeOut ~= nil then
    GAME:FadeOut(false, 10)
  end
  for index = 1, #context.Actors do
    local saved = context.Actors[index]
    local actor = CH(saved.Name)
    if actor ~= nil then
      GROUND:TeleportTo(actor, saved.X, saved.Y, saved.Direction)
      actor.CollisionDisabled = saved.CollisionDisabled
      if saved.Enabled then GROUND:Unhide(saved.Name) else GROUND:Hide(saved.Name) end
    end
  end
  StoryDialogue.Reset()
  GAME:MoveCamera(0, 0, 1, true)
  GAME:FadeInFront(1)
  if not options.KeepFaded then GAME:FadeIn(1) end
  GAME:CutsceneMode(false)
end

return StoryScene
