-- Resonance Chamber director.
--
-- Xatu's Resonance Call commits its results before anything is shown; this
-- module only presents what is already on disk.  It therefore never rolls,
-- prices, refunds or saves anything, and it never touches _DATA.Save.Rand -
-- drawing from the save RNG for a cosmetic decision would shift the stream for
-- every future pull.  Presentation variants are derived from the committed
-- result instead, so a reveal interrupted by a crash replays identically.
--
-- Nothing in this file may call GAME:GroundSave().  A ground save inside a
-- chamber would make the chamber the player's resume point.
--
-- Every engine call used here is already used elsewhere in the Quest:
-- GROUND:Hide/Unhide (facilities.lua, population.lua), GAME:IsInputDown
-- (abyss_map.lua), GROUND:SpawnerSetSpawn/DoSpawn (the Friend Area maps),
-- GAME:MoveCamera, FadeOut/FadeIn, CutsceneMode and EnterGroundMap (intro.lua,
-- abyss_map.lua).

local Assets = require 'echoes_of_the_abyss.ritual_assets'
local Recruitment = require 'echoes_of_the_abyss.recruitment'
local State = require 'echoes_of_the_abyss.state'

local Ritual = {}

Ritual.OUTER_MAP = 'eota_resonance_outer'
Ritual.DEEP_MAP = 'eota_resonance_deep'
Ritual.CHAMBER_MARKER = 'entrance'
Ritual.HUB_MAP = 'eota_echohaven'
Ritual.HUB_MARKER = 'entrance'
Ritual.SPAWNER = 'ASSEMBLY_1'

-- The player is returned beside Xatu rather than at the town entrance, so the
-- ritual reads as a round trip rather than a teleport across town.
Ritual.HUB_RETURN_X = 240
Ritual.HUB_RETURN_Y = 168

Ritual.CONFIG = {
  -- Epic and Mythic break through into the second chamber.  Setting this to
  -- false keeps the entire ritual in the outer chamber and escalates in place;
  -- nothing else in this file needs to change.
  TwoStage = true,
  -- Roughly one in eight non-common calls hesitates one step short.
  StallPercent = 12,
  -- Input indices match abyss_map.lua, so the skip and hold-to-hurry chords a
  -- player already learned on the Abyss route work here too.
  SkipInput = 9,
  FastInput = 1,
  -- Ignore the skip button briefly on entry, so a held confirm from the
  -- purchase prompt cannot skip the reveal the player just paid for.
  SkipArmFrames = 24,
  FastDivisor = 3
}

Ritual.BEATS = {
  -- Held on pure black after the map has loaded and before the fade opens.
  -- This is what covers the map load, the camera snap onto the ring and the
  -- sprites being placed; without it the player sees the room assemble.
  BlackHold = 18,
  EntryFade = 24,
  EntryHold = 25,
  ChargeRise = 45,
  ChargeHold = 30,
  IgnitionStep = { 26, 22, 18, 15, 13 },
  IgnitionFlare = 8,
  StallPause = 55,
  StallRecover = 14,
  TierHold = 40,
  ThresholdFlash = 8,
  ThresholdFade = 12,
  DeepArrival = 30,
  RevealBurst = 6,
  RevealApproach = 22,
  RevealHold = 18,
  BetweenResults = 20,
  ExitFade = 20
}

Ritual.RESOURCE_KEYS = {
  'Ritual_Reveal_New', 'Ritual_Reveal_Echo',
  'Ritual_Batch_Summary_Title', 'Ritual_Batch_Summary_Entry',
  'Ritual_Batch_Summary_Total', 'Ritual_Batch_Summary_Confirm',
  'Ritual_Tier_common', 'Ritual_Tier_uncommon', 'Ritual_Tier_rare',
  'Ritual_Tier_epic', 'Ritual_Tier_mythic'
}

local function text(key, ...)
  return STRINGS:Format(STRINGS.MapStrings[key], ...)
end

function Ritual.ValidateResources()
  for index = 1, #Ritual.RESOURCE_KEYS do
    local key = Ritual.RESOURCE_KEYS[index]
    assert(type(STRINGS.MapStrings[key]) == 'string' and
      #STRINGS.MapStrings[key] >= 2,
      'missing resonance chamber resource ' .. key)
  end
  return true
