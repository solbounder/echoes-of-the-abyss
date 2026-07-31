-- Resonance Chamber asset and layout contract.
--
-- This module is the single source of truth shared by the map generator
-- (resonance_generator.lua) and the runtime director (ritual.lua).  The
-- generator places exactly the objects this file names; the director shows and
-- hides exactly the same names.  Keeping both sides on one table is what stops
-- the map and the script from silently drifting apart.
--
-- Every sprite is a recolor of a sheet the Quest already vendors, produced by
-- tools/New-RitualRecolors.py.  No new pixel art exists in this feature.

local RitualAssets = {}

-- Ground maps store tiles, not pixels.  A tile is 8 * TexSize pixels wide, and
-- TexSize is *not* the same across maps: Echohaven's base_camp_2 source is
-- TexSize 1 (8px tiles), while the vendored chamber maps are TexSize 3 (24px
-- tiles).  Multiplying Width by a hard-coded 8 therefore lands at a fifth of
-- the intended position, in the map's upper-left corner.
RitualAssets.TILE_BASE_PX = 8

function RitualAssets.PixelSize(map)
  assert(map ~= nil and math.type(map.Width) == 'integer' and
    math.type(map.Height) == 'integer' and math.type(map.TexSize) == 'integer' and
    map.TexSize >= 1, 'ritual layout requires a loaded ground map')
  local scale = RitualAssets.TILE_BASE_PX * map.TexSize
  return map.Width * scale, map.Height * scale
end

-- The imported sheets stop at mythic. Urecho is deliberately rendered as a
-- synchronized cycle through these five existing colours, so adding the sixth
-- gameplay tier does not create or regenerate any sprite sheet.
RitualAssets.TIERS = { 'common', 'uncommon', 'rare', 'epic', 'mythic' }
RitualAssets.RESULT_TIERS = {
  'common', 'uncommon', 'rare', 'epic', 'mythic', 'urecho'
}
RitualAssets.ALL_TIERS = {
  'dormant', 'common', 'uncommon', 'rare', 'epic', 'mythic'
}

RitualAssets.TIER_INDEX = {
  common = 1, uncommon = 2, rare = 3, epic = 4, mythic = 5, urecho = 6
}

-- Tiers at or above this index break through into the deep chamber.
RitualAssets.DEEP_TIER = 4

RitualAssets.PILLAR_COUNT = 5

-- Ring placement per chamber, in map pixels.
--
-- These are runtime-verified visual centres of the authored rooms, not merely
-- half the canvas dimensions.  Echo Cave's composition is deliberately
-- weighted toward its lower clearing; Dragon Cave needs a small downward
-- correction for its asymmetrical border.  The radius was measured against
-- each source map's obstacle grid so all five pillar sprites remain clear of
-- the walls.  The sources are SHA-256 pinned by resonance_generator.lua.
--
--   echo_cave     504x360 px, visual centre (244, 244)
--   frigid_cavern 480x360 px, visual centre (240, 180)
--   dragon_cave   456x312 px, visual centre (224, 212)
--
-- The player stands due south on the ring line, in the gap between pillars 3
-- and 4, so the formation opens toward them.
RitualAssets.CHAMBERS = {
  outer = { CenterX = 244, CenterY = 244, Radius = 88,
            WidthPX = 504, HeightPX = 360 },
  deep  = { CenterX = 240, CenterY = 180, Radius = 96,
            WidthPX = 480, HeightPX = 360 },
  urecho = { CenterX = 224, CenterY = 212, Radius = 72,
             WidthPX = 456, HeightPX = 312 }
}

-- Nominal drawn size per role, taken from the source sheets.  Object colliders
-- are built at these sizes with a zero draw offset, matching the simple
-- Chest/Stump_Table placements in ground_generator.lua.
-- `Alpha` is the per-object draw alpha carried by ObjAnimData (0-255).  It is
-- what separates light from plastic: a fully opaque glow sprite sits on top of
-- the scene like a sticker, while the same sprite at ~150 blends into the room
-- and reads as light falling on the floor.  Solid objects stay at 255.
RitualAssets.SHEETS = {
  pillar    = { W = 82, H = 82, Alpha = 255, Tiers = RitualAssets.ALL_TIERS },
  altar     = { W = 77, H = 77, Alpha = 255, Tiers = RitualAssets.ALL_TIERS },
  orb       = { W = 16, H = 16, Alpha = 235, Tiers = RitualAssets.ALL_TIERS },
  halo      = { W = 38, H = 39, Alpha = 190, Tiers = RitualAssets.ALL_TIERS },
  arc_thin  = { W = 80, H = 7,  Alpha = 200, Tiers = { 'epic', 'mythic' } },
  arc_heavy = { W = 96, H = 41, Alpha = 190, Tiers = { 'epic', 'mythic' } },
  burst     = { W = 21, H = 17, Alpha = 220, Tiers = { 'common', 'mythic' } }
}

