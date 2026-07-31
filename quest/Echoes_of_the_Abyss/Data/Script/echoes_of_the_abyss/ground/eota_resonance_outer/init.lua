--[[
    init.lua
    Description: Outer Resonance Chamber. Xatu's committed Resonance Call is
    presented here; the map owns no progress and never writes a ground save.
]]--
-- Commonly included lua functions and data
require 'origin.common'

local Ritual = require 'echoes_of_the_abyss.ritual'

-- Package name
local eota_resonance_outer = {}

-------------------------------
-- Map Callbacks
-------------------------------
function eota_resonance_outer.Init(map)
  PrintInfo('=>> Init_eota_resonance_outer')
  assert(map ~= nil and tostring(map.AssetName) == 'eota_resonance_outer',
    'resonance chamber loaded the wrong ground asset')
  -- The pinned source chamber ships the Friend Area spawners. Only ASSEMBLY_1
  -- is used, to place the revealed species; the rest must never appear.
  for index = 1, 15 do
    GROUND:RemoveCharacter('ASSEMBLY_' .. tostring(index))
  end
  GROUND:RefreshPlayer()
end

function eota_resonance_outer.Enter(map)
  map.EdgeView = RogueEssence.Dungeon.BaseMap.ScrollEdge.Clamp
  -- Stage the room and snap the camera while the screen is still black, then
  -- hold the black a moment so the load and the placement are never visible.
  Ritual.PrepareChamber(map, 'outer')
  GAME:WaitFrames(Ritual.BEATS.BlackHold)
  GAME:FadeIn(Ritual.BEATS.EntryFade)
  Ritual.RunChamber(map, 'outer')
end

function eota_resonance_outer.Exit(map)
end

function eota_resonance_outer.Update(map, time)
end

-- The chamber is never a save point. If a save somehow resumes here, drain the
-- committed envelope silently and put the player back in Echohaven rather than
-- stranding them inside a cutscene map.
function eota_resonance_outer.GameLoad(map)
  if not Ritual.ReconcileStranded() then
    GAME:CutsceneMode(false)
    GAME:EnterGroundMap('eota_echohaven', 'entrance', true)
  end
end

return eota_resonance_outer