end

-------------------------------------------------------------------------------
-- Runtime state.  Deliberately not serialized: the committed PendingReveal
-- envelope in SV is the only thing that has to survive a restart.
-------------------------------------------------------------------------------

local function ritual_state()
  if EOTA.RitualState == nil then
    EOTA.RitualState = { Active = false, Summary = {}, Skipped = false, Frames = 0 }
  end
  return EOTA.RitualState
end

function Ritual.IsActive()
  return ritual_state().Active == true
end

-------------------------------------------------------------------------------
-- Protected engine helpers.  A missing sprite or an unknown sound name must
-- never abort a reveal whose transaction is already committed and saved.
-------------------------------------------------------------------------------

local missing_reported = {}

local function show(name)
  local ok = pcall(function() GROUND:Unhide(name) end)
  if not ok and not missing_reported[name] then
    missing_reported[name] = true
    PrintInfo('[EOTA] ritual_missing_entity name=' .. tostring(name))
  end
  return ok
end

local function hide(name)
  local ok = pcall(function() GROUND:Hide(name) end)
  if not ok and not missing_reported[name] then
    missing_reported[name] = true
    PrintInfo('[EOTA] ritual_missing_entity name=' .. tostring(name))
  end
  return ok
end

local function play_se(name)
  if name == nil then return false end
  return pcall(function() SOUND:PlayBattleSE(name) end)
end

local function play_fanfare(name)
  if name == nil then return false end
  return pcall(function() SOUND:PlayFanfare(name) end)
end

-------------------------------------------------------------------------------
-- Timing, skip and hurry
-------------------------------------------------------------------------------

local function poll_skip()
  local state = ritual_state()
  if state.Skipped then return true end
  if state.Frames < Ritual.CONFIG.SkipArmFrames then return false end
  local ok, down = pcall(function()
    return GAME:IsInputDown(Ritual.CONFIG.SkipInput)
  end)
  if ok and down == true then
    state.Skipped = true
    pcall(function() SOUND:PlaySE(Assets.SOUNDS.Skip) end)
    PrintInfo('[EOTA] ritual_skipped frames=' .. tostring(state.Frames))
  end
  return state.Skipped
end

local function hurrying()
  local ok, down = pcall(function()
    return GAME:IsInputDown(Ritual.CONFIG.FastInput)
  end)
  return ok and down == true
end

-- Waits `frames`, polling for skip in short slices.  Once skipped, every
-- remaining wait in the reveal collapses to nothing, so the sequence runs to
-- its end state immediately instead of being torn down mid-beat.
function Ritual.Wait(frames)
  assert(math.type(frames) == 'integer' and frames >= 0,
    'ritual waits require a whole frame count')
  local state = ritual_state()
  if poll_skip() then return true end
  local remaining = frames
  if hurrying() then
    remaining = math.max(1, math.floor(frames / Ritual.CONFIG.FastDivisor))
  end
  while remaining > 0 do
    local slice = math.min(4, remaining)
    GAME:WaitFrames(slice)
    state.Frames = state.Frames + slice
    remaining = remaining - slice
    if poll_skip() then return true end
  end
  return false
end

-------------------------------------------------------------------------------
-- Deterministic presentation variants
-------------------------------------------------------------------------------

-- FNV-1a over the committed identity of the call.  The same result therefore
-- always produces the same staging, including after a crash and reload.
function Ritual.StallHash(result)
  assert(type(result) == 'table' and type(result.Species) == 'string' and
    math.type(result.PullNumber) == 'integer',
    'stall hash requires a committed recruitment result')
  local hash = 2166136261
  local source = result.Species .. ':' .. tostring(result.PullNumber)
  for index = 1, #source do
    hash = hash ~ string.byte(source, index)
    hash = (hash * 16777619) % 4294967296
  end
  return hash
end

