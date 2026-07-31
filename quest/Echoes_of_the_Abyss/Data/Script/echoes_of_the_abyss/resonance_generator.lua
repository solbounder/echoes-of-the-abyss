-- Resonance Chamber map generator.
--
-- Follows the same contract as ground_generator.lua: developer mode only, a
-- pinned source map verified by SHA-256, a quest-owned asset name, and a log
-- line that records exactly what was written.
--
-- Unlike the Echohaven generator this one deliberately does *not* clear the
-- source map's entity layer.  The two pinned Friend Area chambers ship with
-- the ASSEMBLY_1..15 spawners their own init scripts drive, and the ritual
-- reuses ASSEMBLY_1 to place the revealed species.  Keeping those spawners
-- avoids constructing spawner entities by hand.  The chamber init scripts
-- remove the unused ones at load time with GROUND:RemoveCharacter, which is
-- exactly what the Friend Area scripts already do.

local Assets = require 'echoes_of_the_abyss.ritual_assets'

local ResonanceGenerator = {}

local BitConverterType = luanet.import_type('System.BitConverter')
local DataManagerType = luanet.import_type('RogueEssence.Data.DataManager')
local DirectoryType = luanet.import_type('System.IO.Directory')
local FileType = luanet.import_type('System.IO.File')
local PathType = luanet.import_type('System.IO.Path')
local SerializerType = luanet.import_type('RogueEssence.Data.Serializer')
local SHA256Type = luanet.import_type('System.Security.Cryptography.SHA256')
local ScrollEdgeType = luanet.import_type('RogueEssence.Dungeon.BaseMap+ScrollEdge')
local TriggerType = luanet.import_type(
  'RogueEssence.Ground.GroundEntity+EEntityTriggerTypes')

-- Source chambers were chosen by measuring the obstacle grid of every vendored
-- Friend Area map: these two have the largest wall-free circle, which is what
-- a five-pillar ring needs.  Echo Cave also happens to be the right room for a
-- Resonance Call, and the frigid cavern is the largest interior in the set, so
-- the deep chamber can carry a wider ring.
ResonanceGenerator.CHAMBERS = {
  outer = {
    AssetName = 'eota_resonance_outer',
    SourceAsset = 'echo_cave',
    SourceFile = 'echo_cave.rsground',
    SourceSHA256 =
      '44BB27AE203794BEACEA4DB02420F80BDB7421464EB25C7BF00484E82F31E90E',
    Name = 'Resonance Chamber',
    NameDE = 'Resonanzkammer'
  },
  deep = {
    AssetName = 'eota_resonance_deep',
    SourceAsset = 'frigid_cavern',
    SourceFile = 'frigid_cavern.rsground',
    SourceSHA256 =
      '02A62DDF662DF4FAFA72FB7E7D365B7BFAADD9165A4E909531A549F2E297910C',
    Name = 'Deep Resonance',
    NameDE = 'Tiefe Resonanz'
  },
  urecho = {
    AssetName = 'eota_resonance_urecho',
    SourceAsset = 'dragon_cave',
    SourceFile = 'dragon_cave.rsground',
    SourceSHA256 =
      'FC445ED55DCEBEB7AC4C943BFA2586455727521B37AD0F7AEC6F1D80D1C1F9C4',
    Name = 'Prismatic Resonance',
    NameDE = 'Prismatische Resonanz'
  }
}

local function sha256(path)
  local bytes = FileType.ReadAllBytes(path)
  local algorithm = SHA256Type.Create()
  local digest = algorithm:ComputeHash(bytes)
  algorithm:Dispose()
  return string.gsub(BitConverterType.ToString(digest), '-', '')
end

local function load_source_map(chamber, source_path)
  assert(type(source_path) == 'string' and source_path ~= '',
    'pinned chamber source path is required')
  assert(FileType.Exists(source_path),
    'pinned chamber source is missing: ' .. source_path)

  local actual_hash = sha256(source_path)
  assert(actual_hash == chamber.SourceSHA256,
    chamber.SourceFile .. ' source hash mismatch: expected ' ..
      chamber.SourceSHA256 .. ', got ' .. actual_hash)

  local stream = FileType.OpenRead(source_path)
  local map = SerializerType.DeserializeData(stream)
  stream:Dispose()
  assert(map ~= nil, chamber.SourceFile .. ' could not be deserialized')
  assert(tostring(map.AssetName) == chamber.SourceAsset,
    'pinned source asset must be ' .. chamber.SourceAsset)
  return map
end

