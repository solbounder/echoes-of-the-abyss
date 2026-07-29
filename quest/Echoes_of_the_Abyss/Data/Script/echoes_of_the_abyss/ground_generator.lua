local GroundGenerator = {}

local BitConverterType = luanet.import_type('System.BitConverter')
local DataManagerType = luanet.import_type('RogueEssence.Data.DataManager')
local DirectoryType = luanet.import_type('System.IO.Directory')
local EntityLayerType = luanet.import_type('RogueEssence.Ground.EntityLayer')
local FileType = luanet.import_type('System.IO.File')
local PathType = luanet.import_type('System.IO.Path')
local SerializerType = luanet.import_type('RogueEssence.Data.Serializer')
local SHA256Type = luanet.import_type('System.Security.Cryptography.SHA256')
local ScrollEdgeType = luanet.import_type('RogueEssence.Dungeon.BaseMap+ScrollEdge')
local GenderType = luanet.import_type('RogueEssence.Data.Gender')
local GroundAnimType = luanet.import_type('RogueEssence.Ground.GroundAnim')
local TriggerType = luanet.import_type(
  'RogueEssence.Ground.GroundEntity+EEntityTriggerTypes')

GroundGenerator.SOURCE_WIDTH = 114
GroundGenerator.WIDTH = 138
GroundGenerator.HEIGHT = 96
GroundGenerator.TEX_SIZE = 1
GroundGenerator.ASSET_NAME = 'eota_echohaven'
GroundGenerator.SOURCE_SHA256 =
  '100705198264A9AE4901B3A5D507FFD71129C9DDB28C590F6E7993FF49CFE140'

local function sha256(path)
  local bytes = FileType.ReadAllBytes(path)
  local algorithm = SHA256Type.Create()
  local digest = algorithm:ComputeHash(bytes)
  algorithm:Dispose()
  return string.gsub(BitConverterType.ToString(digest), '-', '')
end

local function load_source_map(source_path)
  assert(type(source_path) == 'string' and source_path ~= '',
    'pinned base_camp_2 source path is required')
  assert(FileType.Exists(source_path),
    'pinned base_camp_2 source is missing: ' .. source_path)

  local actual_hash = sha256(source_path)
  assert(actual_hash == GroundGenerator.SOURCE_SHA256,
    'base_camp_2 source hash mismatch: expected ' ..
      GroundGenerator.SOURCE_SHA256 .. ', got ' .. actual_hash)

  local stream = FileType.OpenRead(source_path)
  local map = SerializerType.DeserializeData(stream)
  stream:Dispose()
  assert(map ~= nil, 'pinned base_camp_2 source could not be deserialized')
  assert(map.AssetName == 'base_camp_2',
    'pinned source asset must be base_camp_2')
  assert(map.Width == GroundGenerator.SOURCE_WIDTH and
      map.Height == GroundGenerator.HEIGHT and
      map.TexSize == GroundGenerator.TEX_SIZE,
    'pinned base_camp_2 dimensions changed')
  return map
end

local function copy_cell(map, destination_x, destination_y, source_x, source_y)
  for layer_index = 0, map.Layers.Count - 1 do
    local layer = map.Layers[layer_index]
    layer.Tiles[destination_x][destination_y] =
      layer.Tiles[source_x][source_y]:Copy()
  end
  map:SetObstacle(destination_x, destination_y,
    map:GetObstacle(source_x, source_y))
end