-- Sound cues.  Every name here is already in use elsewhere in the Quest, so
-- none of them is a guess about the dump's sound table.  A richer ascending
-- ladder can be swapped in once the pinned SE list has been confirmed; the
-- director plays each cue through a protected call, so an unknown name can
-- never interrupt a reveal.
RitualAssets.SOUNDS = {
  Ignition = {
    'DUN_Money', 'DUN_Money', 'DUN_Money',
    'EVT_Evolution_Start', 'DUN_Explosion'
  },
  Threshold = 'EVT_Evolution_Start',
  Burst = 'DUN_Explosion',
  Skip = 'Menu/Skip',
  Fanfare = {
    common = 'Fanfare/Promotion',
    uncommon = 'Fanfare/Promotion',
    rare = 'Fanfare/Promotion',
    epic = 'Fanfare/Treasure',
    mythic = 'Fanfare/Treasure',
    urecho = 'Fanfare/Treasure'
  }
}

local function valid_tier(role, tier)
  local sheet = RitualAssets.SHEETS[role]
  assert(sheet ~= nil, 'unknown ritual role ' .. tostring(role))
  for index = 1, #sheet.Tiers do
    if sheet.Tiers[index] == tier then return true end
  end
  return false
end

function RitualAssets.Anim(role, tier)
  assert(valid_tier(role, tier),
    'ritual role ' .. tostring(role) .. ' has no ' .. tostring(tier) .. ' tier')
  return 'eota_res_' .. role .. '_' .. tier
end

-- The nearest generated tier at or below the requested one.  Roles such as the
-- burst are authored at two steps rather than six, so the director can ask for
-- any tier and still receive a real sheet.
function RitualAssets.NearestTier(role, tier)
  local sheet = RitualAssets.SHEETS[role]
  assert(sheet ~= nil, 'unknown ritual role ' .. tostring(role))
  local wanted = RitualAssets.TIER_INDEX[tier] or 0
  local best = sheet.Tiers[1]
  for index = 1, #sheet.Tiers do
    local candidate = sheet.Tiers[index]
    local rank = RitualAssets.TIER_INDEX[candidate] or 0
    if rank <= wanted then best = candidate end
  end
  return best
end

function RitualAssets.PillarName(index, tier)
  assert(math.type(index) == 'integer' and index >= 1 and
    index <= RitualAssets.PILLAR_COUNT, 'invalid ritual pillar index')
  return 'Res_Pillar_' .. tostring(index) .. '_' .. tier
end

function RitualAssets.ArcName(index, weight, tier)
  assert(math.type(index) == 'integer' and index >= 1 and
    index <= RitualAssets.PILLAR_COUNT, 'invalid ritual arc index')
  return 'Res_Arc_' .. weight .. '_' .. tostring(index) .. '_' .. tier
end

function RitualAssets.CenterName(role, tier)
  return 'Res_' .. role .. '_' .. tier
end

-- Ring geometry.  Pillar 1 is due north; the rest follow clockwise at 72
-- degree steps, which is the order the ignition ladder lights them in.
function RitualAssets.RingPoint(index, center_x, center_y, radius)
  local angle = (index - 1) * (2 * math.pi / RitualAssets.PILLAR_COUNT)
  return
    math.floor(center_x + radius * math.sin(angle) + 0.5),
    math.floor(center_y - radius * math.cos(angle) + 0.5)
end

-- Midpoint between pillar `index` and its clockwise neighbour, pulled slightly
-- inward so an arc reads as crossing the ring rather than orbiting outside it.
function RitualAssets.ArcPoint(index, center_x, center_y, radius)
  local angle = (index - 0.5) * (2 * math.pi / RitualAssets.PILLAR_COUNT)
  local inner = radius * 0.82
  return
    math.floor(center_x + inner * math.sin(angle) + 0.5),
    math.floor(center_y - inner * math.cos(angle) + 0.5)
end

