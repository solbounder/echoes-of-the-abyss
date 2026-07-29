--[[
    init.lua
]]--
require 'origin.common'
local FriendAreas = require 'echoes_of_the_abyss.friend_areas'
local beau_plains = {}

-------------------------------
-- Map Callbacks
-------------------------------
function beau_plains.Init(map)
  PrintInfo("=>> Init_beau_plains")
  local allowed_species = FriendAreas.Allowed('beau_plains')
  GROUND:RefreshPlayer()
  for i = 1, 15 do
    GROUND:RemoveCharacter("ASSEMBLY_" .. tostring(i))
  end
  local residents = FriendAreas.Residents('beau_plains')
  local assemblyCount = #residents
  local spawn_index = 1
  for i = 0, assemblyCount - 1 do
    if spawn_index > 15 then break end
    local p = residents[i + 1]
    local species = p.BaseForm.Species:lower()
    local form_index = p.BaseForm.Form or 0
    local allowed = allowed_species[species]
    if allowed == true then
      local spawn_name = "ASSEMBLY_" .. tostring(spawn_index)
      GROUND:SpawnerSetSpawn(spawn_name, p)
      GROUND:SpawnerDoSpawn(spawn_name)
      spawn_index = spawn_index + 1
    elseif type(allowed) == "table" then
      if form_index >= allowed.min_form and form_index <= allowed.max_form then
        local spawn_name = "ASSEMBLY_" .. tostring(spawn_index)
        GROUND:SpawnerSetSpawn(spawn_name, p)
        GROUND:SpawnerDoSpawn(spawn_name)
        spawn_index = spawn_index + 1
      end
    end
  end
  COMMON.CreateWalkArea("ASSEMBLY_1", 185, 186, 12, 12)
  COMMON.CreateWalkArea("ASSEMBLY_2", 41, 220, 12, 12)
  COMMON.CreateWalkArea("ASSEMBLY_3", 329, 154, 12, 12)
  COMMON.CreateWalkArea("ASSEMBLY_4", 251, 134, 12, 12)
  COMMON.CreateWalkArea("ASSEMBLY_5", 424, 201, 12, 12)
  COMMON.CreateWalkArea("ASSEMBLY_6", 304, 251, 12, 12)
  COMMON.CreateWalkArea("ASSEMBLY_7", 352, 212, 12, 12)
  COMMON.CreateWalkArea("ASSEMBLY_8", 130, 241, 12, 12)
  COMMON.CreateWalkArea("ASSEMBLY_9", 219, 247, 12, 12)
  COMMON.CreateWalkArea("ASSEMBLY_10", 383, 277, 12, 12)
  COMMON.CreateWalkArea("ASSEMBLY_11", 43, 294, 12, 12)
  COMMON.CreateWalkArea("ASSEMBLY_12", 181, 130, 12, 12)
  COMMON.CreateWalkArea("ASSEMBLY_13", 275, 186, 12, 12)
  COMMON.CreateWalkArea("ASSEMBLY_14", 109, 175, 12, 12)
  COMMON.CreateWalkArea("ASSEMBLY_15", 450, 258, 12, 12)
end



function beau_plains.Enter(map)
  map.EdgeView = RogueEssence.Dungeon.BaseMap.ScrollEdge.Clamp
  GAME:FadeIn(20)
end

function beau_plains.Exit(map) 
end
function beau_plains.Update(map)


end
function beau_plains.GameSave(map) 
end

function beau_plains.GameLoad(map)
  GAME:FadeIn(20)
end

-------------------------------
-- Entities Callbacks
-------------------------------
function beau_plains.EXIT_Touch(obj, activator)
  local dungeon_entrances = {}
  local ground_entrances = {
    {Flag=true, Zone='eota_friend_area', ID=2, Entry=1},
    {Flag=true, Zone='eota_friend_area', ID=4, Entry=0},
    {Flag=true, Zone='eota_friend_area', ID=5, Entry=0}
  }
  FriendAreas.ShowDestinationMenu(ground_entrances)
end
function beau_plains.AssemblyInteract(chara, target)
    GROUND:CharTurnToChar(target, chara)
    FriendAreas.ShowResident(target)
end
for i = 1, 15 do
  beau_plains["ASSEMBLY_" .. i .. "_Action"] = function(chara, activator)
    beau_plains.AssemblyInteract(activator, chara)
  end
end

return beau_plains
