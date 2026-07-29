local Registry = require 'echoes_of_the_abyss.story_registry'
local StoryDialogue = require 'echoes_of_the_abyss.story_dialogue'
local StoryScene = require 'echoes_of_the_abyss.story_scene'
local StoryState = require 'echoes_of_the_abyss.story_state'
local IntroState = require 'echoes_of_the_abyss.intro_state'
local Campaign = require 'echoes_of_the_abyss.campaign'
require 'echoes_of_the_abyss.story_scenes'

local Story = {}

Story.CELEBI_POSTS = {
  { X = 368, Y = 281, Direction = 'Down' },
  { X = 416, Y = 560, Direction = 'Left' },
  { X = 720, Y = 368, Direction = 'Left' },
  { X = 576, Y = 576, Direction = 'Up' }
}

function Story.CelebiPost()
  local completed = Campaign.CompletedCount()
  local post = Story.CELEBI_POSTS[(completed % #Story.CELEBI_POSTS) + 1]
  local directions = rawget(_G, 'Direction')
  return {
    X = post.X,
    Y = post.Y,
    Direction = directions ~= nil and directions[post.Direction] or post.Direction
  }
end

local function runtime()
  EOTA.StoryRuntime = EOTA.StoryRuntime or {
    HubActive = false,
    HubToken = 0,
    ReadyToken = nil,
    HubUsed = false,
    Queued = nil,
    Running = false,
    BossHandoff = false
  }
  return EOTA.StoryRuntime
end

local function safe_to_start()
  local state = runtime()
  if not state.HubActive or state.ReadyToken ~= state.HubToken then return false end
  local ok, err = StoryState.Ensure()
  if not ok then
    PrintInfo('[EOTA] story_start_rejected detail=' .. tostring(err))
    return false
  end
  local meta = SV.EOTA.Meta
  if meta == nil or meta.IntroCompleted ~= true or
      meta.OnboardingVersion == nil or meta.OnboardingVersion < 1 then
    return false
  end
  if SV.EOTA.Attempt ~= nil or meta.Recruitment.PendingReveal ~= nil or
      meta.Construction.PendingReveal ~= nil then
    return false
  end
  if EOTA.StateMigrationNeedsSave == true or EOTA.HubNeedsSave == true or
      EOTA.PendingItemRecoveryReport ~= nil or
      EOTA.PendingRevealReconcileActive == true then
    return false
  end
  if _MENU ~= nil and tonumber(_MENU.MenuCount) > 0 then return false end
  return true
end

local function complete_entry(entry, replay, execution)
  execution = execution or {}
  local context = StoryScene.Begin(entry, execution)
  local watched = replay == true or StoryDialogue.ShouldWatch()
  execution.Replay = replay == true
  execution.Id = entry.Id
  if watched then entry.Run(execution) end
  StoryScene.Finalize(context)

  if replay ~= true and entry.AfterComplete ~= nil then
    entry.AfterComplete(execution)
  end
  local persist = entry.PersistOnComplete ~= false
  if entry.ShouldPersist ~= nil then persist = entry.ShouldPersist(execution) end
  local saved = replay ~= true and persist and entry.SaveOnPersist ~= false
  if replay ~= true and persist then
    local changed = StoryState.MarkSeen(entry.Id)
    assert(changed == true, 'completed story chapter was already marked ' .. entry.Id)
    if saved then GAME:GroundSave() end
    if entry.AfterPersist ~= nil then entry.AfterPersist(execution) end
  end
  PrintInfo('[EOTA] story_complete id=' .. entry.Id ..
    ' watched=' .. tostring(watched) .. ' replay=' .. tostring(replay == true) ..
    ' cleanup=true saved=' ..
    tostring(saved))
  return watched
end

local function queue_hub_entry(source)
  local state = runtime()
  if state.Running or state.Queued ~= nil or state.HubUsed then return nil end
  local entry = Registry.Select('hub', {
    Source = source,
    TriggerKind = 'hub',
    HubToken = state.HubToken,
    Runtime = state,
    Story = StoryState.Snapshot()
  })
  if entry == nil then return nil end
  state.Queued = entry
  state.HubUsed = true
  PrintInfo('[EOTA] story_queued id=' .. entry.Id .. ' source=' .. tostring(source) ..
    ' hub_token=' .. tostring(state.HubToken))
  return entry.Id
end

function Story.OnHubReady(source)
  assert(type(source) == 'string' and source ~= '',
    'story hub source is required')
  local state = runtime()
  if source == 'Init' then
    state.HubActive = true
    state.HubToken = state.HubToken + 1
    state.ReadyToken = nil
    state.HubUsed = false
    state.Queued = nil
    return nil
  elseif not state.HubActive then
    state.HubActive = true
    state.HubToken = state.HubToken + 1
    state.ReadyToken = nil
    state.HubUsed = false
  end
  if source == 'Enter' then state.ReadyToken = state.HubToken end
  return queue_hub_entry(source)
end

function Story.Update()
  local state = runtime()
  if state.Running or state.Queued == nil or not safe_to_start() then return false end
  local entry = state.Queued
  state.Queued = nil
  state.Running = true
  EOTA.StoryCoroutine = TASK:BranchCoroutine(function()
    GAME:WaitFrames(1)
    if not safe_to_start() then
      state.Queued = entry
      state.Running = false
      EOTA.StoryCoroutine = nil
      return
    end
    complete_entry(entry, false, {
      Source = 'QueuedHub', TriggerKind = 'hub', Runtime = state
    })
    state.Running = false
    EOTA.StoryCoroutine = nil
  end)
  return true
end

function Story.BeforeExpedition(dungeon_id)
  assert(type(dungeon_id) == 'string' and dungeon_id ~= '',
    'story expedition dungeon ID is required')
  local state = runtime()
  if state.Running then return false end
  local completed_queued = false
  if state.Queued ~= nil and safe_to_start() then
    local queued = state.Queued
    state.Queued = nil
    state.Running = true
    complete_entry(queued, false, {
      Source = 'BeforeExpeditionQueue', TriggerKind = 'hub', Runtime = state
    })
    state.Running = false
    completed_queued = true
  end
  -- A queued return chapter owns this dispatcher call.  Selecting again after
  -- it persisted could chain a newly unlocked expedition chapter (notably
  -- O12 -> S4) into the same interaction.
  local entry = nil
  if not completed_queued and not state.HubUsed then
    entry = Registry.Select('expedition', {
      DungeonId = dungeon_id,
      TriggerKind = 'expedition',
      HubToken = state.HubToken,
      Runtime = state,
      Story = StoryState.Snapshot()
    })
  end
  if entry ~= nil then
    state.Running = true
    complete_entry(entry, false, {
      DungeonId = dungeon_id, TriggerKind = 'expedition', Runtime = state
    })
    state.Running = false
    state.HubUsed = true
  end
  state.HubActive = false
  state.ReadyToken = nil
  return completed_queued or entry ~= nil
end

function Story.TalkActor(name, activator)
  assert(name == 'Dusknoir' or name == 'Celebi',
    'unknown story actor ' .. tostring(name))
  local state = runtime()
  local already_queued = state.Queued ~= nil
  local queued = Story.OnHubReady(name)
  if already_queued or queued ~= nil or state.Queued ~= nil then return true end

  local actor = CH(name)
  if actor == nil then return false end
  if activator ~= nil then GROUND:CharTurnToChar(actor, activator) end
  if name == 'Dusknoir' then
    local phase = math.max(0, math.min(4, StoryState.CampaignPhase()))
    EOTA.DusknoirAmbientCursor = ((EOTA.DusknoirAmbientCursor or 0) % 4) + 1
    StoryDialogue.Show('dusknoir', 'stern',
      'EOTA_DUSKNOIR_AMBIENT_' .. tostring(phase) .. '_' ..
        tostring(EOTA.DusknoirAmbientCursor))
    return true
  end

  local intro = IntroState.Get()
  if not intro.intro_seen then return false end
  local completed = Campaign.CompletedCount()
  if completed > 0 then
    StoryDialogue.Show('celebi', completed == #Campaign.DUNGEONS and
      'Joyous' or 'Happy', string.format('EOTA_CELEBI_CLEAR_%02d', completed))
    return true
  end
  local target = Campaign.DeepestUnlockedIncomplete()
  if target == nil then
    StoryDialogue.Show('celebi', 'Happy', 'EOTA_CELEBI_GUIDE_POSTGAME')
    return true
  end
  local key = string.format('EOTA_CELEBI_GUIDE_%02d', target.Index)
  if target.Index == 13 and intro.celebi_stage >= 2 then
    key = key .. '_REVEALED'
  end
  StoryDialogue.Show('celebi', target.Index >= 7 and 'Worried' or 'Happy', key)
  return true
end

function Story.OnBossMapStart(entry, map, user)
  if entry == nil or map == nil then return false end
  local state = runtime()
  state.BossHandoff = false
  if user == nil then return false end
  local scene = Registry.Select('boss_start', {
    Entry = entry,
    Map = map,
    User = user,
    TriggerKind = 'boss_start',
    Runtime = state,
    Story = StoryState.Snapshot()
  })
  if scene == nil then return false end
  complete_entry(scene, false, {
    Entry = entry, Map = map, User = user,
    TriggerKind = 'boss_start', Runtime = state
  })
  return true
end

function Story.OnBossVictory(entry, continuation)
  assert(entry ~= nil, 'story boss victory requires a campaign entry')
  assert(type(continuation) == 'function',
    'story boss victory requires the existing EndSegment continuation')
  local state = runtime()
  if state.BossHandoff then return false end
  state.BossHandoff = true
  TASK:BranchCoroutine(function()
    local scene = Registry.Select('boss_victory', {
      Entry = entry,
      TriggerKind = 'boss_victory',
      Runtime = state,
      FirstClearEligible = SV.EOTA.Attempt ~= nil and
        SV.EOTA.Attempt.FirstClearEligible == true,
      Story = StoryState.Snapshot()
    })
    if scene ~= nil then
      complete_entry(scene, false, {
        Entry = entry, TriggerKind = 'boss_victory', Runtime = state
      })
    end
    continuation()
  end)
  return true
end

function Story.Replay(id)
  assert(type(id) == 'string' and id ~= '', 'story replay ID is required')
  local entry = Registry.Find(id)
  if entry == nil or entry.Replayable ~= true then return false end
  complete_entry(entry, true)
  return true
end

return Story
