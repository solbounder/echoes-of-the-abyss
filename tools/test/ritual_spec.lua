-- Offline behaviour tests for the Resonance Chamber director.
--
-- The chamber can only be watched inside PMDO, but almost everything that can
-- silently go wrong here is checkable without a running game: whether the
-- director shows sprite names the generator never placed, whether the pending
-- envelope always drains, whether staging variants stay deterministic, and
-- whether the presentation ever touches the save RNG or writes a ground save.
--
-- Run with any Lua 5.4:  lua tools/test/ritual_spec.lua

local SCRIPT_ROOT = 'quest/Echoes_of_the_Abyss/Data/Script/'
package.path = SCRIPT_ROOT .. '?.lua;' .. SCRIPT_ROOT .. '?/init.lua;' ..
  package.path

local failures = {}
local checks = 0

local function check(condition, message)
  checks = checks + 1
  if not condition then failures[#failures + 1] = message end
end

-------------------------------------------------------------------------------
-- Engine stubs.  Anything the ritual is forbidden to touch raises instead of
-- returning, so a violation fails the test rather than passing quietly.
-------------------------------------------------------------------------------

local log = { shown = {}, hidden = {}, maps = {}, dialogue = 0, fanfare = 0 }

local function reset_log()
  log = { shown = {}, hidden = {}, maps = {}, dialogue = 0, fanfare = 0 }
end

EOTA = {}
Direction = { Up = 'Up', Down = 'Down', Left = 'Left', Right = 'Right' }
Gender = { Unknown = 'Unknown' }

function PrintInfo() end

GROUND = {
  Unhide = function(_, name) log.shown[name] = (log.shown[name] or 0) + 1 end,
  Hide = function(_, name) log.hidden[name] = (log.hidden[name] or 0) + 1 end,
  RemoveCharacter = function() end,
  SpawnerSetSpawn = function() end,
  SpawnerDoSpawn = function() return { Name = 'spawned' } end,
  TeleportTo = function() end,
  CharSetAnim = function() end,
  CharSetEmote = function() end,
  RefreshPlayer = function() end
}

GAME = {
  WaitFrames = function() end,
  FadeOut = function() end,
  FadeIn = function() end,
  MoveCamera = function() end,
  CutsceneMode = function() end,
  IsInputDown = function() return false end,
  EnterGroundMap = function(_, asset) log.maps[#log.maps + 1] = asset end,
  GroundSave = function()
    error('the ritual must never write a ground save', 2)
  end
}

SOUND = {
  PlayBattleSE = function() end,
  PlayFanfare = function() log.fanfare = log.fanfare + 1 end,
  PlaySE = function() end,
  FadeOutBGM = function() end
}

UI = {
  SetSpeaker = function() end,
  SetSpeakerEmotion = function() end,
  ResetSpeaker = function() end,
  WaitShowDialogue = function() log.dialogue = log.dialogue + 1 end,
  BeginChoiceMenu = function() end,
  WaitForChoice = function() end,
  ChoiceResult = function() return true end
}

STRINGS = {
  MapStrings = setmetatable({}, {
    __index = function(_, key) return '<' .. key .. ' {0} {1} {2}>' end
  }),
  Format = function(_, format, ...) return format end
}

_DATA = {
  GetMonster = function(_, species)
    return { Name = { ToLocal = function() return species end } }
  end,
  Save = {
    ActiveTeam = { Money = 9999 },
    Rand = setmetatable({}, { __index = function()
      error('the ritual must not consume the save RNG', 2)
    end })
  }
}

function CH() return { Name = 'PLAYER' } end

-- Module stubs for everything the director requires.
local envelope = nil

package.loaded['echoes_of_the_abyss.state'] = {
  Ensure = function() return true, nil end
}

package.loaded['echoes_of_the_abyss.team'] = {
  GetRosterCharacters = function()
    return { { BaseForm = { Species = 'zubat' } } }
  end
}

local recruitment_stub = {
  CurrentPendingResult = function()
    if envelope == nil then return nil end
    return envelope.Results[envelope.NextRevealIndex]
  end,
  CompletePendingReveal = function()
    local current = envelope.Results[envelope.NextRevealIndex]
    if envelope.NextRevealIndex >= #envelope.Results then
      envelope = nil
      SV.EOTA.Meta.Recruitment.PendingReveal = nil
    else
      envelope.NextRevealIndex = envelope.NextRevealIndex + 1
    end
    return current
  end,
  PresentPendingReveal = function()
    log.fallback = (log.fallback or 0) + 1
  end,
  ReconcilePendingReveal = function() envelope = nil end
}
package.loaded['echoes_of_the_abyss.recruitment'] = recruitment_stub

SV = { EOTA = { Meta = { Recruitment = {} } } }

local Assets = require 'echoes_of_the_abyss.ritual_assets'
local Ritual = require 'echoes_of_the_abyss.ritual'

-------------------------------------------------------------------------------
-- Fixtures
-------------------------------------------------------------------------------

-- Real dimensions of the pinned sources: echo_cave is 21x15 tiles and
-- frigid_cavern 20x15, both at TexSize 3, i.e. 24 px per tile.
local MAP_OUTER = {
  Width = 21, Height = 15, TexSize = 3, AssetName = 'eota_resonance_outer'
}
local MAP_DEEP = {
  Width = 20, Height = 15, TexSize = 3, AssetName = 'eota_resonance_deep'
}

local function result(rarity, duplicate, pull)
  return {
    Species = 'zubat',
    Rarity = rarity,
    Duplicate = duplicate == true,
    RefundAmount = duplicate and 125 or 0,
    GuaranteeApplied = false,
    LegacyExpansionTokensAwarded = 0,
    PullNumber = pull or 1,
    Price = 500
  }
end

local function set_envelope(results)
  envelope = { Results = results, NextRevealIndex = 1 }
  SV.EOTA.Meta.Recruitment.PendingReveal = envelope
end

-- Drives the chamber state machine to completion, following every map handoff
-- the director requests, exactly as the two Enter callbacks would.
local function run_to_completion(results)
  reset_log()
  set_envelope(results)
  EOTA.RitualState = {
    Active = true, Summary = {}, Skipped = false, Frames = 0,
    Count = #results, Threshold = nil
  }
  local map, kind = MAP_OUTER, 'outer'
  for _ = 1, 40 do
    local before = #log.maps
    Ritual.RunChamber(map, kind)
    if #log.maps == before then break end
    local entered = log.maps[#log.maps]
    if entered == Ritual.HUB_MAP then return true end
    if entered == Ritual.DEEP_MAP then
      map, kind = MAP_DEEP, 'deep'
    else
      map, kind = MAP_OUTER, 'outer'
    end
  end
  return false
end

-------------------------------------------------------------------------------
-- 1. Layout integrity
-------------------------------------------------------------------------------

local function layout_names(kind)
  local plan = Assets.Layout(kind)
  local set = {}
  for _, name in ipairs(Assets.AllNames(plan)) do
    check(set[name] == nil, 'duplicate object name in layout: ' .. name)
    set[name] = true
  end
  return set, plan
end

local outer_names, outer_plan = layout_names('outer')
local deep_names, deep_plan = layout_names('deep')

-- Regression guard for the scale bug that put the first ring in the map's
-- upper-left corner: a tile is 8 * TexSize pixels, not a flat 8.
local width_px, height_px = Assets.PixelSize(MAP_OUTER)
check(width_px == Assets.CHAMBERS.outer.WidthPX and
  height_px == Assets.CHAMBERS.outer.HeightPX,
  'outer chamber pixel size resolved to ' .. tostring(width_px) .. 'x' ..
    tostring(height_px))
check(Assets.PixelSize({ Width = 10, Height = 10, TexSize = 3 }) == 240,
  'PixelSize must scale by TexSize')

-- Every pillar sprite and the player entrance must stay inside the map. The
-- check walks the real ring points rather than the bounding radius: no pillar
-- sits due south, so a radius-based box would reject a layout that fits.
for _, entry in ipairs({ { 'outer', outer_plan }, { 'deep', deep_plan } }) do
  local kind, plan = entry[1], entry[2]
  local chamber = Assets.CHAMBERS[kind]
  local half_w = math.floor(Assets.SHEETS.pillar.W / 2)
  local half_h = math.floor(Assets.SHEETS.pillar.H / 2)
  for index = 1, Assets.PILLAR_COUNT do
    local x, y = Assets.RingPoint(index, plan.CenterX, plan.CenterY, plan.Radius)
    check(x - half_w >= 0 and x + half_w <= chamber.WidthPX,
      kind .. ': pillar ' .. index .. ' overflows horizontally at x=' ..
        tostring(x))
    check(y - half_h >= 0 and y + half_h <= chamber.HeightPX,
      kind .. ': pillar ' .. index .. ' overflows vertically at y=' ..
        tostring(y))
  end
  check(plan.EntryY > plan.CenterY and plan.EntryY < chamber.HeightPX,
    kind .. ': player entrance is off the map at y=' .. tostring(plan.EntryY))
  check(plan.Radius > 0 and plan.Radius < chamber.WidthPX / 2,
    kind .. ': implausible ring radius')
end
check(deep_plan.Radius > outer_plan.Radius,
  'the deep chamber ring should be wider than the outer one')

-- Pillars must sit on a circle, in clockwise order starting due north.
local first_x, first_y = Assets.RingPoint(
  1, outer_plan.CenterX, outer_plan.CenterY, outer_plan.Radius)
check(first_x == outer_plan.CenterX and first_y < outer_plan.CenterY,
  'pillar 1 should be due north of the altar')
for index = 1, Assets.PILLAR_COUNT do
  local x, y = Assets.RingPoint(
    index, outer_plan.CenterX, outer_plan.CenterY, outer_plan.Radius)
  local dx, dy = x - outer_plan.CenterX, y - outer_plan.CenterY
  local distance = math.sqrt(dx * dx + dy * dy)
  check(math.abs(distance - outer_plan.Radius) <= 1.5,
    'pillar ' .. index .. ' is off the ring by ' ..
      tostring(distance - outer_plan.Radius))
end

-- Neighbouring pillars must not overlap at the chosen radius.
local ax, ay = Assets.RingPoint(1, 0, 0, outer_plan.Radius)
local bx, by = Assets.RingPoint(2, 0, 0, outer_plan.Radius)
local spacing = math.sqrt((ax - bx) ^ 2 + (ay - by) ^ 2)
check(spacing > Assets.SHEETS.pillar.W,
  'pillars overlap: spacing ' .. tostring(spacing) .. ' <= sprite width')

-------------------------------------------------------------------------------
-- 2. Every name the director touches must exist in the map it touches it in
-------------------------------------------------------------------------------

local RARITIES = { 'common', 'uncommon', 'rare', 'epic', 'mythic' }

for _, rarity in ipairs(RARITIES) do
  for _, duplicate in ipairs({ false, true }) do
    local finished = run_to_completion({ result(rarity, duplicate, 7) })
    local label = rarity .. (duplicate and '/duplicate' or '/new')

    check(finished, label .. ': ritual did not reach the hub')
    check(envelope == nil, label .. ': pending envelope was not drained')
    check(log.fallback == nil, label .. ': staging fell back to plain dialogue')

    local known = outer_names
    for name in pairs(log.shown) do
      -- A name is legitimate if either chamber's layout defines it; the deep
      -- chamber only ever shows names it owns.
      check(known[name] == true or deep_names[name] == true,
        label .. ': showed unplaced object ' .. name)
    end
    for name in pairs(log.hidden) do
      check(known[name] == true or deep_names[name] == true,
        label .. ': hid unplaced object ' .. name)
    end

    -- The ladder must light exactly as many pillars as the rolled tier.
    local ramp = rarity
    local tier = Assets.TIER_INDEX[rarity]
    for index = 1, Assets.PILLAR_COUNT do
      local lit = log.shown[Assets.PillarName(index, ramp)] ~= nil
      check(lit == (index <= tier),
        label .. ': pillar ' .. index .. ' lit=' .. tostring(lit) ..
          ' for tier ' .. tostring(tier))
    end

    -- No spoilers: nothing on stage may ever wear a colour that belongs to a
    -- tier above the one actually rolled. A single gold sprite in a rare pull
    -- would announce the result before the ladder had climbed to it.
    for above = tier + 1, #Assets.TIERS do
      local higher = Assets.TIERS[above]
      for name in pairs(log.shown) do
        check(name:sub(-#higher) ~= higher,
          label .. ': showed ' .. name .. ', a tier above ' .. rarity)
      end
    end

    -- Colour follows the count: every lit crystal must have worn the colour of
    -- each step the ladder passed through, not just the final one.
    for step = 1, tier do
      local step_ramp = Assets.TIERS[step]
      for index = 1, step do
        check(log.shown[Assets.PillarName(index, step_ramp)] ~= nil,
          label .. ': pillar ' .. index .. ' never wore ' .. step_ramp ..
            ' while the ring held ' .. step .. ' crystals')
      end
    end

    -- Deep chamber only for Epic and Mythic, and never for a duplicate.
    local went_deep = false
    for _, asset in ipairs(log.maps) do
      if asset == Ritual.DEEP_MAP then went_deep = true end
    end
    local should_go_deep = (not duplicate) and tier >= Assets.DEEP_TIER
    check(went_deep == should_go_deep,
      label .. ': deep chamber use was ' .. tostring(went_deep))

    -- A duplicate is a payout, not an arrival: no fanfare, no burst.
    if duplicate then
      check(log.fanfare == 0, label .. ': duplicate played a fanfare')
    else
      check(log.fanfare == 1, label .. ': new species played no fanfare')
    end
  end
end

-------------------------------------------------------------------------------
-- 3. Five-call batches
-------------------------------------------------------------------------------

local batch = {
  result('common', false, 11), result('rare', true, 12),
  result('mythic', false, 13), result('uncommon', false, 14),
  result('common', true, 15)
}
local finished = run_to_completion(batch)
check(finished, 'five-call batch did not reach the hub')
check(envelope == nil, 'five-call batch left a pending envelope')
check(#EOTA.RitualState.Summary == 5,
  'five-call batch summarized ' .. tostring(#EOTA.RitualState.Summary))

local deep_visits = 0
for _, asset in ipairs(log.maps) do
  if asset == Ritual.DEEP_MAP then deep_visits = deep_visits + 1 end
end
check(deep_visits == 1,
  'exactly one deep-chamber visit expected, saw ' .. tostring(deep_visits))

-------------------------------------------------------------------------------
-- 4. Deterministic staging variants
-------------------------------------------------------------------------------

local sample = result('epic', false, 42)
local first = Ritual.StallHash(sample)
check(first == Ritual.StallHash(result('epic', false, 42)),
  'stall hash is not stable for the same committed result')
check(first ~= Ritual.StallHash(result('epic', false, 43)),
  'stall hash ignores the pull number')
check(Ritual.UsesStall(sample, 4) == Ritual.UsesStall(sample, 4),
  'stall decision is not repeatable')
check(Ritual.UsesStall(result('common', false, 1), 1) == false,
  'common calls must never stall')

-- The stall should be a rare punctuation, not the default rhythm.
local stalls, total = 0, 0
for pull = 1, 400 do
  local candidate = result('rare', false, pull)
  if Ritual.UsesStall(candidate, 3) then stalls = stalls + 1 end
  total = total + 1
end
local rate = stalls / total * 100
check(rate > 3 and rate < 25,
  'stall rate ' .. string.format('%.1f%%', rate) .. ' is outside 3-25%')

-------------------------------------------------------------------------------
-- 5. Tier helpers
-------------------------------------------------------------------------------

check(Assets.NearestTier('burst', 'epic') == 'common',
  'burst tier should fall back to the nearest authored step')
check(Assets.NearestTier('altar', 'mythic') == 'mythic',
  'altar should use its own mythic step')
check(Assets.NearestTier('burst', 'uncommon') == 'common',
  'burst should fall back to common below its authored steps')
check(Ritual.Ramp(result('mythic', true, 1)) == 'mythic',
  'the ring must show the rolled rarity for duplicates too')
check(Ritual.Ramp(result('mythic', false, 1)) == 'mythic',
  'new species must stage in their own ramp')

-------------------------------------------------------------------------------
-- 6. Every animation the layout references must exist as a generated sheet
-------------------------------------------------------------------------------

local CONTENT_OBJECT = 'quest/Echoes_of_the_Abyss/Content/Object/'

local function sheet_exists(anim)
  local handle = io.open(CONTENT_OBJECT .. anim .. '.dir', 'rb')
  if handle == nil then return false end
  handle:close()
  return true
end

for _, placement in ipairs(outer_plan.Objects) do
  check(math.type(placement.Alpha) == 'integer' and
    placement.Alpha >= 1 and placement.Alpha <= 255,
    'placement ' .. tostring(placement.Name) .. ' has no valid draw alpha')
end

local seen_anims = {}
for _, placement in ipairs(outer_plan.Objects) do
  if seen_anims[placement.Anim] == nil then
    seen_anims[placement.Anim] = true
    check(sheet_exists(placement.Anim),
      'missing generated sheet ' .. placement.Anim ..
        '.dir (run tools/New-RitualRecolors.py)')
  end
end

-------------------------------------------------------------------------------
-- 7. Zone registration
--
-- A ground map that exists on disk but is not listed in its zone's GroundMaps
-- array is rejected at runtime with "Invalid Ground Map Name". That failure
-- only shows up after a full game launch, so it is worth one string check.
-------------------------------------------------------------------------------

local ZONE_PATH =
  'quest/Echoes_of_the_Abyss/Data/Zone/eota_echohaven.json'

local zone = io.open(ZONE_PATH, 'r')
check(zone ~= nil, 'Echohaven zone file not found at ' .. ZONE_PATH)
if zone ~= nil then
  local text = zone:read('a')
  zone:close()
  for _, asset in ipairs({ Ritual.OUTER_MAP, Ritual.DEEP_MAP }) do
    check(text:find('"' .. asset .. '"', 1, true) ~= nil,
      asset .. ' is missing from the zone GroundMaps array')
  end
end

-------------------------------------------------------------------------------

print(string.format('ritual_spec: %d checks, %d failure(s)', checks, #failures))
for _, failure in ipairs(failures) do print('  FAIL ' .. failure) end
os.exit(#failures == 0 and 0 or 1)
