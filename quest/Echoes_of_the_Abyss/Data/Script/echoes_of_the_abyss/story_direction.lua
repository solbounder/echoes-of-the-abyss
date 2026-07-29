local StoryDirection = {}

local ACTOR_NAMES = {
  celebi = 'Celebi', dusknoir = 'Dusknoir', xatu = 'Xatu',
  timburr = 'Timburr', bidoof = 'Bidoof', noctowl = 'Noctowl',
  combee = 'Combee', duskull = 'Duskull', guildmaster = nil
}

local staged = false

local function actor(value)
  if value == nil then return nil end
  local name = ACTOR_NAMES[value] or value
  return CH(name)
end

local function facing(value, fallback)
  if value == nil then return fallback end
  local directions = rawget(_G, 'Direction')
  if type(value) == 'string' and directions ~= nil and
      directions[value] ~= nil then
    return directions[value]
  end
  return value
end

function StoryDirection.Reset()
  staged = false
end

function StoryDirection.WasStaged()
  return staged
end

function StoryDirection.Stage(points, camera)
  assert(type(points) == 'table', 'story stage points are required')
  if GAME.FadeOut ~= nil then GAME:FadeOut(false, 10) end
  for _, point in ipairs(points) do
    local character = actor(point.Name)
    if character ~= nil then
      if point.Visible ~= false and GROUND.Unhide ~= nil then
        GROUND:Unhide(ACTOR_NAMES[point.Name] or point.Name)
      end
      GROUND:TeleportTo(character, point.X, point.Y,
        facing(point.Facing, character.Direction))
    end
  end
  if camera ~= nil and GAME.MoveCamera ~= nil then
    GAME:MoveCamera(camera.X, camera.Y, camera.Frames or 1, false)
  end
  if GAME.FadeIn ~= nil then GAME:FadeIn(10) end
  if GAME.WaitFrames ~= nil then GAME:WaitFrames(8) end
  staged = true
end

function StoryDirection.Focus(speaker, cast)
  local speaker_actor = actor(speaker)
  if speaker_actor == nil then return end
  local player = actor('PLAYER')
  if player ~= nil then
    if GROUND.CharTurnToCharAnimated ~= nil then
      GROUND:CharTurnToCharAnimated(player, speaker_actor, 4)
      GROUND:CharTurnToCharAnimated(speaker_actor, player, 4)
    elseif GROUND.CharTurnToChar ~= nil then
      GROUND:CharTurnToChar(player, speaker_actor)
      GROUND:CharTurnToChar(speaker_actor, player)
    end
  end
  if GROUND.CharTurnToChar == nil then return end
  local focused = {}
  for _, observer in ipairs(cast or {}) do
    local observer_name = ACTOR_NAMES[observer] or observer
    if observer_name ~= nil and not focused[observer_name] then
      focused[observer_name] = true
      local observer_actor = actor(observer_name)
      if observer_actor ~= nil and observer_actor ~= speaker_actor then
        GROUND:CharTurnToChar(observer_actor, speaker_actor)
      end
    end
  end
end

function StoryDirection.Emote(name, emote, cycles)
  local character = actor(name)
  if character ~= nil and emote ~= nil and GROUND.CharSetEmote ~= nil then
    GROUND:CharSetEmote(character, emote, cycles or 1)
  end
end

function StoryDirection.Pause(frames)
  if frames ~= nil and frames > 0 and GAME.WaitFrames ~= nil then
    GAME:WaitFrames(frames)
  end
end

function StoryDirection.Look(name, direction)
  local character = actor(name)
  if character == nil then return end
  GROUND:TeleportTo(character, character.Position.X, character.Position.Y,
    facing(direction, character.Direction))
end

function StoryDirection.Step(name, delta_x, delta_y, speed)
  local character = actor(name)
  if character == nil or GROUND.MoveToPosition == nil then return end
  local collision_disabled = character.CollisionDisabled
  character.CollisionDisabled = true
  GROUND:MoveToPosition(character, character.Position.X + (delta_x or 0),
    character.Position.Y + (delta_y or 0), false, speed or 2)
  character.CollisionDisabled = collision_disabled
end

function StoryDirection.Animate(name, animation, frames)
  local character = actor(name)
  if character == nil or animation == nil or GROUND.CharSetAnim == nil then
    return
  end
  GROUND:CharSetAnim(character, animation, false)
  StoryDirection.Pause(frames or 12)
  GROUND:CharSetAnim(character, 'Idle', true)
end

function StoryDirection.Apply(name, beat)
  beat = beat or {}
  StoryDirection.Pause(beat.PauseBefore)
  if beat.Look ~= nil then StoryDirection.Look(name, beat.Look) end
  if beat.Step ~= nil then
    StoryDirection.Step(name, beat.Step.X, beat.Step.Y, beat.Step.Speed)
  end
  if beat.Animation ~= nil then
    StoryDirection.Animate(name, beat.Animation, beat.AnimationFrames)
  end
  if beat.Emote ~= nil then
    StoryDirection.Emote(name, beat.Emote, beat.EmoteCycles)
  end
end

function StoryDirection.After(beat)
  StoryDirection.Pause(beat ~= nil and beat.PauseAfter or nil)
end

return StoryDirection