local function placement(name, role, tier, x, y)
  local sheet = RitualAssets.SHEETS[role]
  return {
    Name = name,
    Anim = RitualAssets.Anim(role, tier),
    -- Anchor is the drawn sprite's top-left, so a placement is centred by
    -- subtracting half the nominal size.  If the engine turns out to anchor
    -- differently, DRAW_ADJUST_X/Y below is the single tuning point.
    X = x - math.floor(sheet.W / 2) + RitualAssets.DRAW_ADJUST_X,
    Y = y - math.floor(sheet.H / 2) + RitualAssets.DRAW_ADJUST_Y,
    W = sheet.W,
    H = sheet.H,
    Alpha = sheet.Alpha,
    Role = role,
    Tier = tier
  }
end

-- Tuning points for the first in-editor visual pass.  DRAW_ADJUST shifts every
-- sprite if the engine anchors object art differently than assumed;
-- CENTER_OFFSET moves the whole ring off the geometric map centre if the
-- source chamber's floor is not centred.  Both are read by Layout, so a single
-- edit here repositions the generator and the director together.
RitualAssets.DRAW_ADJUST_X = 0
RitualAssets.DRAW_ADJUST_Y = 0
RitualAssets.CENTER_OFFSET_X = 0
RitualAssets.CENTER_OFFSET_Y = 0

-- Complete object plan for one chamber.  The deep chamber uses the same
-- five-pillar topology at a wider radius, so the transition reads as the same
-- ritual one level down rather than as a different room.
function RitualAssets.Layout(kind)
  local chamber = RitualAssets.CHAMBERS[kind]
  assert(chamber ~= nil, 'unknown resonance chamber ' .. tostring(kind))

  local center_x = chamber.CenterX + RitualAssets.CENTER_OFFSET_X
  local center_y = chamber.CenterY + RitualAssets.CENTER_OFFSET_Y
  local radius = chamber.Radius
  local plan = {
    Kind = kind,
    CenterX = center_x,
    CenterY = center_y,
    Radius = radius,
    EntryX = center_x,
    EntryY = center_y + radius,
    Objects = {}
  }
  local objects = plan.Objects

  for index = 1, RitualAssets.PILLAR_COUNT do
    local x, y = RitualAssets.RingPoint(index, center_x, center_y, radius)
    for _, tier in ipairs(RitualAssets.SHEETS.pillar.Tiers) do
      objects[#objects + 1] = placement(
        RitualAssets.PillarName(index, tier), 'pillar', tier, x, y)
    end
    -- Halos sit under each pillar as its floor bloom.
    for _, tier in ipairs(RitualAssets.SHEETS.halo.Tiers) do
      objects[#objects + 1] = placement(
        'Res_PillarHalo_' .. tostring(index) .. '_' .. tier,
        'halo', tier, x, y + 24)
    end
  end

  for index = 1, RitualAssets.PILLAR_COUNT do
    local x, y = RitualAssets.ArcPoint(index, center_x, center_y, radius)
    for _, tier in ipairs(RitualAssets.SHEETS.arc_thin.Tiers) do
      objects[#objects + 1] = placement(
        RitualAssets.ArcName(index, 'thin', tier), 'arc_thin', tier, x, y)
      objects[#objects + 1] = placement(
        RitualAssets.ArcName(index, 'heavy', tier), 'arc_heavy', tier, x, y)
    end
  end

  for _, tier in ipairs(RitualAssets.SHEETS.altar.Tiers) do
    objects[#objects + 1] = placement(
      RitualAssets.CenterName('Altar', tier), 'altar', tier, center_x, center_y)
  end
  for _, tier in ipairs(RitualAssets.SHEETS.orb.Tiers) do
    objects[#objects + 1] = placement(
      RitualAssets.CenterName('Orb', tier), 'orb', tier, center_x, center_y - 18)
  end
  for _, tier in ipairs(RitualAssets.SHEETS.halo.Tiers) do
    objects[#objects + 1] = placement(
      RitualAssets.CenterName('Halo', tier), 'halo', tier, center_x, center_y)
  end
  for _, tier in ipairs(RitualAssets.SHEETS.burst.Tiers) do
    objects[#objects + 1] = placement(
      RitualAssets.CenterName('Burst', tier), 'burst', tier,
      center_x, center_y - 18)
  end

  return plan
end

-- Every object name a chamber contains, used for the reset pass.
function RitualAssets.AllNames(plan)
  assert(type(plan) == 'table' and type(plan.Objects) == 'table',
    'ritual name list requires a layout plan')
  local names = {}
  for index = 1, #plan.Objects do names[index] = plan.Objects[index].Name end
  return names
end

return RitualAssets
