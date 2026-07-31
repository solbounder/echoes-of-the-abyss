--[[
    init.lua
    Description: Urecho Resonance Chamber. Entered only after the named
    Urecho re-ignition beat; it owns no progress and never saves.
]]--
require 'origin.common'

local Ritual = require 'echoes_of_the_abyss.ritual'
local eota_resonance_urecho = {}

function eota_resonance_urecho.Init(map)
  PrintInfo('=>> Init_eota_resonance_urecho')
  assert(map ~= nil and tostring(map.AssetName) == 'eota_resonance_urecho',
    'Urecho resonance chamber loaded the wrong ground asset')
  for index = 1, 15 do
    GROUND:RemoveCharacter('ASSEMBLY_' .. tostring(index))
  end
  GROUND:RefreshPlayer()
end

function eota_resonance_urecho.Enter(map)
  map.EdgeView = RogueEssence.Dungeon.BaseMap.ScrollEdge.Clamp
  Ritual.PrepareChamber(map, 'urecho')
  GAME:WaitFrames(Ritual.BEATS.BlackHold)
  GAME:FadeIn(Ritual.BEATS.EntryFade)
  Ritual.RunChamber(map, 'urecho')
end

function eota_resonance_urecho.Exit(map)
end

function eota_resonance_urecho.Update(map, time)
end

function eota_resonance_urecho.GameLoad(map)
  if not Ritual.ReconcileStranded() then
    GAME:CutsceneMode(false)
    GAME:EnterGroundMap('eota_echohaven', 'entrance', true)
  end
end

return eota_resonance_urecho