-- The ladder hesitates one step short of the true tier, then breaks through.
-- It never shows more pillars than were actually rolled, so the room never
-- lies; the player simply learns that a stall is good news.
function Ritual.UsesStall(result, tier)
  assert(math.type(tier) == 'integer' and tier >= 1, 'invalid ritual tier')
  if tier < 2 then return false end
  return (Ritual.StallHash(result) % 100) < Ritual.CONFIG.StallPercent
end

function Ritual.TierIndex(rarity)
  local tier = Assets.TIER_INDEX[rarity]
  assert(tier ~= nil, 'unknown recruitment rarity ' .. tostring(rarity))
  return tier
end

-- The ring always shows the rolled rarity, duplicates included: the ladder is
-- a rarity readout and must not lie about it. Whether the call is an arrival or
-- an echo is answered at the reveal, not before it.
function Ritual.Ramp(result)
  return result.Rarity
end

function Ritual.UsesDeepChamber(result)
  if not Ritual.CONFIG.TwoStage then return false end
  if result.Duplicate then return false end
  return Ritual.TierIndex(result.Rarity) >= Assets.DEEP_TIER
end

-------------------------------------------------------------------------------
-- Stage control
-------------------------------------------------------------------------------

function Ritual.Plan(map, kind)
  local chamber = Assets.CHAMBERS[kind]
  assert(chamber ~= nil, 'unknown resonance chamber ' .. tostring(kind))
  -- The ring is placed against a SHA-pinned floor plan, so a map whose pixel
  -- size does not match means the wrong asset was generated or the source
  -- changed.  Fail loudly here rather than staging into a wall.
  local width_px, height_px = Assets.PixelSize(map)
  assert(width_px == chamber.WidthPX and height_px == chamber.HeightPX,
    'resonance chamber ' .. kind .. ' is ' .. tostring(width_px) .. 'x' ..
      tostring(height_px) .. ' px, expected ' .. tostring(chamber.WidthPX) ..
      'x' .. tostring(chamber.HeightPX))
  return Assets.Layout(kind)
end

-- Hides every ritual sprite, then restores the dormant ring.  Run between
-- results so a five-call batch always starts each call from the same picture.
function Ritual.ResetStage(plan)
  local names = Assets.AllNames(plan)
  for index = 1, #names do hide(names[index]) end
  for index = 1, Assets.PILLAR_COUNT do
    show(Assets.PillarName(index, 'dormant'))
  end
  show(Assets.CenterName('Altar', 'dormant'))
  show(Assets.CenterName('Halo', 'dormant'))
end

-- The deep chamber's opening picture: the ring already at full tier, because
-- the player broke through into it rather than walking in on a dormant room.
function Ritual.StageArrival(plan, result)
  local ramp = Ritual.Ramp(result)
  local tier = Ritual.TierIndex(result.Rarity)
  Ritual.ResetStage(plan)
  for index = 1, tier do
    hide(Assets.PillarName(index, 'dormant'))
    show(Assets.PillarName(index, ramp))
    show('Res_PillarHalo_' .. tostring(index) .. '_' .. ramp)
  end
  hide(Assets.CenterName('Altar', 'dormant'))
  show(Assets.CenterName('Altar', ramp))
  hide(Assets.CenterName('Halo', 'dormant'))
  show(Assets.CenterName('Halo', ramp))
  show(Assets.CenterName('Orb', ramp))
  return plan
end

-- Everything a chamber needs before the screen is allowed to show it: sprites
-- in their opening state and the camera snapped onto the ring. Called from the
-- Enter callback while the screen is still black, so the player never sees the
-- room assemble itself or the camera slide off the entrance.
function Ritual.PrepareChamber(map, kind)
  assert(kind == 'outer' or kind == 'deep', 'unknown resonance chamber')
  local ok, err = State.Ensure()
  assert(ok, err)
  if SV.EOTA.Meta.Recruitment.PendingReveal == nil then return false end

  local staged = pcall(function()
    local plan = Ritual.Plan(map, kind)
    if kind == 'deep' then
      local result = Recruitment.CurrentPendingResult(SV.EOTA.Meta)
      assert(result ~= nil, 'pending recruitment envelope is empty')
      Ritual.StageArrival(plan, result)
    else
      Ritual.ResetStage(plan)
    end
    GAME:MoveCamera(plan.CenterX, plan.CenterY, 1, false)
  end)

  if staged then
    ritual_state().Prepared = kind
  else
    PrintInfo('[EOTA] ritual_prepare_failed chamber=' .. kind)
  end
  return staged
