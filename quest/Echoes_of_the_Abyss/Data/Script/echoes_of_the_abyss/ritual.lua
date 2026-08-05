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
Ritual.URECHO_MAP = 'eota_resonance_urecho'
Ritual.CHAMBER_MARKER = 'entrance'
Ritual.HUB_MAP = 'eota_echohaven'
Ritual.HUB_MARKER = 'entrance'
Ritual.HUB_MUSIC = 'Base Town.ogg'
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
  UrechoReignition = 12,
  UrechoHold = 36,
  ThresholdFlash = 8,
  ThresholdFade = 12,
  DeepArrival = 30,
  RevealBurst = 6,
  RevealApproach = 45,
  RevealHold = 60,
  BetweenResults = 20,
  ExitFade = 20
}

Ritual.RESOURCE_KEYS = {
  'Ritual_Reveal_New', 'Ritual_Reveal_Echo',
  'Ritual_Batch_Summary_Title', 'Ritual_Batch_Summary_Entry',
  'Ritual_Batch_Summary_Total', 'Ritual_Batch_Summary_Confirm',
  'Ritual_Tier_common', 'Ritual_Tier_uncommon', 'Ritual_Tier_rare',
  'Ritual_Tier_epic', 'Ritual_Tier_mythic', 'Ritual_Tier_urecho'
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
    EOTA.RitualState = {
      Active = false, Summary = {}, Skipped = false, Frames = 0
    }
  end
  return EOTA.RitualState
end

function Ritual.IsActive()
  return ritual_state().Active == true
end

local function current_result()
  local state = ritual_state()
  if state.Preview == true then
    return state.PreviewResults[state.PreviewIndex]
  end
  return Recruitment.CurrentPendingResult(SV.EOTA.Meta)
end

local function has_result()
  return current_result() ~= nil
end

local function advance_result()
  local state = ritual_state()
  if state.Preview == true then
    state.PreviewIndex = state.PreviewIndex + 1
    return
  end
  Recruitment.CompletePendingReveal()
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

local function clear_reveal_character()
  return pcall(function() GROUND:RemoveCharacter(Ritual.SPAWNER) end)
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
  -- Urecho has no dedicated sheet: its stable arrival frame is mythic gold,
  -- reached only after the explicitly-scoped prismatic re-ignition beat.
  if result.Rarity == 'urecho' then return 'mythic' end
  return result.Rarity
end

function Ritual.UsesDeepChamber(result)
  if not Ritual.CONFIG.TwoStage then return false end
  if result.Duplicate then return false end
  if result.Rarity == 'urecho' then return false end
  return Ritual.TierIndex(result.Rarity) >= Assets.DEEP_TIER
end

function Ritual.UsesUrechoChamber(result)
  return Ritual.CONFIG.TwoStage and result.Rarity == 'urecho'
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
  clear_reveal_character()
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
  local tier = math.min(Ritual.TierIndex(result.Rarity), Assets.PILLAR_COUNT)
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
  assert(kind == 'outer' or kind == 'deep' or kind == 'urecho',
    'unknown resonance chamber')
  local ok, err = State.Ensure()
  assert(ok, err)
  if not has_result() then return false end

  local staged = pcall(function()
    local plan = Ritual.Plan(map, kind)
    if kind == 'deep' or kind == 'urecho' then
      local result = current_result()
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
  tier = math.min(tier, Assets.PILLAR_COUNT)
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

-- The sole spoiler-guard exemption. Only an already-confirmed Urecho result
-- may repaint the complete five-crystal ring through all five imported colour
-- sheets. The beat is named in runtime state so the harness can prove that no
-- ordinary tier can enter it.
function Ritual.UrechoReignition(plan, result)
  assert(result.Rarity == 'urecho',
    'urecho_reignition is reserved for an Urecho result')
  local state = ritual_state()
  local previous_beat = state.Beat
  state.Beat = 'urecho_reignition'
  local worn = 'mythic'
  for _, color in ipairs(Assets.TIERS) do
    repaint_ring(Assets.PILLAR_COUNT, worn, color)
    worn = color
    play_se(Assets.SOUNDS.Ignition[Assets.PILLAR_COUNT])
    Ritual.Wait(Ritual.BEATS.UrechoReignition)
  end
  state.Beat = previous_beat
  Ritual.Wait(Ritual.BEATS.UrechoHold)
  return worn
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

local function reduced_flash()
  local state = ritual_state()
  if state.ReducedFlashOverride ~= nil then
    return state.ReducedFlashOverride == true
  end
  return SV ~= nil and SV.EOTA ~= nil and SV.EOTA.Meta ~= nil and
    SV.EOTA.Meta.Recruitment ~= nil and
    SV.EOTA.Meta.Recruitment.ReducedFlash == true
end

-- Reduced Flash replaces the bright white cover with a dark cover. The
-- transition still fully conceals spawn/placement and keeps every timing,
-- crystal, marker and text beat intact.
local function fade_to_cover(frames)
  GAME:FadeOut(not reduced_flash(), frames)
end

-- A new species arrives as a real character on the map, with its own sprite
-- and idle animation.  That is the whole point of staging this in the engine
-- rather than opening a detached result panel: what the player sees is what
-- joins the roster.
local function beat_reveal_new(plan, result, ramp)
  play_se(Assets.SOUNDS.Burst)
  show(Assets.CenterName('Burst', Assets.NearestTier('burst', ramp)))
  -- Everything below happens while the screen is white: the spawn, the
  -- placement and the first animation frame. The species is therefore already
  -- standing there when the flash clears, instead of popping in afterwards.
  fade_to_cover(Ritual.BEATS.RevealBurst)
  hide(Assets.CenterName('Orb', ramp))
  hide(Assets.CenterName('Halo', ramp))
  hide(Assets.CenterName('Altar', ramp))
  hide(Assets.CenterName('Burst', Assets.NearestTier('burst', ramp)))

  local character = find_recruit(result.Species)
  local spawned = nil
  local ok = pcall(function()
    GROUND:RemoveCharacter(Ritual.SPAWNER)
    if character ~= nil then
      GROUND:SpawnerSetSpawn(Ritual.SPAWNER, character)
    end
    spawned = GROUND:SpawnerDoSpawn(Ritual.SPAWNER)
  end)
  if not ok then spawned = nil end
  if spawned == nil then spawned = CH(Ritual.SPAWNER) end

  if spawned ~= nil then
    local placed, placed_err = pcall(function()
      -- Preview results deliberately do not materialize a roster member.  The
      -- empty map spawner therefore starts as missingno; transform that
      -- temporary ground character into the requested species without
      -- touching the roster, save RNG or persistent recruitment state.
      if character == nil then
        spawned.Data.BaseForm = RogueEssence.Dungeon.MonsterID(
          result.Species, 0, 'normal', Gender.Unknown)
      end
      -- Reveal just above the open centre after removing the altar, halo and
      -- burst.  The lower dialogue box can no longer cover the Pokémon.
      GROUND:TeleportTo(spawned, plan.CenterX, plan.CenterY - 32, Direction.Down)
      GROUND:CharSetAnim(spawned, 'Idle', true)
    end)
    if placed then
      PrintInfo('[EOTA] ritual_sprite_visible species=' .. result.Species ..
        ' x=' .. tostring(plan.CenterX) ..
        ' y=' .. tostring(plan.CenterY - 32))
    else
      PrintInfo('[EOTA] ritual_sprite_failed species=' .. result.Species ..
        ' detail=' .. tostring(placed_err))
    end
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
  if result.Duplicate then
    UI:SetSpeaker(species_name, true, result.Species, 0, 'normal',
      Gender.Unknown)
    UI:SetSpeakerEmotion('Worried', false)
  else
    -- A new arrival is already speaking through its real in-scene sprite.
    -- Keep the standard lower dialogue box but omit the portrait overlay. The
    -- staged Pokémon stands high enough in the room to remain fully visible.
    UI:ResetSpeaker()
  end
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
      if Ritual.UsesUrechoChamber(result) then
        Ritual.UrechoReignition(plan, result)
        return 'urecho'
      end
      if Ritual.UsesDeepChamber(result) then return 'deep' end
    else
      -- Arriving in the deep chamber: the ring is already at full tier.
      if not prepared then
        Ritual.StageArrival(plan, result)
        GAME:MoveCamera(plan.CenterX, plan.CenterY, 1, false)
      end
      beat_arcs(plan, ramp, ramp == 'mythic')
      shake(ramp == 'mythic' and 3 or 2,
        kind == 'urecho' and 14 or (ramp == 'mythic' and 10 or 6), plan)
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
  if err == 'deep' or err == 'urecho' then return err end
  say(result)
  return 'done'
end

-- Entered from either chamber's Enter callback.  Returns true when it has
-- handed control to another map, in which case the caller must stop.
function Ritual.RunChamber(map, kind)
  assert(kind == 'outer' or kind == 'deep' or kind == 'urecho',
    'unknown resonance chamber')
  local ok, err = State.Ensure()
  assert(ok, err)
  Ritual.ValidateResources()

  local state = ritual_state()
  state.Active = true

  while has_result() do
    local result = current_result()
    assert(result ~= nil, 'pending recruitment envelope is empty')

    if kind == 'outer' and
        (Ritual.UsesDeepChamber(result) or Ritual.UsesUrechoChamber(result)) and
        state.Threshold ~= result.PullNumber then
      local outcome = present(map, 'outer', result)
      if outcome == 'deep' or outcome == 'urecho' then
        state.Threshold = result.PullNumber
        play_se(Assets.SOUNDS.Threshold)
        fade_to_cover(Ritual.BEATS.ThresholdFlash)
        GAME:EnterGroundMap(
          outcome == 'urecho' and Ritual.URECHO_MAP or Ritual.DEEP_MAP,
          Ritual.CHAMBER_MARKER, true)
        return true
      end
    else
      present(map, kind, result)
    end

    record(result)
    advance_result()

    if not has_result() then break end
    -- The previous arrival belongs only to the result that just completed.
    -- Remove its temporary ground representation before the between-result
    -- pause and before the next ladder begins.
    clear_reveal_character()
    if kind == 'deep' or kind == 'urecho' then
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

-- Free rehearsal of the complete six-tier ladder. Results live only in the
-- process-local ritual state: no RNG, wallet, roster, pity, history or save
-- field is read for mutation, and advance_result never acknowledges a real
-- envelope while Preview is set.
function Ritual.BeginPreview(species, reduced_flash_override)
  assert(type(species) == 'string' and species ~= '',
    'resonance preview requires a roster species')
  assert(reduced_flash_override == nil or
    type(reduced_flash_override) == 'boolean',
    'invalid preview reduced-flash override')
  local results = {}
  for index, rarity in ipairs(Assets.RESULT_TIERS) do
    results[index] = {
      RulesVersion = 2,
      PullNumber = index,
      Species = species,
      Rarity = rarity,
      Duplicate = false,
      RefundAmount = 0,
      LegacyExpansionTokensAwarded = 0,
      GuaranteeApplied = false,
      Guarantees = {
        NewSpecies = false, FiveRare = false,
        EpicPity = false, MythicPity = false
      }
    }
  end
  EOTA.RitualState = {
    Active = true, Preview = true, PreviewResults = results, PreviewIndex = 1,
    Summary = {}, Skipped = false, Frames = 0, Count = #results,
    Threshold = nil, ReducedFlashOverride = reduced_flash_override
  }
  GAME:CutsceneMode(true)
  SOUND:FadeOutBGM(12)
  GAME:FadeOut(false, Ritual.BEATS.ExitFade)
  GAME:EnterGroundMap(Ritual.OUTER_MAP, Ritual.CHAMBER_MARKER, true)
  PrintInfo('[EOTA] ritual_preview_entered tiers=6 save_mutated=false')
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

local function restore_hub_runtime(teleport)
  -- Input is the only critical part of this recovery.  Restore it before the
  -- cosmetic camera/BGM work so an unavailable presentation call can never
  -- leave an existing save permanently locked in CutsceneMode.
  GAME:CutsceneMode(false)
  local player = CH('PLAYER')
  local teleported = false
  if teleport == true and player ~= nil then
    teleported = pcall(function()
      GROUND:TeleportTo(player, Ritual.HUB_RETURN_X, Ritual.HUB_RETURN_Y,
        Direction.Up)
    end)
  end
  local camera = pcall(function() GAME:MoveCamera(0, 0, 1, true) end)
  local music = pcall(function() SOUND:PlayBGM(Ritual.HUB_MUSIC, true) end)
  return teleported, camera, music
end

-- Called from Echohaven's Enter callback after a ritual round trip.  Mirrors
-- the EOTA.AbyssReturnPending idiom already used by the Abyss route.
function Ritual.ConsumeHubReturn()
  if EOTA.RitualReturnPending ~= true then return false end
  local teleported, camera, music = restore_hub_runtime(true)
  -- Clear the handoff only after input has been released.  If CutsceneMode
  -- itself ever fails, the next hub callback can retry instead of losing the
  -- sole recovery marker.
  EOTA.RitualReturnPending = nil
  PrintInfo('[EOTA] ritual_hub_return teleported=' .. tostring(teleported) ..
    ' camera=' .. tostring(camera) .. ' music=' .. tostring(music) ..
    ' input=true')
  return true
end

-- Old or Android pause-saves can resume Echohaven with the serialized PMDO
-- CutsceneMode bit still set even though the process-local ritual handoff no
-- longer exists.  A completed-intro hub GameLoad owns no cutscene, so it is
-- safe to normalize input, camera and BGM without moving a normal save.
function Ritual.RecoverHubLoad(source)
  assert(type(source) == 'string' and source ~= '',
    'ritual hub-load recovery source is required')
  if Ritual.ConsumeHubReturn() then return true end
  local _, camera, music = restore_hub_runtime(false)
  PrintInfo('[EOTA] ritual_hub_load_recovery source=' .. source ..
    ' teleported=false camera=' .. tostring(camera) ..
    ' music=' .. tostring(music) .. ' input=true')
  return true
end

-- Safety net for a save that was closed inside a chamber: resume the committed
-- envelope at its saved NextRevealIndex without rerolling or granting twice.
function Ritual.ReconcileStranded()
  if SV.EOTA.Meta.Recruitment.PendingReveal == nil then return false end
  if Ritual.IsActive() then return false end
  local envelope = SV.EOTA.Meta.Recruitment.PendingReveal
  PrintInfo('[EOTA] ritual_stranded_resume next=' ..
    tostring(envelope.NextRevealIndex))
  Ritual.Begin(#envelope.Results)
  return true
end

return Ritual