-- Ritual sprites are passive, callback-free and passable.  They cannot trap
-- the player, cannot fire a script, and exist only to be shown and hidden.
local function add_ritual_object(map, placement)
  local anim = RogueEssence.Content.ObjAnimData(placement.Anim, 1)
  -- Draw alpha is what makes a glow read as light rather than as a decal.
  -- The field is part of the serialized ObjAnimData in every stock ground map.
  anim.Alpha = placement.Alpha
  local object = RogueEssence.Ground.GroundObject(
    anim,
    RogueElements.Rect(placement.X, placement.Y, placement.W, placement.H),
    RogueElements.Loc(0, 0),
    false,
    placement.Name)
  object:SetTriggerType(TriggerType.None)
  object.Passable = true
  -- Every ritual sprite starts hidden; the director decides what is visible.
  object.EntEnabled = false
  map:AddObject(object)
  return object
end

function ResonanceGenerator.Apply(map, kind)
  local expected = Assets.CHAMBERS[kind]
  -- Ground maps are sized in tiles, and a tile is 8 * TexSize pixels.  The
  -- pinned floor plans are measured in pixels, so verify the conversion before
  -- placing anything; a mismatch means the wrong source or a changed map.
  local width_px, height_px = Assets.PixelSize(map)
  assert(width_px == expected.WidthPX and height_px == expected.HeightPX,
    'chamber source is ' .. tostring(width_px) .. 'x' .. tostring(height_px) ..
      ' px, expected ' .. tostring(expected.WidthPX) .. 'x' ..
      tostring(expected.HeightPX))

  local plan = Assets.Layout(kind)
  for index = 1, #plan.Objects do
    add_ritual_object(map, plan.Objects[index])
  end

  -- The player stands due south on the ring line, in the gap between pillars 3
  -- and 4, so the formation opens toward them instead of enclosing them.
  map:AddMarker('entrance',
    RogueElements.Loc(plan.EntryX, plan.EntryY),
    RogueElements.Dir8.Up)
  map:AddMarker('ritual_center',
    RogueElements.Loc(plan.CenterX, plan.CenterY),
    RogueElements.Dir8.Down)

  return plan
end

function ResonanceGenerator.Generate(kind, output_path, source_path)
  local chamber = ResonanceGenerator.CHAMBERS[kind]
  assert(chamber ~= nil, 'unknown resonance chamber ' .. tostring(kind))
  assert(_DIAG.DevMode == true,
    'resonance chamber generation is available only in developer mode')
  assert(type(output_path) == 'string' and
    string.match(string.lower(output_path), '%.rsground$') ~= nil,
    'resonance chamber generator requires an .rsground output path')

  local directory = PathType.GetDirectoryName(output_path)
  assert(directory ~= nil and directory ~= '',
    'ground output directory is required')
  DirectoryType.CreateDirectory(directory)

  local map = load_source_map(chamber, source_path)
  local plan = ResonanceGenerator.Apply(map, kind)

  map.AssetName = chamber.AssetName
  map.Name = RogueEssence.LocalText(chamber.Name)
  map.Name.LocalTexts:Add('de', chamber.NameDE)
  map.Released = true
  map.Comment = 'Quest-owned ritual chamber derived from ' ..
    chamber.SourceAsset .. '; generated by resonance_generator.lua'
  map.EdgeView = ScrollEdgeType.Clamp
  map.NoSwitching = true

  DataManagerType.SaveObject(map, output_path)
  assert(FileType.Exists(output_path),
    'resonance chamber ground file was not written')
  PrintInfo('[EOTA] resonance_chamber_generated kind=' .. kind ..
    ' path=' .. output_path ..
    ' size=' .. tostring(map.Width) .. 'x' .. tostring(map.Height) ..
    ' center=' .. tostring(plan.CenterX) .. ',' .. tostring(plan.CenterY) ..
    ' radius=' .. tostring(plan.Radius) ..
    ' objects=' .. tostring(#plan.Objects) ..
    ' source_sha256=' .. chamber.SourceSHA256 ..
    ' entry=entrance')
  return output_path
end

function ResonanceGenerator.GenerateRequested()
  local generated = false
  for kind in pairs(ResonanceGenerator.CHAMBERS) do
    local output_path = System.Environment.GetEnvironmentVariable(
      'EOTA_GENERATE_RESONANCE_' .. string.upper(kind))
    if output_path ~= nil and output_path ~= '' then
      local source_path = System.Environment.GetEnvironmentVariable(
        'EOTA_RESONANCE_' .. string.upper(kind) .. '_SOURCE')
      ResonanceGenerator.Generate(kind, output_path, source_path)
      generated = true
    end
  end
  return generated
end

return ResonanceGenerator