end

local function shake(strength, times, plan)
  for index = 1, times do
    local offset = (index % 2 == 0) and strength or -strength
    GAME:MoveCamera(plan.CenterX + offset, plan.CenterY, 1, false)
    GAME:WaitFrames(2)
  end
  GAME:MoveCamera(plan.CenterX, plan.CenterY, 2, false)
end

-------------------------------------------------------------------------------
-- Beats
-------------------------------------------------------------------------------

local function beat_charge(plan, ramp)
  show(Assets.CenterName('Halo', 'dormant'))
  show(Assets.CenterName('Orb', 'dormant'))
  Ritual.Wait(Ritual.BEATS.ChargeRise)
  Ritual.Wait(Ritual.BEATS.ChargeHold)
end

-- The colour that belongs to a given number of lit crystals: one is common,
-- two is uncommon, and so on up to five for mythic.
local function ladder_ramp(step)
  return Assets.TIERS[math.min(math.max(step, 1), #Assets.TIERS)]
end

-- Repaints every already-lit crystal into the colour of the current count, so
-- the ring never wears a colour that belongs to a higher tier than it has
-- actually reached.
local function repaint_ring(count, from_ramp, to_ramp)
  if from_ramp == to_ramp then return end
  for index = 1, count do
    show(Assets.PillarName(index, to_ramp))
    show('Res_PillarHalo_' .. tostring(index) .. '_' .. to_ramp)
    hide(Assets.PillarName(index, from_ramp))
    hide('Res_PillarHalo_' .. tostring(index) .. '_' .. from_ramp)
  end
end

-- The ignition ladder.  How far the ring lights *is* the rarity readout, and
-- the accelerating step spacing is what turns a count into an escalation.
--
-- Colour follows the count, never the final result: at one crystal the ring is
-- common grey, at two it steps to uncommon green and the first crystal changes
-- with it, and so on. Painting the true rarity from the first crystal would
-- announce the outcome before the ladder had climbed anything, which is
-- exactly the suspense the ladder exists to create.
local function beat_ladder(plan, result, tier, ramp)
  local stall = Ritual.UsesStall(result, tier)
  local worn = 'dormant'
  for step = 1, tier do
    local step_ramp = ladder_ramp(step)

    if stall and step == tier then
      -- Everything dies back one step: lights down, dead air.
      hide(Assets.PillarName(step - 1, worn))
      show(Assets.PillarName(step - 1, 'dormant'))
      Ritual.Wait(Ritual.BEATS.StallPause)
      hide(Assets.PillarName(step - 1, 'dormant'))
      show(Assets.PillarName(step - 1, worn))
      Ritual.Wait(Ritual.BEATS.StallRecover)
    end

    repaint_ring(step - 1, worn, step_ramp)
    hide(Assets.PillarName(step, 'dormant'))
    show(Assets.PillarName(step, step_ramp))
    show('Res_PillarHalo_' .. tostring(step) .. '_' .. step_ramp)
    worn = step_ramp
    play_se(Assets.SOUNDS.Ignition[math.min(step, #Assets.SOUNDS.Ignition)])

    if step >= 3 then
      GAME:MoveCamera(plan.CenterX, plan.CenterY,
        Ritual.BEATS.IgnitionStep[step], false)
    end
    Ritual.Wait(Ritual.BEATS.IgnitionStep[step] or 13)
  end

  -- The altar and its core take the tier colour once the ring is complete.
  hide(Assets.CenterName('Orb', 'dormant'))
  show(Assets.CenterName('Orb', ramp))
  hide(Assets.CenterName('Halo', 'dormant'))
  show(Assets.CenterName('Halo', ramp))
  hide(Assets.CenterName('Altar', 'dormant'))
  show(Assets.CenterName('Altar', ramp))
  Ritual.Wait(Ritual.BEATS.TierHold)
  return stall
end

local function beat_arcs(plan, ramp, heavy)
  local weight = heavy and 'heavy' or 'thin'
  local tier = ramp == 'mythic' and 'mythic' or 'epic'
  for index = 1, Assets.PILLAR_COUNT do
    show(Assets.ArcName(index, weight, tier))
  end
end

local function find_recruit(species)
  local Team = require 'echoes_of_the_abyss.team'
  local characters = Team.GetRosterCharacters()
  for index = 1, #characters do
    if tostring(characters[index].BaseForm.Species) == species then
      return characters[index]
    end
  end
  return nil
end

-- A new species arrives as a real character on the map, with its own sprite
-- and idle animation.  That is the whole point of staging this in the engine
-- rather than drawing a card: what the player sees is what joins the roster.
local function beat_reveal_new(plan, result, ramp)
  play_se(Assets.SOUNDS.Burst)
  show(Assets.CenterName('Burst', Assets.NearestTier('burst', ramp)))
  -- Everything below happens while the screen is white: the spawn, the
  -- placement and the first animation frame. The species is therefore already
  -- standing there when the flash clears, instead of popping in afterwards.
  GAME:FadeOut(true, Ritual.BEATS.RevealBurst)
  hide(Assets.CenterName('Orb', ramp))

  local character = find_recruit(result.Species)
  local spawned = nil
  if character ~= nil then
    local ok = pcall(function()
      GROUND:RemoveCharacter(Ritual.SPAWNER)
      GROUND:SpawnerSetSpawn(Ritual.SPAWNER, character)
      spawned = GROUND:SpawnerDoSpawn(Ritual.SPAWNER)
    end)
    if not ok then spawned = nil end
  end
  if spawned == nil then spawned = CH(Ritual.SPAWNER) end

  if spawned ~= nil then
    pcall(function()
      -- In front of the altar, not on top of it: the 77px altar sprite would
      -- otherwise swallow the lower half of the species that just arrived.
      GROUND:TeleportTo(spawned, plan.CenterX, plan.CenterY + 28, Direction.Down)
      GROUND:CharSetAnim(spawned, 'Idle', true)
    end)
  end

  GAME:FadeIn(Ritual.BEATS.RevealBurst)
  if spawned ~= nil then
    pcall(function() GROUND:CharSetEmote(spawned, 'glowing', 3) end)
  end
  Ritual.Wait(Ritual.BEATS.RevealApproach)

  play_fanfare(Assets.SOUNDS.Fanfare[result.Rarity])
  Ritual.Wait(Ritual.BEATS.RevealHold)
  return spawned
end

-- A duplicate is still a payout, but it must never be mistaken for a new
-- species.  No burst, no fanfare, no arrival: the orb folds inward and leaves
-- a cold echo on the altar.
local function beat_reveal_echo(plan, result)
  -- Only the centre goes cold, and it goes to dormant rather than to a blue
  -- that would be a tier above a common or uncommon call. The crystals keep
  -- the colour the ladder earned: the rarity was real, the arrival is not.
  local ramp = Ritual.Ramp(result)
  hide(Assets.CenterName('Orb', ramp))
  hide(Assets.CenterName('Halo', ramp))
  hide(Assets.CenterName('Altar', ramp))
  show(Assets.CenterName('Altar', 'dormant'))
  show(Assets.CenterName('Halo', 'dormant'))
  Ritual.Wait(Ritual.BEATS.RevealHold)
end

local function say(result)
  local monster = _DATA:GetMonster(result.Species)
  assert(monster ~= nil, 'revealed species data is missing')
  local species_name = monster.Name:ToLocal()
  local key = result.Duplicate and 'Ritual_Reveal_Echo' or 'Ritual_Reveal_New'
  local value = result.Duplicate and result.RefundAmount or
    Ritual.TierIndex(result.Rarity)
  UI:SetSpeaker(species_name, true, result.Species, 0, 'normal', Gender.Unknown)
  UI:SetSpeakerEmotion(result.Duplicate and 'Worried' or 'Happy', false)
  UI:WaitShowDialogue(text(key, species_name,
    text('Ritual_Tier_' .. result.Rarity), tostring(value)))
  UI:ResetSpeaker()
end

-------------------------------------------------------------------------------
-- Chamber sequencing
-------------------------------------------------------------------------------

local function record(result)
  local state = ritual_state()
  state.Summary[#state.Summary + 1] = {
    Species = result.Species,
    Rarity = result.Rarity,
    Duplicate = result.Duplicate,
    RefundAmount = result.RefundAmount
  }
end

-- Presentation must never destroy an already-committed transaction.  If any
-- staging call fails, the reveal falls back to the plain dialogue path that
-- shipped before this feature existed, and the envelope still drains.
local function present(map, kind, result)
  local plan = Ritual.Plan(map, kind)
  local ramp = Ritual.Ramp(result)
  local tier = Ritual.TierIndex(result.Rarity)

  -- A chamber that was staged behind the fade is already showing its opening
  -- picture with the camera in place; re-staging it here would produce exactly
  -- the pop-in and camera slide the black hold exists to hide.
  local state = ritual_state()
  local prepared = state.Prepared == kind
  state.Prepared = nil

  local ok, err = pcall(function()
    if kind == 'outer' then
      if not prepared then
        Ritual.ResetStage(plan)
        GAME:MoveCamera(plan.CenterX, plan.CenterY, 20, false)
      end
      beat_charge(plan, ramp)
      beat_ladder(plan, result, tier, ramp)
      if Ritual.UsesDeepChamber(result) then return 'deep' end
    else
      -- Arriving in the deep chamber: the ring is already at full tier.
      if not prepared then
        Ritual.StageArrival(plan, result)
        GAME:MoveCamera(plan.CenterX, plan.CenterY, 1, false)
      end
      beat_arcs(plan, ramp, ramp == 'mythic')
      shake(ramp == 'mythic' and 3 or 2, ramp == 'mythic' and 10 or 6, plan)
      Ritual.Wait(Ritual.BEATS.DeepArrival)
    end

    if result.Duplicate then
      beat_reveal_echo(plan, result)
    else
      beat_reveal_new(plan, result, ramp)
    end
    return 'done'
  end)

  if not ok then
    PrintInfo('[EOTA] ritual_staging_failed pull=' ..
      tostring(result.PullNumber) .. ' error=' .. tostring(err))
    Recruitment.PresentPendingReveal(result, false)
    return 'done'
  end
  if err == 'deep' then return 'deep' end
  say(result)
  return 'done'
end

-- Entered from either chamber's Enter callback.  Returns true when it has
-- handed control to another map, in which case the caller must stop.
function Ritual.RunChamber(map, kind)
  assert(kind == 'outer' or kind == 'deep', 'unknown resonance chamber')
  local ok, err = State.Ensure()
  assert(ok, err)
  Ritual.ValidateResources()

  local state = ritual_state()
  state.Active = true

  while SV.EOTA.Meta.Recruitment.PendingReveal ~= nil do
    local result = Recruitment.CurrentPendingResult(SV.EOTA.Meta)
    assert(result ~= nil, 'pending recruitment envelope is empty')

    if kind == 'outer' and Ritual.UsesDeepChamber(result) and
        state.Threshold ~= result.PullNumber then
      local outcome = present(map, 'outer', result)
      if outcome == 'deep' then
        state.Threshold = result.PullNumber
        play_se(Assets.SOUNDS.Threshold)
        GAME:FadeOut(true, Ritual.BEATS.ThresholdFlash)
        GAME:EnterGroundMap(Ritual.DEEP_MAP, Ritual.CHAMBER_MARKER, true)
        return true
      end
    else
      present(map, kind, result)
    end

    record(result)
    Recruitment.CompletePendingReveal()

    if SV.EOTA.Meta.Recruitment.PendingReveal == nil then break end
    if kind == 'deep' then
      -- Further calls always begin their ladder in the outer chamber.
      GAME:FadeOut(false, Ritual.BEATS.ThresholdFade)
      GAME:EnterGroundMap(Ritual.OUTER_MAP, Ritual.CHAMBER_MARKER, true)
      return true
    end
    Ritual.Wait(Ritual.BEATS.BetweenResults)
  end

  Ritual.Finish()
  return true
end

-------------------------------------------------------------------------------
-- Entry and exit
-------------------------------------------------------------------------------

-- Called from the Xatu menu once the batch is committed and saved.
function Ritual.Begin(count)
  assert(count == 1 or count == 5, 'invalid resonance batch size')
  assert(SV.EOTA.Meta.Recruitment.PendingReveal ~= nil,
    'the resonance ritual requires a committed pending reveal')
  EOTA.RitualState = {
    Active = true, Summary = {}, Skipped = false, Frames = 0,
    Count = count, Threshold = nil
  }
  GAME:CutsceneMode(true)
  SOUND:FadeOutBGM(12)
  GAME:FadeOut(false, Ritual.BEATS.ExitFade)
  GAME:EnterGroundMap(Ritual.OUTER_MAP, Ritual.CHAMBER_MARKER, true)
  PrintInfo('[EOTA] ritual_entered count=' .. tostring(count))
  return true
end

local function summary_text()
  local state = ritual_state()
  local lines = { text('Ritual_Batch_Summary_Title') }
  local refund = 0
  local best = 1
  for index = 1, #state.Summary do
    local entry = state.Summary[index]
    if Ritual.TierIndex(entry.Rarity) > best then
      best = Ritual.TierIndex(entry.Rarity)
    end
  end
  for index = 1, #state.Summary do
    local entry = state.Summary[index]
    local monster = _DATA:GetMonster(entry.Species)
    assert(monster ~= nil, 'summarized species data is missing')
    local name = monster.Name:ToLocal()
    if Ritual.TierIndex(entry.Rarity) == best and not entry.Duplicate then
      name = '[color=#FFFF00]' .. name .. '[color]'
    end
    refund = refund + entry.RefundAmount
    lines[#lines + 1] = text('Ritual_Batch_Summary_Entry', name,
      text('Ritual_Tier_' .. entry.Rarity),
      entry.Duplicate and tostring(entry.RefundAmount) or '-')
  end
  lines[#lines + 1] = text('Ritual_Batch_Summary_Total', tostring(refund))
  return table.concat(lines, '\n')
end

function Ritual.Finish()
  local state = ritual_state()
  if #state.Summary > 1 then
    UI:BeginChoiceMenu(summary_text(),
      { { text('Ritual_Batch_Summary_Confirm'), true } }, 1, 1)
    UI:WaitForChoice()
  end
  state.Active = false
  EOTA.RitualReturnPending = true
  PrintInfo('[EOTA] ritual_completed results=' .. tostring(#state.Summary) ..
    ' skipped=' .. tostring(state.Skipped == true))
  GAME:FadeOut(false, Ritual.BEATS.ExitFade)
  GAME:EnterGroundMap(Ritual.HUB_MAP, Ritual.HUB_MARKER, true)
  return true
end

-- Called from Echohaven's Enter callback after a ritual round trip.  Mirrors
-- the EOTA.AbyssReturnPending idiom already used by the Abyss route.
function Ritual.ConsumeHubReturn()
  if EOTA.RitualReturnPending ~= true then return false end
  EOTA.RitualReturnPending = nil
  local player = CH('PLAYER')
  if player ~= nil then
    pcall(function()
      GROUND:TeleportTo(player, Ritual.HUB_RETURN_X, Ritual.HUB_RETURN_Y,
        Direction.Up)
    end)
  end
  GAME:MoveCamera(0, 0, 1, true)
  GAME:CutsceneMode(false)
  PrintInfo('[EOTA] ritual_hub_return')
  return true
end

-- Safety net for a save that was closed inside a chamber: the committed
-- envelope is drained silently so the player is never stranded mid-ritual.
function Ritual.ReconcileStranded()
  if SV.EOTA.Meta.Recruitment.PendingReveal == nil then return false end
  if Ritual.IsActive() then return false end
  PrintInfo('[EOTA] ritual_stranded_reconcile')
  Recruitment.ReconcilePendingReveal(true)
  return true
end

return Ritual