local function copy_town_pattern(map, source_x, source_y, width, height,
    destination_x, destination_y)
  for offset_x = 0, width - 1 do
    for offset_y = 0, height - 1 do
      copy_cell(map, destination_x + offset_x, destination_y + offset_y,
        source_x + offset_x, source_y + offset_y)
    end
  end

  -- Base Town's flowers and stump chairs are decoration-layer animations,
  -- not tiles.  Clone only those inside the full pattern rectangle so the
  -- copied stand retains the same edge dressing as its authored source.
  local pixel_x = source_x * 8
  local pixel_y = source_y * 8
  local pixel_right = (source_x + width) * 8
  local pixel_bottom = (source_y + height) * 8
  local delta = RogueElements.Loc(
    (destination_x - source_x) * 8,
    (destination_y - source_y) * 8)
  for layer_index = 0, map.Decorations.Count - 1 do
    local layer = map.Decorations[layer_index]
    local originals = {}
    for anim_index = 0, layer.Anims.Count - 1 do
      local anim = layer.Anims[anim_index]
      if anim.MapLoc.X >= pixel_x and anim.MapLoc.X < pixel_right and
          anim.MapLoc.Y >= pixel_y and anim.MapLoc.Y < pixel_bottom then
        originals[#originals + 1] = anim
      end
    end
    for index = 1, #originals do
      local clone = GroundAnimType(originals[index])
      clone.MapLoc = clone.MapLoc + delta
      layer.Anims:Add(clone)
    end
  end
end

local function extend_east_wing(map)
  -- Dir8.Left anchors the existing 114 columns to the left.  PMDO therefore
  -- appends the new collision/texture cells on the east without moving any
  -- legacy entity, marker, or save position.
  map:ResizeJustified(GroundGenerator.WIDTH, GroundGenerator.HEIGHT,
    RogueElements.Dir8.Left)

  -- Repeat the source town's complete eastern tile section first.  It keeps
  -- the authored forest border intact while the service plots below replace
  -- the otherwise empty lawn with complete Base Town compositions.
  for x = 114, 137 do
    for y = 0, GroundGenerator.HEIGHT - 1 do
      copy_cell(map, x, y, x - 24, y)
    end
  end

  -- Base Town groups its services in compact 22-column plots: a planted or
  -- fenced edge, a short path from the common road, a counter clearing, and
  -- small asymmetrical flower/stump accents.  Copying the full plots (rather
  -- than isolated counter tiles) carries that grammar into the east wing.
  -- The first column starts inside the formerly empty source-map lawn, so the
  -- old and new halves read as one town instead of two maps joined by grass.
  copy_town_pattern(map, 18, 4, 22, 29, 88, 4)
  copy_town_pattern(map, 62, 4, 22, 29, 110, 4)
  copy_town_pattern(map, 18, 55, 22, 23, 88, 55)
  copy_town_pattern(map, 42, 55, 22, 23, 110, 55)

  -- Reuse Base Town's central north/south footpath between the plot rows.
  -- One shared lane keeps the annex compact; a second copy visually split
  -- the district with a hedge/tree wall instead of improving navigation.
  copy_town_pattern(map, 49, 29, 9, 26, 94, 29)

  -- The copied lower service plots contain southbound paths in their source
  -- context.  Echohaven has no southern exit here, so seal those dead ends
  -- with a continuous authored Base Town forest strip.
  copy_town_pattern(map, 20, 78, 50, 18, 88, 78)
end

local function normalize_decorations(map)
  for layer_index = 0, map.Decorations.Count - 1 do
    local layer = map.Decorations[layer_index]
    for anim_index = 0, layer.Anims.Count - 1 do
      local animation = layer.Anims[anim_index].ObjectAnim
      if animation.FrameTime < 1 then animation.FrameTime = 1 end
    end
  end
end

local function add_object(map, name, anim, frame_time, x, y,
    width, height, offset_x, offset_y, trigger, passable)
  assert(type(frame_time) == 'number' and frame_time >= 1,
    'ground object ' .. name .. ' requires a positive animation frame time')
  local object = RogueEssence.Ground.GroundObject(
    RogueEssence.Content.ObjAnimData(anim, frame_time),
    RogueElements.Rect(x, y, width, height),
    RogueElements.Loc(offset_x, offset_y),
    false,
    name)
  object:SetTriggerType(trigger)
  object.Passable = passable
  map:AddObject(object)
  return object
end

local function add_action(map, name, anim, x, y, width, height,
    offset_x, offset_y)
  return add_object(map, name, anim, 1, x, y, width, height,
    offset_x, offset_y, TriggerType.Action, false)
end

local function add_passive_object(map, name, anim, x, y, width, height,
    offset_x, offset_y, passable)
  return add_object(map, name, anim, 1, x, y, width, height,
    offset_x, offset_y, TriggerType.None, passable)
end

local function add_touch_object(map, name, x, y, width, height)
  return add_object(map, name, '', 1, x, y, width, height,
    0, 0, TriggerType.Touch, false)
end

local function add_character(map, name, species, gender, x, y, direction, trigger)
  local character = RogueEssence.Ground.GroundChar(
    RogueEssence.Dungeon.MonsterID(species, 0, 'normal', gender),
    RogueElements.Loc(x, y),
    direction,
    name)
  -- GroundChar:SetTriggerType is intentionally a no-op in PMDO; assign the
  -- serialized property directly so these visual NPCs cannot fire callbacks.
  character.TriggerType = trigger or TriggerType.None
  map:AddMapChar(character)
  return character
end

local function replace_entities(map)
  map.ActiveChar = nil
  map.Entities:Clear()
  map.Entities:Add(EntityLayerType('EOTA Hub'))

  -- The eleven and only eleven callback-bearing objects. They sit directly on
  -- Base Town's existing service art so a stand and its NPC cannot both fire.
  add_action(map, 'Abyss_Gate', 'Mission_Board',
    440, 376, 40, 24, 16, 32)
  add_action(map, 'Team_House_Entrance', 'House_Normal',
    560, 304, 16, 16, 50, 95)
  add_action(map, 'Kecleon_Stall', '',
    240, 512, 16, 16, 0, 0)
  add_action(map, 'Recruitment_Focus', '',
    240, 144, 16, 16, 0, 0)
  add_action(map, 'Timburr_Site', '',
    576, 144, 16, 16, 0, 0)
  add_action(map, 'Bank_Service', '',
    464, 528, 16, 16, 0, 0)
  add_action(map, 'Storage_Service', '',
    576, 512, 24, 16, 0, 0)
  add_action(map, 'Training_Service', '',
    352, 528, 16, 16, 0, 0)
  add_action(map, 'Audino_Service', '',
    672, 104, 48, 40, 0, 0)
  add_action(map, 'Cafe_Service', '',
    744, 184, 48, 40, 0, 0)
  add_action(map, 'Bidoof_Service', '',
    752, 320, 48, 40, 0, 0)
  add_action(map, 'Noctowl_Service', '',
    784, 144, 16, 16, 0, 0)
  add_action(map, 'Klefki_Service', '',
    960, 144, 16, 16, 0, 0)
  add_action(map, 'Kirlia_Service', '',
    784, 528, 16, 16, 0, 0)
  add_action(map, 'Croagunk_Service', '',
    256, 640, 16, 16, 0, 0)
  add_action(map, 'Combee_Service', '',
    416, 640, 16, 16, 0, 0)
  add_action(map, 'Porygon2_Service', '',
    672, 640, 16, 16, 0, 0)
  add_action(map, 'Makuhita_Service', '',
    848, 640, 16, 16, 0, 0)

  -- Origins used these two full-edge touch objects as exits.  Reusing their
  -- exact colliders keeps every forested border sealed while turning the two
  -- visible paths into intuitive expedition entrances.
  add_touch_object(map, 'West_Expedition_Exit', 0, 0, 4, 768)
  add_touch_object(map, 'North_Expedition_Exit', 0, 0, 1104, 4)
  add_touch_object(map, 'East_Expedition_Exit', 1100, 0, 4, 768)

  -- A separate, callback-free marker versions the sanitized quest layout.
  -- It is passable and visually empty, so unlike the former V2 sentinel it
  -- cannot secretly double as collision or an interaction target.
  add_passive_object(map, 'EOTA_Hub_Layout_V10', '',
    8, 8, 1, 1, 0, 0, true)

  -- The old tree-building entrance is visibly reserved for a future post
  -- office. Assembly is owned only by Chatot's separate house-backed stand.
  add_action(map, 'Post_Office', '',
    408, 152, 16, 16, 0, 0)

  -- Keep the two source-map stump tables as visual-only GroundObjects.
  add_passive_object(map, 'Stump_Table_West', 'Stump_Table',
    672, 104, 48, 40, 0, 8, false)
  add_passive_object(map, 'Stump_Table_East', 'Stump_Table',
    744, 184, 48, 40, 0, 8, false)

  -- Bidoof follows the exact side-owner + stump-table grammar already used
  -- by Audino and Spinda.  A small callback-free supply stack gives the
  -- service its own identity without covering paths or copied counters.
  add_passive_object(map, 'Bidoof_Table', 'Stump_Table',
    752, 320, 48, 40, 0, 8, false)
  add_passive_object(map, 'Bidoof_Supplies', 'Logs_Stacked',
    808, 328, 48, 48, 0, 0, false)

  add_passive_object(map, 'Noctowl_Board', 'Mission_Board',
    736, 128, 40, 24, 16, 32, false)
  add_passive_object(map, 'Klefki_Chest', 'Chest',
    1008, 160, 40, 40, 0, 0, false)

  -- NPCs are decorative/visual anchors.  Services are opened only through the
  -- aligned action objects above, eliminating duplicate stand/NPC callbacks.
  add_character(map, 'Xatu', 'xatu', GenderType.Genderless,
    240, 128, RogueElements.Dir8.Down)
  add_character(map, 'Kecleon', 'kecleon', GenderType.Male,
    240, 496, RogueElements.Dir8.Down)
  add_character(map, 'Timburr', 'timburr', GenderType.Male,
    576, 126, RogueElements.Dir8.Down)
  add_character(map, 'Duskull', 'duskull', GenderType.Male,
    464, 512, RogueElements.Dir8.Down)
  add_character(map, 'Kangaskhan', 'kangaskhan', GenderType.Female,
    580, 496, RogueElements.Dir8.Down)
  add_character(map, 'Electivire', 'electivire', GenderType.Male,
    352, 512, RogueElements.Dir8.Down)
  add_character(map, 'Dusknoir', 'dusknoir', GenderType.Male,
    480, 240, RogueElements.Dir8.Down, TriggerType.Action)
  add_character(map, 'Celebi', 'celebi', GenderType.Genderless,
    624, 600, RogueElements.Dir8.Down, TriggerType.Action)
  add_character(map, 'Chatot', 'chatot', GenderType.Male,
    544, 304, RogueElements.Dir8.Down, TriggerType.Action)
  add_character(map, 'Audino', 'audino', GenderType.Female,
    656, 120, RogueElements.Dir8.Right)
  add_character(map, 'Spinda', 'spinda', GenderType.Male,
    728, 200, RogueElements.Dir8.Right)
  add_character(map, 'Bidoof', 'bidoof', GenderType.Male,
    736, 336, RogueElements.Dir8.Right)
  add_character(map, 'Noctowl', 'noctowl', GenderType.Male,
    784, 128, RogueElements.Dir8.Down)
  add_character(map, 'Klefki', 'klefki', GenderType.Genderless,
    960, 128, RogueElements.Dir8.Down)
  add_character(map, 'Kirlia', 'kirlia', GenderType.Female,
    784, 512, RogueElements.Dir8.Down)
  add_character(map, 'Croagunk', 'croagunk', GenderType.Male,
    256, 608, RogueElements.Dir8.Down)
  add_character(map, 'Combee', 'combee', GenderType.Female,
    416, 608, RogueElements.Dir8.Down)
  add_character(map, 'Porygon2', 'porygon2', GenderType.Genderless,
    672, 608, RogueElements.Dir8.Down)
  add_character(map, 'Makuhita', 'makuhita', GenderType.Male,
    848, 608, RogueElements.Dir8.Down)

  -- P6 staging lawn: four visually separated, callback-free groups.  They
  -- begin enabled for Ground Editor visibility and are hidden by population.lua
  -- at runtime until their TownDevelopmentPoints threshold is reached.
  add_character(map, 'Visitor_Sentret', 'sentret', GenderType.Male,
    840, 256, RogueElements.Dir8.Down, TriggerType.Action)
  add_character(map, 'Visitor_Rattata', 'rattata', GenderType.Female,
    856, 256, RogueElements.Dir8.Down, TriggerType.Action)
  add_character(map, 'Visitor_Zigzagoon', 'zigzagoon', GenderType.Male,
    872, 256, RogueElements.Dir8.Down, TriggerType.Action)
  add_character(map, 'Builder_Machop', 'machop', GenderType.Male,
    936, 256, RogueElements.Dir8.Down, TriggerType.Action)
  add_character(map, 'Builder_Geodude', 'geodude', GenderType.Male,
    952, 256, RogueElements.Dir8.Down, TriggerType.Action)
  add_character(map, 'Builder_Diglett', 'diglett', GenderType.Male,
    968, 256, RogueElements.Dir8.Down, TriggerType.Action)
  add_character(map, 'Garden_Budew', 'budew', GenderType.Female,
    840, 320, RogueElements.Dir8.Down, TriggerType.Action)
  add_character(map, 'Garden_Bellossom', 'bellossom', GenderType.Female,
    856, 320, RogueElements.Dir8.Down, TriggerType.Action)
  add_character(map, 'Garden_Sunflora', 'sunflora', GenderType.Female,
    872, 320, RogueElements.Dir8.Down, TriggerType.Action)
  add_character(map, 'Resident_Marill', 'marill', GenderType.Female,
    936, 320, RogueElements.Dir8.Down, TriggerType.Action)
  add_character(map, 'Resident_Skitty', 'skitty', GenderType.Female,
    952, 320, RogueElements.Dir8.Down, TriggerType.Action)
  add_character(map, 'Resident_Togetic', 'togetic', GenderType.Male,
    968, 320, RogueElements.Dir8.Down, TriggerType.Action)

  map:AddMarker(
    'entrance',
    RogueElements.Loc(440, 328),
    RogueElements.Dir8.Down)
  map:AddMarker('entrance_team_house', RogueElements.Loc(560, 320),
    RogueElements.Dir8.Down)
  map:AddMarker('entrance_post_office', RogueElements.Loc(408, 168),
    RogueElements.Dir8.Down)
end

function GroundGenerator.Generate(output_path, source_path)
  assert(_DIAG.DevMode == true,
    'Echohaven ground generation is available only in developer mode')
  assert(type(output_path) == 'string' and
    string.match(string.lower(output_path), '%.rsground$') ~= nil,
    'Echohaven generator requires an .rsground output path')

  local directory = PathType.GetDirectoryName(output_path)
  assert(directory ~= nil and directory ~= '', 'ground output directory is required')
  DirectoryType.CreateDirectory(directory)

  local map = load_source_map(source_path)
  normalize_decorations(map)
  extend_east_wing(map)
  replace_entities(map)

  map.AssetName = GroundGenerator.ASSET_NAME
  map.Name = RogueEssence.LocalText('Echohaven')
  map.Name.LocalTexts:Add('de', 'Echohafen')
  map.Released = true
  map.Comment = 'Quest-owned sanitized import of Origins base_camp_2; ' ..
    'generated by ground_generator.lua'
  map.EdgeView = ScrollEdgeType.Clamp
  map.NoSwitching = false

  DataManagerType.SaveObject(map, output_path)
  assert(FileType.Exists(output_path), 'Echohaven ground file was not written')
  PrintInfo('[EOTA] echohaven_ground_generated path=' .. output_path ..
    ' size=' .. tostring(map.Width) .. 'x' .. tostring(map.Height) ..
    ' tex_size=' .. tostring(map.TexSize) ..
    ' source_sha256=' .. GroundGenerator.SOURCE_SHA256 ..
    ' entry=entrance')
  PrintInfo('[EOTA] echohaven_ground_entities objects=' ..
    'Abyss_Gate,Team_House_Entrance,Post_Office,Kecleon_Stall,Recruitment_Focus,Timburr_Site,' ..
    'Bank_Service,Storage_Service,Training_Service,Audino_Service,Cafe_Service,' ..
    'Bidoof_Service,Noctowl_Service,Klefki_Service,Kirlia_Service,' ..
    'Croagunk_Service,Combee_Service,Porygon2_Service,Makuhita_Service,' ..
    'West_Expedition_Exit,North_Expedition_Exit,East_Expedition_Exit,' ..
    'EOTA_Hub_Layout_V10,' ..
    'Stump_Table_West,Stump_Table_East,Bidoof_Table,Bidoof_Supplies,' ..
    'Noctowl_Board,Klefki_Chest ' ..
    'chars=Xatu,Kecleon,Timburr,Duskull,Kangaskhan,Electivire,Dusknoir,Celebi,Chatot,Audino,' ..
    'Spinda,Bidoof,Noctowl,Klefki,Kirlia,Croagunk,Combee,Porygon2,Makuhita,' ..
    'Visitor_Sentret,Visitor_Rattata,Visitor_Zigzagoon,' ..
    'Builder_Machop,Builder_Geodude,Builder_Diglett,' ..
    'Garden_Budew,Garden_Bellossom,Garden_Sunflora,' ..
    'Resident_Marill,Resident_Skitty,Resident_Togetic')
  return output_path
end

function GroundGenerator.GenerateRequested()
  local output_path = System.Environment.GetEnvironmentVariable(
    'EOTA_GENERATE_ECHOHAVEN_GROUND')
  if output_path == nil or output_path == '' then return false end
  local token = System.Environment.GetEnvironmentVariable('EOTA_SMOKE_TOKEN')
  if token ~= nil and token ~= '' then
    PrintInfo('[EOTA] echohaven_ground_generation_token=' .. token)
  end
  local source_path = System.Environment.GetEnvironmentVariable(
    'EOTA_ECHOHAVEN_BASE_GROUND_SOURCE')
  GroundGenerator.Generate(output_path, source_path)
  local result_path = System.Environment.GetEnvironmentVariable(
    'EOTA_GENERATE_ECHOHAVEN_GROUND_RESULT')
  if result_path ~= nil and result_path ~= '' then
    FileType.WriteAllText(result_path,
      'token=' .. tostring(token or '') .. ' output=' .. output_path)
  end
  return true
end

return GroundGenerator
