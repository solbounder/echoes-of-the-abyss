--[[
    init.lua
    Description: Deep Resonance Chamber. Only Epic and Mythic calls break
    through into this map, and only for their reveal beat.
]]--
-- Commonly included lua functions and data
require 'origin.common'

local Ritual = require 'echoes_of_the_abyss.ritual'

-- Package name
local eota_resonance_deep = {}

-------------------------------
-- Map Callbacks
-------------------------------
function eota_resonance_deep.Init(map)
  PrintInfo('=>> Init_eota_resonance_deep')
  assert(map ~= nil and tostring(map.AssetName) == 'eota_resonance_deep',
    'deep resonance chamber loaded the wrong ground asset')
  for index = 1, 15 do
    GROUND:RemoveCharacter('ASSEMBLY_' .. tostring(index))
  end
  GROUND:RefreshPlayer()
end

function eota_resonance_deep.Enter(map)
  map.EdgeView = RogueEssence.Dungeon.BaseMap.ScrollEdge.Clamp
  -- Stage the room and snap the camera while the screen is still black, then
  -- hold the black a moment so the load and the placement are never visible.
  Ritual.PrepareChamber(map, 'deep')
  GAME:WaitFrames(Ritual.BEATS.BlackHold)
  GAME:FadeIn(Ritual.BEATS.EntryFade)
  Ritual.RunChamber(map, 'deep')
end

function eota_resonance_deep.Exit(map)
end

function eota_resonance_deep.Update(map, time)
end

function eota_resonance_deep.GameLoad(map)
  if not Ritual.ReconcileStranded() then
    GAME:CutsceneMode(false)
    GAME:EnterGroundMap('eota_echohaven', 'entrance', true)
  end
end

return eota_resonance_deep
